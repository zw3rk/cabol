(* Compiles the elements-API client against the *installed* cabol.pascard
   library only ([_build/install/default/lib/cabol/pascard]), not the
   workspace build tree. *)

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
  Filename.concat project_root "examples/pascard/v2_const_elements_client.ml"

let set_members_client_source =
  Filename.concat project_root "examples/pascard/v2_set_members_client.ml"

let validity_datum_client_source =
  Filename.concat project_root
    "examples/pascard/v2_teaching_validity_datum_client.ml"

let run_capture cmd =
  let stdout_path = Filename.temp_file "install_client_out_" ".txt" in
  let stderr_path = Filename.temp_file "install_client_err_" ".txt" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ stdout_path; stderr_path ])
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s >%s 2>%s" cmd
             (Filename.quote stdout_path) (Filename.quote stderr_path))
      in
      let read path =
        let ic = open_in_bin path in
        let len = in_channel_length ic in
        let data = really_input_string ic len in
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

let compile_and_run_install_client ~label ~source ~expect_stdout =
  skip_if
    (not (Sys.file_exists (Filename.concat install_pascard_lib "cabol_pascard.cmi")))
    "dune build @install has not produced lib/cabol/pascard";
  assert_bool (label ^ ": client source present") (Sys.file_exists source);
  let out_exe = Filename.temp_file ("install_" ^ label ^ "_") ".exe" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove out_exe with _ -> ())
    (fun () ->
      let cmd =
        Printf.sprintf
          "OCAMLPATH=%s:%s ocamlfind ocamlopt -package cabol.pascard -linkpkg \
           -o %s %s"
          (Filename.quote install_root)
          (Filename.quote (findlib_path ()))
          (Filename.quote out_exe) (Filename.quote source)
      in
      let status, stdout, stderr = run_capture cmd in
      assert_equal
        ~msg:
          (Printf.sprintf "%s compile exit\nstdout=%s\nstderr=%s" label stdout
             stderr)
        0 status;
      let run_status, run_out, run_err =
        run_capture (Filename.quote out_exe)
      in
      assert_equal
        ~msg:
          (Printf.sprintf "%s run exit\nstdout=%s\nstderr=%s" label run_out
             run_err)
        0 run_status;
      assert_bool (label ^ ": expected stdout")
        (let n = String.length expect_stdout in
         let rec loop i =
           i + n <= String.length run_out
           && (String.sub run_out i n = expect_stdout || loop (i + 1))
         in
         loop 0))

let test_elements_client_links_against_install _ =
  compile_and_run_install_client ~label:"elements" ~source:client_source
    ~expect_stdout:"v2_const_decl.elements ok"

let test_set_members_client_links_against_install _ =
  compile_and_run_install_client ~label:"set_members"
    ~source:set_members_client_source
    ~expect_stdout:"v2_const_init.Set_members ok"

let test_validity_datum_client_links_against_install _ =
  compile_and_run_install_client ~label:"validity_datum"
    ~source:validity_datum_client_source
    ~expect_stdout:"v2_teaching.Validity_datum compile_legs ok"

let suite =
  "pascard-installed-elements-client"
  >::: [
         "compile/link elements against _build/install/.../pascard"
         >:: test_elements_client_links_against_install;
         "compile/link Set_members against _build/install/.../pascard"
         >:: test_set_members_client_links_against_install;
         "compile/link Validity_datum compile_legs against install"
         >:: test_validity_datum_client_links_against_install;
       ]

let () = run_test_tt_main suite
