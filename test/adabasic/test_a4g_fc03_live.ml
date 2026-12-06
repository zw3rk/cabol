open OUnit2

module A = Cabol_adabasic
module F = A.Basic_fc03_residual
module Core = A.Basic_core
module U = Cabol_uplc.Uplc_ast
module E = Cabol_backend.Eval_reference

let filename = "multisig_fc03.abas"
let source = {|CONTRACT MultisigThreshold
TARGET Cardano.PlutusV3
VALIDATOR Authorize SPENDING
PARAMETER SignerA AS PaymentKeyHash
PARAMETER SignerB AS PaymentKeyHash
PARAMETER SignerC AS PaymentKeyHash
REQUIRE (TRANSACTION_SIGNED_BY(SignerA) AND TRANSACTION_SIGNED_BY(SignerB)) OR (TRANSACTION_SIGNED_BY(SignerA) AND TRANSACTION_SIGNED_BY(SignerC)) OR (TRANSACTION_SIGNED_BY(SignerB) AND TRANSACTION_SIGNED_BY(SignerC))
ACCEPT
END VALIDATOR
END CONTRACT
|}

let a = Bytes.of_string "A"
let b = Bytes.of_string "B"
let c = Bytes.of_string "C"

let contains text needle =
  let rec find index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else find (index + 1)
  in
  needle = "" || find 0

let count text needle =
  let rec loop index total =
    if index + String.length needle > String.length text then total
    else if String.sub text index (String.length needle) = needle then
      loop (index + String.length needle) (total + 1)
    else loop (index + 1) total
  in
  if needle = "" then 0 else loop 0 0

let encoded_name text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter (fun c -> Buffer.add_string buffer (Printf.sprintf "x%02x" (Char.code c))) text;
  Buffer.contents buffer

let compile () =
  match F.compile_source ~filename ~source ~signer_a:a ~signer_b:b ~signer_c:c with
  | Ok value -> value
  | Error error -> assert_failure (F.error_to_string error)

let require_expression contract =
  match contract.Core.validators with
  | [{ Core.body = [{ Core.node = Core.Require expression; _ }; _]; _ }] -> expression
  | _ -> assert_failure "unexpected FC03 checked envelope"

let rec shape (expression : Core.expr) =
  match expression.Core.node with
  | Core.Parenthesized inner -> shape inner
  | Core.Binary (Core.Or, left, right) -> "OR(" ^ shape left ^ "," ^ shape right ^ ")"
  | Core.Binary (Core.And, left, right) -> "AND(" ^ shape left ^ "," ^ shape right ^ ")"
  | Core.Transaction_signed_by { signer = { Core.node = Core.Name binding; _ } } ->
      "S(" ^ binding.Core.declared_name ^ ")"
  | _ -> "ALIEN"

let context signatories =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~signatories
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "fc03"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "" })

let accepted compiled signatories =
  match F.evaluate_data compiled (context signatories) with
  | Ok (E.Success (E.VConst U.Unit)) -> true
  | Ok (E.Failure _) | Ok (E.Unsupported _) -> false
  | Ok _ -> false
  | Error error -> assert_failure (F.error_to_string error)

let rejected_data compiled data =
  match F.evaluate_data compiled data with
  | Ok (E.Success (E.VConst U.Unit)) -> false
  | Ok _ | Error _ -> true

let replace_nth index value values =
  List.mapi (fun current old -> if current = index then value else old) values

let rec take count values =
  if count = 0 then []
  else
    match values with
    | [] -> []
    | value :: rest -> value :: take (count - 1) rest

let context_with_signatory_data signatories =
  match context [] with
  | U.Constr (context_tag, [ txinfo; redeemer; script_info ]) ->
      (match txinfo with
       | U.Constr (txinfo_tag, fields) ->
           U.Constr
             (context_tag,
              [ U.Constr (txinfo_tag, replace_nth 8 signatories fields);
                redeemer; script_info ])
       | _ -> assert_failure "fixture did not contain a TxInfo Constr")
  | _ -> assert_failure "fixture did not contain a ScriptContext Constr"

let malformed_contexts () =
  let data_list values = U.DataList values in
  [ ("top-level context", U.I Z.zero);
    ("malformed TxInfo",
     match context [] with
     | U.Constr (tag, [ _; redeemer; script_info ]) ->
         U.Constr (tag, [ U.I Z.zero; redeemer; script_info ])
     | _ -> assert_failure "fixture did not contain a ScriptContext");
    ("missing TxInfo field 8",
     match context [] with
     | U.Constr (tag, [ U.Constr (tx_tag, fields); redeemer; script_info ]) ->
         U.Constr (tag,
           [ U.Constr (tx_tag, take 8 fields);
             redeemer; script_info ])
     | _ -> assert_failure "fixture did not contain TxInfo fields");
    ("non-list signatories", context_with_signatory_data (U.I Z.zero));
    ("malformed bytestring element",
     context_with_signatory_data (data_list [ U.I Z.zero ]));
    ("malformed later element",
     context_with_signatory_data
       (data_list [ U.B a; U.B b; U.I Z.zero ]));
    ("bounded ninth malformed",
     context_with_signatory_data
       (data_list
          [ U.B a; U.B b; U.B a; U.B b; U.B a; U.B b; U.B a; U.B b;
            U.I Z.zero ])) ]

let test_checked_shape_and_formatter _ =
  let checked =
    match A.Basic_check.check_source ~skip_single_validator_rule:true ~filename source with
    | Ok value -> value
    | Error error -> assert_failure (A.Syntax.error_to_string error)
  in
  assert_equal
    "OR(OR(AND(S(SignerA),S(SignerB)),AND(S(SignerA),S(SignerC))),AND(S(SignerB),S(SignerC)))"
    (shape (require_expression checked));
  let parsed =
    match A.Syntax_parser.parse ~filename source with
    | Ok value -> value
    | Error error -> assert_failure (A.Syntax.error_to_string error)
  in
  let formatted = A.Syntax_format.format parsed in
  match A.Basic_check.check_source ~skip_single_validator_rule:true ~filename:"formatted.abas" formatted with
  | Error error -> assert_failure (A.Syntax.error_to_string error)
  | Ok reparsed -> assert_equal (shape (require_expression checked))
      (shape (require_expression reparsed))

let test_live_matrix _ =
  let compiled = compile () in
  List.iter
    (fun (signers, expected) ->
      assert_equal ~msg:(String.concat "," signers) expected
        (accepted compiled signers))
    [ (["A"; "B"], true); (["A"; "C"], true); (["B"; "C"], true);
      (["B"; "A"], true); (["C"; "A"], true); (["C"; "B"], true);
      (["C"; "A"; "B"], true); (["alien"; "B"; "A"], true);
      (["A"; "alien"; "C"], true); (["alien"; "B"; "alien"; "C"], true);
      ([], false); (["A"], false); (["B"], false); (["C"], false);
      (["alien"], false); (["A"; "A"], false); (["A"; "A"; "B"], true);
      (List.init 6 (fun i -> string_of_int i) @ ["A"; "B"], true);
      (* Limit removal, 2026-10-14: nine signers are not rejected for length. *)
      (List.init 7 (fun i -> string_of_int i) @ ["A"; "B"], true) ]

let test_bounded_malformed_context_matrix _ =
  let compiled = compile () in
  List.iter
    (fun (label, data) ->
      assert_bool (label ^ " must reject or fail") (rejected_data compiled data))
    (malformed_contexts ());
  assert_bool "eight entries with two distinct authorized identities accepts"
    (accepted compiled ["A"; "0"; "1"; "B"; "2"; "3"; "4"; "5"]);
  (* Limit removal, 2026-10-14: a well-formed list longer than 8 is read
     in full. Two authorized keys still accept; a duplicate-only list rejects. *)
  assert_bool "nine well-formed entries with two authorized keys accept"
    (accepted compiled ["A"; "0"; "1"; "B"; "2"; "3"; "4"; "5"; "6"]);
  assert_bool "duplicate-only list rejects"
    (not (accepted compiled ["A"; "A"]));
  assert_bool "malformed later element is fully validated"
    (rejected_data compiled
       (context_with_signatory_data
          (U.DataList [U.B a; U.B b; U.I Z.zero])))

let test_configuration_and_determinism _ =
  let first = compile () in
  let second = compile () in
  let one = F.artifact_evidence first in
  let two = F.artifact_evidence second in
  assert_equal one.uplc_text two.uplc_text;
  assert_equal one.compact_uplc_text two.compact_uplc_text;
  assert_equal one.source_map two.source_map;
  assert_equal one.fingerprint two.fingerprint;
  assert_equal one.policy_identity two.policy_identity;
  assert_equal one.cps_text two.cps_text;
  assert_equal one.generated_names two.generated_names;
  assert_equal one.generated_locations two.generated_locations;
  assert_equal one.semantic_sites two.semantic_sites;
  assert_equal one.sizes two.sizes;
  assert_equal ["ctx"] one.runtime_parameters;
  assert_equal ["SignerA"; "SignerB"; "SignerC"] one.configured_parameters;
  assert_equal 2 one.threshold;
  (* No signatory-list maximum. Limit removal, 2026-10-14. *)
  assert_equal 0 one.max_signatories;
  assert_equal "Residual" one.residual_mode;
  assert_bool "pretty UPLC is nonempty" (one.uplc_text <> "");
  assert_bool "compact UPLC is nonempty" (one.compact_uplc_text <> "");
  assert_bool "source map is emitted" (Option.is_some one.source_map);
  let available_size label = function
    | F.Available value ->
        assert_bool (label ^ " is nonzero") (value > 0);
        value
    | F.Unavailable reason ->
        assert_failure (label ^ " is unavailable: " ^ reason)
  in
  let pretty_size = one.sizes.pretty_uplc_bytes in
  assert_bool "pretty UPLC size is nonzero" (pretty_size > 0);
  let compact_size = available_size "compact UPLC size" one.sizes.compact_uplc_bytes in
  let map_size = available_size "source map size" one.sizes.source_map_bytes in
  let first_output =
    match F.output_artifacts ~emit_flat:true first with
    | Ok value -> value
    | Error message -> assert_failure message
  in
  let second_output =
    match F.output_artifacts ~emit_flat:true second with
    | Ok value -> value
    | Error message -> assert_failure message
  in
  assert_equal first_output.flat second_output.flat;
  assert_equal first_output.double_cbor_hex second_output.double_cbor_hex;
  let flat_artifact =
    match A.Basic_fc05_residual.flat_measure one.uplc_text with
    | Ok value ->
        value
    | Error message -> assert_failure message
  in
  let flat_size = Bytes.length flat_artifact in
  assert_bool "flat UPLC size is nonzero" (flat_size > 0);
  assert_equal (Some flat_artifact) first_output.flat;
  let double_cbor_size =
    match first_output.double_cbor_hex with
    | Some value ->
        assert_bool "double-CBOR size is nonzero" (value <> "");
        assert_bool "double-CBOR hex has complete bytes"
          (String.length value mod 2 = 0);
        String.length value / 2
    | None -> assert_failure "double-CBOR artifact is unavailable"
  in
  (* Enrolled S=8 remaining-counter grows the pretty artifact past the
     previous unbounded-walk 60k pin. *)
  assert_bool
    (Printf.sprintf "pretty UPLC conservative ceiling (%d)" pretty_size)
    (pretty_size <= 90000);
  assert_bool
    (Printf.sprintf "compact UPLC conservative ceiling (%d)" compact_size)
    (compact_size <= 60000);
  assert_bool
    (Printf.sprintf "source map conservative ceiling (%d)" map_size)
    (map_size <= 40000);
  assert_bool
    (Printf.sprintf "flat UPLC conservative ceiling (%d)" flat_size)
    (flat_size <= 1200);
  assert_bool
    (Printf.sprintf "double-CBOR conservative ceiling (%d)" double_cbor_size)
    (double_cbor_size <= 1400);
  List.iter (fun name ->
    assert_bool ("missing site " ^ name)
      (List.exists (fun site -> site.F.name = name) one.semantic_sites))
    ["fc03-loop"; "fc03-membership"; "fc03-sum"; "fc03-threshold";
     "fc03-overflow"; "fc03-accept"]

let test_checked_core_policy_and_source_identity _ =
  let checked =
    match A.Basic_check.check_source ~skip_single_validator_rule:true ~filename source with
    | Ok value -> value
    | Error error -> assert_failure (A.Syntax.error_to_string error)
  in
  let rec count_signed_by (expression : Core.expr) =
    match expression.Core.node with
    | Core.Parenthesized inner -> count_signed_by inner
    | Core.Binary (_, left, right) ->
        count_signed_by left + count_signed_by right
    | Core.Transaction_signed_by _ -> 1
    | _ -> 0
  in
  assert_equal 6 (count_signed_by (require_expression checked));
  let rec has_signer_present (expression : Core.expr) =
    match expression.Core.node with
    | Core.Parenthesized inner -> has_signer_present inner
    | Core.Binary (_, left, right) ->
        has_signer_present left || has_signer_present right
    | Core.Signer_present _ -> true
    | _ -> false
  in
  assert_bool "checked Core contains no Signer_present"
    (not (has_signer_present (require_expression checked)));
  let first = compile () in
  let first_evidence = F.artifact_evidence first in
  assert_equal ["ctx"] first_evidence.runtime_parameters;
  let changed_source =
    Str.global_replace (Str.regexp_string "END CONTRACT")
      "\nEND CONTRACT" source
  in
  let changed =
    match F.compile_source ~filename ~source:changed_source ~signer_a:a
            ~signer_b:b ~signer_c:c with
    | Ok value -> value
    | Error error -> assert_failure (F.error_to_string error)
  in
  assert_bool "source changes policy identity"
    (first_evidence.policy_identity
     <> (F.artifact_evidence changed).policy_identity);
  List.iter
    (fun (aa, bb, cc) ->
      let other =
        match F.compile_source ~filename ~source ~signer_a:aa ~signer_b:bb
                ~signer_c:cc with
        | Ok value -> value
        | Error error -> assert_failure (F.error_to_string error)
      in
      assert_bool "configured key changes policy identity"
        (first_evidence.policy_identity
         <> (F.artifact_evidence other).policy_identity))
    [ (Bytes.of_string "A2", b, c); (a, Bytes.of_string "B2", c);
      (a, b, Bytes.of_string "C2") ];
  let mutable_a = Bytes.copy a in
  let copied =
    match F.compile_source ~filename ~source ~signer_a:mutable_a ~signer_b:b
            ~signer_c:c with
    | Ok value -> value
    | Error error -> assert_failure (F.error_to_string error)
  in
  let before = F.artifact_evidence copied in
  Bytes.set mutable_a 0 'Z';
  let after = F.artifact_evidence copied in
  assert_equal before.policy_identity after.policy_identity;
  assert_equal before.cps_text after.cps_text

let test_configuration_rejects_empty_and_duplicates _ =
  let check ?(line = 4) ?(aa = a) ?(bb = b) ?(cc = c) () =
    match F.compile_source ~filename ~source ~signer_a:aa ~signer_b:bb ~signer_c:cc with
    | Ok _ -> assert_failure "invalid FC03 policy configuration accepted"
    | Error error ->
        assert_equal F.parameter_error error.code;
        assert_equal filename error.span.start.filename;
        assert_equal line error.span.start.line
  in
  check ~line:4 ~aa:Bytes.empty ();
  check ~line:5 ~bb:Bytes.empty ();
  check ~line:6 ~cc:Bytes.empty ();
  check ~line:5 ~aa:a ~bb:a ();
  check ~line:6 ~aa:a ~cc:a ();
  check ~line:6 ~aa:a ~bb:b ~cc:b ()

let test_canonical_envelope_rejections _ =
  let expect ~code source_fragment =
    match F.compile_source ~filename ~source:source_fragment ~signer_a:a
            ~signer_b:b ~signer_c:c with
    | Ok _ -> assert_failure "non-canonical FC03 source was accepted"
    | Error error ->
        assert_equal ~msg:(Printf.sprintf "expected %s, got %s at line %d"
          code error.code error.span.start.line) code error.code;
        assert_equal filename error.span.start.filename;
        assert_bool "rejection has a source line" (error.span.start.line > 0);
        let second =
          match F.compile_source ~filename ~source:source_fragment ~signer_a:a
                  ~signer_b:b ~signer_c:c with
          | Ok _ -> assert_failure "unstable source rejection accepted"
          | Error value -> value
        in
        assert_equal error.code second.code;
        assert_equal error.span second.span
  in
  (match
     F.compile_source ~filename
       ~source:
         (Str.global_replace (Str.regexp_string "MultisigThreshold")
            "OtherContract" source)
       ~signer_a:a ~signer_b:b ~signer_c:c
   with
   | Error error ->
       assert_failure
         ("GEN-1: renamed FC03 must compile: " ^ F.error_to_string error)
   | Ok _ -> ());
  expect ~code:"ABAS-A4G-E-SIGNER-TYPE"
    (Str.global_replace (Str.regexp_string "PARAMETER SignerC AS PaymentKeyHash")
       "PARAMETER SignerC AS ByteString" source);
  expect ~code:"ABAS-E2104"
    (Str.global_replace (Str.regexp_string "ACCEPT\nEND VALIDATOR")
       "ACCEPT\nREQUIRE TRUE\nEND VALIDATOR" source);
  expect ~code:"ABAS-E2232"
    (Str.global_replace
       (Str.regexp_string "TRANSACTION_SIGNED_BY(SignerC)")
       "SIGNER_PRESENT(SignerA, SignerC)" source)

let test_checked_boundary_rejection_matrix _ =
  let replace needle replacement text =
    Str.global_replace (Str.regexp_string needle) replacement text
  in
  let expect code label altered =
    match F.compile_source ~filename ~source:altered ~signer_a:a ~signer_b:b
            ~signer_c:c with
    | Ok _ -> assert_failure (label ^ " unexpectedly compiled")
    | Error error ->
        assert_equal ~msg:(Printf.sprintf "%s: expected %s, got %s at line %d"
          label code error.code error.span.start.line) code error.code;
        assert_equal filename error.span.start.filename;
        assert_bool (label ^ " has located span") (error.span.start.line > 0)
  in
  let reordered =
    source |> replace "PARAMETER SignerA AS PaymentKeyHash" "PARAMETER TEMP AS PaymentKeyHash"
    |> replace "PARAMETER SignerB AS PaymentKeyHash" "PARAMETER SignerA AS PaymentKeyHash"
    |> replace "PARAMETER TEMP AS PaymentKeyHash" "PARAMETER SignerB AS PaymentKeyHash"
  in
  expect F.parameter_error "wrong parameter name"
    (replace "SignerA" "Wrong" source);
  expect F.parameter_error "wrong parameter order" reordered;
  expect "ABAS-A4G-E-SIGNER-TYPE" "wrong parameter type"
    (replace "PARAMETER SignerC AS PaymentKeyHash" "PARAMETER SignerC AS ByteString" source);
  expect F.parameter_error "wrong parameter arity"
    (source |> replace "PARAMETER SignerC AS PaymentKeyHash\n" ""
     |> replace "SignerC" "SignerA");
  expect F.canonical_envelope "wrong validator"
    (replace "VALIDATOR Authorize SPENDING" "VALIDATOR Other SPENDING" source);
  (* Lane 89 r3 (R2-B3): the name no longer waves catalog validators
     through check, so a wrong-purpose Authorize is refused by the generic
     purpose arm (ABAS-E2402 at the VALIDATOR line, check == compile)
     before the module's ABAS-A4G-FC03-VALIDATOR is reachable. *)
  expect "ABAS-E2402" "wrong purpose"
    (replace "VALIDATOR Authorize SPENDING" "VALIDATOR Authorize MINTING" source);
  expect "ABAS-E2211" "missing statement"
    (replace "ACCEPT\nEND VALIDATOR" "END VALIDATOR" source);
  expect "ABAS-E2104" "extra statement"
    (replace "ACCEPT\nEND VALIDATOR" "ACCEPT\nREQUIRE TRUE\nEND VALIDATOR" source);
  expect F.malformed_core "altered pair"
    (replace "AND TRANSACTION_SIGNED_BY(SignerC)" "OR TRANSACTION_SIGNED_BY(SignerC)" source);
  expect F.malformed_core "duplicated pair"
    (replace "TRANSACTION_SIGNED_BY(SignerA) AND TRANSACTION_SIGNED_BY(SignerC)"
       "TRANSACTION_SIGNED_BY(SignerA) AND TRANSACTION_SIGNED_BY(SignerB)" source);
  expect F.malformed_core "missing pair"
    (replace "TRANSACTION_SIGNED_BY(SignerB) AND TRANSACTION_SIGNED_BY(SignerC)"
       "TRANSACTION_SIGNED_BY(SignerA) AND TRANSACTION_SIGNED_BY(SignerC)" source);
  List.iter
    (fun (label, altered) ->
      match F.compile_source ~filename ~source:altered ~signer_a:a ~signer_b:b
              ~signer_c:c with
      | Ok _ -> assert_failure (label ^ " unexpectedly compiled")
      | Error first ->
          assert_bool (label ^ " has stable code") (first.code <> "");
          assert_equal filename first.span.start.filename;
          assert_bool (label ^ " has located span") (first.span.start.line > 0);
          (match F.compile_source ~filename ~source:altered ~signer_a:a
                   ~signer_b:b ~signer_c:c with
           | Ok _ -> assert_failure (label ^ " second compile accepted")
           | Error second -> assert_equal first.code second.code))
    [ ("non-name operand", replace "TRANSACTION_SIGNED_BY(SignerA)"
         "TRANSACTION_SIGNED_BY(1)" source);
      ("call operand", replace "TRANSACTION_SIGNED_BY(SignerA)"
         "TRANSACTION_SIGNED_BY(UNKNOWN(SignerA))" source);
      ("literal operand", replace "TRANSACTION_SIGNED_BY(SignerA)"
         "TRANSACTION_SIGNED_BY(TRUE)" source) ]

let test_artifact_is_live_residual _ =
  let evidence = F.artifact_evidence (compile ()) in
  List.iter (fun needle ->
    assert_bool ("missing live residual evidence " ^ needle)
      (let text = evidence.F.cps_text in
       let rec find index =
         if index + String.length needle > String.length text then false
         else if String.sub text index (String.length needle) = needle then true
         else find (index + 1)
       in find 0))
    ["unConstrData"; "unListData"; "equalsByteString";
     encoded_name "authorized_loop"; encoded_name "membership_loop";
     encoded_name "authorized_threshold_result"];
  List.iter (fun forbidden ->
    assert_bool ("forbidden artifact marker " ^ forbidden)
      (not (contains evidence.F.cps_text forbidden)))
    ["a4c_"; "Fixture_residual"; "Residual_sc_surface"]

let test_source_map_and_structural_evidence _ =
  let compiled = compile () in
  let evidence = F.artifact_evidence compiled in
  let map = Option.get evidence.source_map in
  assert_bool "canonical source filename is in source map"
    (contains map ("\"" ^ filename ^ "\""));
  assert_bool "source map has mappings" (contains map "\"mappings\": \"");
  assert_bool "generated names are nonempty" (evidence.generated_names <> []);
  assert_equal (List.length evidence.generated_names)
    (List.length (List.sort_uniq String.compare evidence.generated_names));
  let decoded =
    match Cabol_backend.Source_map_v3_reader.decode
            ~empty_policy:Cabol_backend.Source_map_v3_reader.Require_nonempty map with
    | Ok value -> value
    | Error error -> assert_failure (Cabol_backend.Source_map_v3_reader.error_to_string error)
  in
  assert_bool "source map has named mappings" (decoded.named_mappings <> []);
  let loc_of_site (site : F.site) : Cabol_common.Ast.loc =
    { filename = site.F.span.start.filename;
      line_start = site.F.span.start.line; line_end = site.F.span.stop.line;
      col_start = site.F.span.start.column; col_end = site.F.span.stop.column }
  in
  let candidate_locs =
    List.map (fun site -> site.F.name, loc_of_site site) evidence.generated_locations
  in
  let projected_names, projected_locations =
    A.Basic_source_map_evidence.project ~source_map:evidence.source_map
      ~use_site_names:evidence.generated_names ~loc_map:candidate_locs
  in
  assert_equal evidence.generated_names projected_names;
  assert_equal candidate_locs projected_locations;
  List.iter
    (fun site ->
      let expected =
        if contains site.F.name (encoded_name "fc03-accept") then
          (F.artifact_evidence compiled).semantic_sites
          |> List.find (fun item -> item.F.name = "fc03-accept")
          |> fun item -> item.F.span
        else
          (F.artifact_evidence compiled).semantic_sites
          |> List.find (fun item -> item.F.name = "fc03-loop")
          |> fun item -> item.F.span
      in
      assert_equal expected site.F.span)
    evidence.generated_locations;
  assert_equal 3 (count evidence.uplc_text "mkCons");
  assert_equal 1 (count evidence.uplc_text "mkNilData");
  assert_equal 3 (count evidence.uplc_text "bData");
  List.iter
    (fun role ->
      assert_bool ("missing live role " ^ role)
        (contains evidence.cps_text (encoded_name role)))
    [ "authorized_loop"; "membership_loop"; "authorized_threshold_result";
      "signers_list"; "txinfo"; "context" ];
  List.iter
    (fun forbidden ->
      assert_bool ("forbidden anti-theater marker " ^ forbidden)
        (not (contains evidence.cps_text forbidden || contains evidence.uplc_text forbidden
              || contains map forbidden)))
    [ "Residual_sc_surface"; "Fixture_residual"; "a4c_"; "host-fold";
      "transaction_signer"; "signer-list" ]

let encode_vlq value =
  let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" in
  let signed = if value < 0 then ((-value * 2) + 1) else value * 2 in
  let buffer = Buffer.create 8 in
  let rec loop value =
    let next = value lsr 5 in
    let digit = (value land 31) lor (if next = 0 then 0 else 32) in
    Buffer.add_char buffer alphabet.[digit];
    if next <> 0 then loop next
  in
  loop signed;
  Buffer.contents buffer

let forged_source_map ~source ~name ~mappings =
  Yojson.Safe.to_string
    (`Assoc [ "version", `Int 3;
              "sources", `List [`String source];
              "names", `List [`String name];
              "mappings", `String mappings ])

let forged_source_map_with_names ~source ~names ~mappings =
  Yojson.Safe.to_string
    (`Assoc [ "version", `Int 3;
              "sources", `List [`String source];
              "names", `List (List.map (fun name -> `String name) names);
              "mappings", `String mappings ])

let named_mapping ~line ~column =
  String.concat ""
    [ encode_vlq 0; encode_vlq 0; encode_vlq line; encode_vlq column;
      encode_vlq 0 ]

let test_source_map_exact_join_regressions _ =
  let evidence = F.artifact_evidence (compile ()) in
  let target =
    match evidence.generated_locations with
    | target :: _ -> target
    | [] -> assert_failure "compiled FC03 artifact has no generated location"
  in
  let loc : Cabol_common.Ast.loc =
    { filename = target.F.span.start.filename;
      line_start = target.F.span.start.line; line_end = target.F.span.stop.line;
      col_start = target.F.span.start.column; col_end = target.F.span.stop.column }
  in
  let project_with candidate_loc map =
    A.Basic_source_map_evidence.project ~source_map:(Some map)
      ~use_site_names:[target.F.name] ~loc_map:[target.F.name, candidate_loc]
  in
  let project map = project_with loc map in
  let assert_empty label map =
    let names, locations = project map in
    assert_equal ~msg:(label ^ " generated names") [] names;
    assert_equal ~msg:(label ^ " generated locations") [] locations
  in
  let valid_mapping source line column =
    forged_source_map ~source ~name:target.F.name
      ~mappings:(named_mapping ~line ~column)
  in
  let valid_map =
    valid_mapping (".\\" ^ filename) (loc.line_start - 1) loc.col_start
  in
  let valid_names, valid_locations = project valid_map in
  assert_equal [target.F.name] valid_names;
  assert_equal [target.F.name, loc] valid_locations;
  let duplicate_name = target.F.name ^ "-duplicate" in
  let duplicate_map =
    forged_source_map_with_names ~source:(".\\" ^ filename)
      ~names:[target.F.name; duplicate_name]
      ~mappings:(
        named_mapping ~line:(loc.line_start - 1) ~column:loc.col_start
        ^ ";"
        ^ String.concat ""
            [ encode_vlq 0; encode_vlq 0; encode_vlq 0; encode_vlq 0;
              encode_vlq 1 ])
  in
  let duplicate_names, duplicate_locations =
    A.Basic_source_map_evidence.project ~source_map:(Some duplicate_map)
      ~use_site_names:[duplicate_name; target.F.name; duplicate_name]
      ~loc_map:[target.F.name, loc; target.F.name, loc;
                duplicate_name, loc; duplicate_name, loc]
  in
  assert_equal [duplicate_name; target.F.name] duplicate_names;
  assert_equal [duplicate_name, loc; target.F.name, loc] duplicate_locations;
  assert_equal duplicate_names (List.map fst duplicate_locations);
  assert_empty "retained but unreferenced name"
    (forged_source_map ~source:filename ~name:target.F.name ~mappings:"A");
  assert_empty "wrong source path"
    (valid_mapping "different.abas" (loc.line_start - 1) loc.col_start);
  assert_empty "wrong original line"
    (valid_mapping filename loc.line_start loc.col_start);
  assert_empty "wrong original column"
    (valid_mapping filename (loc.line_start - 1) (loc.col_start + 1));
  assert_empty "malformed map" "{";
  assert_empty "structurally invalid map"
    (forged_source_map ~source:filename ~name:target.F.name ~mappings:"AA");
  assert_empty "overflowed map"
    (forged_source_map ~source:filename ~name:target.F.name
       ~mappings:(String.make 13 'g' ^ "A"));
  assert_empty "valid empty map"
    (forged_source_map ~source:filename ~name:target.F.name ~mappings:"");
  let invalid_line = { loc with line_start = 0 } in
  let invalid_column = { loc with col_start = -1 } in
  let empty_filename = { loc with filename = "" } in
  let names, locations = project_with invalid_line valid_map in
  assert_equal [] names;
  assert_equal [] locations;
  let names, locations = project_with invalid_column valid_map in
  assert_equal [] names;
  assert_equal [] locations;
  let names, locations = project_with empty_filename valid_map in
  assert_equal [] names;
  assert_equal [] locations;
  let dot_only_filename = { loc with filename = "././" } in
  let names, locations =
    A.Basic_source_map_evidence.project
      ~source_map:(Some
        (forged_source_map ~source:"" ~name:target.F.name
           ~mappings:(named_mapping ~line:(loc.line_start - 1)
                        ~column:loc.col_start)))
      ~use_site_names:[target.F.name]
      ~loc_map:[target.F.name, dot_only_filename]
  in
  assert_equal [] names;
  assert_equal [] locations;
  let omitted_name = target.F.name ^ "-omitted" in
  let exact_mappings =
    named_mapping ~line:(loc.line_start - 1) ~column:loc.col_start
    ^ ";"
    ^ String.concat ""
        [ encode_vlq 0; encode_vlq 0; encode_vlq 0; encode_vlq 0;
          encode_vlq 1 ]
  in
  let names, locations =
    A.Basic_source_map_evidence.project
      ~source_map:(Some
        (forged_source_map_with_names ~source:(".\\" ^ filename)
           ~names:[target.F.name; omitted_name] ~mappings:exact_mappings))
      ~use_site_names:[target.F.name]
      ~loc_map:[target.F.name, loc; omitted_name, loc]
  in
  assert_equal [target.F.name] names;
  assert_equal [target.F.name, loc] locations

let test_flat_uses_bounded_fc05_measure _ =
  let compiled = compile () in
  let evidence = F.artifact_evidence compiled in
  let output =
    match F.output_artifacts ~emit_flat:true compiled with
    | Ok value -> value
    | Error message -> assert_failure message
  in
  let direct =
    match A.Basic_fc05_residual.flat_measure evidence.uplc_text with
    | Ok value -> value
    | Error message -> assert_failure message
  in
  assert_equal (Some direct) output.flat;
  assert_equal (Some (Cabol_common.Cip57.double_cbor_wrap_hex direct))
    output.double_cbor_hex;
  match F.output_artifacts ~emit_flat:true (compile ()) with
  | Error message -> assert_failure message
  | Ok second ->
      assert_equal output.flat second.flat;
      assert_equal output.double_cbor_hex second.double_cbor_hex

let test_measurement_same_artifact _ =
  let compiled = compile () in
  let evidence = F.artifact_evidence compiled in
  let accepting = context ["A"; "B"] in
  let rejecting = context ["A"] in
  assert_bool "2-of-3 accepting context remains successful"
    (accepted compiled ["A"; "B"]);
  assert_bool "1-of-3 rejecting context remains a reference failure"
    (not (accepted compiled ["A"]));
  let measure data =
    match F.measure_data compiled data with
    | Ok value -> value
    | Error error -> assert_failure (F.error_to_string error)
  in
  let accepting_measurement = measure accepting in
  assert_equal evidence.fingerprint accepting_measurement.evidence.fingerprint;
  assert_equal evidence.uplc_text accepting_measurement.evidence.uplc_text;
  assert_equal evidence.compact_uplc_text
    accepting_measurement.evidence.compact_uplc_text;
  assert_equal evidence.source_map accepting_measurement.evidence.source_map;
  (match accepting_measurement.runtime_verdict with
   | F.Unit_success -> ()
   | F.Real_failure message -> assert_failure message
   | F.Unsupported message -> assert_failure message);
  let availability = function
    | F.Available value -> string_of_int value
    | F.Unavailable reason -> "unavailable:" ^ reason
  in
  let cost = function
    | F.Measured { cpu; memory } ->
        (* Enrolled S=8 remaining-counter on the accepting 2-of-3 context.
           EQ re-pin: the spending boundary now checks the spent output
           reference explicitly (Basic_spent_ref); CPU 29,807,733 ->
           36,613,997, memory 124,757 -> 151,371.
           pluc d35af1cc re-pin: CPU 36,613,997 -> 36,609,055 (-4,942 =
           7 x -706, the per-call equalsByteString difference on one-word
           operands; pluc now
           defaults to the van Rossem cost model E, whose equalsByteString
           is 28755 + 75*n instead of 29498 + 38*n). Memory unchanged.
           Limit removal, 2026-10-14: the signatory walk no longer carries
           a remaining-counter. Measured CPU 36,609,055 -> 35,286,867,
           memory 151,371 -> 145,863.
           Default O3, 2026-10-15: measured CPU 35,286,867 -> 26,402,720,
           memory 145,863 -> 91,760.
           karda-fc03-live-fused-walk-once (run 3, 2026-10-19): the shared
           signer-count helper reads the signatories in the single TxInfo
           validation descent (eight tailList calls fewer, the same
           -861,304 CPU as on every other program using the helper);
           measured CPU 26,402,720 -> 25,541,416, memory 91,760 -> 90,204.
           PV11 merged with run-3 keeps (round 2, 2026-10-19): batch-9
           checked-core+fused-walk 25,541,416/90,204 -> 19,846,685/75,072
           under O3 ifThenElse->case plus tailList-chain->dropList; verdict
           unchanged, proved by the baseline-r5/final-r2 measure+guard
           equality over all 201 rows.
           PV11b pair-case (round 1, 2026-10-19): O3 rewrites
           fstPair/sndPair on known pairs into one-branch cases;
           measured CPU 19,846,685 -> 18,367,266, memory 75,072 -> 76,088.
           Accept/reject verdicts unchanged (same-row campaign equality).
           PV11b-r2 destructuring (round 2, 2026-10-20): binder cases
           plus unblocked list cases; measured CPU 18,367,266 ->
           17,724,758, memory 76,088 -> 73,160. Accept/reject verdicts
           unchanged (same-row campaign equality).
           O3 code factoring R4 (typical-transaction policy, 2026-10-24):
           the shared signatory-walk helpers factor at N = 32;
           measured CPU 17,724,758 -> 17,868,758, memory 73,160 ->
           74,060. Fee drops (bytes saved dominate); accept/reject
           verdicts unchanged (R4 vs baseline-r6: no flips, no rises).
           O3 bool-case delay elision, 2026-10-25: measured CPU
           17,868,758 -> 16,844,758 (-1,024,000: 32 force+delay steps),
           memory 74,060 -> 67,660 (-6,400; verdicts unchanged per campaign
           equality).
           O3 choosedata kind-test, 2026-10-25: kind tests become
           real 6-argument chooseData; measured CPU 16,844,758 ->
           16,136,611, memory 67,660 -> 64,657 (verdicts unchanged
           per campaign equality).
           O3 beta2 single-shot cleanup, 2026-10-26: measured CPU
           16,136,611 -> 15,752,611, memory 64,657 -> 62,257 (beta2
           inlines post-pv11 redexes; verdicts unchanged;
           CABOL_DEBUG_UPLC_DISABLE=beta2 reproduces the old
           costs). *)
        (* Lane 48r2 (null-proven purpose gate): the larger gate prefix
           re-optimizes downstream, measured CPU 15,752,611 ->
           15,409,959 and memory 62,257 -> 62,029. Accept/reject
           verdicts unchanged (same-test live matrix still passes).
           Lane 48r3 (N1 kind guards + B2 TxInfo envelope + B3
           always-payload): the gate prefix both legs evaluate grows,
           measured CPU 15,409,959 -> 16,219,559 (+809,600) and memory
           62,029 -> 66,461 (+4,432). Verdicts unchanged (same-test
           live matrix still passes). *)
        assert_equal ~printer:string_of_int
          ~msg:"FC03 PluC CPU baseline drift: expected 16219559"
          16_219_559 cpu;
        assert_equal ~printer:string_of_int
          ~msg:"FC03 PluC memory baseline drift: expected 66461"
          66_461 memory;
        assert_bool "FC03 measured CPU is positive" (cpu > 0);
        assert_bool "FC03 measured memory is positive" (memory > 0);
        assert_bool "FC03 CPU hard ceiling" (cpu <= 40000000);
        assert_bool "FC03 memory hard ceiling" (memory <= 200000);
        Printf.sprintf "cpu=%d mem=%d" cpu memory
    | F.Cost_unavailable reason -> assert_failure reason
  in
  Printf.printf
    "FC03 accepting fingerprint=%s pretty=%d compact=%s map=%s flat=%s double=%s runtime=Unit_success cost=%s\n%!"
    evidence.fingerprint accepting_measurement.sizes.pretty_uplc_bytes
    (availability accepting_measurement.sizes.compact_uplc_bytes)
    (availability accepting_measurement.sizes.source_map_bytes)
    (availability accepting_measurement.sizes.flat_uplc_bytes)
    (availability accepting_measurement.sizes.double_cbor_bytes)
    (cost accepting_measurement.execution_cost);
  let rejecting_measurement = measure rejecting in
  (match rejecting_measurement.runtime_verdict with
   | F.Real_failure _ -> ()
   | F.Unit_success -> assert_failure "rejecting FC03 context unexpectedly accepted"
   | F.Unsupported message -> assert_failure message);
  assert_equal
    (F.Cost_unavailable "accepting cost only; runtime was Failure")
    rejecting_measurement.execution_cost

let test_shared_cost_parser_boundaries _ =
  let module Pluc = Cabol_backend.Pluc_process in
  (match Pluc.parse_cost_line "({cpu: 16100 | mem: 200})" with
   | Some { Pluc.cpu = 16100; mem = 200 } -> ()
   | Some cost ->
       assert_failure
         (Printf.sprintf "unexpected cost cpu=%d memory=%d" cost.cpu cost.mem)
   | None -> assert_failure "valid pluc cost line was rejected");
  let overflow = string_of_int max_int ^ "0" in
  List.iter
    (fun line ->
      assert_equal ~msg:("accepted invalid cost line: " ^ line) None
        (Pluc.parse_cost_line line))
    [ "({cpu: 12junk | mem: 3})";
      "({cpu: 12 | mem: 3junk})";
      "({cpu: 0 | mem: 3})";
      "({cpu: 12 | mem: 0})";
      "({cpu: -12 | mem: 3})";
      "({cpu: 12 | mem: -3})";
      "({cpu: " ^ overflow ^ " | mem: 3})";
      "({cpu: 12 mem: 3})";
      "({cpu: 12 |})";
      "cpu: 12 and mem: 3";
      "diagnostic ({cpu: 12 | mem: 3}) suffix" ]

(* 2026-08-22 adversarial review item 5: near-miss refusals NAME the
   canonical DNF boundary (pinned order AB, AC, BC) instead of a generic
   "not canonical" complaint, so a semantically-equivalent reorder is
   understood as a pinned-order refusal. *)
let test_dnf_near_miss_messages _ =
  let expect_boundary label altered =
    match
      F.compile_source ~filename ~source:altered ~signer_a:a ~signer_b:b
        ~signer_c:c
    with
    | Ok _ -> assert_failure (label ^ ": reordered DNF unexpectedly compiled")
    | Error error ->
        assert_equal ~msg:label F.malformed_core error.A.Syntax.code;
        let text = F.error_to_string error in
        assert_bool (label ^ ": names the canonical DNF order")
          (contains text "(A AND B) OR (A AND C) OR (B AND C)");
        assert_bool (label ^ ": says reordering is unsupported")
          (contains text "reordering")
  in
  (* disjunct reorder: AB OR BC OR AC *)
  expect_boundary "reordered disjuncts"
    (Str.global_replace
       (Str.regexp_string
          "(TRANSACTION_SIGNED_BY(SignerA) AND TRANSACTION_SIGNED_BY(SignerC)) OR (TRANSACTION_SIGNED_BY(SignerB) AND TRANSACTION_SIGNED_BY(SignerC))")
       "(TRANSACTION_SIGNED_BY(SignerB) AND TRANSACTION_SIGNED_BY(SignerC)) OR (TRANSACTION_SIGNED_BY(SignerA) AND TRANSACTION_SIGNED_BY(SignerC))"
       source);
  (* swapped AND operands inside the first pair: (B AND A) *)
  expect_boundary "swapped AND operands"
    (Str.global_replace
       (Str.regexp_string
          "(TRANSACTION_SIGNED_BY(SignerA) AND TRANSACTION_SIGNED_BY(SignerB))")
       "(TRANSACTION_SIGNED_BY(SignerB) AND TRANSACTION_SIGNED_BY(SignerA))"
       source)

let suite =
  "a4g-fc03-live" >::: [
    "checked-shape-and-formatter" >:: test_checked_shape_and_formatter;
    "live-matrix" >:: test_live_matrix;
    "configuration-and-determinism" >:: test_configuration_and_determinism;
    "configuration-rejects-empty-and-duplicates" >:: test_configuration_rejects_empty_and_duplicates;
    "canonical-envelope-rejections" >:: test_canonical_envelope_rejections;
    "checked-boundary-rejection-matrix" >:: test_checked_boundary_rejection_matrix;
    "dnf-near-miss-messages" >:: test_dnf_near_miss_messages;
    "bounded-malformed-context-matrix" >:: test_bounded_malformed_context_matrix;
    "checked-core-policy-source-identity" >:: test_checked_core_policy_and_source_identity;
    "artifact-is-live-residual" >:: test_artifact_is_live_residual;
    "source-map-structural-evidence" >:: test_source_map_and_structural_evidence;
    "source-map-exact-joins" >:: test_source_map_exact_join_regressions;
    "flat-bounded-fc05-measure" >:: test_flat_uses_bounded_fc05_measure;
    "measurement-same-artifact" >:: test_measurement_same_artifact;
    "shared-cost-parser-boundaries" >:: test_shared_cost_parser_boundaries;
  ]

let () = run_test_tt_main suite
