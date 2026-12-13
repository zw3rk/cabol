(** reg_CBL_data_array_remainder — DEBT-CBL-DATA-ARRAY-REMAINDER.

    Four verified gaps of the same theme in seams outside the
    builtin-args lane (all fail closed at runtime with pluc exit 6):

    G1. A WORKING-STORAGE OCCURS-group subordinate is itself a table
    column, but [build_var_init_list] bound it as a scalar while the
    flat indexed read path ([OpArrayAccess] over the subordinate name)
    walks [PHeadList]/[PTailList] over it: "Expected list constant".
    The fix binds each subordinate as a list of N element defaults (N
    = nearest enclosing OCCURS count) — the same [List Data]
    representation a flat OCCURS leaf gets. The existing PIC dispatch
    (conditions via [is_bytestring_expr], typed builtins via
    [array_elem_unwrap_primop]) then unwraps elements exactly like
    flat-array elements.

    G2. MOVE from an OCCURS element unwrapped with the unconditional
    [PUnIData] fallthrough, so a PIC X/A element reached the WS scalar
    as [unIData ((B ...))]: pluc exit 6. The fix dispatches on the
    element PIC through the shared [array_elem_unwrap_primop] decision
    ([PUnBData] for PIC X/A, [PUnIData] otherwise).

    G3. MOVE into an OCCURS element wrapped every stored scalar with
    [iData] ([ListUpdate], integer-only), so bytestring scalars stored
    into a PIC X/A array faulted with "Expected integer constant".
    The fix wraps with the destination PIC's constructor through the
    new [array_elem_wrap_primop] sibling, which delegates to the
    single shared element-kind decision; [ListUpdate] takes an
    optional wrap primop defaulting to [iData].

    G4. A LINKAGE scalar at the CONSTR-DATA tag position passed raw:
    only array operands routed through [unwrap_array_arg_by_pic], so a
    tag of 3 reached [PConstrData] as Data: pluc exit 6 "Expected
    integer constant". The fix routes the tag through
    [unwrap_integer_arg_if_linkage] (array operands keep the
    element-PIC rule, LINKAGE scalars unwrap, WS scalars stay raw).

    Each case below compiles a small contract in-process, evaluates
    the emitted UPLC with the real [pluc] on PATH (fail closed when
    absent), and pins the unwrap count in the emitted text (exactly
    one [unBData]/[unIData] per Data operand at a typed position: no
    missing unwrap, no double unwrap). The accept programs of the true
    regressions (G1 both kinds, G2 bytestring kind, G3 bytestring
    kind, G4 LINKAGE tag) fault with pluc exit 6 under the base
    compiler; the integer-kind MOVE and WS-scalar programs pass
    unchanged (their output is byte-identical before/after, pinned
    repo-wide by the survey). *)

open OUnit2
open Cabol_parser
open Cabol_cps

module Backend = Cabol_backend
module Opt = Cabol_common.Optimization_level

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    assert_failure
      "reg_CBL_data_array_remainder requires pluc on PATH; refusing \
       to silently skip"

let compile_source ~label ~source level =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse error: %s" label
           (Parse.format_error err))
  | Ok program -> (
      let cps, _synthetic_locs =
        Cir_fixture.lower_with_locations program
      in
      let field_info = Field_analysis.analyze_program program cps in
      let input : Backend.Backend_input.t =
        {
          program = cps;
          source_files =
            [ { path = label ^ ".cabol"; content = Some source } ];
          field_strategy = Backend.Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = None;
        }
      in
      let config =
        { (Backend.Backend_config.default ()) with optimization = level }
      in
      let outcome = Backend.Compile.compile_from_cps config input in
      match outcome.artifacts with
      | Some arts -> arts.Backend.Backend_artifacts.uplc_text
      | None ->
          assert_failure
            (Printf.sprintf "%s: compile failed: %s" label
               (String.concat "; "
                  (List.map Backend.Diagnostic.to_string
                     outcome.diagnostics))))

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_data_rem_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_data_rem_" ".out" in
      let stderr_path = Filename.temp_file "reg_data_rem_" ".err" in
      Fun.protect
        ~finally:(fun () ->
          (try Sys.remove stdout_path with Sys_error _ -> ());
          (try Sys.remove stderr_path with Sys_error _ -> ()))
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf "pluc --timeout 60 %s --arg %s > %s 2>%s"
                 (Filename.quote uplc_path) (Filename.quote arg)
                 (Filename.quote stdout_path)
                 (Filename.quote stderr_path))
          in
          let err =
            try read_file stderr_path with Sys_error _ -> ""
          in
          (status, read_file stdout_path ^ "\n[stderr]\n" ^ err)))

let count_sub needle haystack =
  let n = String.length needle and h = String.length haystack in
  let rec go i acc =
    if i + n > h then acc
    else if String.sub haystack i n = needle then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

(* Spending context whose datum is [datum_data] (UPLC Data text). *)
let spending_arg datum_data =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [%s]]]))"
    txinfo datum_data

(* Datum for programs that never read LINKAGE: the INPUT-DATA shape
   the preamble walk expects, value unused. *)
let unused_datum_arg = spending_arg "Constr 0 [Constr 0 [I 0]]"

let ws_linkage_unused =
  {|
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 INPUT-DATA.
          15 WS-LIMIT PIC 9(5).
|}

let prog ~id ~ws ~linkage body =
  Printf.sprintf
    {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. %s.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
%s
%s
       PROCEDURE DIVISION.
       MAIN-LOGIC.
%s
       END CONTRACT %s.
|}
    id ws linkage body id

let check_accept ~label ~uplc ~arg =
  let status, out = eval_uplc uplc arg in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT (status 0), got %d out %s"
       label status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0)

let check_reject ~label ~uplc ~arg =
  let status, out = eval_uplc uplc arg in
  assert_bool
    (Printf.sprintf "%s: expected REJECT (status <> 0), got %d out %s"
       label status
       (String.sub out 0 (min 200 (String.length out))))
    (status <> 0);
  (* Pin the intended outcome: the reject must come from the script's
     own error term, not from a builtin type mismatch. Pre-fix, the
     reject legs of the array tests faulted with pluc exit 6
     "Type mismatch: Expected ..." (the array element reached the
     builtin as raw Data); post-fix they must reach the ELSE branch
     and fail in the script's own error term instead. *)
  assert_bool
    (Printf.sprintf
       "%s: reject must be the script error term, not a type mismatch, \
        got %s" label
       (String.sub out 0 (min 200 (String.length out))))
    (count_sub "Type mismatch" out = 0 && count_sub "Expected " out = 0);
  assert_bool
    (Printf.sprintf "%s: reject must reach the script error term, got %s"
       label
       (String.sub out 0 (min 200 (String.length out))))
    (count_sub "Encountered error term" out > 0)

let check_unwrap_counts ~label ~uplc ~unb ~uni =
  let got_b = count_sub "unBData" uplc
  and got_i = count_sub "unIData" uplc in
  assert_equal ~printer:string_of_int ~msg:(label ^ ": unBData count") unb got_b;
  assert_equal ~printer:string_of_int ~msg:(label ^ ": unIData count") uni got_i

(* G1, integer kind: writes, reads and a CONS site over an OCCURS-group
   integer subordinate. Pre-fix every indexed access walked
   headList/tailList over the scalar binding: pluc exit 6 "Expected
   list constant" (reads at :857, writes at :692, CONS at :945 of
   CU-229). Post-fix the subordinate is a 3-list: the static write
   wraps with iData, the MOVE-to-scalar read unwraps once (uni:1 below
   counts that read), and CONS-BYTES unwraps both elements (one more
   uni, one unb). *)
let ws_group_both =
  {|
       01 WS-PROOF-TABLE.
          05 WS-STEP-ROW OCCURS 3 TIMES.
             10 WS-R-NIBBLE PIC S9(4) USAGE COMP-5.
             10 WS-R-PREFIX PIC X(1).
       01 WS-N   PIC S9(4) USAGE COMP-5 VALUE 0.
       01 WS-OUT PIC X(4).
|}

let test_g1_group_int_write_read_cons _ =
  require_pluc ();
  let accept_src =
    prog ~id:"REG-REM-G1" ~ws:ws_group_both ~linkage:ws_linkage_unused
      {|           MOVE 65 TO WS-R-NIBBLE (2).
           MOVE "B" TO WS-R-PREFIX (2).
           MOVE WS-R-NIBBLE (2) TO WS-N.
           IF WS-N IS NOT EQUAL TO 65
               REJECT
           END-IF.
           MOVE FUNCTION CONS-BYTES(WS-R-NIBBLE (2), WS-R-PREFIX (2))
               TO WS-OUT.
           IF FUNCTION EQ-INTEGER(FUNCTION LENGTH-BYTESTRING(WS-OUT), 2)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"rem-g1" ~source:accept_src Opt.O1 in
  check_accept ~label:"rem-g1" ~uplc ~arg:unused_datum_arg;
  check_unwrap_counts ~label:"rem-g1" ~uplc ~unb:1 ~uni:2;
  (* value-real: a wrong expectation rejects in the script's own
     error term, not in a list walk. *)
  let reject_src =
    prog ~id:"REG-REM-G1NE" ~ws:ws_group_both ~linkage:ws_linkage_unused
      {|           MOVE 65 TO WS-R-NIBBLE (2).
           MOVE "B" TO WS-R-PREFIX (2).
           MOVE WS-R-NIBBLE (2) TO WS-N.
           IF WS-N IS NOT EQUAL TO 66
               REJECT
           ELSE
               ACCEPT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"rem-g1ne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"rem-g1ne" ~uplc:uplc_r ~arg:unused_datum_arg

(* G1, bytestring kind: a PIC X subordinate moved to a scalar.
   Pre-fix the indexed read walked headList/tailList over the scalar
   binding: pluc exit 6. Post-fix the element unwraps once (unb:1);
   the EQUALS-BYTES operands are native and add no unwrap. *)
let test_g1_group_bytes_to_scalar _ =
  require_pluc ();
  let ws =
    {|
       01 WS-PROOF-TABLE.
          05 WS-STEP-ROW OCCURS 3 TIMES.
             10 WS-R-NIBBLE PIC S9(4) USAGE COMP-5.
             10 WS-R-PREFIX PIC X(1).
       01 WS-B PIC X(1).
|}
  in
  let accept_src =
    prog ~id:"REG-REM-G1B" ~ws ~linkage:ws_linkage_unused
      {|           MOVE "B" TO WS-R-PREFIX (1).
           MOVE WS-R-PREFIX (1) TO WS-B.
           IF FUNCTION EQUALS-BYTES(WS-B, "B")
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"rem-g1b" ~source:accept_src Opt.O1 in
  check_accept ~label:"rem-g1b" ~uplc ~arg:unused_datum_arg;
  check_unwrap_counts ~label:"rem-g1b" ~uplc ~unb:1 ~uni:0;
  (* value-real: a different byte rejects in the script's own
     error term. *)
  let reject_src =
    prog ~id:"REG-REM-G1BNE" ~ws ~linkage:ws_linkage_unused
      {|           MOVE "B" TO WS-R-PREFIX (1).
           MOVE WS-R-PREFIX (1) TO WS-B.
           IF FUNCTION EQUALS-BYTES(WS-B, "C")
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"rem-g1bne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"rem-g1bne" ~uplc:uplc_r ~arg:unused_datum_arg

(* G1, dynamic index: the CU-229 spelling (WS-K/WS-ROW are WS scalar
   cursors). The dynamic write walks the fix-combinator updater and
   the dynamic read walks the finder; both over the subordinate list.
   Pre-fix the updater faulted on the scalar binding: pluc exit 6. *)
let test_g1_group_dynamic_index _ =
  require_pluc ();
  let ws =
    {|
       01 WS-PROOF-TABLE.
          05 WS-STEP-ROW OCCURS 3 TIMES.
             10 WS-R-NIBBLE PIC S9(4) USAGE COMP-5.
             10 WS-R-PREFIX PIC X(1).
       01 WS-K PIC S9(4) USAGE COMP-5 VALUE 1.
       01 WS-N PIC S9(4) USAGE COMP-5 VALUE 0.
|}
  in
  let accept_src =
    prog ~id:"REG-REM-G1D" ~ws ~linkage:ws_linkage_unused
      {|           MOVE 66 TO WS-R-NIBBLE (WS-K).
           MOVE WS-R-NIBBLE (WS-K) TO WS-N.
           IF WS-N IS EQUAL TO 66
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"rem-g1d" ~source:accept_src Opt.O1 in
  check_accept ~label:"rem-g1d" ~uplc ~arg:unused_datum_arg;
  (* uni:1 is the dynamic-read unwrap; the dynamic write wraps with
     iData (a wrap, not an unwrap) and the WS-K index is native. *)
  check_unwrap_counts ~label:"rem-g1d" ~uplc ~unb:0 ~uni:1;
  (* value-real: a wrong expectation rejects in the script's own
     error term. *)
  let reject_src =
    prog ~id:"REG-REM-G1DNE" ~ws ~linkage:ws_linkage_unused
      {|           MOVE 66 TO WS-R-NIBBLE (WS-K).
           MOVE WS-R-NIBBLE (WS-K) TO WS-N.
           IF WS-N IS EQUAL TO 67
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"rem-g1dne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"rem-g1dne" ~uplc:uplc_r ~arg:unused_datum_arg

(* G2, bytestring kind: MOVE from a PIC X array element into a WS
   scalar. Pre-fix the source unwrapped with unIData: pluc exit 6
   "unIData((B ...))". Post-fix it unwraps once with unBData (unb:1);
   the EQUALS-BYTES operands are native. *)
let test_g2_bytes_element_to_scalar _ =
  require_pluc ();
  let ws =
    {|
       01 WS-A PIC X(2) OCCURS 3 TIMES VALUE "AB".
       01 WS-X PIC X(2).
|}
  in
  let accept_src =
    prog ~id:"REG-REM-G2B" ~ws ~linkage:ws_linkage_unused
      {|           MOVE WS-A (1) TO WS-X.
           IF FUNCTION EQUALS-BYTES(WS-X, "AB")
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"rem-g2b" ~source:accept_src Opt.O1 in
  check_accept ~label:"rem-g2b" ~uplc ~arg:unused_datum_arg;
  check_unwrap_counts ~label:"rem-g2b" ~uplc ~unb:1 ~uni:0;
  (* value-real: overwriting the second element with "CD" makes the
     "AB" comparison reject in the script's own error term. *)
  let reject_src =
    prog ~id:"REG-REM-G2BNE" ~ws ~linkage:ws_linkage_unused
      {|           MOVE "CD" TO WS-A (2).
           MOVE WS-A (2) TO WS-X.
           IF FUNCTION EQUALS-BYTES(WS-X, "AB")
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"rem-g2bne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"rem-g2bne" ~uplc:uplc_r ~arg:unused_datum_arg

(* G2, integer kind: MOVE from a PIC 9 array element into a WS scalar.
   This already worked at base (the old fallthrough was unIData) and
   must keep exactly its one unwrap: no change, no double unwrap. *)
let test_g2_int_element_to_scalar _ =
  require_pluc ();
  let ws =
    {|
       01 WS-I PIC S9(4) USAGE COMP-5 OCCURS 3 TIMES VALUE 41.
       01 WS-N PIC S9(4) USAGE COMP-5 VALUE 0.
|}
  in
  let accept_src =
    prog ~id:"REG-REM-G2I" ~ws ~linkage:ws_linkage_unused
      {|           MOVE WS-I (1) TO WS-N.
           IF FUNCTION EQ-INTEGER(WS-N, 41)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"rem-g2i" ~source:accept_src Opt.O1 in
  check_accept ~label:"rem-g2i" ~uplc ~arg:unused_datum_arg;
  check_unwrap_counts ~label:"rem-g2i" ~uplc ~unb:0 ~uni:1;
  let reject_src =
    prog ~id:"REG-REM-G2INE" ~ws ~linkage:ws_linkage_unused
      {|           MOVE WS-I (1) TO WS-N.
           IF FUNCTION EQ-INTEGER(WS-N, 42)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"rem-g2ine" ~source:reject_src Opt.O1
  in
  check_reject ~label:"rem-g2ine" ~uplc:uplc_r ~arg:unused_datum_arg

(* A LINKAGE scalar at the same MOVE-source position keeps exactly
   its one pre-existing unwrap (the OpIdentifier arm): the G2 edit
   only adds array arms, so this pins no double unwrap. *)
let linkage_move_source =
  {|
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 LK-DATUM.
          15 LKBS PIC X(2).
          15 LKN  PIC S9(4) USAGE COMP-5.
|}

let test_linkage_scalar_move_source_single_unwrap _ =
  require_pluc ();
  let ws =
    {|
       01 WS-X PIC X(2).
       01 WS-N PIC S9(4) USAGE COMP-5 VALUE 0.
|}
  in
  let arg = spending_arg "Constr 0 [B #4142, I 41]" in
  let bs_src =
    prog ~id:"REG-REM-LKSB" ~ws ~linkage:linkage_move_source
      {|           MOVE LKBS TO WS-X.
           IF FUNCTION EQUALS-BYTES(WS-X, "AB")
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_b =
    compile_source ~label:"rem-lksb" ~source:bs_src Opt.O1
  in
  check_unwrap_counts ~label:"rem-lksb" ~uplc:uplc_b ~unb:1 ~uni:0;
  check_accept ~label:"rem-lksb" ~uplc:uplc_b ~arg;
  let n_src =
    prog ~id:"REG-REM-LKSN" ~ws ~linkage:linkage_move_source
      {|           MOVE LKN TO WS-N.
           IF FUNCTION EQ-INTEGER(WS-N, 41)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_n = compile_source ~label:"rem-lksn" ~source:n_src Opt.O1 in
  check_unwrap_counts ~label:"rem-lksn" ~uplc:uplc_n ~unb:0 ~uni:1;
  check_accept ~label:"rem-lksn" ~uplc:uplc_n ~arg

(* G3, bytestring kind: MOVE a bytestring scalar into a PIC X array
   element. Pre-fix the stored scalar wrapped with iData: pluc exit 6
   "Expected integer constant". Post-fix it wraps with bData; the
   read back unwraps once (unb:1). *)
let test_g3_bytes_scalar_to_element _ =
  require_pluc ();
  let ws =
    {|
       01 WS-X PIC X(2) VALUE "AB".
       01 WS-A PIC X(2) OCCURS 3 TIMES.
|}
  in
  let accept_src =
    prog ~id:"REG-REM-G3B" ~ws ~linkage:ws_linkage_unused
      {|           MOVE WS-X TO WS-A (2).
           IF FUNCTION EQUALS-BYTES(WS-A (2), "AB")
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"rem-g3b" ~source:accept_src Opt.O1 in
  check_accept ~label:"rem-g3b" ~uplc ~arg:unused_datum_arg;
  check_unwrap_counts ~label:"rem-g3b" ~uplc ~unb:1 ~uni:0;
  (* value-real: a different literal rejects in the script's own
     error term. *)
  let reject_src =
    prog ~id:"REG-REM-G3BNE" ~ws ~linkage:ws_linkage_unused
      {|           MOVE WS-X TO WS-A (2).
           IF FUNCTION EQUALS-BYTES(WS-A (2), "AC")
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"rem-g3bne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"rem-g3bne" ~uplc:uplc_r ~arg:unused_datum_arg

(* G3, integer kind: MOVE an integer scalar into a PIC 9 array
   element. This already worked at base (iData is the ListUpdate
   default) and must keep exactly its one read unwrap. *)
let test_g3_int_scalar_to_element _ =
  require_pluc ();
  let ws =
    {|
       01 WS-I PIC S9(4) USAGE COMP-5 OCCURS 3 TIMES.
       01 WS-N PIC S9(4) USAGE COMP-5 VALUE 0.
|}
  in
  let accept_src =
    prog ~id:"REG-REM-G3I" ~ws ~linkage:ws_linkage_unused
      {|           MOVE 41 TO WS-I (2).
           MOVE WS-I (2) TO WS-N.
           IF FUNCTION EQ-INTEGER(WS-N, 41)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"rem-g3i" ~source:accept_src Opt.O1 in
  check_accept ~label:"rem-g3i" ~uplc ~arg:unused_datum_arg;
  (* uni:1 is the MOVE-to-scalar read unwrap; the MOVE-to-element
     write wraps (iData), it does not unwrap. *)
  check_unwrap_counts ~label:"rem-g3i" ~uplc ~unb:0 ~uni:1;
  let reject_src =
    prog ~id:"REG-REM-G3INE" ~ws ~linkage:ws_linkage_unused
      {|           MOVE 41 TO WS-I (2).
           MOVE WS-I (2) TO WS-N.
           IF FUNCTION EQ-INTEGER(WS-N, 42)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"rem-g3ine" ~source:reject_src Opt.O1
  in
  check_reject ~label:"rem-g3ine" ~uplc:uplc_r ~arg:unused_datum_arg

(* G4 linkage: the linkage declaration shared by the tag tests. *)
let constr_tag_linkage_scalar =
  {|
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 LK-DATUM.
          15 LK-TAG PIC S9(4) USAGE COMP-5.
          15 LK-FIELDS USAGE DATA.
          15 LK-EXPECTED USAGE DATA.
|}

(* G4: a LINKAGE scalar at the CONSTR-DATA tag position. Pre-fix the
   tag passed raw: pluc exit 6 "Expected integer constant" (the WS
   scalar works, the array tags were fixed by the builtin-args lane).
   Post-fix the tag unwraps once with unIData (uni:1) and the built
   constructor compares equal. *)
let test_g4_linkage_scalar_tag _ =
  require_pluc ();
  let ws =
    {|
       01 WS-DATA USAGE DATA.
|}
  in
  let arg = spending_arg "Constr 0 [I 3, List [], Constr 3 []]" in
  let accept_src =
    prog ~id:"REG-REM-G4LK" ~ws ~linkage:constr_tag_linkage_scalar
      {|           MOVE FUNCTION CONSTR-DATA(LK-TAG, LK-FIELDS) TO WS-DATA.
           IF FUNCTION EQ-DATA(WS-DATA, LK-EXPECTED)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"rem-g4lk" ~source:accept_src Opt.O1 in
  check_accept ~label:"rem-g4lk" ~uplc ~arg;
  check_unwrap_counts ~label:"rem-g4lk" ~uplc ~unb:0 ~uni:1;
  (* value-real: tag 4 builds Constr 4 [], which differs from the
     expected Constr 3 [] — the script's own error term. *)
  let arg4 = spending_arg "Constr 0 [I 4, List [], Constr 3 []]" in
  let reject_src =
    prog ~id:"REG-REM-G4LKNE" ~ws ~linkage:constr_tag_linkage_scalar
      {|           MOVE FUNCTION CONSTR-DATA(LK-TAG, LK-FIELDS) TO WS-DATA.
           IF FUNCTION EQ-DATA(WS-DATA, LK-EXPECTED)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"rem-g4lkne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"rem-g4lkne" ~uplc:uplc_r ~arg:arg4

(* G4 identity: a WS scalar tag is native and keeps emitting no
   unwrap, before and after the fix. *)
let test_g4_ws_scalar_tag_no_unwrap _ =
  require_pluc ();
  let ws =
    {|
       01 WS-TAG  PIC S9(4) USAGE COMP-5 VALUE 3.
       01 WS-DATA USAGE DATA.
|}
  in
  let linkage =
    {|
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 LK-DATUM.
          15 LK-FIELDS USAGE DATA.
          15 LK-EXPECTED USAGE DATA.
|}
  in
  let arg = spending_arg "Constr 0 [List [], Constr 3 []]" in
  let accept_src =
    prog ~id:"REG-REM-G4WS" ~ws ~linkage
      {|           MOVE FUNCTION CONSTR-DATA(WS-TAG, LK-FIELDS) TO WS-DATA.
           IF FUNCTION EQ-DATA(WS-DATA, LK-EXPECTED)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"rem-g4ws" ~source:accept_src Opt.O1 in
  check_accept ~label:"rem-g4ws" ~uplc ~arg;
  check_unwrap_counts ~label:"rem-g4ws" ~uplc ~unb:0 ~uni:0

let () =
  run_test_tt_main
    ("reg-CBL-data-array-remainder"
    >::: [
           "G1 WS group int subordinate write/read/CONS"
             >:: test_g1_group_int_write_read_cons;
           "G1 WS group bytes subordinate to scalar"
             >:: test_g1_group_bytes_to_scalar;
           "G1 WS group subordinate dynamic index"
             >:: test_g1_group_dynamic_index;
           "G2 PIC X array element to scalar"
             >:: test_g2_bytes_element_to_scalar;
           "G2 PIC 9 array element to scalar (identity)"
             >:: test_g2_int_element_to_scalar;
           "LINKAGE scalar MOVE source keeps one unwrap"
             >:: test_linkage_scalar_move_source_single_unwrap;
           "G3 bytestring scalar into PIC X element"
             >:: test_g3_bytes_scalar_to_element;
           "G3 integer scalar into PIC 9 element (identity)"
             >:: test_g3_int_scalar_to_element;
           "G4 LINKAGE scalar CONSTR-DATA tag"
             >:: test_g4_linkage_scalar_tag;
           "G4 WS scalar CONSTR-DATA tag (identity)"
             >:: test_g4_ws_scalar_tag_no_unwrap;
         ])
