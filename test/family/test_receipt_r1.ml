open OUnit2

module F = Cabol_family_evidence
module R = F.Receipt_r1

let compact =
  "{\"schema\":\"cabol.family.receipt-identity\",\"format_version\":1,\"language_id\":\"pascard\",\"language_version\":\"0.1.0-rc1\",\"route_profile_id\":\"pascard.provisional.syntax-only\",\"cell_id\":\"native-showcase\",\"purpose\":\"spending\",\"operation\":\"compile\",\"specialization_id\":null,\"route_profile_sha256\":\"0000000000000000000000000000000000000000000000000000000000000000\"}"

let enrolled_route_profile_id = "pascard.fc00.always-accept.compile"

let enrolled_route_profile_sha256 =
  "ce5e368731f3b30f770ca173e2907d4dd556fa836a1ad213436a625bdd70c32d"

let enrolled_compact =
  "{\"schema\":\"cabol.family.receipt-identity\",\"format_version\":1,\"language_id\":\"pascard\",\"language_version\":\"0.1.0-rc1\",\"route_profile_id\":\"pascard.fc00.always-accept.compile\",\"cell_id\":\"fc00\",\"purpose\":\"spending\",\"operation\":\"compile\",\"specialization_id\":null,\"route_profile_sha256\":\"ce5e368731f3b30f770ca173e2907d4dd556fa836a1ad213436a625bdd70c32d\"}"

let exact_identity_transcript =
  Bytes.of_string
    ("cabol.family.receipt-identity/v1\x00"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x0eformat_version"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x011"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x0blanguage_id"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x07pascard"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x10language_version"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x090.1.0-rc1"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x10route_profile_id"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x1fpascard.provisional.syntax-only"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x07cell_id"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x0fnative-showcase"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x07purpose"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x08spending"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x09operation"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x07compile"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x0especialization"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x04none"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x14route_profile_sha256"
    ^ "\x00\x00\x00\x00\x00\x00\x00\x40"
    ^ "0000000000000000000000000000000000000000000000000000000000000000")

let positive_cases = ref 0
let negative_cases = ref 0
let nominal_swap_cases = ref 0

let fail_case case_name format =
  Printf.ksprintf (fun message -> assert_failure (case_name ^ ": " ^ message)) format

let parse_bytes_case case_name raw =
  match R.parse_raw raw with
  | Ok parsed ->
      incr positive_cases;
      parsed
  | Error error ->
      fail_case case_name "parse failed at %s: %s" (R.error_path error)
        (R.error_message error)

let parse_case case_name text = parse_bytes_case case_name (Bytes.of_string text)

let has_raw_control text =
  String.exists (fun character -> Char.code character < 0x20) text

let string_contains haystack needle =
  let haystack_length = String.length haystack in
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= haystack_length
    && (String.sub haystack index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let expect_error ?(message = "") case_name ?(path = "$") text =
  match R.parse_raw (Bytes.of_string text) with
  | Ok _ -> fail_case case_name "unexpected parse success"
  | Error error ->
      incr negative_cases;
      if R.error_path error <> path then
        fail_case case_name "expected path %S, got %S" path (R.error_path error);
      assert_bool (case_name ^ ": path contains a raw control byte")
        (not (has_raw_control (R.error_path error)));
      assert_bool (case_name ^ ": message contains a raw control byte")
        (not (has_raw_control (R.error_message error)));
      if message <> "" then
        assert_bool (case_name ^ ": stable message")
          (string_contains (R.error_message error) message)

let replace_once needle replacement text =
  let rec find index =
    if index + String.length needle > String.length text then
      fail_case "replace_once" "missing mutation needle %S" needle
    else if String.sub text index (String.length needle) = needle then index
    else find (index + 1)
  in
  let start = find 0 in
  String.sub text 0 start ^ replacement
  ^ String.sub text (start + String.length needle)
      (String.length text - start - String.length needle)

let field old_value new_value text = replace_once old_value new_value text

let add_pair key value text =
  replace_once "}" (Printf.sprintf ",%s:%s}" key value) text

let json_quote value =
  let buffer = Buffer.create (String.length value + 2) in
  Buffer.add_char buffer '"';
  String.iter
    (fun character ->
      match Char.code character with
      | 0x08 -> Buffer.add_string buffer "\\b"
      | 0x09 -> Buffer.add_string buffer "\\t"
      | 0x0a -> Buffer.add_string buffer "\\n"
      | 0x0c -> Buffer.add_string buffer "\\f"
      | 0x0d -> Buffer.add_string buffer "\\r"
      | code when code < 0x20 ->
          Buffer.add_string buffer (Printf.sprintf "\\u%04x" code)
      | 0x22 -> Buffer.add_string buffer "\\\""
      | 0x5c -> Buffer.add_string buffer "\\\\"
      | _ -> Buffer.add_char buffer character)
    value;
  Buffer.add_char buffer '"';
  Buffer.contents buffer

let json_escape value =
  let quoted = json_quote value in
  String.sub quoted 1 (String.length quoted - 2)

let unknown_path key = "$[\"" ^ json_escape key ^ "\"]"

let field_values =
  [ "schema", "\"cabol.family.receipt-identity\"";
    "format_version", "1";
    "language_id", "\"pascard\"";
    "language_version", "\"0.1.0-rc1\"";
    "route_profile_id", "\"pascard.provisional.syntax-only\"";
    "cell_id", "\"native-showcase\"";
    "purpose", "\"spending\"";
    "operation", "\"compile\"";
    "specialization_id", "null";
    "route_profile_sha256", "\"0000000000000000000000000000000000000000000000000000000000000000\"" ]

let field_value key =
  match List.assoc_opt key field_values with
  | Some value -> value
  | None -> fail_case "field_value" "unknown field %s" key

let object_text values =
  "{" ^ String.concat "," (List.map (fun (key, value) -> json_quote key ^ ":" ^ value) values) ^ "}"

let compact_without key =
  object_text (List.filter (fun (name, _) -> name <> key) field_values)

let with_field key value text =
  field (json_quote key ^ ":" ^ field_value key) (json_quote key ^ ":" ^ value) text

let enrolled_field_values =
  [ "language_id", "\"pascard\"";
    "language_version", "\"0.1.0-rc1\"";
    "route_profile_id", json_quote enrolled_route_profile_id;
    "cell_id", "\"fc00\"";
    "purpose", "\"spending\"";
    "operation", "\"compile\"";
    "specialization_id", "null";
    "route_profile_sha256", json_quote enrolled_route_profile_sha256 ]

let with_enrolled_field key value text =
  let old_value =
    match List.assoc_opt key enrolled_field_values with
    | Some value -> value
    | None -> fail_case "with_enrolled_field" "unknown field %s" key
  in
  field (json_quote key ^ ":" ^ old_value) (json_quote key ^ ":" ^ value) text

let assert_authority_error case_name expected_path expected_message = function
  | Ok _ -> fail_case case_name "authority accepted"
  | Error error ->
      assert_equal ~msg:(case_name ^ ": error path") expected_path
        (R.error_path error);
      assert_equal ~msg:(case_name ^ ": error message") expected_message
        (R.error_message error)

let assert_unknown_authority case_name parsed raw =
  assert_equal ~msg:(case_name ^ ": authority count") 40
    (F.Route_authority.count ());
  assert_equal ~msg:(case_name ^ ": authority lookup") None
    (F.Route_authority.lookup
       (F.Identity.route_profile_id (R.Parsed.identity parsed)));
  assert_authority_error (case_name ^ ": authorize") "$.route_profile_id"
    "no accepted route profile" (R.authorize parsed);
  assert_authority_error (case_name ^ ": parse_accepted") "$.route_profile_id"
    "no accepted route profile" (R.parse_accepted (Bytes.of_string raw))

let test_exact_golden _ =
  assert_equal ~msg:"compact length" 355 (String.length compact);
  let parsed = parse_case "compact golden" compact in
  assert_equal
    "7c9d98f4d8e7a8ca878061dd77f4d80eb3ba5717e589214519c17c61c63fd9ff"
    (F.Sha256_hex.to_string (R.Parsed.raw_sha256 parsed));
  assert_equal
    "b1b1f57b88020b757edfc86823d51b676484a97f867b2dd77d6af4fef2501b83"
    (F.Sha256_hex.to_string (R.Parsed.identity_sha256 parsed));
  assert_equal 437 (Bytes.length exact_identity_transcript);
  assert_equal ~msg:"complete frozen identity transcript" exact_identity_transcript
    (R.Parsed.identity_transcript parsed)

let test_unknown_profile_direct _ =
  let parsed = parse_case "direct unknown profile" compact in
  let route = F.Identity.route_profile_id (R.Parsed.identity parsed) in
  assert_equal ~msg:"production authority count" 40 (F.Route_authority.count ());
  assert_equal ~msg:"production authority lookup" None
    (F.Route_authority.lookup route);
  assert_unknown_authority "direct unknown profile" parsed compact

let test_enrolled_authority_direct _ =
  assert_equal ~msg:"production authority count" 40 (F.Route_authority.count ());
  let route = Option.get (F.Route_profile_id.of_string enrolled_route_profile_id) in
  let authority = Option.get (F.Route_authority.lookup route) in
  let identity = F.Route_authority.identity authority in
  assert_equal "pascard"
    (F.Language_id.to_string (F.Identity.language_id identity));
  assert_equal "0.1.0-rc1"
    (F.Language_version.to_string (F.Identity.language_version identity));
  assert_equal enrolled_route_profile_id
    (F.Route_profile_id.to_string (F.Identity.route_profile_id identity));
  assert_equal "fc00" (F.Cell_id.to_string (F.Identity.cell_id identity));
  assert_equal "spending" (F.Purpose.to_string (F.Identity.purpose identity));
  assert_equal "compile" (F.Operation.to_string (F.Identity.operation identity));
  assert_equal None (F.Identity.specialization_id identity);
  assert_equal enrolled_route_profile_sha256
    (F.Sha256_hex.to_string (F.Identity.route_profile_sha256 identity));
  let stale = replace_once enrolled_route_profile_sha256
      "05867c2be8025a94dab15d6011b8494090a2dc6afbca674a35ea8f998ef856d2"
      enrolled_compact in
  (match R.parse_accepted (Bytes.of_string stale) with
   | Error error -> assert_equal "receipt identity does not match accepted profile"
       (R.error_message error)
   | Ok _ -> assert_failure "pre-RP01 absolute-output profile was accepted");
  let parsed = parse_case "exact enrolled route" enrolled_compact in
  (match R.authorize parsed with
   | Error error -> fail_case "exact enrolled authorize" "%s" (R.error_message error)
   | Ok accepted ->
       assert_bool "authorize preserves the exact enrolled identity"
         (F.Identity.equal identity (R.Accepted.identity accepted));
       assert_bool "authorize returns the exact authority"
         (F.Identity.equal identity
            (F.Route_authority.identity (R.Accepted.authority accepted))));
  match R.parse_accepted (Bytes.of_string enrolled_compact) with
  | Error error -> fail_case "exact enrolled parse_accepted" "%s" (R.error_message error)
  | Ok accepted ->
      assert_bool "parse_accepted preserves the exact enrolled identity"
        (F.Identity.equal identity (R.Accepted.identity accepted))

let test_closed_value_matrix _ =
  let cases =
    [ "language:pascard", "language_id", "pascard";
      "language:adabasic", "language_id", "adabasic";
      "language:cardalog", "language_id", "cardalog";
      "language:karda", "language_id", "karda";
      "cell:fc00", "cell_id", "fc00";
      "cell:fc01", "cell_id", "fc01";
      "cell:fc02", "cell_id", "fc02";
      "cell:fc03", "cell_id", "fc03";
      "cell:fc04", "cell_id", "fc04";
      "cell:fc05", "cell_id", "fc05";
      "cell:fc06", "cell_id", "fc06";
      "cell:fc07", "cell_id", "fc07";
      "cell:native-showcase", "cell_id", "native-showcase";
      "purpose:spending", "purpose", "spending";
      "purpose:minting", "purpose", "minting";
      "purpose:certifying", "purpose", "certifying";
      "purpose:rewarding", "purpose", "rewarding";
      "purpose:voting", "purpose", "voting";
      "purpose:proposing", "purpose", "proposing";
      "operation:compile", "operation", "compile";
      "operation:check", "operation", "check";
      "operation:eval", "operation", "eval";
      "operation:cost", "operation", "cost";
      "operation:version", "operation", "version" ]
  in
  List.iter
    (fun (case_name, key, value) ->
      let parsed = parse_case case_name (with_field key (json_quote value) compact) in
      assert_equal ~msg:(case_name ^ ": value") value
        (match key with
         | "language_id" -> F.Language_id.to_string (F.Identity.language_id (R.Parsed.identity parsed))
         | "cell_id" -> F.Cell_id.to_string (F.Identity.cell_id (R.Parsed.identity parsed))
         | "purpose" -> F.Purpose.to_string (F.Identity.purpose (R.Parsed.identity parsed))
         | "operation" -> F.Operation.to_string (F.Identity.operation (R.Parsed.identity parsed))
         | _ -> fail_case case_name "unexpected matrix key"))
    cases

let test_specialization_variants _ =
  let parsed = parse_case "nonnull specialization" (with_field "specialization_id" "\"native.demo\"" compact) in
  assert_equal (Some "native.demo")
    (Option.map F.Specialization_id.to_string
       (F.Identity.specialization_id (R.Parsed.identity parsed)));
  let null_parsed = parse_case "null specialization" compact in
  assert_equal None (F.Identity.specialization_id (R.Parsed.identity null_parsed))

let test_whitespace_and_identity _ =
  let variant =
    " { \"operation\" : \"compile\", \"schema\" : \"cabol.family.receipt-identity\","
    ^ " \"route_profile_sha256\" : \"0000000000000000000000000000000000000000000000000000000000000000\","
    ^ " \"purpose\" : \"spending\", \"specialization_id\" : null,"
    ^ " \"language_version\" : \"0.1.0-rc1\", \"cell_id\" : \"native-showcase\","
    ^ " \"format_version\" : 1, \"language_id\" : \"pascard\","
    ^ " \"route_profile_id\" : \"pascard.provisional.syntax-only\" } "
  in
  let left = parse_case "whitespace/key order" compact in
  let right = parse_case "whitespace/key order variant" variant in
  assert_bool "reflexive identity equality" (F.Identity.equal (R.Parsed.identity left) (R.Parsed.identity left));
  assert_bool "equivalent identities compare equal"
    (F.Identity.equal (R.Parsed.identity left) (R.Parsed.identity right));
  assert_unknown_authority "variant authority" right variant

let test_copies_and_padding _ =
  let input = Bytes.of_string compact in
  let parsed = parse_bytes_case "caller input copy" input in
  Bytes.set input 0 'X';
  assert_equal compact (Bytes.to_string (R.Parsed.raw_bytes parsed));
  let raw = R.Parsed.raw_bytes parsed in
  Bytes.set raw 0 'X';
  assert_equal compact (Bytes.to_string (R.Parsed.raw_bytes parsed));
  let transcript = R.Parsed.identity_transcript parsed in
  let original = Bytes.copy transcript in
  Bytes.set transcript 0 'X';
  assert_equal original (R.Parsed.identity_transcript parsed);
  let padded = compact ^ String.make (16384 - String.length compact) ' ' in
  assert_equal 16384 (String.length padded);
  let padded_parsed = parse_case "exact 16384 JSON whitespace" padded in
  assert_bool "padded identity equals compact identity"
    (F.Identity.equal (R.Parsed.identity parsed) (R.Parsed.identity padded_parsed));
  assert_unknown_authority "padded authority" padded_parsed padded

let nested_arrays count =
  String.make count '[' ^ String.make count ']'

let test_depth_and_comment_strings _ =
  let depth_32 = add_pair "\"evidence\"" (nested_arrays 31) compact in
  expect_error ~message:"unknown receipt field" "depth 32 reaches field validation"
    ~path:"$[\"evidence\"]" depth_32;
  let depth_33 = add_pair "\"evidence\"" (nested_arrays 32) compact in
  expect_error ~message:"nesting limit exceeded" "depth 33 rejected" depth_33;
  let comment_text = with_field "language_id" "\"pascard/*not a comment*/\"" compact in
  expect_error ~message:"invalid language_id" "comment markers inside JSON string"
    ~path:"$.language_id" comment_text

let test_syntax_negative_matrix _ =
  let cases =
    [ "empty", "";
      "malformed JSON", "{";
      "invalid UTF-8 lone continuation", String.sub compact 0 20 ^ "\x80" ^ String.sub compact 20 (String.length compact - 20);
      "invalid UTF-8 overlong", String.sub compact 0 20 ^ "\xc0\x80" ^ String.sub compact 20 (String.length compact - 20);
      "invalid UTF-8 truncated", String.sub compact 0 20 ^ "\xe2\x82" ^ String.sub compact 20 (String.length compact - 20);
      "invalid UTF-8 surrogate", String.sub compact 0 20 ^ "\xed\xa0\x80" ^ String.sub compact 20 (String.length compact - 20);
      "invalid UTF-8 above U+10FFFF", String.sub compact 0 20 ^ "\xf4\x90\x80\x80" ^ String.sub compact 20 (String.length compact - 20);
      "BOM", "\xef\xbb\xbf" ^ compact;
      "raw NUL", String.sub compact 0 10 ^ "\000" ^ String.sub compact 10 (String.length compact - 10);
      "vertical tab", "\011" ^ compact;
      "form feed", "\012" ^ compact;
      "comment", "/* comment */" ^ compact;
      "tuple syntax", "(" ^ compact ^ ")";
      "variant syntax", "<tag>";
      "unquoted key", "{schema:\"cabol.family.receipt-identity\"}";
      "trailing comma", replace_once "}" ",}" compact;
      "NaN", replace_once "1," "NaN," compact;
      "infinity", replace_once "1," "Infinity," compact;
      "trailing second JSON value", compact ^ " {}";
      "array root", "[]";
      "string root", "\"root\"";
      "number root", "1";
      "bool root", "true";
      "null root", "null" ]
  in
  List.iter (fun (case_name, text) -> expect_error case_name text) cases;
  expect_error "16,385 bytes" (String.make 16385 'x')

let test_duplicate_unknown_missing_matrix _ =
  List.iter
    (fun (key, _) ->
      let duplicate = add_pair (json_quote key) (field_value key) compact in
      expect_error ~message:"duplicate receipt field" ("duplicate " ^ key)
        ~path:("$." ^ key) duplicate)
    field_values;
  let escaped_duplicate = add_pair "\"sche\\u006da\"" (field_value "schema") compact in
  expect_error ~message:"duplicate receipt field" "escape-equivalent duplicate"
    ~path:"$.schema" escaped_duplicate;
  List.iter
    (fun (key, _) ->
      expect_error ~message:"missing receipt field" ("missing " ^ key)
        ~path:("$." ^ key) (compact_without key))
    field_values;
  let unknowns =
    [ "evidence"; "notes"; "argv"; "source_path"; "checkout_root"; "arbitrary_digest";
      "line\nfeed"; "carriage\rreturn"; "tab\tkey"; "dot.key"; "brackets[0]";
      "quote\"key"; "backslash\\key"; "\000"; "unicode-☃" ]
  in
  List.iter
    (fun key ->
      let text = add_pair (json_quote key) "true" compact in
      expect_error ~message:"unknown receipt field" ("unknown " ^ json_escape key)
        ~path:(unknown_path key) text)
    unknowns;
  let unknown_before_missing = add_pair "\"evidence\"" "true" (compact_without "schema") in
  expect_error ~message:"unknown receipt field" "unknown before missing"
    ~path:"$[\"evidence\"]" unknown_before_missing;
  let duplicate_before_unknown = add_pair "\"schema\"" (field_value "schema")
      (add_pair "\"evidence\"" "true" compact) in
  expect_error ~message:"duplicate receipt field" "duplicate before unknown/missing"
    ~path:"$.schema" duplicate_before_unknown

let test_type_and_phase_precedence _ =
  let type_cases =
    [ "schema wrong type", "schema", "1", "$.schema";
      "format wrong type", "format_version", "\"1\"", "$.format_version";
      "language_id wrong type", "language_id", "1", "$.language_id";
      "language_version wrong type", "language_version", "1", "$.language_version";
      "route_profile_id wrong type", "route_profile_id", "1", "$.route_profile_id";
      "cell_id wrong type", "cell_id", "1", "$.cell_id";
      "purpose wrong type", "purpose", "1", "$.purpose";
      "operation wrong type", "operation", "1", "$.operation";
      "specialization wrong type", "specialization_id", "1", "$.specialization_id";
      "sha wrong type", "route_profile_sha256", "null", "$.route_profile_sha256" ]
  in
  List.iter
    (fun (case_name, key, value, path) -> expect_error ~message:"must" case_name ~path
       (with_field key value compact)) type_cases;
  List.iter
    (fun (case_name, key, value, path) ->
      let text =
        compact
        |> with_field "schema" "\"wrong.schema\""
        |> with_field key value
      in
      expect_error ~message:"must" ("type before invalid schema: " ^ case_name)
        ~path text)
    (List.tl type_cases);
  expect_error ~message:"missing receipt field" "missing before type" ~path:"$.schema"
    (with_field "format_version" "\"bad\"" (compact_without "schema"));
  expect_error ~message:"must be a string" "all field types precede schema" ~path:"$.schema"
    (with_field "schema" "1" compact |> with_field "format_version" "\"bad\"");
  let all_wrong_types =
    object_text
      [ "schema", "1"; "format_version", "false"; "language_id", "1";
        "language_version", "1"; "route_profile_id", "1"; "cell_id", "1";
        "purpose", "1"; "operation", "1"; "specialization_id", "1";
        "route_profile_sha256", "1" ]
  in
  expect_error ~message:"must be a string" "all ten field types before phases" ~path:"$.schema"
    all_wrong_types;
  expect_error ~message:"unsupported receipt schema" "schema before format" ~path:"$.schema"
    (with_field "schema" "\"wrong.schema\"" (with_field "format_version" "2" compact));
  expect_error ~message:"unsupported receipt format" "format before nominals" ~path:"$.format_version"
    (with_field "format_version" "2" (with_field "language_id" "\"unknown\"" compact));
  let nominal_cases =
    [ "language_id", "unknown", "$.language_id", "invalid language_id";
      "language_version", "", "$.language_version", "invalid language_version";
      "route_profile_id", "../bad", "$.route_profile_id", "invalid route_profile_id";
      "cell_id", "FC00", "$.cell_id", "invalid cell_id";
      "purpose", "SPENDING", "$.purpose", "invalid purpose";
      "operation", "RUN", "$.operation", "invalid operation";
      "specialization_id", "../bad", "$.specialization_id", "invalid specialization_id";
      "route_profile_sha256", String.make 64 'A', "$.route_profile_sha256",
        "invalid route_profile_sha256" ]
  in
  List.iter
    (fun (key, value, path, message) ->
      let text = with_field key (json_quote value) compact in
      expect_error ~message ("invalid nominal " ^ key) ~path text)
    nominal_cases;
  let rec nominal_precedence = function
    | [] -> ()
    | (earlier_key, earlier_value, earlier_path, earlier_message) :: later ->
        List.iter
          (fun (later_key, later_value, _, _) ->
            let text =
              compact
              |> with_field earlier_key (json_quote earlier_value)
              |> with_field later_key (json_quote later_value)
            in
            expect_error ~message:earlier_message
              (Printf.sprintf "nominal precedence %s before %s" earlier_key later_key)
              ~path:earlier_path text)
          later;
        nominal_precedence later
  in
  nominal_precedence nominal_cases;
  let closed_nominal_cases =
    [ "language unknown", "language_id", "cobol", "$.language_id", "invalid language_id";
      "language mixed case", "language_id", "PasCard", "$.language_id", "invalid language_id";
      "cell unknown", "cell_id", "fc08", "$.cell_id", "invalid cell_id";
      "cell mixed case", "cell_id", "Fc00", "$.cell_id", "invalid cell_id";
      "purpose unknown", "purpose", "executing", "$.purpose", "invalid purpose";
      "purpose mixed case", "purpose", "Spending", "$.purpose", "invalid purpose";
      "operation unknown", "operation", "run", "$.operation", "invalid operation";
      "operation mixed case", "operation", "Compile", "$.operation", "invalid operation" ]
  in
  List.iter
    (fun (case_name, key, value, path, message) ->
      expect_error ~message case_name ~path
        (with_field key (json_quote value) compact))
    closed_nominal_cases;
  let format_cases =
    [ "format false", "false", "format_version must be an integer";
      "format float", "1.0", "format_version must be an integer";
      "format exponent", "1e0", "format_version must be an integer";
      "format string", "\"1\"", "format_version must be an integer";
      "format zero", "0", "unsupported"; "format two", "2", "unsupported";
      "format oversized integer", "999999999999999999999999999999999999999999999999999999999999999999", "unsupported" ]
  in
  List.iter
    (fun (case_name, value, message) -> expect_error ~message case_name ~path:"$.format_version"
       (with_field "format_version" value compact)) format_cases

let valid_for field value =
  match field with
  | "language_id" -> F.Language_id.of_string value <> None
  | "language_version" -> F.Language_version.of_string value <> None
  | "route_profile_id" -> F.Route_profile_id.of_string value <> None
  | "cell_id" -> F.Cell_id.of_string value <> None
  | "purpose" -> F.Purpose.of_string value <> None
  | "operation" -> F.Operation.of_string value <> None
  | "specialization_id" -> F.Specialization_id.of_string value <> None
  | "route_profile_sha256" -> F.Sha256_hex.of_string value <> None
  | "schema" | "format_version" -> true
  | _ -> false

let test_nominal_value_matrix _ =
  let slots =
    [ "language_id", "pascard"; "language_version", "0.1.0-rc1";
      "route_profile_id", "pascard.provisional.syntax-only";
      "cell_id", "native-showcase"; "purpose", "spending";
      "operation", "compile"; "specialization_id", "native.demo";
      "route_profile_sha256", "0000000000000000000000000000000000000000000000000000000000000000" ]
  in
  let field_order = List.map fst slots in
  let baseline_text =
    object_text
      (List.map
         (fun (field, value) ->
           match List.assoc_opt field slots with
           | Some nominal_value -> field, json_quote nominal_value
           | None -> field, value)
         field_values)
  in
  let baseline = parse_case "nominal swap exact baseline" baseline_text in
  let rec pairs = function
    | [] -> ()
    | (left, left_value) :: rest ->
        List.iter
          (fun (right, right_value) ->
            let swapped =
              List.map
                (fun (field, value) ->
                  if field = left then right_value
                  else if field = right then left_value
                  else value)
                slots
            in
            let nominal_values =
              List.map2 (fun (field, _) value -> (field, value)) slots swapped
            in
            let text =
              object_text
                (List.map
                   (fun (field, value) ->
                     match List.assoc_opt field nominal_values with
                     | Some swapped_value -> field, json_quote swapped_value
                     | None -> field, value)
                   field_values)
            in
            incr nominal_swap_cases;
            let invalid_field =
              List.find_opt
                (fun field ->
                  let value = List.assoc field (List.map2 (fun (field, _) value -> (field, value)) slots swapped) in
                  not (valid_for field value)) field_order
            in
            match invalid_field with
            | None ->
                let parsed = parse_case (Printf.sprintf "nominal swap %s/%s" left right) text in
                assert_bool (Printf.sprintf "nominal swap %s/%s changes identity" left right)
                  (not (F.Identity.equal (R.Parsed.identity baseline) (R.Parsed.identity parsed)));
                if left <> "specialization_id" && right <> "specialization_id" then
                  assert_equal
                    ~msg:(Printf.sprintf "nominal swap %s/%s keeps specialization fixed" left right)
                    (Option.map F.Specialization_id.to_string
                       (F.Identity.specialization_id (R.Parsed.identity baseline)))
                    (Option.map F.Specialization_id.to_string
                       (F.Identity.specialization_id (R.Parsed.identity parsed)))
            | Some field ->
                expect_error ~message:"invalid" (Printf.sprintf "nominal swap %s/%s" left right)
                  ~path:("$." ^ field) text)
          rest;
        pairs rest
  in
  pairs slots

let test_identity_mutations _ =
  let baseline = parse_case "identity baseline" compact in
  let mutations =
    [ "language_id", "adabasic"; "language_version", "0.0.0";
      "route_profile_id", "pascard.other"; "cell_id", "fc00";
      "purpose", "minting"; "operation", "check";
      "specialization_id", "\"demo\"";
      "route_profile_sha256", "\"1111111111111111111111111111111111111111111111111111111111111111\"" ]
  in
  List.iter
    (fun (key, value) ->
      let replacement =
        if key = "route_profile_sha256" || key = "specialization_id" then value
        else json_quote value
      in
      let changed = parse_case ("identity mutation " ^ key) (with_field key replacement compact) in
      assert_bool ("identity mutation " ^ key)
        (not (F.Identity.equal (R.Parsed.identity baseline) (R.Parsed.identity changed))))
    mutations

let test_enrolled_identity_mutations _ =
  let mutations =
    [ "language_id", json_quote "adabasic";
      "language_version", json_quote "0.0.0";
      "route_profile_id", json_quote "pascard.fc01.claim.compile";
      "cell_id", json_quote "fc01";
      "purpose", json_quote "minting";
      "operation", json_quote "check";
      "specialization_id", json_quote "demo";
      "route_profile_sha256", json_quote (String.make 64 '0') ]
  in
  List.iter
    (fun (key, replacement) ->
      let text = with_enrolled_field key replacement enrolled_compact in
      let case_name = "enrolled identity mutation " ^ key in
      let parsed = parse_case case_name text in
      let route = F.Identity.route_profile_id (R.Parsed.identity parsed) in
      assert_bool (case_name ^ ": route remains enrolled")
        (F.Route_authority.lookup route <> None);
      assert_authority_error (case_name ^ ": authorize") "$"
        "receipt identity does not match accepted profile" (R.authorize parsed);
      assert_authority_error (case_name ^ ": parse_accepted") "$"
        "receipt identity does not match accepted profile"
        (R.parse_accepted (Bytes.of_string text)))
    mutations

let test_route_specialization_sha_limits _ =
  let cases =
    [ "empty route", "route_profile_id", "\"\"", "$.route_profile_id";
      "path route", "route_profile_id", "\"/tmp/route\"", "$.route_profile_id";
      "whitespace route", "route_profile_id", "\" route\"", "$.route_profile_id";
      "uppercase route", "route_profile_id", "\"PASCARD.ROUTE\"", "$.route_profile_id";
      "oversized route", "route_profile_id", json_quote (String.make 97 'a'), "$.route_profile_id";
      "empty specialization", "specialization_id", "\"\"", "$.specialization_id";
      "path specialization", "specialization_id", "\"../special\"", "$.specialization_id";
      "whitespace specialization", "specialization_id", "\" special\"", "$.specialization_id";
      "uppercase specialization", "specialization_id", "\"Special\"", "$.specialization_id";
      "oversized specialization", "specialization_id", json_quote (String.make 97 'a'), "$.specialization_id";
      "empty version", "language_version", "\"\"", "$.language_version";
      "path version", "language_version", "\"../version\"", "$.language_version";
      "whitespace version", "language_version", "\" version\"", "$.language_version";
      "conflated version", "language_version", "\"0.1.0-rc1/surface-v2\"", "$.language_version";
      "oversized version", "language_version", json_quote (String.make 65 'a'), "$.language_version";
      "uppercase SHA", "route_profile_sha256", json_quote (String.make 64 'A'), "$.route_profile_sha256";
      "short SHA", "route_profile_sha256", json_quote (String.make 63 '0'), "$.route_profile_sha256";
      "long SHA", "route_profile_sha256", json_quote (String.make 65 '0'), "$.route_profile_sha256";
      "nonhex SHA", "route_profile_sha256", json_quote (String.make 63 '0' ^ "g"), "$.route_profile_sha256" ]
  in
  List.iter
    (fun (case_name, key, value, path) -> expect_error ~message:"invalid" case_name ~path
       (with_field key value compact)) cases

let test_token_and_all_valid_authorization _ =
  let many = "[" ^ String.concat "," (List.init 180 (fun _ -> "0")) ^ "]" in
  expect_error ~message:"JSON token limit exceeded" "more than 256 JSON tokens" (add_pair "\"evidence\"" many compact);
  let variants =
    [ "all-valid-compact", compact;
      "all-valid-adabasic", with_field "language_id" "\"adabasic\"" compact;
      "all-valid-cardalog", with_field "language_id" "\"cardalog\"" compact;
      "all-valid-karda", with_field "language_id" "\"karda\"" compact;
      "all-valid-fc00", with_field "cell_id" "\"fc00\"" compact;
      "all-valid-fc07", with_field "cell_id" "\"fc07\"" compact;
      "all-valid-minting", with_field "purpose" "\"minting\"" compact;
      "all-valid-proposing", with_field "purpose" "\"proposing\"" compact;
      "all-valid-check", with_field "operation" "\"check\"" compact;
      "all-valid-version", with_field "operation" "\"version\"" compact;
      "all-valid-specialized", with_field "specialization_id" "\"native.demo\"" compact ]
  in
  List.iter
    (fun (case_name, text) ->
      let parsed = parse_case case_name text in
      assert_unknown_authority case_name parsed text)
    variants;
  List.iter
    (fun language ->
      List.iter
        (fun cell ->
          List.iter
            (fun purpose ->
              List.iter
                (fun operation ->
                  let text =
                    compact
                    |> with_field "language_id" (json_quote language)
                    |> with_field "cell_id" (json_quote cell)
                    |> with_field "purpose" (json_quote purpose)
                    |> with_field "operation" (json_quote operation)
                  in
                  let case_name = String.concat ":" [ language; cell; purpose; operation ] in
                  let parsed = parse_case ("valid identity " ^ case_name) text in
                  assert_unknown_authority case_name parsed text)
                [ "compile"; "check"; "eval"; "cost"; "version" ])
            [ "spending"; "minting"; "certifying"; "rewarding"; "voting"; "proposing" ])
        [ "fc00"; "fc01"; "fc02"; "fc03"; "fc04"; "fc05"; "fc06"; "fc07"; "native-showcase" ])
    [ "pascard"; "adabasic"; "cardalog"; "karda" ]

let test_all_nominal_parsers _ =
  assert_equal ~msg:"Language_id" None (F.Language_id.of_string "bad");
  assert_equal ~msg:"Language_version" None (F.Language_version.of_string "bad/value");
  assert_equal ~msg:"Route_profile_id" None (F.Route_profile_id.of_string "../bad");
  assert_equal ~msg:"Cell_id" None (F.Cell_id.of_string "FC00");
  assert_equal ~msg:"Purpose" None (F.Purpose.of_string "SPENDING");
  assert_equal ~msg:"Operation" None (F.Operation.of_string "RUN");
  assert_equal ~msg:"Specialization_id" None (F.Specialization_id.of_string "../bad");
  assert_equal ~msg:"Sha256_hex" None (F.Sha256_hex.of_string (String.make 64 'A'))

let test_allocation_cap _ =
  let large = Bytes.make (8 * 1024 * 1024) 'x' in
  Gc.full_major ();
  let before = Gc.allocated_bytes () in
  (match R.parse_raw large with
   | Ok _ -> fail_case "8 MiB caller allocation" "unexpected parse success"
   | Error error ->
       incr negative_cases;
       assert_equal ~msg:"8 MiB error path" "$" (R.error_path error);
       assert_bool "8 MiB error path has no controls"
         (not (has_raw_control (R.error_path error)));
       assert_bool "8 MiB input has the stable size message"
         (string_contains (R.error_message error) "exceeds 16384 bytes");
       assert_bool "8 MiB error message has no controls"
         (not (has_raw_control (R.error_message error))));
  let delta = Gc.allocated_bytes () -. before in
  Printf.printf "oversized allocation delta: %.0f bytes (cap 1048576)\n%!" delta;
  assert_bool (Printf.sprintf "oversized allocation %.0f" delta) (delta < 1024. *. 1024.)

let () =
  at_exit (fun () ->
    Printf.printf "receipt R1 cases: positive=%d negative=%d nominal-swaps=%d\n%!"
      !positive_cases !negative_cases !nominal_swap_cases);
  run_test_tt_main
    ("receipt_r1"
    >::: [
           "exact golden" >:: test_exact_golden;
           "direct unknown profile" >:: test_unknown_profile_direct;
           "exact enrolled production authority" >:: test_enrolled_authority_direct;
           "closed language/cell/purpose/operation matrix" >:: test_closed_value_matrix;
           "specialization variants" >:: test_specialization_variants;
           "whitespace, copies, and padding" >:: test_whitespace_and_identity;
           "defensive copies and 16 KiB boundary" >:: test_copies_and_padding;
           "depth and comment-marker controls" >:: test_depth_and_comment_strings;
           "syntax negative matrix" >:: test_syntax_negative_matrix;
           "duplicate, unknown, and missing matrix" >:: test_duplicate_unknown_missing_matrix;
           "type and phase precedence" >:: test_type_and_phase_precedence;
           "nominal pairwise serialized swaps" >:: test_nominal_value_matrix;
           "identity field mutations" >:: test_identity_mutations;
           "enrolled identity mismatch matrix" >:: test_enrolled_identity_mutations;
           "nominal limits and digest forms" >:: test_route_specialization_sha_limits;
           "token and unknown-profile matrix" >:: test_token_and_all_valid_authorization;
           "all nominal parser negatives" >:: test_all_nominal_parsers;
           "oversized allocation cap" >:: test_allocation_cap;
         ])
