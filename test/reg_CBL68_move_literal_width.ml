(** reg_CBL68 — user decision 2026-10-27: a MOVE literal whose length
    differs from the PIC X width is a located COMPILE ERROR (CBL-68)
    on the Cardano target.

    Mirrors the VALUE-width rule's exemptions (an empty literal and
    SPACES pass; hex literals count decoded bytes), checked on
    alphanumeric destinations. A numeric destination with an
    alphanumeric literal is already refused by the semantic check
    (TYPE003). MOVE of a variable is unchanged.

    + a short literal is refused at the literal's span with the
      user-decided message and remedy (first remedy = the PIC width,
      second = the literal length);
    + a long literal is refused;
    + a literal of exact width lowers;
    + MOVE of a variable (even of a different width) lowers;
    + SPACES, "" and a group destination lower;
    + hex literals count decoded bytes;
    + a PIC 9 destination uses the PIC 9 remedy;
    + the CLI route reports the exact file:line:col line;
    + the LSP route reports one CBL-68 diagnostic with a 0-based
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

let ws_name5 = "       01 WS-NAME PIC X(5).\n"

let ws_num = "       01 WS-N PIC 9(4) VALUE 0.\n"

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

(* Lower [program] and return the single CBL-68 refusal. *)
let lower_cbl68_refusal ~label program =
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure (label ^ ": expected CBL-68 refusal, lowered")
  | Some (Cabol_cps.Transform_error.StringRule (loc, code, msg)) ->
      assert_equal ~msg:(label ^ ": diagnostic code") "CBL-68" code;
      (loc, msg)
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-68 refusal, got: %s" label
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

(* The program must be refused with the exact CBL-68 [message], located
   at [needle] (the MOVE literal's span). String-literal operand spans
   start at the closing quote (pre-existing lexer span quirk), so
   literal needles carry a closing-quote offset. *)
let assert_cbl68_refused_at ~label ~needle ?(needle_offset = 0) ~message
    source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  let idx = index_after source 0 needle + needle_offset in
  let expected_line, expected_col = line_col_of source idx in
  let loc, actual_message = lower_cbl68_refusal ~label program in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start ~msg:(label ^ ": error line");
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start ~msg:(label ^ ": error column");
  assert_equal message actual_message ~msg:(label ^ ": error message")

(* User-decided example: 2 bytes into PIC X(5). *)
let t_short_literal _ =
  assert_cbl68_refused_at ~label:"c68-short" ~needle:"\"ab\"" ~needle_offset:3
    ~message:
      "literal is 2 bytes but WS-NAME is PIC X(5); use a 5-byte literal or \
       PIC X(2)"
    (cardano_program ~contract:"C68-SHORT" ~ws:ws_name5
       ~stmts:"           MOVE \"ab\" TO WS-NAME.\n")

(* A long literal is refused the same way. *)
let t_long_literal _ =
  assert_cbl68_refused_at ~label:"c68-long" ~needle:"\"abcdef\""
    ~needle_offset:7
    ~message:
      "literal is 6 bytes but WS-NAME is PIC X(5); use a 5-byte literal or \
       PIC X(6)"
    (cardano_program ~contract:"C68-LONG" ~ws:ws_name5
       ~stmts:"           MOVE \"abcdef\" TO WS-NAME.\n")

(* Exact width lowers. *)
let t_exact_width_ok _ =
  let source =
    cardano_program ~contract:"C68-EXACT" ~ws:ws_name5
      ~stmts:"           MOVE \"abcde\" TO WS-NAME.\n"
  in
  let program = parse_source ~filename:"c68-exact.cabol" source in
  assert_valid ~label:"c68-exact" program;
  assert_lowers ~label:"c68-exact" program

(* MOVE of a variable is unchanged, even across widths. *)
let t_variable_ok _ =
  let source =
    cardano_program ~contract:"C68-VAR"
      ~ws:(ws_name5 ^ "       01 WS-SHORT PIC X(2) VALUE \"ab\".\n")
      ~stmts:"           MOVE WS-SHORT TO WS-NAME.\n"
  in
  let program = parse_source ~filename:"c68-var.cabol" source in
  assert_valid ~label:"c68-var" program;
  assert_lowers ~label:"c68-var" program

(* SPACES and "" pass, like the VALUE rule. *)
let t_exemptions_ok _ =
  let source =
    cardano_program ~contract:"C68-EXEMPT" ~ws:ws_name5
      ~stmts:
        "           MOVE SPACES TO WS-NAME.\n           MOVE \"\" TO WS-NAME.\n"
  in
  let program = parse_source ~filename:"c68-exempt.cabol" source in
  assert_valid ~label:"c68-exempt" program;
  assert_lowers ~label:"c68-exempt" program

(* A group destination has no declared width: lenient. *)
let t_group_dest_ok _ =
  let source =
    cardano_program ~contract:"C68-GROUP"
      ~ws:"       01 WS-GRP.\n          05 WS-A PIC X(2) VALUE \"ab\".\n"
      ~stmts:"           MOVE \"abcdef\" TO WS-GRP.\n"
  in
  let program = parse_source ~filename:"c68-group.cabol" source in
  assert_valid ~label:"c68-group" program;
  assert_lowers ~label:"c68-group" program

(* Hex literals count decoded bytes: x"6162" is 2 bytes. *)
let t_hex_literal _ =
  assert_cbl68_refused_at ~label:"c68-hex" ~needle:"x\"6162\""
    ~needle_offset:6
    ~message:
      "literal is 2 bytes but WS-NAME is PIC X(5); use a 5-byte literal or \
       PIC X(2)"
    (cardano_program ~contract:"C68-HEX" ~ws:ws_name5
       ~stmts:"           MOVE x\"6162\" TO WS-NAME.\n")

(* PIC 9 boundary: a numeric destination with an alphanumeric
   literal is already refused by the semantic check (TYPE003), so
   CBL-68 only covers alphanumeric destinations — and the program is
   still a compile error either way. *)
let t_pic9_dest _ =
  let source =
    cardano_program ~contract:"C68-PIC9" ~ws:ws_num
      ~stmts:"           MOVE \"ab\" TO WS-N.\n"
  in
  let program = parse_source ~filename:"c68-pic9.cabol" source in
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure "c68-pic9: expected a refusal, the program lowered"
  | Some (Cabol_cps.Transform_error.Located (_, msg)) ->
      assert_bool
        ("c68-pic9: expected the TYPE003 refusal, got: " ^ msg)
        (try
           ignore (Str.search_forward (Str.regexp_string "[TYPE003]") msg 0);
           true
         with Not_found -> false)
  | Some err ->
      assert_failure
        (Printf.sprintf "c68-pic9: expected TYPE003, got: %s"
           (Cabol_cps.Transform_error.to_string err))

(* CLI route: the real executable reports the exact file:line:col. *)
let cabol_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some path -> path
  | None -> failwith "CABOL_REVIEW_CLI is not set"

let t_cli _ =
  let source =
    cardano_program ~contract:"C68-CLI" ~ws:ws_name5
      ~stmts:"           MOVE \"ab\" TO WS-NAME.\n"
  in
  let path = Filename.temp_file "c68-cli" ".cabol" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let err_path = Filename.temp_file "c68-cli" ".err" in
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
  let idx = index_after source 0 "\"ab\"" + 3 in
  let line, col = line_col_of source idx in
  (* D4 (user decision 2026-10-27): the CLI prints 1-based columns. *)
  let expected =
    Printf.sprintf
      "%s:%d:%d: error: [CBL-68] literal is 2 bytes but WS-NAME is PIC X(5); \
       use a 5-byte literal or PIC X(2)"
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

(* LSP route: one CBL-68 diagnostic with a 0-based range (D4 keeps
   LSP ranges 0-based). *)
let t_lsp _ =
  let source =
    cardano_program ~contract:"C68-LSP" ~ws:ws_name5
      ~stmts:"           MOVE \"ab\" TO WS-NAME.\n"
  in
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename:"c68-lsp.cabol" source
  in
  let cbl68 =
    List.filter
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        diagnostic.code = Some (`String "CBL-68"))
      diagnostics
  in
  assert_equal ~printer:string_of_int 1 (List.length cbl68)
    ~msg:"one LSP diagnostic";
  let diagnostic = List.hd cbl68 in
  let idx = index_after source 0 "\"ab\"" + 3 in
  let line, col = line_col_of source idx in
  assert_equal
    "literal is 2 bytes but WS-NAME is PIC X(5); use a 5-byte literal or PIC \
     X(2)"
    diagnostic.message ~msg:"LSP CBL-68 message";
  assert_equal (line - 1) diagnostic.range.start.line
    ~msg:"LSP range start line";
  assert_equal col diagnostic.range.start.character
    ~msg:"LSP range start character"

(* Midnight target: the gate is Cardano-only (same gate as CBL-57) —
   the same program lowers without a CBL-68 refusal. *)
let t_midnight _ =
  let source =
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. C68-MIDNIGHT.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 WS-NAME PIC X(5).\n       LINKAGE SECTION.\n"
    ^ linkage_block
    ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           MOVE \"ab\" TO WS-NAME.\n           ACCEPT.\n       END CONTRACT C68-MIDNIGHT.\n"
  in
  let program = parse_source ~filename:"c68-midnight.cabol" source in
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
        (Printf.sprintf "Midnight program must not refuse CBL-68, got: %s" err)

let suite =
  "cbl68_move_literal_width" >::: [
    "short literal refused" >:: t_short_literal;
    "long literal refused" >:: t_long_literal;
    "exact width lowers" >:: t_exact_width_ok;
    "variable MOVE lowers" >:: t_variable_ok;
    "SPACES and empty exempt" >:: t_exemptions_ok;
    "group destination lowers" >:: t_group_dest_ok;
    "hex literal counts bytes" >:: t_hex_literal;
    "PIC 9 destination already refused (TYPE003)" >:: t_pic9_dest;
    "CLI exact line" >:: t_cli;
    "LSP diagnostic and range" >:: t_lsp;
    "Midnight target has no CBL-68" >:: t_midnight;
  ]

let () = run_test_tt_main suite
