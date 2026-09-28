(** reg_C06 — packet DEF-C-06/C-08/C-09: COPY failures escaped every
    handler, and dotted copybook names were unrepresentable.

    Original repro: [Preprocessor.InvalidReplacingClause] (raised for a
    REPLACING/SUPPRESSING clause that parses to zero pairs) propagated
    through [Parse.parse_file] — which converted only
    [CopyFileNotFound]/[CircularCopy] into [Failure] raises — past
    [main]'s [Failure]-only handler and past the LSP indexer's
    [Failure]-only catch: a raw uncaught-exception crash, and a violation
    of parse_file's documented contract (parse.mli: [Error] return, never
    a raise). Separately, [copy_stmt_re]'s name group excluded dots, so
    "COPY pay.roll." matched as "COPY pay." and left a stray "roll." in
    the preprocessed text.

    + a missing copybook parses to [Error] with code CABOL-COPY-NOT-FOUND;
    + a malformed REPLACING clause parses to [Error] with code
      CABOL-COPY-REPLACING, located at the COPY statement;
    + a circular COPY chain parses to [Error] with code
      CABOL-COPY-CIRCULAR;
    + COPY pay.roll. expands the dotted copybook and leaves no stray
      "roll." text. *)

open OUnit2

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let tmp_dir = Filename.get_temp_dir_name ()

let write_file name content =
  let path = Filename.concat tmp_dir name in
  let oc = open_out path in
  output_string oc content;
  close_out oc;
  path

let parse_file ?copy_dirs path =
  match Cabol_parser.Parse.parse_file ?copy_dirs path with
  | Error e -> e
  | Ok _ -> assert_failure "expected a parse Error"
  | exception e ->
      assert_failure
        ("DEF-C-06: parse_file raised instead of returning Error: "
       ^ Printexc.to_string e)

let code_of err = match err.Cabol_parser.Parse.diagnostic_code with
  | Some c -> c
  | None -> "<no code>"

let test_missing_copybook_is_located_error _ =
  let path =
    write_file "reg-c06-missing.cabol"
      "IDENTIFICATION DIVISION.\nCONTRACT-ID. X.\n    COPY MISSING-BOOK.\n"
  in
  let err = parse_file ~copy_dirs:[] path in
  assert_equal ~printer:(fun s -> s) "CABOL-COPY-NOT-FOUND" (code_of err);
  (* Located: points at the COPY statement (line 3 of the source). *)
  assert_equal ~printer:string_of_int 3 err.Cabol_parser.Parse.line;
  assert_bool "message must name the copybook"
    (contains err.Cabol_parser.Parse.message "MISSING-BOOK")

let test_invalid_replacing_is_located_error _ =
  let path =
    write_file "reg-c06-replacing.cabol"
      ("IDENTIFICATION DIVISION.\nCONTRACT-ID. X.\n\n"
     ^ "    COPY PAY-BOOK REPLACING NOTHING-HERE.\n")
  in
  let err = parse_file ~copy_dirs:[] path in
  assert_equal ~printer:(fun s -> s) "CABOL-COPY-REPLACING" (code_of err);
  assert_equal ~printer:string_of_int 4 err.Cabol_parser.Parse.line;
  assert_bool "message must name the copybook"
    (contains err.Cabol_parser.Parse.message "PAY-BOOK");
  (* The rendered diagnostic must not crash either (see reg_C01). *)
  ignore (Cabol_parser.Parse.format_error err)

let test_circular_copy_is_located_error _ =
  let a = write_file "reg-c06-a.cpy" "    COPY reg-c06-b.\n" in
  let _b = write_file "reg-c06-b.cpy" "    COPY reg-c06-a.\n" in
  let main =
    write_file "reg-c06-circular.cabol"
      "IDENTIFICATION DIVISION.\nCONTRACT-ID. X.\n    COPY reg-c06-a.\n"
  in
  let dir = Filename.dirname a in
  let err = parse_file ~copy_dirs:[ dir ] main in
  assert_equal ~printer:(fun s -> s) "CABOL-COPY-CIRCULAR" (code_of err);
  assert_bool "message must mention the circular dependency"
    (contains err.Cabol_parser.Parse.message "Circular COPY")

let test_dotted_copybook_name_expands _ =
  let _book =
    write_file "reg-c06-pay.roll.cpy" "01 PAY-ROLL-FIELD PIC 99.\n"
  in
  let main =
    write_file "reg-c06-dotted.cabol" "    COPY reg-c06-pay.roll.\n"
  in
  let dir = Filename.dirname main in
  let expanded =
    Cabol_preprocessor.Preprocessor.preprocess_file
      ~copy_dirs:[ dir ]
      ~filename:main
      ~content:"    COPY reg-c06-pay.roll.\n"
  in
  assert_bool
    (Printf.sprintf
       "dotted copybook must expand, got [%s]" expanded)
    (contains expanded "PAY-ROLL-FIELD");
  assert_bool
    (Printf.sprintf "no stray 'roll.' may remain, got [%s]" expanded)
    (not (contains expanded "roll."))

let () =
  run_test_tt_main
    ("reg-c06-copy-diagnostics"
    >::: [
           "missing copybook is a located CABOL-COPY-NOT-FOUND Error"
           >:: test_missing_copybook_is_located_error;
           "malformed REPLACING is a located CABOL-COPY-REPLACING Error"
           >:: test_invalid_replacing_is_located_error;
           "circular COPY is a located CABOL-COPY-CIRCULAR Error"
           >:: test_circular_copy_is_located_error;
           "dotted copybook name expands (DEF-C-09)"
           >:: test_dotted_copybook_name_expands;
         ])
