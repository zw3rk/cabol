(* EP-KARDA M4 — the PlutusV3 adapter in Karda.

   Step 1: the design's strictness (AUTH:932-936) — [cast[ScriptContext]]
   checks context tag 0 with exactly three fields and TxInfo tag 0 with
   arity 16; the spending script info has exactly 2 fields; Just has
   exactly one field. Each probe is a verdict on a concrete context
   through [Surface.compile_auto] plus [Eval_reference]. Later steps
   append the library, view and adapter sections to this suite. *)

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

(* ------------------------------------------------------------------ *)
(* Strictness contexts (AUTH:932-936)                                  *)
(* ------------------------------------------------------------------ *)

let fields_of = function
  | U.Constr (_, fields) -> fields
  | _ -> assert_failure "not a Constr"

let good_datum = M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000

let good_spending_ctx =
  M.context_of_purpose ~datum:(Some good_datum)
    ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000) Purpose.Spending

let txinfo_of_ctx ctx =
  match fields_of ctx with [ tx; _; _ ] -> tx | _ -> assert_failure "ctx arity"

let redeemer_of_ctx ctx =
  match fields_of ctx with [ _; r; _ ] -> r | _ -> assert_failure "ctx arity"

let si_of_ctx ctx =
  match fields_of ctx with [ _; _; si ] -> si | _ -> assert_failure "ctx arity"

let txfields_of_ctx ctx = fields_of (txinfo_of_ctx ctx)

let with_txinfo ctx txinfo =
  U.Constr (Z.of_int P.ScriptContext.constr_tag,
    [ txinfo; redeemer_of_ctx ctx; si_of_ctx ctx ])

let with_script_info ctx si =
  U.Constr (Z.of_int P.ScriptContext.constr_tag,
    [ txinfo_of_ctx ctx; redeemer_of_ctx ctx; si ])

let spending_ref = U.Constr (Z.zero, [ M.b "in_tx"; M.i 0 ])

let test_fixture_accepts_wellformed _ =
  let label = "strict-good" in
  let path = "test/family/locked_fc01/family_vesting_claim.karda" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path (read_file (Filename.concat karda_project_root path)))
  in
  assert_accept ~label arts good_spending_ctx

let fixture_arts =
  lazy
    (let path = "test/family/locked_fc01/family_vesting_claim.karda" in
     artifacts_of ~label:"strict-fixture"
       (compile_auto ~path (read_file (Filename.concat karda_project_root path))))

let test_context_arity_4_rejects _ =
  let ctx =
    U.Constr (Z.of_int P.ScriptContext.constr_tag,
      [ txinfo_of_ctx good_spending_ctx; redeemer_of_ctx good_spending_ctx;
        si_of_ctx good_spending_ctx; M.i 0 ])
  in
  assert_reject ~label:"ctx-4" (Lazy.force fixture_arts) ctx

let test_context_arity_2_rejects _ =
  let ctx =
    U.Constr (Z.of_int P.ScriptContext.constr_tag,
      [ txinfo_of_ctx good_spending_ctx; redeemer_of_ctx good_spending_ctx ])
  in
  assert_reject ~label:"ctx-2" (Lazy.force fixture_arts) ctx

let test_txinfo_tag_rejects _ =
  let ctx =
    with_txinfo good_spending_ctx
      (U.Constr (Z.of_int 5, txfields_of_ctx good_spending_ctx))
  in
  assert_reject ~label:"tx-tag" (Lazy.force fixture_arts) ctx

let test_txinfo_arity_15_rejects _ =
  let fields = txfields_of_ctx good_spending_ctx in
  let rec take n acc = function
    | [] -> List.rev acc
    | x :: rest -> if n = 0 then List.rev acc else take (n - 1) (x :: acc) rest
  in
  let ctx =
    with_txinfo good_spending_ctx
      (U.Constr (Z.of_int P.TxInfo.constr_tag, take 15 [] fields))
  in
  assert_reject ~label:"tx-15" (Lazy.force fixture_arts) ctx

let test_txinfo_arity_17_rejects _ =
  let ctx =
    with_txinfo good_spending_ctx
      (U.Constr (Z.of_int P.TxInfo.constr_tag,
        txfields_of_ctx good_spending_ctx @ [ M.i 0 ]))
  in
  assert_reject ~label:"tx-17" (Lazy.force fixture_arts) ctx

let test_spending_arity_3_rejects _ =
  let ctx =
    with_script_info good_spending_ctx
      (U.Constr (Z.of_int P.ScriptInfo.spending_tag,
        [ spending_ref; M.just good_datum; M.i 0 ]))
  in
  assert_reject ~label:"si-3" (Lazy.force fixture_arts) ctx

let test_spending_arity_1_rejects _ =
  let ctx =
    with_script_info good_spending_ctx
      (U.Constr (Z.of_int P.ScriptInfo.spending_tag, [ spending_ref ]))
  in
  assert_reject ~label:"si-1" (Lazy.force fixture_arts) ctx

let test_just_arity_2_rejects _ =
  let ctx =
    with_script_info good_spending_ctx
      (U.Constr (Z.of_int P.ScriptInfo.spending_tag,
        [ spending_ref; U.Constr (Z.of_int P.Maybe.just_tag, [ good_datum; M.i 0 ]) ]))
  in
  assert_reject ~label:"just-2" (Lazy.force fixture_arts) ctx

let test_just_arity_0_rejects _ =
  let ctx =
    with_script_info good_spending_ctx
      (U.Constr (Z.of_int P.ScriptInfo.spending_tag,
        [ spending_ref; U.Constr (Z.of_int P.Maybe.just_tag, []) ]))
  in
  assert_reject ~label:"just-0" (Lazy.force fixture_arts) ctx

(* R1 decodes nothing: strictness must not touch it. *)

let r1_accept_source =
  "imports:`PlutusV3;\n\
   alwaysAccept:{[] 1b};\n\
   compiledValidator:PlutusV3.validator[alwaysAccept];\n\
   PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_r1_ignores_4field_context _ =
  let label = "strict-r1" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") r1_accept_source)
  in
  let ctx =
    U.Constr (Z.of_int P.ScriptContext.constr_tag,
      [ txinfo_of_ctx good_spending_ctx; redeemer_of_ctx good_spending_ctx;
        si_of_ctx good_spending_ctx; M.i 0 ])
  in
  assert_accept ~label arts ctx

(* R2 shares the context decode: the 4-field context rejects there too. *)

let r2_timelock_source =
  "imports:`PlutusV3;\n" ^ "timeLock:{[ctx]\n"
  ^ "  require[\"too early\";ctx[`tx;`validity;`from]>=1790000000];\n" ^ "  1b\n"
  ^ " };\n" ^ "compiledValidator:PlutusV3.anyValidator[timeLock];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_r2_rejects_4field_context _ =
  let label = "strict-r2" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") r2_timelock_source)
  in
  let unlocked =
    M.context_of_purpose ~lower:(M.Finite 1790000000) Purpose.Minting
  in
  assert_accept ~label:(label ^ "/wellformed") arts unlocked;
  let ctx =
    U.Constr (Z.of_int P.ScriptContext.constr_tag,
      [ txinfo_of_ctx unlocked; redeemer_of_ctx unlocked; si_of_ctx unlocked;
        M.i 0 ])
  in
  assert_reject ~label:(label ^ "/4field") arts ctx

let suite =
  "ep-karda-m4"
  >::: [ "fixture-accepts-wellformed" >:: test_fixture_accepts_wellformed;
         "context-arity-4-rejects" >:: test_context_arity_4_rejects;
         "context-arity-2-rejects" >:: test_context_arity_2_rejects;
         "txinfo-tag-rejects" >:: test_txinfo_tag_rejects;
         "txinfo-arity-15-rejects" >:: test_txinfo_arity_15_rejects;
         "txinfo-arity-17-rejects" >:: test_txinfo_arity_17_rejects;
         "spending-arity-3-rejects" >:: test_spending_arity_3_rejects;
         "spending-arity-1-rejects" >:: test_spending_arity_1_rejects;
         "just-arity-2-rejects" >:: test_just_arity_2_rejects;
         "just-arity-0-rejects" >:: test_just_arity_0_rejects;
         "r1-ignores-4field-context" >:: test_r1_ignores_4field_context;
         "r2-rejects-4field-context" >:: test_r2_rejects_4field_context ]

let _ = run_test_tt_main suite
