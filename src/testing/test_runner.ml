open Cabol_backend
open Cabol_uplc
module U = Uplc_ast
open Test_spec
open Rose_tree

type config = { cases : int; seed : int64; max_shrinks : int; pluc : bool }

let default_config = { cases = 100; seed = 42L; max_shrinks = 500; pluc = false }

type verdict = {
  accepted : bool;
  unsupported : string option;
  infra_failed : bool;
  cpu : int option;
  mem : int option;
  budget_source : string;
}

type outcome =
  | Pass
  | Fail of {
      case_index : int option;
      shrunk_steps : int;
      counterexample : (string * literal) list;
      verdict : verdict;
      detail : string;
    }

type case_result = { name : string; outcome : outcome }
type result = { cases_passed : int; cases_failed : int; results : case_result list }

(* ---------------- env -> ScriptContext ---------------- *)

let zero28 = Bytes.make 28 '\000'

let assoc_lit env name = List.assoc_opt name env

let int_field env name ~default =
  match assoc_lit env name with Some (LInt n) -> n | _ -> default

let bytes_field env name ~default =
  match assoc_lit env name with Some (LBytes b) -> b | _ -> default

let context_of_env env =
  let beneficiary = bytes_field env "beneficiary" ~default:zero28 in
  let deadline = int_field env "deadline" ~default:1000 in
  let signatory = bytes_field env "signatory" ~default:beneficiary in
  let signatories =
    match assoc_lit env "signatories" with
    | Some (LList xs) ->
        List.filter_map (function LBytes b -> Some b | _ -> None) xs
    | _ -> [ signatory ]
  in
  let lovelace = int_field env "lovelace" ~default:100 in
  let output_value =
    match assoc_lit env "value" with
    | Some (LValue v) -> v
    | _ -> Plutus_gen.value_with_ada (Z.of_int lovelace)
  in
  let validity =
    match assoc_lit env "validity" with
    | Some (LValidity vr) -> vr
    | _ ->
        let lo = int_field env "validity-lower" ~default:2000 in
        let hi =
          match assoc_lit env "validity-upper" with
          | Some (LInt n) -> n
          | _ -> lo + 2_000_000
        in
        {
          Plutus_gen.lower = Finite (Z.of_int lo, true);
          upper = Finite (Z.of_int hi, false);
        }
  in
  (* Treasury-shaped contexts ([pot] set): datum Constr 0
     [pot, feeTarget, seller], redeemer Constr(redeemer-tag)[redeemer],
     the single output pays the seller. The vesting shape above stays
     the default whenever [pot] is absent. *)
  let (datum, out_address) : U.data * bytes =
    match assoc_lit env "pot" with
    | Some (LInt pot) ->
        let fee_target =
          bytes_field env "fee-target" ~default:zero28
        in
        let seller = bytes_field env "seller" ~default:beneficiary in
        ( U.Constr
            ( Z.zero,
              [ U.I (Z.of_int pot); U.B fee_target; U.B seller ] ),
          seller )
    | _ ->
        ( U.Constr
            (Z.zero, [ U.B beneficiary; U.I (Z.of_int deadline) ]),
          beneficiary )
  in
  let redeemer : U.data =
    match assoc_lit env "pot" with
    | Some (LInt _) ->
        U.Constr
          ( Z.of_int (int_field env "redeemer-tag" ~default:0),
            [ U.I (Z.of_int (int_field env "redeemer" ~default:0)) ] )
    | _ -> U.I (Z.of_int (int_field env "redeemer" ~default:0))
  in
  let out =
    { Plutus_gen.address = out_address; value = output_value; datum = None }
  in
  {
    Plutus_gen.tx_id = Bytes.make 32 '\000';
    signatories;
    validity;
    outputs = [ out ];
    inputs = [ out ];
    fee = Z.of_int (int_field env "fee" ~default:0);
    mint = Plutus_gen.value_empty;
    datum = Some datum;
    redeemer;
  }

(* ---------------- evaluation ---------------- *)

let eval_reference arts ctx =
  let outcome =
    Eval_reference.evaluate_validator_with_data arts (Plutus_gen.context_to_data ctx)
  in
  let accepted = Eval_reference.is_unit_success outcome in
  (* Step exhaustion is infrastructure failure, never a genuine
     rejection: EXPECT REJECT must fail loudly on it. *)
  let step_exhausted = Eval_reference.is_step_exhausted outcome in
  let unsupported =
    match outcome with
    | Eval_reference.Unsupported msg -> Some msg
    | _ -> None
  in
  (* reference-step budget proxy (pluc is the authoritative ExBudget) *)
  let trace =
    Eval_cost.run_program arts.Backend_artifacts.uplc_program
      [ U.Data (Plutus_gen.context_to_data ctx) ]
  in
  let steps =
    List.fold_left (fun s (_, n) -> s + n) 0 trace.Eval_cost.steps
  in
  { accepted; unsupported; infra_failed = step_exhausted; cpu = Some steps; mem = Some steps; budget_source = "reference-steps" }

let eval_pluc arts ctx =
  match
    Cli_eval.pluc_evaluate arts
      { Cli_eval.datum = None; redeemer = None; context = Some (Plutus_gen.context_to_data ctx) }
  with
  | Error msg ->
      {
        accepted = false;
        infra_failed = true;
        unsupported = Some ("pluc infrastructure failure: " ^ msg);
        cpu = None;
        mem = None;
        budget_source = "pluc";
      }
  | Ok res ->
      let text = Bytes.to_string res.stdout ^ Bytes.to_string res.stderr in
      let accepted =
        match res.status with Pluc_process.Exited 0 -> true | _ -> false
      in
      let cost = Pluc_process.cost_line_of_output text in
      (* A clean non-zero pluc exit WITH a cost line is a genuine contract
         rejection (unsupported = None, so EXPECT REJECT passes). A
         non-zero exit with NO cost line never proved a rejection (e.g.
         budget exhaustion): infrastructure failure, never a pass. *)
      let infra_failed = (not accepted) && cost = None in
      {
        accepted;
        infra_failed;
        unsupported =
          (if accepted || cost <> None then None
           else Some "pluc failed without cost line (not a proven rejection)");
        cpu = Option.map (fun c -> c.Pluc_process.cpu) cost;
        mem = Option.map (fun c -> c.Pluc_process.mem) cost;
        budget_source = "pluc";
      }

let expect_met expect v =
  match expect with
  | Accept -> v.accepted
  | Reject -> (not v.accepted) && v.unsupported = None && not v.infra_failed
  | Budget (cpu_b, mem_b) ->
      let le bound actual =
        match (bound, actual) with
        | None, _ -> true
        | Some b, Some a -> a <= b
        | Some _, None -> false
      in
      le cpu_b v.cpu && le mem_b v.mem

let detail_of expect _v =
  match expect with
  | Accept -> "expected ACCEPT"
  | Reject -> "expected REJECT"
  | Budget _ -> "expected BUDGET within bound"

let pp_verdict v =
  let acc = if v.accepted then "ACCEPT" else "REJECT" in
  let uns =
    match v.unsupported with
    | None -> ""
    | Some _ when v.accepted -> ""
    | Some m -> Printf.sprintf " (%s)" m
  in
  let cpu = match v.cpu with Some n -> string_of_int n | None -> "none" in
  let mem = match v.mem with Some n -> string_of_int n | None -> "none" in
  Printf.sprintf "verdict=%s%s cpu=%s mem=%s budget_source=%s" acc uns cpu mem v.budget_source

(* ---------------- property generation ---------------- *)

let rec gen_literal_of_kind = function
  | KInt (lo, hi) -> Gen.map (fun n -> LInt n) (Gen.int_range ~lo ~hi)
  | KHash28 -> Gen.map (fun b -> LBytes b) Plutus_gen.gen_hash28
  | KBytes (lo, hi) -> Gen.map (fun b -> LBytes b) (Gen.bytes_range ~lo ~hi)
  | KValue -> Gen.map (fun v -> LValue v) Plutus_gen.gen_value
  | KValidity -> Gen.map (fun vr -> LValidity vr) (Plutus_gen.gen_validity_range ())
  | KList (k, lo, hi) ->
      Gen.map (fun xs -> LList xs) (Gen.list ~lo ~hi (gen_literal_of_kind k))

let env_tree_of_vars vars r =
  let trees = List.map (fun (name, kind) -> (name, gen_literal_of_kind kind r)) vars in
  (* combine left-to-right with pair trees rebuilt from drawn trees *)
  let combine (acc_tree : (string * literal) list tree) (name, t) =
    Rose_tree.pair acc_tree t
    |> Rose_tree.map (fun (acc, lit) -> (name, lit) :: acc)
  in
  List.fold_left combine (Node ([], Seq.empty)) trees
  |> Rose_tree.map List.rev

let run lang arts spec cfg =
  let _ = lang_name lang in
  let rng = Gen.rng_of_seed cfg.seed in
  let eval arts ctx = if cfg.pluc then eval_pluc arts ctx else eval_reference arts ctx in
  let results =
    List.map
      (fun case ->
        match case with
        | Unit { name; assigns; expect } ->
            let ctx = context_of_env assigns in
            let v = eval arts ctx in
            {
              name;
              outcome =
                (if expect_met expect v then Pass
                 else
                   Fail
                     {
                       case_index = None;
                       shrunk_steps = 0;
                       counterexample = assigns;
                       verdict = v;
                       detail = detail_of expect v;
                     });
            }
        | Property { name; vars; assigns; expect } ->
            let rec draw_case idx =
              if idx >= cfg.cases then Pass
              else begin
                let tree = env_tree_of_vars vars rng in
                let full_env_of gen_env =
                  (* fixed assigns win over generated duplicates *)
                  let merged =
                    List.filter (fun (f, _) -> not (List.exists (fun (f', _) -> f' = f) assigns)) gen_env
                  in
                  merged @ assigns
                in
                let fails env =
                  let v = eval arts (context_of_env (full_env_of env)) in
                  (not (expect_met expect v), v)
                in
                let root_env = root tree in
                let root_fails, root_v = fails root_env in
                if not root_fails then draw_case (idx + 1)
                else begin
                  (* greedy shrink descent, bounded *)
                  let steps = ref 0 in
                  let rec descend t cur_env cur_v =
                    if !steps >= cfg.max_shrinks then (cur_env, cur_v)
                    else
                      let rec try_children seq =
                        match Seq.uncons seq with
                        | None -> None
                        | Some (child, rest) -> (
                            if !steps >= cfg.max_shrinks then None
                            else (
                              incr steps;
                              let env = root child in
                              let f, v = fails env in
                              if f then Some (child, env, v) else try_children rest))
                      in
                      match try_children (children t) with
                      | None -> (cur_env, cur_v)
                      | Some (child, env, v) -> descend child env v
                  in
                  let env, v = descend tree root_env root_v in
                  Fail
                    {
                      case_index = Some idx;
                      shrunk_steps = !steps;
                      counterexample = full_env_of env;
                      verdict = v;
                      detail = detail_of expect v;
                    }
                end
              end
            in
            { name; outcome = draw_case 0 })
      spec.Test_spec.cases
  in
  let failed = List.length (List.filter (fun r -> r.outcome <> Pass) results) in
  { cases_passed = List.length results - failed; cases_failed = failed; results }

let summary_lines lang cfg res =
  let idx_lines =
    List.concat_map
      (fun r ->
        let name = r.name in
        match r.outcome with
        | Pass -> [ Printf.sprintf "ok - %s" name ]
        | Fail f ->
            let head =
              match f.case_index with
              | Some i ->
                  Printf.sprintf "not ok - %s (case %d, seed %Ld, shrunk in %d steps)"
                    name i cfg.seed f.shrunk_steps
              | None -> Printf.sprintf "not ok - %s (seed %Ld)" name cfg.seed
            in
            let cex =
              List.map (fun l -> "  counterexample: " ^ l)
                (pp_assignments lang f.counterexample)
            in
            let verdict_line = "  " ^ pp_verdict f.verdict ^ " (" ^ f.detail ^ ")" in
            [ head ] @ cex @ [ verdict_line ])
      res.results
  in
  idx_lines
  @ [ Printf.sprintf "%s: %d passed, %d failed (seed %Ld, cases %d)"
        (if res.cases_failed = 0 then "PASS" else "FAIL")
        res.cases_passed res.cases_failed cfg.seed cfg.cases ]
