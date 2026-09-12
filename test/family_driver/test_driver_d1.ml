open OUnit2

module Core = Driver_d1_core_testable
module Profiles = Test_profiles
module Driver = Profiles.Driver

let counter = ref 0

let fresh_temp () =
  incr counter;
  (* Unix domain sockets on macOS reject paths longer than ~104 bytes.
     Dune's test TMPDIR is already that long, so Filename.temp_file would
     make bind(2) fail with ENAMETOOLONG. Keep the fixture under /tmp. *)
  let path =
    Filename.concat "/tmp"
      (Printf.sprintf "cd1-%d-%d" (Unix.getpid ()) !counter)
  in
  Unix.mkdir path 0o700;
  Unix.realpath path

let rec remove_tree path =
  match (Unix.lstat path).Unix.st_kind with
  | Unix.S_DIR ->
      let directory = Unix.opendir path in
      let names = Fun.protect ~finally:(fun () -> Unix.closedir directory) (fun () ->
          let rec loop accumulated =
            try
              let name = Unix.readdir directory in
              if name = "." || name = ".." then loop accumulated
              else loop (name :: accumulated)
            with End_of_file -> accumulated
          in loop []) in
      List.iter (fun name -> remove_tree (Filename.concat path name)) names;
      Unix.rmdir path
  | _ -> Unix.unlink path

let with_temp action =
  let root = fresh_temp () in
  Fun.protect ~finally:(fun () -> if Sys.file_exists root then remove_tree root) (fun () -> action root)

let mkdir path = Unix.mkdir path 0o700

let write ?(mode=0o600) path value =
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out channel) (fun () -> output_string channel value);
  Unix.chmod path mode

let manifest records =
  let tokens = "cabol.family.driver-manifest" :: "1" :: string_of_int (List.length records)
               :: List.concat records in
  String.concat "\000" tokens ^ "\000"

let discover id basis path suffix = ["discover-root"; id; basis; path; suffix]
let input id basis path = ["input-root"; id; basis; path]
let case id class_name root path = ["case"; id; class_name; root; path]
let route id case_id profile = ["route"; id; case_id; profile]
let file_binding route_id slot root path = ["file-binding"; route_id; slot; root; path]
let arg_binding route_id slot ordinal value =
  ["arg-binding"; route_id; slot; string_of_int ordinal; value]

type fixture = {
  root : string;
  discover : string;
  inputs : string;
  artifacts : string;
  bin : string;
  manifest_path : string;
}

let fixture root =
  let make leaf = let path = Filename.concat root leaf in mkdir path; path in
  let discover = make "discover" and inputs = make "inputs"
  and artifacts = make "artifacts" and bin = make "bin" in
  let tool = Filename.concat bin "tool" in
  write ~mode:0o700 tool "#!/bin/sh\nexit 0\n";
  { root; discover; inputs; artifacts; bin; manifest_path=Filename.concat root "manifest.bin" }

let prepare ?hooks fixture records =
  write fixture.manifest_path (manifest records);
  let path_value = "bin" in
  Driver.prepare_internal ?hooks ~cwd:fixture.root ~path_value
    ~manifest_path:"manifest.bin" ~artifact_parent:"artifacts" ()

let assert_error_at expected_code expected_location = function
  | Ok _ -> assert_failure ("expected error " ^ expected_code)
  | Error value ->
      assert_equal ~printer:Fun.id expected_code (Driver.error_code value);
      assert_equal ~printer:Fun.id expected_location (Driver.error_location value)

let basic_records source =
  [ discover "sources" "cwd-relative" "discover" ".pascard";
    case "c1" "positive" "sources" source;
    route "r1" "c1" "test.compile" ]

let test_core_seam_exists _ = assert_equal (1024 * 1024) Core.max_raw_size

let test_recursive_positive_and_release _ = with_temp @@ fun root ->
  let fixture = fixture root in
  mkdir (Filename.concat fixture.discover "nested");
  let source = Filename.concat fixture.discover "nested/ok.pascard" in
  write source "program";
  match prepare fixture (basic_records "nested/ok.pascard") with
  | Error value -> assert_failure (Driver.error_code value ^ ": " ^ Driver.error_message value)
  | Ok plan ->
      let entries = Driver.entries plan in
      assert_equal 1 (List.length entries);
      let entry = List.hd entries in
      assert_equal "sources:nested/ok.pascard" (Driver.entry_logical_source entry);
      let argv = Driver.entry_argv entry in
      let route_root = Filename.concat (Driver.artifact_root plan) "r1" in
      assert_equal ~printer:(String.concat "\n")
        [Filename.concat fixture.bin "tool"; "contract"; "compile";
         "--validator"; "Vesting"; "--source"; source; "--out";
         "contract.uplc"; "--map";
         "contract.uplc.map"]
        (Array.to_list argv);
      assert_equal route_root (Driver.entry_cwd entry);
      let mode = (Unix.lstat (Driver.artifact_root plan)).Unix.st_perm land 0o777 in
      assert_equal ~printer:(Printf.sprintf "%o") 0o700 mode;
      (match Driver.revalidate plan with Ok () -> () | Error value -> assert_failure (Driver.error_message value));
      let root_path = Driver.artifact_root plan in
      (match Driver.release_unstarted plan with Ok () -> () | Error value -> assert_failure (Driver.error_message value));
      assert_bool "released root removed" (not (Sys.file_exists root_path))

let test_defensive_argv _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  match prepare fixture (basic_records "ok.pascard") with
  | Error value -> assert_failure (Driver.error_message value)
  | Ok plan ->
      let first = List.hd (Driver.entries plan) in
      let argv = Driver.entry_argv first in
      argv.(1) <- "forged";
      let again = List.hd (Driver.entries plan) |> Driver.entry_argv in
      assert_equal "contract" again.(1);
      ignore (Driver.release_unstarted plan)

let test_distinct_roots _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  let first = prepare fixture (basic_records "ok.pascard") in
  let second = prepare fixture (basic_records "ok.pascard") in
  match first, second with
  | Ok left, Ok right ->
      assert_bool "unique roots" (Driver.artifact_root left <> Driver.artifact_root right);
      let a = List.hd (Driver.entries left) and b = List.hd (Driver.entries right) in
      assert_equal (Driver.entry_argv a) (Driver.entry_argv b);
      assert_bool "distinct accepted cwd" (Driver.entry_cwd a <> Driver.entry_cwd b);
      assert_bool "distinct absolute owned outputs" (Driver.entry_outputs a <> Driver.entry_outputs b);
      Array.iter (fun (_, path) ->
          assert_equal (Driver.entry_cwd a) (Filename.dirname path);
          assert_bool "owned path remains absolute" (not (Filename.is_relative path)))
        (Driver.entry_outputs a);
      ignore (Driver.release_unstarted left); ignore (Driver.release_unstarted right)
  | _ -> assert_failure "two valid preparations must pass"

let test_unlisted_source _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  write (Filename.concat fixture.discover "extra.pascard") "program";
  assert_error_at "unlisted-matching-source" "sources" (prepare fixture (basic_records "ok.pascard"))

let test_symlink_anywhere _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  Unix.symlink "ok.pascard" (Filename.concat fixture.discover "note.txt");
  assert_error_at "symlink-in-discovery" "note.txt"
    (prepare fixture (basic_records "ok.pascard"))

let test_same_length_mutation _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let source = Filename.concat fixture.discover "ok.pascard" in
  write source "aaaa";
  let hooks = { Core.no_hooks with before_revalidate=(fun () -> write source "bbbb") } in
  match prepare ~hooks fixture (basic_records "ok.pascard") with
  | Error value -> assert_failure (Driver.error_message value)
  | Ok plan ->
      assert_error_at "bound-file-changed" "sources:ok.pascard" (Driver.revalidate plan);
      let artifact_root = Driver.artifact_root plan in
      (match Driver.release_unstarted plan with
       | Ok () -> () | Error value -> assert_failure (Driver.error_message value));
      assert_bool "stale input does not block safe release"
        (not (Sys.file_exists artifact_root))

let test_release_refuses_content _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  match prepare fixture (basic_records "ok.pascard") with
  | Error value -> assert_failure (Driver.error_message value)
  | Ok plan ->
      let route_dir = Filename.concat (Driver.artifact_root plan) "r1" in
      write (Filename.concat route_dir "unexpected") "sentinel";
      assert_error_at "artifact-route-unexpected-content" route_dir
        (Driver.release_unstarted plan);
      assert_bool "root preserved" (Sys.file_exists (Driver.artifact_root plan))

let test_native_file_binding _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "auth.clog") "rule";
  let input_path = Filename.concat fixture.inputs "context.data" in
  write input_path "context";
  let records =
    [ input "inputs" "cwd-relative" "inputs";
      discover "sources" "cwd-relative" "discover" ".clog";
      case "c1" "positive" "sources" "auth.clog";
      route "r1" "c1" "test.native";
      file_binding "r1" "fixture" "inputs" "context.data" ] in
  match prepare fixture records with
  | Error value -> assert_failure (Driver.error_code value ^ ": " ^ Driver.error_message value)
  | Ok plan ->
      let argv = List.hd (Driver.entries plan) |> Driver.entry_argv in
      assert_equal ~printer:(String.concat "\n")
        [Filename.concat fixture.bin "tool"; "--native"; "bounded-auth";
         "eval"; Filename.concat fixture.discover "auth.clog"; "--fixture";
         input_path]
        (Array.to_list argv);
      ignore (Driver.release_unstarted plan)

let test_argument_ordinals _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.abas") "program";
  let records =
    [ discover "sources" "cwd-relative" "discover" ".abas";
      case "c1" "positive" "sources" "ok.abas";
      route "r1" "c1" "test.arguments";
      arg_binding "r1" "arguments" 0 "alpha";
      arg_binding "r1" "arguments" 1 "beta" ] in
  match prepare fixture records with
  | Error value -> assert_failure (Driver.error_code value ^ ": " ^ Driver.error_message value)
  | Ok plan ->
      let argv = List.hd (Driver.entries plan) |> Driver.entry_argv in
      assert_equal ~printer:(String.concat "\n")
        [Filename.concat fixture.bin "tool"; "program"; "check";
         Filename.concat fixture.discover "ok.abas"; "--argument";
         "alpha"; "beta"]
        (Array.to_list argv);
      ignore (Driver.release_unstarted plan)

let test_public_production_registry_unknown_profile _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  let records =
    [ discover "sources" "absolute" fixture.discover ".pascard";
      case "c1" "positive" "sources" "ok.pascard";
      route "r1" "c1" "test.compile" ] in
  write fixture.manifest_path (manifest records);
  assert_equal 40 (Cabol_family_evidence.Route_authority.count ());
  let before = Sys.readdir fixture.artifacts |> Array.to_list in
  let result = Cabol_family_driver.Driver_d1.prepare
      ~manifest_path:fixture.manifest_path ~artifact_parent:fixture.artifacts in
  (match result with
   | Ok _ -> assert_failure "production authority accepted an unknown route"
   | Error value ->
       assert_equal ~printer:Fun.id "unknown-accepted-profile"
         (Cabol_family_driver.Driver_d1.error_code value);
       assert_equal ~printer:Fun.id "r1: test.compile"
         (Cabol_family_driver.Driver_d1.error_message value));
  assert_equal before (Sys.readdir fixture.artifacts |> Array.to_list)

let parse raw = Core.parse_manifest (module Profiles.Authority) ~cwd:"/tmp/cabol-d1" (Bytes.of_string raw)

let test_manifest_lexical_errors _ =
  assert_error_at "empty-manifest" "$" (parse "");
  assert_error_at "missing-terminal-nul" "$" (parse "cabol.family.driver-manifest\0001\0000");
  assert_error_at "double-terminal-nul" "$" (parse "cabol.family.driver-manifest\0001\0000\000\000");
  assert_error_at "unsupported-version" "token[1]" (parse "cabol.family.driver-manifest\0002\0000\000");
  assert_error_at "noncanonical-record-count" "token[2]" (parse "cabol.family.driver-manifest\0001\00000\000");
  assert_error_at "record-count-mismatch" "$" (parse "cabol.family.driver-manifest\0001\0001\000")

let test_manifest_encoding_bounds _ =
  assert_error_at "manifest-too-large" "$"
    (parse (String.make (Core.max_raw_size + 1) '\000'));
  assert_error_at "token-too-large" "token[3]"
    (parse ("cabol.family.driver-manifest\0001\0000\000" ^
            String.make (Core.max_token_size + 1) 'x' ^ "\000"));
  assert_error_at "invalid-utf8" "token[3]"
    (parse "cabol.family.driver-manifest\0001\0000\000\255\000");
  assert_error_at "byte-order-mark" "token[0]"
    (parse "\239\187\191cabol.family.driver-manifest\0001\0000\000")

let test_manifest_structure_errors _ =
  assert_error_at "invalid-magic" "token[0]" (parse "wrong\0001\0000\000");
  assert_error_at "trailing-token" "record[0]"
    (parse "cabol.family.driver-manifest\0001\0000\000extra\000");
  assert_error_at "unknown-record-tag" "record[0]"
    (parse (manifest [["executable"; "tool"]]));
  assert_error_at "wrong-record-arity" "record[0]"
    (parse "cabol.family.driver-manifest\0001\0001\000discover-root\000only\000");
  assert_error_at "unknown-case-class" "record[1].class"
    (parse (manifest [discover "sources" "cwd-relative" "sources" ".pascard";
                      case "c1" "maybe" "sources" "x.pascard"]));
  assert_error_at "unknown-path-basis" "record[0].basis"
    (parse (manifest [discover "sources" "manifest-relative" "sources" ".pascard"]));
  assert_error_at "invalid-route-profile-id" "record[2]"
    (parse (manifest [discover "sources" "cwd-relative" "sources" ".pascard";
                      case "c1" "positive" "sources" "x.pascard";
                      route "r1" "c1" "bad profile"]));
  assert_error_at "unknown-record-tag" "record[0]"
    (parse (manifest [["receipt"; "forbidden"]]))

let test_manifest_duplicate_and_order_errors _ =
  assert_error_at "duplicate-root" "record[1]"
    (parse (manifest [discover "sources" "cwd-relative" "a" ".pascard";
                      discover "sources" "cwd-relative" "b" ".pascard"]));
  assert_error_at "duplicate-case" "record[2]"
    (parse (manifest [discover "sources" "cwd-relative" "a" ".pascard";
                      case "c1" "positive" "sources" "a.pascard";
                      case "c1" "negative" "sources" "b.pascard"]));
  assert_error_at "duplicate-route" "record[3]"
    (parse (manifest [discover "sources" "cwd-relative" "a" ".pascard";
                      case "c1" "positive" "sources" "a.pascard";
                      route "r1" "c1" "test.compile";
                      route "r1" "c1" "test.compile"]));
  assert_error_at "duplicate-binding" "record[4]"
    (parse (manifest [discover "sources" "cwd-relative" "a" ".abas";
                      case "c1" "positive" "sources" "a.abas";
                      route "r1" "c1" "test.arguments";
                      arg_binding "r1" "arguments" 0 "one";
                      arg_binding "r1" "arguments" 0 "two"]));
  assert_error_at "noncanonical-record-order" "record[1]"
    (parse (manifest [discover "z" "cwd-relative" "z" ".pascard";
                      discover "a" "cwd-relative" "a" ".pascard"]));
  assert_error_at "noncanonical-record-order" "record[2]"
    (parse (manifest [discover "sources" "cwd-relative" "a" ".pascard";
                      case "c2" "positive" "sources" "b.pascard";
                      case "c1" "positive" "sources" "a.pascard"]));
  assert_error_at "noncanonical-record-order" "record[3]"
    (parse (manifest [discover "sources" "cwd-relative" "a" ".pascard";
                      case "c1" "positive" "sources" "a.pascard";
                      route "r2" "c1" "test.compile";
                      route "r1" "c1" "test.compile"]));
  assert_error_at "noncanonical-record-order" "record[4]"
    (parse (manifest [discover "sources" "cwd-relative" "a" ".abas";
                      case "c1" "positive" "sources" "a.abas";
                      route "r1" "c1" "test.arguments";
                      arg_binding "r1" "arguments" 1 "two";
                      arg_binding "r1" "arguments" 0 "one"]));
  assert_error_at "noncanonical-ordinal" "record[3]"
    (parse (manifest [discover "sources" "cwd-relative" "a" ".abas";
                      case "c1" "positive" "sources" "a.abas";
                      route "r1" "c1" "test.arguments";
                      ["arg-binding"; "r1"; "arguments"; "01"; "one"]]))

let padded prefix width index = prefix ^ Printf.sprintf "%0*d" width index

let test_manifest_record_caps _ =
  assert_error_at "record-count-too-large" "token[2]"
    (parse (Printf.sprintf "cabol.family.driver-manifest\0001\000%d\000"
              (Core.max_roots + Core.max_cases + Core.max_routes + Core.max_bindings + 1)));
  let roots = List.init (Core.max_roots + 1) (fun index ->
      let id = padded "r" 3 index in discover id "cwd-relative" id ".pascard") in
  assert_error_at "too-many-roots" "record[64]" (parse (manifest roots));
  let cases = discover "sources" "cwd-relative" "sources" ".pascard"
              :: List.init (Core.max_cases + 1) (fun index ->
                   case (padded "c" 5 index) "positive" "sources"
                     (padded "s" 5 index ^ ".pascard")) in
  assert_error_at "too-many-cases" "record[4097]" (parse (manifest cases));
  let route_prefix =
    [discover "sources" "cwd-relative" "sources" ".pascard";
     case "c1" "positive" "sources" "x.pascard"] in
  let routes = route_prefix @ List.init (Core.max_routes + 1) (fun index ->
      route (padded "r" 5 index) "c1" "test.compile") in
  assert_error_at "too-many-routes" "record[4098]" (parse (manifest routes));
  let binding_prefix =
    [discover "sources" "cwd-relative" "sources" ".abas";
     case "c1" "positive" "sources" "x.abas";
     route "r1" "c1" "test.arguments"] in
  let bindings = binding_prefix @ List.init (Core.max_bindings + 1) (fun index ->
      arg_binding "r1" "arguments" index "x") in
  assert_error_at "too-many-bindings" "record[16387]" (parse (manifest bindings))

let test_manifest_reference_errors _ =
  assert_error_at "unknown-root" "record[0]"
    (parse (manifest [case "c1" "positive" "missing" "x.pascard"]));
  assert_error_at "unknown-case" "record[0]"
    (parse (manifest [route "r1" "missing" "test.compile"]));
  assert_error_at "unknown-route" "record[0]"
    (parse (manifest [["arg-binding"; "r1"; "arguments"; "0"; "x"]]));
  assert_error_at "file-binding-not-input-root" "record[3]"
    (parse (manifest [discover "sources" "cwd-relative" "sources" ".clog";
                      case "c1" "positive" "sources" "x.clog";
                      route "r1" "c1" "test.native";
                      file_binding "r1" "fixture" "sources" "x.clog"]))

let test_path_spelling_errors _ =
  let bad_root path = parse (manifest [discover "sources" "cwd-relative" path ".pascard"]) in
  List.iter (fun path -> assert_error_at "path-basis-mismatch" "record[0].path" (bad_root path))
    ["/absolute"; "."; ".."; "a/../b"; "a//b"; "a/./b"; "a/"];
  assert_error_at "path-basis-mismatch" "record[0].path"
    (parse (manifest [discover "sources" "absolute" "relative" ".pascard"]));
  let bad_child path =
    parse (manifest [discover "sources" "cwd-relative" "sources" ".pascard";
                     case "c1" "positive" "sources" path]) in
  List.iter (fun path -> assert_error_at "invalid-relative-path" "record[1]" (bad_child path))
    ["/x.pascard"; "."; "../x.pascard"; "a//x.pascard";
     "a/./x.pascard"; "a/../x.pascard"; "a/"];
  assert_error_at "invalid-source-suffix" "record[0]"
    (parse (manifest [discover "sources" "cwd-relative" "sources" "..pascard"]));
  assert_error_at "case-source-suffix-mismatch" "record[1]"
    (parse (manifest [discover "sources" "cwd-relative" "sources" ".pascard";
                      case "c1" "positive" "sources" "wrong.abas"]))

let test_positive_case_classes_and_names _ = with_temp @@ fun root ->
  let fixture = fixture root in
  List.iter (fun directory -> mkdir (Filename.concat fixture.discover directory))
    ["left"; "right"];
  List.iter (fun path -> write (Filename.concat fixture.discover path) "program")
    ["left/dup.pascard"; "right/dup.pascard"; "space name.pascard";
     "literal\\name.pascard"];
  let records =
    [discover "sources" "cwd-relative" "discover" ".pascard";
     case "c1" "positive" "sources" "left/dup.pascard";
     case "c2" "negative" "sources" "right/dup.pascard";
     case "c3" "invalid" "sources" "literal\\name.pascard";
     case "c4" "positive" "sources" "space name.pascard";
     route "r1" "c1" "test.compile";
     route "r2" "c1" "test.compile";
     route "r3" "c2" "test.compile";
     route "r4" "c3" "test.compile";
     route "r5" "c4" "test.compile"] in
  match prepare fixture records with
  | Error value -> assert_failure (Driver.error_code value ^ ": " ^ Driver.error_message value)
  | Ok plan ->
      assert_equal 5 (List.length (Driver.entries plan));
      assert_equal [`Positive; `Positive; `Negative; `Invalid; `Positive]
        (List.map Driver.entry_case_class (Driver.entries plan));
      ignore (Driver.release_unstarted plan)

let test_flagship_argv_shape _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.karda") "program";
  let records =
    [discover "sources" "cwd-relative" "discover" ".karda";
     case "c1" "positive" "sources" "ok.karda";
     route "r1" "c1" "test.flagship"] in
  match prepare fixture records with
  | Error value -> assert_failure (Driver.error_message value)
  | Ok plan ->
      let argv = List.hd (Driver.entries plan) |> Driver.entry_argv in
      assert_equal ~printer:(String.concat "\n")
        [Filename.concat fixture.bin "tool"; "compile"; "--flagship"; "fc03";
         Filename.concat fixture.discover "ok.karda"; "-o";
         "flagship.uplc"]
        (Array.to_list argv);
      ignore (Driver.release_unstarted plan)

let test_duplicate_case_source _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  assert_error_at "duplicate-case-source" "sources" (prepare fixture
    [discover "sources" "cwd-relative" "discover" ".pascard";
     case "c1" "positive" "sources" "ok.pascard";
     case "c2" "negative" "sources" "ok.pascard"])

let test_discover_root_alias _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  assert_error_at "overlapping-discover-roots" "a" (prepare fixture
    [discover "a" "absolute" fixture.discover ".pascard";
     discover "b" "cwd-relative" "discover" ".pascard";
     case "c1" "positive" "a" "ok.pascard"])

let test_input_file_alias _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "auth.clog") "rule";
  let first = Filename.concat fixture.inputs "a.data" in
  let second = Filename.concat fixture.inputs "b.data" in
  write first "context"; Unix.link first second;
  assert_error_at "bound-file-alias" "inputs:b.data" (prepare fixture
    [input "inputs" "cwd-relative" "inputs";
     discover "sources" "cwd-relative" "discover" ".clog";
     case "c1" "positive" "sources" "auth.clog";
     route "r1" "c1" "test.native";
     route "r2" "c1" "test.native";
     file_binding "r1" "fixture" "inputs" "a.data";
     file_binding "r2" "fixture" "inputs" "b.data"])

let test_discovery_special_nodes _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let fifo = Filename.concat fixture.discover "pipe.pascard" in
  Unix.mkfifo fifo 0o600;
  assert_error_at "matching-source-not-regular" "pipe.pascard"
    (prepare fixture (basic_records "pipe.pascard"))

let test_root_and_file_symlinks _ =
  with_temp (fun root ->
      let fixture = fixture root in
      write (Filename.concat fixture.discover "ok.pascard") "program";
      Unix.symlink "discover" (Filename.concat root "discover-link");
      assert_error_at "symlink-path" "sources" (prepare fixture
        [discover "sources" "cwd-relative" "discover-link" ".pascard";
         case "c1" "positive" "sources" "ok.pascard";
         route "r1" "c1" "test.compile"]));
  with_temp (fun root ->
      let fixture = fixture root in
      write (Filename.concat fixture.discover "ok.pascard") "program";
      Unix.symlink "missing" (Filename.concat fixture.discover "broken.txt");
      assert_error_at "symlink-in-discovery" "broken.txt"
        (prepare fixture (basic_records "ok.pascard")))

let test_binding_errors _ =
  let native_mutation code location bindings = with_temp @@ fun root ->
    let fixture = fixture root in
    write (Filename.concat fixture.discover "auth.clog") "rule";
    write (Filename.concat fixture.inputs "context.data") "context";
    let prefix =
      [input "inputs" "cwd-relative" "inputs";
       discover "sources" "cwd-relative" "discover" ".clog";
       case "c1" "positive" "sources" "auth.clog";
       route "r1" "c1" "test.native"] in
    assert_error_at code location (prepare fixture (prefix @ bindings))
  in
  native_mutation "binding-cardinality" "r1.fixture" [];
  native_mutation "unknown-slot" "r1"
    [file_binding "r1" "fixture" "inputs" "context.data";
     file_binding "r1" "zzz" "inputs" "context.data"];
  native_mutation "unexpected-binding" "r1.fixture"
    [file_binding "r1" "fixture" "inputs" "context.data";
     arg_binding "r1" "fixture" 1 "context.data"];
  with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "args.abas") "program";
  assert_error_at "binding-cardinality" "r1.arguments" (prepare fixture
    [discover "sources" "cwd-relative" "discover" ".abas";
     case "c1" "positive" "sources" "args.abas";
     route "r1" "c1" "test.arguments";
     arg_binding "r1" "arguments" 0 "one";
     arg_binding "r1" "arguments" 2 "three"])

let test_profile_contract_errors _ =
  let mutation code profile = with_temp @@ fun root ->
    let fixture = fixture root in
    write (Filename.concat fixture.discover "ok.pascard") "program";
    assert_error_at code "r1" (prepare fixture
      [discover "sources" "cwd-relative" "discover" ".pascard";
       case "c1" "positive" "sources" "ok.pascard";
       route "r1" "c1" profile])
  in
  mutation "duplicate-output-destination" "test.collision";
  mutation "invalid-profile-slot-contract" "test.bad-contract";
  mutation "invalid-profile-slot-id" "test.bad-slot-id";
  mutation "invalid-profile-cardinality" "test.bad-cardinality";
  mutation "invalid-profile-cardinality" "test.zero-cardinality";
  mutation "invalid-output-leaf" "test.bad-leaf";
  mutation "invalid-profile-slot-contract" "test.bad-output-kind";
  mutation "invalid-profile-digest" "test.bad-digest";
  mutation "nul-argv-token" "test.bad-argv-nul";
  mutation "duplicate-profile-slot" "test.duplicate-slot"

let test_suffix_and_case_capability _ =
  with_temp (fun root ->
      let fixture = fixture root in
      write (Filename.concat fixture.discover "ok.pascard") "program";
      assert_error_at "source-suffix-mismatch" "r1" (prepare fixture
        [discover "sources" "cwd-relative" "discover" ".pascard";
         case "c1" "positive" "sources" "ok.pascard";
         route "r1" "c1" "test.flagship"]));
  with_temp (fun root ->
      let fixture = fixture root in
      write (Filename.concat fixture.discover "bad.abas") "program";
      assert_error_at "case-class-not-capable" "r1" (prepare fixture
        [discover "sources" "cwd-relative" "discover" ".abas";
         case "c1" "negative" "sources" "bad.abas";
         route "r1" "c1" "test.arguments"]))

let test_path_executable_policy _ =
  let mutation code path_value change_tool = with_temp @@ fun root ->
    let fixture = fixture root in
    write (Filename.concat fixture.discover "ok.pascard") "program";
    write fixture.manifest_path (manifest (basic_records "ok.pascard"));
    change_tool fixture;
    assert_error_at code "PATH" (Driver.prepare_internal ~cwd:fixture.root
      ~path_value ~manifest_path:"manifest.bin" ~artifact_parent:"artifacts" ())
  in
  mutation "empty-path-entry" "bin:" (fun _ -> ());
  mutation "invalid-path-entry" "bin/../bin" (fun _ -> ());
  mutation "executable-not-found" "bin" (fun fixture ->
      Unix.chmod (Filename.concat fixture.bin "tool") 0o600)

let test_path_first_match_and_capture _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let second_bin = Filename.concat root "bin2" in mkdir second_bin;
  write ~mode:0o700 (Filename.concat second_bin "tool") "#!/bin/sh\nexit 0\n";
  write (Filename.concat fixture.discover "ok.pascard") "program";
  write fixture.manifest_path (manifest (basic_records "ok.pascard"));
  match Driver.prepare_internal ~cwd:fixture.root ~path_value:"bin:bin2"
          ~manifest_path:"manifest.bin" ~artifact_parent:"artifacts" () with
  | Error value -> assert_failure (Driver.error_message value)
  | Ok plan ->
      let argv = List.hd (Driver.entries plan) |> Driver.entry_argv in
      assert_equal (Filename.concat fixture.bin "tool") argv.(0);
      Unix.rename (Filename.concat fixture.bin "tool")
        (Filename.concat fixture.bin "tool-moved");
      assert_equal (Filename.concat fixture.bin "tool")
        ((List.hd (Driver.entries plan) |> Driver.entry_argv).(0));
      ignore (Driver.release_unstarted plan)

let test_stale_manifest_before_return _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  let hooks = { Core.no_hooks with after_snapshot=(fun () ->
      write fixture.manifest_path (manifest (basic_records "ok.pascard") ^ "x")) } in
  assert_error_at "manifest-changed" "manifest" (prepare ~hooks fixture (basic_records "ok.pascard"))

let test_stale_source_before_return _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let source = Filename.concat fixture.discover "ok.pascard" in
  write source "aaaa";
  let old = Unix.stat source in
  let hooks = { Core.no_hooks with after_snapshot=(fun () ->
      write source "bbbb"; Unix.utimes source old.st_atime old.st_mtime) } in
  assert_error_at "bound-file-changed" "sources:ok.pascard" (prepare ~hooks fixture (basic_records "ok.pascard"))

let test_inventory_change_before_return _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  let hooks = { Core.no_hooks with after_snapshot=(fun () ->
      write (Filename.concat fixture.discover "added.pascard") "program") } in
  assert_error_at "source-inventory-changed" "sources" (prepare ~hooks fixture (basic_records "ok.pascard"))

let test_artifact_parent_boundaries _ =
  let setup action = with_temp @@ fun root ->
    let fixture = fixture root in
    write (Filename.concat fixture.discover "ok.pascard") "program";
    write fixture.manifest_path (manifest (basic_records "ok.pascard"));
    action fixture
  in
  setup (fun fixture ->
      mkdir (Filename.concat fixture.discover "nested-artifacts");
      assert_error_at "artifact-parent-overlap" "artifact-parent" (Driver.prepare_internal ~cwd:fixture.root
        ~path_value:"bin" ~manifest_path:"manifest.bin"
        ~artifact_parent:"discover/nested-artifacts" ()));
  setup (fun fixture ->
      Unix.symlink "artifacts" (Filename.concat fixture.root "artifact-link");
      assert_error_at "symlink-path" "artifact-parent"
        (Driver.prepare_internal ~cwd:fixture.root ~path_value:"bin"
           ~manifest_path:"manifest.bin" ~artifact_parent:"artifact-link" ()));
  setup (fun fixture ->
      assert_error_at "path-lstat-failed" "artifact-parent" (Driver.prepare_internal ~cwd:fixture.root
        ~path_value:"bin" ~manifest_path:"manifest.bin" ~artifact_parent:"missing" ()))

let test_artifact_layout_mutations _ =
  let mutation action = with_temp @@ fun root ->
    let fixture = fixture root in
    write (Filename.concat fixture.discover "ok.pascard") "program";
    let reserved = ref None in
    let hooks = { Core.no_hooks with after_reserve=(fun artifact_root ->
        reserved := Some artifact_root; action artifact_root) } in
    let result = prepare ~hooks fixture (basic_records "ok.pascard") in
    let location = Option.get !reserved in
    assert_error_at "artifact-cleanup-residue" location result
  in
  mutation (fun artifact_root ->
      write (Filename.concat artifact_root "unexpected") "sentinel");
  mutation (fun artifact_root -> Unix.chmod artifact_root 0o755)

let test_bad_root_mode_is_cleaned _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  let reserved = ref None in
  let hooks = { Core.no_hooks with after_root_create=(fun artifact_root ->
      reserved := Some artifact_root; Unix.chmod artifact_root 0o500) } in
  assert_error_at "artifact-root-identity" "artifact-root"
    (prepare ~hooks fixture (basic_records "ok.pascard"));
  let artifact_root = Option.get !reserved in
  assert_bool "bad-mode created root was removed" (not (Sys.file_exists artifact_root))

let test_absolute_paths _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let source = Filename.concat fixture.discover "ok.pascard" in
  write source "program";
  let records =
    [discover "sources" "absolute" fixture.discover ".pascard";
     case "c1" "positive" "sources" "ok.pascard";
     route "r1" "c1" "test.compile"] in
  write fixture.manifest_path (manifest records);
  match Driver.prepare_internal ~cwd:fixture.root ~path_value:fixture.bin
          ~manifest_path:fixture.manifest_path ~artifact_parent:fixture.artifacts () with
  | Error value -> assert_failure (Driver.error_message value)
  | Ok plan ->
      let entry = List.hd (Driver.entries plan) in
      assert_equal "sources:ok.pascard" (Driver.entry_logical_source entry);
      assert_equal source (Driver.entry_argv entry).(6);
      ignore (Driver.release_unstarted plan)

let test_manifest_and_input_symlinks _ =
  with_temp (fun root ->
      let fixture = fixture root in
      write (Filename.concat fixture.discover "ok.pascard") "program";
      write fixture.manifest_path (manifest (basic_records "ok.pascard"));
      Unix.symlink "manifest.bin" (Filename.concat root "manifest-link.bin");
      assert_error_at "symlink-path" "manifest"
        (Driver.prepare_internal ~cwd:fixture.root ~path_value:"bin"
           ~manifest_path:"manifest-link.bin" ~artifact_parent:"artifacts" ()));
  with_temp (fun root ->
      let fixture = fixture root in
      write (Filename.concat fixture.discover "auth.clog") "rule";
      write (Filename.concat fixture.inputs "real.data") "context";
      Unix.symlink "real.data" (Filename.concat fixture.inputs "link.data");
      assert_error_at "symlink-path" "inputs:link.data" (prepare fixture
        [input "inputs" "cwd-relative" "inputs";
         discover "sources" "cwd-relative" "discover" ".clog";
         case "c1" "positive" "sources" "auth.clog";
         route "r1" "c1" "test.native";
         file_binding "r1" "fixture" "inputs" "link.data"]))

let test_missing_and_matching_directory _ =
  with_temp (fun root ->
      let fixture = fixture root in
      assert_error_at "missing-listed-source" "sources"
        (prepare fixture (basic_records "missing.pascard")));
  with_temp (fun root ->
      let fixture = fixture root in
      mkdir (Filename.concat fixture.discover "directory.pascard");
      assert_error_at "matching-source-not-regular" "directory.pascard"
        (prepare fixture (basic_records "directory.pascard")))

let prepared_basic fixture =
  write (Filename.concat fixture.discover "ok.pascard") "program";
  prepare fixture (basic_records "ok.pascard")

let test_revalidation_inventory_mutations _ =
  let mutation expected location action = with_temp @@ fun root ->
    let fixture = fixture root in
    match prepared_basic fixture with
    | Error value -> assert_failure (Driver.error_message value)
    | Ok plan ->
        action fixture;
        assert_error_at expected location (Driver.revalidate plan)
  in
  mutation "source-inventory-changed" "sources" (fun fixture ->
      write (Filename.concat fixture.discover "added.pascard") "program");
  mutation "bound-file-changed" "sources:ok.pascard" (fun fixture ->
      Unix.unlink (Filename.concat fixture.discover "ok.pascard"));
  mutation "bound-file-changed" "sources:ok.pascard" (fun fixture ->
      Unix.rename (Filename.concat fixture.discover "ok.pascard")
        (Filename.concat fixture.discover "renamed.pascard"))

let test_revalidation_artifact_mutations _ =
  let mutation expected location action = with_temp @@ fun root ->
    let fixture = fixture root in
    match prepared_basic fixture with
    | Error value -> assert_failure (Driver.error_message value)
    | Ok plan ->
        action plan;
        assert_error_at expected (location plan) (Driver.revalidate plan)
  in
  mutation "artifact-route-replaced"
    (fun plan -> Filename.concat (Driver.artifact_root plan) "r1") (fun plan ->
      Unix.chmod (Filename.concat (Driver.artifact_root plan) "r1") 0o755);
  mutation "artifact-root-unexpected-content" (fun _ -> "artifact-root") (fun plan ->
      write (Filename.concat (Driver.artifact_root plan) "unexpected") "sentinel");
  mutation "artifact-root-replaced" (fun _ -> "artifact-root") (fun plan ->
      let path = Driver.artifact_root plan in
      let moved = path ^ ".moved" in
      Unix.rename path moved;
      Unix.mkdir path 0o700;
      Unix.mkdir (Filename.concat path "r1") 0o700)

let test_reservation_collision_and_route_failure _ =
  with_temp (fun root ->
      let fixture = fixture root in
      write (Filename.concat fixture.discover "ok.pascard") "program";
      let nonce = String.make 32 'c' in
      let sentinel = Filename.concat fixture.artifacts ("cabol-family-" ^ nonce) in
      mkdir sentinel; write (Filename.concat sentinel "keep") "sentinel";
      let hooks = { Core.no_hooks with reservation_nonce=(fun _ -> Some nonce) } in
      assert_error_at "artifact-root-collision" "artifact-parent"
        (prepare ~hooks fixture (basic_records "ok.pascard"));
      assert_bool "collision sentinel preserved"
        (Sys.file_exists (Filename.concat sentinel "keep")));
  with_temp (fun root ->
      let fixture = fixture root in
      write (Filename.concat fixture.discover "ok.pascard") "program";
      let reserved = ref None in
      let hooks = { Core.no_hooks with before_route_create=(fun artifact_root route_id ->
          reserved := Some artifact_root;
          write (Filename.concat artifact_root route_id) "block") } in
      let result = prepare ~hooks fixture (basic_records "ok.pascard") in
      assert_error_at "artifact-cleanup-residue" (Option.get !reserved) result)

let test_artifact_parent_non_directory_and_unwritable _ =
  with_temp (fun root ->
      let fixture = fixture root in
      write (Filename.concat fixture.discover "ok.pascard") "program";
      write fixture.manifest_path (manifest (basic_records "ok.pascard"));
      let file_parent = Filename.concat root "file-parent" in
      write file_parent "not a directory";
      assert_error_at "root-not-directory" "artifact-parent"
        (Driver.prepare_internal ~cwd:fixture.root ~path_value:"bin"
           ~manifest_path:"manifest.bin" ~artifact_parent:"file-parent" ()));
  with_temp (fun root ->
      let fixture = fixture root in
      write (Filename.concat fixture.discover "ok.pascard") "program";
      write fixture.manifest_path (manifest (basic_records "ok.pascard"));
      Unix.chmod fixture.artifacts 0o500;
      Fun.protect ~finally:(fun () -> Unix.chmod fixture.artifacts 0o700) (fun () ->
          assert_error_at "artifact-parent-unwritable" "artifact-parent"
            (Driver.prepare_internal ~cwd:fixture.root ~path_value:"bin"
               ~manifest_path:"manifest.bin" ~artifact_parent:"artifacts" ())))

let test_empty_entry_paths _ =
  with_temp (fun root ->
      let fixture = fixture root in
      assert_error_at "invalid-manifest-path" "manifest"
        (Driver.prepare_internal ~cwd:fixture.root ~path_value:"bin"
           ~manifest_path:"" ~artifact_parent:"artifacts" ()));
  with_temp (fun root ->
      let fixture = fixture root in
      assert_error_at "invalid-artifact-parent" "artifact-parent"
        (Driver.prepare_internal ~cwd:fixture.root ~path_value:"bin"
           ~manifest_path:"manifest.bin" ~artifact_parent:"" ()))

let test_discovery_depth_bound _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let current = ref fixture.discover in
  for index = 1 to Core.max_path_depth + 1 do
    let next = Filename.concat !current (Printf.sprintf "d%02d" index) in
    mkdir next; current := next
  done;
  let location = List.init (Core.max_path_depth + 1)
      (fun index -> Printf.sprintf "d%02d" (index + 1))
    |> String.concat "/" in
  assert_error_at "path-too-deep" location (prepare fixture
    [discover "sources" "cwd-relative" "discover" ".pascard"])

let test_bound_snapshot_mutations _ =
  let basic_mutation expected location action = with_temp @@ fun root ->
    let fixture = fixture root in
    match prepared_basic fixture with
    | Error value -> assert_failure (Driver.error_message value)
    | Ok plan ->
        action fixture;
        assert_error_at expected location (Driver.revalidate plan)
  in
  basic_mutation "bound-file-changed" "sources:ok.pascard" (fun fixture ->
      Unix.chmod (Filename.concat fixture.discover "ok.pascard") 0o640);
  basic_mutation "bound-file-changed" "sources:ok.pascard" (fun fixture ->
      Unix.link (Filename.concat fixture.discover "ok.pascard")
        (Filename.concat fixture.discover "hardlink.txt"));
  basic_mutation "manifest-changed" "manifest" (fun fixture ->
      write fixture.manifest_path (manifest (basic_records "ok.pascard") ^ "x"));
  with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "auth.clog") "rule";
  let input_path = Filename.concat fixture.inputs "context.data" in
  write input_path "aaaa";
  let records =
    [input "inputs" "cwd-relative" "inputs";
     discover "sources" "cwd-relative" "discover" ".clog";
     case "c1" "positive" "sources" "auth.clog";
     route "r1" "c1" "test.native";
     file_binding "r1" "fixture" "inputs" "context.data"] in
  match prepare fixture records with
  | Error value -> assert_failure (Driver.error_message value)
  | Ok plan ->
      write input_path "bbbb";
      assert_error_at "bound-file-changed" "inputs:context.data"
        (Driver.revalidate plan)

let test_matching_socket_and_source_symlink _ =
  with_temp (fun root ->
      let fixture = fixture root in
      write (Filename.concat fixture.discover "real.txt") "program";
      Unix.symlink "real.txt" (Filename.concat fixture.discover "linked.pascard");
      assert_error_at "symlink-in-discovery" "linked.pascard"
        (prepare fixture (basic_records "linked.pascard")));
  with_temp (fun root ->
      let fixture = fixture root in
      let socket = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
      Fun.protect ~finally:(fun () -> Unix.close socket) (fun () ->
          Unix.bind socket
            (Unix.ADDR_UNIX (Filename.concat fixture.discover "node.pascard"));
          assert_error_at "matching-source-not-regular" "node.pascard"
            (prepare fixture (basic_records "node.pascard"))))

let test_missing_and_nonregular_executable _ =
  let check setup = with_temp @@ fun root ->
    let fixture = fixture root in
    write (Filename.concat fixture.discover "ok.pascard") "program";
    write fixture.manifest_path (manifest (basic_records "ok.pascard"));
    Unix.unlink (Filename.concat fixture.bin "tool");
    setup fixture;
    assert_error_at "executable-not-found" "PATH" (Driver.prepare_internal ~cwd:fixture.root
      ~path_value:"bin" ~manifest_path:"manifest.bin" ~artifact_parent:"artifacts" ())
  in
  check (fun _ -> ());
  check (fun fixture -> mkdir (Filename.concat fixture.bin "tool"))

let test_argument_cannot_change_fixed_tokens _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.abas") "program";
  let records =
    [discover "sources" "cwd-relative" "discover" ".abas";
     case "c1" "positive" "sources" "ok.abas";
     route "r1" "c1" "test.arguments";
     arg_binding "r1" "arguments" 0 "--flagship";
     arg_binding "r1" "arguments" 1 "compile"] in
  match prepare fixture records with
  | Error value -> assert_failure (Driver.error_message value)
  | Ok plan ->
      let argv = List.hd (Driver.entries plan) |> Driver.entry_argv in
      assert_equal ["program"; "check"; "--argument"] [argv.(1); argv.(2); argv.(4)];
      assert_equal ["--flagship"; "compile"] [argv.(5); argv.(6)];
      ignore (Driver.release_unstarted plan)

let test_forbidden_manifest_records _ =
  List.iter (fun tag ->
      assert_error_at "unknown-record-tag" "record[0]"
        (parse (manifest [[tag; "forbidden"]])))
    ["argv"; "executable"; "profile"; "profile-digest"; "evidence";
     "receipt"; "output-destination"; "expected-stdout"; "expected-stderr"]

let test_equivalent_inventory_from_two_cwds _ = with_temp @@ fun root ->
  let prepare_under leaf =
    let cwd = Filename.concat root leaf in
    mkdir cwd;
    let fixture = fixture cwd in
    write (Filename.concat fixture.discover "nested.pascard") "program";
    prepare fixture (basic_records "nested.pascard")
  in
  match prepare_under "left", prepare_under "right" with
  | Ok left, Ok right ->
      let logical plan = Driver.entries plan |> List.map Driver.entry_logical_source in
      assert_equal ~printer:(String.concat "\n") (logical left) (logical right);
      ignore (Driver.release_unstarted left);
      ignore (Driver.release_unstarted right)
  | Error value, _ | _, Error value -> assert_failure (Driver.error_message value)

let test_absolute_input_binding _ = with_temp @@ fun root ->
  let fixture = fixture root in
  let source = Filename.concat fixture.discover "auth.clog" in
  let input_path = Filename.concat fixture.inputs "context.data" in
  write source "rule";
  write input_path "context";
  let records =
    [input "inputs" "absolute" fixture.inputs;
     discover "sources" "absolute" fixture.discover ".clog";
     case "c1" "positive" "sources" "auth.clog";
     route "r1" "c1" "test.native";
     file_binding "r1" "fixture" "inputs" "context.data"] in
  write fixture.manifest_path (manifest records);
  match Driver.prepare_internal ~cwd:fixture.root ~path_value:fixture.bin
          ~manifest_path:fixture.manifest_path ~artifact_parent:fixture.artifacts () with
  | Error value -> assert_failure (Driver.error_message value)
  | Ok plan ->
      let argv = List.hd (Driver.entries plan) |> Driver.entry_argv in
      assert_equal source argv.(4);
      assert_equal input_path argv.(6);
      ignore (Driver.release_unstarted plan)

let test_executable_resolved_once_per_token _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  let resolutions = ref 0 in
  let hooks = { Core.no_hooks with after_executable_resolve=(fun token ->
      assert_equal "tool" token; incr resolutions) } in
  let records =
    [discover "sources" "cwd-relative" "discover" ".pascard";
     case "c1" "positive" "sources" "ok.pascard";
     route "r1" "c1" "test.compile";
     route "r2" "c1" "test.compile"] in
  match prepare ~hooks fixture records with
  | Error value -> assert_failure (Driver.error_message value)
  | Ok plan ->
      assert_equal 1 !resolutions;
      assert_equal 2 (List.length (Driver.entries plan));
      ignore (Driver.release_unstarted plan)

let test_unreadable_paths _ =
  with_temp (fun root ->
      let fixture = fixture root in
      write (Filename.concat fixture.discover "ok.pascard") "program";
      Unix.chmod fixture.discover 0o000;
      Fun.protect ~finally:(fun () -> Unix.chmod fixture.discover 0o700) (fun () ->
          assert_error_at "discovery-open-failed" "sources"
            (prepare fixture (basic_records "ok.pascard"))));
  with_temp (fun root ->
      let fixture = fixture root in
      let source = Filename.concat fixture.discover "ok.pascard" in
      write source "program";
      Unix.chmod source 0o000;
      assert_error_at "snapshot-open-failed" "sources:ok.pascard"
        (prepare fixture (basic_records "ok.pascard")));
  with_temp (fun root ->
      let fixture = fixture root in
      write (Filename.concat fixture.discover "auth.clog") "rule";
      let input_path = Filename.concat fixture.inputs "context.data" in
      write input_path "context";
      Unix.chmod input_path 0o000;
      assert_error_at "snapshot-open-failed" "inputs:context.data" (prepare fixture
        [input "inputs" "cwd-relative" "inputs";
         discover "sources" "cwd-relative" "discover" ".clog";
         case "c1" "positive" "sources" "auth.clog";
         route "r1" "c1" "test.native";
         file_binding "r1" "fixture" "inputs" "context.data"]))

let test_matching_device_node _ =
  let names = Sys.readdir "/dev" |> Array.to_list |> List.sort String.compare in
  let rec find_before_symlink = function
    | [] -> None
    | name :: rest ->
        let path = Filename.concat "/dev" name in
        let stats = Unix.lstat path in
        if stats.st_kind = Unix.S_LNK then None
        else if (stats.st_kind = Unix.S_CHR || stats.st_kind = Unix.S_BLK)
                && String.contains name '.' then
          let dot = String.index name '.' in
          Some (name, String.sub name dot (String.length name - dot))
        else find_before_symlink rest
  in
  match find_before_symlink names with
  | None -> assert_failure "no stable dotted device node exists before the first /dev symlink"
  | Some (name, suffix) ->
      let root =
        { Core.root_id=Core.Root_id "devices"; basis=Core.Absolute;
          logical_path="/dev"; physical_path="/dev";
          root_kind=Core.Discover suffix } in
      assert_error_at "matching-source-not-regular" name (Core.discover root)

let test_unexpected_artifact_symlink _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  let reserved = ref None in
  let hooks = { Core.no_hooks with after_reserve=(fun artifact_root ->
      reserved := Some artifact_root;
      Unix.symlink "missing" (Filename.concat artifact_root "unexpected-link")) } in
  let result = prepare ~hooks fixture (basic_records "ok.pascard") in
  assert_error_at "artifact-cleanup-residue" (Option.get !reserved) result

let test_no_legacy_artifact_path _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  match prepare fixture (basic_records "ok.pascard") with
  | Error value -> assert_failure (Driver.error_message value)
  | Ok plan ->
      let forbidden = "/tmp/_cabol_example.uplc" in
      let tokens = Driver.entries plan |> List.map Driver.entry_argv
                   |> List.map Array.to_list |> List.concat in
      assert_bool "legacy shared artifact path is absent"
        (not (List.mem forbidden tokens));
      ignore (Driver.release_unstarted plan)

let test_execution_views_are_authority_derived _ = with_temp @@ fun root ->
  let fixture = fixture root in
  write (Filename.concat fixture.discover "ok.pascard") "program";
  match prepare fixture (basic_records "ok.pascard") with
  | Error value -> assert_failure (Driver.error_message value)
  | Ok plan ->
      assert_equal fixture.root (Driver.invocation_directory plan);
      let entry = List.hd (Driver.entries plan) in
      let route_dir = Filename.concat (Driver.artifact_root plan) "r1" in
      assert_equal route_dir (Driver.entry_artifact_directory entry);
      assert_equal
        [ (Core.Uplc, Filename.concat route_dir "contract.uplc");
          (Core.Source_map, Filename.concat route_dir "contract.uplc.map") ]
        (Array.to_list (Driver.entry_outputs entry));
      assert_equal Core.Success (Driver.entry_classify_exit entry 0);
      assert_equal Core.Controlled_reject (Driver.entry_classify_exit entry 1);
      assert_equal Core.Evidence_error (Driver.entry_classify_exit entry 7);
      ignore (Driver.release_unstarted plan)

let suite =
  "driver-d1" >::: [
    "private core seam exists" >:: test_core_seam_exists;
    "recursive positive and release" >:: test_recursive_positive_and_release;
    "defensive argv" >:: test_defensive_argv;
    "distinct roots" >:: test_distinct_roots;
    "unlisted source" >:: test_unlisted_source;
    "symlink anywhere" >:: test_symlink_anywhere;
    "same-length mutation" >:: test_same_length_mutation;
    "release refuses content" >:: test_release_refuses_content;
    "native file binding" >:: test_native_file_binding;
    "argument ordinals" >:: test_argument_ordinals;
    "public production registry rejects unknown profile"
    >:: test_public_production_registry_unknown_profile;
    "manifest lexical errors" >:: test_manifest_lexical_errors;
    "manifest encoding bounds" >:: test_manifest_encoding_bounds;
    "manifest structure errors" >:: test_manifest_structure_errors;
    "manifest duplicates and order" >:: test_manifest_duplicate_and_order_errors;
    "manifest record caps" >:: test_manifest_record_caps;
    "manifest reference errors" >:: test_manifest_reference_errors;
    "path spelling errors" >:: test_path_spelling_errors;
    "positive classes and names" >:: test_positive_case_classes_and_names;
    "flagship argv shape" >:: test_flagship_argv_shape;
    "duplicate case source" >:: test_duplicate_case_source;
    "discover root alias" >:: test_discover_root_alias;
    "input file alias" >:: test_input_file_alias;
    "discovery special nodes" >:: test_discovery_special_nodes;
    "root and file symlinks" >:: test_root_and_file_symlinks;
    "binding errors" >:: test_binding_errors;
    "profile contract errors" >:: test_profile_contract_errors;
    "suffix and case capability" >:: test_suffix_and_case_capability;
    "PATH executable policy" >:: test_path_executable_policy;
    "PATH first match and capture" >:: test_path_first_match_and_capture;
    "stale manifest before return" >:: test_stale_manifest_before_return;
    "stale source before return" >:: test_stale_source_before_return;
    "inventory change before return" >:: test_inventory_change_before_return;
    "artifact parent boundaries" >:: test_artifact_parent_boundaries;
    "artifact layout mutations" >:: test_artifact_layout_mutations;
    "bad artifact root mode is cleaned" >:: test_bad_root_mode_is_cleaned;
    "absolute paths" >:: test_absolute_paths;
    "manifest and input symlinks" >:: test_manifest_and_input_symlinks;
    "missing source and matching directory" >:: test_missing_and_matching_directory;
    "revalidation inventory mutations" >:: test_revalidation_inventory_mutations;
    "revalidation artifact mutations" >:: test_revalidation_artifact_mutations;
    "reservation collision and route failure" >:: test_reservation_collision_and_route_failure;
    "artifact parent non-directory and unwritable" >:: test_artifact_parent_non_directory_and_unwritable;
    "empty entry paths" >:: test_empty_entry_paths;
    "discovery depth bound" >:: test_discovery_depth_bound;
    "bound snapshot mutations" >:: test_bound_snapshot_mutations;
    "matching socket and source symlink" >:: test_matching_socket_and_source_symlink;
    "missing and nonregular executable" >:: test_missing_and_nonregular_executable;
    "arguments cannot change fixed tokens" >:: test_argument_cannot_change_fixed_tokens;
    "forbidden manifest records" >:: test_forbidden_manifest_records;
    "equivalent inventory from two cwd values" >:: test_equivalent_inventory_from_two_cwds;
    "absolute input binding" >:: test_absolute_input_binding;
    "executable resolved once per token" >:: test_executable_resolved_once_per_token;
    "unreadable roots and files" >:: test_unreadable_paths;
    "matching device node" >:: test_matching_device_node;
    "unexpected artifact symlink" >:: test_unexpected_artifact_symlink;
    "no legacy artifact path" >:: test_no_legacy_artifact_path;
    "execution views are authority derived" >:: test_execution_views_are_authority_derived;
  ]

let () = run_test_tt_main suite
