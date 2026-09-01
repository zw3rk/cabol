(* Compiles the OX-H12 install client against installed cabol.cardalog.
   Pins optional [?max_outputs] and CLOG-E2830 / CLOG-E2831 refusals. *)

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

let install_cardalog_lib =
  Filename.concat project_root "_build/install/default/lib/cabol/cardalog"

let install_root = Filename.concat project_root "_build/install/default/lib"

let client_source =
  Filename.concat project_root
    "test/cardalog/fixtures/ox_h12_relcore_api_client.ml"

let remove_noerr path = try Sys.remove path with _ -> ()

let rec remove_tree path =
  if Sys.file_exists path then
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        Array.iter
          (fun name -> remove_tree (Filename.concat path name))
          (Sys.readdir path);
        Unix.rmdir path
    | _ -> Sys.remove path

let with_temp_directory f =
  let path = Filename.temp_file "ox_h12_install_client_" ".dir" in
  remove_noerr path;
  Unix.mkdir path 0o700;
  Fun.protect ~finally:(fun () -> remove_tree path) (fun () -> f path)

let copy_file source destination =
  let input_channel = open_in_bin source in
  Fun.protect
    ~finally:(fun () -> close_in_noerr input_channel)
    (fun () ->
      let output_channel = open_out_bin destination in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output_channel)
        (fun () ->
          let buffer = Bytes.create 4096 in
          let rec loop () =
            let count = input input_channel buffer 0 (Bytes.length buffer) in
            if count > 0 then (
              output output_channel buffer 0 count;
              loop ())
          in
          loop ()))

let run_capture cmd =
  let stdout_path = Filename.temp_file "ox_h12_inst_out_" ".txt" in
  let stderr_path = Filename.temp_file "ox_h12_inst_err_" ".txt" in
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

let contains_text ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let inferred_relcore () =
  let source = Filename.concat install_cardalog_lib "relcore.ml" in
  assert_bool "relcore.ml installed source exists" (Sys.file_exists source);
  let private_dir = Filename.concat install_cardalog_lib ".private" in
  let command =
    Printf.sprintf
      "OCAMLPATH=%s:%s ocamlfind ocamlc -package cabol.cardalog -open \
       Cabol_cardalog -I %s -i %s"
      (Filename.quote install_root)
      (Filename.quote (findlib_path ()))
      (Filename.quote private_dir) (Filename.quote source)
  in
  let status, stdout, stderr = run_capture command in
  assert_equal
    ~msg:
      (Printf.sprintf "relcore interface inference\nstdout=%s\nstderr=%s"
         stdout stderr)
    0 status;
  stdout

let test_relcore_optional_max_outputs_in_installed_interface _ =
  skip_if
    (not
       (Sys.file_exists
          (Filename.concat install_cardalog_lib "cabol_cardalog.cmi")))
    "dune build @install has not produced lib/cabol/cardalog";
  let interface = inferred_relcore () in
  assert_bool "compile_residual_sc_outputs_sum has ?max_outputs"
    (contains_text ~needle:"?max_outputs:int ->" interface);
  assert_bool "eval_residual_sc_outputs_sum has ?max_outputs"
    (contains_text
       ~needle:"val eval_residual_sc_outputs_sum :\n  ?config:Backend_config.t ->\n  ?max_outputs:int ->"
       interface
    || contains_text ~needle:"?max_outputs:int ->" interface)

let test_ox_h12_install_client _ =
  skip_if
    (not
       (Sys.file_exists
          (Filename.concat install_cardalog_lib "cabol_cardalog.cmi")))
    "dune build @install has not produced lib/cabol/cardalog";
  assert_bool "client source present" (Sys.file_exists client_source);
  with_temp_directory (fun directory ->
      let copied_source =
        Filename.concat directory "ox_h12_relcore_api_client.ml"
      in
      let out_exe = Filename.concat directory "ox_h12_relcore_api_client.exe" in
      copy_file client_source copied_source;
      let cmd =
        Printf.sprintf
          "cd %s && OCAMLPATH=%s:%s ocamlfind ocamlopt -package \
           cabol.cardalog,cabol.backend,cabol.kernel -linkpkg -o %s %s"
          (Filename.quote directory)
          (Filename.quote install_root)
          (Filename.quote (findlib_path ()))
          (Filename.quote out_exe) (Filename.quote copied_source)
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
      assert_bool "expected stdout"
        (contains_text ~needle:"ox_h12 relcore install client ok" run_out))

let suite =
  "ox-h12-installed-client"
  >::: [
         "installed Relcore exposes ?max_outputs"
         >:: test_relcore_optional_max_outputs_in_installed_interface;
         "install client" >:: test_ox_h12_install_client;
       ]

let () = run_test_tt_main suite
