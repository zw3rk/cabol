open OUnit2

module V = Pascard_legacy_regression.Recovery_vault
module Opt = Cabol_common.Optimization_level
module P = Cabol_pascard.Pascore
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

let generated_name_for name =
  "a4g_" ^ encoded_site "scope" ^ "_" ^ encoded_site name ^ "_"
  ^ encoded_site "role" ^ "_0"

let generated_name_for_role ?(index = 0)
    ?(scope = "<canonical-recovery-vault>:FC05") name role =
  "a4g_" ^ encoded_site scope ^ "_" ^ encoded_site name ^ "_"
  ^ encoded_site role ^ "_" ^ string_of_int index

let generated_names_with_role names role =
  List.filter
    (fun name ->
      match String.split_on_char '_' name with
      | [ "a4g"; _; _; encoded_role; _ ] ->
          String.equal encoded_role (encoded_site role)
      | _ -> false)
    names

let generated_name_matches name stable_name =
  let encoded_component_is_valid text =
    let is_lower_hex c =
      (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
    in
    let rec loop index =
      if index = String.length text then String.length text > 0
      else if text.[index] <> 'x' || index + 2 >= String.length text then false
      else if not (is_lower_hex text.[index + 1])
              || not (is_lower_hex text.[index + 2]) then false
      else loop (index + 3)
    in
    loop 0
  in
  let decimal_index_is_valid text =
    String.length text > 0
    && String.for_all (fun c -> c >= '0' && c <= '9') text
  in
  match String.split_on_char '_' name with
  | [ "a4g"; encoded_scope; encoded_site_component; encoded_role; index ] ->
      encoded_component_is_valid encoded_scope
      && encoded_component_is_valid encoded_site_component
      && String.equal encoded_site_component (encoded_site stable_name)
      && encoded_component_is_valid encoded_role
      && decimal_index_is_valid index
  | _ -> false

let source_map ~sources ~names mappings =
  let string_array values = `List (List.map (fun value -> `String value) values) in
  Yojson.Safe.to_string
    (`Assoc
      [ ("version", `Int 3); ("sources", string_array sources);
        ("names", string_array names); ("mappings", `String mappings) ])

let encode_vlq value =
  let base64 digit =
    if digit < 26 then Char.chr (Char.code 'A' + digit)
    else if digit < 52 then Char.chr (Char.code 'a' + digit - 26)
    else if digit < 62 then Char.chr (Char.code '0' + digit - 52)
    else if digit = 62 then '+'
    else '/'
  in
  let raw = if value < 0 then ((-value) * 2) + 1 else value * 2 in
  let rec loop raw buffer =
    let digit = raw land 31 in
    let rest = raw lsr 5 in
    Buffer.add_char buffer (base64 (if rest = 0 then digit else digit lor 32));
    if rest = 0 then Buffer.contents buffer else loop rest buffer
  in
  loop raw (Buffer.create 4)

let located_mapping_mappings ~line ~column =
  String.concat ""
    [ encode_vlq 0; encode_vlq 0; encode_vlq line; encode_vlq column ]

let named_mapping_mappings ~line ~column =
  located_mapping_mappings ~line ~column ^ encode_vlq 0

let named_source_map ~source ~name ~line ~column =
  source_map ~sources:[ source ] ~names:[ name ]
    (named_mapping_mappings ~line ~column)

let located_source_map ~source ~name ~line ~column =
  source_map ~sources:[ source ] ~names:[ name ]
    (located_mapping_mappings ~line ~column)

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

let alter_context_tag tag data =
  match data with
  | U.Constr (_, fields) -> U.Constr (tag, fields)
  | _ -> data

let alter_context_fields transform data =
  match data with
  | U.Constr (context_tag, fields) ->
      U.Constr (context_tag, transform fields)
  | _ -> data

let alter_txinfo_tag tag data =
  match data with
  | U.Constr (context_tag,
              [ U.Constr (_, fields); redeemer; purpose ]) ->
      U.Constr (context_tag, [ U.Constr (tag, fields); redeemer; purpose ])
  | _ -> data

let alter_txinfo_fields transform data =
  match data with
  | U.Constr (context_tag,
              [ U.Constr (txinfo_tag, fields); redeemer; purpose ]) ->
      U.Constr (context_tag,
        [ U.Constr (txinfo_tag, transform fields); redeemer; purpose ])
  | _ -> data

let alter_validity_range_tag tag data =
  alter_txinfo_fields (function
    | first :: second :: third :: fourth :: fifth :: sixth :: seventh
      :: U.Constr (_, range_fields) :: rest ->
        first :: second :: third :: fourth :: fifth :: sixth :: seventh
        :: U.Constr (tag, range_fields) :: rest
    | fields -> fields)
    data

let drop_at index values =
  let rec loop index = function
    | [] -> []
    | _ :: rest when index = 0 -> rest
    | head :: rest when index > 0 -> head :: loop (index - 1) rest
    | values -> values
  in
  loop index values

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
  reject "claim with wrong validity-range constructor tag"
    (alter_validity_range_tag Z.one
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  reject "missing beneficiary"
    (claim [ ("beneficiary", 40) ] [] 1000);
  reject "early claim"
    (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 999);
  reject "underpayment"
    (claim [ ("beneficiary", 39) ] [ "beneficiary" ] 1000);
  reject "wrong address"
    (claim [ ("custodian", 40) ] [ "beneficiary" ] 1000);
  (* Lane 97: every output counts — including byte-identical ones. *)
  let eight = List.init 8 (fun i -> ("beneficiary", i + 5)) in
  accept "eight outputs" (claim eight [ "beneficiary" ] 1000);
  accept "eight identical outputs"
    (claim (List.init 8 (fun _ -> ("beneficiary", 5))) [ "beneficiary" ] 1000);
  accept "nine outputs" (claim (List.init 9 (fun i -> ("beneficiary", i + 5))) [ "beneficiary" ] 1000);
  let eight_signers =
    "beneficiary" :: List.init 7 (fun index -> "claim-signer-" ^ string_of_int index)
  in
  accept "claim with exactly eight well-formed signers"
    (claim [ ("beneficiary", 40) ] eight_signers 1000);
  let nine_signers = eight_signers @ [ "claim-signer-8" ] in
  accept "claim with a ninth well-formed signer"
    (claim [ ("beneficiary", 40) ] nine_signers 1000);
  accept "cancel"
    (spending_data ~redeemer:1 ~signatories:[ "custodian" ] ~validity_lower:0
       ~outputs:[ ("not-claim", 0) ]);
  let eight_cancel_signers =
    "custodian" :: List.init 7 (fun index -> "cancel-signer-" ^ string_of_int index)
  in
  accept "cancel with exactly eight well-formed signers"
    (spending_data ~redeemer:1 ~signatories:eight_cancel_signers
       ~validity_lower:0 ~outputs:[ ("not-claim", 0) ]);
  let nine_cancel_signers = eight_cancel_signers @ [ "cancel-signer-8" ] in
  accept "cancel with a ninth well-formed signer"
    (spending_data ~redeemer:1 ~signatories:nine_cancel_signers
       ~validity_lower:0 ~outputs:[ ("not-claim", 0) ]);
  reject "missing custodian"
    (spending_data ~redeemer:1 ~signatories:[] ~validity_lower:0
       ~outputs:[ ("not-claim", 0) ]);
  reject "unknown tag"
    (spending_data ~redeemer:2 ~signatories:[ "beneficiary" ] ~validity_lower:1000
       ~outputs:[ ("beneficiary", 40) ]);
  reject "non-integer tag"
    (alter_redeemer (U.B (Bytes.of_string "not-an-integer"))
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  reject "wrong ScriptContext constructor tag"
    (alter_context_tag Z.one
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  reject "ScriptContext with a missing field"
    (alter_context_fields (drop_at 2)
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  reject "ScriptContext with an extra field"
    (alter_context_fields (fun fields -> fields @ [ U.I Z.zero ])
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  reject "wrong TxInfo constructor tag"
    (alter_txinfo_tag Z.one
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  reject "TxInfo with a missing field"
    (alter_txinfo_fields (drop_at 15)
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  reject "TxInfo with an extra field"
    (alter_txinfo_fields (fun fields -> fields @ [ U.I Z.zero ])
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  accept "duplicate signer"
    (claim [ ("beneficiary", 40) ] [ "beneficiary"; "beneficiary" ] 1000);
  reject "malformed signer element"
    (alter_txinfo_field 8 (U.DataList [ U.I Z.zero ])
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  accept "claim authorized signer followed by malformed signer element"
    (alter_txinfo_field 8
       (U.DataList [ U.B (Bytes.of_string "beneficiary"); U.I Z.zero ])
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  accept "cancel authorized signer followed by malformed signer element"
    (alter_txinfo_field 8
       (U.DataList [ U.B (Bytes.of_string "custodian"); U.I Z.zero ])
       (spending_data ~redeemer:1 ~signatories:[ "custodian" ]
          ~validity_lower:0 ~outputs:[ ("not-claim", 0) ]));
  reject "malformed in-bound output"
    (alter_txinfo_field 2 (U.DataList [ U.I Z.zero ])
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  reject "claim is strict over malformed validity"
    (alter_txinfo_field 7 (U.B (Bytes.of_string "malformed-validity"))
       (claim [ ("beneficiary", 40) ] [ "beneficiary" ] 1000));
  accept "cancel is lazy over malformed Claim-only outputs"
    (alter_txinfo_field 2 (U.B (Bytes.of_string "malformed-outputs"))
       (spending_data ~redeemer:1 ~signatories:[ "custodian" ]
          ~validity_lower:0 ~outputs:[ ("not-claim", 0) ]));
  accept "cancel is lazy over malformed Claim-only validity"
    (alter_txinfo_field 7 (U.B (Bytes.of_string "malformed-validity"))
       (spending_data ~redeemer:1 ~signatories:[ "custodian" ]
          ~validity_lower:0 ~outputs:[ ("not-claim", 0) ]));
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
  (* Ruling 25: retained-artifact fidelity pins the O1 lowering. *)
  let plan = ok "build" (V.build (specialization ())) in
  let compiled = ok "compile" (V.compile ~requested_optimization:Opt.O1 plan) in
  assert_bool "UPLC non-empty" (compiled.V.artifact.pretty_uplc_bytes > 0);
  assert_bool "fingerprint non-empty" (String.length compiled.V.artifact.fingerprint > 0);
  assert_bool "source map non-empty" (compiled.V.artifact.source_map_bytes > 0);
  let evidence =
    match V.source_map_evidence compiled.V.artifact with
    | Ok evidence -> evidence
    | Error message -> assert_failure ("source-map evidence: " ^ message)
  in
  let expected_site_order =
    [ "fc05.redeemer.projection"; "fc05.claim.label";
      "fc05.cancel.label"; "fc05.case.dispatch";
      "fc05.claim.signer"; "fc05.claim.validity";
      "fc05.claim.paid.loop"; "fc05.claim.paid.projection";
      "fc05.claim.paid.filter"; "fc05.claim.paid.sum";
      "fc05.claim.paid.threshold"; "fc05.claim.paid.overflow";
      "fc05.claim.terminal"; "fc05.cancel.signer";
      "fc05.cancel.terminal" ]
  in
  assert_equal expected_site_order
    (List.map (fun site -> site.V.stable_name) evidence);
  let expected_locations =
    [ ("fc05.redeemer.projection", 6, 8, 6, 24);
      ("fc05.claim.label", 4, 24, 4, 29);
      ("fc05.cancel.label", 4, 31, 4, 37);
      ("fc05.case.dispatch", 6, 3, 17, 4);
      ("fc05.claim.signer", 8, 5, 8, 45);
      ("fc05.claim.validity", 9, 5, 9, 51);
      ("fc05.claim.paid.loop", 10, 1, 10, 55);
      ("fc05.claim.paid.projection", 10, 1, 10, 55);
      ("fc05.claim.paid.filter", 10, 1, 10, 55);
      ("fc05.claim.paid.sum", 10, 1, 10, 55);
      ("fc05.claim.paid.threshold", 10, 1, 10, 55);
      ("fc05.claim.paid.overflow", 10, 1, 10, 55);
      ("fc05.claim.terminal", 11, 5, 11, 11);
      ("fc05.cancel.signer", 14, 1, 14, 39);
      ("fc05.cancel.terminal", 15, 5, 15, 11) ]
  in
  assert_equal expected_locations
    (List.map
       (fun site ->
         (site.V.stable_name, site.V.loc.Cabol_common.Ast.line_start,
          site.V.loc.Cabol_common.Ast.col_start,
          site.V.loc.Cabol_common.Ast.line_end,
          site.V.loc.Cabol_common.Ast.col_end))
       evidence);
  assert_equal
    compiled.V.artifact.V.source_map_locs.Cabol_backend.Backend_input.use_site_names
    (List.map fst
       compiled.V.artifact.V.source_map_locs.Cabol_backend.Backend_input.use_locs);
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
       (* Lane 88: dispatch/filter/threshold V3 names are retained, not
          mapped, at O1 (see the evidence statuses above). *)
       let expected_names =
         [ "fc05.redeemer.projection";
           "fc05.claim.signer"; "fc05.claim.validity";
           "fc05.claim.paid.loop"; "fc05.claim.paid.projection";
           "fc05.claim.paid.sum";
           "fc05.cancel.signer" ]
       in
       let mapped_names =
         match Envelope.mapped_source_map_names map with
         | Ok names -> names
         | Error message -> assert_failure ("mapped source-map names: " ^ message)
       in
       let mapped_name name =
         List.exists
           (fun candidate ->
             String.equal candidate name || generated_name_matches candidate name)
           mapped_names
       in
       List.iter
         (fun name ->
            if not
                 (List.exists
                    (fun candidate ->
                      String.equal candidate name
                      || generated_name_matches candidate name)
                    names)
            then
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
  (match compiled.V.artifact.V.compact_uplc_bytes with
   (* S1 ABI migration: the real-shape paid walk (Address/credential
      layers, Map Value decode, byte-identical-output dedup) takes the
      compact artifact to a measured 123,535.
      Strict Bool closure check on the shared lower walk: measured
      136,296. The gate is that measurement plus one, because the
      comparison is strict. The growth comes from the strict Bool
      closure check. *)
   | Some bytes ->
       assert_bool "FC05 compact UPLC is below product gate" (bytes < 136_297)
   | None -> assert_failure "FC05 compact UPLC was not emitted");
  let mapped_count, retained_count =
    List.fold_left
      (fun (mapped, retained) site ->
        match site.V.status with
        | V.Mapped -> mapped + 1, retained
        | V.Retained_but_unemitted -> mapped, retained + 1)
      (0, 0) evidence
  in
  Printf.printf
    "FC05 source sites: total=%d mapped=%d retained=%d pretty=%d compact=%s source-map=%d\n%!"
    (List.length evidence) mapped_count retained_count
    compiled.V.artifact.V.pretty_uplc_bytes
    (match compiled.V.artifact.V.compact_uplc_bytes with
    | Some bytes -> string_of_int bytes
    | None -> "unavailable")
    compiled.V.artifact.V.source_map_bytes;
  List.iter
    (fun name ->
      match List.find_opt (fun site -> site.V.stable_name = name) evidence with
      | Some site -> assert_equal V.Mapped site.V.status
      | None -> assert_failure ("missing executable site " ^ name))
    [ "fc05.redeemer.projection";
      "fc05.claim.signer"; "fc05.claim.validity";
      "fc05.claim.paid.loop"; "fc05.claim.paid.projection";
      "fc05.claim.paid.sum";
      "fc05.cancel.signer" ];
  (* Lane 88 (2026-11-16): the O1 prepass beta inlines the single-use
     dispatch/filter/threshold binders (as O2/O3 long have), so the
     evidence marks them Retained_but_unemitted instead of Mapped. The
     nodes' spans still map via surviving residue; verdicts unchanged. *)
  List.iter
    (fun name ->
      match List.find_opt (fun site -> site.V.stable_name = name) evidence with
      | Some site -> assert_equal V.Retained_but_unemitted site.V.status
      | None -> assert_failure ("missing retained site " ^ name))
    [ "fc05.case.dispatch";
      "fc05.claim.paid.filter"; "fc05.claim.paid.threshold" ];
  assert_equal "beneficiary" (Cabol_kernel.Types.Pub_key_hash.to_string compiled.V.plan.V.specialization.beneficiary)

let test_shared_context_decoder_shape _ =
  (* Ruling 25: decoder-shape fidelity pins the O1 lowering. *)
  let compiled = ok "shared decoder compile"
      (V.compile_source ~requested_optimization:Opt.O1 (specialization ())) in
  (* Public source-map names and V3 mapped names are separate evidence boundaries. *)
  let source_map_locs = compiled.V.artifact.V.source_map_locs in
  let names = source_map_locs.use_site_names in
  let loc_map = source_map_locs.loc_map in
  let names_at site roles = List.map (generated_name_for_role site) roles in
  let shape_names site label last =
    List.concat
      (List.init last (fun offset ->
           let index = offset + 1 in
           [ generated_name_for_role ~index site ("shape_" ^ label ^ "_tail_k");
             generated_name_for_role ~index site ("shape_" ^ label ^ "_tail") ]))
  in
  let projection = "fc05.redeemer.projection" in
  let dispatch = "fc05.case.dispatch" in
  let validity_site = "fc05.claim.validity" in
  let validity_roles =
    [ "validity_range_unconstr_k"; "validity_range_pair";
      "validity_range_tag_k"; "validity_range_tag";
      "validity_range_tag_equals_k"; "validity_range_tag_equals";
      "validity_range_fields_k"; "validity_range_fields";
      "validity_lower_data_k"; "validity_lower_k"; "validity_compare_k" ]
  in
  let removed_validity_roles =
    [ "validity_lower_data"; "validity_lower"; "validity_compare" ]
  in
  let expected_names =
    names_at projection [ "redeemer_int_k"; "redeemer_int" ]
    @ names_at dispatch
        [ "redeemer_first_equals_k"; "redeemer_first_equals";
          "redeemer_second_equals_k"; "redeemer_second_equals" ]
    @ names_at "fc05.claim.signer"
        [ "signer_null_k"; "signer_is_nil"; "signer_head_k";
          "signer_head"; "signer_unb_k"; "signer_bytes";
          "signer_equals_k"; "signer_equal"; "signer_tail_k";
          "signer_tail"; "signer_self"; "signer_xs";
          "signer_loop"; "signer_list_k"; "signer_list" ]
    @ names_at validity_site validity_roles
    (* S1 ABI migration: the paid walk allocates through
       allocate_bounded_value_paid_names (unbounded route). *)
    @ names_at "fc05.claim.paid.threshold"
        [ "paid_outputs_list_k"; "paid_outputs_list" ]
    @ names_at "fc05.claim.paid.sum"
        [ "paid_sum_identity" ]
    @ names_at "fc05.claim.paid.threshold"
        [ "paid_threshold_k"; "paid_threshold_acc";
          "paid_threshold_result"; "paid_threshold_ok" ]
    @ names_at "fc05.claim.paid.loop"
        [ "paid_loop"; "paid_loop_self"; "paid_loop_xs";
          "paid_loop_acc"; "paid_loop_null_k"; "paid_loop_is_nil" ]
    @ names_at "fc05.claim.paid.loop"
        [ "paid_advance_k"; "paid_advance_acc" ]
    @ names_at "fc05.claim.paid.loop"
        [ "paid_loop_tail_k"; "paid_loop_tail" ]
    @ names_at "fc05.claim.paid.projection"
        [ "paid_projection_head_k"; "paid_projection_head";
          "paid_projection_txout_pair_k"; "paid_projection_txout_pair";
          "paid_projection_txout_tag_k"; "paid_projection_txout_tag";
          "paid_projection_txout_tag_ok_k"; "paid_projection_txout_tag_ok";
          "paid_projection_txout_fields_k"; "paid_projection_txout_fields";
          "paid_projection_addr_data_k"; "paid_projection_addr_data";
          "paid_projection_after_addr_k"; "paid_projection_after_addr";
          "paid_projection_value_data_k"; "paid_projection_value_data" ]
    (* S1 validation: the fail-closed tag checks add the txout/addr tag
       pairs and the cred_script (Constr 1) test after cred_tag_ok. *)
    @ names_at "fc05.claim.paid.projection"
        [ "paid_projection_addr_pair_k"; "paid_projection_addr_pair";
          "paid_projection_addr_tag_k"; "paid_projection_addr_tag";
          "paid_projection_addr_tag_ok_k"; "paid_projection_addr_tag_ok";
          "paid_projection_addr_fields_k"; "paid_projection_addr_fields";
          "paid_projection_cred_data_k"; "paid_projection_cred_data";
          "paid_projection_cred_pair_k"; "paid_projection_cred_pair";
          "paid_projection_cred_tag_k"; "paid_projection_cred_tag" ]
    @ names_at "fc05.claim.paid.filter"
        [ "paid_cred_tag_ok_k"; "paid_cred_tag_ok";
          "paid_cred_script_k"; "paid_cred_script" ]
    @ names_at "fc05.claim.paid.projection"
        [ "paid_projection_cred_fields_k"; "paid_projection_cred_fields";
          "paid_projection_pkh_data_k"; "paid_projection_pkh_data";
          "paid_projection_pkh_k"; "paid_projection_pkh" ]
    @ names_at "fc05.claim.paid.filter"
        [ "paid_filter_equals_k"; "paid_filter_matches" ]
    @ names_at "fc05.claim.paid.sum"
        [ "paid_value_outer_k"; "paid_value_outer"; "paid_value_sym_loop"; "paid_value_sym_self"; "paid_value_sym_xs"; "paid_value_sym_acc"; "paid_value_sym_null_k"; "paid_value_sym_nil"; "paid_value_sym_head_k"; "paid_value_sym_head"; "paid_value_outer_tail_k"; "paid_value_outer_tail"; "paid_value_sym_data_k"; "paid_value_sym_data"; "paid_value_inner_map_k"; "paid_value_inner_map"; "paid_value_sym_k"; "paid_value_sym"; "paid_value_sym_ok_k"; "paid_value_sym_ok"; "paid_value_inner_k"; "paid_value_inner"; "paid_value_tn_loop"; "paid_value_tn_self"; "paid_value_tn_xs"; "paid_value_tn_acc"; "paid_value_tn_null_k"; "paid_value_tn_nil"; "paid_value_tn_head_k"; "paid_value_tn_head"; "paid_value_inner_tail_k"; "paid_value_inner_tail"; "paid_value_tn_data_k"; "paid_value_tn_data"; "paid_value_qty_data_k"; "paid_value_qty_data"; "paid_value_tn_k"; "paid_value_tn"; "paid_value_tn_ok_k"; "paid_value_tn_ok"; "paid_value_qty_k"; "paid_value_qty"; "paid_value_inner_add_k"; "paid_value_inner_acc2"; "paid_value_inner_resume_k"; "paid_value_inner_total"; "paid_value_outer_add_k"; "paid_value_outer_acc2"; "paid_value_total_k"; "paid_value_total" ]
    @ names_at "fc05.claim.paid.sum"
        [ "paid_sum_add_k"; "paid_sum_acc2" ]
    @ names_at "fc05.cancel.signer"
        [ "signer_null_k"; "signer_is_nil"; "signer_head_k";
          "signer_head"; "signer_unb_k"; "signer_bytes";
          "signer_equals_k"; "signer_equal"; "signer_tail_k";
          "signer_tail"; "signer_self"; "signer_xs";
          "signer_loop"; "signer_list_k"; "signer_list" ]
    @ names_at projection
        [ "context_unconstr_k"; "context_pair"; "context_tag_k";
          "context_tag"; "context_tag_equals_k"; "context_tag_equals";
          "context_fields_k"; "context_fields" ]
    @ shape_names projection "script_context" 3
    @ names_at projection [ "shape_script_context_null_k"; "shape_script_context_is_null" ]
    @ names_at projection
        [ "txinfo_head_k"; "txinfo"; "redeemer_head_k"; "redeemer";
          "txinfo_unconstr_k"; "txinfo_pair"; "txinfo_tag_k";
          "txinfo_tag"; "txinfo_tag_equals_k"; "txinfo_tag_equals";
          "txinfo_fields_k"; "txinfo_fields" ]
    @ shape_names projection "txinfo" 16
    @ names_at projection [ "shape_txinfo_null_k"; "shape_txinfo_is_null" ]
    @ names_at projection
        [ "outputs_head_k"; "outputs"; "valid_range_head_k";
          "valid_range"; "signatories_head_k"; "signatories" ]
  in
  assert_equal ~msg:"generated_names exact ordered evidence" expected_names names;
  let evidence = ok "shared decoder evidence" (V.source_map_evidence compiled.V.artifact) in
  (match List.find_opt (fun site -> site.V.stable_name = validity_site) evidence with
   | Some site -> assert_equal V.Mapped site.V.status
   | None -> assert_failure ("missing executable site " ^ validity_site));
  List.iter
    (fun role ->
      let name = generated_name_for_role validity_site role in
      assert_bool ("public validity role " ^ role)
        (List.mem name names);
      assert_bool ("public validity role loc_map key " ^ role)
        (List.mem_assoc name loc_map))
    validity_roles;
  let private_names =
    [ "a4g0"; "a4g1"; "a4g2"; "a4g3"; "a4g4"; "a4g5"; "a4g6"; "a4g7";
      "a4g8" ]
  in
  List.iter
    (fun name ->
      assert_bool ("private detail leaked into public use-site evidence: " ^ name)
        (not (List.mem name names));
      assert_bool ("private detail leaked into public source-map evidence: " ^ name)
        (not (List.mem_assoc name loc_map)))
    private_names;
  let removed_names = List.map (generated_name_for_role validity_site) removed_validity_roles in
  List.iter
    (fun name ->
      assert_bool ("removed validity role leaked into public use-site evidence: " ^ name)
        (not (List.mem name names));
      assert_bool ("removed validity role leaked into public source-map evidence: " ^ name)
        (not (List.mem_assoc name loc_map)))
    removed_names;
  let mapped_names =
    match compiled.V.artifact.V.backend.Arts.source_map_v3 with
    | None -> assert_failure "shared decoder source map was not emitted"
    | Some map ->
        (match Envelope.validate_source_map_v3 map with
         | Error message -> assert_failure ("invalid shared decoder source map: " ^ message)
         | Ok metrics ->
             assert_bool "shared decoder source map has mappings"
               (metrics.Envelope.decoded_vlq_segments > 0));
        (match Envelope.mapped_source_map_names map with
         | Ok values -> values
         | Error message -> assert_failure ("mapped shared decoder source-map names: " ^ message))
  in
  (* Other public validity roles remain public provenance even when the optimizer
     erases their continuation binders from executable mappings. *)
  (* Lane 88: the O1 prepass absorbs the tag comparison (ifThenElse
     folding) and inlines the tag binder, so only the pair/fields roles
     survive in V3 mapped names. The use-site names above still carry all
     roles; verdicts unchanged. *)
  let v3_surviving_validity_roles =
    [ "validity_range_pair"; "validity_range_fields" ]
  in
  List.iter
    (fun role ->
      let name = generated_name_for_role validity_site role in
      assert_bool ("public validity role missing from V3 mapped names: " ^ name)
        (List.mem name mapped_names))
    v3_surviving_validity_roles;
  List.iter
    (fun name ->
      assert_bool ("removed validity role leaked into V3 mapped names: " ^ name)
        (not (List.mem name mapped_names)))
    removed_names;
  let assert_single_shared_role ?(stable_site = projection) role =
    assert_equal ~msg:("shared decoder role " ^ role ^ " must be allocated once") 1
      (List.length (generated_names_with_role names role));
    assert_equal
      ~msg:("shared decoder role " ^ role ^ " must use stable site " ^ stable_site)
      [ generated_name_for_role stable_site role ]
      (generated_names_with_role names role)
  in
  List.iter assert_single_shared_role
    [ "context_unconstr_k"; "context_pair"; "txinfo_unconstr_k";
      "txinfo_pair" ];
  List.iter (assert_single_shared_role ~stable_site:"fc05.claim.validity")
    [ "validity_range_tag_k"; "validity_range_tag";
      "validity_range_tag_equals_k"; "validity_range_tag_equals" ];
  let unique = List.sort_uniq String.compare names in
  assert_equal ~msg:"generated bindings must not be duplicated" (List.length unique)
    (List.length names)

let test_source_map_evidence_requires_exact_tuple _ =
  let compiled = ok "FC05 compile" (V.compile_source (specialization ())) in
  let actual_evidence = ok "actual FC05 evidence" (V.source_map_evidence compiled.V.artifact) in
  let site =
    match List.find_opt (fun site -> site.V.status = V.Mapped) actual_evidence with
    | Some site -> site
    | None -> assert_failure "FC05 artifact has no mapped source site"
  in
  let candidate = site.V.stable_name, site.V.loc in
  let assert_status label expected map candidate =
    match V.For_test.source_map_evidence map [ candidate ] with
    | Error error -> assert_failure (label ^ " returned an error: " ^ error)
    | Ok [ site ] -> assert_equal expected site.V.status
    | Ok _ -> assert_failure (label ^ " returned the wrong candidate count")
  in
  assert_equal V.Mapped site.V.status;
  let original_line = site.V.loc.Cabol_common.Ast.line_start - 1 in
  let original_column = site.V.loc.Cabol_common.Ast.col_start in
  assert_status "four-field mapping" V.Retained_but_unemitted
    (located_source_map ~source:site.V.loc.Cabol_common.Ast.filename
       ~name:site.V.stable_name
       ~line:(site.V.loc.Cabol_common.Ast.line_start - 1)
       ~column:site.V.loc.Cabol_common.Ast.col_start)
    candidate;
  (match V.For_test.source_map_evidence "{" [ candidate ] with
   | Ok _ -> assert_failure "malformed source map was accepted"
   | Error _ -> ());
  (match
     V.For_test.source_map_evidence
       (source_map ~sources:[] ~names:[] "") [ candidate ]
   with
   | Ok _ -> assert_failure "empty source map was accepted"
   | Error _ -> ());
  let generated_name = generated_name_for site.V.stable_name in
  assert_status "exact stable name" V.Mapped
    (named_source_map ~source:site.V.loc.Cabol_common.Ast.filename
       ~name:site.V.stable_name ~line:original_line ~column:original_column)
    candidate;
  assert_status "right name but unmapped" V.Retained_but_unemitted
    (named_source_map ~source:site.V.loc.Cabol_common.Ast.filename
       ~name:site.V.stable_name ~line:(original_line + 1)
       ~column:original_column)
    candidate;
  assert_status "generated name" V.Mapped
    (named_source_map ~source:site.V.loc.Cabol_common.Ast.filename
       ~name:generated_name ~line:original_line ~column:original_column)
    candidate;
  assert_status "evil generated wrapper" V.Retained_but_unemitted
    (named_source_map ~source:site.V.loc.Cabol_common.Ast.filename
       ~name:("evil_" ^ generated_name ^ "_junk") ~line:original_line
       ~column:original_column)
    candidate;
  assert_status "generated name for stable-name suffix"
    V.Retained_but_unemitted
    (named_source_map ~source:site.V.loc.Cabol_common.Ast.filename
       ~name:(generated_name_for (site.V.stable_name ^ ".extra"))
       ~line:original_line ~column:original_column)
    candidate;
  assert_status "malformed encoded scope" V.Retained_but_unemitted
    (named_source_map ~source:site.V.loc.Cabol_common.Ast.filename
       ~name:("a4g_scope_" ^ encoded_site site.V.stable_name ^ "_"
              ^ encoded_site "role" ^ "_0")
       ~line:original_line ~column:original_column)
    candidate;
  assert_status "malformed encoded role" V.Retained_but_unemitted
    (named_source_map ~source:site.V.loc.Cabol_common.Ast.filename
       ~name:("a4g_" ^ encoded_site "scope" ^ "_"
              ^ encoded_site site.V.stable_name ^ "_role_0")
       ~line:original_line ~column:original_column)
    candidate;
  assert_status "empty encoded site" V.Retained_but_unemitted
    (named_source_map ~source:site.V.loc.Cabol_common.Ast.filename
       ~name:("a4g_" ^ encoded_site "scope" ^ "__" ^ encoded_site "role"
              ^ "_0")
       ~line:original_line ~column:original_column)
    candidate;
  assert_status "non-decimal generated index" V.Retained_but_unemitted
    (named_source_map ~source:site.V.loc.Cabol_common.Ast.filename
       ~name:("a4g_" ^ encoded_site "scope" ^ "_"
              ^ encoded_site site.V.stable_name ^ "_" ^ encoded_site "role"
              ^ "_zero")
       ~line:original_line ~column:original_column)
    candidate;
  assert_status "wrong source" V.Retained_but_unemitted
    (named_source_map ~source:"wrong-source.pascard" ~name:generated_name
       ~line:original_line ~column:original_column)
    candidate;
  assert_status "wrong line" V.Retained_but_unemitted
    (named_source_map ~source:site.V.loc.Cabol_common.Ast.filename
       ~name:generated_name ~line:(original_line + 1) ~column:original_column)
    candidate;
  assert_status "wrong column" V.Retained_but_unemitted
    (named_source_map ~source:site.V.loc.Cabol_common.Ast.filename
       ~name:generated_name ~line:original_line ~column:(original_column + 1))
    candidate;
  assert_status "longer encoded prefix" V.Retained_but_unemitted
    (named_source_map ~source:site.V.loc.Cabol_common.Ast.filename
       ~name:(generated_name_for (site.V.stable_name ^ ".extra"))
       ~line:original_line ~column:original_column)
    candidate;
  let normalized_map_source = "././" ^ site.V.loc.Cabol_common.Ast.filename in
  let normalized_candidate_loc =
    { site.V.loc with
      Cabol_common.Ast.filename =
        "./././" ^ site.V.loc.Cabol_common.Ast.filename }
  in
  assert_status "repeated dot-slash normalization" V.Mapped
    (named_source_map ~source:normalized_map_source ~name:generated_name
       ~line:original_line ~column:original_column)
    (site.V.stable_name, normalized_candidate_loc);
  let invalid_candidates =
    [ ( "empty filename",
        { site.V.loc with Cabol_common.Ast.filename = "" } );
      ( "whitespace-only filename",
        { site.V.loc with Cabol_common.Ast.filename = " \t " } );
      ( "line zero",
        { site.V.loc with Cabol_common.Ast.line_start = 0 } );
      ( "negative column",
        { site.V.loc with Cabol_common.Ast.col_start = -1 } ) ]
  in
  List.iter
    (fun (label, loc) ->
      assert_status label V.Retained_but_unemitted
        (named_source_map ~source:site.V.loc.Cabol_common.Ast.filename
           ~name:generated_name ~line:original_line ~column:original_column)
        (site.V.stable_name, loc))
    invalid_candidates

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
        "shared context decoder shape" >:: test_shared_context_decoder_shape;
        "source-map evidence exact identity" >:: test_source_map_evidence_requires_exact_tuple;
        "bounded envelope evidence" >:: test_bounded_envelope_evidence;
        "unavailable measurement is honest" >:: test_measurement_unavailable_is_honest;
        "source-map names are actual mappings" >:: test_source_map_name_presence_is_not_mapping;
        "bad pkh spelling" >:: test_source_association_rejects_bad_spelling ]

let () = run_test_tt_main suite
