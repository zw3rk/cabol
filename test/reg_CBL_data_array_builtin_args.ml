(** reg_CBL_data_array_builtin_args — DEBT-CBL-DATA-ARRAY-BUILTIN-ARGS.

    A WORKING-STORAGE OCCURS array element is stored as Plutus Data
    ([List Data] built by [build_data_list_init]), and so is every
    LINKAGE OCCURS element. The non-builtin typed reads unwrap it:
    arithmetic via [is_linkage_field_expr] + [maybe_unwrap_int], and
    conditions via the same needs-unwrap rule with the
    [is_bytestring_expr] PIC dispatch ([PUnBData] for PIC X/A,
    [PUnIData] otherwise). But [prepare_native_args] in
    [src/cps/transform_expr.ml] unwrapped only scalar/qualified
    LINKAGE operands, so an array element at a typed FUNCTION position
    reached the builtin as raw Data and faulted at runtime (pluc exit
    6: "Type mismatch: Expected bytestring/integer constant"). The fix
    unwraps [OpArrayAccess]/[OpQualifiedArray] operands exactly like
    the existing typed reads (always Data; primop by declared PIC),
    while Data positions ([lift_data_arg]) keep the raw element. The
    same encoding defect made [wrap_as_data] wrap every OCCURS
    initial element with [iData], so a PIC X array (e.g. CU-145's
    [VALUE SPACES], which parses to [OpLiteral ""]) faulted at
    init. The fix wraps by scalar kind ([bData] for bytestrings).

    Each case below compiles a small contract in-process, evaluates
    the emitted UPLC with the real [pluc] on PATH (fail closed when
    absent), and pins the unwrap count in the emitted text (exactly
    one [unBData]/[unIData] per unwrapped operand: no missing unwrap,
    no double unwrap). Pre-fix every array case faults with pluc
    exit 6; the scalar/LINKAGE cases pass unchanged (output identity
    for everything else is established repo-wide by the survey). *)

open OUnit2
open Cabol_parser
open Cabol_cps

module Backend = Cabol_backend
module Opt = Cabol_common.Optimization_level

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    assert_failure
      "reg_CBL_data_array_builtin_args requires pluc on PATH; refusing \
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
  let uplc_path = Filename.temp_file "reg_data_arr_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_data_arr_" ".out" in
      let stderr_path = Filename.temp_file "reg_data_arr_" ".err" in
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
   the preamble preamble walk expects, value unused. *)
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
     and fail in the script's own error term instead. The negative
     absence checks alone still accept OTHER builtin faults (e.g.
     divideInteger 1 0 exits 6 with "Division by zero", which contains
     neither marker), so require the positive "Encountered error term"
     marker as well. *)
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

(* CU-145 shape: flat WS PIC X array element at a bytestring
   position. Pre-fix the EQUALS-BYTES builtin received raw Data
   (and the VALUE "AB" initializer itself was iData-wrapped):
   pluc exit 6. *)
let test_ws_bytes_array_at_equals_bytes _ =
  require_pluc ();
  let ws =
    {|
       01 WS-BS-ARR PIC X(2) OCCURS 3 TIMES VALUE "AB".
       01 WS-BS     PIC X(2) VALUE "AB".
|}
  in
  let accept_src =
    prog ~id:"REG-ARR-BSEQ" ~ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQUALS-BYTES(WS-BS-ARR(2), WS-BS)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"arr-bseq" ~source:accept_src Opt.O1 in
  check_accept ~label:"arr-bseq" ~uplc ~arg:unused_datum_arg;
  check_unwrap_counts ~label:"arr-bseq" ~uplc ~unb:1 ~uni:0;
  (* value-real: a mismatched literal rejects *)
  let reject_src =
    prog ~id:"REG-ARR-BSNE" ~ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQUALS-BYTES(WS-BS-ARR(2), "AC")
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-bsne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-bsne" ~uplc:uplc_r ~arg:unused_datum_arg

(* PIC 9 flat array element at an integer position. Pre-fix the
   EQ-INTEGER builtin received raw Data: pluc exit 6. *)
let test_ws_int_array_at_eq_integer _ =
  require_pluc ();
  let ws =
    {|
       01 WS-INT-ARR PIC S9(4) USAGE COMP-5 OCCURS 3 TIMES VALUE 41.
|}
  in
  let accept_src =
    prog ~id:"REG-ARR-IEQ" ~ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQ-INTEGER(WS-INT-ARR(2), 41)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"arr-ieq" ~source:accept_src Opt.O1 in
  check_accept ~label:"arr-ieq" ~uplc ~arg:unused_datum_arg;
  check_unwrap_counts ~label:"arr-ieq" ~uplc ~unb:0 ~uni:1;
  let reject_src =
    prog ~id:"REG-ARR-INE" ~ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQ-INTEGER(WS-INT-ARR(2), 42)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-ine" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-ine" ~uplc:uplc_r ~arg:unused_datum_arg

(* CU-229 shape: OCCURS-group subordinate reads (integer nibble,
   bytestring prefix) at CONS-BYTES positions. The group lives in
   LINKAGE (datum), whose subordinate reads yield Data elements;
   cons(65, "AB") is three bytes long. Pre-fix both builtins
   received raw Data: pluc exit 6.
   Note: the same spelling over a WORKING-STORAGE OCCURS group faults
   deeper (the subordinate is scalar-bound; headList over it fails
   with "Expected list constant" before any builtin runs) — a
   separate remainder recorded in DEBT, not this seam. *)
let test_group_subfields_at_cons_bytes _ =
  require_pluc ();
  let ws =
    {|
       01 WS-OUT PIC X(4).
|}
  in
  let linkage =
    {|
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 LK-TABLE.
          15 LK-ROW OCCURS 3 TIMES.
             20 LK-NIB PIC S9(4) USAGE COMP-5.
             20 LK-FX  PIC X(1).
|}
  in
  let arg =
    spending_arg "Constr 0 [List [Constr 0 [I 65, B #4142]]]"
  in
  let accept_src =
    prog ~id:"REG-ARR-CONS" ~ws ~linkage
      {|           MOVE FUNCTION CONS-BYTES(LK-NIB(1), LK-FX(1)) TO WS-OUT.
           IF FUNCTION EQ-INTEGER(FUNCTION LENGTH-BYTESTRING(WS-OUT), 3)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc =
    compile_source ~label:"arr-cons" ~source:accept_src Opt.O1
  in
  check_accept ~label:"arr-cons" ~uplc ~arg;
  check_unwrap_counts ~label:"arr-cons" ~uplc ~unb:1 ~uni:1;
  let reject_src =
    prog ~id:"REG-ARR-CONSNE" ~ws ~linkage
      {|           MOVE FUNCTION CONS-BYTES(LK-NIB(1), LK-FX(1)) TO WS-OUT.
           IF FUNCTION EQ-INTEGER(FUNCTION LENGTH-BYTESTRING(WS-OUT), 4)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-consne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-consne" ~uplc:uplc_r ~arg

(* CU-230 WS-COEFF shape: integer array element as the scalar of
   G2-SCALARMUL. Multiplying by 1 is the identity, so the scaled
   point equals the hashed point. Pre-fix the scalar position
   received raw Data: pluc exit 6. *)
let test_ws_int_array_at_bls_scalarmul _ =
  require_pluc ();
  let ws =
    {|
       01 WS-COEFF  PIC S9(4) USAGE COMP-5 OCCURS 2 TIMES VALUE 1.
       01 WS-PT     PIC X(1).
       01 WS-SCALED PIC X(1).
|}
  in
  let accept_src =
    prog ~id:"REG-ARR-BLSSM" ~ws ~linkage:ws_linkage_unused
      {|           MOVE FUNCTION BLS12-381-G2-HASHTOGROUP("msg", "dst") TO WS-PT.
           MOVE FUNCTION BLS12-381-G2-SCALARMUL(WS-COEFF(1), WS-PT)
               TO WS-SCALED.
           IF FUNCTION BLS12-381-G2-EQUAL(WS-SCALED, WS-PT)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc =
    compile_source ~label:"arr-blssm" ~source:accept_src Opt.O1
  in
  check_accept ~label:"arr-blssm" ~uplc ~arg:unused_datum_arg;
  check_unwrap_counts ~label:"arr-blssm" ~uplc ~unb:0 ~uni:1;
  (* value-real: scaling the element by 2 (integer array writes
     wrap correctly) moves off the point, so this rejects *)
  let reject_src =
    prog ~id:"REG-ARR-BLSSMNE" ~ws ~linkage:ws_linkage_unused
      {|           MOVE 2 TO WS-COEFF(1).
           MOVE FUNCTION BLS12-381-G2-HASHTOGROUP("msg", "dst") TO WS-PT.
           MOVE FUNCTION BLS12-381-G2-SCALARMUL(WS-COEFF(1), WS-PT)
               TO WS-SCALED.
           IF FUNCTION BLS12-381-G2-EQUAL(WS-SCALED, WS-PT)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-blssmne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-blssmne" ~uplc:uplc_r ~arg:unused_datum_arg

(* PIC X array elements at a BLS bytestring position: the hashed
   point over array bytes equals the hashed point over the same
   literals. Pre-fix the position received raw Data (and the PIC X
   initializers were iData-wrapped): pluc exit 6. *)
let test_ws_bytes_arrays_at_bls_hashtogroup _ =
  require_pluc ();
  let ws =
    {|
       01 WS-DST PIC X(3) OCCURS 2 TIMES VALUE "dst".
       01 WS-MSG PIC X(3) OCCURS 2 TIMES VALUE "msg".
       01 WS-A   PIC X(1).
       01 WS-B   PIC X(1).
|}
  in
  let accept_src =
    prog ~id:"REG-ARR-BLSHG" ~ws ~linkage:ws_linkage_unused
      {|           MOVE FUNCTION BLS12-381-G2-HASHTOGROUP(WS-DST(1), WS-MSG(1))
               TO WS-A.
           MOVE FUNCTION BLS12-381-G2-HASHTOGROUP("dst", "msg") TO WS-B.
           IF FUNCTION BLS12-381-G2-EQUAL(WS-A, WS-B)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc =
    compile_source ~label:"arr-blshg" ~source:accept_src Opt.O1
  in
  check_accept ~label:"arr-blshg" ~uplc ~arg:unused_datum_arg;
  check_unwrap_counts ~label:"arr-blshg" ~uplc ~unb:2 ~uni:0;
  (* value-real: a different message hashes to a different point *)
  let reject_src =
    prog ~id:"REG-ARR-BLSHGNE" ~ws ~linkage:ws_linkage_unused
      {|           MOVE FUNCTION BLS12-381-G2-HASHTOGROUP(WS-DST(1), WS-MSG(1))
               TO WS-A.
           MOVE FUNCTION BLS12-381-G2-HASHTOGROUP("dst", "msh") TO WS-B.
           IF FUNCTION BLS12-381-G2-EQUAL(WS-A, WS-B)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-blshgne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-blshgne" ~uplc:uplc_r ~arg:unused_datum_arg

(* CU-230 G2-POWER shape: a LINKAGE OCCURS array element at a BLS
   bytestring position. The datum carries two "dst" byte-strings;
   hashing the element equals hashing the literal. Pre-fix the
   position received raw Data: pluc exit 6. *)
let test_linkage_bytes_array_at_bls_hashtogroup _ =
  require_pluc ();
  let ws =
    {|
       01 WS-A PIC X(1).
       01 WS-B PIC X(1).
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
          15 LKDST PIC X(3) OCCURS 2 TIMES.
|}
  in
  let accept_src =
    prog ~id:"REG-ARR-LKBS" ~ws ~linkage
      {|           MOVE FUNCTION BLS12-381-G2-HASHTOGROUP(LKDST(1), "msg")
               TO WS-A.
           MOVE FUNCTION BLS12-381-G2-HASHTOGROUP("dst", "msg") TO WS-B.
           IF FUNCTION BLS12-381-G2-EQUAL(WS-A, WS-B)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"arr-lkbs" ~source:accept_src Opt.O1 in
  let arg = spending_arg "Constr 0 [List [B #647374, B #647374]]" in
  check_accept ~label:"arr-lkbs" ~uplc ~arg;
  (* unb:2 = 1 CIR preamble/datum-scope unwrap (baseline) + 1 for the
     array element at the hash position. *)
  check_unwrap_counts ~label:"arr-lkbs" ~uplc ~unb:2 ~uni:0;
  (* value-real: the second element reads its own bytes *)
  let second_src =
    prog ~id:"REG-ARR-LKBS2" ~ws ~linkage
      {|           MOVE FUNCTION BLS12-381-G2-HASHTOGROUP(LKDST(2), "msg")
               TO WS-A.
           MOVE FUNCTION BLS12-381-G2-HASHTOGROUP("dst", "msg") TO WS-B.
           IF FUNCTION BLS12-381-G2-EQUAL(WS-A, WS-B)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_2 =
    compile_source ~label:"arr-lkbs2" ~source:second_src Opt.O1
  in
  check_accept ~label:"arr-lkbs2" ~uplc:uplc_2 ~arg

(* Output identity for non-array operands: a scalar WS item at a
   typed position emits no unwrap (WS scalars are native), so these
   programs compile byte-identically before and after the fix. *)
let test_ws_scalars_emit_no_unwrap _ =
  require_pluc ();
  let ws =
    {|
       01 WS-BS PIC X(2) VALUE "AB".
       01 WS-N  PIC S9(4) USAGE COMP-5 VALUE 41.
|}
  in
  let bs_src =
    prog ~id:"REG-ARR-WSBS" ~ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQUALS-BYTES(WS-BS, "AB")
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_b =
    compile_source ~label:"arr-wsbs" ~source:bs_src Opt.O1
  in
  check_accept ~label:"arr-wsbs" ~uplc:uplc_b ~arg:unused_datum_arg;
  check_unwrap_counts ~label:"arr-wsbs" ~uplc:uplc_b ~unb:0 ~uni:0;
  let n_src =
    prog ~id:"REG-ARR-WSN" ~ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQ-INTEGER(WS-N, 41)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_n = compile_source ~label:"arr-wsn" ~source:n_src Opt.O1 in
  check_unwrap_counts ~label:"arr-wsn" ~uplc:uplc_n ~unb:0 ~uni:0;
  check_accept ~label:"arr-wsn" ~uplc:uplc_n ~arg:unused_datum_arg

(* A scalar LINKAGE item at the same positions keeps exactly its one
   pre-existing unwrap (no double unwrap from the fix, which only
   adds array arms). *)
let test_linkage_scalars_keep_single_unwrap _ =
  require_pluc ();
  let ws =
    {|
       01 WS-X PIC X(2) VALUE "AB".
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
          15 LKBS PIC X(2).
          15 LKN  PIC S9(4) USAGE COMP-5.
|}
  in
  let arg = spending_arg "Constr 0 [B #4142, I 41]" in
  let bs_src =
    prog ~id:"REG-ARR-LKSBS" ~ws ~linkage
      {|           IF FUNCTION EQUALS-BYTES(LKBS, "AB")
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_b =
    compile_source ~label:"arr-lksbs" ~source:bs_src Opt.O1
  in
  check_unwrap_counts ~label:"arr-lksbs" ~uplc:uplc_b ~unb:1 ~uni:0;
  check_accept ~label:"arr-lksbs" ~uplc:uplc_b ~arg;
  let n_src =
    prog ~id:"REG-ARR-LKSN" ~ws ~linkage
      {|           IF FUNCTION EQ-INTEGER(LKN, 41)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_n = compile_source ~label:"arr-lksn" ~source:n_src Opt.O1 in
  check_unwrap_counts ~label:"arr-lksn" ~uplc:uplc_n ~unb:0 ~uni:1;
  check_accept ~label:"arr-lksn" ~uplc:uplc_n ~arg

(* A Data position keeps the raw element: SERIALISE-DATA over a PIC X
   array element serialises the B Data as-is (serialised B "AB" is
   three bytes: the 0x42 header plus two bytes). No unwrap is
   emitted. Pre-fix the VALUE "AB" initializer itself was
   iData-wrapped, so this faulted at init: pluc exit 6. *)
let test_data_position_keeps_raw_element _ =
  require_pluc ();
  let ws =
    {|
       01 WS-BS-ARR PIC X(2) OCCURS 3 TIMES VALUE "AB".
       01 WS-SER    PIC X(8).
|}
  in
  let accept_src =
    prog ~id:"REG-ARR-SER" ~ws ~linkage:ws_linkage_unused
      {|           MOVE FUNCTION SERIALISE-DATA(WS-BS-ARR(2)) TO WS-SER.
           IF FUNCTION EQ-INTEGER(FUNCTION LENGTH-BYTESTRING(WS-SER), 3)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"arr-ser" ~source:accept_src Opt.O1 in
  check_accept ~label:"arr-ser" ~uplc ~arg:unused_datum_arg;
  (* unb:1 is the CIR preamble baseline; the SERIALISE-DATA argument
     itself adds no unwrap (raw element, as before). *)
  check_unwrap_counts ~label:"arr-ser" ~uplc ~unb:1 ~uni:0;
  let reject_src =
    prog ~id:"REG-ARR-SERNE" ~ws ~linkage:ws_linkage_unused
      {|           MOVE FUNCTION SERIALISE-DATA(WS-BS-ARR(2)) TO WS-SER.
           IF FUNCTION EQ-INTEGER(FUNCTION LENGTH-BYTESTRING(WS-SER), 4)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-serne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-serne" ~uplc:uplc_r ~arg:unused_datum_arg

(* Reviewer round-1 BLOCKING probe 1: WS OCCURS tag at the CONSTR-DATA
   integer position. Pre-fix the tag reached PConstrData as raw Data:
   pluc exit 6 "Expected integer constant"; post-fix it unwraps with
   the element PIC's primop (unIData for PIC 9) and the constructor
   compares equal. *)
let constr_tag_linkage =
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

let test_constr_data_array_tag _ =
  require_pluc ();
  let ws =
    {|
       01 WS-TAG  PIC 9(2) OCCURS 2 TIMES VALUE 3.
       01 WS-DATA USAGE DATA.
|}
  in
  let arg = spending_arg "Constr 0 [List [], Constr 3 []]" in
  let accept_src =
    prog ~id:"REG-ARR-CTAG" ~ws ~linkage:constr_tag_linkage
      {|           MOVE FUNCTION CONSTR-DATA(WS-TAG(1), LK-FIELDS) TO WS-DATA.
           IF FUNCTION EQ-DATA(WS-DATA, LK-EXPECTED)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"arr-ctag" ~source:accept_src Opt.O1 in
  check_accept ~label:"arr-ctag" ~uplc ~arg;
  check_unwrap_counts ~label:"arr-ctag" ~uplc ~unb:0 ~uni:1;
  (* value-real: tag 4 builds Constr 4 [], which differs from the
     expected Constr 3 [] — the script's own error term, not a type
     mismatch. *)
  let reject_ws =
    {|
       01 WS-TAG  PIC 9(2) OCCURS 2 TIMES VALUE 4.
       01 WS-DATA USAGE DATA.
|}
  in
  let reject_src =
    prog ~id:"REG-ARR-CTAGNE" ~ws:reject_ws ~linkage:constr_tag_linkage
      {|           MOVE FUNCTION CONSTR-DATA(WS-TAG(1), LK-FIELDS) TO WS-DATA.
           IF FUNCTION EQ-DATA(WS-DATA, LK-EXPECTED)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-ctagne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-ctagne" ~uplc:uplc_r ~arg

(* Reviewer round-1 BLOCKING probe 2: WS OCCURS flag at the
   COUNT-SIGNATURES-IN present-flag position. Pre-fix the flag reached
   the integer comparison as raw Data: pluc exit 6; post-fix it
   unwraps (unIData for PIC 9) and the count compares equal. *)
let test_count_signatures_array_flag _ =
  require_pluc ();
  let ws =
    {|
       01 WS-FLAG PIC 9(1) OCCURS 2 TIMES VALUE 0.
|}
  in
  let accept_src =
    prog ~id:"REG-ARR-CSIG" ~ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQ-INTEGER(FUNCTION COUNT-SIGNATURES-IN(WS-FLAG(1), "A"), 0)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"arr-csig" ~source:accept_src Opt.O1 in
  check_accept ~label:"arr-csig" ~uplc ~arg:unused_datum_arg;
  check_unwrap_counts ~label:"arr-csig" ~uplc ~unb:0 ~uni:1;
  (* value-real: the count is 0, so expecting 1 rejects in the
     script's own error term. *)
  let reject_src =
    prog ~id:"REG-ARR-CSIGNE" ~ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQ-INTEGER(FUNCTION COUNT-SIGNATURES-IN(WS-FLAG(1), "A"), 1)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-csigne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-csigne" ~uplc:uplc_r ~arg:unused_datum_arg

(* The same COUNT-SIGNATURES-IN present-flag position through the
   qualified array read (OpQualifiedArray): LK-F OF LK-DATUM(1).
   Same helper, same PIC rule; pre-fix pluc exit 6. *)
let test_count_signatures_qualified_array_flag _ =
  require_pluc ();
  let linkage =
    {|
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 LK-DATUM.
          15 LK-F PIC 9(1) OCCURS 2 TIMES.
|}
  in
  let arg = spending_arg "Constr 0 [List [I 0, I 1]]" in
  let accept_src =
    prog ~id:"REG-ARR-CSIGQ" ~ws:"" ~linkage
      {|           IF FUNCTION EQ-INTEGER(FUNCTION COUNT-SIGNATURES-IN(LK-F OF LK-DATUM(1), "A"), 0)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc =
    compile_source ~label:"arr-csigq" ~source:accept_src Opt.O1
  in
  check_accept ~label:"arr-csigq" ~uplc ~arg;
  (* uni:2 = 1 CIR preamble baseline + 1 for the qualified array flag. *)
  check_unwrap_counts ~label:"arr-csigq" ~uplc ~unb:0 ~uni:2

(* COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST shares the
   integer-position helper: the WS OCCURS minimum must unwrap the
   same way. Pre-fix the minimum reached PLte as raw Data: pluc exit
   6. The fixture pays one output to WS-ADDR with 2000000 lovelace,
   so minimum 0 counts exactly 1. *)
let addr_txinfo =
  "Constr 0 [List [], List [], List [Constr 0 [B #61626364, Map [(B #, \
   Map [(B #, I 2000000)])], Constr 0 [], Constr 1 []]], I 0, Map [], \
   List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], \
   Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], \
   Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"

let spending_arg_tx tx datum_data =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [%s]]]))"
    tx datum_data

let test_lovelace_at_least_array_minimum _ =
  require_pluc ();
  let ws =
    {|
       01 WS-ADDR    PIC X(4) VALUE "abcd".
       01 WS-MIN-ARR PIC 9(5) OCCURS 2 TIMES VALUE 0.
|}
  in
  let arg =
    spending_arg_tx addr_txinfo "Constr 0 [Constr 0 [I 0]]"
  in
  let accept_src =
    prog ~id:"REG-ARR-LMIN" ~ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQ-INTEGER(FUNCTION COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST(WS-ADDR, WS-MIN-ARR(1)), 1)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"arr-lmin" ~source:accept_src Opt.O1 in
  check_accept ~label:"arr-lmin" ~uplc ~arg;
  (* The CIR lookup checks three ledger integers and three byte strings,
     then unwraps the minimum and the lovelace amount. *)
  check_unwrap_counts ~label:"arr-lmin" ~uplc ~unb:3 ~uni:5;
  (* value-real: no output carries 3000000 lovelace-worth of minimum,
     so minimum 3000000 counts 0 — the script's own error term. *)
  let reject_ws =
    {|
       01 WS-ADDR    PIC X(4) VALUE "abcd".
       01 WS-MIN-ARR PIC 9(7) OCCURS 2 TIMES VALUE 3000000.
|}
  in
  let reject_src =
    prog ~id:"REG-ARR-LMINNE" ~ws:reject_ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQ-INTEGER(FUNCTION COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST(WS-ADDR, WS-MIN-ARR(1)), 1)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-lminne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-lminne" ~uplc:uplc_r ~arg

(* VALUE-OF-MINT-ASSET policy/name are Data positions: OCCURS elements
   pass through raw (the pre-fix PBData-wrap of Data faulted with
   pluc exit 6). The fixture mints 7 units of (P, T); the arrays name
   exactly that asset. *)
let mint_txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [(B #50, Map [(B #54, \
   I 7)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], \
   Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], \
   Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0]"

let test_mint_value_array_policy_name _ =
  require_pluc ();
  let ws =
    {|
       01 WS-POL  PIC X(1) OCCURS 2 TIMES VALUE "P".
       01 WS-NAME PIC X(1) OCCURS 2 TIMES VALUE "T".
       01 WS-QTY  PIC S9(4) USAGE COMP-5 VALUE 0.
|}
  in
  let arg = spending_arg_tx mint_txinfo "Constr 0 []" in
  let accept_src =
    prog ~id:"REG-ARR-MINT" ~ws ~linkage:ws_linkage_unused
      {|           MOVE FUNCTION VALUE-OF-MINT-ASSET(WS-POL(1), WS-NAME(1)) TO WS-QTY.
           IF FUNCTION EQ-INTEGER(WS-QTY, 7)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"arr-mint" ~source:accept_src Opt.O1 in
  check_accept ~label:"arr-mint" ~uplc ~arg;
  (* uni:4 includes three ledger checks and the quantity extraction
     (voa_amount_d); the fix itself adds no unwrap — the elements
     pass through raw. unb:5 is the CIR mint-lookup baseline
     (policy/token key extraction inside the EMintQty lowering). *)
  check_unwrap_counts ~label:"arr-mint" ~uplc ~unb:5 ~uni:4;
  (* value-real: 7 is not 8 — the script's own error term. *)
  let reject_src =
    prog ~id:"REG-ARR-MINTNE" ~ws ~linkage:ws_linkage_unused
      {|           MOVE FUNCTION VALUE-OF-MINT-ASSET(WS-POL(1), WS-NAME(1)) TO WS-QTY.
           IF FUNCTION EQ-INTEGER(WS-QTY, 8)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-mintne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-mintne" ~uplc:uplc_r ~arg

(* Review round-2 BLOCKING finding: a missing PIC is not "raw" — an
   OCCURS element of a USAGE INTEGER array (or a PIC-less LINKAGE
   Data array) is still Data and must unwrap with the integer
   fallback, exactly [prepare_native_args]' decision. Pre-fix the
   CONSTR-DATA tag below reached PConstrData as raw Data: pluc exit
   6 "Expected integer constant" (base and round-2, -O1 and default);
   post-fix it unIData-unwraps like the PIC 9 tag above. *)
let test_usage_integer_array_at_constr_tag _ =
  require_pluc ();
  let ws =
    {|
       01 WS-TAG  USAGE INTEGER OCCURS 2 TIMES VALUE 3.
       01 WS-DATA USAGE DATA.
|}
  in
  let arg = spending_arg "Constr 0 [List [], Constr 3 []]" in
  let accept_src =
    prog ~id:"REG-ARR-UITAG" ~ws ~linkage:constr_tag_linkage
      {|           MOVE FUNCTION CONSTR-DATA(WS-TAG(1), LK-FIELDS) TO WS-DATA.
           IF FUNCTION EQ-DATA(WS-DATA, LK-EXPECTED)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"arr-uitag" ~source:accept_src Opt.O1 in
  check_accept ~label:"arr-uitag" ~uplc ~arg;
  (* uni:1 is the missing-PIC integer-fallback unwrap. *)
  check_unwrap_counts ~label:"arr-uitag" ~uplc ~unb:0 ~uni:1;
  (* value-real: tag 4 builds Constr 4 [], which differs from the
     expected Constr 3 [] — the script's own error term. *)
  let reject_ws =
    {|
       01 WS-TAG  USAGE INTEGER OCCURS 2 TIMES VALUE 4.
       01 WS-DATA USAGE DATA.
|}
  in
  let reject_src =
    prog ~id:"REG-ARR-UITAGNE" ~ws:reject_ws ~linkage:constr_tag_linkage
      {|           MOVE FUNCTION CONSTR-DATA(WS-TAG(1), LK-FIELDS) TO WS-DATA.
           IF FUNCTION EQ-DATA(WS-DATA, LK-EXPECTED)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-uitagne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-uitagne" ~uplc:uplc_r ~arg

(* Same integer fallback at the COUNT-SIGNATURES-IN present-flag
   position through [unwrap_integer_arg_if_linkage]. Pre-fix pluc
   exit 6; post-fix the count compares equal. *)
let test_usage_integer_array_at_count_flag _ =
  require_pluc ();
  let ws =
    {|
       01 WS-FLAG USAGE INTEGER OCCURS 2 TIMES VALUE 0.
|}
  in
  let accept_src =
    prog ~id:"REG-ARR-UICSIG" ~ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQ-INTEGER(FUNCTION COUNT-SIGNATURES-IN(WS-FLAG(1), "A"), 0)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"arr-uicsig" ~source:accept_src Opt.O1 in
  check_accept ~label:"arr-uicsig" ~uplc ~arg:unused_datum_arg;
  check_unwrap_counts ~label:"arr-uicsig" ~uplc ~unb:0 ~uni:1;
  (* value-real: the count is 0, so expecting 1 rejects in the
     script's own error term. *)
  let reject_src =
    prog ~id:"REG-ARR-UICSIGNE" ~ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQ-INTEGER(FUNCTION COUNT-SIGNATURES-IN(WS-FLAG(1), "A"), 1)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-uicsigne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-uicsigne" ~uplc:uplc_r ~arg:unused_datum_arg

(* The native-primop side of the same shared decision: a USAGE
   INTEGER element at EQ-INTEGER unwraps with the integer fallback
   ([prepare_native_args]). This worked since round 2 and pins the
   shared function from the other call site. *)
let test_usage_integer_array_at_eq_integer _ =
  require_pluc ();
  let ws =
    {|
       01 WS-INT-ARR USAGE INTEGER OCCURS 3 TIMES VALUE 41.
|}
  in
  let accept_src =
    prog ~id:"REG-ARR-UIIEQ" ~ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQ-INTEGER(WS-INT-ARR(2), 41)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"arr-uiieq" ~source:accept_src Opt.O1 in
  check_accept ~label:"arr-uiieq" ~uplc ~arg:unused_datum_arg;
  check_unwrap_counts ~label:"arr-uiieq" ~uplc ~unb:0 ~uni:1;
  let reject_src =
    prog ~id:"REG-ARR-UIIEQNE" ~ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQ-INTEGER(WS-INT-ARR(2), 42)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-uiieqne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-uiieqne" ~uplc:uplc_r ~arg:unused_datum_arg

(* PIC-less LINKAGE USAGE DATA arrays at the round-2 arms, from the
   reviewer probe: LK-TAG has no PIC, so pre-fix the element passed
   raw (exit 6); post-fix the integer fallback unwraps it. *)
let picless_linkage_data =
  {|
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 LK-DATUM.
          15 LK-TAG USAGE DATA OCCURS 2 TIMES.
          15 LK-FIELDS USAGE DATA.
          15 LK-EXPECTED USAGE DATA.
|}

let test_picless_linkage_data_array_at_constr_tag _ =
  require_pluc ();
  let ws =
    {|
       01 WS-DATA USAGE DATA.
|}
  in
  let arg = spending_arg "Constr 0 [List [I 3, I 4], List [], Constr 3 []]" in
  let accept_src =
    prog ~id:"REG-ARR-LKDTAG" ~ws ~linkage:picless_linkage_data
      {|           MOVE FUNCTION CONSTR-DATA(LK-TAG(1), LK-FIELDS) TO WS-DATA.
           IF FUNCTION EQ-DATA(WS-DATA, LK-EXPECTED)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"arr-lkdtag" ~source:accept_src Opt.O1 in
  check_accept ~label:"arr-lkdtag" ~uplc ~arg;
  check_unwrap_counts ~label:"arr-lkdtag" ~uplc ~unb:0 ~uni:1;
  (* value-real: LK-TAG(2) is 4, so Constr 4 [] differs from the
     expected Constr 3 [] — the script's own error term. *)
  let reject_src =
    prog ~id:"REG-ARR-LKDTAGNE" ~ws ~linkage:picless_linkage_data
      {|           MOVE FUNCTION CONSTR-DATA(LK-TAG(2), LK-FIELDS) TO WS-DATA.
           IF FUNCTION EQ-DATA(WS-DATA, LK-EXPECTED)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-lkdtagne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-lkdtagne" ~uplc:uplc_r ~arg

let test_picless_linkage_data_array_at_count_flag _ =
  require_pluc ();
  let arg = spending_arg "Constr 0 [List [I 3, I 4], List [], Constr 3 []]" in
  let accept_src =
    prog ~id:"REG-ARR-LKDCSIG" ~ws:"" ~linkage:picless_linkage_data
      {|           IF FUNCTION EQ-INTEGER(FUNCTION COUNT-SIGNATURES-IN(LK-TAG(1), "A"), 0)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc =
    compile_source ~label:"arr-lkdcsig" ~source:accept_src Opt.O1
  in
  check_accept ~label:"arr-lkdcsig" ~uplc ~arg;
  check_unwrap_counts ~label:"arr-lkdcsig" ~uplc ~unb:0 ~uni:1;
  (* value-real: the count is 0, so expecting 1 rejects in the
     script's own error term. *)
  let reject_src =
    prog ~id:"REG-ARR-LKDCSIGNE" ~ws:"" ~linkage:picless_linkage_data
      {|           IF FUNCTION EQ-INTEGER(FUNCTION COUNT-SIGNATURES-IN(LK-TAG(1), "A"), 1)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-lkdcsigne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-lkdcsigne" ~uplc:uplc_r ~arg

(* USAGE INTEGER array at the LOVELACE-AT-LEAST minimum: same helper
   as the flag, same fallback. The fixture pays one output to
   WS-ADDR with 2000000 lovelace, so minimum 0 counts exactly 1.
   Pre-fix the minimum reached PLte as raw Data: pluc exit 6. *)
let test_usage_integer_array_at_lovelace_minimum _ =
  require_pluc ();
  let ws =
    {|
       01 WS-ADDR    PIC X(4) VALUE "abcd".
       01 WS-MIN-ARR USAGE INTEGER OCCURS 2 TIMES VALUE 0.
|}
  in
  let arg =
    spending_arg_tx addr_txinfo "Constr 0 [Constr 0 [I 0]]"
  in
  let accept_src =
    prog ~id:"REG-ARR-UILMIN" ~ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQ-INTEGER(FUNCTION COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST(WS-ADDR, WS-MIN-ARR(1)), 1)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc = compile_source ~label:"arr-uilmin" ~source:accept_src Opt.O1 in
  check_accept ~label:"arr-uilmin" ~uplc ~arg;
  (* uni:5 includes three ledger checks, the minimum unwrap and one lovelace-amount
     extraction inside the lookup. unb:3 is the same CIR
     preamble/lookup baseline as arr-lmin. *)
  check_unwrap_counts ~label:"arr-uilmin" ~uplc ~unb:3 ~uni:5;
  (* value-real: no output carries 3000000 lovelace-worth of minimum,
     so minimum 3000000 counts 0 — the script's own error term. *)
  let reject_ws =
    {|
       01 WS-ADDR    PIC X(4) VALUE "abcd".
       01 WS-MIN-ARR USAGE INTEGER OCCURS 2 TIMES VALUE 3000000.
|}
  in
  let reject_src =
    prog ~id:"REG-ARR-UILMINNE" ~ws:reject_ws ~linkage:ws_linkage_unused
      {|           IF FUNCTION EQ-INTEGER(FUNCTION COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST(WS-ADDR, WS-MIN-ARR(1)), 1)
               ACCEPT
           ELSE REJECT
           END-IF.
|}
  in
  let uplc_r =
    compile_source ~label:"arr-uilminne" ~source:reject_src Opt.O1
  in
  check_reject ~label:"arr-uilminne" ~uplc:uplc_r ~arg

(* The fused MOVE FUNCTION/IF-REJECT guard lowering
   (src/cps/transform.ml:1578) lifts VALUE-OF-MINT-ASSET policy/name
   keys through the existing Data lift: OCCURS elements — including
   USAGE INTEGER ones — pass through raw, unchanged by this lane.
   The fixture mints 7 units of (P, T): the PIC X arrays hit for 7
   (ACCEPT), the USAGE INTEGER policy key misses (integer Data never
   equals the B #50 policy) so the fused guard counts 0 and the
   IS NOT EQUAL TO 0 check passes (ACCEPT); expecting 7 rejects in
   the script's own error term. *)
let test_fused_move_mint_asset_array_policy _ =
  require_pluc ();
  let ws_picx =
    {|
       01 WS-POL  PIC X(1) OCCURS 2 TIMES VALUE "P".
       01 WS-NAME PIC X(1) OCCURS 2 TIMES VALUE "T".
       01 WS-QTY  PIC S9(4) USAGE COMP-5 VALUE 0.
|}
  in
  let ws_usgint =
    {|
       01 WS-POL  USAGE INTEGER OCCURS 2 TIMES VALUE 80.
       01 WS-NAME PIC X(1) VALUE "T".
       01 WS-QTY  PIC S9(4) USAGE COMP-5 VALUE 0.
|}
  in
  let arg = spending_arg_tx mint_txinfo "Constr 0 []" in
  let accept_picx_src =
    prog ~id:"REG-ARR-FUSEPX" ~ws:ws_picx ~linkage:ws_linkage_unused
      {|           MOVE FUNCTION VALUE-OF-MINT-ASSET(WS-POL(1), WS-NAME(1)) TO WS-QTY.
           IF WS-QTY IS NOT EQUAL TO 7
               REJECT
           END-IF.
           ACCEPT.
|}
  in
  let uplc_px =
    compile_source ~label:"arr-fusepx" ~source:accept_picx_src Opt.O1
  in
  check_accept ~label:"arr-fusepx" ~uplc:uplc_px ~arg;
  (* uni:4 includes three ledger checks and the quantity extraction; the fused
     keys add no unwrap — the elements pass through raw. unb:5 is
     the same CIR mint-lookup baseline as arr-mint. *)
  check_unwrap_counts ~label:"arr-fusepx" ~uplc:uplc_px ~unb:5 ~uni:4;
  let accept_usgint_src =
    prog ~id:"REG-ARR-FUSEUI" ~ws:ws_usgint ~linkage:ws_linkage_unused
      {|           MOVE FUNCTION VALUE-OF-MINT-ASSET(WS-POL(1), WS-NAME) TO WS-QTY.
           IF WS-QTY IS NOT EQUAL TO 0
               REJECT
           END-IF.
           ACCEPT.
|}
  in
  let uplc_ui =
    compile_source ~label:"arr-fuseui" ~source:accept_usgint_src Opt.O1
  in
  check_accept ~label:"arr-fuseui" ~uplc:uplc_ui ~arg;
  (* The integer 80 must also miss a 28-byte policy whose unsigned
     value is 80. Coercion to bytes would silently match that policy. *)
  let collision =
    let i = String.index mint_txinfo '#' + 1 in
    String.sub mint_txinfo 0 i ^ String.make 54 '0'
    ^ String.sub mint_txinfo i (String.length mint_txinfo - i)
  in
  check_accept ~label:"arr-integer-policy" ~uplc:uplc_ui
    ~arg:(spending_arg_tx collision "Constr 0 []");
  check_unwrap_counts ~label:"arr-fuseui" ~uplc:uplc_ui ~unb:0 ~uni:2;
  (* value-real: the USAGE INTEGER policy key misses, so the count
     is 0 and expecting 7 rejects in the script's own error term. *)
  let reject_usgint_src =
    prog ~id:"REG-ARR-FUSEUINE" ~ws:ws_usgint ~linkage:ws_linkage_unused
      {|           MOVE FUNCTION VALUE-OF-MINT-ASSET(WS-POL(1), WS-NAME) TO WS-QTY.
           IF WS-QTY IS NOT EQUAL TO 7
               REJECT
           END-IF.
           ACCEPT.
|}
  in
  let uplc_ui_r =
    compile_source ~label:"arr-fuseuine" ~source:reject_usgint_src Opt.O1
  in
  check_reject ~label:"arr-fuseuine" ~uplc:uplc_ui_r ~arg

let test_single_bit _ =
  require_pluc ();
  let source =
    prog ~id:"REG-BIT" ~ws:"       01 WS-B PIC X(1)."
      ~linkage:ws_linkage_unused
      {|           MOVE FUNCTION WRITE-BIT-BYTESTRING("B", 0, TRUE) TO WS-B.
           GOBACK RETURNING WS-B.
|}
  in
  let uplc = compile_source ~label:"reg-bit" ~source Opt.O1 in
  let status, out = eval_uplc uplc unused_datum_arg in
  assert_equal ~msg:out 0 status;
  assert_equal ~printer:Fun.id "(program 1.1.0 (con bytestring #43))"
    (List.hd (String.split_on_char '\n' out))

let () =
  run_test_tt_main
    ("reg-CBL-data-array-builtin-args"
    >::: [
      "WRITE-BIT-BYTESTRING single position" >:: test_single_bit;
           "WS PIC X array at EQUALS-BYTES (CU-145)"
             >:: test_ws_bytes_array_at_equals_bytes;
           "WS PIC 9 array at EQ-INTEGER"
             >:: test_ws_int_array_at_eq_integer;
           "OCCURS-group subfields at CONS-BYTES (CU-229)"
             >:: test_group_subfields_at_cons_bytes;
           "WS PIC 9 array as BLS scalar (CU-230 WS-COEFF)"
             >:: test_ws_int_array_at_bls_scalarmul;
           "WS PIC X arrays at BLS hashToGroup"
             >:: test_ws_bytes_arrays_at_bls_hashtogroup;
           "LINKAGE OCCURS array at BLS bytes (CU-230 G2-POWER)"
             >:: test_linkage_bytes_array_at_bls_hashtogroup;
           "WS scalars emit no unwrap (identity)"
             >:: test_ws_scalars_emit_no_unwrap;
           "LINKAGE scalars keep one unwrap (no double)"
             >:: test_linkage_scalars_keep_single_unwrap;
           "SERIALISE-DATA keeps the raw element"
             >:: test_data_position_keeps_raw_element;
           "WS PIC 9 array at CONSTR-DATA tag (review r1-B1)"
             >:: test_constr_data_array_tag;
           "WS PIC 9 array at COUNT-SIGNATURES-IN flag (review r1-B1)"
             >:: test_count_signatures_array_flag;
           "Qualified PIC 9 array at COUNT-SIGNATURES-IN flag"
             >:: test_count_signatures_qualified_array_flag;
           "WS PIC 9 array at LOVELACE-AT-LEAST minimum"
             >:: test_lovelace_at_least_array_minimum;
           "WS PIC X arrays at VALUE-OF-MINT-ASSET policy/name"
             >:: test_mint_value_array_policy_name;
           "USAGE INTEGER array at CONSTR-DATA tag (review r2-BLOCKING)"
             >:: test_usage_integer_array_at_constr_tag;
           "USAGE INTEGER array at COUNT-SIGNATURES-IN flag"
             >:: test_usage_integer_array_at_count_flag;
           "USAGE INTEGER array at EQ-INTEGER (native shared decision)"
             >:: test_usage_integer_array_at_eq_integer;
           "PIC-less LINKAGE Data array at CONSTR-DATA tag"
             >:: test_picless_linkage_data_array_at_constr_tag;
           "PIC-less LINKAGE Data array at COUNT-SIGNATURES-IN flag"
             >:: test_picless_linkage_data_array_at_count_flag;
           "USAGE INTEGER array at LOVELACE-AT-LEAST minimum"
             >:: test_usage_integer_array_at_lovelace_minimum;
           "Fused MOVE/IF-REJECT mint guard with array policy keys"
             >:: test_fused_move_mint_asset_array_policy;
         ])
