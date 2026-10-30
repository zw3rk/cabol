(** Lane 38 (CBL-75): arithmetic operand kind.

    User decision 2026-10-27: an arithmetic operand with a DEFINITE scalar
    kind mismatch (a bytestring or Bool where COMPUTE/ADD/SUBTRACT needs
    numbers) is a compile error on the Cardano target at every
    optimization level, located at the operand's own span. Direct
    AEOperand sides of AEBinary are checked; nested binaries recurse with
    the statement label (COMPUTE at the compute site, ADD/SUBTRACT at the
    statement hooks, [arithmetic] elsewhere, e.g. condition-embedded).
    Data/unknown-kind operands (LINKAGE items, unknown names, numeric
    FUNCTION results) keep today's behavior. The Midnight target is
    unchanged. *)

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

let ws_working =
  "       01 WS-N PIC 9(4) VALUE 0.\n       01 WS-X PIC X(4) VALUE \"abcd\".\n"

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

(* Lower [program] and return the single CBL-75 refusal. *)
let lower_cbl75_refusal ~label program =
  match
    (try
       let _ = Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure (label ^ ": expected CBL-75 refusal, the program lowered")
  | Some (Cabol_cps.Transform_error.StringRule (loc, code, msg)) ->
      assert_equal ~msg:(label ^ ": diagnostic code") "CBL-75" code;
      (loc, msg)
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-75 refusal, got: %s" label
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

(* The program must be refused with the exact CBL-75 [message], located
   at [needle] (the offending operand's span). *)
let assert_cbl75_refused_at ~label ~needle ?(needle_offset = 0) ~message source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  let expected_line, expected_col =
    line_col_of source (index_after source 0 needle + needle_offset)
  in
  let loc, actual_message = lower_cbl75_refusal ~label program in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start ~msg:(label ^ ": error line");
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start ~msg:(label ^ ": error column");
  assert_equal message actual_message ~msg:(label ^ ": error message")

(* P2: the survey's red program. -O0 faults at run time on the base
   build; O3 only removed the dead store. Now refused at the operand. *)
let t_p2_append_in_compute _ =
  assert_cbl75_refused_at ~label:"c75-p2"
    ~needle:"FUNCTION APPEND-BYTESTRING(\"a\", \"b\") + 1"
    ~message:
      "arithmetic operand is a bytestring (FUNCTION APPEND-BYTESTRING result); \
       COMPUTE needs numbers"
    (cardano_program ~contract:"C75-P2" ~ws:ws_working
       ~stmts:"           COMPUTE WS-N = FUNCTION APPEND-BYTESTRING(\"a\", \"b\") + 1.\n")

(* P3: a Bool literal in arithmetic. *)
let t_p3_true_in_compute _ =
  assert_cbl75_refused_at ~label:"c75-p3" ~needle:"TRUE + 1"
    ~message:"arithmetic operand is a Bool (TRUE); COMPUTE needs numbers"
    (cardano_program ~contract:"C75-P3" ~ws:ws_working
       ~stmts:"           COMPUTE WS-N = TRUE + 1.\n")

let t_add_source _ =
  assert_cbl75_refused_at ~label:"c75-add"
    ~needle:"FUNCTION APPEND-BYTESTRING(\"a\", \"b\") TO WS-N"
    ~message:
      "arithmetic operand is a bytestring (FUNCTION APPEND-BYTESTRING result); \
       ADD needs numbers"
    (cardano_program ~contract:"C75-ADD" ~ws:ws_working
       ~stmts:"           ADD FUNCTION APPEND-BYTESTRING(\"a\", \"b\") TO WS-N.\n")

let t_subtract_source _ =
  assert_cbl75_refused_at ~label:"c75-sub"
    ~needle:"FUNCTION APPEND-BYTESTRING(\"a\", \"b\") FROM WS-N"
    ~message:
      "arithmetic operand is a bytestring (FUNCTION APPEND-BYTESTRING result); \
       SUBTRACT needs numbers"
    (cardano_program ~contract:"C75-SUB" ~ws:ws_working
       ~stmts:"           SUBTRACT FUNCTION APPEND-BYTESTRING(\"a\", \"b\") FROM WS-N.\n")

(* MULTIPLY and DIVIDE only exist as COMPUTE operators. *)
let t_star_true _ =
  assert_cbl75_refused_at ~label:"c75-star" ~needle:"TRUE * 2"
    ~message:"arithmetic operand is a Bool (TRUE); COMPUTE needs numbers"
    (cardano_program ~contract:"C75-STAR" ~ws:ws_working
       ~stmts:"           COMPUTE WS-N = TRUE * 2.\n")

let t_multiply_divide_forms _ =
  assert_cbl75_refused_at ~label:"c75-mul"
    ~needle:"FUNCTION APPEND-BYTESTRING(\"a\", \"b\")."
    ~message:
      "arithmetic operand is a bytestring (FUNCTION APPEND-BYTESTRING result); \
       COMPUTE needs numbers"
    (cardano_program ~contract:"C75-MUL" ~ws:ws_working
       ~stmts:"           COMPUTE WS-N = WS-N * FUNCTION APPEND-BYTESTRING(\"a\", \"b\").\n");
  assert_cbl75_refused_at ~label:"c75-div"
    ~needle:"FUNCTION APPEND-BYTESTRING(\"a\", \"b\")."
    ~message:
      "arithmetic operand is a bytestring (FUNCTION APPEND-BYTESTRING result); \
       COMPUTE needs numbers"
    (cardano_program ~contract:"C75-DIV" ~ws:ws_working
       ~stmts:"           COMPUTE WS-N = 6 / FUNCTION APPEND-BYTESTRING(\"a\", \"b\").\n")

(* Nested binaries recurse: the bad operand is still located. *)
let t_nested_mixed _ =
  assert_cbl75_refused_at ~label:"c75-nest" ~needle:"TRUE + 2"
    ~message:"arithmetic operand is a Bool (TRUE); COMPUTE needs numbers"
    (cardano_program ~contract:"C75-NEST" ~ws:ws_working
       ~stmts:"           COMPUTE WS-N = 1 + TRUE + 2.\n")

(* Arithmetic inside a comparison still refuses (generic statement
   label outside COMPUTE/ADD/SUBTRACT). *)
let t_condition_embedded _ =
  assert_cbl75_refused_at ~label:"c75-condemb" ~needle:"TRUE + 1"
    ~message:"arithmetic operand is a Bool (TRUE); arithmetic needs numbers"
    (cardano_program ~contract:"C75-CONDEMB" ~ws:ws_working
       ~stmts:
         "           IF TRUE + 1 = 2\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n")

(* A Bool FUNCTION result in arithmetic. *)
let t_boolfn_result_bad _ =
  assert_cbl75_refused_at ~label:"c75-boolfn"
    ~needle:"FUNCTION EQUALS-BYTES(\"a\", \"a\") + 1"
    ~message:
      "arithmetic operand is a Bool (FUNCTION EQUALS-BYTES result); COMPUTE \
       needs numbers"
    (cardano_program ~contract:"C75-BOOLFN" ~ws:ws_working
       ~stmts:"           COMPUTE WS-N = FUNCTION EQUALS-BYTES(\"a\", \"a\") + 1.\n")

(* A bytestring FUNCTION result with valid arguments reaches CBL-75
   (no CBL-74 fires first). *)
let t_arith_of_valid_function _ =
  assert_cbl75_refused_at ~label:"c75-appok"
    ~needle:"FUNCTION APPEND-BYTESTRING(WS-X, WS-X) + 1"
    ~message:
      "arithmetic operand is a bytestring (FUNCTION APPEND-BYTESTRING result); \
       COMPUTE needs numbers"
    (cardano_program ~contract:"C75-APPOK" ~ws:ws_working
       ~stmts:"           COMPUTE WS-N = FUNCTION APPEND-BYTESTRING(WS-X, WS-X) + 1.\n")

let t_numeric_ok _ =
  let source =
    cardano_program ~contract:"C75-NUMOK" ~ws:ws_working
      ~stmts:"           COMPUTE WS-N = WS-N + 1.\n"
  in
  let program = parse_source ~filename:"c75-numok.cabol" source in
  assert_valid ~label:"c75-numok" program;
  assert_lowers ~label:"c75-numok" program

(* Near-miss: a numeric FUNCTION result in arithmetic compiles. *)
let t_numeric_fn_ok _ =
  let source =
    cardano_program ~contract:"C75-NUMFNOK" ~ws:ws_working
      ~stmts:"           COMPUTE WS-N = FUNCTION LENGTH-BYTESTRING(WS-X) + 1.\n"
  in
  let program = parse_source ~filename:"c75-numfnok.cabol" source in
  assert_valid ~label:"c75-numfnok" program;
  assert_lowers ~label:"c75-numfnok" program

(* Near-miss: LINKAGE items keep today's behavior in arithmetic too. *)
let t_linkage_arith_ok _ =
  let source =
    cardano_program_linkage ~linkage:linkage_num ~contract:"C75-LINKOK" ~ws:ws_working
      ~stmts:"           COMPUTE WS-N = LINK-N + 1.\n"
  in
  let program = parse_source ~filename:"c75-linkok.cabol" source in
  assert_valid ~label:"c75-linkok" program;
  assert_lowers ~label:"c75-linkok" program

(* Near-miss: a Bool FUNCTION as a condition is not arithmetic. *)
let t_boolfn_condition_ok _ =
  let source =
    cardano_program ~contract:"C75-BOOLCOND" ~ws:ws_working
      ~stmts:
        "           IF FUNCTION EQUALS-BYTES(\"a\", \"a\")\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"
  in
  let program = parse_source ~filename:"c75-boolcond.cabol" source in
  assert_valid ~label:"c75-boolcond" program;
  assert_lowers ~label:"c75-boolcond" program

(* CLI route: the real executable reports the exact file:line:col at
   both -O0 and -O1. *)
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
    cardano_program ~contract:"C75-CLI" ~ws:ws_working
      ~stmts:"           COMPUTE WS-N = TRUE + 1.\n"
  in
  let idx = index_after source 0 "TRUE + 1" in
  let line, col = line_col_of source idx in
  (* D4 (user decision 2026-10-27): the CLI prints 1-based columns. *)
  let expected =
    Printf.sprintf
      ":%d:%d: error: [CBL-75] arithmetic operand is a Bool (TRUE); COMPUTE \
       needs numbers"
      line (col + 1)
  in
  List.iter
    (fun level ->
      let status, _, err = run_cli_compile ~label:"c75-cli" ~level source in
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
      ( "C75-CLI-NUMFN",
        cardano_program ~contract:"C75-CLI-NUMFN" ~ws:ws_working
          ~stmts:"           COMPUTE WS-N = FUNCTION LENGTH-BYTESTRING(WS-X) + 1.\n"
      );
      ( "C75-CLI-LINK",
        cardano_program_linkage ~linkage:linkage_num
          ~contract:"C75-CLI-LINK" ~ws:ws_working
          ~stmts:"           COMPUTE WS-N = LINK-N + 1.\n"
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

(* pluc evaluation: the numeric FUNCTION near-miss evaluates (no
   builtin type mismatch) at -O0 and -O1, as the base build did. *)
let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith "reg_CBL75 requires pluc on PATH; refusing to pass without it"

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

let t_numeric_fn_evaluates _ =
  require_pluc ();
  let source =
    cardano_program ~contract:"C75-EVAL" ~ws:ws_working
      ~stmts:"           COMPUTE WS-N = FUNCTION LENGTH-BYTESTRING(WS-X) + 1.\n"
  in
  List.iter
    (fun level ->
      let compile_status, path, err = run_cli_compile ~label:"c75-eval" ~level source in
      assert_bool
        (Printf.sprintf "compiles at -O%s, got:\n%s" level err)
        (compile_status = 0);
      let uplc = path ^ ".uplc" in
      let out_path = Filename.temp_file "c75-eval" ".out" in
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

(* LSP route: one CBL-75 diagnostic with a 0-based range (D4 does not
   move LSP ranges). *)
let t_lsp _ =
  let source =
    cardano_program ~contract:"C75-LSP" ~ws:ws_working
      ~stmts:"           COMPUTE WS-N = FUNCTION APPEND-BYTESTRING(\"a\", \"b\") + 1.\n"
  in
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename:"c75-lsp.cabol" source
  in
  let cbl75 =
    List.filter
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        diagnostic.code = Some (`String "CBL-75"))
      diagnostics
  in
  assert_equal ~printer:string_of_int 1 (List.length cbl75)
    ~msg:"one LSP diagnostic";
  let diagnostic = List.hd cbl75 in
  let idx = index_after source 0 "FUNCTION APPEND-BYTESTRING" in
  let line, col = line_col_of source idx in
  assert_equal
    "arithmetic operand is a bytestring (FUNCTION APPEND-BYTESTRING result); \
     COMPUTE needs numbers"
    diagnostic.message ~msg:"LSP CBL-75 message";
  assert_equal (line - 1) diagnostic.range.start.line
    ~msg:"LSP range start line";
  assert_equal col diagnostic.range.start.character
    ~msg:"LSP range start character";
  assert_equal ~printer:string_of_int (line - 1) diagnostic.range.end_.line
    ~msg:"LSP range end line";
  (* The operand span covers FUNCTION through the closing paren. *)
  assert_equal ~printer:string_of_int
    (col + String.length "FUNCTION APPEND-BYTESTRING(\"a\", \"b\")")
    diagnostic.range.end_.character
    ~msg:"LSP range end character"

(* Midnight target: the gate is Cardano-only (same gate as CBL-57) — the
   P2/P3 shapes still lower without a CBL-75 refusal. Validation is
   skipped: the Midnight surface has its own validation rules. *)
let t_midnight _ =
  let source =
    midnight_program ~contract:"C75-MIDNIGHT" ~ws:ws_working
      ~stmts:"           COMPUTE WS-N = TRUE + 1.\n"
  in
  let program = parse_source ~filename:"c75-midnight.cabol" source in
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
        (Printf.sprintf "Midnight program must not refuse CBL-75, got: %s" err)

let suite =
  "cbl75_arith_operand_kind" >::: [
    "P2 APPEND in COMPUTE refused" >:: t_p2_append_in_compute;
    "P3 TRUE in COMPUTE refused" >:: t_p3_true_in_compute;
    "ADD source refused" >:: t_add_source;
    "SUBTRACT source refused" >:: t_subtract_source;
    "TRUE with * refused" >:: t_star_true;
    "MULTIPLY DIVIDE forms refused" >:: t_multiply_divide_forms;
    "nested mixed refused" >:: t_nested_mixed;
    "condition embedded refused" >:: t_condition_embedded;
    "Bool FUNCTION result refused" >:: t_boolfn_result_bad;
    "valid bytestring FUNCTION refused" >:: t_arith_of_valid_function;
    "numeric arithmetic still lowers" >:: t_numeric_ok;
    "numeric FUNCTION result still lowers" >:: t_numeric_fn_ok;
    "LINKAGE operand still lowers" >:: t_linkage_arith_ok;
    "Bool FUNCTION condition still lowers" >:: t_boolfn_condition_ok;
    "numeric FUNCTION near-miss evaluates with pluc" >:: t_numeric_fn_evaluates;
    "CLI exact line at -O0 and -O1" >:: t_cli_exact;
    "CLI near-misses compile at -O0 and -O1" >:: t_cli_nearmiss_levels;
    "LSP diagnostic and range" >:: t_lsp;
    "Midnight target has no CBL-75" >:: t_midnight;
  ]

let () = run_test_tt_main suite
