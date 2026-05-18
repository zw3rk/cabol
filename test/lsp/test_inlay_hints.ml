(** Smoke test for [Lsp_inlay.hints_for_range]. *)

open Lsp.Types

let () =
  let test name path =
    let content = In_channel.with_open_text path In_channel.input_all in
    match Cabol_parser.Parse.parse_string ~filename:path content with
    | Error err ->
      Printf.printf "%s: parse error %s:%d:%d %s\n"
        name err.filename err.line err.column err.message
    | Ok prog ->
      (* Whole-document range. *)
      let line_count = List.length (String.split_on_char '\n' content) in
      let range =
        Range.create
          ~start:(Position.create ~line:0 ~character:0)
          ~end_:(Position.create ~line:line_count ~character:0)
      in
      let hints = Cabol_lsp.Lsp_inlay.hints_for_range prog range in
      Printf.printf "=== %s: %d hint(s) ===\n" name (List.length hints);
      List.iter (fun (h : InlayHint.t) ->
        let label = match h.label with
          | `String s -> s
          | `List _ -> "<parts>"
        in
        Printf.printf "  %d:%d  %s\n" h.position.line h.position.character label
      ) (List.filteri (fun i _ -> i < 6) hints)
  in
  test "arithmetic_proper" "test/contracts/arithmetic_proper.cabol";
  test "fortuna" "examples/aiken/fortuna.cabol";
  test "loop_test" "test/contracts/loop_test.cabol"
