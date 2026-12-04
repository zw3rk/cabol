(** Source-literal PaymentKeyHash / TxId normalization (controller substrate).

    Exact 56-hex → 28 bytes and 64-hex → 32 bytes. Malformed fixed-width hex
    refuses with a located message. Labels are never hashed. *)

open OUnit2
open Cabol_backend

module Dsl = Residual_line_dsl

let a1_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let a2_hex = "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let authority_txid_hex = String.make 64 '1'

let hex_of_string value =
  let buf = Buffer.create (String.length value * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    value;
  Buffer.contents buf

let contains_affix ~affix text =
  try
    ignore (Str.search_forward (Str.regexp_string affix) text 0);
    true
  with Not_found -> false

let decode_ok label = function
  | Ok value -> value
  | Error (message, line) ->
      assert_failure
        (Printf.sprintf "%s: unexpected error at line %d: %s" label line message)

let decode_err label = function
  | Ok value ->
      assert_failure
        (Printf.sprintf "%s: expected located failure, got %S" label value)
  | Error (message, line) -> (message, line)

let test_keyhash_exact_56_hex _ =
  let decoded = decode_ok "a1" (Dsl.normalize_source_keyhash ~line:3 a1_hex) in
  assert_equal ~printer:string_of_int 28 (String.length decoded);
  assert_equal ~printer:Fun.id a1_hex (hex_of_string decoded);
  let teaching = decode_ok "label" (Dsl.normalize_source_keyhash ~line:1 "a1") in
  assert_equal ~printer:Fun.id "a1" teaching

let test_keyhash_malformed_56 _ =
  let bad = String.make 55 '0' ^ "g" in
  let message, line =
    decode_err "mangled" (Dsl.normalize_source_keyhash ~line:9 bad)
  in
  assert_equal ~printer:string_of_int 9 line;
  assert_bool "mentions hexadecimal" (contains_affix ~affix:"hexadecimal" message);
  assert_bool "mentions 56" (contains_affix ~affix:"56" message)

let test_txid_exact_64_hex _ =
  let decoded =
    decode_ok "authority" (Dsl.normalize_source_txid ~line:4 authority_txid_hex)
  in
  assert_equal ~printer:string_of_int 32 (String.length decoded);
  assert_equal ~printer:Fun.id authority_txid_hex (hex_of_string decoded);
  let teaching =
    decode_ok "label" (Dsl.normalize_source_txid ~line:1 "auth-tx")
  in
  assert_equal ~printer:Fun.id "auth-tx" teaching

let test_txid_malformed_64 _ =
  let bad = String.make 63 '1' ^ "g" in
  let message, line =
    decode_err "mangled" (Dsl.normalize_source_txid ~line:12 bad)
  in
  assert_equal ~printer:string_of_int 12 line;
  assert_bool "mentions hexadecimal" (contains_affix ~affix:"hexadecimal" message);
  assert_bool "mentions 64" (contains_affix ~affix:"64" message);
  assert_bool "mentions TxId" (contains_affix ~affix:"TxId" message)

let test_never_hashes_labels _ =
  assert_equal ~printer:Fun.id "a1"
    (decode_ok "a1" (Dsl.normalize_source_keyhash ~line:1 "a1"));
  assert_equal ~printer:Fun.id "a2"
    (decode_ok "a2" (Dsl.normalize_source_keyhash ~line:1 "a2"));
  assert_equal ~printer:Fun.id "auth-tx"
    (decode_ok "auth-tx" (Dsl.normalize_source_txid ~line:1 "auth-tx"));
  let a1 = decode_ok "hex-a1" (Dsl.normalize_source_keyhash ~line:1 a1_hex) in
  let a2 = decode_ok "hex-a2" (Dsl.normalize_source_keyhash ~line:1 a2_hex) in
  assert_bool "exact a1 ≠ teaching a1" (a1 <> "a1");
  assert_bool "exact a2 ≠ teaching a2" (a2 <> "a2")

let suite =
  "residual-line-dsl-normalize"
  >::: [
         "keyhash exact 56-hex" >:: test_keyhash_exact_56_hex;
         "keyhash malformed 56" >:: test_keyhash_malformed_56;
         "txid exact 64-hex" >:: test_txid_exact_64_hex;
         "txid malformed 64" >:: test_txid_malformed_64;
         "never hashes labels" >:: test_never_hashes_labels;
       ]

let () = run_test_tt_main suite
