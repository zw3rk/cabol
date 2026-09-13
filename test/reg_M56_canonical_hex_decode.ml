(** reg_M56_canonical_hex_decode — 2026-09-12 review M56 (substrate part).

    Original repro: ~8 option-style hex decoders across the backend and the
    family frontends disagreed on the empty and odd-length edge cases
    (backend/karda rejected empty; cardalog/adabasic accepted it as an
    empty bytestring). The canonical decoder lives in [Cabol_common.Hex]
    and every FE copy is replaced by it in the respective lane.

    + valid lowercase/uppercase mixed-case hex decodes to the expected
      bytes through the canonical entry point AND through the backend
      route that previously owned its own copy;
    − empty, odd-length and non-hex input are refused ([None]) — the
      empty-accepting divergence is deliberately gone;
    R the canonical decoder's contract is pinned so a future copy cannot
      quietly reintroduce divergent edge cases. *)

open OUnit2

let test_valid_hex_decodes _ =
  match Cabol_common.Hex.decode "deadBEEF" with
  | Some bytes ->
      assert_equal ~msg:"deadBEEF decodes to the expected bytes"
        (Bytes.of_string "\222\173\190\239")
        bytes
  | None -> assert_failure "valid hex must decode"

let test_empty_refused _ =
  assert_bool "empty input must be refused (the cardalog/adabasic
               empty-accepting divergence is deliberately gone)"
    (Cabol_common.Hex.decode "" = None)

let test_odd_length_refused _ =
  assert_bool "odd-length input must be refused" (Cabol_common.Hex.decode "abc" = None)

let test_non_hex_refused _ =
  assert_bool "non-hex digits must be refused" (Cabol_common.Hex.decode "zz" = None)

let test_even_length_known_vectors _ =
  let check input expected =
    match Cabol_common.Hex.decode input with
    | Some bytes -> assert_equal (Bytes.of_string expected) bytes
    | None -> assert_failure (Printf.sprintf "%S must decode" input)
  in
  check "00" "\000";
  check "ff" "\255";
  check "0123456789abcdef"
    "\001\035\069\103\137\171\205\239"

let test_backend_route_uses_canonical _ =
  (* residual_line_dsl.decode_hex is now a thin alias for the canonical
     decoder; both must agree on every edge case. *)
  let backend_open = Cabol_backend.Residual_line_dsl.decode_hex in
  List.iter
    (fun input ->
      assert_equal
        ~msg:(Printf.sprintf "backend route agrees on %S" input)
        (Cabol_common.Hex.decode input)
        (backend_open input))
    [ ""; "abc"; "zz"; "00ff"; "DEADBEEF" ]

let () =
  run_test_tt_main
    ("reg-m56-canonical-hex-decode"
    >::: [
           "valid hex decodes" >:: test_valid_hex_decodes;
           "empty input refused" >:: test_empty_refused;
           "odd-length input refused" >:: test_odd_length_refused;
           "non-hex input refused" >:: test_non_hex_refused;
           "known byte vectors" >:: test_even_length_known_vectors;
           "backend route agrees with canonical"
           >:: test_backend_route_uses_canonical;
         ])
