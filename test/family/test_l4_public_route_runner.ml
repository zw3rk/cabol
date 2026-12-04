open OUnit2

module Evidence = Cabol_family_evidence
module Runner = L4_public_route_runner
module D1 = Cabol_family_driver.Driver_d1

let rec find_repo_root directory =
  let marker = Filename.concat directory "test/family/family_contract_coverage.json" in
  if Sys.file_exists marker then Unix.realpath directory
  else
    let parent = Filename.dirname directory in
    if String.equal parent directory then
      assert_failure "cannot locate repository root"
    else find_repo_root parent

let repo_root = find_repo_root (Sys.getcwd ())
let coverage_path =
  Filename.concat repo_root "test/family/family_contract_coverage.json"

let read path = In_channel.with_open_bin path In_channel.input_all

let write ?(mode = 0o600) path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents);
  Unix.chmod path mode

let rec remove_tree path =
  match (Unix.lstat path).Unix.st_kind with
  | Unix.S_DIR ->
      let names = Sys.readdir path |> Array.to_list in
      List.iter (fun name -> remove_tree (Filename.concat path name)) names;
      Unix.rmdir path
  | _ -> Unix.unlink path

let with_temp action =
  let marker = Filename.temp_file "cabol-l4-route-runner-" ".tmp" in
  Sys.remove marker;
  Unix.mkdir marker 0o700;
  Fun.protect
    ~finally:(fun () -> if Sys.file_exists marker then remove_tree marker)
    (fun () -> action (Unix.realpath marker))

let get_ok = function
  | Ok value -> value
  | Error error ->
      assert_failure
        (Runner.error_code error ^ " at " ^ Runner.error_location error ^ ": "
       ^ Runner.error_message error)

let assert_error expected_code expected_location = function
  | Ok _ -> assert_failure ("expected " ^ expected_code)
  | Error error ->
      assert_equal ~printer:Fun.id expected_code (Runner.error_code error);
      assert_equal ~printer:Fun.id expected_location
        (Runner.error_location error)

let expected_routes =
  let languages =
    [ ("PasCard", "pascard"); ("AdaBasic", "adabasic");
      ("Karda", "karda"); ("CardaLog", "cardalog") ]
  in
  let cells =
    [ ("FC00", "always-accept");
      ("FC01", "claim");
      ("FC01", "port");
      ("FC01", "refund");
      ("FC02", "hello-owner");
      ("FC03", "multisig-threshold");
      ("FC04", "nft-mint-one-shot");
      ("FC05", "vault-claim-cancel");
      ("FC06", "htlc-hashlock");
      ("FC07", "gift-simple") ]
  in
  List.concat_map
    (fun (language, language_id) ->
      List.map
        (fun (policy, variant) ->
          let profile_id =
            Evidence.Family_production_registry.route_profile_id
              ~language_id ~cell_id:(String.lowercase_ascii policy) ~variant
          in
          (policy, language, variant, profile_id))
        cells)
    languages

let route_tuple route =
  (Runner.Route.policy route, Runner.Route.language route,
   Runner.Route.variant route, Runner.Route.route_profile_id route)

let test_loads_exact_authoritative_matrix _ =
  let loaded = Runner.load_file ~repo_root coverage_path |> get_ok in
  let routes = Runner.routes loaded in
  assert_equal 40 (List.length routes);
  assert_equal 40 (Evidence.Route_authority.count ());
  assert_equal ~printer:(fun values -> String.concat "\n" (List.map (fun (_, _, _, id) -> id) values))
    (List.sort compare expected_routes)
    (List.map route_tuple routes |> List.sort compare)

let test_binds_exact_compile_source_bytes _ =
  let routes = Runner.load_file ~repo_root coverage_path |> get_ok |> Runner.routes in
  List.iter
    (fun route ->
      let source = Runner.Route.compile_source route in
      let path = Filename.concat repo_root (Runner.Source.path source) in
      let bytes = Runner.Source.bytes source in
      assert_equal (read path) (Bytes.to_string bytes);
      assert_equal
        (Cabol_common.Sha256.hex_bytes bytes)
        (Runner.Source.sha256 source);
      let support_count = List.length (Runner.Route.support_sources route) in
      if Runner.Route.policy route = "FC05" then begin
        assert_equal "action-dispatch" (Runner.Source.role source);
        assert_equal 2 support_count
      end else if Runner.Route.policy route = "FC06" then begin
        assert_equal "action-dispatch" (Runner.Source.role source);
        assert_bool "FC06 support count" (support_count <= 2)
      end else
        assert_equal 0 support_count)
    routes

let replace_assoc key value fields =
  (key, value) :: List.remove_assoc key fields

let parse_coverage () = Yojson.Safe.from_string (read coverage_path)

(** Every census [source_rows] entry, including AdaBasic source-048 and
    CardaLog source-032, must match the checked-in file bytes and SHA-256.
    [Runner.load_file] only re-reads enrolled compile bindings, so this is
    the no-refresh-bypass pin for the full inventory. *)
let test_census_source_rows_match_tree_without_refresh _ =
  let loaded = Runner.load_file ~repo_root coverage_path |> get_ok in
  let enrolled =
    Runner.routes loaded
    |> List.map (fun route -> Runner.Route.compile_source route |> Runner.Source.id)
  in
  (* Lane 48r3: the Oct-15 CR-0002 renumber removed source-001 and
     shifted every later id down by one; the AdaBasic FC01 claim compile
     source was source-041 (adabasic/claim.abas, bound by the FC01/AdaBasic
     route), not source-040 (the FC01 CABOL.md reference row, which no
     route binds). The old id could never enroll.
     Lane 94 r25-r27: the CardaLog census re-pins added new CardaLog
     sources ahead of the FC01 rows, renumbering again: the AdaBasic FC01
     claim compile source is now source-048 (same file, same route), and
     source-041 is now the CardaLog voting_role census row (not a compile
     source). Re-pinned here with the renumber reason; the assertion still
     pins the AdaBasic claim as an enrolled compile source. *)
  assert_bool "AdaBasic source-048 is an enrolled compile source"
    (List.mem "source-048" enrolled);
  let json_int location = function
    | `Int value -> value
    | `Intlit text -> int_of_string text
    | _ -> assert_failure (location ^ ": expected an integer")
  in
  let seen = Hashtbl.create 64 in
  (match parse_coverage () with
   | `Assoc fields -> (
       match List.assoc "source_rows" fields with
       | `List rows ->
           List.iteri
             (fun index row ->
               let location = Printf.sprintf "$.source_rows[%d]" index in
               match row with
               | `List
                   (`String id :: `String path :: length_json :: `String digest
                    :: _) ->
                   Hashtbl.add seen id ();
                   let file = Filename.concat repo_root path in
                   let payload = read file in
                   assert_equal ~printer:string_of_int
                     ~msg:(id ^ " " ^ path ^ " census length")
                     (json_int (location ^ ".bytes") length_json)
                     (String.length payload);
                   assert_equal ~printer:Fun.id
                     ~msg:(id ^ " " ^ path ^ " census SHA-256") digest
                     (Cabol_common.Sha256.hex_string payload)
               | _ -> assert_failure (location ^ " source row shape"))
             rows
       | _ -> assert_failure "source_rows shape")
   | _ -> assert_failure "coverage root is not an object");
  List.iter
    (fun id ->
      assert_bool (id ^ " is present in source_rows") (Hashtbl.mem seen id))
    [ "source-032"; "source-048" ]

let mutate_root key mutate =
  match parse_coverage () with
  | `Assoc fields ->
      let original = List.assoc key fields in
      `Assoc (replace_assoc key (mutate original) fields)
      |> Yojson.Safe.to_string |> Bytes.of_string
  | _ -> assert_failure "coverage root is not an object"

let mutate_first_implementation mutate =
  mutate_root "implementation_rows" (function
    | `List (first :: rest) -> `List (mutate first :: rest)
    | _ -> assert_failure "implementation_rows shape")

let test_rejects_duplicate_json_key _ =
  let raw = read coverage_path in
  let duplicate =
    Bytes.of_string
      ("{\"schema\":{}," ^ String.sub raw 1 (String.length raw - 1))
  in
  assert_error "duplicate-key" "$.schema"
    (Runner.load_bytes ~repo_root duplicate)

let test_rejects_wrong_route_count_and_duplicate _ =
  let short =
    mutate_root "implementation_rows" (function
      | `List (_ :: rest) -> `List rest
      | _ -> assert_failure "implementation_rows shape")
  in
  assert_error "implementation-count" "$.implementation_rows"
    (Runner.load_bytes ~repo_root short);
  let duplicate =
    mutate_root "implementation_rows" (function
      | `List (first :: _ :: rest) -> `List (first :: first :: rest)
      | _ -> assert_failure "implementation_rows shape")
  in
  assert_error "duplicate-route" "$.implementation_rows[1]"
    (Runner.load_bytes ~repo_root duplicate)

let test_rejects_unknown_route_and_source _ =
  let unknown_route =
    mutate_first_implementation (function
      | `List [ policy; language; _variant; bindings; level; gate ] ->
          `List [ policy; language; `String "unknown"; bindings; level; gate ]
      | _ -> assert_failure "implementation row shape")
  in
  assert_error "unknown-route-profile" "$.implementation_rows[0]"
    (Runner.load_bytes ~repo_root unknown_route);
  let unknown_source =
    mutate_first_implementation (function
      | `List [ policy; language; variant; `List [ `List [ _id; role ] ];
                level; gate ] ->
          `List [ policy; language; variant;
                  `List [ `List [ `String "source-missing"; role ] ];
                  level; gate ]
      | _ -> assert_failure "implementation row shape")
  in
  assert_error "unknown-source" "$.implementation_rows[0].source_bindings[0]"
    (Runner.load_bytes ~repo_root unknown_source)

let test_rejects_ambiguous_entrypoint_and_bad_digest _ =
  let no_dispatch =
    mutate_root "implementation_rows" (function
      | `List rows ->
          `List
            (List.mapi
               (fun index row ->
                 if index <> 28 then row
                 else
                   match row with
                   | `List [ policy; language; variant; `List bindings; level; gate ] ->
                       let bindings =
                         List.map
                           (function
                             | `List [ id; `String "action-dispatch" ] ->
                                 `List [ id; `String "support" ]
                             | binding -> binding)
                           bindings
                       in
                       `List [ policy; language; variant; `List bindings; level; gate ]
                   | _ -> assert_failure "implementation row shape")
               rows)
      | _ -> assert_failure "implementation_rows shape")
  in
  assert_error "compile-source-role" "$.implementation_rows[28].source_bindings"
    (Runner.load_bytes ~repo_root no_dispatch);
  (* Lane 94 r25-r27: the digest-tamper target was source-038, the bound
     FC00 karda port compile source. The CardaLog census re-pins renumbered
     source-038 to the unbound CardaLog shared_signer_count census row, and
     the loader only re-reads bound compile sources (the full census is
     pinned by the census-rows test above), so tampering it no longer
     trips the loader. Re-pinned to source-048, the bound AdaBasic FC01
     claim compile source (same rejection, same location shape). *)
  let bad_digest =
    mutate_root "source_rows" (function
      | `List rows ->
          `List
            (List.map
               (function
                 | `List (`String "source-048" :: path :: length :: _digest :: rest) ->
                     `List
                       (`String "source-048" :: path :: length
                        :: `String (String.make 64 '0') :: rest)
                 | row -> row)
               rows)
      | _ -> assert_failure "source_rows shape")
  in
  assert_error "source-digest" "$.source_rows[source-048].sha256"
    (Runner.load_bytes ~repo_root bad_digest)

let with_fake_path root action =
  let bin = Filename.concat root "bin" in
  Unix.mkdir bin 0o700;
  List.iter
    (fun name ->
      write ~mode:0o700 (Filename.concat bin name) "#!/bin/sh\nexit 0\n")
    [ "pascard"; "adabasic"; "karda"; "cardalog" ];
  let prior = Option.value ~default:"" (Sys.getenv_opt "PATH") in
  Unix.putenv "PATH" (bin ^ ":" ^ prior);
  Fun.protect ~finally:(fun () -> Unix.putenv "PATH" prior) action

let get_d1 = function
  | Ok value -> value
  | Error error ->
      assert_failure (D1.error_code error ^ ": " ^ D1.error_message error)

let staged_plan staged =
  D1.prepare
    ~manifest_path:(Runner.Staged.manifest_path staged)
    ~artifact_parent:(Runner.Staged.artifact_parent staged)
  |> get_d1

let entry_identity entry =
  (D1.Entry.route_id entry, D1.Entry.case_id entry,
   D1.Entry.case_class entry,
   D1.Entry.route_profile_id entry |> Evidence.Route_profile_id.to_string,
   D1.Entry.logical_source entry)

let string_of_artifact = function
  | Evidence.Route_profile_d1.Uplc -> "uplc"
  | Compact_uplc -> "compact"
  | Source_map -> "map"
  | Fingerprint -> "fingerprint"
  | Blueprint -> "blueprint"
  | Flat -> "flat"
  | Double_cbor -> "double-cbor"

let print_outputs values =
  values
  |> List.map (fun (kind, path) -> string_of_artifact kind ^ "=" ^ path)
  |> String.concat "\n"

let test_stages_exact_eighty_route_d1_plan _ = with_temp @@ fun root ->
  with_fake_path root @@ fun () ->
  let workspace = Filename.concat root "generation" in
  Unix.mkdir workspace 0o700;
  let loaded = Runner.load_file ~repo_root coverage_path |> get_ok in
  let staged = Runner.stage_generation ~workspace loaded |> get_ok in
  let manifest = read (Runner.Staged.manifest_path staged) in
  assert_bool "manifest is NUL terminated"
    (String.length manifest > 0 && manifest.[String.length manifest - 1] = '\000');
  assert_bool "manifest has no line framing" (not (String.contains manifest '\n'));
  let tokens = String.split_on_char '\000' manifest in
  assert_equal "cabol.family.driver-manifest" (List.nth tokens 0);
  assert_equal "1" (List.nth tokens 1);
  assert_equal "164" (List.nth tokens 2);
  let plan = staged_plan staged in
  let entries = D1.Plan.entries plan in
  assert_equal 80 (List.length entries);
  let positives =
    List.filter (fun entry -> D1.Entry.case_class entry = `Positive) entries
  and invalids =
    List.filter (fun entry -> D1.Entry.case_class entry = `Invalid) entries
  in
  assert_equal 40 (List.length positives);
  assert_equal 40 (List.length invalids);
  assert_equal 0
    (List.filter (fun entry -> D1.Entry.case_class entry = `Negative) entries
     |> List.length);
  let by_profile = Hashtbl.create 40 in
  List.iter
    (fun entry ->
      let profile =
        D1.Entry.route_profile_id entry |> Evidence.Route_profile_id.to_string
      in
      Hashtbl.replace by_profile profile
        (1 + Option.value ~default:0 (Hashtbl.find_opt by_profile profile));
      let argv = D1.Entry.argv entry |> Array.to_list in
      match argv with
      | [ executable; "compile"; "--family-diagnostic"; "--source"; source;
          "--out"; pretty; "--compact-out"; compact; "--map"; map;
          "--fingerprint"; fingerprint; "--blueprint"; blueprint ] ->
          assert_bool "resolved executable is absolute"
            (not (Filename.is_relative executable));
          assert_equal (D1.Entry.source_path entry) source;
          let cwd = D1.Entry.cwd entry in
          assert_bool "accepted process directory is absolute"
            (not (Filename.is_relative cwd));
          List.iter
            (fun leaf ->
              assert_bool "output argv is a relative leaf"
                (Filename.is_relative leaf && Filename.basename leaf = leaf))
            [ blueprint; compact; fingerprint; map; pretty ];
          assert_equal ~printer:print_outputs
            [ Evidence.Route_profile_d1.Blueprint, Filename.concat cwd blueprint;
              Evidence.Route_profile_d1.Compact_uplc, Filename.concat cwd compact;
              Evidence.Route_profile_d1.Fingerprint, Filename.concat cwd fingerprint;
              Evidence.Route_profile_d1.Source_map, Filename.concat cwd map;
              Evidence.Route_profile_d1.Uplc, Filename.concat cwd pretty ]
            (D1.Entry.outputs entry |> Array.to_list)
      | _ -> assert_failure ("unexpected argv for " ^ D1.Entry.route_id entry))
    entries;
  assert_equal 40 (Hashtbl.length by_profile);
  Hashtbl.iter (fun _ count -> assert_equal 2 count) by_profile;
  List.iter
    (fun invalid ->
      let profile =
        D1.Entry.route_profile_id invalid |> Evidence.Route_profile_id.to_string
      in
      let positive =
        List.find
          (fun entry ->
            Evidence.Route_profile_id.to_string (D1.Entry.route_profile_id entry)
            = profile)
          positives
      in
      assert_equal
        (read (D1.Entry.source_path positive) ^ "\n@@@\n")
        (read (D1.Entry.source_path invalid)))
    invalids;
  (match D1.Plan.revalidate plan with
   | Ok () -> ()
   | Error error -> assert_failure (D1.error_message error));
  (match D1.Plan.release_unstarted plan with
   | Ok () -> ()
   | Error error -> assert_failure (D1.error_message error))

let test_generation_layout_is_logically_reproducible _ = with_temp @@ fun root ->
  with_fake_path root @@ fun () ->
  let loaded = Runner.load_file ~repo_root coverage_path |> get_ok in
  let prepare leaf =
    let workspace = Filename.concat root leaf in
    Unix.mkdir workspace 0o700;
    Runner.stage_generation ~workspace loaded |> get_ok |> staged_plan
  in
  let first = prepare "generation-a"
  and second = prepare "generation-b" in
  assert_equal
    (List.map entry_identity (D1.Plan.entries first))
    (List.map entry_identity (D1.Plan.entries second));
  List.iter2
    (fun left right ->
      assert_bool "separate generations own separate process directories"
        (D1.Entry.cwd left <> D1.Entry.cwd right);
      List.iter2
        (fun (left_kind, left_path) (right_kind, right_path) ->
          assert_equal left_kind right_kind;
          assert_equal (Filename.basename left_path) (Filename.basename right_path);
          assert_equal (D1.Entry.cwd left) (Filename.dirname left_path);
          assert_equal (D1.Entry.cwd right) (Filename.dirname right_path);
          assert_bool "same output leaf cannot borrow another generation's path"
            (left_path <> right_path))
        (D1.Entry.outputs left |> Array.to_list)
        (D1.Entry.outputs right |> Array.to_list))
    (D1.Plan.entries first) (D1.Plan.entries second);
  ignore (D1.Plan.release_unstarted first);
  ignore (D1.Plan.release_unstarted second)

let test_stage_rejects_unsafe_workspace _ = with_temp @@ fun root ->
  let loaded = Runner.load_file ~repo_root coverage_path |> get_ok in
  let wrong_mode = Filename.concat root "wrong-mode" in
  (* mkdir alone is umask-sensitive (0o755 & ~077 = 0o700, which would pass
     the mode check); chmod pins the intended wrong mode either way. *)
  Unix.mkdir wrong_mode 0o700;
  Unix.chmod wrong_mode 0o755;
  assert_error "workspace-mode" "$workspace"
    (Runner.stage_generation ~workspace:wrong_mode loaded);
  let nonempty = Filename.concat root "nonempty" in
  Unix.mkdir nonempty 0o700;
  write (Filename.concat nonempty "sentinel") "keep";
  assert_error "workspace-not-empty" "$workspace"
    (Runner.stage_generation ~workspace:nonempty loaded);
  assert_equal "keep" (read (Filename.concat nonempty "sentinel"))

let language_suffix = function
  | "AdaBasic" -> ".abas"
  | "CardaLog" -> ".clog"
  | "Karda" -> ".karda"
  | "PasCard" -> ".pascard"
  | language -> assert_failure ("unknown language " ^ language)

let test_staged_profile_source_sequence_is_exact _ = with_temp @@ fun root ->
  with_fake_path root @@ fun () ->
  let workspace = Filename.concat root "generation" in
  Unix.mkdir workspace 0o700;
  let loaded = Runner.load_file ~repo_root coverage_path |> get_ok in
  let routes =
    Runner.routes loaded
    |> List.sort (fun left right ->
           String.compare (Runner.Route.route_profile_id left)
             (Runner.Route.route_profile_id right))
  in
  let staged = Runner.stage_generation ~workspace loaded |> get_ok in
  let plan = staged_plan staged in
  let expected =
    List.mapi
      (fun index route ->
        let prefix = Printf.sprintf "%03d" index in
        let profile = Runner.Route.route_profile_id route in
        let suffix = language_suffix (Runner.Route.language route) in
        let root_id =
          "sources-" ^ String.lowercase_ascii (Runner.Route.language route)
        in
        let source =
          Runner.Route.compile_source route |> Runner.Source.bytes
          |> Bytes.to_string
        in
        [ ("r" ^ prefix ^ "-invalid", "c" ^ prefix ^ "-invalid", `Invalid,
           profile, root_id ^ ":r" ^ prefix ^ "-invalid" ^ suffix,
           source ^ "\n@@@\n");
          ("r" ^ prefix ^ "-positive", "c" ^ prefix ^ "-positive", `Positive,
           profile, root_id ^ ":r" ^ prefix ^ "-positive" ^ suffix, source) ])
      routes
    |> List.concat
  in
  let actual =
    D1.Plan.entries plan
    |> List.map (fun entry ->
           (D1.Entry.route_id entry, D1.Entry.case_id entry,
            D1.Entry.case_class entry,
            D1.Entry.route_profile_id entry
            |> Evidence.Route_profile_id.to_string,
            D1.Entry.logical_source entry, read (D1.Entry.source_path entry)))
  in
  assert_equal expected actual;
  ignore (D1.Plan.release_unstarted plan)

let test_stage_rejects_d1_unsafe_paths_before_writes _ = with_temp @@ fun root ->
  let loaded = Runner.load_file ~repo_root coverage_path |> get_ok in
  let assert_untouched path =
    assert_error "workspace-path" "$workspace"
      (Runner.stage_generation ~workspace:path loaded);
    assert_equal [] (Sys.readdir path |> Array.to_list)
  in
  let control = Filename.concat root "control\npath" in
  Unix.mkdir control 0o700;
  assert_untouched control;
  let invalid_utf8 = "/invalid-" ^ String.make 1 '\255' in
  assert_bool "invalid UTF-8 is rejected by the pure D1 path predicate"
    (not (Runner.d1_compatible_absolute_path invalid_utf8));
  let root_depth =
    String.split_on_char '/' root
    |> List.filter (fun component -> not (String.equal component ""))
    |> List.length
  in
  let rec make_deep parent remaining =
    if remaining = 0 then parent
    else
      let child = Filename.concat parent (Printf.sprintf "d%02d" remaining) in
      Unix.mkdir child 0o700;
      make_deep child (remaining - 1)
  in
  let deep = make_deep root (64 - root_depth) in
  assert_untouched deep

let test_d1_path_predicate_boundaries _ =
  let path length = "/" ^ String.make (length - 1) 'a' in
  assert_bool "4096-byte D1 token rejected"
    (Runner.d1_compatible_absolute_path (path 4096));
  assert_bool "4097-byte D1 token accepted"
    (not (Runner.d1_compatible_absolute_path (path 4097)));
  assert_bool "relative D1 path accepted"
    (not (Runner.d1_compatible_absolute_path "relative/path"));
  assert_bool "dot component accepted"
    (not (Runner.d1_compatible_absolute_path "/canonical/./path"));
  assert_bool "parent component accepted"
    (not (Runner.d1_compatible_absolute_path "/canonical/../path"));
  assert_bool "canonical absolute path rejected"
    (Runner.d1_compatible_absolute_path "/canonical/path")

let suite =
  "l4-public-route-runner" >::: [
    "exact authoritative matrix" >:: test_loads_exact_authoritative_matrix;
    "exact compile source bytes" >:: test_binds_exact_compile_source_bytes;
    "exact census source rows without refresh"
    >:: test_census_source_rows_match_tree_without_refresh;
    "duplicate JSON key" >:: test_rejects_duplicate_json_key;
    "route count and duplicate" >:: test_rejects_wrong_route_count_and_duplicate;
    "unknown route and source" >:: test_rejects_unknown_route_and_source;
    "entrypoint and digest" >:: test_rejects_ambiguous_entrypoint_and_bad_digest;
    "exact eighty-route D1 plan" >:: test_stages_exact_eighty_route_d1_plan;
    "logical generation identity" >:: test_generation_layout_is_logically_reproducible;
    "unsafe workspace" >:: test_stage_rejects_unsafe_workspace;
    "exact staged profile source sequence"
    >:: test_staged_profile_source_sequence_is_exact;
    "D1-unsafe paths rejected before writes"
    >:: test_stage_rejects_d1_unsafe_paths_before_writes;
    "D1 path predicate boundaries" >:: test_d1_path_predicate_boundaries;
  ]

let () = run_test_tt_main suite
