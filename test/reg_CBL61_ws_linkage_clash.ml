(** reg_CBL61 — user decision 2026-10-25: a data name declared in
    both WORKING-STORAGE and LINKAGE is a located COMPILE ERROR
    (CBL-61) on the Cardano target. Either section alone resolves an
    unqualified name, but the two resolutions disagree (plain reads
    resolve LINKAGE-first while the WS-only lookup resolves WS-first),
    so the name is ambiguous. The check runs on declarations, before
    lowering, so it fires before any CBL-57 refusal of that name — the
    reviewer's ws_observe / resolution probes (which declare the
    written name in both sections) report CBL-61, not a misleading
    CBL-57.

    Name equality is the compiler's own case-insensitive comparison.
    Only data-description names count, at any level including LINKAGE
    01 record names; level-88 condition names are not data names, and
    FILLER (any case) is excluded. One diagnostic per clashing name, in
    WORKING-STORAGE source order (the single error carries every clash):
    declarations group by case-insensitive name, so a name declared
    twice in one section still raises exactly one diagnostic (finding
    R5-1). Each is located at its FIRST LINKAGE declaration — always
    the later section, since the grammar fixes the section order —
    spelled as the first WORKING-STORAGE declaration spells it, naming
    every declaration of that name in both sections.

    This file also pins round-3 review findings 4 and 5 at the
    regression level: VARYING counter refusals carry the operand
    location in the followed, last-statement and IF-nested shapes on
    the CLI and LSP routes (finding 4), and identical COPY-expansion
    locations resolve to the right expansion's operand (finding 5).

    Lane 39 (CBL-77, user decision 2026-10-30): a BARE reference to a
    name declared in both sections is refused as CBL-77 at the
    reference — the resolution error precedes the CBL-61 declaration
    check, so a referenced clash reports CBL-77 (at the first bare
    reference in source order), never CBL-61. Declaration-only clashes
    (no reference to the name) still report CBL-61, and qualifying
    every reference does NOT lift the CBL-61 declaration refusal: the
    clash cells below are re-pinned to CBL-77 with qualified variants
    pinning the unchanged CBL-61 declaration error. *)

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

(* D4 (user decision 2026-10-27): printed columns are 1-based; callers
   pass 0-based loc columns. *)
let cbl61_msg name (ws_line, ws_col) (lk_line, lk_col) =
  Printf.sprintf
    "%s is declared in both WORKING-STORAGE (%d:%d) and LINKAGE (%d:%d); \
     rename one (an unqualified %s is ambiguous)."
    name ws_line (ws_col + 1) lk_line (lk_col + 1) name

let linkage_block entries =
  "01 SCRIPT-CONTEXT.\n05 FILLER PIC X(1).\n05 FILLER PIC X(1).\n05 \
   SCRIPT-INFO.\n10 INPUT-DATA.\n" ^ entries

let cardano_program ~contract ~ws ~linkage ~stmts =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. " ^ contract
  ^ ".\nSCRIPT-PURPOSE. SPENDING.\nENVIRONMENT DIVISION.\nCONFIGURATION \
     SECTION.\nCOMPILER-TARGET. CARDANO-UPLC-V3.\nDATA DIVISION.\n"
  ^ "WORKING-STORAGE SECTION.\n" ^ ws ^ "LINKAGE SECTION.\n" ^ linkage
  ^ "PROCEDURE DIVISION.\nMAIN.\n" ^ stmts ^ "END CONTRACT " ^ contract
  ^ ".\n"

let parse_source ~filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: test program must parse: %s" filename
           (Cabol_parser.Parse.format_error err))
  | Ok program -> program

let assert_valid ~label program =
  match Cabol_validation.Validator.validate_program program with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s: expected clean validation, got: %s" label
           (String.concat "; "
              (List.map Cabol_validation.Validator.format_validation_error
                 errors)))

(* Lower [program] and return the CBL-61 refusals: one (location,
   message) pair per clashing name, in WORKING-STORAGE source order. *)
let lower_cbl61_refusals ~label program =
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error
            (Cabol_cps.Transform_error.DuplicateWsLinkage pairs) ->
       Some pairs
          | Cabol_cps.Transform_error.Error err ->
            assert_failure
              (Printf.sprintf "%s: expected CBL-61 refusal, got: %s" label
                 (Cabol_cps.Transform_error.to_string err)))
  with
  | None ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-61 refusal, the program lowered"
           label)
  | Some refusals -> refusals

(* Lower [program] and return the single CBL-61 refusal (location,
   message); the program must clash on exactly one name. *)
let lower_cbl61_refusal ~label program =
  match lower_cbl61_refusals ~label program with
  | [ refusal ] -> refusal
  | pairs ->
      assert_failure
        (Printf.sprintf "%s: expected exactly one CBL-61 refusal, got %d" label
           (List.length pairs))

(* Lower [program] and expect success (used for the allowed-shape
   controls: no CBL-61 and no CBL-57). *)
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

(* Lane 39 (CBL-77, user decision 2026-10-30): lower [program]
   and return the single CBL-77 refusal (location, message); the
   program must name one ambiguous bare reference. *)
let lower_cbl77_refusal ~label program =
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error
            (Cabol_cps.Transform_error.AmbiguousName (loc, message)) ->
       Some (loc, message)
        | Cabol_cps.Transform_error.Error err ->
          assert_failure
            (Printf.sprintf "%s: expected CBL-77 refusal, got: %s" label
               (Cabol_cps.Transform_error.to_string err)))
  with
  | None ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-77 refusal, the program lowered"
           label)
  | Some refusal -> refusal

(* The program's first bare reference to an ambiguous name (at
   [ref_marker], ending at the referenced name) is refused as CBL-77
   with [msg]. *)
let assert_cbl77_refused_at ~label ~ref_marker ~msg source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  let ref_idx =
    index_after source 0 ref_marker + String.length ref_marker - 1
  in
  let expected_line, expected_col = line_col_of source ref_idx in
  let (loc, actual_message) = lower_cbl77_refusal ~label program in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start ~msg:(label ^ ": error line");
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start ~msg:(label ^ ": error column");
  assert_equal msg actual_message ~msg:(label ^ ": error message")

let cbl77_ws_linkage_msg name =
  Printf.sprintf "%s is ambiguous (%s, %s OF INPUT-DATA); qualify it" name
    name name
(* The program must be refused with CBL-61 naming [name], reported at
   its LINKAGE declaration ([lk_marker], ending at the declared name) —
   always the later one, since the grammar fixes WORKING-STORAGE before
   LINKAGE — and naming both the WORKING-STORAGE declaration
   ([ws_marker]) and the LINKAGE one. *)
let assert_cbl61_refused_at ~label ~name ~ws_marker ~lk_marker source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  let ws_idx =
    index_after source 0 ws_marker + String.length ws_marker - 1
  in
  let lk_idx =
    index_after source 0 lk_marker + String.length lk_marker - 1
  in
  let ws_line, ws_col = line_col_of source ws_idx in
  let lk_line, lk_col = line_col_of source lk_idx in
  let expected_line, expected_col = (lk_line, lk_col) in
  let (loc, actual_message) = lower_cbl61_refusal ~label program in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start ~msg:(label ^ ": error line");
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start ~msg:(label ^ ": error column");
  assert_equal
    (cbl61_msg name (ws_line, ws_col) (lk_line, lk_col))
    actual_message ~msg:(label ^ ": error message")

(* WS-first order: the WORKING-STORAGE declaration comes first in the
   file, the LINKAGE declaration is later — the error is at the
   LINKAGE declaration. No write to the name is present: CBL-61 is a
   declaration error. *)
let t_ws_first _ =
  assert_cbl61_refused_at ~label:"cbl61-ws-first" ~name:"N"
    ~ws_marker:"01 N" ~lk_marker:"15 N"
    (cardano_program ~contract:"CBL61-WS-FIRST"
       ~ws:"01 WS-A PIC 9(4) VALUE 0.\n01 N PIC 9(4) VALUE 0.\n"
       ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 M PIC 9(4).\n")
       ~stmts:"    ACCEPT.\n")

(* Nested levels: the clash is between subordinate items of two
   groups. *)
let t_nested _ =
  assert_cbl61_refused_at ~label:"cbl61-nested" ~name:"N"
    ~ws_marker:"05 N" ~lk_marker:"15 N"
    (cardano_program ~contract:"CBL61-NESTED"
       ~ws:"01 WS-GRP.\n   05 N PIC 9(4) VALUE 0.\n   05 WS-X PIC 9(4).\n"
       ~linkage:
         (linkage_block "   15 M PIC 9(4).\n   15 N PIC 9(4).\n")
       ~stmts:"    ACCEPT.\n")

(* Case variants of the same name clash: the compiler's own name
   equality is case-insensitive (COBOL names are), so WS `n` and
   LINKAGE `N` are the same name. The message uses the WORKING-STORAGE
   spelling. *)
let t_case_variant _ =
  assert_cbl61_refused_at ~label:"cbl61-case" ~name:"n" ~ws_marker:"01 n"
    ~lk_marker:"15 N"
    (cardano_program ~contract:"CBL61-CASE"
       ~ws:"01 WS-A PIC 9(4) VALUE 0.\n01 n PIC 9(4) VALUE 0.\n"
       ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 M PIC 9(4).\n")
       ~stmts:"    ACCEPT.\n")

(* 88-level boundary: condition names are not data names. A WS 88 and
   a LINKAGE data item (and vice versa) share a spelling without
   clashing. *)
let t_88_ws _ =
  let source =
    cardano_program ~contract:"CBL61-88-WS"
      ~ws:"01 WS-F PIC 9(4) VALUE 0.\n      88 N VALUE 1.\n"
      ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 M PIC 9(4).\n")
      ~stmts:"    IF N ACCEPT ELSE REJECT END-IF.\n"
  in
  let program = parse_source ~filename:"cbl61-88-ws.cabol" source in
  assert_valid ~label:"cbl61-88-ws" program;
  assert_lowers ~label:"cbl61-88-ws" program

let t_88_linkage _ =
  let source =
    cardano_program ~contract:"CBL61-88-LK"
      ~ws:"01 N PIC 9(4) VALUE 0.\n"
      ~linkage:
        ("01 SCRIPT-CONTEXT.\n05 FILLER PIC X(1).\n05 FILLER PIC \
          X(1).\n05 SCRIPT-INFO.\n10 INPUT-DATA.\n   15 X PIC \
          9(4).\n      88 N VALUE 1.\n")
      ~stmts:"    IF N ACCEPT ELSE REJECT END-IF.\n"
  in
  let program = parse_source ~filename:"cbl61-88-lk.cabol" source in
  assert_valid ~label:"cbl61-88-lk" program;
  assert_lowers ~label:"cbl61-88-lk" program

(* FILLER boundary: FILLER in both sections never clashes (every
   realistic program has FILLERs on both sides). *)
let t_filler _ =
  let source =
    cardano_program ~contract:"CBL61-FILLER"
      ~ws:"01 WS-A PIC 9(4) VALUE 0.\n01 FILLER PIC 9(4).\n"
      ~linkage:(linkage_block "   15 M PIC 9(4).\n")
      ~stmts:"    ACCEPT.\n"
  in
  let program = parse_source ~filename:"cbl61-filler.cabol" source in
  assert_valid ~label:"cbl61-filler" program;
  assert_lowers ~label:"cbl61-filler" program

(* Reviewer probe shape (r3 ws_observe / resolution): the written name
   is declared in both sections — CBL-61 fires at the LINKAGE
   declaration, before the WRITE would be refused as CBL-57 (the
   decision's case: the probe must report CBL-61, not a misleading
   CBL-57; lane 39 re-pins the referenced shape to CBL-77 at the
   MOVE target (the decision's case now reports CBL-77, never CBL-61
   or the misleading CBL-57). *)
let t_probe_write _ =
  assert_cbl77_refused_at ~label:"cbl61-probe-write" ~ref_marker:"TO N"
    ~msg:(cbl77_ws_linkage_msg "N")
    (cardano_program ~contract:"CBL61-PROBE-WRITE"
       ~ws:
         "01 N PIC 9(4) VALUE 0.\n01 WS-I PIC 9(4).\n01 WS-ROW PIC 9(4) \
          OCCURS 3 TIMES.\n"
       ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 S PIC X(4).\n")
       ~stmts:
         "    MOVE 7 TO N.\n    INSPECT WS-ROW TALLYING WS-I FOR ALL N.\n    ACCEPT.\n")

(* Lane-39 qualified variant: qualifying every reference leaves the
   declaration clash, which the unchanged CBL-61 check still reports
   at the LINKAGE declaration. *)
let t_probe_write_qualified _ =
  assert_cbl61_refused_at ~label:"cbl61-probe-write-qual" ~name:"N"
    ~ws_marker:"01 N" ~lk_marker:"15 N"
    (cardano_program ~contract:"CBL61-PROBE-WRITE-QUAL"
       ~ws:
         "01 N PIC 9(4) VALUE 0.\n01 WS-I PIC 9(4).\n01 WS-ROW PIC 9(4) \
          OCCURS 3 TIMES.\n"
       ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 S PIC X(4).\n")
       ~stmts:
         "    MOVE 7 TO N OF INPUT-DATA.\n    ACCEPT.\n")

(* Reviewer probe shape, loop accumulator write (r3 resolution
   ws_loop_move): the write sits in a PERFORM body — lane 39 re-pins
   it to CBL-77 at the MOVE target. *)
let t_probe_loop_write _ =
  assert_cbl77_refused_at ~label:"cbl61-probe-loop" ~ref_marker:"TO N"
    ~msg:(cbl77_ws_linkage_msg "N")
    (cardano_program ~contract:"CBL61-PROBE-LOOP"
       ~ws:"01 N PIC 9(4) VALUE 0.\n01 WS-I PIC 9(4).\n"
       ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 S PIC X(4).\n")
       ~stmts:
         "    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 1\n        MOVE 7 \
          TO N\n    END-PERFORM.\n    ACCEPT.\n")

(* Lane-39 qualified variant: qualifying the loop-body write leaves
   the declaration clash, which the unchanged CBL-61 check still
   reports at the LINKAGE declaration. *)
let t_probe_loop_write_qualified _ =
  assert_cbl61_refused_at ~label:"cbl61-probe-loop-qual" ~name:"N"
    ~ws_marker:"01 N" ~lk_marker:"15 N"
    (cardano_program ~contract:"CBL61-PROBE-LOOP-QUAL"
       ~ws:"01 N PIC 9(4) VALUE 0.\n01 WS-I PIC 9(4).\n"
       ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 S PIC X(4).\n")
       ~stmts:
         "    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 1\n        MOVE 7 \
          TO N OF INPUT-DATA\n    END-PERFORM.\n    ACCEPT.\n")

(* Midnight target: the CBL-61 gate is the Cardano target (same gate as
   CBL-57) — a clashing program under MIDNIGHT-ZKIR-V1 lowers without
   a CBL-61 refusal. Validation is skipped: the gate under test is the
   transform's target check, and the Midnight surface has its own
   validation rules. *)
let t_midnight_no_cbl61 _ =
  let source =
    "IDENTIFICATION DIVISION.\nCONTRACT-ID. CBL61-MIDNIGHT.\nENVIRONMENT \
     DIVISION.\nCONFIGURATION SECTION.\nCOMPILER-TARGET. \
     MIDNIGHT-ZKIR-V1.\nDATA DIVISION.\nWORKING-STORAGE SECTION.\n01 N \
     PIC 9(4) VALUE 0.\nLINKAGE SECTION.\n01 SCRIPT-CONTEXT.\n05 \
     FILLER PIC X(1).\n05 N PIC 9(4).\nPROCEDURE DIVISION.\nMAIN.\n    \
     ACCEPT.\nEND CONTRACT CBL61-MIDNIGHT.\n"
  in
  let program = parse_source ~filename:"cbl61-midnight.cabol" source in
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
        (Printf.sprintf "Midnight program must not refuse CBL-61, got: %s"
           err)

(* Finding 3 control pair: SEARCH with a lowercase binder over a
   LINKAGE target of different case. `VARYING n` with no WS `n` binds
   the lowercase name; a write to uppercase LINKAGE `N` does not reach
   the binder (the lowering resolves overrides case-sensitively) and
   is refused at the MOVE operand. *)
let search_case_source ~binder =
  cardano_program ~contract:"CBL61-SEARCH-CASE"
    ~ws:"01 WS-ROW PIC 9(4) OCCURS 3 TIMES.\n"
    ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 S PIC X(4).\n")
    ~stmts:
      ("    SEARCH WS-ROW VARYING " ^ binder
     ^ "\n       WHEN " ^ binder
     ^ " = 1 MOVE 7 TO N\n    END-SEARCH.\n    ACCEPT.\n")

(* Finding 3 control pair, lane 69 r2 (user decision 2026-11-11):
   SEARCH with a lowercase VARYING name over a LINKAGE item of
   different case. `VARYING n` matches LINKAGE `N`
   case-insensitively, so the VARYING position itself is a located
   CBL-84 naming the LINKAGE declaration; the old CBL-57-at-MOVE
   shape is subsumed (the MOVE is unreachable). This is a requested
   behaviour change, not a weakened assertion: the VARYING name is a
   reference to the LINKAGE item under the case-sensitive rule. *)
let t_search_case_refused _ =
  let source = search_case_source ~binder:"n" in
  let program = parse_source ~filename:"cbl61-search-case.cabol" source in
  assert_valid ~label:"cbl61-search-case" program;
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error
            (Cabol_cps.Transform_error.StringRule (loc, code, message)) ->
       Some (loc, code, message)
          | Cabol_cps.Transform_error.Error err ->
            assert_failure
              (Printf.sprintf "expected CBL-84 at the VARYING operand, got: %s"
                 (Cabol_cps.Transform_error.to_string err)))
  with
  | None ->
      assert_failure
        "lowercase VARYING over a LINKAGE homonym must refuse CBL-84"
  | Some (loc, code, message) ->
      let needle = "VARYING n" in
      let expected_line, expected_col =
        line_col_of source (index_after source 0 needle + 8)
      in
      assert_equal ~printer:string_of_int expected_line
        loc.Cabol_common.Ast.line_start ~msg:"VARYING operand line";
      assert_equal ~printer:string_of_int expected_col
        loc.Cabol_common.Ast.col_start ~msg:"VARYING operand column";
      assert_equal "CBL-84" code ~msg:"rule code";
      assert_equal
        "n is not declared; did you mean N (declared at 16:7)? Names are \
         case-sensitive."
        message ~msg:"VARYING operand message"

(* Same-case control: the binder and the written name agree exactly —
   the write reaches the binder and is never refused. *)
let t_search_same_case_allowed _ =
  let source = search_case_source ~binder:"N" in
  let program = parse_source ~filename:"cbl61-search-same.cabol" source in
  assert_valid ~label:"cbl61-search-same" program;
  assert_lowers ~label:"cbl61-search-same" program

(* Finding 4: the VARYING counter refusal carries the counter
   operand's location in every statement-list shape. The counter name
   is LINKAGE-only here (no WORKING-STORAGE twin), so CBL-61 stays
   out and the pin is purely about CBL-57 locations. *)
let varying_ws = "01 WS-I PIC 9(4) VALUE 0.\n"

let varying_linkage = linkage_block "   15 N PIC 9(4).\n   15 M PIC 9(4).\n"

let varying_program ~contract ~stmts =
  cardano_program ~contract ~ws:varying_ws ~linkage:varying_linkage ~stmts

let varying_followed =
  varying_program ~contract:"CBL61-VARY-FOLLOWED"
    ~stmts:
      "    PERFORM VARYING N FROM 1 BY 1 UNTIL N > 1\n        CONTINUE\n    END-PERFORM.\n    ACCEPT.\n"

let varying_last =
  varying_program ~contract:"CBL61-VARY-LAST"
    ~stmts:
      "    PERFORM VARYING N FROM 1 BY 1 UNTIL N > 1\n        CONTINUE\n    END-PERFORM.\n"

let varying_nested =
  varying_program ~contract:"CBL61-VARY-NESTED"
    ~stmts:
      "    IF WS-I = 0\n        PERFORM VARYING N FROM 1 BY 1 UNTIL N > 1\n            CONTINUE\n        END-PERFORM\n        ACCEPT\n    END-IF.\n"

let linkage_refusal_msg name =
  Printf.sprintf
    "%s is a LINKAGE item (read-only transaction input); MOVE it into a \
     WORKING-STORAGE item and write that."
    name

(* Lower [source] and return the CBL-57 refusal (location, message). *)
let lower_cbl57_refusal ~label source =
  let program = parse_source ~filename:(label ^ ".cabol") source in
  assert_valid ~label program;
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error
            (Cabol_cps.Transform_error.LinkageWrite (loc, message)) ->
       Some (loc, message)
          | Cabol_cps.Transform_error.Error err ->
            assert_failure
              (Printf.sprintf "%s: expected CBL-57 refusal, got: %s" label
                 (Cabol_cps.Transform_error.to_string err)))
  with
  | None ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-57 refusal, the program lowered"
           label)
  | Some refusal -> refusal

(* The VARYING counter refusal is at the counter operand
   ("PERFORM VARYING N" names it), not at the statement start, the
   following statement, or an enclosing IF. *)
let assert_varying_refused_at_counter ~label source =
  let (loc, actual_message) = lower_cbl57_refusal ~label source in
  let counter_idx =
    index_after source 0 "PERFORM VARYING N" + String.length "PERFORM VARYING N"
    - 1
  in
  let expected_line, expected_col = line_col_of source counter_idx in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start ~msg:(label ^ ": error line");
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start ~msg:(label ^ ": error column");
  assert_equal (linkage_refusal_msg "N") actual_message
    ~msg:(label ^ ": error message")

let t_vary_followed _ =
  assert_varying_refused_at_counter ~label:"cbl61-vary-followed"
    varying_followed

let t_vary_last _ =
  assert_varying_refused_at_counter ~label:"cbl61-vary-last" varying_last

let t_vary_nested _ =
  assert_varying_refused_at_counter ~label:"cbl61-vary-nested"
    varying_nested

(* LSP route for finding 4: the single CBL-57 diagnostic carries the
   counter operand's range (0-based for the protocol) — never line -1
   and never the enclosing statement's span. *)
let assert_lsp_single_cbl57 ~label source =
  let counter_idx =
    index_after source 0 "PERFORM VARYING N" + String.length "PERFORM VARYING N"
    - 1
  in
  let expected_line, expected_col = line_col_of source counter_idx in
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document
      ~filename:(label ^ ".cabol") source
  in
  let cbl57 =
    List.filter
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        diagnostic.code = Some (`String "CBL-57"))
      diagnostics
  in
  match cbl57 with
  | [ diagnostic ] ->
      assert_equal (linkage_refusal_msg "N") diagnostic.message
        ~msg:(label ^ ": LSP message");
      assert_equal (expected_line - 1) diagnostic.range.start.line
        ~msg:(label ^ ": LSP range start line");
      assert_equal expected_col diagnostic.range.start.character
        ~msg:(label ^ ": LSP range start character")
  | _ ->
      assert_failure
        (Printf.sprintf "%s: expected exactly one LSP CBL-57 diagnostic, got %d"
           label (List.length cbl57))

let t_vary_followed_lsp _ =
  assert_lsp_single_cbl57 ~label:"cbl61-vary-followed-lsp" varying_followed

let t_vary_last_lsp _ =
  assert_lsp_single_cbl57 ~label:"cbl61-vary-last-lsp" varying_last

let t_vary_nested_lsp _ =
  assert_lsp_single_cbl57 ~label:"cbl61-vary-nested-lsp" varying_nested

(* LSP route for CBL-61: the single CBL-61 diagnostic carries the
   later declaration's range. *)
let t_cbl61_lsp _ =
  let source =
    cardano_program ~contract:"CBL61-LSP"
      ~ws:"01 WS-A PIC 9(4) VALUE 0.\n01 N PIC 9(4) VALUE 0.\n"
      ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 M PIC 9(4).\n")
      ~stmts:"    ACCEPT.\n"
  in
  let filename = "cbl61-lsp.cabol" in
  let ws_idx = index_after source 0 "01 N" + 3 in
  let lk_idx = index_after source 0 "15 N" + 3 in
  let ws_line, ws_col = line_col_of source ws_idx in
  let lk_line, lk_col = line_col_of source lk_idx in
  let _, diagnostics = Cabol_lsp.Diagnostics.analyze_document ~filename source in
  let cbl61 =
    List.filter
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        diagnostic.code = Some (`String "CBL-61"))
      diagnostics
  in
  match cbl61 with
  | [ diagnostic ] ->
      assert_equal
        (cbl61_msg "N" (ws_line, ws_col) (lk_line, lk_col))
        diagnostic.message ~msg:"LSP CBL-61 message";
      assert_equal (lk_line - 1) diagnostic.range.start.line
        ~msg:"LSP CBL-61 range start line";
      assert_equal lk_col diagnostic.range.start.character
        ~msg:"LSP CBL-61 range start character"
  | _ ->
      assert_failure
        (Printf.sprintf "expected exactly one LSP CBL-61 diagnostic, got %d"
           (List.length cbl61))

(* CLI route: drive the real executable, expect the exact
   file:line:col diagnostic on stderr and a non-zero exit. *)
let cabol_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some path -> path
  | None -> failwith "CABOL_REVIEW_CLI is not set"

let run_cli_argv ~label source argv_of_path =
  let path = Filename.temp_file label ".cabol" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let err_path = Filename.temp_file label ".err" in
  let pid =
    Unix.create_process cabol_exe
      (Array.of_list (cabol_exe :: argv_of_path path))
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

let run_cli_compile ~label source =
  run_cli_argv ~label source (fun path ->
      [ "compile"; path; "-o"; path ^ ".uplc"; "-O"; "1" ])

let assert_cli_fails_with ~label source expected_of_path =
  let status, path, err = run_cli_compile ~label source in
  assert_bool (label ^ ": CLI must exit non-zero") (status <> 0);
  let expected = expected_of_path path in
  let found =
    try
      ignore (Str.search_forward (Str.regexp_string expected) err 0);
      true
    with Not_found -> false
  in
  assert_bool
    (Printf.sprintf "%s: expected exact CLI line %S in stderr:\n%s" label
       expected err)
    found

let t_cbl61_cli _ =
  let source =
    cardano_program ~contract:"CBL61-CLI"
      ~ws:"01 WS-A PIC 9(4) VALUE 0.\n01 N PIC 9(4) VALUE 0.\n"
      ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 M PIC 9(4).\n")
      ~stmts:"    ACCEPT.\n"
  in
  let ws_idx = index_after source 0 "01 N" + 3 in
  let lk_idx = index_after source 0 "15 N" + 3 in
  let ws_line, ws_col = line_col_of source ws_idx in
  let lk_line, lk_col = line_col_of source lk_idx in
  assert_cli_fails_with ~label:"cbl61-cli" source (fun path ->
      Printf.sprintf "%s:%d:%d: error: [CBL-61] %s" path lk_line (lk_col + 1)
        (cbl61_msg "N" (ws_line, ws_col) (lk_line, lk_col)))

let t_vary_cli shape label =
  let (loc_line, loc_col) =
    let counter_idx =
      index_after shape 0 "PERFORM VARYING N"
      + String.length "PERFORM VARYING N" - 1
    in
    line_col_of shape counter_idx
  in
  assert_cli_fails_with ~label shape (fun path ->
      Printf.sprintf "%s:%d:%d: error: [CBL-57] %s" path loc_line
        (loc_col + 1)
        (linkage_refusal_msg "N"))

let t_vary_followed_cli _ = t_vary_cli varying_followed "cbl61-vary-followed-cli"
let t_vary_last_cli _ = t_vary_cli varying_last "cbl61-vary-last-cli"
let t_vary_nested_cli _ = t_vary_cli varying_nested "cbl61-vary-nested-cli"

(* A repo-relative fixture directory resolves from a workspace-root
   cwd (direct exe runs) and from the dune test sandbox (deps are
   mirrored under their stanza-relative path). *)
let resolve_fixture_dir filename candidates =
  match
    List.find_opt
      (fun dir -> Sys.file_exists (Filename.concat dir filename))
      candidates
  with
  | Some dir -> dir
  | None ->
      assert_failure
        ("fixture " ^ filename ^ " not found, tried: "
       ^ String.concat "; "
           (List.map (fun dir -> Filename.concat dir filename) candidates))

let read_file_text path =
  let ic = open_in path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

(* LINKAGE via a COPY-book: the LINKAGE declaration lives in the
   copybook (early line numbers of its own file) while the
   WORKING-STORAGE declaration is inline in the main file. The primary
   location is still the LINKAGE declaration — declaration order after
   COPY expansion, never a cross-file line-number comparison (finding
   R4-1) — naming both. *)
let t_linkage_copybook _ =
  let copy_dir =
    resolve_fixture_dir "clash_linkage.cpy"
      [ "test/fixtures/cbl61_span"; "fixtures/cbl61_span" ]
  in
  let source =
    cardano_program ~contract:"CBL61-LINKAGE-FIRST"
      ~ws:"01 WS-A PIC 9(4) VALUE 0.\n01 N PIC 9(4) VALUE 0.\n"
      ~linkage:
        ("01 SCRIPT-CONTEXT.\n05 FILLER PIC X(1).\n05 FILLER PIC \
          X(1).\n05 SCRIPT-INFO.\n   COPY clash_linkage.\n")
      ~stmts:"    ACCEPT.\n"
  in
  let path = Filename.temp_file "reg_cbl61_linkage_first" ".cabol" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let program =
    match Cabol_parser.Parse.parse_file ~copy_dirs:[ copy_dir ] path with
    | Error err ->
        assert_failure
          (Printf.sprintf "copy program must parse: %s"
             (Cabol_parser.Parse.format_error err))
    | Ok program -> program
  in
  assert_valid ~label:"cbl61-linkage-copybook" program;
  let ws_idx = index_after source 0 "01 N" + 3 in
  let ws_line, ws_col = line_col_of source ws_idx in
  let cpy_text = read_file_text (Filename.concat copy_dir "clash_linkage.cpy") in
  let lk_idx = index_after cpy_text 0 "15 N" + 3 in
  let lk_line, lk_col = line_col_of cpy_text lk_idx in
  let (loc, actual_message) = lower_cbl61_refusal ~label:"cbl61-linkage-copybook" program in
  (* The copybook location carries the path the parser opened (the
     copy directory joined with the copybook name). *)
  let cpy_path = Filename.concat copy_dir "clash_linkage.cpy" in
  assert_equal cpy_path loc.Cabol_common.Ast.filename
    ~msg:"error in the copybook LINKAGE declaration";
  assert_equal ~printer:string_of_int lk_line loc.Cabol_common.Ast.line_start
    ~msg:"error at the LINKAGE declaration line";
  assert_equal ~printer:string_of_int lk_col loc.Cabol_common.Ast.col_start
    ~msg:"error at the LINKAGE declaration column";
  assert_equal
    (Printf.sprintf
       "N is declared in both WORKING-STORAGE (%s:%d:%d) and LINKAGE \
        (%d:%d); rename one (an unqualified N is ambiguous)."
       (* D4: printed columns are 1-based. *)
       path ws_line (ws_col + 1) lk_line (lk_col + 1))
    actual_message ~msg:"error message names both declarations"

(* Finding 5: two inclusions of one copybook line with different
   REPLACING share one structural statement location but are distinct
   nodes — the refusal for the second inclusion reports the second
   inclusion's operand (here the N of `COMPUTE WS-I N = 7.`), not the
   first inclusion's. *)
let t_copy_collision _ =
  let copy_dir =
    resolve_fixture_dir "span_write.cpy"
      [ "test/fixtures/cbl61_span"; "fixtures/cbl61_span" ]
  in
  let source =
    cardano_program ~contract:"CBL61-COPY-COLLISION"
      ~ws:"01 WS-I PIC 9(4).\n01 WS-A PIC 9(4) VALUE 0.\n"
      ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 M PIC 9(4).\n")
      ~stmts:
        "    COPY span_write REPLACING ==TARGETS== BY ==WS-I==.\n    COPY \
         span_write REPLACING ==TARGETS== BY ==WS-I N==.\n    ACCEPT.\n"
  in
  let path = Filename.temp_file "reg_cbl61_copy_collision" ".cabol" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let program =
    match Cabol_parser.Parse.parse_file ~copy_dirs:[ copy_dir ] path with
    | Error err ->
        assert_failure
          (Printf.sprintf "copy program must parse: %s"
             (Cabol_parser.Parse.format_error err))
    | Ok program -> program
  in
  assert_valid ~label:"cbl61-copy-collision" program;
  (* The second expansion of the copybook line reads
     `COMPUTE WS-I N = 7.` — the refused operand is that N. *)
  let cpy_text = read_file_text (Filename.concat copy_dir "span_write.cpy") in
  let expanded =
    Str.global_replace (Str.regexp_string "TARGETS") "WS-I N" cpy_text
  in
  let n_idx = index_after expanded 0 "N = 7" in
  let expected_line, expected_col = line_col_of expanded n_idx in
  (* Lower the parse_file program directly: the COPY needs a file, so
     the source string alone does not parse. *)
  let (loc, actual_message) =
    match
      (try
         let _ = Cabol_cps.Transform.transform_program program in
         None
       with Cabol_cps.Transform_error.Error
              (Cabol_cps.Transform_error.LinkageWrite (loc, message)) ->
         Some (loc, message)
            | Cabol_cps.Transform_error.Error err ->
              assert_failure
                (Printf.sprintf "expected CBL-57 refusal, got: %s"
                   (Cabol_cps.Transform_error.to_string err)))
    with
    | None ->
        assert_failure "expected CBL-57 refusal, the program lowered"
    | Some refusal -> refusal
  in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start ~msg:"expansion operand line";
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start ~msg:"expansion operand column";
  assert_equal (linkage_refusal_msg "N") actual_message
    ~msg:"expansion operand message"

(* Finding R4-1, reviewer copy_later: WORKING-STORAGE declares N
   inline while the LINKAGE declaration comes from a copybook whose
   line numbers are smaller (linkage_n.cpy line 1). Program order after
   COPY expansion puts the LINKAGE declaration later, so the primary
   location is the copybook (1:6), naming both declarations exactly. *)
let t_copy_later _ =
  let copy_dir =
    resolve_fixture_dir "linkage_n.cpy"
      [ "test/fixtures/cbl61_span"; "fixtures/cbl61_span" ]
  in
  let source =
    cardano_program ~contract:"CBL61-COPY-LATER"
      ~ws:"01 WS-A PIC 9(4) VALUE 0.\n01 N PIC 9(4) VALUE 0.\n"
      ~linkage:
        ("01 SCRIPT-CONTEXT.\n05 FILLER PIC X(1).\n05 FILLER PIC X(1).\n05 \
          SCRIPT-INFO.\n10 INPUT-DATA.\n   COPY linkage_n.\n")
      ~stmts:"    ACCEPT.\n"
  in
  let path = Filename.temp_file "reg_cbl61_copy_later" ".cabol" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let program =
    match Cabol_parser.Parse.parse_file ~copy_dirs:[ copy_dir ] path with
    | Error err ->
        assert_failure
          (Printf.sprintf "copy program must parse: %s"
             (Cabol_parser.Parse.format_error err))
    | Ok program -> program
  in
  assert_valid ~label:"cbl61-copy-later" program;
  let ws_idx = index_after source 0 "01 N" + 3 in
  let ws_line, ws_col = line_col_of source ws_idx in
  let cpy_path = Filename.concat copy_dir "linkage_n.cpy" in
  let cpy_text = read_file_text cpy_path in
  let lk_idx = index_after cpy_text 0 "15 N" + 3 in
  let lk_line, lk_col = line_col_of cpy_text lk_idx in
  assert_equal 1 lk_line ~msg:"copybook N line";
  assert_equal 6 lk_col ~msg:"copybook N column";
  let (loc, actual_message) =
    lower_cbl61_refusal ~label:"cbl61-copy-later" program
  in
  assert_equal cpy_path loc.Cabol_common.Ast.filename
    ~msg:"primary location in the LINKAGE copybook";
  assert_equal ~printer:string_of_int lk_line
    loc.Cabol_common.Ast.line_start ~msg:"primary location line";
  assert_equal ~printer:string_of_int lk_col
    loc.Cabol_common.Ast.col_start ~msg:"primary location column";
  assert_equal
    (Printf.sprintf
       "N is declared in both WORKING-STORAGE (%s:%d:%d) and LINKAGE (%d:%d); \
        rename one (an unqualified N is ambiguous)."
       (* D4: printed columns are 1-based. *)
       path ws_line (ws_col + 1) lk_line (lk_col + 1))
    actual_message ~msg:"error message names both declarations"

(* Finding R4-1, reviewer copy_earlier (converse): WORKING-STORAGE
   declares N via a padded copybook (copy_ws_padded.cpy line 41, past
   the main file's LINKAGE declaration) while LINKAGE declares N
   inline. The primary location is still the LINKAGE declaration —
   the line-number comparison that reported the copybook was the
   bug. *)
let t_copy_earlier _ =
  let copy_dir =
    resolve_fixture_dir "copy_ws_padded.cpy"
      [ "test/fixtures/cbl61_span"; "fixtures/cbl61_span" ]
  in
  let source =
    cardano_program ~contract:"CBL61-COPY-EARLIER"
      ~ws:"   COPY copy_ws_padded.\n"
      ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 M PIC 9(4).\n")
      ~stmts:"    ACCEPT.\n"
  in
  let path = Filename.temp_file "reg_cbl61_copy_earlier" ".cabol" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  let program =
    match Cabol_parser.Parse.parse_file ~copy_dirs:[ copy_dir ] path with
    | Error err ->
        assert_failure
          (Printf.sprintf "copy program must parse: %s"
             (Cabol_parser.Parse.format_error err))
    | Ok program -> program
  in
  assert_valid ~label:"cbl61-copy-earlier" program;
  let cpy_path = Filename.concat copy_dir "copy_ws_padded.cpy" in
  let cpy_text = read_file_text cpy_path in
  let ws_idx = index_after cpy_text 0 "01 N" + 3 in
  let ws_line, ws_col = line_col_of cpy_text ws_idx in
  assert_equal 41 ws_line ~msg:"copybook N line (padded past the main file)";
  let lk_idx = index_after source 0 "15 N" + 3 in
  let lk_line, lk_col = line_col_of source lk_idx in
  let (loc, actual_message) =
    lower_cbl61_refusal ~label:"cbl61-copy-earlier" program
  in
  assert_equal path loc.Cabol_common.Ast.filename
    ~msg:"primary location in the main file LINKAGE declaration";
  assert_equal ~printer:string_of_int lk_line
    loc.Cabol_common.Ast.line_start ~msg:"primary location line";
  assert_equal ~printer:string_of_int lk_col
    loc.Cabol_common.Ast.col_start ~msg:"primary location column";
  assert_equal
    (Printf.sprintf
       "N is declared in both WORKING-STORAGE (%s:%d:%d) and LINKAGE (%d:%d); \
        rename one (an unqualified N is ambiguous)."
       (* D4: printed columns are 1-based. *)
       cpy_path ws_line (ws_col + 1) lk_line (lk_col + 1))
    actual_message ~msg:"error message names both declarations"

(* Finding R4-3, lane-39 re-pin: two clashing names (reviewer
   two_clashes). The MOVEs below reference both names bare, so the
   CBL-77 resolution error precedes the CBL-61 declaration check: one
   refusal, at the first bare reference in source order (the MOVE 7
   TO N target). *)
let two_clash_source ~contract =
  cardano_program ~contract
    ~ws:"01 N PIC 9(4) VALUE 0.\n01 M PIC 9(4) VALUE 0.\n"
    ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 M PIC 9(4).\n")
    ~stmts:"    MOVE 7 TO N.\n    MOVE 8 TO M.\n    ACCEPT.\n"

let assert_refusals ~label expected program =
  let refusals = lower_cbl61_refusals ~label program in
  assert_equal ~printer:string_of_int (List.length expected)
    (List.length refusals)
    ~msg:(label ^ ": one diagnostic per clashing name");
  List.iter2
    (fun (name, ws_pos, lk_pos) (loc, actual_message) ->
      let ws_line, ws_col = ws_pos in
      let lk_line, lk_col = lk_pos in
      assert_equal ~printer:string_of_int lk_line
        loc.Cabol_common.Ast.line_start
        ~msg:(label ^ ": " ^ name ^ " error line");
      assert_equal ~printer:string_of_int lk_col
        loc.Cabol_common.Ast.col_start
        ~msg:(label ^ ": " ^ name ^ " error column");
      assert_equal
        (cbl61_msg name (ws_line, ws_col) (lk_line, lk_col))
        actual_message
        ~msg:(label ^ ": " ^ name ^ " error message"))
    expected refusals

let two_clash_positions source =
  let pos marker = line_col_of source (index_after source 0 marker + 3) in
  [ ("N", pos "01 N", pos "15 N"); ("M", pos "01 M", pos "15 M") ]

let t_two_clashes _ =
  let source = two_clash_source ~contract:"CBL61-TWO" in
  assert_cbl77_refused_at ~label:"cbl61-two" ~ref_marker:"TO N"
    ~msg:(cbl77_ws_linkage_msg "N")
    source

(* Lane-39 qualified variant: the same declarations with every
   reference qualified. No bare reference remains, so CBL-77 stays
   out — and qualifying does not lift the declaration clash: the
   unchanged CBL-61 check still reports both names. *)
let two_clash_qualified_source ~contract =
  cardano_program ~contract
    ~ws:"01 N PIC 9(4) VALUE 0.\n01 M PIC 9(4) VALUE 0.\n"
    ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 M PIC 9(4).\n")
    ~stmts:
      "    MOVE 7 TO N OF INPUT-DATA.\n    MOVE 8 TO M OF INPUT-DATA.\n    ACCEPT.\n"

let t_two_clashes_qualified _ =
  let source = two_clash_qualified_source ~contract:"CBL61-TWO-QUAL" in
  let program = parse_source ~filename:"cbl61-two-qual.cabol" source in
  assert_valid ~label:"cbl61-two-qual" program;
  assert_refusals ~label:"cbl61-two-qual" (two_clash_positions source)
    program

(* Finding R4-3 with three clashing names: the same one-per-name
   contract at larger arity, still in declaration order. *)
let three_clash_source ~contract =
  cardano_program ~contract
    ~ws:"01 N PIC 9(4) VALUE 0.\n01 M PIC 9(4) VALUE 0.\n01 O PIC 9(4) VALUE 0.\n"
    ~linkage:
      (linkage_block "   15 N PIC 9(4).\n   15 M PIC 9(4).\n   15 O PIC 9(4).\n")
    ~stmts:"    MOVE 7 TO N.\n    MOVE 8 TO M.\n    MOVE 9 TO O.\n    ACCEPT.\n"

let three_clash_positions source =
  let pos marker = line_col_of source (index_after source 0 marker + 3) in
  [
    ("N", pos "01 N", pos "15 N");
    ("M", pos "01 M", pos "15 M");
    ("O", pos "01 O", pos "15 O");
  ]

(* Lane-39 re-pin: three clashing names with bare references — one
   CBL-77 refusal at the first bare reference (the MOVE 7 TO N
   target). *)
let t_three_clashes _ =
  let source = three_clash_source ~contract:"CBL61-THREE" in
  assert_cbl77_refused_at ~label:"cbl61-three" ~ref_marker:"TO N"
    ~msg:(cbl77_ws_linkage_msg "N")
    source

(* Lane-39 qualified variant: qualifying every reference leaves the
   declaration clash, which the unchanged CBL-61 check still reports
   once per name, in declaration order. *)
let three_clash_qualified_source ~contract =
  cardano_program ~contract
    ~ws:
      "01 N PIC 9(4) VALUE 0.\n01 M PIC 9(4) VALUE 0.\n01 O PIC 9(4) VALUE 0.\n"
    ~linkage:
      (linkage_block
         "   15 N PIC 9(4).\n   15 M PIC 9(4).\n   15 O PIC 9(4).\n")
    ~stmts:
      "    MOVE 7 TO N OF INPUT-DATA.\n    MOVE 8 TO M OF INPUT-DATA.\n    MOVE 9 TO O OF INPUT-DATA.\n    ACCEPT.\n"

let t_three_clashes_qualified _ =
  let source = three_clash_qualified_source ~contract:"CBL61-THREE-QUAL" in
  let program = parse_source ~filename:"cbl61-three-qual.cabol" source in
  assert_valid ~label:"cbl61-three-qual" program;
  assert_refusals ~label:"cbl61-three-qual"
    (three_clash_positions source) program

let cli_cbl61_line (name, (ws_line, ws_col), (lk_line, lk_col)) path =
  Printf.sprintf "%s:%d:%d: error: [CBL-61] %s" path lk_line (lk_col + 1)
    (cbl61_msg name (ws_line, ws_col) (lk_line, lk_col))

(* CLI with several clashing names: compile fails (rc 1) and prints
   one located CBL-61 line per name, in declaration order. *)
let assert_cli_fails_with_cbl61_lines ~label source positions =
  let status, path, err = run_cli_compile ~label source in
  assert_bool (label ^ ": CLI must exit non-zero") (status <> 0);
  let expected_lines = List.map (fun pos -> cli_cbl61_line pos path) positions in
  List.iter
    (fun expected_line ->
      let found =
        try
          ignore (Str.search_forward (Str.regexp_string expected_line) err 0);
          true
        with Not_found -> false
      in
      assert_bool
        (Printf.sprintf "%s: expected exact CLI line %S in stderr:\n%s" label
           expected_line err)
        found)
    expected_lines;
  (* Lines arrive in declaration order on consecutive stderr lines. *)
  let expected_block = String.concat "\n" expected_lines in
  let found =
    try
      ignore (Str.search_forward (Str.regexp_string expected_block) err 0);
      true
    with Not_found -> false
  in
  assert_bool
    (Printf.sprintf "%s: expected ordered CLI block %S in stderr:\n%s" label
       expected_block err)
    found

(* Lane-39 re-pin: the CLI reports the single CBL-77 line for the
   first bare reference, and no CBL-61 line (the resolution error
   precedes the declaration check). *)
let cli_cbl77_line ~ref_marker ~msg source path =
  let ref_idx =
    index_after source 0 ref_marker + String.length ref_marker - 1
  in
  let line, col = line_col_of source ref_idx in
  Printf.sprintf "%s:%d:%d: error: [CBL-77] %s" path line (col + 1) msg

let assert_cli_fails_with_cbl77_line ~label ~ref_marker ~msg source =
  let status, path, err = run_cli_compile ~label source in
  assert_bool (label ^ ": CLI must exit non-zero") (status <> 0);
  let expected = cli_cbl77_line ~ref_marker ~msg source path in
  let found =
    try
      ignore (Str.search_forward (Str.regexp_string expected) err 0);
      true
    with Not_found -> false
  in
  assert_bool
    (Printf.sprintf "%s: expected exact CLI line %S in stderr:\n%s" label
       expected err)
    found;
  let cbl61_found =
    try
      ignore (Str.search_forward (Str.regexp_string "[CBL-61]") err 0);
      true
    with Not_found -> false
  in
  assert_bool
    (Printf.sprintf "%s: expected no CBL-61 line in stderr:\n%s" label err)
    (not cbl61_found)

let t_two_clashes_cli _ =
  let source = two_clash_source ~contract:"CBL61-TWO-CLI" in
  assert_cli_fails_with_cbl77_line ~label:"cbl61-two-cli" ~ref_marker:"TO N"
    ~msg:(cbl77_ws_linkage_msg "N")
    source

(* Lane-39 qualified CLI variant: fully qualified references leave
   the declaration clash, which the CLI still reports once per name. *)
let t_two_clashes_qualified_cli _ =
  let source = two_clash_qualified_source ~contract:"CBL61-TWO-QUAL-CLI" in
  assert_cli_fails_with_cbl61_lines ~label:"cbl61-two-qual-cli" source
    (two_clash_positions source)

let t_three_clashes_cli _ =
  let source = three_clash_source ~contract:"CBL61-THREE-CLI" in
  assert_cli_fails_with_cbl77_line ~label:"cbl61-three-cli"
    ~ref_marker:"TO N"
    ~msg:(cbl77_ws_linkage_msg "N")
    source

(* Lane-39 qualified CLI variant: fully qualified references leave
   the declaration clash, which the CLI still reports once per name. *)
let t_three_clashes_qualified_cli _ =
  let source =
    three_clash_qualified_source ~contract:"CBL61-THREE-QUAL-CLI"
  in
  assert_cli_fails_with_cbl61_lines ~label:"cbl61-three-qual-cli" source
    (three_clash_positions source)

let assert_lsp_cbl61s ~label source expected =
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename:(label ^ ".cabol") source
  in
  let cbl61 =
    List.filter
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        diagnostic.code = Some (`String "CBL-61"))
      diagnostics
  in
  assert_equal ~printer:string_of_int (List.length expected)
    (List.length cbl61)
    ~msg:(label ^ ": one LSP diagnostic per clashing name");
  List.iter2
    (fun (name, (ws_line, ws_col), (lk_line, lk_col))
         (diagnostic : Lsp.Types.Diagnostic.t) ->
      assert_equal
        (cbl61_msg name (ws_line, ws_col) (lk_line, lk_col))
        diagnostic.message
        ~msg:(label ^ ": LSP CBL-61 message");
      assert_equal (lk_line - 1) diagnostic.range.start.line
        ~msg:(label ^ ": LSP range start line");
      assert_equal lk_col diagnostic.range.start.character
        ~msg:(label ^ ": LSP range start character"))
    expected cbl61

(* Lane-39 re-pin: the LSP reports the single CBL-77 diagnostic at
   the first bare reference (0-based range), and no CBL-61
   diagnostic. *)
let assert_lsp_single_cbl77 ~label ~ref_marker ~msg source =
  let ref_idx =
    index_after source 0 ref_marker + String.length ref_marker - 1
  in
  let expected_line, expected_col = line_col_of source ref_idx in
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename:(label ^ ".cabol") source
  in
  let cbl77 =
    List.filter
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        diagnostic.code = Some (`String "CBL-77"))
      diagnostics
  in
  (match cbl77 with
  | [ diagnostic ] ->
      assert_equal msg diagnostic.message ~msg:(label ^ ": LSP message");
      assert_equal (expected_line - 1) diagnostic.range.start.line
        ~msg:(label ^ ": LSP range start line");
      assert_equal expected_col diagnostic.range.start.character
        ~msg:(label ^ ": LSP range start character")
  | _ ->
      assert_failure
        (Printf.sprintf "%s: expected exactly one LSP CBL-77 diagnostic, got %d"
           label (List.length cbl77)));
  let cbl61 =
    List.filter
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        diagnostic.code = Some (`String "CBL-61"))
      diagnostics
  in
  assert_equal ~printer:string_of_int 0 (List.length cbl61)
    ~msg:(label ^ ": no LSP CBL-61 diagnostic")

let t_two_clashes_lsp _ =
  let source = two_clash_source ~contract:"CBL61-TWO-LSP" in
  assert_lsp_single_cbl77 ~label:"cbl61-two-lsp" ~ref_marker:"TO N"
    ~msg:(cbl77_ws_linkage_msg "N")
    source

(* Lane-39 qualified LSP variant: fully qualified references leave
   the declaration clash, which the LSP still reports once per name. *)
let t_two_clashes_qualified_lsp _ =
  let source =
    two_clash_qualified_source ~contract:"CBL61-TWO-QUAL-LSP"
  in
  assert_lsp_cbl61s ~label:"cbl61-two-qual-lsp" source
    (two_clash_positions source)

let t_three_clashes_lsp _ =
  let source = three_clash_source ~contract:"CBL61-THREE-LSP" in
  assert_lsp_single_cbl77 ~label:"cbl61-three-lsp" ~ref_marker:"TO N"
    ~msg:(cbl77_ws_linkage_msg "N")
    source

(* Lane-39 qualified LSP variant: fully qualified references leave
   the declaration clash, which the LSP still reports once per name. *)
let t_three_clashes_qualified_lsp _ =
  let source =
    three_clash_qualified_source ~contract:"CBL61-THREE-QUAL-LSP"
  in
  assert_lsp_cbl61s ~label:"cbl61-three-qual-lsp" source
    (three_clash_positions source)

(* Finding R4-2: double inclusion with UNTIL NOT (reviewer
   copy_vary_not). The second expansion makes the VARYING counter a
   LINKAGE item; desugaring rebuilds that statement, and the refusal
   must report the second expansion's own counter — the same position
   the single-inclusion control reports. *)
let vary_program ~contract ~copybook =
  cardano_program ~contract
    ~ws:"01 WS-I PIC 9(4) VALUE 0.\n01 WS-A PIC 9(4) VALUE 0.\n"
    ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 M PIC 9(4).\n")
    ~stmts:
      (Printf.sprintf
         "    COPY %s REPLACING ==VARYING TARGET== BY ==VARYING WS-I==.\n    COPY %s REPLACING ==TARGET== BY ==N==.\n    ACCEPT.\n"
         copybook copybook)

let assert_vary_copy_refused ~label ~copybook path copy_dir =
  let program =
    match Cabol_parser.Parse.parse_file ~copy_dirs:[ copy_dir ] path with
    | Error err ->
        assert_failure
          (Printf.sprintf "%s: copy program must parse: %s" label
             (Cabol_parser.Parse.format_error err))
    | Ok program -> program
  in
  assert_valid ~label program;
  (* The post-replacement text of the second expansion names its own
     counter position: `PERFORM VARYING N ...`. *)
  let cpy_text =
    read_file_text (Filename.concat copy_dir (copybook ^ ".cpy"))
  in
  let expanded =
    Str.global_replace (Str.regexp_string "TARGET") "N" cpy_text
  in
  let n_idx =
    index_after expanded 0 "VARYING N" + String.length "VARYING N" - 1
  in
  let expected_line, expected_col = line_col_of expanded n_idx in
  let (loc, actual_message) =
    match
      (try
         let _ = Cabol_cps.Transform.transform_program program in
         None
       with Cabol_cps.Transform_error.Error
              (Cabol_cps.Transform_error.LinkageWrite (loc, message)) ->
         Some (loc, message)
            | Cabol_cps.Transform_error.Error err ->
              assert_failure
                (Printf.sprintf "%s: expected CBL-57 refusal, got: %s" label
                   (Cabol_cps.Transform_error.to_string err)))
    with
    | None ->
        assert_failure
          (Printf.sprintf "%s: expected CBL-57 refusal, the program lowered"
             label)
    | Some refusal -> refusal
  in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start
    ~msg:(label ^ ": expansion operand line");
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start
    ~msg:(label ^ ": expansion operand column");
  assert_equal (linkage_refusal_msg "N") actual_message
    ~msg:(label ^ ": expansion operand message")

let write_copy_source ~label ~copybook source =
  let copy_dir =
    resolve_fixture_dir
      (copybook ^ ".cpy")
      [ "test/fixtures/cbl61_span"; "fixtures/cbl61_span" ]
  in
  let path = Filename.temp_file label ".cabol" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  (path, copy_dir)

let t_copy_vary_not _ =
  let source = vary_program ~contract:"CBL61-VARY-NOT" ~copybook:"vary_target" in
  let path, copy_dir =
    write_copy_source ~label:"reg_cbl61_vary_not" ~copybook:"vary_target"
      source
  in
  assert_vary_copy_refused ~label:"cbl61-vary-not" ~copybook:"vary_target"
    path copy_dir

(* Finding R4-2, second rebuilt shape: the desugar rebuild is
   triggered by a NOT in the loop body (a nested IF) rather than in
   UNTIL — the parent PERFORM still keeps its own span entry, so the
   second expansion's LINKAGE counter is reported. *)
let t_copy_vary_body_not _ =
  let source =
    vary_program ~contract:"CBL61-VARY-BODY-NOT" ~copybook:"vary_body_not"
  in
  let path, copy_dir =
    write_copy_source ~label:"reg_cbl61_vary_body_not"
      ~copybook:"vary_body_not" source
  in
  assert_vary_copy_refused ~label:"cbl61-vary-body-not"
    ~copybook:"vary_body_not" path copy_dir

(* Finding R5-1: one diagnostic per clashing NAME, not per
   declaration. Declarations group by the compiler's own
   case-insensitive name equality; each diagnostic is located at the
   FIRST LINKAGE declaration of its name, spelled as the first
   WORKING-STORAGE declaration spells it, naming EVERY declaration of
   that name in both sections, each list in declaration order. A
   single-location section keeps today's exact text, so the pins above
   do not change. *)

let render_positions positions =
  (* D4: printed columns are 1-based; callers pass 0-based loc columns. *)
  "("
  ^ String.concat ", "
      (List.map
         (fun (line, col) -> Printf.sprintf "%d:%d" line (col + 1))
         positions)
  ^ ")"

let cbl61_msg_multi name ws_poss lk_poss =
  Printf.sprintf
    "%s is declared in both WORKING-STORAGE %s and LINKAGE %s; rename \
     one (an unqualified %s is ambiguous)."
    name
    (render_positions ws_poss)
    (render_positions lk_poss)
    name

(* Positions (line, 0-based column of the name's last character) of
   every occurrence of [needle] in [source], in order. Every needle
   below ends at the declared name. *)
let all_positions source needle =
  let off = String.length needle - 1 in
  let rec go i acc =
    match
      (try Some (index_after source i needle) with Invalid_argument _ -> None)
    with
    | None -> List.rev acc
    | Some idx -> go (idx + 1) (line_col_of source (idx + off) :: acc)
  in
  go 0 []

(* Reviewer R5 input shape: WS declares the name twice (G1.N, G2.n —
   one name case-insensitively) while LINKAGE declares it once. *)
let dup_ws_source ~contract =
  cardano_program ~contract
    ~ws:"01 G1.\n   05 N PIC 9(4).\n01 G2.\n   05 n PIC 9(4).\n"
    ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 M PIC 9(4).\n")
    ~stmts:"    ACCEPT.\n"

(* Duplicate LINKAGE name: WS declares N once, LINKAGE declares it in
   two groups — one diagnostic at the FIRST LINKAGE N, naming both
   LINKAGE locations. *)
let dup_lk_source ~contract =
  cardano_program ~contract
    ~ws:"01 WS-A PIC 9(4) VALUE 0.\n01 N PIC 9(4) VALUE 0.\n"
    ~linkage:
      ("01 SCRIPT-CONTEXT.\n05 FILLER PIC X(1).\n05 FILLER PIC \
        X(1).\n05 SCRIPT-INFO.\n10 INPUT-DATA.\n   15 L-GRP-A.\n      \
        20 N PIC 9(4).\n   15 L-GRP-B.\n      20 N PIC 9(4).\n")
    ~stmts:"    ACCEPT.\n"

(* Duplicates in both sections: WS declares the name twice and LINKAGE
   declares it twice — still one diagnostic, naming all four. *)
let dup_both_source ~contract =
  cardano_program ~contract
    ~ws:"01 G1.\n   05 N PIC 9(4).\n01 G2.\n   05 n PIC 9(4).\n"
    ~linkage:
      ("01 SCRIPT-CONTEXT.\n05 FILLER PIC X(1).\n05 FILLER PIC \
        X(1).\n05 SCRIPT-INFO.\n10 INPUT-DATA.\n   15 L-GRP-A.\n      \
        20 N PIC 9(4).\n   15 L-GRP-B.\n      20 n PIC 9(4).\n")
    ~stmts:"    ACCEPT.\n"

(* Two different names, one of them duplicated in WS: exactly two
   diagnostics, ordered by each name's first WS declaration. *)
let two_names_one_dup_source ~contract =
  cardano_program ~contract
    ~ws:
      "01 G1.\n   05 N PIC 9(4).\n01 G2.\n   05 M PIC 9(4).\n01 G3.\n   \
       05 N PIC 9(4).\n"
    ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 M PIC 9(4).\n")
    ~stmts:"    ACCEPT.\n"

(* Case variants duplicated in both sections: WS N/n, LINKAGE N/n —
   one diagnostic spelled as the first WS declaration spells it. *)
let case_dup_source ~contract =
  cardano_program ~contract
    ~ws:"01 G1.\n   05 N PIC 9(4).\n01 G2.\n   05 n PIC 9(4).\n"
    ~linkage:(linkage_block "   15 N PIC 9(4).\n   15 n PIC 9(4).\n")
    ~stmts:"    ACCEPT.\n"

(* A multi-location clash: (name, every WS position, every LINKAGE
   position); the diagnostic location is the first LINKAGE
   position. *)
let assert_multi_refusals ~label expected program =
  let refusals = lower_cbl61_refusals ~label program in
  assert_equal ~printer:string_of_int (List.length expected)
    (List.length refusals)
    ~msg:(label ^ ": one diagnostic per clashing name");
  List.iter2
    (fun (name, ws_poss, lk_poss) (loc, actual_message) ->
      let lk_line, lk_col = List.hd lk_poss in
      assert_equal
        (label ^ ".cabol")
        loc.Cabol_common.Ast.filename
        ~printer:(fun value -> value)
        ~msg:(label ^ ": " ^ name ^ " diagnostic file");
      assert_equal ~printer:string_of_int lk_line
        loc.Cabol_common.Ast.line_start
        ~msg:(label ^ ": " ^ name ^ " error line");
      assert_equal ~printer:string_of_int lk_col
        loc.Cabol_common.Ast.col_start
        ~msg:(label ^ ": " ^ name ^ " error column");
      assert_equal
        (cbl61_msg_multi name ws_poss lk_poss)
        actual_message
        ~msg:(label ^ ": " ^ name ^ " error message"))
    expected refusals

(* --- R5-1 one-diagnostic-per-name tests --- *)

let dup_ws_expected source =
  [
    ( "N",
      all_positions source "05 N" @ all_positions source "05 n"
        |> List.sort compare,
      all_positions source "15 N" );
  ]

let t_dup_ws_name _ =
  let source = dup_ws_source ~contract:"CBL61-DUPWS" in
  let program = parse_source ~filename:"cbl61-dupws.cabol" source in
  assert_valid ~label:"cbl61-dupws" program;
  assert_multi_refusals ~label:"cbl61-dupws" (dup_ws_expected source)
    program

let dup_lk_expected source =
  [ ("N", all_positions source "01 N", all_positions source "20 N") ]

let t_dup_lk_name _ =
  let source = dup_lk_source ~contract:"CBL61-DUPLK" in
  let program = parse_source ~filename:"cbl61-duplk.cabol" source in
  assert_valid ~label:"cbl61-duplk" program;
  assert_multi_refusals ~label:"cbl61-duplk" (dup_lk_expected source)
    program

let dup_both_expected source =
  [
    ( "N",
      all_positions source "05 N" @ all_positions source "05 n"
        |> List.sort compare,
      all_positions source "20 N" @ all_positions source "20 n"
        |> List.sort compare );
  ]

let t_dup_both_sections _ =
  let source = dup_both_source ~contract:"CBL61-DUPBOTH" in
  let program = parse_source ~filename:"cbl61-dupboth.cabol" source in
  assert_valid ~label:"cbl61-dupboth" program;
  assert_multi_refusals ~label:"cbl61-dupboth" (dup_both_expected source)
    program

let two_names_one_dup_expected source =
  [
    ("N", all_positions source "05 N", all_positions source "15 N");
    ("M", all_positions source "05 M", all_positions source "15 M");
  ]

let t_two_names_one_dup _ =
  let source = two_names_one_dup_source ~contract:"CBL61-TWODUP" in
  let program = parse_source ~filename:"cbl61-twodup.cabol" source in
  assert_valid ~label:"cbl61-twodup" program;
  assert_multi_refusals ~label:"cbl61-twodup"
    (two_names_one_dup_expected source)
    program

let case_dup_expected source =
  [
    ( "N",
      all_positions source "05 N" @ all_positions source "05 n"
        |> List.sort compare,
      all_positions source "15 N" @ all_positions source "15 n"
        |> List.sort compare );
  ]

let t_case_dup _ =
  let source = case_dup_source ~contract:"CBL61-CASEDUP" in
  let program = parse_source ~filename:"cbl61-casedup.cabol" source in
  assert_valid ~label:"cbl61-casedup" program;
  assert_multi_refusals ~label:"cbl61-casedup" (case_dup_expected source)
    program

let count_occurrences needle haystack =
  let re = Str.regexp_string needle in
  let rec go i acc =
    try go (Str.search_forward re haystack i + 1) (acc + 1)
    with Not_found -> acc
  in
  go 0 0

(* The CLI route prints exactly one located CBL-61 line per clashing
   name; for the R5 shapes there is exactly one line in total. *)
let assert_cli_multi_cbl61 ~label source argv_of_path expected =
  let status, path, err = run_cli_argv ~label source argv_of_path in
  assert_bool (label ^ ": CLI must exit non-zero") (status <> 0);
  assert_equal ~printer:string_of_int 1
    (count_occurrences "[CBL-61]" err)
    ~msg:(label ^ ": exactly one CBL-61 line, got:\n" ^ err);
  List.iter
    (fun (name, ws_poss, lk_poss) ->
      let lk_line, lk_col = List.hd lk_poss in
      let expected_line =
        Printf.sprintf "%s:%d:%d: error: [CBL-61] %s" path lk_line
          (lk_col + 1)
          (cbl61_msg_multi name ws_poss lk_poss)
      in
      let found =
        try
          ignore (Str.search_forward (Str.regexp_string expected_line) err 0);
          true
        with Not_found -> false
      in
      assert_bool
        (Printf.sprintf "%s: expected exact CLI line %S in stderr:\n%s" label
           expected_line err)
        found)
    expected

let t_dup_ws_cli _ =
  let source = dup_ws_source ~contract:"CBL61-DUPWS-CLI" in
  assert_cli_multi_cbl61 ~label:"cbl61-dupws-cli" source
    (fun path -> [ "compile"; path; "-o"; path ^ ".uplc"; "-O"; "1" ])
    (dup_ws_expected source)

let t_dup_lk_cli _ =
  let source = dup_lk_source ~contract:"CBL61-DUPLK-CLI" in
  assert_cli_multi_cbl61 ~label:"cbl61-duplk-cli" source
    (fun path -> [ "compile"; path; "-o"; path ^ ".uplc"; "-O"; "1" ])
    (dup_lk_expected source)

let t_dup_both_cli _ =
  let source = dup_both_source ~contract:"CBL61-DUPBOTH-CLI" in
  assert_cli_multi_cbl61 ~label:"cbl61-dupboth-cli" source
    (fun path -> [ "compile"; path; "-o"; path ^ ".uplc"; "-O"; "1" ])
    (dup_both_expected source)

let t_two_names_one_dup_cli _ =
  let source = two_names_one_dup_source ~contract:"CBL61-TWODUP-CLI" in
  (* Two clashing names: two CBL-61 lines, ordered by first WS
     declaration. *)
  let status, path, err =
    run_cli_argv ~label:"cbl61-twodup-cli" source (fun path ->
        [ "compile"; path; "-o"; path ^ ".uplc"; "-O"; "1" ])
  in
  assert_bool "cbl61-twodup-cli: CLI must exit non-zero" (status <> 0);
  assert_equal ~printer:string_of_int 2
    (count_occurrences "[CBL-61]" err)
    ~msg:("cbl61-twodup-cli: exactly two CBL-61 lines, got:\n" ^ err);
  let expected_lines =
    List.map
      (fun (name, ws_poss, lk_poss) ->
        let lk_line, lk_col = List.hd lk_poss in
        Printf.sprintf "%s:%d:%d: error: [CBL-61] %s" path lk_line
          (lk_col + 1)
          (cbl61_msg_multi name ws_poss lk_poss))
      (two_names_one_dup_expected source)
  in
  let expected_block = String.concat "\n" expected_lines in
  let found =
    try
      ignore
        (Str.search_forward (Str.regexp_string expected_block) err 0);
      true
    with Not_found -> false
  in
  assert_bool
    (Printf.sprintf
       "cbl61-twodup-cli: expected ordered CLI block %S in stderr:\n%s"
       expected_block err)
    found

let t_case_dup_cli _ =
  let source = case_dup_source ~contract:"CBL61-CASEDUP-CLI" in
  assert_cli_multi_cbl61 ~label:"cbl61-casedup-cli" source
    (fun path -> [ "compile"; path; "-o"; path ^ ".uplc"; "-O"; "1" ])
    (case_dup_expected source)

(* Reviewer R5 input on every CLI route: compile, run, blueprint and
   batch each fail with exactly the one CBL-61 line. *)
let dup_ws_route_argv = function
  | "compile" ->
      fun path -> [ "compile"; path; "-o"; path ^ ".uplc"; "-O"; "1" ]
  | "run" -> fun path -> [ "run"; path ]
  | "blueprint" ->
      fun path -> [ "blueprint"; path; "-o"; path ^ ".json" ]
  | "batch" ->
      fun path -> [ "batch"; path; "--output-dir"; path ^ ".batch-out" ]
  | route -> invalid_arg ("unknown route: " ^ route)

let t_dup_ws_route route _ =
  let label = "cbl61-dupws-" ^ route in
  let source = dup_ws_source ~contract:"CBL61-DUPWS-ROUTE" in
  assert_cli_multi_cbl61 ~label source (dup_ws_route_argv route)
    (dup_ws_expected source)

(* LSP route for R5-1: one ranged CBL-61 diagnostic per clashing name,
   at the first LINKAGE declaration of that name. *)
let assert_lsp_multi_cbl61s ~label source expected =
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename:(label ^ ".cabol") source
  in
  let cbl61 =
    List.filter
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        diagnostic.code = Some (`String "CBL-61"))
      diagnostics
  in
  assert_equal ~printer:string_of_int (List.length expected)
    (List.length cbl61)
    ~msg:(label ^ ": one LSP diagnostic per clashing name");
  List.iter2
    (fun (name, ws_poss, lk_poss)
         (diagnostic : Lsp.Types.Diagnostic.t) ->
      assert_equal
        (cbl61_msg_multi name ws_poss lk_poss)
        diagnostic.message
        ~msg:(label ^ ": LSP CBL-61 message");
      let lk_line, lk_col = List.hd lk_poss in
      assert_equal (lk_line - 1) diagnostic.range.start.line
        ~msg:(label ^ ": LSP range start line");
      assert_equal lk_col diagnostic.range.start.character
        ~msg:(label ^ ": LSP range start character"))
    expected cbl61

let t_dup_ws_lsp _ =
  let source = dup_ws_source ~contract:"CBL61-DUPWS-LSP" in
  assert_lsp_multi_cbl61s ~label:"cbl61-dupws-lsp" source
    (dup_ws_expected source)

let t_dup_lk_lsp _ =
  let source = dup_lk_source ~contract:"CBL61-DUPLK-LSP" in
  assert_lsp_multi_cbl61s ~label:"cbl61-duplk-lsp" source
    (dup_lk_expected source)

let t_dup_both_lsp _ =
  let source = dup_both_source ~contract:"CBL61-DUPBOTH-LSP" in
  assert_lsp_multi_cbl61s ~label:"cbl61-dupboth-lsp" source
    (dup_both_expected source)

let t_two_names_one_dup_lsp _ =
  let source = two_names_one_dup_source ~contract:"CBL61-TWODUP-LSP" in
  assert_lsp_multi_cbl61s ~label:"cbl61-twodup-lsp" source
    (two_names_one_dup_expected source)

let t_case_dup_lsp _ =
  let source = case_dup_source ~contract:"CBL61-CASEDUP-LSP" in
  assert_lsp_multi_cbl61s ~label:"cbl61-casedup-lsp" source
    (case_dup_expected source)

let suite =
  "cbl61_ws_linkage_clash" >::: [
    "WS-first order refused at the LINKAGE declaration" >:: t_ws_first;
    "LINKAGE via COPY refused at the copybook declaration"
    >:: t_linkage_copybook;
    "COPY later LINKAGE primary at the copybook" >:: t_copy_later;
    "COPY earlier WS primary still at LINKAGE" >:: t_copy_earlier;
    "two clashing names refuse CBL-77 at first bare reference"
    >:: t_two_clashes;
    "two clashing names qualified still CBL-61 both"
    >:: t_two_clashes_qualified;
    "three clashing names refuse CBL-77 at first bare reference"
    >:: t_three_clashes;
    "three clashing names qualified still CBL-61 all"
    >:: t_three_clashes_qualified;
    "CLI two clashing names one CBL-77 line" >:: t_two_clashes_cli;
    "CLI two clashing names qualified two CBL-61 lines"
    >:: t_two_clashes_qualified_cli;
    "CLI three clashing names one CBL-77 line" >:: t_three_clashes_cli;
    "CLI three clashing names qualified three CBL-61 lines"
    >:: t_three_clashes_qualified_cli;
    "LSP two clashing names one CBL-77 diagnostic" >:: t_two_clashes_lsp;
    "LSP two clashing names qualified two CBL-61 diagnostics"
    >:: t_two_clashes_qualified_lsp;
    "LSP three clashing names one CBL-77 diagnostic" >:: t_three_clashes_lsp;
    "LSP three clashing names qualified three CBL-61 diagnostics"
    >:: t_three_clashes_qualified_lsp;
    "COPY double inclusion UNTIL NOT reports own counter"
    >:: t_copy_vary_not;
    "COPY double inclusion body NOT reports own counter"
    >:: t_copy_vary_body_not;
    "nested levels clash" >:: t_nested;
    "case variants of the same name clash" >:: t_case_variant;
    "WS 88 with LINKAGE data compiles" >:: t_88_ws;
    "WS data with LINKAGE 88 compiles" >:: t_88_linkage;
    "FILLER in both sections compiles" >:: t_filler;
    "reviewer probe write refused as CBL-77" >:: t_probe_write;
    "reviewer probe write qualified still CBL-61" >:: t_probe_write_qualified;
    "reviewer probe loop write refused as CBL-77" >:: t_probe_loop_write;
    "reviewer probe loop write qualified still CBL-61"
    >:: t_probe_loop_write_qualified;
    "Midnight target has no CBL-61" >:: t_midnight_no_cbl61;
    "lowercase SEARCH VARYING over LINKAGE homonym refuses CBL-84"
    >:: t_search_case_refused;
    "same-case SEARCH binder write allowed" >:: t_search_same_case_allowed;
    "followed VARYING refused at the counter" >:: t_vary_followed;
    "last-statement VARYING refused at the counter" >:: t_vary_last;
    "IF-nested VARYING refused at the counter" >:: t_vary_nested;
    "LSP followed VARYING at the counter range"
    >:: t_vary_followed_lsp;
    "LSP last-statement VARYING at the counter range" >:: t_vary_last_lsp;
    "LSP IF-nested VARYING at the counter range" >:: t_vary_nested_lsp;
    "LSP shows CBL-61 at the later declaration" >:: t_cbl61_lsp;
    "R5 duplicate WS name one refusal" >:: t_dup_ws_name;
    "R5 duplicate LINKAGE name one refusal at first" >:: t_dup_lk_name;
    "R5 duplicates in both sections one refusal" >:: t_dup_both_sections;
    "R5 two names one duplicated two refusals" >:: t_two_names_one_dup;
    "R5 case-variant duplicates one refusal" >:: t_case_dup;
    "R5 CLI duplicate WS name one line" >:: t_dup_ws_cli;
    "R5 CLI duplicate LINKAGE name one line" >:: t_dup_lk_cli;
    "R5 CLI duplicates in both sections one line" >:: t_dup_both_cli;
    "R5 CLI two names one duplicated two lines" >:: t_two_names_one_dup_cli;
    "R5 CLI case-variant duplicates one line" >:: t_case_dup_cli;
    "R5 compile route duplicate WS name one line"
    >:: t_dup_ws_route "compile";
    "R5 run route duplicate WS name one line" >:: t_dup_ws_route "run";
    "R5 blueprint route duplicate WS name one line"
    >:: t_dup_ws_route "blueprint";
    "R5 batch route duplicate WS name one line"
    >:: t_dup_ws_route "batch";
    "R5 LSP duplicate WS name one diagnostic" >:: t_dup_ws_lsp;
    "R5 LSP duplicate LINKAGE name one diagnostic" >:: t_dup_lk_lsp;
    "R5 LSP duplicates in both sections one diagnostic"
    >:: t_dup_both_lsp;
    "R5 LSP two names one duplicated two diagnostics"
    >:: t_two_names_one_dup_lsp;
    "R5 LSP case-variant duplicates one diagnostic" >:: t_case_dup_lsp;
    "CLI reports CBL-61 and fails" >:: t_cbl61_cli;
    "CLI followed VARYING at the counter" >:: t_vary_followed_cli;
    "CLI last-statement VARYING at the counter" >:: t_vary_last_cli;
    "CLI IF-nested VARYING at the counter" >:: t_vary_nested_cli;
    "COPY collision reports the expansion's operand" >:: t_copy_collision;
  ]

let () = run_test_tt_main suite
