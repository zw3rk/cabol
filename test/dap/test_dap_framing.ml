(* Wave 5B 3a: DAP framing robustness.
   Malformed Content-Length (negative/huge/garbage), truncated headers
   or bodies and invalid JSON must yield Framing_error -- never an
   uncaught exception (Bytes.create on negative length) and never a
   silently zero-filled body. Clean EOF at a boundary is Clean_eof. *)

open OUnit2
open Cabol_dap.Dap_server

let chan_of_string s =
  let path = Filename.temp_file "dap_framing_" ".bin" in
  let oc = open_out_bin path in
  output_string oc s;
  close_out oc;
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic; Sys.remove path) (fun () ->
      read_message_result ic)

let framed body =
  Printf.sprintf "Content-Length: %d\r\n\r\n%s" (String.length body) body

let is_framing_error = function Framing_error _ -> true | _ -> false
let is_clean_eof = function Clean_eof -> true | _ -> false

let tests =
  [
    ( "clean EOF at boundary" >:: fun _ ->
      assert_bool "clean" (is_clean_eof (chan_of_string "")) );
    ( "valid message" >:: fun _ ->
      (match chan_of_string (framed "{\"seq\":1}") with
       | Message (`Assoc fields) ->
           assert_equal (Some (`Int 1)) (List.assoc_opt "seq" fields)
       | _ -> assert_failure "expected Message") );
    ( "negative content-length is framing error, not crash" >:: fun _ ->
      assert_bool "framing error"
        (is_framing_error
           (chan_of_string "Content-Length: -5\r\n\r\nhello")) );
    ( "huge content-length is framing error, not OOM" >:: fun _ ->
      assert_bool "framing error"
        (is_framing_error
           (chan_of_string "Content-Length: 999999999\r\n\r\n{}")) );
    ( "garbage content-length" >:: fun _ ->
      assert_bool "framing error"
        (is_framing_error
           (chan_of_string "Content-Length: abc\r\n\r\n{}")) );
    ( "missing content-length" >:: fun _ ->
      assert_bool "framing error"
        (is_framing_error (chan_of_string "X-Foo: bar\r\n\r\n{}")) );
    ( "malformed header line without colon" >:: fun _ ->
      assert_bool "framing error"
        (is_framing_error (chan_of_string "garbage\r\n\r\n{}")) );
    ( "truncated headers (EOF mid-headers)" >:: fun _ ->
      assert_bool "framing error"
        (is_framing_error (chan_of_string "Content-Length: 5\r\n")) );
    ( "truncated body" >:: fun _ ->
      assert_bool "framing error"
        (is_framing_error
           (chan_of_string "Content-Length: 20\r\n\r\n{}")) );
    ( "invalid JSON body" >:: fun _ ->
      assert_bool "framing error"
        (is_framing_error (chan_of_string (framed "not json!!"))) );
    ( "zero-length body is invalid JSON, not a message" >:: fun _ ->
      assert_bool "framing error"
        (is_framing_error
           (chan_of_string "Content-Length: 0\r\n\r\n")) );
  ]

let () = run_test_tt_main ("dap-framing" >::: tests)
