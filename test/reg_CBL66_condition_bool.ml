(** reg_CBL66 — user decision 2026-10-27: a non-Bool IF condition is
    a located COMPILE ERROR (CBL-66) on the Cardano target.

    Every condition position where a non-Bool term can reach a
    condition — IF, PERFORM UNTIL, EVALUATE WHEN (including EVALUATE
    TRUE), NOT/AND/OR operands, `= TRUE` / `= FALSE` with a non-Bool
    operand — refuses a term that is not a condition (a comparison, a
    condition name, a Bool FUNCTION). `IF FUNCTION
    LENGTH-BYTESTRING("a")` used to compile and reject every
    transaction at run time ("Type mismatch: Expected bool constant").

    + bare non-Bool FUNCTION as an IF condition is refused at the
      operand span with the CBL-66 code and the `> 0` hint;
    + `= TRUE` / `= FALSE` with a non-Bool operand is refused;
    + PERFORM UNTIL, EVALUATE TRUE WHEN, EVALUATE WHEN fn = TRUE,
      NOT and AND operands are refused with their position named
      (a bare WHEN TRUE parses as the bare-TRUE condition and stays
      accepted);
    + comparisons, condition names, TRUE/FALSE, and Bool FUNCTIONs
      (EQUALS-BYTES, NULL-LIST) still lower;
    + the lane-34 probes (nonbool, nonbool-halt, c4-halt shapes) are
      refused; the c5-halt shape (Bool FUNCTION) still lowers;
    + the CLI route reports the exact file:line:col line;
    + the LSP route reports one CBL-66 diagnostic with a 0-based
      range (D4 does not move LSP ranges);
    + the Midnight target lowers the same program without refusal. *)

open OUnit2

(* 1-based line, 0-based column of [needle] at/after [start]. *)
let index_after source start needle =
  let n = String.length needle in
  let rec find i =
    if i + n > String.length source then invalid_arg ("not found: " ^ needle)
    else if String.sub source i n = needle then i
    else find (i + 1)
  in
  find start

let line_col_of source idx =
  let before = String.sub source 0 idx in
  let line = 1 + (List.length (String.split_on_char '\n' before) - 1) in
  let bol =
    match String.rindex_opt before '\n' with Some i -> i + 1 | None -> 0
  in
  (line, idx - bol)

let linkage_block =
  "01 SCRIPT-CONTEXT.\n05 FILLER PIC X.\n"

let cardano_program ~contract ~ws ~stmts =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. " ^ contract
  ^ ".\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ "       LINKAGE SECTION.\n" ^ linkage_block
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n" ^ stmts
  ^ "           ACCEPT.\n       END CONTRACT " ^ contract ^ ".\n"

let ws_num = "       01 WS-N PIC 9 VALUE 0.\n"

let parse_source ~filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Ok program -> program
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: test program must parse: %s" filename
           (Cabol_parser.Parse.format_error err))

let assert_valid ~label program =
  match Cabol_validation.Validator.validate_program program with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s: expected clean validation, got: %s" label
           (String.concat "; "
              (List.map Cabol_validation.Validator.format_validation_error
                 errors)))

(* Lower [program] and return the single CBL-66 refusal. *)
let lower_cbl66_refusal ~label program =
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None ->
      assert_failure
        (label ^ ": expected CBL-66 refusal, the program lowered")
  | Some (Cabol_cps.Transform_error.StringRule (loc, code, msg)) ->
      assert_equal ~msg:(label ^ ": diagnostic code") "CBL-66" code;
      (loc, msg)
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-66 refusal, got: %s" label
           (Cabol_cps.Transform_error.to_string err))

(* Lower [program] and expect success (no refusal of any kind). *)
let assert_lowers ~label program =
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err ->
       Some (Cabol_cps.Transform_error.to_string err))
  with
  | None -> ()
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected no refusal, got: %s" label err)

(* The program must be refused with the exact CBL-66 [message], located
   at [needle] (the offending operand's span). *)
let assert_cbl66_refused_at ~label ~position ~needle ?(needle_offset = 0)
    ~got ~hint source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  let idx = index_after source 0 needle + needle_offset in
  let expected_line, expected_col = line_col_of source idx in
  let loc, actual_message = lower_cbl66_refusal ~label program in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start ~msg:(label ^ ": error line");
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start ~msg:(label ^ ": error column");
  assert_equal
    (Printf.sprintf
       "%s condition must be a condition (comparison, condition name, Bool \
        function); got %s\nhint: %s"
       position got hint)
    actual_message ~msg:(label ^ ": error message")

(* User-decided example: bare non-Bool FUNCTION as the IF condition
   (lane-34 nonbool / nonbool-halt / c4-halt probe shape). *)
let t_if_bare_function _ =
  assert_cbl66_refused_at ~label:"c66-if-bare" ~position:"IF"
    ~needle:"FUNCTION LENGTH-BYTESTRING" ~got:"an integer expression"
    ~hint:"write IF FUNCTION LENGTH-BYTESTRING(\"a\") > 0"
    (cardano_program ~contract:"C66-IF-BARE" ~ws:ws_num
       ~stmts:
         "           IF FUNCTION LENGTH-BYTESTRING(\"a\")\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n")

(* `= TRUE` with a non-Bool operand. *)
let t_if_eq_true _ =
  assert_cbl66_refused_at ~label:"c66-if-eq-true" ~position:"IF"
    ~needle:"WS-N = TRUE" ~got:"an integer expression"
    ~hint:"write IF WS-N > 0"
    (cardano_program ~contract:"C66-IF-EQ-TRUE" ~ws:ws_num
       ~stmts:
         "           IF WS-N = TRUE\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n")

(* `= FALSE` with an alphanumeric operand. *)
let t_if_eq_false _ =
  assert_cbl66_refused_at ~label:"c66-if-eq-false" ~position:"IF"
    ~needle:"IF WS-X" ~needle_offset:3 ~got:"an alphanumeric expression"
    ~hint:"write IF WS-X > 0"
    (cardano_program ~contract:"C66-IF-EQ-FALSE"
       ~ws:"       01 WS-X PIC X(4) VALUE \"aaaa\".\n"
       ~stmts:
         "           IF WS-X = FALSE\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n")

(* PERFORM UNTIL names its position. *)
let t_perform_until _ =
  assert_cbl66_refused_at ~label:"c66-until" ~position:"PERFORM UNTIL"
    ~needle:"FUNCTION LENGTH-BYTESTRING" ~got:"an integer expression"
    ~hint:"write PERFORM UNTIL FUNCTION LENGTH-BYTESTRING(\"a\") > 0"
    (cardano_program ~contract:"C66-UNTIL" ~ws:ws_num
       ~stmts:
         "           PERFORM UNTIL FUNCTION LENGTH-BYTESTRING(\"a\")\n               ADD 1 TO WS-N\n           END-PERFORM.\n")

(* EVALUATE TRUE WHEN names its position. *)
let t_evaluate_true _ =
  assert_cbl66_refused_at ~label:"c66-eval-true" ~position:"EVALUATE WHEN"
    ~needle:"FUNCTION LENGTH-BYTESTRING" ~got:"an integer expression"
    ~hint:"write EVALUATE WHEN FUNCTION LENGTH-BYTESTRING(\"a\") > 0"
    (cardano_program ~contract:"C66-EVAL-TRUE" ~ws:ws_num
       ~stmts:
         "           EVALUATE TRUE\n               WHEN FUNCTION LENGTH-BYTESTRING(\"a\")\n                   ACCEPT\n               WHEN OTHER\n                   REJECT\n           END-EVALUATE.\n")

(* EVALUATE WHEN with `= TRUE` on a non-Bool FUNCTION: the WHEN
   object parses as a condition (`fn = TRUE`), so the short-circuit
   sees the FUNCTION operand. (A bare `WHEN TRUE` after a subject
   parses as the bare-TRUE condition — a Bool, correctly accepted.) *)
let t_evaluate_when_eq_true _ =
  assert_cbl66_refused_at ~label:"c66-eval-when-eq" ~position:"EVALUATE WHEN"
    ~needle:"FUNCTION LENGTH-BYTESTRING" ~got:"an integer expression"
    ~hint:"write EVALUATE WHEN FUNCTION LENGTH-BYTESTRING(\"a\") > 0"
    (cardano_program ~contract:"C66-EVAL-WHEN-EQ" ~ws:ws_num
       ~stmts:
         "           EVALUATE WS-N\n               WHEN FUNCTION LENGTH-BYTESTRING(\"a\") = TRUE\n                   ACCEPT\n               WHEN OTHER\n                   REJECT\n           END-EVALUATE.\n")

(* NOT operand: the statement position is still named. *)
let t_not_operand _ =
  assert_cbl66_refused_at ~label:"c66-not" ~position:"IF"
    ~needle:"FUNCTION LENGTH-BYTESTRING" ~got:"an integer expression"
    ~hint:"write IF FUNCTION LENGTH-BYTESTRING(\"a\") > 0"
    (cardano_program ~contract:"C66-NOT" ~ws:ws_num
       ~stmts:
         "           IF NOT FUNCTION LENGTH-BYTESTRING(\"a\")\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n")

(* AND operand. *)
let t_and_operand _ =
  assert_cbl66_refused_at ~label:"c66-and" ~position:"IF"
    ~needle:"FUNCTION LENGTH-BYTESTRING" ~got:"an integer expression"
    ~hint:"write IF FUNCTION LENGTH-BYTESTRING(\"a\") > 0"
    (cardano_program ~contract:"C66-AND" ~ws:ws_num
       ~stmts:
         "           IF WS-N = 1 AND FUNCTION LENGTH-BYTESTRING(\"a\")\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n")

(* R3 (reviewer F3, controller decision 2026-10-27): a FUNCTION whose
   result kind is definitely not Bool used as a bare condition is
   CBL-66. Data: `IF FUNCTION I-DATA(1)` used to compile and reject
   every transaction at run time ("Expected bool constant"). *)
let t_data_function _ =
  assert_cbl66_refused_at ~label:"c66-data-fn" ~position:"IF"
    ~needle:"FUNCTION I-DATA" ~got:"a Data expression"
    ~hint:
      "use a comparison, a condition name, or a Bool FUNCTION as the IF \
       condition"
    (cardano_program ~contract:"C66-DATAFN" ~ws:ws_num
       ~stmts:
        "           IF FUNCTION I-DATA(1)\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n")

(* R3: a bytestring FUNCTION as a bare condition. *)
let t_bytes_function _ =
  assert_cbl66_refused_at ~label:"c66-bytes-fn" ~position:"IF"
    ~needle:"FUNCTION SHA-256" ~got:"an alphanumeric expression"
    ~hint:"write IF FUNCTION SHA-256(\"a\") > 0"
    (cardano_program ~contract:"C66-BYTESFN" ~ws:ws_num
       ~stmts:
        "           IF FUNCTION SHA-256(\"a\")\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n")

(* R3: BLS group FUNCTIONs as bare conditions — G1, G2, Miller-loop
   result. The data items are UNKNOWN to the builtin-argument check
   (identifiers pass every kind), so each reaches the CBL-66 gate. *)
let t_g1_function _ =
  assert_cbl66_refused_at ~label:"c66-g1-fn" ~position:"IF"
    ~needle:"FUNCTION BLS12-381-G1-ADD" ~got:"a G1 expression"
    ~hint:
      "use a comparison, a condition name, or a Bool FUNCTION as the IF \
       condition"
    (cardano_program ~contract:"C66-G1FN" ~ws:ws_num
       ~stmts:
        "           IF FUNCTION BLS12-381-G1-ADD(WS-N, WS-N)\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n")

let t_g2_function _ =
  assert_cbl66_refused_at ~label:"c66-g2-fn" ~position:"IF"
    ~needle:"FUNCTION BLS12-381-G2-ADD" ~got:"a G2 expression"
    ~hint:
      "use a comparison, a condition name, or a Bool FUNCTION as the IF \
       condition"
    (cardano_program ~contract:"C66-G2FN" ~ws:ws_num
       ~stmts:
        "           IF FUNCTION BLS12-381-G2-ADD(WS-N, WS-N)\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n")

let t_mlresult_function _ =
  assert_cbl66_refused_at ~label:"c66-ml-fn" ~position:"IF"
    ~needle:"FUNCTION BLS12-381-MILLERLOOP" ~got:"a Miller-loop-result expression"
    ~hint:
      "use a comparison, a condition name, or a Bool FUNCTION as the IF \
       condition"
    (cardano_program ~contract:"C66-MLFN" ~ws:ws_num
       ~stmts:
        "           IF FUNCTION BLS12-381-MILLERLOOP(WS-N, WS-N)\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n")

(* Near-misses: a comparison is already a condition. *)
let t_comparison_ok _ =
  let source =
    cardano_program ~contract:"C66-COMPARISON" ~ws:ws_num
      ~stmts:
        "           IF WS-N = 1\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"
  in
  let program = parse_source ~filename:"c66-comparison.cabol" source in
  assert_valid ~label:"c66-comparison" program;
  assert_lowers ~label:"c66-comparison" program

(* Near-misses: TRUE and FALSE literals. *)
let t_true_false_ok _ =
  let source =
    cardano_program ~contract:"C66-TRUE-FALSE" ~ws:ws_num
      ~stmts:
        "           IF TRUE\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n           IF FALSE\n               REJECT\n           ELSE\n               ACCEPT\n           END-IF.\n"
  in
  let program = parse_source ~filename:"c66-true-false.cabol" source in
  assert_valid ~label:"c66-true-false" program;
  assert_lowers ~label:"c66-true-false" program

(* Near-miss: an 88-level condition name is a condition. *)
let t_condition_name_ok _ =
  let source =
    cardano_program ~contract:"C66-CONDNAME"
      ~ws:
        "       01 WS-FLAG PIC X(4) VALUE \"NNNN\".\n          88 FLAG-SET VALUE \"YYYY\".\n"
      ~stmts:
        "           IF FLAG-SET\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"
  in
  let program = parse_source ~filename:"c66-condname.cabol" source in
  assert_valid ~label:"c66-condname" program;
  assert_lowers ~label:"c66-condname" program

(* Near-miss: a Bool FUNCTION (lane-34 c5-halt probe shape). *)
let t_bool_function_ok _ =
  let source =
    cardano_program ~contract:"C66-BOOLFN" ~ws:ws_num
      ~stmts:
        "           IF FUNCTION EQUALS-BYTES(\"a\", \"a\")\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n           IF FUNCTION NULL-LIST(1)\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"
  in
  let program = parse_source ~filename:"c66-boolfn.cabol" source in
  assert_valid ~label:"c66-boolfn" program;
  assert_lowers ~label:"c66-boolfn" program

(* CLI route: the real executable reports the exact file:line:col. *)
let cabol_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some path -> path
  | None -> failwith "CABOL_REVIEW_CLI is not set"

let run_cli_compile ~label source =
  let path = Filename.temp_file label ".cabol" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let err_path = Filename.temp_file label ".err" in
  let pid =
    Unix.create_process cabol_exe
      (Array.of_list [ cabol_exe; "compile"; path; "-o"; path ^ ".uplc"; "-O"; "1" ])
      Unix.stdin Unix.stdout
      (Unix.openfile err_path [ Unix.O_WRONLY ] 0o600)
  in
  let status =
    match snd (Unix.waitpid [] pid) with
    | Unix.WEXITED code -> code
    | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
  in
  let ic = open_in err_path in
  let err =
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () ->
        let n = in_channel_length ic in
        let buf = Bytes.create n in
        really_input ic buf 0 n;
        Bytes.to_string buf)
  in
  (status, path, err)

let t_cli _ =
  let source =
    cardano_program ~contract:"C66-CLI" ~ws:ws_num
      ~stmts:
        "           IF FUNCTION LENGTH-BYTESTRING(\"a\")\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"
  in
  let status, path, err = run_cli_compile ~label:"c66-cli" source in
  assert_bool "CLI must exit non-zero" (status <> 0);
  let idx = index_after source 0 "FUNCTION LENGTH-BYTESTRING" in
  let line, col = line_col_of source idx in
  (* D4 (user decision 2026-10-27): the CLI prints 1-based columns. *)
  let expected =
    Printf.sprintf
      "%s:%d:%d: error: [CBL-66] IF condition must be a condition \
       (comparison, condition name, Bool function); got an integer expression"
      path line (col + 1)
  in
  let found =
    try
      ignore (Str.search_forward (Str.regexp_string expected) err 0);
      true
    with Not_found -> false
  in
  assert_bool
    (Printf.sprintf "expected exact CLI line %S in stderr:\n%s" expected err)
    found

(* LSP route: one CBL-66 diagnostic with a 0-based range (D4 keeps
   LSP ranges 0-based). *)
let t_lsp _ =
  let source =
    cardano_program ~contract:"C66-LSP" ~ws:ws_num
      ~stmts:
        "           IF FUNCTION LENGTH-BYTESTRING(\"a\")\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"
  in
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename:"c66-lsp.cabol" source
  in
  let cbl66 =
    List.filter
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        diagnostic.code = Some (`String "CBL-66"))
      diagnostics
  in
  assert_equal ~printer:string_of_int 1 (List.length cbl66)
    ~msg:"one LSP diagnostic";
  let diagnostic = List.hd cbl66 in
  let idx = index_after source 0 "FUNCTION LENGTH-BYTESTRING" in
  let line, col = line_col_of source idx in
  assert_equal
    "IF condition must be a condition (comparison, condition name, Bool \
     function); got an integer expression\nhint: write IF FUNCTION \
     LENGTH-BYTESTRING(\"a\") > 0"
    diagnostic.message ~msg:"LSP CBL-66 message";
  assert_equal (line - 1) diagnostic.range.start.line
    ~msg:"LSP range start line";
  assert_equal col diagnostic.range.start.character
    ~msg:"LSP range start character"

(* Midnight target: the gate is Cardano-only (same gate as CBL-57) —
   the same program lowers without a CBL-66 refusal. Validation is
   skipped: the Midnight surface has its own validation rules. *)
let t_midnight _ =
  let source =
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. C66-MIDNIGHT.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 WS-N PIC 9 VALUE 0.\n       LINKAGE SECTION.\n"
    ^ linkage_block
    ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           IF FUNCTION LENGTH-BYTESTRING(\"a\")\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n           ACCEPT.\n       END CONTRACT C66-MIDNIGHT.\n"
  in
  let program = parse_source ~filename:"c66-midnight.cabol" source in
  assert_bool "fixture must be a Midnight-target program"
    (program.Cabol_common.Ast.environment.node.compiler_target
    = Cabol_common.Ast.MidnightZkirV1);
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err ->
       Some (Cabol_cps.Transform_error.to_string err))
  with
  | None -> ()
  | Some err ->
      assert_failure
        (Printf.sprintf "Midnight program must not refuse CBL-66, got: %s" err)

let suite =
  "cbl66_condition_bool" >::: [
    "bare non-Bool FUNCTION refused" >:: t_if_bare_function;
    "= TRUE with non-Bool operand refused" >:: t_if_eq_true;
    "= FALSE with alphanumeric operand refused" >:: t_if_eq_false;
    "PERFORM UNTIL names its position" >:: t_perform_until;
    "EVALUATE TRUE WHEN names its position" >:: t_evaluate_true;
    "EVALUATE WHEN fn = TRUE refused" >:: t_evaluate_when_eq_true;
    "NOT operand refused" >:: t_not_operand;
    "AND operand refused" >:: t_and_operand;
    "Data FUNCTION refused" >:: t_data_function;
    "bytestring FUNCTION refused" >:: t_bytes_function;
    "G1 FUNCTION refused" >:: t_g1_function;
    "G2 FUNCTION refused" >:: t_g2_function;
    "Miller-loop FUNCTION refused" >:: t_mlresult_function;
    "comparison still lowers" >:: t_comparison_ok;
    "TRUE and FALSE still lower" >:: t_true_false_ok;
    "condition name still lowers" >:: t_condition_name_ok;
    "Bool FUNCTIONs still lower" >:: t_bool_function_ok;
    "CLI exact line" >:: t_cli;
    "LSP diagnostic and range" >:: t_lsp;
    "Midnight target has no CBL-66" >:: t_midnight;
  ]

let () = run_test_tt_main suite
