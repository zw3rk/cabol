open OUnit2
module Output = Qualification_source_output
let read path = In_channel.with_open_bin path In_channel.input_all
let write path bytes = Out_channel.with_open_bin path (fun channel -> output_string channel bytes)
let sha = Cabol_common.Sha256.hex_string
let reject thunk = try thunk (); false with Invalid_argument _ | Unix.Unix_error _ | Sys_error _ -> true
let with_temp action =
  let path = Filename.temp_file "qualification-source-test-" ".tmp" in
  Sys.remove path; Unix.mkdir path 0o700;
  let rec remove path =
    if (Unix.lstat path).st_kind = Unix.S_DIR then (
      Array.iter (fun name -> remove (Filename.concat path name)) (Sys.readdir path);
      Unix.rmdir path)
    else Sys.remove path in
  Fun.protect ~finally:(fun () -> remove path) (fun () -> action (Unix.realpath path))

let test_policy_snapshot _ =
  with_temp @@ fun root ->
  let repo_root = Sys.getcwd () in
  let relative = "test-only.SPEC.md" in
  let policy = "explicit neutral policy-byte fixture\n" in
  let path = Filename.concat root relative in
  write path policy;
  let fields = ["schema", `String "cabol.family.unaccepted-document-preview/1";
      "status", `String "UNACCEPTED"; "observations_sha256", `String (String.make 64 '0');
      "proposed_rows", `List []; "r3_sha256", `String (sha (read
          (Filename.concat repo_root "src/family_evidence/cabol_family_evidence.ml")));
      "files", `List [`Assoc ["sha256", `String (sha policy);
          "path", `String relative; "bytes", `Int (String.length policy)]]] in
  let envelope = Filename.concat root "UNACCEPTED.json" in
  let store fields = write envelope (Yojson.Safe.to_string (`Assoc fields)) in
  store fields;
  assert_equal policy (Output.policy_bytes ~repo_root ~preview:(Some root) ~relative);
  write path (policy ^ "changed");
  assert_bool "changed snapshot bytes" (reject (fun () -> ignore
      (Output.policy_bytes ~repo_root ~preview:(Some root) ~relative)));
  write path policy;
  List.iter (fun altered -> store altered;
      assert_bool "missing or unknown snapshot fields" (reject (fun () -> ignore
          (Output.policy_bytes ~repo_root ~preview:(Some root) ~relative))))
    [List.remove_assoc "status" fields; ("extra", `Null) :: fields];
  store fields;
  let spec = "examples/family/contracts/FC00-always-accept/SPEC.md" in
  assert_equal (read (Filename.concat repo_root spec))
    (Output.policy_bytes ~repo_root ~preview:None ~relative:spec)

let test_exclusive_incomplete_output _ =
  with_temp @@ fun root ->
  let repo_root = Sys.getcwd () in
  let destination = Filename.concat root "new" in
  let output = Output.start ~policy_preview:None ~repo_root ~destination in
  assert_bool "existing destination" (reject (fun () -> ignore (Output.start ~policy_preview:None ~repo_root ~destination)));
  assert_bool "incomplete source set cannot finalize"
    (reject (fun () -> Output.finish output ~vectors:[] ~evidence:"neutral fixture"));
  assert_equal [] (Sys.readdir destination |> Array.to_list);
  Output.abort output;
  assert_bool "owned incomplete output removed" (not (Sys.file_exists destination));
  let sentinel = Filename.concat root "sentinel" in
  write sentinel "preserve";
  assert_bool "existing file" (reject (fun () -> ignore (Output.start ~policy_preview:None ~repo_root ~destination:sentinel)));
  assert_equal "preserve" (read sentinel);
  let alias = Filename.concat root "alias" in
  Unix.symlink root alias;
  assert_bool "symlink parent" (reject (fun () -> ignore
      (Output.start ~policy_preview:None ~repo_root ~destination:(Filename.concat alias "escape"))))

let test_preview_binding _ =
  with_temp @@ fun root ->
  let manifest = Filename.concat root "UNACCEPTED.json" in
  write manifest "explicit test-only manifest bytes";
  let output = Output.start ~repo_root:(Sys.getcwd ())
      ~destination:(Filename.concat root "sidecar") ~policy_preview:(Some root) in
  Fun.protect ~finally:(fun () -> Output.abort output) (fun () ->
      Output.verify_inputs output;
      write manifest "changed explicit test-only manifest bytes";
      assert_bool "manifest mutation cannot retain original binding"
        (reject (fun () -> Output.verify_inputs output)))

let test_generic_table _ =
  let vectors = List.init 12 (fun n -> "test-only-" ^ string_of_int n,
      Cabol_uplc.Uplc_ast.I (Z.of_int n)) in
  let rows = List.mapi (fun n (id, _) -> `Assoc ["key", `String ("generic/" ^ id);
      "input", `List [`String "i"; `Int n]]) vectors in
  Output.For_test.validate_generic ~vectors ~observations:rows;
  let wrong = `Assoc ["key", `String "generic/test-only-0"; "input", `List [`String "i"; `Int 99]] in
  List.iter (fun observations -> assert_bool "generic input table rejects replacement/missing/duplicate"
      (reject (fun () -> Output.For_test.validate_generic ~vectors ~observations)))
    [wrong :: List.tl rows; List.tl rows; List.hd rows :: rows];
  assert_bool "vector identity duplicate" (reject (fun () ->
      Output.For_test.validate_generic ~vectors:(List.hd vectors :: List.hd vectors :: List.tl (List.tl vectors)) ~observations:rows))

let () = run_test_tt_main ("private-source-output" >::: [
    "generic actual input table" >:: test_generic_table;
    "policy snapshot bytes" >:: test_policy_snapshot;
    "frozen manifest binding" >:: test_preview_binding;
    "exclusive incomplete output" >:: test_exclusive_incomplete_output])
