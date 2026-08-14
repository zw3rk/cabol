open OUnit2

module F = Cabol_family_evidence
module R = F.Receipt_r1

let compact =
  "{\"schema\":\"cabol.family.receipt-identity\",\"format_version\":1,\"language_id\":\"pascard\",\"language_version\":\"0.1.0-rc1\",\"route_profile_id\":\"pascard.provisional.syntax-only\",\"cell_id\":\"native-showcase\",\"purpose\":\"spending\",\"operation\":\"compile\",\"specialization_id\":null,\"route_profile_sha256\":\"0000000000000000000000000000000000000000000000000000000000000000\"}"

let parse text =
  match R.parse_raw (Bytes.of_string text) with
  | Ok parsed -> parsed
  | Error error ->
      assert_failure
        (Printf.sprintf "parse failed at %s: %s" (R.error_path error)
           (R.error_message error))

let parse_error ?(path = "$") text =
  match R.parse_raw (Bytes.of_string text) with
  | Ok _ -> assert_failure ("unexpected parse success: " ^ text)
  | Error error ->
      assert_equal ~msg:"error path" path (R.error_path error);
      assert_bool "error message has no raw control bytes"
        (String.for_all (fun c -> Char.code c >= 0x20) (R.error_message error))

let replace_once needle replacement text =
  let rec find index =
    if index + String.length needle > String.length text then
      assert_failure ("missing mutation needle: " ^ needle)
    else if String.sub text index (String.length needle) = needle then index
    else find (index + 1)
  in
  let start = find 0 in
  String.sub text 0 start ^ replacement
  ^ String.sub text (start + String.length needle)
      (String.length text - start - String.length needle)

let field old_value new_value = replace_once old_value new_value compact

let test_golden _ =
  assert_equal 355 (String.length compact);
  let parsed = parse compact in
  assert_equal
    "7c9d98f4d8e7a8ca878061dd77f4d80eb3ba5717e589214519c17c61c63fd9ff"
    (F.Sha256_hex.to_string (R.Parsed.raw_sha256 parsed));
  assert_equal
    "b1b1f57b88020b757edfc86823d51b676484a97f867b2dd77d6af4fef2501b83"
    (F.Sha256_hex.to_string (R.Parsed.identity_sha256 parsed));
  assert_equal 437 (Bytes.length (R.Parsed.identity_transcript parsed));
  assert_equal 0 (F.Route_authority.count ());
  assert_equal None
    (F.Route_authority.lookup
       (Option.get (F.Route_profile_id.of_string
                      "pascard.provisional.syntax-only")));
  match R.authorize parsed with
  | Ok _ -> assert_failure "empty authority accepted a receipt"
  | Error _ -> ()

let test_nominal_closed_values _ =
  List.iter
    (fun value -> assert_bool value (F.Language_id.of_string value <> None))
    [ "pascard"; "adabasic"; "cardalog"; "karda" ];
  List.iter
    (fun value -> assert_bool value (F.Cell_id.of_string value <> None))
    [ "fc00"; "fc01"; "fc02"; "fc03"; "fc04"; "fc05"; "fc06"; "fc07";
      "native-showcase" ];
  List.iter
    (fun value -> assert_bool value (F.Purpose.of_string value <> None))
    [ "spending"; "minting"; "certifying"; "rewarding"; "voting"; "proposing" ];
  List.iter
    (fun value -> assert_bool value (F.Operation.of_string value <> None))
    [ "compile"; "check"; "eval"; "cost"; "version" ];
  List.iter
    (fun value -> assert_bool value (F.Language_version.of_string value <> None))
    [ "0.1.0-rc1"; "2"; "0.0.0" ];
  assert_equal None (F.Language_id.of_string "PASCard");
  assert_equal None (F.Language_version.of_string "0.1.0-rc1 / surface-v2");
  assert_equal None (F.Route_profile_id.of_string "../escape");
  assert_equal None (F.Specialization_id.of_string "Upper.Case");
  assert_equal None (F.Sha256_hex.of_string (String.make 64 'A'))

let test_equivalent_identity _ =
  let variant =
    "{ \"operation\": \"compile\", \"schema\": \"cabol.family.receipt-identity\","
    ^ " \"route_profile_sha256\": \"0000000000000000000000000000000000000000000000000000000000000000\","
    ^ " \"purpose\": \"spending\", \"specialization_id\": null,"
    ^ " \"language_version\": \"0.1.0-rc1\", \"cell_id\": \"native-showcase\","
    ^ " \"format_version\": 1, \"language_id\": \"pascard\","
    ^ " \"route_profile_id\": \"pascard.provisional.syntax-only\" }"
  in
  let a = parse compact and b = parse variant in
  assert_bool "reflexive identity equality"
    (F.Identity.equal (R.Parsed.identity a) (R.Parsed.identity a));
  assert_bool "independently parsed equivalent identities compare equal"
    (F.Identity.equal (R.Parsed.identity a) (R.Parsed.identity b));
  let mutations =
    [
      ("\"language_id\":\"pascard\"", "\"language_id\":\"adabasic\"");
      ("\"language_version\":\"0.1.0-rc1\"", "\"language_version\":\"0.0.0\"");
      ("\"route_profile_id\":\"pascard.provisional.syntax-only\"", "\"route_profile_id\":\"pascard.other\"");
      ("\"cell_id\":\"native-showcase\"", "\"cell_id\":\"fc00\"");
      ("\"purpose\":\"spending\"", "\"purpose\":\"minting\"");
      ("\"operation\":\"compile\"", "\"operation\":\"check\"");
      ("\"specialization_id\":null", "\"specialization_id\":\"demo\"");
      ( "\"route_profile_sha256\":\"0000000000000000000000000000000000000000000000000000000000000000\"",
        "\"route_profile_sha256\":\"1111111111111111111111111111111111111111111111111111111111111111\"" );
    ]
  in
  List.iter
    (fun (old_value, new_value) ->
      let changed = parse (replace_once old_value new_value compact) in
      assert_bool ("mutation: " ^ old_value)
        (not
           (F.Identity.equal (R.Parsed.identity a)
              (R.Parsed.identity changed))))
    mutations

let test_defensive_copies _ =
  let input = Bytes.of_string compact in
  let parsed = parse (Bytes.to_string input) in
  Bytes.set input 0 'X';
  assert_equal compact (Bytes.to_string (R.Parsed.raw_bytes parsed));
  let raw = R.Parsed.raw_bytes parsed in
  Bytes.set raw 0 'X';
  assert_equal compact (Bytes.to_string (R.Parsed.raw_bytes parsed));
  let transcript = R.Parsed.identity_transcript parsed in
  let original = Bytes.copy transcript in
  Bytes.set transcript 0 'X';
  assert_equal original (R.Parsed.identity_transcript parsed)

let test_strict_rejections _ =
  parse_error "";
  parse_error "[]";
  parse_error "null";
  parse_error (compact ^ " {}" );
  parse_error ("\xef\xbb\xbf" ^ compact);
  parse_error (String.sub compact 0 10 ^ "\000"
               ^ String.sub compact 10 (String.length compact - 10));
  parse_error (field "\"schema\":\"cabol.family.receipt-identity\"" "\"schema\":1")
    ~path:"$.schema";
  parse_error (field "\"format_version\":1" "\"format_version\":1.0")
    ~path:"$.format_version";
  parse_error (field "\"language_id\":\"pascard\"" "\"language_id\":\"unknown\"")
    ~path:"$.language_id";
  parse_error (field "\"operation\":\"compile\"" "\"operation\":\"bad\"")
    ~path:"$.operation";
  parse_error
    (field "\"schema\":\"cabol.family.receipt-identity\""
       "\"schema\":\"cabol.family.receipt-identity\",\"schema\":\"cabol.family.receipt-identity\"")
    ~path:"$.schema";
  parse_error (replace_once "}" ",\"evidence\":true}" compact)
    ~path:"$[\"evidence\"]";
  parse_error
    (replace_once "}" ",\"x\\ny.z[0]\\\"\\\\\":true}" compact)
    ~path:"$[\"x\\ny.z[0]\\\"\\\\\"]";
  parse_error (replace_once "}" ",\"notes\":/*comment*/null}" compact);
  parse_error (replace_once "}" ",}" compact);
  parse_error (String.make 16384 'x');
  parse_error (String.make 16385 'x')

let test_specialization_and_all_fields _ =
  let value key =
    match key with
    | "schema" -> "\"cabol.family.receipt-identity\""
    | "format_version" -> "1"
    | "language_id" -> "\"pascard\""
    | "language_version" -> "\"0.1.0-rc1\""
    | "route_profile_id" -> "\"pascard.provisional.syntax-only\""
    | "cell_id" -> "\"native-showcase\""
    | "purpose" -> "\"spending\""
    | "operation" -> "\"compile\""
    | "specialization_id" -> "\"native.demo\""
    | "route_profile_sha256" -> "\"0000000000000000000000000000000000000000000000000000000000000000\""
    | _ -> assert_failure "unknown field"
  in
  let text =
    [ "schema"; "format_version"; "language_id"; "language_version";
      "route_profile_id"; "cell_id"; "purpose"; "operation";
      "specialization_id"; "route_profile_sha256" ]
    |> List.map (fun key -> Printf.sprintf "\"%s\":%s" key (value key))
    |> String.concat ","
    |> fun body -> "{" ^ body ^ "}"
  in
  let parsed = parse text in
  assert_equal (Some "native.demo")
    (Option.map F.Specialization_id.to_string
       (F.Identity.specialization_id (R.Parsed.identity parsed)))

let test_large_input_allocation _ =
  let large = Bytes.make (8 * 1024 * 1024) 'x' in
  Gc.full_major ();
  let before = Gc.allocated_bytes () in
  (match R.parse_raw large with
  | Ok _ -> assert_failure "large input accepted"
  | Error _ -> ());
  let delta = Gc.allocated_bytes () -. before in
  Printf.printf "oversized allocation delta: %.0f bytes (cap 1048576)\n%!" delta;
  assert_bool (Printf.sprintf "oversized allocation %.0f" delta)
    (delta < 1024. *. 1024.)

let () =
  run_test_tt_main
    ("receipt_r1"
    >::: [
           "golden and empty authority" >:: test_golden;
           "closed nominal values" >:: test_nominal_closed_values;
           "identity equality and mutations" >:: test_equivalent_identity;
           "defensive copies" >:: test_defensive_copies;
           "strict rejection matrix" >:: test_strict_rejections;
           "all fields and specialization" >:: test_specialization_and_all_fields;
           "oversized allocation cap" >:: test_large_input_allocation;
         ])
