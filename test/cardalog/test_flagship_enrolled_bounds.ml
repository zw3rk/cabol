(** T7/T2 — --flagship FC01/FC03/FC05 read the whole list.

    A transaction is never rejected for the length of an output or
    signatory list. The needed element in position 9 accepts. Absence
    of the payment or signer still rejects. Limit removal, 2026-10-14. *)

open OUnit2

module Tooling = Cabol_cardalog.Cardalog_tooling
module Fc01_plan = Cabol_cardalog.Fc01_live_plan
module Fc01_cps = Cabol_cardalog.Fc01_live_cps
module Fc03_plan = Cabol_cardalog.Fc03_live_plan
module Fc03_cps = Cabol_cardalog.Fc03_live_cps
module Fc05_plan = Cabol_cardalog.Fc05_dispatch_plan
module Fc05_cps = Cabol_cardalog.Fc05_dispatch_cps
module Fc05_cancel_plan = Cabol_cardalog.Fc05_cancel_plan
module E = Cabol_backend.Eval_reference
module F = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module Layout = Cabol_kernel.Script_context.Layout

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let write path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents)

let with_temp_source source f =
  let path = Filename.temp_file "cardalog-flagship-" ".clog" in
  write path source;
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () -> f path)

let compile_flagship flagship source =
  with_temp_source source (fun path ->
      match Tooling.compile_flagship ~input_file:path flagship with
      | Ok artifact -> artifact
      | Error message -> assert_failure message)

let check label expected outcome =
  assert_bool
    (label ^ ": " ^ E.string_of_outcome outcome)
    (if expected then E.is_unit_success outcome else E.is_failure outcome)

let list = function
  | U.DataList values -> values
  | _ -> assert_failure "ledger list"

let tx_field index = function
  | U.Constr (_, [ U.Constr (_, fields); _; _ ]) -> List.nth fields index
  | _ -> assert_failure "canonical ScriptContext"

let replace_at index value fields =
  List.mapi (fun i old -> if i = index then value else old) fields

let with_tx_field index value = function
  | U.Constr (tag, [ U.Constr (tx_tag, fields); redeemer; info ]) ->
      U.Constr (tag, [ U.Constr (tx_tag, replace_at index value fields); redeemer; info ])
  | _ -> assert_failure "canonical ScriptContext"

let set_list field_index values data =
  with_tx_field field_index (U.DataList values) data

let late n ~required ~filler =
  let extra = n - List.length required in
  assert_bool "late padding is non-negative" (extra >= 0);
  List.init extra (fun _ -> filler) @ required

let fc01_plan () =
  match Fc01_plan.build () with
  | Ok plan -> plan
  | Error error -> assert_failure (Fc01_plan.format_error error)

let fc01_compiled () =
  match Fc01_cps.compile (fc01_plan ()) with
  | Ok compiled -> compiled
  | Error error -> assert_failure (Fc01_cps.format_error error)

let fc03_plan () =
  match Fc03_plan.build () with
  | Ok plan -> plan
  | Error error -> assert_failure (Fc03_plan.format_error error)

let fc03_compiled () =
  match Fc03_cps.compile (fc03_plan ()) with
  | Ok compiled -> compiled
  | Error error -> assert_failure (Fc03_cps.format_error error)

let fc05_plan () =
  match Fc05_plan.build () with
  | Ok plan -> plan
  | Error error -> assert_failure (Fc05_plan.format_error error)

let fc05_compiled () =
  match Fc05_cps.compile (fc05_plan ()) with
  | Ok compiled -> compiled
  | Error error -> assert_failure (Fc05_cps.format_error error)

let fc01_base =
  F.to_script_context_data ~signatories:[]
    ~output_addrs:[ ("other", 9); (Fc01_plan.beneficiary_key, 2); (Fc01_plan.beneficiary_key, 3) ]
    ~validity_lower:100
    (F.Spending
       {
         tx_id = "tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 100;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = Fc01_plan.beneficiary_key;
       })

let fc03_base =
  F.to_script_context_data ~signatories:[ Fc03_plan.padded_key "alice"; Fc03_plan.padded_key "bob" ]
    ~output_addrs:[] ~validity_lower:100
    (F.Spending
       {
         tx_id = "tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 100;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = Fc01_plan.beneficiary_key;
       })

let fc05_claim_base =
  F.to_script_context_data ~signatories:[ Fc01_plan.beneficiary_key ]
    ~output_addrs:[ (Fc01_plan.beneficiary_key, 2); (Fc01_plan.beneficiary_key, 3) ] ~validity_lower:100
    (F.Spending
       {
         tx_id = "tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 100;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = Fc01_plan.beneficiary_key;
       })

let fc05_cancel_base =
  F.to_script_context_data ~signatories:[ Fc05_cancel_plan.custodian_key ] ~output_addrs:[]
    ~validity_lower:0
    (F.Spending
       {
         tx_id = "tx";
         out_index = 0;
         redeemer_int = 1;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = Fc01_plan.beneficiary_key;
       })

let filler_output =
  F.data_teaching_txout ~address:"pad" ~lovelace:0 ()

let filler_signer = U.B (Bytes.make 28 '\238')

let output_values data = list (tx_field Layout.TxInfo.outputs data)
let signer_values data = list (tx_field Layout.TxInfo.signatories data)

let with_outputs data values =
  set_list Layout.TxInfo.outputs values data

let with_signers data values =
  set_list Layout.TxInfo.signatories values data

let test_fc01_flagship_output_bounds _ =
  let artifact = compile_flagship Tooling.Fc01 Fc01_plan.canonical_source in
  let compiled = fc01_compiled () in
  assert_equal ~msg:"--flagship fc01 matches live CPS compact"
    (Fc01_cps.artifacts compiled).compact_uplc artifact.compact_uplc;
  assert_bool "limit removal: FC01 has no output-length reject"
    (not (contains (Fc01_cps.program_text compiled) "FC01 output bound exceeded"));
  let required = output_values fc01_base in
  check "FC01 O8 needed last" true
    (Fc01_cps.evaluate compiled
       (with_outputs fc01_base (late 8 ~required ~filler:filler_output)));
  check "FC01 O9 needed last" true
    (Fc01_cps.evaluate compiled
       (with_outputs fc01_base (late 9 ~required ~filler:filler_output)));
  check "FC01 O9 early success" true
    (Fc01_cps.evaluate compiled
       (with_outputs fc01_base
          (required
          @ List.init (9 - List.length required) (fun _ -> filler_output))));
  check "FC01 payment absent" false
    (Fc01_cps.evaluate compiled
       (with_outputs fc01_base (List.init 9 (fun _ -> filler_output))))

let test_fc03_flagship_signer_bounds _ =
  let artifact = compile_flagship Tooling.Fc03 Fc03_plan.canonical_source in
  let compiled = fc03_compiled () in
  assert_equal ~msg:"--flagship fc03 matches live CPS compact"
    (Fc03_cps.artifacts compiled).compact_uplc artifact.compact_uplc;
  assert_bool "limit removal: FC03 has no signatory-length reject"
    (not (contains (Fc03_cps.program_text compiled) "FC03 signatory bound exceeded"));
  let required = signer_values fc03_base in
  check "FC03 S8 needed last" true
    (Fc03_cps.evaluate compiled
       (with_signers fc03_base (late 8 ~required ~filler:filler_signer)));
  check "FC03 S9 needed last" true
    (Fc03_cps.evaluate compiled
       (with_signers fc03_base (late 9 ~required ~filler:filler_signer)));
  check "FC03 S9 early success" true
    (Fc03_cps.evaluate compiled
       (with_signers fc03_base
          (required
          @ List.init (9 - List.length required) (fun _ -> filler_signer))));
  check "FC03 one authorized rejects" false
    (Fc03_cps.evaluate compiled
       (with_signers fc03_base [ List.hd required; filler_signer ]))

let test_fc05_flagship_output_and_signer_bounds _ =
  let artifact = compile_flagship Tooling.Fc05 Fc05_plan.canonical_source in
  let compiled = fc05_compiled () in
  assert_equal ~msg:"--flagship fc05 matches live CPS compact"
    (Fc05_cps.artifacts compiled).compact_uplc artifact.compact_uplc;
  let program = Fc05_cps.program_text compiled in
  assert_bool "limit removal: FC05 has no output-length reject"
    (not (contains program "C5 output bound exceeded"));
  assert_bool "limit removal: FC05 has no claim signatory-length reject"
    (not (contains program "C5 signatories exceed enrolled bound"));
  assert_bool "limit removal: FC05 has no cancel signatory-length reject"
    (not (contains program "FC05 cancel signatories exceed enrolled bound"));
  let required_outputs = output_values fc05_claim_base in
  check "FC05 claim O8 needed last" true
    (Fc05_cps.evaluate compiled
       (with_outputs fc05_claim_base
          (late 8 ~required:required_outputs ~filler:filler_output)));
  check "FC05 claim O9 needed last" true
    (Fc05_cps.evaluate compiled
       (with_outputs fc05_claim_base
          (late 9 ~required:required_outputs ~filler:filler_output)));
  check "FC05 claim O9 early success" true
    (Fc05_cps.evaluate compiled
       (with_outputs fc05_claim_base
          (required_outputs
          @ List.init
              (9 - List.length required_outputs)
              (fun _ -> filler_output))));
  let required_signers = signer_values fc05_claim_base in
  check "FC05 claim S8 needed last" true
    (Fc05_cps.evaluate compiled
       (with_signers fc05_claim_base
          (late 8 ~required:required_signers ~filler:filler_signer)));
  check "FC05 claim S9 needed last" true
    (Fc05_cps.evaluate compiled
       (with_signers fc05_claim_base
          (late 9 ~required:required_signers ~filler:filler_signer)));
  check "FC05 claim S9 early success" true
    (Fc05_cps.evaluate compiled
       (with_signers fc05_claim_base
          (required_signers
          @ List.init
              (9 - List.length required_signers)
              (fun _ -> filler_signer))));
  let cancel_signers = signer_values fc05_cancel_base in
  check "FC05 cancel S8 needed last" true
    (Fc05_cps.evaluate compiled
       (with_signers fc05_cancel_base
          (late 8 ~required:cancel_signers ~filler:filler_signer)));
  check "FC05 cancel S9 needed last" true
    (Fc05_cps.evaluate compiled
       (with_signers fc05_cancel_base
          (late 9 ~required:cancel_signers ~filler:filler_signer)));
  check "FC05 cancel nine outputs are not inspected" true
    (Fc05_cps.evaluate compiled
       (with_outputs fc05_cancel_base (List.init 9 (fun _ -> filler_output))))

let () =
  run_test_tt_main
    ("flagship enrolled bounds"
    >::: [
           "fc01 O8/O9" >:: test_fc01_flagship_output_bounds;
           "fc03 S8/S9" >:: test_fc03_flagship_signer_bounds;
           "fc05 O8/O9 S8/S9" >:: test_fc05_flagship_output_and_signer_bounds;
         ])
