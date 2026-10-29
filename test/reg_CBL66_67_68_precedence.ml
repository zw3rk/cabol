(** reg_CBL66_67_68_precedence — lane 36 round 4 (controller
    decision fecheck-r4 6): a CBL-66/67/68 refusal never fires on an
    operand lane 29 (CBL-62) or lane 37 (CBL-69..73, CBL-76) already
    refuses.

    Precedence statement: lowering-time refusals always surface
    before the lane-36 comparison-kind checks. Concretely:
    - CBL-76 fires during WORKING-STORAGE processing, before any
      statement lowers;
    - CBL-62 (tables) and CBL-69..73 (STRING/UNSTRING/LENGTH reads)
      fire while the comparison operands lower;
    - CBL-66 checks the `= TRUE` operand only after it lowers, and
      CBL-67 checks a comparison only after both sides lower
      (src/cps/transform_expr.ml, transform_condition);
    - CBL-68 only fires for a (KBytes, known-PIC) destination, so it
      stays silent on every CBL-62 table shape (KList) and every
      unproven (KUnknown) read.
    A CBL-66/67/68 diagnostic therefore never preempts an operand
    lane 29 or lane 37 already refuses.

    Each test below pins the winning CODE (plus the operand span for
    the reordered checks). The CBL-67 x CBL-76 pair is pinned by
    F1-pic9-value in reg_CBL66_67_lane37_deferred (CBL-76 wins); the
    remaining constructible pairs are pinned here. Pairs with no
    shared operand are documented, not tested: CBL-68 needs a literal
    MOVE source while CBL-69..73 govern statement-operand reads
    (disjoint); CBL-66 needs a Bool-condition position and CBL-67 a
    comparison while CBL-69/70/72/73 govern STRING/UNSTRING/LENGTH
    positions (disjoint; CBL-73 governs STRING sources only);
    a bare `IF TBL` parses as an 88 condition name and never reaches
    classification; a bare `IF LENGTH OF GRP` is a syntax error. *)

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

let parse_valid ~label ~filename source =
  let program =
    match Cabol_parser.Parse.parse_string ~filename source with
    | Ok program -> program
    | Error err ->
        assert_failure
          (Printf.sprintf "%s: test program must parse: %s" label
             (Cabol_parser.Parse.format_error err))
  in
  (match Cabol_validation.Validator.validate_program program with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s: expected clean validation, got: %s" label
           (String.concat "; "
              (List.map Cabol_validation.Validator.format_validation_error
                 errors))));
  program

(* Lower [source]; expect a refusal with diagnostic [code] located at
   [needle] (plus [needle_offset]). CBL-62 raises the [Located]
   variant (code embedded in the message); the rest raise
   [StringRule]. *)
let assert_refused_code_at ~label ~needle ?(needle_offset = 0) ~code source =
  let program = parse_valid ~label ~filename:(label ^ ".cabol") source in
  let idx = index_after source 0 needle + needle_offset in
  let expected_line, expected_col = line_col_of source idx in
  let check_loc loc =
    assert_equal ~printer:string_of_int expected_line
      loc.Cabol_common.Ast.line_start ~msg:(label ^ ": error line");
    assert_equal ~printer:string_of_int expected_col
      loc.Cabol_common.Ast.col_start ~msg:(label ^ ": error column")
  in
  let contains sub s =
    let n = String.length sub in
    let rec go i =
      i + n <= String.length s
      && (String.sub s i n = sub || go (i + 1))
    in
    go 0
  in
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> assert_failure (label ^ ": expected a refusal, lowered")
  | Some (Cabol_cps.Transform_error.StringRule (loc, got_code, _)) ->
      assert_equal ~msg:(label ^ ": diagnostic code") code got_code;
      check_loc loc
  | Some (Cabol_cps.Transform_error.Located (Some loc, msg))
    when contains ("[" ^ code ^ "]") msg ->
      check_loc loc
  | Some err ->
      assert_failure
        (Printf.sprintf "%s: expected code %s, got: %s" label code
           (Cabol_cps.Transform_error.to_string err))

let if_else body =
  "           IF " ^ body ^ "\n               ACCEPT\n           ELSE\n               ACCEPT\n           END-IF.\n"

let table_ws = "       01 TBL PIC X(2) OCCURS 3 TIMES.\n"

let group_ws =
  "       01 GRP.\n          05 A PIC X(3) VALUE \"ABC\".\n          05 B PIC 9(3) VALUE 42.\n"

let group_table_ws =
  "       01 GRP.\n          05 A PIC X(3) VALUE \"ABC\".\n          05 T PIC X(2) OCCURS 2 TIMES.\n"

(* CBL-66 x CBL-62: `IF TBL = TRUE` — the unsubscripted table read is
   CBL-62's; CBL-66 ("table expression") must not preempt it. *)
let t66_cbl62_table_bool _ =
  assert_refused_code_at ~label:"prec-66-62-bool" ~needle:"TBL = TRUE"
    ~code:"CBL-62"
    (cardano_program ~contract:"PREC-66-62" ~ws:table_ws
       ~stmts:(if_else "TBL = TRUE"))

(* CBL-67 x CBL-62: `IF TBL = "AB"` — KList is never refused as
   Int/Bytes, so CBL-62 owns the unsubscripted read. *)
let t67_cbl62_table_compare _ =
  assert_refused_code_at ~label:"prec-67-62-cmp" ~needle:"TBL = \"AB\""
    ~code:"CBL-62"
    (cardano_program ~contract:"PREC-67-62" ~ws:table_ws
       ~stmts:(if_else "TBL = \"AB\""))

(* CBL-68 x CBL-62: `MOVE "AB" TO TBL` — the table destination is
   KList, so CBL-68 stays silent and CBL-62 owns the element write. *)
let t68_cbl62_table_dest _ =
  assert_refused_code_at ~label:"prec-68-62-dest" ~needle:"TO TBL"
    ~needle_offset:3 ~code:"CBL-62"
    (cardano_program ~contract:"PREC-68-62" ~ws:table_ws
       ~stmts:"           MOVE \"AB\" TO TBL.\n")

(* CBL-68 x CBL-62: `MOVE "AB" TO GRP` where GRP contains a table
   field — CBL-68 stays silent (unproven group read) and CBL-62 owns
   the subscript-less group move. *)
let t68_cbl62_group_table_dest _ =
  assert_refused_code_at ~label:"prec-68-62-grp" ~needle:"TO GRP"
    ~needle_offset:3 ~code:"CBL-62"
    (cardano_program ~contract:"PREC-68-62-G" ~ws:group_table_ws
       ~stmts:"           MOVE \"AB\" TO GRP.\n")

(* CBL-67 x CBL-71: `IF LENGTH OF GRP = "a"` — the group LENGTH is
   CBL-71's; the KInt-vs-KBytes CBL-67 must not preempt it. *)
let t67_cbl71_group_length _ =
  assert_refused_code_at ~label:"prec-67-71-len" ~needle:"LENGTH OF GRP"
    ~code:"CBL-71"
    (cardano_program ~contract:"PREC-67-71" ~ws:group_ws
       ~stmts:(if_else "LENGTH OF GRP = \"a\""))

(* CBL-66 x CBL-71: `IF LENGTH OF GRP = TRUE` — same precedence on
   the `= TRUE` leg: the group LENGTH refusal wins. *)
let t66_cbl71_group_length_bool _ =
  assert_refused_code_at ~label:"prec-66-71-len" ~needle:"LENGTH OF GRP"
    ~code:"CBL-71"
    (cardano_program ~contract:"PREC-66-71" ~ws:group_ws
       ~stmts:(if_else "LENGTH OF GRP = TRUE"))

(* CBL-66 x CBL-76: `01 N PIC 9 VALUE "A"` + `IF N = TRUE` — CBL-76
   fires during WS processing, before any statement lowers. (String-
   backed sources fall back to the item-name span: CBL-76 re-reads
   the VALUE literal from the source file, which does not exist
   here.) *)
let t66_cbl76_value _ =
  assert_refused_code_at ~label:"prec-66-76-val" ~needle:"N PIC 9"
    ~code:"CBL-76"
    (cardano_program ~contract:"PREC-66-76"
       ~ws:"       01 N PIC 9 VALUE \"A\".\n" ~stmts:(if_else "N = TRUE"))

let suite =
  "cbl66_67_68_precedence" >::: [
    "CBL-66 yields to CBL-62 on table = TRUE" >:: t66_cbl62_table_bool;
    "CBL-67 yields to CBL-62 on table compare" >:: t67_cbl62_table_compare;
    "CBL-68 yields to CBL-62 on table dest" >:: t68_cbl62_table_dest;
    "CBL-68 yields to CBL-62 on group-table dest"
    >:: t68_cbl62_group_table_dest;
    "CBL-67 yields to CBL-71 on group length" >:: t67_cbl71_group_length;
    "CBL-66 yields to CBL-71 on group length = TRUE"
    >:: t66_cbl71_group_length_bool;
    "CBL-66 yields to CBL-76 on alphanumeric VALUE"
    >:: t66_cbl76_value;
  ]

let () = run_test_tt_main suite
