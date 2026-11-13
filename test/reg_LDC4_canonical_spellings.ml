(** reg_LDC4 — LD-C4 (user decision 2026-11-13): one canonical spelling
    per builtin FUNCTION and CALL name; alias spellings are refused with
    a located error naming the canonical spelling.

    Refusal points: the type checker ([Type_checker.check_function_call]
    for FUNCTION, the CALL-target walk in [check_stmt_functions] for
    static CALL — both as TYPE009, fatal on CLI routes via
    [require_type_safe]) and the lowering ([Transform_expr] FUNCTION
    dispatch, [Transform.transform_call_stmt] CALL dispatch — for direct
    lowering users). Unknown names keep today's behaviour (FUNCTION:
    TYPE008 advisory; CALL: downstream "Unknown function" / Midnight
    intrinsics / datum-schema family untouched).

    + canonical FUNCTION/CALL spellings check and lower clean;
    + every alias spelling (family loser, abbreviation, lowercase,
      underscore) is refused naming the canonical;
    + unknown FUNCTION still warns TYPE008 (no TYPE009); unknown and
      Midnight-intrinsic CALL names warn nothing new;
    + every checker canonical FUNCTION key resolves Canonical;
    + every checker canonical CALL name dispatches in the lowering
      (no alias/unknown error) — the cross-layer drift guard. *)

open OUnit2

let prelude =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. LDC4.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-X PIC X(30).
01 WS-Y PIC X(30).
01 WS-N PIC 9(5) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 INPUT-N PIC 9(5).
15 INPUT-M PIC 9(5).
PROCEDURE DIVISION.
MAIN.
|}

let epilogue = "       GOBACK RETURNING WS-N.\nEND CONTRACT LDC4.\n"

let parse body =
  match
    Cabol_parser.Parse.parse_string ~filename:"ldc4.cabol"
      (prelude ^ body ^ epilogue)
  with
  | Ok p -> p
  | Error e ->
      assert_failure
        ("ldc4: unexpected parse error: "
        ^ Cabol_parser.Parse.format_error e)

let check body = Cabol_validation.Type_checker.check_program (parse body)

let warnings_with code warnings =
  List.filter
    (fun (w : Cabol_validation.Type_checker.warning) -> w.w_code = code)
    warnings

let has_substring haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let assert_type009_naming canonical body =
  let warnings = check body in
  let refused = warnings_with "TYPE009" warnings in
  assert_bool
    (Printf.sprintf "expected a TYPE009 refusal for [%s]" body)
    (refused <> []);
  List.iter
    (fun (w : Cabol_validation.Type_checker.warning) ->
      assert_bool
        (Printf.sprintf "TYPE009 must name %s, got: %s" canonical
           w.w_message)
        (has_substring w.w_message canonical))
    refused

let assert_no_new_warnings body =
  let warnings = check body in
  let bad =
    List.filter
      (fun (w : Cabol_validation.Type_checker.warning) ->
        w.w_code = "TYPE009" || w.w_code = "TYPE008")
      warnings
  in
  assert_bool
    (Printf.sprintf "expected no TYPE008/TYPE009, got: %s"
       (String.concat "; "
          (List.map
             (fun (w : Cabol_validation.Type_checker.warning) ->
               "[" ^ w.w_code ^ "] " ^ w.w_message)
             bad)))
    (bad = [])

let lower body =
  let program = parse body in
  Cabol_cps.Transform.transform_program_with_locations program

let assert_lower_alias_naming canonical body =
  (try
     ignore (lower body);
     assert_failure ("expected a lowering refusal for [" ^ body ^ "]")
   with
  | Cabol_cps.Transform_error.Error err ->
      let rendered = Cabol_cps.Transform_error.to_string err in
      assert_bool
        (Printf.sprintf "lowering refusal must name %s, got: %s" canonical
           rendered)
        (has_substring rendered canonical
        && has_substring rendered "not the canonical spelling"))

(* FUNCTION: canonical spellings check clean. *)
let test_function_canonical_clean _ =
  assert_no_new_warnings
    "       MOVE FUNCTION APPEND-BYTESTRING(\"a\", \"b\") TO WS-X.\n";
  assert_no_new_warnings
    "       MOVE FUNCTION SHA-256(WS-X) TO WS-Y.\n";
  assert_no_new_warnings
    "       MOVE FUNCTION EQ-DATA(WS-X, WS-Y) TO WS-X.\n";
  assert_no_new_warnings
    "       MOVE FUNCTION LENGTH-BYTESTRING(WS-X) TO WS-N.\n"

(* FUNCTION: family-loser aliases are refused naming the canonical. *)
let test_function_family_aliases_refused _ =
  assert_type009_naming "APPEND-BYTESTRING"
    "       MOVE FUNCTION APPEND-BYTES(\"a\", \"b\") TO WS-X.\n";
  assert_type009_naming "LENGTH-BYTESTRING"
    "       MOVE FUNCTION LENGTH-BYTES(WS-X) TO WS-N.\n";
  assert_type009_naming "SLICE-BYTES"
    "       MOVE FUNCTION SLICE-BYTESTRING(1, 2, WS-X) TO WS-Y.\n";
  assert_type009_naming "EQUALS-BYTES"
    "       MOVE FUNCTION EQ-BYTES(\"a\", \"b\") TO WS-X.\n";
  assert_type009_naming "EQ-DATA"
    "       MOVE FUNCTION EQUALS-DATA(WS-X, WS-Y) TO WS-X.\n";
  assert_type009_naming "LESS-THAN-INTEGER"
    "       MOVE FUNCTION LT-INTEGER(WS-N, 1) TO WS-N.\n"

(* FUNCTION: abbreviations, lowercase and underscore aliases refused. *)
let test_function_abbrev_case_underscore_refused _ =
  assert_type009_naming "SHA-256"
    "       MOVE FUNCTION SHA256(WS-X) TO WS-Y.\n";
  assert_type009_naming "SHA-256"
    "       MOVE FUNCTION SHA2-256(WS-X) TO WS-Y.\n";
  assert_type009_naming "SHA-256"
    "       MOVE FUNCTION sha-256(WS-X) TO WS-Y.\n";
  assert_type009_naming "APPEND-BYTESTRING"
    "       MOVE FUNCTION APPEND_BYTESTRING(\"a\", \"b\") TO WS-X.\n";
  assert_type009_naming "VERIFY-ED25519-SIGNATURE"
    "       MOVE FUNCTION VERIFY-ED25519(WS-X, WS-Y, WS-X) TO WS-X.\n"

(* FUNCTION: unknown names keep TYPE008 with no TYPE009. *)
let test_function_unknown_keeps_type008 _ =
  let warnings =
    check "       MOVE FUNCTION FROBNICATE-BYTES(\"a\") TO WS-X.\n"
  in
  assert_bool "unknown FUNCTION must warn TYPE008"
    (warnings_with "TYPE008" warnings <> []);
  assert_bool "unknown FUNCTION must not warn TYPE009"
    (warnings_with "TYPE009" warnings = [])

(* CALL: canonical spellings check clean. *)
let test_call_canonical_clean _ =
  assert_no_new_warnings
    "       CALL \"sha256\" USING WS-X RETURNING WS-Y.\n";
  assert_no_new_warnings
    "       CALL \"blake2b_256\" USING WS-X RETURNING WS-Y.\n";
  assert_no_new_warnings
    "       CALL \"count-tx-outputs-at-script\" USING WS-X RETURNING WS-N.\n"

(* CALL: uppercase and abbreviation aliases are refused. *)
let test_call_aliases_refused _ =
  assert_type009_naming "sha256"
    "       CALL \"SHA256\" USING WS-X RETURNING WS-Y.\n";
  assert_type009_naming "blake2b_256"
    "       CALL \"blake2b\" USING WS-X RETURNING WS-Y.\n";
  assert_type009_naming "and-bytestring"
    "       CALL \"AND-BYTESTRING\" USING WS-X RETURNING WS-Y.\n"

(* CALL: unknown and Midnight-intrinsic names warn nothing new. *)
let test_call_unknown_and_midnight_untouched _ =
  assert_no_new_warnings
    "       CALL \"GET-LOCAL-WITNESS\" USING WS-X RETURNING WS-Y.\n";
  assert_no_new_warnings
    "       CALL \"datum-schema-vesting_datum_v1\" RETURNING WS-N.\n";
  assert_no_new_warnings
    "       CALL \"frobnicate\" USING WS-X RETURNING WS-Y.\n"

(* Lowering: FUNCTION aliases refused with the canonical spelling. *)
let test_lower_function_alias_refused _ =
  assert_lower_alias_naming "APPEND-BYTESTRING"
    "       MOVE FUNCTION APPEND-BYTES(\"a\", \"b\") TO WS-X.\n";
  assert_lower_alias_naming "SHA-256"
    "       MOVE FUNCTION sha256(WS-X) TO WS-Y.\n"

(* Lowering: CALL aliases refused with the canonical spelling. *)
let test_lower_call_alias_refused _ =
  assert_lower_alias_naming "blake2b_256"
    "       CALL \"blake2b\" USING WS-X RETURNING WS-Y.\n";
  assert_lower_alias_naming "sha256"
    "       CALL \"SHA256\" USING WS-X RETURNING WS-Y.\n"

(* Lowering: canonical FUNCTION and CALL names dispatch (smoke). *)
let test_lower_canonical_dispatch _ =
  ignore
    (lower "       MOVE FUNCTION APPEND-BYTESTRING(\"a\", \"b\") TO WS-X.\n");
  ignore (lower "       CALL \"sha256\" USING WS-X RETURNING WS-Y.\n")

(* Consistency: every checker canonical FUNCTION key resolves Canonical
   (no key shadowed by the alias map, no duplicate drift). *)
let test_checker_function_keys_self_consistent _ =
  let seen = Hashtbl.create 128 in
  List.iter
    (fun key ->
      (match Cabol_validation.Type_checker.resolve_function_name key with
      | Cabol_validation.Type_checker.Canonical -> ()
      | Cabol_validation.Type_checker.Alias c ->
          assert_failure
            (Printf.sprintf "checker key %s resolves Alias %s" key c)
      | Cabol_validation.Type_checker.Unknown ->
          assert_failure
            (Printf.sprintf "checker key %s resolves Unknown" key));
      assert_bool
        (Printf.sprintf "duplicate checker key %s" key)
        (not (Hashtbl.mem seen key));
      Hashtbl.add seen key ())
    Cabol_validation.Type_checker.supported_function_names

(* Consistency (cross-layer drift guard): every checker canonical CALL
   name dispatches in the lowering — the refusal is neither an alias
   refusal nor an unknown-name refusal. Arity/kind errors prove the
   name reached a real builder. *)
let test_checker_call_names_dispatch _ =
  let failures = ref [] in
  List.iter
    (fun name ->
      let body =
        Printf.sprintf "       CALL \"%s\" USING WS-X RETURNING WS-Y.\n" name
      in
      (try
         ignore (lower body)
       with
       | Cabol_cps.Transform_error.Error err ->
           let rendered = Cabol_cps.Transform_error.to_string err in
           if
             has_substring rendered "not the canonical spelling"
             || has_substring rendered "Unknown function"
             || has_substring rendered "Unknown dynamic CALL target"
           then failures := (name, rendered) :: !failures
           else ()
       | exn ->
           failures := (name, Printexc.to_string exn) :: !failures))
    Cabol_validation.Type_checker.canonical_call_names;
  assert_bool
    (Printf.sprintf "CALL names failing dispatch: %s"
       (String.concat "; "
          (List.map
             (fun (n, e) -> n ^ " => " ^ e)
             (List.rev !failures))))
    (!failures = [])

let () =
  run_test_tt_main
    ("reg-ldc4-canonical-spellings"
    >::: [
           "FUNCTION canonical spellings check clean"
           >:: test_function_canonical_clean;
           "FUNCTION family-loser aliases refused"
           >:: test_function_family_aliases_refused;
           "FUNCTION abbrev/case/underscore aliases refused"
           >:: test_function_abbrev_case_underscore_refused;
           "FUNCTION unknown keeps TYPE008"
           >:: test_function_unknown_keeps_type008;
           "CALL canonical spellings check clean"
           >:: test_call_canonical_clean;
           "CALL aliases refused"
           >:: test_call_aliases_refused;
           "CALL unknown and Midnight names untouched"
           >:: test_call_unknown_and_midnight_untouched;
           "lowering refuses FUNCTION aliases"
           >:: test_lower_function_alias_refused;
           "lowering refuses CALL aliases"
           >:: test_lower_call_alias_refused;
           "lowering dispatches canonical names"
           >:: test_lower_canonical_dispatch;
           "checker FUNCTION keys self-consistent"
           >:: test_checker_function_keys_self_consistent;
           "checker CALL names dispatch in lowering"
           >:: test_checker_call_names_dispatch;
         ])
