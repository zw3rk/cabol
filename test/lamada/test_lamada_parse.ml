(** LamAda Wave 0 gates: lexical grammar (peculiar identifiers, hex
    rules, comments incl. [; @test] compatibility, reserved prefixes)
    and round-trip parsing of all reference contracts. *)
open OUnit2
module A = Cabol_lamada.Lamada.Ast

let root =
  let rec up dir n =
    if n = 0 then Sys.getcwd ()
    else if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else up (Filename.dirname dir) (n - 1)
  in
  up (Sys.getcwd ()) 8

let read_file path = In_channel.with_open_bin path In_channel.input_all

let example_path name =
  let p1 = Filename.concat root ("examples/lamada/" ^ name) in
  let p2 = Filename.concat root ("examples/hydra_doom/" ^ name) in
  if Sys.file_exists p1 then p1 else p2

let forms_of src =
  match Cabol_lamada.Lamada.parse_source ~path:"<test>" src with
  | Ok p -> p
  | Error ds ->
      assert_failure
        (String.concat "; " (List.map Cabol_backend.Diagnostic.to_string ds))

let expect_refuse code src =
  (try
     ignore (Cabol_lamada.Lamada.Lex.read_all ~path:"<test>" src);
     assert_failure ("expected refusal " ^ code)
   with A.Refuse (c, _sp, _msg, _, _) ->
     assert_equal code c ~msg:("refusal code for: " ^ src))

let test_roundtrip _ =
  List.iter
    (fun name ->
      let path = example_path name in
      let src = read_file path in
      let p = forms_of src in
      let text = Cabol_lamada.Lamada.Pp.program_to_string p in
      (* re-parse the pretty form: token identity at S-expression level *)
      let p2 = forms_of text in
      assert_equal p.A.prog_name p2.A.prog_name ~msg:name;
      assert_equal (List.length p.A.prog_decls) (List.length p2.A.prog_decls)
        ~msg:(name ^ " decl count after pp round-trip");
      (* structural equality modulo spans/ids *)
      let rec eq_sx a b =
        match (a.A.sx_node, b.A.sx_node) with
        | A.SInt x, A.SInt y -> Z.equal x y
        | A.SBytes x, A.SBytes y -> Bytes.equal x y
        | A.SStr x, A.SStr y -> x = y
        | A.SBool x, A.SBool y -> x = y
        | A.SIdent x, A.SIdent y -> x = y
        | A.SDefRef x, A.SDefRef y -> x = y
        | A.SList xs, A.SList ys ->
            List.length xs = List.length ys && List.for_all2 eq_sx xs ys
        | _ -> false
      in
      assert_bool (name ^ " structural round-trip")
        (List.for_all2 eq_sx p.A.prog_decls p2.A.prog_decls))
    [
      "vesting.lama"; "escrow.lama"; "mint_policy.lama";
      "treasury_split.lama"; "payout_invariants.lama";
    ]

let test_lexicals _ =
  let src =
    "(module t (define (f a b) (+ a b)) (define (g a) (- a 1)) \
     (define (h a b) (<= a b)) (define (i a b) (>= a b)) \
     (define (j a b) (bytes=? a b)) (define x #t) (define y #f))"
  in
  ignore (forms_of src);
  (* 0x even-length bytes vs #x hex int (odd digit counts allowed) *)
  let fs = Cabol_lamada.Lamada.Lex.read_all ~path:"<t>" "0x544b4e #x1 #xabc" in
  (match List.map (fun s -> s.A.sx_node) fs with
  | [ A.SBytes b; A.SInt one; A.SInt big ] ->
      assert_equal (Bytes.to_string b) "TKN";
      assert_equal one Z.one;
      assert_equal big (Z.of_string "2748")
  | _ -> assert_failure "hex literal shapes");
  expect_refuse "LAMA-E-HEX" "0x123";
  expect_refuse "LAMA-E-HEX" "0xzz";
  (* MED-2/HIGH-4: trailing garbage after #x / #\\ and line numbers *)
  expect_refuse "LAMA-E-HEX" "#x123zzz";
  expect_refuse "LAMA-E-LEX" "#\\aXYZ";
  expect_refuse "LAMA-E-PARSE" "(define x 1]";
  expect_refuse "LAMA-E-PARSE" "[define x 1)";
  ignore (forms_of "(module t (define x 1) #;(define y 2))");
  (try
     ignore (Cabol_lamada.Lamada.Lex.read_all ~path:"<t>" "ok\n#x123zzz");
     assert_failure "expected hex refusal on line 2"
   with A.Refuse (c, sp, _m, _, _) ->
     assert_equal "LAMA-E-HEX" c;
     assert_equal 2 sp.Cabol_backend.Diagnostic.line_start);
  (* identifiers with digits/underscores/separators *)
  let fs2 = Cabol_lamada.Lamada.Lex.read_all ~path:"<t>" "1_000_000 -42" in
  (match List.map (fun s -> s.A.sx_node) fs2 with
  | [ A.SInt a; A.SInt b ] ->
      assert_equal a (Z.of_string "1000000");
      assert_equal b (Z.of_string "-42")
  | _ -> assert_failure "int shapes");
  (* -> lexes as a peculiar identifier *)
  let fs3 = Cabol_lamada.Lamada.Lex.read_all ~path:"<t>" "(-> int int)" in
  (match fs3 with
  | [ { A.sx_node = A.SList (h :: _); _ } ] ->
      assert_equal (A.name_of h) (Some "->")
  | _ -> assert_failure "-> lexing")

let test_comments _ =
  let plain = "(module t (define x 1) (define y 2))" in
  let commented =
    "(module t ;; @test inline\n\
    \  #| block #| nested |# still comment |#\n\
    \  (define x 1) #;(define ignored 99)\n\
    \  ;; @set redeemer 0\n  (define y 2) ;; @end\n)"
  in
  let a = forms_of plain and b = forms_of commented in
  assert_equal (List.length a.A.prog_decls) (List.length b.A.prog_decls);
  (* ; @test compatibility: same S-expressions modulo spans *)
  let strip = function
    | { A.sx_node = A.SList xs; _ } -> List.map (fun s -> Cabol_lamada.Lamada.Pp.to_string s) xs
    | s -> [ Cabol_lamada.Lamada.Pp.to_string s ]
  in
  assert_bool "commented == plain decls"
    (List.for_all2 (fun x y -> strip x = strip y) a.A.prog_decls b.A.prog_decls)

let test_refusals _ =
  expect_refuse "LAMA-E-RESERVED" "(module t (define (f cir_x) 1))";
  expect_refuse "LAMA-E-RESERVED" "(module t (define lama$0 1))";
  expect_refuse "LAMA-E-RESERVED" "(module t (define lamada$9 1))";
  expect_refuse "LAMA-E-LEX" "(module t \"unterminated";
  expect_refuse "LAMA-E-LEX" "#| unterminated";
  expect_refuse "LAMA-E-PARSE" "(module t (define x 1)"

let test_strings_bytes _ =
  let fs =
    Cabol_lamada.Lamada.Lex.read_all ~path:"<t>"
      "\"hi\\n\" #\"\\x54\\x4b\\x4e\" #\\a"
  in
  (match List.map (fun s -> s.A.sx_node) fs with
  | [ A.SStr s; A.SBytes b; A.SInt c ] ->
      assert_equal s "hi\n";
      assert_equal (Bytes.to_string b) "TKN";
      assert_equal c (Z.of_int (Char.code 'a'))
  | _ -> assert_failure "string/bytes/char shapes")

let test_reader_sugar _ =
  let pp1 src =
    match Cabol_lamada.Lamada.Lex.read_all ~path:"<t>" src with
    | [ sx ] -> Cabol_lamada.Lamada.Pp.to_string sx
    | _ -> assert_failure ("expected one datum: " ^ src)
  in
  assert_equal "(quote x)" (pp1 "'x");
  assert_equal "(quote (a b))" (pp1 "'(a b)");
  assert_equal "(quasiquote (a (unquote b) (unquote-splicing c)))"
    (pp1 "`(a ,b ,@c)");
  assert_equal "(quasiquote x)" (pp1 "`x");
  assert_equal "(unquote x)" (pp1 ",x");
  assert_equal "(unquote-splicing xs)" (pp1 ",@xs");
  (* nested quasiquote keeps depth structure *)
  assert_equal
    "(quasiquote (a (quasiquote (b (unquote c) (unquote (unquote (d)))))))"
    (pp1 "`(a `(b ,c ,,(d)))");
  (* sugar span covers the whole prefixed datum *)
  (match Cabol_lamada.Lamada.Lex.read_all ~path:"<t>" "'(a b)" with
  | [ sx ] ->
      assert_equal 0 sx.A.sx_span.Cabol_backend.Diagnostic.col_start;
      assert_equal 6 sx.A.sx_span.Cabol_backend.Diagnostic.col_end
  | _ -> assert_failure "quote span");
  (* bare , at end of input refuses cleanly *)
  expect_refuse "LAMA-E-PARSE" "`(a ,";
  expect_refuse "LAMA-E-PARSE" ",@"

let () =
  run_test_tt_main
    ("lamada_parse" >:::
     [
       "reader sugar quote/quasiquote/unquote" >:: test_reader_sugar;
       "roundtrip contracts" >:: test_roundtrip;
       "lexicals" >:: test_lexicals;
       "comments incl ; @test" >:: test_comments;
       "refusals" >:: test_refusals;
       "strings and bytes" >:: test_strings_bytes;
     ])
