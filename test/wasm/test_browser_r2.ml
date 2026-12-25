(** R2 Browser WASM pinned triggers: [Unsupported_in_browser]
    prefix length (22, not hardcoded 25), error-response [id] echo,
    [evalUplc] version preservation. Native harness over the same
    [Cabol_browser_core.dispatch] the browser bundle uses. *)

open OUnit2

module Core = Cabol_browser_core

let parse s = Yojson.Safe.from_string s

let jget n = function `Assoc f -> List.assoc_opt n f | _ -> None
let jstring n j = match jget n j with Some (`String s) -> Some s | _ -> None

let test_unsupported_prefix_kind _ =
  assert_equal "unsupported_in_browser"
    (Core.unsupported_failure_kind "Unsupported_in_browser: bLS stub");
  assert_equal "unsupported_in_browser"
    (Core.unsupported_failure_kind "Unsupported_in_browser");
  assert_equal "error" (Core.unsupported_failure_kind "some other failure");
  assert_equal "error" (Core.unsupported_failure_kind "Unsupported_in_browse")

let test_error_response_echoes_id _ =
  let resp =
    parse
      (Core.dispatch
         "{\"id\":42,\"method\":\"no-such-method\"}")
  in
  assert_equal ~msg:"error response echoes request id" (Some (`Int 42))
    (jget "id" resp);
  assert_equal ~msg:"ok false" (Some (`Bool false)) (jget "ok" resp);
  (match jget "error" resp with
  | Some e ->
      assert_equal ~msg:"kind error"
        (Some "error") (jstring "kind" e)
  | None -> assert_failure "expected error object")

let test_success_response_echoes_string_id _ =
  let resp = parse (Core.dispatch "{\"id\":\"abc\",\"method\":\"ping\"}") in
  assert_equal (Some (`String "abc")) (jget "id" resp);
  assert_equal (Some (`Bool true)) (jget "ok" resp)

let test_eval_uplc_version_preserved _ =
  let req =
    "{\"id\":7,\"method\":\"evalUplc\",\"uplc\":\"(program 1.0.0 (con integer 42))\"}"
  in
  let resp = parse (Core.dispatch req) in
  assert_equal ~msg:"id echoed" (Some (`Int 7)) (jget "id" resp);
  assert_equal ~msg:"declared version echoed, not discarded to 1.1.0"
    (Some "1.0.0") (jstring "version" resp);
  assert_equal ~msg:"kind int" (Some "int") (jstring "kind" resp);
  assert_equal ~msg:"value 42" (Some "42") (jstring "value" resp)

let test_eval_uplc_version_110 _ =
  let req =
    "{\"method\":\"evalUplc\",\"uplc\":\"(program 1.1.0 (con integer 7))\"}"
  in
  let resp = parse (Core.dispatch req) in
  assert_equal (Some "1.1.0") (jstring "version" resp)

let test_eval_uplc_malformed_version _ =
  let req =
    "{\"id\":9,\"method\":\"evalUplc\",\"uplc\":\"(program banana (con integer 7))\"}"
  in
  let resp = parse (Core.dispatch req) in
  assert_equal ~msg:"id echoed on malformed version error"
    (Some (`Int 9)) (jget "id" resp);
  assert_equal ~msg:"error, not silent default version"
    (Some (`Bool false)) (jget "ok" resp)

let tests =
  [
    ("unsupported prefix kind (22-char)" >:: test_unsupported_prefix_kind);
    ("error response echoes id" >:: test_error_response_echoes_id);
    ("success echoes string id" >:: test_success_response_echoes_string_id);
    ("evalUplc version 1.0.0 preserved" >:: test_eval_uplc_version_preserved);
    ("evalUplc version 1.1.0 preserved" >:: test_eval_uplc_version_110);
    ("evalUplc malformed version errors" >:: test_eval_uplc_malformed_version);
  ]

let () = run_test_tt_main ("browser-r2" >::: tests)
