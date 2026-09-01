(* Compiles the OX-E10 install client against installed cabol.pascard only.
   Proves Ast.Subrange + public check/compile; private parse seams stay
   unusable from outside the library (cmi under .private/). *)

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
  (* Private-module .cmi must live under .private/, not as public units. *)
  let private_needles =
    [
      "cabol_pascard__parse_type_meta.cmi";
      "cabol_pascard__parse_checked.cmi";
      "cabol_pascard__subrange_typing.cmi";
      "cabol_pascard__parse_diag.cmi";
      "cabol_pascard__parse_rd_diag.cmi";
      "cabol_pascard__parse_rd_core.cmi";
      "cabol_pascard__parse_rd.cmi";
      "cabol_pascard__residual_sc_surface.cmi";
      "cabol_pascard__smoke.cmi";
    ]
  in
  List.iter
    (fun needle ->
      let public = Filename.concat install_pascard_lib needle in
      let priv =
        Filename.concat (Filename.concat install_pascard_lib ".private") needle
      in
      (* dune may use mixed-case module suffixes; scan dir. *)
      let entries =
        try Array.to_list (Sys.readdir install_pascard_lib) with _ -> []
      in
      let private_entries =
        try
          Array.to_list
            (Sys.readdir (Filename.concat install_pascard_lib ".private"))
        with _ -> []
      in
      let public_hit =
        List.exists (fun e -> String.equal (basename_ci e) needle) entries
      in
      let private_hit =
        List.exists
          (fun e -> String.equal (basename_ci e) needle)
          private_entries
      in
      assert_bool
        (Printf.sprintf "public install must not expose %s (path %s)" needle
           public)
        (not public_hit);
      assert_bool
        (Printf.sprintf "private install must contain %s (path %s)" needle priv)
        private_hit)
    private_needles;
  (* Public Parse.cmi must not mention detailed entry points. *)
  let parse_mli = Filename.concat install_pascard_lib "parse.mli" in
  assert_bool "parse.mli installed" (Sys.file_exists parse_mli);
  let parse_text =
    let ic = open_in_bin parse_mli in
    let data = really_input_string ic (in_channel_length ic) in
    close_in ic;
    data
  in
  List.iter
    (fun forbidden ->
      assert_bool
        (Printf.sprintf "installed parse.mli must not mention %S" forbidden)
        (not
           (let n = String.length forbidden in
            let len = String.length parse_text in
            let rec loop i =
              i + n <= len
              && (String.sub parse_text i n = forbidden || loop (i + 1))
            in
            loop 0)))
    [ "detailed"; "type_meta"; "empty_type_meta"; "meta_of_detailed";
      "of_string_detailed"; "validate_detailed"; "Parse_type_meta"
    ];
  let out_exe = Filename.temp_file "ox_e10_inst_" ".exe" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove out_exe with _ -> ())
    (fun () ->
      let cmd =
        Printf.sprintf
          "OCAMLPATH=%s:%s ocamlfind ocamlopt -package cabol.pascard -linkpkg \
           -o %s %s"
          (Filename.quote install_root)
          (Filename.quote (findlib_path ()))
          (Filename.quote out_exe) (Filename.quote client_source)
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
        (let sub = "ox_e10_subrange install client ok" in
         let n = String.length sub in
         let rec loop i =
           i + n <= String.length run_out
           && (String.sub run_out i n = sub || loop (i + 1))
         in
         loop 0))

let suite =
  "ox-e10-installed-client" >::: [ "install client" >:: test_ox_e10_install_client ]

let () = run_test_tt_main suite
