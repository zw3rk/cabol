(* EP-KARDA M2 — lambdas that can be called.

   A user lambda applies with brackets and lowers by static inlining: no
   recursion, no closures, typed where applied. Covered here: the WO check
   (the fixture's two require lines moved into helpers, same verdicts on
   every context), lambdas and types as static arguments, projections with
   an elided argument, prefix application, bare call statements, and the
   refusal of every misuse. Evidence is verdicts on concrete contexts
   through [Surface.compile_auto] plus [Eval_reference]. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3
module M = Ep_karda_purpose
module Purpose = Cabol_kernel.Script_context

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

let assert_verdict ~label ~expect arts ctx =
  let outcome = eval arts ctx in
  let good =
    if expect then Eval.is_unit_success outcome else Eval.is_failure outcome
  in
  assert_bool
    (Printf.sprintf "%s: expected %s, got %s" label
       (if expect then "accept" else "reject")
       (Eval.string_of_outcome outcome))
    good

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

let assert_checks ~label src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Error message ->
      assert_failure (label ^ ": expected check-positive, refused: " ^ message)
  | Ok outcome ->
      assert_bool (label ^ ": artifacts present")
        (Option.is_some outcome.Compile.artifacts)

(* ------------------------------------------------------------------ *)
(* The WO check: requires moved into helpers, fixture verdicts kept   *)
(* ------------------------------------------------------------------ *)

let helpers_source =
  "imports:`PlutusV3`VestingDatumV1;\n"
  ^ "auth:{[who;sigs]\n"
  ^ "  require[\"unauthorized\";who in sigs];\n"
  ^ "  1b\n"
  ^ " };\n"
  ^ "early:{[from;deadline]\n"
  ^ "  require[\"too early\";from>=deadline];\n"
  ^ "  1b\n"
  ^ " };\n"
  ^ "claimLogic:{[tx;datum]\n"
  ^ "  auth[datum`beneficiary;tx`signatories];\n"
  ^ "  early[tx[`validity;`from];datum`deadline];\n"
  ^ "  1b\n"
  ^ " };\n"
  ^ "compiledValidator:PlutusV3.spendingValidator[\n"
  ^ "  VestingDatumV1.VestingDatum;\n"
  ^ "  claimLogic\n"
  ^ " ];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let wo_contexts () =
  let good_datum = M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000 in
  let spending_good =
    ( "spending-good",
      M.context_of_purpose ~datum:(Some good_datum)
        ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000) Purpose.Spending,
      true )
  in
  let spending_signer =
    ( "spending-wrong-signer",
      M.context_of_purpose ~datum:(Some good_datum)
        ~signatories:[ M.fb M.pkh_b ] ~lower:(M.Finite 2000) Purpose.Spending,
      false )
  in
  let spending_early =
    ( "spending-too-early",
      M.context_of_purpose ~datum:(Some good_datum)
        ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 1999) Purpose.Spending,
      false )
  in
  let others =
    List.filter_map
      (fun p ->
        if p = Purpose.Spending then None
        else
          Some
            ( M.purpose_name p,
              M.context_of_purpose ~datum:(Some good_datum)
                ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000) p,
              false ))
      M.known_purposes
  in
  spending_good :: spending_signer :: spending_early :: others
  @ [ ("malformed", M.malformed_context ~signatories:[ M.fb M.pkh_a ] (), false)
    ]

let test_helpers_keep_fixture_verdicts _ =
  let label = "helpers" in
  let arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") helpers_source)
  in
  let fixture_arts =
    artifacts_of ~label:(label ^ "-fixture")
      (compile_auto ~path:"test/family/locked_fc01/family_vesting_claim.karda"
         (read_file locked_fixture_path))
  in
  let contexts = wo_contexts () in
  assert_equal ~msg:(label ^ ": nine contexts") 9 (List.length contexts);
  List.iter
    (fun (name, ctx, expect) ->
      assert_verdict ~label:(label ^ "/" ^ name) ~expect arts ctx;
      assert_verdict ~label:(label ^ "-fixture/" ^ name) ~expect fixture_arts
        ctx)
    contexts

(* ------------------------------------------------------------------ *)
(* Lambdas as static arguments (indirect calls)                        *)
(* ------------------------------------------------------------------ *)

let indirect_source =
  "imports:`PlutusV3`VestingDatumV1;\n"
  ^ "big:{[n]\n"
  ^ "  n>=2000\n"
  ^ " };\n"
  ^ "both:{[f;x]\n"
  ^ "  f[x]&f[x]\n"
  ^ " };\n"
  ^ "claimLogic:{[tx;datum]\n"
  ^ "  ok:both[big;datum`deadline];\n"
  ^ "  require[\"small\";ok];\n"
  ^ "  1b\n"
  ^ " };\n"
  ^ "compiledValidator:PlutusV3.spendingValidator[\n"
  ^ "  VestingDatumV1.VestingDatum;\n"
  ^ "  claimLogic\n"
  ^ " ];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let spending_ctx ~deadline ~signatories ~lower =
  M.context_of_purpose
    ~datum:(Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline))
    ~signatories ~lower:(M.Finite lower) Purpose.Spending

let test_indirect_call _ =
  let label = "indirect" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") indirect_source)
  in
  assert_verdict ~label:(label ^ "/accept") ~expect:true arts
    (spending_ctx ~deadline:2000 ~signatories:[ M.fb M.pkh_a ] ~lower:2000);
  assert_verdict ~label:(label ^ "/reject") ~expect:false arts
    (spending_ctx ~deadline:1999 ~signatories:[ M.fb M.pkh_a ] ~lower:2000)

(* ------------------------------------------------------------------ *)
(* Types as static arguments (resolved, forwarded)                     *)
(* ------------------------------------------------------------------ *)

let type_arg_source =
  "imports:`PlutusV3`VestingDatumV1;\n"
  ^ "use:{[t;x]\n"
  ^ "  x>=2000\n"
  ^ " };\n"
  ^ "mk:{[t;x]\n"
  ^ "  use[t;x]\n"
  ^ " };\n"
  ^ "claimLogic:{[tx;datum]\n"
  ^ "  ok:mk[VestingDatumV1.VestingDatum;datum`deadline];\n"
  ^ "  require[\"small\";ok];\n"
  ^ "  1b\n"
  ^ " };\n"
  ^ "compiledValidator:PlutusV3.spendingValidator[\n"
  ^ "  VestingDatumV1.VestingDatum;\n"
  ^ "  claimLogic\n"
  ^ " ];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_type_arg _ =
  let label = "type-arg" in
  let arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") type_arg_source)
  in
  assert_verdict ~label:(label ^ "/accept") ~expect:true arts
    (spending_ctx ~deadline:2000 ~signatories:[ M.fb M.pkh_a ] ~lower:2000);
  assert_verdict ~label:(label ^ "/reject") ~expect:false arts
    (spending_ctx ~deadline:1999 ~signatories:[ M.fb M.pkh_a ] ~lower:2000)

let test_type_arg_resolves _ =
  let with_arg arg =
    "imports:`PlutusV3`VestingDatumV1;\n"
    ^ "use:{[t;x]\n"
    ^ "  x>=2000\n"
    ^ " };\n"
    ^ "claimLogic:{[tx;datum]\n"
    ^ "  ok:use[" ^ arg ^ ";datum`deadline];\n"
    ^ "  require[\"small\";ok];\n"
    ^ "  1b\n"
    ^ " };\n"
    ^ "compiledValidator:PlutusV3.spendingValidator[\n"
    ^ "  VestingDatumV1.VestingDatum;\n"
    ^ "  claimLogic\n"
    ^ " ];\n"
    ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
  in
  assert_refusal ~label:"type-arg-unknown-type" ~code:"KARD-E2830"
    ~contains:"not declared" (with_arg "VestingDatumV1.Nope");
  assert_refusal ~label:"type-arg-unknown-module" ~code:"KARD-E2810"
    ~contains:"unknown datum module" (with_arg "NoMod.T")

(* ------------------------------------------------------------------ *)
(* Projections with an elided argument                                 *)
(* ------------------------------------------------------------------ *)

let proj_source =
  "imports:`PlutusV3`VestingDatumV1;\n"
  ^ "add:{[a;b]\n"
  ^ "  a+b\n"
  ^ " };\n"
  ^ "claimLogic:{[tx;datum]\n"
  ^ "  p:add[40;];\n"
  ^ "  r:p[2];\n"
  ^ "  require[\"x\";r>=42];\n"
  ^ "  1b\n"
  ^ " };\n"
  ^ "compiledValidator:PlutusV3.spendingValidator[\n"
  ^ "  VestingDatumV1.VestingDatum;\n"
  ^ "  claimLogic\n"
  ^ " ];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_projection _ =
  let label = "proj" in
  let arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") proj_source)
  in
  assert_verdict ~label:(label ^ "/accept") ~expect:true arts
    (spending_ctx ~deadline:2000 ~signatories:[ M.fb M.pkh_a ] ~lower:2000);
  let reject_source =
    "imports:`PlutusV3`VestingDatumV1;\n"
    ^ "add:{[a;b]\n"
    ^ "  a+b\n"
    ^ " };\n"
    ^ "claimLogic:{[tx;datum]\n"
    ^ "  p:add[40;];\n"
    ^ "  r:p[2];\n"
    ^ "  require[\"x\";r>=43];\n"
    ^ "  1b\n"
    ^ " };\n"
    ^ "compiledValidator:PlutusV3.spendingValidator[\n"
    ^ "  VestingDatumV1.VestingDatum;\n"
    ^ "  claimLogic\n"
    ^ " ];\n"
    ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
  in
  let arts2 =
    artifacts_of ~label:(label ^ "-reject")
      (compile_auto ~path:(label ^ "-reject.karda") reject_source)
  in
  assert_verdict ~label:(label ^ "/reject") ~expect:false arts2
    (spending_ctx ~deadline:2000 ~signatories:[ M.fb M.pkh_a ] ~lower:2000)

let test_projection_through_call _ =
  (* A projection returned from a helper call, completed by the caller. *)
  let label = "proj-call" in
  let src =
    "imports:`PlutusV3`VestingDatumV1;\n"
    ^ "add:{[a;b]\n"
    ^ "  a+b\n"
    ^ " };\n"
    ^ "mk:{[x]\n"
    ^ "  add[x;]\n"
    ^ " };\n"
    ^ "claimLogic:{[tx;datum]\n"
    ^ "  p:mk[40];\n"
    ^ "  r:p[2];\n"
    ^ "  require[\"x\";r>=42];\n"
    ^ "  1b\n"
    ^ " };\n"
    ^ "compiledValidator:PlutusV3.spendingValidator[\n"
    ^ "  VestingDatumV1.VestingDatum;\n"
    ^ "  claimLogic\n"
    ^ " ];\n"
    ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
  in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src) in
  assert_verdict ~label:(label ^ "/accept") ~expect:true arts
    (spending_ctx ~deadline:2000 ~signatories:[ M.fb M.pkh_a ] ~lower:2000)

let test_projection_misuse _ =
  let with_body body =
    "imports:`PlutusV3`VestingDatumV1;\n"
    ^ "add:{[a;b]\n"
    ^ "  a+b\n"
    ^ " };\n"
    ^ "claimLogic:{[tx;datum]\n"
    ^ body
    ^ " };\n"
    ^ "compiledValidator:PlutusV3.spendingValidator[\n"
    ^ "  VestingDatumV1.VestingDatum;\n"
    ^ "  claimLogic\n"
    ^ " ];\n"
    ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
  in
  (* Elision must leave at least one parameter open. *)
  assert_refusal ~label:"proj-no-open" ~code:"KARD-E2905" ~contains:"open"
    (with_body "  p:add[1;2;];\n  1b\n");
  (* A projection is not data: it cannot be required. *)
  assert_refusal ~label:"proj-not-bool" ~code:"KARD-E2822"
    ~contains:"scalar Boolean" (with_body "  require[\"x\";add[1;]];\n  1b\n")

(* ------------------------------------------------------------------ *)
(* Prefix application                                                  *)
(* ------------------------------------------------------------------ *)

let prefix_source =
  "imports:`PlutusV3`VestingDatumV1;\n"
  ^ "isZero:{[n]\n"
  ^ "  n=0\n"
  ^ " };\n"
  ^ "claimLogic:{[tx;datum]\n"
  ^ "  require[\"not zero\";isZero datum`deadline];\n"
  ^ "  1b\n"
  ^ " };\n"
  ^ "compiledValidator:PlutusV3.spendingValidator[\n"
  ^ "  VestingDatumV1.VestingDatum;\n"
  ^ "  claimLogic\n"
  ^ " ];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_prefix _ =
  let label = "prefix" in
  let arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") prefix_source)
  in
  assert_verdict ~label:(label ^ "/accept") ~expect:true arts
    (spending_ctx ~deadline:0 ~signatories:[ M.fb M.pkh_a ] ~lower:2000);
  assert_verdict ~label:(label ^ "/reject") ~expect:false arts
    (spending_ctx ~deadline:2000 ~signatories:[ M.fb M.pkh_a ] ~lower:2000)

let test_prefix_not_a_function _ =
  assert_refusal_at ~label:"prefix-data" ~code:"KARD-E2905" ~line:4
    ("imports:`PlutusV3`VestingDatumV1;\n"
   ^ "claimLogic:{[tx;datum]\n"
   ^ "  x:5;\n"
   ^ "  require[\"a\";x 1];\n"
   ^ "  1b\n"
   ^ " };\n"
   ^ "compiledValidator:PlutusV3.spendingValidator[\n"
   ^ "  VestingDatumV1.VestingDatum;\n"
   ^ "  claimLogic\n"
   ^ " ];\n"
   ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n")

(* ------------------------------------------------------------------ *)
(* Call refusals                                                       *)
(* ------------------------------------------------------------------ *)

let call_body_src body =
  "imports:`PlutusV3`VestingDatumV1;\n"
  ^ "auth:{[who;sigs]\n"
  ^ "  require[\"unauthorized\";who in sigs];\n"
  ^ "  1b\n"
  ^ " };\n"
  ^ "claimLogic:{[tx;datum]\n"
  ^ body
  ^ " };\n"
  ^ "compiledValidator:PlutusV3.spendingValidator[\n"
  ^ "  VestingDatumV1.VestingDatum;\n"
  ^ "  claimLogic\n"
  ^ " ];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_unknown_callee _ =
  assert_refusal_at ~label:"call-unknown" ~code:"KARD-E2905" ~line:7
    (call_body_src "  require[\"x\";ghost[1]];\n  1b\n")

let test_call_arity _ =
  assert_refusal ~label:"call-arity" ~code:"KARD-E2905" ~contains:"takes 2"
    (call_body_src "  auth[datum`beneficiary];\n  1b\n")

let test_call_recursion _ =
  let direct =
    "imports:`PlutusV3`VestingDatumV1;\n"
    ^ "f:{[x]\n"
    ^ "  f[x];\n"
    ^ "  1b\n"
    ^ " };\n"
    ^ "claimLogic:{[tx;datum]\n"
    ^ "  f[1];\n"
    ^ "  1b\n"
    ^ " };\n"
    ^ "compiledValidator:PlutusV3.spendingValidator[\n"
    ^ "  VestingDatumV1.VestingDatum;\n"
    ^ "  claimLogic\n"
    ^ " ];\n"
    ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
  in
  assert_refusal ~label:"call-rec-direct" ~code:"KARD-E2905"
    ~contains:"recursive" direct;
  let mutual =
    "imports:`PlutusV3`VestingDatumV1;\n"
    ^ "f:{[x]\n"
    ^ "  g[x];\n"
    ^ "  1b\n"
    ^ " };\n"
    ^ "g:{[x]\n"
    ^ "  f[x];\n"
    ^ "  1b\n"
    ^ " };\n"
    ^ "claimLogic:{[tx;datum]\n"
    ^ "  f[1];\n"
    ^ "  1b\n"
    ^ " };\n"
    ^ "compiledValidator:PlutusV3.spendingValidator[\n"
    ^ "  VestingDatumV1.VestingDatum;\n"
    ^ "  claimLogic\n"
    ^ " ];\n"
    ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
  in
  assert_refusal ~label:"call-rec-mutual" ~code:"KARD-E2905"
    ~contains:"recursive" mutual

let test_call_structural_arg _ =
  (* The checked tx value cannot be passed as data. *)
  assert_refusal ~label:"call-tx-arg" ~code:"KARD-E2905" ~contains:"checked"
    (call_body_src "  auth[tx;tx`signatories];\n  1b\n")

(* ------------------------------------------------------------------ *)
(* Unapplied helpers stay name-checked only                            *)
(* ------------------------------------------------------------------ *)

let test_unapplied_helper_untyped _ =
  (* [bad] would fail type checking (require of a non-Boolean), but it is
     never applied, so the program checks green. *)
  assert_checks ~label:"unapplied"
    ("imports:`PlutusV3`VestingDatumV1;\n"
   ^ "bad:{[x]\n"
   ^ "  require[\"m\";x];\n"
   ^ "  1b\n"
   ^ " };\n"
   ^ "claimLogic:{[tx;datum]\n"
   ^ "  1b\n"
   ^ " };\n"
   ^ "compiledValidator:PlutusV3.spendingValidator[\n"
   ^ "  VestingDatumV1.VestingDatum;\n"
   ^ "  claimLogic\n"
   ^ " ];\n"
   ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n")

let test_applied_helper_typed _ =
  (* Applied, the same helper is typed where applied — and refused. *)
  assert_refusal ~label:"applied-typed" ~code:"KARD-E2822"
    ~contains:"scalar Boolean"
    ("imports:`PlutusV3`VestingDatumV1;\n"
   ^ "bad:{[x]\n"
   ^ "  require[\"m\";x];\n"
   ^ "  1b\n"
   ^ " };\n"
   ^ "claimLogic:{[tx;datum]\n"
   ^ "  bad[7];\n"
   ^ "  1b\n"
   ^ " };\n"
   ^ "compiledValidator:PlutusV3.spendingValidator[\n"
   ^ "  VestingDatumV1.VestingDatum;\n"
   ^ "  claimLogic\n"
   ^ " ];\n"
   ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n")

(* ------------------------------------------------------------------ *)
(* Bare expression statements                                          *)
(* ------------------------------------------------------------------ *)

let test_bare_value_statement _ =
  (* A bare value statement evaluates for effects and is discarded. *)
  assert_checks ~label:"bare-value"
    ("imports:`PlutusV3`VestingDatumV1;\n"
   ^ "claimLogic:{[tx;datum]\n"
   ^ "  1b;\n"
   ^ "  1b\n"
   ^ " };\n"
   ^ "compiledValidator:PlutusV3.spendingValidator[\n"
   ^ "  VestingDatumV1.VestingDatum;\n"
   ^ "  claimLogic\n"
   ^ " ];\n"
   ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n")

let suite =
  "ep-karda-m2"
  >::: [ "helpers-keep-fixture-verdicts" >:: test_helpers_keep_fixture_verdicts;
         "indirect-call" >:: test_indirect_call;
         "type-arg" >:: test_type_arg;
         "type-arg-resolves" >:: test_type_arg_resolves;
         "projection" >:: test_projection;
         "projection-through-call" >:: test_projection_through_call;
         "projection-misuse" >:: test_projection_misuse;
         "prefix" >:: test_prefix;
         "prefix-not-a-function" >:: test_prefix_not_a_function;
         "unknown-callee" >:: test_unknown_callee;
         "call-arity" >:: test_call_arity;
         "call-recursion" >:: test_call_recursion;
         "call-structural-arg" >:: test_call_structural_arg;
         "unapplied-helper-untyped" >:: test_unapplied_helper_untyped;
         "applied-helper-typed" >:: test_applied_helper_typed;
         "bare-value-statement" >:: test_bare_value_statement ]

let _ = run_test_tt_main suite
