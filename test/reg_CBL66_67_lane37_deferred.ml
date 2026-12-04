(** reg_CBL66_67_lane37_deferred — reviewer F1/F2/F3 inputs, decided in
    lane 36 round 4 (controller decisions fecheck-r4 2/3/4).

    Round 3 left every test below skipped until lane 37 landed the
    shared WS-read classifier. Round 4 merged lane 37 head 64f77b11d
    and swapped this lane's seam onto it
    ([operand_runtime_kind] + [resolve_operand_decl] in
    src/cps/transform_expr.ml), so every test is now required and pins
    the exact decided outcome at value level:

    - refusal tests pin the diagnostic CODE and the operand span
      (0-based stored column), never message text;
    - base-behavior tests assert lowering succeeds; the matching pluc
      evaluation equality with MAIN (main 618f03406) is evidenced in
      the round-4 report (all six lowering cases are uplc
      byte-identical with MAIN).

    Decided rules behind each verdict:

    - F1 redefines rows: lane 37 answers [`Unknown] for the REDEFINES
      alias read, so CBL-67 stays lenient (KUnknown = base behavior).
    - F1 bool-var: the COMPUTE of a Bool FUNCTION result rebinds N, so
      the operand is not proven non-Bool and CBL-66 stays lenient; the
      companion [t_f1_bool_var_plain] pins that the same read without
      the COMPUTE is a proven-KInt CBL-66 refusal.
    - F1 pic9-value: lane 37's CBL-76 (numeric item with an
      alphanumeric VALUE) claims the input at the VALUE first, so this
      lane never sees it (precedence: an already-refused operand is
      not re-refused).
    - F2 duplicate: the shared resolution selects G2's PIC X(3), both
      sides agree, no refusal; the display PIC in the missed row below
      (PIC 9(3)) proves the qualifier is honored.
    - F2 missed: G2's N is proven KInt against a KBytes literal, so
      CBL-67 fires (a MAIN run-time fault becomes a decided refusal;
      listed for the controller in the round-4 report).
    - F3 PIC-less rows: a PIC-less VALUE 1 proves nothing (KUnknown =
      base behavior, run-time fault preserved); a PIC-less VALUE "a"
      proves KBytes, so CBL-67 fires against the KInt literal.
    - F3 condition-name-mixed: lane 37's CBL-76 owns the 88 VALUE
      (code only; the site is lane 37's to choose). *)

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

(* Lower [program]; expect a refusal with diagnostic [code] located at
   [needle] (plus [needle_offset]), searching at/after [from]. The
   message text is lane 37's. *)
let assert_refused_code_at ~label ~needle ?(needle_offset = 0) ?(from = 0)
    ~code source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  let idx = index_after source from needle + needle_offset in
  let expected_line, expected_col = line_col_of source idx in
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure (label ^ ": expected a refusal, lowered")
  | Some (Cabol_cps.Transform_error.StringRule (loc, got_code, _)) ->
      assert_equal ~msg:(label ^ ": diagnostic code") code got_code;
      assert_equal ~printer:string_of_int expected_line
        loc.Cabol_common.Ast.line_start ~msg:(label ^ ": error line");
      assert_equal ~printer:string_of_int expected_col
        loc.Cabol_common.Ast.col_start ~msg:(label ^ ": error column")
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected code %s, got: %s" label code
           (Cabol_cps.Transform_error.to_string err))

(* Lower [program]; expect a refusal with diagnostic [code] anywhere.
   For CBL-76 the refusal site is lane 37's to choose. *)
let assert_refused_code ~label ~code source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure (label ^ ": expected a refusal, lowered")
  | Some (Cabol_cps.Transform_error.StringRule (_, got_code, _)) ->
      assert_equal ~msg:(label ^ ": diagnostic code") code got_code
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected code %s, got: %s" label code
           (Cabol_cps.Transform_error.to_string err))

let if_else body =
  "           IF " ^ body ^ "\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"

(* F1: a PIC 9 REDEFINES alias over PIC X bytes compares against the
   alphanumeric literal — the alias read is unproven (KUnknown), so
   CBL-67 stays lenient and the program lowers (uplc byte-identical
   with MAIN, pluc eval exit 0). *)
let t_f1_pic9_redefines _ =
  assert_lowers ~label:"f1-pic9-redefines"
    (parse_source ~filename:"f1-pic9-redefines.cabol"
       (cardano_program ~contract:"F1-REDEF"
          ~ws:
            "       01 X PIC X(3) VALUE \"A,B\".\n       01 N REDEFINES X PIC \
             9(3).\n"
          ~stmts:(if_else "N = \"A,B\"")))

(* F1: a subordinate field of a REDEFINES group — same unproven-alias
   rule, lowers (uplc byte-identical with MAIN, pluc eval exit 0). *)
let t_f1_group_redefines _ =
  assert_lowers ~label:"f1-group-redefines"
    (parse_source ~filename:"f1-group-redefines.cabol"
       (cardano_program ~contract:"F1-GROUP"
          ~ws:
            "       01 X PIC X(3) VALUE \"A,B\".\n       01 G REDEFINES X.\n  \
             \     05 N PIC 9(3).\n"
          ~stmts:(if_else "N = \"A,B\"")))

(* F1: COMPUTE of a Bool FUNCTION result, then `IF N = TRUE` — the
   COMPUTE rebinds N to a Bool, so the operand is not proven non-Bool
   and CBL-66 stays lenient; lowers (uplc byte-identical with MAIN,
   pluc eval exit 0). *)
let t_f1_bool_var _ =
  let source =
    cardano_program ~contract:"F1-BOOLVAR"
      ~ws:"       01 N PIC 9 VALUE 0.\n"
      ~stmts:
        "           COMPUTE N = FUNCTION EQUALS-BYTES(\"a\", \"a\").\n           IF N \
         = TRUE\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"
  in
  let program = parse_source ~filename:"f1-bool-var.cabol" source in
  assert_valid ~label:"f1-bool-var" program;
  assert_lowers ~label:"f1-bool-var" program

(* F1 companion: the same `IF N = TRUE` read with no COMPUTE — N is
   proven KInt (PIC 9), so CBL-66 fires at N. This pins the
   proven-kind leg that [t_f1_bool_var]'s leniency relies on. *)
let t_f1_bool_var_plain _ =
  assert_refused_code_at ~label:"f1-bool-var-plain" ~needle:"N = TRUE"
    ~code:"CBL-66"
    (cardano_program ~contract:"F1-BOOLPLAIN"
       ~ws:"       01 N PIC 9 VALUE 0.\n" ~stmts:(if_else "N = TRUE"))

(* F1: a direct PIC 9(3) item holding "A,B" — lane 37's CBL-76 claims
   the alphanumeric VALUE first (precedence: an already-refused
   operand is not re-refused), so this lane never sees the
   comparison. *)
let t_f1_pic9_value _ =
  assert_refused_code ~label:"f1-pic9-value" ~code:"CBL-76"
    (cardano_program ~contract:"F1-VALUE"
       ~ws:"       01 N PIC 9(3) VALUE \"A,B\".\n"
       ~stmts:(if_else "N = \"A,B\""))

(* F2: `IF N OF G2 = "A,B"` with numeric G1.N and alphanumeric G2.N —
   the shared resolution selects G2's PIC X(3), both sides agree, no
   refusal (uplc byte-identical with MAIN, pluc eval exit 0). *)
let t_f2_qualified_duplicate _ =
  assert_lowers ~label:"f2-qualified-duplicate"
    (parse_source ~filename:"f2-qualified-duplicate.cabol"
       (cardano_program ~contract:"F2-DUP"
          ~ws:
            "       01 G1.\n       05 N PIC 9(3) VALUE 123.\n       01 G2.\n  \
             \     05 N PIC X(3) VALUE \"A,B\".\n"
          ~stmts:(if_else "N OF G2 = \"A,B\"")))

(* F2 reversed: `IF N OF G2 = "A,B"` with alphanumeric G1.N and numeric
   G2.N — the qualifier selects G2's numeric PIC, so CBL-67 fires at
   the literal (string-literal spans anchor at the closing quote,
   hence offset 4) naming G2's declaration. MAIN compiles this and
   faults at run time (pluc exit 6); the proven-kind rule turns it
   into a decided refusal. *)
let t_f2_qualified_missed _ =
  let source =
    cardano_program ~contract:"F2-MISSED"
      ~ws:
        "       01 G1.\n       05 N PIC X(3) VALUE \"A,B\".\n       01 G2.\n  \
         \     05 N PIC 9(3) VALUE 123.\n"
      ~stmts:(if_else "N OF G2 = \"A,B\"")
  in
  (* G1.N's own VALUE holds an earlier "A,B"; anchor the needle in the
     statement. *)
  let from = index_after source 0 "MAIN-LOGIC.\n" in
  assert_refused_code_at ~label:"f2-qualified-missed" ~needle:"\"A,B\""
    ~needle_offset:4 ~from ~code:"CBL-67" source

(* F3 PIC-less: `01 N VALUE 1.` (no PIC) + `IF N = TRUE` — the VALUE 1
   proves nothing (KUnknown), so CBL-66 stays lenient and the program
   lowers with MAIN's run-time fault preserved (uplc byte-identical
   with MAIN, pluc eval exit 6). *)
let t_f3_unknown_bool _ =
  assert_lowers ~label:"f3-unknown-bool"
    (parse_source ~filename:"f3-unknown-bool.cabol"
       (cardano_program ~contract:"F3-UBOOL" ~ws:"       01 N VALUE 1.\n"
          ~stmts:(if_else "N = TRUE")))

(* F3 PIC-less: `01 N VALUE 1.` + `IF N = "a"` — same unproven rule on
   the CBL-67 side (KUnknown vs KBytes literal stays lenient); lowers
   with MAIN's run-time fault preserved (uplc byte-identical with
   MAIN, pluc eval exit 6). *)
let t_f3_unknown_int _ =
  assert_lowers ~label:"f3-unknown-int"
    (parse_source ~filename:"f3-unknown-int.cabol"
       (cardano_program ~contract:"F3-UINT" ~ws:"       01 N VALUE 1.\n"
          ~stmts:(if_else "N = \"a\"")))

(* F3 PIC-less: `01 X VALUE "a".` + `IF X = 1` — the alphanumeric VALUE
   proves KBytes while the literal is KInt, so CBL-67 fires at the
   alphanumeric side (X, on the left). MAIN compiles this and faults
   at run time (pluc exit 6); the proven-kind rule turns it into a
   decided refusal. *)
let t_f3_unknown_bytes _ =
  assert_refused_code_at ~label:"f3-unknown-bytes" ~needle:"X = 1"
    ~code:"CBL-67"
    (cardano_program ~contract:"F3-UBYTES" ~ws:"       01 X VALUE \"a\".\n"
       ~stmts:(if_else "X = 1"))

(* F3 88-under-PIC-9: `01 N PIC 9 VALUE 1. 88 MATCHED VALUE "a".` +
   `IF MATCHED` — lane 37's CBL-76 owns the non-numeric 88 VALUE
   (user decision: a numeric item cannot have a non-numeric VALUE).
   Code only: the refusal site is lane 37's to choose. *)
let t_f3_condition_name_mixed _ =
  assert_refused_code ~label:"f3-condition-name-mixed" ~code:"CBL-76"
    (cardano_program ~contract:"F3-CONDMIX"
       ~ws:"       01 N PIC 9 VALUE 1.\n       88 MATCHED VALUE \"a\".\n"
       ~stmts:
         "           IF MATCHED\n               ACCEPT\n           ELSE\n               \
          ACCEPT\n           END-IF.\n")

let suite =
  "cbl66_67_lane37_deferred" >::: [
    "F1 PIC 9 REDEFINES alias lowers" >:: t_f1_pic9_redefines;
    "F1 REDEFINES group field lowers" >:: t_f1_group_redefines;
    "F1 COMPUTE Bool then = TRUE lowers" >:: t_f1_bool_var;
    "F1 plain PIC 9 = TRUE is CBL-66" >:: t_f1_bool_var_plain;
    "F1 PIC 9 VALUE alphanumeric is CBL-76" >:: t_f1_pic9_value;
    "F2 qualified duplicate lowers" >:: t_f2_qualified_duplicate;
    "F2 qualified missed is CBL-67" >:: t_f2_qualified_missed;
    "F3 PIC-less = TRUE lowers" >:: t_f3_unknown_bool;
    "F3 PIC-less = alphanumeric lowers" >:: t_f3_unknown_int;
    "F3 PIC-less alphanumeric = 1 is CBL-67" >:: t_f3_unknown_bytes;
    "F3 88 alphanumeric under PIC 9 is CBL-76" >:: t_f3_condition_name_mixed;
  ]

let () = run_test_tt_main suite
