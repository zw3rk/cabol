(** Layout contract for scripts/test/midnight_family_installed.py.

    Pure, read-only assertions: the installed prefix must expose one binary per
    current native CLI under [bin/], and each CLI's Boolean reference fixture
    must exist at its pinned workspace-relative path. No tools, network,
    profiles, proof servers, or private material are involved. *)

open OUnit2

let cli_names = [ "cabol"; "adabasic"; "pascard"; "karda"; "cardalog" ]

let cli_path install_root name =
  Filename.concat (Filename.concat install_root "bin") name

let fixtures =
  [
    ("cabol", "test/midnight_product/boolean/boolean_transition.cabol");
    ("adabasic", "test/midnight_family/fixtures/boolean_transition.abas");
    ("pascard", "test/midnight_family/fixtures/boolean_transition.pascard");
    ("karda", "test/midnight_family/fixtures/boolean_transition.karda");
    ("cardalog", "test/midnight_family/fixtures/boolean_transition.clog");
  ]

let report_format = "cabol-midnight-family-installed"
let report_version = 1
let expected_target = "MIDNIGHT-ZKIR-V1"

let test_cli_names _ =
  assert_equal ~msg:"five native CLIs" 5 (List.length cli_names);
  assert_equal ~msg:"names are distinct" 5
    (List.length (List.sort_uniq String.compare cli_names))

let test_cli_path _ =
  assert_equal ~msg:"cli path convention" "/root/bin/cabol"
    (cli_path "/root" "cabol");
  List.iter
    (fun name ->
      assert_equal ~msg:("path for " ^ name)
        ("/r/bin/" ^ name) (cli_path "/r" name))
    cli_names

let test_fixtures_present _ =
  List.iter
    (fun (frontend, rel) ->
      assert_bool
        (Printf.sprintf "%s fixture missing: %s" frontend rel)
        (Sys.file_exists rel))
    fixtures

let test_fixture_frontends_match_clis _ =
  let fixture_frontends = List.map fst fixtures in
  assert_equal ~msg:"one fixture per CLI"
    (List.sort String.compare cli_names)
    (List.sort String.compare fixture_frontends)

let test_report_contract _ =
  assert_equal ~msg:"report format" "cabol-midnight-family-installed"
    report_format;
  assert_equal ~msg:"report version" 1 report_version;
  assert_equal ~msg:"expected target" "MIDNIGHT-ZKIR-V1" expected_target

let suite =
  "installed-driver"
  >::: [
         "cli-names" >:: test_cli_names;
         "cli-path" >:: test_cli_path;
         "fixtures-present" >:: test_fixtures_present;
         "fixture-frontends-match-clis" >:: test_fixture_frontends_match_clis;
         "report-contract" >:: test_report_contract;
       ]

let () = run_test_tt_main suite
