(** reg_CBL66_67_lane37_deferred — reviewer F1/F2/F3 inputs deferred to
    lane 37 (controller decision 2026-10-27 R3).

    Independent review round 1 found one design fault behind F1, F2 and
    F3's PIC-less rows: CBL-66/67 classify by the item's declaration
    instead of the binding the read uses. Lane 37 now owns ONE shared
    WS-read resolution and run-time representation classifier; the next
    round swaps this lane's [operand_runtime_kind] body for it. The F3
    88-under-PIC-9 row is lane 37's new CBL-76 (numeric item with a
    non-numeric VALUE), also not implemented here.

    Every test below asserts the DESIRED end state and is skipped until
    lane 37 lands: OUnit2 has no green expected-failure ([todo] counts
    as failure), so [skip_if] with the blocker named is the honest
    marker. The next round activates ("flips") them — including exact
    messages and locations, which lane 37 owns. Refusal tests pin the
    diagnostic CODE and the operand span only, never message text. *)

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
   [needle] (plus [needle_offset]). The message text is lane 37's. *)
let assert_refused_code_at ~label ~needle ?(needle_offset = 0) ~code source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  let idx = index_after source 0 needle + needle_offset in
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

let lane37_skip label =
  skip_if true
    (label
   ^ ": expected-to-fail until lane 37 lands the shared WS-read \
      classifier (controller decision 2026-10-27 R3); this test \
      documents the desired end state")

let if_else body =
  "           IF " ^ body ^ "\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"

(* F1: a PIC 9 REDEFINES alias over PIC X bytes compares against the
   alphanumeric literal — the bytes read are "A,B" (base returns 7). *)
let t_f1_pic9_redefines _ =
  lane37_skip "f1-pic9-redefines";
  assert_lowers ~label:"f1-pic9-redefines"
    (parse_source ~filename:"f1-pic9-redefines.cabol"
       (cardano_program ~contract:"F1-REDEF"
          ~ws:
            "       01 X PIC X(3) VALUE \"A,B\".\n       01 N REDEFINES X PIC \
             9(3).\n"
          ~stmts:(if_else "N = \"A,B\"")))

(* F1: a subordinate field of a REDEFINES group. *)
let t_f1_group_redefines _ =
  lane37_skip "f1-group-redefines";
  assert_lowers ~label:"f1-group-redefines"
    (parse_source ~filename:"f1-group-redefines.cabol"
       (cardano_program ~contract:"F1-GROUP"
          ~ws:
            "       01 X PIC X(3) VALUE \"A,B\".\n       01 G REDEFINES X.\n  \
             \     05 N PIC 9(3).\n"
          ~stmts:(if_else "N = \"A,B\"")))

(* F1: COMPUTE of a Bool FUNCTION result, then `IF N = TRUE` — the
   binding the read uses holds a Bool (base returns 7). *)
let t_f1_bool_var _ =
  lane37_skip "f1-bool-var";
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

(* F1: a direct PIC 9(3) item holding "A,B". Base returns 7. NOTE: lane
   37 also owns CBL-76 (a numeric item cannot have a non-numeric
   VALUE), which may claim this input at the VALUE first — the next
   round decides between the two end states. *)
let t_f1_pic9_value _ =
  lane37_skip "f1-pic9-value";
  assert_lowers ~label:"f1-pic9-value"
    (parse_source ~filename:"f1-pic9-value.cabol"
       (cardano_program ~contract:"F1-VALUE"
          ~ws:"       01 N PIC 9(3) VALUE \"A,B\".\n"
          ~stmts:(if_else "N = \"A,B\"")))

(* F2: `IF N OF G2 = "A,B"` with numeric G1.N and alphanumeric G2.N —
   the qualifier selects G2's PIC (base returns 7). *)
let t_f2_qualified_duplicate _ =
  lane37_skip "f2-qualified-duplicate";
  assert_lowers ~label:"f2-qualified-duplicate"
    (parse_source ~filename:"f2-qualified-duplicate.cabol"
       (cardano_program ~contract:"F2-DUP"
          ~ws:
            "       01 G1.\n       05 N PIC 9(3) VALUE 123.\n       01 G2.\n  \
             \     05 N PIC X(3) VALUE \"A,B\".\n"
          ~stmts:(if_else "N OF G2 = \"A,B\"")))

(* F2 reversed: `IF N OF G2 = "A,B"` with alphanumeric G1.N and numeric
   G2.N — the qualifier selects G2's numeric PIC, so CBL-67 must fire
   (base wrongly lowers and pluc exits 6). String-literal operand
   spans start at the closing quote (see reg_CBL67), hence offset 2. *)
let t_f2_qualified_missed _ =
  lane37_skip "f2-qualified-missed";
  assert_refused_code_at ~label:"f2-qualified-missed" ~needle:"\"A,B\""
    ~needle_offset:2 ~code:"CBL-67"
    (cardano_program ~contract:"F2-MISSED"
       ~ws:
         "       01 G1.\n       05 N PIC X(3) VALUE \"A,B\".\n       01 G2.\n  \
          \     05 N PIC 9(3) VALUE 123.\n"
       ~stmts:(if_else "N OF G2 = \"A,B\""))

(* F3 PIC-less: `01 N VALUE 1.` (no PIC) + `IF N = TRUE` — the binding
   holds an integer, so CBL-66 must fire. *)
let t_f3_unknown_bool _ =
  lane37_skip "f3-unknown-bool";
  assert_refused_code_at ~label:"f3-unknown-bool" ~needle:"N = TRUE"
    ~code:"CBL-66"
    (cardano_program ~contract:"F3-UBOOL" ~ws:"       01 N VALUE 1.\n"
       ~stmts:(if_else "N = TRUE"))

(* F3 PIC-less: `01 N VALUE 1.` + `IF N = "a"` — CBL-67 must fire. *)
let t_f3_unknown_int _ =
  lane37_skip "f3-unknown-int";
  assert_refused_code_at ~label:"f3-unknown-int" ~needle:"\"a\""
    ~needle_offset:2 ~code:"CBL-67"
    (cardano_program ~contract:"F3-UINT" ~ws:"       01 N VALUE 1.\n"
       ~stmts:(if_else "N = \"a\""))

(* F3 PIC-less: `01 X VALUE "a".` + `IF X = 1` — CBL-67 must fire at
   the alphanumeric side (X, on the left). *)
let t_f3_unknown_bytes _ =
  lane37_skip "f3-unknown-bytes";
  assert_refused_code_at ~label:"f3-unknown-bytes" ~needle:"X = 1"
    ~code:"CBL-67"
    (cardano_program ~contract:"F3-UBYTES" ~ws:"       01 X VALUE \"a\".\n"
       ~stmts:(if_else "X = 1"))

(* F3 88-under-PIC-9: `01 N PIC 9 VALUE 1. 88 MATCHED VALUE "a".` +
   `IF MATCHED` — assigned to lane 37's new CBL-76 (user decision: a
   numeric item cannot have a non-numeric VALUE). Code only: the
   refusal site is lane 37's to choose. *)
let t_f3_condition_name_mixed _ =
  skip_if true
    "f3-condition-name-mixed: expected-to-fail until lane 37 lands CBL-76 \
     (controller decision 2026-10-27 R3)";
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
    "F1 PIC 9 VALUE alphanumeric lowers" >:: t_f1_pic9_value;
    "F2 qualified duplicate lowers" >:: t_f2_qualified_duplicate;
    "F2 qualified missed is CBL-67" >:: t_f2_qualified_missed;
    "F3 PIC-less = TRUE is CBL-66" >:: t_f3_unknown_bool;
    "F3 PIC-less = alphanumeric is CBL-67" >:: t_f3_unknown_int;
    "F3 PIC-less alphanumeric = 1 is CBL-67" >:: t_f3_unknown_bytes;
    "F3 88 alphanumeric under PIC 9 is CBL-76" >:: t_f3_condition_name_mixed;
  ]

let () = run_test_tt_main suite
