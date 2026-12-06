(** Midnight offline check routes through the [cardalog] binary (the
    preserved [midnight_*] modules): boolean, bounded-vector, Map and
    privacy sources are source-checked; a Cardano source is not claimed by
    Midnight and keeps compiling to UPLC. *)

open OUnit2

let exe = "../../src/cardalog/cardalog_main.exe"

let run ?(env = "") args =
  let cmd = Printf.sprintf "%s %s %s 2>&1" env exe args in
  let ic = Unix.open_process_in cmd in
  let out = In_channel.input_all ic in
  match Unix.close_process_in ic with
  | Unix.WEXITED n -> (n, out)
  | _ -> (255, out)

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  go 0

let midnight_check ?env file =
  let code, out =
    run ?env (Printf.sprintf "midnight check %s --target MIDNIGHT-ZKIR-V1 --json" file)
  in
  assert_equal ~msg:(file ^ " exit") 0 code;
  assert_bool (file ^ " sourceChecked: " ^ out) (contains out "\"sourceChecked\":true")

let test_boolean _ = midnight_check "../midnight_family/fixtures/boolean_transition.clog"
let test_privacy _ = midnight_check "../midnight_family/fixtures/privacy_bulletin_board.clog"

let test_map _ =
  midnight_check ~env:"CABOL_MIDNIGHT_MAP_READS=1"
    "../midnight_family/fixtures/map_balance.clog"

let test_vector _ =
  midnight_check ~env:"CABOL_MIDNIGHT_MAP_READS=1"
    "../midnight_family/vector_boundary/bounded_vector_working_return.clog"

(* The Midnight selector does not claim a Cardano contract. *)
let test_cardano_unclaimed _ =
  let code, out = run "check ../../examples/cardalog/english_auction_cu005.clog" in
  assert_equal ~msg:out 0 code;
  assert_bool "checked as Spending" (contains out "Spending")

let test_version _ =
  let code, out = run "version" in
  assert_equal 0 code;
  assert_bool "version names the language" (contains out "language_id=cardalog")

let suite =
  "clog_midnight_cli"
  >::: [
         "boolean-transition" >:: test_boolean;
         "privacy-bulletin-board" >:: test_privacy;
         "map-balance" >:: test_map;
         "bounded-vector" >:: test_vector;
         "cardano-source-unclaimed" >:: test_cardano_unclaimed;
         "version" >:: test_version;
       ]

let () = run_test_tt_main suite
