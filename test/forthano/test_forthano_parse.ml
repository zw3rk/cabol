(** Forthano Wave 0 gates: structured lexing/parsing — [( ... ))] stack
    effects vs comments, [RECORD]/[VARIANT]/[ENUM] declarations,
    [list<T>], hex/signed literals, [\ @test] comments, [INVARIANT]. *)
open OUnit2
module Ast = Cabol_forthano.Forthano.Ast
module Lex = Cabol_forthano.Forthano.Lex
module Parse = Cabol_forthano.Forthano.Parse

let parse src =
  try Ok (Parse.parse_source ~path:"test.4th" src)
  with Ast.Refuse (code, _sp, msg) -> Error (code, msg)

let expect_ok label src =
  match parse src with
  | Ok p -> p
  | Error (code, msg) ->
      assert_failure (Printf.sprintf "%s: parse failed %s: %s" label code msg)

let expect_code label code src =
  match parse src with
  | Ok _ -> assert_failure (label ^ ": expected parse refusal " ^ code)
  | Error (c, _msg) -> assert_equal code c ~msg:label

let test_stack_effect_and_comments _ =
  let src =
    {|RECORD VESTING-DATUM 0 BENEFICIARY:PKH DEADLINE:POSIX END
: VALIDATE ( vesting-datum data -- bool )
  ( a parenthesised comment in the body is skipped )
  DROP \ trailing line comment
  DUP >BENEFICIARY SIGNED-BY?
  SWAP >DEADLINE STARTS-AFTER?
  AND ;
ENTRY SPENDING VALIDATE
|}
  in
  let p = expect_ok "stack-effect" src in
  assert_equal 1 (List.length p.Ast.prog_words);
  let wd = List.hd p.Ast.prog_words in
  assert_equal "validate" wd.Ast.wd_lower;
  assert_equal [ "vesting-datum"; "data" ]
    (List.map fst wd.Ast.wd_effect.Ast.eff_in);
  assert_equal [ "bool" ] (List.map fst wd.Ast.wd_effect.Ast.eff_out);
  (* body: DROP DUP >BENEFICIARY SIGNED-BY? SWAP >DEADLINE STARTS-AFTER? AND *)
  assert_equal 8 (List.length wd.Ast.wd_body)

let test_declarations _ =
  let src =
    {|RECORD ESCROW-DATUM 0 BUYER:PKH SELLER:PKH PRICE:LOV END
ENUM ESCROW-ACTION RELEASE:0 REFUND:1 END
VARIANT TREASURY-ACTION RELEASE:0:FEE-BPS:BPS REFUND:1:DEADLINE:POSIX END
PARAM OWNER PKH
: VALIDATE ( escrow-datum escrow-action -- bool ) DROP FALSE ;
ENTRY SPENDING VALIDATE
INVARIANT RELEASE-PAYS-SELLER ;
|}
  in
  let p = expect_ok "decls" src in
  assert_equal 3 (List.length p.Ast.prog_types);
  let recd = List.hd p.Ast.prog_types in
  assert_equal Ast.Record_kind recd.Ast.td_kind;
  assert_equal 0 recd.Ast.td_tag;
  assert_equal [ "buyer"; "seller"; "price" ]
    (List.map (fun f -> f.Ast.fd_lower) recd.Ast.td_fields);
  let en = List.nth p.Ast.prog_types 1 in
  assert_equal Ast.Enum_kind en.Ast.td_kind;
  assert_equal [ 0; 1 ] (List.map (fun a -> a.Ast.ad_tag) en.Ast.td_arms);
  let var = List.nth p.Ast.prog_types 2 in
  assert_equal Ast.Variant_kind var.Ast.td_kind;
  let a0 = List.nth var.Ast.td_arms 0 in
  assert_equal "release" a0.Ast.ad_lower;
  assert_equal [ "fee-bps" ]
    (List.map (fun f -> f.Ast.fd_lower) a0.Ast.ad_fields);
  assert_equal 1 (List.length p.Ast.prog_params);
  assert_equal "owner" (List.hd p.Ast.prog_params).Ast.pd_lower;
  assert_equal 1 (List.length p.Ast.prog_invariants);
  assert_equal (Some "RELEASE-PAYS-SELLER")
    (List.hd p.Ast.prog_invariants).Ast.inv_name

let test_list_and_literals _ =
  let src =
    {|RECORD BAG 3 ITEMS:LIST<INT> OWNER:PKH END
: F ( list<int> -- int ) DROP -42 0x544b4e ;
: VALIDATE ( bag data -- bool ) DROP TRUE \ @test "example"
  ;
ENTRY SPENDING VALIDATE
|}
  in
  let p = expect_ok "list/lit" src in
  let bag = List.hd p.Ast.prog_types in
  assert_equal 3 bag.Ast.td_tag;
  assert_equal "LIST<INT>" (List.hd bag.Ast.td_fields).Ast.fd_ty_name;
  let f = List.hd p.Ast.prog_words in
  assert_equal [ "list<int>" ] (List.map fst f.Ast.wd_effect.Ast.eff_in);
  (match (List.nth f.Ast.wd_body 1).Ast.s_node with
  | Ast.S_int z -> assert_equal (Z.of_int (-42)) z
  | _ -> assert_failure "expected signed int literal -42");
  (match (List.nth f.Ast.wd_body 2).Ast.s_node with
  | Ast.S_bytes b -> assert_equal "TKN" (Bytes.to_string b)
  | _ -> assert_failure "expected hex literal TKN")

let test_lex_paren_tokens _ =
  let toks =
    Lex.lex ~path:"t.4th"
      "( vesting-datum data -- bool ) \\ @test \"x\"\n-42 0x00ff"
  in
  assert_equal 3 (List.length toks);
  (match (List.hd toks).Lex.tok with
  | Lex.TParen ws ->
      assert_equal [ "vesting-datum"; "data"; "--"; "bool" ] ws
  | _ -> assert_failure "expected structured paren token");
  (match (List.nth toks 1).Lex.tok with
  | Lex.TInt z -> assert_equal (Z.of_int (-42)) z
  | _ -> assert_failure "expected int token after line comment")

let test_parse_errors _ =
  expect_code "odd hex" "FRTH-E-HEX"
    ": F ( int -- int ) 0x123 ;\nENTRY SPENDING F\n";
  expect_code "missing effect" "FRTH-E-EFFECT"
    ": F DROP ;\nENTRY SPENDING F\n";
  expect_code "begin dropped" "FRTH-E-UNBOUNDED"
    ": F ( int -- int ) BEGIN DUP UNTIL ;\nENTRY MINTING F\n"

let test_stray_close_paren _ =
  expect_code "stray close paren" "FRTH-E-LEX"
    ": F ( -- int ) 1 ) ;\nENTRY SPENDING F\n"

let test_string_x_escape _ =
  let toks = Lex.lex ~path:"t.4th" "\"\\x41\" \"\\x41B\" 0x41" in
  (match (List.hd toks).Lex.tok with
  | Lex.TStr b -> assert_equal "A" (Bytes.to_string b)
  | _ -> assert_failure "expected \\x41 string");
  (match (List.nth toks 1).Lex.tok with
  | Lex.TStr b -> assert_equal "AB" (Bytes.to_string b)
  | _ -> assert_failure "expected \\x41B string");
  expect_code "invalid x escape" "FRTH-E-HEX"
    ": F ( -- int ) \"\\xZZ\" ;\nENTRY SPENDING F\n";
  expect_code "truncated x escape" "FRTH-E-HEX"
    ": F ( -- int ) \"\\x4\" ;\nENTRY SPENDING F\n"

let test_effect_requires_sep _ =
  expect_code "missing -- in effect" "FRTH-E-EFFECT"
    ": F ( int int ) DROP ;\nENTRY SPENDING F\n"

let test_empty_input_span _ =
  let p = expect_ok "empty" "" in
  assert_equal 0 p.Ast.prog_span.Cabol_backend.Diagnostic.col_start;
  assert_equal 1 p.Ast.prog_span.Cabol_backend.Diagnostic.line_start


let () =
  run_test_tt_main
    ("forthano_parse" >:::
     [ "stack effect and comments" >:: test_stack_effect_and_comments;
       "declarations" >:: test_declarations;
       "list and literals" >:: test_list_and_literals;
       "lex paren tokens" >:: test_lex_paren_tokens;
       "parse errors" >:: test_parse_errors;
       "stray close paren" >:: test_stray_close_paren;
       "string x escape" >:: test_string_x_escape;
       "effect requires --" >:: test_effect_requires_sep;
       "empty input span" >:: test_empty_input_span ])
