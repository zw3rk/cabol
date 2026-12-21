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
   with A.Refuse (c, _sp, _msg, _, _) -> assert_equal code c)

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
  assert_bool "bound use expanded to 2" (contains text "(let ((lit 5)) 2)");
  assert_bool "free use did not expand to 2"
    (not (contains text "(f) 2"))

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
   with A.Refuse (c, _sp, _msg, _, _) ->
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
   with A.Refuse (c, _sp, _msg, _, _) ->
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

let pp_decls decls = String.concat "\n" (List.map Cabol_lamada.Lamada.Pp.to_string decls)

let test_crit2_hygiene _ =
  (* let RHS uses OUTER binding: template (let ((x (+ x 1))) x) with use-site x
     must keep RHS x as the pattern-supplied outer reference, not renamed binder *)
  let decls = expand_src {|
    (module t
      (define-syntax-rule (inc y) (let ((x (+ y 1))) x))
      (define (f) (inc 5))) |} in
  let text = pp_decls decls in
  assert_bool "let RHS uses outer y (not renamed binder)"
    (contains text "(+ 5 1)" && not (contains text "(+ lama$"));
  (* let* sequential threading inside template (NEW-CRIT-2): binder
     gensyms, the second RHS reference, and the body reference must
     all agree pairwise. *)
  let decls2 = expand_src {|
    (module t
      (define-syntax-rule (seq y) (let* ((a y) (b (+ a 1))) b))
      (define (f) (seq 7))) |} in
  let text2 = pp_decls decls2 in
  assert_bool "let* sequential" (contains text2 "(let*");
  let rec find_letstars = function
    | { A.sx_node = A.SList (h :: binds :: body); _ } when A.name_of h = Some "let*" ->
        (binds, body)
        :: (List.concat_map find_letstars body
            @ List.concat_map find_letstars
                (match A.list_of binds with Some bs -> bs | None -> []))
    | { A.sx_node = A.SList xs; _ } -> List.concat_map find_letstars xs
    | _ -> []
  in
  let letstars = List.concat_map find_letstars decls2 in
  assert_bool "expanded let* found" (letstars <> []);
  let (binds2, body2) = List.hd letstars in
  let bind_list = match A.list_of binds2 with Some bs -> bs | None -> [] in
  let binder_of b =
    match A.list_of b with
    | Some (nm :: _) -> (match A.name_of nm with Some n -> n | None -> "")
    | _ -> ""
  in
  let rhs_of b =
    match A.list_of b with Some (_ :: rhs) -> rhs | _ -> []
  in
  assert_bool "let* has two binders" (List.length bind_list = 2);
  let gensym_a = binder_of (List.nth bind_list 0) in
  let gensym_b = binder_of (List.nth bind_list 1) in
  assert_bool "binders are distinct gensyms"
    (gensym_a <> "" && gensym_b <> "" && gensym_a <> gensym_b
     && contains gensym_a "lama$" && contains gensym_b "lama$");
  let rec idents_in acc sx =
    match sx.A.sx_node with
    | A.SIdent n | A.SDefRef n -> n :: acc
    | A.SList xs -> List.fold_left idents_in acc xs
    | _ -> acc
  in
  let second_rhs_idents = List.fold_left idents_in [] (rhs_of (List.nth bind_list 1)) in
  assert_bool "second RHS references first binder gensym"
    (List.mem gensym_a second_rhs_idents);
  let body_idents = List.fold_left idents_in [] body2 in
  assert_bool "body references second binder gensym"
    (List.mem gensym_b body_idents);
  assert_bool "body does not reference first binder gensym"
    (not (List.mem gensym_a body_idents));
  (* macro-to-macro under use-site shadow still expands (SDefRef before bound) *)
  let decls3 = expand_src {|
    (module t
      (define-syntax-rule (m1 x) (+ x 1))
      (define-syntax-rule (m2 y) (m1 y))
      (define (f) (let ((m1 (lambda (z) 999))) (m2 10)))) |} in
  let text3 = pp_decls decls3 in
  assert_bool "macro-to-macro expands despite shadow" (contains text3 "(+ 10 1)");
  (* syntax-rules literal referenced in template expands to the literal *)
  let decls4 = expand_src {|
    (module t
      (define-syntax sw (syntax-rules (lit) ((_ lit) lit) ((_ other) 2)))
      (define (f) (sw lit))) |} in
  assert_bool "literal clause template is the literal"
    (contains (pp_decls decls4) "(f) lit");
  (* NEW-MED-1: pattern head bound as pattern variable must not break
     matching ((m m) invoked as (m 5)) *)
  let decls_mm = expand_src {|
    (module t
      (define-syntax-rule (m m) (+ m 1))
      (define (f) (m 5))) |} in
  assert_bool "(m m) matches and substitutes argument"
    (contains (pp_decls decls_mm) "(+ 5 1)");
  (* zero-rep ellipsis *)
  let decls5 = expand_src {|
    (module t
      (define-syntax-rule (sum xs ...) (+ 0 xs ...))
      (define (f) (sum))) |} in
  assert_bool "zero ellipsis" (contains (pp_decls decls5) "(+ 0)");
  (* nested ellipsis with empty sublist preserved *)
  let decls6 = expand_src {|
    (module t
      (define-syntax-rule (wrap (a ...) ...) ((a ...) ...))
      (define (f) (wrap () (1 2)))) |} in
  let text6 = pp_decls decls6 in
  assert_bool "nested ellipsis empty preserved" (contains text6 "()");
  assert_bool "nested ellipsis values" (contains text6 "(1 2)");
  (* duplicated pattern var SList nodes get distinct sx_ids (clone_tick) *)
  let decls7 = expand_src {|
    (module t
      (define-syntax-rule (twice f x) (and (f x) (f x)))
      (define (g) (twice (lambda (q) q) 9))) |} in
  let rec collect_ids acc = function
    | { A.sx_node = A.SList (h :: _); _ } as sx when A.name_of h = Some "lambda" -> sx.A.sx_id :: acc
    | { A.sx_node = A.SList xs; _ } -> List.fold_left collect_ids acc xs
    | _ -> acc
  in
  let ids = List.fold_left collect_ids [] decls7 in
  assert_bool "two lambda copies" (List.length ids >= 2);
  assert_bool "clone sx_ids distinct"
    (List.length ids = List.length (List.sort_uniq compare ids))

let test_crit3_doubling _ =
  let inner = ref "(1)" in
  for _ = 1 to 14 do inner := "(d " ^ !inner ^ ")" done;
  let src = "(module t (define-syntax-rule (d (x ...)) (x ... x ...)) (define (f) " ^ !inner ^ "))" in
  let t0 = Sys.time () in
  (try
     ignore (expand_src src);
     assert_failure "doubling bomb must be refused"
   with A.Refuse (c, _sp, _msg, _, _) ->
     assert_bool "budget refusal"
       (String.length c >= 10 && String.sub c 0 10 = "LAMA-E-MAC");
     assert_bool "bomb refused fast" (Sys.time () -. t0 < 5.0))

let test_med6_macrodef _ =
  expect_refuse_code "LAMA-E-MACRO-FORM"
    {| (module t (define-syntax-rule (m x) (+ x 1) junk) (define (f) (m 1))) |};
  expect_refuse_code "LAMA-E-MACRO-FORM"
    {| (module t (define-syntax-rule (m x) (+ x 1)) (define-syntax-rule (m x) (+ x 2)) (define (f) (m 1))) |};
  expect_refuse_code "LAMA-E-MACRO-FORM"
    {| (module t (define-syntax-rule (if x) x) (define (f) 1)) |};
  expect_refuse_code "LAMA-E-MACRO-FORM"
    {| (module t (define-syntax sw (syntax-rules (1) ((_ 1) 2))) (define (f) 1)) |}

let test_defmacro_quasiquote _ =
  let text =
    pp_decls
      (expand_src
         {| (module t
              (defmacro wrap (x) `(list ,x ,x))
              (define (f) (wrap 3))) |})
  in
  assert_bool "unquote duplicates argument" (contains text "(list 3 3)");
  let text2 =
    pp_decls
      (expand_src
         {| (module t
              (defmacro both (a . rest) `(list ,a ,@rest))
              (define (f) (both 1 2 3))) |})
  in
  assert_bool "dotted rest + splicing" (contains text2 "(list 1 2 3)");
  let text3 =
    pp_decls
      (expand_src
         {| (module t
              (defmacro all args `(list ,@args))
              (define (f) (all 1 2 3))) |})
  in
  assert_bool "bare rest-args defmacro" (contains text3 "(list 1 2 3)");
  let text4 =
    pp_decls
      (expand_src
         {| (module t
              (defmacro ident (x) x)
              (define (f) (ident (+ 1 2)))) |})
  in
  assert_bool "identity macro returns argument syntax"
    (contains text4 "(+ 1 2)");
  (* nested quasiquote depth: inner ,x stays, inner ,,x evaluates once *)
  let text5 =
    pp_decls
      (expand_src
         {| (module t
              (defmacro m (x) `(list `(inner ,x ,,x)))
              (define (f) (m 42))) |})
  in
  assert_bool "nested quasiquote depth tracking"
    (contains text5 "(quasiquote (inner (unquote x) (unquote 42)))")


let test_defmacro_compile_time_ops _ =
  let text =
    pp_decls
      (expand_src
         {| (module t
              (defmacro bump-all (xs)
                `(list ,@(map (lambda (v) `(+ ,v 1)) xs)))
              (define (f) (bump-all (1 2 3)))) |})
  in
  assert_bool "compile-time map + nested quasiquote"
    (contains text "(list (+ 1 1) (+ 2 1) (+ 3 1))");
  let classify_src arg =
    {| (module t
         (defmacro classify (x)
           (cond ((symbol? x) '(quote symbol))
                 ((number? x) `(+ ,x 1))
                 (else '(quote other))))
         (define (f) (classify |}
    ^ arg ^ ")))"
  in
  assert_bool "cond + symbol?"
    (contains (pp_decls (expand_src (classify_src "foo")))
       "(quote symbol)");
  assert_bool "cond + number?"
    (contains (pp_decls (expand_src (classify_src "5"))) "(+ 5 1)");
  assert_bool "cond else"
    (contains (pp_decls (expand_src (classify_src "\"s\"")))
       "(quote other)");
  (* arithmetic, string surgery, append/reverse/length at compile time *)
  let text2 =
    pp_decls
      (expand_src
         {| (module t
              (defmacro build (x)
                (let ((ys (append (list x x) (reverse '(3 2 1)))))
                  (if (and (= (length ys) 5) (< 1 2) (string? "s")
                           (boolean? #t) (not #f))
                      `(list ,@(cdr (cons 'head ys))
                             ,(string->symbol
                                 (string-append "a" (symbol->string 'b)))
                             ,(+ 2 3))
                      '(list none))))
              (define (f) (build 9))) |})
  in
  assert_bool "append/reverse/length/strings/arith"
    (contains text2 "(list 9 9 1 2 3 ab 5)");
  (* let* + closure application at compile time *)
  let text3 =
    pp_decls
      (expand_src
         {| (module t
              (defmacro m (x)
                (let* ((double (lambda (v) (* v 2))) (y (double x)))
                  (let ((z (+ y 1))) `(list ,z))))
              (define (f) (m 10))) |})
  in
  assert_bool "let* + compile-time closure" (contains text3 "(list 21)");
  (* quote returns datum; equal?/eq?/pair?/null? *)
  let text4 =
    pp_decls
      (expand_src
         {| (module t
              (defmacro m ()
                (if (and (equal? '(1 2) (list 1 2)) (pair? '(1))
                         (null? '()) (eq? 'a 'a))
                    '(list ok)
                    '(list bad)))
              (define (f) (m))) |})
  in
  assert_bool "equal?/eq?/pair?/null?" (contains text4 "(list ok)")

let test_defmacro_gensym_hygiene _ =
  let decls =
    expand_src
      {| (module t
           (define tmp 41)
           (defmacro with-tmp (v)
             (let ((t (gensym "tmp")))
               `(let ((,t ,v)) (+ ,t tmp))))
           (define (f) (with-tmp 1))) |}
  in
  let lets = List.concat_map find_lets decls in
  assert_bool "gensym let present" (lets <> []);
  let (binds, body) = List.hd lets in
  let binder =
    match A.list_of binds with
    | Some [ b ] -> (
        match A.list_of b with
        | Some (nm :: _) -> (match A.name_of nm with Some n -> n | None -> "")
        | Some [] -> ""
        | None -> "")
    | _ -> ""
  in
  assert_bool "binder is a prefixed gensym"
    (contains binder "lama$tmp$" && binder <> "tmp");
  let body_idents =
    List.concat_map
      (fun sx ->
        let rec go acc = function
          | { A.sx_node = A.SIdent n; _ } | { A.sx_node = A.SDefRef n; _ } ->
              n :: acc
          | { A.sx_node = A.SList xs; _ } -> List.fold_left go acc xs
          | _ -> acc
        in
        go [] sx)
      body
  in
  assert_bool "body references gensym binder" (List.mem binder body_idents);
  assert_bool "user tmp reference not captured" (List.mem "tmp" body_idents);
  (* two bare gensyms are distinct unspellable symbols *)
  let text =
    pp_decls
      (expand_src
         {| (module t
              (defmacro two ()
                `(list ,(gensym) ,(gensym "x")))
              (define (f) (two))) |})
  in
  assert_bool "bare gensym shape" (contains text "lama$" && contains text "lama$x$")

let test_defmacro_stamping_and_error _ =
  let decls =
    expand_src
      "(module t\n  (defmacro m (x) `(+ ,x 1))\n  (define (f) (m 10)))"
  in
  let rec find_plus = function
    | { A.sx_node = A.SList (h :: _); _ } as sx when A.name_of h = Some "+" ->
        [ sx ]
    | { A.sx_node = A.SList xs; _ } -> List.concat_map find_plus xs
    | _ -> []
  in
  let plusses = List.concat_map find_plus decls in
  assert_bool "expanded (+) present" (plusses <> []);
  let plus = List.hd plusses in
  assert_equal ~msg:"template node stamped at call site (line 3)" 3
    plus.A.sx_span.Cabol_backend.Diagnostic.line_start;
  (match plus.A.sx_def_span with
  | Some d ->
      assert_equal ~msg:"def span retained (line 2)" 2
        d.Cabol_backend.Diagnostic.line_start
  | None -> assert_failure "sx_def_span must point at defmacro definition");
  (* compile-time (error "msg"): call site primary, def site related *)
  (try
     ignore
       (expand_src
          "(module t\n  (defmacro bad (x) (error \"boom\"))\n  (define (f) (bad 1)))");
     assert_failure "compile-time error must refuse"
   with A.Refuse (c, sp, msg, _help, related) ->
     assert_equal "LAMA-E-MACRO" c;
     assert_bool "error message carried" (contains msg "boom");
     assert_equal ~msg:"primary span is call site" 3
       sp.Cabol_backend.Diagnostic.line_start;
     assert_bool "related points at defmacro definition"
       (List.exists
          (fun r ->
            r.Cabol_backend.Diagnostic.loc.Cabol_backend.Diagnostic.line_start
            = 2)
          related))

let test_defmacro_dos_guards _ =
  (* infinite compile-time recursion trips fuel, fast *)
  let t0 = Sys.time () in
  (try
     ignore
       (expand_src
          {| (module t
               (defmacro loop (x)
                 (letrec ((go (lambda (n) (go (+ n 1)))))
                   (go 0)))
               (define (f) (loop 1))) |});
     assert_failure "infinite defmacro recursion must be refused"
   with A.Refuse (c, _sp, _msg, _h, _) ->
     assert_equal "LAMA-E-MACRO-FUEL" c;
     assert_bool "fuel refusal is fast" (Sys.time () -. t0 < 5.0));
  (* exponential append fan-out trips the shared node budget *)
  let t0 = Sys.time () in
  (try
     ignore
       (expand_src
          {| (module t
               (defmacro bomb (x)
                 (letrec ((grow (lambda (ys n)
                                  (if (= n 100) ys
                                      (grow (append ys ys) (+ n 1))))))
                   (grow (list x) 0)))
               (define (f) (bomb 1))) |});
     assert_failure "fan-out defmacro must be refused"
   with A.Refuse (c, _sp, _msg, _h, _) ->
     assert_bool "budget or fuel refusal"
       (c = "LAMA-E-MACRO-BUDGET" || c = "LAMA-E-MACRO-FUEL");
     assert_bool "budget refusal is fast" (Sys.time () -. t0 < 5.0));
  assert_equal ~msg:"max_eval_steps exported" 50_000
    Cabol_lamada.Lamada.Expand.max_eval_steps

let test_defmacro_form_errors _ =
  expect_refuse_code "LAMA-E-MACRO-FORM"
    {| (module t (defmacro m (x)) (define (f) (m 1))) |};
  expect_refuse_code "LAMA-E-MACRO-FORM"
    {| (module t (defmacro m (x) x) (defmacro m (x) x) (define (f) (m 1))) |};
  expect_refuse_code "LAMA-E-MACRO-FORM"
    {| (module t (defmacro if (x) x) (define (f) 1)) |};
  expect_refuse_code "LAMA-E-MACRO"
    {| (module t (defmacro m (x) x) (define (f) (m 1 2))) |};
  (* unquote outside quasiquote in a defmacro body *)
  expect_refuse_code "LAMA-E-MACRO"
    {| (module t (defmacro m (x) (unquote x)) (define (f) (m 1))) |}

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
       "CRIT-2 hygiene regressions" >:: test_crit2_hygiene;
       "CRIT-3 doubling bomb" >:: test_crit3_doubling;
       "MED-6 macro def validation" >:: test_med6_macrodef;
       "defmacro quasiquote/unquote/splicing" >:: test_defmacro_quasiquote;
       "defmacro compile-time ops" >:: test_defmacro_compile_time_ops;
       "defmacro gensym hygiene" >:: test_defmacro_gensym_hygiene;
       "defmacro stamping + error related" >:: test_defmacro_stamping_and_error;
       "defmacro DoS guards" >:: test_defmacro_dos_guards;
       "defmacro form errors" >:: test_defmacro_form_errors;
     ])
