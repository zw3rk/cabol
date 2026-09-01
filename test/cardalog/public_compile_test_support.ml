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

let installed_cli =
  Filename.concat project_root "_build/install/default/bin/cardalog"

let coverage_path =
  Filename.concat project_root "test/family/family_contract_coverage.json"

let enrolled_sources =
  let fail location = assert_failure ("invalid production census at " ^ location) in
  let list location = function `List values -> values | _ -> fail location in
  let string location = function `String value -> value | _ -> fail location in
  let fields =
    match Yojson.Safe.from_file coverage_path with
    | `Assoc fields -> fields
    | _ -> fail "$"
  in
  let field name =
    match List.assoc_opt name fields with Some value -> value | None -> fail name
  in
  let paths = Hashtbl.create 64 in
  field "source_rows" |> list "$.source_rows"
  |> List.iteri (fun index row ->
         match list (Printf.sprintf "$.source_rows[%d]" index) row with
         | id :: path :: _ ->
             Hashtbl.replace paths (string "source id" id)
               (string "source path" path)
         | _ -> fail (Printf.sprintf "$.source_rows[%d]" index));
  let select_entrypoint location bindings =
    match bindings with
    | [ binding ] -> binding
    | _ -> (
        match
          List.filter
            (fun (_id, role) -> String.equal role "action-dispatch")
            bindings
        with
        | [ binding ] -> binding
        | _ -> fail (location ^ ".source_bindings"))
  in
  let routes =
    field "implementation_rows" |> list "$.implementation_rows"
    |> List.filter_map (fun row ->
           match list "$.implementation_rows[]" row with
           | policy :: language :: variant :: bindings :: _
             when String.equal (string "implementation language" language)
                    "CardaLog" ->
               let policy = string "implementation policy" policy
               and variant = string "implementation variant" variant in
               let bindings =
                 list "implementation source bindings" bindings
                 |> List.map (function
                      | `List [ id; role ] ->
                          (string "binding id" id, string "binding role" role)
                      | _ -> fail "implementation source binding")
               in
               let source_id, _role =
                 select_entrypoint (policy ^ "/" ^ variant) bindings
               in
               let relative =
                 match Hashtbl.find_opt paths source_id with
                 | Some path -> path
                 | None -> fail ("unknown source " ^ source_id)
               in
               Some
                 (policy ^ "/" ^ variant, Filename.concat project_root relative)
           | _ -> None)
  in
  assert_equal ~msg:"authoritative CardaLog route count" 10
    (List.length routes);
  routes

let source =
  match
    List.find_opt
      (fun (route, _path) -> String.equal route "FC00/always-accept")
      enrolled_sources
  with
  | Some (_route, path) -> path
  | None -> assert_failure "production census has no CardaLog FC00 route"

let route_source route =
  match List.assoc_opt route enrolled_sources with
  | Some path -> path
  | None -> assert_failure ("production census has no route " ^ route)

let read path = In_channel.with_open_bin path In_channel.input_all

let write path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents)

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    &&
    (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let replace_once ~needle ~replacement text =
  let needle_length = String.length needle in
  let rec find index =
    if index + needle_length > String.length text then
      assert_failure ("missing mutation target " ^ needle)
    else if String.sub text index needle_length = needle then index
    else find (index + 1)
  in
  let index = find 0 in
  String.sub text 0 index ^ replacement
  ^ String.sub text (index + needle_length)
      (String.length text - index - needle_length)

let remove_noerr path = try Sys.remove path with Sys_error _ -> ()

let rec remove_tree path =
  try
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        Array.iter
          (fun name -> remove_tree (Filename.concat path name))
          (Sys.readdir path);
        Unix.rmdir path
    | _ -> Sys.remove path
  with Unix.Unix_error (Unix.ENOENT, _, _) -> ()

let with_temp_dir label f =
  let root = Filename.temp_file ("cardalog-public-" ^ label ^ "-") "" in
  Sys.remove root;
  Unix.mkdir root 0o700;
  Fun.protect ~finally:(fun () -> remove_tree root) (fun () -> f root)

type outputs = {
  pretty : string;
  compact : string;
  source_map : string;
  fingerprint : string;
  blueprint : string;
}

let outputs root =
  { pretty = Filename.concat root "out.uplc";
    compact = Filename.concat root "out.compact.uplc";
    source_map = Filename.concat root "out.uplc.map";
    fingerprint = Filename.concat root "out.fingerprint";
    blueprint = Filename.concat root "out.blueprint" }

let artifact_paths output =
  [ output.pretty; output.compact; output.source_map; output.fingerprint;
    output.blueprint ]

let named_artifact_paths output =
  [ ("pretty", output.pretty); ("compact", output.compact);
    ("map", output.source_map); ("fingerprint", output.fingerprint);
    ("blueprint", output.blueprint) ]

let with_artifact_path output name path =
  match name with
  | "pretty" -> { output with pretty = path }
  | "compact" -> { output with compact = path }
  | "map" -> { output with source_map = path }
  | "fingerprint" -> { output with fingerprint = path }
  | "blueprint" -> { output with blueprint = path }
  | _ -> invalid_arg ("unknown artifact " ^ name)

type command_result = { status : int; stdout : string; stderr : string }

let close_noerr descriptor =
  try Unix.close descriptor with Unix.Unix_error _ -> ()

let waitpid_nointr pid =
  let rec loop () =
    try Unix.waitpid [] pid with
    | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
  in
  loop ()

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let run_compile ?environment ~source output =
  assert_bool ("installed CardaLog CLI missing: " ^ installed_cli)
    (Sys.file_exists installed_cli);
  let stdout_path = Filename.temp_file "cardalog-public" ".stdout" in
  let stderr_path = Filename.temp_file "cardalog-public" ".stderr" in
  let stdout_descriptor =
    Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  let stderr_descriptor =
    Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  Fun.protect
    ~finally:(fun () ->
      close_noerr stdout_descriptor;
      close_noerr stderr_descriptor;
      remove_noerr stdout_path;
      remove_noerr stderr_path)
    (fun () ->
      let argv =
        [ installed_cli; "compile"; "--family-diagnostic"; "--source";
          source; "--out"; output.pretty; "--compact-out"; output.compact;
          "--map"; output.source_map; "--fingerprint"; output.fingerprint;
          "--blueprint"; output.blueprint ]
        |> Array.of_list
      in
      let pid =
        match environment with
        | None ->
            Unix.create_process installed_cli argv Unix.stdin stdout_descriptor
              stderr_descriptor
        | Some environment ->
            Unix.create_process_env installed_cli argv environment Unix.stdin
              stdout_descriptor stderr_descriptor
      in
      close_noerr stdout_descriptor;
      close_noerr stderr_descriptor;
      let _, status = waitpid_nointr pid in
      { status = status_code status;
        stdout = read stdout_path;
        stderr = read stderr_path })

let assert_nonempty label path =
  assert_bool (label ^ " exists") (Sys.file_exists path);
  assert_equal ~msg:(label ^ " is a regular file") Unix.S_REG
    (Unix.lstat path).Unix.st_kind;
  assert_bool (label ^ " is nonempty") ((Unix.stat path).Unix.st_size > 0)

let rec assert_no_publication_residue root =
  Sys.readdir root
  |> Array.iter (fun name ->
         let path = Filename.concat root name in
         assert_bool ("unexpected publication residue: " ^ path)
           (not (contains ~needle:".cardalog-stage-" name)
           && not (contains ~needle:".cardalog-backup-" name));
         if (Unix.lstat path).Unix.st_kind = Unix.S_DIR then
           assert_no_publication_residue path)

let assert_no_artifacts output =
  artifact_paths output |> List.sort_uniq String.compare
  |> List.iter (fun path ->
         assert_bool ("did not publish " ^ path) (not (Sys.file_exists path)))

let string_field label name fields =
  match List.assoc_opt name fields with
  | Some (`String value) -> value
  | _ -> assert_failure (label ^ " needs string field " ^ name)

let validate_generated_text output =
  match
    Cabol_backend.Source_map_v3_reader.validate_generated_text
      ~empty_policy:Cabol_backend.Source_map_v3_reader.Require_nonempty
      ~generated_text:(read output.pretty) (read output.source_map)
  with
  | Ok decoded -> decoded
  | Error error ->
      assert_failure
        ("source map does not match exact published UPLC: "
        ^ Cabol_backend.Source_map_v3_reader.error_to_string error)

let blueprint_compiled_code output =
  match Yojson.Safe.from_file output.blueprint with
  | `Assoc fields -> (
      match List.assoc_opt "validators" fields with
      | Some (`List [ `Assoc validator ]) ->
          string_field "validator" "compiledCode" validator
      | _ -> assert_failure "blueprint must contain one validator")
  | _ -> assert_failure "blueprint root must be an object"

let flat_encode uplc_text =
  let module Pluc = Cabol_backend.Pluc_process in
  match
    Pluc.with_temp_files ~prefix:"cardalog_public_test_" (fun input _output ->
        match Pluc.try_write_text input uplc_text with
        | Error _ as error -> error
        | Ok () -> (
            match
              Pluc.run_contained ~program:"pluc"
                ~argv:[| "pluc"; "--echo"; "--output-format"; "flat"; input |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> (
                match result.Pluc.status with
                | Pluc.Exited 0 when Bytes.length result.stdout > 0 ->
                    Ok result.stdout
                | Pluc.Exited 0 -> Error "pluc emitted empty flat bytes"
                | Pluc.Exited code -> Error (Printf.sprintf "pluc exited %d" code)
                | Pluc.Signaled signal ->
                    Error (Printf.sprintf "pluc was killed by signal %d" signal))))
  with
  | Ok flat -> flat
  | Error message -> assert_failure ("contained pluc failed: " ^ message)

let assert_coherent_outputs ~source output =
  List.iter2 assert_nonempty
    [ "pretty"; "compact"; "map"; "fingerprint"; "blueprint" ]
    (artifact_paths output);
  let decoded = validate_generated_text output in
  assert_bool "source map has located named mappings"
    (decoded.Cabol_backend.Source_map_v3_reader.named_mappings <> []);
  (match Yojson.Safe.from_file output.source_map with
  | `Assoc fields ->
      assert_equal ~msg:"source-map output identity" output.pretty
        (string_field "source map" "file" fields);
      assert_equal ~msg:"source-map provenance"
        (Some (`List [ `String source ])) (List.assoc_opt "sources" fields)
  | _ -> assert_failure "source-map root must be an object");
  let fingerprint = String.trim (read output.fingerprint) in
  assert_equal ~msg:"fingerprint identifies published pretty UPLC"
    (Digest.to_hex (Digest.string (read output.pretty))) fingerprint;
  match Yojson.Safe.from_file output.blueprint with
  | `Assoc fields ->
      assert_equal ~msg:"blueprint fingerprint"
        (Some (`String fingerprint)) (List.assoc_opt "buildFingerprint" fields);
      assert_equal ~msg:"blueprint is native and non-stub"
        (Some (`Bool false)) (List.assoc_opt "cardalogStub" fields);
      let expected_compiled_code =
        read output.pretty |> flat_encode
        |> Cabol_common.Cip57.double_cbor_wrap_hex
      in
      assert_equal ~msg:"blueprint compiledCode is exact double-CBOR"
        expected_compiled_code (blueprint_compiled_code output)
  | _ -> assert_failure "blueprint root must be an object"

let environment_with bindings =
  let names = List.map fst bindings in
  Unix.environment () |> Array.to_list
  |> List.filter (fun entry ->
         not
           (List.exists
              (fun name -> String.starts_with ~prefix:(name ^ "=") entry)
              names))
  |> fun base ->
  List.rev_append
    (List.map (fun (name, value) -> name ^ "=" ^ value) bindings)
    base
  |> Array.of_list

let compile_text root leaf text =
  let case_root = Filename.concat root leaf in
  Unix.mkdir case_root 0o700;
  let source_path = Filename.concat case_root (leaf ^ ".clog") in
  write source_path text;
  let output = outputs case_root in
  let result = run_compile ~source:source_path output in
  assert_equal ~printer:string_of_int ~msg:(leaf ^ ": " ^ result.stderr) 0
    result.status;
  assert_equal ~msg:(leaf ^ " stdout") "" result.stdout;
  assert_equal ~msg:(leaf ^ " stderr") "" result.stderr;
  assert_coherent_outputs ~source:source_path output;
  output

let unordered_pairs values =
  let rec loop = function
    | [] -> []
    | head :: rest -> List.map (fun item -> (head, item)) rest @ loop rest
  in
  loop values
