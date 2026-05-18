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

let suite =
  "lsp_semantic_tokens" >::: [
    "well-formed encoding (divisible by 5, types in legend range)"
    >:: encoded_well_formed;
    "fortuna produces non-empty tokens"
    >:: fortuna_has_tokens;
  ]

let () = run_test_tt_main suite