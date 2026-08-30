open OUnit2

module Evidence = Cabol_family_evidence
module Runner = L4_public_route_runner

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
  let bad_digest =
    mutate_root "source_rows" (function
      | `List rows ->
          `List
            (List.map
               (function
                 | `List (`String "source-039" :: path :: length :: _digest :: rest) ->
                     `List
                       (`String "source-039" :: path :: length
                        :: `String (String.make 64 '0') :: rest)
                 | row -> row)
               rows)
      | _ -> assert_failure "source_rows shape")
  in
  assert_error "source-digest" "$.source_rows[source-039].sha256"
    (Runner.load_bytes ~repo_root bad_digest)

let suite =
  "l4-public-route-runner" >::: [
    "exact authoritative matrix" >:: test_loads_exact_authoritative_matrix;
    "exact compile source bytes" >:: test_binds_exact_compile_source_bytes;
    "duplicate JSON key" >:: test_rejects_duplicate_json_key;
    "route count and duplicate" >:: test_rejects_wrong_route_count_and_duplicate;
    "unknown route and source" >:: test_rejects_unknown_route_and_source;
    "entrypoint and digest" >:: test_rejects_ambiguous_entrypoint_and_bad_digest;
  ]

let () = run_test_tt_main suite
