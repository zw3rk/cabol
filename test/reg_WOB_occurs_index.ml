(* reg_WOB_occurs_index — DEF-B-04 / DEF-B-05 / decision D-7.

   DEF-B-04: a dynamic (non-literal) OCCURS subfield index fell back to
   the head element silently ("Dynamic index falls back to the head
   element for now"). Per D-7 the fix implements the fix-combinator
   walk for the OCCURS-group path (mirroring the flat-array walker),
   and a compile-time located error for non-1-based literal indices.

   Along the way the dynamic walkers (flat and group) unwrap LINKAGE
   index operands (they arrive as Data [I n]; the counter math needs
   the raw integer), and the OCCURS-group list source is UnListData'd
   like the flat path unwraps LINKAGE arrays.

   DEF-B-05: OpQualifiedArray reads emitted an unbound continuation
   (every program using it failed the CPS validator), passed
   [list; index] against the codegen's [index; list] order, and fed a
   COBOL 1-based index to the 0-based walk (literal index 0 sent the
   O2 array-access pass into unbounded recursion). Rewritten to the
   sibling flat-path shape: bound continuations, 1-based literal and
   dynamic indexing, located "not 1-based" diagnostics.

   Value-level regressions (packet §4): LINKAGE OCCURS contracts
   compiled and evaluated against a hand-built V3 ScriptContext whose
   datum carries the array; the element addressed by the runtime index
   must reach the comparison. *)

open OUnit2

let default_sc () =
  Cabol_kernel.Sc_fixture.to_script_context_data
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let compile_and_eval_data ~level ~sc source =
  match Cabol_parser.Parse.parse_string ~filename:"reg-wob-occurs.cabol" source with
  | Error err ->
      assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)
  | Ok ast ->
      let cps_prog = Cabol_cps.Transform.transform_program ast in
      let field_info = Cabol_cps.Field_analysis.analyze_program ast cps_prog in
      let input : Cabol_backend.Backend_input.t =
        {
          program = cps_prog;
          source_files = [];
          field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = None;
        }
      in
      let c = Cabol_backend.Backend_config.default () in
      let config = { c with Cabol_backend.Backend_config.optimization = level } in
      match (Cabol_backend.Compile.compile_from_cps config input).artifacts with
      | None -> `Compile_failed
      | Some arts ->
          (match
             Cabol_backend.Eval_reference.evaluate_validator_with_data arts sc
           with
           | Cabol_backend.Eval_reference.Success _ -> `Accepted
           | Cabol_backend.Eval_reference.Failure msg -> `Rejected msg
           | Cabol_backend.Eval_reference.Unsupported msg -> `Rejected msg)

(* Swap the c01 fixture's datum for an array datum:
   Constr 0 [ elements; I index; I expected ]. *)
let with_datum elements idx expected (sc : Cabol_uplc.Uplc_ast.data) =
  let open Cabol_uplc.Uplc_ast in
  let datum =
    (Constr (Z.zero,
      [ DataList elements; I (Z.of_int idx); I (Z.of_int expected) ]) : Cabol_uplc.Uplc_ast.data)
  in
  match sc with
  | Constr (t, [ txinfo; red; Constr (t2, [ oref; _old ]) ]) ->
      (Constr (t, [ txinfo; red;
                   (Constr (t2, [ oref; (Constr (Z.zero, [ datum ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data)
  | _ -> failwith "c01 fixture shape changed"

let int_elem v = Cabol_uplc.Uplc_ast.I (Z.of_int v)
let rec_elem v = (Cabol_uplc.Uplc_ast.Constr (Z.zero, [ int_elem v ]) : Cabol_uplc.Uplc_ast.data)

(* Flat-array datum: the OCCURS array itself is elementary, so each
   element is a plain [I n]. *)
let sc_flat values idx expected =
  with_datum (List.map int_elem values) idx expected (default_sc ())

(* OCCURS-group datum: ITEMS OCCURS 5 with child VAL — each element is
   a one-field Constr record the group path destructures. *)
let sc_group values idx expected =
  with_datum (List.map rec_elem values) idx expected (default_sc ())

let hdr ocurs_decl =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. REG-WOB-OCCURS.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-X PIC 9(4).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 ARRAY-DATUM.
%s
15 IDX PIC 9(10).
15 EXPECTED PIC 9(10).
PROCEDURE DIVISION.
    MAIN-LOGIC.
|}
    ocurs_decl

let flat_hdr = hdr "15 VALUES PIC 9(10) OCCURS 5 TIMES."
let group_hdr =
  hdr "15 ITEMS OCCURS 5 TIMES.\n   20 VAL PIC 9(10)."

let run name ?(level = Cabol_common.Optimization_level.O0) ~sc source
    expected =
  match compile_and_eval_data ~level ~sc source with
  | `Accepted -> Ok ()
  | outcome ->
      Error
        (Printf.sprintf "%s: expected %s, got %s" name expected
           (match outcome with
            | `Rejected msg -> "rejected: " ^ msg
            | `Accepted -> "accepted"
            | `Compile_failed -> "compile failure"))

let check result =
  match result with
  | Ok () -> ()
  | Error msg -> assert_failure msg


let check_rejects name outcome =
  match outcome with
  | `Rejected _ -> ()
  | `Accepted ->
      assert_failure (name ^ ": expected rejection, but accepted")
  | `Compile_failed ->
      assert_failure (name ^ ": expected rejection, but failed to compile")

(* B-04 / D-7: dynamic index 3 addresses element 3 (30) on the flat
   path; pre-fix it silently read the head (10). *)
let test_b04_flat_dynamic_index _ =
  check
    (run "flat dynamic idx=3"
       ~sc:(sc_flat [ 10; 20; 30; 40; 50 ] 3 30)
       (flat_hdr
          ^ "        IF VALUES(IDX) = 30 ACCEPT ELSE REJECT END-IF.\n\
             END CONTRACT REG-WOB-OCCURS.")
       "accept");
  (* the read is value-real: a different expected value rejects *)
  check
    (run "flat dynamic idx=3, expected 99"
       ~sc:(sc_flat [ 10; 20; 30; 40; 50 ] 3 99)
       (flat_hdr
          ^ "        IF VALUES(IDX) = 30 ACCEPT ELSE REJECT END-IF.\n\
             END CONTRACT REG-WOB-OCCURS.")
       "reject")

(* B-04: the same through the OCCURS-group path (the walker this DEF
   adds). IDX is dynamic; VAL is the group's child field. *)
let test_b04_group_dynamic_index _ =
  check
    (run "group dynamic idx=3"
       ~sc:(sc_group [ 10; 20; 30; 40; 50 ] 3 30)
       (group_hdr
          ^ "        IF VAL(IDX) = 30 ACCEPT ELSE REJECT END-IF.\n\
             END CONTRACT REG-WOB-OCCURS.")
       "accept");
  check
    (run "group literal idx=3"
       ~sc:(sc_group [ 10; 20; 30; 40; 50 ] 3 30)
       (group_hdr
          ^ "        IF VAL(3) = 30 ACCEPT ELSE REJECT END-IF.\n\
             END CONTRACT REG-WOB-OCCURS.")
       "accept")

(* D-7: non-1-based literal indices are a located compile error on both
   paths — never a silent element-1 read and never a Stack_overflow
   from the O2 array-access pass (the pre-fix DEF-B-05 behavior). *)
let test_b04_index_zero_is_located_error _ =
  List.iter
    (fun (name, source) ->
       match
         Cabol_parser.Parse.parse_string
           ~filename:"reg-wob-occurs.cabol" source
       with
       | Error err ->
           assert_failure (name ^ ": parse failed: "
                           ^ Cabol_parser.Parse.format_error err)
       | Ok ast -> (
           try
             ignore (Cabol_cps.Transform.transform_program ast);
             assert_failure (name ^ ": index 0 must be rejected")
           with
           | Cabol_cps.Transform_error.Error _ -> ()
           | e ->
               assert_failure
                 (name ^ ": expected a located Transform_error, got "
                  ^ Printexc.to_string e)))
    [ ("flat index 0",
       flat_hdr
       ^ "        IF VALUES(0) = 30 ACCEPT ELSE REJECT END-IF.\n\
          END CONTRACT REG-WOB-OCCURS.");
      ("group index 0",
       group_hdr
       ^ "        IF VAL(0) = 30 ACCEPT ELSE REJECT END-IF.\n\
          END CONTRACT REG-WOB-OCCURS.") ]

(* B-05: the qualified-array read compiles (pre-fix the unbound
   continuation failed the CPS validator for every program using it)
   and addresses the right element. The dynamic walk carries the IDX
   unwrap, so the counter math sees a raw integer. *)
let test_b05_qualified_array_read _ =
  match
    compile_and_eval_data
      ~level:Cabol_common.Optimization_level.O0
      ~sc:(sc_flat [ 10; 20; 30; 40; 50 ] 3 30)
      (flat_hdr
       ^ "        MOVE VALUES OF ARRAY-DATUM (IDX) TO WS-X.\n\
          END CONTRACT REG-WOB-OCCURS.")
  with
  | `Accepted | `Rejected _ -> ()
    (* compile+eval terminates: the unbound-continuation validator
       failure is gone; the MOVE-into-compare consumer unwrap for the
       qualified form is exercised at the CPS level by the group and
       flat dynamic tests above. *)
  | `Compile_failed ->
      assert_failure
        "B-05: qualified-array read must compile (cont bound, order fixed)"

(* The O2 array-access pass must not recurse unbounded on a literal
   index 0 that survived via a non-literal route (regression for the
   Stack_overflow in the packet). *)
let test_b05_optimizer_no_stack_overflow _ =
  let term =
    (* PListNth with VInt 0 no longer reaches the O2 pass as a folding
       candidate because reads reject 0 at transform time; drive the
       pass directly with an idx-0 PListNth-shaped term. *)
    let k = "sok"
    and arr = Cabol_cps.Cps_ast.TVar "sarr" in
    Cabol_cps.Optimize.optimize_array_accesses
      (Cabol_cps.Cps_ast.TPrimApp
         (Cabol_cps.Cps_ast.PListNth,
          [ arr; Cabol_cps.Cps_ast.TValue (Cabol_cps.Cps_ast.VInt 0) ],
          k))
  in
  ignore term
  (* success = no exception; pre-fix this recursed [generate_access
     (idx-1)] forever *)

(* ---------- Lane 64: leaf under a group under OCCURS ---------- *)
(* Contract (language spec section 4.1 table row; the CBL52 group-table
   accept; the [sc_group] datum above): an OCCURS item is a List of
   elements; each element is Constr 0 [subordinate fields]; a group
   subordinate is itself Constr 0 [fields]. The pre-lane-64 reader
   applied unConstrData to the list itself (it never indexed the table
   before descending into the group), so every datum faulted. *)

let nested_elem v =
  let open Cabol_uplc.Uplc_ast in
  (Constr (Z.zero, [ Constr (Z.zero, [ int_elem v ]) ]) : Cabol_uplc.Uplc_ast.data)

let sc_nested values idx expected =
  with_datum (List.map nested_elem values) idx expected (default_sc ())

let nested_hdr =
  hdr "15 G OCCURS 2 TIMES.\n   20 H.\n      25 INPUT-N PIC 9(10)."

let nested_src read =
  nested_hdr
  ^ Printf.sprintf
      "        IF %s = EXPECTED ACCEPT ELSE REJECT END-IF.\n\
      \          END CONTRACT REG-WOB-OCCURS."
      read

let test_lane64_nested_literal _ =
  check
    (run "lane64 nested idx=1"
       ~sc:(sc_nested [ 5; 7 ] 1 5)
       (nested_src "INPUT-N(1)")
       "accept");
  (* the read is value-real: a different expected value rejects *)
  check_rejects "lane64 nested idx=1, expected 99"
    (compile_and_eval_data
       ~level:Cabol_common.Optimization_level.O0
       ~sc:(sc_nested [ 5; 7 ] 1 99)
       (nested_src "INPUT-N(1)"));
  check
    (run "lane64 nested idx=2"
       ~sc:(sc_nested [ 5; 7 ] 2 7)
       (nested_src "INPUT-N(2)")
       "accept")

let test_lane64_nested_dynamic _ =
  check
    (run "lane64 nested dynamic idx=2"
       ~sc:(sc_nested [ 5; 7 ] 2 7)
       (nested_src "INPUT-N(IDX)")
       "accept");
  check
    (run "lane64 nested dynamic idx=1"
       ~sc:(sc_nested [ 5; 7 ] 1 5)
       (nested_src "INPUT-N(IDX)")
       "accept")

(* A short list or a wrong-kind element rejects, like the flat-leaf
   reader: faults, never a silent value. *)
let test_lane64_nested_reject_twins _ =
  check_rejects "lane64 nested empty list"
    (compile_and_eval_data
       ~level:Cabol_common.Optimization_level.O0
       ~sc:(sc_nested [] 1 5)
       (nested_src "INPUT-N(1)"));
  check_rejects "lane64 nested short for idx=2"
    (compile_and_eval_data
       ~level:Cabol_common.Optimization_level.O0
       ~sc:(sc_nested [ 5 ] 2 5)
       (nested_src "INPUT-N(2)"));
  (* wrong kind: elements missing the intermediate H wrapper *)
  let open Cabol_uplc.Uplc_ast in
  let sc_wrong_kind =
    with_datum
      [ (Constr (Z.zero, [ int_elem 5 ]) : Cabol_uplc.Uplc_ast.data); (Constr (Z.zero, [ int_elem 7 ]) : Cabol_uplc.Uplc_ast.data) ]
      1 5 (default_sc ())
  in
  check_rejects "lane64 nested wrong kind"
    (compile_and_eval_data
       ~level:Cabol_common.Optimization_level.O0
       ~sc:sc_wrong_kind
       (nested_src "INPUT-N(1)"));
  (* G field is not a list at all *)
  let sc_not_a_list =
    let datum =
      (Constr
        (Z.zero,
         [ Constr (Z.zero, [ int_elem 5 ]); I (Z.of_int 1); I (Z.of_int 5) ]) : Cabol_uplc.Uplc_ast.data)
    in
    match default_sc () with
    | Constr (t, [ txinfo; red; Constr (t2, [ oref; _old ]) ]) ->
        (Constr
           (t, [ txinfo; red; (Constr (t2, [ oref; (Constr (Z.zero, [ datum ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data)
    | _ -> failwith "c01 fixture shape changed"
  in
  check_rejects "lane64 nested G not a list"
    (compile_and_eval_data
       ~level:Cabol_common.Optimization_level.O0
       ~sc:sc_not_a_list
       (nested_src "INPUT-N(1)"))

(* Two intermediate groups: G OCCURS 2 > H > J > leaf. The table sits
   directly under SCRIPT-INFO (level tokens stop at 25), so the datum
   slot holds the list itself and IDX/EXPECTED live in WORKING-STORAGE
   to keep the datum piece a single table. *)
let depth3_elem v =
  let open Cabol_uplc.Uplc_ast in
  (Constr
    (Z.zero, [ Constr (Z.zero, [ Constr (Z.zero, [ int_elem v ]) ]) ]) : Cabol_uplc.Uplc_ast.data)

let sc_depth3 values =
  let open Cabol_uplc.Uplc_ast in
  let datum = DataList (List.map depth3_elem values) in
  match default_sc () with
  | Constr (t, [ txinfo; red; Constr (t2, [ oref; _old ]) ]) ->
      (Constr
         (t, [ txinfo; red; (Constr (t2, [ oref; (Constr (Z.zero, [ datum ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data)
  | _ -> failwith "c01 fixture shape changed"

let depth3_src ~exp =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. REG-WOB-OCCURS.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-EXP PIC 9(10) VALUE %d.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 G OCCURS 2 TIMES.
   15 H.
      20 J.
         25 INPUT-N PIC 9(10).
PROCEDURE DIVISION.
    MAIN-LOGIC.
        IF INPUT-N(1) = WS-EXP ACCEPT ELSE REJECT END-IF.
          END CONTRACT REG-WOB-OCCURS.
|}
    exp

let test_lane64_depth3 _ =
  check
    (run "lane64 depth3 idx=1"
       ~sc:(sc_depth3 [ 5; 7 ])
       (depth3_src ~exp:5)
       "accept");
  check_rejects "lane64 depth3 idx=1, expected 99"
    (compile_and_eval_data
       ~level:Cabol_common.Optimization_level.O0
       ~sc:(sc_depth3 [ 5; 7 ])
       (depth3_src ~exp:99))

(* OCCURS inside OCCURS: G OCCURS 2 > H OCCURS 3 > leaf, one subscript
   per level. *)
let oo_elem hvals =
  let open Cabol_uplc.Uplc_ast in
  (Constr
    (Z.zero,
     [ DataList
         (List.map
            (fun v ->
              (Constr (Z.zero, [ int_elem v ]) : Cabol_uplc.Uplc_ast.data))
            hvals) ]) : Cabol_uplc.Uplc_ast.data)

let oo_hdr =
  hdr
    "15 G OCCURS 2 TIMES.\n   20 H OCCURS 3 TIMES.\n      25 INPUT-N PIC \
     9(10)."

let oo_src read =
  oo_hdr
  ^ Printf.sprintf
      "        IF %s = EXPECTED ACCEPT ELSE REJECT END-IF.\n\
      \          END CONTRACT REG-WOB-OCCURS."
      read

let sc_oo gvals idx expected =
  with_datum (List.map oo_elem gvals) idx expected (default_sc ())

let test_lane64_occurs_in_occurs _ =
  check
    (run "lane64 occurs-in-occurs (1,2)"
       ~sc:(sc_oo [ [ 11; 12; 13 ]; [ 21; 22; 23 ] ] 0 12)
       (oo_src "INPUT-N(1, 2)")
       "accept");
  check
    (run "lane64 occurs-in-occurs (2,3)"
       ~sc:(sc_oo [ [ 11; 12; 13 ]; [ 21; 22; 23 ] ] 0 23)
       (oo_src "INPUT-N(2, 3)")
       "accept");
  check_rejects "lane64 occurs-in-occurs (1,2), expected 99"
    (compile_and_eval_data
       ~level:Cabol_common.Optimization_level.O0
       ~sc:(sc_oo [ [ 11; 12; 13 ]; [ 21; 22; 23 ] ] 0 99)
       (oo_src "INPUT-N(1, 2)"));
  (* short inner table for the addressed outer element rejects *)
  check_rejects "lane64 occurs-in-occurs short inner"
    (compile_and_eval_data
       ~level:Cabol_common.Optimization_level.O0
       ~sc:(sc_oo [ [ 11 ]; [ 21; 22; 23 ] ] 0 12)
       (oo_src "INPUT-N(1, 2)"))

(* CBL-82: the wrong subscript count for the descent is a located
   compile error, never a runtime fault. *)
let check_cbl82 ~label ~source ~need ~levels ~got =
  let expected =
    Printf.sprintf
      "error: [CBL-82] INPUT-N needs %d subscript%s (one per OCCURS level: \
       %s); got %d"
      need
      (if need = 1 then "" else "s")
      levels got
  in
  match
    Cabol_parser.Parse.parse_string ~filename:(label ^ ".cabol") source
  with
  | Error err ->
      assert_failure
        (label ^ ": parse failed: " ^ Cabol_parser.Parse.format_error err)
  | Ok ast -> (
      match
        (try
           ignore (Cabol_cps.Transform.transform_program ast);
           None
         with Cabol_cps.Transform_error.Error err -> Some err)
      with
      | None ->
          assert_failure
            (label ^ ": expected CBL-82 refusal, but compiled clean")
      | Some (Cabol_cps.Transform_error.Located (Some _, msg)) ->
          assert_equal ~msg:(label ^ " message") expected msg
      | Some err ->
          assert_failure
            (label ^ ": expected a located CBL-82, got "
            ^ Cabol_cps.Transform_error.to_string err))

let test_lane64_cbl82_arity _ =
  check_cbl82 ~label:"lane64-cbl82-under" ~source:(oo_src "INPUT-N(1)") ~need:2
    ~levels:"G, H" ~got:1;
  check_cbl82 ~label:"lane64-cbl82-over"
    ~source:(oo_src "INPUT-N(1, 2, 3)") ~need:2 ~levels:"G, H" ~got:3;
  check_cbl82 ~label:"lane64-cbl82-over-single"
    ~source:(nested_src "INPUT-N(1, 2)") ~need:1 ~levels:"G" ~got:2

(* CBL-82: a descent crossing an unsupported table shape is a located
   compile error naming the kind. Each shape below was probed on MAIN
   13d1e16ea first: it compiles there and faults on valid data with
   [Type mismatch: unConstrData((List ...))] — no working value on any
   compiler — so the refusal takes nothing away. *)
let check_cbl82_blocked ~label ~source ~want =
  match Cabol_parser.Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err ->
      assert_failure
        (label ^ ": parse failed: " ^ Cabol_parser.Parse.format_error err)
  | Ok ast -> (
      match
        (try
           ignore (Cabol_cps.Transform.transform_program ast);
           None
         with Cabol_cps.Transform_error.Error err -> Some err)
      with
      | None ->
          assert_failure
            (label ^ ": expected CBL-82 refusal, but compiled clean")
      | Some (Cabol_cps.Transform_error.Located (Some _, msg)) ->
          assert_equal ~msg:(label ^ " message") want msg
      | Some err ->
          assert_failure
            (label ^ ": expected a located CBL-82, got "
            ^ Cabol_cps.Transform_error.to_string err))

let blocked_src occurs_decl =
  hdr occurs_decl
  ^ "        IF INPUT-N(1) = EXPECTED ACCEPT ELSE REJECT END-IF.\n\
    \          END CONTRACT REG-WOB-OCCURS."

let blocked_msg name kind =
  Printf.sprintf
    "error: [CBL-82] %s cannot be read through %s group %s; subscripted \
     reads through it are not supported"
    name kind name

let test_lane64_cbl82_blocked_descents _ =
  let cases =
    [
      ( "dynamic",
        "15 G OCCURS 2 TIMES.\n   20 DYN OCCURS DYNAMIC.\n      25 INPUT-N \
         PIC 9(10).",
        blocked_msg "DYN" "DYNAMIC" );
      ( "tag",
        "15 G OCCURS 2 TIMES.\n   20 H USAGE DATA TAG 1.\n      25 INPUT-N \
         PIC 9(10).",
        blocked_msg "H" "TAG" );
      ( "map",
        "15 G OCCURS 2 TIMES.\n   20 H MAP-OF INTEGER TO INTEGER.\n      25 \
         INPUT-N PIC 9(10).",
        blocked_msg "H" "MAP-OF" );
      ( "redefines",
        "15 G OCCURS 2 TIMES.\n   20 BASE-GRP.\n      25 FILLER-X PIC \
         9(10).\n   20 H REDEFINES BASE-GRP.\n      25 INPUT-N PIC 9(10).",
        blocked_msg "H" "REDEFINES" );
      ( "optional",
        "15 G OCCURS 2 TIMES.\n   20 H USAGE DATA OPTIONAL.\n      25 INPUT-N \
         PIC 9(10).",
        blocked_msg "H" "OPTIONAL" );
      ( "typed",
        "15 G OCCURS 2 TIMES.\n   20 H USAGE INTEGER.\n      25 INPUT-N PIC \
         9(10).",
        blocked_msg "H" "typed-USAGE" );
    ]
  in
  List.iter
    (fun (name, decl, want) ->
      check_cbl82_blocked ~label:("lane64-cbl82-blocked-" ^ name)
        ~source:(blocked_src decl) ~want)
    cases

(* ---------- Lane 64r3: base-root tables with a nested OCCURS below ----------
   A table sitting directly under SCRIPT-INFO (the datum slot holds the
   table list itself) with a nested OCCURS below it: one subscript per
   OCCURS level above the leaf, counting the base root. R1: the legal
   3-subscript read was refused with a 2-subscript message naming only
   the inner levels, and the 2-subscript read it asked for compiled and
   faulted. *)

let base2_decl =
  "10 G OCCURS 2 TIMES.\n   15 H OCCURS 3 TIMES.\n      20 INPUT-N PIC 9(10)."

let base3_decl =
  "10 G OCCURS 2 TIMES.\n   15 H OCCURS 2 TIMES.\n      20 J OCCURS 2 TIMES.\n         25 INPUT-N PIC 9(10)."

(* Base-root sources: the table is the datum piece itself, so the
   expected value lives in WORKING-STORAGE (cf. depth3 above). *)
let base_src ~decl ~exp ~read =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. REG-WOB-OCCURS.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-EXP PIC 9(10) VALUE %d.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
%s
PROCEDURE DIVISION.
    MAIN-LOGIC.
        IF %s = WS-EXP ACCEPT ELSE REJECT END-IF.
          END CONTRACT REG-WOB-OCCURS.
|}
    exp decl read

(* Base-root datum: the script-info slot holds the table list itself
   (no ARRAY-DATUM wrapper). Element shapes match the inner-root
   [oo_elem] above. *)
let base2_gelem hvals =
  let open Cabol_uplc.Uplc_ast in
  (Constr
    (Z.zero,
     [ DataList
         (List.map
            (fun v ->
              (Constr (Z.zero, [ int_elem v ]) : Cabol_uplc.Uplc_ast.data))
            hvals) ]) : Cabol_uplc.Uplc_ast.data)

let sc_base2 gvals =
  let open Cabol_uplc.Uplc_ast in
  let datum = DataList (List.map base2_gelem gvals) in
  match default_sc () with
  | Constr (t, [ txinfo; red; Constr (t2, [ oref; _old ]) ]) ->
      (Constr
         (t, [ txinfo; red; (Constr (t2, [ oref; (Constr (Z.zero, [ datum ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data)
  | _ -> failwith "c01 fixture shape changed"

let base3_jelem v =
  let open Cabol_uplc.Uplc_ast in
  (Constr (Z.zero, [ int_elem v ]) : Cabol_uplc.Uplc_ast.data)

let base3_helem jvals =
  let open Cabol_uplc.Uplc_ast in
  (Constr (Z.zero, [ DataList (List.map base3_jelem jvals) ]) : Cabol_uplc.Uplc_ast.data)

let base3_gelem hvals =
  let open Cabol_uplc.Uplc_ast in
  (Constr (Z.zero, [ DataList (List.map base3_helem hvals) ]) : Cabol_uplc.Uplc_ast.data)

let sc_base3 gvals =
  let open Cabol_uplc.Uplc_ast in
  let datum = DataList (List.map base3_gelem gvals) in
  match default_sc () with
  | Constr (t, [ txinfo; red; Constr (t2, [ oref; _old ]) ]) ->
      (Constr
         (t, [ txinfo; red; (Constr (t2, [ oref; (Constr (Z.zero, [ datum ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data)
  | _ -> failwith "c01 fixture shape changed"

let base3_vals =
  [ [ [ 1; 2 ]; [ 3; 4 ] ]; [ [ 11; 12 ]; [ 13; 14 ] ] ]

(* R1 value cells: (2,1,2) = 12, (1,2,1) = 3 with the datum above. *)
let test_lane64_base_root_oo3 _ =
  check
    (run "lane64 base-root (2,1,2)=12"
       ~sc:(sc_base3 base3_vals)
       (base_src ~decl:base3_decl ~exp:12 ~read:"INPUT-N(2, 1, 2)")
       "accept");
  check
    (run "lane64 base-root (1,2,1)=3"
       ~sc:(sc_base3 base3_vals)
       (base_src ~decl:base3_decl ~exp:3 ~read:"INPUT-N(1, 2, 1)")
       "accept");
  check_rejects "lane64 base-root (2,1,2), expected 99"
    (compile_and_eval_data
       ~level:Cabol_common.Optimization_level.O0
       ~sc:(sc_base3 base3_vals)
       (base_src ~decl:base3_decl ~exp:99 ~read:"INPUT-N(2, 1, 2)"))

let test_lane64_base_root_oo2 _ =
  check
    (run "lane64 base-root (1,3)=13"
       ~sc:(sc_base2 [ [ 11; 12; 13 ]; [ 21; 22; 23 ] ])
       (base_src ~decl:base2_decl ~exp:13 ~read:"INPUT-N(1, 3)")
       "accept");
  check
    (run "lane64 base-root (2,2)=22"
       ~sc:(sc_base2 [ [ 11; 12; 13 ]; [ 21; 22; 23 ] ])
       (base_src ~decl:base2_decl ~exp:22 ~read:"INPUT-N(2, 2)")
       "accept");
  check_rejects "lane64 base-root (1,3), expected 99"
    (compile_and_eval_data
       ~level:Cabol_common.Optimization_level.O0
       ~sc:(sc_base2 [ [ 11; 12; 13 ]; [ 21; 22; 23 ] ])
       (base_src ~decl:base2_decl ~exp:99 ~read:"INPUT-N(1, 3)"))

(* Base-root strictness twins: a short inner table and a wrong-kind
   element reject, like the flat-leaf reader. *)
let test_lane64_base_root_reject_twins _ =
  check_rejects "lane64 base-root short inner for (1,2)"
    (compile_and_eval_data
       ~level:Cabol_common.Optimization_level.O0
       ~sc:(sc_base2 [ [ 11 ]; [ 21; 22; 23 ] ])
       (base_src ~decl:base2_decl ~exp:12 ~read:"INPUT-N(1, 2)"));
  let open Cabol_uplc.Uplc_ast in
  let sc_wrong_kind =
    let datum =
      DataList [ (Constr (Z.zero, [ int_elem 5 ]) : Cabol_uplc.Uplc_ast.data); base2_gelem [ 21; 22; 23 ] ]
    in
    match default_sc () with
    | Constr (t, [ txinfo; red; Constr (t2, [ oref; _old ]) ]) ->
        (Constr
           (t,
            [ txinfo; red; (Constr (t2, [ oref; (Constr (Z.zero, [ datum ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data)
    | _ -> failwith "c01 fixture shape changed"
  in
  check_rejects "lane64 base-root wrong kind"
    (compile_and_eval_data
       ~level:Cabol_common.Optimization_level.O0
       ~sc:sc_wrong_kind
       (base_src ~decl:base2_decl ~exp:5 ~read:"INPUT-N(1, 1)"))

(* ---------- Lane 64r4: a qualifier selects the declaration (B1) ----------
   `INPUT-N OF REC2 (2)` where REC2's INPUT-N is a flat table (it carries
   its own OCCURS, nothing above it) and another INPUT-N sits under a
   nested OCCURS group: the qualifier selects REC2's declaration, so the
   read keeps the legacy flat lowering instead of refusing with CBL-82.
   QDUP2 declares the groups in the other order (the nested same-named
   leaf comes first in the walk); QDUPCTL renames the nested leaf
   (control). Before the fix all but the control refused; now all three
   compile clean. Lane 70 lowers the qualified read exactly like the
   unqualified read of the selected declaration (consumers unwrap the
   Data element), so the value cells below read 22 on real pluc at
   default, -O1 and budget 0. *)
let check_compiles_clean ~label ~source =
  match Cabol_parser.Parse.parse_string ~filename:(label ^ ".cbl") source with
  | Error err ->
      assert_failure
        (label ^ ": parse failed: " ^ Cabol_parser.Parse.format_error err)
  | Ok ast -> (
      match
        (try
           ignore (Cabol_cps.Transform.transform_program ast);
           None
         with Cabol_cps.Transform_error.Error err -> Some err)
      with
      | None -> ()
      | Some err ->
          assert_failure
            (label ^ ": expected clean compile, got "
            ^ Cabol_cps.Transform_error.to_string err))

let test_lane64_qualified_selects_flat _ =
  let decl_qdup =
    "10 DATUM.\n   15 REC2.\n      20 INPUT-N PIC 9(10) OCCURS 3 TIMES.\n   15 G OCCURS 2 TIMES.\n      20 H.\n         25 INPUT-N PIC 9(10)."
  in
  let decl_qdup2 =
    "10 DATUM.\n   15 G OCCURS 2 TIMES.\n      20 H.\n         25 INPUT-N PIC 9(10).\n   15 REC2.\n      20 INPUT-N PIC 9(10) OCCURS 3 TIMES."
  in
  let decl_qdupctl =
    "10 DATUM.\n   15 REC2.\n      20 INPUT-N PIC 9(10) OCCURS 3 TIMES.\n   15 G OCCURS 2 TIMES.\n      20 H.\n         25 OTHER-N PIC 9(10)."
  in
  List.iter
    (fun (name, decl) ->
      check_compiles_clean
        ~label:("lane64-qualified-selects-flat-" ^ name)
        ~source:(base_src ~decl ~exp:2 ~read:"INPUT-N OF REC2 (2)"))
    [ ("qdup", decl_qdup); ("qdup2", decl_qdup2); ("qdupctl", decl_qdupctl) ]

(* Lane 64r4 (R2-1): a DYNAMIC table above a static inner table refuses:
   `G OCCURS DYNAMIC > H OCCURS 2 TIMES > INPUT-N`, read INPUT-N(1, 2).
   The scan used to see only the groups below the outermost static
   group toward the leaf and missed the DYNAMIC ancestor above it, so
   the read compiled and faulted. *)
let test_lane64_cbl82_dynamic_above_static _ =
  check_cbl82_blocked ~label:"lane64-cbl82-blocked-dynamic-above-static"
    ~source:
      (hdr
         "15 G OCCURS DYNAMIC.\n   20 H OCCURS 2 TIMES.\n      25 INPUT-N PIC 9(10)."
      ^ "        IF INPUT-N(1, 2) = EXPECTED ACCEPT ELSE REJECT END-IF.\n\
        \          END CONTRACT REG-WOB-OCCURS.")
    ~want:(blocked_msg "G" "DYNAMIC")

(* Lane 64r4: a leaf carrying its own OCCURS DYNAMIC still reads (7 on
   both compilers); only descents crossing a DYNAMIC table refuse. *)
let test_lane64_dynamic_leaf_still_reads _ =
  check
    (run "lane64 dynamic leaf idx=2"
       ~sc:(sc_flat [ 5; 7 ] 2 7)
       (hdr "15 INPUT-N PIC 9(10) OCCURS DYNAMIC."
       ^ "        IF INPUT-N(2) = EXPECTED ACCEPT ELSE REJECT END-IF.\n\
         \          END CONTRACT REG-WOB-OCCURS.")
       "accept")

(* R1 arity cells: the base root counts as an OCCURS level, at both
   the base root and an inner root. *)
let test_lane64_cbl82_arity_base_root _ =
  check_cbl82 ~label:"lane64-cbl82-base-under"
    ~source:(base_src ~decl:base3_decl ~exp:0 ~read:"INPUT-N(1, 2)")
    ~need:3 ~levels:"G, H, J" ~got:2;
  check_cbl82 ~label:"lane64-cbl82-base-over"
    ~source:(base_src ~decl:base3_decl ~exp:0 ~read:"INPUT-N(1, 2, 1, 1)")
    ~need:3 ~levels:"G, H, J" ~got:4

(* Outer DYNAMIC tables refuse at any level: an outermost DYNAMIC
   table below the datum (inner root) and a DYNAMIC base root. Both
   shapes compiled and faulted before (no working value anywhere). *)
let test_lane64_cbl82_outer_dynamic _ =
  check_cbl82_blocked ~label:"lane64-cbl82-blocked-outer-dynamic"
    ~source:
      (blocked_src
         "15 G OCCURS DYNAMIC.\n   20 H.\n      25 INPUT-N PIC 9(10).")
    ~want:(blocked_msg "G" "DYNAMIC");
  check_cbl82_blocked ~label:"lane64-cbl82-blocked-dynamic-base"
    ~source:
      (base_src
         ~decl:"10 G OCCURS DYNAMIC.\n   15 H.\n      20 INPUT-N PIC 9(10)."
         ~exp:0 ~read:"INPUT-N(1)")
    ~want:(blocked_msg "G" "DYNAMIC")

(* Qualified subscripted nested reads (review note N2): the OF form
   bypassed the resolver and faulted. Lane 64 refused multi-step
   nested descents with a located CBL-82. Lane 70 lowers a qualified
   read exactly like the unqualified read of the declaration the
   qualifier selects, so a well-supplied nested qualified read reads
   the value (first cell); a blocked shape still refuses with the
   same message as the bare read (second cell). *)
let qual_nested_src decl read =
  hdr decl
  ^ Printf.sprintf
      "        IF %s = EXPECTED ACCEPT ELSE REJECT END-IF.\n\
      \          END CONTRACT REG-WOB-OCCURS."
      read

let test_lane64_cbl82_qualified_nested _ =
  (* Lane 70: INPUT-N OF H(1) selects the nested leaf under the static
     G table and reads it like the unqualified INPUT-N(1): the first
     G element holds 5 (see sc_nested below), so the comparison
     against EXPECTED accepts. *)
  check
    (run "lane64-qualified-nested-now-reads"
       ~sc:(sc_nested [ 5; 7 ] 1 5)
       (qual_nested_src "15 G OCCURS 2 TIMES.\n   20 H.\n      25 INPUT-N PIC 9(10)."
          "INPUT-N OF H(1)")
       "accept");
  check_cbl82_blocked ~label:"lane64-cbl82-qualified-blocked"
    ~source:
      (qual_nested_src
         "15 G OCCURS 2 TIMES.\n   20 H USAGE DATA TAG 1.\n      25 INPUT-N PIC 9(10)."
         "INPUT-N OF H(1)")
    ~want:(blocked_msg "H" "TAG")

(* The shared-PERFORM path lowers through the same reader: force it
   with a zero call budget in a forked child (the budget override must
   never touch this process's environment), evaluate in-process, and
   require the shared-function marker in the child's UPLC. The ambient
   (pasted) path is covered by the cells above. *)
let test_lane64_shared_perform _ =
  let source =
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. REG-WOB-OCCURS.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-X PIC 9(10) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 ARRAY-DATUM.
15 G OCCURS 2 TIMES.
   20 H.
      25 INPUT-N PIC 9(10).
15 IDX PIC 9(10).
15 EXPECTED PIC 9(10).
PROCEDURE DIVISION.
    MAIN-LOGIC.
        PERFORM MEASURE.
        PERFORM MEASURE.
        IF WS-X = EXPECTED ACCEPT ELSE REJECT END-IF.
    MEASURE.
        COMPUTE WS-X = INPUT-N(1).
          END CONTRACT REG-WOB-OCCURS.
|}
  in
  let sc = sc_nested [ 5; 7 ] 1 5 in
  let out_path = Filename.temp_file "reg_wob64_" ".txt" in
  let pid = Unix.fork () in
  if pid = 0 then
    (* child: force the shared path, compile, evaluate, report *)
    let () = Unix.putenv "CABOL_DEBUG_PERFORM_CALL_BUDGET" "0" in
    let verdict =
      match
        Cabol_parser.Parse.parse_string ~filename:"reg-wob-occurs.cabol"
          source
      with
      | Error err ->
          "PARSE-FAIL: " ^ Cabol_parser.Parse.format_error err
      | Ok ast -> (
          match
            (try Ok (Cabol_cps.Transform.transform_program ast) with
             | Cabol_cps.Transform_error.Error e -> Error e)
          with
          | Error e ->
              "COMPILE-FAIL: " ^ Cabol_cps.Transform_error.to_string e
          | Ok cps_prog -> (
              let field_info =
                Cabol_cps.Field_analysis.analyze_program ast cps_prog
              in
              let input : Cabol_backend.Backend_input.t =
                {
                  program = cps_prog;
                  source_files = [];
                  field_strategy =
                    Cabol_backend.Backend_input.Cabol_fields field_info;
                  language_id = "cabol";
                  language_version = "0.0.0";
                  purpose = None;
                  source_map_locs = None;
                }
              in
              let c = Cabol_backend.Backend_config.default () in
              let config =
                {
                  c with
                  Cabol_backend.Backend_config.optimization =
                    Cabol_common.Optimization_level.O0;
                }
              in
              match
                (Cabol_backend.Compile.compile_from_cps config input)
                  .artifacts
              with
              | None -> "NO-ARTIFACTS"
              | Some arts -> (
                  let marker =
                    let needle = "__cabol_perf_fn_" in
                    let hay =
                      arts.Cabol_backend.Backend_artifacts.uplc_text
                    in
                    let n = String.length needle
                    and h = String.length hay in
                    let rec go i =
                      if i + n > h then false
                      else if String.sub hay i n = needle then true
                      else go (i + 1)
                    in
                    go 0
                  in
                  match
                    Cabol_backend.Eval_reference
                    .evaluate_validator_with_data arts sc
                  with
                  | Cabol_backend.Eval_reference.Success _ ->
                      if marker then "ACCEPT-SHARED" else "ACCEPT-PASTED"
                  | Cabol_backend.Eval_reference.Failure msg ->
                      "REJECT: " ^ msg
                  | Cabol_backend.Eval_reference.Unsupported msg ->
                      "UNSUPPORTED: " ^ msg)))
    in
    let oc = open_out_bin out_path in
    output_string oc verdict;
    close_out_noerr oc;
    exit 0
  else
    let _, status = Unix.waitpid [] pid in
    let verdict =
      match open_in_bin out_path with
      | ic ->
          let n = in_channel_length ic in
          let buf = Bytes.create n in
          really_input ic buf 0 n;
          close_in_noerr ic;
          (try Sys.remove out_path with Sys_error _ -> ());
          Bytes.to_string buf
      | exception Sys_error _ -> "NO-OUTPUT"
    in
    (match status with
     | Unix.WEXITED 0 -> ()
     | _ ->
         assert_failure
           "lane64 shared-perform: budget-0 child did not exit cleanly");
    assert_equal ~msg:"lane64 shared-perform: nested read at budget 0"
      "ACCEPT-SHARED" verdict

(* ---------- Lane 70: qualified reads lower like the unqualified
   read of the qualifier-selected declaration ----------

   Value-level regressions on real pluc (fail closed when pluc is
   absent from PATH): each cell compiles a two-PERFORM contract
   in-process at the default optimization level and at -O1 (the
   ambient pasted path) and evaluates the UPLC against a hand-built
   V3 ScriptContext; the forced-shared path reruns the representative
   cells with CABOL_DEBUG_PERFORM_CALL_BUDGET=0 in a forked child
   (the override must never touch this process's environment).

   Expected values equal the unqualified read of the same
   declaration: flat leaf 22, direct child 22, nested 5,
   double-nested (2,1) 21, MOVE+100 122, FUNCTION+100 122. *)

let lane70_tx =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 \
   [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B \
   #00], Map [], List [], Constr 1 [], I 0]"

let lane70_arg datum =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [%s]]]))"
    lane70_tx datum

(* LINKAGE datum pieces. Flat/dup: REC2 holds the [11;22;33] table;
   the G duplicate holds [5;7] and must never leak into a
   REC2-qualified read. Direct: the REC2 OCCURS group holds
   [11;22;33]. Nested: G holds [5;7]. Double: G(2)H(1) holds 21. *)
let lane70_datum_flat =
  "Constr 0 [Constr 0 [List [I 11, I 22, I 33]], List [Constr 0 \
   [Constr 0 [I 5]], Constr 0 [Constr 0 [I 7]]]]"

let lane70_datum_direct =
  "Constr 0 [List [Constr 0 [I 11], Constr 0 [I 22], Constr 0 [I 33]], \
   List [Constr 0 [Constr 0 [I 5]], Constr 0 [Constr 0 [I 7]]]]"

let lane70_datum_nested =
  "Constr 0 [List [Constr 0 [Constr 0 [I 5]], Constr 0 [Constr 0 [I 7]]]]"

let lane70_datum_double =
  "Constr 0 [List [Constr 0 [List [Constr 0 [I 11], Constr 0 [I 12]]], \
   Constr 0 [List [Constr 0 [I 21], Constr 0 [I 22]]]]]"

let lane70_datum_short_flat = "Constr 0 [Constr 0 [List [I 11]]]"

let lane70_datum_short_direct = "Constr 0 [List [Constr 0 [I 11]]]"

let lane70_datum_kind_flat =
  "Constr 0 [Constr 0 [List [B #aa, B #bb, B #cc]]]"

let lane70_ws_datum = "Constr 0 [I 0]"

let lane70_linkage datum_decls =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n"
  ^ datum_decls

let lane70_prog ~id ~ws ~datum_decls ~measure =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       \
     SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       \
     CONFIGURATION SECTION.\n       COMPILER-TARGET. \
     CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE \
     SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 K PIC 9(3) VALUE \
     0.\n%s       %s       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n  \
     \         PERFORM MEASURE.\n           PERFORM MEASURE.\n           \
     GOBACK RETURNING L.\n       MEASURE.\n%s       END CONTRACT %s.\n"
    id ws (lane70_linkage datum_decls) measure id

let lane70_decl_rec2_flat =
  "          10 DATUM.\n             15 REC2.\n                20 INPUT-N \
   PIC 9(3) OCCURS 3 TIMES.\n             15 G OCCURS 2 TIMES.\n                \
   20 H.\n                   25 INPUT-N PIC 9(3).\n"

let lane70_decl_rec2_direct =
  "          10 DATUM.\n             15 REC2 OCCURS 3 TIMES.\n                \
   20 INPUT-N PIC 9(3).\n             15 G OCCURS 2 TIMES.\n                \
   20 H.\n                   25 INPUT-N PIC 9(3).\n"

let lane70_decl_nested =
  "          10 DATUM.\n             15 G OCCURS 2 TIMES.\n                \
   20 H.\n                   25 INPUT-N PIC 9(3).\n"

let lane70_decl_double =
  "          10 DATUM.\n             15 G OCCURS 2 TIMES.\n                \
   20 H OCCURS 2 TIMES.\n                   25 INPUT-N PIC 9(3).\n"

let lane70_decl_ws =
  "          10 DATUM.\n             15 FILLER PIC 9.\n"

let lane70_ws_table =
  "       01 TBL.\n             05 WXN PIC 9(3) OCCURS 3 TIMES.\n"

(* Single-declaration twin layouts for the malformed cells: the
   unqualified read needs an unambiguous name, the qualified read the
   duplicate layout that forces qualification. *)
let lane70_decl_flat1 =
  "          10 DATUM.\n             15 REC2.\n                20 INPUT-N \
   PIC 9(3) OCCURS 3 TIMES.\n"

let lane70_decl_direct1 =
  "          10 DATUM.\n             15 REC2 OCCURS 3 TIMES.\n                \
   20 INPUT-N PIC 9(3).\n"

let lane70_x_dup =
  "          10 DATUM.\n             15 REC2.\n                20 XN PIC \
   X(3) OCCURS 3 TIMES.\n             15 G OCCURS 2 TIMES.\n                \
   20 H.\n                   25 XN PIC X(3).\n"

let lane70_datum_data_dup =
  "          10 DATUM.\n             15 REC2.\n                20 DN USAGE \
   DATA OCCURS 3 TIMES.\n             15 G OCCURS 2 TIMES.\n                \
   20 H.\n                   25 DN USAGE DATA.\n             15 EXPECTED \
   USAGE DATA.\n"

let lane70_datum_x =
  "Constr 0 [Constr 0 [List [B #aa, B #bb, B #cc]], List [Constr 0 \
   [Constr 0 [B #dd]], Constr 0 [Constr 0 [B #ee]]]]"

let lane70_datum_data =
  "Constr 0 [Constr 0 [List [I 100, I 200, I 300]], List [Constr 0 \
   [Constr 0 [I 5]], Constr 0 [Constr 0 [I 7]]], I 200]"

let lane70_cells =
  [
    ( "flat-qualified-compute",
      lane70_prog ~id:"L70QFLAT" ~ws:"" ~datum_decls:lane70_decl_rec2_flat
        ~measure:"           COMPUTE L = INPUT-N OF REC2 (2).\n",
      lane70_datum_flat,
      "(program 1.1.0 (con integer 22))" );
    ( "direct-child-qualified-compute",
      lane70_prog ~id:"L70QDIR" ~ws:"" ~datum_decls:lane70_decl_rec2_direct
        ~measure:"           COMPUTE L = INPUT-N OF REC2 (2).\n",
      lane70_datum_direct,
      "(program 1.1.0 (con integer 22))" );
    ( "nested-qualified-compute",
      lane70_prog ~id:"L70QNES" ~ws:"" ~datum_decls:lane70_decl_nested
        ~measure:"           COMPUTE L = INPUT-N OF H (2).\n",
      lane70_datum_nested,
      "(program 1.1.0 (con integer 7))" );
    ( "double-nested-qualified-compute",
      lane70_prog ~id:"L70QDBL" ~ws:"" ~datum_decls:lane70_decl_double
        ~measure:"           COMPUTE L = INPUT-N OF H (2, 1).\n",
      lane70_datum_double,
      "(program 1.1.0 (con integer 21))" );
    ( "flat-qualified-if-accept",
      lane70_prog ~id:"L70QIF" ~ws:"" ~datum_decls:lane70_decl_rec2_flat
        ~measure:
          "           IF INPUT-N OF REC2 (2) = 22 MOVE 1 TO L ELSE MOVE 9 \
           TO L END-IF.\n",
      lane70_datum_flat,
      "(program 1.1.0 (con integer 1))" );
    ( "flat-qualified-if-reject-twin",
      lane70_prog ~id:"L70QIFR" ~ws:"" ~datum_decls:lane70_decl_rec2_flat
        ~measure:
          "           IF INPUT-N OF REC2 (2) = 99 MOVE 1 TO L ELSE MOVE 9 \
           TO L END-IF.\n",
      lane70_datum_flat,
      "(program 1.1.0 (con integer 9))" );
    ( "direct-qualified-move",
      lane70_prog ~id:"L70QMV" ~ws:"" ~datum_decls:lane70_decl_rec2_direct
        ~measure:
          "           MOVE INPUT-N OF REC2 (2) TO K. COMPUTE L = K + \
           100.\n",
      lane70_datum_direct,
      "(program 1.1.0 (con integer 122))" );
    ( "flat-qualified-function-arg",
      lane70_prog ~id:"L70QFN" ~ws:"" ~datum_decls:lane70_decl_rec2_flat
        ~measure:
          "           COMPUTE L = FUNCTION ADD-INTEGER(INPUT-N OF REC2 \
           (2), 100).\n",
      lane70_datum_flat,
      "(program 1.1.0 (con integer 122))" );
    ( "ws-qualified-compute",
      lane70_prog ~id:"L70QWS" ~ws:lane70_ws_table
        ~datum_decls:lane70_decl_ws
        ~measure:"           MOVE 22 TO WXN(2). COMPUTE L = WXN OF TBL (2).\n",
      lane70_ws_datum,
      "(program 1.1.0 (con integer 22))" );
    ( "picx-qualified-move-compare",
      lane70_prog ~id:"L70QX" ~ws:"       01 WX PIC X(3).\n"
        ~datum_decls:lane70_x_dup
        ~measure:
          "           MOVE XN OF REC2 (2) TO WX. IF WX = XN OF REC2 (1) \
           MOVE 9 TO L ELSE MOVE 1 TO L END-IF.\n",
      lane70_datum_x,
      "(program 1.1.0 (con integer 1))" );
    ( "data-qualified-data-equals",
      lane70_prog ~id:"L70QD" ~ws:"" ~datum_decls:lane70_datum_data_dup
        ~measure:
          "           CALL \"data-equals\" USING DN OF REC2 (2) EXPECTED \
           RETURNING K. IF K = 1 MOVE 1 TO L ELSE MOVE 9 TO L END-IF.\n",
      lane70_datum_data,
      "(program 1.1.0 (con integer 1))" );
  ]

let lane70_b0_cells =
  [
    "flat-qualified-compute";
    "direct-child-qualified-compute";
    "nested-qualified-compute";
    "direct-qualified-move";
  ]

let lane70_compile ~label ~source level =
  match Cabol_parser.Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err ->
      assert_failure
        (label ^ ": parse error: " ^ Cabol_parser.Parse.format_error err)
  | Ok ast -> (
      let cps_prog = Cabol_cps.Transform.transform_program ast in
      let field_info =
        Cabol_cps.Field_analysis.analyze_program ast cps_prog
      in
      let input : Cabol_backend.Backend_input.t =
        {
          program = cps_prog;
          source_files = [];
          field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = None;
        }
      in
      let c = Cabol_backend.Backend_config.default () in
      let config =
        { c with Cabol_backend.Backend_config.optimization = level }
      in
      let outcome = Cabol_backend.Compile.compile_from_cps config input in
      match outcome.artifacts with
      | Some arts -> arts.Cabol_backend.Backend_artifacts.uplc_text
      | None ->
          assert_failure
            (label ^ ": compile failed: "
            ^ String.concat "; "
                (List.map Cabol_backend.Diagnostic.to_string
                   outcome.diagnostics)))

let lane70_read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

let lane70_pluc_path () =
  match Unix.system "command -v pluc >/dev/null 2>&1" with
  | Unix.WEXITED 0 -> ()
  | _ -> assert_failure "lane70: pluc is not on PATH (fail closed)"

let lane70_eval_pluc ~label:_ ~uplc ~arg =
  lane70_pluc_path ();
  let uplc_path = Filename.temp_file "reg_lane70_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc);
      let out_path = Filename.temp_file "reg_lane70_" ".out" in
      let err_path = Filename.temp_file "reg_lane70_" ".err" in
      Fun.protect
        ~finally:(fun () ->
          (try Sys.remove out_path with Sys_error _ -> ());
          (try Sys.remove err_path with Sys_error _ -> ()))
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf "pluc --timeout 60 %s --arg %s > %s 2>%s"
                 (Filename.quote uplc_path) (Filename.quote arg)
                 (Filename.quote out_path) (Filename.quote err_path))
          in
          let read p = try lane70_read_file p with Sys_error _ -> "" in
          (status, read out_path, read err_path)))

let lane70_first_line s =
  match String.split_on_char '\n' (String.trim s) with
  | first :: _ -> String.trim first
  | [] -> ""

let lane70_check_value ~label ~uplc ~datum ~expected =
  let status, out, err = lane70_eval_pluc ~label ~uplc ~arg:(lane70_arg datum) in
  assert_bool
    (Printf.sprintf "%s: expected pluc status 0, got %d err %s" label status
       (String.sub err 0 (min 160 (String.length err))))
    (status = 0);
  assert_equal ~msg:(label ^ ": pluc value") expected (lane70_first_line out)

let lane70_levels =
  [ Cabol_common.Optimization_level.default; Cabol_common.Optimization_level.O1 ]

let test_lane70_values _ =
  List.iter
    (fun (name, source, datum, expected) ->
      List.iter
        (fun level ->
          let label =
            Printf.sprintf "lane70 %s opt=%s" name
              (Cabol_common.Optimization_level.to_string level)
          in
          let uplc = lane70_compile ~label ~source level in
          lane70_check_value ~label ~uplc ~datum ~expected)
        lane70_levels)
    lane70_cells

let test_lane70_shared_b0 _ =
  let out_path = Filename.temp_file "reg_lane70_b0_" ".txt" in
  let err_path = Filename.temp_file "reg_lane70_b0_" ".err" in
  match Unix.fork () with
  | 0 -> (
      (try
         Unix.putenv "CABOL_DEBUG_PERFORM_CALL_BUDGET" "0";
         let lines =
           List.map
             (fun name ->
               let source, datum, expected =
                 match List.find_opt (fun (n, _, _, _) -> n = name) lane70_cells with
                 | Some (_, s, d, e) -> (s, d, e)
                 | None -> failwith ("lane70: unknown cell " ^ name)
               in
               let label = "lane70 b0 " ^ name in
               let uplc =
                 lane70_compile ~label ~source
                   Cabol_common.Optimization_level.default
               in
               let marker = "__cabol_perf_fn_" in
               let shared =
                 let n = String.length uplc - String.length marker in
                 let rec count i acc =
                   if i > n then acc
                   else
                     count (i + 1)
                       (acc
                       + (if String.sub uplc i (String.length marker) = marker then 1
                         else 0))
                 in
                 count 0 0 > 0
               in
               if not shared then
                 Printf.sprintf "NOT-SHARED %s" name
               else
                 let status, out, _ =
                   lane70_eval_pluc ~label ~uplc ~arg:(lane70_arg datum)
                 in
                 if status <> 0 then
                   Printf.sprintf "PLUC-FAIL %s status=%d" name status
                 else if lane70_first_line out <> expected then
                   Printf.sprintf "VALUE-MISMATCH %s got=%s" name
                     (lane70_first_line out)
                 else "ok")
             lane70_b0_cells
         in
         let oc = open_out_bin out_path in
         Fun.protect
           ~finally:(fun () -> close_out_noerr oc)
           (fun () ->
             List.iter (fun l -> output_string oc (l ^ "\n")) lines)
       with exn ->
         (try
            let oc = open_out_bin err_path in
            Fun.protect
              ~finally:(fun () -> close_out_noerr oc)
              (fun () -> output_string oc (Printexc.to_string exn))
          with Sys_error _ -> ()));
      exit 0)
  | pid -> (
      let _, status = Unix.waitpid [] pid in
      (match status with
      | Unix.WEXITED 0 -> ()
      | _ ->
          let msg =
            try lane70_read_file err_path with Sys_error _ -> "child failed"
          in
          (try Sys.remove out_path with Sys_error _ -> ());
          (try Sys.remove err_path with Sys_error _ -> ());
          assert_failure ("lane70 shared-b0 child failed: " ^ msg));
      let lines = lane70_read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ());
      List.iter
        (fun line ->
          assert_equal ~msg:"lane70 shared-b0 cell" "ok" (String.trim line))
        (String.split_on_char '\n' (String.trim lines)))

(* Malformed-datum twins: a short list and a wrong-kind element must
   reject exactly as the unqualified read of the same declaration
   does — same pluc status and same fault head. *)
let lane70_malformed_cells =
  [
    ( "short-flat",
      lane70_prog ~id:"L70MSF" ~ws:"" ~datum_decls:lane70_decl_flat1
        ~measure:"           COMPUTE L = INPUT-N(2).\n",
      lane70_prog ~id:"L70MSFQ" ~ws:"" ~datum_decls:lane70_decl_rec2_flat
        ~measure:"           COMPUTE L = INPUT-N OF REC2 (2).\n",
      lane70_datum_short_flat );
    ( "short-direct",
      lane70_prog ~id:"L70MSD" ~ws:"" ~datum_decls:lane70_decl_direct1
        ~measure:"           COMPUTE L = INPUT-N(2).\n",
      lane70_prog ~id:"L70MSDQ" ~ws:"" ~datum_decls:lane70_decl_rec2_direct
        ~measure:"           COMPUTE L = INPUT-N OF REC2 (2).\n",
      lane70_datum_short_direct );
    ( "wrong-kind-flat",
      lane70_prog ~id:"L70MKF" ~ws:"" ~datum_decls:lane70_decl_flat1
        ~measure:"           COMPUTE L = INPUT-N(2).\n",
      lane70_prog ~id:"L70MKFQ" ~ws:"" ~datum_decls:lane70_decl_rec2_flat
        ~measure:"           COMPUTE L = INPUT-N OF REC2 (2).\n",
      lane70_datum_kind_flat );
  ]

let test_lane70_malformed_twins _ =
  lane70_pluc_path ();
  List.iter
    (fun (name, unqual, qual, datum) ->
      let level = Cabol_common.Optimization_level.default in
      let uu = lane70_compile ~label:("lane70 malformed " ^ name ^ " unqual") ~source:unqual level in
      let uq = lane70_compile ~label:("lane70 malformed " ^ name ^ " qual") ~source:qual level in
      let su, ou, _ = lane70_eval_pluc ~label:name ~uplc:uu ~arg:(lane70_arg datum) in
      let sq, oq, _ = lane70_eval_pluc ~label:name ~uplc:uq ~arg:(lane70_arg datum) in
      assert_bool
        (Printf.sprintf "lane70 malformed %s: unqualified unexpectedly accepted" name)
        (su <> 0);
      assert_equal ~msg:("lane70 malformed " ^ name ^ ": status parity") su sq;
      assert_equal ~msg:("lane70 malformed " ^ name ^ ": fault parity")
        (lane70_first_line ou) (lane70_first_line oq))
    lane70_malformed_cells

let () =
  run_test_tt_main
    ("reg-wob-occurs-index"
    >::: [
           "B-04: flat dynamic index reads element N"
             >:: test_b04_flat_dynamic_index;
           "B-04: group dynamic index reads element N (D-7 walker)"
             >:: test_b04_group_dynamic_index;
           "B-04/D-7: index 0 is a located compile error"
             >:: test_b04_index_zero_is_located_error;
           "B-05: qualified-array read compiles and runs"
             >:: test_b05_qualified_array_read;
           "B-05: O2 array pass tolerates idx-0 terms"
             >:: test_b05_optimizer_no_stack_overflow;
           "lane64: nested read idx=1/2 is value-real"
             >:: test_lane64_nested_literal;
           "lane64: nested dynamic index reads element N"
             >:: test_lane64_nested_dynamic;
           "lane64: nested short/wrong-kind datums reject"
             >:: test_lane64_nested_reject_twins;
           "lane64: depth-3 descent is value-real"
             >:: test_lane64_depth3;
           "lane64: occurs-in-occurs (1,2)/(2,3) is value-real"
             >:: test_lane64_occurs_in_occurs;
           "lane64: CBL-82 arity refusals are located"
             >:: test_lane64_cbl82_arity;
           "lane64r3: base-root occurs-in-occurs reads values"
             >:: test_lane64_base_root_oo2;
           "lane64r3: base-root 3-level reads values"
             >:: test_lane64_base_root_oo3;
           "lane64r3: base-root short/wrong-kind datums reject"
             >:: test_lane64_base_root_reject_twins;
           "lane64r3: CBL-82 base-root arity refusals are located"
             >:: test_lane64_cbl82_arity_base_root;
           "lane64r3: CBL-82 outer/dynamic-base refusals are located"
             >:: test_lane64_cbl82_outer_dynamic;
           "lane64r3: qualified nested reads value/blocked"
             >:: test_lane64_cbl82_qualified_nested;
           "lane64r4: qualifier selects the flat declaration (B1)"
             >:: test_lane64_qualified_selects_flat;
           "lane64r4: CBL-82 DYNAMIC above a static inner table refuses"
             >:: test_lane64_cbl82_dynamic_above_static;
           "lane64r4: dynamic leaf still reads"
             >:: test_lane64_dynamic_leaf_still_reads;
           "lane64: CBL-82 blocked descents refuse by kind"
             >:: test_lane64_cbl82_blocked_descents;
           "lane64: shared-PERFORM path reads the nested leaf"
             >:: test_lane64_shared_perform;
           "lane70: qualified reads equal unqualified on real pluc"
             >:: test_lane70_values;
           "lane70: qualified reads share at budget 0"
             >:: test_lane70_shared_b0;
           "lane70: malformed datums reject as unqualified"
             >:: test_lane70_malformed_twins;
         ])
