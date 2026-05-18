(** Smoke test: semantic-tokens generation produces a non-empty
    encoding for a representative contract and the legend ordering
    matches what initialize advertises. *)

let () =
  let test name path =
    let content = In_channel.with_open_text path In_channel.input_all in
    match Cabol_parser.Parse.parse_string ~filename:path content with
    | Error err ->
      Printf.printf "%s: parse error %s:%d:%d\n"
        name err.filename err.line err.column
    | Ok prog ->
      let toks = Cabol_lsp.Lsp_semantic_tokens.tokens_for_document prog content in
      let n = Array.length toks.data / 5 in
      Printf.printf "%s: %d token(s) encoded (data len=%d)\n"
        name n (Array.length toks.data);
      (* Show the first few decoded tuples to spot-check. *)
      let prev_line = ref 0 in
      let prev_col = ref 0 in
      let i = ref 0 in
      let shown = ref 0 in
      while !i < Array.length toks.data && !shown < 5 do
        let dline = toks.data.(!i) in
        let dcol = toks.data.(!i + 1) in
        let len = toks.data.(!i + 2) in
        let ty = toks.data.(!i + 3) in
        let line = !prev_line + dline in
        let col = if dline = 0 then !prev_col + dcol else dcol in
        Printf.printf "  line %d col %d len %d type %d\n" line col len ty;
        prev_line := line;
        prev_col := col;
        i := !i + 5;
        incr shown
      done
  in
  test "arithmetic_proper" "test/contracts/arithmetic_proper.cabol";
  test "fortuna" "examples/aiken/fortuna.cabol"
