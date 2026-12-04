(** T7/T2 — enrolled FC01/FC03/FC05 read the whole list (locked).

    Lane 94 r25 (ADDENDUM 12(3)(7)): the [--flagship] route is retired.
    A transaction is never rejected for the length of an output or
    signatory list. The needed element in position 9 accepts. Absence
    of the needed signer, an early validity bound, or a funding
    shortfall still rejects. The enrolled locked ports lower through
    [Locked_lower]; the O8/O9/S8/S9 length-indifference matrices run on
    the locked artifacts through [Eval_reference] on re-grounded
    contexts (locked keys, locked datum and redeemer shapes). CPS-text
    assertions go with the retired route. *)

open OUnit2

module E = Cabol_backend.Eval_reference
module F = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module Layout = Cabol_kernel.Script_context.Layout

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then
      directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let compile_locked_enrolled ~label relative =
  let path = Filename.concat project_root relative in
  let source = read_file path in
  match Cabol_cardalog.Locked_lower.compile ~filename:path source with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s locked refuse %s: %s" label error.code
           error.message)
  | Ok lowered -> (
      match lowered.Cabol_cardalog.Locked_lower.outcome.Cabol_backend.Compile.artifacts with
      | Some arts -> arts
      | None ->
          assert_failure (label ^ ": locked lowering produced no artifacts"))

let locked_eval arts data = E.evaluate_validator_with_data arts data

(* Frozen family credentials (c32.credentials), mirroring
   test_fc05_fc06_family.ml: the locked ports enroll these keys, so
   vectors sign with key bytes, never teaching atoms. *)
let hex_bytes hex =
  let n = String.length hex in
  if n mod 2 <> 0 then assert_failure ("odd hex literal: " ^ hex);
  Bytes.init (n / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub hex (i * 2) 2)))
  |> Bytes.to_string

let frozen_ben =
  hex_bytes "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let frozen_cust =
  hex_bytes "08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4"

let frozen_a1 =
  hex_bytes "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let frozen_a2 =
  hex_bytes "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"

let frozen_a3 =
  hex_bytes "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"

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

let filler_output =
  F.data_teaching_txout ~address:"pad" ~lovelace:0 ()

let filler_signer = U.B (Bytes.make 28 '\238')

let output_values data = list (tx_field Layout.TxInfo.outputs data)
let signer_values data = list (tx_field Layout.TxInfo.signatories data)

let with_outputs data values =
  set_list Layout.TxInfo.outputs values data

let with_signers data values =
  set_list Layout.TxInfo.signatories values data

(* FC01 locked vesting claim bases: the datum beneficiary signs and
   the validity lower bound clears the datum deadline; outputs are
   uninspected, so O8/O9 pin pure length indifference. *)
let fc01_locked_base =
  F.to_script_context_data ~signatories:[ frozen_ben ]
    ~output_addrs:[ ("other", 9); (frozen_ben, 2); (frozen_ben, 3) ]
    ~validity_lower:1000
    (F.Spending
       {
         tx_id = "tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 1000;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = frozen_ben;
       })

let fc01_locked_early_base =
  F.to_script_context_data ~signatories:[ frozen_ben ]
    ~output_addrs:[ ("other", 9); (frozen_ben, 2); (frozen_ben, 3) ]
    ~validity_lower:999
    (F.Spending
       {
         tx_id = "tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 1000;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = frozen_ben;
       })

(* FC03 locked threshold bases: two of the three frozen keys sign; the
   head ignores datum and redeemer. *)
let fc03_locked_base =
  F.to_script_context_data ~signatories:[ frozen_a1; frozen_a2 ]
    ~output_addrs:[] ~validity_lower:0
    (F.Spending
       {
         tx_id = "tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = frozen_a1;
       })

(* FC05 locked dispatch: vault datum (beneficiary, custodian, deadline,
   minimum) plus Constr redeemers; claim needs paid >= minimum with the
   beneficiary signing and validity clearing the deadline, cancel needs
   the custodian. Mirrors test_fc05_fc06_family.ml. *)
let vault_datum ~ben ~cust ~deadline ~minimum =
  U.Constr
    ( Z.zero,
      [ U.B (Bytes.of_string ben);
        U.B (Bytes.of_string cust);
        U.I (Z.of_int deadline);
        U.I (Z.of_int minimum) ] )

let spending_script_info datum =
  U.Constr
    ( Z.of_int Cabol_common.Plutus_v3.ScriptInfo.spending_tag,
      [ U.Constr
          (Z.zero, [ U.B (Bytes.of_string (String.make 32 't')); U.I Z.zero ]);
        U.Constr (Z.of_int Cabol_common.Plutus_v3.Maybe.just_tag, [ datum ]) ] )

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext"

let claim_redeemer = U.Constr (Z.zero, [])

let cancel_redeemer = U.Constr (Z.one, [])

let fc05_locked_context ~redeemer ~signatories ~outputs ~lower =
  let base =
    F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
      (F.Spending
         { tx_id = "tx"; out_index = 0; redeemer_int = 0;
           deadline_posix_ms = lower; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = frozen_ben })
  in
  let outs =
    List.map
      (fun (pkh, lovelace) -> F.data_teaching_txout ~address:pkh ~lovelace ())
      outputs
  in
  with_outputs base outs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:
         (spending_script_info
            (vault_datum ~ben:frozen_ben ~cust:frozen_cust ~deadline:1000
               ~minimum:40))

let fc05_claim_locked_base =
  fc05_locked_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
    ~outputs:[ (frozen_ben, 20); (frozen_ben, 25) ] ~lower:1000

let fc05_claim_locked_short_base =
  fc05_locked_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
    ~outputs:[ (frozen_ben, 20) ] ~lower:1000

let fc05_claim_locked_early_base =
  fc05_locked_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
    ~outputs:[ (frozen_ben, 20); (frozen_ben, 25) ] ~lower:999

let fc05_cancel_locked_base =
  fc05_locked_context ~redeemer:cancel_redeemer
    ~signatories:[ frozen_cust ] ~outputs:[] ~lower:0

let assert_nonempty_uplc ~label arts =
  assert_bool (label ^ ": locked lowering emits nonempty UPLC")
    (String.length arts.Cabol_backend.Backend_artifacts.uplc_text > 0)

let test_fc01_flagship_output_bounds _ =
  let arts =
    compile_locked_enrolled ~label:"fc01"
      "examples/family/contracts/FC01-vesting/cardalog/claim.clog"
  in
  assert_nonempty_uplc ~label:"fc01" arts;
  let required = output_values fc01_locked_base in
  check "FC01 O8 needed last" true
    (locked_eval arts
       (with_outputs fc01_locked_base (late 8 ~required ~filler:filler_output)));
  check "FC01 O9 needed last" true
    (locked_eval arts
       (with_outputs fc01_locked_base (late 9 ~required ~filler:filler_output)));
  check "FC01 O9 early success" true
    (locked_eval arts
       (with_outputs fc01_locked_base
          (required
          @ List.init (9 - List.length required) (fun _ -> filler_output))));
  check "FC01 beneficiary absent rejects" false
    (locked_eval arts (with_signers fc01_locked_base []));
  check "FC01 early validity rejects" false
    (locked_eval arts fc01_locked_early_base)

let test_fc03_flagship_signer_bounds _ =
  let arts =
    compile_locked_enrolled ~label:"fc03"
      "examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog"
  in
  assert_nonempty_uplc ~label:"fc03" arts;
  let required = signer_values fc03_locked_base in
  check "FC03 S8 needed last" true
    (locked_eval arts
       (with_signers fc03_locked_base (late 8 ~required ~filler:filler_signer)));
  check "FC03 S9 needed last" true
    (locked_eval arts
       (with_signers fc03_locked_base (late 9 ~required ~filler:filler_signer)));
  check "FC03 S9 early success" true
    (locked_eval arts
       (with_signers fc03_locked_base
          (required
          @ List.init (9 - List.length required) (fun _ -> filler_signer))));
  check "FC03 second pair accepts" true
    (locked_eval arts
       (with_signers fc03_locked_base [ U.B (Bytes.of_string frozen_a2);
                                        U.B (Bytes.of_string frozen_a3) ]));
  check "FC03 one authorized rejects" false
    (locked_eval arts
       (with_signers fc03_locked_base [ List.hd required; filler_signer ]))

let test_fc05_flagship_output_and_signer_bounds _ =
  let arts =
    compile_locked_enrolled ~label:"fc05"
      "examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog"
  in
  assert_nonempty_uplc ~label:"fc05" arts;
  let required_outputs = output_values fc05_claim_locked_base in
  check "FC05 claim O8 needed last" true
    (locked_eval arts
       (with_outputs fc05_claim_locked_base
          (late 8 ~required:required_outputs ~filler:filler_output)));
  check "FC05 claim O9 needed last" true
    (locked_eval arts
       (with_outputs fc05_claim_locked_base
          (late 9 ~required:required_outputs ~filler:filler_output)));
  check "FC05 claim O9 early success" true
    (locked_eval arts
       (with_outputs fc05_claim_locked_base
          (required_outputs
          @ List.init
              (9 - List.length required_outputs)
              (fun _ -> filler_output))));
  check "FC05 claim shortfall rejects" false
    (locked_eval arts fc05_claim_locked_short_base);
  check "FC05 claim early validity rejects" false
    (locked_eval arts fc05_claim_locked_early_base);
  let required_signers = signer_values fc05_claim_locked_base in
  check "FC05 claim S8 needed last" true
    (locked_eval arts
       (with_signers fc05_claim_locked_base
          (late 8 ~required:required_signers ~filler:filler_signer)));
  check "FC05 claim S9 needed last" true
    (locked_eval arts
       (with_signers fc05_claim_locked_base
          (late 9 ~required:required_signers ~filler:filler_signer)));
  check "FC05 claim S9 early success" true
    (locked_eval arts
       (with_signers fc05_claim_locked_base
          (required_signers
          @ List.init
              (9 - List.length required_signers)
              (fun _ -> filler_signer))));
  check "FC05 claim unsigned rejects" false
    (locked_eval arts (with_signers fc05_claim_locked_base [ filler_signer ]));
  let cancel_signers = signer_values fc05_cancel_locked_base in
  check "FC05 cancel S8 needed last" true
    (locked_eval arts
       (with_signers fc05_cancel_locked_base
          (late 8 ~required:cancel_signers ~filler:filler_signer)));
  check "FC05 cancel S9 needed last" true
    (locked_eval arts
       (with_signers fc05_cancel_locked_base
          (late 9 ~required:cancel_signers ~filler:filler_signer)));
  check "FC05 cancel wrong signer rejects" false
    (locked_eval arts
       (with_signers fc05_cancel_locked_base [ filler_signer ]));
  check "FC05 cancel nine outputs are not inspected" true
    (locked_eval arts
       (with_outputs fc05_cancel_locked_base
          (List.init 9 (fun _ -> filler_output))))

let () =
  run_test_tt_main
    ("flagship enrolled bounds"
    >::: [
           "fc01 O8/O9" >:: test_fc01_flagship_output_bounds;
           "fc03 S8/S9" >:: test_fc03_flagship_signer_bounds;
           "fc05 O8/O9 S8/S9" >:: test_fc05_flagship_output_and_signer_bounds;
         ])
