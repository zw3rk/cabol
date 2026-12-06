(** Wave 2d — the Midnight offline check routes ([midnight_*]) stay green
    behind the [karda] executable. The Cardano K frontend and the Midnight
    routes are disjoint: [imports:`MidnightV1] sources are claimed by the
    Midnight frontends before the Cardano pipeline sees them.

    Library-level coverage lives in test/midnight_family/karda*; this suite
    pins the executable routing on every shipped Karda Midnight fixture. *)

open OUnit2
open Karda_test_support

let fixture rel = Filename.concat project_root rel

let boolean = fixture "test/midnight_family/karda/boolean_transition.karda"
let vector = fixture "test/midnight_family/vector_boundary/bounded_vector_working_return.karda"
let privacy = fixture "test/midnight_family/fixtures/privacy_bulletin_board.karda"

let maps =
  List.map
    (fun n -> fixture ("test/midnight_family/fixtures/" ^ n ^ ".karda"))
    [ "map_accounting"; "map_balance"; "map_cross_cell_transfer";
      "map_private_accounting"; "map_private_cross_cell_transfer";
      "map_private_transfer"; "map_transfer" ]

let need f = if not (Sys.file_exists f) then skip_if true ("missing fixture " ^ f)

let passes ?env f =
  need f;
  let code, out, err = run_exe ?env [ "check"; f ] in
  assert_equal ~msg:(f ^ ": " ^ err) ~printer:string_of_int 0 code;
  assert_bool (f ^ ": Check passed") (includes out "Check passed")

let test_boolean _ = passes boolean
let test_vector _ = passes vector
let test_privacy _ = passes privacy

let test_maps _ =
  List.iter
    (fun f ->
      need f;
      (* Map promotion is opt-in: refused without the product switch. *)
      let code, _, err = run_exe [ "check"; f ] in
      assert_bool (f ^ ": refused without the switch") (code <> 0);
      assert_bool (f ^ ": MIDNIGHT-PRODUCT-INPUT") (includes err "MIDNIGHT-PRODUCT-INPUT");
      passes ~env:[ "CABOL_MIDNIGHT_MAP_READS=1" ] f)
    maps

let test_cardano_not_claimed _ =
  (* A Cardano K source never routes to the Midnight frontends. *)
  let p, _ = example "english_auction_cu005.karda" in
  let code, out, err = run_exe [ "check"; p ] in
  assert_equal ~msg:err ~printer:string_of_int 0 code;
  assert_bool "Cardano check, not a Midnight route" (not (includes out "Check passed"))

let test_midnight_error_is_located _ =
  need boolean;
  let text = read_file boolean in
  (* Reference a name that is not declared. *)
  let broken =
    Str.global_replace (Str.regexp_string "current<>proposed") "missing<>proposed" text
  in
  let d = scratch_dir "kmn" in
  let p = Filename.concat d "broken.karda" in
  let oc = open_out p in
  output_string oc broken;
  close_out oc;
  let code, _, err = run_exe [ "check"; p ] in
  assert_bool "broken Midnight source refused" (code <> 0);
  assert_bool ("located diagnostic: " ^ err) (includes err "broken.karda:")

let suite =
  "karda_midnight"
  >::: [ "boolean" >:: test_boolean; "vector" >:: test_vector;
         "privacy" >:: test_privacy; "maps" >:: test_maps;
         "cardano-not-claimed" >:: test_cardano_not_claimed;
         "located-error" >:: test_midnight_error_is_located ]

let () = run_test_tt_main suite
