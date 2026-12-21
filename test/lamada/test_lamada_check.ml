(** LamAda Wave 1 checker gates: second-class lambdas, unit-typed
    [begin], purpose gating, script-hash (28B) nominal, compile-time
    range/length checks, nominal conversions, recursion refusal. *)
open OUnit2

let codes_of src =
  let (ds, _ck) = Cabol_lamada.Lamada.check_source ~path:"<test>" src in
  List.map (fun d -> d.Cabol_backend.Diagnostic.code) ds

let has_code code src =
  List.mem code (codes_of src)

let ok_src src =
  let (ds, ck) = Cabol_lamada.Lamada.check_source ~path:"<test>" src in
  assert_bool
    (Printf.sprintf "expected clean check, got %s"
       (String.concat "; " (List.map Cabol_backend.Diagnostic.to_string ds)))
    (not (Cabol_backend.Diagnostic.has_error ds) && ck <> None)

let hex28 c = "0x" ^ String.make 56 c

let spend_wrap body =
  "(module t (define-record d0 0 (x int)) (define-variant r0 (go 0)) 
   (define-validator t spending ((datum d0) (redeemer r0)) " ^ body ^ "))"

let test_second_class _ =
  (* lambda returned from a define escapes *)
  assert_bool "returned lambda escapes"
    (has_code "LAMA-E-HIGHER-ORDER"
       (spend_wrap "(let ((mk (lambda (x) (lambda (y) x)))) #t)"));
  (* lambda in if branches escapes *)
  assert_bool "if-branch lambda escapes"
    (has_code "LAMA-E-HIGHER-ORDER"
       (spend_wrap
          "(let ((f (if #t (lambda (x) #t) (lambda (x) #f)))) (f 1))"));
  (* lambda passed to a user function escapes *)
  assert_bool "lambda to user fn escapes"
    (has_code "LAMA-E-HIGHER-ORDER"
       ("(module t (define (apply1 f) (f 1)) 
         (define-record d0 0 (x int)) (define-variant r0 (go 0)) 
         (define-validator t spending ((datum d0) (redeemer r0)) 
           (apply1 (lambda (x) #t))))"));
  (* named function passed as callback value escapes *)
  assert_bool "named fn callback refused"
    (has_code "LAMA-E-HIGHER-ORDER"
       (spend_wrap
          "(any? signed-by? (tx/signatories))"));
  (* let-bound local direct call is allowed *)
  ok_src
    (spend_wrap "(let ((f (lambda (x) (> x 0)))) (f (d0-x datum)))");
  (* immediate application allowed *)
  ok_src (spend_wrap "((lambda (x) (> x 0)) (d0-x datum))");
  (* combinator callback allowed *)
  ok_src (spend_wrap "(any? (lambda (s) #t) (tx/signatories))");
  (* first-class function type refused *)
  assert_bool "(-> ...) type refused"
    (has_code "LAMA-E-HIGHER-ORDER"
       (spend_wrap "(ann (d0-x datum) (-> int int))"))

let test_begin_unit _ =
  assert_bool "bool dropped in begin refused"
    (has_code "LAMA-E-TYPE"
       (spend_wrap ("(begin (signed-by? " ^ hex28 'a' ^ ") #t)")));
  ok_src
    (spend_wrap
       ("(begin (require! (signed-by? " ^ hex28 'a' ^ ") \"sig\") #t)"));
  ok_src (spend_wrap "(begin (error \"boom\") #t)")

let test_purpose _ =
  assert_bool "own-policy in spending refused"
    (has_code "LAMA-E-PURPOSE"
       (spend_wrap ("(bytes=? (own-policy) " ^ hex28 'a' ^ ")")));
  ok_src
    ("(module t (define-validator t minting (redeemer) " ^ "" ^ "(bytes=? (own-policy) " ^ hex28 'a' ^ ")))");
  assert_bool "own-script-hash in minting refused"
    (has_code "LAMA-E-PURPOSE"
       ("(module t (define-validator t minting (redeemer) (bytes=? (own-script-hash) " ^ hex28 'a' ^ ")))"));
  ok_src
    (spend_wrap ("(bytes=? (own-script-hash) " ^ hex28 'a' ^ ")"))

let test_script_hash _ =
  (* 28-byte script hash accepted *)
  ok_src (spend_wrap ("(> (paid-to-script " ^ hex28 'b' ^ ") 0)"));
  (* 32-byte literal refused (script hashes are 28 bytes, THash28) *)
  assert_bool "32-byte paid-to-script refused"
    (has_code "LAMA-E-LEN"
       (spend_wrap ("(> (paid-to-script 0x" ^ String.make 64 'b' ^ ") 0)")));
  (* pkh is nominally distinct from script-hash *)
  assert_bool "pkh passed as script-hash refused"
    (has_code "LAMA-E-TYPE"
       ("(module t (define-param h pkh) (define-validator t spending ((datum data) (redeemer data)) (> (paid-to-script h) 0)))"));
  (* short pkh literal refused at compile time *)
  assert_bool "short pkh refused"
    (has_code "LAMA-E-LEN"
       (spend_wrap ("(signed-by? 0x" ^ String.make 20 'a' ^ ")")))


let test_nominal _ =
  assert_bool "lovelace literal range"
    (has_code "LAMA-E-RANGE"
       (spend_wrap "(= (ann 45000000000000001 lovelace) 0)"));
  assert_bool "bps literal range"
    (has_code "LAMA-E-RANGE"
       (spend_wrap "(= (ann 10001 basis-points) 0)"));
  ok_src (spend_wrap "(= (ann 10000 basis-points) 0)");
  ok_src (spend_wrap "(= (int->lovelace 5) 5)");
  assert_bool "lovelace * bps refused (explicit conversions required)"
    (has_code "LAMA-E-TYPE"
       ("(module t (define-param p lovelace) (define-param b basis-points) 
         (define-validator t spending ((datum data) (redeemer data)) 
           (= (* p b) 0)))"))
  ;
  assert_bool "int passed as lovelace without conversion refused"
    (has_code "LAMA-E-TYPE"
       (spend_wrap
          "(= (paid-to " ^ hex28 'a' ^ ") ((lambda (x) x) 5))" |> fun _ ->
           "(module t (define (g (x int)) (ann x lovelace)) 
            (define-validator t spending ((datum data) (redeemer data)) (= (g 1) 0)))")
    )

let test_recursion_and_match _ =
  assert_bool "self-recursive define refused"
    (has_code "LAMA-E-RECURSION"
       ("(module t (define (f x) (if (= x 0) 0 (+ 1 (f (- x 1))))) 
         (define-validator t spending ((datum data) (redeemer data)) (= (f 1) 0)))"))
  ;
  assert_bool "non-exhaustive match refused"
    (has_code "LAMA-E-MATCH"
       (spend_wrap "(match redeemer ((go) #t))" |> fun _ ->
            "(module t (define-record d0 0 (x int)) 
             (define-variant r0 (go 0) (stop 1)) 
             (define-validator t spending ((datum d0) (redeemer r0)) 
               (match redeemer ((go) #t))))"))
  ;
  (* decode vs ann: projecting from opaque data refused *)
  assert_bool "opaque projection refused"
    (has_code "LAMA-E-CODEC"
       ("(module t (define-record d0 0 (x int)) 
         (define-validator t spending ((datum data) (redeemer data)) 
           (> (d0-x datum) 0)))"))
  ;
  ok_src
    ("(module t (define-record d0 0 (x int)) 
      (define-validator t spending ((datum data) (redeemer data)) 
        (> (d0-x (decode d0 datum)) 0)))")

let test_loops_check _ =
  (* range tail loop with <= (off-by-one handled in lowering) *)
  ok_src
    (spend_wrap
       "(= (letrec ((loop (lambda (i acc) (if (<= i 4) (loop (+ i 1) (+ acc i)) acc)))) (loop 0 0)) 10)");
  (* list tail loop over signatories *)
  ok_src
    (spend_wrap
       "(= (letrec ((loop (lambda (xs acc) (match-list xs ((nil) acc) ((cons h t) (loop t (+ acc 1))))))) (loop (tx/signatories) 0)) 0)");
  (* non-tail letrec refused *)
  assert_bool "non-tail letrec refused"
    (has_code "LAMA-E-RECURSION"
       (spend_wrap
          "(letrec ((loop (lambda (i acc) 
              (if (< i 4) (+ 1 (loop (+ i 1) acc)) acc)))) 
            (= (loop 0 0) 0))"))

let test_reserved_and_names _ =
  assert_bool "cir_ binder"
    (has_code "LAMA-E-RESERVED" (spend_wrap "(let ((cir_x 1)) #t)"));
  assert_bool "unbound name"
    (has_code "LAMA-E-NAME" (spend_wrap "nosuchthing"));
  assert_bool "duplicate let binder"
    (has_code "LAMA-E-DUP" (spend_wrap "(let ((x 1) (x 2)) #t)"))

let () =
  run_test_tt_main
    ("lamada_check" >:::
     [
       "second-class lambdas" >:: test_second_class;
       "begin unit discipline" >:: test_begin_unit;
       "purpose gating" >:: test_purpose;
       "script-hash 28B" >:: test_script_hash;
       "nominal ranges/conversions" >:: test_nominal;
       "recursion/match/codec" >:: test_recursion_and_match;
       "tail loops" >:: test_loops_check;
       "reserved/dup/name" >:: test_reserved_and_names;
     ])
