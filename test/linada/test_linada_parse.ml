(** LinAda Wave 0 gates: lexer/parser round-trips on all reference
    contracts, 1-based-line/0-based-col spans, bad token/escape
    refusals, bare-[=] refusal, reserved prefixes, tag bounds. *)
open OUnit2
module A = Cabol_linada.Linada.Ast
module Lex = Cabol_linada.Linada.Lex
module L = Cabol_linada.Linada

let root =
  let rec up dir n =
    if n = 0 then Sys.getcwd ()
    else if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else up (Filename.dirname dir) (n - 1)
  in
  up (Sys.getcwd ()) 8

let read_file path = In_channel.with_open_bin path In_channel.input_all

let example_text name =
  let p1 = Filename.concat root ("examples/linada/" ^ name) in
  let p2 = Filename.concat root ("examples/hydra_doom/" ^ name) in
  if Sys.file_exists p1 then read_file p1 else read_file p2

let examples =
  [ "vesting.lina"; "escrow.lina"; "mint_policy.lina"; "treasury_split.lina";
    "payout_invariants.lina" ]

let test_parse_examples _ =
  List.iter
    (fun name ->
      match L.parse_source ~path:name (example_text name) with
      | Ok _ -> ()
      | Error ds ->
          assert_failure
            (name ^ ": " ^ String.concat "; " (List.map (fun d -> d.Cabol_backend.Diagnostic.code) ds)))
    examples

let test_pp_roundtrip _ =
  List.iter
    (fun name ->
      let src = example_text name in
      (match L.parse_source ~path:name src with
      | Error _ -> assert_failure (name ^ ": first parse failed")
      | Ok p1 ->
          let t1 = L.Pp.program_to_string p1 in
          (match L.parse_source ~path:name t1 with
          | Error ds ->
              assert_failure
                (name ^ " reparse: "
                 ^ String.concat "; " (List.map (fun d -> d.Cabol_backend.Diagnostic.code) ds))
          | Ok p2 ->
              let t2 = L.Pp.program_to_string p2 in
              assert_equal ~msg:(name ^ " pp stable") t1 t2)))
    examples

let test_spans _ =
  let toks = Lex.tokenize ~path:"t.lina" "let x = 1;\n let yy = 22;\n" in
  let ident_spans =
    List.filter_map
      (fun t ->
        match t.Lex.kind with
        | Lex.Ident n -> Some (n, t.Lex.span)
        | _ -> None)
      toks
  in
  (match ident_spans with
  | ("x", sx) :: ("yy", sy) :: _ ->
      assert_equal ~msg:"first line is 1-based" 1 sx.Cabol_backend.Diagnostic.line_start;
      assert_equal ~msg:"first col is 0-based" 4 sx.Cabol_backend.Diagnostic.col_start;
      assert_equal ~msg:"second line" 2 sy.Cabol_backend.Diagnostic.line_start;
      assert_equal ~msg:"second col 0-based indent" 5 sy.Cabol_backend.Diagnostic.col_start
  | _ -> assert_failure "unexpected token stream")

let expect_parse_error code src =
  match L.parse_source ~path:"t.lina" src with
  | Ok _ -> assert_failure ("expected parse error " ^ code)
  | Error ds ->
      assert_bool ("expected " ^ code ^ " got " ^ String.concat "," (List.map (fun d -> d.Cabol_backend.Diagnostic.code) ds))
        (List.exists (fun d -> d.Cabol_backend.Diagnostic.code = code) ds)

let test_bad_tokens _ =
  expect_parse_error "LINA-E-LEX" "let x = 1 $ 2;";
  expect_parse_error "LINA-E-LEX" {|let x = "bad\q";|};
  expect_parse_error "LINA-E-LEX" {|let x = "unterminated;|};
  expect_parse_error "LINA-E-LEX" "let x = 0x;"

let test_bare_eq _ =
  expect_parse_error "LINA-E-PARSE-EQ"
    {|validator V { spending validate(own: OwnInput, datum: Data, redeemer: Data) -> Bool { let x = 1 = 2; return true; } }|}

let test_while _ =
  expect_parse_error "LINA-E-WHILE"
    {|validator V { spending validate(own: OwnInput, datum: Data, redeemer: Data) -> Bool { while true { } return true; } }|}

let test_tag_bound _ =
  expect_parse_error "LINA-E-PARSE-TAG"
    {|validator V { datum record D @2147483648 { x: Int } spending validate(own: OwnInput, datum: D, redeemer: Data) -> Bool { return true; } }|}

let test_reserved _ =
  let src =
    {|validator V { spending validate(own: OwnInput, datum: Data, redeemer: Data) -> Bool { let ln_foo = 1; return true; } }|}
  in
  let ds = L.check_diags ~path:"t.lina" src in
  assert_bool "expected LINA-E-RESERVED"
    (List.exists (fun d -> d.Cabol_backend.Diagnostic.code = "LINA-E-RESERVED") ds);
  let src2 =
    {|validator V { spending validate(cir_own: OwnInput, datum: Data, redeemer: Data) -> Bool { return true; } }|}
  in
  let ds2 = L.check_diags ~path:"t.lina" src2 in
  assert_bool "expected LINA-E-RESERVED for cir_ param"
    (List.exists (fun d -> d.Cabol_backend.Diagnostic.code = "LINA-E-RESERVED") ds2)

let test_invariant_and_test_comments _ =
  (* vesting.lina carries an invariant decl and // @test comments *)
  let src = example_text "vesting.lina" in
  match L.parse_source ~path:"vesting.lina" src with
  | Error _ -> assert_failure "vesting parse"
  | Ok p ->
      let has_invariant =
        List.exists
          (function
            | A.TValidator v -> v.v_invariants <> []
            | _ -> false)
          p.A.prog_decls
      in
      assert_bool "vesting declares an invariant" has_invariant;
      let ds = L.check_diags ~path:"vesting.lina" src in
      assert_bool "vesting checks clean" (not (Cabol_backend.Diagnostic.has_error ds))

let suite =
  "linada_parse" >::: [
    "parse all examples" >:: test_parse_examples;
    "pp round-trip" >:: test_pp_roundtrip;
    "1-based lines / 0-based cols" >:: test_spans;
    "bad tokens and escapes" >:: test_bad_tokens;
    "bare = refused in expressions" >:: test_bare_eq;
    "while refused" >:: test_while;
    "tag bound" >:: test_tag_bound;
    "reserved prefixes" >:: test_reserved;
    "invariant + @test comments" >:: test_invariant_and_test_comments;
  ]

let () = run_test_tt_main suite
