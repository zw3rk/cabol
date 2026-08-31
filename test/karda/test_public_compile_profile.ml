(** Installed Karda public compile-profile contract.

    The family driver invokes the installed executable with one exact argument
    profile.  This test keeps that public boundary owned by Karda and pins
    five-output atomic publication, alias rejection, contained pluc, and the
    ten enrolled positive sources. *)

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
  Filename.concat project_root "_build/install/default/bin/karda"

let coverage_path =
  Filename.concat project_root "test/family/family_contract_coverage.json"

(** Compile sources for the installed public profile, derived from the
    production census authority (same filter shape as [l4_public_route_runner]
    / AdaBasic public-profile). Read-only; no hardcoded path matrix. *)
let enrolled_sources =
  let fail location =
    assert_failure ("invalid production census at " ^ location)
  in
  let list location = function `List values -> values | _ -> fail location in
  let string location = function `String value -> value | _ -> fail location in
  let fields =
    match Yojson.Safe.from_file coverage_path with
    | `Assoc fields -> fields
    | _ -> fail "$"
  in
  let field name =
    match List.assoc_opt name fields with
    | Some value -> value
    | None -> fail name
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
                    "Karda" ->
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
                 ( policy ^ "/" ^ variant,
                   Filename.concat project_root relative )
           | _ -> None)
  in
  assert_equal ~msg:"authoritative Karda route count" 10 (List.length routes);
  routes

let source =
  match
    List.find_opt
      (fun (route, _path) -> String.equal route "FC00/always-accept")
      enrolled_sources
  with
  | Some (_route, path) -> path
  | None -> assert_failure "production census has no Karda FC00 route"

let read path = In_channel.with_open_bin path In_channel.input_all

let write path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents)

let remove_noerr path = try Sys.remove path with Sys_error _ -> ()

let rec remove_tree path =
  if Sys.file_exists path then
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        Array.iter
          (fun name -> remove_tree (Filename.concat path name))
          (Sys.readdir path);
        Unix.rmdir path
    | _ -> Sys.remove path

let with_temp_dir label f =
  let root = Filename.temp_file ("karda-public-" ^ label ^ "-") "" in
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

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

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
  assert_bool ("installed Karda CLI missing: " ^ installed_cli)
    (Sys.file_exists installed_cli);
  let stdout_path = Filename.temp_file "karda-public" ".stdout" in
  let stderr_path = Filename.temp_file "karda-public" ".stderr" in
  let stdout_fd = Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let stderr_fd = Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      close_noerr stdout_fd;
      close_noerr stderr_fd;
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
            Unix.create_process installed_cli argv Unix.stdin stdout_fd stderr_fd
        | Some environment ->
            Unix.create_process_env installed_cli argv environment Unix.stdin
              stdout_fd stderr_fd
      in
      close_noerr stdout_fd;
      close_noerr stderr_fd;
      let _, status = waitpid_nointr pid in
      { status = status_code status;
        stdout = read stdout_path;
        stderr = read stderr_path })

let assert_nonempty label path =
  assert_bool (label ^ " exists") (Sys.file_exists path);
  assert_bool (label ^ " is a regular file") (not (Sys.is_directory path));
  assert_bool (label ^ " is nonempty") ((Unix.stat path).Unix.st_size > 0)

let assert_no_publication_residue root =
  Sys.readdir root
  |> Array.iter (fun name ->
         assert_bool ("unexpected publication residue: " ^ name)
           (not (String.starts_with ~prefix:".karda-public-" name)))

let assert_no_artifacts output =
  artifact_paths output
  |> List.sort_uniq String.compare
  |> List.iter (fun path ->
         assert_bool ("did not publish " ^ path) (not (Sys.file_exists path)))

let assert_coherent_map ~source ~pretty map_path =
  let pretty_text = read pretty in
  let source_map = read map_path in
  (match
     Cabol_backend.Source_map_v3.validate_generated_text
       ~empty_policy:Cabol_backend.Source_map_v3.Require_nonempty
       ~generated_text:pretty_text source_map
   with
  | Ok decoded ->
      assert_bool "source map owns located segments into source"
        (decoded.stats.located_segment_count > 0);
      assert_bool "source map is not a generated-column-only stub"
        (decoded.named_mappings <> [])
  | Error error ->
      assert_failure
        ("public profile source map must describe exact emitted UPLC: "
        ^ Cabol_backend.Source_map_v3.error_to_string error));
  match Yojson.Safe.from_string source_map with
  | `Assoc fields ->
      assert_equal ~msg:"map file names the emitted pretty destination"
        (Some (`String pretty)) (List.assoc_opt "file" fields);
      (match List.assoc_opt "sources" fields with
      | Some (`List sources) ->
          assert_bool "map sources include the compiled source path"
            (List.mem (`String source) sources)
      | _ -> assert_failure "map sources must be a JSON array")
  | _ -> assert_failure "source map root must be an object"

let test_exact_installed_profile _ =
  with_temp_dir "positive" (fun root ->
      let output = outputs root in
      let result = run_compile ~source output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 0 result.status;
      assert_equal ~msg:"positive stdout" "" result.stdout;
      assert_equal ~msg:"positive stderr" "" result.stderr;
      List.iter2 assert_nonempty
        [ "pretty"; "compact"; "map"; "fingerprint"; "blueprint" ]
        (artifact_paths output);
      assert_coherent_map ~source ~pretty:output.pretty output.source_map;
      let fingerprint = String.trim (read output.fingerprint) in
      match Yojson.Safe.from_file output.blueprint with
      | `Assoc fields ->
          assert_equal ~msg:"blueprint fingerprint"
            (Some (`String fingerprint))
            (List.assoc_opt "buildFingerprint" fields);
          assert_equal ~msg:"blueprint is native and non-stub"
            (Some (`Bool false)) (List.assoc_opt "kardaStub" fields);
          (match List.assoc_opt "validators" fields with
          | Some (`List [ `Assoc validator ]) -> (
              match List.assoc_opt "compiledCode" validator with
              | Some (`String compiled) ->
                  assert_bool "compiledCode is nonempty" (compiled <> "")
              | _ -> assert_failure "blueprint compiledCode is absent")
          | _ -> assert_failure "blueprint must contain one validator")
      | _ -> assert_failure "blueprint root must be an object")

let test_all_enrolled_routes_are_silent_successes _ =
  with_temp_dir "routes" (fun root ->
      List.iteri
        (fun index (cell, route_source) ->
          let route_root = Filename.concat root (Printf.sprintf "%02d" index) in
          Unix.mkdir route_root 0o700;
          let output = outputs route_root in
          let result = run_compile ~source:route_source output in
          let message = cell ^ ": " ^ result.stderr in
          assert_equal ~printer:string_of_int ~msg:message 0 result.status;
          assert_equal ~msg:(cell ^ " stdout") "" result.stdout;
          assert_equal ~msg:(cell ^ " stderr") "" result.stderr;
          List.iter2 assert_nonempty
            [ cell ^ " pretty"; cell ^ " compact"; cell ^ " map";
              cell ^ " fingerprint"; cell ^ " blueprint" ]
            (artifact_paths output);
          assert_coherent_map ~source:route_source ~pretty:output.pretty
            output.source_map)
        enrolled_sources)

let test_invalid_source_is_closed_and_artifact_free _ =
  with_temp_dir "invalid" (fun root ->
      let output = outputs root in
      let invalid = Filename.concat root "invalid.karda" in
      write invalid (read source ^ "\n@@@\n");
      let result = run_compile ~source:invalid output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"invalid stdout" "" result.stdout;
      List.iter
        (fun path ->
          assert_bool ("invalid route did not publish " ^ path)
            (not (Sys.file_exists path)))
        (artifact_paths output);
      match Yojson.Safe.from_string result.stderr with
      | `Assoc fields ->
          assert_equal ~msg:"closed diagnostic keys"
            [ "code"; "schema"; "span" ]
            (List.map fst fields |> List.sort String.compare);
          assert_equal (Some (`String "cabol.family.diagnostic/v1"))
            (List.assoc_opt "schema" fields);
          assert_equal (Some (`String "KARD-E2001"))
            (List.assoc_opt "code" fields);
          (match List.assoc_opt "span" fields with
          | Some (`Assoc span_fields) ->
              assert_equal ~msg:"invalid span line_start" (Some (`Int 17))
                (List.assoc_opt "line_start" span_fields);
              assert_equal ~msg:"invalid span column_start" (Some (`Int 1))
                (List.assoc_opt "column_start" span_fields);
              assert_equal ~msg:"invalid span line_end" (Some (`Int 17))
                (List.assoc_opt "line_end" span_fields);
              assert_equal ~msg:"invalid span column_end" (Some (`Int 1))
                (List.assoc_opt "column_end" span_fields)
          | _ -> assert_failure "family diagnostic span must be an object")
      | _ -> assert_failure "family diagnostic root must be an object")

let test_source_output_aliases_preserve_source _ =
  with_temp_dir "source-aliases" (fun root ->
      named_artifact_paths (outputs root)
      |> List.iteri (fun index (name, _path) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let local_source = Filename.concat case_root "input.karda" in
             let original = read source in
             write local_source original;
             let output = with_artifact_path (outputs case_root) name local_source in
             let result = run_compile ~source:local_source output in
             assert_equal ~printer:string_of_int
               ~msg:(name ^ " source alias: " ^ result.stderr) 2 result.status;
             assert_equal ~msg:(name ^ " source alias stdout") "" result.stdout;
             assert_equal ~msg:(name ^ " source bytes") original
               (read local_source);
             artifact_paths output
             |> List.filter (fun path -> not (String.equal path local_source))
             |> List.iter (fun path ->
                    assert_bool (name ^ " alias did not publish " ^ path)
                      (not (Sys.file_exists path)));
             assert_no_publication_residue case_root))

let rec unordered_pairs = function
  | [] -> []
  | head :: rest -> List.map (fun item -> (head, item)) rest @ unordered_pairs rest

let test_pairwise_output_aliases_publish_nothing _ =
  with_temp_dir "output-aliases" (fun root ->
      let names = named_artifact_paths (outputs root) |> List.map fst in
      unordered_pairs names
      |> List.iteri (fun index (first, second) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let shared = Filename.concat case_root "shared-output" in
             let output =
               outputs case_root |> fun value ->
               with_artifact_path value first shared |> fun value ->
               with_artifact_path value second shared
             in
             let result = run_compile ~source output in
             assert_equal ~printer:string_of_int
               ~msg:(first ^ "/" ^ second ^ ": " ^ result.stderr) 2
               result.status;
             assert_equal ~msg:(first ^ "/" ^ second ^ " stdout") ""
               result.stdout;
             assert_no_artifacts output;
             assert_no_publication_residue case_root))

let environment_with_path path =
  Unix.environment () |> Array.to_list
  |> List.filter (fun entry -> not (String.starts_with ~prefix:"PATH=" entry))
  |> List.cons ("PATH=" ^ path) |> Array.of_list

let test_blueprint_pluc_output_is_contained _ =
  with_temp_dir "contained-pluc" (fun root ->
      let bin = Filename.concat root "bin" in
      Unix.mkdir bin 0o700;
      let fake_pluc = Filename.concat bin "pluc" in
      write fake_pluc
        "#!/bin/sh\nexec /bin/dd if=/dev/zero bs=1048576 count=5 2>/dev/null\n";
      Unix.chmod fake_pluc 0o700;
      let local_source = Filename.concat root "input.karda" in
      let original = read source in
      write local_source original;
      let output = outputs root in
      let result =
        run_compile ~environment:(environment_with_path bin)
          ~source:local_source output
      in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"contained pluc stdout" "" result.stdout;
      assert_bool "contained pluc diagnostic stays bounded"
        (String.length result.stderr < 4096);
      assert_equal ~msg:"contained pluc preserves source" original
        (read local_source);
      assert_no_artifacts output;
      assert_no_publication_residue root)

let test_preflight_preserves_existing_artifacts _ =
  with_temp_dir "atomic" (fun root ->
      let output = outputs root in
      let sentinel = "old-artifact\n" in
      List.iter (fun path -> write path sentinel) (artifact_paths output);
      Sys.remove output.blueprint;
      Unix.mkdir output.blueprint 0o700;
      let result = run_compile ~source output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"failure stdout" "" result.stdout;
      List.iter
        (fun path -> assert_equal ~msg:("preserved " ^ path) sentinel (read path))
        [ output.pretty; output.compact; output.source_map; output.fingerprint ];
      assert_bool "blueprint directory remains a directory"
        (Sys.is_directory output.blueprint);
      assert_no_publication_residue root)

let suite =
  "karda-public-compile-profile"
  >::: [
         "exact installed five-output profile" >:: test_exact_installed_profile;
         "all ten enrolled routes are silent successes"
         >:: test_all_enrolled_routes_are_silent_successes;
         "invalid source is closed and artifact-free"
         >:: test_invalid_source_is_closed_and_artifact_free;
         "all source-output aliases preserve source"
         >:: test_source_output_aliases_preserve_source;
         "all pairwise output aliases publish nothing"
         >:: test_pairwise_output_aliases_publish_nothing;
         "blueprint pluc output is contained"
         >:: test_blueprint_pluc_output_is_contained;
         "publication preflight preserves existing artifacts"
         >:: test_preflight_preserves_existing_artifacts;
       ]

let () = run_test_tt_main suite
