(** LamAda Wave 1 checker gates: second-class lambdas, unit-typed
    [begin], purpose gating, script-hash (28B) nominal, compile-time
    range/length checks, nominal conversions, recursion refusal. *)
open OUnit2

let codes_of src =
  let (ds, _ck) = Cabol_lamada.Lamada.check_source ~path:"<test>" src in
  List.map (fun d -> d.Cabol_backend.Diagnostic.code) ds

let has_code code src =
  List.mem code (codes_of src)

module IR = Cabol_backend.Cardano_ir

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let rec count_fallback_rejects (e : IR.expr) : int =
  let sub = count_fallback_rejects in
  let lst = List.fold_left (fun acc x -> acc + sub x) 0 in
  match e with
  | IR.EReject (_, msg, _) ->
      (* "lamada: first of empty list" / "lamada: list-ref out of range"
         are intentional fail-closed semantics of first/list-ref, not
         compiler fallbacks; every other "lamada:" reject is a bug. *)
      if starts_with msg "lamada:"
         && msg <> "lamada: first of empty list"
         && msg <> "lamada: list-ref out of range"
      then 1
      else 0
  | IR.ELet (_, _, a, b, _) -> sub a + sub b
  | IR.ECall (_, args, _) -> lst args
  | IR.EUnop (_, a, _) -> sub a
  | IR.EBinop (_, a, b, _) -> sub a + sub b
  | IR.ETernop (_, a, b, c, _) -> sub a + sub b + sub c
  | IR.EIf (a, b, c, _) -> sub a + sub b + sub c
  | IR.EDispatch (arms, _) ->
      lst (List.map (fun a -> a.IR.dispatch_body) arms)
  | IR.EMakeRecord (_, args, _) -> lst args
  | IR.EProject (a, _, _) -> sub a
  | IR.EMakeVariant (_, _, args, _) -> lst args
  | IR.EMatchVariant (a, arms, _) ->
      sub a + lst (List.map (fun a -> a.IR.arm_body) arms)
  | IR.EScriptInfoArg (_, _) -> 0
  | IR.EFence (_, a, _) -> sub a
  | IR.ETxInProj (_, a, _) -> sub a
  | IR.ETxDatumLookup (a, _) -> sub a
  | IR.ETxRedeemerLookup (a, _) -> sub a
  | IR.EListCons (a, b, _) -> sub a + sub b
  | IR.EListRev (a, _) -> sub a
  | IR.EListAt (a, b, _) -> sub a + sub b
  | IR.EMapAt (a, b, _) -> sub a + sub b
  | IR.EMatchList (spec, _) ->
      sub spec.IR.ml_list + sub spec.IR.ml_nil + sub spec.IR.ml_cons
  | IR.EFoldTree (spec, _) ->
      sub spec.IR.ft_root + lst (List.map (fun a -> a.IR.ta_body) spec.IR.ft_arms)
  | IR.EMapKeys (a, _) -> sub a
  | IR.EMapEntries (a, _) -> sub a
  | IR.EWithdrawOf (a, _) -> sub a
  | IR.EMintQty (a, b, _) -> sub a + sub b
  | IR.EListLen (a, _) -> sub a
  | IR.EDataKind (a, _) -> sub a
  | IR.EListMem (a, b, _) -> sub a + sub b
  | IR.ETxOutProj (_, a, _) -> sub a
  | IR.EFold (spec, _) ->
      sub spec.IR.fold_acc_init
      + (match spec.IR.fold_pred with Some p -> sub p | None -> 0)
      + sub spec.IR.fold_body
  | IR.EFindUnique (spec, _) -> sub spec.IR.find_pred + sub spec.IR.find_body
  | IR.EMapLookup (a, b, _) -> sub a + sub b
  | IR.EForRange (spec, _) ->
      sub spec.IR.for_lo + sub spec.IR.for_hi + sub spec.IR.for_acc_init
      + (match spec.IR.for_stop with Some s -> sub s | None -> 0)
      + sub spec.IR.for_body
  | IR.EMapFold (spec, _) ->
      sub spec.IR.map_fold_map + sub spec.IR.map_fold_acc_init
      + sub spec.IR.map_fold_body
  | IR.EValueQty (a, b, c, _) -> sub a + sub b + sub c
  | IR.EValueLovelace (a, _) -> sub a
  | IR.ERequire (a, _) -> sub a
  | IR.EHalt (a, _) -> sub a
  | IR.EInt (_, _) | IR.EBytes (_, _) | IR.EBool (_, _) | IR.EUnit _
  | IR.EVar (_, _) | IR.EOwnTxOutRef _ | IR.EOwnScriptHash _ | IR.EDatum _
  | IR.ERedeemer _ | IR.EScriptContext _ | IR.EScriptInfo _
  | IR.EScriptSubject _ | IR.ETxFee _ | IR.ETxId _ | IR.ETxCerts _
  | IR.ETxVotes _ | IR.ETxProposals _ | IR.ETxMintData _ | IR.ETxInputs _
  | IR.ETxRefInputs _ | IR.ETxOutputs _ | IR.ETxWithdrawals _
  | IR.ETxSignatories _ | IR.ETxRedeemers _ | IR.ETxDatums _
  | IR.EListNil _ | IR.EValidTime _ | IR.EEndpoint _ ->
      0

let count_prog_fallback_rejects (prog : IR.program) =
  List.fold_left (fun acc f -> acc + count_fallback_rejects f.IR.fn_body) 0 prog.IR.fns
  + count_fallback_rejects prog.IR.body

let ok_src src =
  let (ds, ck) = Cabol_lamada.Lamada.check_source ~path:"<test>" src in
  assert_bool
    (Printf.sprintf "expected clean check, got %s"
       (String.concat "; " (List.map Cabol_backend.Diagnostic.to_string ds)))
    (not (Cabol_backend.Diagnostic.has_error ds) && ck <> None);
  (* LOW-1: every check-ok case must also lower cleanly (wire types) *)
  (match Cabol_lamada.Lamada.program_of_source ~path:"<test>" src with
  | Ok prog ->
      (* NEW-LOW-4: zero compiler-fallback EReject nodes *)
      assert_bool
        (Printf.sprintf "compiler-fallback EReject nodes in lowered IR for: %s"
           (String.sub src 0 (min 300 (String.length src))))
        (count_prog_fallback_rejects prog = 0)
  | Error eds ->
      assert_failure
        (Printf.sprintf "expected clean lowering, got %s"
           (String.concat "; " (List.map Cabol_backend.Diagnostic.to_string eds))))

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
       "(module t (define (g (x int)) (ann x lovelace)) \
        (define-validator t spending ((datum data) (redeemer data)) (= (g 1) 0)))")

let test_recursion_and_match _ =
  assert_bool "self-recursive define refused"
    (has_code "LAMA-E-RECURSION"
       ("(module t (define (f x) (if (= x 0) 0 (+ 1 (f (- x 1))))) 
         (define-validator t spending ((datum data) (redeemer data)) (= (f 1) 0)))"))
  ;
  assert_bool "non-exhaustive match refused"
    (has_code "LAMA-E-MATCH"
       "(module t (define-record d0 0 (x int)) \
        (define-variant r0 (go 0) (stop 1)) \
        (define-validator t spending ((datum d0) (redeemer r0)) \
          (match redeemer ((go) #t))))")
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

let refused src =
  let (ds, ck) = Cabol_lamada.Lamada.check_source ~path:"<test>" src in
  Cabol_backend.Diagnostic.has_error ds || ck = None

let test_crit1_loops _ =
  (* range else must literally be acc *)
  assert_bool "range else (+ acc 100) refused"
    (refused (spend_wrap "(= (letrec ((loop (lambda (i acc) (if (< i 4) (loop (+ i 1) (+ acc i)) (+ acc 100))))) (loop 0 0)) 106)"));
  (* range multi-acc refused in v1 *)
  assert_bool "range multi-acc refused"
    (refused (spend_wrap "(= (letrec ((loop (lambda (i a b) (if (< i 4) (loop (+ i 1) a b) a)))) (loop 0 0 0)) 0)"));
  (* list nil body must be single acc ident *)
  ok_src (spend_wrap "(= (letrec ((loop (lambda (xs acc) (match-list xs ((nil) acc) ((cons h t) (loop t (+ acc 1))))))) (loop (tx/signatories) 0)) 0)");
  assert_bool "list nil multi-expr refused"
    (refused (spend_wrap "(= (letrec ((loop (lambda (xs acc) (match-list xs ((nil) (require! #f \"x\") acc) ((cons h t) (loop t (+ acc 1))))))) (loop (tx/signatories) 0)) 0)"));
  (* xs capture in update refused *)
  assert_bool "list xs capture refused"
    (refused (spend_wrap "(= (letrec ((loop (lambda (xs acc) (match-list xs ((nil) acc) ((cons h t) (loop t (+ acc (length xs)))))))) (loop (tx/signatories) 0)) 0)"));
  (* bogus arm names refused *)
  assert_bool "bogus list arms refused"
    (refused (spend_wrap "(= (letrec ((loop (lambda (xs acc) (match-list xs ((foo) acc) ((bar h t) (loop t (+ acc 1))))))) (loop (tx/signatories) 0)) 0)"));
  (* cons-first order accepted *)
  ok_src (spend_wrap "(= (letrec ((loop (lambda (xs acc) (match-list xs ((cons h t) (loop t (+ acc 1))) ((nil) acc))))) (loop (tx/signatories) 0)) 0)");
  (* duplicate loop params refused *)
  assert_bool "dup range params refused"
    (has_code "LAMA-E-DUP" (spend_wrap "(= (letrec ((loop (lambda (i i) (if (< i 4) (loop (+ i 1) i) i)))) (loop 0 0)) 0)"))

let test_crit5_6_wire _ =
  ok_src (spend_wrap ("(= (bytes-length (blake2b-224 " ^ hex28 'a' ^ ")) 28)"));
  assert_bool "sha2-224 renamed away"
    (has_code "LAMA-E-NAME" (spend_wrap ("(= (bytes-length (sha2-224 " ^ hex28 'a' ^ ")) 28)")));
  (* 2-arg foldl callback (CRIT-6 crash) *)
  ok_src (spend_wrap "(= (foldl (lambda (e acc) (+ acc 1)) 0 (tx/signatories)) 0)");
  ok_src (spend_wrap "(= (foldl (lambda (e acc idx) (+ acc idx)) 0 (tx/signatories)) 0)");
  (* 0-arg callbacks for any?/every?/find-unique refused cleanly *)
  assert_bool "0-arg any? callback refused"
    (has_code "LAMA-E-ARITY" (spend_wrap "(any? (lambda () #t) (tx/signatories))"));
  assert_bool "0-arg find-unique callback refused"
    (has_code "LAMA-E-ARITY" (spend_wrap "(= (find-unique (lambda () #t) (tx/signatories)) 0x00)"));
  (* combinator return unification *)
  assert_bool "fold-mint bad return refused"
    (refused ("(module t (define-validator t minting ((redeemer data)) (= (fold-mint (lambda (m acc) #t) 0) 0)))"));
  assert_bool "fold-outputs bad return refused"
    (refused (spend_wrap "(= (fold-outputs (lambda (o acc) #t) 0) 0)"));
  assert_bool "fold-range bad lo refused"
    (refused (spend_wrap "(= (fold-range (lambda (i acc) (+ acc 1)) 0 #t 3) 0)"));
  assert_bool "find-unique non-bool pred refused"
    (refused (spend_wrap "(= (find-unique (lambda (s) 1) (tx/signatories)) 0x00)"));
  (* wire alignments through lowering (ok_src lowers) *)
  ok_src ("(module t (define-param b bytes) (define-validator t spending ((datum data) (redeemer data)) (signed-by? (bytes->pkh b))))");
  ok_src (spend_wrap ("(signed-by? (bytes->pkh " ^ hex28 'c' ^ "))"));
  ok_src (spend_wrap ("(let ((o (first (tx/outputs)))) (signed-by? (tx-out-payment-pkh o)))"));
  ok_src (spend_wrap "(= (value-lovelace (tx-out-value (first (tx/outputs)))) 0)");
  ok_src (spend_wrap "(= (value-qty (tx-out-value (first (tx/outputs))) (first (tx/signatories)) 0x544b4e) 0)");
  ok_src ("(module t (define (mul (a bls-ml-result) (b bls-ml-result)) (bls-mul-ml-result a b)) (define-validator t spending ((datum data) (redeemer data)) #t))")

let test_macro_combinator _ =
  ok_src ("(module t (define-syntax-rule (signed-any) (any? (lambda (s) #t) (tx/signatories))) (define-validator t spending ((datum data) (redeemer data)) (signed-any)))")

let test_high1_shadowing _ =
  (* value definitions *)
  ok_src ("(module t (define answer 42) (define-validator t spending ((datum data) (redeemer data)) (= answer 42)))");
  (* helper param shadows top-level helper of same name *)
  ok_src ("(module t (define helper 999) (define (f (helper int)) (= helper 5)) (define-validator t spending ((datum data) (redeemer data)) (f 5)))");
  (* lexical shadowing of builtin is consistent check+lower *)
  ok_src (spend_wrap ("(let ((signed-by? (lambda ((x pkh)) #t))) (signed-by? " ^ hex28 'a' ^ "))"))

let test_high3_5 _ =
  assert_bool "recursive record refused"
    (has_code "LAMA-E-CODEC" "(module t (define-record r 0 (x r)) (define-validator t spending ((d r) (r data)) #t))");
  assert_bool "mutual recursion refused"
    (has_code "LAMA-E-CODEC" "(module t (define-record a 0 (x b)) (define-record b 0 (y a)) (define-validator t spending ((d a) (r data)) #t))");
  assert_bool "BLS record field refused"
    (has_code "LAMA-E-CODEC" "(module t (define-record r 0 (x bls-g1)) (define-validator t spending ((d r) (r data)) #t))");
  assert_bool "BLS param refused"
    (has_code "LAMA-E-CODEC" "(module t (define-param g bls-g1) (define-validator t spending ((d data) (r data)) #t))");
  assert_bool "BLS decode refused"
    (has_code "LAMA-E-CODEC" (spend_wrap "(ann (decode bls-g1 datum) bls-g1)"));
  (* HIGH-5: unannotated binders default to data strictly *)
  let (ds, ck) = Cabol_lamada.Lamada.check_source ~path:"<test>"
      "(module t (define-variant other (aa 0 (x int))) (define-record trade 0 (x int)) (define-validator t spending (datum redeemer) #t))" in
  assert_bool "unannotated checks" (not (Cabol_backend.Diagnostic.has_error ds) && ck <> None);
  (match ck with
  | Some ck ->
      assert_equal (Cabol_lamada.Lamada.Ast.string_of_ty ck.Cabol_lamada.Lamada.Check.ck_validator.Cabol_lamada.Lamada.Check.v_redeemer_ty) "data";
      assert_equal (Cabol_lamada.Lamada.Ast.string_of_ty ck.Cabol_lamada.Lamada.Check.ck_validator.Cabol_lamada.Lamada.Check.v_datum_ty) "data"
  | None -> assert_failure "ck")

let test_high4_lines _ =
  let src = "(module t\n  (define-validator t spending ((datum data) (redeemer data)) nosuchname))" in
  let (ds, _) = Cabol_lamada.Lamada.check_source ~path:"<test>" src in
  assert_bool "diag on line 2 (1-based)"
    (List.exists (fun d -> match d.Cabol_backend.Diagnostic.primary with Some sp -> sp.Cabol_backend.Diagnostic.line_start = 2 | None -> false) ds)

let test_high6_nominal _ =
  assert_bool "ann lovelace + huge literal refused"
    (has_code "LAMA-E-RANGE" (spend_wrap "(= (+ (ann 0 lovelace) 99999999999999999999) 0)"));
  ok_src ("(module t (define-param pot lovelace) (define-validator t spending ((datum data) (redeemer data)) (and (= (+ 1 pot) pot) (= (+ pot 1) pot))))");
  assert_bool "pkh = script-hash refused"
    (has_code "LAMA-E-TYPE" ("(module t (define-param h pkh) (define-param s script-hash) (define-validator t spending ((datum data) (redeemer data)) (= h s)))"));
  assert_bool "bytes=? cross-hash refused"
    (has_code "LAMA-E-TYPE" ("(module t (define-param h pkh) (define-param s script-hash) (define-validator t spending ((datum data) (redeemer data)) (bytes=? h s)))"));
  assert_bool "< on bools refused"
    (has_code "LAMA-E-TYPE" (spend_wrap "(< #t #f)"));
  ok_src ("(module t (define (f (g bls-g1)) (ann g bls-g1)) (define-validator t spending ((datum data) (redeemer data)) #t))")

let test_med_low _ =
  (* MED-3 parenthesised collections *)
  ok_src (spend_wrap "(any? (lambda (s) #t) (tx/signatories))");
  assert_bool "foldl over (tx/mint) refused friendly"
    (refused (spend_wrap "(= (foldl (lambda (e acc) acc) 0 (tx/mint)) 0)"));
  (* MED-5 bare compound variant field *)
  ok_src ("(module t (define-variant v (a 0 (list int))) (define-validator t spending ((datum data) (redeemer v)) #t))");
  (* MED-6 unknown top-level *)
  assert_bool "unknown top-level refused"
    (has_code "LAMA-E-PARSE" "(module t (define-pram x int) (define-validator t spending ((datum data) (redeemer data)) #t))");
  (* MED-6 list-ref non-list *)
  assert_bool "list-ref non-list refused"
    (has_code "LAMA-E-TYPE" (spend_wrap "(= (list-ref 5 0) 0)"));
  (* CRIT-4 depth *)
  assert_bool "deep schema refused"
    (has_code "LAMA-E-CODEC" "(module t (define-param x (list (list (list (list (list (list (list (list (list int)))))))))) (define-validator t spending ((datum data) (redeemer data)) #t))");
  (* LOW-1 invariant must be Bool *)
  assert_bool "non-bool invariant refused"
    (refused "(module t (define-invariant inv 5) (define-validator t spending ((datum data) (redeemer data)) #t))");
  ok_src "(module t (define-invariant inv #t) (define-validator t spending ((datum data) (redeemer data)) #t))"

let test_r2_regressions _ =
  (* NEW-CRIT-1: all-literal arithmetic *)
  ok_src (spend_wrap "(= (+ 1 2) 3)");
  ok_src (spend_wrap "(and (= (- 10 3) 7) (= (* 2 5) 10))");
  (* NEW-CRIT-3: parenthesized ledger atoms (zero-fallback asserted by ok_src) *)
  ok_src (spend_wrap "(>= (tx/fee) 0)");
  ok_src (spend_wrap "(= (length (tx/signatories)) 0)");
  ok_src (spend_wrap "(match-list (tx/signatories) ((nil) #t) ((cons h t) #t))");
  ok_src (spend_wrap "(let ((o (first (tx/outputs)))) (signed-by? (tx-out-payment-pkh o)))");
  (* NEW-CRIT-4: chained value defs, both orders, and via helper fn *)
  ok_src ("(module t (define a 10) (define b (+ a 1)) (define-validator t spending ((datum data) (redeemer data)) (= b 11)))");
  ok_src ("(module t (define b (+ a 1)) (define a 10) (define-validator t spending ((datum data) (redeemer data)) (= b 11)))");
  ok_src ("(module t (define a 10) (define b (+ a 1)) (define (getb) b) (define-validator t spending ((datum data) (redeemer data)) (= (getb) 11)))");
  assert_bool "self-referential value def refused"
    (refused "(module t (define a (+ a 1)) (define-validator t spending ((datum data) (redeemer data)) #t))");
  assert_bool "mutual value cycle refused"
    (refused "(module t (define a b) (define b a) (define-validator t spending ((datum data) (redeemer data)) #t))");
  (* NEW-HIGH-1: generated accessor colliding with builtin refused *)
  assert_bool "variant arm signed-by collides"
    (has_code "LAMA-E-NAME" "(module t (define-variant v (signed-by 0)) (define-validator t spending ((datum v) (redeemer data)) #t))");
  assert_bool "record field value-lovelace collides"
    (has_code "LAMA-E-NAME" "(module t (define-record value 0 (lovelace int)) (define-validator t spending ((datum value) (redeemer data)) #t))");
  (* NEW-HIGH-2: tx/votes wire type + map collections refused *)
  ok_src (spend_wrap "(let ((v tx/votes)) #t)");
  ok_src (spend_wrap "(let ((v (tx/votes))) #t)");
  assert_bool "foldl over (tx/withdrawals) refused at check"
    (has_code "LAMA-E-TYPE" (spend_wrap "(= (foldl (lambda (w acc) (+ acc (data-kind w))) 0 (tx/withdrawals)) 0)"));
  assert_bool "any? over tx/datums refused at check"
    (has_code "LAMA-E-TYPE" (spend_wrap "(any? (lambda (d) #t) (tx/datums))"));
  assert_bool "foldl over tx/votes refused at check"
    (has_code "LAMA-E-TYPE" (spend_wrap "(= (foldl (lambda (e acc) acc) 0 tx/votes) 0)"));
  (* NEW-MED-2: ordering with TVar against non-numeric peer refused *)
  assert_bool "< x #t refused"
    (has_code "LAMA-E-TYPE" "(module t (define (f x) (< x #t)) (define-validator t spending ((datum data) (redeemer data)) #t))");
  ok_src ("(module t (define (f x) (< x 5)) (define-validator t spending ((datum data) (redeemer data)) (f 1)))");
  (* NEW-LOW-1: binder annotations enforced *)
  assert_bool "let ((x bool) 42) refused"
    (has_code "LAMA-E-TYPE" (spend_wrap "(let (((x bool) 42)) #t)"));
  ok_src (spend_wrap "(let (((x int) 42)) (= x 42))");
  assert_bool "let* ((x bool) 42) refused"
    (has_code "LAMA-E-TYPE" (spend_wrap "(let* (((x bool) 42)) #t)"));
  assert_bool "range loop (i bool) refused"
    (refused (spend_wrap "(= (letrec ((loop (lambda ((i bool) (acc int)) (if (<= i 4) (loop (+ i 1) (+ acc i)) acc)))) (loop 0 0)) 10)"));
  ok_src (spend_wrap "(= (letrec ((loop (lambda ((i int) (acc int)) (if (<= i 4) (loop (+ i 1) (+ acc i)) acc)))) (loop 0 0)) 10)");
  (* NEW-LOW-2: = on bls-ml-result refused *)
  assert_bool "= on bls-ml-result refused"
    (has_code "LAMA-E-TYPE" "(module t (define (f (a bls-ml-result) (b bls-ml-result)) (= a b)) (define-validator t spending ((datum data) (redeemer data)) #t))");
  assert_bool "/= on bls-ml-result refused"
    (has_code "LAMA-E-TYPE" "(module t (define (f (a bls-ml-result) (b bls-ml-result)) (/= a b)) (define-validator t spending ((datum data) (redeemer data)) #t))");
  (* NEW-LOW-3: nested module refused; cycle error carries record span *)
  assert_bool "nested module refused"
    (has_code "LAMA-E-PARSE" "(module t (module inner #t) (define-validator t spending ((datum data) (redeemer data)) #t))");
  let (ds, _) = Cabol_lamada.Lamada.check_source ~path:"<test>"
      "(module t\n  (define-record r 0 (x r))\n  (define-validator t spending ((d r) (r data)) #t))" in
  assert_bool "cycle error on record line (line 2)"
    (List.exists (fun d -> match d.Cabol_backend.Diagnostic.primary with Some sp -> sp.Cabol_backend.Diagnostic.line_start = 2 | None -> false) ds)

let test_r3_regressions _ =
  (* R3-CRIT-1a: macro expanding to a ledger atom inside a value def
     (pre-fix: infinite recursion / hang in top_value_env) *)
  ok_src ("(module t (define-syntax-rule (fee) tx/fee) (define b (fee)) (define-validator t spending ((datum data) (redeemer data)) (>= b 0)))");
  (* R3-CRIT-1b: macro SDefRef of a shadowed top-level value def *)
  ok_src ("(module t (define a 10) (define-syntax-rule (use-a) a) (define b (let ((a 99)) (+ a (use-a)))) (define-validator t spending ((datum data) (redeemer data)) (= b 109)))");
  (* R3-CRIT-2: user fns shadowing builtins, called from value defs
     (ok_src also lowers with zero fallback rejects) *)
  ok_src ("(module t (define (signed-by? (p pkh)) #t) (define a (signed-by? " ^ hex28 '0' ^ ")) (define-validator t spending ((datum data) (redeemer data)) a))");
  ok_src ("(module t (define (length (x int)) (+ x 1)) (define a (length 10)) (define-validator t spending ((datum data) (redeemer data)) (= a 11)))");
  (* unify self-TVar guard: no bogus recursive-type errors *)
  ok_src ("(module t (define (g x) (if (= x x) (+ x 1) 0)) (define-validator t spending ((datum data) (redeemer data)) (= (g 1) 2)))");
  ok_src ("(module t (define (g x) (+ (if #t x x) 1)) (define-validator t spending ((datum data) (redeemer data)) (= (g 1) 2)))");
  ok_src ("(module t (define a (f 1)) (define (f (x int)) (+ x 1)) (define-validator t spending ((datum data) (redeemer data)) (= a 2)))")

let test_quote_escape _ =
  let wrap body =
    "(module t (define-validator t spending ((datum data) (redeemer data)) "
    ^ body ^ "))"
  in
  (* bare unquote / quasiquote / quote escaping to runtime *)
  assert_bool "runtime ,x rejected"
    (has_code "LAMA-E-PARSE" (wrap ",5"));
  assert_bool "runtime ,@xs rejected"
    (has_code "LAMA-E-PARSE" (wrap ",@(list 1)"));
  assert_bool "runtime `x rejected"
    (has_code "LAMA-E-PARSE" (wrap "`(1 2)"));
  assert_bool "runtime 'x rejected"
    (has_code "LAMA-E-PARSE" (wrap "'x"));
  assert_bool "runtime defmacro rejected"
    (has_code "LAMA-E-PARSE" (wrap "(defmacro m (x) x)"));
  (* diagnostic carries actionable help *)
  let (ds, _) =
    Cabol_lamada.Lamada.check_source ~path:"<test>" (wrap ",5")
  in
  assert_bool "escape diagnostic has help"
    (List.exists
       (fun d -> d.Cabol_backend.Diagnostic.help <> None)
       ds);
  (* the same forms inside a defmacro body are fine *)
  assert_bool "defmacro body quasiquote checks clean"
    (not
       (has_code "LAMA-E-PARSE"
          ("(module t (defmacro m (x) `(list ,x))"
           ^ " (define-validator t spending ((datum data) (redeemer data)) #t))")))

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
       "CRIT-1 tail loops" >:: test_crit1_loops;
       "CRIT-5/6 wire+combinators" >:: test_crit5_6_wire;
       "HIGH-1 shadowing/value defs" >:: test_high1_shadowing;
       "CRIT-2 macro combinator" >:: test_macro_combinator;
       "HIGH-3/5 cycles+BLS+infer" >:: test_high3_5;
       "HIGH-4 line numbers" >:: test_high4_lines;
       "HIGH-6 nominal safety" >:: test_high6_nominal;
       "MED/LOW regressions" >:: test_med_low;
       "round-2 surgical regressions" >:: test_r2_regressions;
       "round-3 surgical regressions" >:: test_r3_regressions;
       "quote/defmacro runtime escape" >:: test_quote_escape;
     ])
