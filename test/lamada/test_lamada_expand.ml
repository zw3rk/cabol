(** LamAda Wave 1 macro gates: true hygiene (definition-site refs via
    [SDefRef], pattern-binder non-capture, binding-sensitive literals),
    ellipsis errors, incremental node-budget DoS defence (10-way
    7-deep fan-out), and entry-point protection. *)
open OUnit2
module A = Cabol_lamada.Lamada.Ast

let expand_src src =
  let p =
    match Cabol_lamada.Lamada.parse_source ~path:"<test>" src with
    | Ok p -> p
    | Error ds ->
        assert_failure
          (String.concat "; " (List.map Cabol_backend.Diagnostic.to_string ds))
  in
  Cabol_lamada.Lamada.Expand.expand_decls p.A.prog_decls

let expect_refuse_code code src =
  (try
     ignore (expand_src src);
     assert_failure ("expected refusal " ^ code)
   with A.Refuse (c, _sp, _msg) -> assert_equal code c)

let rec find_calls name = function
  | { A.sx_node = A.SList (h :: args); _ } ->
      let here =
        match A.name_of h with Some n when n = name -> [ h ] | _ -> []
      in
      here @ List.concat_map (find_calls name) args
  | { A.sx_node = A.SList xs; _ } -> List.concat_map (find_calls name) xs
  | _ -> []

let rec find_lets = function
  | { A.sx_node = A.SList (h :: binds :: body); _ } when A.name_of h = Some "let" ->
      (binds, body)
      :: (List.concat_map find_lets body
          @ List.concat_map find_lets (match A.list_of binds with Some bs -> bs | None -> []))
  | { A.sx_node = A.SList xs; _ } -> List.concat_map find_lets xs
  | _ -> []

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    if i + n > h then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  go 0

let test_definition_site_hygiene _ =
  (* helper is a top-level define; the use site shadows `helper` with a
     local let. The template reference must stay definition-site. *)
  let decls =
    expand_src
      {| (module t
           (define (helper x) (+ x 1))
           (define-syntax-rule (m y) (helper y))
           (define (f) (let ((helper (lambda (z) 999))) (m 10)))) |}
  in
  let heads = List.concat_map (find_calls "helper") decls in
  assert_bool "template helper ref is a DefRef"
    (List.exists
       (fun h -> match h.A.sx_node with A.SDefRef "helper" -> true | _ -> false)
       heads);
  let lets = List.concat_map find_lets decls in
  let body_heads =
    List.concat_map
      (fun (_binds, body) -> List.concat_map (find_calls "helper") body)
      lets
  in
  assert_bool "let-body helper call is definition-site (not captured)"
    (body_heads <> []
     && List.for_all
          (fun h ->
            match h.A.sx_node with A.SDefRef "helper" -> true | _ -> false)
          body_heads)

let test_pattern_binder_non_capture _ =
  (* (with-v x): the pattern var x becomes the let binder; the template's
     own free x (global 42) must not be captured by that binder. *)
  let decls =
    expand_src
      {| (module t
           (define x 42)
           (define-syntax-rule (with-v v) (let ((v 1)) (+ v x)))
           (define (f) (with-v x))) |}
  in
  let lets = List.concat_map find_lets decls in
  assert_bool "found expanded let" (lets <> []);
  let (_binds, body) = List.hd lets in
  let body_text =
    String.concat " " (List.map Cabol_lamada.Lamada.Pp.to_string body)
  in
  ignore body_text;
  (* body is (+ x x): first x is the (user) bound var, second must be
     a definition-site DefRef *)
  let plus_heads = List.concat_map (find_calls "+") decls in
  assert_bool "plus present" (plus_heads <> []);
  let args =
    match List.hd decls with _ -> ()
  in
  ignore args;
  (* walk all (+) calls and inspect second argument of the with-v one *)
  let rec find_plus = function
    | { A.sx_node = A.SList (h :: [ a; b ]); _ } when A.name_of h = Some "+" ->
        [ (a, b) ] @ List.concat_map find_plus [ a; b ]
    | { A.sx_node = A.SList xs; _ } -> List.concat_map find_plus xs
    | _ -> []
  in
  let plusses = List.concat_map find_plus decls in
  assert_bool "second + arg is DefRef x (non-captured)"
    (List.exists
       (fun (_a, b) ->
         match b.A.sx_node with A.SDefRef "x" -> true | _ -> false)
       plusses)

let test_binding_sensitive_literals _ =
  let decls =
    expand_src
      {| (module t
           (define-syntax sw
             (syntax-rules (lit)
               ((_ lit) 1)
               ((_ other) 2)))
           (define (f) (sw lit))
           (define (g) (let ((lit 5)) (sw lit)))) |}
  in
  let text =
    String.concat "\n" (List.map Cabol_lamada.Lamada.Pp.to_string decls)
  in
  assert_bool "free lit matches literal clause" (contains text "(f) 1");
  assert_bool "bound lit does not match (binding, not spelling)"
    (contains text "(sw lit) 0" || contains text "(sw lit) 2" || contains text "2")
    ;
  assert_bool "bound use expanded to 2" (contains text "(let ((lit 5)) 2)")

let test_ellipsis_errors _ =
  (* mismatched ellipsis lengths *)
  expect_refuse_code "LAMA-E-MACRO-ELLIPSIS"
    {| (module t
         (define-syntax-rule (bad (a ...) (b ...)) ((list a b) ...))
         (define (f) (bad (1 2) (3)))) |};
  (* unbound ellipsis depth: y is not repeated in the pattern *)
  expect_refuse_code "LAMA-E-MACRO-ELLIPSIS"
    {| (module t
         (define-syntax-rule (u y) (begin y ...))
         (define (f) (u 1))) |};
  (* zero-variable repeated template *)
  expect_refuse_code "LAMA-E-MACRO-ELLIPSIS"
    {| (module t
         (define-syntax-rule (z y) ((+) ...))
         (define (f) (z 1))) |}

let test_ellipsis_ok _ =
  let decls =
    expand_src
      {| (module t
           (define-syntax-rule (sum2 xs ...) (+ xs ...))
           (define (f) (sum2 1 2 3))) |}
  in
  let text =
    String.concat "\n" (List.map Cabol_lamada.Lamada.Pp.to_string decls)
  in
  assert_bool "ellipsis replication" (contains text "(+ 1 2 3)")

let test_fanout_bomb _ =
  (* 10-way fan-out nested 7 deep: 10^7 nodes naive; the incremental
     node budget must refuse instantly with LAMA-E-MACRO-FUEL. *)
  let src =
    {| (module t
         (define-syntax-rule (b x) (begin x x x x x x x x x x))
         (define (f) (b (b (b (b (b (b (b 1))))))))) |}
  in
  let t0 = Sys.time () in
  (try
     ignore (expand_src src);
     assert_failure "fan-out bomb must be refused"
   with A.Refuse (c, _sp, _msg) ->
     assert_equal "LAMA-E-MACRO-FUEL" c;
     assert_bool "bomb refused fast" (Sys.time () -. t0 < 5.0))

let test_self_expanding _ =
  (try
     ignore
       (expand_src
          {| (module t
               (define-syntax-rule (loop x) (loop x))
               (define (f) (loop 1))) |});
     assert_failure "self-expanding macro must terminate by budget"
   with A.Refuse (c, _sp, _msg) ->
     assert_bool "fuel or depth"
       (c = "LAMA-E-MACRO-FUEL" || c = "LAMA-E-MACRO-DEPTH"))

let test_entry_protection _ =
  expect_refuse_code "LAMA-E-ENTRY"
    {| (module t
         (define-syntax-rule (mk) (define-validator v spending ((d data) (r data)) #t))
         (mk)) |};
  expect_refuse_code "LAMA-E-MACRO-FORM"
    {| (module t
         (define-syntax-rule (qq x) (+ ,x 1))
         (define (f) (qq 1))) |}

let test_define_syntax_multi_clause _ =
  let decls =
    expand_src
      {| (module t
           (define-syntax pick
             (syntax-rules ()
               ((_ 0) #f)
               ((_ n) n)))
           (define (f) (pick 0))
           (define (g) (pick 7))) |}
  in
  let text =
    String.concat "\n" (List.map Cabol_lamada.Lamada.Pp.to_string decls)
  in
  assert_bool "clause 0" (contains text "(f) #f");
  assert_bool "clause n" (contains text "(g) 7")

let () =
  run_test_tt_main
    ("lamada_expand" >:::
     [
       "definition-site hygiene" >:: test_definition_site_hygiene;
       "pattern-binder non-capture" >:: test_pattern_binder_non_capture;
       "binding-sensitive literals" >:: test_binding_sensitive_literals;
       "ellipsis errors" >:: test_ellipsis_errors;
       "ellipsis ok" >:: test_ellipsis_ok;
       "fan-out bomb fuel" >:: test_fanout_bomb;
       "self-expanding terminates" >:: test_self_expanding;
       "entry protection + quasiquote" >:: test_entry_protection;
       "multi-clause syntax-rules" >:: test_define_syntax_multi_clause;
     ])
