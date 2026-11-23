(* Canonical typed PaymentKeyHash CONST on the public AdaBasic APIs.

   CONTRACT source names Ben with
   [CONST Ben AS PaymentKeyHash = PaymentKeyHash("<56-hex>")].
   REQUIRE TRANSACTION_SIGNED_BY(Ben) then compile and evaluate through
   [Adabasic_canonical_cli]. The matching Ben signer succeeds; a different
   signer fails. Bare untyped [CONST Raw] with the same hex must not silently
   serve as PaymentKeyHash. FAM-2 (lane 89): a plain string in a key-hash
   slot is a located refusal — the constructor is the only string-taking
   key-hash spelling. *)

open OUnit2

module Cli = Cabol_adabasic.Adabasic_canonical_cli
module Check = Cabol_adabasic.Basic_check
module Core = Cabol_adabasic.Basic_core
module Syntax = Cabol_adabasic.Syntax
module Arts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Diagnostic = Cabol_backend.Diagnostic
module Eval_reference = Cabol_backend.Eval_reference
module Source_map = Cabol_backend.Source_map_v3_reader

let ben_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
let other_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0c"
let tx_id_hex = String.make 64 '1'
let txid_nul_lf_hex = "00" ^ String.make 60 '1' ^ "0a"
let txid_mixed_hex = "00" ^ String.make 30 '1' ^ String.make 30 'A' ^ "0A"

let decode_hex hex =
  assert_bool ("expected 56-hex, got " ^ hex) (String.length hex = 56);
  Bytes.to_string
    (Bytes.init 28 (fun i ->
         Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2))))

let ben_signer = decode_hex ben_hex
let other_signer = decode_hex other_hex

let typed_source =
  String.concat "\n"
    [ "CONTRACT TypedConst";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST Ben AS PaymentKeyHash = PaymentKeyHash(\"" ^ ben_hex ^ "\")";
      "REQUIRE TRANSACTION_SIGNED_BY(Ben)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let untyped_raw_source =
  String.concat "\n"
    [ "CONTRACT TypedConst";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST Raw = \"" ^ ben_hex ^ "\"";
      "REQUIRE TRANSACTION_SIGNED_BY(Raw)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let standalone_untyped_raw_source =
  String.concat "\n"
    [ "CONTRACT RawConst";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST Raw = \"" ^ ben_hex ^ "\"";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let typed_txid_source literal =
  String.concat "\n"
    [ "CONTRACT TypedTxId";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main MINTING";
      "CONST Authority AS TxId = \"" ^ literal ^ "\"";
      "REQUIRE TRANSACTION_AUTHORITY_SPENT(Authority, 0)";
      "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let raw_txid_source =
  String.concat "\n"
    [ "CONTRACT RawTxId";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main MINTING";
      "CONST Authority = \"" ^ tx_id_hex ^ "\"";
      "REQUIRE TRANSACTION_AUTHORITY_SPENT(Authority, 0)";
      "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let compile ~filename source = Cli.compile_source ~filename source

let eval ~filename source signatories =
  Cli.eval_source ~filename source
    { Cli.eval_signatories = signatories; eval_validity_lower = 0 }

let diagnostic_text outcome =
  String.concat "; " (List.map Diagnostic.to_string outcome.Compile.diagnostics)

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    &&
    (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let assert_compiles ~filename source =
  let outcome = compile ~filename source in
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) ->
      assert_bool "compiled UPLC is non-empty"
        (String.length arts.Arts.uplc_text > 0);
      arts
  | _ ->
      assert_failure
        ("expected compile artifacts; diags=[" ^ diagnostic_text outcome ^ "]")

let assert_unit_success label = function
  | Ok outcome ->
      assert_bool
        (Printf.sprintf "%s: expected unit success, got %s" label
           (Eval_reference.string_of_outcome outcome))
        (Eval_reference.is_unit_success outcome)
  | Error message -> assert_failure (label ^ ": eval compile route: " ^ message)

let assert_eval_failure label = function
  | Ok outcome ->
      assert_bool
        (Printf.sprintf "%s: expected CEK failure, got %s" label
           (Eval_reference.string_of_outcome outcome))
        (Eval_reference.is_failure outcome)
  | Error message -> assert_failure (label ^ ": eval compile route: " ^ message)

let checked_contract ~filename source =
  match Check.check_source ~filename source with
  | Ok contract -> contract
  | Error error ->
      assert_failure
        ("expected checked Core; diagnostic=" ^ Check.error_to_string error)

let only_validator (contract : Core.contract) =
  match contract.validators with
  | [ validator ] -> validator
  | validators ->
      assert_failure
        (Printf.sprintf "expected one validator, got %d" (List.length validators))

let test_checked_core_keeps_nominal_and_raw_literals _ =
  let typed = checked_contract ~filename:"typed-core.abas" typed_source in
  (match (only_validator typed).body with
   | { Core.node = Core.Bind (binding, value); _ } :: _ ->
       assert_equal Core.Const binding.kind;
       assert_equal Core.PaymentKeyHash binding.typ;
       (match value.Core.node with
        | Core.Keyhash bytes -> assert_equal ben_signer (Bytes.to_string bytes)
        | _ -> assert_failure "typed PaymentKeyHash CONST did not keep Keyhash")
   | _ -> assert_failure "typed PaymentKeyHash CONST did not keep Core Bind");
  let raw =
    checked_contract ~filename:"raw-core.abas" standalone_untyped_raw_source
  in
  match (only_validator raw).body with
  | { Core.node = Core.Bind (binding, value); _ } :: _ ->
      assert_equal Core.Const binding.kind;
      assert_equal Core.ByteString binding.typ;
      (match value.Core.node with
       | Core.Bytes_literal bytes ->
           assert_equal ben_hex (Bytes.to_string bytes)
       | _ -> assert_failure "untyped quoted CONST did not keep Bytes_literal")
  | _ -> assert_failure "untyped quoted CONST did not keep Core Bind"

(* FAM-2 (lane 89): a plain string in a CONST key-hash slot is refused
   with ABAS-E2316; only the constructor takes a string. *)
let malformed_typed_source literal =
  String.concat "\n"
    [ "CONTRACT BadTypedConst";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST Bad AS PaymentKeyHash = \"" ^ literal ^ "\"";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

(* FAM-2 (lane 89): the constructor validates its own argument with
   ABAS-E2315 (bad length, non-hex). *)
let malformed_constructor_source literal =
  String.concat "\n"
    [ "CONTRACT BadTypedConst";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST Bad AS PaymentKeyHash = PaymentKeyHash(\"" ^ literal ^ "\")";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let assert_located_typed_failure ~code ~source ~column_start ~column_end ~message =
  let filename = "bad-typed.abas" in
  let outcome =
    Cli.compile_source_for_output ~output_file:"bad-typed.uplc" ~filename
      source
  in
  assert_equal ~msg:"malformed literal publishes no artifacts" None
    outcome.Compile.artifacts;
  match outcome.Compile.diagnostics with
  | [ diagnostic ] ->
      assert_equal ~msg:"route-level native diagnostic code" code
        diagnostic.Diagnostic.code;
      assert_equal ~msg:"route-level diagnostic ownership" Diagnostic.Typing
        diagnostic.origin;
      (* Lane 50 (A2, DEBT-DEFECTS-3): the message carries the bare problem
         text; the location travels in [primary]. *)
      assert_equal ~msg:"exact route-level message" ~printer:(fun value -> value)
        message diagnostic.message;
      (match diagnostic.primary with
       | Some primary ->
           assert_equal ~msg:"initializer diagnostic filename" filename
             primary.filename;
           assert_equal ~msg:"exact initializer span"
             (4, column_start, 4, column_end)
             ( primary.line_start, primary.col_start, primary.line_end,
               primary.col_end )
       | None ->
           assert_failure
             (code ^ " needs an initializer span"))
  | diagnostics ->
      assert_failure
        (Printf.sprintf "expected one %s diagnostic, got %d: %s" code
           (List.length diagnostics) (diagnostic_text outcome))

(* FAM-2 (lane 89): a plain string in a CONST key-hash slot is refused
   with ABAS-E2316 at the string literal. *)
let test_typed_keyhash_plain_string_refused _ =
  assert_located_typed_failure ~code:"ABAS-E2316"
    ~source:(malformed_typed_source (String.make 55 'a'))
    ~column_start:31 ~column_end:88
    ~message:
      "CONST AS PaymentKeyHash requires PaymentKeyHash(\"...\") with 56 \
       hexadecimal characters (28 bytes) — a plain string is not a key"

(* FAM-2 (lane 89): the constructor validates its own argument with
   ABAS-E2315 at the argument literal (column 46: the opening quote of
   `= PaymentKeyHash(`). *)
let test_typed_keyhash_literal_shape_failures _ =
  assert_located_typed_failure ~code:"ABAS-E2315"
    ~source:(malformed_constructor_source (String.make 55 'a'))
    ~column_start:46 ~column_end:103
    ~message:
      "PaymentKeyHash(\"...\") takes exactly 56 hexadecimal characters (28 \
       bytes); 55 characters given";
  assert_located_typed_failure ~code:"ABAS-E2315"
    ~source:(malformed_constructor_source (String.make 55 'a' ^ "z"))
    ~column_start:46 ~column_end:104
    ~message:
      "PaymentKeyHash(\"...\") must contain only hexadecimal characters";
  assert_located_typed_failure ~code:"ABAS-E2315"
    ~source:(malformed_constructor_source (String.make 58 'a'))
    ~column_start:46 ~column_end:106
    ~message:
      "PaymentKeyHash(\"...\") takes exactly 56 hexadecimal characters (28 \
       bytes); 58 characters given"

let assert_located_txid_failure ~literal ~column_end ~message =
  let filename = "bad-txid.abas" in
  let outcome =
    Cli.compile_source_for_output ~output_file:"bad-txid.uplc" ~filename
      (typed_txid_source literal)
  in
  assert_equal ~msg:"malformed TxId publishes no artifacts" None
    outcome.Compile.artifacts;
  match outcome.Compile.diagnostics with
  | [ diagnostic ] ->
      assert_equal ~msg:"TxId diagnostic code" "ABAS-E2241"
        diagnostic.Diagnostic.code;
      assert_equal ~msg:"TxId diagnostic ownership" Diagnostic.Typing
        diagnostic.origin;
      (* Lane 50 (A2, DEBT-DEFECTS-3): the message carries the bare problem
         text; the location travels in [primary]. *)
      assert_equal ~msg:"exact TxId route-level message"
        ~printer:(fun value -> value)
        message diagnostic.message;
      (match diagnostic.primary with
       | Some primary ->
           assert_equal ~msg:"exact TxId initializer span" (4, 27, 4, column_end)
             ( primary.line_start, primary.col_start, primary.line_end,
               primary.col_end )
       | None -> assert_failure "ABAS-E2241 needs an initializer span")
  | diagnostics ->
      assert_failure
        (Printf.sprintf "expected one ABAS-E2241 diagnostic, got %d: %s"
           (List.length diagnostics) (diagnostic_text outcome))

let test_typed_txid_literal_shape_failures _ =
  assert_located_txid_failure ~literal:(String.make 63 '1') ~column_end:92
    ~message:
      "a TxId literal is a quoted string of exactly 64 hexadecimal characters (32 bytes); 63 characters given";
  assert_located_txid_failure ~literal:(String.make 63 '1' ^ "g")
    ~column_end:93
    ~message:"a TxId literal must contain only hexadecimal characters"

let test_checked_core_keeps_nominal_txid_and_rejects_raw_bytes _ =
  let contract =
    checked_contract ~filename:"typed-txid.abas" (typed_txid_source tx_id_hex)
  in
  (match (only_validator contract).body with
   | { Core.node = Core.Bind (binding, value); _ } :: _ ->
       assert_equal Core.Const binding.kind;
       assert_equal Core.TxId binding.typ;
       assert_equal Core.TxId value.typ;
       (match value.Core.node with
        | Core.Bytes_literal bytes ->
            assert_equal 32 (Bytes.length bytes);
            (match Cabol_backend.Residual_line_dsl.decode_hex tx_id_hex with
             | Some expected -> assert_equal expected bytes
             | None -> assert_failure "test TxId fixture is not hexadecimal")
        | _ -> assert_failure "typed TxId CONST lost its decoded bytes")
   | _ -> assert_failure "typed TxId CONST did not keep Core Bind");
  let outcome =
    Cli.compile_source_for_output ~output_file:"raw-txid.uplc"
      ~filename:"raw-txid.abas" raw_txid_source
  in
  assert_equal ~msg:"raw bytes do not compile as TxId" None
    outcome.Compile.artifacts;
  match outcome.Compile.diagnostics with
  | [ diagnostic ] ->
      (* Lane 99 r18 (ADDENDUM 12(8)): the raw (undecoded) 32 bytes in the
         authority txid slot are compile-time-known bytes of disallowed
         origin, so the family txid code ABAS-E2317 replaces ABAS-E2245.
         Still exactly one diagnostic, still no artifact. *)
      assert_equal "ABAS-E2317" diagnostic.Diagnostic.code;
      assert_equal Diagnostic.Typing diagnostic.origin;
      (* Lane 50 (A2, DEBT-DEFECTS-3): the message carries the bare problem
         text; the location travels in [primary]. *)
      assert_equal
        "Authority holds 64 known bytes, not a decoded 32-byte TxId; a \
         txid slot takes a 64-hex literal (32 bytes), a declared TxId \
         constant or script parameter, or a value read from the ledger \
         context"
        diagnostic.message
  | _ ->
      assert_failure
        ("expected one raw-byte/TxId diagnostic: " ^ diagnostic_text outcome)

let is_hex_char character =
  let code = Char.code character in
  (code >= Char.code '0' && code <= Char.code '9')
  || (code >= Char.code 'a' && code <= Char.code 'f')

let assert_no_raw_control_bytes ~label text =
  String.iteri
    (fun index character ->
      let code = Char.code character in
      if character <> '\n' && (code < 32 || code = 127) then
        assert_failure
          (Printf.sprintf
             "%s: raw control byte 0x%02x at index %d"
             label code index))
    text

let decode_txid_hex literal =
  match Cabol_backend.Residual_line_dsl.decode_hex literal with
  | Some bytes when Bytes.length bytes = 32 -> bytes
  | Some bytes ->
      assert_failure
        (Printf.sprintf "TxId fixture decoded to %d bytes: %s"
           (Bytes.length bytes) literal)
  | None -> assert_failure ("TxId fixture is not hexadecimal: " ^ literal)

let quoted_txid_payload line =
  match String.split_on_char '"' line with
  | _before :: payload :: _after -> payload
  | _ -> assert_failure ("CONST TxId line is not quoted: " ^ line)

let assert_public_explain_typed_txid ~filename ~literal
    ?(first = None) ?(last = None) () =
  let bytes = decode_txid_hex literal in
  (match first with
   | Some expected ->
       assert_equal ~msg:(filename ^ " fixture first byte") expected
         (Bytes.get bytes 0)
   | None -> ());
  (match last with
   | Some expected ->
       assert_equal ~msg:(filename ^ " fixture last byte") expected
         (Bytes.get bytes (Bytes.length bytes - 1))
   | None -> ());
  match Cli.explain_source ~filename (typed_txid_source literal) with
  | Error error -> assert_failure (Syntax.error_to_string error)
  | Ok explained ->
      let canonical = String.lowercase_ascii literal in
      assert_equal ~msg:(filename ^ " canonical TxId length") 64
        (String.length canonical);
      String.iter
        (fun character ->
          assert_bool
            (filename ^ " canonical TxId is lowercase hex")
            (is_hex_char character))
        canonical;
      assert_no_raw_control_bytes ~label:filename explained;
      assert_bool
        (filename ^ " must not emit decoded TxId bytes\n" ^ explained)
        (not (contains ~needle:(Bytes.to_string bytes) explained));
      let const_lines =
        String.split_on_char '\n' explained
        |> List.filter (fun line ->
               contains ~needle:"CONST Authority AS TXID =" line)
      in
      (match const_lines with
       | [ line ] ->
           let payload = quoted_txid_payload line in
           assert_equal
             ~msg:(filename ^ " public explain TxId payload")
             ~printer:(fun value -> value) canonical payload;
           assert_equal ~msg:(filename ^ " quoted TxId length") 64
             (String.length payload);
           String.iter
             (fun character ->
               assert_bool
                 (filename ^ " quoted TxId is canonical lowercase hex")
                 (is_hex_char character))
             payload
       | lines ->
           assert_failure
             (Printf.sprintf
                "%s: expected one CONST TxId line, got %d:\n%s" filename
                (List.length lines) explained));
      assert_bool
        (filename ^ " explain retains canonical quoted TxId\n" ^ explained)
        (contains
           ~needle:("CONST Authority AS TXID = \"" ^ canonical ^ "\"")
           explained)

let test_explain_typed_txid_canonical_hex _ =
  assert_public_explain_typed_txid ~filename:"explain-fc04-txid.abas"
    ~literal:tx_id_hex ~first:(Some (Char.chr 0x11))
    ~last:(Some (Char.chr 0x11)) ();
  assert_public_explain_typed_txid ~filename:"explain-txid-nul-lf.abas"
    ~literal:txid_nul_lf_hex ~first:(Some '\000') ~last:(Some '\n') ();
  assert_public_explain_typed_txid ~filename:"explain-txid-mixed.abas"
    ~literal:txid_mixed_hex ~first:(Some '\000') ~last:(Some '\n') ()

let test_explain_preserves_bytestring_literal _ =
  match
    Cli.explain_source ~filename:"explain-raw-bytes.abas"
      standalone_untyped_raw_source
  with
  | Error error -> assert_failure (Syntax.error_to_string error)
  | Ok explained ->
      assert_bool "ByteString CONST keeps quoted source bytes"
        (contains
           ~needle:("CONST Raw AS BYTESTRING = \"" ^ ben_hex ^ "\"")
           explained);
      assert_bool "ByteString CONST is not hex-decoded"
        (not
           (contains
              ~needle:("CONST Raw AS BYTESTRING = \"" ^ ben_signer ^ "\"")
              explained))

let test_explain_and_checked_core_retain_typed_binding _ =
  let contract = checked_contract ~filename:"typed-retention.abas" typed_source in
  (match (only_validator contract).body with
   | { Core.node = Core.Bind (binding, value); _ } :: _ ->
       assert_equal Core.Const binding.kind;
       assert_equal Core.PaymentKeyHash binding.typ;
       (match value.Core.node with
        | Core.Keyhash bytes -> assert_equal ben_signer (Bytes.to_string bytes)
        | _ -> assert_failure "checked Core lost the nominal keyhash literal")
   | _ -> assert_failure "checked Core lost the typed CONST binding");
  (match Cli.explain_source ~filename:"typed-retention.abas" typed_source with
   | Error error -> assert_failure (Syntax.error_to_string error)
   | Ok explained ->
       assert_bool "explain retains the typed CONST statement"
         (contains
            ~needle:("CONST Ben AS PAYMENTKEYHASH = \"" ^ ben_hex ^ "\"")
            explained);
       assert_bool "explain retains the REQUIRE use of Ben"
         (contains ~needle:"REQUIRE TRANSACTION_SIGNED_BY(Ben)" explained));
  ignore (assert_compiles ~filename:"typed-retention.abas" typed_source)

let test_require_use_site_source_map _ =
  let filename = "typed-map.abas" in
  let artifacts = assert_compiles ~filename typed_source in
  let source_map =
    match artifacts.Arts.source_map_v3 with
    | Some value -> value
    | None -> assert_failure "typed compile produced no Source Map v3"
  in
  let decoded =
    match Source_map.decode ~empty_policy:Source_map.Require_nonempty source_map with
    | Ok value -> value
    | Error error -> assert_failure (Source_map.error_to_string error)
  in
  assert_bool "typed REQUIRE map has named mappings"
    (decoded.named_mappings <> []);
  (* PRE-CAMPAIGN-DRIFT 3, re-pin with rationale: the old pin demanded that
     EVERY named mapping sit on line 4. Zero-based 4 is the REQUIRE use
     site (source line 5), and the compiler correctly attributes 233
     mappings there at column 1 — the use-site freeze holds. It also
     correctly attributes exactly one mapping to zero-based 5: the ACCEPT
     terminal (source line 6), via the constant emitter's "?" name in
     [Span_final_complete] — a real use site of this validator, not a wash.
     The re-pin therefore (a) keeps every mapping on the validator's own
     statements (zero-based 4 or 5, column 1 — never the header lines),
     and (b) pins the REQUIRE dominance and the single ACCEPT constant. *)
  let require_line, accept_line =
    List.fold_left
      (fun (require, accept) (mapping : Source_map.named_mapping) ->
        assert_equal ~msg:"typed map source identity" filename
          mapping.source;
        assert_bool
          (Printf.sprintf
             "use sites are zero-based lines 4 (REQUIRE) or 5 (ACCEPT), got %d"
             mapping.original_line)
          (mapping.original_line = 4 || mapping.original_line = 5);
        assert_equal
          ~msg:"REQUIRE source column follows CABOL's mapped column" 1
          mapping.original_column;
        if mapping.original_line = 4 then (require + 1, accept)
        else (require, accept + 1))
      (0, 0) decoded.named_mappings
  in
  assert_bool
    (Printf.sprintf
       "REQUIRE use site frozen: %d mappings on the zero-based REQUIRE line,         %d on the ACCEPT terminal"
       require_line accept_line)
    (require_line > 0);
  assert_equal ~msg:"ACCEPT terminal contributes exactly one constant mapping"
    ~printer:string_of_int 1 accept_line

let test_formatter_roundtrip_preserves_typed_const _ =
  match Cli.format_source ~filename:"typed-format.abas" typed_source with
  | Error error -> assert_failure (Syntax.error_to_string error)
  | Ok formatted ->
      assert_bool "formatter preserves typed CONST"
        (String.contains formatted '='
         && String.split_on_char '\n' formatted
            |> List.exists
                 (String.equal
                    ("  CONST Ben AS PaymentKeyHash = PaymentKeyHash(\""
                   ^ ben_hex ^ "\")")));
      (match Cli.format_source ~filename:"typed-format-2.abas" formatted with
       | Error error -> assert_failure (Syntax.error_to_string error)
       | Ok formatted_again -> assert_equal formatted formatted_again)

let test_typed_ben_signer_succeeds_other_fails _ =
  ignore (assert_compiles ~filename:"typed-const.abas" typed_source);
  assert_unit_success "Ben signer"
    (eval ~filename:"typed-const.abas" typed_source [ ben_signer ]);
  assert_eval_failure "different signer"
    (eval ~filename:"typed-const.abas" typed_source [ other_signer ])

let test_untyped_raw_cannot_silently_serve_as_payment_keyhash _ =
  let filename = "untyped-raw.abas" in
  let outcome = compile ~filename untyped_raw_source in
  let compiled_as_pkh =
    match outcome.Compile.artifacts with
    | Some _ when not (Diagnostic.has_error outcome.diagnostics) -> true
    | _ -> false
  in
  (match eval ~filename untyped_raw_source [ ben_signer ] with
   | Ok result when Eval_reference.is_unit_success result ->
       assert_failure
         "bare untyped CONST Raw silently served as PaymentKeyHash"
   | Ok _ | Error _ -> ());
  assert_bool
    "bare untyped CONST Raw must not compile as PaymentKeyHash"
    (not compiled_as_pkh)

let suite =
  "typed-immutable-const"
  >::: [ "CONST Ben AS PaymentKeyHash: Ben signer succeeds, other fails"
         >:: test_typed_ben_signer_succeeds_other_fails;
         "untyped CONST Raw cannot silently serve as PaymentKeyHash"
         >:: test_untyped_raw_cannot_silently_serve_as_payment_keyhash;
         "checked Core distinguishes typed keyhash and raw bytes"
         >:: test_checked_core_keeps_nominal_and_raw_literals;
         "plain string in CONST key-hash slot is refused (ABAS-E2316)"
         >:: test_typed_keyhash_plain_string_refused;
         "PaymentKeyHash constructor validates its argument (ABAS-E2315)"
         >:: test_typed_keyhash_literal_shape_failures;
         "typed TxId rejects malformed quoted literals"
         >:: test_typed_txid_literal_shape_failures;
         "checked Core keeps nominal TxId and rejects raw bytes"
         >:: test_checked_core_keeps_nominal_txid_and_rejects_raw_bytes;
         "compile-only normalization preserves explain and checked Core"
         >:: test_explain_and_checked_core_retain_typed_binding;
         "public explain reprints typed TxId as canonical hex"
         >:: test_explain_typed_txid_canonical_hex;
         "public explain keeps ByteString quoted source bytes"
         >:: test_explain_preserves_bytestring_literal;
         "typed signer source map freezes the REQUIRE use site"
         >:: test_require_use_site_source_map;
         "formatter roundtrip preserves typed CONST"
         >:: test_formatter_roundtrip_preserves_typed_const ]

let () = run_test_tt_main suite
