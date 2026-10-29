(** Lane 38 (CBL-74): FUNCTION argument kind for named PIC items.

    User decision 2026-10-27: a FUNCTION argument with a DEFINITE named-item
    kind that the builtin's typed (bytestring, integer, Boolean) parameter
    rejects is a compile error on the Cardano target. The validator skips
    named PIC items (is_data_item_operand); the lowering check refuses.
    Located at the offending call's recorded span (the TYPE007 convention:
    argument operands carry no AST spans). Data/unknown-kind operands
    (LINKAGE leaves, table elements, USAGE DATA, unknown names) and calls
    with no recorded span (word-form MOD desugar) keep today's behavior.
    The Midnight target is unchanged. *)

open OUnit2

module Parse = Cabol_parser.Parse
module Validator = Cabol_validation.Validator
module Transform = Cabol_cps.Transform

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

let linkage_block = "       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n"

let linkage_num =
  "       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n          05 LINK-N PIC 9(4).\n"

let cardano_program_linkage ~linkage ~contract ~ws ~stmts =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. " ^ contract
  ^ ".\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws ^ "       LINKAGE SECTION.\n" ^ linkage
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n" ^ stmts
  ^ "           ACCEPT.\n       END CONTRACT " ^ contract ^ ".\n"

let cardano_program ~contract ~ws ~stmts =
  cardano_program_linkage ~linkage:linkage_block ~contract ~ws ~stmts

let midnight_program ~contract ~ws ~stmts =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. " ^ contract
  ^ ".\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n"
  ^ ws
  ^ "       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n" ^ stmts
  ^ "           ACCEPT.\n       END CONTRACT " ^ contract ^ ".\n"

let ws_num_pic4 = "       01 WS-N PIC 9(4) VALUE 0.\n"

let ws_working =
  "       01 WS-N PIC 9(4) VALUE 0.\n       01 WS-X PIC X(4) VALUE \"abcd\".\n       01 WS-M PIC 9(4) VALUE 0.\n       01 WS-Y PIC X(4) VALUE \"wxyz\".\n"

let ws_table_pic9 = "       01 WS-TBL PIC 9(2) OCCURS 3 TIMES.\n"
let ws_usage_data = "       01 WS-D USAGE DATA.\n"

let parse_source ~filename source =
  match Parse.parse_string ~filename source with
  | Ok program -> program
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: test program must parse: %s" filename
           (Parse.format_error err))

let assert_valid ~label program =
  match Validator.validate_program program with
  | Validator.Valid -> ()
  | Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s: expected clean validation, got: %s" label
           (String.concat "; "
              (List.map Validator.format_validation_error errors)))

(* Lower [program] and return the single CBL-74 refusal. *)
let lower_cbl74_refusal ~label program =
  match
    (try
       let _ = Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure (label ^ ": expected CBL-74 refusal, the program lowered")
  | Some (Cabol_cps.Transform_error.StringRule (loc, code, msg)) ->
      assert_equal ~msg:(label ^ ": diagnostic code") "CBL-74" code;
      (loc, msg)
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-74 refusal, got: %s" label
           (Cabol_cps.Transform_error.to_string err))

(* Lower [program] and expect success (no refusal of any kind). *)
let assert_lowers ~label program =
  match
    (try
       let _ = Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err ->
       Some (Cabol_cps.Transform_error.to_string err))
  with
  | None -> ()
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected no refusal, got: %s" label err)

(* The program must be refused with the exact CBL-74 [message], located
   at [needle] (X5: the offending ARGUMENT's span). *)
let assert_cbl74_refused_at ~label ~needle ~message source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  let expected_line, expected_col = line_col_of source (index_after source 0 needle) in
  let loc, actual_message = lower_cbl74_refusal ~label program in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start ~msg:(label ^ ": error line");
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start ~msg:(label ^ ": error column");
  assert_equal message actual_message ~msg:(label ^ ": error message")

(* P1: the survey's red program. The validator skips named PIC items;
   the lowering check refuses. The self-write keeps WS-N's proof under
   W1 (LENGTH-BYTESTRING returns Int into PIC 9 WS-N: equal kinds), so
   the argument is proven Int and refused. X5 (R4 blocker 5): located
   at the ARGUMENT span (WS-N inside the parens), not the call. *)
let t_p1_length_of_pic9 _ =
  assert_cbl74_refused_at ~label:"c74-p1" ~needle:"WS-N)"
    ~message:"LENGTH-BYTESTRING expects a bytestring; WS-N is numeric (PIC 9(4))"
    (cardano_program ~contract:"C74-P1" ~ws:ws_num_pic4
       ~stmts:"           MOVE FUNCTION LENGTH-BYTESTRING(WS-N) TO WS-N.\n")

(* PIC X item where an integer is expected (second parameter).
   The destination is a fresh item: writing the result back into the
   judged argument would drop its proof (a disagreeing write under
   W1), which the proof-dropping cells pin as lenient. *)
let t_reverse_direction _ =
  (* X5: second argument span (WS-N before the closing paren). *)
  assert_cbl74_refused_at ~label:"c74-reverse"
    ~needle:"WS-N)"
    ~message:"APPEND-BYTESTRING expects a bytestring; WS-N is numeric (PIC 9(4))"
    (cardano_program ~contract:"C74-REVERSE" ~ws:ws_working
       ~stmts:"           COMPUTE WS-M = FUNCTION APPEND-BYTESTRING(WS-X, WS-N).\n")

let t_append_first_arg _ =
  (* X5: first argument span (WS-N before the comma). *)
  assert_cbl74_refused_at ~label:"c74-appfirst"
    ~needle:"WS-N,"
    ~message:"APPEND-BYTESTRING expects a bytestring; WS-N is numeric (PIC 9(4))"
    (cardano_program ~contract:"C74-APPFIRST" ~ws:ws_working
       ~stmts:"           COMPUTE WS-M = FUNCTION APPEND-BYTESTRING(WS-N, WS-X).\n")

(* INDEX-BYTESTRING takes (bytestring, integer): the second named item
   is alphanumeric where an integer is expected. X5: second argument. *)
let t_index_second_arg _ =
  assert_cbl74_refused_at ~label:"c74-idx"
    ~needle:"WS-X)"
    ~message:"INDEX-BYTESTRING expects an integer; WS-X is alphanumeric (PIC X(4))"
    (cardano_program ~contract:"C74-IDX" ~ws:ws_working
       ~stmts:"           MOVE FUNCTION INDEX-BYTESTRING(WS-X, WS-X) TO WS-N.\n")

(* SLICE-BYTESTRING takes (integer, integer, bytestring) with all named
   items, so the validator's literal guard passes and CBL-74 fires.
   X5: first argument. *)
let t_slice_first_arg _ =
  assert_cbl74_refused_at ~label:"c74-slc"
    ~needle:"WS-X,"
    ~message:"SLICE-BYTESTRING expects an integer; WS-X is alphanumeric (PIC X(4))"
    (cardano_program ~contract:"C74-SLC" ~ws:ws_working
       ~stmts:"           MOVE FUNCTION SLICE-BYTESTRING(WS-X, WS-N, WS-X) TO WS-X.\n")

(* BYTESTRING-TO-INTEGER takes (Boolean, bytestring). X5: first argument. *)
let t_bool_first_arg_bad _ =
  assert_cbl74_refused_at ~label:"c74-b2ibad"
    ~needle:"WS-N,"
    ~message:"BYTESTRING-TO-INTEGER expects a Boolean; WS-N is numeric (PIC 9(4))"
    (cardano_program ~contract:"C74-B2IBAD" ~ws:ws_working
       ~stmts:"           MOVE FUNCTION BYTESTRING-TO-INTEGER(WS-N, WS-X) TO WS-N.\n")

(* A Bool-returning builtin with a bad argument is still CBL-74.
   The destination is a fresh item: writing the Bool result back into
   the judged numeric argument would drop its proof (a disagreeing
   write under W1), which the proof-dropping cells pin as lenient.
   X5: first argument (source order). *)
let t_boolfn_bad_args _ =
  assert_cbl74_refused_at ~label:"c74-eqbad"
    ~needle:"WS-N,"
    ~message:"EQUALS-BYTES expects a bytestring; WS-N is numeric (PIC 9(4))"
    (cardano_program ~contract:"C74-EQBAD" ~ws:ws_working
       ~stmts:"           MOVE FUNCTION EQUALS-BYTES(WS-N, WS-N) TO WS-M.\n")

(* Near-miss: PIC X where a bytestring is expected compiles. *)
let t_picx_arg_ok _ =
  let source =
    cardano_program ~contract:"C74-PICXOK" ~ws:ws_working
      ~stmts:"           MOVE FUNCTION LENGTH-BYTESTRING(WS-X) TO WS-N.\n"
  in
  let program = parse_source ~filename:"c74-picxok.cabol" source in
  assert_valid ~label:"c74-picxok" program;
  assert_lowers ~label:"c74-picxok" program

let t_bool_first_arg_ok _ =
  let source =
    cardano_program ~contract:"C74-B2IOK" ~ws:ws_working
      ~stmts:"           MOVE FUNCTION BYTESTRING-TO-INTEGER(TRUE, WS-X) TO WS-N.\n"
  in
  let program = parse_source ~filename:"c74-b2iok.cabol" source in
  assert_valid ~label:"c74-b2iok" program;
  assert_lowers ~label:"c74-b2iok" program

(* Near-miss: a Bool FUNCTION used directly as a condition compiles. *)
let t_boolfn_as_condition_ok _ =
  let source =
    cardano_program ~contract:"C74-BOOLCOND" ~ws:ws_working
      ~stmts:
        "           IF FUNCTION EQUALS-BYTES(\"a\", \"a\")\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"
  in
  let program = parse_source ~filename:"c74-boolcond.cabol" source in
  assert_valid ~label:"c74-boolcond" program;
  assert_lowers ~label:"c74-boolcond" program

(* Near-miss: a LINKAGE item's kind is decided at run time. *)
let t_linkage_arg_ok _ =
  let source =
    cardano_program_linkage ~linkage:linkage_num ~contract:"C74-LINKOK" ~ws:ws_num_pic4
      ~stmts:"           MOVE FUNCTION LENGTH-BYTESTRING(LINK-N) TO WS-N.\n"
  in
  let program = parse_source ~filename:"c74-linkok.cabol" source in
  assert_valid ~label:"c74-linkok" program;
  assert_lowers ~label:"c74-linkok" program

(* Near-miss: table elements are [List Data] at run time. *)
let t_table_element_ok _ =
  let source =
    cardano_program ~contract:"C74-TBLOK" ~ws:(ws_num_pic4 ^ ws_table_pic9)
      ~stmts:"           MOVE FUNCTION LENGTH-BYTESTRING(WS-TBL(1)) TO WS-N.\n"
  in
  let program = parse_source ~filename:"c74-tblok.cabol" source in
  assert_valid ~label:"c74-tblok" program;
  assert_lowers ~label:"c74-tblok" program

(* Near-miss: USAGE DATA items decode at run time. *)
let t_usagedata_arg_ok _ =
  let source =
    cardano_program ~contract:"C74-DATAOK" ~ws:(ws_num_pic4 ^ ws_usage_data)
      ~stmts:"           MOVE FUNCTION LENGTH-BYTESTRING(WS-D) TO WS-D.\n"
  in
  let program = parse_source ~filename:"c74-dataok.cabol" source in
  assert_valid ~label:"c74-dataok" program;
  assert_lowers ~label:"c74-dataok" program

(* Near-miss: word-form MOD builds a fresh call with no recorded span. *)
let t_mod_desugar_ok _ =
  let source =
    cardano_program ~contract:"C74-MODOK" ~ws:ws_num_pic4
      ~stmts:"           COMPUTE WS-N = WS-N MOD 3.\n"
  in
  let program = parse_source ~filename:"c74-modok.cabol" source in
  assert_valid ~label:"c74-modok" program;
  assert_lowers ~label:"c74-modok" program

(* CLI route: the real executable reports the exact file:line:col at
   both -O0 and -O1 (the level where the base build faulted, and the
   default lane). *)
let cabol_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some path -> path
  | None -> failwith "CABOL_REVIEW_CLI is not set"

let run_cli_compile ~label ~level source =
  let path = Filename.temp_file label ".cabol" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let err_path = Filename.temp_file label ".err" in
  let pid =
    Unix.create_process cabol_exe
      (Array.of_list
         [ cabol_exe; "compile"; path; "-o"; path ^ ".uplc"; "-O"; level ])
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

let t_cli_exact _ =
  let source =
    cardano_program ~contract:"C74-CLI" ~ws:ws_num_pic4
      ~stmts:"           MOVE FUNCTION LENGTH-BYTESTRING(WS-N) TO WS-N.\n"
  in
  (* X5: the CLI prints the ARGUMENT column (WS-N inside the parens),
     1-based (D4). *)
  let idx = index_after source 0 "WS-N)" in
  let line, col = line_col_of source idx in
  (* D4 (user decision 2026-10-27): the CLI prints 1-based columns. *)
  let expected =
    Printf.sprintf
      ":%d:%d: error: [CBL-74] LENGTH-BYTESTRING expects a bytestring; WS-N \
       is numeric (PIC 9(4))"
      line (col + 1)
  in
  List.iter
    (fun level ->
      let status, _, err = run_cli_compile ~label:"c74-cli" ~level source in
      assert_bool
        (Printf.sprintf "CLI -O%s must exit non-zero" level)
        (status <> 0);
      let found =
        try
          ignore (Str.search_forward (Str.regexp_string expected) err 0);
          true
        with Not_found -> false
      in
      assert_bool
        (Printf.sprintf "expected exact CLI line %S at -O%s in stderr:\n%s" expected
           level err)
        found)
    [ "0"; "1" ]

(* The near-misses compile at every level through the real CLI. *)
let t_cli_nearmiss_levels _ =
  let sources =
    [
      ( "C74-CLI-PICX",
        cardano_program ~contract:"C74-CLI-PICX" ~ws:ws_working
          ~stmts:"           MOVE FUNCTION LENGTH-BYTESTRING(WS-X) TO WS-N.\n"
      );
      ( "C74-CLI-LINK",
        cardano_program_linkage ~linkage:linkage_num
          ~contract:"C74-CLI-LINK" ~ws:ws_num_pic4
          ~stmts:"           MOVE FUNCTION LENGTH-BYTESTRING(LINK-N) TO WS-N.\n"
      );
    ]
  in
  List.iter
    (fun (label, source) ->
      List.iter
        (fun level ->
          let status, _, err = run_cli_compile ~label ~level source in
          assert_bool
            (Printf.sprintf "%s at -O%s must compile, got:\n%s" label level err)
            (status = 0))
        [ "0"; "1" ])
    sources

(* pluc evaluation: the PIC X near-miss evaluates (no builtin type
   mismatch) at -O0 and -O1, as the base build did. *)
let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith "reg_CBL74 requires pluc on PATH; refusing to pass without it"

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

let unused_datum_arg =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [Constr 0 [Constr 0 [I 0]]]]]))"
    txinfo

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

let t_picx_evaluates _ =
  require_pluc ();
  let source =
    cardano_program ~contract:"C74-EVAL" ~ws:ws_working
      ~stmts:"           MOVE FUNCTION LENGTH-BYTESTRING(WS-X) TO WS-N.\n"
  in
  List.iter
    (fun level ->
      let compile_status, path, err = run_cli_compile ~label:"c74-eval" ~level source in
      assert_bool
        (Printf.sprintf "compiles at -O%s, got:\n%s" level err)
        (compile_status = 0);
      let uplc = path ^ ".uplc" in
      let out_path = Filename.temp_file "c74-eval" ".out" in
      let eval_status =
        Sys.command
          (Printf.sprintf "pluc --timeout 60 %s --arg %s > %s 2>&1"
             (Filename.quote uplc) (Filename.quote unused_datum_arg)
             (Filename.quote out_path))
      in
      let out = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      assert_bool
        (Printf.sprintf "pluc accepts at -O%s, got status %d:\n%s" level
           eval_status out)
        (eval_status = 0);
      let found =
        try
          ignore (Str.search_forward (Str.regexp_string "con unit ()") out 0);
          true
        with Not_found -> false
      in
      assert_bool
        (Printf.sprintf "ACCEPT returns unit at -O%s, got:\n%s" level out)
        found)
    [ "0"; "1" ]

(* LSP route: one CBL-74 diagnostic with a 0-based range (D4 does not
   move LSP ranges). *)
let t_lsp _ =
  let source =
    cardano_program ~contract:"C74-LSP" ~ws:ws_working
      ~stmts:"           COMPUTE WS-N = FUNCTION LENGTH-BYTESTRING(WS-N) + 1.\n"
  in
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename:"c74-lsp.cabol" source
  in
  let cbl74 =
    List.filter
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        diagnostic.code = Some (`String "CBL-74"))
      diagnostics
  in
  assert_equal ~printer:string_of_int 1 (List.length cbl74)
    ~msg:"one LSP diagnostic";
  let diagnostic = List.hd cbl74 in
  (* X5: the LSP range is the ARGUMENT span (WS-N), 0-based. *)
  let idx = index_after source 0 "WS-N)" in
  let line, col = line_col_of source idx in
  assert_equal
    "LENGTH-BYTESTRING expects a bytestring; WS-N is numeric (PIC 9(4))"
    diagnostic.message ~msg:"LSP CBL-74 message";
  assert_equal (line - 1) diagnostic.range.start.line
    ~msg:"LSP range start line";
  assert_equal col diagnostic.range.start.character
    ~msg:"LSP range start character";
  assert_equal ~printer:string_of_int (line - 1) diagnostic.range.end_.line
    ~msg:"LSP range end line";
  (* The argument span covers WS-N only, e.g. (14,43)-(14,47). *)
  assert_equal ~printer:string_of_int
    (col + String.length "WS-N")
    diagnostic.range.end_.character
    ~msg:"LSP range end character"

(* Midnight target: the gate is Cardano-only (same gate as CBL-57) — the
   same program lowers without a CBL-74 refusal. Validation is skipped:
   the Midnight surface has its own validation rules. *)
let t_midnight _ =
  let source =
    midnight_program ~contract:"C74-MIDNIGHT" ~ws:ws_num_pic4
      ~stmts:"           MOVE FUNCTION LENGTH-BYTESTRING(WS-N) TO WS-N.\n"
  in
  let program = parse_source ~filename:"c74-midnight.cabol" source in
  assert_bool "fixture must be a Midnight-target program"
    (program.Cabol_common.Ast.environment.node.compiler_target
    = Cabol_common.Ast.MidnightZkirV1);
  match
    (try
       let _ = Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err ->
       Some (Cabol_cps.Transform_error.to_string err))
  with
  | None -> ()
  | Some err ->
      assert_failure
        (Printf.sprintf "Midnight program must not refuse CBL-74, got: %s" err)

let suite =
  "cbl74_function_arg_kind" >::: [
    "P1 LENGTH of PIC 9 refused" >:: t_p1_length_of_pic9;
    "PIC X where integer expected refused" >:: t_reverse_direction;
    "APPEND first argument refused" >:: t_append_first_arg;
    "INDEX second argument refused" >:: t_index_second_arg;
    "SLICE first argument refused" >:: t_slice_first_arg;
    "Boolean first argument refused" >:: t_bool_first_arg_bad;
    "Bool FUNCTION bad argument refused" >:: t_boolfn_bad_args;
    "PIC X argument still lowers" >:: t_picx_arg_ok;
    "TRUE argument still lowers" >:: t_bool_first_arg_ok;
    "Bool FUNCTION as condition still lowers" >:: t_boolfn_as_condition_ok;
    "LINKAGE argument still lowers" >:: t_linkage_arg_ok;
    "table element still lowers" >:: t_table_element_ok;
    "USAGE DATA still lowers" >:: t_usagedata_arg_ok;
    "MOD desugar still lowers" >:: t_mod_desugar_ok;
    "PIC X near-miss evaluates with pluc" >:: t_picx_evaluates;
    "CLI exact line at -O0 and -O1" >:: t_cli_exact;
    "CLI near-misses compile at -O0 and -O1" >:: t_cli_nearmiss_levels;
    "LSP diagnostic and range" >:: t_lsp;
    "Midnight target has no CBL-74" >:: t_midnight;
  ]

let () = run_test_tt_main suite
