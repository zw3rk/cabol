(** AdaTalk parser gates: Smalltalk-80 precedence (unary > binary
    left-to-right > keyword > cascade), cascades, blocks, symbols,
    radix literals, 1-based spans, pp round-trip, refusals. *)
open OUnit2
module A = Cabol_adatalk.Adatalk
module Ast = Cabol_adatalk.Adatalk.Ast

let root =
  let rec up dir n =
    if n = 0 then Sys.getcwd ()
    else if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else up (Filename.dirname dir) (n - 1)
  in
  up (Sys.getcwd ()) 8

let read_file path =
  try In_channel.with_open_bin path In_channel.input_all with _ -> ""

let example_texts =
  [ "examples/adatalk/vesting.atalk";
    "examples/adatalk/escrow.atalk";
    "examples/adatalk/mint_policy.atalk";
    "examples/adatalk/treasury_split.atalk";
    "examples/hydra_doom/payout_invariants.atalk" ]
  |> List.map (fun rel ->
      (rel, read_file (Filename.concat root rel)))

let header =
  "Validator subclass: #T\n    instanceVariableNames: ''\n    \
   classVariableNames: ''\n    poolDictionaries: ''\n    category: 'T'!\n"

let wrap body =
  header ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n"
  ^ body ^ "\n! !\n"

let parse_ok src =
  match A.parse_source ~path:"t.atalk" src with
  | Ok p -> p
  | Error ds ->
      assert_failure
        (String.concat "; " (List.map Cabol_backend.Diagnostic.to_string ds))

let parse_err_code src =
  match A.parse_source ~path:"t.atalk" src with
  | Ok _ -> None
  | Error ds ->
      (match ds with d :: _ -> Some d.Cabol_backend.Diagnostic.code | [] -> None)

let first_method_body prog =
  match A.Ast.all_methods prog with
  | m :: _ -> m.m_body
  | [] -> assert_failure "no methods"

let enode (e : Ast.expr) = e.e_node

let ret_expr = function
  | [] -> assert_failure "expected ^ expr (empty body)"
  | s :: _ -> (
      match enode s with
      | Ast.EReturn e -> e
      | _ -> assert_failure "expected ^ expr")

let unwrap_return stmts = ret_expr stmts

let test_binary_left_assoc _ =
  (* Smalltalk-80: a + b * c == ((a + b) * c) *)
  let p = parse_ok (wrap "^ 1 + 2 * 3") in
  let e = unwrap_return (first_method_body p) in
  (match enode e with
  | Ast.ESend { sel = "*"; recv; args = [ _ ] } ->
      (match recv.e_node with
      | Ast.ESend { sel = "+"; _ } -> ()
      | _ -> assert_failure "binary must be left-associative ((1+2)*3)")
  | _ -> assert_failure "outer send must be *")

let test_unary_tightest _ =
  (* a + b size parses as a + (b size): outer +, arg is unary send *)
  let p =
    parse_ok
      (wrap "| tx |\n tx := self txInfo.\n^ 1 + tx signatories size")
  in
  let body = first_method_body p in
  let e = ret_expr (List.rev body) in
  (match enode e with
  | Ast.ESend { sel = "+"; args = [ arg ]; _ } ->
      (match arg.e_node with
      | Ast.ESend { sel = "size"; _ } -> ()
      | _ -> assert_failure "unary size must bind tighter than binary +")
  | _ -> assert_failure "outer send must be +")

let test_keyword_below_binary _ =
  (* tx foo: 1 + 2 : the + is inside the keyword argument *)
  let p = parse_ok (wrap "| tx |\n^ tx foo: 1 + 2") in
  let e = ret_expr (List.rev (first_method_body p)) in
  (match enode e with
  | Ast.ESend { sel = "foo:"; args = [ arg ]; _ } ->
      (match arg.e_node with
      | Ast.ESend { sel = "+"; _ } -> ()
      | _ -> assert_failure "keyword argument must be a binary expr")
  | _ -> assert_failure "outer send must be foo:")

let test_cascade _ =
  let p =
    parse_ok
      (wrap
         "| tx |\n tx := self txInfo.\n\
          ^ tx checkSigner: datum beneficiary; checkStartsStrictlyAfter: datum deadline")
  in
  let e = ret_expr (List.rev (first_method_body p)) in
  (match enode e with
  | Ast.ECascade { recv; first_sel; rest; _ } ->
      assert_equal "checkSigner:" first_sel;
      assert_equal [ "checkStartsStrictlyAfter:" ]
        (List.map (fun (s, _, _) -> s) rest);
      (match recv.e_node with Ast.EVar "tx" -> () | _ -> assert_failure "cascade recv")
  | _ -> assert_failure "expected cascade")

let test_and_value_parse _ =
  (* a and: [b] value parses as a and: ([b] value) — the BLK04 trap *)
  let p = parse_ok (wrap "^ true and: [ false ] value") in
  let e = unwrap_return (first_method_body p) in
  (match enode e with
  | Ast.ESend { sel = "and:"; args = [ arg ]; _ } ->
      (match arg.e_node with
      | Ast.ESend { sel = "value"; recv; _ } ->
          (match recv.e_node with
          | Ast.EBlockLit _ -> ()
          | _ -> assert_failure "value receiver must be the block")
      | _ -> assert_failure "and: argument must be the eager value send")
  | _ -> assert_failure "outer send must be and:")

let test_blocks_symbols_radix _ =
  let p =
    parse_ok
      (wrap
         "^ (16rFF = 255) and: [ (2r101 = 5) and: [ #Answer = #Answer ] ]")
  in
  let e = unwrap_return (first_method_body p) in
  let rec has_radix e =
    match enode e with
    | Ast.EInt n -> Z.equal n (Z.of_int 255)
    | Ast.ESend { recv; args; _ } ->
        has_radix recv || List.exists has_radix args
    | Ast.EBlockLit blk -> List.exists has_radix blk.blk_body
    | _ -> false
  in
  assert_bool "16rFF must lex as 255" (has_radix e);
  let p2 = parse_ok (wrap "^ $A = 65 and: [ 'it''s' = 'it''s' ]") in
  let e2 = unwrap_return (first_method_body p2) in
  let rec tr_char e =
    match enode e with
    | Ast.EChar c -> c = Char.code 'A'
    | Ast.ESend { recv; args; _ } ->
        tr_char recv || List.exists tr_char args
    | Ast.EBlockLit blk -> List.exists tr_char blk.blk_body
    | Ast.ECascade { recv; first_args; rest; _ } ->
        tr_char recv
        || List.exists tr_char first_args
        || List.exists (fun (_, a, _) -> List.exists tr_char a) rest
    | _ -> false
  in
  let rec tr_str s e =
    match enode e with
    | Ast.EStr x -> x = s
    | Ast.ESend { recv; args; _ } ->
        tr_str s recv || List.exists (tr_str s) args
    | Ast.EBlockLit blk -> List.exists (tr_str s) blk.blk_body
    | Ast.ECascade { recv; first_args; rest; _ } ->
        tr_str s recv
        || List.exists (tr_str s) first_args
        || List.exists (fun (_, a, _) -> List.exists (tr_str s) a) rest
    | _ -> false
  in
  assert_bool "$A must parse as EChar 'A' (code 65)" (tr_char e2);
  assert_bool "'it''s' must parse as EStr \"it's\"" (tr_str "it's" e2)

let test_spans_1_based _ =
  let src = wrap "^ true" in
  let p = parse_ok src in
  let m = List.hd (Ast.all_methods p) in
  assert_bool "method span line must be >= 1"
    (m.m_span.Cabol_backend.Diagnostic.line_start >= 1);
  assert_bool "method span line must be the header line"
    (m.m_span.Cabol_backend.Diagnostic.line_start = 7)

let test_refusals _ =
  assert_equal (Some "TALK-E-PARSE01")
    (parse_err_code (wrap "^ 1 == 1"));
  assert_equal (Some "TALK-E-LEX")
    (parse_err_code (header ^ "!T methodsFor: 'v'!\nvalidate: d \n^ 'abc"));
  assert_equal (Some "TALK-E-LEX")
    (parse_err_code (wrap "\"unterminated comment\n^ true"));
  (* stray character must refuse, not hang *)
  assert_equal (Some "TALK-E-LEX")
    (parse_err_code (wrap ("^ " ^ String.make 1 (Char.chr 1))))

let test_comments_do_not_nest _ =
  (* Smalltalk comments end at the next quote (no nesting): the text
     between the second and third quotes is code again. *)
  let p =
    parse_ok (wrap "\"outer \"inner. \"still comment\"\n^ true")
  in
  let body = first_method_body p in
  (match body with
  | [ s1; s2 ] ->
      (match s1.e_node with
      | Ast.EVar "inner" -> ()
      | _ -> assert_failure "comment must end at the next quote");
      (match s2.e_node with
      | Ast.EReturn { e_node = Ast.EBool true; _ } -> ()
      | _ -> assert_failure "expected ^ true after non-nesting comment")
  | _ -> assert_failure "expected [inner. ^ true] body");
  (* Unterminated comment points at the opening quote. *)
  let src = wrap "\"unterminated\n^ true" in
  (match A.parse_source ~path:"t.atalk" src with
  | Ok _ -> assert_failure "unterminated comment must refuse"
  | Error ds ->
      (match ds with
      | d :: _ ->
          assert_equal "TALK-E-LEX" d.Cabol_backend.Diagnostic.code;
          assert_bool "comment span starts at opening quote"
            (match d.Cabol_backend.Diagnostic.primary with
            | Some loc -> loc.Cabol_backend.Diagnostic.line_start = 8
            | None -> false)
      | [] -> assert_failure "expected diagnostic"))

let test_pp_roundtrip _ =
  List.iter
    (fun (rel, src) ->
      let p1 = parse_ok src in
      let s1 = A.Pp.to_string p1 in
      let p2 = parse_ok s1 in
      let s2 = A.Pp.to_string p2 in
      assert_equal ~msg:(rel ^ " pp round-trip") s1 s2)
    example_texts

let test_examples_parse _ =
  List.iter
    (fun (rel, src) ->
      let p = parse_ok src in
      assert_bool (rel ^ " has methods") (Ast.all_methods p <> []))
    example_texts

let test_binary_method_header _ =
  let src =
    header
    ^ "!T methodsFor: 'ops'!\n>= other\n    ^ true\n! !\n"
  in
  let p = parse_ok src in
  (match Ast.all_methods p with
  | [ m ] ->
      assert_equal ">=" m.m_selector;
      assert_equal [ "other" ] m.m_params
  | _ -> assert_failure "binary method header")


let test_negative_literals _ =
  let e = unwrap_return (first_method_body (parse_ok (wrap "^ -7"))) in
  (match enode e with
  | Ast.EInt n -> assert_bool "-7 value" (Z.equal n (Z.of_int (-7)))
  | _ -> assert_failure "-7 must lex as a negative literal");
  (* 1 - -7 : binary minus with a negative literal argument *)
  let p = parse_ok (wrap "^ 1 - -7") in
  let e = unwrap_return (first_method_body p) in
  (match enode e with
  | Ast.ESend { sel = "-"; args = [ a ]; _ } ->
      (match enode a with
      | Ast.EInt n -> assert_bool "rhs -7" (Z.equal n (Z.of_int (-7)))
      | _ -> assert_failure "rhs must be literal -7")
  | _ -> assert_failure "expected binary -");
  (* 1 -7 : value-ending token before '-' keeps binary reading *)
  let p = parse_ok (wrap "^ 1 -7") in
  let e = unwrap_return (first_method_body p) in
  (match enode e with
  | Ast.ESend { sel = "-"; args = [ a ]; _ } ->
      (match enode a with
      | Ast.EInt n -> assert_bool "rhs +7" (Z.equal n (Z.of_int 7))
      | _ -> assert_failure "rhs must be literal 7")
  | _ -> assert_failure "expected binary -");
  (* '- 7' with a space is not a literal *)
  assert_equal (Some "TALK-E-PARSE01") (parse_err_code (wrap "^ - 7"))

let test_strict_bar_dot _ =
  assert_equal (Some "TALK-E-PARSE01")
    (parse_err_code
       (wrap "| tx |\n tx := self txInfo.\n\
              ^ (tx outputs select: [ :o o lovelace > 0 ]) size = 0"));
  assert_equal (Some "TALK-E-PARSE01")
    (parse_err_code (wrap "^ true ^ false"));
  assert_equal (Some "TALK-E-PARSE01")
    (parse_err_code (wrap "| x |\n x := 1\n^ x = 1"))

let test_paren_cascade _ =
  (* ((tx outputs); size) must not cascade onto tx *)
  assert_equal (Some "TALK-E-PARSE01")
    (parse_err_code
       (wrap "| tx |\n tx := self txInfo.\n^ ((tx outputs); size) = 0"));
  (* bare primary cascade has no first send *)
  assert_equal (Some "TALK-E-PARSE01")
    (parse_err_code (wrap "| x |\n x := 1.\n^ x; size"))

let test_hash_paren_symbol _ =
  ignore (parse_ok (wrap "^ #(a(b)c) = #(a(b)c)"));
  ignore (parse_ok (wrap "^ #('x)y') = #('x)y')"));
  let p = parse_ok (wrap "^ #'bad-field)name' = #'bad-field)name'") in
  let s1 = A.Pp.to_string p in
  assert_bool "pp quotes non-identifier symbols"
    (let n = String.length "#'bad-field)name'" in
     let rec go i =
       i + n > String.length s1 && false
       || (i + n <= String.length s1
           && (String.sub s1 i n = "#'bad-field)name'" || go (i + 1)))
     in
     go 0);
  let p2 = parse_ok s1 in
  assert_equal s1 (A.Pp.to_string p2)

let test_split_words_ws _ =
  let src =
    "Validator subclass: #T\n    instanceVariableNames: 'a\tb\nc  d'\n    \
     classVariableNames: ''\n    poolDictionaries: ''\n    category: 'T'!\n"
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ true\n! !\n"
  in
  let p = parse_ok src in
  (match p.prog_classes with
  | c :: _ -> assert_equal [ "a"; "b"; "c"; "d" ] c.c_ivars
  | [] -> assert_failure "no class")

let test_paren_cascade_yourself _ =
  (* N3: (expr); yourself must NOT silently rebind the cascade
     receiver to the inner receiver — refuse it outright. *)
  assert_equal (Some "TALK-E-PARSE01")
    (parse_err_code (wrap "^ ((1 + 2); yourself)"));
  assert_equal (Some "TALK-E-PARSE01")
    (parse_err_code (wrap "^ ((1 + 2); yourself; + 10) = 13"));
  (* Positive controls: yourself as a plain unary send, and a real
     cascade whose first send is not parenthesised. *)
  ignore (parse_ok (wrap "^ ((1 + 2) yourself) = 3"));
  ignore
    (parse_ok
       (wrap
          "| tx |\n tx := self txInfo.\n\
           ^ (tx checkSigner: datum beneficiary; yourself) \
           signedBy: datum beneficiary"))

let test_cascade_binary_minus _ =
  (* N8: after ';' a '-' is a cascaded binary selector, never the
     sign of a negative literal — for both `- 2` and `-2`. *)
  List.iter
    (fun minus ->
      let p =
        parse_ok
          (wrap ("| x |\n x := 1.\n x + 1; " ^ minus ^ ".\n^ x = 1"))
      in
      let body = first_method_body p in
      assert_bool
        ("cascade binary minus (" ^ minus ^ ")")
        (List.exists
           (fun s ->
             match enode s with
             | Ast.ECascade { first_sel; rest; _ } ->
                 first_sel = "+"
                 && List.map (fun (s2, _, _) -> s2) rest = [ "-" ]
             | _ -> false)
           body))
    [ "- 2"; "-2" ]

let test_literal_bits _ =
  assert_equal (Some "TALK-E-LEX")
    (parse_err_code (wrap ("^ 16r" ^ String.make 80 'F')));
  ignore (parse_ok (wrap ("^ 16r" ^ String.make 63 'F' ^ " = 0")))

let () =
  run_test_tt_main
    ("adatalk_parse" >:::
     [ "binary left-assoc" >:: test_binary_left_assoc;
       "unary tightest" >:: test_unary_tightest;
       "keyword below binary" >:: test_keyword_below_binary;
       "cascade" >:: test_cascade;
       "and: value trap parse" >:: test_and_value_parse;
       "blocks symbols radix" >:: test_blocks_symbols_radix;
       "spans 1-based" >:: test_spans_1_based;
       "refusals" >:: test_refusals;
       "comments do not nest (no hang)" >:: test_comments_do_not_nest;
       "pp round-trip" >:: test_pp_roundtrip;
       "examples parse" >:: test_examples_parse;
       "binary method header" >:: test_binary_method_header;
       "negative literals" >:: test_negative_literals;
       "strict bar and dot" >:: test_strict_bar_dot;
       "paren cascade refused" >:: test_paren_cascade;
       "hash-paren symbols and pp quoting" >:: test_hash_paren_symbol;
       "split words on all whitespace" >:: test_split_words_ws;
       "integer literal 256-bit bound" >:: test_literal_bits;
       "N3 parenthesised cascade yourself refused" >:: test_paren_cascade_yourself;
       "N8 cascade binary minus lexing" >:: test_cascade_binary_minus ])
