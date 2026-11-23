(* Red-first: one public Karda artifact each for FC05/FC06.
   Exact frozen ScriptContext bytes; Constr redeemer dispatch inside the
   artifact; anti-specialization on a second datum set; branch field
   noninterference; native located invalid-source diagnostic.
   Env: KARDA_FC05_PORT / KARDA_FC06_PORT / KARDA_FROZEN_SEMANTIC. *)

open OUnit2
open Cabol_karda
open Cabol_backend

module M = Karda.Surface

(** FAM-1 item 5: the FC05/FC06 ports are locked rewrites (item 4), so
    they compile — the retired constr-case pins below use an embedded
    retired sample keeping the pre-item-4 port shape (plutus: header,
    declared Constrs, Spending narrow, on arms). The ~path labels keep
    the historical port paths. Live FC05/FC06 coverage is in
    locked_route + the item-4 twins. *)
let retired_constr_case_sample =
  {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  ok: 1 = 1
  require["x"] ok
on Cancel:
  ok: 1 = 1
  require["y"] ok
other: reject "nope"
|}

let fc05_port =
  "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda"

let fc06_port =
  "examples/family/contracts/FC06-htlc-hashlock/karda/port.karda"

let read_file _path = retired_constr_case_sample

(** FAM-1 note (lane 90 r20): [read_file] serves the retired constr-case
    sample for the additional ON-state retirement checks; the forward
    assertions read the real locked ports via [read_file_base]. *)

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

(** FAM-1 (lane 90 r20): the retired constr-case sample below refuses with
    KARD-SURFACE-RETIRED when the switch is ON; the forward assertions in
    every test body compile the real locked FC05/FC06 ports in both states. *)
let assert_retired ~label ~path ~phrase src =
  if !Surface.retirement_enabled then (

    match M.compile_located ~path src with
    | { Compile.artifacts = Some _; _ } ->
        assert_failure (label ^ ": retired route must not compile")
    | outcome -> (
        match outcome.Compile.diagnostics with
        | [] -> assert_failure (label ^ ": expected a retirement diagnostic")
        | diagnostic :: _ ->
            assert_equal
              ~msg:(label ^ ": code") ~printer:(fun s -> s)
              "KARD-SURFACE-RETIRED" diagnostic.Diagnostic.code;
            assert_bool
              (label ^ ": expected retired phrase, got: "
              ^ diagnostic.Diagnostic.message)
              (contains_sub ~sub:phrase diagnostic.Diagnostic.message))
  ) else (

    (* Retirement OFF: the older route runs as on main — it never reports
       KARD-SURFACE-RETIRED. Callers with main counterparts pin the exact
       legacy behaviour in their own OFF branches; this generic pin covers
       the lane-new callers. *)
    match M.compile_located ~path src with
    | { Compile.diagnostics; _ } ->
        List.iter
          (fun diagnostic ->
            assert_bool
              (label ^ ": older route must not retire with retirement OFF, got: "
             ^ Diagnostic.to_string diagnostic)
              (diagnostic.Diagnostic.code <> "KARD-SURFACE-RETIRED"))
          diagnostics
  )

(** FAM-1 note (lane 90 r20): the frozen-verdict tables and policy runner
    below drive the real locked ports in both states; the retired sample
    above is what the additional ON-state refusal assertions pin. *)

let read_file_base path = In_channel.with_open_text path In_channel.input_all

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

let fc05_port_base =
  port_path "KARDA_FC05_PORT"
    "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda"

let frozen_path =
  port_path "KARDA_FROZEN_SEMANTIC" "test/family/frozen_semantic_cases.json"

let compile_path path =
  let source = read_file_base path in
  let out = M.compile_located ~path source in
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
  (* FAM-1 rule 4 (lane 90 r20): the forward assertions below run in both
     states against the real locked FC05 port; the retirement diagnostic
     is an additional check when the switch is ON. *)
  (let arts, _ = compile_path fc05_port_base in
   let frozen = load_frozen () in
   let sem, abi =
     run_policy ~label:"FC05" arts "FC05" fc05_semantic_verdicts
       fc05_abi_verdicts 13 6 frozen
   in
   assert_equal 13 sem;
   assert_equal 6 abi
  );
  if !Surface.retirement_enabled then
    assert_retired ~label:"FC05-one-artifact" ~path:fc05_port
      ~phrase:"retired constr-case surface" (read_file fc05_port)


let fc06_port_base =
  port_path "KARDA_FC06_PORT"
    "examples/family/contracts/FC06-htlc-hashlock/karda/port.karda"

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

let test_fc06_one_artifact_frozen_exact _ =
  (* FAM-1 rule 4 (lane 90 r20): the forward assertions below run in both
     states against the real locked FC06 port; the retirement diagnostic
     is an additional check when the switch is ON. *)
  (let arts, _ = compile_path fc06_port_base in
   let frozen = load_frozen () in
   let sem, abi =
     run_policy ~label:"FC06" arts "FC06" fc06_semantic_verdicts
       fc06_abi_verdicts 17 6 frozen
   in
   assert_equal 17 sem;
   assert_equal 6 abi
  );
  if !Surface.retirement_enabled then
    assert_retired ~label:"FC06-one-artifact" ~path:fc06_port
      ~phrase:"retired constr-case surface" (read_file fc06_port)


(** FAM-1 note: the per-vector ScriptContext fixtures that drove the
    retired ports are gone with them. *)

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
  (* FAM-1 rule 4 (lane 90 r20): the forward assertions below run in both
     states against the real locked FC05 port; the retirement diagnostic
     is an additional check when the switch is ON. *)
  (let arts, _ = compile_path fc05_port_base in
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
  );
  if !Surface.retirement_enabled then
    assert_retired ~label:"FC05-anti-specialization" ~path:fc05_port
      ~phrase:"retired constr-case surface" (read_file fc05_port)


let test_fc06_anti_specialization _ =
  (* FAM-1 rule 4 (lane 90 r20): the forward assertions below run in both
     states against the real locked FC06 port; the retirement diagnostic
     is an additional check when the switch is ON. *)
  (let arts, _ = compile_path fc06_port_base in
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
  );
  if !Surface.retirement_enabled then
    assert_retired ~label:"FC06-anti-specialization" ~path:fc06_port
      ~phrase:"retired constr-case surface" (read_file fc06_port)


let test_fc06_strict_validity_after _ =
  (* FAM-1 rule 4 (lane 90 r20): the forward assertions below run in both
     states against the real locked FC06 port; the retirement diagnostic
     is an additional check when the switch is ON. *)
  (let arts, _ = compile_path fc06_port_base in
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
  );
  if !Surface.retirement_enabled then
    assert_retired ~label:"FC06-strict-validity-after" ~path:fc06_port
      ~phrase:"retired constr-case surface" (read_file fc06_port)


let test_malformed_source_located_diagnostic _ =
  (* Constr-case route: Spending validator narrowed as Minting — structural
     primary from Typed.error, not recover_line. *)
  let bad =
    {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Minting $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  require["claim"] signed
on Cancel:
  signed: d`custodian in ctx`tx`signatories
  require["cancel"] signed
other: reject "unknown"
|}
  in
  let out = M.compile_located ~path:"probe-malformed.karda" bad in
  match out.Compile.artifacts with
  | Some _ -> assert_failure "malformed Constr-case purpose must not compile"
  | None -> (
      match out.diagnostics with
      | [] -> assert_failure "expected a diagnostic"
      | d :: _ -> (
          assert_bool "diagnostic has a message" (String.length d.message > 0);
          match d.primary with
          | None -> assert_failure "expected primary location on diagnostic"
          | Some loc ->
              assert_bool "primary line is positive" (loc.line_start > 0);
              assert_bool "primary column is positive" (loc.col_start > 0);
              assert_equal ~msg:"filename" "probe-malformed.karda" loc.filename))

(* Branch noninterference: a field used only by the other arm may be
   type-malformed without rejecting the selected arm. *)
let test_fc05_branch_field_noninterference _ =
  (* FAM-1 rule 4 (lane 90 r20): the forward assertions below run in both
     states against the real locked FC05 port; the retirement diagnostic
     is an additional check when the switch is ON. *)
  (let arts, _ = compile_path fc05_port_base in
    let ben = pkh_string "fc05-ni-ben" in
    let cust = pkh_string "fc05-ni-cust" in
    let claim = data_constr 0 [] in
    let cancel = data_constr 1 [] in
    let cancel_ok_datum =
      data_constr 0
        [ data_i 0; U.B (Bytes.of_string cust);
          U.B (Bytes.of_string "not-int"); U.B (Bytes.of_string "not-int") ]
    in
    assert_accept ~msg:"FC05 Cancel ignores malformed Claim-only datum fields" arts
      (ctx ~redeemer:cancel ~datum:cancel_ok_datum ~outputs:[]
         ~signatories:[ cust ] ~lower:0);
    let claim_ok_datum =
      data_constr 0
        [ U.B (Bytes.of_string ben); data_i 99; data_i 5000; data_i 77 ]
    in
    assert_accept ~msg:"FC05 Claim ignores malformed Cancel-only custodian field"
      arts
      (ctx ~redeemer:claim ~datum:claim_ok_datum
         ~outputs:[ output ~pkh:ben ~lovelace:77 ]
         ~signatories:[ ben ] ~lower:5000);
    let claim_bad_ben =
      data_constr 0
        [ data_i 0; U.B (Bytes.of_string cust); data_i 5000; data_i 77 ]
    in
    assert_reject ~msg:"FC05 Claim rejects malformed beneficiary" arts
      (ctx ~redeemer:claim ~datum:claim_bad_ben
         ~outputs:[ output ~pkh:ben ~lovelace:77 ]
         ~signatories:[ ben ] ~lower:5000)
  );
  if !Surface.retirement_enabled then
    assert_retired ~label:"FC05-branch-field-noninterference" ~path:fc05_port
      ~phrase:"retired constr-case surface" (read_file fc05_port)


let test_fc06_branch_field_noninterference _ =
  (* FAM-1 rule 4 (lane 90 r20): the forward assertions below run in both
     states against the real locked FC06 port; the retirement diagnostic
     is an additional check when the switch is ON. *)
  (let arts, _ = compile_path fc06_port_base in
    let seller = pkh_string "fc06-ni-seller" in
    let buyer = pkh_string "fc06-ni-buyer" in
    let preimage = Bytes.of_string "fc06-ni-preimage-bytes" in
    let hashlock = Cabol_common.Sha256.sha256_bytes preimage in
    let deadline = 8_888 in
    let claim_redeemer = data_constr 0 [ U.B preimage ] in
    let refund = data_constr 1 [] in
    let claim_ok_datum =
      data_constr 0
        [ data_i 0; U.B (Bytes.of_string buyer);
          U.B hashlock; U.B (Bytes.of_string "not-int") ]
    in
    assert_accept ~msg:"FC06 Claim ignores malformed Refund-only datum fields" arts
      (ctx ~redeemer:claim_redeemer ~datum:claim_ok_datum ~outputs:[]
         ~signatories:[ buyer ] ~lower:0);
    let refund_ok_datum =
      data_constr 0
        [ U.B (Bytes.of_string seller); data_i 1; data_i 2; data_i deadline ]
    in
    assert_accept ~msg:"FC06 Refund ignores malformed Claim-only datum fields" arts
      (ctx ~redeemer:refund ~datum:refund_ok_datum ~outputs:[]
         ~signatories:[ seller ] ~lower:(deadline + 1));
    let claim_bad_buyer =
      data_constr 0
        [ U.B (Bytes.of_string seller); data_i 0; U.B hashlock; data_i deadline ]
    in
    assert_reject ~msg:"FC06 Claim rejects malformed buyer" arts
      (ctx ~redeemer:claim_redeemer ~datum:claim_bad_buyer ~outputs:[]
         ~signatories:[ buyer ] ~lower:0)
  );
  if !Surface.retirement_enabled then
    assert_retired ~label:"FC06-branch-field-noninterference" ~path:fc06_port
      ~phrase:"retired constr-case surface" (read_file fc06_port)


let test_rename_local_bindings_still_dispatches _ =
  (* FAM-1 rule 4 (lane 90 r20): the forward renaming/artifact-identity
     assertions below run in both states against the real locked FC05
     port; the retirement diagnostic on the retired sample is an
     additional check when the switch is ON. *)
  (* Structural routing: renaming Constr declaration identifiers must not
     change Constr redeemer dispatch or datum-bound operands. *)
  (let renamed =
     let source = read_file_base fc05_port_base in
     source
     |> Str.global_replace (Str.regexp_string "VaultDatum") "RenamedDatum"
     |> Str.global_replace (Str.regexp_string "Claim") "ArmZero"
     |> Str.global_replace (Str.regexp_string "Cancel") "ArmOne"
   in
   let out = M.compile_located ~path:"renamed-vault.karda" renamed in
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
  );
  if !Surface.retirement_enabled then (
    let renamed =
      let source = read_file fc05_port in
      source
      |> Str.global_replace (Str.regexp_string "VaultDatum") "RenamedDatum"
      |> Str.global_replace (Str.regexp_string "Claim") "ArmZero"
      |> Str.global_replace (Str.regexp_string "Cancel") "ArmOne"
    in
    assert_retired ~label:"renamed-vault-still-dispatches"
      ~path:"renamed-vault.karda" ~phrase:"retired constr-case surface" renamed
  )


let suite =
  "karda_contract_context_fc0506"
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
