let () = ignore Lsp_test_helper.ready
(** Regression test: [Lsp_semantic_tokens.tokens_for_document]
    produces a well-formed flat encoding (length divisible by 5,
    each token type in legend range). *)

open OUnit2

let parse path =
  let content = In_channel.with_open_text path In_channel.input_all in
  match Cabol_parser.Parse.parse_string ~filename:path content with
  | Error _ -> assert_failure (path ^ ": parse failed")
  | Ok prog -> prog, content

let encoded_well_formed _ =
  let prog, content = parse "test/contracts/arithmetic_proper.cabol" in
  let tokens = Cabol_lsp.Lsp_semantic_tokens.tokens_for_document prog content in
  let len = Array.length tokens.data in
  assert_bool "data array non-empty" (len > 0);
  assert_equal ~printer:string_of_int ~msg:"divisible by 5" 0 (len mod 5);
  (* Each token type field must reference a legend entry (0..4). *)
  let n_types =
    List.length
      (match Cabol_lsp.Lsp_semantic_tokens.legend.tokenTypes with
       | xs -> xs)
  in
  let i = ref 3 in
  while !i < len do
    let ty = tokens.data.(!i) in
    assert_bool
      (Printf.sprintf "tokenType %d out of legend range (0..%d)" ty (n_types - 1))
      (ty >= 0 && ty < n_types);
    i := !i + 5
  done

let fortuna_has_tokens _ =
  let prog, content = parse "examples/aiken/fortuna.cabol" in
  let tokens = Cabol_lsp.Lsp_semantic_tokens.tokens_for_document prog content in
  assert_bool "fortuna should produce tokens" (Array.length tokens.data > 0)

(* R2: a CRLF line comment's token length must not include the
   trailing CR, and lone-CR endings split lines like LF. Comment
   tokens are type 8 in the sibling-frontend legend tail. *)
let decode_tuples data =
  let rec go i line col acc =
    if i + 5 > Array.length data then List.rev acc
    else
      let dline = data.(i) and dcol = data.(i + 1) and len = data.(i + 2)
      and ty = data.(i + 3) in
      let line = line + dline in
      let col = if dline = 0 then col + dcol else dcol in
      go (i + 5) line col ((line, col, len, ty) :: acc)
  in
  go 0 0 0 []

let crlf_comment_token_excludes_cr _ =
  let content = "// hello\r\nvar x: integer;\r\n" in
  let tokens =
    Cabol_lsp.Frontend_adapter.semantic_tokens
      Cabol_lsp.Frontend_kind.Pascard ~filename:"probe.pascard" content
  in
  let comments =
    List.filter (fun (_, _, _, ty) -> ty = 8) (decode_tuples tokens.data)
  in
  assert_bool "a comment token is emitted" (comments <> []);
  (match comments with
   | (_, _, len, _) :: _ ->
       assert_equal ~msg:"comment length excludes trailing CR" 8 len
   | [] -> assert_failure "no comment token")

let lone_cr_comment_token _ =
  let content = "// hello\rvar x: integer;\r" in
  let tokens =
    Cabol_lsp.Frontend_adapter.semantic_tokens
      Cabol_lsp.Frontend_kind.Pascard ~filename:"probe.pascard" content
  in
  let comments =
    List.filter (fun (_, _, _, ty) -> ty = 8) (decode_tuples tokens.data)
  in
  (match comments with
   | (line, _, len, _) :: _ ->
       assert_equal ~msg:"lone-CR comment is on line 0" 0 line;
       assert_equal ~msg:"lone-CR comment length excludes CR" 8 len
   | [] -> assert_failure "no comment token for lone-CR content")

let suite =
  "lsp_semantic_tokens" >::: [
    "well-formed encoding (divisible by 5, types in legend range)"
    >:: encoded_well_formed;
    "fortuna produces non-empty tokens"
    >:: fortuna_has_tokens;
    "CRLF comment token excludes CR (R2)"
    >:: crlf_comment_token_excludes_cr;
    "lone-CR comment token split/length (R2)" >:: lone_cr_comment_token;
  ]

let () = run_test_tt_main suite