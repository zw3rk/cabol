(* Red-first: one public AdaBasic port artifact each for FC05/FC06.
   Exact frozen ScriptContext bytes; redeemer dispatch inside the artifact;
   anti-specialization on a second datum set; located diagnostics.
   Env names are ADABASIC_FC05_PORT / ADABASIC_FC06_PORT (not FC0505). *)

open OUnit2
open Cabol_adabasic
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
  port_path "ADABASIC_FC05_PORT"
    "examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas"

let fc06_port =
  port_path "ADABASIC_FC06_PORT"
    "examples/family/contracts/FC06-htlc-hashlock/adabasic/port.abas"

let frozen_path =
  port_path "ADABASIC_FROZEN_SEMANTIC"
    "test/family/frozen_semantic_cases.json"

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let compile_path path =
  let source = read_file path in
  let out = Surface.parse_and_compile source in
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

let script_context ~redeemer ~datum ~outputs ~signatories ~lower ~script_info =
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
  let si =
    match script_info with
    | None -> spending_script_info datum
    | Some info -> info
  in
  base
  |> with_outputs outputs
  |> with_redeemer_and_script_info ~redeemer ~script_info:si

let ctx ~redeemer ~datum ~outputs ~signatories ~lower =
  script_context ~redeemer ~datum ~outputs ~signatories ~lower ~script_info:None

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
    (ctx ~redeemer:cancel ~datum ~outputs:[] ~signatories:[ ben ] ~lower:0);
  let foreign =
    data_constr 0
      [ U.B (Bytes.of_string (pkh_string "foreign"));
        U.B (Bytes.of_string cust); data_i 5000; data_i 77 ]
  in
  assert_reject ~msg:"FC05 anti-spec rejects foreign beneficiary datum" arts
    (ctx ~redeemer:claim ~datum:foreign
       ~outputs:[ output ~pkh:ben ~lovelace:77 ]
       ~signatories:[ ben ] ~lower:5000)

let test_fc06_anti_specialization _ =
  let arts, _ = compile_path fc06_port in
  let seller = pkh_string "fc06-anti-seller" in
  let buyer = pkh_string "fc06-anti-buyer" in
  let preimage = Bytes.of_string "fc06-anti-preimage-bytes" in
  let hashlock = Cabol_common.Sha256.sha256_bytes preimage in
  let deadline = 7_777 in
  (* Canonical datum order: seller, buyer, hashlock, deadline. *)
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
  assert_reject ~msg:"FC06 anti-spec claim rejects missing buyer" arts
    (ctx ~redeemer:claim_redeemer ~datum ~outputs:[] ~signatories:[] ~lower:0);
  assert_reject ~msg:"FC06 anti-spec refund rejects missing seller" arts
    (ctx ~redeemer:refund ~datum ~outputs:[] ~signatories:[]
       ~lower:(deadline + 1));
  assert_reject ~msg:"FC06 anti-spec refund rejects equality lower" arts
    (ctx ~redeemer:refund ~datum ~outputs:[]
       ~signatories:[ seller ] ~lower:deadline);
  assert_reject ~msg:"FC06 anti-spec refund rejects early lower" arts
    (ctx ~redeemer:refund ~datum ~outputs:[]
       ~signatories:[ seller ] ~lower:(deadline - 1));
  let foreign_hash =
    data_constr 0
      [ U.B (Bytes.of_string seller); U.B (Bytes.of_string buyer);
        U.B (Bytes.make 32 'x'); data_i deadline ]
  in
  assert_reject ~msg:"FC06 anti-spec rejects foreign hashlock datum" arts
    (ctx ~redeemer:claim_redeemer ~datum:foreign_hash ~outputs:[]
       ~signatories:[ buyer ] ~lower:0)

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
  (* parse_and_compile stamps filename "<input>"; MINTING sits on line 5. *)
  let bad =
    {|CONTRACT Probe
TARGET Cardano.PlutusV3
VALIDATOR Vault SPENDING
CONTEXT Ctx AS SCRIPTCONTEXT
WITH Ctx.SCRIPT AS MINTING
  ACCEPT
END WITH
END VALIDATOR
END CONTRACT
|}
  in
  let out = Surface.parse_and_compile bad in
  match out.Compile.artifacts with
  | Some _ -> assert_failure "malformed CONTEXT purpose must not compile"
  | None -> (
      match out.diagnostics with
      | [] -> assert_failure "expected a diagnostic"
      | d :: _ -> (
          (* MENV: precise code wins on every route; the generic ABAS-CHECK
             envelope is retired.
             Lane 50 (A2, DEBT-DEFECTS-3): the message carries the bare
             problem text (the location/code prefix renders once via
             [primary]/[code]), pinned exactly below. *)
          assert_equal ~msg:"public check envelope" "ABAS-E-NARROW" d.code;
          assert_equal ~msg:"exact narrow message"
            "WITH … SCRIPT AS \"MINTING\" disagrees with validator purpose \
             SPENDING"
            d.message;
          assert_bool "message names the purpose disagreement"
            (includes d.message "MINTING" && includes d.message "SPENDING");
          match d.primary with
          | None -> assert_failure "expected primary location"
          | Some loc ->
              assert_equal ~msg:"filename" "<input>" loc.filename;
              assert_equal ~msg:"line" 5 loc.line_start;
              assert_equal ~msg:"column" 20 loc.col_start))

let test_rename_contract_validator_still_dispatches _ =
  (* CONTEXT compilation is structural: renaming CONTRACT + VALIDATOR must
     not change Claim/Cancel redeemer dispatch. *)
  let renamed =
    let source = read_file fc05_port in
    source
    |> Str.global_replace (Str.regexp_string "FamilyVaultPort") "RenamedVault"
    |> Str.global_replace (Str.regexp_string "VALIDATOR Vault SPENDING")
         "VALIDATOR RenamedPolicy SPENDING"
  in
  let out = Surface.parse_and_compile renamed in
  let arts =
    match out.Compile.artifacts with
    | None ->
        assert_failure
          (Printf.sprintf "renamed port must compile: %s"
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

let test_when_other_accept_rejected _ =
  let bad =
    {|CONTRACT ProbeOther
TARGET Cardano.PlutusV3
TYPE Claim AS CONSTR 0 ()
TYPE Cancel AS CONSTR 1 ()
TYPE VaultDatum AS RECORD
  beneficiary AS PaymentKeyHash
  custodian AS PaymentKeyHash
  deadline AS PosixTime
  minimum AS Lovelace
END TYPE
VALIDATOR Vault SPENDING
CONTEXT Ctx AS SCRIPTCONTEXT
WITH Ctx.SCRIPT AS SPENDING
  WITH DATUM AS VaultDatum
    MATCH Ctx.REDEEMER
      WHEN AS Claim
        ACCEPT
      WHEN AS Cancel
        ACCEPT
      WHEN OTHER
        ACCEPT
    END MATCH
  END WITH
END WITH
END VALIDATOR
END CONTRACT
|}
  in
  let out = Surface.parse_and_compile bad in
  match out.Compile.artifacts with
  | Some _ ->
      assert_failure
        "WHEN OTHER ACCEPT must not compile (never silently become REJECT)"
  | None -> (
      match out.diagnostics with
      | [] -> assert_failure "expected a diagnostic"
      | d :: _ -> (
          assert_equal ~msg:"public lower envelope" "ABAS-LOWER" d.code;
          (* Lane 99 item 4 (DEBT-DEFECTS-3): the lowering message is
             bare — no inner "[ABAS-…]" code prefix. *)
          assert_bool "message is bare (no inner code prefix)"
            (not (includes d.message "[ABAS-"));
          assert_bool "message forbids ACCEPT default"
            (includes d.message "WHEN OTHER"
             && includes d.message "REJECT"
             && includes d.message "ACCEPT");
          match d.primary with
          | None -> assert_failure "expected primary location on ACCEPT"
          | Some loc ->
              assert_equal ~msg:"filename" "<input>" loc.filename;
              assert_equal ~msg:"line" 21 loc.line_start;
              assert_equal ~msg:"column" 9 loc.col_start))

let test_env_names_are_fc05_not_fc0505 _ =
  (* Regression: old experiment used the typo ADABASIC_FC0505_PORT. *)
  assert_bool "FC05 port resolves via ADABASIC_FC05_PORT or path fallback"
    (Sys.file_exists fc05_port);
  assert_bool "FC06 port resolves via ADABASIC_FC06_PORT or path fallback"
    (Sys.file_exists fc06_port);
  assert_bool "must not depend on typo ADABASIC_FC0505_PORT"
    (Option.is_none (Sys.getenv_opt "ADABASIC_FC0505_PORT")
     || Option.is_some (Sys.getenv_opt "ADABASIC_FC05_PORT"))

let suite =
  "contract_context_fc0506"
  >::: [ "env_names_fc05_not_fc0505" >:: test_env_names_are_fc05_not_fc0505;
         "fc05_one_artifact_frozen_exact" >:: test_fc05_one_artifact_frozen_exact;
         "fc06_one_artifact_frozen_exact" >:: test_fc06_one_artifact_frozen_exact;
         "fc05_anti_specialization" >:: test_fc05_anti_specialization;
         "fc06_anti_specialization" >:: test_fc06_anti_specialization;
         "fc06_strict_validity_after" >:: test_fc06_strict_validity_after;
         "malformed_source_located_diagnostic"
         >:: test_malformed_source_located_diagnostic;
         "rename_contract_validator_still_dispatches"
         >:: test_rename_contract_validator_still_dispatches;
         "when_other_accept_rejected" >:: test_when_other_accept_rejected ]
let () = run_test_tt_main suite
