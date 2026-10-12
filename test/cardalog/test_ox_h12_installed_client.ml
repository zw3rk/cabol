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

let count_text ~needle text =
  let needle_length = String.length needle in
  let rec loop index acc =
    if index + needle_length > String.length text then acc
    else if String.sub text index needle_length = needle then
      loop (index + needle_length) (acc + 1)
    else loop (index + 1) acc
  in
  if needle_length = 0 then 0 else loop 0 0

let remove_once ~lost_message ~needle text =
  let needle_length = String.length needle in
  let rec find index =
    if index + needle_length > String.length text then
      assert_failure lost_message
    else if String.sub text index needle_length = needle then index
    else find (index + 1)
  in
  let index = find 0 in
  String.sub text 0 index
  ^ String.sub text (index + needle_length)
      (String.length text - index - needle_length)

(** CL-H12-01 approved Relcore delta: one optional [?max_outputs] label on
    each of the two exported outputs-sum entry points. The inferred base
    digest is the pre-H12 Relcore surface. *)
let approved_relcore_max_outputs_label = "  ?max_outputs:int ->\n"
(* R4-P1 (residual-closure 2026-10-12) merged: re-pinned for the CLG-28
   parameter carrier — compile_residual_param_threshold and its two
   shape-identical walker helpers (the frozen W6 walker is untouched).
   Assertion strength unchanged (the same exact-digest pin). Digest derived
   through the h11 test's own pipeline: fresh `dune build @install`,
   `ocamlc -i` over the installed relcore.ml, strip of the two approved
   ?max_outputs labels, md5. *)
let baseline_relcore_digest = "91cf678b6c27916d9557d88d68d4b89f"

let relcore_baseline_interface interface =
  let lost = "installed Relcore interface lost an approved ?max_outputs label" in
  let stripped =
    interface
    |> remove_once ~lost_message:lost ~needle:approved_relcore_max_outputs_label
    |> remove_once ~lost_message:lost ~needle:approved_relcore_max_outputs_label
  in
  assert_bool "Relcore gained an extra ?max_outputs label beyond the two approved additions"
    (not (contains_text ~needle:approved_relcore_max_outputs_label stripped));
  stripped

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
    (contains_text
       ~needle:
         "val compile_residual_sc_outputs_sum :\n  ?config:Cabol_backend.Backend_config.t ->\n  ?max_outputs:int ->"
       interface);
  assert_bool "eval_residual_sc_outputs_sum has ?max_outputs"
    (contains_text
       ~needle:
         "val eval_residual_sc_outputs_sum :\n  ?config:Cabol_backend.Backend_config.t ->\n  ?max_outputs:int ->"
       interface);
  assert_equal ~msg:"exactly two approved ?max_outputs labels" ~printer:string_of_int
    2
    (count_text ~needle:approved_relcore_max_outputs_label interface)

let test_relcore_hides_h12_implementation_and_keeps_base_helpers _ =
  skip_if
    (not
       (Sys.file_exists
          (Filename.concat install_cardalog_lib "cabol_cardalog.cmi")))
    "dune build @install has not produced lib/cabol/cardalog";
  let interface = inferred_relcore () in
  assert_bool "Relcore must not export module H12L"
    (not (contains_text ~needle:"module H12L" interface));
  assert_bool "Relcore must not export val h12_ implementation values"
    (not (contains_text ~needle:"val h12_" interface));
  assert_bool "Relcore must not mention H12L"
    (not (contains_text ~needle:"H12L" interface));
  assert_bool "residual_sc_outputs_list remains"
    (contains_text
       ~needle:
         "val residual_sc_outputs_list :\n  Cabol_backend.Cps_builder.span -> (string -> Cps_ast.term) -> Cps_ast.term"
       interface);
  assert_bool "residual_txout_lovelace remains"
    (contains_text
       ~needle:
         "val residual_txout_lovelace :\n  Cabol_backend.Cps_builder.span ->\n  txout_var:string -> (string -> Cps_ast.term) -> Cps_ast.term"
       interface);
  assert_bool "residual_sc_outputs_sum_body keeps the pre-H12 arity"
    (contains_text
       ~needle:
         "val residual_sc_outputs_sum_body :\n  Cabol_backend.Cps_builder.span ->\n  reject_message:string -> threshold:int -> Cps_ast.term"
       interface);
  assert_bool "residual_sc_outputs_sum_body must not grow max_outputs"
    (not
       (contains_text
          ~needle:"reject_message:string -> threshold:int -> max_outputs:int"
          interface));
  let baseline = relcore_baseline_interface interface in
  assert_equal ~msg:"relcore.ml inferred interface digest after approved max_outputs strip"
    baseline_relcore_digest
    (Digest.to_hex (Digest.string baseline))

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
         "installed Relcore hides H12L/h12_ and keeps the base helpers"
         >:: test_relcore_hides_h12_implementation_and_keeps_base_helpers;
         "install client" >:: test_ox_h12_install_client;
       ]

let () = run_test_tt_main suite
