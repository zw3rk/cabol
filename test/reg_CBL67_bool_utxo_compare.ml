(** Lane 38 (CBL-67 extension): Bool and UTXO-reference comparisons.

    User decision 2026-10-27: comparing a Bool with a number, or a UTXO
    reference with a non-UTXO value, is a compile error on the Cardano
    target (the PEqualsData path faults "Expected data constant" at run
    time on the base build). Only DEFINITE mismatches refuse: run-time
    Data sides (LINKAGE items, USAGE DATA) never refuse. All comparison
    positions are covered (IF, PERFORM UNTIL, EVALUATE subject/object
    pairs, AND/OR). The Midnight target is unchanged.

    Note: [= TRUE/FALSE] with either side a Bool literal stays in
    CBL-66's short-circuit (a condition-position check), so the CBL-67
    operator coverage uses ordering operators and Bool FUNCTION subjects
    for [=]. *)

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

let linkage_utxo =
  "       01 SCRIPT-CONTEXT.\n          05 FILLER PIC X(1).\n          05 LINK-UTXO USAGE DATA.\n"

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

let ws_condname =
  "       01 WS-FLAG PIC 9.\n          88 WS-COND VALUE 1.\n"

let if_wrap cond =
  "           IF " ^ cond
  ^ "\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"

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

(* Lower [program] and return the single CBL-67 refusal. *)
let lower_cbl67_refusal ~label program =
  match
    (try
       let _ = Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure (label ^ ": expected CBL-67 refusal, the program lowered")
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
       let _ = Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err ->
       Some (Cabol_cps.Transform_error.to_string err))
  with
  | None -> ()
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected no refusal, got: %s" label err)

(* The program must be refused with the exact CBL-67 [message] and
   [hint], located at [needle]. *)
let assert_cbl67_refused_at ~label ~needle ?(needle_offset = 0) ~message ~hint
    source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  let expected_line, expected_col =
    line_col_of source (index_after source 0 needle + needle_offset)
  in
  let loc, actual_message = lower_cbl67_refusal ~label program in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start ~msg:(label ^ ": error line");
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start ~msg:(label ^ ": error column");
  assert_equal
    (message ^ "\nhint: " ^ hint)
    actual_message ~msg:(label ^ ": error message")

(* P4: Bool FUNCTION compared with a number. *)
let t_p4_boolfn_vs_number _ =
  assert_cbl67_refused_at ~label:"c67-p4" ~needle:"FUNCTION EQUALS-BYTES"
    ~message:"cannot compare Bool FUNCTION EQUALS-BYTES(\"a\", \"a\") with numeric 1"
    ~hint:"write IF FUNCTION EQUALS-BYTES(\"a\", \"a\")"
    (cardano_program ~contract:"C67-P4" ~ws:ws_working
       ~stmts:(if_wrap "FUNCTION EQUALS-BYTES(\"a\", \"a\") = 1"))

(* P5: numeric item compared with TRUE. *)
let t_p5_number_vs_true _ =
  assert_cbl67_refused_at ~label:"c67-p5" ~needle:"TRUE"
    ~message:"cannot compare numeric WS-N (PIC 9(4)) with Bool TRUE"
    ~hint:"compare two numbers or two Bools"
    (cardano_program ~contract:"C67-P5" ~ws:ws_working
       ~stmts:(if_wrap "WS-N > TRUE"))

(* P6: UTXO reference compared with a number. *)
let t_p6_utxo_vs_number _ =
  assert_cbl67_refused_at ~label:"c67-p6" ~needle:"CURRENT-SPENDING-UTXO"
    ~message:"cannot compare a UTXO reference CURRENT-SPENDING-UTXO with numeric 1"
    ~hint:"compare two UTXO references or two non-UTXO values"
    (cardano_program ~contract:"C67-P6" ~ws:ws_working
       ~stmts:(if_wrap "CURRENT-SPENDING-UTXO = 1"))

(* Alphanumeric vs UTXO reference is also in scope. *)
let t_utxo_vs_alpha _ =
  assert_cbl67_refused_at ~label:"c67-utxalpha" ~needle:"WS-X = CURRENT"
    ~message:
      "cannot compare alphanumeric WS-X (PIC X(4)) with a UTXO reference \
       CURRENT-SPENDING-UTXO"
    ~hint:"compare two UTXO references or two non-UTXO values"
    (cardano_program ~contract:"C67-UTXALPHA" ~ws:ws_working
       ~stmts:(if_wrap "WS-X = CURRENT-SPENDING-UTXO"))

let t_bool_vs_alpha _ =
  assert_cbl67_refused_at ~label:"c67-boolalpha" ~needle:"TRUE > WS-X"
    ~message:"cannot compare Bool TRUE with alphanumeric WS-X (PIC X(4))"
    ~hint:"compare two numbers or two Bools"
    (cardano_program ~contract:"C67-BOOLALPHA" ~ws:ws_working
       ~stmts:(if_wrap "TRUE > WS-X"))

let t_operator_eq_spellings _ =
  assert_cbl67_refused_at ~label:"c67-eq" ~needle:"FUNCTION EQUALS-BYTES"
    ~message:"cannot compare Bool FUNCTION EQUALS-BYTES(\"a\", \"a\") with numeric 1"
    ~hint:"write IF FUNCTION EQUALS-BYTES(\"a\", \"a\")"
    (cardano_program ~contract:"C67-EQ" ~ws:ws_working
       ~stmts:(if_wrap "FUNCTION EQUALS-BYTES(\"a\", \"a\") = 1"));
  assert_cbl67_refused_at ~label:"c67-isequal" ~needle:"FUNCTION EQUALS-BYTES"
    ~message:"cannot compare Bool FUNCTION EQUALS-BYTES(\"a\", \"a\") with numeric 1"
    ~hint:"write IF FUNCTION EQUALS-BYTES(\"a\", \"a\")"
    (cardano_program ~contract:"C67-ISEQUAL" ~ws:ws_working
       ~stmts:(if_wrap "FUNCTION EQUALS-BYTES(\"a\", \"a\") IS EQUAL TO 1"))

let t_operator_not_equal _ =
  assert_cbl67_refused_at ~label:"c67-noteq" ~needle:"FUNCTION EQUALS-BYTES"
    ~message:"cannot compare Bool FUNCTION EQUALS-BYTES(\"a\", \"a\") with numeric 1"
    ~hint:"write IF FUNCTION EQUALS-BYTES(\"a\", \"a\")"
    (cardano_program ~contract:"C67-NOTEQ" ~ws:ws_working
       ~stmts:(if_wrap "FUNCTION EQUALS-BYTES(\"a\", \"a\") IS NOT EQUAL TO 1"))

(* The ordering operators refuse mismatched kinds with the new wording. *)
let t_ordering_operators _ =
  let cases =
    [ ("GT", "WS-N > TRUE"); ("LT", "WS-N < TRUE");
      ("GE", "WS-N >= TRUE"); ("LE", "WS-N <= TRUE") ]
  in
  List.iter
    (fun (name, cond) ->
      assert_cbl67_refused_at ~label:("c67-" ^ name) ~needle:"TRUE"
        ~message:"cannot compare numeric WS-N (PIC 9(4)) with Bool TRUE"
        ~hint:"compare two numbers or two Bools"
        (cardano_program ~contract:("C67-" ^ name) ~ws:ws_working
           ~stmts:(if_wrap cond)))
    cases

let t_and_position _ =
  assert_cbl67_refused_at ~label:"c67-and" ~needle:"WS-N > TRUE"
    ~needle_offset:7
    ~message:"cannot compare numeric WS-N (PIC 9(4)) with Bool TRUE"
    ~hint:"compare two numbers or two Bools"
    (cardano_program ~contract:"C67-AND" ~ws:ws_working
       ~stmts:(if_wrap "WS-X = WS-X AND WS-N > TRUE"))

let t_or_position _ =
  assert_cbl67_refused_at ~label:"c67-or" ~needle:"TRUE"
    ~message:"cannot compare numeric WS-N (PIC 9(4)) with Bool TRUE"
    ~hint:"compare two numbers or two Bools"
    (cardano_program ~contract:"C67-OR" ~ws:ws_working
       ~stmts:(if_wrap "WS-N > TRUE OR WS-X = WS-X"))

let t_until_position _ =
  assert_cbl67_refused_at ~label:"c67-until" ~needle:"TRUE"
    ~message:"cannot compare numeric WS-N (PIC 9(4)) with Bool TRUE"
    ~hint:"compare two numbers or two Bools"
    (cardano_program ~contract:"C67-UNTIL" ~ws:ws_working
       ~stmts:
         "           PERFORM UNTIL WS-N > TRUE\n               ACCEPT\n           END-PERFORM.\n")

(* An EVALUATE object pair (0 THRU TRUE) against a numeric subject. *)
let t_evaluate_thru _ =
  assert_cbl67_refused_at ~label:"c67-evalthru" ~needle:"WHEN 0 THRU"
    ~needle_offset:5
    ~message:"cannot compare numeric WS-N (PIC 9(4)) with Bool TRUE"
    ~hint:"compare two numbers or two Bools"
    (cardano_program ~contract:"C67-EVALTHRU" ~ws:ws_working
       ~stmts:
         "           EVALUATE WS-N\n               WHEN 0 THRU TRUE\n                   ACCEPT\n               WHEN OTHER\n                   ACCEPT\n           END-EVALUATE.\n")

(* A numeric literal on the left: located at the right operand. *)
let t_reversed_operands _ =
  assert_cbl67_refused_at ~label:"c67-rev" ~needle:"FUNCTION EQUALS-BYTES"
    ~message:"cannot compare numeric 1 with Bool FUNCTION EQUALS-BYTES(\"a\", \"a\")"
    ~hint:"write IF FUNCTION EQUALS-BYTES(\"a\", \"a\")"
    (cardano_program ~contract:"C67-REV" ~ws:ws_working
       ~stmts:(if_wrap "1 = FUNCTION EQUALS-BYTES(\"a\", \"a\")"))

(* Near-miss: same-kind numeric ordering still lowers with today's output. *)
let t_ordering_ok _ =
  let source =
    cardano_program ~contract:"C67-ORDOK" ~ws:ws_working
      ~stmts:(if_wrap "WS-N > 1")
  in
  let program = parse_source ~filename:"c67-ordok.cabol" source in
  assert_valid ~label:"c67-ordok" program;
  assert_lowers ~label:"c67-ordok" program

(* Near-miss: UTXO = UTXO keeps today's behavior. *)
let t_utxo_utxo_ok _ =
  let source =
    cardano_program ~contract:"C67-UTXEQ" ~ws:ws_working
      ~stmts:(if_wrap "CURRENT-SPENDING-UTXO = CURRENT-SPENDING-UTXO")
  in
  let program = parse_source ~filename:"c67-utxeq.cabol" source in
  assert_valid ~label:"c67-utxeq" program;
  assert_lowers ~label:"c67-utxeq" program

(* Near-miss: Bool FUNCTION compared with TRUE as today. *)
let t_boolfn_true_ok _ =
  let source =
    cardano_program ~contract:"C67-BT" ~ws:ws_working
      ~stmts:(if_wrap "FUNCTION EQUALS-BYTES(\"a\", \"a\") = TRUE")
  in
  let program = parse_source ~filename:"c67-bt.cabol" source in
  assert_valid ~label:"c67-bt" program;
  assert_lowers ~label:"c67-bt" program

(* Near-miss: condition names are untouched. *)
let t_condname_ok _ =
  let source =
    cardano_program ~contract:"C67-COND"
      ~ws:(ws_working ^ ws_condname)
      ~stmts:(if_wrap "WS-COND")
  in
  let program = parse_source ~filename:"c67-cond.cabol" source in
  assert_valid ~label:"c67-cond" program;
  assert_lowers ~label:"c67-cond" program

(* Near-miss: a LINKAGE side is run-time Data, never a DEFINITE mismatch. *)
let t_linkage_compare_ok _ =
  let source =
    cardano_program_linkage ~linkage:linkage_num ~contract:"C67-LINKOK" ~ws:ws_working
      ~stmts:(if_wrap "LINK-N > TRUE")
  in
  let program = parse_source ~filename:"c67-linkok.cabol" source in
  assert_valid ~label:"c67-linkok" program;
  assert_lowers ~label:"c67-linkok" program

(* Near-miss: UTXO vs LINKAGE Data keeps today's behavior. *)
let t_utxo_linkage_ok _ =
  let source =
    cardano_program_linkage ~linkage:linkage_utxo
      ~contract:"C67-UTXLINK" ~ws:ws_working
      ~stmts:(if_wrap "CURRENT-SPENDING-UTXO = LINK-UTXO")
  in
  let program = parse_source ~filename:"c67-utxlink.cabol" source in
  assert_valid ~label:"c67-utxlink" program;
  assert_lowers ~label:"c67-utxlink" program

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
    cardano_program ~contract:"C67-CLI" ~ws:ws_working
      ~stmts:(if_wrap "WS-N > TRUE")
  in
  let idx = index_after source 0 "TRUE" in
  let line, col = line_col_of source idx in
  (* D4 (user decision 2026-10-27): the CLI prints 1-based columns. *)
  let expected =
    Printf.sprintf
      ":%d:%d: error: [CBL-67] cannot compare numeric WS-N (PIC 9(4)) with \
       Bool TRUE"
      line (col + 1)
  in
  List.iter
    (fun level ->
      let status, _, err = run_cli_compile ~label:"c67-cli" ~level source in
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
      ( "C67-CLI-ORD",
        cardano_program ~contract:"C67-CLI-ORD" ~ws:ws_working
          ~stmts:(if_wrap "WS-N > 1") );
      ( "C67-CLI-UTXEQ",
        cardano_program ~contract:"C67-CLI-UTXEQ" ~ws:ws_working
          ~stmts:(if_wrap "CURRENT-SPENDING-UTXO = CURRENT-SPENDING-UTXO") );
      ( "C67-CLI-UTXLINK",
        cardano_program_linkage ~linkage:linkage_utxo
          ~contract:"C67-CLI-UTXLINK" ~ws:ws_working
          ~stmts:(if_wrap "CURRENT-SPENDING-UTXO = LINK-UTXO") );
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

(* pluc evaluation: the numeric-ordering near-miss evaluates (no
   builtin type mismatch) at -O0 and -O1, as the base build did. *)
let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith "reg_CBL67bu requires pluc on PATH; refusing to pass without it"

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

let t_ordering_evaluates _ =
  require_pluc ();
  let source =
    cardano_program ~contract:"C67-EVAL" ~ws:ws_working
      ~stmts:(if_wrap "WS-N > 1")
  in
  List.iter
    (fun level ->
      let compile_status, path, err = run_cli_compile ~label:"c67-eval" ~level source in
      assert_bool
        (Printf.sprintf "compiles at -O%s, got:\n%s" level err)
        (compile_status = 0);
      let uplc = path ^ ".uplc" in
      let out_path = Filename.temp_file "c67-eval" ".out" in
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

(* LSP route: one CBL-67 diagnostic with a 0-based range (D4 does not
   move LSP ranges); the message carries the hint. *)
let t_lsp_bool _ =
  let source =
    cardano_program ~contract:"C67-LSPB" ~ws:ws_working
      ~stmts:(if_wrap "WS-N > TRUE")
  in
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename:"c67-lspb.cabol" source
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
  let idx = index_after source 0 "TRUE" in
  let line, col = line_col_of source idx in
  assert_equal
    "cannot compare numeric WS-N (PIC 9(4)) with Bool TRUE\nhint: compare two \
     numbers or two Bools"
    diagnostic.message ~msg:"LSP CBL-67 message";
  assert_equal (line - 1) diagnostic.range.start.line
    ~msg:"LSP range start line";
  assert_equal col diagnostic.range.start.character
    ~msg:"LSP range start character";
  assert_equal ~printer:string_of_int (line - 1) diagnostic.range.end_.line
    ~msg:"LSP range end line";
  assert_equal ~printer:string_of_int
    (col + 4) diagnostic.range.end_.character
    ~msg:"LSP range end character"

let t_lsp_utxo _ =
  let source =
    cardano_program ~contract:"C67-LSPU" ~ws:ws_working
      ~stmts:(if_wrap "CURRENT-SPENDING-UTXO = 1")
  in
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename:"c67-lspu.cabol" source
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
  let idx = index_after source 0 "CURRENT-SPENDING-UTXO" in
  let line, col = line_col_of source idx in
  assert_equal
    "cannot compare a UTXO reference CURRENT-SPENDING-UTXO with numeric 1\nhint: \
     compare two UTXO references or two non-UTXO values"
    diagnostic.message ~msg:"LSP CBL-67 message";
  assert_equal (line - 1) diagnostic.range.start.line
    ~msg:"LSP range start line";
  assert_equal col diagnostic.range.start.character
    ~msg:"LSP range start character";
  assert_equal ~printer:string_of_int (line - 1) diagnostic.range.end_.line
    ~msg:"LSP range end line";
  assert_equal ~printer:string_of_int
    (col + String.length "CURRENT-SPENDING-UTXO")
    diagnostic.range.end_.character
    ~msg:"LSP range end character"

(* Midnight target: the gate is Cardano-only (same gate as CBL-57) — the
   P6 shape still lowers without a CBL-67 refusal. Validation is
   skipped: the Midnight surface has its own validation rules. *)
let t_midnight _ =
  let source =
    midnight_program ~contract:"C67-MIDNIGHT" ~ws:ws_working
      ~stmts:(if_wrap "CURRENT-SPENDING-UTXO = 1")
  in
  let program = parse_source ~filename:"c67-midnight.cabol" source in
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
        (Printf.sprintf "Midnight program must not refuse CBL-67, got: %s" err)

let suite =
  "cbl67_bool_utxo_compare" >::: [
    "P4 Bool FUNCTION vs number refused" >:: t_p4_boolfn_vs_number;
    "P5 number vs TRUE refused" >:: t_p5_number_vs_true;
    "P6 UTXO vs number refused" >:: t_p6_utxo_vs_number;
    "UTXO vs alphanumeric refused" >:: t_utxo_vs_alpha;
    "Bool vs alphanumeric refused" >:: t_bool_vs_alpha;
    "= spellings refused" >:: t_operator_eq_spellings;
    "IS NOT EQUAL TO refused" >:: t_operator_not_equal;
    "ordering operators refused" >:: t_ordering_operators;
    "AND position refused" >:: t_and_position;
    "OR position refused" >:: t_or_position;
    "PERFORM UNTIL position refused" >:: t_until_position;
    "EVALUATE THRU pair refused" >:: t_evaluate_thru;
    "reversed operands refused" >:: t_reversed_operands;
    "numeric ordering still lowers" >:: t_ordering_ok;
    "UTXO = UTXO still lowers" >:: t_utxo_utxo_ok;
    "Bool FUNCTION = TRUE still lowers" >:: t_boolfn_true_ok;
    "condition name still lowers" >:: t_condname_ok;
    "LINKAGE comparison still lowers" >:: t_linkage_compare_ok;
    "UTXO = LINKAGE still lowers" >:: t_utxo_linkage_ok;
    "numeric ordering near-miss evaluates with pluc" >:: t_ordering_evaluates;
    "CLI exact line at -O0 and -O1" >:: t_cli_exact;
    "CLI near-misses compile at -O0 and -O1" >:: t_cli_nearmiss_levels;
    "LSP Bool range" >:: t_lsp_bool;
    "LSP UTXO range" >:: t_lsp_utxo;
    "Midnight target has no CBL-67" >:: t_midnight;
  ]

let () = run_test_tt_main suite
