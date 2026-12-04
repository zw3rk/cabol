(* Compiles the OX-E10 install client against installed cabol.pascard only.
   Proves the public locked check/compile entries plus the smoke/cost
   substrate, current compiler internals stay private, and the retired
   host-IR units (Menhir chain, Ast/Lower, Script_record, Datum_bound) are
   absent from the full install tree (lane 88 r26). *)

open OUnit2

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let install_pascard_lib =
  Filename.concat project_root "_build/install/default/lib/cabol/pascard"

let install_root = Filename.concat project_root "_build/install/default/lib"

let client_source =
  Filename.concat project_root "examples/pascard/ox_e10_parse_api_client.ml"

let run_capture cmd =
  let stdout_path = Filename.temp_file "ox_e10_inst_out_" ".txt" in
  let stderr_path = Filename.temp_file "ox_e10_inst_err_" ".txt" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ stdout_path; stderr_path ])
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s >%s 2>%s" cmd (Filename.quote stdout_path)
             (Filename.quote stderr_path))
      in
      let read path =
        let ic = open_in_bin path in
        let data = really_input_string ic (in_channel_length ic) in
        close_in ic;
        data
      in
      (status, read stdout_path, read stderr_path))

let findlib_path () =
  let ic = Unix.open_process_in "ocamlfind printconf path" in
  let rec loop acc =
    match input_line ic with
    | line -> loop (line :: acc)
    | exception End_of_file -> List.rev acc
  in
  let lines = loop [] in
  ignore (Unix.close_process_in ic);
  String.concat ":" lines

let basename_ci path = String.lowercase_ascii (Filename.basename path)

let test_ox_e10_install_client _ =
  skip_if
    (not
       (Sys.file_exists
          (Filename.concat install_pascard_lib "cabol_pascard.cmi")))
    "dune build @install has not produced lib/cabol/pascard";
  assert_bool "client source present" (Sys.file_exists client_source);
  (* Lane 88 r26: the Menhir chain and the retired host-IR units left
     the installed library — none of their CMIs may ship, public or
     private. *)
  let retired_menhir_needles =
    [
      "cabol_pascard__parse_type_meta.cmi";
      "cabol_pascard__parse_checked.cmi";
      "cabol_pascard__subrange_typing.cmi";
      "cabol_pascard__parse_diag.cmi";
      "cabol_pascard__lexer.cmi";
      "cabol_pascard__parser.cmi";
      "cabol_pascard__nongoal.cmi";
      "cabol_pascard__ast.cmi";
      "cabol_pascard__lower.cmi";
      "cabol_pascard__pretty.cmi";
      "cabol_pascard__host_eval.cmi";
      "cabol_pascard__host_codec.cmi";
      "cabol_pascard__bound_coll.cmi";
      "cabol_pascard__assign.cmi";
      "cabol_pascard__script_record.cmi";
      "cabol_pascard__datum_bound.cmi";
    ]
  in
  let retired_needles =
    [
      "cabol_pascard__parse_rd_diag.cmi";
      "cabol_pascard__parse_rd_core.cmi";
      "cabol_pascard__parse_rd.cmi";
      "cabol_pascard__parse.cmi";
      "cabol_pascard__residual_sc_surface.cmi";
      "cabol_pascard__smoke.cmi";
    ]
  in
  let entries =
    try Array.to_list (Sys.readdir install_pascard_lib) with _ -> []
  in
  let private_entries =
    try
      Array.to_list (Sys.readdir (Filename.concat install_pascard_lib ".private"))
    with _ -> []
  in
  List.iter
    (fun needle ->
      let installed =
        List.exists (fun entry -> String.equal (basename_ci entry) needle) entries
        || List.exists
             (fun entry -> String.equal (basename_ci entry) needle)
             private_entries
      in
      assert_bool
        (Printf.sprintf "full install tree must not contain retired %s" needle)
        (not installed))
    retired_menhir_needles;
  List.iter
    (fun needle ->
      let installed =
        List.exists (fun entry -> String.equal (basename_ci entry) needle) entries
        || List.exists
             (fun entry -> String.equal (basename_ci entry) needle)
             private_entries
      in
      assert_bool
        (Printf.sprintf "full install tree must not contain retired %s" needle)
        (not installed))
    retired_needles;
  let out_exe = Filename.temp_file "ox_e10_inst_" ".exe" in
  (* L30: compile a temp-dir copy so ocamlopt's .cmi/.cmx/.o never land in
     the tracked examples/pascard/ source tree. *)
  let work_dir = Filename.temp_dir "ox_e10_inst_" "" in
  let source_copy = Filename.concat work_dir (Filename.basename client_source) in
  let ic = open_in_bin client_source in
  let occ = open_out_bin source_copy in
  (try really_input_string ic (in_channel_length ic) |> output_string occ
   with End_of_file -> ());
  close_in ic;
  close_out occ;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove out_exe with _ -> ());
      if Sys.file_exists work_dir then
        ignore (Sys.command (Printf.sprintf "rm -rf %s" (Filename.quote work_dir))))
    (fun () ->
      let cmd =
        Printf.sprintf
          "OCAMLPATH=%s:%s ocamlfind ocamlopt -package cabol.pascard -linkpkg \
           -o %s %s"
          (Filename.quote install_root)
          (Filename.quote (findlib_path ()))
          (Filename.quote out_exe) (Filename.quote source_copy)
      in
      let status, stdout, stderr = run_capture cmd in
      assert_equal
        ~msg:
          (Printf.sprintf "compile exit\nstdout=%s\nstderr=%s" stdout stderr)
        0 status;
      let run_status, run_out, run_err = run_capture (Filename.quote out_exe) in
      assert_equal
        ~msg:
          (Printf.sprintf "run exit\nstdout=%s\nstderr=%s" run_out run_err)
        0 run_status;
      let contains sub =
        let n = String.length sub in
        let rec loop i =
          i + n <= String.length run_out
          && (String.sub run_out i n = sub || loop (i + 1))
        in
        loop 0
      in
      List.iter
        (fun needle ->
          assert_bool
            ("client output must contain " ^ needle)
            (contains needle))
        [ "CHECK 0"; "CHECK 1"; "CHECK 2"; "CHECK 3"; "CHECK 4"; "CHECK 5";
          "CHECK 6"; "CHECK 7"; "CHECK 8"; "FIRST-DIAG retired-dup";
          "OX-E10-CLIENT-REPORT tests=9 failures=0" ];
      assert_bool "client must not report a FAILED check"
        (not (contains "FAILED")))

let suite =
  "ox-e10-installed-client" >::: [ "install client" >:: test_ox_e10_install_client ]

let () = run_test_tt_main suite
