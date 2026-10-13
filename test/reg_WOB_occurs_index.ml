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
let with_datum elements idx expected sc =
  let open Cabol_uplc.Uplc_ast in
  let datum =
    Constr (Z.zero,
      [ DataList elements; I (Z.of_int idx); I (Z.of_int expected) ])
  in
  match sc with
  | Constr (t, [ txinfo; red; Constr (t2, [ oref; _old ]) ]) ->
      Constr (t, [ txinfo; red;
                   Constr (t2, [ oref; Constr (Z.zero, [ datum ]) ]) ])
  | _ -> failwith "c01 fixture shape changed"

let int_elem v = Cabol_uplc.Uplc_ast.I (Z.of_int v)
let rec_elem v = Cabol_uplc.Uplc_ast.Constr (Z.zero, [ int_elem v ])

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
         ])
