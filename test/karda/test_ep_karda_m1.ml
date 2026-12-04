(* EP-KARDA M1 — the two missing purpose forms.

   R1 [PlutusV3.validator[f]] (f takes no parameters): the script ignores its
   argument and decodes nothing. Scope (user decision 2026-11-11): R1 is
   exempt from ruling 18's ledger-context checks — it compiles to
   (lam ctx (con unit ())) and accepts any argument. R2
   [PlutusV3.anyValidator[f]] (f takes the raw context): the script
   decodes the context and has no purpose check.
   Evidence is verdicts on concrete script contexts through the public
   [Surface.compile_auto] path plus [Eval_reference]. Also covered here: the
   two wrong-item diagnostics (a second combinator / export names the FIRST
   item) and [karda eval]/[karda cost] for locked files. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3
module Opt = Cabol_common.Optimization_level
module M = Ep_karda_purpose

let cli =
  match Sys.getenv_opt "KARDA_EP_M1_CLI" with
  | Some path -> path
  | None -> failwith "KARDA_EP_M1_CLI is not set"

(* ------------------------------------------------------------------ *)
(* Project root (test_karda_locked_route.ml's walk up to dune-project) *)
(* ------------------------------------------------------------------ *)

let karda_project_root =
  let rec search dir =
    let candidate = Filename.concat dir "dune-project" in
    if Sys.file_exists candidate then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then failwith "karda test: could not find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let locked_fixture_path =
  Filename.concat karda_project_root
    "test/family/locked_fc01/family_vesting_claim.karda"

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers (the locked-route exemplar)                 *)
(* ------------------------------------------------------------------ *)

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let artifacts_of ~label = function
  | Error message ->
      assert_failure (label ^ ": compile_auto refused: " ^ message)
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts ->
          assert_bool (label ^ ": no Error diagnostics")
            (not (Diagnostic.has_error outcome.diagnostics));
          arts
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string outcome.diagnostics)))

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

let assert_accept ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

let assert_reject ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected reject, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

let assert_refusal ~label ~code ~contains src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok outcome when outcome.artifacts <> None ->
      assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Ok _ -> assert_failure (label ^ ": expected refusal, no refusal raised")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      assert_bool
        (label ^ ": expected " ^ contains ^ " in: " ^ message)
        (contains_sub ~sub:contains message)

let assert_refusal_at ~label ~code ~line src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      let expect = Printf.sprintf "line %d," line in
      assert_bool
        (label ^ ": expected located span at " ^ expect ^ " in: " ^ message)
        (contains_sub ~sub:expect message)

let six ~label f =
  List.map (fun p -> (M.purpose_name p, f p)) M.known_purposes
  |> fun rows ->
  assert_equal ~msg:(label ^ ": six purposes") 6 (List.length rows);
  rows

let assert_accept_matrix ~label arts contexts =
  List.iter
    (fun (name, ctx) -> assert_accept ~label:(label ^ "/" ^ name) arts ctx)
    contexts

let assert_reject_matrix ~label arts contexts =
  List.iter
    (fun (name, ctx) -> assert_reject ~label:(label ^ "/" ^ name) arts ctx)
    contexts

(* ------------------------------------------------------------------ *)
(* R1 sources (WO-EP-KARDA M1, verbatim)                               *)
(* ------------------------------------------------------------------ *)

let r1_accept_source =
  "imports:`PlutusV3;\n\
   alwaysAccept:{[] 1b};\n\
   compiledValidator:PlutusV3.validator[alwaysAccept];\n\
   PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let r1_reject_source =
  "imports:`PlutusV3;\n\
   alwaysReject:{[] 0b};\n\
   compiledValidator:PlutusV3.validator[alwaysReject];\n\
   PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_r1_accept_matrix _ =
  let label = "r1-accept" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
      r1_accept_source) in
  assert_accept_matrix ~label arts
    (six ~label (fun p -> M.context_of_purpose p));
  assert_accept ~label:(label ^ "/malformed") arts (M.malformed_context ())

let test_r1_reject_matrix _ =
  let label = "r1-reject" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
      r1_reject_source) in
  assert_reject_matrix ~label arts
    (six ~label (fun p -> M.context_of_purpose p));
  assert_reject ~label:(label ^ "/malformed") arts (M.malformed_context ())

let test_r1_refuses_parameters _ =
  assert_refusal_at ~label:"r1-arity-1" ~code:"KARD-E2900" ~line:2
    ("imports:`PlutusV3;\n" ^ "f:{[x]\n" ^ "  1b\n" ^ " };\n"
   ^ "compiledValidator:PlutusV3.validator[f];\n"
   ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n");
  assert_refusal_at ~label:"r1-arity-2" ~code:"KARD-E2900" ~line:2
    ("imports:`PlutusV3;\n" ^ "f:{[tx;datum]\n" ^ "  1b\n" ^ " };\n"
   ^ "compiledValidator:PlutusV3.validator[f];\n"
   ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n")

let test_r1_validator_takes_no_datum_type _ =
  (* M4-step3d: the parser no longer knows arities (the table is deleted),
     so the checker refuses the datum type (E2830, was the parser E2801). *)
  assert_refusal ~label:"r1-no-datum-type" ~code:"KARD-E2830"
    ~contains:"takes the policy alone"
    ("imports:`PlutusV3`VestingDatumV1;\n" ^ "alwaysAccept:{[] 1b};\n"
   ^ "compiledValidator:PlutusV3.validator[VestingDatumV1.VestingDatum;alwaysAccept];\n"
   ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n")

let test_r1_body_sees_no_context _ =
  (* R1 has no parameters: even the name [tx] is unknown. *)
  assert_refusal_at ~label:"r1-no-tx" ~code:"KARD-E2821" ~line:3
    ("imports:`PlutusV3;\n" ^ "f:{[]\n" ^ "  require[\"x\";tx];\n" ^ "  1b\n"
   ^ " };\n" ^ "compiledValidator:PlutusV3.validator[f];\n"
   ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n");
  (* A mint view reads the transaction: refused without a context. *)
  assert_refusal_at ~label:"r1-no-mint" ~code:"KARD-E2902" ~line:3
    ("imports:`PlutusV3;\n" ^ "f:{[]\n"
   ^ "  require[\"x\";ctx[`mint;`asset(`script;\"6e6674\")]>=1];\n" ^ "  1b\n"
   ^ " };\n" ^ "compiledValidator:PlutusV3.validator[f];\n"
   ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n")

(* ------------------------------------------------------------------ *)
(* R2 sources (WO-EP-KARDA M1, verbatim)                               *)
(* ------------------------------------------------------------------ *)

let r2_timelock_source =
  "imports:`PlutusV3;\n" ^ "timeLock:{[ctx]\n"
  ^ "  require[\"too early\";ctx[`tx;`validity;`from]>=1790000000];\n" ^ "  1b\n"
  ^ " };\n" ^ "compiledValidator:PlutusV3.anyValidator[timeLock];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_r2_accept_when_unlocked _ =
  let label = "r2-accept" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
      r2_timelock_source) in
  assert_accept_matrix ~label arts
    (six ~label (fun p ->
         M.context_of_purpose ~lower:(M.Finite 1790000000) p))

(* R2 SI kind (user decision 2026-11-12; ruling 18): a non-Constr
   ScriptInfo rejects on the accept-only R2 route, at default and -O1.
   The lower bound passes here, so only the Constr-kind check can
   reject. *)
let test_r2_rejects_nonconstr_script_info _ =
  let compile_o1 ~path src =
    try Ok (Surface.compile_auto_with ~requested_optimization:Opt.O1 ~path src) with
    | Invalid_argument message -> Error message
  in
  let contexts =
    six ~label:"r2-si" (fun p ->
        M.context_of_purpose ~lower:(M.Finite 1790000000) p
        |> M.with_script_info (U.I Z.zero))
  in
  let arts =
    artifacts_of ~label:"r2-si"
      (compile_auto ~path:"r2-si.karda" r2_timelock_source)
  in
  assert_reject_matrix ~label:"r2-si" arts contexts;
  let arts_o1 =
    artifacts_of ~label:"r2-si-o1"
      (compile_o1 ~path:"r2-si-o1.karda" r2_timelock_source)
  in
  assert_reject_matrix ~label:"r2-si-o1" arts_o1 contexts

let test_r2_reject_when_locked _ =
  let label = "r2-reject" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
      r2_timelock_source) in
  assert_reject_matrix ~label arts
    (six ~label (fun p ->
         M.context_of_purpose ~lower:(M.Finite 1789999999) p))

let test_r2_open_bound_adjusts _ =
  (* An open lower bound t reads as t+1 milliseconds. *)
  let label = "r2-open" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
      r2_timelock_source) in
  assert_accept_matrix ~label arts
    (six ~label (fun p ->
         M.context_of_purpose ~lower_closed:false
           ~lower:(M.Finite 1789999999) p))

let test_r2_reject_infinite_lower _ =
  let label = "r2-inf" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
      r2_timelock_source) in
  assert_reject_matrix ~label arts
    (six ~label (fun p -> M.context_of_purpose ~lower:M.Pos_inf p))

let r2_to_source =
  "imports:`PlutusV3;\n" ^ "f:{[ctx]\n"
  ^ "  require[\"x\";ctx[`tx;`validity;`to]>=1790000000];\n" ^ "  1b\n" ^ " };\n"
  ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_r2_upper_endpoint _ =
  let label = "r2-to" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
      r2_to_source) in
  assert_accept_matrix ~label arts
    (six ~label (fun p ->
         M.context_of_purpose ~upper_closed:true
           ~upper:(M.Finite 2000000000) p));
  (* An infinite upper bound makes the fence false (never an error). *)
  assert_reject_matrix ~label:(label ^ "-inf") arts
    (six ~label (fun p -> M.context_of_purpose p))

let r2_redeemer_source =
  "imports:`PlutusV3;\n" ^ "f:{[ctx]\n"
  ^ "  require[\"bad redeemer\";ctx`redeemer=\"hi\"];\n" ^ "  1b\n" ^ " };\n"
  ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_r2_redeemer_is_raw_data _ =
  let label = "r2-redeemer" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
      r2_redeemer_source) in
  assert_accept_matrix ~label arts
    (six ~label (fun p ->
         M.context_of_purpose ~redeemer:(Some (M.b "hi")) p));
  assert_reject_matrix ~label:(label ^ "-wrong") arts
    (six ~label (fun p ->
         M.context_of_purpose ~redeemer:(Some (M.b "bye")) p))

let r2_member_source =
  "imports:`PlutusV3;\n" ^ "f:{[ctx]\n"
  ^ "  require[\"unauthorized\";(ctx`redeemer) in ctx`tx`signatories];\n"
  ^ "  1b\n" ^ " };\n"
  ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_r2_member_through_ctx _ =
  let label = "r2-member" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
      r2_member_source) in
  assert_accept_matrix ~label arts
    (six ~label (fun p ->
         M.context_of_purpose ~redeemer:(Some (M.fb M.pkh_a))
           ~signatories:[ M.fb M.pkh_a ] p));
  assert_reject_matrix ~label:(label ^ "-absent") arts
    (six ~label (fun p ->
         M.context_of_purpose ~redeemer:(Some (M.fb M.pkh_a))
           ~signatories:[ M.fb M.pkh_b ] p))

let r2_mint_source =
  "imports:`PlutusV3;\n" ^ "f:{[ctx]\n"
  ^ "  require[\"no mint\";ctx[`mint;`asset(`script;\"6e6674\")]>=1];\n"
  ^ "  1b\n" ^ " };\n"
  ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_r2_mint_view_needs_minting _ =
  (* The minted value reads under the context-derived own policy id: only
     the minting shape carries one here. *)
  let label = "r2-mint" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
      r2_mint_source) in
  let tn = Bytes.of_string "nft" in
  let mint =
    U.Map
      [ (U.B (Bytes.of_string M.minting_policy),
         U.Map [ (U.B tn, U.I Z.zero) ]) ]
  in
  let absent =
    List.filter_map
      (fun p ->
        if p = Cabol_kernel.Script_context.Minting then None
        else Some (M.purpose_name p, M.context_of_purpose ~mint:(Some mint) p))
      M.known_purposes
  in
  assert_reject_matrix ~label:(label ^ "-other") arts absent;
  let some =
    U.Map
      [ (U.B (Bytes.of_string M.minting_policy),
         U.Map [ (U.B tn, U.I (Z.of_int 5)) ]) ]
  in
  assert_accept ~label:(label ^ "/minting") arts
    (M.context_of_purpose ~mint:(Some some)
       Cabol_kernel.Script_context.Minting);
  assert_reject ~label:(label ^ "/minting-absent") arts
    (M.context_of_purpose ~mint:(Some mint)
       Cabol_kernel.Script_context.Minting)

let test_r2_policy_takes_exactly_ctx _ =
  assert_refusal_at ~label:"r2-arity-0" ~code:"KARD-E2901" ~line:2
    ("imports:`PlutusV3;\n" ^ "f:{[]\n" ^ "  1b\n" ^ " };\n"
   ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
   ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n");
  assert_refusal_at ~label:"r2-arity-2" ~code:"KARD-E2901" ~line:2
    ("imports:`PlutusV3;\n" ^ "f:{[tx;datum]\n" ^ "  1b\n" ^ " };\n"
   ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
   ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n")

let r2_body_line3 body =
  "imports:`PlutusV3;\n" ^ "f:{[ctx]\n" ^ "  " ^ body ^ "\n" ^ "  1b\n"
  ^ " };\n" ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_r2_unknown_context_key _ =
  assert_refusal_at ~label:"r2-ctx-key" ~code:"KARD-E2902" ~line:3
    (r2_body_line3 "require[\"x\";ctx`bogus];")

let test_r2_scriptinfo_reads_refuse _ =
  (* A read below ctx`scriptInfo is a located error: it is unnarrowed. *)
  assert_refusal_at ~label:"r2-sci-index" ~code:"KARD-E2903" ~line:3
    (r2_body_line3 "require[\"x\";ctx[`scriptInfo;`datum]=1];");
  assert_refusal_at ~label:"r2-sci-key" ~code:"KARD-E2903" ~line:3
    (r2_body_line3 "require[\"x\";(ctx`scriptInfo)`datum=1];")

let test_r2_redeemer_has_no_subreads _ =
  assert_refusal_at ~label:"r2-red-sub" ~code:"KARD-E2902" ~line:3
    (r2_body_line3 "require[\"x\";ctx[`redeemer;`datum]=1];")

let test_r2_bad_tx_path _ =
  assert_refusal_at ~label:"r2-tx-path" ~code:"KARD-E2902" ~line:3
    (r2_body_line3 "require[\"x\";ctx[`tx;`bogus;`from]>=1];")

(* R2 singleton count (lane 84 item 3): [count = 1] over the signatory
   list fuses to a direct singleton test without the fixpoint walk. The
   fused default path and the general-walk -O1 path agree on the
   empty/singleton/multi-element boundary. *)
let test_r2_singleton_count_boundary _ =
  let label = "r2-single" in
  let src =
    r2_body_line3 "require[\"not one\";1=count[ctx[`tx;`signatories]]];"
  in
  let compile_o1 ~path src =
    try Ok (Surface.compile_auto_with ~requested_optimization:Opt.O1 ~path src) with
    | Invalid_argument message -> Error message
  in
  let context signatories =
    M.context_of_purpose ~signatories M.Purpose.Spending
  in
  let accept = [ ("one", context [ M.fb M.pkh_a ]) ] in
  let rejects =
    [ ("none", context []); ("two", context [ M.fb M.pkh_a; M.fb M.pkh_b ]) ]
  in
  let arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src)
  in
  let arts_o1 =
    artifacts_of ~label:(label ^ "-o1")
      (compile_o1 ~path:(label ^ "-o1.karda") src)
  in
  assert_accept_matrix ~label arts accept;
  assert_accept_matrix ~label:(label ^ "-o1") arts_o1 accept;
  assert_reject_matrix ~label arts rejects;
  assert_reject_matrix ~label:(label ^ "-o1") arts_o1 rejects

(* ------------------------------------------------------------------ *)
(* One combinator per file stays the rule (KARD-E2831)                 *)
(* ------------------------------------------------------------------ *)

let test_mixed_combinators_refuse _ =
  assert_refusal_at ~label:"mix-two" ~code:"KARD-E2831" ~line:9
    ("imports:`PlutusV3`VestingDatumV1;\n" ^ "alwaysAccept:{[]\n" ^ "  1b\n"
   ^ " };\n" ^ "claimLogic:{[tx;datum]\n" ^ "  1b\n" ^ " };\n"
   ^ "c1:PlutusV3.validator[alwaysAccept];\n"
   ^ "c2:PlutusV3.spendingValidator[\n" ^ "  VestingDatumV1.VestingDatum;\n"
   ^ "  claimLogic\n" ^ " ];\n"
   ^ "PlutusV3.exportValidator[`c1;c1];\n");
  assert_refusal ~label:"mix-names" ~code:"KARD-E2831"
    ~contains:"validator and spendingValidator"
    ("imports:`PlutusV3`VestingDatumV1;\n" ^ "alwaysAccept:{[]\n" ^ "  1b\n"
   ^ " };\n" ^ "claimLogic:{[tx;datum]\n" ^ "  1b\n" ^ " };\n"
   ^ "c1:PlutusV3.validator[alwaysAccept];\n"
   ^ "c2:PlutusV3.spendingValidator[\n" ^ "  VestingDatumV1.VestingDatum;\n"
   ^ "  claimLogic\n" ^ " ];\n"
   ^ "PlutusV3.exportValidator[`c1;c1];\n")

(* ------------------------------------------------------------------ *)
(* The two wrong-item diagnostics name the second item                *)
(* ------------------------------------------------------------------ *)

let test_second_combinator_is_named _ =
  assert_refusal ~label:"dup-comb-names" ~code:"KARD-E2831"
    ~contains:"spendingValidator and mintingValidator"
    ("/ two combinators\n" ^ "imports:`PlutusV3`VestingDatumV1;\n"
   ^ "claimLogic:{[tx;datum]\n" ^ "  1b\n" ^ " };\n"
   ^ "c1:PlutusV3.spendingValidator[\n" ^ "  VestingDatumV1.VestingDatum;\n"
   ^ "  claimLogic\n" ^ " ];\n" ^ "c2:PlutusV3.mintingValidator[\n"
   ^ "  VestingDatumV1.VestingDatum;\n" ^ "  claimLogic\n" ^ " ];\n"
   ^ "PlutusV3.exportValidator[`c1;c1];\n");
  assert_refusal_at ~label:"dup-comb-line" ~code:"KARD-E2831" ~line:10
    ("/ two combinators\n" ^ "imports:`PlutusV3`VestingDatumV1;\n"
   ^ "claimLogic:{[tx;datum]\n" ^ "  1b\n" ^ " };\n"
   ^ "c1:PlutusV3.spendingValidator[\n" ^ "  VestingDatumV1.VestingDatum;\n"
   ^ "  claimLogic\n" ^ " ];\n" ^ "c2:PlutusV3.mintingValidator[\n"
   ^ "  VestingDatumV1.VestingDatum;\n" ^ "  claimLogic\n" ^ " ];\n"
   ^ "PlutusV3.exportValidator[`c1;c1];\n")

let test_second_export_is_located _ =
  assert_refusal_at ~label:"dup-export-line" ~code:"KARD-E2831" ~line:11
    ("/ two exports\n" ^ "imports:`PlutusV3`VestingDatumV1;\n"
   ^ "claimLogic:{[tx;datum]\n" ^ "  1b\n" ^ " };\n"
   ^ "compiledValidator:PlutusV3.spendingValidator[\n"
   ^ "  VestingDatumV1.VestingDatum;\n" ^ "  claimLogic\n" ^ " ];\n"
   ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
   ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n")

(* ------------------------------------------------------------------ *)
(* M1 verdicts for the locked fixture (kept through M2-M4)            *)
(* ------------------------------------------------------------------ *)

let test_fixture_matrix _ =
  let label = "fixture-matrix" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:"test/family/locked_fc01/family_vesting_claim.karda"
         (read_file locked_fixture_path))
  in
  let good =
    M.context_of_purpose
      ~datum:(Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
      ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000)
      Cabol_kernel.Script_context.Spending
  in
  assert_accept ~label:(label ^ "/spending") arts good;
  let others =
    List.filter_map
      (fun p ->
        if p = Cabol_kernel.Script_context.Spending then None
        else
          Some
            ( M.purpose_name p,
              M.context_of_purpose
                ~datum:
                  (Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
                ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000) p ))
      M.known_purposes
  in
  assert_equal ~msg:(label ^ ": five other purposes") 5 (List.length others);
  assert_reject_matrix ~label arts others;
  assert_reject ~label:(label ^ "/malformed") arts
    (M.malformed_context ~signatories:[ M.fb M.pkh_a ] ())

(* ------------------------------------------------------------------ *)
(* karda eval for locked files                                         *)
(* ------------------------------------------------------------------ *)

let test_eval_classifies_r1 _ =
  match Karda_cli_honesty.classify_route r1_accept_source with
  | Karda_cli_honesty.Teaching_locked _
  | Karda_cli_honesty.Teaching_locked_source _ -> ()
  | Karda_cli_honesty.Unsupported reason ->
      assert_failure ("r1 eval unsupported: " ^ reason)
  | _ -> assert_failure "r1 eval classified to a non-locked route"

let test_eval_classifies_r2 _ =
  match Karda_cli_honesty.classify_route r2_timelock_source with
  | Karda_cli_honesty.Teaching_locked _
  | Karda_cli_honesty.Teaching_locked_source _ -> ()
  | Karda_cli_honesty.Unsupported reason ->
      assert_failure ("r2 eval unsupported: " ^ reason)
  | _ -> assert_failure "r2 eval classified to a non-locked route"

let test_eval_fixture_accepts _ =
  let src = read_file locked_fixture_path in
  let route = Karda_cli_honesty.classify_route src in
  (match route with
   | Karda_cli_honesty.Teaching_locked _
  | Karda_cli_honesty.Teaching_locked_source _ -> ()
   | Karda_cli_honesty.Unsupported reason ->
       assert_failure ("fixture eval unsupported: " ^ reason)
   | _ -> assert_failure "fixture eval classified to a non-locked route");
  let arts =
    artifacts_of ~label:"eval-fixture"
      (compile_auto ~path:"eval-fixture.karda" src)
  in
  let outcome = Karda_cli_honesty.evaluate_artifact route arts in
  assert_bool
    ("eval-fixture: expected accept, got "
    ^ Eval.string_of_outcome outcome)
    (Eval.is_unit_success outcome)

let minting_locked_source =
  "imports:`PlutusV3`VestingDatumV1;\n" ^ "logic:{[tx;policy]\n" ^ "  1b\n"
  ^ " };\n" ^ "c:PlutusV3.mintingValidator[\n"
  ^ "  VestingDatumV1.VestingDatum;\n" ^ "  logic\n" ^ " ];\n"
  ^ "PlutusV3.exportValidator[`c;c];\n"

let test_eval_other_purposes_stay_unsupported _ =
  match Karda_cli_honesty.classify_route minting_locked_source with
  | Karda_cli_honesty.Unsupported _ -> ()
  | _ -> assert_failure "minting eval must stay unsupported in M1"

let run_cli args =
  let stdout_path = Filename.temp_file "karda-ep-m1-" ".stdout" in
  let stderr_path = Filename.temp_file "karda-ep-m1-" ".stderr" in
  let command =
    String.concat " " (List.map Filename.quote (cli :: args))
    ^ " >" ^ Filename.quote stdout_path ^ " 2>" ^ Filename.quote stderr_path
  in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove stdout_path with Sys_error _ -> ());
      (try Sys.remove stderr_path with Sys_error _ -> ()))
    (fun () ->
      let status = Sys.command command in
      let read path =
        let ic = open_in_bin path in
        Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
            really_input_string ic (in_channel_length ic))
      in
      (status, read stdout_path, read stderr_path))

let with_source text f =
  let path = Filename.temp_file "karda-ep-m1-" ".karda" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
          output_string oc text);
      f path)

let test_cli_eval_r1 _ =
  with_source r1_accept_source (fun path ->
      let status, stdout, stderr = run_cli [ "eval"; path ] in
      assert_equal ~msg:("eval r1 exits 0; out=" ^ stdout ^ stderr) 0 status)

let test_cli_eval_fixture _ =
  let status, stdout, stderr = run_cli [ "eval"; locked_fixture_path ] in
  assert_equal ~msg:("eval fixture exits 0; out=" ^ stdout ^ stderr) 0 status

let test_cli_eval_minting_refuses _ =
  with_source minting_locked_source (fun path ->
      let status, stdout, stderr = run_cli [ "eval"; path ] in
      assert_equal ~msg:("eval minting exits 3; out=" ^ stdout ^ stderr) 3
        status)

let suite =
  "ep-karda-m1"
  >::: [ "r1-accept-matrix" >:: test_r1_accept_matrix;
         "r1-reject-matrix" >:: test_r1_reject_matrix;
         "r1-refuses-parameters" >:: test_r1_refuses_parameters;
         "r1-takes-no-datum-type" >:: test_r1_validator_takes_no_datum_type;
         "r1-body-sees-no-context" >:: test_r1_body_sees_no_context;
         "r2-accept-when-unlocked" >:: test_r2_accept_when_unlocked;
         "r2-rejects-nonconstr-script-info" >:: test_r2_rejects_nonconstr_script_info;
         "r2-reject-when-locked" >:: test_r2_reject_when_locked;
         "r2-open-bound-adjusts" >:: test_r2_open_bound_adjusts;
         "r2-reject-infinite-lower" >:: test_r2_reject_infinite_lower;
         "r2-upper-endpoint" >:: test_r2_upper_endpoint;
         "r2-redeemer-is-raw-data" >:: test_r2_redeemer_is_raw_data;
         "r2-member-through-ctx" >:: test_r2_member_through_ctx;
         "r2-mint-view-needs-minting" >:: test_r2_mint_view_needs_minting;
         "r2-policy-takes-exactly-ctx" >:: test_r2_policy_takes_exactly_ctx;
         "r2-unknown-context-key" >:: test_r2_unknown_context_key;
         "r2-scriptinfo-reads-refuse" >:: test_r2_scriptinfo_reads_refuse;
         "r2-redeemer-has-no-subreads" >:: test_r2_redeemer_has_no_subreads;
         "r2-bad-tx-path" >:: test_r2_bad_tx_path;
         "r2-singleton-count-boundary" >:: test_r2_singleton_count_boundary;
         "mixed-combinators-refuse" >:: test_mixed_combinators_refuse;
         "second-combinator-is-named" >:: test_second_combinator_is_named;
         "second-export-is-located" >:: test_second_export_is_located;
         "fixture-matrix" >:: test_fixture_matrix;
         "eval-classifies-r1" >:: test_eval_classifies_r1;
         "eval-classifies-r2" >:: test_eval_classifies_r2;
         "eval-fixture-accepts" >:: test_eval_fixture_accepts;
         "eval-other-purposes-stay-unsupported"
         >:: test_eval_other_purposes_stay_unsupported;
         "cli-eval-r1" >:: test_cli_eval_r1;
         "cli-eval-fixture" >:: test_cli_eval_fixture;
         "cli-eval-minting-refuses" >:: test_cli_eval_minting_refuses ]

let _ = run_test_tt_main suite
