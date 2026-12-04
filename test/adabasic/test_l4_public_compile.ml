(** Installed AdaBasic L4 public compile-profile contract.

    The family driver invokes the installed executable with one exact argument
    profile.  This test keeps that public boundary owned by AdaBasic and pins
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
  Filename.concat project_root "_build/install/default/bin/adabasic"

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
             Hashtbl.replace paths (string "source id" id) (string "source path" path)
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
                    "AdaBasic" ->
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
               Some (policy ^ "/" ^ variant, Filename.concat project_root relative)
           | _ -> None)
  in
  assert_equal ~msg:"authoritative AdaBasic route count" 10 (List.length routes);
  routes

let source =
  match
    List.find_opt
      (fun (route, _path) -> String.equal route "FC00/always-accept")
      enrolled_sources
  with
  | Some (_route, path) -> path
  | None -> assert_failure "production census has no AdaBasic FC00 route"

let read path = In_channel.with_open_bin path In_channel.input_all

let write path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents)

let published_text text =
  if text = "" || text.[String.length text - 1] <> '\n' then text ^ "\n"
  else text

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
  let root = Filename.temp_file ("adabasic-public-" ^ label ^ "-") "" in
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
  assert_bool ("installed AdaBasic CLI missing: " ^ installed_cli)
    (Sys.file_exists installed_cli);
  let stdout_path = Filename.temp_file "adabasic-public" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-public" ".stderr" in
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

let rec assert_no_publication_residue root =
  Sys.readdir root
  |> Array.iter (fun name ->
         let path = Filename.concat root name in
         assert_bool ("unexpected publication residue: " ^ path)
           (not (String.starts_with ~prefix:".adabasic-contract-" name));
         if (Unix.lstat path).Unix.st_kind = Unix.S_DIR then
           assert_no_publication_residue path)

let assert_no_artifacts output =
  artifact_paths output
  |> List.sort_uniq String.compare
  |> List.iter (fun path ->
         assert_bool ("did not publish " ^ path) (not (Sys.file_exists path)))

let string_field label name fields =
  match List.assoc_opt name fields with
  | Some (`String value) -> value
  | _ -> assert_failure (label ^ " needs string field " ^ name)

let assert_coherent_outputs ~source output =
  List.iter2 assert_nonempty
    [ "pretty"; "compact"; "map"; "fingerprint"; "blueprint" ]
    (artifact_paths output);
  (match Yojson.Safe.from_file output.source_map with
  | `Assoc fields ->
      assert_equal ~msg:"source-map output identity" output.pretty
        (string_field "source map" "file" fields);
      assert_equal ~msg:"source-map provenance"
        (Some (`List [ `String source ])) (List.assoc_opt "sources" fields);
      assert_bool "source-map mappings are nonempty"
        (string_field "source map" "mappings" fields <> "");
      (match
         Cabol_backend.Source_map_v3_reader.validate_generated_text
           ~empty_policy:Cabol_backend.Source_map_v3_reader.Require_nonempty
           ~generated_text:(read output.pretty) (read output.source_map)
       with
       | Ok _ -> ()
       | Error error ->
           assert_failure
             ("source map does not match exact published UPLC: "
             ^ Cabol_backend.Source_map_v3_reader.error_to_string error))
  | _ -> assert_failure "source-map root must be an object");
  let fingerprint = String.trim (read output.fingerprint) in
  assert_bool "fingerprint is nonempty" (fingerprint <> "");
  match Yojson.Safe.from_file output.blueprint with
  | `Assoc fields ->
      assert_equal ~msg:"blueprint fingerprint"
        (Some (`String fingerprint)) (List.assoc_opt "buildFingerprint" fields);
      assert_equal ~msg:"blueprint is native and non-stub"
        (Some (`Bool false)) (List.assoc_opt "adabasicStub" fields);
      (match List.assoc_opt "validators" fields with
      | Some (`List [ `Assoc validator ]) ->
          assert_bool "compiledCode is nonempty"
            (string_field "validator" "compiledCode" validator <> "")
      | _ -> assert_failure "blueprint must contain one validator")
  | _ -> assert_failure "blueprint root must be an object"

let test_exact_installed_profile _ =
  with_temp_dir "positive" (fun root ->
      let output = outputs root in
      let result = run_compile ~source output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 0 result.status;
      assert_equal ~msg:"positive stdout" "" result.stdout;
      assert_equal ~msg:"positive stderr" "" result.stderr;
      assert_coherent_outputs ~source output)

let diagnostic_code_and_span stderr =
  match Yojson.Safe.from_string stderr with
  | `Assoc fields ->
      let code = string_field "diagnostic" "code" fields in
      let span =
        match List.assoc_opt "span" fields with
        | Some (`Assoc span) ->
            let integer name =
              match List.assoc_opt name span with
              | Some (`Int value) -> value
              | _ -> assert_failure ("diagnostic span needs " ^ name)
            in
            ( integer "line_start", integer "column_start",
              integer "line_end", integer "column_end" )
        | _ -> assert_failure "diagnostic needs a span"
      in
      (code, span)
  | _ -> assert_failure "diagnostic root must be an object"

let test_enrolled_routes_compile_canonically _ =
  with_temp_dir "routes" (fun root ->
      List.iteri
        (fun index (cell, route_source) ->
          let route_root = Filename.concat root (Printf.sprintf "%02d" index) in
          Unix.mkdir route_root 0o700;
          let output = outputs route_root in
          let result = run_compile ~source:route_source output in
          let message = cell ^ ": " ^ result.stderr in
          assert_equal ~msg:(cell ^ " stdout") "" result.stdout;
          assert_equal ~printer:string_of_int ~msg:message 0 result.status;
          assert_equal ~msg:(cell ^ " stderr") "" result.stderr;
          assert_coherent_outputs ~source:route_source output)
        enrolled_sources)

let invalid_owner _route = ("ABAS-E-UNSUPPORTED-CHAR", 2)

let test_all_enrolled_invalid_routes_are_owned _ =
  with_temp_dir "invalid-routes" (fun root ->
      List.iteri
        (fun index (route, enrolled_source) ->
          let route_root = Filename.concat root (Printf.sprintf "%02d" index) in
          Unix.mkdir route_root 0o700;
          let invalid = Filename.concat route_root "invalid.abas" in
          let original = read enrolled_source in
          write invalid (original ^ "\n@@@\n");
          let output = outputs route_root in
          let result = run_compile ~source:invalid output in
          assert_equal ~printer:string_of_int ~msg:(route ^ ": " ^ result.stderr)
            2 result.status;
          assert_equal ~msg:(route ^ " invalid stdout") "" result.stdout;
          assert_no_artifacts output;
          assert_bool (route ^ " diagnostic is one LF-terminated line")
            (String.ends_with ~suffix:"\n" result.stderr
            && List.length (String.split_on_char '\n' result.stderr) = 2);
          let expected_code, expected_column_end = invalid_owner route in
          let expected_line =
            2
            + String.fold_left
                (fun count character ->
                  if character = '\n' then count + 1 else count)
                0 original
          in
          match Yojson.Safe.from_string result.stderr with
          | `Assoc fields ->
              assert_equal ~msg:(route ^ " invalid code")
                (Some (`String expected_code)) (List.assoc_opt "code" fields);
              (match List.assoc_opt "span" fields with
              | Some (`Assoc span) ->
                  let integer name =
                    match List.assoc_opt name span with
                    | Some (`Int value) -> value
                    | _ -> assert_failure (route ^ " span needs " ^ name)
                  in
                  assert_equal ~msg:(route ^ " exact invalid span")
                    (expected_line, 1, expected_line, expected_column_end)
                    ( integer "line_start", integer "column_start",
                      integer "line_end", integer "column_end" )
              | _ -> assert_failure (route ^ " invalid diagnostic needs span"))
          | _ -> assert_failure (route ^ " invalid diagnostic must be JSON"))
        enrolled_sources)

let test_true_legacy_program_remains_retired _ =
  with_temp_dir "legacy-program" (fun root ->
      let legacy = Filename.concat root "legacy.abas" in
      write legacy "PROGRAM Legacy\nACCEPT\n";
      let output = outputs root in
      let result = run_compile ~source:legacy output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"legacy stdout" "" result.stdout;
      assert_no_artifacts output;
      assert_equal ~msg:"true PROGRAM has the located retirement diagnostic"
        ("ABAS-CLI-LEGACY-RETIRE", (1, 1, 1, 8))
        (diagnostic_code_and_span result.stderr))

let test_invalid_source_is_closed_and_artifact_free _ =
  with_temp_dir "invalid" (fun root ->
      let output = outputs root in
      let invalid = Filename.concat root "invalid.abas" in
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
          assert_equal (Some (`String "ABAS-E-UNSUPPORTED-CHAR"))
            (List.assoc_opt "code" fields)
          ; (match List.assoc_opt "span" fields with
            | Some (`Assoc span) ->
                let integer name =
                  match List.assoc_opt name span with
                  | Some (`Int value) -> value
                  | _ -> assert_failure ("invalid span needs " ^ name)
                in
                assert_equal ~msg:"exact invalid span" (8, 1, 8, 2)
                  ( integer "line_start", integer "column_start",
                    integer "line_end", integer "column_end" )
            | _ -> assert_failure "invalid diagnostic needs a span")
      | _ -> assert_failure "family diagnostic root must be an object")

let test_semantic_diagnostic_comes_from_compile_phase _ =
  with_temp_dir "semantic" (fun root ->
      let invalid = Filename.concat root "semantic.abas" in
      let source_text =
        String.concat "\n"
          [ "CONTRACT SemanticFailure"; "TARGET Cardano.PlutusV3";
            "VALIDATOR Port SPENDING"; "REQUIRE 1"; "ACCEPT";
            "END VALIDATOR"; "END CONTRACT"; "" ]
      in
      write invalid source_text;
      let public_outcome =
        Cabol_adabasic.Adabasic_canonical_cli.compile_source_for_output
          ~output_file:(Filename.concat root "api.uplc") ~filename:invalid
          source_text
      in
      (match public_outcome.Cabol_backend.Compile.diagnostics with
      | [ diagnostic ] ->
          assert_equal ~msg:"exact public outcome owns native checker code"
            "ABAS-E2208" diagnostic.Cabol_backend.Diagnostic.code;
          assert_equal ~msg:"exact public outcome keeps Typing ownership"
            Cabol_backend.Diagnostic.Typing diagnostic.origin
      | _ -> assert_failure "public API should return one typing diagnostic");
      let output = outputs root in
      let result = run_compile ~source:invalid output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"semantic stdout" "" result.stdout;
      assert_no_artifacts output;
      match Yojson.Safe.from_string result.stderr with
      | `Assoc fields ->
          assert_equal ~msg:"compile-owned semantic diagnostic"
            (Some (`String "ABAS-E2208")) (List.assoc_opt "code" fields);
          assert_equal ~msg:"native semantic span" ("ABAS-E2208", (4, 9, 4, 10))
            (diagnostic_code_and_span result.stderr)
      | _ -> assert_failure "semantic diagnostic root must be an object")

let test_lowering_diagnostic_comes_from_lowering_phase _ =
  with_temp_dir "lowering" (fun root ->
      let invalid = Filename.concat root "lowering.abas" in
      (* LD-A2 (lane 89 r2 B3; lane 99 item 3 closes DEBT-ABAS-LD-A2-RESIDUAL
         item 2): every context-free non-Spending shape the old pin could
         use is refused at check time now, so the lowering-owned pin uses
         a MINTING CONTEXT shape the general route declines (a signer leg
         never enrolls under MINTING): check refuses with the chain
         envelope and compile echoes it byte-identically, so the E2402
         refusal still carries code ABAS-LOWER at the validator span. *)
      write invalid
        (String.concat "\n"
           [ "CONTRACT LoweringFailure"; "TARGET Cardano.PlutusV3";
             "VALIDATOR Port MINTING"; "CONTEXT Ctx AS SCRIPTCONTEXT";
             "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\""
             ^ String.init 56 (fun i ->
                   if i mod 2 = 0 then 'a' else 'b')
             ^ "\"))";
             "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]);
      let output = outputs root in
      let result = run_compile ~source:invalid output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"lowering stdout" "" result.stdout;
      assert_no_artifacts output;
      match Yojson.Safe.from_string result.stderr with
      | `Assoc fields ->
          assert_equal ~msg:"lowering-owned diagnostic"
            (Some (`String "ABAS-LOWER")) (List.assoc_opt "code" fields)
      | _ -> assert_failure "lowering diagnostic root must be an object")

let test_source_output_aliases_preserve_source _ =
  with_temp_dir "source-aliases" (fun root ->
      named_artifact_paths (outputs root)
      |> List.iteri (fun index (name, _path) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let local_source = Filename.concat case_root "input.abas" in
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

let test_normalized_source_output_aliases_preserve_source _ =
  with_temp_dir "normalized-source-aliases" (fun root ->
      named_artifact_paths (outputs root)
      |> List.iteri (fun index (name, _path) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let local_source = Filename.concat case_root "input.abas" in
             let original = read source in
             write local_source original;
             let normalized_alias = Filename.concat case_root "./input.abas" in
             let output =
               with_artifact_path (outputs case_root) name normalized_alias
             in
             let result = run_compile ~source:local_source output in
             assert_equal ~printer:string_of_int
               ~msg:(name ^ " normalized source alias: " ^ result.stderr) 2
               result.status;
             assert_equal original (read local_source);
             named_artifact_paths output
             |> List.filter (fun (label, _path) -> not (String.equal label name))
             |> List.iter (fun (_label, path) ->
                    assert_bool ("normalized alias did not publish " ^ path)
                      (not (Sys.file_exists path)));
             assert_no_publication_residue case_root))

let test_inode_source_output_aliases_preserve_source _ =
  with_temp_dir "inode-source-aliases" (fun root ->
      named_artifact_paths (outputs root)
      |> List.iteri (fun index (name, _path) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let local_source = Filename.concat case_root "input.abas" in
             let inode_alias = Filename.concat case_root "source-hardlink" in
             let original = read source in
             write local_source original;
             Unix.link local_source inode_alias;
             let output = with_artifact_path (outputs case_root) name inode_alias in
             let result = run_compile ~source:local_source output in
             assert_equal ~printer:string_of_int
               ~msg:(name ^ " inode source alias: " ^ result.stderr) 2
               result.status;
             assert_equal original (read local_source);
             assert_equal original (read inode_alias);
             named_artifact_paths output
             |> List.filter (fun (label, _path) -> not (String.equal label name))
             |> List.iter (fun (_label, path) ->
                    assert_bool ("inode alias did not publish " ^ path)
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

let test_normalized_pairwise_output_aliases_publish_nothing _ =
  with_temp_dir "normalized-output-aliases" (fun root ->
      let names = named_artifact_paths (outputs root) |> List.map fst in
      unordered_pairs names
      |> List.iteri (fun index (first, second) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let shared = Filename.concat case_root "shared-output" in
             let normalized = Filename.concat case_root "./shared-output" in
             let output =
               outputs case_root |> fun value ->
               with_artifact_path value first shared |> fun value ->
               with_artifact_path value second normalized
             in
             let result = run_compile ~source output in
             assert_equal ~printer:string_of_int
               ~msg:(first ^ "/" ^ second ^ ": " ^ result.stderr) 2
               result.status;
             assert_no_artifacts output;
             assert_no_publication_residue case_root))

let test_inode_pairwise_output_aliases_preserve_sentinel _ =
  with_temp_dir "inode-output-aliases" (fun root ->
      let names = named_artifact_paths (outputs root) |> List.map fst in
      unordered_pairs names
      |> List.iteri (fun index (first, second) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let first_path = Filename.concat case_root "first-hardlink" in
             let second_path = Filename.concat case_root "second-hardlink" in
             let sentinel = "existing-output\n" in
             write first_path sentinel;
             Unix.link first_path second_path;
             let output =
               outputs case_root |> fun value ->
               with_artifact_path value first first_path |> fun value ->
               with_artifact_path value second second_path
             in
             let result = run_compile ~source output in
             assert_equal ~printer:string_of_int
               ~msg:(first ^ "/" ^ second ^ ": " ^ result.stderr) 2
               result.status;
             assert_equal sentinel (read first_path);
             assert_equal sentinel (read second_path);
             named_artifact_paths output
             |> List.filter (fun (label, _path) ->
                    not (String.equal label first || String.equal label second))
             |> List.iter (fun (_label, path) ->
                    assert_bool ("inode pair did not publish " ^ path)
                      (not (Sys.file_exists path)));
             assert_no_publication_residue case_root))

let environment_with_path path =
  Unix.environment () |> Array.to_list
  |> List.filter (fun entry -> not (String.starts_with ~prefix:"PATH=" entry))
  |> List.cons ("PATH=" ^ path) |> Array.of_list

let environment_with_fault fault =
  Unix.environment () |> Array.to_list
  |> List.filter (fun entry ->
         not
           (String.starts_with
              ~prefix:"ADABASIC_PUBLIC_PROFILE_TEST_FAULT=" entry))
  |> List.cons ("ADABASIC_PUBLIC_PROFILE_TEST_FAULT=" ^ fault)
  |> Array.of_list

let test_blueprint_pluc_output_is_contained _ =
  with_temp_dir "contained-pluc" (fun root ->
      let bin = Filename.concat root "bin" in
      Unix.mkdir bin 0o700;
      let fake_pluc = Filename.concat bin "pluc" in
      write fake_pluc
        "#!/bin/sh\nexec /bin/dd if=/dev/zero bs=1048576 count=5 2>/dev/null\n";
      Unix.chmod fake_pluc 0o700;
      let local_source = Filename.concat root "input.abas" in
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
      assert_bool "contained pluc failure names the tool phase"
        (contains ~needle:"blueprint tool phase" result.stderr);
      assert_bool "contained pluc failure retains the output-limit cause"
        (contains ~needle:"output limit" result.stderr);
      assert_equal ~msg:"contained pluc preserves source" original
        (read local_source);
      assert_no_artifacts output;
      assert_no_publication_residue root)

let test_blueprint_pluc_exit_retains_tool_cause _ =
  with_temp_dir "failed-pluc" (fun root ->
      let bin = Filename.concat root "bin" in
      Unix.mkdir bin 0o700;
      let fake_pluc = Filename.concat bin "pluc" in
      write fake_pluc "#!/bin/sh\nexit 7\n";
      Unix.chmod fake_pluc 0o700;
      let local_source = Filename.concat root "input.abas" in
      write local_source (read source);
      let output = outputs root in
      let result =
        run_compile ~environment:(environment_with_path bin)
          ~source:local_source output
      in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"failed pluc stdout" "" result.stdout;
      assert_bool "failed pluc names the tool phase"
        (contains ~needle:"blueprint tool phase" result.stderr);
      assert_bool "failed pluc retains its exit status"
        (contains ~needle:"exited 7" result.stderr);
      assert_no_artifacts output;
      assert_no_publication_residue root)

let test_missing_and_fabricated_maps_are_rejected _ =
  with_temp_dir "map-faults" (fun root ->
      let ambient_root = Filename.concat root "ambient" in
      Unix.mkdir ambient_root 0o700;
      let ambient_output = outputs ambient_root in
      let ambient =
        run_compile ~environment:(environment_with_fault "missing-map")
          ~source ambient_output
      in
      assert_equal ~printer:string_of_int
        ~msg:("installed compiler accepted ambient fault control: " ^ ambient.stderr)
        0 ambient.status;
      assert_equal "" ambient.stdout;
      assert_equal "" ambient.stderr;
      assert_coherent_outputs ~source ambient_output;
      [ ("missing-map", "no source map");
        ("fabricated-map", "fabricated source map") ]
      |> List.iteri (fun index (fault, cause) ->
             let case_root = Filename.concat root (string_of_int index) in
             Unix.mkdir case_root 0o700;
             let output = outputs case_root in
             let outcome =
               Cabol_adabasic.Adabasic_canonical_cli
               .compile_source_for_output ~output_file:output.pretty
                 ~filename:source (read source)
             in
             let artifacts =
               match outcome.Cabol_backend.Compile.artifacts with
               | Some artifacts -> artifacts
               | None -> assert_failure "map seam needs a valid artifact"
             in
             let faulted =
               Adabasic_public_profile_private.For_test.inject_map_fault fault
                 artifacts
             in
             (match
                Adabasic_public_profile_private.validate_public_source_map
                  ~source ~pretty:output.pretty faulted
              with
             | Ok _ -> assert_failure (fault ^ " was not rejected")
             | Error message ->
                 assert_bool (fault ^ " retains rejection cause: " ^ message)
                   (contains ~needle:cause message));
             assert_no_artifacts output;
             assert_no_publication_residue case_root))

let test_malformed_and_incoherent_blueprints_are_rejected _ =
  with_temp_dir "blueprint-faults" (fun root ->
      [ ("malformed-blueprint", "malformed blueprint");
        ("empty-compiled-code", "no compiled code");
        ("mismatched-fingerprint", "fingerprint mismatch");
        ("mismatched-compiled-code", "compiled code mismatch") ]
      |> List.iteri (fun index (fault, cause) ->
             let case_root = Filename.concat root (string_of_int index) in
             Unix.mkdir case_root 0o700;
             let output = outputs case_root in
             let outcome =
               Cabol_adabasic.Adabasic_canonical_cli
               .compile_source_for_output ~output_file:output.pretty
                 ~filename:source (read source)
             in
             let artifacts =
               match outcome.Cabol_backend.Compile.artifacts with
               | Some artifacts -> artifacts
               | None -> assert_failure "blueprint seam needs a valid artifact"
             in
             let expected_compiled_code =
               match
                 Cabol_adabasic.Adabasic.pluc_flat_encode artifacts.uplc_text
               with
               | Ok flat -> Cabol_common.Cip57.double_cbor_wrap_hex flat
               | Error message -> assert_failure message
             in
             let title = Filename.basename source in
             let blueprint =
               match Cabol_adabasic.Adabasic.blueprint_json ~title outcome with
               | Some blueprint -> blueprint
               | None -> assert_failure "blueprint seam needs a blueprint"
             in
             let faulted =
               Adabasic_public_profile_private.For_test.inject_blueprint_fault
                 fault blueprint
             in
             (match
                Adabasic_public_profile_private.validate_public_blueprint
                  ~expected_title:title
                  ~expected_fingerprint:artifacts.build_fingerprint
                  ~expected_compiled_code
                  ~expected_uplc_chars:(String.length artifacts.uplc_text)
                  faulted
              with
             | Ok () -> assert_failure (fault ^ " was not rejected")
             | Error message ->
                 assert_bool (fault ^ " retains rejection cause: " ^ message)
                   (contains ~needle:cause message));
             assert_no_artifacts output;
             assert_no_publication_residue case_root))

let route_source route =
  match List.assoc_opt route enrolled_sources with
  | Some path -> path
  | None -> assert_failure ("production census has no route " ^ route)

let compile_text root leaf text =
  let case_root = Filename.concat root leaf in
  Unix.mkdir case_root 0o700;
  let source_path = Filename.concat case_root (leaf ^ ".abas") in
  write source_path text;
  let output = outputs case_root in
  let result = run_compile ~source:source_path output in
  assert_equal ~printer:string_of_int ~msg:(leaf ^ ": " ^ result.stderr) 0
    result.status;
  assert_equal ~msg:(leaf ^ " stdout") "" result.stdout;
  assert_equal ~msg:(leaf ^ " stderr") "" result.stderr;
  assert_coherent_outputs ~source:source_path output;
  output

let test_source_mutation_changes_public_artifact _ =
  with_temp_dir "mutation" (fun root ->
      let original = read (route_source "FC05/vault-claim-cancel") in
      let mutated =
        replace_once ~needle:"TRANSACTION_SIGNED_BY(beneficiary)"
          ~replacement:"TRANSACTION_SIGNED_BY(custodian)" original
      in
      let baseline = compile_text root "baseline" original
      and changed = compile_text root "changed" mutated in
      assert_bool "semantic source mutation changes pretty UPLC"
        (read baseline.pretty <> read changed.pretty);
      assert_bool "semantic source mutation changes fingerprint"
        (read baseline.fingerprint <> read changed.fingerprint))

let test_filename_and_comment_invariance _ =
  with_temp_dir "invariance" (fun root ->
      let original = read source in
      let first = compile_text root "first-name" original
      and second = compile_text root "second-name" original
      and commented =
        compile_text root "commented" ("REM harmless public comment\n" ^ original)
      in
      List.iter
        (fun candidate ->
          assert_equal ~msg:"invariant pretty UPLC" (read first.pretty)
            (read candidate.pretty);
          assert_equal ~msg:"invariant compact UPLC" (read first.compact)
            (read candidate.compact);
          assert_equal ~msg:"invariant fingerprint" (read first.fingerprint)
            (read candidate.fingerprint))
        [ second; commented ])

let test_contract_name_invariance _ =
  with_temp_dir "contract-name" (fun root ->
      let original = read source in
      let renamed =
        replace_once ~needle:"CONTRACT FamilyAlwaysAccept"
          ~replacement:"CONTRACT RenamedAlwaysAccept" original
      in
      let baseline = compile_text root "baseline" original
      and candidate = compile_text root "renamed" renamed in
      assert_equal ~msg:"contract name preserves pretty UPLC"
        (read baseline.pretty) (read candidate.pretty);
      assert_equal ~msg:"contract name preserves compact UPLC"
        (read baseline.compact) (read candidate.compact);
      assert_equal ~msg:"contract name preserves fingerprint"
        (read baseline.fingerprint) (read candidate.fingerprint))

let test_files_match_one_public_api_outcome _ =
  with_temp_dir "public-api-outcome" (fun root ->
      let local_source = Filename.concat root "input.abas" in
      write local_source (read source);
      let output = outputs root in
      let outcome =
        Cabol_adabasic.Adabasic_canonical_cli.compile_source_for_output
          ~output_file:output.pretty ~filename:local_source (read local_source)
      in
      let artifacts =
        match outcome.Cabol_backend.Compile.artifacts with
        | Some artifacts
          when not
                 (Cabol_backend.Diagnostic.has_error outcome.diagnostics) ->
            artifacts
        | _ -> assert_failure "public API outcome did not compile"
      in
      let expected_blueprint =
        match
          Cabol_adabasic.Adabasic.blueprint_json
            ~title:(Filename.basename local_source) outcome
        with
        | Some blueprint -> blueprint
        | None -> assert_failure "public API outcome produced no blueprint"
      in
      let result = run_compile ~source:local_source output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 0 result.status;
      assert_equal "" result.stdout;
      assert_equal "" result.stderr;
      assert_equal ~msg:"pretty file is the API outcome"
        (published_text artifacts.uplc_text)
        (read output.pretty);
      assert_equal ~msg:"compact file is the API outcome"
        (Option.map published_text artifacts.uplc_compact_text)
        (Some (read output.compact));
      assert_equal ~msg:"map file is the API outcome"
        (Option.map published_text artifacts.source_map_v3)
        (Some (read output.source_map));
      assert_equal ~msg:"fingerprint file is the API outcome"
        artifacts.build_fingerprint (read output.fingerprint |> String.trim);
      assert_equal ~msg:"blueprint file is derived from the same API outcome"
        (published_text expected_blueprint) (read output.blueprint);
      let expected_compiled_code =
        match Cabol_adabasic.Adabasic.pluc_flat_encode artifacts.uplc_text with
        | Ok flat -> Cabol_common.Cip57.double_cbor_wrap_hex flat
        | Error message -> assert_failure message
      in
      (match Yojson.Safe.from_file output.blueprint with
      | `Assoc fields -> (
          match List.assoc_opt "validators" fields with
          | Some (`List [ `Assoc validator ]) ->
              assert_equal ~msg:"compiledCode is exact double-CBOR UPLC"
                expected_compiled_code
                (string_field "validator" "compiledCode" validator)
          | _ -> assert_failure "blueprint must contain one validator")
      | _ -> assert_failure "blueprint root must be an object"))

let test_symlink_source_and_output_identity _ =
  with_temp_dir "symlink-success" (fun root ->
      let real_source = Filename.concat root "real.abas" in
      let source_link = Filename.concat root "source-link.abas" in
      write real_source (read source);
      Unix.symlink real_source source_link;
      let real_outputs = Filename.concat root "real-outputs" in
      let output_link = Filename.concat root "output-link" in
      Unix.mkdir real_outputs 0o700;
      Unix.symlink real_outputs output_link;
      let output = outputs output_link in
      let result = run_compile ~source:source_link output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 0 result.status;
      assert_equal "" result.stdout;
      assert_equal "" result.stderr;
      assert_coherent_outputs ~source:source_link output)

let test_symlink_destination_aliases_publish_nothing _ =
  with_temp_dir "symlink-aliases" (fun root ->
      let local_source = Filename.concat root "input.abas" in
      let source_link = Filename.concat root "source-output-link" in
      let original = read source in
      write local_source original;
      Unix.symlink local_source source_link;
      let output = { (outputs root) with pretty = source_link } in
      let result = run_compile ~source:local_source output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal original (read local_source);
      [ output.compact; output.source_map; output.fingerprint; output.blueprint ]
      |> List.iter (fun path ->
             assert_bool ("did not publish " ^ path) (not (Sys.file_exists path)));
      let target = Filename.concat root "shared-target" in
      let first = Filename.concat root "first-link" in
      let second = Filename.concat root "second-link" in
      write target "old\n";
      Unix.symlink target first;
      Unix.symlink target second;
      let pair = { (outputs root) with pretty = first; compact = second } in
      let pair_result = run_compile ~source:local_source pair in
      assert_equal ~printer:string_of_int ~msg:pair_result.stderr 2
        pair_result.status;
      assert_equal "old\n" (read target);
      assert_no_publication_residue root)

let test_output_path_invariance _ =
  with_temp_dir "output-invariance" (fun root ->
      let local_source = Filename.concat root "input.abas" in
      write local_source (read source);
      let compile leaf =
        let output_root = Filename.concat root leaf in
        Unix.mkdir output_root 0o700;
        let output = outputs output_root in
        let result = run_compile ~source:local_source output in
        assert_equal ~printer:string_of_int ~msg:result.stderr 0 result.status;
        assert_equal "" result.stdout;
        assert_equal "" result.stderr;
        assert_coherent_outputs ~source:local_source output;
        output
      in
      let first = compile "first-output" and second = compile "second-output" in
      assert_equal ~msg:"output path preserves pretty UPLC" (read first.pretty)
        (read second.pretty);
      assert_equal ~msg:"output path preserves compact UPLC" (read first.compact)
        (read second.compact);
      assert_equal ~msg:"output path preserves fingerprint"
        (read first.fingerprint) (read second.fingerprint))

let test_unused_binding_invariance _ =
  with_temp_dir "unused-binding" (fun root ->
      let original = read source in
      let with_unused =
        replace_once ~needle:"VALIDATOR Port SPENDING\n"
          ~replacement:
            "VALIDATOR Port SPENDING\nPARAMETER Unused AS Integer\n"
          original
      in
      let baseline = compile_text root "baseline" original
      and unused = compile_text root "unused" with_unused in
      assert_equal ~msg:"unused binding preserves pretty UPLC"
        (read baseline.pretty) (read unused.pretty);
      assert_equal ~msg:"unused binding preserves compact UPLC"
        (read baseline.compact) (read unused.compact);
      assert_equal ~msg:"unused binding preserves fingerprint"
        (read baseline.fingerprint) (read unused.fingerprint))

let test_every_directory_destination_preserves_other_files _ =
  with_temp_dir "directory-destinations" (fun root ->
      named_artifact_paths (outputs root)
      |> List.iteri (fun index (directory_label, _path) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let output = outputs case_root in
             let sentinels =
               named_artifact_paths output
               |> List.filter_map (fun (label, path) ->
                      if String.equal label directory_label then (
                        Unix.mkdir path 0o700;
                        None)
                      else
                        let sentinel = "old-" ^ label ^ "\n" in
                        write path sentinel;
                        Some (path, sentinel))
             in
             let result = run_compile ~source output in
             assert_equal ~printer:string_of_int
               ~msg:(directory_label ^ ": " ^ result.stderr) 2 result.status;
             assert_equal ~msg:(directory_label ^ " stdout") "" result.stdout;
             List.iter
               (fun (path, sentinel) -> assert_equal sentinel (read path))
               sentinels;
             let directory_path =
               named_artifact_paths output |> List.assoc directory_label
             in
             assert_equal Unix.S_DIR (Unix.lstat directory_path).Unix.st_kind;
             assert_equal [] (Sys.readdir directory_path |> Array.to_list);
             assert_no_publication_residue case_root))

let test_unwritable_parent_preserves_every_destination _ =
  with_temp_dir "unwritable-parent" (fun root ->
      let locked = Filename.concat root "locked" in
      Unix.mkdir locked 0o700;
      let output =
        { (outputs root) with blueprint = Filename.concat locked "blueprint" }
      in
      let sentinels =
        [ output.pretty; output.compact; output.source_map; output.fingerprint ]
        |> List.mapi (fun index path ->
               let sentinel = Printf.sprintf "old-%d\n" index in
               write path sentinel;
               (path, sentinel))
      in
      Unix.chmod locked 0o500;
      if Unix.geteuid () = 0 then
        assert_failure "unwritable-parent test must not run as root";
      let result =
        Fun.protect ~finally:(fun () -> Unix.chmod locked 0o700) (fun () ->
            run_compile ~source output)
      in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"unwritable parent stdout" "" result.stdout;
      List.iter
        (fun (path, sentinel) -> assert_equal sentinel (read path))
        sentinels;
      assert_bool "unwritable destination remains absent"
        (not (Sys.file_exists output.blueprint));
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
      Sys.readdir root
      |> Array.iter (fun name ->
             assert_bool ("unexpected publication residue: " ^ name)
               (not
                  (String.starts_with ~prefix:".adabasic-contract-" name))))

let suite =
  "adabasic-public-compile-profile"
  >::: [
         "exact installed five-output profile" >:: test_exact_installed_profile;
         "enrolled routes compile through the canonical public profile"
         >:: test_enrolled_routes_compile_canonically;
         "all ten enrolled invalid routes are phase-owned"
         >:: test_all_enrolled_invalid_routes_are_owned;
         "true legacy PROGRAM remains retired"
         >:: test_true_legacy_program_remains_retired;
         "invalid source is closed and artifact-free"
         >:: test_invalid_source_is_closed_and_artifact_free;
         "semantic diagnostic comes from compile phase"
         >:: test_semantic_diagnostic_comes_from_compile_phase;
         "lowering diagnostic comes from lowering phase"
         >:: test_lowering_diagnostic_comes_from_lowering_phase;
         "all source-output aliases preserve source"
         >:: test_source_output_aliases_preserve_source;
         "normalized source-output aliases preserve source"
         >:: test_normalized_source_output_aliases_preserve_source;
         "inode source-output aliases preserve source"
         >:: test_inode_source_output_aliases_preserve_source;
         "all pairwise output aliases publish nothing"
         >:: test_pairwise_output_aliases_publish_nothing;
         "normalized pairwise output aliases publish nothing"
         >:: test_normalized_pairwise_output_aliases_publish_nothing;
         "inode pairwise output aliases preserve sentinels"
         >:: test_inode_pairwise_output_aliases_preserve_sentinel;
         "blueprint pluc output is contained"
         >:: test_blueprint_pluc_output_is_contained;
         "blueprint pluc exit retains tool cause"
         >:: test_blueprint_pluc_exit_retains_tool_cause;
         "missing and fabricated maps are rejected"
         >:: test_missing_and_fabricated_maps_are_rejected;
         "malformed and incoherent blueprints are rejected"
         >:: test_malformed_and_incoherent_blueprints_are_rejected;
         "source mutation changes the public artifact"
         >:: test_source_mutation_changes_public_artifact;
         "filename and comment changes preserve the public artifact"
         >:: test_filename_and_comment_invariance;
         "contract name changes preserve the public artifact"
         >:: test_contract_name_invariance;
         "five files match one public API outcome"
         >:: test_files_match_one_public_api_outcome;
         "symlink source and output identities are exact"
         >:: test_symlink_source_and_output_identity;
         "symlink destination aliases publish nothing"
         >:: test_symlink_destination_aliases_publish_nothing;
         "output path changes preserve the public artifact"
         >:: test_output_path_invariance;
         "unused binding preserves the public artifact"
         >:: test_unused_binding_invariance;
         "every directory destination preserves the other files"
         >:: test_every_directory_destination_preserves_other_files;
         "unwritable parent preserves every destination"
         >:: test_unwritable_parent_preserves_every_destination;
         "publication preflight preserves existing artifacts"
         >:: test_preflight_preserves_existing_artifacts;
       ]

let () = run_test_tt_main suite
