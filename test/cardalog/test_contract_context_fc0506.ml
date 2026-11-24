(* Red-first: one public CardaLog artifact each for FC05/FC06.
   Exact frozen ScriptContext bytes; Constr redeemer dispatch inside the
   artifact; anti-specialization on a second datum set; branch field
   noninterference; native located invalid-source diagnostic.
   Env: CARDALOG_FC05_PORT / CARDALOG_FC06_PORT / CARDALOG_FROZEN_SEMANTIC. *)

open OUnit2
open Cabol_backend

module M = Cabol_cardalog.Surface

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

(** Pre-rewrite FC05 dispatch (one Constr claim/cancel Horn program). Kept
    as older-route regression material: the malformed-source
    diagnostic and rename cells below run this byte-identical pre-rewrite
    program (d76427e0d^) on the Surface route, where the retired typed
    recognizer still refuses equal tags (CLOG-E2773). R2-B1 (lane 91 r9,
    user decision 2026-11-17): the shipped dispatch IS this program
    again, so every shipped-behaviour cell (frozen vectors,
    anti-specialization, noninterference) runs on the shipped file via
    Surface and pins main's verdicts.
    Lane 94 r25 (ADDENDUM 12(3)(7)): the older route is retired — the
    shipped dispatch.clog is a locked module again, so shipped-behaviour
    cells now route it through Locked_lower (as `cardalog compile` does);
    the inline legacy program above stays as Surface-level regression
    material via an internal library helper (ADDENDUM 15).
    CARDALOG_FC05_PORT still overrides the source for ad-hoc runs. *)
let legacy_fc05_dispatch =
  "% FC05 vault — one Constr claim/cancel Horn program (marker: selected_claim/selected_cancel).\n"
  ^ "% Redeemer: Constr 0 [] Claim, Constr 1 [] Cancel. Spending Just-datum:\n"
  ^ "% Constr 0 [beneficiary bytes, custodian bytes, deadline int, minimum int].\n"
  ^ "% Claim reads beneficiary/deadline/minimum; Cancel reads custodian only.\n"
  ^ "pred tx_signatory(payment_key_hash::out) is nondet.\n"
  ^ "pred tx_redeemer_constr(integer::out) is semidet.\n"
  ^ "pred claim_tag(integer::in) is semidet.\n"
  ^ "pred cancel_tag(integer::in) is semidet.\n"
  ^ "pred vault_datum(payment_key_hash::out, payment_key_hash::out, integer::out, integer::out) is semidet.\n"
  ^ "pred tx_validity_lower(integer::out) is semidet.\n"
  ^ "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n"
  ^ "pred selected_claim(integer::out) is semidet.\n"
  ^ "pred selected_cancel(integer::out) is semidet.\n"
  ^ "pred fc05_claim(integer::out, integer::out) is semidet.\n"
  ^ "pred fc05_cancel(payment_key_hash::out) is semidet.\n"
  ^ "\n"
  ^ "claim_tag(0).\n"
  ^ "cancel_tag(1).\n"
  ^ "\n"
  ^ "selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n"
  ^ "selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).\n"
  ^ "fc05_claim(Paid, Lower) :- selected_claim(Action), vault_datum(Ben, Cust, Deadline, Minimum), tx_signatory(Ben), sum(tx_output(Ben, Amount), Amount, Paid), Paid >= Minimum, tx_validity_lower(Lower), Lower >= Deadline.\n"
  ^ "fc05_cancel(Pkh) :- selected_cancel(Action), vault_datum(Ben, Pkh, Deadline, Minimum), tx_signatory(Pkh).\n"

let fc05_source () =
  match Sys.getenv_opt "CARDALOG_FC05_PORT" with
  | Some path when Sys.file_exists path -> read_file path
  | _ -> legacy_fc05_dispatch

(** Legacy FC06 pre-rewrite material (md5 6b20d97d8b02fb33e9bab14689b80d64
    at the pre-rewrite blob) now lives in git history: no cell in this
    file uses it anymore. The shipped locked dispatch is compiled by
    compile_fc06_shipped below; a CARDALOG_FC06_PORT override pointing
    at a legacy source keeps routing through Surface. *)
(* Project root from the executable (same approach as
   test_fc05_fc06_family): dune runs suite exes with cwd inside
   _build, so getcwd is not the project root there. *)
let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then Sys.getcwd () else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let fc06_shipped_path () =
  match Sys.getenv_opt "CARDALOG_FC06_PORT" with
  | Some path when Sys.file_exists path -> path
  | _ ->
      Filename.concat project_root
        "examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog"

let fc05_shipped_path () =
  match Sys.getenv_opt "CARDALOG_FC05_PORT" with
  | Some path when Sys.file_exists path -> path
  | _ ->
      Filename.concat project_root
        "examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog"

module LL = Cabol_cardalog.Locked_lower

(** Shipped dispatches (FC06 locked since the FAM-1 rewrite; FC05 the
    older-route program again since R2-B1, lane 91 r9). The
    frozen-vector, anti-specialization, strict-validity and
    noninterference cells compile these files — exactly what a user
    compiles — routing locked modules through Locked_lower (as `cardalog
    compile` does) and anything else through Surface; an env override
    pointing at a legacy source keeps routing through Surface. *)
let compile_shipped ~label path =
  let source = read_file path in
  if Cabol_cardalog.Locked_surface.has_module_skeleton source then
    match LL.compile ~filename:path source with
    | Error error ->
        assert_failure
          (Printf.sprintf "%s: locked refuse %s: %s" label error.code
             error.message)
    | Ok lowered -> (
        match lowered.LL.outcome.Compile.artifacts with
        | Some arts -> (arts, source)
        | None ->
            assert_failure (label ^ ": locked lowering produced no artifacts"))
  else
    let out = M.compile ~name:path source in
    match out.Compile.artifacts with
    | Some arts -> (arts, source)
    | None ->
        assert_failure
          (Printf.sprintf "%s: no artifacts: %s" label
             (String.concat "; "
                (List.map Diagnostic.to_string out.diagnostics)))

let compile_fc05_shipped () =
  compile_shipped ~label:"fc05-dispatch.clog" (fc05_shipped_path ())

let compile_fc06_shipped () =
  compile_shipped ~label:"fc06-dispatch.clog" (fc06_shipped_path ())

let frozen_path =
  port_path "CARDALOG_FROZEN_SEMANTIC" "test/family/frozen_semantic_cases.json"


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
  let arts, _ = compile_fc05_shipped () in
  let frozen = load_frozen () in
  let sem, abi =
    run_policy ~label:"FC05" arts "FC05" fc05_semantic_verdicts
      fc05_abi_verdicts 13 6 frozen
  in
  assert_equal 13 sem;
  assert_equal 6 abi

let test_fc06_one_artifact_frozen_exact _ =
  let arts, _ =
    compile_fc06_shipped ()
  in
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
  let arts, _ = compile_fc05_shipped () in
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
  let arts, _ =
    compile_fc06_shipped ()
  in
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
  let arts, _ =
    compile_fc06_shipped ()
  in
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
  (* Older-route regression: equal Constr tags on the pre-rewrite FC05
     program, where the retired typed recognizer still refuses located
     (CLOG-E2773). The locked route compiles equal tags with changed
     meaning instead; that forward behavior is pinned by verdict
     difference in test_fc05_fc06_family. *)
  let source = fc05_source () in
  let bad =
    Str.replace_first (Str.regexp_string "cancel_tag(1).") "cancel_tag(0)."
      source
  in
  let out = M.compile ~name:"probe-malformed.clog" bad in
  match out.Compile.artifacts with
  | Some _ -> assert_failure "equal claim/cancel tags must not compile"
  | None -> (
      match out.diagnostics with
      | [] -> assert_failure "expected a diagnostic"
      | d :: _ -> (
          assert_bool "diagnostic has a message" (String.length d.message > 0);
          match d.primary with
          | None -> assert_failure "expected primary location on diagnostic"
          | Some loc ->
              assert_bool "primary line is positive" (loc.line_start > 0);
              assert_bool "primary column non-negative" (loc.col_start >= 0);
              assert_equal ~msg:"filename" "probe-malformed.clog" loc.filename))

(* Branch noninterference on the shipped dispatch: the locked datum
   match types every field (FAM-2 key discipline, G9), so a mistyped
   field fails the shared match on both arms. Arm noninterference is
   value-level: an unread field may carry any well-typed value without
   affecting the arm. *)
let test_fc05_branch_field_noninterference _ =
  let arts, _ = compile_fc05_shipped () in
  let ben = pkh_string "fc05-ni-ben" in
  let cust = pkh_string "fc05-ni-cust" in
  let other = pkh_string "fc05-ni-other" in
  let claim = data_constr 0 [] in
  let cancel = data_constr 1 [] in
  let cancel_ok_datum =
    data_constr 0
      [ U.B (Bytes.of_string other); U.B (Bytes.of_string cust);
        data_i 4000; data_i 25 ]
  in
  assert_accept ~msg:"FC05 Cancel ignores unread well-typed Claim-only fields" arts
    (ctx ~redeemer:cancel ~datum:cancel_ok_datum ~outputs:[]
       ~signatories:[ cust ] ~lower:0);
  let claim_ok_datum =
    data_constr 0
      [ U.B (Bytes.of_string ben); U.B (Bytes.of_string other);
        data_i 5000; data_i 77 ]
  in
  assert_accept ~msg:"FC05 Claim ignores unread well-typed custodian field"
    arts
    (ctx ~redeemer:claim ~datum:claim_ok_datum
       ~outputs:[ output ~pkh:ben ~lovelace:77 ]
       ~signatories:[ ben ] ~lower:5000);
  let claim_bad_ben =
    data_constr 0
      [ data_i 0; U.B (Bytes.of_string cust); data_i 5000; data_i 77 ]
  in
  assert_reject ~msg:"FC05 Claim rejects mistyped beneficiary" arts
    (ctx ~redeemer:claim ~datum:claim_bad_ben
       ~outputs:[ output ~pkh:ben ~lovelace:77 ]
       ~signatories:[ ben ] ~lower:5000)

let test_fc06_branch_field_noninterference _ =
  let arts, _ =
    compile_fc06_shipped ()
  in
  let seller = pkh_string "fc06-ni-seller" in
  let buyer = pkh_string "fc06-ni-buyer" in
  let other_party = pkh_string "fc06-ni-other" in
  let preimage = Bytes.of_string "fc06-ni-preimage-bytes" in
  let hashlock = Cabol_common.Sha256.sha256_bytes preimage in
  let other_hash =
    Cabol_common.Sha256.sha256_bytes (Bytes.of_string "fc06-ni-other-bytes")
  in
  let deadline = 8_888 in
  let claim_redeemer = data_constr 0 [ U.B preimage ] in
  let refund = data_constr 1 [] in
  let claim_ok_datum =
    data_constr 0
      [ U.B (Bytes.of_string other_party); U.B (Bytes.of_string buyer);
        U.B hashlock; data_i deadline ]
  in
  assert_accept ~msg:"FC06 Claim ignores unread well-typed seller" arts
    (ctx ~redeemer:claim_redeemer ~datum:claim_ok_datum ~outputs:[]
       ~signatories:[ buyer ] ~lower:0);
  let refund_ok_datum =
    data_constr 0
      [ U.B (Bytes.of_string seller); U.B (Bytes.of_string other_party);
        U.B other_hash; data_i deadline ]
  in
  assert_accept ~msg:"FC06 Refund ignores unread well-typed buyer and hashlock" arts
    (ctx ~redeemer:refund ~datum:refund_ok_datum ~outputs:[]
       ~signatories:[ seller ] ~lower:(deadline + 1));
  let claim_bad_buyer =
    data_constr 0
      [ U.B (Bytes.of_string seller); data_i 0; U.B hashlock; data_i deadline ]
  in
  assert_reject ~msg:"FC06 Claim rejects mistyped buyer" arts
    (ctx ~redeemer:claim_redeemer ~datum:claim_bad_buyer ~outputs:[]
       ~signatories:[ buyer ] ~lower:0)

let test_rename_local_bindings_still_dispatches _ =
  (* Older-route regression on the pre-rewrite FC05 program: renaming Horn
     binder atoms must not change Constr redeemer dispatch or datum-bound
     operands. (The shipped locked dispatch binds Beneficiary/Custodian,
     so this rename shape does not apply there.) *)
  let renamed =
    let source = fc05_source () in
    source
    |> Str.global_replace (Str.regexp_string "Ben") "Recipient"
    |> Str.global_replace (Str.regexp_string "Cust") "Guardian"
    |> Str.global_replace (Str.regexp_string "Pkh") "Key"
  in
  let out = M.compile ~name:"renamed-vault.clog" renamed in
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
  "cardalog_contract_context_fc0506"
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
         "rename_local_bindings_still_dispatches"
         >:: test_rename_local_bindings_still_dispatches ]

let () = run_test_tt_main suite
