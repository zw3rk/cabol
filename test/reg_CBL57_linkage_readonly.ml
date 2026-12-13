(** reg_CBL57 — user decision 2026-10-24: a write to a LINKAGE item is
    a located COMPILE ERROR (CBL-57). LINKAGE items are read-only
    transaction inputs (datum, redeemer, script context); a program
    that needs a changed value copies it into a WORKING-STORAGE item
    first. Before this change every write form below compiled and was
    silently lost (later reads resolve the script-context field chain
    again).

    Round 3: the refusal is raised in the CPS transform (the Cardano
    lowering), at the point where a write target resolves to LINKAGE
    storage — the same resolution the lowering uses, so the check and
    the lowering cannot disagree. The tests below drive the real
    pipeline (parse, validate, lower) and expect the located
    [Transform_error.LinkageWrite] with the exact message and written
    operand location. The transform raises the first refusal, so
    multi-write programs pin the first error.

    One test per write form the grammar provides (the language has no
    MULTIPLY/DIVIDE statements, no INITIALIZE, no INSPECT CONVERTING
    and no RENAMES), plus a write inside a PERFORMed paragraph (lowered
    at its own location), plus a read-only program over the same items
    that must stay [Valid] and byte-identical (pinned by digest against
    the pre-change compiler output). *)

open OUnit2

let refusal_msg name =
  Printf.sprintf
    "%s is a LINKAGE item (read-only transaction input); MOVE it into \
     a WORKING-STORAGE item and write that."
    name

let set_msg name parent =
  Printf.sprintf
    "%s sets LINKAGE item %s (read-only transaction input); MOVE it into \
     a WORKING-STORAGE item and write that."
    name parent

let data_division = {|
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-A PIC 9(4) VALUE 0.
01 WS-B PIC 9(4) VALUE 0.
01 WS-S PIC X(10) VALUE SPACES.
01 WS-I PIC 9(4) VALUE 0.
01 WS-T PIC 9(4) VALUE 0.
01 WS-P PIC 9(4) VALUE 1.
01 WS-GROUP.
   05 WS-F1 PIC 9(4) VALUE 0.
   05 WS-F2 PIC 9(4) VALUE 0.
01 WS-G2.
   05 WS-H1 PIC 9(4) VALUE 0.
   05 WS-H2 PIC 9(4) VALUE 0.
01 WS-TABLE.
   05 WS-ROW PIC 9(4) OCCURS 5 TIMES.
01 WS-MAP MAP-OF BYTESTRING TO INTEGER.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
   15 INPUT-N PIC 9(4).
   15 INPUT-M PIC 9(4).
      88 FLAG-ON VALUE 1.
   15 INPUT-S PIC X(10).
   15 INPUT-I PIC 9(4).
   15 INPUT-T PIC 9(4).
   15 INPUT-P PIC 9(4).
   15 INPUT-K PIC X(28).
   15 INPUT-V PIC 9(4).
   15 INPUT-A PIC 9(4) OCCURS 5 TIMES.
10 INPUT-GROUP.
   15 G-F1 PIC 9(4).
   15 G-F2 PIC 9(4).
10 INPUT-GROUP-SRC.
   15 G-F1 PIC 9(4).
   15 G-F2 PIC 9(4).
10 INPUT-ORIG-DATA.
   15 INPUT-ORIG PIC 9(4).
   15 INPUT-ALIAS REDEFINES INPUT-ORIG PIC 9(4).
|}

let program_of_stmts stmts =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. LINKAGE-RO.\nSCRIPT-PURPOSE. \
   SPENDING.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n       \
   COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ data_division
  ^ "PROCEDURE DIVISION.\nMAIN.\n" ^ stmts
  ^ "END CONTRACT LINKAGE-RO.\n"

(* 1-based line, 0-based column of [needle] at/after [start] — the
   lexer reports a token where it starts. *)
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

(* Lower [source] through the real pipeline and return the first
   CBL-57 refusal: the transform raises [LinkageWrite] at the first
   write that resolves to LINKAGE storage. Validation must be clean
   first (the refusal lives in the transform now, and validation runs
   first in every subcommand). *)
let lower_refusal ~needle source =
  let program =
    match Cabol_parser.Parse.parse_string ~filename:"linkage_ro.cabol" source with
    | Error err ->
        assert_failure
          (Printf.sprintf "%s: test program must parse: %s" needle
             (Cabol_parser.Parse.format_error err))
    | Ok program -> program
  in
  (match Cabol_validation.Validator.validate_program program with
   | Cabol_validation.Validator.Valid -> ()
   | Cabol_validation.Validator.Invalid errors ->
       assert_failure
         (Printf.sprintf "%s: expected clean validation before lowering, got: %s"
            needle
            (String.concat "; "
               (List.map Cabol_validation.Validator.format_validation_error
                  errors))));
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error
            (Cabol_cps.Transform_error.LinkageWrite (loc, message)) ->
       Some (loc, message)
          | Cabol_cps.Transform_error.Error err ->
            assert_failure
              (Printf.sprintf "%s: expected CBL-57 refusal, got: %s" needle
                 (Cabol_cps.Transform_error.to_string err)))
  with
  | None ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-57 refusal, the program lowered" needle)
  | Some refusal -> refusal

(* The program must be refused with the CBL-57 error naming [name] at
   its written operand (the [name] occurrence at/after the [needle]
   statement start). The transform raises the first refusal, so for
   multi-write programs this pins the first error. Anything else — no
   refusal, another name or location — fails. *)
let assert_refused ~needle ~name ?message source =
  let stmt_idx = index_after source 0 needle in
  let expected_line, expected_col =
    line_col_of source (index_after source stmt_idx name)
  in
  let expected_message =
    match message with None -> refusal_msg name | Some m -> m
  in
  let (loc, actual_message) = lower_refusal ~needle source in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start
    ~msg:(Printf.sprintf "%s: error line" needle);
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start
    ~msg:(Printf.sprintf "%s: error column" needle);
  assert_equal expected_message actual_message
    ~msg:(Printf.sprintf "%s: error message" needle)

(* The program must lower without any CBL-57 refusal (validate clean,
   transform succeeds): the round-3 binder rule — SEARCH indexes, MAP
   key/value accumulators and other flow-local bindings install
   transform-local bindings and are never refused. *)
let assert_compiles ~needle source =
  let program =
    match Cabol_parser.Parse.parse_string ~filename:"linkage_ro.cabol" source with
    | Error err ->
        assert_failure
          (Printf.sprintf "%s: test program must parse: %s" needle
             (Cabol_parser.Parse.format_error err))
    | Ok program -> program
  in
  (match Cabol_validation.Validator.validate_program program with
   | Cabol_validation.Validator.Valid -> ()
   | Cabol_validation.Validator.Invalid errors ->
       assert_failure
         (Printf.sprintf "%s: expected clean validation, got: %s" needle
            (String.concat "; "
               (List.map Cabol_validation.Validator.format_validation_error
                  errors))));
  (match
     (try
        let _ = Cabol_cps.Transform.transform_program program in
        None
      with Cabol_cps.Transform_error.Error err ->
        Some (Cabol_cps.Transform_error.to_string err))
   with
   | None -> ()
   | Some err ->
       assert_failure (Printf.sprintf "%s: expected no refusal, got: %s" needle err))

let t_move _ =
  assert_refused ~needle:"MOVE 7 TO INPUT-N" ~name:"INPUT-N"
    (program_of_stmts "    MOVE 7 TO INPUT-N.\n")

let t_compute _ =
  assert_refused ~needle:"COMPUTE INPUT-N" ~name:"INPUT-N"
    (program_of_stmts "    COMPUTE INPUT-N = 1 + 2.\n")

let t_compute_multi _ =
  assert_refused ~needle:"COMPUTE WS-A" ~name:"INPUT-N"
    (program_of_stmts "    COMPUTE WS-A INPUT-N = 1 + 2.\n")

let t_add _ =
  assert_refused ~needle:"ADD 1 TO INPUT-N" ~name:"INPUT-N"
    (program_of_stmts "    ADD 1 TO INPUT-N.\n")

let t_subtract _ =
  assert_refused ~needle:"SUBTRACT 1 FROM INPUT-N" ~name:"INPUT-N"
    (program_of_stmts "    SUBTRACT 1 FROM INPUT-N.\n")

let t_set_index _ =
  assert_refused ~needle:"SET INPUT-I" ~name:"INPUT-I"
    (program_of_stmts "    SET INPUT-I TO 3.\n")

let t_set_condition _ =
  assert_refused ~needle:"SET FLAG-ON" ~name:"FLAG-ON"
    ~message:(set_msg "FLAG-ON" "INPUT-M")
    (program_of_stmts "    SET FLAG-ON TO TRUE.\n")

let t_string_into _ =
  assert_refused ~needle:"STRING WS-S" ~name:"INPUT-S"
    (program_of_stmts
       "    STRING WS-S DELIMITED BY SIZE INTO INPUT-S END-STRING.\n")

let t_string_pointer _ =
  assert_refused ~needle:"STRING WS-S" ~name:"INPUT-P"
    (program_of_stmts
       "    STRING WS-S DELIMITED BY SIZE INTO WS-S WITH POINTER INPUT-P \
        END-STRING.\n")

let t_unstring_into _ =
  assert_refused ~needle:"UNSTRING WS-S" ~name:"INPUT-S"
    (program_of_stmts
       "    UNSTRING WS-S DELIMITED BY \" \" INTO INPUT-S END-UNSTRING.\n")

let t_unstring_pointer _ =
  assert_refused ~needle:"UNSTRING WS-S" ~name:"INPUT-P"
    (program_of_stmts
       "    UNSTRING WS-S DELIMITED BY \" \" INTO WS-B WITH POINTER INPUT-P \
        END-UNSTRING.\n")

let t_unstring_tallying _ =
  assert_refused ~needle:"UNSTRING WS-S" ~name:"INPUT-T"
    (program_of_stmts
       "    UNSTRING WS-S DELIMITED BY \" \" INTO WS-B TALLYING IN INPUT-T \
        END-UNSTRING.\n")

let t_inspect_replacing _ =
  assert_refused ~needle:"INSPECT INPUT-S" ~name:"INPUT-S"
    (program_of_stmts
       "    INSPECT INPUT-S REPLACING ALL \"A\" BY \"B\".\n")

let t_inspect_tallying _ =
  assert_refused ~needle:"INSPECT WS-S" ~name:"INPUT-T"
    (program_of_stmts "    INSPECT WS-S TALLYING INPUT-T FOR WS-S.\n")

let t_perform_varying _ =
  assert_refused ~needle:"PERFORM VARYING INPUT-I" ~name:"INPUT-I"
    (program_of_stmts
       "    PERFORM VARYING INPUT-I FROM 1 BY 1 UNTIL INPUT-I > 3\n        CONTINUE\n    END-PERFORM.\n")

(* Round 3: VARYING MAP key/value accumulators install flow-local
   bindings in the transform (transform_perform.ml) independently of
   WORKING-STORAGE, exactly like SEARCH indexes — the loop binds the
   names locally every iteration and nothing falls back to LINKAGE.
   The round-2 validator required a WS declaration for them; the
   transform decides they are local, so they compile (same class as
   the reviewer's map_local.cabol probe, which compiles at base). *)
let t_perform_varying_map _ =
  assert_compiles ~needle:"PERFORM VARYING INPUT-K"
    (program_of_stmts
       "    PERFORM VARYING INPUT-K, INPUT-V IN WS-MAP\n        DISPLAY INPUT-K\n    END-PERFORM.\n")

(* Round 3: the SEARCH index installs a flow-local binding in the
   transform (transform.ml) independently of WORKING-STORAGE — the
   search_local.cabol probe (VARYING N, no WS N) compiles and evaluates
   at base, and VARYING INPUT-I is the same shape.
   Lane 65 r3 (B5): the CBL-57 refusal fires only where the COBOL
   offset rule would otherwise read the VARYING item's entry value
   (INDEXED BY table, integer-reading name); this WS table declares
   no INDEXED BY, so the VARYING name still binds locally here. *)
let t_search_varying _ =
  assert_compiles ~needle:"SEARCH WS-TABLE"
    (program_of_stmts
       "    SEARCH WS-TABLE VARYING INPUT-I AT END CONTINUE WHEN WS-I = 1 \
        CONTINUE END-SEARCH.\n")

let t_call_returning _ =
  assert_refused ~needle:"CALL \"sha256\"" ~name:"INPUT-S"
    (program_of_stmts
       "    CALL \"sha256\" USING WS-S RETURNING INPUT-S.\n")

let t_move_corresponding _ =
  (* Round 3: the transform raises the first refusal — the destination
     record at the dest-record operand. (The validator used to also
     emit one hit per matching leaf; the transform fails fast.)
     Round 5 (CBL-61): the source is LINKAGE too — a WORKING-STORAGE
     source with matching leaf names would declare the same names in
     both sections, which is itself a CBL-61 error now. *)
  assert_refused ~needle:"TO INPUT-GROUP" ~name:"INPUT-GROUP"
    (program_of_stmts
       "    MOVE CORRESPONDING INPUT-GROUP-SRC TO INPUT-GROUP.\n")

(* Lane 39: G-F1 is declared twice in LINKAGE (INPUT-GROUP and
   INPUT-GROUP-SRC), so the write is CBL-77 (decision A4) before any
   CBL-57 linkage-write check. The CBL-57 subordinate coverage lives
   on in the sibling cells with singly-declared names. *)
let t_subordinate _ =
  let needle = "MOVE 7 TO G-F1" in
  let source = program_of_stmts "    MOVE 7 TO G-F1.\n" in
  let program =
    match Cabol_parser.Parse.parse_string ~filename:"linkage_ro.cabol" source with
    | Error err ->
        assert_failure
          (Printf.sprintf "%s: test program must parse: %s" needle
             (Cabol_parser.Parse.format_error err))
    | Ok program -> program
  in
  (match Cabol_validation.Validator.validate_program program with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s: expected clean validation before lowering, got: %s"
           needle
           (String.concat "; "
              (List.map Cabol_validation.Validator.format_validation_error
                 errors))));
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error
            (Cabol_cps.Transform_error.AmbiguousName (loc, message)) ->
       Some (loc, message)
        | Cabol_cps.Transform_error.Error err ->
          assert_failure
            (Printf.sprintf "%s: expected CBL-77 refusal, got: %s" needle
               (Cabol_cps.Transform_error.to_string err)))
  with
  | None ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-77 refusal, the program lowered" needle)
  | Some (loc, actual_message) ->
      let stmt_idx = index_after source 0 needle in
      let expected_line, expected_col =
        line_col_of source (index_after source stmt_idx "G-F1")
      in
      assert_equal ~printer:string_of_int expected_line
        loc.Cabol_common.Ast.line_start
        ~msg:(Printf.sprintf "%s: error line" needle);
      assert_equal ~printer:string_of_int expected_col
        loc.Cabol_common.Ast.col_start
        ~msg:(Printf.sprintf "%s: error column" needle);
      assert_equal
        "G-F1 is ambiguous (G-F1 OF INPUT-GROUP, G-F1 OF \
         INPUT-GROUP-SRC); qualify it"
        actual_message
        ~msg:(Printf.sprintf "%s: error message" needle)

(* Lane 39 round 3 (C4 twin): the qualified destination names the
   INPUT-GROUP item uniquely (C1 rule), so no CBL-77 fires and the
   write reaches the CBL-57 linkage-write check — MOVE, ADD and
   SUBTRACT alike (the transform refuses a qualified destination
   resolving to LINKAGE storage before its own
   unimplemented-qualified-write Unsupported). *)
let t_subordinate_qualified _ =
  assert_refused ~needle:"MOVE 7 TO G-F1 OF INPUT-GROUP"
    ~name:"G-F1 OF INPUT-GROUP"
    (program_of_stmts "    MOVE 7 TO G-F1 OF INPUT-GROUP.\n");
  assert_refused ~needle:"ADD 1 TO G-F1 OF INPUT-GROUP"
    ~name:"G-F1 OF INPUT-GROUP"
    (program_of_stmts "    ADD 1 TO G-F1 OF INPUT-GROUP.\n");
  assert_refused ~needle:"SUBTRACT 1 FROM G-F1 OF INPUT-GROUP"
    ~name:"G-F1 OF INPUT-GROUP"
    (program_of_stmts "    SUBTRACT 1 FROM G-F1 OF INPUT-GROUP.\n")

let t_group_whole _ =
  assert_refused ~needle:"MOVE WS-A TO INPUT-DATA" ~name:"INPUT-DATA"
    (program_of_stmts "    MOVE WS-A TO INPUT-DATA.\n")

let t_redefines_alias _ =
  (* INPUT-ALIAS is itself declared in LINKAGE: the transform resolves
     it by direct hierarchical search (its redefines entry is dropped
     from the shared map, base not in-section), so the refusal names
     it directly. True aliases (PART, A, B, DEEP) are covered in
     reg_CBL57_r2_probes. *)
  assert_refused ~needle:"MOVE 7 TO INPUT-ALIAS" ~name:"INPUT-ALIAS"
    (program_of_stmts "    MOVE 7 TO INPUT-ALIAS.\n")

let t_array_element _ =
  assert_refused ~needle:"MOVE 7 TO INPUT-A" ~name:"INPUT-A"
    (program_of_stmts "    MOVE 7 TO INPUT-A(1).\n")

let t_performed_paragraph _ =
  (* The write sits in a PERFORMed paragraph: refused at its own line. *)
  let source =
    "IDENTIFICATION DIVISION.\nCONTRACT-ID. LINKAGE-RO.\nSCRIPT-PURPOSE. \
     SPENDING.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n       \
     COMPILER-TARGET. CARDANO-UPLC-V3.\n"
    ^ data_division
    ^ "PROCEDURE DIVISION.\nMAIN.\n    PERFORM CHANGE.\n    ACCEPT.\nCHANGE.\n    \
       MOVE 7 TO INPUT-N.\nEND CONTRACT LINKAGE-RO.\n"
  in
  assert_refused ~needle:"MOVE 7 TO INPUT-N" ~name:"INPUT-N" source

let copybook_program =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. LINKAGE-RO-COPY.\nSCRIPT-PURPOSE. \
   SPENDING.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n       \
   COMPILER-TARGET. CARDANO-UPLC-V3.\nDATA DIVISION.\nWORKING-STORAGE \
   SECTION.\n01 WS-A PIC 9(4) VALUE 0.\nLINKAGE SECTION.\n01 SCRIPT-CONTEXT.\n05 \
   FILLER PIC X(1).\n05 FILLER PIC X(1).\n05 SCRIPT-INFO.\n    COPY \
   linkage_ro_copy.\nPROCEDURE DIVISION.\nMAIN.\n    MOVE 7 TO COPY-N.\nEND \
   CONTRACT LINKAGE-RO-COPY.\n"

(* A repo-relative fixture directory resolves from a workspace-root cwd
   (direct exe runs) and from the dune test sandbox (deps are mirrored
   under their stanza-relative path). The first candidate holding the
   wanted file wins; none is a loud failure, never a skip. *)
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
       ^ String.concat ", "
           (List.map (fun dir -> Filename.concat dir filename) candidates))

let t_copybook _ =
  (* COPY-N is declared in linkage_ro_copy.cpy, expanded into LINKAGE.
     COPY needs a real file, so the program goes through parse_file
     (dune declares the .cpy as a test dep). *)
  let copy_dir =
    resolve_fixture_dir "linkage_ro_copy.cpy" [ "test/fixtures"; "fixtures" ]
  in
  let path = Filename.temp_file "reg_cbl57_copy" ".cabol" in
  let oc = open_out path in
  output_string oc copybook_program;
  close_out oc;
  let program =
    match Cabol_parser.Parse.parse_file ~copy_dirs:[ copy_dir ] path with
    | Error err ->
        assert_failure
          (Printf.sprintf "copybook program must parse: %s"
             (Cabol_parser.Parse.format_error err))
    | Ok program -> program
  in
  (match Cabol_validation.Validator.validate_program program with
   | Cabol_validation.Validator.Valid -> ()
   | Cabol_validation.Validator.Invalid errors ->
       assert_failure
         (Printf.sprintf "COPY-book program: expected clean validation, got: %s"
            (String.concat "; "
               (List.map Cabol_validation.Validator.format_validation_error
                  errors))));
  (* Round 3: the transform raises the first (here only) refusal. *)
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error
            (Cabol_cps.Transform_error.LinkageWrite (_, message)) ->
       Some message
        | Cabol_cps.Transform_error.Error err ->
          assert_failure
            (Printf.sprintf "COPY-book linkage write: unexpected error: %s"
               (Cabol_cps.Transform_error.to_string err)))
  with
  | None ->
      assert_failure "COPY-book linkage write: expected refusal, lowered"
  | Some message ->
      assert_equal (refusal_msg "COPY-N") message
        ~msg:"COPY-book linkage write message"

(* Controller note 2026-10-24 (A): CBL-57 applies on the Cardano
   target only. Under MIDNIGHT-ZKIR-V1 LINKAGE holds ENTRY-POINT USING
   arguments and GOBACK RETURNING outputs, and writing them is
   legitimate (Midnight-team surface, e.g. the ledger_group_leaf_read
   fixture below). Never edit a Midnight fixture: read it by path
   (dune declares it as a test dep). *)
let is_midnight_target program =
  program.Cabol_common.Ast.environment.node.compiler_target
  = Cabol_common.Ast.MidnightZkirV1

let parse_only_file path =
  match Cabol_parser.Parse.parse_file ~copy_dirs:[] path with
  | Error err ->
      assert_failure
        (Printf.sprintf "fixture %s must parse: %s" path
           (Cabol_parser.Parse.format_error err))
  | Ok program -> program

(* The CBL-57 survey is gone from the validator (round 3: the
   refusal lives in the transform), so "the write is really there" is
   pinned textually — the fixture is owned by the Midnight team and
   must not be edited, but reading its text keeps this test honest
   against a vacuous pass. *)
let read_file_text path =
  let ic = open_in path in
  let n = in_channel_length ic in
  let s = Bytes.create n in
  really_input ic s 0 n;
  close_in ic;
  Bytes.to_string s

let assert_contains ~msg haystack needle =
  try ignore (Str.search_forward (Str.regexp_string needle) haystack 0)
  with Not_found ->
    assert_failure (Printf.sprintf "%s: expected to find %S" msg needle)

let t_midnight_ledger_group_leaf_read_valid _ =
  (* The Midnight-owned fixture writes its LINKAGE output
     (MOVE ACCOUNT-BALANCE TO OUTPUT-BALANCE, later GOBACK RETURNING
     OUTPUT-BALANCE). It must validate exactly as before CBL-57:
     Valid. The static write is really there (pinned textually), and
     the Cardano-only transform gate leaves Midnight alone. *)
  let dir =
    resolve_fixture_dir "ledger_group_leaf_read.cabol"
      [ "test/golden/midnight/ledger_group_leaf_read";
        "golden/midnight/ledger_group_leaf_read" ]
  in
  let path = Filename.concat dir "ledger_group_leaf_read.cabol" in
  let program = parse_only_file path in
  assert_bool "fixture must be a Midnight-target program"
    (is_midnight_target program);
  assert_contains ~msg:"the LINKAGE write must still be statically present"
    (read_file_text path) "MOVE ACCOUNT-BALANCE TO OUTPUT-BALANCE";
  (match Cabol_validation.Validator.validate_program program with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      assert_failure
        ("Midnight fixture must stay Valid, got: "
        ^ String.concat "; "
            (List.map Cabol_validation.Validator.format_validation_error
               errors)))

(* A Midnight program with LINKAGE writes outside any bounded dynamic
   loop (a COMPUTE and a MOVE, straight-line like the ledger fixture):
   Valid, with both writes statically present. Inside a bounded dynamic
   loop the Midnight team's own MIDNIGHT-PERFORM-004 refuses LINKAGE
   updates — that rule is theirs and is untouched. *)
let midnight_compute_write_source =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. MIDNIGHT-LINKAGE-WRITE.\n\
   ENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n       \
   COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\n\
   DATA DIVISION.\nWORKING-STORAGE SECTION.\n01 IDX PIC 9 VALUE 0.\n\
   LINKAGE SECTION.\n01 RUN-INPUTS.\n   05 START-VALUE PIC 9.\n   \
   05 STEP-VALUE PIC 9.\n   05 LIMIT-VALUE PIC 9.\n   05 OUTPUT-TOTAL PIC 9.\n\
   PROCEDURE DIVISION.\nENTRY-POINT RUN USING START-VALUE STEP-VALUE \
   LIMIT-VALUE.\n    COMPUTE OUTPUT-TOTAL = START-VALUE + STEP-VALUE.\n    \
   MOVE LIMIT-VALUE TO OUTPUT-TOTAL.\n    GOBACK RETURNING OUTPUT-TOTAL.\n\
   END CONTRACT MIDNIGHT-LINKAGE-WRITE.\n"

let parse_only_file_source ~filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Error err ->
      assert_failure
        (Printf.sprintf "program must parse: %s"
           (Cabol_parser.Parse.format_error err))
  | Ok program -> program

let cardano_paragraph_write_source =
  (* Same writes and the same Midnight data shape, Cardano target, in a
     lowered MAIN paragraph: the refusal must fire at the first write.
     (ENTRY-POINT sentences are Midnight surface the Cardano transform
     never visits — with no paragraphs it lowers VUnit — and the real
     pipeline rejects ENTRY-POINT under Cardano with TARGET003 before
     lowering, so the refusal mechanism is pinned where the transform
     actually lowers.) *)
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. MIDNIGHT-LINKAGE-WRITE.\nSCRIPT-PURPOSE. \
   SPENDING.\n\
   ENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n       \
   COMPILER-TARGET. CARDANO-UPLC-V3.\n\
   DATA DIVISION.\nWORKING-STORAGE SECTION.\n01 IDX PIC 9 VALUE 0.\n\
   LINKAGE SECTION.\n01 RUN-INPUTS.\n   05 START-VALUE PIC 9.\n   \
   05 STEP-VALUE PIC 9.\n   05 LIMIT-VALUE PIC 9.\n   05 OUTPUT-TOTAL PIC 9.\n\
   PROCEDURE DIVISION.\nMAIN.\n    COMPUTE OUTPUT-TOTAL = START-VALUE + \
   STEP-VALUE.\n    MOVE LIMIT-VALUE TO OUTPUT-TOTAL.\n    GOBACK RETURNING \
   OUTPUT-TOTAL.\n   END CONTRACT MIDNIGHT-LINKAGE-WRITE.\n"

let t_midnight_compute_write_valid _ =
  (* A Midnight program writing LINKAGE (COMPUTE and MOVE): Valid,
     with both writes statically present (pinned textually) but
     unscolded. *)
  let program =
    parse_only_file_source ~filename:"midnight_ro.cabol"
      midnight_compute_write_source
  in
  assert_bool "program must be a Midnight-target program"
    (is_midnight_target program);
  assert_contains ~msg:"the COMPUTE write must still be statically present"
    midnight_compute_write_source "COMPUTE OUTPUT-TOTAL = START-VALUE";
  assert_contains ~msg:"the MOVE write must still be statically present"
    midnight_compute_write_source "MOVE LIMIT-VALUE TO OUTPUT-TOTAL";
  (match Cabol_validation.Validator.validate_program program with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      assert_failure
        ("Midnight COMPUTE write must stay Valid, got: "
        ^ String.concat "; "
            (List.map Cabol_validation.Validator.format_validation_error
               errors)))

let t_same_write_cardano_refused _ =
  (* The same LINKAGE writes under the Cardano target are refused
     with CBL-57 (first error: the COMPUTE destination, at its written
     operand). Validation is clean on the paragraph form, so the real
     pipeline (validate then lower) drives the refusal. *)
  let source = cardano_paragraph_write_source in
  assert_bool "program must be a Cardano-target program"
    (not
       (is_midnight_target
          (parse_only_file_source ~filename:"cardano_ro.cabol" source)));
  assert_refused ~needle:"COMPUTE OUTPUT-TOTAL" ~name:"OUTPUT-TOTAL" source

(* Controller note 2026-10-24 (B): the incidental test/contracts
   fixtures were rewritten to the WORKING-STORAGE copy pattern, but the
   OLD program text stays pinned as refused. Below is loop_test.cabol
   verbatim as it was (both ADD TOTAL writes, TOTAL never read: the old
   tree always ACCEPTed, the loop counting nothing). *)
let loop_test_original =
  "       IDENTIFICATION DIVISION.\n" ^ "       CONTRACT-ID. LOOP-TEST.\n"
  ^ "       AUTHOR. \"CABOL-TEST-SUITE\".\n"
  ^ "       DATE-WRITTEN. \"2025-11-10\".\n" ^ "      *\n"
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n" ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n" ^ "      *\n"
  ^ "       DATA DIVISION.\n" ^ "       LINKAGE SECTION.\n"
  ^ "       01 SCRIPT-CONTEXT.\n" ^ "       05 FILLER PIC X(1).\n"
  ^ "       05 FILLER PIC X(1).\n" ^ "       05 SCRIPT-INFO.\n" ^ "\n"
  ^ "       10 LOOP-DATUM.\n" ^ "          15 MAX-COUNT PIC 9(10).\n"
  ^ "          15 TOTAL PIC 9(10).\n" ^ "      *\n"
  ^ "       PROCEDURE DIVISION.\n" ^ "       MAIN-LOGIC.\n"
  ^ "      *    SIMPLE LOOP TO TEST VARIABLE NAMING.\n"
  ^ "           PERFORM VARYING I FROM 1 BY 1 UNTIL I > MAX-COUNT\n"
  ^ "               ADD I TO TOTAL\n" ^ "           END-PERFORM.\n" ^ "      *\n"
  ^ "      *    NESTED LOOPS.\n"
  ^ "           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3\n"
  ^ "               PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3\n"
  ^ "                   ADD J TO TOTAL\n" ^ "               END-PERFORM\n"
  ^ "           END-PERFORM.\n" ^ "      *\n" ^ "           ACCEPT.\n" ^ "\n"
  ^ "       END CONTRACT LOOP-TEST.\n"

let t_loop_test_original_refused _ =
  (* The pre-rewrite fixture text: the ADD TOTAL writes are refused
     (the old tree validated it: a golden UPLC exists). Round 3: the
     transform fails fast with the first refusal it RAISES — for a
     PERFORM the rest of the statement list lowers first (it becomes
     the loop-exit continuation), so the nested loop's ADD J TO TOTAL
     raises before the outer ADD I TO TOTAL. The pin is the written
     operand of that deterministic first refusal; validation is
     otherwise clean, so no other error accompanies it. *)
  let program =
    parse_only_file_source ~filename:"loop_test_orig.cabol" loop_test_original
  in
  assert_bool "original fixture is a Cardano-target program"
    (not (is_midnight_target program));
  assert_refused ~needle:"ADD J TO TOTAL" ~name:"TOTAL" loop_test_original

let read_only_source =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. LINKAGE-RO-READ.\nSCRIPT-PURPOSE. \
   SPENDING.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n       \
   COMPILER-TARGET. CARDANO-UPLC-V3.\nDATA DIVISION.\nWORKING-STORAGE \
   SECTION.\n01 WS-A PIC 9(4) VALUE 0.\n01 WS-B PIC 9(4) VALUE 0.\n01 WS-S PIC \
   X(10) VALUE SPACES.\nLINKAGE SECTION.\n01 SCRIPT-CONTEXT.\n05 FILLER PIC \
   X(1).\n05 FILLER PIC X(1).\n05 SCRIPT-INFO.\n10 INPUT-DATA.\n   15 INPUT-N \
   PIC 9(4).\n   15 INPUT-M PIC 9(4).\n      88 FLAG-ON VALUE 1.\n   15 INPUT-S \
   PIC X(10).\nPROCEDURE DIVISION.\nMAIN.\n    MOVE INPUT-N TO WS-A.\n    ADD \
   INPUT-N TO WS-A.\n    IF INPUT-N = 7 MOVE 1 TO WS-B ELSE MOVE 2 TO WS-B \
   END-IF.\n    COMPUTE WS-B = INPUT-N + INPUT-M.\n    IF FLAG-ON MOVE INPUT-S \
   TO WS-S ELSE CONTINUE END-IF.\n    GOBACK RETURNING WS-A.\nEND CONTRACT \
   LINKAGE-RO-READ.\n"

(* Pre-change compiler output of the read-only program at -O1 (md5 of
   the emitted UPLC, recorded 2026-10-24): the refusal must not move
   a single byte of it.
   Lane 48 (purpose-shape parity) re-pin: the Spending preamble's
   TxOutRef payload check adds gate terms around the unchanged
   read-only body. The refusal itself is pinned by the suite's thirty
   refusal cells, all still green; this digest keeps pinning the exact
   bytes.
   Lane 57 (gate-cost optimisation) re-pin: P4 FIX1 drops two kind
   probes dominated by an outer require_ledger_kind (same Data_constr
   var, same reject) in the Spending preamble arms this program walks
   (CPS dump vs main differs only by the two dead probe/error arms,
   43 tokens removed, 0 added; the wider O1 UPLC divergence is
   optimizer knock-on, H3). The refusal cells stay green; the body is
   untouched. New -O1 md5 4235e12704a864964a8ee15deca0276f, verified
   by compiling the suite's read-only source with the main-77f5ec2b5
   compiler (reproduces the old digest) and the lane compiler. *)
let read_only_uplc_md5 = "4235e12704a864964a8ee15deca0276f"

module Backend = Cabol_backend

let compile_uplc source =
  match Cabol_parser.Parse.parse_string ~filename:"linkage_ro_read.cabol" source
  with
  | Error err ->
      assert_failure
        (Printf.sprintf "read-only program must parse: %s"
           (Cabol_parser.Parse.format_error err))
  | Ok program -> (
      match Cabol_validation.Validator.validate_program program with
      | Cabol_validation.Validator.Invalid errors ->
          assert_failure
            (Printf.sprintf "read-only program must validate: %s"
               (String.concat "; "
                  (List.map Cabol_validation.Validator.format_validation_error
                     errors)))
      | Cabol_validation.Validator.Valid ->
          let cps, _ =
            Cabol_cps.Transform.transform_program_with_locations program
          in
          let field_info =
            Cabol_cps.Field_analysis.analyze_program program cps
          in
          let input : Backend.Backend_input.t =
            {
              program = cps;
              source_files = [ { path = "linkage_ro_read.cabol"; content = None } ];
              field_strategy = Backend.Backend_input.Cabol_fields field_info;
              language_id = "cabol";
              language_version = "0.0.0";
              purpose = None;
              source_map_locs = None;
            }
          in
          let config = { (Backend.Backend_config.default ()) with optimization = Cabol_common.Optimization_level.O1 } in
          let outcome = Backend.Compile.compile_from_cps config input in
          (match outcome.artifacts with
          | Some arts -> arts.Backend.Backend_artifacts.uplc_text
          | None ->
              assert_failure
                (Printf.sprintf "read-only program must compile: %s"
                   (String.concat "; "
                      (List.map Backend.Diagnostic.to_string
                         outcome.diagnostics)))))

let t_read_only_byte_identical _ =
  let compile () = compile_uplc read_only_source in
  let normal = compile () in
  let uplc = Ref_exe.replay_continuation_names compile in
  Ref_exe.check_replay_flat normal uplc;
  assert_equal read_only_uplc_md5 (Digest.to_hex (Digest.string uplc))
    ~msg:"read-only UPLC must be byte-identical across the refusal change"

let t_lsp_range _ =
  (* The LSP path (parse, validate, CPS transform) shows the CBL-57
     refusal with the written operand's range: the same location the
     CLI prints, 0-based for the protocol. The transform carries the
     operand location in the error; diagnostics maps it to a ranged
     CBL-57 diagnostic. *)
  let source = program_of_stmts "    MOVE 7 TO INPUT-N.\n" in
  let filename = "lsp_linkage_ro.cabol" in
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename source
  in
  let cbl57 =
    List.filter
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        diagnostic.code = Some (`String "CBL-57"))
      diagnostics
  in
  (match cbl57 with
  | [ diagnostic ] ->
      let stmt_idx = index_after source 0 "MOVE 7 TO INPUT-N" in
      let expected_line, expected_col =
        line_col_of source (index_after source stmt_idx "INPUT-N")
      in
      assert_equal (refusal_msg "INPUT-N") diagnostic.message
        ~msg:"LSP CBL-57 message";
      assert_equal
        (Some Lsp.Types.DiagnosticSeverity.Error)
        diagnostic.severity ~msg:"LSP CBL-57 severity";
      assert_equal ~printer:string_of_int (expected_line - 1)
        diagnostic.range.start.line
        ~msg:"LSP CBL-57 range start line";
      assert_equal ~printer:string_of_int expected_col
        diagnostic.range.start.character
        ~msg:"LSP CBL-57 range start character"
  | _ ->
      assert_failure
        (Printf.sprintf "expected exactly one LSP CBL-57 diagnostic, got %d"
           (List.length cbl57)))

(* Exact CLI surface: file:line:col: error: [CBL-57] message, non-zero
   exit. Drives the real executable like reg_M6_L3_cli_edges. *)
let cabol_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some path -> path
  | None -> failwith "CABOL_REVIEW_CLI is not set"

let t_cli_exact _ =
  let path = Filename.temp_file "reg_cbl57_cli" ".cabol" in
  let oc = open_out path in
  output_string oc (program_of_stmts "    MOVE 7 TO INPUT-N.\n");
  close_out oc;
  let err_path = Filename.temp_file "reg_cbl57_cli" ".err" in
  let pid =
    Unix.create_process cabol_exe
      [| cabol_exe; "compile"; path; "-o"; path ^ ".uplc"; "-O"; "1" |]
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
  assert_bool "CLI must exit non-zero on a LINKAGE write" (status <> 0);
  let cli_source = program_of_stmts "    MOVE 7 TO INPUT-N.\n" in
  let stmt_idx = index_after cli_source 0 "MOVE 7 TO INPUT-N" in
  let expected_line, expected_col =
    line_col_of cli_source (index_after cli_source stmt_idx "INPUT-N")
  in
  (* D4 (user decision 2026-10-27): the CLI prints 1-based columns. *)
  let expected =
    Printf.sprintf "%s:%d:%d: error: [CBL-57] %s" path expected_line
      (expected_col + 1)
      (refusal_msg "INPUT-N")
  in
  let found =
    try
      ignore (Str.search_forward (Str.regexp_string expected) err 0);
      true
    with Not_found -> false
  in
  assert_bool
    (Printf.sprintf "expected exact CLI line %S in stderr:\n%s" expected err)
    found

let suite =
  "cbl57_linkage_readonly" >::: [
    "MOVE TO linkage refuses" >:: t_move;
    "COMPUTE linkage refuses" >:: t_compute;
    "COMPUTE multi-target linkage refuses" >:: t_compute_multi;
    "ADD TO linkage refuses" >:: t_add;
    "SUBTRACT FROM linkage refuses" >:: t_subtract;
    "SET index linkage refuses" >:: t_set_index;
    "SET condition linkage refuses" >:: t_set_condition;
    "STRING INTO linkage refuses" >:: t_string_into;
    "STRING POINTER linkage refuses" >:: t_string_pointer;
    "UNSTRING INTO linkage refuses" >:: t_unstring_into;
    "UNSTRING POINTER linkage refuses" >:: t_unstring_pointer;
    "UNSTRING TALLYING linkage refuses" >:: t_unstring_tallying;
    "INSPECT REPLACING linkage refuses" >:: t_inspect_replacing;
    "INSPECT TALLYING linkage refuses" >:: t_inspect_tallying;
    "PERFORM VARYING linkage control refuses" >:: t_perform_varying;
    "PERFORM VARYING MAP linkage accumulators allowed"
    >:: t_perform_varying_map;
    "SEARCH VARYING linkage allowed" >:: t_search_varying;
    "CALL RETURNING linkage refuses" >:: t_call_returning;
    "MOVE CORRESPONDING TO linkage refuses" >:: t_move_corresponding;
    "subordinate linkage item refuses" >:: t_subordinate;
    "qualified subordinate linkage write refuses" >:: t_subordinate_qualified;
    "linkage group as a whole refuses" >:: t_group_whole;
    "REDEFINES alias of linkage refuses" >:: t_redefines_alias;
    "OCCURS element of linkage refuses" >:: t_array_element;
    "write inside PERFORMed paragraph refuses" >:: t_performed_paragraph;
    "COPY-book linkage item refuses" >:: t_copybook;
    "Midnight ledger_group_leaf_read stays Valid" >:: t_midnight_ledger_group_leaf_read_valid;
    "Midnight COMPUTE write stays Valid" >:: t_midnight_compute_write_valid;
    "same write refused under Cardano" >:: t_same_write_cardano_refused;
    "original loop_test text refused" >:: t_loop_test_original_refused;
    "LSP shows the refusal with the right range" >:: t_lsp_range;
    "read-only use compiles byte-identically" >:: t_read_only_byte_identical;
    "CLI reports the exact diagnostic and fails" >:: t_cli_exact;
  ]

let () = run_test_tt_main suite
