(** Midnight offline check routes (the midnight_ modules) stay green next to the new
    Cardano frontend: scalar state, typed map, privacy and bounded-vector
    sources are claimed and checked by their native checkers; the CLI
    dispatches them to the Midnight driver; Cardano CONTRACT sources are
    never claimed by any Midnight route. *)

open OUnit2
open Cabol_adabasic
module CI = Cabol_midnight.Checked_input

let dir = "fixtures/midnight"
let read name =
  let ic = open_in_bin (Filename.concat dir name) in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic;
  s

let cardano_example =
  let ic = open_in_bin "../../examples/adabasic/english_auction_cu005.abas" in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic;
  s

let diag_codes ds = String.concat "," (List.map (fun (d : CI.diagnostic) -> d.CI.code) ds)

let has_code code ds = List.exists (fun (d : CI.diagnostic) -> d.CI.code = code) ds

let replace_once ~sub ~by source =
  let n = String.length source and m = String.length sub in
  let rec find i =
    if i + m > n then assert_failure ("substring not found: " ^ sub)
    else if String.sub source i m = sub then
      String.sub source 0 i ^ by ^ String.sub source (i + m) (n - i - m)
    else find (i + 1)
  in
  find 0

let test_scalar_state _ =
  let src = read "boolean_transition.abas" in
  assert_bool "claims" (Midnight_syntax.claims_source ~filename:"b.abas" ~source:src);
  (match Midnight_check.check_source ~filename:"b.abas" ~source:src with
  | Ok checked -> (
      match Cabol_midnight.Product_service.prepare_checked checked with
      | Ok _ -> ()
      | Error ds -> assert_failure (diag_codes ds))
  | Error ds -> assert_failure (diag_codes ds));
  let bad_target =
    replace_once ~sub:"TARGET MidnightZkirV1" ~by:"TARGET Cardano" src
  in
  (match Midnight_check.check_source ~filename:"b.abas" ~source:bad_target with
  | Error ds -> assert_bool "ABAS-MIDNIGHT-TARGET" (has_code "ABAS-MIDNIGHT-TARGET" ds)
  | Ok _ -> assert_failure "wrong target must be rejected");
  let bad_type = replace_once ~sub:"AS BOOLEAN INITIAL" ~by:"AS INTEGER INITIAL" src in
  match Midnight_check.check_source ~filename:"b.abas" ~source:bad_type with
  | Error ds -> assert_bool "ABAS-MIDNIGHT-TYPE" (has_code "ABAS-MIDNIGHT-TYPE" ds)
  | Ok _ -> assert_failure "non-Boolean ledger type must be rejected"

let test_map _ =
  let src = read "map_accounting.abas" in
  assert_bool "claims"
    (Midnight_map_check.claims_source ~filename:"m.abas" ~source:src);
  match Midnight_map_check.check_source ~filename:"m.abas" ~source:src with
  | Ok _ -> ()
  | Error ds -> assert_failure (diag_codes ds)

let test_privacy _ =
  let src = read "privacy_bulletin_board.abas" in
  assert_bool "claims"
    (Midnight_privacy_check.claims_source ~filename:"p.abas" ~source:src);
  match Midnight_privacy_check.check_source ~filename:"p.abas" ~source:src with
  | Ok _ -> ()
  | Error ds -> assert_failure (diag_codes ds)

let test_bounded_vector _ =
  let src = read "bounded_vector_working_return.abas" in
  assert_bool "claims"
    (Midnight_bounded_vector.claims_source ~filename:"v.abas" ~source:src);
  match Midnight_bounded_vector.check_source ~filename:"v.abas" ~source:src with
  | Ok _ -> ()
  | Error ds -> assert_failure (diag_codes ds)

let test_cardano_not_claimed _ =
  let f = "english_auction_cu005.abas" and source = cardano_example in
  assert_bool "scalar" (not (Midnight_syntax.claims_source ~filename:f ~source));
  assert_bool "map" (not (Midnight_map_check.claims_source ~filename:f ~source));
  assert_bool "composition"
    (not (Midnight_map_check.claims_composition_source ~filename:f ~source));
  assert_bool "privacy" (not (Midnight_privacy_check.claims_source ~filename:f ~source));
  assert_bool "bounded" (not (Midnight_bounded_vector.claims_source ~filename:f ~source))

let run_cli ?(env = "") args =
  Sys.command
    (Printf.sprintf "%s %s %s >/dev/null 2>&1" env (Sys.getenv "ADABASIC_CLI")
       (String.concat " " (List.map Filename.quote args)))

let test_cli_dispatch _ =
  assert_equal ~msg:"midnight scalar via CLI" ~printer:string_of_int 0
    (run_cli [ "check"; Filename.concat dir "boolean_transition.abas" ]);
  assert_equal ~msg:"midnight map fails closed without the promotion gate"
    ~printer:string_of_int 2
    (run_cli [ "check"; Filename.concat dir "map_accounting.abas" ]);
  assert_equal ~msg:"midnight map via CLI (promotion gate on)"
    ~printer:string_of_int 0
    (run_cli ~env:"CABOL_MIDNIGHT_MAP_READS=1"
       [ "check"; Filename.concat dir "map_accounting.abas" ]);
  assert_equal ~msg:"midnight privacy via CLI" ~printer:string_of_int 0
    (run_cli [ "check"; Filename.concat dir "privacy_bulletin_board.abas" ]);
  assert_equal ~msg:"cardano check via CLI" ~printer:string_of_int 0
    (run_cli [ "check"; "../../examples/adabasic/english_auction_cu005.abas" ])

let suite =
  "adabasic_midnight"
  >::: [
        "scalar-state" >:: test_scalar_state;
        "typed-map" >:: test_map;
        "privacy" >:: test_privacy;
        "bounded-vector" >:: test_bounded_vector;
        "cardano-never-claimed" >:: test_cardano_not_claimed;
        "cli-dispatch" >:: test_cli_dispatch;
      ]

let () = run_test_tt_main suite
