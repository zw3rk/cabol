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

let parse_full source =
  match Cabol_parser.Parse.parse_string ~filename:"ldc4d.cabol" source with
  | Ok p -> p
  | Error e ->
      assert_failure
        ("ldc4d: unexpected parse error: "
        ^ Cabol_parser.Parse.format_error e)

let check_prog source =
  Cabol_validation.Type_checker.check_program (parse_full source)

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
  Cir_fixture.lower_with_locations program

let lower_full source =
  Cir_fixture.lower_with_locations (parse_full source)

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

(* LD-C4 B2 (r2 revision): a dynamic CALL target whose value is
   statically known — a WS item with a VALUE literal that is never
   written — is checked like a literal CALL. *)

let dyn_prelude target_decl target_body =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. LDC4D.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
%s
01 D PIC X(32).
PROCEDURE DIVISION.
MAIN.
%s
GOBACK RETURNING D.
END CONTRACT LDC4D.
|}
    target_decl target_body

let assert_prog_type009_naming canonical source =
  let warnings = check_prog source in
  let refused = warnings_with "TYPE009" warnings in
  assert_bool
    (Printf.sprintf "expected a TYPE009 refusal for dynamic [%s]"
       (String.sub source 0 (min 60 (String.length source))))
    (refused <> []);
  List.iter
    (fun (w : Cabol_validation.Type_checker.warning) ->
      assert_bool
        (Printf.sprintf "TYPE009 must name %s, got: %s" canonical
           w.w_message)
        (has_substring w.w_message canonical))
    refused

let assert_prog_no_type009 source =
  let warnings = check_prog source in
  let bad = warnings_with "TYPE009" warnings in
  assert_bool
    (Printf.sprintf "expected no TYPE009, got: %s"
       (String.concat "; "
          (List.map
             (fun (w : Cabol_validation.Type_checker.warning) -> w.w_message)
             bad)))
    (bad = [])

(* B2: never-written TARGET holding "blake2b" is statically known:
   checked like CALL "blake2b". *)
let test_dynamic_static_alias_refused _ =
  assert_prog_type009_naming "blake2b_256"
    (dyn_prelude "01 TARGET PIC X(7) VALUE \"blake2b\"."
       "       CALL TARGET USING \"abc\" RETURNING D.")

(* B2: the refusal names the canonical spelling through the holds-text. *)
let test_dynamic_static_alias_message _ =
  let warnings =
    check_prog
      (dyn_prelude "01 TARGET PIC X(7) VALUE \"blake2b\"."
         "       CALL TARGET USING \"abc\" RETURNING D.")
  in
  let refused = warnings_with "TYPE009" warnings in
  assert_bool "expected a TYPE009" (refused <> []);
  List.iter
    (fun (w : Cabol_validation.Type_checker.warning) ->
      assert_bool
        (Printf.sprintf "must say holds, got: %s" w.w_message)
        (has_substring w.w_message "holds"))
    refused

(* B2: letter-case in the VALUE literal still resolves (BLAKE2B). *)
let test_dynamic_static_alias_case_refused _ =
  assert_prog_type009_naming "blake2b_256"
    (dyn_prelude "01 TARGET PIC X(7) VALUE \"BLAKE2B\"."
       "       CALL TARGET USING \"abc\" RETURNING D.")

(* B2: a written TARGET is genuinely dynamic: no static refusal, and
   the lowering dispatches (no unknown-target fault). *)
let test_dynamic_written_alias_ok _ =
  assert_prog_no_type009
    (dyn_prelude "01 TARGET PIC X(7) VALUE \"blake2b\"."
       "       MOVE \"blake2b\" TO TARGET.\n       CALL TARGET USING \"abc\" RETURNING D.")

(* B2: a statically-known canonical value checks clean. *)
let test_dynamic_static_canonical_ok _ =
  assert_prog_no_type009
    (dyn_prelude "01 TARGET PIC X(11) VALUE \"blake2b_256\"."
       "       CALL TARGET USING \"abc\" RETURNING D.")

(* B2: a non-literal VALUE is not statically known. *)
let test_dynamic_nonliteral_value_ok _ =
  assert_prog_no_type009
    (dyn_prelude "01 TARGET PIC 9(5) VALUE 0."
       "       CALL TARGET USING \"abc\" RETURNING D.")

(* Lowering: a genuinely-dynamic alias target dispatches (the
   retired-alias row maps to the canonical builder). *)
let test_lower_dynamic_written_alias_dispatches _ =
  ignore
    (lower_full
       (dyn_prelude "01 TARGET PIC X(7) VALUE \"blake2b\"."
          "       MOVE \"blake2b\" TO TARGET.\n       CALL TARGET USING \"abc\" RETURNING D."))

(* ---------- executable value cells (accepted programs) ---------- *)

module Backend4 = Cabol_backend
module Opt4 = Cabol_common.Optimization_level

let pluc_bin4 =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let require_pluc4 () =
  if Sys.command (Printf.sprintf "test -x %s" (Filename.quote pluc_bin4)) <> 0
  then
    assert_failure
      "reg_LDC4 value cells require the exact pluc binary; refusing to \
       silently skip"

let compile_uplc4 ~label source level =
  require_pluc4 ();
  let program = parse_full source in
  let cps_term, _ =
    try
      Cir_fixture.lower_with_locations
        ~optimization:(Some level) program
    with Cabol_cps.Transform_error.Error err ->
      assert_failure
        (Printf.sprintf "%s: unexpected lowering refusal: %s" label
           (Cabol_cps.Transform_error.to_string err))
  in
  let field_info =
    Cabol_cps.Field_analysis.analyze_program program cps_term
  in
  let input : Backend4.Backend_input.t =
    {
      program = cps_term;
      source_files = [ { path = label ^ ".cabol"; content = Some source } ];
      field_strategy = Backend4.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None;
    }
  in
  let config =
    { (Backend4.Backend_config.default ()) with optimization = level }
  in
  let outcome = Backend4.Compile.compile_from_cps config input in
  match outcome.artifacts with
  | Some arts -> arts.Backend4.Backend_artifacts.uplc_text
  | None ->
      assert_failure
        (Printf.sprintf "%s: backend produced no artifacts: %s" label
           (String.concat "; "
              (List.map Backend4.Diagnostic.to_string outcome.diagnostics)))

let eval_has_digest ~label uplc =
  let uplc_path = Filename.temp_file "reg_ldc4_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc);
      let cmd =
        Printf.sprintf "%s --timeout 15 %s --arg '(con data (I 0))'"
          (Filename.quote pluc_bin4) (Filename.quote uplc_path)
      in
      let ic = Unix.open_process_in cmd in
      let out =
        Fun.protect
          ~finally:(fun () -> ignore (Unix.close_process_in ic))
          (fun () ->
            let buf = Buffer.create 256 in
            (try
               while true do
                 Buffer.add_string buf (input_line ic ^ "\n")
               done
             with End_of_file -> ());
            Buffer.contents buf)
      in
      assert_bool
        (Printf.sprintf "%s: expected blake2b-256 digest of \"abc\", got: %s"
           label
           (String.sub out 0 (min 200 (String.length out))))
        (has_substring out
           "#bddd813c634239723171ef3fee98579b94964e3bb1cb3e427262c8c068d52319"))

(* B2: a genuinely-dynamic alias target returns the canonical digest
   (was a pluc-6 fault before the retired-alias row). *)
let test_value_dynamic_written_alias_digests _ =
  List.iter
    (fun level ->
      eval_has_digest ~label:"dynamic-alias"
        (compile_uplc4 ~label:"dynamic-alias"
           (dyn_prelude "01 TARGET PIC X(7) VALUE \"blake2b\"."
              "       MOVE \"blake2b\" TO TARGET.\n       CALL TARGET USING \"abc\" RETURNING D.")
           level))
    [ Opt4.default; Opt4.O1 ]

(* ---------- LD-C4 B1 (r3): falsely-static channels are dynamic ---------- *)

(* B1(a): SET of an 88-level writes its parent item, for TO TRUE and
   TO FALSE alike. The target is never statically known: no TYPE009. *)

let set88_prelude body =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. LDC4S.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 TARGET PIC X(7) VALUE "blake2b".
   88 USE-SHA VALUE "sha256".
   88 USE-KEC VALUE "keccak_256".
   88 USE-B2B VALUE "blake2b".
01 D PIC X(32).
01 S PIC X(3) VALUE "abc".
PROCEDURE DIVISION.
MAIN.
%s
GOBACK RETURNING D.
END CONTRACT LDC4S.
|}
    body

let test_dynamic_set88_shapes_no_type009 _ =
  assert_prog_no_type009
    (set88_prelude "       SET USE-SHA TO TRUE.\n       CALL TARGET USING S RETURNING D.");
  assert_prog_no_type009
    (set88_prelude "       SET USE-KEC TO TRUE.\n       CALL TARGET USING S RETURNING D.");
  assert_prog_no_type009
    (set88_prelude "       SET USE-B2B TO TRUE.\n       CALL TARGET USING S RETURNING D.");
  assert_prog_no_type009
    (set88_prelude "       SET USE-SHA TO FALSE.\n       CALL TARGET USING S RETURNING D.")

(* B1(a): the SET may live in another paragraph; the write is global. *)
let test_dynamic_set88_other_paragraph_no_type009 _ =
  assert_prog_no_type009
    (set88_prelude
       "       PERFORM SETUP.\n       CALL TARGET USING S RETURNING D.\n       GOBACK RETURNING D.\nSETUP.\n       SET USE-SHA TO TRUE.")

let eval_output uplc =
  require_pluc4 ();
  let uplc_path = Filename.temp_file "reg_ldc4_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc);
      let cmd =
        Printf.sprintf "%s --timeout 15 %s --arg '(con data (I 0))'"
          (Filename.quote pluc_bin4) (Filename.quote uplc_path)
      in
      let ic = Unix.open_process_in cmd in
      let out =
        Fun.protect
          ~finally:(fun () -> ignore (Unix.close_process_in ic))
          (fun () ->
            let buf = Buffer.create 256 in
            (try
               while true do
                 Buffer.add_string buf (input_line ic ^ "\n")
               done
             with End_of_file -> ());
            Buffer.contents buf)
      in
      out)

let eval_has_hex ~label ~hex uplc =
  let out = eval_output uplc in
  assert_bool
    (Printf.sprintf "%s: expected digest %s, got: %s" label hex
       (String.sub out 0 (min 200 (String.length out))))
    (has_substring out hex)

(* B1(a) value cells: each SET dispatches the parent's runtime value. *)
let test_value_set88_digests _ =
  let sha256_abc =
    "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
  in
  let keccak256_abc =
    "4e03657aea45a94fc7d47ba826c8d667c0d1e6e33a64a036ec44f58fa12d6c45"
  in
  let blake2b256_abc =
    "bddd813c634239723171ef3fee98579b94964e3bb1cb3e427262c8c068d52319"
  in
  List.iter
    (fun level ->
      eval_has_hex ~label:"set88-sha" ~hex:sha256_abc
        (compile_uplc4 ~label:"set88-sha"
           (set88_prelude
              "       SET USE-SHA TO TRUE.\n       CALL TARGET USING S RETURNING D.")
           level);
      eval_has_hex ~label:"set88-keccak" ~hex:keccak256_abc
        (compile_uplc4 ~label:"set88-keccak"
           (set88_prelude
              "       SET USE-KEC TO TRUE.\n       CALL TARGET USING S RETURNING D.")
           level);
      eval_has_hex ~label:"set88-alias" ~hex:blake2b256_abc
        (compile_uplc4 ~label:"set88-alias"
           (set88_prelude
              "       SET USE-B2B TO TRUE.\n       CALL TARGET USING S RETURNING D.")
           level))
    [ Opt4.default; Opt4.O1; Opt4.O0 ]

(* B1: a faulting dynamic dispatch evaluates to a fault (exit nonzero),
   exactly as the BASE-compiled artifact does. *)
let eval_faults ~label uplc =
  require_pluc4 ();
  let uplc_path = Filename.temp_file "reg_ldc4_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc);
      let cmd =
        Printf.sprintf "%s --timeout 15 %s --arg '(con data (I 0))' >/dev/null 2>&1"
          (Filename.quote pluc_bin4) (Filename.quote uplc_path)
      in
      let rc = Sys.command cmd in
      assert_bool
        (Printf.sprintf "%s: expected a runtime fault, exited %d" label rc)
        (rc <> 0))

(* B1(b): a LINKAGE item is bound from the script context — its VALUE
   text is never the dispatch value. No TYPE009; lowers everywhere. *)
let linkage_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. LDC4L.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 D PIC X(32).
01 S PIC X(3) VALUE "abc".
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 R-TRANSACTION.
   10 FILLER PIC X(1).
05 R-REDEEMER.
   10 TARGET PIC X(7) VALUE "blake2b".
PROCEDURE DIVISION.
MAIN.
       CALL TARGET USING S RETURNING D.
GOBACK RETURNING D.
END CONTRACT LDC4L.
|}

let test_dynamic_linkage_no_type009 _ =
  assert_prog_no_type009 linkage_source

let test_dynamic_linkage_compiles_and_faults _ =
  List.iter
    (fun level ->
      eval_faults ~label:"linkage-dynamic"
        (compile_uplc4 ~label:"linkage-dynamic" linkage_source level))
    [ Opt4.default; Opt4.O1; Opt4.O0 ]

(* B1(b): a write through a REDEFINES alias writes the base item. *)
let redefines_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. LDC4E.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 TARGET PIC X(7) VALUE "blake2b".
01 ALIAS REDEFINES TARGET PIC X(7).
01 D PIC X(32).
01 S PIC X(3) VALUE "abc".
PROCEDURE DIVISION.
MAIN.
       MOVE "sha256 " TO ALIAS.
       CALL TARGET USING S RETURNING D.
GOBACK RETURNING D.
END CONTRACT LDC4E.
|}

let test_dynamic_redefines_no_type009 _ =
  assert_prog_no_type009 redefines_source

let test_dynamic_redefines_compiles_and_faults _ =
  List.iter
    (fun level ->
      eval_faults ~label:"redefines-dynamic"
        (compile_uplc4 ~label:"redefines-dynamic" redefines_source level))
    [ Opt4.default; Opt4.O1; Opt4.O0 ]

(* B1(b): a group MOVE writes every subordinate. *)
let group_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. LDC4G.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 G1.
   05 TARGET PIC X(7) VALUE "blake2b".
01 G2.
   05 T2 PIC X(7) VALUE "sha256 ".
01 D PIC X(32).
01 S PIC X(3) VALUE "abc".
PROCEDURE DIVISION.
MAIN.
       MOVE G2 TO G1.
       CALL TARGET USING S RETURNING D.
GOBACK RETURNING D.
END CONTRACT LDC4G.
|}

let test_dynamic_group_no_type009 _ =
  assert_prog_no_type009 group_source

(* R1: the BASE-success runtime-valued CALL in another paragraph keeps
   dispatching the canonical digest at every level. Mirrors the
   reviewer's k_written_other_paragraph probe exactly (no trailing
   GOBACK after the SETUP move — shared-PERFORM fall-through). *)
let written_para_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. LDC4P.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 TARGET PIC X(7) VALUE "blake2b".
01 D PIC X(32).
01 S PIC X(3) VALUE "abc".
PROCEDURE DIVISION.
MAIN.
       PERFORM SETUP.
       CALL TARGET USING S RETURNING D.
GOBACK RETURNING D.
SETUP.
       MOVE "blake2b" TO TARGET.
END CONTRACT LDC4P.
|}

let test_value_written_other_paragraph_digests _ =
  List.iter
    (fun level ->
      eval_has_digest ~label:"written-other-paragraph"
        (compile_uplc4 ~label:"written-other-paragraph" written_para_source
           level))
    [ Opt4.default; Opt4.O1; Opt4.O0 ]

(* B2: the dynamic canonical target returns the same digest. *)
let test_value_dynamic_canonical_digests _ =
  List.iter
    (fun level ->
      eval_has_digest ~label:"dynamic-canonical"
        (compile_uplc4 ~label:"dynamic-canonical"
           (dyn_prelude "01 TARGET PIC X(11) VALUE \"blake2b_256\"."
              "       CALL TARGET USING \"abc\" RETURNING D.")
           level))
    [ Opt4.default; Opt4.O1 ]

(* The canonical FUNCTION count is 88 (88 builtin keys; the 39-entry
   alias map holds only non-canonical spellings). v0.4.0 Wave A2 added
   RIPEMD-160 / COUNT-SET-BITS / FIND-FIRST-SET-BIT / EXP-MOD-INTEGER. *)
let test_canonical_function_count _ =
  assert_equal ~printer:string_of_int 88
    (List.length Cabol_validation.Type_checker.supported_function_names);
  assert_equal ~printer:string_of_int 120
    (List.length Cabol_validation.Type_checker.canonical_call_names)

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
           "dynamic static-known alias refused naming blake2b_256"
           >:: test_dynamic_static_alias_refused;
           "dynamic static-known refusal says holds"
           >:: test_dynamic_static_alias_message;
           "dynamic static-known uppercase alias refused"
           >:: test_dynamic_static_alias_case_refused;
           "dynamic written alias checks clean"
           >:: test_dynamic_written_alias_ok;
           "dynamic static-known canonical checks clean"
           >:: test_dynamic_static_canonical_ok;
           "dynamic non-literal VALUE checks clean"
           >:: test_dynamic_nonliteral_value_ok;
           "lowering dispatches genuinely-dynamic alias"
           >:: test_lower_dynamic_written_alias_dispatches;
           "value: dynamic alias returns the canonical digest"
           >:: test_value_dynamic_written_alias_digests;
           "value: dynamic canonical returns the digest"
           >:: test_value_dynamic_canonical_digests;
           "dynamic SET-88 shapes check clean"
           >:: test_dynamic_set88_shapes_no_type009;
           "dynamic SET-88 in another paragraph checks clean"
           >:: test_dynamic_set88_other_paragraph_no_type009;
           "value: SET-88 dispatches each digest"
           >:: test_value_set88_digests;
           "dynamic LINKAGE target checks clean"
           >:: test_dynamic_linkage_no_type009;
           "dynamic LINKAGE target compiles and faults"
           >:: test_dynamic_linkage_compiles_and_faults;
           "dynamic REDEFINES write checks clean"
           >:: test_dynamic_redefines_no_type009;
           "dynamic REDEFINES write compiles and faults"
           >:: test_dynamic_redefines_compiles_and_faults;
           "dynamic group MOVE checks clean"
           >:: test_dynamic_group_no_type009;
           "value: written target in another paragraph digests"
           >:: test_value_written_other_paragraph_digests;
           "canonical FUNCTION count is 84, CALL names 116"
           >:: test_canonical_function_count;
           "checker FUNCTION keys self-consistent"
           >:: test_checker_function_keys_self_consistent;
           "checker CALL names dispatch in lowering"
           >:: test_checker_call_names_dispatch;
         ])
