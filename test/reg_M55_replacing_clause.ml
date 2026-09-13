(** reg_M55 — 2026-09-12 review M55.

    Original repro: a COPY whose REPLACING/SUPPRESSING clause parsed to
    zero pairs degraded silently — [parse_replacing] returned [], the
    COPY expanded with NO replacement applied, and the compile proceeded
    as if the clause were absent. The preprocessor now raises the typed
    [InvalidReplacingClause] for a declared-but-unparseable clause.

    + a valid REPLACING clause still applies its pairs;
    − a malformed REPLACING clause refuses with [InvalidReplacingClause]
      instead of silently expanding without replacements;
    R the original repro shape (REPLACING with no parseable pairs). *)

open OUnit2

let preprocess ~filename content =
  Cabol_preprocessor.Preprocessor.preprocess_file ~copy_dirs:[]
    ~filename ~content

let source_with_clause clause =
  Printf.sprintf
    "IDENTIFICATION DIVISION.\nCONTRACT-ID. REGM55.\nDATA DIVISION.\nWORKING-STORAGE SECTION.\nCOPY regm55 %s\nPROCEDURE DIVISION.\n    MAIN.\n        ACCEPT.\n"
    clause

let valid_source = source_with_clause "REPLACING ==RS-NAME== BY ==RS-OK==."

let malformed_source = source_with_clause "REPLACING ==."

let copybook = "       01 RS-NAME PIC X(4).\n"

let write_copybook dir =
  let path = Filename.concat dir "regm55.cpy" in
  let oc = Out_channel.open_text path in
  output_string oc copybook;
  close_out oc;
  path

let test_valid_replacing_still_applies _ =
  let dir = Sys.getcwd () in
  let _cpy = write_copybook dir in
  Fun.protect
    ~finally:(fun () -> try Sys.remove (Filename.concat dir "regm55.cpy") with _ -> ())
    (fun () ->
      match preprocess ~filename:"regm55.cabol" valid_source with
      | exception exn ->
          assert_failure
            (Printf.sprintf "valid REPLACING must expand: %s"
               (Printexc.to_string exn))
      | text ->
          assert_bool
            (Printf.sprintf "REPLACING pairs must apply, got: %s" text)
            (try let _ = Str.search_forward (Str.regexp "RS-OK") text 0 in true
             with Not_found -> false))

let test_malformed_replacing_refused _ =
  match preprocess ~filename:"regm55.cabol" malformed_source with
  | exception Cabol_preprocessor.Preprocessor.InvalidReplacingClause _ -> ()
  | exception exn ->
      assert_failure
        (Printf.sprintf "expected InvalidReplacingClause, got %s"
           (Printexc.to_string exn))
  | text ->
      assert_failure
        (Printf.sprintf
           "M55: malformed REPLACING must not silently expand, got: %s" text)

let () =
  run_test_tt_main
    ("reg-m55-replacing-clause"
    >::: [
           "valid REPLACING still applies" >:: test_valid_replacing_still_applies;
           "malformed REPLACING refused" >:: test_malformed_replacing_refused;
         ])
