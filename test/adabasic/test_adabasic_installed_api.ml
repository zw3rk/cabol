(* OX-B07/OX-F03 installed-package boundary.

   Compile clients against [_build/install/default] only. The positive client
   proves that the supported facade links and runs. Each negative client must
   reach the OCaml compiler and fail because one retired facade module is
   absent; a missing compiler or package is therefore a test failure. *)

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

let install_root = Filename.concat project_root "_build/install/default/lib"

let installed_facade =
  Filename.concat install_root "cabol/adabasic/cabol_adabasic.cmi"

let read path = In_channel.with_open_bin path In_channel.input_all

type command_result = { status : int; stdout : string; stderr : string }

let run_capture command =
  let stdout_path = Filename.temp_file "adabasic_installed_api" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic_installed_api" ".stderr" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun path -> try Sys.remove path with Sys_error _ -> ())
        [ stdout_path; stderr_path ])
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s >%s 2>%s" command
             (Filename.quote stdout_path) (Filename.quote stderr_path))
      in
      { status; stdout = read stdout_path; stderr = read stderr_path })

let findlib_path () =
  let result = run_capture "ocamlfind printconf path" in
  assert_equal ~msg:("ocamlfind is required: " ^ result.stderr) 0 result.status;
  String.split_on_char '\n' result.stdout
  |> List.filter (fun path -> String.trim path <> "")
  |> String.concat ":"

let assert_tool name =
  let result = run_capture ("command -v " ^ Filename.quote name) in
  assert_equal ~msg:(name ^ " is required: " ^ result.stderr) 0 result.status;
  assert_bool (name ^ " path is empty") (String.trim result.stdout <> "")

let with_source prefix contents f =
  let source = Filename.temp_file prefix ".ml" in
  Out_channel.with_open_bin source (fun channel -> output_string channel contents);
  Fun.protect
    ~finally:(fun () -> try Sys.remove source with Sys_error _ -> ())
    (fun () -> f source)

let compile source output =
  assert_tool "ocamlfind";
  assert_tool "ocamlopt";
  assert_bool
    ("dune build @install must produce " ^ installed_facade)
    (Sys.file_exists installed_facade);
  let path = findlib_path () in
  run_capture
    (Printf.sprintf
       "OCAMLPATH=%s:%s ocamlfind ocamlopt -package cabol.adabasic -linkpkg -o %s %s"
       (Filename.quote install_root) (Filename.quote path)
       (Filename.quote output) (Filename.quote source))

let test_supported_facade_compiles_and_runs _ =
  let client =
    {|
module A = Cabol_adabasic.Adabasic
module Check = A.Basic_check
module Core = A.Basic_core
module Fc01 = A.Basic_fc01_residual
module Fc03 = A.Basic_fc03_residual
module Fc05 = A.Basic_fc05_residual
module Context = A.Basic_context_residual
module Parser = A.Syntax_parser
module Formatter = A.Syntax_format
module Canonical_cli = A.Adabasic_canonical_cli
module Contract_install = A.Adabasic_contract_install

let () =
  ignore Check.error_to_string;
  ignore Core.purpose_name;
  ignore Fc01.parameter_error;
  ignore Fc03.parameter_error;
  ignore Fc05.parameter_error;
  ignore Context.error_to_string;
  ignore Parser.parse;
  ignore Formatter.format;
  ignore Canonical_cli.route_source;
  ignore Contract_install.install;
  print_endline A.language_id
|}
  in
  let executable = Filename.temp_file "adabasic_supported_facade" ".exe" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove executable with Sys_error _ -> ())
    (fun () ->
      with_source "adabasic_supported_facade" client (fun source ->
        let compiled = compile source executable in
        assert_equal
          ~msg:
            (Printf.sprintf "supported facade compile exit\nstdout=%s\nstderr=%s"
               compiled.stdout compiled.stderr)
          0 compiled.status;
        let ran = run_capture (Filename.quote executable) in
        assert_equal
          ~msg:
            (Printf.sprintf "supported facade run exit\nstdout=%s\nstderr=%s"
               ran.stdout ran.stderr)
          0 ran.status;
        assert_equal "adabasic\n" ran.stdout))

let contains text needle =
  let n = String.length needle in
  let rec loop index =
    index + n <= String.length text
    && (String.sub text index n = needle || loop (index + 1))
  in
  n = 0 || loop 0

let test_retired_module_is_not_importable module_name _ =
  let source_text =
    Printf.sprintf "module Retired = Cabol_adabasic.%s\n" module_name
  in
  let executable = Filename.temp_file "adabasic_retired_module" ".exe" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove executable with Sys_error _ -> ())
    (fun () ->
      with_source "adabasic_retired_module" source_text (fun source ->
        let result = compile source executable in
        assert_bool
          (Printf.sprintf
             "%s unexpectedly compiled\nstdout=%s\nstderr=%s"
             module_name result.stdout result.stderr)
          (result.status <> 0);
        assert_bool
          (Printf.sprintf
             "%s did not reach the expected compiler diagnostic\nstdout=%s\nstderr=%s"
             module_name result.stdout result.stderr)
          (contains result.stderr "Unbound module"
           && contains result.stderr module_name)))

let suite =
  "adabasic-installed-api"
  >::: [
         "supported facade compiles and runs"
         >:: test_supported_facade_compiles_and_runs;
         "Basic_signer_residual is not importable"
         >:: test_retired_module_is_not_importable "Basic_signer_residual";
         "Basic_signer_envelope is not importable"
         >:: test_retired_module_is_not_importable "Basic_signer_envelope";
         "Basic_vesting_residual is not importable"
         >:: test_retired_module_is_not_importable "Basic_vesting_residual";
       ]

let () = run_test_tt_main suite
