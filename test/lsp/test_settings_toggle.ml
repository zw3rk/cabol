let () = ignore Lsp_test_helper.ready
(** Regression test: [Lsp_settings.of_init_options] correctly parses
    each knob, and [hints_for_range] respects them. *)

open OUnit2
open Lsp.Types

let full_range =
  Range.create
    ~start:(Position.create ~line:0 ~character:0)
    ~end_:(Position.create ~line:1_000 ~character:0)

let parse_settings json_str =
  Cabol_lsp.Lsp_settings.of_init_options (Some (Yojson.Safe.from_string json_str))

let prog =
  match Cabol_parser.Parse.parse_file "examples/aiken/fortuna.cabol" with
  | Ok p -> p
  | Error _ -> failwith "fortuna parse failed"

let count_with settings =
  List.length (Cabol_lsp.Lsp_inlay.hints_for_range ~settings prog full_range)

let baseline =
  count_with Cabol_lsp.Lsp_settings.defaults

let only_pic _ =
  let s = parse_settings
    {|{"inlayHints":{"pic":true,"encoding":false,"fieldIndex":false}}|}
  in
  let n = count_with s in
  assert_bool (Printf.sprintf "only-PIC count (%d) should be < baseline (%d)"
                 n baseline)
    (n < baseline);
  assert_bool "only-PIC count should be > 0" (n > 0)

let only_encoding _ =
  let s = parse_settings
    {|{"inlayHints":{"pic":false,"encoding":true,"fieldIndex":false}}|}
  in
  assert_bool "only-encoding count > 0" (count_with s > 0)

let only_field_index _ =
  let s = parse_settings
    {|{"inlayHints":{"pic":false,"encoding":false,"fieldIndex":true}}|}
  in
  assert_bool "only-FIELD-INDEX count > 0" (count_with s > 0)

let all_off _ =
  let s = parse_settings
    {|{"inlayHints":{"pic":false,"encoding":false,"fieldIndex":false}}|}
  in
  assert_equal ~printer:string_of_int ~msg:"all-off should yield 0 hints"
    0 (count_with s)

let missing_fields_use_defaults _ =
  let s = parse_settings {|{"inlayHints":{}}|} in
  assert_equal ~printer:string_of_int ~msg:"missing fields → defaults"
    baseline (count_with s)

let suite =
  "lsp_settings_toggle" >::: [
    "PIC-only count is non-zero and below baseline" >:: only_pic;
    "encoding-only count is non-zero" >:: only_encoding;
    "FIELD-INDEX-only count is non-zero" >:: only_field_index;
    "all-off yields zero hints" >:: all_off;
    "missing fields fall back to defaults" >:: missing_fields_use_defaults;
  ]

let () = run_test_tt_main suite