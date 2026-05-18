(** Smoke test: Lsp_settings.of_init_options correctly parses
    each knob, and hints_for_range respects them. *)

open Lsp.Types

let dummy_range =
  Range.create
    ~start:(Position.create ~line:0 ~character:0)
    ~end_:(Position.create ~line:1_000 ~character:0)

let parse_settings json_str =
  let json = Yojson.Safe.from_string json_str in
  Cabol_lsp.Lsp_settings.of_init_options (Some json)

let count_hints ~settings prog =
  let hints =
    Cabol_lsp.Lsp_inlay.hints_for_range ~settings prog dummy_range
  in
  List.length hints

let () =
  let path = "examples/aiken/fortuna.cabol" in
  let prog =
    match Cabol_parser.Parse.parse_file path with
    | Ok p -> p
    | Error _ -> failwith "parse failed"
  in

  Printf.printf "Default (all on):           %d hints\n"
    (count_hints ~settings:Cabol_lsp.Lsp_settings.defaults prog);

  let only_pic = parse_settings
    {|{"inlayHints": {"pic": true, "encoding": false, "fieldIndex": false}}|}
  in
  Printf.printf "Only PIC:                   %d hints\n"
    (count_hints ~settings:only_pic prog);

  let only_encoding = parse_settings
    {|{"inlayHints": {"pic": false, "encoding": true, "fieldIndex": false}}|}
  in
  Printf.printf "Only encoding:              %d hints\n"
    (count_hints ~settings:only_encoding prog);

  let only_field_index = parse_settings
    {|{"inlayHints": {"pic": false, "encoding": false, "fieldIndex": true}}|}
  in
  Printf.printf "Only FIELD-INDEX:           %d hints\n"
    (count_hints ~settings:only_field_index prog);

  let all_off = parse_settings
    {|{"inlayHints": {"pic": false, "encoding": false, "fieldIndex": false}}|}
  in
  Printf.printf "All off:                    %d hints\n"
    (count_hints ~settings:all_off prog);

  let missing_fields = parse_settings {|{"inlayHints": {}}|} in
  Printf.printf "Missing fields (→ default): %d hints\n"
    (count_hints ~settings:missing_fields prog)
