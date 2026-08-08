open OUnit2

module V = Cabol_pascard.Recovery_vault
module P = Cabol_pascard.Pascore
module B = Cabol_pascard.Surface_bridge
module Eval = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture
module Envelope = Cabol_pascard.Flagship_envelope
module Arts = Cabol_backend.Backend_artifacts

let specialization ?(deadline = 1000) ?(payout = 40) () =
  { V.beneficiary = Cabol_kernel.Types.Pub_key_hash.of_string "beneficiary";
    custodian = Cabol_kernel.Types.Pub_key_hash.of_string "custodian";
    deadline = Cabol_kernel.Types.Posix_time.of_z (Z.of_int deadline);
    minimum_payout = Cabol_kernel.Types.Lovelace.of_z (Z.of_int payout) }

let ok label = function
  | Ok value -> value
  | Error error -> assert_failure (label ^ ": " ^ error)

let ok_bridge label = function
  | Ok value -> value
  | Error error -> assert_failure (label ^ ": " ^ B.error_to_string error)

let contains text needle =
  let rec loop index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else loop (index + 1)
  in
  String.length needle = 0 || loop 0

let json_string_array_field name text =
  match Yojson.Safe.from_string text with
  | `Assoc fields ->
      (match List.assoc_opt name fields with
       | Some (`List values) ->
           List.filter_map (function `String value -> Some value | _ -> None) values
       | _ -> [])
  | _ -> []

let encoded_site name =
  let buffer = Buffer.create (String.length name * 3) in
  String.iter (fun c -> Printf.bprintf buffer "x%02x" (Char.code c)) name;
  Buffer.contents buffer

let replace_first source needle replacement =
  let rec find index =
    if index + String.length needle > String.length source then None
    else if String.sub source index (String.length needle) = needle then Some index
    else find (index + 1)
  in
  match find 0 with
  | None -> source
  | Some index ->
      String.sub source 0 index ^ replacement
      ^ String.sub source (index + String.length needle)
          (String.length source - index - String.length needle)

let test_source_and_typed_plan _ =
  let plan = ok "build" (V.build ~path:"examples/pascard/canonical_recovery_vault.pascard" (specialization ())) in
  assert_equal "CanonicalRecoveryVault" plan.V.typed.P.name;
  assert_equal [ ("Claim", 0); ("Cancel", 1) ] plan.V.action_tags;
  assert_equal "beneficiary"
    (Cabol_kernel.Types.Pub_key_hash.to_string plan.V.specialization.beneficiary);
  assert_equal (Some Cabol_kernel.Script_context.Spending) plan.V.typed.P.purpose

let test_formatter_roundtrip _ =
  let plan = ok "build" (V.build (specialization ())) in
  let formatted = ok "format" (V.format plan) in
  assert_bool "canonical enum" (String.contains formatted '(');
  assert_bool "canonical projection" (String.contains formatted '.');
  assert_bool "no synthetic redeemer" (not (String.contains formatted '_'));
  assert_bool "no residual directive" (not (String.contains formatted '['));
  let reparsed = ok_bridge "parse formatted" (B.of_string formatted) in
  assert_bool "semantic equality" (P.equal_semantic plan.V.typed reparsed);
  let reparsed_plan = ok "checked formatted source" (V.compile_checked_source formatted) in
  assert_bool "checked semantic equality"
    (P.equal_semantic plan.V.typed reparsed_plan.V.plan.V.typed);
  assert_equal formatted (ok "format again" (V.format reparsed_plan.V.plan))

let test_general_specialization _ =
  let plan = ok "dynamic build" (V.build (specialization ~deadline:123 ~payout:77 ())) in
  assert_equal (Z.of_int 123)
    (Cabol_kernel.Types.Posix_time.to_z plan.V.specialization.deadline);
  assert_equal (Z.of_int 77)
    (Cabol_kernel.Types.Lovelace.to_z plan.V.specialization.minimum_payout);
  let compiled = ok "dynamic compile" (V.compile plan) in
  assert_bool "dynamic artifact" (compiled.V.artifact.pretty_uplc_bytes > 0)

let test_swapped_constructor_order _ =
  let source =
    "program CanonicalRecoveryVault;\nparams Context\npurpose spending\n"
    ^ "type RecoveryAction = (Cancel, Claim);\nbegin\n"
    ^ "case Context.Redeemer of\nCancel: begin\n"
    ^ "require Context.Tx.SignedBy(custodian);\naccept\nend;\n"
    ^ "Claim: begin\nrequire Context.Tx.SignedBy(beneficiary);\n"
    ^ "require Context.Validity.StartsAtOrAfter(123);\n"
    ^ "require Context.Tx.ValuePaidToAtLeast(beneficiary, 77);\naccept\nend\n"
    ^ "end\nend.\n"
  in
  let compiled = ok "swapped compile" (V.compile_checked_source source) in
  assert_equal [ ("Cancel", 0); ("Claim", 1) ] compiled.V.plan.V.action_tags;
  assert_bool "swapped fingerprint differs"
    (compiled.V.artifact.fingerprint
     <> (ok "nominal compile" (V.compile_source (specialization ())))
          .V.artifact.fingerprint)

let spending_data ~redeemer ~signatories ~validity_lower ~outputs =
  Fx.to_script_context_data
    ~output_addrs:outputs ~signatories ~validity_lower
    (Fx.Spending
       { tx_id = "fc05"; out_index = 0; redeemer_int = redeemer;
         deadline_posix_ms = 0; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = "beneficiary" })

let replace_at index value values =
  let rec loop index = function
    | [] -> None
    | _ :: rest when index = 0 -> Some (value :: rest)
    | head :: rest when index > 0 ->
        (match loop (index - 1) rest with
         | None -> None
         | Some rest -> Some (head :: rest))
    | _ -> None
  in
  loop index values

let alter_txinfo_field field value data =
  match data with
  | U.Constr (context_tag,
              [ U.Constr (txinfo_tag, fields); redeemer; purpose ]) ->
      (match replace_at field value fields with
       | Some fields ->
           U.Constr (context_tag,
             [ U.Constr (txinfo_tag, fields); redeemer; purpose ])
       | None -> data)
  | _ -> data

let alter_redeemer value data =
  match data with
  | U.Constr (context_tag, [ txinfo; _; purpose ]) ->
      U.Constr (context_tag, [ txinfo; value; purpose ])
  | _ -> data

let test_live_same_artifact_matrix _ =
  let compiled = ok "live compile" (V.compile_source (specialization ())) in
  let retained_artifact = compiled.V.artifact in
  let fingerprint = retained_artifact.V.fingerprint in
  let same_artifact () =
    assert_bool "retained artifact identity" (retained_artifact == compiled.V.artifact);
    assert_equal fingerprint retained_artifact.V.fingerprint
  in
  let accept label data =
    same_artifact ();
    (match V.evaluate_artifact retained_artifact data with
     | Eval.Success (Eval.VConst U.Unit) -> ()
     | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
     | Eval.Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
     | Eval.Success _ -> assert_failure (label ^ " returned non-unit success"));
    same_artifact ()
  in
  let reject label data =
    same_artifact ();
    (match V.evaluate_artifact retained_artifact data with
     | Eval.Failure _ -> ()
     | Eval.Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
     | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted"));
    same_artifact ()
  in
  let claim outputs signers lower =
    spending_data ~redeemer:0 ~signatories:signers ~validity_lower:lower ~outputs
  in
  accept "claim"
    (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000);
  reject "missing beneficiary"
    (claim [ ("beneficiary", 40) ] [] 1000);
  reject "early claim"
    (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 999);
  reject "underpayment"
    (claim [ ("beneficiary", 39) ] [ "beneficiary" ] 1000);
  reject "wrong address"
    (claim [ ("custodian", 40) ] [ "beneficiary" ] 1000);
  let eight = List.init 8 (fun _ -> ("beneficiary", 5)) in
  accept "eight outputs" (claim eight [ "beneficiary" ] 1000);
  let nine = List.init 9 (fun _ -> ("beneficiary", 5)) in
  reject "nine outputs" (claim nine [ "beneficiary" ] 1000);
  accept "cancel"
    (spending_data ~redeemer:1 ~signatories:[ "custodian" ] ~validity_lower:0
       ~outputs:[ ("not-claim", 0) ]);
  reject "missing custodian"
    (spending_data ~redeemer:1 ~signatories:[] ~validity_lower:0
       ~outputs:[ ("not-claim", 0) ]);
  reject "unknown tag"
    (spending_data ~redeemer:2 ~signatories:[ "beneficiary" ] ~validity_lower:1000
       ~outputs:[ ("beneficiary", 40) ]);
  reject "non-integer tag"
    (alter_redeemer (U.B (Bytes.of_string "not-an-integer"))
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  accept "duplicate signer"
    (claim [ ("beneficiary", 40) ] [ "beneficiary"; "beneficiary" ] 1000);
  reject "malformed signer element"
    (alter_txinfo_field 8 (U.DataList [ U.I Z.zero ])
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  reject "malformed in-bound output"
    (alter_txinfo_field 2 (U.DataList [ U.I Z.zero ])
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  accept "cancel is lazy over claim data"
    (alter_txinfo_field 2 (U.B (Bytes.of_string "malformed-outputs"))
       (alter_txinfo_field 7 (U.B (Bytes.of_string "malformed-validity"))
          (spending_data ~redeemer:1 ~signatories:[ "custodian" ]
             ~validity_lower:0 ~outputs:[ ("not-claim", 0) ])));
  same_artifact ()

let test_case_insensitive_constructor_identity _ =
  let canonical = ok "canonical source" (V.canonical_source (specialization ())) in
  let source =
    replace_first
      (replace_first
         (replace_first canonical "Claim, Cancel" "claim, CANCEL")
         "Claim: begin" "claim: begin")
      "Cancel: begin" "CANCEL: begin"
  in
  let compiled = ok "mixed-case FC05 source" (V.compile_checked_source source) in
  assert_equal [ ("claim", 0); ("CANCEL", 1) ] compiled.V.plan.V.action_tags;
  (match V.evaluate compiled
     (spending_data ~redeemer:0 ~signatories:[ "beneficiary" ]
        ~validity_lower:1000 ~outputs:[ ("beneficiary", 40) ]) with
   | Eval.Success (Eval.VConst U.Unit) -> ()
   | Eval.Failure message -> assert_failure ("mixed-case Claim rejected: " ^ message)
   | Eval.Unsupported message -> assert_failure ("mixed-case Claim unsupported: " ^ message)
   | Eval.Success _ -> assert_failure "mixed-case Claim returned non-unit success");
  (match V.evaluate compiled
     (spending_data ~redeemer:1 ~signatories:[ "custodian" ]
        ~validity_lower:0 ~outputs:[ ("not-claim", 0) ]) with
   | Eval.Success (Eval.VConst U.Unit) -> ()
   | Eval.Failure message -> assert_failure ("mixed-case Cancel rejected: " ^ message)
   | Eval.Unsupported message -> assert_failure ("mixed-case Cancel unsupported: " ^ message)
   | Eval.Success _ -> assert_failure "mixed-case Cancel returned non-unit success")

let test_repeated_build_determinism _ =
  let first = ok "first compile" (V.compile_source (specialization ())) in
  let second = ok "second compile" (V.compile_source (specialization ())) in
  assert_bool "typed plans semantically equal"
    (P.equal_semantic first.V.plan.V.typed second.V.plan.V.typed);
  assert_equal first.V.plan.V.action_tags second.V.plan.V.action_tags;
  assert_equal first.V.artifact.V.backend.Arts.uplc_text
    second.V.artifact.V.backend.Arts.uplc_text;
  assert_equal first.V.artifact.V.backend.Arts.uplc_compact_text
    second.V.artifact.V.backend.Arts.uplc_compact_text;
  assert_equal first.V.artifact.V.backend.Arts.source_map_v3
    second.V.artifact.V.backend.Arts.source_map_v3;
  assert_equal first.V.artifact.V.backend.Arts.structural_report
    second.V.artifact.V.backend.Arts.structural_report;
  assert_equal first.V.artifact.V.backend.Arts.residual_mode
    second.V.artifact.V.backend.Arts.residual_mode;
  assert_equal first.V.artifact.V.fingerprint second.V.artifact.V.fingerprint

let test_compile_one_retained_artifact _ =
  let plan = ok "build" (V.build (specialization ())) in
  let compiled = ok "compile" (V.compile plan) in
  assert_bool "UPLC non-empty" (compiled.V.artifact.pretty_uplc_bytes > 0);
  assert_bool "fingerprint non-empty" (String.length compiled.V.artifact.fingerprint > 0);
  assert_bool "source map non-empty" (compiled.V.artifact.source_map_bytes > 0);
  let evidence =
    match V.source_map_evidence compiled.V.artifact with
    | Ok evidence -> evidence
    | Error message -> assert_failure ("source-map evidence: " ^ message)
  in
  let expected_sites =
    [ "fc05.redeemer.projection"; "fc05.case.dispatch";
      "fc05.claim.label"; "fc05.claim.signer"; "fc05.claim.validity";
      "fc05.claim.paid.loop"; "fc05.claim.paid.projection";
      "fc05.claim.paid.filter"; "fc05.claim.paid.sum";
      "fc05.claim.paid.threshold"; "fc05.claim.paid.overflow";
      "fc05.claim.terminal"; "fc05.cancel.label"; "fc05.cancel.signer";
      "fc05.cancel.terminal" ]
  in
  assert_equal (List.sort String.compare expected_sites)
    (List.sort String.compare (List.map (fun site -> site.V.stable_name) evidence));
  List.iter
    (fun site ->
      assert_equal "<canonical-recovery-vault>" site.V.loc.Cabol_common.Ast.filename;
      assert_bool (site.V.stable_name ^ " has a real line")
        (site.V.loc.Cabol_common.Ast.line_start > 0);
      assert_bool (site.V.stable_name ^ " has a real column span")
        (site.V.loc.Cabol_common.Ast.col_end >= site.V.loc.Cabol_common.Ast.col_start))
    evidence;
  List.iter
    (fun name ->
      match List.find_opt (fun site -> site.V.stable_name = name) evidence with
      | Some site -> assert_equal V.Retained_but_unemitted site.V.status
      | None -> assert_failure ("missing retained-only site " ^ name))
    [ "fc05.claim.label"; "fc05.claim.terminal";
      "fc05.cancel.label"; "fc05.cancel.terminal" ];
  (match compiled.V.artifact.V.backend.Cabol_backend.Backend_artifacts.source_map_v3 with
   | None -> assert_failure "FC05 source map was not emitted"
       | Some map ->
       (match Envelope.validate_source_map_v3 map with
        | Error message -> assert_failure ("invalid FC05 source map: " ^ message)
        | Ok metrics ->
            assert_bool "source map has mappings" (metrics.Envelope.decoded_vlq_segments > 0));
       let names = json_string_array_field "names" map in
       let expected_names =
         [ "fc05.redeemer.projection"; "fc05.case.dispatch";
           "fc05.claim.signer"; "fc05.claim.validity";
           "fc05.claim.paid.loop"; "fc05.claim.paid.projection";
           "fc05.claim.paid.filter"; "fc05.claim.paid.sum";
           "fc05.claim.paid.threshold"; "fc05.claim.paid.overflow";
           "fc05.cancel.signer" ]
       in
       let mapped_names =
         match Envelope.mapped_source_map_names map with
         | Ok names -> names
         | Error message -> assert_failure ("mapped source-map names: " ^ message)
       in
       let mapped_name name =
         let encoded = encoded_site name in
         List.exists
           (fun candidate -> contains candidate encoded)
           mapped_names
       in
       List.iter
         (fun name ->
            let encoded = encoded_site name in
            if not (List.exists (fun candidate -> contains candidate encoded) names) then
              assert_failure
                ("source map name " ^ name ^ " is absent from the parsed names array"))
         expected_names;
       List.iter
         (fun name ->
           assert_bool ("source map mapping for " ^ name)
             (mapped_name name))
         expected_names;
       List.iter
         (fun name ->
           assert_bool ("retained-only site was emitted: " ^ name)
             (not (mapped_name name)))
         [ "fc05.claim.label"; "fc05.claim.terminal";
           "fc05.cancel.label"; "fc05.cancel.terminal" ];
      assert_equal [ "<canonical-recovery-vault>" ]
         (json_string_array_field "sources" map));
  List.iter
    (fun name ->
      match List.find_opt (fun site -> site.V.stable_name = name) evidence with
      | Some site -> assert_equal V.Mapped site.V.status
      | None -> assert_failure ("missing executable site " ^ name))
    [ "fc05.redeemer.projection"; "fc05.case.dispatch";
      "fc05.claim.signer"; "fc05.claim.validity";
      "fc05.claim.paid.loop"; "fc05.claim.paid.projection";
      "fc05.claim.paid.filter"; "fc05.claim.paid.sum";
      "fc05.claim.paid.threshold"; "fc05.claim.paid.overflow";
      "fc05.cancel.signer" ];
  assert_equal "beneficiary" (Cabol_kernel.Types.Pub_key_hash.to_string compiled.V.plan.V.specialization.beneficiary)

let test_bounded_envelope_evidence _ =
  let compiled = ok "evidence compile" (V.compile_source (specialization ())) in
  let data redeemer signers lower outputs =
    Fx.to_script_context_data ~output_addrs:outputs ~signatories:signers
      ~validity_lower:lower
      (Fx.Spending { tx_id = "fc05"; out_index = 0; redeemer_int = redeemer;
                     deadline_posix_ms = 0; lovelace_have = 100;
                     lovelace_need = 0; datum_beneficiary = "beneficiary" })
  in
  let evidence =
    V.measure_artifact ~timeout_seconds:2.0 compiled.V.artifact
      ~claim_data:(data 0 [ "beneficiary" ] 1000 [ ("beneficiary", 40) ])
      ~cancel_data:(data 1 [ "custodian" ] 0 [ ("not-claim", 0) ])
  in
  let assert_bytes label = function
    | V.Measured_bytes bytes ->
        assert_bool (label ^ " positive") (bytes > 0);
        Printf.printf "FC05 measured %s bytes: %d\n%!" label bytes
    | V.Unavailable_bytes reason ->
        assert_bool (label ^ " unavailable has reason") (String.length reason > 0)
  in
  let assert_cost label = function
    | V.Measured_cost { cpu; memory } ->
        assert_bool (label ^ " CPU positive") (cpu > 0);
        assert_bool (label ^ " memory positive") (memory > 0);
        Printf.printf "FC05 measured %s cost: cpu=%d memory=%d\n%!" label cpu memory
    | V.Unavailable_cost reason ->
        assert_bool (label ^ " unavailable has reason") (String.length reason > 0)
  in
  assert_bytes "flat" evidence.V.flat_bytes;
  assert_bytes "double-CBOR" evidence.V.double_cbor_bytes;
  assert_cost "Claim" evidence.V.claim_cost;
  assert_cost "Cancel" evidence.V.cancel_cost;
  assert_equal compiled.V.artifact.V.fingerprint evidence.V.build_fingerprint

let test_measurement_unavailable_is_honest _ =
  let compiled = ok "unavailable evidence compile" (V.compile_source (specialization ())) in
  let data redeemer signers lower outputs =
    Fx.to_script_context_data ~output_addrs:outputs ~signatories:signers
      ~validity_lower:lower
      (Fx.Spending { tx_id = "fc05"; out_index = 0; redeemer_int = redeemer;
                     deadline_posix_ms = 0; lovelace_have = 100;
                     lovelace_need = 0; datum_beneficiary = "beneficiary" })
  in
  let evidence =
    V.measure_artifact ~command:"/definitely/missing/pluc" ~timeout_seconds:0.1
      compiled.V.artifact
      ~claim_data:(data 0 [ "beneficiary" ] 1000 [ ("beneficiary", 40) ])
      ~cancel_data:(data 1 [ "custodian" ] 0 [ ("not-claim", 0) ])
  in
  let assert_unavailable label = function
    | V.Unavailable_bytes reason ->
        assert_bool (label ^ " has actionable reason") (String.length reason > 0)
    | V.Measured_bytes _ -> assert_failure (label ^ " was fabricated as measured")
  in
  let assert_cost_unavailable label = function
    | V.Unavailable_cost reason ->
        assert_bool (label ^ " has actionable reason") (String.length reason > 0)
    | V.Measured_cost _ -> assert_failure (label ^ " was fabricated as measured")
  in
  assert_unavailable "missing PluC flat" evidence.V.flat_bytes;
  assert_unavailable "missing PluC double-CBOR" evidence.V.double_cbor_bytes;
  assert_cost_unavailable "missing PluC Claim cost" evidence.V.claim_cost;
  assert_cost_unavailable "missing PluC Cancel cost" evidence.V.cancel_cost;
  assert_equal compiled.V.artifact.V.fingerprint evidence.V.build_fingerprint

let test_source_map_name_presence_is_not_mapping _ =
  let map =
    "{\"version\":3,\"sources\":[\"fixture.pascard\"],"
    ^ "\"names\":[\"present\",\"present-but-unmapped\"],"
    ^ "\"mappings\":\"AAAAA\"}"
  in
  (match Envelope.mapped_source_map_names map with
   | Error message -> assert_failure ("valid source map rejected: " ^ message)
   | Ok names ->
       assert_equal [ "present" ] names);
  (match
     Envelope.mapped_source_map_names
       ("{\"version\":3,\"sources\":[\"fixture.pascard\"],"
       ^ "\"names\":[\"present\"],\"mappings\":\"!\"}")
   with
   | Ok _ -> assert_failure "malformed source map was accepted"
   | Error message -> assert_bool "malformed source map reason" (String.length message > 0))

let test_source_association_rejects_bad_spelling _ =
  let bad =
    { (specialization ()) with
      beneficiary = Cabol_kernel.Types.Pub_key_hash.of_string "not-a valid-pkh" }
  in
  match V.build bad with
  | Ok _ -> assert_failure "invalid PKH teaching spelling was accepted"
  | Error message -> assert_bool "actionable PKH diagnostic" (String.length message > 0)

let test_negative_admission_matrix _ =
  let source = ok "canonical source" (V.canonical_source (specialization ())) in
  let rejected label candidate =
    match V.compile_checked_source candidate with
    | Ok _ -> assert_failure (label ^ " was admitted")
    | Error message -> assert_bool (label ^ " diagnostic") (String.length message > 0)
  in
  rejected "wrong purpose" (replace_first source "purpose spending" "purpose minting");
  rejected "missing purpose" (replace_first source "purpose spending\n" "");
  rejected "unknown projection" (replace_first source "Context.Redeemer" "Context.Datum");
  rejected "extra branch statement"
    (replace_first source "    accept\n  end;" "    accept\n    accept\n  end;");
  rejected "duplicate branch label"
    (replace_first source "  Cancel: begin" "  Claim: begin");
  rejected "negative payout"
    (replace_first source "ValuePaidToAtLeast(beneficiary, 40)"
       "ValuePaidToAtLeast(beneficiary, -40)");
  rejected "out of range literal"
    (replace_first source "ValuePaidToAtLeast(beneficiary, 40)"
       "ValuePaidToAtLeast(beneficiary, 999999999999999999999999999999)");
  rejected "wrong paid address"
    (replace_first source "ValuePaidToAtLeast(beneficiary, 40)"
       "ValuePaidToAtLeast(other, 40)");
  rejected "misspelled constructor" (replace_first source "Claim: begin" "Clam: begin");
  rejected "extra trailing source" (source ^ "program Another;\nbegin\naccept\nend.\n");
  rejected "malformed input" (replace_first source "end.\n" "end\n");
  rejected "noncanonical accept separator"
    (replace_first source "    accept\n  end;" "    accept;\n  end;");
  rejected "reordered claim predicates"
    (replace_first source
       "require Context.Tx.SignedBy(beneficiary);\n    require Context.Validity.StartsAtOrAfter(1000);"
       "require Context.Validity.StartsAtOrAfter(1000);\n    require Context.Tx.SignedBy(beneficiary);");
  let missing_cancel =
    replace_first source "Cancel: begin" ""
  in
  if contains missing_cancel "Cancel: begin" then
    assert_failure "negative-test mutation did not remove cancel branch";
  rejected "missing cancel branch" missing_cancel;
  let changed_source = replace_first source "beneficiary" "other" in
  (match V.compile_checked_source changed_source with
   | Ok _ -> assert_failure "tampered retained source was compiled"
   | Error _ -> ())

let test_parallel_determinism _ =
  (* This is deliberately a serialized-parser test: Parse.of_string holds its
     mutex across the complete Menhir/RD operation.  It must not be changed
     back to an unsynchronized parser smoke test. *)
  let jobs =
    List.init 8 (fun index ->
      Domain.spawn (fun () ->
        let spec = if index mod 2 = 0 then specialization () else specialization ~deadline:123 ~payout:77 () in
        V.compile_source spec))
  in
  let results = List.map Domain.join jobs in
  let compiled = List.map (ok "parallel compile") results in
  let first =
    match compiled with
    | value :: _ -> value
    | [] -> assert_failure "parallel compile returned no results"
  in
  List.iteri
    (fun index value ->
      let expected = if index mod 2 = 0 then specialization () else specialization ~deadline:123 ~payout:77 () in
      assert_equal expected.V.deadline value.V.plan.V.specialization.V.deadline;
      assert_equal expected.V.minimum_payout value.V.plan.V.specialization.V.minimum_payout;
      if index mod 2 = 0 then begin
        assert_equal first.V.artifact.V.backend.Arts.uplc_text value.V.artifact.V.backend.Arts.uplc_text;
        assert_equal first.V.artifact.V.backend.Arts.uplc_compact_text
          value.V.artifact.V.backend.Arts.uplc_compact_text;
        assert_equal first.V.artifact.V.backend.Arts.source_map_v3 value.V.artifact.V.backend.Arts.source_map_v3;
        assert_equal first.V.artifact.V.backend.Arts.structural_report
          value.V.artifact.V.backend.Arts.structural_report;
        assert_equal first.V.artifact.V.backend.Arts.residual_mode
          value.V.artifact.V.backend.Arts.residual_mode;
        assert_equal first.V.artifact.V.fingerprint value.V.artifact.V.fingerprint
      end)
    compiled

let suite =
  "recovery-vault"
  >::: [ "source and typed plan" >:: test_source_and_typed_plan;
        "formatter roundtrip" >:: test_formatter_roundtrip;
        "general specialization" >:: test_general_specialization;
        "swapped constructor order" >:: test_swapped_constructor_order;
        "live same artifact matrix" >:: test_live_same_artifact_matrix;
        "case-insensitive constructor identity" >:: test_case_insensitive_constructor_identity;
        "repeated build determinism" >:: test_repeated_build_determinism;
        "negative admission matrix" >:: test_negative_admission_matrix;
        "parallel determinism" >:: test_parallel_determinism;
        "one retained artifact" >:: test_compile_one_retained_artifact;
        "bounded envelope evidence" >:: test_bounded_envelope_evidence;
        "unavailable measurement is honest" >:: test_measurement_unavailable_is_honest;
        "source-map names are actual mappings" >:: test_source_map_name_presence_is_not_mapping;
        "bad pkh spelling" >:: test_source_association_rejects_bad_spelling ]

let () = run_test_tt_main suite
