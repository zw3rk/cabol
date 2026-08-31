(* Compiles the OX-H11 install client against installed cabol.cardalog only.
   Pins Bounded_auth_plan.error as the pre-candidate three-field record. *)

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
    "test/cardalog/fixtures/ox_h11_bounded_auth_api_client.ml"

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
  let path = Filename.temp_file "ox_h11_install_client_" ".dir" in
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
  let stdout_path = Filename.temp_file "ox_h11_inst_out_" ".txt" in
  let stderr_path = Filename.temp_file "ox_h11_inst_err_" ".txt" in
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

let read_file path =
  let channel = open_in_bin path in
  let data = really_input_string channel (in_channel_length channel) in
  close_in channel;
  data

let contains_text ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    &&
    (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let test_exact_public_api_delta _ =
  let tooling =
    read_file (Filename.concat install_cardalog_lib "cardalog_tooling.mli")
  in
  assert_bool "structured public compile API is installed"
    (contains_text ~needle:"val compile_public_structured" tooling);
  [ "bounded_auth_cps.mli"; "bounded_auth_plan.mli";
    "cardano_relations.mli"; "fc05_dispatch_family.mli";
    "fc06_dispatch_family.mli" ]
  |> List.iter (fun filename ->
         let path = Filename.concat install_cardalog_lib filename in
         assert_bool (filename ^ " is installed") (Sys.file_exists path);
         assert_bool (filename ^ " exposes no implementation seam")
           (not (contains_text ~needle:"For_tooling" (read_file path))))

let test_ox_h11_install_client _ =
  skip_if
    (not
       (Sys.file_exists
          (Filename.concat install_cardalog_lib "cabol_cardalog.cmi")))
    "dune build @install has not produced lib/cabol/cardalog";
  assert_bool "client source present" (Sys.file_exists client_source);
  (* Public mli must expose three-field error without requiring phase. *)
  let plan_mli = Filename.concat install_cardalog_lib "bounded_auth_plan.mli" in
  assert_bool "bounded_auth_plan.mli installed" (Sys.file_exists plan_mli);
  let plan_text =
    let ic = open_in_bin plan_mli in
    let data = really_input_string ic (in_channel_length ic) in
    close_in ic;
    data
  in
  assert_bool "mli documents three-field public error"
    (let needle = "type error = {\n  code : string;\n  span : Syntax.span;\n  message : string;\n}" in
     let n = String.length needle in
     let len = String.length plan_text in
     let rec loop i =
       i + n <= len
       && (String.sub plan_text i n = needle || loop (i + 1))
     in
     loop 0);
  with_temp_directory (fun directory ->
      let copied_source = Filename.concat directory "ox_h11_bounded_auth_api_client.ml" in
      let out_exe = Filename.concat directory "ox_h11_bounded_auth_api_client.exe" in
      copy_file client_source copied_source;
      let cmd =
        Printf.sprintf
          "cd %s && OCAMLPATH=%s:%s ocamlfind ocamlopt -package \
           cabol.cardalog -linkpkg -o %s %s"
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
        (let sub = "ox_h11_bounded_auth install client ok" in
         let n = String.length sub in
         let rec loop i =
           i + n <= String.length run_out
           && (String.sub run_out i n = sub || loop (i + 1))
         in
         loop 0))

let suite =
  "ox-h11-installed-client"
  >::: [ "install client" >:: test_ox_h11_install_client;
         "exact public API delta" >:: test_exact_public_api_delta ]

let () = run_test_tt_main suite
