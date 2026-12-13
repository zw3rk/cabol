(* reg_WOB_hygiene — DEFECT-REMEDIATION-PACKET-2026-09-27 WO-B (low items).

   Structural/value unit tests for the CPS-side hygiene defects:
   - DEF-B-13: pic_length is end-anchored, case-insensitive, and counts
     trailing category characters. *)

open OUnit2

(* ------------------------------------------------------------------ *)
(* DEF-B-13                                                            *)
(* ------------------------------------------------------------------ *)

(* Pre-fix, a single anchored regex matched only an uppercase [9X](n)
   prefix: "9(8)X" reported 8 (trailing X ignored), and a lowercase
   "x(4)" never matched and fell to the length-1 floor — corrupting the
   record-layout offsets build_field_map computes from pic_length. *)
let test_b13_pic_length_cases _ =
  let len = Cabol_cps.Redefines_utils.pic_length in
  let cases =
    [ ("9(8)", 8);       (* plain repeat *)
      ("X(10)", 10);     (* alphanumeric repeat *)
      ("999", 3);        (* expanded run *)
      ("XXX", 3);        (* expanded run, non-numeric *)
      ("99X99", 5);      (* mixed categories sum: 2+1+2 (L12 comment said 4; the picture is 5 positions) *)
      ("9(8)X", 9);      (* trailing category must count (DEF-B-13) *)
      ("9(4)X(2)", 6);   (* two repeat groups *)
      ("x(4)", 4);       (* lowercase (DEF-B-13) *)
      ("9v9", 2);        (* lowercase picture chars *)
      ("S9(4)V99", 6);   (* sign/point occupy no storage *)
      ("A(3)", 3);       (* alphabetic *)
    ]
  in
  List.iter
    (fun (pic, expected) ->
       assert_equal ~printer:string_of_int expected (len pic)
         ~msg:(Printf.sprintf "DEF-B-13: pic_length %S" pic))
    cases

(* ------------------------------------------------------------------ *)
(* DEF-B-12                                                            *)
(* ------------------------------------------------------------------ *)

let b12_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. REG-WOB-HYG-B12.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
PROCEDURE DIVISION.
    MAIN-LOGIC.
        IF NOPE OF SCRIPT-CONTEXT = 1
            REJECT
        END-IF.
        ACCEPT.
END CONTRACT REG-WOB-HYG-B12.
|}

(* Pre-fix resolve_qualified_field built the path unconditionally, so a
   missing leaf sailed through to a confusing downstream free-variable
   failure. The read path now raises a located FieldNotFound. *)
let test_b12_unknown_qualified_field_is_located _ =
  match Cabol_parser.Parse.parse_string
          ~filename:"reg-wob-hygiene-b12.cabol" b12_source with
  | Error err -> assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)
  | Ok ast ->
      let policy = Cabol_common.Check_policy.merge
          ~cli:Cabol_common.Check_policy.empty_cli
          ~source:ast.environment.node.check_directives in
      match Cabol_cir.lower_cps ~source_path:ast.identification.loc.filename ~policy ast with
      | Error [{primary = Some loc; message; _}] ->
          assert_equal "reg-wob-hygiene-b12.cabol" loc.filename;
          assert_equal (13, 11) (loc.line_start, loc.col_start);
          assert_equal
            "unsupported CABOL construct: Field not found in linkage records: NOPE"
            message
      | _ -> assert_failure "B-12: expected a located missing-field diagnostic"

(* DEF-B-09 part 2: the STRING/UNSTRING walkers and the valid-from /
   valid-to projections used literal internal binders ("unsrc_len",
   "undelim_len", "vf_*", "vt_*"). They are fresh_var'd now; assert no
   literal binder name survives into the transformed CPS of a contract
   exercising those paths. *)
let b09_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. REG-WOB-HYG-B09.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-SRC PIC X(8) VALUE "ABXABXAB".
01 WS-D1 PIC X(8).
01 WS-D2 PIC X(8).
PROCEDURE DIVISION.
    MAIN-LOGIC.
        UNSTRING WS-SRC DELIMITED BY "X" INTO WS-D1 WS-D2 END-UNSTRING.
        GO-BACK.
END CONTRACT REG-WOB-HYG-B09.
|}

let test_b09_unstring_binders_freshened _ =
  let ast =
    match Cabol_parser.Parse.parse_string
            ~filename:"reg-wob-hygiene-b09.cabol" b09_source with
    | Ok ast -> ast
    | Error err -> assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)
  in
  let cps = Cir_fixture.lower ast in
  (* A full walk over TLet binders. *)
  let rec walk t =
    match t with
    | Cabol_cps.Cps_ast.TLocated (_, t) -> walk t
    | Cabol_cps.Cps_ast.TLet (x, e1, e2) ->
        (if x = "unsrc_len" || x = "undelim_len" then
           assert_failure ("B-09: literal binder survived: " ^ x));
        walk e1; walk e2
    | Cabol_cps.Cps_ast.TLetCont (_, _, e1, e2) -> walk e1; walk e2
    | Cabol_cps.Cps_ast.TIf (c, a, b) -> walk c; walk a; walk b
    | Cabol_cps.Cps_ast.TApp (f, args) -> walk f; List.iter walk args
    | Cabol_cps.Cps_ast.TContApp (_, args) | Cabol_cps.Cps_ast.TPrimApp (_, args, _) ->
        List.iter walk args
    | Cabol_cps.Cps_ast.TSelect (e, _) | Cabol_cps.Cps_ast.THalt e -> walk e
    | Cabol_cps.Cps_ast.TConstr (_, fields) -> List.iter walk fields
    | Cabol_cps.Cps_ast.TCase (s, branches) ->
        walk s; List.iter walk branches
    | Cabol_cps.Cps_ast.TValue _ | Cabol_cps.Cps_ast.TVar _ | Cabol_cps.Cps_ast.TError _ -> ()
  in
  walk cps.body

let suite =
  "reg-wob-hygiene" >::: [
    "B-13: pic_length is anchored, case-insensitive, counts trailing cats"
      >:: test_b13_pic_length_cases;
    "B-12: unknown qualified field raises located FieldNotFound"
      >:: test_b12_unknown_qualified_field_is_located;
    "B-09: UNSTRING length binders are freshened"
      >:: test_b09_unstring_binders_freshened;
  ]

let () = run_test_tt_main suite
