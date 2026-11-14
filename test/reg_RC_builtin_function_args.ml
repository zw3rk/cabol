(** DEBT-RC-CABOL-BUILTIN-ARGS: builtin FUNCTION calls must be checked
    at the semantic check, and every subcommand running the CPS
    transform must report the same located diagnostic.

    a. FUNCTION INTEGER-TO-BYTESTRING(WS-N, 8, TRUE) (wrong order) compiled;
       the order is (big-endian flag, width, value). Arity and argument
       kinds are checked table-driven (TYPE007).
    b. FUNCTION INTEGER-TO-STRING parsed and died late with
       "[BE-CODEGEN] Builtin INTEGER-TO-STRING not yet mapped". There is
       no UPLC builtin for it; unmapped FUNCTION names refuse at the
       semantic check listing the supported names (TYPE008).
    c. `cabol cps` on an unknown CALL name died with an uncaught
       Cabol_cps.Transform_error.Error, while `cabol compile` reported a
       diagnostic. Every transform-running subcommand reports the same
       located diagnostic and exits non-zero; `cabol parse` stays
       syntax-only.

    Pre-fix behavior (base 1d2a7b4ca):
    - compile of the wrong-order INTEGER-TO-BYTESTRING exits 0 (artifact);
    - compile of INTEGER-TO-STRING exits 1 with the BE-CODEGEN line;
    - cps of the unknown CALL exits 2 with
      "Fatal error: exception Cabol_cps.Transform_error.Error(_)".

    Round 2 (review REVISE, five findings): the kind check refuses only
    a DEFINITE mismatch — a literal of the wrong kind, a nested call
    whose scalar result kind is definite, an arity error, or anything
    but an integer literal at a KIntLit position. A DATA ITEM's
    run-time kind is not fixed by its PICTURE (base MOVEs TRUE and G1
    elements into numeric items), so data items are UNKNOWN and pass;
    BLS positions use native G1/G2/MlResult kinds; both AND/OR sides
    and every nested call are checked; every diagnostic points at the
    offending call via program.function_call_spans. The wrong-order
    INTEGER-TO-BYTESTRING(WS-N, 8, TRUE) is still refused — now at argument
    3 (Boolean literal where an integer is expected); arguments 1-2
    pass because WS-N is UNKNOWN and 8 is an integer. *)

open OUnit2

module Type_checker = Cabol_validation.Type_checker

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"reg-rc-builtin.cabol" source with
  | Ok prog -> prog
  | Error err ->
      assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)

let check source = Type_checker.check_program (parse source)

let with_code code warnings =
  List.filter (fun (w : Type_checker.warning) -> w.w_code = code) warnings

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let program ?(target = "CARDANO-UPLC-V3") body =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-rc-builtin.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. %s.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-N PIC 9(2) VALUE 42.
01 WS-X PIC X(8) VALUE "abcdefgh".
01 WS-D USAGE DATA.
01 WS-GRP.
   05 WS-FIELD PIC 9 VALUE 1.

PROCEDURE DIVISION.
    MAIN.
        %s
        GO-BACK.

END CONTRACT reg-rc-builtin.
|}
    target body

let wrong_order =
  program "MOVE FUNCTION INTEGER-TO-BYTESTRING(WS-N, 8, TRUE) TO WS-X."

let right_order =
  program "MOVE FUNCTION INTEGER-TO-BYTESTRING(TRUE, 8, WS-N) TO WS-X."

let bad_arity = program "MOVE FUNCTION INTEGER-TO-BYTESTRING(TRUE, 8) TO WS-X."

let unmapped = program "MOVE FUNCTION INTEGER-TO-STRING(WS-N) TO WS-X."

let midnight_persistent =
  program ~target:"MIDNIGHT-ZKIR-V1"
    "MOVE FUNCTION PERSISTENT-HASH(WS-X) TO WS-X."

(* ---- TYPE007: arity and argument kinds, table-driven ---- *)

let test_wrong_order_refused _ =
  (* Round 2: WS-N at argument 1 is UNKNOWN and passes; the refusal is
     argument 3 (Boolean literal where an integer is expected). *)
  let issues = with_code "TYPE007" (check wrong_order) in
  assert_equal ~msg:"exactly one TYPE007 diagnostic" 1 (List.length issues);
  let issue = List.hd issues in
  assert_equal ~msg:"exact diagnostic text"
    "FUNCTION INTEGER-TO-BYTESTRING: argument 3 must be an integer, but found \
     a Boolean literal"
    issue.Type_checker.w_message;
  assert_bool "diagnostic is located" (issue.Type_checker.w_loc.line_start >= 12)

let test_bad_arity_refused _ =
  let issues = with_code "TYPE007" (check bad_arity) in
  assert_bool "expected a TYPE007 diagnostic" (issues <> []);
  let text =
    String.concat "\n" (List.map (fun (w : Type_checker.warning) -> w.w_message) issues)
  in
  assert_bool ("expects 3 arguments: " ^ text) (contains text "3 argument")

let test_right_order_accepted _ =
  let issues = check right_order in
  assert_bool
    ("right-order call must not warn: "
    ^ String.concat ";" (List.map (fun (w : Type_checker.warning) -> w.w_message) issues))
    (with_code "TYPE007" issues = [] && with_code "TYPE008" issues = [])

(* ---- TYPE008: unmapped FUNCTION names ---- *)

let test_unmapped_refused _ =
  let issues = with_code "TYPE008" (check unmapped) in
  assert_bool "expected a TYPE008 diagnostic" (issues <> []);
  let text =
    String.concat "\n" (List.map (fun (w : Type_checker.warning) -> w.w_message) issues)
  in
  assert_bool ("names the function: " ^ text)
    (contains text "INTEGER-TO-STRING");
  assert_bool ("lists a supported name: " ^ text)
    (contains text "INTEGER-TO-BYTESTRING")

let test_midnight_intrinsic _ =
  let issues = check midnight_persistent in
  assert_bool
    "Midnight PERSISTENT-HASH must not warn (midnight owns its intrinsics)"
    (with_code "TYPE007" issues = [] && with_code "TYPE008" issues = [])

(* ---- transform seam: unknown CALL is a located diagnostic ---- *)

let bad_call =
  program "CALL \"frobnicate-the-ledger\" USING WS-N RETURNING WS-N."

let test_unknown_call_located _ =
  let prog = parse bad_call in
  match
    (try
       ignore (Cabol_cps.Transform.transform_program_with_locations prog);
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure "expected the unknown CALL to raise"
  | Some (Cabol_cps.Transform_error.Located (Some loc, message)) ->
      assert_bool ("message names the call: " ^ message)
        (contains message "frobnicate-the-ledger");
      assert_bool "diagnostic carries the source line" (loc.line_start >= 16)
  | Some err ->
      assert_failure
        ("expected a located diagnostic, got: "
        ^ Cabol_cps.Transform_error.to_string err)

(* ---- CLI: every transform subcommand reports it; parse is syntax-only ---- *)

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let cabol_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some path -> path
  | None -> assert_failure "CABOL_REVIEW_CLI is not set"

let run_cli args input =
  let path = Filename.temp_file "reg-rc-builtin" ".cabol" in
  let out_path = path ^ ".uplc" in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove path with Sys_error _ -> ());
      (try Sys.remove out_path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc input);
      let argv =
        Array.of_list
          (cabol_exe :: args
          @ (if List.mem "compile" args then [ "-o"; out_path ] else [])
          @ [ path ])
      in
      let out_r, w_out = Unix.pipe () in
      let err_r, w_err = Unix.pipe () in
      let pid = Unix.create_process cabol_exe argv Unix.stdin w_out w_err in
      Unix.close w_out;
      Unix.close w_err;
      let drain fd =
        let chan = Unix.in_channel_of_descr fd in
        let buf = Buffer.create 256 in
        (try
           while true do
             Buffer.add_char buf (input_char chan)
           done
         with End_of_file -> ());
        Buffer.contents buf
      in
      let out = drain out_r in
      let err = drain err_r in
      Unix.close out_r;
      Unix.close err_r;
      let status = status_code (snd (Unix.waitpid [] pid)) in
      (status, out, err))

let test_cli_cps_unknown_call _ =
  let status, _, err = run_cli [ "cps" ] bad_call in
  assert_bool "cps must exit non-zero" (status <> 0);
  assert_bool
    ("cps reports the diagnostic: " ^ err)
    (contains err "Unknown function: frobnicate-the-ledger")

let test_cli_compile_wrong_order _ =
  let status, _, err = run_cli [ "compile"; "-O"; "1" ] wrong_order in
  assert_bool ("compile must refuse the wrong order: " ^ err) (status <> 0);
  assert_bool ("compile names the function: " ^ err)
    (contains err "INTEGER-TO-BYTESTRING")

let test_cli_compile_unmapped _ =
  let status, _, err = run_cli [ "compile"; "-O"; "1" ] unmapped in
  assert_bool "compile must refuse the unmapped FUNCTION" (status <> 0);
  assert_bool ("compile lists supported names: " ^ err)
    (contains err "INTEGER-TO-BYTESTRING")

let test_cli_parse_stays_syntax_only _ =
  let status, _, _ = run_cli [ "parse" ] bad_call in
  assert_equal ~msg:"parse stays syntax-only (unknown CALL is not a parse error)"
    0 status

(* ---- Round 2: the review's exact probe programs ---- *)

(* Mirrors the r1b probe DATA DIVISION (numeric WS-N/WS-B, bytes WS-X,
   Data WS-D). Bodies carry their own terminators; single-line bodies
   sit at line 18 (8-space indent), so a top-level call starts at
   column 8 + prefix length. *)
let review_program body =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-rc-r2.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-N PIC 9(2) VALUE 42.
01 WS-B PIC 9 VALUE 0.
01 WS-X PIC X(8) VALUE "abcdefgh".
01 WS-D USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        %s

END CONTRACT reg-rc-r2.
|}
    body

(* Same, with the 88-level condition name of the bool-88 probe; bodies
   sit at line 19. *)
let review_program_88 body =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-rc-r2-88.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-N PIC 9(2) VALUE 42.
01 WS-B PIC 9 VALUE 0.
88 WS-YES VALUE 1.
01 WS-X PIC X(8) VALUE "abcdefgh".
01 WS-D USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        %s

END CONTRACT reg-rc-r2-88.
|}
    body

let assert_no_type_issues ~explain source =
  let issues = check source in
  let typed = with_code "TYPE007" issues @ with_code "TYPE008" issues in
  assert_equal ~msg:("no TYPE007/TYPE008 expected (" ^ explain ^ ")")
    []
    (List.map (fun (w : Type_checker.warning) -> w.w_message) typed)

let assert_first_type ~code ~line ~col ~message source =
  let issues = with_code code (check source) in
  assert_bool
    ("expected a " ^ code ^ " diagnostic")
    (issues <> []);
  let issue = List.hd issues in
  assert_equal ~msg:"exact diagnostic text" message
    issue.Type_checker.w_message;
  assert_equal ~msg:"diagnostic line" line
    issue.Type_checker.w_loc.line_start;
  assert_equal ~msg:"diagnostic column" col
    issue.Type_checker.w_loc.col_start

(* Finding 1: Boolean-carrying data items compile. WS-B is numeric but
   holds TRUE at run time (MOVE TRUE / MOVE EQ-INTEGER result); WS-YES
   is an 88 condition name. All UNKNOWN, all pass. *)
let r2_bool_variable =
  review_program
    "MOVE TRUE TO WS-B.\n        MOVE FUNCTION INTEGER-TO-BYTESTRING(WS-B, 1, WS-N) TO WS-X.\n        GOBACK RETURNING WS-X."

let r2_bool_result_variable =
  review_program
    "MOVE FUNCTION EQ-INTEGER(1, 1) TO WS-B.\n        MOVE FUNCTION INTEGER-TO-BYTESTRING(WS-B, 1, WS-N) TO WS-X.\n        GOBACK RETURNING WS-X."

let r2_bool_value =
  review_program "GOBACK RETURNING FUNCTION INTEGER-TO-BYTESTRING(TRUE, 1, WS-N)."

let r2_bool_88 =
  review_program_88
    "SET WS-YES TO TRUE.\n        GOBACK RETURNING FUNCTION INTEGER-TO-BYTESTRING(WS-YES, 1, 42)."

let test_r2_bool_variable _ =
  assert_no_type_issues ~explain:"bool-variable" r2_bool_variable

let test_r2_bool_result_variable _ =
  assert_no_type_issues ~explain:"bool-result-variable" r2_bool_result_variable

let test_r2_bool_value _ =
  assert_no_type_issues ~explain:"bool-value" r2_bool_value

let test_r2_bool_88 _ =
  assert_no_type_issues ~explain:"bool-88" r2_bool_88

(* Finding 2: native BLS kinds. A data item holding a G1 element
   passes; a bytestring literal is never a G1 element. *)
let r2_bls_native_variable =
  review_program
    "MOVE FUNCTION BLS12-381-G1-HASHTOGROUP(\"abc\", \"\") TO WS-N.\n        GOBACK RETURNING FUNCTION BLS12-381-G1-COMPRESS(WS-N)."

let r2_bls_bytes =
  review_program "GOBACK RETURNING FUNCTION BLS12-381-G1-NEG(\"abc\")."

let test_r2_bls_native_variable _ =
  assert_no_type_issues ~explain:"bls-native-variable" r2_bls_native_variable

let test_r2_bls_bytes _ =
  assert_first_type ~code:"TYPE007" ~line:18 ~col:25
    ~message:
      "FUNCTION BLS12-381-G1-NEG: argument 1 must be a G1 element, but \
       found a string literal"
    r2_bls_bytes

(* Finding 3: both AND/OR operands are checked, including arity. *)
let r2_and_kind =
  review_program
    "IF 1 = 1 AND FUNCTION SHA-256(42) = \"x\"\n    GOBACK RETURNING 1\nELSE\n    GOBACK RETURNING 0\nEND-IF."

let r2_or_unmapped =
  review_program
    "IF 1 = 0 OR FUNCTION INTEGER-TO-STRING(42) = \"x\"\n    GOBACK RETURNING 1\nELSE\n    GOBACK RETURNING 0\nEND-IF."

let r2_and_arity =
  review_program
    "IF 1 = 1 AND FUNCTION SHA-256(\"a\", \"b\") = \"x\"\n    GOBACK RETURNING 1\nELSE\n    GOBACK RETURNING 0\nEND-IF."

let test_r2_and_kind _ =
  assert_first_type ~code:"TYPE007" ~line:18 ~col:21
    ~message:
      "FUNCTION SHA-256: argument 1 must be a bytestring, but found an \
       integer literal"
    r2_and_kind

let test_r2_or_unmapped _ =
  let issues = with_code "TYPE008" (check r2_or_unmapped) in
  assert_bool "expected a TYPE008 diagnostic" (issues <> []);
  let issue = List.hd issues in
  assert_bool
    ("names the function: " ^ issue.Type_checker.w_message)
    (contains issue.Type_checker.w_message
       "FUNCTION INTEGER-TO-STRING is not mapped by this compiler");
  assert_equal ~msg:"diagnostic line" 18
    issue.Type_checker.w_loc.line_start;
  (* "IF 1 = 0 OR " is 12 columns; the body is indented 8. *)
  assert_equal ~msg:"diagnostic column" 20
    issue.Type_checker.w_loc.col_start

let test_r2_and_arity _ =
  assert_first_type ~code:"TYPE007" ~line:18 ~col:21
    ~message:"FUNCTION SHA-256 expects 1 argument, but found 2"
    r2_and_arity

(* Finding 4: nested calls are checked recursively and their definite
   scalar results feed the outer position; KIntLit takes only integer
   literals. *)
let r2_nested_kind =
  review_program "GOBACK RETURNING FUNCTION SHA-256(FUNCTION ADD-INTEGER(1, 2))."

let r2_int_literal_nested =
  review_program
    "GOBACK RETURNING FUNCTION VALUE-OF-OUTPUT-ASSET(FUNCTION ADD-INTEGER(0, 0), \"\", \"\")."

let r2_bool_nested_wrong =
  review_program
    "GOBACK RETURNING FUNCTION INTEGER-TO-BYTESTRING(FUNCTION ADD-INTEGER(1, 1), 1, 42)."

let test_r2_nested_kind _ =
  assert_first_type ~code:"TYPE007" ~line:18 ~col:25
    ~message:
      "FUNCTION SHA-256: argument 1 must be a bytestring, but found the \
       integer result of FUNCTION ADD-INTEGER"
    r2_nested_kind

let test_r2_int_literal_nested _ =
  assert_first_type ~code:"TYPE007" ~line:18 ~col:25
    ~message:
      "FUNCTION VALUE-OF-OUTPUT-ASSET: argument 1 must be an integer \
       literal, but found the integer result of FUNCTION ADD-INTEGER"
    r2_int_literal_nested

let test_r2_bool_nested_wrong _ =
  assert_first_type ~code:"TYPE007" ~line:18 ~col:25
    ~message:
      "FUNCTION INTEGER-TO-BYTESTRING: argument 1 must be a Boolean, but \
       found the integer result of FUNCTION ADD-INTEGER"
    r2_bool_nested_wrong

(* Finding 5: the diagnostic points at the offending (nested) call,
   also across lines: the inner call sits at line 19, column 4. *)
let r2_location_nested =
  review_program
    "GOBACK RETURNING FUNCTION SHA-256(\n    FUNCTION INTEGER-TO-BYTESTRING(42, 8, TRUE))."

let test_r2_location_nested _ =
  assert_first_type ~code:"TYPE007" ~line:19 ~col:4
    ~message:
      "FUNCTION INTEGER-TO-BYTESTRING: argument 1 must be a Boolean, but \
       found an integer literal"
    r2_location_nested

(* Controls that must keep compiling: a nested native-kind chain
   (G1 result feeds G1 positions) and an integer literal at a Data
   position (lowered with IData). *)
let r2_scalarmul_order =
  review_program
    "GOBACK RETURNING FUNCTION BLS12-381-G1-COMPRESS(FUNCTION BLS12-381-G1-SCALARMUL(2, FUNCTION BLS12-381-G1-HASHTOGROUP(\"abc\", \"\")))."

let r2_head_list_int =
  review_program "GOBACK RETURNING FUNCTION HEAD-LIST(42)."

let test_r2_scalarmul_order _ =
  assert_no_type_issues ~explain:"scalarmul-order" r2_scalarmul_order

let test_r2_head_list_int _ =
  assert_no_type_issues ~explain:"list-kind" r2_head_list_int

let test_cli_compile_bool_variable _ =
  let status, _, err = run_cli [ "compile"; "-O"; "1" ] r2_bool_variable in
  assert_equal ~msg:("bool-variable must compile: " ^ err) 0 status

let test_cli_compile_bls_bytes _ =
  let status, _, err = run_cli [ "compile"; "-O"; "1" ] r2_bls_bytes in
  assert_bool "bls-bytes must be refused" (status <> 0);
  assert_bool ("names the G1 kind: " ^ err) (contains err "G1 element")

(* ---- Round 3: review round-2 REVISE findings ---- *)

(* Finding 1: COMPUTE walks NOT ON SIZE ERROR. Bodies sit at line 18,
   so the MOVE in the handler is at line 20 (columns are 0-based
   pos_cnum-pos_bol, so the FUNCTION keyword is at column 13). *)
let r3_compute_not_size_kind =
  review_program
    "COMPUTE WS-N = 1\n        NOT ON SIZE ERROR\n        MOVE FUNCTION SHA-256(42) TO WS-X\n        END-COMPUTE.\n        GOBACK RETURNING WS-X."

let r3_compute_not_size_arity =
  review_program
    "COMPUTE WS-N = 1\n        NOT ON SIZE ERROR\n        MOVE FUNCTION SHA-256(\"a\", \"b\") TO WS-X\n        END-COMPUTE.\n        GOBACK RETURNING WS-X."

let test_r3_compute_not_size_kind _ =
  assert_first_type ~code:"TYPE007" ~line:20 ~col:13
    ~message:
      "FUNCTION SHA-256: argument 1 must be a bytestring, but found an \
       integer literal"
    r3_compute_not_size_kind

let test_r3_compute_not_size_arity _ =
  assert_first_type ~code:"TYPE007" ~line:20 ~col:13
    ~message:"FUNCTION SHA-256 expects 1 argument, but found 2"
    r3_compute_not_size_arity

(* Round 4: the TYPE007 arity message carries the lowering's parameter
   description where one exists (single place: the builtin table). *)
let r4_value_asset_arity =
  review_program
    "GOBACK RETURNING FUNCTION VALUE-OF-OUTPUT-ASSET(0, \"\")."

let test_r4_value_asset_arity _ =
  assert_first_type ~code:"TYPE007" ~line:18 ~col:25
    ~message:
      "FUNCTION VALUE-OF-OUTPUT-ASSET expects 3 arguments \
       (integer-literal, policy, name), but found 2"
    r4_value_asset_arity

(* Finding 2: identical calls report their own spans (physical
   identity, not structural equality). *)
let r3_duplicate_args =
  review_program
    "GOBACK RETURNING FUNCTION APPEND-BYTESTRING(\n    FUNCTION SHA-256(42),\n    FUNCTION SHA-256(42))."

let r3_duplicate_args_line =
  review_program
    "GOBACK RETURNING FUNCTION APPEND-BYTESTRING(FUNCTION SHA-256(42), FUNCTION SHA-256(42))."

let r3_duplicate_stmts =
  review_program
    "MOVE FUNCTION SHA-256(42) TO WS-X.\n        MOVE FUNCTION SHA-256(42) TO WS-X.\n        GOBACK RETURNING WS-X."

let assert_two_types ~code ~line1 ~col1 ~line2 ~col2 ~message source =
  let issues = with_code code (check source) in
  assert_equal ~msg:"exactly two diagnostics" 2 (List.length issues);
  let sorted =
    List.sort
      (fun (a : Type_checker.warning) (b : Type_checker.warning) ->
        compare
          (a.Type_checker.w_loc.line_start, a.Type_checker.w_loc.col_start)
          (b.Type_checker.w_loc.line_start, b.Type_checker.w_loc.col_start))
      issues
  in
  let first = List.nth sorted 0 in
  let second = List.nth sorted 1 in
  assert_equal ~msg:"first diagnostic text" message first.Type_checker.w_message;
  assert_equal ~msg:"second diagnostic text" message
    second.Type_checker.w_message;
  assert_equal ~msg:"first line" line1 first.Type_checker.w_loc.line_start;
  assert_equal ~msg:"first column" col1 first.Type_checker.w_loc.col_start;
  assert_equal ~msg:"second line" line2 second.Type_checker.w_loc.line_start;
  assert_equal ~msg:"second column" col2 second.Type_checker.w_loc.col_start

let sha_int_message =
  "FUNCTION SHA-256: argument 1 must be a bytestring, but found an \
   integer literal"

let test_r3_duplicate_args _ =
  assert_two_types ~code:"TYPE007" ~line1:19 ~col1:4 ~line2:20 ~col2:4
    ~message:sha_int_message r3_duplicate_args

let test_r3_duplicate_args_line _ =
  assert_two_types ~code:"TYPE007" ~line1:18 ~col1:52 ~line2:18 ~col2:74
    ~message:sha_int_message r3_duplicate_args_line

let test_r3_duplicate_stmts _ =
  assert_two_types ~code:"TYPE007" ~line1:18 ~col1:13 ~line2:19 ~col2:13
    ~message:sha_int_message r3_duplicate_stmts

(* A word-form MOD desugar next to an identical explicit call keeps the
   enclosing (MOD-expression) span instead of borrowing the explicit
   call's span. Line 19: COMPUTE WS-N = "x" MOD 2 — the MOD expression
   node starts where the desugared left-operand token starts; the
   string-literal sub-lexer resets its token start to the closing
   quote (pre-existing lexer quirk, unchanged by this lane), so the
   span is the 0-based column 25. *)
let r3_desugar_collision =
  review_program
    "MOVE FUNCTION MOD-INTEGER(\"x\", 2) TO WS-N.\n        COMPUTE WS-N = \"x\" MOD 2.\n        GOBACK RETURNING WS-N."

let test_r3_desugar_collision _ =
  let issues = with_code "TYPE007" (check r3_desugar_collision) in
  assert_equal ~msg:"exactly two diagnostics" 2 (List.length issues);
  let sorted =
    List.sort
      (fun (a : Type_checker.warning) (b : Type_checker.warning) ->
        compare
          (a.Type_checker.w_loc.line_start, a.Type_checker.w_loc.col_start)
          (b.Type_checker.w_loc.line_start, b.Type_checker.w_loc.col_start))
      issues
  in
  let first = List.nth sorted 0 in
  let second = List.nth sorted 1 in
  let mod_message =
    "FUNCTION MOD-INTEGER: argument 1 must be an integer, but found a \
     string literal"
  in
  assert_equal ~msg:"explicit call keeps its span (line)" 18
    first.Type_checker.w_loc.line_start;
  assert_equal ~msg:"explicit call keeps its span (column)" 13
    first.Type_checker.w_loc.col_start;
  assert_equal ~msg:"explicit call text" mod_message
    first.Type_checker.w_message;
  assert_equal ~msg:"desugar takes the enclosing span (line)" 19
    second.Type_checker.w_loc.line_start;
  assert_equal ~msg:"desugar takes the enclosing span (column)" 25
    second.Type_checker.w_loc.col_start;
  assert_equal ~msg:"desugar text" mod_message second.Type_checker.w_message

(* Finding 3: a definite bytestring result at a Data position lowers
   with BData (like a literal); a definite integer result keeps IData.
   Pins: checker silence, CLI compile, and exact pluc evaluation. *)
let r3_nested_bytes_at_data =
  review_program
    "GOBACK RETURNING FUNCTION SERIALISE-DATA(FUNCTION SHA-256(\"x\"))."

let r3_literal_bytes_at_data =
  review_program "GOBACK RETURNING FUNCTION SERIALISE-DATA(\"x\")."

let r3_nested_int_at_data =
  review_program
    "GOBACK RETURNING FUNCTION SERIALISE-DATA(FUNCTION ADD-INTEGER(1, 2))."

let run_eval input =
  let path = Filename.temp_file "reg-rc-builtin" ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc input);
      let argv =
        [| cabol_exe; "run"; path; "--"; "(con data (Constr 0 []))" |]
      in
      let out_r, w_out = Unix.pipe () in
      let err_r, w_err = Unix.pipe () in
      let pid = Unix.create_process cabol_exe argv Unix.stdin w_out w_err in
      Unix.close w_out;
      Unix.close w_err;
      let drain fd =
        let chan = Unix.in_channel_of_descr fd in
        let buf = Buffer.create 256 in
        (try
           while true do
             Buffer.add_char buf (input_char chan)
           done
         with End_of_file -> ());
        Buffer.contents buf
      in
      let out = drain out_r in
      let err = drain err_r in
      Unix.close out_r;
      Unix.close err_r;
      let status = status_code (snd (Unix.waitpid [] pid)) in
      (status, out, err))

let test_r3_nested_bytes_at_data _ =
  assert_no_type_issues ~explain:"nested-bytes-at-data" r3_nested_bytes_at_data;
  let status, _, err = run_cli [ "compile"; "-O"; "1" ] r3_nested_bytes_at_data in
  assert_equal ~msg:("nested bytes at Data must compile: " ^ err) 0 status;
  let status, out, err = run_eval r3_nested_bytes_at_data in
  assert_equal
    ~msg:("nested bytes at Data must evaluate (serialised B bytes): " ^ err)
    0 status;
  assert_equal ~msg:"exact serialised bytes"
    "(program 1.1.0 (con bytestring \
     #58202d711642b726b04401627ca9fbac32f5c8530fb1903cc4db02258717921a4881))"
    (String.trim out)

let test_r3_literal_bytes_control _ =
  assert_no_type_issues ~explain:"literal-bytes-at-data" r3_literal_bytes_at_data;
  let status, _, err = run_cli [ "compile"; "-O"; "1" ] r3_literal_bytes_at_data in
  assert_equal ~msg:("literal bytes at Data must compile: " ^ err) 0 status;
  let status, out, err = run_eval r3_literal_bytes_at_data in
  assert_equal ~msg:("literal bytes at Data must evaluate: " ^ err) 0 status;
  assert_equal ~msg:"exact serialised bytes"
    "(program 1.1.0 (con bytestring #4178))"
    (String.trim out)

let test_r3_nested_int_control _ =
  assert_no_type_issues ~explain:"nested-int-at-data" r3_nested_int_at_data;
  let status, _, err = run_cli [ "compile"; "-O"; "1" ] r3_nested_int_at_data in
  assert_equal ~msg:("nested integer at Data must compile: " ^ err) 0 status;
  let status, out, err = run_eval r3_nested_int_at_data in
  assert_equal ~msg:("nested integer at Data must evaluate: " ^ err) 0 status;
  assert_equal ~msg:"exact serialised bytes"
    "(program 1.1.0 (con bytestring #03))"
    (String.trim out)

let () =
  run_test_tt_main
    (TestList
       [ "wrong-order-refused" >:: test_wrong_order_refused;
         "bad-arity-refused" >:: test_bad_arity_refused;
         "right-order-accepted" >:: test_right_order_accepted;
         "unmapped-refused" >:: test_unmapped_refused;
         "midnight-intrinsic-skipped" >:: test_midnight_intrinsic;
         "unknown-call-located" >:: test_unknown_call_located;
         "cli-cps-unknown-call" >:: test_cli_cps_unknown_call;
         "cli-compile-wrong-order" >:: test_cli_compile_wrong_order;
         "cli-compile-unmapped" >:: test_cli_compile_unmapped;
         "cli-parse-syntax-only" >:: test_cli_parse_stays_syntax_only;
         "r2-bool-variable" >:: test_r2_bool_variable;
         "r2-bool-result-variable" >:: test_r2_bool_result_variable;
         "r2-bool-value" >:: test_r2_bool_value;
         "r2-bool-88" >:: test_r2_bool_88;
         "r2-bls-native-variable" >:: test_r2_bls_native_variable;
         "r2-bls-bytes" >:: test_r2_bls_bytes;
         "r2-and-kind" >:: test_r2_and_kind;
         "r2-or-unmapped" >:: test_r2_or_unmapped;
         "r2-and-arity" >:: test_r2_and_arity;
         "r2-nested-kind" >:: test_r2_nested_kind;
         "r2-int-literal-nested" >:: test_r2_int_literal_nested;
         "r2-bool-nested-wrong" >:: test_r2_bool_nested_wrong;
         "r2-location-nested" >:: test_r2_location_nested;
         "r2-scalarmul-order" >:: test_r2_scalarmul_order;
         "r2-head-list-int" >:: test_r2_head_list_int;
         "cli-compile-bool-variable" >:: test_cli_compile_bool_variable;
         "cli-compile-bls-bytes" >:: test_cli_compile_bls_bytes;
         "r3-compute-not-size-kind" >:: test_r3_compute_not_size_kind;
         "r3-compute-not-size-arity" >:: test_r3_compute_not_size_arity;
         "r4-value-asset-arity" >:: test_r4_value_asset_arity;
         "r3-duplicate-args" >:: test_r3_duplicate_args;
         "r3-duplicate-args-line" >:: test_r3_duplicate_args_line;
         "r3-duplicate-stmts" >:: test_r3_duplicate_stmts;
         "r3-desugar-collision" >:: test_r3_desugar_collision;
         "r3-nested-bytes-at-data" >:: test_r3_nested_bytes_at_data;
         "r3-literal-bytes-control" >:: test_r3_literal_bytes_control;
         "r3-nested-int-control" >:: test_r3_nested_int_control ])
