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
    match A.Basic_check.check_source ~filename source with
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
  match A.Basic_check.check_source ~filename:"formatted.abas" formatted with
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
      (List.init 7 (fun i -> string_of_int i) @ ["A"; "B"], false) ]

let test_bounded_malformed_context_matrix _ =
  let compiled = compile () in
  List.iter
    (fun (label, data) ->
      assert_bool (label ^ " must reject or fail") (rejected_data compiled data))
    (malformed_contexts ());
  assert_bool "eight entries with two distinct authorized identities accepts"
    (accepted compiled ["A"; "0"; "1"; "B"; "2"; "3"; "4"; "5"]);
  assert_bool "nine well-formed entries rejects"
    (not (accepted compiled ["A"; "0"; "1"; "B"; "2"; "3"; "4"; "5"; "6"]));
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
  assert_equal 8 one.max_signatories;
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
  assert_bool "pretty UPLC conservative ceiling" (pretty_size <= 50000);
  assert_bool "compact UPLC conservative ceiling" (compact_size <= 40000);
  assert_bool "source map conservative ceiling" (map_size <= 30000);
  assert_bool "flat UPLC conservative ceiling" (flat_size <= 1000);
  assert_bool "double-CBOR conservative ceiling" (double_cbor_size <= 1200);
  List.iter (fun name ->
    assert_bool ("missing site " ^ name)
      (List.exists (fun site -> site.F.name = name) one.semantic_sites))
    ["fc03-loop"; "fc03-membership"; "fc03-sum"; "fc03-threshold";
     "fc03-overflow"; "fc03-accept"]

let test_checked_core_policy_and_source_identity _ =
  let checked =
    match A.Basic_check.check_source ~filename source with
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
  expect ~code:F.canonical_envelope
    (Str.global_replace (Str.regexp_string "MultisigThreshold")
       "OtherContract" source);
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
  expect F.unsupported_validator "wrong purpose"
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

let map_names map =
  let marker = "\"names\": [" in
  let start =
    match String.index_opt map marker.[0] with
    | None -> assert_failure "source map has no names field"
    | Some _ ->
        let rec find index =
          if index + String.length marker > String.length map then
            assert_failure "source map names field is missing"
          else if String.sub map index (String.length marker) = marker then index
          else find (index + 1)
        in
        find 0
  in
  let stop =
    match String.index_from_opt map start ']' with
    | Some value -> value
    | None -> assert_failure "source map names array is unterminated"
  in
  let rec collect index values =
    if index >= stop then List.rev values
    else
      match String.index_from_opt map index '"' with
      | None -> List.rev values
      | Some open_quote ->
          (match String.index_from_opt map (open_quote + 1) '"' with
           | None -> assert_failure "source map name is unterminated"
           | Some close_quote ->
               collect (close_quote + 1)
                 (String.sub map (open_quote + 1) (close_quote - open_quote - 1)
                  :: values))
  in
  collect (start + String.length marker) []

let vlq_value c =
  let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" in
  match String.index_opt alphabet c with
  | Some value -> value
  | None -> assert_failure "source map contains invalid VLQ"

let referenced_name_indices mappings =
  let decode segment =
    let rec loop index value shift values =
      if index = String.length segment then List.rev values
      else
        let digit = vlq_value segment.[index] in
        let next_value = value lor ((digit land 31) lsl shift) in
        if digit land 32 <> 0 then loop (index + 1) next_value (shift + 5) values
        else
          let signed = if next_value land 1 = 0 then next_value lsr 1
            else - (next_value lsr 1) in
          loop (index + 1) 0 0 (signed :: values)
    in
    loop 0 0 0 []
  in
  let lines = String.split_on_char ';' mappings in
  let name_index = ref 0 in
  List.fold_left
    (fun used line ->
      List.fold_left
        (fun used segment ->
          if segment = "" then used
          else
            match decode segment with
            | _generated_column :: _source :: _line :: _column :: delta :: _ ->
                name_index := !name_index + delta;
                !name_index :: used
            | _ -> used)
        used (String.split_on_char ',' line)) [] lines

let test_source_map_and_structural_evidence _ =
  let compiled = compile () in
  let evidence = F.artifact_evidence compiled in
  let map = Option.get evidence.source_map in
  let names = map_names map in
  assert_bool "canonical source filename is in source map"
    (contains map ("\"" ^ filename ^ "\""));
  assert_bool "source map has mappings" (contains map "\"mappings\": \"");
  assert_bool "generated names are nonempty" (evidence.generated_names <> []);
  assert_equal (List.length evidence.generated_names)
    (List.length (List.sort_uniq String.compare evidence.generated_names));
  let referenced =
    match String.index_opt map '"' with
    | None -> []
    | Some _ ->
        let marker = "\"mappings\": \"" in
        let start =
          let rec find index =
            if index + String.length marker > String.length map then
              assert_failure "source map mappings field is missing"
            else if String.sub map index (String.length marker) = marker then
              index + String.length marker
            else find (index + 1)
          in
          find 0
        in
        let stop =
          match String.index_from_opt map start '"' with
          | Some value -> value
          | None -> assert_failure "source map mappings is unterminated"
        in
        referenced_name_indices (String.sub map start (stop - start))
  in
  List.iter
    (fun name ->
      assert_bool ("generated name absent from map names: " ^ name)
        (List.mem name names)) evidence.generated_names;
  List.iter
    (fun name ->
      match List.find_opt (fun (_index, mapped) -> mapped = name)
              (List.mapi (fun index mapped -> index, mapped) names) with
      | None -> assert_failure ("generated name lookup failed: " ^ name)
      | Some (index, _) ->
          assert_bool ("generated name is not referenced by mappings: " ^ name)
            (List.mem index referenced)) evidence.generated_names;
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

let suite =
  "a4g-fc03-live" >::: [
    "checked-shape-and-formatter" >:: test_checked_shape_and_formatter;
    "live-matrix" >:: test_live_matrix;
    "configuration-and-determinism" >:: test_configuration_and_determinism;
    "configuration-rejects-empty-and-duplicates" >:: test_configuration_rejects_empty_and_duplicates;
    "canonical-envelope-rejections" >:: test_canonical_envelope_rejections;
    "checked-boundary-rejection-matrix" >:: test_checked_boundary_rejection_matrix;
    "bounded-malformed-context-matrix" >:: test_bounded_malformed_context_matrix;
    "checked-core-policy-source-identity" >:: test_checked_core_policy_and_source_identity;
    "artifact-is-live-residual" >:: test_artifact_is_live_residual;
    "source-map-structural-evidence" >:: test_source_map_and_structural_evidence;
    "flat-bounded-fc05-measure" >:: test_flat_uses_bounded_fc05_measure;
  ]

let () = run_test_tt_main suite
