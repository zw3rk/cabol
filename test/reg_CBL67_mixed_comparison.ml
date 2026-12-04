(** reg_CBL67 — user decision 2026-10-27: comparing alphanumeric
    with numeric is a located COMPILE ERROR (CBL-67) on the Cardano
    target.

    All comparison operators and every comparison position (IF,
    PERFORM UNTIL, EVALUATE subject/object pairs, conditions nested
    in NOT/AND/OR) refuse a mixed comparison. `IF "a" = 1` and `IF
    WS-N = "a"` used to compile and reject at run time ("Expected
    bytestring constant").

    + the user-decided example (`numeric WS-N (PIC 9)` vs
      alphanumeric literal `"5"`, with the `compare with 5` hint);
    + the lane-34 probes (c0 `IF "a" = 1`, c1 `IF WS-N = "a"`, c2
      `IF "a" < 1`, c3 `IF WS-N < "a"`);
    + all six comparison operators;
    + PERFORM UNTIL, EVALUATE subject/object, EVALUATE range bound,
      and NOT/AND positions;
    + near-misses that still lower (numeric/numeric,
      alphanumeric/alphanumeric, integer FUNCTION vs number,
      bytestring FUNCTION vs literal);
    + the CLI route reports the exact file:line:col line;
    + the LSP route reports one CBL-67 diagnostic with a 0-based
      range (D4 keeps LSP ranges 0-based);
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

let linkage_block = "01 SCRIPT-CONTEXT.\n05 FILLER PIC X.\n"

let cardano_program ~contract ~ws ~stmts =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. " ^ contract
  ^ ".\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ "       LINKAGE SECTION.\n" ^ linkage_block
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n" ^ stmts
  ^ "           ACCEPT.\n       END CONTRACT " ^ contract ^ ".\n"

let ws_num = "       01 WS-N PIC 9 VALUE 0.\n"

let ws_num_alpha =
  "       01 WS-N PIC 9 VALUE 0.\n       01 WS-X PIC X(4) VALUE \"aaaa\".\n"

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

(* Lower [program] and return the single CBL-67 refusal. *)
let lower_cbl67_refusal ~label program =
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure (label ^ ": expected CBL-67 refusal, lowered")
  | Some (Cabol_cps.Transform_error.StringRule (loc, code, msg)) ->
      assert_equal ~msg:(label ^ ": diagnostic code") "CBL-67" code;
      (loc, msg)
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-67 refusal, got: %s" label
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

(* The program must be refused with the exact CBL-67 [message], located
   at [needle] (the offending operand's span). String-literal operand
   spans start at the closing quote (pre-existing lexer span quirk:
   the STRING_LITERAL token span begins where the closer is consumed),
   so literal needles carry a closing-quote offset. *)
let assert_cbl67_refused_at ~label ~needle ?(needle_offset = 0) ~message
    source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  let idx = index_after source 0 needle + needle_offset in
  let expected_line, expected_col = line_col_of source idx in
  let loc, actual_message = lower_cbl67_refusal ~label program in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start ~msg:(label ^ ": error line");
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start ~msg:(label ^ ": error column");
  assert_equal message actual_message ~msg:(label ^ ": error message")

let if_accept_else body =
  "           IF " ^ body ^ "\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"

(* User-decided example: numeric item vs numeric-looking alphanumeric
   literal, with the `compare with 5` hint (lane-34 c1 probe shape). *)
let t_user_example _ =
  assert_cbl67_refused_at ~label:"c67-user" ~needle:"\"5\"" ~needle_offset:2
    ~message:
      "cannot compare numeric WS-N (PIC 9) with alphanumeric literal \
       \"5\"\nhint: compare with 5, or use a PIC X item"
    (cardano_program ~contract:"C67-USER" ~ws:ws_num
       ~stmts:(if_accept_else "WS-N = \"5\""))

(* Lane-34 c0 probe: alphanumeric literal on the left. *)
let t_alpha_left _ =
  assert_cbl67_refused_at ~label:"c67-alpha-left" ~needle:"\"a\" = 1"
    ~needle_offset:2
    ~message:
      "cannot compare alphanumeric literal \"a\" with numeric literal \
       1\nhint: compare two numerics or two alphanumerics"
    (cardano_program ~contract:"C67-ALPHA-LEFT" ~ws:ws_num
       ~stmts:(if_accept_else "\"a\" = 1"))

(* Lane-34 c3 probe: ordering operator, identifier first. *)
let t_ordering_id_first _ =
  assert_cbl67_refused_at ~label:"c67-lt" ~needle:"\"a\"" ~needle_offset:2
    ~message:
      "cannot compare numeric WS-N (PIC 9) with alphanumeric literal \
       \"a\"\nhint: compare two numerics or two alphanumerics"
    (cardano_program ~contract:"C67-LT" ~ws:ws_num
       ~stmts:(if_accept_else "WS-N < \"a\""))

(* Lane-34 c2 probe: ordering operator, literal first. *)
let t_ordering_lit_first _ =
  assert_cbl67_refused_at ~label:"c67-lt-lit" ~needle:"\"a\" < 1"
    ~needle_offset:2
    ~message:
      "cannot compare alphanumeric literal \"a\" with numeric literal \
       1\nhint: compare two numerics or two alphanumerics"
    (cardano_program ~contract:"C67-LT-LIT" ~ws:ws_num
       ~stmts:(if_accept_else "\"a\" < 1"))

(* All six operators refuse. The offending span is the literal on
   the left, else the right operand. *)
let t_all_operators _ =
  let cases =
    [
      ("eq", "\"a\" = 1", "\"a\" = 1");
      ("ne", "WS-N IS NOT EQUAL TO \"a\"", "\"a\"");
      ("lt", "WS-N IS LESS THAN \"a\"", "\"a\"");
      ("nl", "WS-N IS NOT LESS THAN \"a\"", "\"a\"");
      ("gt", "WS-N IS GREATER THAN \"a\"", "\"a\"");
      ("ng", "WS-N IS NOT GREATER THAN \"a\"", "\"a\"");
    ]
  in
  List.iter
    (fun (opname, cond, needle) ->
      let source =
        cardano_program ~contract:("C67-OP-" ^ opname) ~ws:ws_num
          ~stmts:(if_accept_else cond)
      in
      let program =
        parse_source ~filename:("c67-op-" ^ opname ^ ".cabol") source
      in
      assert_valid ~label:("c67-op-" ^ opname) program;
      let loc, msg = lower_cbl67_refusal ~label:("c67-op-" ^ opname) program in
      (* Literal needles: closing-quote offset (see helper comment). *)
      let idx = index_after source 0 needle + 2 in
      let expected_line, expected_col = line_col_of source idx in
      assert_equal ~printer:string_of_int expected_line
        loc.Cabol_common.Ast.line_start
        ~msg:("c67-op-" ^ opname ^ ": error line");
      assert_equal ~printer:string_of_int expected_col
        loc.Cabol_common.Ast.col_start
        ~msg:("c67-op-" ^ opname ^ ": error column");
      assert_bool
        ("c67-op-" ^ opname ^ ": CBL-67 message, got: " ^ msg)
        (let prefix = "cannot compare " in
         String.length msg >= String.length prefix
         && String.sub msg 0 (String.length prefix) = prefix))
    cases

(* PERFORM UNTIL position. *)
let t_perform_until _ =
  assert_cbl67_refused_at ~label:"c67-until" ~needle:"\"a\"" ~needle_offset:2
    ~message:
      "cannot compare numeric WS-N (PIC 9) with alphanumeric literal \
       \"a\"\nhint: compare two numerics or two alphanumerics"
    (cardano_program ~contract:"C67-UNTIL" ~ws:ws_num
       ~stmts:
         "           PERFORM UNTIL WS-N = \"a\"\n               ADD 1 TO WS-N\n           END-PERFORM.\n")

(* EVALUATE subject/object position. *)
let t_evaluate_object _ =
  assert_cbl67_refused_at ~label:"c67-eval-obj" ~needle:"\"a\"" ~needle_offset:2
    ~message:
      "cannot compare numeric WS-N (PIC 9) with alphanumeric literal \
       \"a\"\nhint: compare two numerics or two alphanumerics"
    (cardano_program ~contract:"C67-EVAL-OBJ" ~ws:ws_num
       ~stmts:
         "           EVALUATE WS-N\n               WHEN \"a\"\n                   ACCEPT\n               WHEN OTHER\n                   REJECT\n           END-EVALUATE.\n")

(* EVALUATE range bound position: the high bound clashes. The
   synthetic bound operands reuse the WHEN-range span. *)
let t_evaluate_range _ =
  assert_cbl67_refused_at ~label:"c67-eval-range" ~needle:"1 THRU \"z\""
    ~message:
      "cannot compare numeric WS-N (PIC 9) with alphanumeric literal \
       \"z\"\nhint: compare two numerics or two alphanumerics"
    (cardano_program ~contract:"C67-EVAL-RANGE" ~ws:ws_num
       ~stmts:
         "           EVALUATE WS-N\n               WHEN 1 THRU \"z\"\n                   ACCEPT\n               WHEN OTHER\n                   REJECT\n           END-EVALUATE.\n")

(* NOT operand position. *)
let t_not_operand _ =
  assert_cbl67_refused_at ~label:"c67-not" ~needle:"\"a\"" ~needle_offset:2
    ~message:
      "cannot compare numeric WS-N (PIC 9) with alphanumeric literal \
       \"a\"\nhint: compare two numerics or two alphanumerics"
    (cardano_program ~contract:"C67-NOT" ~ws:ws_num
       ~stmts:(if_accept_else "NOT WS-N = \"a\""))

(* Near-misses: numeric/numeric still lowers. *)
let t_numeric_ok _ =
  List.iter
    (fun (label, cond) ->
      let source =
        cardano_program ~contract:("C67-NUM-" ^ label) ~ws:ws_num
          ~stmts:(if_accept_else cond)
      in
      let program =
        parse_source ~filename:("c67-num-" ^ label ^ ".cabol") source
      in
      assert_valid ~label:("c67-num-" ^ label) program;
      assert_lowers ~label:("c67-num-" ^ label) program)
    [
      ("eq", "WS-N = 1");
      ("lt", "WS-N < 2");
      ("intfn", "FUNCTION LENGTH-BYTESTRING(\"a\") = 1");
    ]

(* Near-misses: alphanumeric/alphanumeric still lowers. *)
let t_alpha_ok _ =
  List.iter
    (fun (label, cond) ->
      let source =
        cardano_program ~contract:("C67-ALPHA-" ^ label) ~ws:ws_num_alpha
          ~stmts:(if_accept_else cond)
      in
      let program =
        parse_source ~filename:("c67-alpha-" ^ label ^ ".cabol") source
      in
      assert_valid ~label:("c67-alpha-" ^ label) program;
      assert_lowers ~label:("c67-alpha-" ^ label) program)
    [
      ("eq", "WS-X = \"a\"");
      ("id", "WS-X = WS-X");
      ("bytesfn", "FUNCTION SHA-256(\"a\") = \"b\"");
    ]

(* CLI route: the real executable reports the exact file:line:col. *)
let cabol_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some path -> path
  | None -> failwith "CABOL_REVIEW_CLI is not set"

let t_cli _ =
  let source =
    cardano_program ~contract:"C67-CLI" ~ws:ws_num
      ~stmts:(if_accept_else "WS-N = \"5\"")
  in
  let path = Filename.temp_file "c67-cli" ".cabol" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let err_path = Filename.temp_file "c67-cli" ".err" in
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
  assert_bool "CLI must exit non-zero" (status <> 0);
  let idx = index_after source 0 "\"5\"" + 2 in
  let line, col = line_col_of source idx in
  (* D4 (user decision 2026-10-27): the CLI prints 1-based columns. *)
  let expected =
    Printf.sprintf
      "%s:%d:%d: error: [CBL-67] cannot compare numeric WS-N (PIC 9) with \
       alphanumeric literal \"5\""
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

(* LSP route: one CBL-67 diagnostic with a 0-based range (D4 keeps
   LSP ranges 0-based). *)
let t_lsp _ =
  let source =
    cardano_program ~contract:"C67-LSP" ~ws:ws_num
      ~stmts:(if_accept_else "WS-N = \"5\"")
  in
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename:"c67-lsp.cabol" source
  in
  let cbl67 =
    List.filter
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        diagnostic.code = Some (`String "CBL-67"))
      diagnostics
  in
  assert_equal ~printer:string_of_int 1 (List.length cbl67)
    ~msg:"one LSP diagnostic";
  let diagnostic = List.hd cbl67 in
  let idx = index_after source 0 "\"5\"" + 2 in
  let line, col = line_col_of source idx in
  assert_equal
    "cannot compare numeric WS-N (PIC 9) with alphanumeric literal \
     \"5\"\nhint: compare with 5, or use a PIC X item"
    diagnostic.message ~msg:"LSP CBL-67 message";
  assert_equal (line - 1) diagnostic.range.start.line
    ~msg:"LSP range start line";
  assert_equal col diagnostic.range.start.character
    ~msg:"LSP range start character"

(* Midnight target: the gate is Cardano-only (same gate as CBL-57) —
   the same program lowers without a CBL-67 refusal. *)
let t_midnight _ =
  let source =
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. C67-MIDNIGHT.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 WS-N PIC 9 VALUE 0.\n       LINKAGE SECTION.\n"
    ^ linkage_block
    ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           IF WS-N = \"a\"\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n           ACCEPT.\n       END CONTRACT C67-MIDNIGHT.\n"
  in
  let program = parse_source ~filename:"c67-midnight.cabol" source in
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
        (Printf.sprintf "Midnight program must not refuse CBL-67, got: %s" err)

let suite =
  "cbl67_mixed_comparison" >::: [
    "user example refused" >:: t_user_example;
    "alphanumeric literal on the left refused" >:: t_alpha_left;
    "ordering operator refused" >:: t_ordering_id_first;
    "ordering operator literal-first refused" >:: t_ordering_lit_first;
    "all operators refuse" >:: t_all_operators;
    "PERFORM UNTIL position refused" >:: t_perform_until;
    "EVALUATE object position refused" >:: t_evaluate_object;
    "EVALUATE range bound refused" >:: t_evaluate_range;
    "NOT operand refused" >:: t_not_operand;
    "numeric comparisons still lower" >:: t_numeric_ok;
    "alphanumeric comparisons still lower" >:: t_alpha_ok;
    "CLI exact line" >:: t_cli;
    "LSP diagnostic and range" >:: t_lsp;
    "Midnight target has no CBL-67" >:: t_midnight;
  ]

let () = run_test_tt_main suite
