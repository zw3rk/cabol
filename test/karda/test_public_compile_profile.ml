(** Installed Karda public compile-profile contract.

    The family driver invokes the installed executable with one exact argument
    profile.  This test keeps that public boundary owned by Karda and pins
    its five-output atomic publication and invalid-source diagnostic. *)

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

let source =
  Filename.concat project_root
    "examples/family/contracts/FC00-always-accept/karda/port.karda"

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

let run_compile ~source output =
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
        Unix.create_process installed_cli argv Unix.stdin stdout_fd stderr_fd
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
      let pretty = read output.pretty in
      let source_map = read output.source_map in
      (match
         Cabol_backend.Source_map_v3.validate_generated_text
           ~empty_policy:Cabol_backend.Source_map_v3.Require_nonempty
           ~generated_text:pretty source_map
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
      (match Yojson.Safe.from_string source_map with
      | `Assoc fields ->
          assert_equal ~msg:"map file names the emitted pretty destination"
            (Some (`String output.pretty)) (List.assoc_opt "file" fields);
          (match List.assoc_opt "sources" fields with
          | Some (`List sources) ->
              assert_bool "map sources include the compiled source path"
                (List.mem (`String source) sources)
          | _ -> assert_failure "map sources must be a JSON array")
      | _ -> assert_failure "source map root must be an object");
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
      Sys.readdir root
      |> Array.iter (fun name ->
             assert_bool ("unexpected publication residue: " ^ name)
               (not
                  (String.starts_with ~prefix:".karda-public-" name))))

let suite =
  "karda-public-compile-profile"
  >::: [
         "exact installed five-output profile" >:: test_exact_installed_profile;
         "invalid source is closed and artifact-free"
         >:: test_invalid_source_is_closed_and_artifact_free;
         "publication preflight preserves existing artifacts"
         >:: test_preflight_preserves_existing_artifacts;
       ]

let () = run_test_tt_main suite
