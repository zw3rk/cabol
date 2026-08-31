(** Installed CardaLog public compile-profile contract.

    The family driver invokes the installed executable with one exact argument
    profile. This CardaLog-owned test pins the five coherent outputs, the
    closed invalid-source diagnostic, and all-destination publication safety. *)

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

let source =
  Filename.concat project_root
    "examples/family/contracts/FC00-always-accept/cardalog/port.clog"

let read path = In_channel.with_open_bin path In_channel.input_all

let write path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents)

let contains ~needle haystack =
  let needle_length = String.length needle in
  let rec loop offset =
    offset + needle_length <= String.length haystack
    &&
    (String.sub haystack offset needle_length = needle || loop (offset + 1))
  in
  needle_length = 0 || loop 0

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

let run_compile ~source output =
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
        Unix.create_process installed_cli argv Unix.stdin stdout_descriptor
          stderr_descriptor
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

let assoc_string label name fields =
  match List.assoc_opt name fields with
  | Some (`String value) -> value
  | _ -> assert_failure (label ^ " needs string field " ^ name)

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
      assert_bool "pretty and compact are distinct renderings"
        (read output.pretty <> read output.compact);
      (match Yojson.Safe.from_file output.source_map with
      | `Assoc fields ->
          assert_equal ~msg:"source-map provenance"
            (Some (`List [ `String source ])) (List.assoc_opt "sources" fields);
          assert_bool "source-map mappings are nonempty"
            (assoc_string "source map" "mappings" fields <> "")
      | _ -> assert_failure "source-map root must be an object");
      let fingerprint = String.trim (read output.fingerprint) in
      assert_bool "fingerprint is nonempty" (fingerprint <> "");
      assert_equal ~msg:"fingerprint identifies the published pretty UPLC"
        (Digest.to_hex (Digest.string (read output.pretty))) fingerprint;
      match Yojson.Safe.from_file output.blueprint with
      | `Assoc fields ->
          assert_equal ~msg:"blueprint fingerprint"
            (Some (`String fingerprint))
            (List.assoc_opt "buildFingerprint" fields);
          assert_equal ~msg:"blueprint is native and non-stub"
            (Some (`Bool false)) (List.assoc_opt "cardalogStub" fields);
          (match List.assoc_opt "validators" fields with
          | Some (`List [ `Assoc validator ]) ->
              let compiled = assoc_string "validator" "compiledCode" validator in
              assert_bool "compiledCode is nonempty" (compiled <> "")
          | _ -> assert_failure "blueprint must contain one validator")
      | _ -> assert_failure "blueprint root must be an object")

let int_field name fields =
  match List.assoc_opt name fields with
  | Some (`Int value) -> value
  | _ -> assert_failure ("diagnostic span needs integer field " ^ name)

let test_invalid_source_is_exact_and_artifact_free _ =
  with_temp_dir "invalid" (fun root ->
      let output = outputs root in
      let invalid = Filename.concat root "invalid.clog" in
      write invalid (read source ^ "\n@@@\n");
      let result = run_compile ~source:invalid output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"invalid stdout" "" result.stdout;
      assert_bool "diagnostic is exactly one LF-terminated line"
        (String.ends_with ~suffix:"\n" result.stderr
        && String.split_on_char '\n' result.stderr |> List.length = 2);
      List.iter
        (fun path ->
          assert_bool ("invalid route did not publish " ^ path)
            (not (Sys.file_exists path)))
        (artifact_paths output);
      Array.iter
        (fun name ->
          assert_bool ("invalid route left publication residue " ^ name)
            (not (contains ~needle:".cardalog-stage-" name)
            && not (contains ~needle:".cardalog-backup-" name)))
        (Sys.readdir root);
      match Yojson.Safe.from_string result.stderr with
      | `Assoc fields ->
          assert_equal ~msg:"closed diagnostic keys"
            [ "code"; "schema"; "span" ]
            (List.map fst fields |> List.sort String.compare);
          assert_equal (Some (`String "cabol.family.diagnostic/v1"))
            (List.assoc_opt "schema" fields);
          assert_equal (Some (`String "CLOG-RESIDUAL-SC"))
            (List.assoc_opt "code" fields);
          (match List.assoc_opt "span" fields with
          | Some (`Assoc span) ->
              assert_equal ~msg:"closed span keys"
                [ "column_end"; "column_start"; "line_end"; "line_start" ]
                (List.map fst span |> List.sort String.compare);
              assert_equal (4, 1, 4, 1)
                ( int_field "line_start" span,
                  int_field "column_start" span,
                  int_field "line_end" span,
                  int_field "column_end" span )
          | _ -> assert_failure "diagnostic span must be an object")
      | _ -> assert_failure "family diagnostic root must be an object")

let test_publication_failure_preserves_all_destinations _ =
  with_temp_dir "atomic" (fun root ->
      let locked = Filename.concat root "locked" in
      Unix.mkdir locked 0o700;
      let output =
        { (outputs root) with blueprint = Filename.concat locked "out.blueprint" }
      in
      let sentinels =
        List.mapi
          (fun index path ->
            let contents = Printf.sprintf "old-artifact-%d\n" index in
            write path contents;
            (path, contents))
          (artifact_paths output)
      in
      Unix.chmod locked 0o500;
      let result =
        Fun.protect ~finally:(fun () -> Unix.chmod locked 0o700) (fun () ->
            run_compile ~source output)
      in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"failure stdout" "" result.stdout;
      List.iter
        (fun (path, contents) ->
          assert_equal ~msg:("preserved " ^ path) contents (read path))
        sentinels;
      Array.iter
        (fun name ->
          assert_bool ("unexpected publication residue: " ^ name)
            (not (contains ~needle:".cardalog-stage-" name)
            && not (contains ~needle:".cardalog-backup-" name)))
        (Sys.readdir root);
      assert_equal ~msg:"locked destination directory has no residue"
        [ "out.blueprint" ] (Sys.readdir locked |> Array.to_list))

let suite =
  "cardalog-public-compile-profile"
  >::: [
         "exact installed five-output profile" >:: test_exact_installed_profile;
         "invalid source is exact and artifact-free"
         >:: test_invalid_source_is_exact_and_artifact_free;
         "publication failure preserves all five destinations"
         >:: test_publication_failure_preserves_all_destinations;
       ]

let () = run_test_tt_main suite
