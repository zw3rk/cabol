(* WO-D3: CABOL theorem identifiers that collide with Lean keywords.

   Frozen design (controller decision in WO-D3): the generated Lean
   DECLARATION name of a CABOL theorem would be emitted guillemet-escaped
   ("«def»") at the name-emission boundary via a single `lean_decl_name`
   helper beside `sanitize_lean_name`/`lower_lean_name` — but only sound
   if EVERY consumer records the same escaped form. The manifest
   `leanTheorem.name` lives outside the D3 write boundary, so an escaped
   name cannot round-trip; per the WO's frozen fallback, keyword-
   colliding theorem names are therefore rejected by a source-located
   validation error (validate_theorem_names) instead of being emitted
   inconsistently — never a silent mangle. The CABOL-level theorem name
   is never touched, and already-prefixed diagnostic/placeholder names
   (`cabolBlasterDiagnostic_…`, `cabolInteger_…`) stay unescaped — their
   full identifier is not a Lean keyword.

   Correct-case pins: ordinary names emit byte-identically to pre-D3
   output (digest-pinned fixture sources below), special-character
   sanitization is unchanged, and valid neighboring names (e.g. DEF-ALT
   → def_alt, not a keyword) stay fully eligible.

   Fixture note: of the WO's representative keyword set, `THEOREM` and
   `END` are CABOL-reserved words (src/parser/lexer.mll keyword table) and
   cannot reach the theorem-name IDENTIFIER slot through the frozen CABOL
   surface (the helper is asserted over them directly below);
   `#eval`/`#check` contain a character the surface cannot spell in an
   identifier (sanitization maps them to the non-keywords
   `_eval`/`_check`, also asserted directly). Every other keyword — plus
   hyphenated spellings that sanitize onto multi-word Lean keywords
   (`SET-OPTION` → `set_option`) — is exercised through the real
   parse → generate pipeline. *)

open OUnit2

let parse code =
  match Cabol_parser.Parse.parse_string ~filename:"blaster_test.cabol" code with
  | Ok program -> program
  | Error err ->
      assert_failure
        (Printf.sprintf "unexpected parse error: %s"
           (Cabol_parser.Parse.format_error err))

let base_contract verification =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-THEOREM-TEST.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 VESTING-TRANSACTION.
   10 SCR-SIGNATORIES FIELD-INDEX SIGNATORIES OCCURS 10 TIMES.
      15 SCR-SIGNATORY-PKH PIC X(56).
   10 SCR-VALID-RANGE FIELD-INDEX VALID-RANGE.
      15 SCR-RANGE-START PIC S9(18) USAGE COMP-5.
05 VESTING-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 VESTING-DATUM.
   15 BENEFICIARY-PKH PIC X(56).
   15 DEADLINE-TIMESTAMP PIC S9(18) USAGE COMP-5.

%s
PROCEDURE DIVISION.
MAIN.
    VALIDATE SIGNATURE OF BENEFICIARY-PKH.
    VALIDATE TIME-RANGE IS AFTER DEADLINE-TIMESTAMP.
    ACCEPT.

END CONTRACT BLASTER-THEOREM-TEST.
|} verification

let keyword_theorem name =
  Printf.sprintf
    {|VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM %s.
   FOR SPENDING.
   IF SCRIPT ACCEPTS THEN TRUE.
END-THEOREM.

|} name

let two_theorems first second =
  Printf.sprintf
    {|VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM %s.
   FOR SPENDING.
   IF SCRIPT ACCEPTS THEN TRUE.
END-THEOREM.
THEOREM %s.
   FOR SPENDING.
   IF SCRIPT ACCEPTS THEN TRUE.
END-THEOREM.

|} first second

let artifact_hex = "artifacts/blaster_theorem_keywords_test.single-cbor.hex"

let lean_source_of code =
  let program = parse code in
  Cabol_blaster.Blaster_gen.lean_source ~program ~artifact_hex

let manifest_of code =
  let program = parse code in
  Cabol_blaster.Blaster_gen.manifest_json
    ~program
    ~uplc_file:"artifacts/blaster_theorem_keywords_test.uplc"
    ~flat_file:"artifacts/blaster_theorem_keywords_test.flat"
    ~cbor_file:artifact_hex

let string_contains haystack needle =
  let haystack_len = String.length haystack in
  let needle_len = String.length needle in
  let rec loop i =
    i + needle_len <= haystack_len
    && (String.sub haystack i needle_len = needle || loop (i + 1))
  in
  needle_len = 0 || loop 0

let assert_contains haystack needle =
  assert_bool
    (Printf.sprintf "expected generated text to contain: %s" needle)
    (string_contains haystack needle)

(* The exact declaration line: `theorem def :` (start of line, so
   `theorem defend :`-style substrings cannot false-positive). *)
let unescaped_decl_line lean = "\ntheorem " ^ lean ^ " :"

let parse_manifest json =
  match Yojson.Safe.from_string json with
  | `Assoc _ as manifest -> manifest
  | _ -> assert_failure "manifest is not a JSON object"
  | exception Yojson.Json_error message ->
      assert_failure (Printf.sprintf "manifest is not valid JSON: %s" message)

let json_member key json =
  match Yojson.Safe.Util.member key json with
  | `Null ->
      assert_failure (Printf.sprintf "manifest is missing key: %s" key)
  | value -> value

let json_string_member key json =
  match json_member key json with
  | `String s -> s
  | other ->
      assert_failure
        (Printf.sprintf "manifest key %s is not a string: %s" key
           (Yojson.Safe.to_string other))

let json_list key json =
  match json_member key json with
  | `List items -> items
  | other ->
      assert_failure
        (Printf.sprintf "manifest key %s is not a list: %s" key
           (Yojson.Safe.to_string other))

(* Keyword names reachable through the frozen CABOL surface, paired with
   the sanitized lowered form the Lean declaration must escape. `DEF` is
   exercised in depth by the dedicated cross-module/manifest tests below;
   the rest assert the emitted declaration line. *)
let constructible_keyword_cases =
  [ ("DEF", "def");
    ("MATCH", "match");
    ("SORRY", "sorry");
    ("AXIOM", "axiom");
    ("PRIVATE", "private");
    ("EXAMPLE", "example");
    ("LEMMA", "lemma");
    ("INSTANCE", "instance");
    ("NAMESPACE", "namespace");
    ("MUTUAL", "mutual");
    ("PARTIAL", "partial");
    ("NONCOMPUTABLE", "noncomputable");
    ("UNSAFE", "unsafe");
    ("MACRO", "macro");
    ("SYNTAX", "syntax");
    ("SET-OPTION", "set_option");
    ("OPEN", "open");
    ("IMPORT", "import");
    ("STRUCTURE", "structure");
    ("INDUCTIVELY", "inductively");
    ("FUN", "fun");
    ("LET", "let") ]

(* The generation failure message for a keyword-colliding theorem name:
   located, naming the CABOL name and the lowered keyword. *)
let generation_failure code =
  try
    ignore (lean_source_of code);
    assert_failure "expected theorem generation to be rejected"
  with Failure message -> message

(* The WO fallback: every keyword-colliding theorem name is rejected with
   a source-located error naming the keyword and the CABOL location. *)
let test_keyword_theorem_names_are_rejected_with_located_error _ =
  List.iter
    (fun (cabol_name, lean) ->
       let message =
         generation_failure (base_contract (keyword_theorem cabol_name))
       in
       assert_contains message
         (Printf.sprintf "Blaster theorem %s lowers to Lean keyword %s"
            cabol_name lean);
       assert_contains message "(at blaster_test.cabol:")
    constructible_keyword_cases

(* The rejection fires at the shared validation gate, so NO artifact is
   ever produced for a keyword-named theorem — the generated project
   cannot contain an unparseable declaration, and the manifest cannot
   name a declaration that does not exist. Every generation entry point
   validates first. *)
let rejects thunk =
  try
    ignore (thunk ());
    assert_failure "expected generation to be rejected"
  with Failure _ -> ()

let test_keyword_theorem_rejected_before_any_artifact _ =
  let code = base_contract (keyword_theorem "DEF") in
  let program = parse code in
  let uplc_file = "artifacts/blaster_theorem_keywords_test.uplc" in
  let flat_file = "artifacts/blaster_theorem_keywords_test.flat" in
  rejects (fun () -> lean_source_of code);
  rejects (fun () -> manifest_of code);
  rejects (fun () -> Cabol_blaster.Blaster_gen.spec_source ~program);
  rejects
    (fun () ->
       Cabol_blaster.Blaster_gen.obligations_source ~program ~artifact_hex);
  rejects
    (fun () ->
       Cabol_blaster.Blaster_gen.diagnostics_source ~program ~artifact_hex);
  rejects
    (fun () ->
       Cabol_blaster.Blaster_gen.prepared_source ~program ~artifact_hex);
  rejects
    (fun () ->
       Cabol_blaster.Blaster_gen.readme_source
         ~program ~uplc_file ~flat_file ~cbor_file:artifact_hex)

(* Ordinary names must emit byte-identically to pre-D3 output. The pin
   covers every generated artifact the fix can touch (Theorems source,
   manifest JSON, Spec, Obligations, Prepared, Diagnostics, README).
   Digests are MD5 (Stdlib Digest) — change detectors for byte-identity,
   not security. *)
let md5 s = Digest.to_hex (Digest.string s)

let pinned_ordinary_name = "ACCEPT-SUCCESS-IS-TRUE"

let ordinary_artifacts () =
  let program = parse (base_contract (keyword_theorem pinned_ordinary_name)) in
  let uplc_file = "artifacts/blaster_theorem_keywords_test.uplc" in
  let flat_file = "artifacts/blaster_theorem_keywords_test.flat" in
  [ ("lean_source",
     Cabol_blaster.Blaster_gen.lean_source ~program ~artifact_hex);
    ("manifest",
     Cabol_blaster.Blaster_gen.manifest_json
       ~program ~uplc_file ~flat_file ~cbor_file:artifact_hex);
    ("spec", Cabol_blaster.Blaster_gen.spec_source ~program);
    ("obligations",
     Cabol_blaster.Blaster_gen.obligations_source ~program ~artifact_hex);
    ("prepared",
     Cabol_blaster.Blaster_gen.prepared_source ~program ~artifact_hex);
    ("diagnostics",
     Cabol_blaster.Blaster_gen.diagnostics_source ~program ~artifact_hex);
    ("readme",
     Cabol_blaster.Blaster_gen.readme_source
       ~program ~uplc_file ~flat_file ~cbor_file:artifact_hex) ]

(* Golden MD5 digests of the pre-D3 (base 5ea0ee6da) output for
   [ordinary_artifacts]. Captured at the base revision before the D3
   change; these pins make the ordinary-name byte-identity contract
   explicit and enforce it from now on. *)
let pinned_ordinary_digests =
  [ ("lean_source", "3d3e28bb7246042904d4faa79e748261");
    (* lean_source pin updated at gate r90 for two reviewed generator
       changes: lane 81 (6b5a50337) replaced the datum-spine
       `try cases X <;> ... try rename_i` with constructor-exact
       `cases X with | Constr .. | Map .. | List .. | I .. | B ..` and
       `| nil | cons` arms; lane 93 (ace6c8179) made the theorem tail
       tolerate dsimp (`try dsimp`, a split `all_goals`, three comment
       lines). The 9c1331932 generator over the same fixture still
       reproduces all seven old pins; the lean_source diff is exactly
       those two changes and the other six artifacts are unchanged.
       Earlier: lean_source pin updated after Wave-H pass-3 (commit 5da5f524c8):
       the Theorems header's reviewed perf fix raised set_option
       maxHeartbeats 40000000 -> 80000000 (D2b Option-totalling made
       the generated matches heavier; bank-11/12/13 hit the 40M whnf
       cap). Compiler-only emission check confirmed the old pinned
       emission and the current one differ in exactly that one line.
       All other pins unchanged. *)
    ("manifest", "f30c5f08e8deb460c84a240f06194d42");
    ("spec", "c7e16826d6fe8452998eadf3fa4e79d7");
    (* spec pin updated after WO-D2b and again after WO-D-INT: the Spec
       prelude's audited partial ops are Option-totalled (no silent
       defaults; WO-D2b, commit 516aab5aa, pin repaired by 877bac80a), and
       WO-D-INT's Muse-G3 P2-1 fix makes cabolDataListTail's empty-list arm
       fail like the CEK `tailList []` failure (`Data.List (_ :: tail)`),
       so any Spec embedding the prelude changes bytes; reviewed reasons =
       D2b's census-scoped, supervisor-ACCEPTed semantic fix and P2-1's
       CEK-matching tail failure fix. All other pins unchanged. *)
    ("obligations", "03e0a1b979a91575336af0574986c6a1");
    (* prepared pin updated after Wave-H pass-3 (commit 5da5f524c8):
       the Prepared header's reviewed perf fix raised set_option
       maxHeartbeats 40000000 -> 80000000 (D2b Option-totalling made
       the generated matches heavier; bank-11/12/13 hit the 40M whnf
       cap). Compiler-only emission check confirmed the old pinned
       emission and the current one differ in exactly that one line
       (reverting it reproduces the old pin ecd8130c8330e772c3751f645fdaf80c
       exactly). All other pins unchanged. *)
    ("prepared", "27b996c2372a289d5df2157f057a9723");
    ("diagnostics", "b42a447338132bfeac5fbab15758bbd5");
    ("readme", "7ceba0592c5e8a4499cab262fec00cdd") ]

let pinned_digest field =
  match List.assoc_opt field pinned_ordinary_digests with
  | Some digest -> digest
  | None -> invalid_arg ("no pinned digest for " ^ field)

let test_ordinary_names_emit_byte_identically _ =
  List.iter
    (fun (field, actual) ->
       let actual_digest = md5 actual in
       assert_equal
         ~msg:(Printf.sprintf
                 "byte-identity pin for %s drifted (update \
                  pinned_ordinary_digests only with a reviewed reason; \
                  actual md5 %s)"
                 field actual_digest)
         (pinned_digest field) actual_digest)
    (ordinary_artifacts ())

(* A non-keyword name containing special characters still sanitizes
   exactly as before (hyphens → underscores; digits stay after the
   mandatory letter-leading identifier start — lexer.mll
   `identifier = letter alphanumeric*`, so a leading digit cannot be
   spelled through the frozen surface at all). *)
let test_non_keyword_special_character_names_sanitize_unchanged _ =
  let lean_text =
    lean_source_of (base_contract (keyword_theorem "SIGNED-BY-ALICE-2024"))
  in
  assert_contains lean_text "\ntheorem signed_by_alice_2024 :";
  let lean_text' = lean_source_of (base_contract (keyword_theorem "A-1-STORE")) in
  assert_contains lean_text' "\ntheorem a_1_store :"

(* Valid neighboring names stay eligible: only the exact keyword
   collision is rejected; DEF-ALT lowers to def_alt (not a keyword) and
   generates normally, with the manifest recording the same name the
   declaration uses. *)
let test_non_keyword_neighbors_stay_eligible _ =
  (* The neighboring name generates and round-trips unescaped. *)
  let lean_text =
    lean_source_of (base_contract (keyword_theorem "DEF-ALT"))
  in
  assert_contains lean_text (unescaped_decl_line "def_alt");
  let manifest =
    parse_manifest (manifest_of (base_contract (keyword_theorem "DEF-ALT")))
  in
  let source_theorems = json_list "sourceTheorems" manifest in
  assert_equal 1 (List.length source_theorems);
  (match source_theorems with
   | [ entry ] ->
       assert_equal "DEF-ALT" (json_string_member "theorem" entry);
       let lean_theorem = json_member "leanTheorem" entry in
       assert_equal "def_alt" (json_string_member "name" lean_theorem);
       assert_equal "def_alt" (json_string_member "leanName" entry)
   | _ -> assert_failure "expected exactly one source theorem");
  (* Contrast: the exact keyword spelling stays rejected. *)
  let message = generation_failure (base_contract (keyword_theorem "DEF")) in
  assert_contains message "lowers to Lean keyword def"

(* Duplicate keyword names still collapse to one declaration name and are
   rejected by the existing uniqueness validation. *)
let test_duplicate_keyword_names_still_rejected _ =
  try
    ignore (lean_source_of (base_contract (two_theorems "DEF" "DEF")));
    assert_failure "expected duplicate keyword theorem names to be rejected"
  with Failure _ -> ()

(* Direct membership handling of the frozen explicit keyword list,
   including the entries the CABOL surface cannot spell as theorem names:
   `THEOREM`/`END` are CABOL-reserved words, and `#eval`/`#check`
   sanitize onto the NON-keywords `_eval`/`_check` and must NOT be
   escaped. *)
let test_lean_decl_keyword_list_membership _ =
  let keyword_names =
    [ "theorem"; "def"; "lemma"; "example"; "instance"; "axiom"; "sorry";
      "match"; "end"; "private"; "section"; "namespace"; "mutual";
      "partial"; "noncomputable"; "unsafe"; "macro"; "syntax";
      "set_option"; "open"; "import"; "structure"; "inductively"; "fun";
      "let"; "#eval"; "#check" ]
  in
  List.iter
    (fun keyword ->
       assert_equal ~msg:(Printf.sprintf "lean_decl_name %s" keyword)
         ("«" ^ keyword ^ "»")
         (Cabol_blaster.Blaster_gen.lean_decl_name keyword))
    (List.filter (fun k -> k <> "#eval" && k <> "#check") keyword_names);
  (* Sanitization maps `#` to `_`, so the `#eval`/`#check` list entries
     can never be reached: the sanitized forms `_eval`/`_check` are not
     keywords and stay unescaped. *)
  assert_equal "_eval" (Cabol_blaster.Blaster_gen.lean_decl_name "#EVAL");
  assert_equal "_eval" (Cabol_blaster.Blaster_gen.lean_decl_name "#eval");
  assert_equal "_check" (Cabol_blaster.Blaster_gen.lean_decl_name "#CHECK");
  assert_equal "_check" (Cabol_blaster.Blaster_gen.lean_decl_name "#check");
  (* CABOL-reserved spellings cannot be theorem names, but the helper is
     still total over them. *)
  assert_equal "«theorem»"
    (Cabol_blaster.Blaster_gen.lean_decl_name "THEOREM");
  assert_equal "«end»" (Cabol_blaster.Blaster_gen.lean_decl_name "END")

let () =
  run_test_tt_main
    ("test_blaster_theorem_keywords" >::: [
       "keyword_theorem_names_are_rejected_with_located_error"
         >:: test_keyword_theorem_names_are_rejected_with_located_error;
       "keyword_theorem_rejected_before_any_artifact"
         >:: test_keyword_theorem_rejected_before_any_artifact;
       "ordinary_names_emit_byte_identically"
         >:: test_ordinary_names_emit_byte_identically;
       "non_keyword_special_character_names_sanitize_unchanged"
         >:: test_non_keyword_special_character_names_sanitize_unchanged;
       "non_keyword_neighbors_stay_eligible"
         >:: test_non_keyword_neighbors_stay_eligible;
       "duplicate_keyword_names_still_rejected"
         >:: test_duplicate_keyword_names_still_rejected;
       "lean_decl_keyword_list_membership"
         >:: test_lean_decl_keyword_list_membership;
     ])
