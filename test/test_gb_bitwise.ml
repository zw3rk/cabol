(* G-B gap-closure lane (WO-GB-cabol) — CC-0100 bitwise FUNCTION
   carrier tests.

   Value-level law (COMMON-LAWS): every new FUNCTION ships (a) a
   value-level test with concrete bytes/integers asserted through the
   FULL pipeline — parse -> CPS -> Backend.Compile.compile_from_cps ->
   emitted UPLC text — not just "it parses"; (b) a located diagnostic
   test (exact file:line:col) for at least one malformed use; and
   (c) the CC-0100-shape demonstration (bytes_big_from_unsigned_int +
   XOR/AND/OR over two 32-byte words).

   Additive-only law: the last section pins that the legacy
   AND/OR/XOR-BYTESTRING spellings keep their exact raw lowering (no
   length guard) — the blaster theorem corpus depends on it. *)

open OUnit2
open Cabol_parser
open Cabol_cps

(* ------------------------------------------------------------------ *)
(* CPS walkers (same shape as test_call_cps.ml)                        *)

let rec count_primop primop = function
  | Cps_ast.TLocated (_, term) -> count_primop primop term
  | Cps_ast.TPrimApp (op, args, _) ->
      (if op = primop then 1 else 0)
      + List.fold_left (fun acc arg -> acc + count_primop primop arg) 0 args
  | Cps_ast.TLet (_, e1, e2) ->
      count_primop primop e1 + count_primop primop e2
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      count_primop primop e1 + count_primop primop e2
  | Cps_ast.TIf (c, t, f) ->
      count_primop primop c + count_primop primop t + count_primop primop f
  | Cps_ast.TConstr (_, args) ->
      List.fold_left (fun n arg -> n + count_primop primop arg) 0 args
  | Cps_ast.TCase (fn, args) | Cps_ast.TApp (fn, args) ->
      count_primop primop fn
      + List.fold_left (fun acc arg -> acc + count_primop primop arg) 0 args
  | Cps_ast.TContApp (_, args) ->
      List.fold_left (fun acc arg -> acc + count_primop primop arg) 0 args
  | Cps_ast.TSelect (term, _) -> count_primop primop term
  | Cps_ast.THalt term -> count_primop primop term
  | _ -> 0

let rec contains_terror msg = function
  | Cps_ast.TLocated (_, term) -> contains_terror msg term
  | Cps_ast.TError actual -> String.trim actual = String.trim msg
  | Cps_ast.TLet (_, e1, e2) ->
      contains_terror msg e1 || contains_terror msg e2
  | Cps_ast.TLetCont (_, _, e1, e2) ->
      contains_terror msg e1 || contains_terror msg e2
  | Cps_ast.TIf (c, t, f) ->
      contains_terror msg c || contains_terror msg t
      || contains_terror msg f
  | Cps_ast.TConstr (_, args) -> List.exists (contains_terror msg) args
  | Cps_ast.TCase (fn, args) | Cps_ast.TApp (fn, args) ->
      contains_terror msg fn || List.exists (contains_terror msg) args
  | Cps_ast.TContApp (_, args) ->
      List.exists (contains_terror msg) args
  | Cps_ast.TSelect (term, _) -> contains_terror msg term
  | Cps_ast.THalt term -> contains_terror msg term
  | _ -> false

(* The fixed V3-preamble primop contribution (measured, not hardcoded —
   same discipline as test_call_cps.ml). *)
let v3_preamble_baseline_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. gb-preamble-baseline.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5 VALUE 1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        ACCEPT.

END CONTRACT gb-preamble-baseline.
|}

let v3_preamble_primop_count primop =
  match
    Parse.parse_string ~filename:"gb_preamble_baseline.cabol"
      v3_preamble_baseline_source
  with
  | Ok prog -> count_primop primop (Cir_fixture.lower prog).body
  | Error err ->
      failwith ("gb preamble baseline failed to parse: " ^ Parse.format_error err)

let count_user_primop primop body =
  count_primop primop body - v3_preamble_primop_count primop

(* ------------------------------------------------------------------ *)
(* Full-pipeline compile helper (parse -> CPS -> backend artifacts).   *)

module Backend = Cabol_backend

let gb_compile ~label code =
  match Parse.parse_string ~filename:(label ^ ".cabol") code with
  | Error err ->
      assert_failure (Printf.sprintf "%s: parse error: %s" label (Parse.format_error err))
  | Ok program ->
      let cps, _synthetic_locs =
        Cir_fixture.lower_with_locations program
      in
      let field_info = Field_analysis.analyze_program program cps in
      let input : Backend.Backend_input.t =
        { program = cps;
          source_files =
            [ { path = label ^ ".cabol"; content = Some code } ];
          field_strategy = Backend.Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = None }
      in
      let outcome =
        Backend.Compile.compile_from_cps
          (Backend.Backend_config.default ())
          input
      in
      (match outcome.artifacts with
       | Some artifacts -> artifacts.uplc_text
       | None ->
           assert_failure
             (Printf.sprintf "%s: compile failed: %s" label
                (String.concat "; "
                   (List.map Backend.Diagnostic.to_string outcome.diagnostics))))

let assert_contains ~what haystack needle =
  assert_bool
    (Printf.sprintf "%s: expected %S in the emitted UPLC" what needle)
    (let re = Str.regexp_string needle in
     try Str.search_forward re haystack 0 |> ignore; true with Not_found -> false)

(* Located-diagnostic helper (V-C round-2 pattern): assert the exact
   message and the raw file:line:col position. [col_start] is the RAW
   0-based field; the CLI prints it 1-based. *)
let gb_expect_located_error expected_msg expected_line expected_col code =
  match Parse.parse_string ~filename:"gb_malformed.cabol" code with
  | Ok prog ->
      (try
         ignore (Cir_fixture.lower prog);
         assert_failure ("expected located transform error: " ^ expected_msg)
       with
       | Cabol_cps.Transform_error.Error
           (Cabol_cps.Transform_error.Located (Some loc, msg)) ->
           assert_equal ~printer:(fun s -> s) expected_msg msg;
           assert_equal ~printer:string_of_int expected_line
             loc.Cabol_common.Ast.line_start;
           assert_equal ~printer:string_of_int expected_col
             loc.Cabol_common.Ast.col_start;
           assert_bool "located diagnostic names the source file"
             (loc.Cabol_common.Ast.filename = "gb_malformed.cabol")
       | Cabol_cps.Transform_error.Error other ->
           assert_failure
             ("expected Located error, got: "
              ^ Cabol_cps.Transform_error.to_string other))
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(* Shared minimal SPENDING contract skeleton. [main_body] carries the
   procedure sentences; the malformed-call tests count lines onto the
   template's fixed prologue. *)
let gb_contract ~contract_id ~ws_section ~main_body =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. %s.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
%s
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 C.
   10 FILLER PIC X(1).
05 R.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
%s
        ACCEPT.

END CONTRACT %s.
|}
    contract_id ws_section main_body contract_id

let gb_ws_decl =
  {|77 WS-A PIC X(4).
77 WS-B PIC X(4).
77 WS-W PIC X(4).
77 WS-N PIC S9(18) USAGE COMP-5 VALUE 0.
|}

(* ------------------------------------------------------------------ *)
(* (a) Value-level: concrete bytes through the full pipeline           *)

(* BYTESTRING-XOR on two 2-byte hex literals: the emitted UPLC carries
   the concrete operand bytes (#00ff / #0ff0), the xorByteString
   builtin, AND the equal-length guard (lengthOfByteString x2,
   equalsInteger, error branch). *)
let test_gb_xor_value_level_full_pipeline _ =
  let code =
    gb_contract ~contract_id:"gb-xor-value"
      ~ws_section:gb_ws_decl
      ~main_body:
        {|        MOVE FUNCTION BYTESTRING-XOR(FALSE, x"00ff", x"0ff0") TO WS-W.
        IF WS-W IS NOT EQUAL TO x"0f0f"
            REJECT BECAUSE "wrong XOR result"
        END-IF.
|}
  in
  let uplc = gb_compile ~label:"test_gb_xor_value" code in
  assert_contains ~what:"BYTESTRING-XOR operands" uplc "#00ff";
  assert_contains ~what:"BYTESTRING-XOR operands" uplc "#0ff0";
  assert_contains ~what:"BYTESTRING-XOR builtin" uplc "xorByteString";
  assert_contains ~what:"length guard" uplc "lengthOfByteString";
  assert_contains ~what:"length guard compare" uplc "equalsInteger";
  (* CPS shape: exactly one user-level XOR application, guarded. *)
  match Parse.parse_string ~filename:"test_gb_xor_value.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal ~printer:string_of_int 1
        (count_user_primop Cps_ast.PXorByteString cps.body);
      assert_bool "guard computes both operand lengths"
        (count_user_primop Cps_ast.PLengthOfByteString cps.body >= 2);
      assert_bool "guard fails closed with a named TError"
        (contains_terror
           "FUNCTION BYTESTRING-XOR: operand length mismatch — bitwise \
            operands must be equal length; CABOL never pads (this \
            spelling refuses the UPLC zero-extension)"
           cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_gb_and_or_value_level_full_pipeline _ =
  let code =
    gb_contract ~contract_id:"gb-and-or-value"
      ~ws_section:gb_ws_decl
      ~main_body:
        {|        MOVE FUNCTION BYTESTRING-AND(TRUE, x"00ff", x"0ff0") TO WS-W.
        IF WS-W IS NOT EQUAL TO x"00f0"
            REJECT BECAUSE "wrong AND result"
        END-IF.
        MOVE FUNCTION BYTESTRING-OR(TRUE, x"00ff", x"0ff0") TO WS-W.
        IF WS-W IS NOT EQUAL TO x"0fff"
            REJECT BECAUSE "wrong OR result"
        END-IF.
|}
  in
  let uplc = gb_compile ~label:"test_gb_and_or_value" code in
  assert_contains ~what:"BYTESTRING-AND builtin" uplc "andByteString";
  assert_contains ~what:"BYTESTRING-OR builtin" uplc "orByteString";
  assert_contains ~what:"concrete operands" uplc "#00ff";
  assert_contains ~what:"concrete operands" uplc "#0ff0";
  assert_contains ~what:"length guard" uplc "lengthOfByteString";
  match Parse.parse_string ~filename:"test_gb_and_or_value.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal ~printer:string_of_int 1
        (count_user_primop Cps_ast.PAndByteString cps.body);
      assert_equal ~printer:string_of_int 1
        (count_user_primop Cps_ast.POrByteString cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(* LD-C4 (user decision 2026-11-13) retirement tombstone: underscore
   alias spellings no longer dispatch — they are refused with a located
   diagnostic naming the canonical spelling. The "hyphen and underscore
   coexist" catalogue convention is superseded; the canonical
   BYTESTRING-XOR keeps the exact raw lowering pinned by
   test_gb_legacy_spellings_lowering_unchanged. *)
let test_gb_underscore_aliases _ =
  let code =
    gb_contract ~contract_id:"gb-underscore-aliases"
      ~ws_section:gb_ws_decl
      ~main_body:
        {|        MOVE FUNCTION BYTESTRING_XOR(FALSE, x"00ff", x"0ff0") TO WS-W.
|}
  in
  gb_expect_located_error
    "error: [TYPE009] FUNCTION BYTESTRING_XOR is not the canonical spelling; \
     use FUNCTION BYTESTRING-XOR"
    29 13 code

(* ------------------------------------------------------------------ *)
(* (b) Located diagnostics                                             *)

(* Line 29 of the template below is the MOVE sentence (8-space indent
   -> raw col_start 8; the CLI prints 9). *)
let test_gb_length_mismatch_located _ =
  let code =
    gb_contract ~contract_id:"gb-xor-mismatch"
      ~ws_section:gb_ws_decl
      ~main_body:
        {|        MOVE FUNCTION BYTESTRING-XOR(FALSE, "aa", "bbbb") TO WS-W.
|}
  in
  gb_expect_located_error
    "FUNCTION BYTESTRING-XOR: operand length mismatch (2 vs 4 bytes) — \
     bitwise operands must be equal length; CABOL never pads or truncates"
    29 8 code

(* The early TYPE007 arity check (Cabol_validation.Type_checker, via the
   Cir_fixture.lower guard) fires before the lowering's own
   gb_fail_closed_bitwise arity branch, so the diagnostic carries the
   checker's "error: [TYPE007]" prefix and points at the call's own
   span (the FUNCTION keyword, column 13) rather than the statement
   span — with the lowering's parameter description carried over. *)
let test_gb_arity_located _ =
  let code =
    gb_contract ~contract_id:"gb-xor-arity"
      ~ws_section:gb_ws_decl
      ~main_body:
        {|        MOVE FUNCTION BYTESTRING-XOR(TRUE, WS-A) TO WS-W.
|}
  in
  gb_expect_located_error
    "error: [TYPE007] FUNCTION BYTESTRING-XOR expects 3 arguments \
     (extend-to-left flag, left bytestring, right bytestring), but \
     found 2"
    29 13 code

let test_gb_i2bs_width_overflow_located _ =
  let code =
    gb_contract ~contract_id:"gb-i2bs-overflow"
      ~ws_section:gb_ws_decl
      ~main_body:
        {|        MOVE FUNCTION INTEGER-TO-BYTESTRING(TRUE, 1, 300) TO WS-W.
|}
  in
  gb_expect_located_error
    "FUNCTION INTEGER-TO-BYTESTRING: value 300 does not fit in width 1 \
     (1 byte(s)) — UPLC integerToByteString fails the script; raise the \
     width"
    29 8 code

(* ------------------------------------------------------------------ *)
(* (a2) INTEGER-TO-BYTESTRING / BYTESTRING-TO-INTEGER value level      *)

(* 32-byte big-endian encode of a concrete integer, decoded back: the
   emitted UPLC carries integerToByteString/byteStringToInteger and
   the concrete integer constant. *)
let test_gb_i2bs_bs2i_value_level _ =
  let code =
    gb_contract ~contract_id:"gb-i2bs-bs2i"
      ~ws_section:gb_ws_decl
      ~main_body:
        {|        MOVE FUNCTION INTEGER-TO-BYTESTRING(TRUE, 32, 1234567890123456789) TO WS-W.
        COMPUTE WS-N = FUNCTION BYTESTRING-TO-INTEGER(TRUE, WS-W).
        IF WS-N IS NOT EQUAL TO 1234567890123456789
           REJECT BECAUSE "round-trip decode mismatch"
        END-IF.
|}
  in
  let uplc = gb_compile ~label:"test_gb_i2bs_bs2i" code in
  assert_contains ~what:"encode builtin" uplc "integerToByteString";
  assert_contains ~what:"decode builtin" uplc "byteStringToInteger";
  assert_contains ~what:"concrete integer" uplc "1234567890123456789";
  assert_contains ~what:"concrete width" uplc "(con integer 32)";
  match Parse.parse_string ~filename:"test_gb_i2bs_bs2i.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal ~printer:string_of_int 1
        (count_user_primop Cps_ast.PIntegerToByteString cps.body);
      assert_equal ~printer:string_of_int 1
        (count_user_primop Cps_ast.PByteStringToInteger cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(* ------------------------------------------------------------------ *)
(* (c) CC-0100-shape demonstration                                     *)

(* The CC-0100 policy IS bytes_big_from_unsigned_int(256, x) +
   XOR/AND/OR over two 256-bit words. bytes_big_from_unsigned_int
   spells as INTEGER-TO-BYTESTRING(TRUE, 32, x); the two words are
   hex bytestring literals so the demonstration asserts CONCRETE
   bytes in the emitted UPLC end-to-end. *)
let test_gb_cc0100_shape_demonstration _ =
  let word_a = String.concat "" (List.init 32 (fun _ -> "aa")) in
  let word_b = String.concat "" (List.init 32 (fun _ -> "bb")) in
  let code =
    gb_contract ~contract_id:"gb-cc0100-shape"
      ~ws_section:
        {|77 WS-MASK PIC X(32).
77 WS-WORD-A PIC X(32).
77 WS-WORD-B PIC X(32).
77 WS-XOR-W PIC X(32).
77 WS-AND-W PIC X(32).
77 WS-OR-W PIC X(32).
77 WS-N PIC S9(18) USAGE COMP-5 VALUE 0.
|}
      ~main_body:
        (Printf.sprintf
 {|        MOVE x"%s" TO WS-WORD-A.
        MOVE x"%s" TO WS-WORD-B.
        MOVE FUNCTION INTEGER-TO-BYTESTRING(TRUE, 32, 1234567890123456789) TO WS-MASK.
        MOVE FUNCTION BYTESTRING-XOR(FALSE, WS-WORD-A, WS-WORD-B) TO WS-XOR-W.
        MOVE FUNCTION BYTESTRING-AND(FALSE, WS-XOR-W, WS-MASK) TO WS-AND-W.
        MOVE FUNCTION BYTESTRING-OR(FALSE, WS-AND-W, WS-WORD-A) TO WS-OR-W.
        COMPUTE WS-N = FUNCTION BYTESTRING-TO-INTEGER(TRUE, WS-OR-W).
        IF WS-N IS LESS THAN 0
           REJECT BECAUSE "decoded 256-bit word negative"
        END-IF.|}
            word_a word_b)
  in
  let uplc = gb_compile ~label:"test_gb_cc0100_shape" code in
  (* The 32-byte word literals, byte for byte. *)
  assert_contains ~what:"CC-0100 word A bytes" uplc ("#" ^ word_a);
  assert_contains ~what:"CC-0100 word B bytes" uplc ("#" ^ word_b);
  (* bytes_big_from_unsigned_int + the full XOR/AND/OR pipeline + the
     integer decode back. *)
  assert_contains ~what:"bytes_big_from_unsigned_int" uplc "integerToByteString";
  assert_contains ~what:"concrete mask width" uplc "(con integer 32)";
  assert_contains ~what:"XOR leg" uplc "xorByteString";
  assert_contains ~what:"AND leg" uplc "andByteString";
  assert_contains ~what:"OR leg" uplc "orByteString";
  assert_contains ~what:"integer decode leg" uplc "byteStringToInteger";
  match Parse.parse_string ~filename:"test_gb_cc0100_shape.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal ~printer:string_of_int 1
        (count_user_primop Cps_ast.PXorByteString cps.body);
      assert_equal ~printer:string_of_int 1
        (count_user_primop Cps_ast.PAndByteString cps.body);
      assert_equal ~printer:string_of_int 1
        (count_user_primop Cps_ast.POrByteString cps.body);
      assert_equal ~printer:string_of_int 1
        (count_user_primop Cps_ast.PIntegerToByteString cps.body);
      assert_equal ~printer:string_of_int 1
        (count_user_primop Cps_ast.PByteStringToInteger cps.body)
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(* ------------------------------------------------------------------ *)
(* Additive-only pin: legacy spellings keep the raw lowering           *)

(* AND/OR/XOR-BYTESTRING predate this lane; the blaster theorem corpus
   pins their exact raw lowering (flag straight to UPLC, zero-padding
   semantics). They must NOT gain the guard. *)
let test_gb_legacy_spellings_lowering_unchanged _ =
  let code =
    gb_contract ~contract_id:"gb-legacy-raw"
      ~ws_section:gb_ws_decl
      ~main_body:
        {|        MOVE FUNCTION XOR-BYTESTRING(FALSE, WS-A, WS-B) TO WS-W.
        IF WS-W IS NOT EQUAL TO WS-A
           REJECT BECAUSE "legacy xor result consumed here"
        END-IF.
|}
  in
  match Parse.parse_string ~filename:"test_gb_legacy_raw.cabol" code with
  | Ok prog ->
      let cps = Cir_fixture.lower prog in
      assert_equal ~printer:string_of_int 1
        (count_user_primop Cps_ast.PXorByteString cps.body);
      assert_bool "legacy spelling adds no length guard"
        (count_user_primop Cps_ast.PLengthOfByteString cps.body = 0);
      assert_bool "legacy spelling adds no length-mismatch TError"
        (not
           (contains_terror
              "operand length mismatch" cps.body));
      let uplc = gb_compile ~label:"test_gb_legacy_raw" code in
      assert_contains ~what:"legacy builtin" uplc "xorByteString"
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let () =
  run_test_tt_main
    ("gb-bitwise" >::: [
         "xor value-level full pipeline" >::
         test_gb_xor_value_level_full_pipeline;
         "and/or value-level full pipeline" >::
         test_gb_and_or_value_level_full_pipeline;
         "underscore aliases" >::
         test_gb_underscore_aliases;
         "length mismatch located diagnostic" >::
         test_gb_length_mismatch_located;
         "arity located diagnostic" >::
         test_gb_arity_located;
         "i2bs width overflow located diagnostic" >::
         test_gb_i2bs_width_overflow_located;
         "i2bs/bs2i value-level full pipeline" >::
         test_gb_i2bs_bs2i_value_level;
         "CC-0100 shape demonstration" >::
         test_gb_cc0100_shape_demonstration;
         "legacy spellings lowering unchanged (additive-only pin)" >::
         test_gb_legacy_spellings_lowering_unchanged;
       ])
