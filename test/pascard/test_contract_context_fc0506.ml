(* Red-first: one public PasCard artifact each for FC05/FC06.
   Exact frozen ScriptContext bytes; Constr redeemer dispatch inside the
   artifact; anti-specialization on a second datum set; rename proves routing
   is structural (program/type names do not specialize).
   Env: PASCARD_FC05_PORT / PASCARD_FC06_PORT / PASCARD_FROZEN_SEMANTIC. *)

open OUnit2
open Cabol_pascard
open Cabol_backend

let read_file path = In_channel.with_open_text path In_channel.input_all

let port_path env_var rel =
  match Sys.getenv_opt env_var with
  | Some path when Sys.file_exists path -> path
  | _ ->
      let from_cwd = Filename.concat (Sys.getcwd ()) rel in
      if Sys.file_exists from_cwd then from_cwd
      else
        Filename.concat
          (Filename.dirname Sys.argv.(0))
          (Filename.concat "../../../../" rel)

let fc05_port =
  port_path "PASCARD_FC05_PORT"
    "examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard"

let fc06_port =
  port_path "PASCARD_FC06_PORT"
    "examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard"

let frozen_path =
  port_path "PASCARD_FROZEN_SEMANTIC"
    "test/family/frozen_semantic_cases.json"

let compile_path path =
  let source = read_file path in
  let out = Pascard.compile_source source in
  match out.Compile.artifacts with
  | None ->
      assert_failure
        (Printf.sprintf "%s: no artifact: %s" path
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))
  | Some arts ->
      assert_bool "residual"
        (arts.Backend_artifacts.residual_mode = Some Backend_artifacts.Residual);
      (arts, source)

type verdict = Accept | Reject

let load_frozen () = Family_frozen_data.load frozen_path

let fc05_semantic_verdicts : (string * verdict) list =
  [ ("fc05-cancel-accept", Accept);
    ("fc05-cancel-fee-noninterference", Accept);
    ("fc05-cancel-payment-noninterference", Accept);
    ("fc05-cancel-time-noninterference", Accept);
    ("fc05-cancel-wrong-arity", Reject);
    ("fc05-cancel-wrong-custodian", Reject);
    ("fc05-claim-accept", Accept);
    ("fc05-claim-early", Reject);
    ("fc05-claim-fee-noninterference", Accept);
    ("fc05-claim-underpayment", Reject);
    ("fc05-claim-wrong-arity", Reject);
    ("fc05-claim-wrong-signer", Reject);
    ("fc05-unknown", Reject) ]

let fc05_abi_verdicts : (string * verdict) list =
  [ ("abi-vault-claim-cancel-long-scriptinfo-fields", Reject);
    ("abi-vault-claim-cancel-malformed-consumed-txinfo-or-scriptinfo-field", Reject);
    ("abi-vault-claim-cancel-malformed-outer-scriptcontext", Reject);
    ("abi-vault-claim-cancel-short-scriptinfo-fields", Reject);
    ("abi-vault-claim-cancel-unknown-scriptinfo-tag", Reject);
    ("abi-vault-claim-cancel-wrong-known-purpose", Reject) ]

let fc06_semantic_verdicts : (string * verdict) list =
  [ ("fc06-claim-accept", Accept);
    ("fc06-claim-redeemer-wrong-arity", Reject);
    ("fc06-datum-wrong-arity", Reject);
    ("fc06-empty-preimage", Reject);
    ("fc06-missing-buyer", Reject);
    ("fc06-refund-accept", Accept);
    ("fc06-refund-buyer-noninterference", Accept);
    ("fc06-refund-hashlock-noninterference", Accept);
    ("fc06-refund-lower-equal", Reject);
    ("fc06-refund-lower-minus-one", Reject);
    ("fc06-refund-missing-seller", Reject);
    ("fc06-refund-redeemer-wrong-arity", Reject);
    ("fc06-refund-wrong-seller", Reject);
    ("fc06-unknown-action", Reject);
    ("fc06-wrong-buyer", Reject);
    ("fc06-wrong-hash", Reject);
    ("fc06-wrong-preimage", Reject) ]

let fc06_abi_verdicts : (string * verdict) list =
  [ ("abi-htlc-hashlock-long-scriptinfo-fields", Reject);
    ("abi-htlc-hashlock-malformed-consumed-txinfo-or-scriptinfo-field", Reject);
    ("abi-htlc-hashlock-malformed-outer-scriptcontext", Reject);
    ("abi-htlc-hashlock-short-scriptinfo-fields", Reject);
    ("abi-htlc-hashlock-unknown-scriptinfo-tag", Reject);
    ("abi-htlc-hashlock-wrong-known-purpose", Reject) ]

let verdict_of table case_id =
  match List.assoc_opt case_id table with
  | Some v -> v
  | None ->
      assert_failure
        (Printf.sprintf "missing reviewed verdict for case id %S" case_id)

let assert_exact_id_coverage ~label table
    (cases : Family_frozen_data.frozen_case list) =
  let expected_ids = List.map fst table |> List.sort String.compare in
  let actual_ids =
    List.map (fun (c : Family_frozen_data.frozen_case) -> c.id) cases
    |> List.sort String.compare
  in
  if expected_ids <> actual_ids then
    assert_failure
      (Printf.sprintf
         "%s ID set mismatch.@.expected=%s@.actual=%s"
         label
         (String.concat "," expected_ids)
         (String.concat "," actual_ids))

let observe_verdict arts want case_id input =
  let outcome = Eval_reference.evaluate_validator_with_data arts input in
  let ok =
    match want with
    | Accept -> Eval_reference.is_unit_success outcome
    | Reject -> Eval_reference.is_failure outcome
  in
  if not ok then
    Printf.eprintf "FAIL %s → %s (want %s)\n%!" case_id
      (Eval_reference.string_of_outcome outcome)
      (match want with Accept -> "accept" | Reject -> "reject");
  ok

let run_policy ~label arts policy semantic_table abi_table
    expected_sem expected_abi (frozen : Family_frozen_data.frozen_cases) =
  let sem =
    Family_frozen_data.semantic_for_policy frozen.semantic_cases policy
  in
  let variant =
    match policy with "FC05" -> "vault-claim-cancel" | _ -> "htlc-hashlock"
  in
  let abi = Family_frozen_data.abi_for_variant frozen.abi_cases variant in
  assert_exact_id_coverage ~label:(label ^ " semantic") semantic_table sem;
  assert_exact_id_coverage ~label:(label ^ " abi") abi_table abi;
  assert_equal ~msg:(label ^ " semantic count") expected_sem (List.length sem);
  assert_equal ~msg:(label ^ " abi count") expected_abi (List.length abi);
  let sem_ok =
    List.fold_left
      (fun n (case : Family_frozen_data.frozen_case) ->
        let want = verdict_of semantic_table case.id in
        if observe_verdict arts want case.id case.input then n + 1 else n)
      0 sem
  in
  let abi_ok =
    List.fold_left
      (fun n (case : Family_frozen_data.frozen_case) ->
        let want = verdict_of abi_table case.id in
        if observe_verdict arts want case.id case.input then n + 1 else n)
      0 abi
  in
  assert_equal ~msg:(label ^ " semantic observed") expected_sem sem_ok;
  assert_equal ~msg:(label ^ " abi observed") expected_abi abi_ok;
  (sem_ok, abi_ok)

let test_fc05_one_artifact_frozen_exact _ =
  let arts, _ = compile_path fc05_port in
  let frozen = load_frozen () in
  let sem, abi =
    run_policy ~label:"FC05" arts "FC05" fc05_semantic_verdicts
      fc05_abi_verdicts 13 6 frozen
  in
  assert_equal 13 sem;
  assert_equal 6 abi

let test_fc06_one_artifact_frozen_exact _ =
  let arts, _ = compile_path fc06_port in
  let frozen = load_frozen () in
  let sem, abi =
    run_policy ~label:"FC06" arts "FC06" fc06_semantic_verdicts
      fc06_abi_verdicts 17 6 frozen
  in
  assert_equal 17 sem;
  assert_equal 6 abi

(* ---------- anti-specialization ---------- *)

module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

let data_i n = U.I (Z.of_int n)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let pkh_string label =
  let raw =
    Digestif.SHA256.to_raw_string (Digestif.SHA256.digest_string label)
  in
  String.sub raw 0 28

let just_datum datum = data_constr P.Maybe.just_tag [ datum ]

let spending_script_info datum =
  data_constr P.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let output ~pkh ~lovelace =
  Cabol_kernel.Sc_fixture.data_teaching_txout ~address:pkh ~lovelace ()

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let with_outputs outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let fields =
        List.mapi
          (fun index field ->
            if index = P.TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext with 16-field TxInfo"

let script_context ~redeemer ~datum ~outputs ~signatories ~lower =
  let base =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      ~validity_lower:lower
      (Cabol_kernel.Sc_fixture.Spending
         { tx_id = "anti-spec-tx";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = lower;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "" })
  in
  base
  |> with_outputs outputs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info datum)

let ctx ~redeemer ~datum ~outputs ~signatories ~lower =
  script_context ~redeemer ~datum ~outputs ~signatories ~lower

let assert_accept ~msg arts ctx =
  assert_bool msg
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts ctx))

let assert_reject ~msg arts ctx =
  assert_bool msg
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts ctx))

let test_fc05_anti_specialization _ =
  let arts, _ = compile_path fc05_port in
  let ben = pkh_string "fc05-anti-ben" in
  let cust = pkh_string "fc05-anti-cust" in
  let datum =
    data_constr 0
      [ U.B (Bytes.of_string ben); U.B (Bytes.of_string cust); data_i 5000;
        data_i 77 ]
  in
  let claim = data_constr 0 [] in
  let cancel = data_constr 1 [] in
  assert_accept ~msg:"FC05 anti-spec claim accepts second datum+tx" arts
    (ctx ~redeemer:claim ~datum
       ~outputs:[ output ~pkh:ben ~lovelace:77 ]
       ~signatories:[ ben ] ~lower:5000);
  assert_accept ~msg:"FC05 anti-spec cancel accepts second datum+tx" arts
    (ctx ~redeemer:cancel ~datum ~outputs:[] ~signatories:[ cust ] ~lower:0);
  assert_reject ~msg:"FC05 anti-spec claim rejects wrong signer" arts
    (ctx ~redeemer:claim ~datum
       ~outputs:[ output ~pkh:ben ~lovelace:77 ]
       ~signatories:[ cust ] ~lower:5000);
  assert_reject ~msg:"FC05 anti-spec claim rejects underpayment" arts
    (ctx ~redeemer:claim ~datum
       ~outputs:[ output ~pkh:ben ~lovelace:76 ]
       ~signatories:[ ben ] ~lower:5000);
  assert_reject ~msg:"FC05 anti-spec claim rejects early validity" arts
    (ctx ~redeemer:claim ~datum
       ~outputs:[ output ~pkh:ben ~lovelace:77 ]
       ~signatories:[ ben ] ~lower:4999);
  assert_reject ~msg:"FC05 anti-spec cancel rejects wrong custodian" arts
    (ctx ~redeemer:cancel ~datum ~outputs:[] ~signatories:[ ben ] ~lower:0)

let test_fc06_anti_specialization _ =
  let arts, _ = compile_path fc06_port in
  let seller = pkh_string "fc06-anti-seller" in
  let buyer = pkh_string "fc06-anti-buyer" in
  let preimage = Bytes.of_string "fc06-anti-preimage-bytes" in
  let hashlock = Cabol_common.Sha256.sha256_bytes preimage in
  let deadline = 7_777 in
  let datum =
    data_constr 0
      [ U.B (Bytes.of_string seller); U.B (Bytes.of_string buyer);
        U.B hashlock; data_i deadline ]
  in
  let claim_redeemer = data_constr 0 [ U.B preimage ] in
  let refund = data_constr 1 [] in
  assert_accept ~msg:"FC06 anti-spec claim accepts second set" arts
    (ctx ~redeemer:claim_redeemer ~datum ~outputs:[]
       ~signatories:[ buyer ] ~lower:0);
  assert_accept ~msg:"FC06 anti-spec refund accepts second set" arts
    (ctx ~redeemer:refund ~datum ~outputs:[]
       ~signatories:[ seller ] ~lower:(deadline + 1));
  assert_reject ~msg:"FC06 anti-spec claim rejects wrong preimage" arts
    (ctx ~redeemer:(data_constr 0 [ U.B (Bytes.of_string "nope") ]) ~datum
       ~outputs:[] ~signatories:[ buyer ] ~lower:0);
  assert_reject ~msg:"FC06 anti-spec refund rejects equality lower" arts
    (ctx ~redeemer:refund ~datum ~outputs:[]
       ~signatories:[ seller ] ~lower:deadline)

let test_fc06_strict_validity_after _ =
  let arts, _ = compile_path fc06_port in
  let seller = pkh_string "fc06-strict-seller" in
  let buyer = pkh_string "fc06-strict-buyer" in
  let preimage = Bytes.of_string "fc06-strict-preimage" in
  let hashlock = Cabol_common.Sha256.sha256_bytes preimage in
  let deadline = 9_000 in
  let datum =
    data_constr 0
      [ U.B (Bytes.of_string seller); U.B (Bytes.of_string buyer);
        U.B hashlock; data_i deadline ]
  in
  let refund = data_constr 1 [] in
  assert_accept ~msg:"FC06 STARTS_AFTER: deadline+1 accepts" arts
    (ctx ~redeemer:refund ~datum ~outputs:[]
       ~signatories:[ seller ] ~lower:(deadline + 1));
  assert_reject ~msg:"FC06 STARTS_AFTER: equality rejects" arts
    (ctx ~redeemer:refund ~datum ~outputs:[]
       ~signatories:[ seller ] ~lower:deadline);
  assert_reject ~msg:"FC06 STARTS_AFTER: below rejects" arts
    (ctx ~redeemer:refund ~datum ~outputs:[]
       ~signatories:[ seller ] ~lower:(deadline - 1))

let test_malformed_source_located_diagnostic _ =
  let bad =
    {|program Probe;
params Context
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    accept
  end;
  Cancel: begin
    accept
  end
  end
end.
|}
  in
  let out = Pascard.compile_source bad in
  match out.Compile.artifacts with
  | Some _ -> assert_failure "malformed Claim/Cancel arms must not compile"
  | None -> (
      match out.diagnostics with
      | [] -> assert_failure "expected a diagnostic"
      | d :: _ -> (
          assert_bool "diagnostic has a message" (String.length d.message > 0);
          match d.primary with
          | None -> assert_failure "expected primary location on diagnostic"
          | Some loc ->
              assert_bool "primary line is positive" (loc.line_start > 0);
              assert_bool "primary column is positive" (loc.col_start > 0)))

(* Branch noninterference: a field used only by the other arm may be
   type-malformed without rejecting the selected arm. Value variation alone
   is not evidence — the unrelated slot must be the wrong Data constructor. *)
let test_fc05_branch_field_noninterference _ =
  let arts, _ = compile_path fc05_port in
  let ben = pkh_string "fc05-ni-ben" in
  let cust = pkh_string "fc05-ni-cust" in
  let claim = data_constr 0 [] in
  let cancel = data_constr 1 [] in
  (* Cancel reads custodian(1) only: beneficiary/deadline/minimum malformed. *)
  let cancel_ok_datum =
    data_constr 0
      [ data_i 0 (* not bytes *); U.B (Bytes.of_string cust);
        U.B (Bytes.of_string "not-int"); U.B (Bytes.of_string "not-int") ]
  in
  assert_accept ~msg:"FC05 Cancel ignores malformed Claim-only datum fields" arts
    (ctx ~redeemer:cancel ~datum:cancel_ok_datum ~outputs:[]
       ~signatories:[ cust ] ~lower:0);
  (* Claim reads 0/2/3: custodian(1) malformed must not reject Claim. *)
  let claim_ok_datum =
    data_constr 0
      [ U.B (Bytes.of_string ben); data_i 99 (* not bytes *); data_i 5000;
        data_i 77 ]
  in
  assert_accept ~msg:"FC05 Claim ignores malformed Cancel-only custodian field"
    arts
    (ctx ~redeemer:claim ~datum:claim_ok_datum
       ~outputs:[ output ~pkh:ben ~lovelace:77 ]
       ~signatories:[ ben ] ~lower:5000);
  (* Sanity: Claim still rejects when its own field is malformed. *)
  let claim_bad_ben =
    data_constr 0
      [ data_i 0; U.B (Bytes.of_string cust); data_i 5000; data_i 77 ]
  in
  assert_reject ~msg:"FC05 Claim rejects malformed beneficiary" arts
    (ctx ~redeemer:claim ~datum:claim_bad_ben
       ~outputs:[ output ~pkh:ben ~lovelace:77 ]
       ~signatories:[ ben ] ~lower:5000)

let test_fc06_branch_field_noninterference _ =
  let arts, _ = compile_path fc06_port in
  let seller = pkh_string "fc06-ni-seller" in
  let buyer = pkh_string "fc06-ni-buyer" in
  let preimage = Bytes.of_string "fc06-ni-preimage-bytes" in
  let hashlock = Cabol_common.Sha256.sha256_bytes preimage in
  let deadline = 8_888 in
  let claim_redeemer = data_constr 0 [ U.B preimage ] in
  let refund = data_constr 1 [] in
  (* Claim reads buyer(1)/hashlock(2): seller/deadline malformed. *)
  let claim_ok_datum =
    data_constr 0
      [ data_i 0 (* seller not bytes *); U.B (Bytes.of_string buyer);
        U.B hashlock; U.B (Bytes.of_string "not-int") ]
  in
  assert_accept ~msg:"FC06 Claim ignores malformed Refund-only datum fields" arts
    (ctx ~redeemer:claim_redeemer ~datum:claim_ok_datum ~outputs:[]
       ~signatories:[ buyer ] ~lower:0);
  (* Refund reads seller(0)/deadline(3): buyer/hashlock malformed. *)
  let refund_ok_datum =
    data_constr 0
      [ U.B (Bytes.of_string seller); data_i 1 (* buyer not bytes *);
        data_i 2 (* hashlock not bytes *); data_i deadline ]
  in
  assert_accept ~msg:"FC06 Refund ignores malformed Claim-only datum fields" arts
    (ctx ~redeemer:refund ~datum:refund_ok_datum ~outputs:[]
       ~signatories:[ seller ] ~lower:(deadline + 1));
  (* Sanity: Claim rejects when its own buyer field is malformed. *)
  let claim_bad_buyer =
    data_constr 0
      [ U.B (Bytes.of_string seller); data_i 0; U.B hashlock; data_i deadline ]
  in
  assert_reject ~msg:"FC06 Claim rejects malformed buyer" arts
    (ctx ~redeemer:claim_redeemer ~datum:claim_bad_buyer ~outputs:[]
       ~signatories:[ buyer ] ~lower:0)

(* Regression (contract-context follow-up, 2026-09-13): the original
   repro — a Claim/Cancel vault skeleton whose arms are bare accept — must
   stay refused with the located FC05 diagnostic (code, line, column
   pinned), and a valid literal vault of the same shape must keep
   compiling. Before the fail-closed fix the GEN-1 general case route
   rescued the skeleton into a vacuous accept-all residual. *)
let contains_str ~sub text =
  let n = String.length sub and m = String.length text in
  let rec go i =
    if i + n > m then false
    else if String.sub text i n = sub then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let test_reg_fail_closed_malformed_case_arm _ =
  let bad =
    {|program Probe;
params Context
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    accept
  end;
  Cancel: begin
    accept
  end
  end
end.
|}
  in
  let out = Pascard.compile_source bad in
  (match out.Compile.artifacts with
  | None -> ()
  | Some _ -> assert_failure "reg: malformed case-arm source must not compile");
  (* FAM-1 retirement (lane 88 r9): the canonical-shaped probe retires at
     1:1 before any case-arm check runs — the old located PASC-P5-E019
     refusal is replaced by [PASC-SURFACE-RETIRED] naming the canonical
     v2 surface. *)
  let retired =
    List.find_opt
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Diagnostic.code = "PASC-SURFACE-RETIRED")
      out.diagnostics
  in
  (match retired with
  | None ->
      assert_failure
        ("reg: expected the located PASC-SURFACE-RETIRED refusal, got: "
        ^ String.concat "; "
            (List.map Diagnostic.to_string out.diagnostics))
  | Some d ->
      assert_bool "reg: refusal names the canonical v2 surface"
        (contains_str ~sub:"canonical v2 surface is retired" d.message);
      (match d.primary with
      | None -> assert_failure "reg: refusal must be located"
      | Some loc ->
          assert_equal ~msg:"reg: refusal line" ~printer:string_of_int 1
            loc.line_start;
          assert_equal ~msg:"reg: refusal column" ~printer:string_of_int 1
            loc.col_start));
  (* Positive control: the shipped literal vault of the same skeleton still
     compiles. *)
  let vault = read_file (port_path "PASCARD_FC05_PORT"
      "examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard") in
  let vault_out = Pascard.compile_source vault in
  assert_bool "reg: valid vault still compiles"
    (Option.is_some vault_out.Compile.artifacts)

let test_rename_program_type_still_dispatches _ =
  (* Structural family routing: renaming program + action type must not change
     Claim/Cancel Constr redeemer dispatch or datum-bound operands. *)
  let renamed =
    let source = read_file fc05_port in
    source
    |> Str.global_replace (Str.regexp_string "VaultClaimCancelV2") "RenamedVault"
    |> Str.global_replace (Str.regexp_string "RecoveryAction") "RenamedAction"
  in
  let out = Pascard.compile_source renamed in
  let arts =
    match out.Compile.artifacts with
    | None ->
        assert_failure
          (Printf.sprintf "renamed vault must compile: %s"
             (String.concat "; "
                (List.map Diagnostic.to_string out.diagnostics)))
    | Some a -> a
  in
  let ben = pkh_string "rename-ben" in
  let cust = pkh_string "rename-cust" in
  let datum =
    data_constr 0
      [ U.B (Bytes.of_string ben); U.B (Bytes.of_string cust); data_i 4000;
        data_i 25 ]
  in
  let claim = data_constr 0 [] in
  let cancel = data_constr 1 [] in
  assert_accept ~msg:"renamed claim accepts" arts
    (ctx ~redeemer:claim ~datum
       ~outputs:[ output ~pkh:ben ~lovelace:25 ]
       ~signatories:[ ben ] ~lower:4000);
  assert_accept ~msg:"renamed cancel accepts" arts
    (ctx ~redeemer:cancel ~datum ~outputs:[] ~signatories:[ cust ] ~lower:0);
  assert_reject ~msg:"renamed claim rejects wrong signer" arts
    (ctx ~redeemer:claim ~datum
       ~outputs:[ output ~pkh:ben ~lovelace:25 ]
       ~signatories:[ cust ] ~lower:4000)

let suite =
  "pascard_contract_context_fc0506"
  >::: [ "fc05_one_artifact_frozen_exact" >:: test_fc05_one_artifact_frozen_exact;
         "fc06_one_artifact_frozen_exact" >:: test_fc06_one_artifact_frozen_exact;
         "fc05_anti_specialization" >:: test_fc05_anti_specialization;
         "fc06_anti_specialization" >:: test_fc06_anti_specialization;
         "fc06_strict_validity_after" >:: test_fc06_strict_validity_after;
         "fc05_branch_field_noninterference"
         >:: test_fc05_branch_field_noninterference;
         "fc06_branch_field_noninterference"
         >:: test_fc06_branch_field_noninterference;
         "malformed_source_located_diagnostic"
         >:: test_malformed_source_located_diagnostic;
         "reg_fail_closed_malformed_case_arm"
         >:: test_reg_fail_closed_malformed_case_arm;
         "rename_program_type_still_dispatches"
         >:: test_rename_program_type_still_dispatches ]

let () = run_test_tt_main suite
