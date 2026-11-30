(* Installed entry-point table for lane 90 r30 B3.

   Compiles and runs test/karda/clients/ox_entry_point_table_client.ml
   against the *installed* [cabol.karda] library only
   ([_build/install/default/lib]), not workspace CMIs. The client
   enumerates every installed public entry and proves no older-surface
   ingestion compiles and no non-56-hex key / non-64-hex txid is
   accepted. Skip unless `dune build @install` has run. *)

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

let install_karda_lib =
  Filename.concat project_root "_build/install/default/lib/cabol/karda"

let install_root = Filename.concat project_root "_build/install/default/lib"

let client_source_path =
  Filename.concat project_root
    "test/karda/clients/ox_entry_point_table_client.ml"

let run_capture cmd =
  let stdout_path = Filename.temp_file "karda_entry_points_out_" ".txt" in
  let stderr_path = Filename.temp_file "karda_entry_points_err_" ".txt" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun path -> try Sys.remove path with _ -> ())
        [ stdout_path; stderr_path ])
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s >%s 2>%s" cmd (Filename.quote stdout_path)
             (Filename.quote stderr_path))
      in
      let read path =
        let channel = open_in_bin path in
        let length = in_channel_length channel in
        let data = really_input_string channel length in
        close_in channel;
        data
      in
      (status, read stdout_path, read stderr_path))

let findlib_path () =
  let channel = Unix.open_process_in "ocamlfind printconf path" in
  let rec loop acc =
    match input_line channel with
    | line -> loop (line :: acc)
    | exception End_of_file -> List.rev acc
  in
  let lines = loop [] in
  ignore (Unix.close_process_in channel);
  String.concat ":" lines

let install_ready () =
  Sys.file_exists (Filename.concat install_karda_lib "cabol_karda.cmi")

let includes text part =
  let n = String.length part in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = part || loop (i + 1))
  in
  n = 0 || loop 0

let test_entry_point_table _ =
  OUnit2.skip_if (not (install_ready ())) "dune build @install missing cabol.karda";
  let tmp = Filename.get_temp_dir_name () in
  let work =
    Filename.concat tmp ("karda-entry-points-" ^ string_of_int (Unix.getpid ()))
  in
  (try Unix.mkdir work 0o700 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let src = Filename.concat work "ox_entry_point_table_client.ml" in
  let exe = Filename.concat work "ox_entry_point_table_client.exe" in
  let input = open_in_bin client_source_path in
  let data = really_input_string input (in_channel_length input) in
  close_in input;
  let output = open_out_bin src in
  output_string output data;
  close_out output;
  let cmd =
    Printf.sprintf
      "cd %s && OCAMLPATH=%s:%s ocamlfind ocamlopt -package cabol.karda \
       -linkpkg -o %s %s"
      (Filename.quote work) (Filename.quote install_root)
      (Filename.quote (findlib_path ()))
      (Filename.quote (Filename.basename exe))
      (Filename.quote (Filename.basename src))
  in
  let status, stdout, stderr = run_capture cmd in
  assert_equal ~msg:("client compile\nstdout=" ^ stdout ^ "\nstderr=" ^ stderr)
    0 status;
  let run_status, run_out, run_err = run_capture (Filename.quote exe) in
  assert_equal
    ~msg:("client run\nstdout=" ^ run_out ^ "\nstderr=" ^ run_err)
    0 run_status;
  assert_bool
    ("ENTRY-POINT-TABLE-OK missing\nstdout=" ^ run_out ^ "\nstderr=" ^ run_err)
    (includes run_out "ENTRY-POINT-TABLE-OK");
  let rows =
    List.filter
      (fun line -> includes line "TABLE|")
      (String.split_on_char '\n' run_out)
  in
  assert_bool
    ("too few table rows: " ^ string_of_int (List.length rows))
    (List.length rows >= 30);
  List.iter
    (fun line ->
      if includes line "|FAIL|" then
        assert_failure ("table row failure: " ^ line))
    rows

let suite =
  "installed entry points" >::: [ "entry-point table" >:: test_entry_point_table ]

let () = run_test_tt_main suite
