(** Shared fixtures for the Cardano IR batteries: source spans, IR
    expression builders, Plutus V3 [Data] fixtures, the contained pluc
    runner (with optional [--trace] for discriminating-reject labels) and
    the compile helpers. *)

open OUnit2

module IR = Cabol_backend.Cardano_ir
module Lower = Cabol_backend.Cardano_ir_lower
module D = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Pluc = Cabol_backend.Pluc_process
module BC = Cabol_backend.Backend_config
module CC = Cabol_backend.Compile
module O = Cabol_common.Optimization_level
module SC = Cabol_kernel.Script_context

(* ------------------------------------------------------------------ *)
(* Source spans (distinct lines feed Source Map v3).                   *)
(* ------------------------------------------------------------------ *)

let ln = ref 0

let fresh_sp () =
  incr ln;
  {
    D.filename = "cu005.cabol";
    line_start = !ln;
    line_end = !ln;
    col_start = 0;
    col_end = 10;
  }

(* ------------------------------------------------------------------ *)
(* IR expression builders.                                             *)
(* ------------------------------------------------------------------ *)

let eint n = IR.EInt (Z.of_int n, fresh_sp ())
let ebool b = IR.EBool (b, fresh_sp ())
let ebytes s = IR.EBytes (s, fresh_sp ())
let evar x = IR.EVar (x, fresh_sp ())
let eunit = IR.EUnit (fresh_sp ())
let elet x ty b body = IR.ELet (x, ty, b, body, fresh_sp ())
let ecall f args = IR.ECall (f, args, fresh_sp ())
let ebinop op a b = IR.EBinop (op, a, b, fresh_sp ())
let eunop op a = IR.EUnop (op, a, fresh_sp ())
let eif c t f = IR.EIf (c, t, f, fresh_sp ())
let emake_record ty fs = IR.EMakeRecord (ty, fs, fresh_sp ())
let eproject e i = IR.EProject (e, i, fresh_sp ())
let emake_variant ty tag fs = IR.EMakeVariant (ty, tag, fs, fresh_sp ())
let ematch s arms = IR.EMatchVariant (s, arms, fresh_sp ())
let efence fence d = IR.EFence (fence, d, fresh_sp ())
let etxout p e = IR.ETxOutProj (p, e, fresh_sp ())
let erequire c = IR.ERequire (c, fresh_sp ())
let ereject ty msg = IR.EReject (ty, msg, fresh_sp ())

let req c rest = elet "_c" IR.TUnit (erequire c) rest

(** Named require sites: [reqn name c rest] is [req] whose span line is
    recorded under [name], so a reject can be asserted to fire at exactly
    that check (debug label ["cir: require failed @<file>:<line>"]). *)
let req_sites : (string, int) Hashtbl.t = Hashtbl.create 32

let named_require name c =
  let sp = fresh_sp () in
  Hashtbl.replace req_sites name sp.D.line_start;
  IR.ERequire (c, sp)

let reqn name c rest = elet "_c" IR.TUnit (named_require name c) rest

(** Expected debug label of the require site [name]. *)
let site name =
  match Hashtbl.find_opt req_sites name with
  | Some line -> Printf.sprintf "cir: require failed @cu005.cabol:%d" line
  | None -> failwith ("unknown require site " ^ name)


(* ------------------------------------------------------------------ *)
(* Plutus Data fixtures (open-world schemas, golden-spec shapes).      *)
(* ------------------------------------------------------------------ *)

let uB s = U.B s
let uI n = U.I (Z.of_int n)
let uC tag fs = (U.Constr (Z.of_int tag, fs) : U.data)
let uL xs = U.DataList xs
let uM kvs = U.Map kvs
let just d = uC 0 [ d ]
let nothing = uC 1 []

let seller_b = Bytes.make 28 'S'
let policy_b = Bytes.make 28 'P'
let token_b = Bytes.of_string "TKN"
let script_h = Bytes.make 28 'H'
let txid_b = Bytes.make 32 'T'

let addr_pkh pkh = uC 0 [ uC 0 [ uB pkh ]; uC 1 [] ]
let addr_script h = uC 0 [ uC 1 [ uB h ]; uC 1 [] ]

let value lovelace assets =
  let ada = (uB Bytes.empty, U.Map [ (uB Bytes.empty, uI lovelace) ]) in
  let assets_m =
    List.map
      (fun (pol, tok, q) -> (uB pol, U.Map [ (uB tok, uI q) ]))
      assets
  in
  U.Map (if lovelace = 0 then assets_m else ada :: assets_m)

let txout addr lovelace assets datum =
  let datum_f =
    match datum with
    | None -> uC 0 []
    | Some d -> uC 2 [ d ]
  in
  uC 0 [ addr; value lovelace assets; datum_f; uC 1 [] ]

let txin ref_idx out = uC 0 [ uC 0 [ uB txid_b; uI ref_idx ]; out ]

let bound ext closed = uC 0 [ ext; uC (if closed then 1 else 0) [] ]
let neginf = uC 0 []
let posinf = uC 2 []
let finite t = uC 1 [ uI t ]
let interval lb ub = uC 0 [ lb; ub ]

let txinfo ?(wdrl = []) ?(votes = []) ?(mint = []) ~inputs ~outputs ~range ~sigs () =
  uC 0
    [
      uL inputs;
      uL [];
      uL outputs;
      uI 1;
      uM mint;
      uL [];
      uM wdrl;
      range;
      uL (List.map (fun s -> uB s) sigs);
      uM [];
      uM [];
      uB txid_b;
      uM votes;
      uL [];
      nothing;
      nothing;
    ]

let scriptinfo_spending spent_ref datum =
  uC 1 [ spent_ref; just datum ]

let ctx_of ?wdrl ?votes ?mint ~inputs ~outputs ~range ~sigs ~redeemer ~scriptinfo
    () =
  uC 0
    [
      txinfo ?wdrl ?votes ?mint ~inputs ~outputs ~range ~sigs ();
      redeemer;
      scriptinfo;
    ]

let spent_ref = uC 0 [ uB txid_b; uI 0 ]

let spent_input =
  txin 0
    (txout (addr_script script_h) 0 [ (policy_b, token_b, 1) ] None)

(* ------------------------------------------------------------------ *)
(* Compile + pluc execution.                                           *)
(* ------------------------------------------------------------------ *)


(* ------------------------------------------------------------------ *)
(* Compile + pluc execution.                                           *)
(* ------------------------------------------------------------------ *)

let diag_text ds = String.concat "; " (List.map D.to_string ds)

(** Compile [prog]; returns the outcome and the artifacts. *)
let compile_outcome ?params ?debug_labels ?cabol_checks level prog =
  let cfg = BC.default () in
  match
    Lower.compile ~requested_optimization:level ?params ?debug_labels
      ?cabol_checks cfg prog
  with
  | Error ds -> assert_failure ("compile failed: " ^ diag_text ds)
  | Ok out -> (
      match out.CC.artifacts with
      | None ->
          assert_failure
            ("compile produced no artifacts: " ^ diag_text out.CC.diagnostics)
      | Some a -> (out, a))

let compile_text ?params ?debug_labels ?cabol_checks level prog =
  (snd (compile_outcome ?params ?debug_labels ?cabol_checks level prog))
    .Cabol_backend.Backend_artifacts.uplc_text

(** Run [program] applied to [datas] (in order) under pluc. *)
let pluc_run_args ?(trace = false) ~label program datas =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let arg_flags =
    List.concat_map (fun d -> [ "--arg"; Pluc.data_constant d ]) datas
  in
  match
    Pluc.with_temp_files ~prefix:"cir_auction_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            let argv =
              Array.of_list
                ([ "pluc" ]
                @ (if trace then [ "--trace" ] else [])
                @ arg_flags @ [ input ])
            in
            match
              Pluc.run_contained ~program:"pluc" ~argv
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure ->
                Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> result

let pluc_blob result =
  Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr

let includes hay needle =
  let n = String.length needle in
  let h = String.length hay in
  let rec go i =
    if i + n > h then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  go 0

let assert_pluc_accept_args ~label program datas =
  let result = pluc_run_args ~label program datas in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected unit accept, output %s" label
       (String.escaped output))
    (result.Pluc.status = Pluc.Exited 0 && includes output "(con unit ())")

(** A reject is a fail-closed script failure: the explicit error term, or
    a builtin that fails closed on a short list ([headList]/[tailList] of
    an empty list), or a PV11 [Case] trap on an out-of-range untrusted tag
    (Pillar 1E integer/list dispatch), or a [Data] unwrap builtin
    ([unIData]/[unBData]/[unListData]/[unMapData]/[unConstrData]) failing
    on malformed wire [Data] (Pillar 1B: the [chooseData] guard is elided
    in non-debug builds and the unwrap is the rejection). Any other type
    mismatch is a compiler bug, never a reject.
    With [expect], the program must be a [~debug_labels:true] -O1 build
    and the [--trace] output must be exactly the expected label, so a
    reject that fires at the wrong check (or fires several) fails. *)
let assert_pluc_reject_args ?expect ~label program datas =
  let result = pluc_run_args ~trace:(expect <> None) ~label program datas in
  let output = pluc_blob result in
  let unwrap_mismatch =
    includes output "Type mismatch:"
    && List.exists (includes output)
         [ "unIData("; "unBData("; "unListData("; "unMapData(";
           "unConstrData(" ]
  in
  assert_bool
    (Printf.sprintf "%s: expected a fail-closed script failure, output %s"
       label (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && (includes output "Encountered error term"
        || includes output "empty list"
        || includes output "Case out of bounds"
        || unwrap_mismatch)
    && (not (includes output "Type mismatch:") || unwrap_mismatch));
  match expect with
  | None -> ()
  | Some want ->
      (* Exactly one trace, and it is the expected check. (At -O3 the
         optimizer hoists total [trace] calls out of their branches, so
         labelled programs are built at -O1.) *)
      let traces =
        List.filter
          (fun l -> String.length l >= 7 && String.sub l 0 7 = "TRACE: ")
          (String.split_on_char '\n' output)
      in
      let starts_with l p =
        String.length l >= String.length p
        && String.sub l 0 (String.length p) = p
      in
      let ok l =
        l = "TRACE: " ^ want || starts_with l ("TRACE: " ^ want ^ " @")
      in
      assert_bool
        (Printf.sprintf "%s: expected the single reject label %S, output %s"
           label want (String.escaped output))
        (match traces with [ l ] -> ok l | _ -> false)

let assert_pluc_accept ~label program data =
  assert_pluc_accept_args ~label program [ data ]

let assert_pluc_reject ?expect ~label program data =
  assert_pluc_reject_args ?expect ~label program [ data ]

(** A program under test in both shapes: the deployable [-O3] artifact
    ([plain]) and the labelled [-O1] build ([dbg]) whose rejects name the
    check that fired. Every check runs on both. *)
type progs = { plain : string; dbg : string }

let progs ?params prog =
  {
    plain = compile_text ?params O.O3 prog;
    dbg = compile_text ?params ~debug_labels:true O.O1 prog;
  }

let check_accept_args ~label p datas =
  assert_pluc_accept_args ~label:(label ^ " [O3]") p.plain datas;
  assert_pluc_accept_args ~label:(label ^ " [O1,labels]") p.dbg datas

let check_reject_args ?expect ~label p datas =
  assert_pluc_reject_args ~label:(label ^ " [O3]") p.plain datas;
  assert_pluc_reject_args ?expect ~label:(label ^ " [O1,labels]") p.dbg datas

let check_accept ~label p ctx = check_accept_args ~label p [ ctx ]
let check_reject ?expect ~label p ctx = check_reject_args ?expect ~label p [ ctx ]
