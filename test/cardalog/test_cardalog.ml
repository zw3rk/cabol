(** CardaLog smoke + Facts det-query tests (Gate 4 / PARALLEL-FE D1). *)

open OUnit2
open Cabol_backend
open Cabol_cardalog

(** Substring test, mirroring the PasCard FE helper so reject-path UPLC
    can be asserted to contain an [error] term (not merely be non-empty). *)
let contains_substr hay needle =
  let n = String.length needle in
  let len = String.length hay in
  let rec loop i =
    if i + n > len then false
    else if String.sub hay i n = needle then true
    else loop (i + 1)
  in
  loop 0

let test_compile_smoke_artifacts _ =
  let out = Cardalog.compile_smoke () in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "cardalog smoke: expected Some artifacts, got None; diags=[%s]" diags)
  | Some arts ->
      assert_bool "cardalog smoke: uplc_text non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "cardalog smoke: no Error diagnostics"
    (not (Diagnostic.has_error out.diagnostics))

let test_smoke_program_is_named _ =
  let prog = Cardalog.smoke_program () in
  assert_equal ~printer:(fun s -> s) "CardaLog-smoke" prog.name;
  assert_equal ~msg:"smoke param" [ "ctx" ] prog.params

(** D1: ground fact + query_holds true → accept compile. *)
let test_facts_query_holds_accept _ =
  let store = Facts.fixture_authorized_alice () in
  assert_bool "alice authorized"
    (Facts.query_holds store ~pred:"authorized" ~args:[ "alice" ]);
  assert_bool "bob not authorized"
    (not (Facts.query_holds store ~pred:"authorized" ~args:[ "bob" ]));
  let out =
    Facts.compile_query ~name:"CardaLog-auth-ok" store ~pred:"authorized"
      ~args:[ "alice" ] ~reject_message:"not authorized"
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "facts accept: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "facts accept: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "facts accept: no Error" (not (Diagnostic.has_error out.diagnostics))

(** D1: missing fact → reject CPS program still compiles. *)
let test_facts_query_miss_reject _ =
  let store = Facts.fixture_authorized_alice () in
  let out =
    Facts.compile_query ~name:"CardaLog-auth-miss" store ~pred:"authorized"
      ~args:[ "bob" ] ~reject_message:"not authorized"
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "facts reject: expected artifacts for reject program; diags=[%s]"
           diags)
  | Some arts ->
      assert_bool "facts reject: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "facts reject: no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** D2: Horn rule allowed(X) :- authorized(X), active(X) — host derive. *)
let test_rule_derive_allowed _ =
  let store = Facts.fixture_allowed_rule () in
  assert_bool "alice allowed after rule"
    (Facts.query_holds store ~pred:"allowed" ~args:[ "alice" ]);
  assert_bool "bob not allowed (no active)"
    (not (Facts.query_holds store ~pred:"allowed" ~args:[ "bob" ]));
  let base =
    Facts.empty
    |> fun s -> Facts.assert_fact s ~pred:"authorized" ~args:[ "alice" ]
    |> fun s -> Facts.assert_fact s ~pred:"active" ~args:[ "alice" ]
  in
  assert_bool "body holds for alice"
    (Facts.body_holds base Facts.rule_allowed.body ~args:[ "alice" ]);
  let out =
    Facts.compile_from_rule ~name:"CardaLog-rule-ok" base Facts.rule_allowed
      ~args:[ "alice" ] ~reject_message:"not allowed"
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "rule accept: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "rule accept: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "rule accept: no Error" (not (Diagnostic.has_error out.diagnostics))

(** D2: rule body incomplete → reject compile. *)
let test_rule_miss_reject _ =
  let base =
    Facts.empty
    |> fun s -> Facts.assert_fact s ~pred:"authorized" ~args:[ "bob" ]
  in
  let out =
    Facts.compile_from_rule ~name:"CardaLog-rule-miss" base Facts.rule_allowed
      ~args:[ "bob" ] ~reject_message:"not allowed"
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "rule reject: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "rule reject: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "rule reject: no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** M3 — Relational Core (RelCore) host module.

    [Relcore] is the file module exposed by [open Cabol_cardalog]; we
    open it so the M3 tests read cleanly. *)
open Relcore

(** M3: set semantics — asserting a duplicate fact does not grow the base. *)
let test_relcore_set_semantics _ =
  let b =
    empty_base
    |> fun b -> assert_fact b { pred = "p"; args = [ TStr "a" ] }
  in
  let one = List.length (pred_atoms b "p") in
  let b' =
    assert_fact b { pred = "p"; args = [ TStr "a" ] (* duplicate *) }
  in
  let two = List.length (pred_atoms b' "p") in
  assert_equal ~msg:"first insert adds one" ~printer:(fun n -> string_of_int n)
    1 one;
  assert_equal ~msg:"duplicate is deduped (set semantics)"
    ~printer:(fun n -> string_of_int n) 1 two;
  (* distinct value added *)
  let b'' = assert_fact b' { pred = "p"; args = [ TStr "b" ] } in
  assert_equal ~msg:"distinct value added" ~printer:(fun n -> string_of_int n)
    2 (List.length (pred_atoms b'' "p"))

(** M3: mode checker accepts a range-restricted rule and rejects an
    unsafe one whose head variable is not bound by any body atom. *)
let test_relcore_mode_check _ =
  (* rule_signer_role is range-restricted: both head vars r, w appear in
     the positive body. *)
  (match check_mode rule_signer_role with
  | Ok () -> ()
  | Error e ->
      assert_failure ("rule_signer_role should be well-moded: " ^ e));
  (* rule_even_double is range-restricted too. *)
  (match check_mode rule_even_double with
  | Ok () -> ()
  | Error e ->
      assert_failure ("rule_even_double should be well-moded: " ^ e));
  (* Unsafe: head var "free" never occurs in the body. *)
  let bad : rule =
    {
      name = "bad";
      head = "bad";
      head_args = [ PVar "free" ];
      body = [ pos "q" [ PVar "x" ] ];
      det = SemiDet;
    }
  in
  (match check_mode bad with
  | Ok () -> assert_failure "unbound head var should fail mode check"
  | Error e -> assert_bool "CLOG-E1004 unbound head" (String.length e > 0));
  let failed_closed =
    try
      ignore (derive_rule empty_base bad);
      false
    with
    | Invalid_argument msg -> contains_substr msg "CLOG-E1004"
    | _ -> false
  in
  assert_bool "derive_rule fails closed with Invalid_argument CLOG-E1004"
    failed_closed;
  (* Safe despite left-to-right ordering: every goal enumerates its own
     finite relation, so x and y are both bound by their atoms. *)
  let ok_cross : rule =
    {
      name = "ok_cross";
      head = "ok_cross";
      head_args = [ PVar "x" ];
      body =
        [
          pos "q" [ PVar "x" ];
          pos "r" [ PVar "y" ];
        ];
      det = SemiDet;
    }
  in
  (match check_mode ok_cross with
  | Ok () -> ()
  | Error e ->
      assert_failure ("ok_cross should be well-moded (x bound by body): " ^ e));
  (* CLOG-4: rule_safe is well-moded — [w] bound by positive [person]
     before the negated [blocked] literal consumes it. *)
  (match check_mode rule_safe with
  | Ok () -> ()
  | Error e ->
      assert_failure ("rule_safe should be well-moded: " ^ e));
  (* CLOG-4: unsafe NAF — [y] appears only in a negated literal and is
     never bound by a positive goal. Head [x] is bound by person so this
     surfaces CLOG-E1005 (not the free-head CLOG-E1004). *)
  let bad_neg : rule =
    {
      name = "bad_neg";
      head = "bad_neg";
      head_args = [ PVar "x" ];
      body =
        [
          pos "person" [ PVar "x" ];
          neg "blocked" [ PVar "y" ];
        ];
      det = SemiDet;
    }
  in
  (match check_mode bad_neg with
  | Ok () -> assert_failure "unbound negated var should fail mode check"
  | Error e ->
      assert_bool ("CLOG-E1005 unsafe negation; got: " ^ e)
        (contains_substr e "CLOG-E1005"))

let test_relcore_negation_binder_order _ =
  let bad : rule =
   {
     name = "neg_before_bind";
     head = "ok";
     head_args = [ PVar "x" ];
     body = [ neg "blocked" [ PVar "x" ]; pos "person" [ PVar "x" ] ];
     det = SemiDet;
   }
  in
  (match check_mode bad with
  | Ok () -> assert_failure "negated goal before binder should fail"
  | Error e ->
      assert_bool "negation-before-binder is CLOG-E1005"
        (contains_substr e "CLOG-E1005"));
  let good : rule =
   {
     bad with
     name = "bind_before_neg";
     body = [ pos "person" [ PVar "x" ]; neg "blocked" [ PVar "x" ] ];
   }
  in
  match check_mode good with
  | Ok () -> ()
  | Error e -> assert_failure ("binder-before-negation should pass: " ^ e)

let test_relcore_intensional_negation_guard _ =
  let base =
    assert_fact empty_base { pred = "domain"; args = [ TInt 1 ] }
  in
  let p_rule : rule =
    {
      name = "p_rule";
      head = "p";
      head_args = [ PVar "x" ];
      body = [ pos "domain" [ PVar "x" ]; neg "q" [ PVar "x" ] ];
      det = SemiDet;
    }
  in
  let q_rule : rule =
    {
      name = "q_rule";
      head = "q";
      head_args = [ PVar "x" ];
      body = [ pos "domain" [ PVar "x" ]; neg "p" [ PVar "x" ] ];
      det = SemiDet;
    }
  in
  let held_preds rules =
    let saturated = saturate base rules in
    List.filter
      (fun pred -> goal_holds saturated ~pred ~args:[ TInt 1 ])
      [ "p"; "q" ]
  in
  let try_held_preds rules =
    try `Held (held_preds rules) with
    | Invalid_argument msg -> `Rejected msg
  in
  match (try_held_preds [ p_rule; q_rule ], try_held_preds [ q_rule; p_rule ]) with
  | `Held forward, `Held reverse ->
      assert_bool
        (Printf.sprintf
           "expected CLOG-E2201 rejection; legacy order-dependent held predicates: [p_rule;q_rule]=[%s], [q_rule;p_rule]=[%s]"
           (String.concat "," forward) (String.concat "," reverse))
        (forward <> reverse);
      assert_failure
        (Printf.sprintf
           "expected both permutations to reject with CLOG-E2201; observed order-dependent held predicates [p_rule;q_rule]=[%s], [q_rule;p_rule]=[%s]"
           (String.concat "," forward) (String.concat "," reverse))
  | `Rejected forward, `Rejected reverse ->
      assert_equal ~msg:"intensional-negation diagnostic is permutation-stable"
        ~printer:(fun s -> s) forward reverse;
      assert_bool "mutual-cycle diagnostic code"
        (contains_substr forward "CLOG-E2201");
      assert_bool "mutual-cycle diagnostic names caller p"
        (contains_substr forward "caller p");
      assert_bool "mutual-cycle diagnostic names negated callee q"
        (contains_substr forward "callee q")
  | `Held held, `Rejected msg | `Rejected msg, `Held held ->
      assert_failure
        (Printf.sprintf
           "intensional-negation permutations disagreed: held=[%s], rejected=[%s]"
           (String.concat "," held) msg)

let test_relcore_intensional_negation_rejections _ =
  let base =
    assert_fact empty_base { pred = "domain"; args = [ TInt 1 ] }
  in
  let expect_rejection ~rules ~caller ~callee =
    try
      ignore (saturate base rules);
      assert_failure
        (Printf.sprintf "expected CLOG-E2201 for %s negating %s" caller callee)
    with
    | Invalid_argument msg ->
        assert_bool "intensional-negation diagnostic code"
          (contains_substr msg "CLOG-E2201");
        assert_bool "diagnostic names caller"
          (contains_substr msg ("caller " ^ caller));
        assert_bool "diagnostic names negated callee"
          (contains_substr msg ("callee " ^ callee))
  in
  let self_rule : rule =
    {
      name = "self_rule";
      head = "p";
      head_args = [ PVar "x" ];
      body = [ pos "domain" [ PVar "x" ]; neg "p" [ PVar "x" ] ];
      det = SemiDet;
    }
  in
  expect_rejection ~rules:[ self_rule ] ~caller:"p" ~callee:"p";
  let q_rule : rule =
    {
      name = "positive_q_rule";
      head = "q";
      head_args = [ PVar "x" ];
      body = [ pos "domain" [ PVar "x" ] ];
      det = SemiDet;
    }
  in
  let p_rule : rule =
    {
      name = "negative_p_rule";
      head = "p";
      head_args = [ PVar "x" ];
      body = [ pos "domain" [ PVar "x" ]; neg "q" [ PVar "x" ] ];
      det = SemiDet;
    }
  in
  expect_rejection ~rules:[ q_rule; p_rule ] ~caller:"p" ~callee:"q"

let test_relcore_extensional_negation_and_positive_saturation _ =
  let base =
    assert_fact empty_base { pred = "domain"; args = [ TInt 1 ] }
  in
  let safe_rule : rule =
    {
      name = "safe_extensional_rule";
      head = "safe";
      head_args = [ PVar "x" ];
      body = [ pos "domain" [ PVar "x" ]; neg "blocked" [ PVar "x" ] ];
      det = SemiDet;
    }
  in
  let saturated = saturate base [ safe_rule ] in
  assert_bool "ground extensional negation still derives"
    (goal_holds saturated ~pred:"safe" ~args:[ TInt 1 ]);
  let positive_rule : rule =
    {
      name = "positive_q_rule";
      head = "q";
      head_args = [ PVar "x" ];
      body = [ pos "domain" [ PVar "x" ] ];
      det = SemiDet;
    }
  in
  let positive_saturated = saturate base [ positive_rule ] in
  assert_bool "positive finite saturation remains unchanged"
    (goal_holds positive_saturated ~pred:"q" ~args:[ TInt 1 ])

(** M3: finite join termination — [join_all] returns a finite list for
    a two-goal join sharing a variable. *)
let test_relcore_join_terminates _ =
  let base = fixture_signer_role () in
  (* Manually exercise the join plan on the rule body. *)
  let goals = rule_signer_role.body in
  let substs = join_all base [] goals in
  (* alice binds w and satisfies signer; bob does not. So exactly one
     substitution: { r -> admin, w -> alice }. *)
  assert_equal ~msg:"join yields one satisfying substitution"
    ~printer:(fun n -> string_of_int n) 1 (List.length substs);
  let s = List.hd substs in
  (match lookup_subst s "w" with
  | Some (TStr who) -> assert_equal ~printer:(fun x -> x) "alice" who
  | _ -> assert_failure "expected w -> alice");
  (* Termination guard: an empty body returns the empty substitution
     exactly once. *)
  assert_equal ~msg:"empty body → one empty subst" ~printer:(fun n ->
      string_of_int n) 1 (List.length (join_all base [] []))

(** M3: derivation — [signer_role(admin, alice)] derives, bob does not. *)
let test_relcore_derive_join _ =
  let base = fixture_signer_role () in
  let derived = derive_rule base rule_signer_role in
  (* Exactly one derived head atom: signer_role(admin, alice). *)
  assert_equal ~msg:"one derivation for fixture" ~printer:(fun n ->
      string_of_int n) 1 (List.length derived);
  let a = List.hd derived in
  assert_equal ~printer:(fun x -> x) "signer_role" a.pred;
  assert_equal ~msg:"derived args [admin; alice]"
    ~printer:(fun xs -> String.concat "," (List.map term_to_string xs))
    [ TStr "admin"; TStr "alice" ] a.args;
  (* goal_holds on the saturated base. *)
  let saturated = saturate base [ rule_signer_role ] in
  assert_bool "signer_role(admin, alice) holds after saturation"
    (goal_holds saturated ~pred:"signer_role"
       ~args:[ TStr "admin"; TStr "alice" ]);
  assert_bool "signer_role(admin, bob) does NOT hold"
    (not
       (goal_holds saturated ~pred:"signer_role"
          ~args:[ TStr "admin"; TStr "bob" ]))

(** M3: det integer-keyed join — even_double(2,4) and (4,8) derive. *)
let test_relcore_derive_int_join _ =
  let base = fixture_even_double () in
  let saturated = saturate base [ rule_even_double ] in
  assert_bool "even_double(2,4) holds"
    (goal_holds saturated ~pred:"even_double" ~args:[ TInt 2; TInt 4 ]);
  assert_bool "even_double(4,8) holds"
    (goal_holds saturated ~pred:"even_double" ~args:[ TInt 4; TInt 8 ]);
  assert_bool "even_double(2,8) does NOT hold (no such double)"
    (not
       (goal_holds saturated ~pred:"even_double" ~args:[ TInt 2; TInt 8 ]));
  (* Set semantics: exactly 2 derived atoms under even_double. *)
  assert_equal ~msg:"two even_double atoms" ~printer:(fun n -> string_of_int n)
    2 (List.length (pred_atoms saturated "even_double"))

(** M3: saturate terminates (fixpoint reached) on nonrecursive rules. *)
let test_relcore_saturate_terminates _ =
  let base = fixture_signer_role () in
  (* Nonrecursive: saturate returns immediately after one productive
     step + one no-op. No exception. *)
  let saturated = saturate base [ rule_signer_role ] in
  (* A second saturation is a no-op: same atom count. *)
  let saturated2 = saturate saturated [ rule_signer_role ] in
  assert_equal ~msg:"re-saturation is a no-op" ~printer:(fun n ->
      string_of_int n)
    (List.length (pred_atoms saturated "signer_role"))
    (List.length (pred_atoms saturated2 "signer_role"))

(** M3: relational accept policy compiles an accept program when the goal
    holds, via [compile_from_cps] under No_fields. *)
let test_relcore_policy_accept_compile _ =
  let base = fixture_signer_role () in
  let out =
    compile_policy ~name:"CardaLog-relcore-accept" base [ rule_signer_role ]
      ~goal_pred:"signer_role"
      ~goal_args:[ TStr "admin"; TStr "alice" ]
      ~reject_message:"not authorized via signer_role"
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "relcore accept: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "relcore accept: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "relcore accept: no Error"
    (not (Diagnostic.has_error out.diagnostics))

(** M3: relational reject policy compiles a reject program when the goal
    does not hold. *)
let test_relcore_policy_reject_compile _ =
  let base = fixture_signer_role () in
  let out =
    compile_policy ~name:"CardaLog-relcore-reject" base [ rule_signer_role ]
      ~goal_pred:"signer_role"
      ~goal_args:[ TStr "admin"; TStr "bob" ]
      ~reject_message:"not authorized via signer_role"
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "relcore reject: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "relcore reject: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "relcore reject: no Error"
    (not (Diagnostic.has_error out.diagnostics))

(** M3: witness label on typed terms + recheck invariant. *)
let test_relcore_witness _ =
  let base = saturate (fixture_signer_role ()) [ rule_signer_role ] in
  let hold =
    witness_label base ~pred:"signer_role"
      ~args:[ TStr "admin"; TStr "alice" ]
  in
  let miss =
    witness_label base ~pred:"signer_role"
      ~args:[ TStr "admin"; TStr "bob" ]
  in
  assert_equal ~printer:(fun s -> s) "witness:signer_role(admin,alice)" hold;
  assert_equal ~printer:(fun s -> s) "witness:missing:signer_role(admin,bob)"
    miss;
  (* Recheck: a held label rechecks true; a missing label rechecks false. *)
  assert_bool "recheck held label"
    (witness_recheck base ~pred:"signer_role"
       ~args:[ TStr "admin"; TStr "alice" ] hold);
  assert_bool "missing label fails recheck"
    (not
       (witness_recheck base ~pred:"signer_role"
          ~args:[ TStr "admin"; TStr "bob" ] miss));
  (* compile_policy_with_witness embeds the label on reject. *)
  let out =
    compile_policy_with_witness ~name:"CardaLog-relcore-witness-miss" base
      [ rule_signer_role ]
      ~goal_pred:"signer_role"
      ~goal_args:[ TStr "admin"; TStr "bob" ]
  in
  assert_bool "witness miss compiles"
    (Option.is_some out.artifacts
    && not (Diagnostic.has_error out.diagnostics));
  let out_ok =
    compile_policy_with_witness ~name:"CardaLog-relcore-witness-ok" base
      [ rule_signer_role ]
      ~goal_pred:"signer_role"
      ~goal_args:[ TStr "admin"; TStr "alice" ]
  in
  assert_bool "witness ok compiles"
    (Option.is_some out_ok.artifacts
    && not (Diagnostic.has_error out_ok.diagnostics))
let test_witness_label_stable _ =
  let store = Facts.fixture_authorized_alice () in
  let hold = Facts.witness_label store ~pred:"authorized" ~args:[ "alice" ] in
  let miss = Facts.witness_label store ~pred:"authorized" ~args:[ "bob" ] in
  assert_equal ~printer:(fun s -> s) "witness:authorized(alice)" hold;
  assert_equal ~printer:(fun s -> s) "witness:missing:authorized(bob)" miss;
  (* Stability: second call identical. *)
  assert_equal ~printer:(fun s -> s) hold
    (Facts.witness_label store ~pred:"authorized" ~args:[ "alice" ]);
  assert_equal ~printer:(fun s -> s) miss
    (Facts.witness_label store ~pred:"authorized" ~args:[ "bob" ]);
  let rej = Facts.reject_with_witness store ~pred:"authorized" ~args:[ "bob" ] in
  assert_equal ~printer:(fun s -> s)
    "not proven: witness:missing:authorized(bob)" rej;
  let out =
    Facts.compile_query_with_witness ~name:"CardaLog-witness-miss" store
      ~pred:"authorized" ~args:[ "bob" ]
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "witness reject: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "witness reject: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "witness reject: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (* Accept path with witness-aware compiler still green. *)
  let out_ok =
    Facts.compile_query_with_witness ~name:"CardaLog-witness-ok" store
      ~pred:"authorized" ~args:[ "alice" ]
  in
  assert_bool "witness accept artifacts"
    (Option.is_some out_ok.artifacts
    && not (Diagnostic.has_error out_ok.diagnostics))

(** CLOG-0 — host explain tree covers both REJECT and ACCEPT decisions,
    names the goal atom, lists rule heads with det, and carries a
    witness line. This is the dedicated CLOG-0 evidence (not only the
    nested ACCEPT checks inside policy residuals). *)
let test_relcore_explain_goal _ =
  (* REJECT: empty rules + empty base → goal missing. *)
  let lines_miss =
    Relcore.explain_goal Relcore.empty_base [] ~pred:"g"
      ~args:[ Relcore.TInt 1 ]
  in
  let joined = String.concat "\n" lines_miss in
  assert_bool "has goal line" (String.length joined > 0);
  assert_bool "goal atom named"
    (List.exists (fun l -> String.equal l "goal g(1)") lines_miss);
  assert_bool "decision REJECT"
    (List.exists (fun l -> String.equal l "decision REJECT") lines_miss);
  assert_bool "witness missing"
    (List.exists
       (fun l -> String.length l > 8 && String.sub l 0 8 = "witness ")
       lines_miss);
  (* ACCEPT: signer_role fixture + rule → decision ACCEPT + rule line. *)
  let lines_ok =
    Relcore.explain_goal (Relcore.fixture_signer_role ())
      [ Relcore.rule_signer_role ] ~pred:"signer_role"
      ~args:[ Relcore.TStr "admin"; Relcore.TStr "alice" ]
  in
  assert_bool "goal named with args"
    (List.exists
       (fun l -> String.equal l "goal signer_role(admin,alice)") lines_ok);
  assert_bool "rule line present"
    (List.exists
       (fun l -> contains_substr l "rule[0] signer_role") lines_ok);
  assert_bool "det marker on rule line"
    (List.exists (fun l -> contains_substr l "det=semidet") lines_ok);
  assert_bool "decision ACCEPT"
    (List.exists (fun l -> String.equal l "decision ACCEPT") lines_ok);
  assert_bool "witness success form"
    (List.exists
       (fun l -> contains_substr l "witness witness:signer_role(admin,alice)")
       lines_ok);
  assert_bool "facts_after_saturate line"
    (List.exists
       (fun l -> contains_substr l "facts_after_saturate=") lines_ok)

(** CLOG-1 — check_determinism against a finite base.

    SemiDet with one solution is ok; SemiDet inventing two distinct head
    atoms is CLOG-E1208; Det with zero solutions is CLOG-E1209. Mode
    errors still surface first (CLOG-E1004). *)
let test_relcore_check_determinism _ =
  let base = Relcore.fixture_signer_role () in
  (* Happy: rule_signer_role is SemiDet and yields exactly one head. *)
  (match Relcore.check_determinism base Relcore.rule_signer_role with
  | Ok () -> ()
  | Error e ->
      assert_failure ("signer_role should be well-det on fixture: " ^ e));
  (* Multi-solution rule declared SemiDet → CLOG-E1208.
     body: person(X) only; head h(X) → one solution per person. *)
  let multi : Relcore.rule =
    {
      name = "multi_h";
      head = "h";
      head_args = [ Relcore.PVar "x" ];
      body = [ Relcore.pos "person" [ Relcore.PVar "x" ] ];
      det = Relcore.SemiDet;
    }
  in
  let multi_base =
    Relcore.empty_base
    |> fun b ->
    Relcore.assert_fact b
      { Relcore.pred = "person"; args = [ Relcore.TStr "a" ] }
    |> fun b ->
    Relcore.assert_fact b
      { Relcore.pred = "person"; args = [ Relcore.TStr "b" ] }
  in
  (match Relcore.check_determinism multi_base multi with
  | Ok () -> assert_failure "two solutions should fail SemiDet check"
  | Error e ->
      assert_bool ("CLOG-E1208 multi; got: " ^ e)
        (contains_substr e "CLOG-E1208"));
  (* Det with zero solutions → CLOG-E1209. *)
  let det_miss : Relcore.rule =
    {
      name = "det_miss";
      head = "det_miss";
      head_args = [ Relcore.PVar "x" ];
      body = [ Relcore.pos "missing_rel" [ Relcore.PVar "x" ] ];
      det = Relcore.Det;
    }
  in
  (match Relcore.check_determinism Relcore.empty_base det_miss with
  | Ok () -> assert_failure "Det with 0 solutions should fail"
  | Error e ->
      assert_bool ("CLOG-E1209 zero; got: " ^ e)
        (contains_substr e "CLOG-E1209"));
  (* Det with exactly one solution on a single-person base is ok. *)
  let det_ok : Relcore.rule = { multi with name = "det_ok"; det = Relcore.Det } in
  let one_person =
    Relcore.empty_base
    |> fun b ->
    Relcore.assert_fact b
      { Relcore.pred = "person"; args = [ Relcore.TStr "a" ] }
  in
  (match Relcore.check_determinism one_person det_ok with
  | Ok () -> ()
  | Error e -> assert_failure ("Det one solution should pass: " ^ e));
  (* Mode error still wins over det check. *)
  let bad_mode : Relcore.rule =
    {
      name = "bad";
      head = "bad";
      head_args = [ Relcore.PVar "free" ];
      body = [ Relcore.pos "q" [ Relcore.PVar "x" ] ];
      det = Relcore.SemiDet;
    }
  in
  (match Relcore.check_determinism Relcore.empty_base bad_mode with
  | Ok () -> assert_failure "unbound head should fail before det"
  | Error e ->
      assert_bool ("CLOG-E1004 first; got: " ^ e)
        (contains_substr e "CLOG-E1004"))

(** CLOG-2: recovery-vault policy compiles accept (alice@v1) / reject (bob@v2).

    Full residual path:
      Relcore.compile_recovery_vault → artifacts → Eval_reference.evaluate_validator
        accept → unit success; reject → Failure and UPLC carries [(error)].
    Host side: goal_holds after saturate + witness_recheck + explain_goal. *)
let test_recovery_vault_policy _ =
  let out_ok =
    Relcore.compile_recovery_vault ~name:"CardaLog-vault-ok" ~vault:"v1"
      ~who:"alice" ()
  in
  (match out_ok.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out_ok.diagnostics)
      in
      assert_failure ("vault ok artifacts: " ^ diags)
  | Some a ->
      assert_bool "vault ok uplc" (String.length a.uplc_text > 0);
      (* Accept path is halt-unit: must not lower to TError. *)
      assert_bool "vault ok: accept UPLC has no error term"
        (not (contains_substr (String.lowercase_ascii a.uplc_text) "error"));
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "vault ok Eval_reference unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  assert_bool "vault ok no Error"
    (not (Diagnostic.has_error out_ok.diagnostics));
  (* Reject: bob authorized on closed vault v2 — recovery_open(v2) missing. *)
  let out_bad =
    Relcore.compile_recovery_vault ~name:"CardaLog-vault-bad" ~vault:"v2"
      ~who:"bob" ()
  in
  (match out_bad.artifacts with
  | None -> assert_failure "vault reject still produces UPLC error term"
  | Some a ->
      assert_bool "vault reject uplc" (String.length a.uplc_text > 0);
      assert_bool "vault reject: uplc carries an error term"
        (contains_substr (String.lowercase_ascii a.uplc_text) "error");
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "vault reject Eval_reference Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  assert_bool "vault reject no compiler Error"
    (not (Diagnostic.has_error out_bad.diagnostics));
  (* Host: finite derive + witness recheck on the same fixture. *)
  let base =
    Relcore.saturate
      (Relcore.fixture_recovery_vault ())
      [ Relcore.rule_vault_recover ]
  in
  assert_bool "vault_recover(v1,alice) holds"
    (Relcore.goal_holds base ~pred:"vault_recover"
       ~args:[ Relcore.TStr "v1"; Relcore.TStr "alice" ]);
  assert_bool "vault_recover(v2,bob) does not hold"
    (not
       (Relcore.goal_holds base ~pred:"vault_recover"
          ~args:[ Relcore.TStr "v2"; Relcore.TStr "bob" ]));
  let hold =
    Relcore.witness_label base ~pred:"vault_recover"
      ~args:[ Relcore.TStr "v1"; Relcore.TStr "alice" ]
  in
  let miss =
    Relcore.witness_label base ~pred:"vault_recover"
      ~args:[ Relcore.TStr "v2"; Relcore.TStr "bob" ]
  in
  assert_equal ~printer:(fun s -> s) "witness:vault_recover(v1,alice)" hold;
  assert_equal ~printer:(fun s -> s) "witness:missing:vault_recover(v2,bob)"
    miss;
  assert_bool "vault recheck held label"
    (Relcore.witness_recheck base ~pred:"vault_recover"
       ~args:[ Relcore.TStr "v1"; Relcore.TStr "alice" ] hold);
  assert_bool "vault missing label fails recheck"
    (not
       (Relcore.witness_recheck base ~pred:"vault_recover"
          ~args:[ Relcore.TStr "v2"; Relcore.TStr "bob" ] miss));
  (* Host explain tree on accept path. *)
  let lines =
    Relcore.explain_goal (Relcore.fixture_recovery_vault ())
      [ Relcore.rule_vault_recover ] ~pred:"vault_recover"
      ~args:[ Relcore.TStr "v1"; Relcore.TStr "alice" ]
  in
  assert_bool "vault explain ACCEPT"
    (List.exists (fun l -> String.equal l "decision ACCEPT") lines)

(** CLOG-2: negative case — goal fails → reject UPLC carries an error term.

    The accept path halts on [unit]; the reject path lowers to [TError],
    whose UPLC pretty-printer emits [(error)]. Asserting [error] is
    present distinguishes a genuine reject from a non-empty-but-halting
    accept program. We use the uncovered failure path: an OPEN vault
    ([v1]) with an UNAUTHORIZED user ([bob]) — [authorized(v1,bob)] is
    absent, so the rule body fails on the first conjunct. *)
let test_recovery_vault_reject_is_error_term _ =
  let out_bad =
    Relcore.compile_recovery_vault ~name:"CardaLog-vault-reject-term"
      ~vault:"v1" ~who:"bob" ()
  in
  (match out_bad.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out_bad.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "vault reject-term: expected artifacts for reject program; diags=[%s]"
           diags)
  | Some a ->
      assert_bool "vault reject-term: uplc non-empty"
        (String.length a.uplc_text > 0);
      assert_bool "vault reject-term: uplc carries an error term"
        (contains_substr (String.lowercase_ascii a.uplc_text) "error");
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "vault reject-term Eval_reference Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  (* No compiler Error diagnostic: reject is a runtime error term, not a
     compile failure (matches the always-reject pattern in sibling FEs). *)
  assert_bool "vault reject-term: no compiler Error"
    (not (Diagnostic.has_error out_bad.diagnostics))

(** CLOG-2 second finite policy — signer-role two-body join.

    A distinct policy on the shipped compile path (not the recovery-vault
    fixture): [signer_role(admin, alice)] holds via a shared-variable join,
    [signer_role(admin, bob)] fails because bob is not a signer. Both paths
    exercise [compile_policy_with_witness] → [compile_from_cps], then are
    observationally evaluated with [Eval_reference] (BE-009): accept → unit,
    reject → Failure. *)
let test_signer_role_policy _ =
  (* Accept: signer_role(admin, alice) — role_holder + signer both hold. *)
  let out_ok =
    Relcore.compile_signer_role ~name:"CardaLog-signer-ok" ~role:"admin"
      ~who:"alice" ()
  in
  (match out_ok.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out_ok.diagnostics)
      in
      assert_failure ("signer ok artifacts: " ^ diags)
  | Some a ->
      assert_bool "signer ok uplc" (String.length a.uplc_text > 0);
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "signer ok Eval_reference unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  assert_bool "signer ok no Error"
    (not (Diagnostic.has_error out_ok.diagnostics));
  (* Reject: signer_role(admin, bob) — bob holds no signer fact. *)
  let out_bad =
    Relcore.compile_signer_role ~name:"CardaLog-signer-bad" ~role:"admin"
      ~who:"bob" ()
  in
  (match out_bad.artifacts with
  | None -> assert_failure "signer reject still produces UPLC error term"
  | Some a ->
      assert_bool "signer reject uplc" (String.length a.uplc_text > 0);
      assert_bool "signer reject uplc carries an error term"
        (contains_substr (String.lowercase_ascii a.uplc_text) "error");
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "signer reject Eval_reference Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  assert_bool "signer reject no compiler Error"
    (not (Diagnostic.has_error out_bad.diagnostics));
  (* Host: derive + witness recheck on the shared-variable join fixture. *)
  let base =
    Relcore.saturate (Relcore.fixture_signer_role ())
      [ Relcore.rule_signer_role ]
  in
  assert_bool "signer_role(admin,alice) holds"
    (Relcore.goal_holds base ~pred:"signer_role"
       ~args:[ Relcore.TStr "admin"; Relcore.TStr "alice" ]);
  assert_bool "signer_role(admin,bob) does not hold"
    (not
       (Relcore.goal_holds base ~pred:"signer_role"
          ~args:[ Relcore.TStr "admin"; Relcore.TStr "bob" ]));
  let hold =
    Relcore.witness_label base ~pred:"signer_role"
      ~args:[ Relcore.TStr "admin"; Relcore.TStr "alice" ]
  in
  assert_bool "signer recheck held label"
    (Relcore.witness_recheck base ~pred:"signer_role"
       ~args:[ Relcore.TStr "admin"; Relcore.TStr "alice" ] hold);
  (* Host explain tree confirms the accept decision on the join path. *)
  let lines =
    Relcore.explain_goal (Relcore.fixture_signer_role ())
      [ Relcore.rule_signer_role ] ~pred:"signer_role"
      ~args:[ Relcore.TStr "admin"; Relcore.TStr "alice" ]
  in
  assert_bool "signer explain ACCEPT"
    (List.exists (fun l -> String.equal l "decision ACCEPT") lines)

(** CLOG-2 witness recheck hardening — a label carries no trust by itself
    (S4-WITNESS-PLACEMENT.md). [witness_recheck] must RE-DERIVE the
    decision against the current base, not accept a well-formed label
    string. The happy held/missing paths are covered above; these are the
    adversarial cases that prove the recheck re-derives. *)
let test_witness_recheck_hardening _ =
  let holding =
    saturate (fixture_signer_role ()) [ rule_signer_role ]
  in
  let ok_label =
    witness_label holding ~pred:"signer_role"
      ~args:[ TStr "admin"; TStr "alice" ]
  in
  assert_equal ~printer:(fun s -> s)
    "witness:signer_role(admin,alice)" ok_label;
  (* Sanity: the held label rechecks true on the holding base. *)
  assert_bool "held label rechecks true on holding base"
    (witness_recheck holding ~pred:"signer_role"
       ~args:[ TStr "admin"; TStr "alice" ] ok_label);
  (* Adversarial 1 — STALE BASE: the success label was minted against a
     holding base, but is rechecked against a base where the goal no
     longer holds (empty base → no signer_role derivation). Re-derivation
     must fail; the label is not trusted. *)
  let stale = saturate empty_base [ rule_signer_role ] in
  assert_bool "stale base: success label NOT trusted"
    (not
       (witness_recheck stale ~pred:"signer_role"
          ~args:[ TStr "admin"; TStr "alice" ] ok_label));
  (* Adversarial 2 — WRONG ARGS: label names alice, recheck passes bob.
     [goal_holds] runs on the args passed to [witness_recheck], not on
     the args rendered in the label string. *)
  assert_bool "wrong args: recheck fails for bob"
    (not
       (witness_recheck holding ~pred:"signer_role"
          ~args:[ TStr "admin"; TStr "bob" ] ok_label));
  (* Adversarial 3 — WRONG PREDICATE: a well-formed success label for a
     different predicate must not pass recheck for [signer_role]. *)
  assert_bool "wrong predicate label rejected"
    (not
       (witness_recheck holding ~pred:"signer_role"
          ~args:[ TStr "admin"; TStr "alice" ] "witness:other(admin,alice)"));
  (* Adversarial 4 — TAMPERED MISSING→SUCCESS: a [missing:] label cannot
     be promoted to success by recheck, even on the holding base. *)
  let missing_label =
    witness_label holding ~pred:"signer_role"
      ~args:[ TStr "admin"; TStr "bob" ]
  in
  assert_equal ~printer:(fun s -> s)
    "witness:missing:signer_role(admin,bob)" missing_label;
  assert_bool "missing label rejected on holding base"
    (not
       (witness_recheck holding ~pred:"signer_role"
          ~args:[ TStr "admin"; TStr "alice" ] missing_label));
  (* Adversarial 5 — GARBAGE: a label without the [witness:] prefix is
     rejected outright. *)
  assert_bool "garbage label rejected"
    (not
       (witness_recheck holding ~pred:"signer_role"
          ~args:[ TStr "admin"; TStr "alice" ] "not-a-witness"))

(** CLOG-3 — host RelCore aggregates over finite relations.

    [count_atoms] and [sum_int_column] evaluate host-side; the on-chain
    residual stays a plain accept/reject program via [compile_decision].
    Aggregation policy: fail loud on type/arity mismatch. *)

(** count_atoms: cardinality of a finite relation (SET semantics). *)
let test_relcore_count_atoms _ =
  let base = Relcore.fixture_payments () in
  assert_equal ~msg:"payment count = 3" ~printer:(fun n -> string_of_int n) 3
    (Relcore.count_atoms base "payment");
  assert_equal ~msg:"score count = 2" ~printer:(fun n -> string_of_int n) 2
    (Relcore.count_atoms (Relcore.fixture_scores ()) "score");
  (* Closed-world: unknown predicate → 0. *)
  assert_equal ~msg:"unknown predicate → 0" ~printer:(fun n -> string_of_int n)
    0 (Relcore.count_atoms base "nope")

(** count_atoms honours SET semantics: duplicate tuples do not inflate. *)
let test_relcore_count_atoms_set_semantics _ =
  let b =
    Relcore.empty_base
    |> fun b -> Relcore.assert_fact b { Relcore.pred = "p"; args = [ TInt 1 ] }
  in
  let b' =
    Relcore.assert_fact b { Relcore.pred = "p"; args = [ TInt 1 ] (* dup *) }
  in
  assert_equal ~msg:"dup does not inflate count"
    ~printer:(fun n -> string_of_int n)
    1 (Relcore.count_atoms b' "p")

(** sum_int_column: sum of TInt column over a finite relation. *)
let test_relcore_sum_int_column _ =
  let base = Relcore.fixture_payments () in
  (* 100 + 40 + 60 = 200 at col 1. *)
  assert_equal ~msg:"payment sum col1 = 200" ~printer:(fun n -> string_of_int n)
    200 (Relcore.sum_int_column base "payment" ~col:1);
  (* Sum of ids at col 0: 1 + 2 + 3 = 6. *)
  assert_equal ~msg:"payment sum col0 = 6" ~printer:(fun n -> string_of_int n)
    6 (Relcore.sum_int_column base "payment" ~col:0);
  (* Scores: 7 + 9 = 16. *)
  assert_equal ~msg:"score sum col0 = 16" ~printer:(fun n -> string_of_int n)
    16
    (Relcore.sum_int_column (Relcore.fixture_scores ()) "score" ~col:0);
  (* Empty relation → 0 (identity of sum). *)
  assert_equal ~msg:"unknown predicate sum = 0"
    ~printer:(fun n -> string_of_int n)
    0 (Relcore.sum_int_column base "nope" ~col:0)

(** sum_int_column fails LOUD on a non-integer column value. *)
let test_relcore_sum_int_column_fail_loud _ =
  let b =
    Relcore.empty_base
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "mixed"; args = [ Relcore.TStr "x"; Relcore.TInt 5 ] }
  in
  (* col 0 is TStr — must raise (fail loud, not skip). *)
  (try
     ignore (Relcore.sum_int_column b "mixed" ~col:0);
     assert_failure "sum_int_column should fail loud on non-TInt column"
   with Invalid_argument _ -> ());
  (* Out-of-range column index must also raise. *)
  (try
     ignore (Relcore.sum_int_column b "mixed" ~col:5);
     assert_failure "sum_int_column should fail loud on out-of-range col"
   with Invalid_argument _ -> ())

(** CLOG-3 aggregate policy: sum threshold → accept (above) + reject (below).

    Full residual path: compile_payment_sum_threshold → artifacts →
    Eval_reference.evaluate_validator. Accept (sum 200 ≥ 150) → unit
    success; reject (200 < 250) → Failure and UPLC carries an error term. *)
let test_aggregate_sum_threshold_policy _ =
  (* Accept: 200 >= 150. *)
  let out_ok =
    Relcore.compile_payment_sum_threshold ~name:"CardaLog-agg-sum-ok"
      ~threshold:150 ()
  in
  (match out_ok.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out_ok.diagnostics)
      in
      assert_failure ("agg sum ok artifacts: " ^ diags)
  | Some a ->
      assert_bool "agg sum ok uplc" (String.length a.uplc_text > 0);
      assert_bool "agg sum ok: no error term (accept)"
        (not (contains_substr (String.lowercase_ascii a.uplc_text) "error"));
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "agg sum ok Eval_reference unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  assert_bool "agg sum ok no Error"
    (not (Diagnostic.has_error out_ok.diagnostics));
  (* Reject: 200 < 250. *)
  let out_bad =
    Relcore.compile_payment_sum_threshold ~name:"CardaLog-agg-sum-bad"
      ~threshold:250 ()
  in
  (match out_bad.artifacts with
  | None -> assert_failure "agg sum reject still produces UPLC error term"
  | Some a ->
      assert_bool "agg sum reject uplc" (String.length a.uplc_text > 0);
      assert_bool "agg sum reject uplc carries an error term"
        (contains_substr (String.lowercase_ascii a.uplc_text) "error");
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "agg sum reject Eval_reference Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  assert_bool "agg sum reject no compiler Error"
    (not (Diagnostic.has_error out_bad.diagnostics))

(** CLOG-3 bags — assert_bag_fact keeps multiplicity; count_bag_atoms
    counts dups; distinct_of projects bag→set. *)
let test_relcore_bags _ =
  let base = Relcore.fixture_obligation_bag () in
  assert_equal ~msg:"bag count obligation = 4"
    ~printer:(fun n -> string_of_int n) 4
    (Relcore.count_bag_atoms base "obligation");
  assert_equal ~msg:"distinct obligation = 2"
    ~printer:(fun n -> string_of_int n) 2
    (List.length (Relcore.distinct_of base "obligation"));
  (* Bag sum sees every row: 10+10+10+20 = 50. *)
  assert_equal ~msg:"bag sum col1 = 50" ~printer:(fun n -> string_of_int n)
    50 (Relcore.sum_int_column base "obligation" ~col:1);
  (* SET assert does not inflate; bag assert does. *)
  let one =
    Relcore.empty_base
    |> fun b ->
    Relcore.assert_fact b
      { Relcore.pred = "p"; args = [ Relcore.TInt 1 ] }
  in
  let set_dup =
    Relcore.assert_fact one { Relcore.pred = "p"; args = [ Relcore.TInt 1 ] }
  in
  let bag_dup =
    Relcore.assert_bag_fact one
      { Relcore.pred = "p"; args = [ Relcore.TInt 1 ] }
  in
  assert_equal ~msg:"set assert keeps 1" ~printer:(fun n -> string_of_int n)
    1 (Relcore.count_atoms set_dup "p");
  assert_equal ~msg:"bag assert yields 2" ~printer:(fun n -> string_of_int n)
    2 (Relcore.count_bag_atoms bag_dup "p")

(** CLOG-3 bag-count residual: accept (4 ≥ 4) / reject (4 < 5) via
    Eval_reference. Host bag eval only; residual is plain decision. *)
let test_obligation_bag_count_policy _ =
  let out_ok =
    Relcore.compile_obligation_bag_count_threshold
      ~name:"CardaLog-bag-count-ok" ~needed:4 ()
  in
  (match out_ok.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out_ok.diagnostics)
      in
      assert_failure ("bag count ok artifacts: " ^ diags)
  | Some a ->
      assert_bool "bag count ok uplc" (String.length a.uplc_text > 0);
      assert_bool "bag count ok: no error term"
        (not (contains_substr (String.lowercase_ascii a.uplc_text) "error"));
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "bag count ok Eval_reference unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  assert_bool "bag count ok no Error"
    (not (Diagnostic.has_error out_ok.diagnostics));
  let out_bad =
    Relcore.compile_obligation_bag_count_threshold
      ~name:"CardaLog-bag-count-bad" ~needed:5 ()
  in
  (match out_bad.artifacts with
  | None -> assert_failure "bag count reject still produces UPLC"
  | Some a ->
      assert_bool "bag count reject error term"
        (contains_substr (String.lowercase_ascii a.uplc_text) "error");
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "bag count reject Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  assert_bool "bag count reject no compiler Error"
    (not (Diagnostic.has_error out_bad.diagnostics))

(** CLOG-3 count-threshold policy: accept (3 ≥ 3) / reject (3 < 4). *)
let test_aggregate_count_threshold_policy _ =
  let out_ok =
    Relcore.compile_payment_count_threshold ~name:"CardaLog-agg-count-ok"
      ~needed:3 ()
  in
  (match out_ok.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out_ok.diagnostics)
      in
      assert_failure ("agg count ok artifacts: " ^ diags)
  | Some a ->
      assert_bool "agg count ok uplc" (String.length a.uplc_text > 0);
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "agg count ok Eval_reference unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  assert_bool "agg count ok no Error"
    (not (Diagnostic.has_error out_ok.diagnostics));
  let out_bad =
    Relcore.compile_payment_count_threshold ~name:"CardaLog-agg-count-bad"
      ~needed:4 ()
  in
  (match out_bad.artifacts with
  | None -> assert_failure "agg count reject still produces UPLC error term"
  | Some a ->
      assert_bool "agg count reject uplc" (String.length a.uplc_text > 0);
      assert_bool "agg count reject uplc carries an error term"
        (contains_substr (String.lowercase_ascii a.uplc_text) "error");
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "agg count reject Eval_reference Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  assert_bool "agg count reject no compiler Error"
    (not (Diagnostic.has_error out_bad.diagnostics))

(** CLOG-3 host all/any quantifiers over a finite boolean-flag relation. *)

(** all_holds: true iff every atom's flag column is [TBool true]; vacuous on
    empty; fails loud on a non-bool/out-of-range column. *)
let test_relcore_all_holds _ =
  let base = Relcore.fixture_gates () in
  (* gate(a,true), gate(b,false), gate(c,true): not all true (b is false). *)
  assert_bool "all_holds gate/1 is false (b is false)"
    (not (Relcore.all_holds base ~pred:"gate" ~col:1));
  (* An all-true relation vacuously/actually all-holds. *)
  let all_true =
    Relcore.empty_base
    |> fun b -> Relcore.assert_fact b { Relcore.pred = "ok"; args = [ Relcore.TStr "a"; Relcore.TBool true ] }
    |> fun b -> Relcore.assert_fact b { Relcore.pred = "ok"; args = [ Relcore.TStr "b"; Relcore.TBool true ] }
  in
  assert_bool "all_holds ok/1 is true" (Relcore.all_holds all_true ~pred:"ok" ~col:1);
  (* Closed-world: empty relation → vacuously all true. *)
  assert_bool "all_holds empty is vacuously true"
    (Relcore.all_holds Relcore.empty_base ~pred:"nope" ~col:0)

(** any_holds: true iff some atom's flag column is [TBool true]; false on
    empty; fails loud on a non-bool/out-of-range column. *)
let test_relcore_any_holds _ =
  let base = Relcore.fixture_gates () in
  (* Some true (a, c) → any true. *)
  assert_bool "any_holds gate/1 is true (a,c true)"
    (Relcore.any_holds base ~pred:"gate" ~col:1);
  (* An all-false relation → any false. *)
  let all_false =
    Relcore.empty_base
    |> fun b -> Relcore.assert_fact b { Relcore.pred = "no"; args = [ Relcore.TStr "a"; Relcore.TBool false ] }
    |> fun b -> Relcore.assert_fact b { Relcore.pred = "no"; args = [ Relcore.TStr "b"; Relcore.TBool false ] }
  in
  assert_bool "any_holds no/1 is false" (not (Relcore.any_holds all_false ~pred:"no" ~col:1));
  (* Closed-world: empty relation → any false. *)
  assert_bool "any_holds empty is false"
    (not (Relcore.any_holds Relcore.empty_base ~pred:"nope" ~col:0))

(** all/any fail loud on a non-[TBool] flag column or out-of-range col. *)
let test_relcore_all_any_fail_loud _ =
  let bad =
    Relcore.empty_base
    |> fun b -> Relcore.assert_fact b { Relcore.pred = "m"; args = [ Relcore.TStr "x"; Relcore.TInt 5 ] }
  in
  (* col 1 is TInt, not TBool → both must raise. *)
  (try
     ignore (Relcore.all_holds bad ~pred:"m" ~col:1);
     assert_failure "all_holds should fail loud on non-TBool column"
   with Invalid_argument _ -> ());
  (try
     ignore (Relcore.any_holds bad ~pred:"m" ~col:1);
     assert_failure "any_holds should fail loud on non-TBool column"
   with Invalid_argument _ -> ());
  (* Out-of-range column → both raise. *)
  (try
     ignore (Relcore.all_holds bad ~pred:"m" ~col:9);
     assert_failure "all_holds should fail loud on out-of-range col"
   with Invalid_argument _ -> ());
  (try
     ignore (Relcore.any_holds bad ~pred:"m" ~col:9);
     assert_failure "any_holds should fail loud on out-of-range col"
   with Invalid_argument _ -> ())

(** CLOG-3 quantifier policy: host all/any → plain accept/reject residual.
    Accept: any(gate/1) true → unit; Reject: all(gate/1) false → Failure +
    error term. Verified via Eval_reference (host-decided boolean residual). *)
let test_quantifier_policy _ =
  let base = Relcore.fixture_gates () in
  (* Accept: any_holds gate/1 is true → unit. *)
  let out_ok =
    Relcore.compile_quantifier ~name:"CardaLog-quant-any-ok" base ~kind:`Any
      ~pred:"gate" ~col:1 ()
  in
  (match out_ok.artifacts with
   | None ->
    let diags =
      String.concat "; " (List.map Diagnostic.to_string out_ok.diagnostics)
    in
    assert_failure ("quant any ok artifacts: " ^ diags)
   | Some a ->
    assert_bool "quant any ok uplc" (String.length a.uplc_text > 0);
    assert_bool "quant any ok: accept UPLC has no error term"
      (not (contains_substr (String.lowercase_ascii a.uplc_text) "error"));
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "quant any ok Eval_reference unit; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_unit_success ev));
  assert_bool "quant any ok no Error"
    (not (Diagnostic.has_error out_ok.diagnostics));
  (* Reject: all_holds gate/1 is false (b is false) → Failure + error term. *)
  let out_bad =
    Relcore.compile_quantifier ~name:"CardaLog-quant-all-bad" base ~kind:`All
      ~pred:"gate" ~col:1 ()
  in
  (match out_bad.artifacts with
   | None -> assert_failure "quant all bad still produces UPLC error term"
   | Some a ->
    assert_bool "quant all bad uplc" (String.length a.uplc_text > 0);
    assert_bool "quant all bad uplc carries an error term"
      (contains_substr (String.lowercase_ascii a.uplc_text) "error");
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "quant all bad Eval_reference Failure; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_failure ev));
  assert_bool "quant all bad no compiler Error"
    (not (Diagnostic.has_error out_bad.diagnostics))

(** W6 — residual sum-threshold: the accept/reject OUTCOME is decided by
    residual UPLC that folds a [List Data] of [IData] amounts and runs
    [PLte], not by a host boolean. Uses the existing payments fixture
    (sum 200). Two thresholds → accept + reject, both decided on-chain. *)
let test_residual_sum_threshold_policy _ =
  let base = Relcore.fixture_payments () in
  (* Accept: residual fold sum = 200 ≥ 150 → unit. *)
  let out_ok =
    Relcore.compile_residual_sum_threshold ~name:"CardaLog-residual-sum-ok"
      base ~pred:"payment" ~col:1 ~threshold:150 ()
  in
  (match out_ok.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out_ok.diagnostics)
      in
      assert_failure ("residual sum ok artifacts: " ^ diags)
  | Some a ->
      assert_bool "residual sum ok uplc" (String.length a.uplc_text > 0);
      (* Anti-theater: the list/int builtins must appear in the residual. *)
      let u = String.lowercase_ascii a.uplc_text in
      assert_bool "residual sum ok: mkCons in UPLC"
        (contains_substr u "mkcons");
      assert_bool "residual sum ok: iData in UPLC"
        (contains_substr u "idata");
      assert_bool "residual sum ok: mkNilData in UPLC"
        (contains_substr u "mknildata");
      assert_bool "residual sum ok: headList in UPLC"
        (contains_substr u "headlist");
      assert_bool "residual sum ok: tailList in UPLC"
        (contains_substr u "taillist");
      assert_bool "residual sum ok: unIData in UPLC"
        (contains_substr u "unidata");
      assert_bool "residual sum ok: addInteger in UPLC"
        (contains_substr u "addinteger");
      assert_bool "residual sum ok: lessThanEqualsInteger in UPLC"
        (contains_substr u "lessthanequalsinteger");
      (* NOTE: unlike compile_decision (accept = halt unit ONLY), the
         residual sum-threshold body carries BOTH branches
         ([if ok then halt unit else error]) because the decision runs
         on-chain. So the UPLC text always contains an [error] term on
         BOTH accept and reject programs; the accept/reject distinction is
         the RUNTIME outcome from Eval_reference, not the static text.
         This is the anti-theater point: two thresholds with the same
         residual shape (same builtins, same error term) produce different
         runtime outcomes driven by the fold. *)
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "residual sum ok Eval_reference unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  assert_bool "residual sum ok no Error"
    (not (Diagnostic.has_error out_ok.diagnostics));
  (* Reject: residual fold sum = 200 < 250 → Failure + error term. *)
  let out_bad =
    Relcore.compile_residual_sum_threshold ~name:"CardaLog-residual-sum-bad"
      base ~pred:"payment" ~col:1 ~threshold:250 ()
  in
  (match out_bad.artifacts with
  | None -> assert_failure "residual sum reject still produces UPLC"
  | Some a ->
      assert_bool "residual sum reject uplc" (String.length a.uplc_text > 0);
      (* Same builtins present — the fold runs on-chain on the reject path
         too; only the threshold constant differs. *)
      let u = String.lowercase_ascii a.uplc_text in
      assert_bool "residual sum reject: addInteger in UPLC"
        (contains_substr u "addinteger");
      assert_bool "residual sum reject: lessThanEqualsInteger in UPLC"
        (contains_substr u "lessthanequalsinteger");
      assert_bool "residual sum reject uplc carries an error term"
        (contains_substr u "error");
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "residual sum reject Eval_reference Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  assert_bool "residual sum reject no compiler Error"
    (not (Diagnostic.has_error out_bad.diagnostics))

(** W6 anti-theater: two BAGS, same threshold → different outcomes. This
    rules out a host-decided constant hidden behind builtin names: the
    residual outcome must track the actual list contents. *)
let test_residual_sum_threshold_two_bags _ =
  (* Bag A: obligation amounts 10,10,10,20 → sum 50. *)
  let base_a = Relcore.fixture_obligation_bag () in
  (* Bag B: a different bag with sum < 50 (drop the 20). *)
  let base_b =
    Relcore.empty_base
    |> fun b ->
      Relcore.assert_bag_fact b
        { Relcore.pred = "obligation"; args = [ Relcore.TStr "alice"; Relcore.TInt 10 ] }
    |> fun b ->
      Relcore.assert_bag_fact b
        { Relcore.pred = "obligation"; args = [ Relcore.TStr "alice"; Relcore.TInt 10 ] }
    |> fun b ->
      Relcore.assert_bag_fact b
        { Relcore.pred = "obligation"; args = [ Relcore.TStr "alice"; Relcore.TInt 10 ] }
  in
  (* Threshold 45: A sums 50 ≥ 45 (accept), B sums 30 < 45 (reject). Same
     residual shape, same threshold — different outcome driven by the list. *)
  let out_a =
    Relcore.compile_residual_sum_threshold ~name:"CardaLog-residual-bagA"
      base_a ~pred:"obligation" ~col:1 ~threshold:45 ()
  in
  let out_b =
    Relcore.compile_residual_sum_threshold ~name:"CardaLog-residual-bagB"
      base_b ~pred:"obligation" ~col:1 ~threshold:45 ()
  in
  (match out_a.artifacts with
  | None -> assert_failure "residual bagA artifacts None"
  | Some a ->
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "residual bagA (sum 50 ≥ 45) unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  (match out_b.artifacts with
  | None -> assert_failure "residual bagB artifacts None"
  | Some a ->
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "residual bagB (sum 30 < 45) Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** CLOG-3/W6 — BAG multiplicity survives into the on-chain fold.

    The same ground tuples, asserted under BAG semantics
    ([assert_bag_fact], duplicates kept) vs SET semantics ([assert_fact],
    duplicates collapsed), project to DIFFERENT amount lists and therefore
    to a DIFFERENT on-chain fold outcome. This is the residual statement of
    the host-side bag/set distinction (dossier §8.2): multiset cardinality
    is not lost at the [amounts_of_column] boundary. Anti-theater: only the
    insertion semantics vary; the fixture content is identical. *)
let test_residual_sum_threshold_bag_multiplicity _ =
  (* Three identical obligation(alice,10) tuples. *)
  let mk () = { Relcore.pred = "obligation"; args = [ Relcore.TStr "alice"; Relcore.TInt 10 ] } in
  (* SET: assert_fact collapses the three 10s into ONE → amounts [10], sum 10. *)
  let set_base =
    Relcore.empty_base
    |> fun b -> Relcore.assert_fact b (mk ())
    |> fun b -> Relcore.assert_fact b (mk ())
    |> fun b -> Relcore.assert_fact b (mk ())
  in
  (* BAG: assert_bag_fact keeps all three → amounts [10;10;10], sum 30. *)
  let bag_base =
    Relcore.empty_base
    |> fun b -> Relcore.assert_bag_fact b (mk ())
    |> fun b -> Relcore.assert_bag_fact b (mk ())
    |> fun b -> Relcore.assert_bag_fact b (mk ())
  in
  (* Host-side projection agrees with the bag/set semantics. *)
  assert_equal ~msg:"SET amounts = [10]" [ 10 ]
    (Relcore.amounts_of_column set_base "obligation" ~col:1);
  assert_equal ~msg:"BAG amounts = [10;10;10]" [ 10; 10; 10 ]
    (Relcore.amounts_of_column bag_base "obligation" ~col:1);
  (* Threshold 25: SET sum 10 < 25 (reject), BAG sum 30 ≥ 25 (accept).
     Same residual shape, same threshold — different outcome driven only
     by multiset multiplicity surviving the projection. *)
  let out_set =
    Relcore.compile_residual_sum_threshold ~name:"CardaLog-residual-bagmult-set"
      set_base ~pred:"obligation" ~col:1 ~threshold:25 ()
  in
  let out_bag =
    Relcore.compile_residual_sum_threshold ~name:"CardaLog-residual-bagmult-bag"
      bag_base ~pred:"obligation" ~col:1 ~threshold:25 ()
  in
  (match out_set.artifacts with
  | None -> assert_failure "residual bagmult-set artifacts None"
  | Some a ->
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "residual bagmult SET (sum 10 < 25) Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  (match out_bag.artifacts with
  | None -> assert_failure "residual bagmult-bag artifacts None"
  | Some a ->
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "residual bagmult BAG (sum 30 ≥ 25) unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** W6 — empty relation sums to 0 in residual UPLC (no [PAdd], threshold
    check still runs on-chain). Threshold 0 accepts, threshold 1 rejects. *)
let test_residual_sum_threshold_empty _ =
  let base = Relcore.empty_base in
  let out_ok =
    Relcore.compile_residual_sum_threshold ~name:"CardaLog-residual-empty-ok"
      base ~pred:"payment" ~col:1 ~threshold:0 ()
  in
  let out_bad =
    Relcore.compile_residual_sum_threshold ~name:"CardaLog-residual-empty-bad"
      base ~pred:"payment" ~col:1 ~threshold:1 ()
  in
  (match out_ok.artifacts with
  | None -> assert_failure "residual empty-ok artifacts None"
  | Some a ->
      (* Empty list: no walk to emit, and the decision is compile-time
         constant -- sum over an empty relation against a constant threshold.
         O3 folds it, so the program is `(lam ctx (con unit ()))` and the
         comparison is gone. That is correct, and strictly better than
         spending on-chain CPU to recompute an answer known at compile time.

         This used to assert lessThanEqualsInteger was present, which pinned
         the theater rather than the property. Assert the fold instead, so
         both halves are held: the constant decision IS folded, and the
         outcome is unchanged. Folding can only remove what was already
         constant, so no context-dependent decision can be lost this way. *)
      let u = String.lowercase_ascii a.uplc_text in
      assert_bool "residual empty-ok: constant decision is folded away"
        (not (contains_substr u "lessthanequalsinteger"));
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "residual empty-ok (0 ≥ 0) unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  (match out_bad.artifacts with
  | None -> assert_failure "residual empty-bad artifacts None"
  | Some a ->
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "residual empty-bad (0 < 1) Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** W6 — amounts_of_column projects a relation column to an int list
    (host-side extraction only; the decision runs in residual UPLC). *)
let test_amounts_of_column _ =
  let base = Relcore.fixture_payments () in
  (* [assert_fact] prepends, so order is insertion-reversed; sort both sides. *)
  assert_equal ~msg:"amounts of payment col 1"
    ~printer:(fun xs -> "[" ^ String.concat "; " (List.map string_of_int xs) ^ "]")
    (List.sort compare [ 100; 40; 60 ])
    (List.sort compare (Relcore.amounts_of_column base "payment" ~col:1));
  (* Empty predicate → empty list (closed-world). *)
  assert_equal ~msg:"amounts of unknown pred" ~printer:string_of_int 0
    (List.length (Relcore.amounts_of_column base "nope" ~col:0));
  (* Non-int column fails loud. *)
  let bad =
    Relcore.empty_base
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "mixed"; args = [ Relcore.TStr "x"; Relcore.TInt 5 ] }
  in
  (try
     ignore (Relcore.amounts_of_column bad "mixed" ~col:0);
     assert_failure "amounts_of_column should fail loud on non-TInt col"
   with Invalid_argument _ -> ())

(** W6 — residual fold bound: lists longer than [max_residual_sum_n] raise
    [Invalid_argument] rather than silently truncating or host-deciding. *)
let test_residual_sum_threshold_bound _ =
  (* Build a payment relation with max_residual_sum_n + 1 rows. *)
  let over_n = Relcore.max_residual_sum_n + 1 in
  let base =
    List.fold_left
      (fun b i ->
        Relcore.assert_fact b
          { Relcore.pred = "payment";
            args = [ Relcore.TInt i; Relcore.TInt i ] })
      Relcore.empty_base
      (List.init over_n (fun i -> i + 1))
  in
  (try
     ignore
       (Relcore.compile_residual_sum_threshold
          ~name:"CardaLog-residual-overbound" base ~pred:"payment" ~col:1
          ~threshold:0 ());
     assert_failure
       "compile_residual_sum_threshold should reject N > max_residual_sum_n"
     with Invalid_argument _ -> ())

(** W7 — residual conservation: [sum_in == sum_out] decided on-chain by a
    [PEq] between TWO folded sums, not by a host boolean or a host constant.
    Conservation fixture: in 100+40+60 = 200 == out 150+50 = 200 → accept. *)
let test_residual_conservation_accept _ =
  (* inputs:  payment/1 amounts 100,40,60 → sum 200 *)
  let base = Relcore.fixture_payments () in
  (* outputs: out/1 amounts 150,50 → sum 200 (conserved) *)
  let base =
    base
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "out"; args = [ Relcore.TInt 1; Relcore.TInt 150 ] }
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "out"; args = [ Relcore.TInt 2; Relcore.TInt 50 ] }
  in
  let out =
    Relcore.compile_residual_conservation ~name:"CardaLog-conserv-ok" base
      ~in_pred:"payment" ~in_col:1 ~out_pred:"out" ~out_col:1 ()
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("residual conservation accept artifacts: " ^ diags)
  | Some a ->
      assert_bool "residual conservation uplc" (String.length a.uplc_text > 0);
      (* Anti-theater: BOTH list/int builtins must appear — two list builds +
         two walks run on-chain, then [equalsInteger] compares the two sums. *)
      let u = String.lowercase_ascii a.uplc_text in
      assert_bool "conservation: mkCons in UPLC" (contains_substr u "mkcons");
      assert_bool "conservation: iData in UPLC" (contains_substr u "idata");
      assert_bool "conservation: mkNilData in UPLC"
        (contains_substr u "mknildata");
      assert_bool "conservation: headList in UPLC"
        (contains_substr u "headlist");
      assert_bool "conservation: tailList in UPLC"
        (contains_substr u "taillist");
      assert_bool "conservation: unIData in UPLC"
        (contains_substr u "unidata");
      assert_bool "conservation: addInteger in UPLC"
        (contains_substr u "addinteger");
      assert_bool "conservation: equalsInteger (PEq) in UPLC"
        (contains_substr u "equalsinteger");
      assert_bool "conservation uplc carries an error term"
        (contains_substr u "error");
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "conservation accept (200 == 200) unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  assert_bool "residual conservation accept no Error"
    (not (Diagnostic.has_error out.diagnostics))

(** W7 — residual conservation REJECT: totals disagree (in 200 != out 175) →
    the [PEq] on-chain comparison fails → error. Same residual shape as the
    accept path (same builtins), different RUNTIME outcome. *)
let test_residual_conservation_reject _ =
  let base = Relcore.fixture_payments () in
  (* outputs sum to 175 ≠ inputs 200 → conservation violation. *)
  let base =
    base
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "out"; args = [ Relcore.TInt 1; Relcore.TInt 125 ] }
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "out"; args = [ Relcore.TInt 2; Relcore.TInt 50 ] }
  in
  let out =
    Relcore.compile_residual_conservation ~name:"CardaLog-conserv-bad" base
      ~in_pred:"payment" ~in_col:1 ~out_pred:"out" ~out_col:1 ()
  in
  (match out.artifacts with
  | None -> assert_failure "residual conservation reject still produces UPLC"
  | Some a ->
      assert_bool "residual conservation reject uplc"
        (String.length a.uplc_text > 0);
      let u = String.lowercase_ascii a.uplc_text in
      (* Same builtins present — both folds run on-chain on the reject path
         too; the accept/reject distinction is the runtime outcome of
         [equalsInteger], not the static text. *)
      assert_bool "conservation reject: addInteger in UPLC"
        (contains_substr u "addinteger");
      assert_bool "conservation reject: equalsInteger in UPLC"
        (contains_substr u "equalsinteger");
      assert_bool "conservation reject uplc carries an error term"
        (contains_substr u "error");
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "conservation reject (200 != 175) Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  assert_bool "residual conservation reject no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** W7 anti-theater: conservation compares TWO list-derived sums, so flipping
    ONE list (keeping builtins + [equalsInteger]) must flip the outcome. This
    rules out a host-decided constant hidden behind the builtin names. *)
let test_residual_conservation_two_bags _ =
  (* in: 100,40,60 = 200; out: 150,50 = 200 (accept) *)
  let base_ok = Relcore.fixture_payments () in
  let base_ok =
    base_ok
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "out"; args = [ Relcore.TInt 1; Relcore.TInt 150 ] }
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "out"; args = [ Relcore.TInt 2; Relcore.TInt 50 ] }
  in
  (* Same in side; out side drops to 150 → 200 != 150 (reject). *)
  let base_bad =
    Relcore.empty_base
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "payment";
          args = [ Relcore.TInt 1; Relcore.TInt 100 ] }
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "payment";
          args = [ Relcore.TInt 2; Relcore.TInt 40 ] }
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "payment";
          args = [ Relcore.TInt 3; Relcore.TInt 60 ] }
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "out"; args = [ Relcore.TInt 1; Relcore.TInt 150 ] }
  in
  let out_ok =
    Relcore.compile_residual_conservation ~name:"CardaLog-conserv-bag-ok"
      base_ok ~in_pred:"payment" ~in_col:1 ~out_pred:"out" ~out_col:1 ()
  in
  let out_bad =
    Relcore.compile_residual_conservation ~name:"CardaLog-conserv-bag-bad"
      base_bad ~in_pred:"payment" ~in_col:1 ~out_pred:"out" ~out_col:1 ()
  in
  (match out_ok.artifacts with
  | None -> assert_failure "residual conservation bag-ok artifacts None"
  | Some a ->
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "conservation bag-ok (200 == 200) unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  (match out_bad.artifacts with
  | None -> assert_failure "residual conservation bag-bad artifacts None"
  | Some a ->
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "conservation bag-bad (200 != 150) Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** W7 — residual join-obligation: [sum_obligation <= sum_out] decided
    on-chain by [PLte] between TWO folded sums. The obligation is a second
    amount bag (not a scalar constant). Obligation 50 ≤ out 200 → accept. *)
let test_residual_join_obligation_accept _ =
  let base = Relcore.fixture_payments () in
  (* obligations: 30,20 → sum 50; outs are payments sum 200. 50 ≤ 200. *)
  let base =
    base
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "obligation";
          args = [ Relcore.TStr "alice"; Relcore.TInt 30 ] }
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "obligation";
          args = [ Relcore.TStr "bob"; Relcore.TInt 20 ] }
  in
  let out =
    Relcore.compile_residual_join_obligation ~name:"CardaLog-join-ok" base
      ~obl_pred:"obligation" ~obl_col:1 ~out_pred:"payment" ~out_col:1 ()
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("residual join accept artifacts: " ^ diags)
  | Some a ->
      assert_bool "residual join uplc" (String.length a.uplc_text > 0);
      let u = String.lowercase_ascii a.uplc_text in
      assert_bool "join: mkCons in UPLC" (contains_substr u "mkcons");
      assert_bool "join: iData in UPLC" (contains_substr u "idata");
      assert_bool "join: addInteger in UPLC" (contains_substr u "addinteger");
      assert_bool "join: lessThanEqualsInteger (PLte) in UPLC"
        (contains_substr u "lessthanequalsinteger");
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "join accept (50 <= 200) unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  assert_bool "residual join accept no Error"
    (not (Diagnostic.has_error out.diagnostics))

(** W7 — residual join-obligation REJECT: obligation sum (250) > out sum (200)
    → [PLte] on-chain comparison fails → error. The obligation is itself an
    on-chain fold result, so this is NOT the W6 host-constant threshold. *)
let test_residual_join_obligation_reject _ =
  let base = Relcore.fixture_payments () in
  (* obligations: 200,50 → sum 250 > payments sum 200 → reject. *)
  let base =
    base
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "obligation";
          args = [ Relcore.TStr "alice"; Relcore.TInt 200 ] }
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "obligation";
          args = [ Relcore.TStr "bob"; Relcore.TInt 50 ] }
  in
  let out =
    Relcore.compile_residual_join_obligation ~name:"CardaLog-join-bad" base
      ~obl_pred:"obligation" ~obl_col:1 ~out_pred:"payment" ~out_col:1 ()
  in
  (match out.artifacts with
  | None -> assert_failure "residual join reject still produces UPLC"
  | Some a ->
      let u = String.lowercase_ascii a.uplc_text in
      assert_bool "join reject: lessThanEqualsInteger in UPLC"
        (contains_substr u "lessthanequalsinteger");
      assert_bool "join reject uplc carries an error term"
        (contains_substr u "error");
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "join reject (250 > 200) Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  assert_bool "residual join reject no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** W7 — both folds over empty relations: 0 == 0 (conservation accepts) and
    0 <= 0 (join accepts). Both decisions are compile-time constant, so O3
    folds each program down to a constant and no comparison primitive
    survives. The runtime outcome is what this test holds. *)
let test_residual_join_empty _ =
  let base = Relcore.empty_base in
  (* conservation: in {} == out {} → 0 == 0 accept *)
  let out_cons =
    Relcore.compile_residual_conservation ~name:"CardaLog-conserv-empty" base
      ~in_pred:"payment" ~in_col:1 ~out_pred:"out" ~out_col:1 ()
  in
  (* join: obligation {} <= out {} → 0 <= 0 accept *)
  let out_join =
    Relcore.compile_residual_join_obligation ~name:"CardaLog-join-empty" base
      ~obl_pred:"obligation" ~obl_col:1 ~out_pred:"payment" ~out_col:1 ()
  in
  (match out_cons.artifacts with
  | None -> assert_failure "residual conservation empty artifacts None"
  | Some a ->
      let u = String.lowercase_ascii a.uplc_text in
      (* 0 == 0 is compile-time constant; O3 folds it. See the W6 empty
         relation test for why asserting the fold beats asserting that the
         comparison survived. *)
      assert_bool "conservation empty: constant decision is folded away"
        (not (contains_substr u "equalsinteger"));
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "conservation empty (0 == 0) unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  (match out_join.artifacts with
  | None -> assert_failure "residual join empty artifacts None"
  | Some a ->
      let u = String.lowercase_ascii a.uplc_text in
      assert_bool "join empty: constant decision is folded away"
        (not (contains_substr u "lessthanequalsinteger"));
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "join empty (0 <= 0) unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** W7 — residual join bound: either list longer than [max_residual_join_n]
    raises [Invalid_argument] rather than silently truncating or
    host-deciding. *)
let test_residual_join_bound _ =
  let over_n = Relcore.max_residual_join_n + 1 in
  let base =
    List.fold_left
      (fun b i ->
        Relcore.assert_fact b
          { Relcore.pred = "payment";
            args = [ Relcore.TInt i; Relcore.TInt i ] })
      Relcore.empty_base
      (List.init over_n (fun i -> i + 1))
  in
  (* In list over the bound → reject. *)
  (try
     ignore
       (Relcore.compile_residual_conservation ~name:"CardaLog-conserv-overbound"
          base ~in_pred:"payment" ~in_col:1 ~out_pred:"out" ~out_col:1 ());
     assert_failure
       "compile_residual_conservation should reject in-N > max_residual_join_n"
   with Invalid_argument _ -> ());
  (* Obligation list over the bound → reject. *)
  (try
     ignore
       (Relcore.compile_residual_join_obligation ~name:"CardaLog-join-overbound"
          base ~obl_pred:"payment" ~obl_col:1 ~out_pred:"out" ~out_col:1 ());
     assert_failure
       "compile_residual_join_obligation should reject obl-N > \
          max_residual_join_n"
   with Invalid_argument _ -> ())

(** Assert the residual NAF builtins appear in the UPLC text: the allow
    fold ([mkCons]/[iData]/[mkNilData]/[addInteger]/[lesstanequalsinteger])
    AND the forbid build + null check ([nullList]). [label] tags the
    assertion message for the accept/reject path. *)
let assert_residual_naf_builtins ~(label : string) (uplc : string) =
  let u = String.lowercase_ascii uplc in
  List.iter
    (fun b ->
      assert_bool
        (Printf.sprintf "residual NAF %s: %s in UPLC" label b)
        (contains_substr u b))
    [ "mkcons"; "idata"; "mknildata"; "addinteger";
      "lessthanequalsinteger"; "nulllist" ]

(** W9 — residual NAF stand-in: [ok :- allow-sum >= thr, not forbid(_)].
    Both operands decided on-chain. Accept path: allow sum 200 ≥ 150 AND
    forbid bag empty → unit. The residual carries BOTH the allow fold
    builtins AND the forbid build + [nullList]. *)
let test_residual_naf_stand_in_accept _ =
  (* allow: payment/1 amounts 100,40,60 → sum 200 *)
  let base = Relcore.fixture_payments () in
  (* forbid: empty relation (no forbidden facts) → bag empty *)
  let out =
    Relcore.compile_residual_naf_stand_in ~name:"CardaLog-naf-ok" base
      ~allow_pred:"payment" ~allow_col:1 ~threshold:150
      ~forbid_pred:"forbidden" ~forbid_col:0 ()
  in
  (match out.artifacts with
   | None ->
    let diags =
      String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
    in
    assert_failure ("residual NAF ok artifacts: " ^ diags)
   | Some a ->
    assert_bool "residual NAF ok uplc nonempty" (String.length a.uplc_text > 0);
    assert_residual_naf_builtins ~label:"accept" a.uplc_text;
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "residual NAF ok Eval_reference unit; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_unit_success ev));
  assert_bool "residual NAF ok no Error"
    (not (Diagnostic.has_error out.diagnostics))

(** W9 — reject because the allow sum is BELOW the threshold (forbid bag
    empty, so only the sum check fails). The allow fold builtins still
    appear on the reject path. *)
let test_residual_naf_stand_in_reject_sum _ =
  let base = Relcore.fixture_payments () in
  (* sum 200 < 250 → reject on the sum check; forbid bag still empty. *)
  let out =
    Relcore.compile_residual_naf_stand_in ~name:"CardaLog-naf-sum-bad" base
      ~allow_pred:"payment" ~allow_col:1 ~threshold:250
      ~forbid_pred:"forbidden" ~forbid_col:0 ()
  in
  (match out.artifacts with
   | None -> assert_failure "residual NAF sum-bad still produces UPLC"
   | Some a ->
    assert_bool "residual NAF sum-bad uplc" (String.length a.uplc_text > 0);
    let u = String.lowercase_ascii a.uplc_text in
    assert_bool "residual NAF sum-bad: addInteger in UPLC"
      (contains_substr u "addinteger");
    assert_bool "residual NAF sum-bad: lessThanEqualsInteger in UPLC"
      (contains_substr u "lessthanequalsinteger");
    assert_bool "residual NAF sum-bad carries an error term"
      (contains_substr u "error");
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "residual NAF sum-bad Eval_reference Failure; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_failure ev));
  assert_bool "residual NAF sum-bad no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** W9 — reject because the FORBID BAG is NON-EMPTY (allow sum passes).
    This is the residual NAF part of the stand-in: a non-empty forbidden
    list must drive [nullList] → false → error, decided on-chain. *)
let test_residual_naf_stand_in_reject_forbid _ =
  let base = Relcore.fixture_payments () in
  (* forbidden: one fact → forbid bag non-empty *)
  let base =
    Relcore.assert_fact base
      { Relcore.pred = "forbidden"; args = [ Relcore.TInt 7 ] }
  in
  (* sum 200 ≥ 150 passes; forbid bag non-empty → [nullList] false → reject. *)
  let out =
    Relcore.compile_residual_naf_stand_in ~name:"CardaLog-naf-forbid-bad" base
      ~allow_pred:"payment" ~allow_col:1 ~threshold:150
      ~forbid_pred:"forbidden" ~forbid_col:0 ()
  in
  (match out.artifacts with
   | None -> assert_failure "residual NAF forbid-bad still produces UPLC"
   | Some a ->
    assert_bool "residual NAF forbid-bad uplc" (String.length a.uplc_text > 0);
    let u = String.lowercase_ascii a.uplc_text in
    (* The forbid build + null check must appear in UPLC. *)
    assert_bool "residual NAF forbid-bad: nullList in UPLC"
      (contains_substr u "nulllist");
    assert_bool "residual NAF forbid-bad: mkCons in UPLC"
      (contains_substr u "mkcons");
    assert_bool "residual NAF forbid-bad carries an error term"
      (contains_substr u "error");
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "residual NAF forbid-bad Eval_reference Failure; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_failure ev));
  assert_bool "residual NAF forbid-bad no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** W9 anti-theater: SAME allow bag + threshold, but one forbid bag empty
    and one non-empty → different outcomes. This rules out a host-decided
    constant: the residual outcome must track the forbid bag contents via
    the on-chain [nullList]. *)
let test_residual_naf_stand_in_two_forbid _ =
  let base0 = Relcore.fixture_payments () in
  (* allow sum 200 ≥ 150 on both. forbid-empty → accept; forbid-nonempty → reject. *)
  let out_empty =
    Relcore.compile_residual_naf_stand_in ~name:"CardaLog-naf-forbid-empty"
      base0 ~allow_pred:"payment" ~allow_col:1 ~threshold:150
      ~forbid_pred:"forbidden" ~forbid_col:0 ()
  in
  let base_nonempty =
    Relcore.assert_fact base0
      { Relcore.pred = "forbidden"; args = [ Relcore.TInt 99 ] }
  in
  let out_nonempty =
    Relcore.compile_residual_naf_stand_in ~name:"CardaLog-naf-forbid-nonempty"
      base_nonempty ~allow_pred:"payment" ~allow_col:1 ~threshold:150
      ~forbid_pred:"forbidden" ~forbid_col:0 ()
  in
  (match out_empty.artifacts with
   | None -> assert_failure "residual NAF forbid-empty artifacts None"
   | Some a ->
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "residual NAF forbid-empty unit; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_unit_success ev));
  (match out_nonempty.artifacts with
   | None -> assert_failure "residual NAF forbid-nonempty artifacts None"
   | Some a ->
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "residual NAF forbid-nonempty Failure; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_failure ev))

(** W9 — empty allow bag sums to 0 on-chain; with threshold 0 the sum
    check passes, and an empty forbid bag keeps the program accepting.
    Both checks still run in residual UPLC. *)
let test_residual_naf_stand_in_empty_allow _ =
  let base = Relcore.empty_base in
  let out =
    Relcore.compile_residual_naf_stand_in ~name:"CardaLog-naf-empty-allow" base
      ~allow_pred:"payment" ~allow_col:1 ~threshold:0
      ~forbid_pred:"forbidden" ~forbid_col:0 ()
  in
  (match out.artifacts with
   | None -> assert_failure "residual NAF empty-allow artifacts None"
   | Some a ->
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "residual NAF empty-allow (0 ≥ 0, empty forbid) unit; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_unit_success ev))

(** W9 — N > [max_residual_sum_n] on EITHER list rejects loudly
    ([Invalid_argument]), not silently. Checks both the allow and forbid
    over-bound cases. *)
let test_residual_naf_stand_in_bound _ =
  let over_n = Relcore.max_residual_sum_n + 1 in
  (* allow over the bound, forbid empty → reject. *)
  let base_over_allow =
    List.fold_left
      (fun b i ->
        Relcore.assert_fact b
          { Relcore.pred = "payment";
            args = [ Relcore.TInt i; Relcore.TInt i ] })
      Relcore.empty_base
      (List.init over_n (fun i -> i + 1))
  in
  (try
     ignore
       (Relcore.compile_residual_naf_stand_in ~name:"CardaLog-naf-over-allow"
          base_over_allow ~allow_pred:"payment" ~allow_col:1 ~threshold:0
          ~forbid_pred:"forbidden" ~forbid_col:0 ());
     assert_failure
       "compile_residual_naf_stand_in should reject allow-N > max_residual_sum_n"
   with Invalid_argument _ -> ());
  (* forbid over the bound, allow empty → reject. *)
  let base_over_forbid =
    List.fold_left
      (fun b i ->
        Relcore.assert_fact b
          { Relcore.pred = "forbidden"; args = [ Relcore.TInt i ] })
      Relcore.empty_base
      (List.init over_n (fun i -> i + 1))
  in
  (try
     ignore
       (Relcore.compile_residual_naf_stand_in ~name:"CardaLog-naf-over-forbid"
          base_over_forbid ~allow_pred:"payment" ~allow_col:1 ~threshold:0
          ~forbid_pred:"forbidden" ~forbid_col:0 ());
     assert_failure
       "compile_residual_naf_stand_in should reject forbid-N > max_residual_sum_n"
   with Invalid_argument _ -> ())

(** {2 W14 — CLOG-4 stratified-negation witness FIELDS (residual stand-in)}

    The residual NAF stand-in ([compile_residual_naf_stand_in]) encodes a
    TWO-STRATUM decision as two on-chain witness FIELDS, neither of which is
    a host-decided boolean:

    - **stratum 0 — allow-bag sum.** the allow column is folded on-chain via
      [mkCons]/[iData]/[addInteger] and compared with [lessThanEqualsInteger]
      against the threshold. This is the positive-stratum witness.
    - **stratum 1 — forbid-bag NAF null-check.** the forbid column is built
      as a [List Data] and tested with [nullList] (accept iff the bag is
      empty — closed-world negation-as-failure). This is the negative-stratum
      witness.

    These tests name BOTH witness fields on the residual so the two-stratum
    structure is greppable, and prove the decision is driven by EACH stratum
    independently (flipping only the forbid bag flips the outcome while the
    allow sum is held constant, and vice-versa). This is the dossier CLOG-4
    bar met by host stratified + residual NAF — NOT a multi-stratum engine. *)

(** The residual NAF stand-in carries BOTH stratum witness FIELDS in UPLC:
    stratum 0 ([addInteger] + [lessThanEqualsInteger], the allow-sum fold)
    AND stratum 1 ([nullList], the forbid-bag NAF null-check). Naming both
    fields makes the two-stratum structure explicit and greppable. *)
let test_residual_naf_two_strata_witness_fields _ =
  let base = Relcore.fixture_payments () in
  let out =
    Relcore.compile_residual_naf_stand_in ~name:"CardaLog-naf-2strata" base
      ~allow_pred:"payment" ~allow_col:1 ~threshold:150
      ~forbid_pred:"forbidden" ~forbid_col:0 ()
  in
  (match out.artifacts with
   | None ->
    let diags =
      String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
    in
    assert_failure ("residual NAF 2strata artifacts: " ^ diags)
   | Some a ->
    assert_bool "residual NAF 2strata uplc nonempty"
      (String.length a.uplc_text > 0);
    let u = String.lowercase_ascii a.uplc_text in
    (* stratum 0 — allow-bag sum witness field (positive stratum). *)
    assert_bool "stratum 0 witness: addInteger (allow-sum fold)" (contains_substr u "addinteger");
    assert_bool "stratum 0 witness: lessThanEqualsInteger (sum≤thr)"
      (contains_substr u "lessthanequalsinteger");
    (* stratum 1 — forbid-bag NAF null-check witness field (negative stratum). *)
    assert_bool "stratum 1 witness: nullList (forbid-bag NAF)" (contains_substr u "nulllist");
    assert_bool "stratum 1 witness: mkCons (forbid-bag build)" (contains_substr u "mkcons"));
  assert_bool "residual NAF 2strata no Error"
    (not (Diagnostic.has_error out.diagnostics))

(** Stratum-1 NAF witness is INDEPENDENT of stratum-0 sum: with the allow sum
    HELD CONSTANT (200 ≥ 150 passes), a single forbidden fact makes the
    forbid-bag non-empty → [nullList] false → REJECT. This proves the forbid
    null-check is a live witness field that drives the outcome, not dead code. *)
let test_residual_naf_stratum1_witness_drives_reject _ =
  let base = Relcore.fixture_payments () in
  (* allow sum 200 ≥ 150 passes stratum 0; forbid empty → stratum 1 passes → ACCEPT. *)
  let out_ok =
    Relcore.compile_residual_naf_stand_in ~name:"CardaLog-naf-s1-ok" base
      ~allow_pred:"payment" ~allow_col:1 ~threshold:150
      ~forbid_pred:"forbidden" ~forbid_col:0 ()
  in
  (* SAME allow bag + threshold; add ONE forbidden fact → forbid non-empty → REJECT. *)
  let base_nonempty =
    Relcore.assert_fact base
      { Relcore.pred = "forbidden"; args = [ Relcore.TInt 7 ] }
  in
  let out_bad =
    Relcore.compile_residual_naf_stand_in ~name:"CardaLog-naf-s1-bad" base_nonempty
      ~allow_pred:"payment" ~allow_col:1 ~threshold:150
      ~forbid_pred:"forbidden" ~forbid_col:0 ()
  in
  let ev_of (out : Cabol_backend.Compile.compile_outcome) =
    match out.artifacts with
    | None -> assert_failure "stratum1 witness: expected UPLC artifacts"
    | Some a -> Eval_reference.evaluate_validator a
  in
  let ev_ok = ev_of out_ok in
  let ev_bad = ev_of out_bad in
  assert_bool
    (Printf.sprintf "stratum1 witness: empty forbid ACCEPT; got %s"
       (Eval_reference.string_of_outcome ev_ok))
    (Eval_reference.is_unit_success ev_ok);
  assert_bool
    (Printf.sprintf "stratum1 witness: non-empty forbid REJECT; got %s"
       (Eval_reference.string_of_outcome ev_bad))
    (Eval_reference.is_failure ev_bad)

(** Stratum-0 sum witness is INDEPENDENT of stratum-1 NAF: with the forbid bag
    HELD EMPTY (stratum 1 passes), lowering the threshold so the allow sum
    (200) is now BELOW it flips the outcome to REJECT. This proves the allow-sum
    fold is a live witness field, not a host constant masked by the null check. *)
let test_residual_naf_stratum0_witness_drives_reject _ =
  let base = Relcore.fixture_payments () in
  (* allow sum 200 ≥ 150, forbid empty → ACCEPT. *)
  let out_ok =
    Relcore.compile_residual_naf_stand_in ~name:"CardaLog-naf-s0-ok" base
      ~allow_pred:"payment" ~allow_col:1 ~threshold:150
      ~forbid_pred:"forbidden" ~forbid_col:0 ()
  in
  (* SAME forbid bag (empty); RAISE threshold to 250 → 200 < 250 → REJECT on
     stratum 0, even though stratum 1 still passes. *)
  let out_bad =
    Relcore.compile_residual_naf_stand_in ~name:"CardaLog-naf-s0-bad" base
      ~allow_pred:"payment" ~allow_col:1 ~threshold:250
      ~forbid_pred:"forbidden" ~forbid_col:0 ()
  in
  let ev_of (out : Cabol_backend.Compile.compile_outcome) =
    match out.artifacts with
    | None -> assert_failure "stratum0 witness: expected UPLC artifacts"
    | Some a -> Eval_reference.evaluate_validator a
  in
  let ev_ok = ev_of out_ok in
  let ev_bad = ev_of out_bad in
  assert_bool
    (Printf.sprintf "stratum0 witness: sum≥thr ACCEPT; got %s"
       (Eval_reference.string_of_outcome ev_ok))
    (Eval_reference.is_unit_success ev_ok);
  assert_bool
    (Printf.sprintf "stratum0 witness: sum<thr REJECT; got %s"
       (Eval_reference.string_of_outcome ev_bad))
    (Eval_reference.is_failure ev_bad)

(** CLOG-4 seed — host [not_holds] is closed-world NAF over finite facts. *)
let test_relcore_not_holds _ =
  let base = Relcore.fixture_safe_people () in
  assert_bool "blocked(bob) holds"
    (Relcore.goal_holds base ~pred:"blocked" ~args:[ Relcore.TStr "bob" ]);
  assert_bool "not_holds blocked(bob) is false"
    (not
       (Relcore.not_holds base ~pred:"blocked" ~args:[ Relcore.TStr "bob" ]));
  assert_bool "not_holds blocked(alice) is true"
    (Relcore.not_holds base ~pred:"blocked" ~args:[ Relcore.TStr "alice" ]);
  (* Closed-world: unknown ground atom fails to hold → not_holds. *)
  assert_bool "not_holds missing atom"
    (Relcore.not_holds base ~pred:"person" ~args:[ Relcore.TStr "carol" ])

(** CLOG-4 seed — [safe(Who) :- person(Who), not blocked(Who)] host derive.

    alice is a person and not blocked → safe; bob is blocked → not safe. *)
let test_relcore_naf_safe_derive _ =
  let base =
    Relcore.saturate (Relcore.fixture_safe_people ()) [ Relcore.rule_safe ]
  in
  assert_bool "safe(alice) holds"
    (Relcore.goal_holds base ~pred:"safe" ~args:[ Relcore.TStr "alice" ]);
  assert_bool "safe(bob) does NOT hold"
    (not
       (Relcore.goal_holds base ~pred:"safe" ~args:[ Relcore.TStr "bob" ]));
  (* only one safe atom after saturate (alice). *)
  assert_equal ~msg:"exactly one safe atom"
    ~printer:(fun n -> string_of_int n)
    1 (Relcore.count_atoms base "safe");
  let hold =
    Relcore.witness_label base ~pred:"safe" ~args:[ Relcore.TStr "alice" ]
  in
  let miss =
    Relcore.witness_label base ~pred:"safe" ~args:[ Relcore.TStr "bob" ]
  in
  assert_equal ~printer:(fun s -> s) "witness:safe(alice)" hold;
  assert_equal ~printer:(fun s -> s) "witness:missing:safe(bob)" miss;
  assert_bool "recheck held safe(alice)"
    (Relcore.witness_recheck base ~pred:"safe"
       ~args:[ Relcore.TStr "alice" ] hold);
  assert_bool "recheck missing safe(bob) fails"
    (not
       (Relcore.witness_recheck base ~pred:"safe"
          ~args:[ Relcore.TStr "bob" ] miss))

(** CLOG-4 seed — compile_safe residual + Eval_reference accept/reject.

    Full residual path:
      Relcore.compile_safe → artifacts → Eval_reference.evaluate_validator
        accept (alice) → unit; reject (bob) → Failure + error term.
    On-chain code is still a plain decision program (no NAF VM). *)
let test_naf_safe_policy _ =
  (* Accept: safe(alice). *)
  let out_ok =
    Relcore.compile_safe ~name:"CardaLog-safe-ok" ~who:"alice" ()
  in
  (match out_ok.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out_ok.diagnostics)
      in
      assert_failure ("safe ok artifacts: " ^ diags)
  | Some a ->
      assert_bool "safe ok uplc" (String.length a.uplc_text > 0);
      assert_bool "safe ok: accept UPLC has no error term"
        (not (contains_substr (String.lowercase_ascii a.uplc_text) "error"));
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "safe ok Eval_reference unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  assert_bool "safe ok no Error"
    (not (Diagnostic.has_error out_ok.diagnostics));
  (* Reject: safe(bob) — bob is blocked. *)
  let out_bad =
    Relcore.compile_safe ~name:"CardaLog-safe-bad" ~who:"bob" ()
  in
  (match out_bad.artifacts with
  | None -> assert_failure "safe reject still produces UPLC error term"
  | Some a ->
      assert_bool "safe reject uplc" (String.length a.uplc_text > 0);
      assert_bool "safe reject uplc carries an error term"
        (contains_substr (String.lowercase_ascii a.uplc_text) "error");
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "safe reject Eval_reference Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  assert_bool "safe reject no compiler Error"
    (not (Diagnostic.has_error out_bad.diagnostics));
  (* Host explain tree on the accept path. *)
  let lines =
    Relcore.explain_goal (Relcore.fixture_safe_people ())
      [ Relcore.rule_safe ] ~pred:"safe" ~args:[ Relcore.TStr "alice" ]
  in
  assert_bool "safe explain ACCEPT"
    (List.exists (fun l -> String.equal l "decision ACCEPT") lines)

(** CLOG-4 second NAF policy residual — [eligible(Who) :- member(Who),
    not banned(Who)].

    A SECOND distinct stratified NAF policy (beyond [safe/1]) on its own
    fixture, proving the substrate generalizes. Full residual path mirrors
    [test_naf_safe_policy]:
      Relcore.compile_eligible → artifacts → Eval_reference.evaluate_validator
        accept (alice) → unit success; reject (bob) → Failure + error term.
    On-chain code is still a plain decision program (no NAF VM). *)
let test_naf_eligible_policy _ =
  (* Accept: eligible(alice) — member and not banned. *)
  let out_ok =
    Relcore.compile_eligible ~name:"CardaLog-eligible-ok" ~who:"alice" ()
  in
  (match out_ok.artifacts with
  | None ->
    let diags =
      String.concat "; " (List.map Diagnostic.to_string out_ok.diagnostics)
    in
    assert_failure ("eligible ok artifacts: " ^ diags)
  | Some a ->
    assert_bool "eligible ok uplc" (String.length a.uplc_text > 0);
    assert_bool "eligible ok: accept UPLC has no error term"
      (not (contains_substr (String.lowercase_ascii a.uplc_text) "error"));
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "eligible ok Eval_reference unit; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_unit_success ev));
  assert_bool "eligible ok no Error"
    (not (Diagnostic.has_error out_ok.diagnostics));
  (* Reject: eligible(bob) — bob is banned. *)
  let out_bad =
    Relcore.compile_eligible ~name:"CardaLog-eligible-bad" ~who:"bob" ()
  in
  (match out_bad.artifacts with
  | None -> assert_failure "eligible reject still produces UPLC error term"
  | Some a ->
    assert_bool "eligible reject uplc" (String.length a.uplc_text > 0);
    assert_bool "eligible reject uplc carries an error term"
      (contains_substr (String.lowercase_ascii a.uplc_text) "error");
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "eligible reject Eval_reference Failure; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_failure ev));
  assert_bool "eligible reject no compiler Error"
    (not (Diagnostic.has_error out_bad.diagnostics));
  (* Host derive + witness on the distinct fixture. *)
  let base =
    Relcore.saturate (Relcore.fixture_members ()) [ Relcore.rule_eligible ]
  in
  assert_bool "eligible(alice) holds"
    (Relcore.goal_holds base ~pred:"eligible" ~args:[ Relcore.TStr "alice" ]);
  assert_bool "eligible(bob) does NOT hold"
    (not
       (Relcore.goal_holds base ~pred:"eligible" ~args:[ Relcore.TStr "bob" ]));
  let hold =
    Relcore.witness_label base ~pred:"eligible" ~args:[ Relcore.TStr "alice" ]
  in
  let miss =
    Relcore.witness_label base ~pred:"eligible" ~args:[ Relcore.TStr "bob" ]
  in
  assert_equal ~printer:(fun s -> s) "witness:eligible(alice)" hold;
  assert_equal ~printer:(fun s -> s) "witness:missing:eligible(bob)" miss;
  assert_bool "recheck held eligible(alice)"
    (Relcore.witness_recheck base ~pred:"eligible"
       ~args:[ Relcore.TStr "alice" ] hold);
  assert_bool "recheck missing eligible(bob) fails"
    (not
       (Relcore.witness_recheck base ~pred:"eligible"
          ~args:[ Relcore.TStr "bob" ] miss));
  (* Host explain tree on the accept path. *)
  let lines =
    Relcore.explain_goal (Relcore.fixture_members ())
      [ Relcore.rule_eligible ] ~pred:"eligible"
      ~args:[ Relcore.TStr "alice" ]
  in
  assert_bool "eligible explain ACCEPT"
    (List.exists (fun l -> String.equal l "decision ACCEPT") lines)

(** CLOG-4 (W13) — dedicated explain_goal witness assertion on NAF rules.

    The [safe/1] and [eligible/1] stratified-NAF policies each lower a host
    decision to a plain accept/reject residual. The WO (CLOG-4) requires a
    dedicated OUnit that asserts BOTH branches of the host explain tree, not
    only the ACCEPT decision line the residual tests already cover:

      - ACCEPT path: [decision ACCEPT] and a [witness witness:…] line for the
        derived atom;
      - REJECT path: [decision REJECT] and a [witness witness:missing:…] (or
        equivalent missing form) line.

    The host explain tree is the only place both branches are named together
    with their witness labels; the residual tests assert the ACCEPT decision
    alone. This closes that gap. *)
let test_naf_explain_witness_branches _ =
  (* safe(Who) :- person(Who), not blocked(Who).
     alice is a person and not blocked → safe(alice) ACCEPT;
     bob is a person and blocked → safe(bob) REJECT. *)
  let base = Relcore.fixture_safe_people () in
  (* ACCEPT branch: safe(alice) derived (person(alice), not blocked(alice)). *)
  let lines_ok =
    Relcore.explain_goal base [ Relcore.rule_safe ] ~pred:"safe"
      ~args:[ Relcore.TStr "alice" ]
  in
  assert_bool "safe accept: decision ACCEPT"
    (List.exists (fun l -> String.equal l "decision ACCEPT") lines_ok);
  assert_bool "safe accept: witness witness:safe(alice) line"
    (List.exists
       (fun l -> String.equal l "witness witness:safe(alice)") lines_ok);
  (* REJECT branch: safe(bob) NOT derived (bob is blocked → NAF fails). *)
  let lines_bad =
    Relcore.explain_goal base [ Relcore.rule_safe ] ~pred:"safe"
      ~args:[ Relcore.TStr "bob" ]
  in
  assert_bool "safe reject: decision REJECT"
    (List.exists (fun l -> String.equal l "decision REJECT") lines_bad);
  assert_bool "safe reject: witness witness:missing:safe(bob) line"
    (List.exists
       (fun l -> String.equal l "witness witness:missing:safe(bob)") lines_bad);
  (* eligible(Who) :- member(Who), not banned(Who) — distinct fixture/predicates,
     same two-branch shape, to prove the substrate generalizes. *)
  let members = Relcore.fixture_members () in
  let lines_ok2 =
    Relcore.explain_goal members [ Relcore.rule_eligible ] ~pred:"eligible"
      ~args:[ Relcore.TStr "alice" ]
  in
  assert_bool "eligible accept: decision ACCEPT"
    (List.exists (fun l -> String.equal l "decision ACCEPT") lines_ok2);
  assert_bool "eligible accept: witness witness:eligible(alice) line"
    (List.exists
       (fun l -> String.equal l "witness witness:eligible(alice)") lines_ok2);
  let lines_bad2 =
    Relcore.explain_goal members [ Relcore.rule_eligible ] ~pred:"eligible"
      ~args:[ Relcore.TStr "bob" ]
  in
  assert_bool "eligible reject: decision REJECT"
    (List.exists (fun l -> String.equal l "decision REJECT") lines_bad2);
  assert_bool "eligible reject: witness witness:missing:eligible(bob) line"
    (List.exists
       (fun l -> String.equal l "witness witness:missing:eligible(bob)")
       lines_bad2)

(** CLOG-5 seed — bounded transitive closure on a finite delegation graph.

    [bounded_reachability] is BFS over the finite [delegates/2] relation,
    hard-capped at [max_depth] hops. The status flag is honest: a chain
    exhausted within the cap reports [`Converged]; a cap that leaves
    further-reachable nodes undiscovered reports [`HitBound]. *)

(** bounded_reachability: depth 1 from alice reaches only bob; because
    bob→carol exists but lies beyond the cap, the honest status is
    [`HitBound]. Depth 2 reaches bob AND carol; the chain is exhausted,
    so status is [`Converged]. The status is honest about whether further
    reachable nodes may exist past the bound. *)
let test_relcore_bounded_reachability _ =
  let base = Relcore.fixture_delegation () in
  (* Depth 1: alice → bob only; carol lies beyond the cap → HitBound. *)
  let reached1, st1 =
    Relcore.bounded_reachability ~max_depth:1 base ~edge_pred:"delegates"
      ~from:(Relcore.TStr "alice")
  in
  assert_equal ~msg:"reach depth1 = [bob]" ~printer:(fun xs ->
      String.concat ","
        (List.map Relcore.term_to_string xs)) [ Relcore.TStr "bob" ] reached1;
  assert_equal ~msg:"reach depth1 status HitBound (carol beyond cap)"
    ~printer:(function `Converged -> "Converged" | `HitBound -> "HitBound")
    `HitBound st1;
  (* Depth 2: alice → bob → carol; chain exhausted → Converged. *)
  let reached2, st2 =
    Relcore.bounded_reachability ~max_depth:2 base ~edge_pred:"delegates"
      ~from:(Relcore.TStr "alice")
  in
  assert_equal ~msg:"reach depth2 = [bob;carol]" ~printer:(fun xs ->
      String.concat ","
        (List.map Relcore.term_to_string xs))
    [ Relcore.TStr "bob"; Relcore.TStr "carol" ] reached2;
  assert_equal ~msg:"reach depth2 status Converged"
    ~printer:(function `Converged -> "Converged" | `HitBound -> "HitBound")
    `Converged st2;
  (* Depth 0: empty result, Converged. *)
  let reached0, st0 =
    Relcore.bounded_reachability ~max_depth:0 base ~edge_pred:"delegates"
      ~from:(Relcore.TStr "alice")
  in
  assert_equal ~msg:"reach depth0 = []" ~printer:(fun xs ->
      String.concat ","
        (List.map Relcore.term_to_string xs)) [] reached0;
  assert_equal ~msg:"reach depth0 status Converged"
    ~printer:(function `Converged -> "Converged" | `HitBound -> "HitBound")
    `Converged st0;
  (* Carol is a sink: no out-edges → empty reach, Converged. *)
  let reached_carol, st_carol =
    Relcore.bounded_reachability ~max_depth:5 base ~edge_pred:"delegates"
      ~from:(Relcore.TStr "carol")
  in
  assert_equal ~msg:"reach from carol = []" ~printer:(fun xs ->
      String.concat ","
        (List.map Relcore.term_to_string xs)) [] reached_carol;
  assert_equal ~msg:"reach from carol status Converged"
    ~printer:(function `Converged -> "Converged" | `HitBound -> "HitBound")
    `Converged st_carol

(** bounded_reachability: depth cap stops before the chain ends, leaving
    carol undiscovered → honest [`HitBound]. The function does not hang
    and does not silently report [`Converged] on an incomplete search. *)
let test_relcore_bounded_reachability_hit_bound _ =
  (* Build a 3-hop chain alice → bob → carol → dave so that max_depth 1
     and 2 each leave undiscovered nodes beyond the cap. *)
  let base =
    Relcore.fixture_delegation ()
    |> fun b ->
    Relcore.assert_fact b
      { Relcore.pred = "delegates"; args = [ Relcore.TStr "carol"; Relcore.TStr "dave" ] }
  in
  (* Depth 1 from alice: reaches bob; bob→carol exists undiscovered → HitBound. *)
  let _reached1, st1 =
    Relcore.bounded_reachability ~max_depth:1 base ~edge_pred:"delegates"
      ~from:(Relcore.TStr "alice")
  in
  assert_equal ~msg:"depth1 on 3-chain hits bound"
    ~printer:(function `Converged -> "Converged" | `HitBound -> "HitBound")
    `HitBound st1;
  (* Depth 2 from alice: reaches bob,carol; carol→dave undiscovered → HitBound. *)
  let _reached2, st2 =
    Relcore.bounded_reachability ~max_depth:2 base ~edge_pred:"delegates"
      ~from:(Relcore.TStr "alice")
  in
  assert_equal ~msg:"depth2 on 3-chain hits bound"
    ~printer:(function `Converged -> "Converged" | `HitBound -> "HitBound")
    `HitBound st2;
  (* Depth 3: reaches bob,carol,dave; dave is a sink → Converged. *)
  let reached3, st3 =
    Relcore.bounded_reachability ~max_depth:3 base ~edge_pred:"delegates"
      ~from:(Relcore.TStr "alice")
  in
  assert_equal ~msg:"reach depth3 = [bob;carol;dave]" ~printer:(fun xs ->
      String.concat ","
        (List.map Relcore.term_to_string xs))
    [ Relcore.TStr "bob"; Relcore.TStr "carol"; Relcore.TStr "dave" ] reached3;
  assert_equal ~msg:"depth3 status Converged"
    ~printer:(function `Converged -> "Converged" | `HitBound -> "HitBound")
    `Converged st3

(** bounded_closure: materializes the transitive closure into
    [reachable/2] for every source. On the 2-hop delegation chain with
    depth ≥ 2, [reachable(alice,carol)] holds; the aggregate status is
    [`Converged] (the chain is fully covered). *)
let test_relcore_bounded_closure _ =
  let base = Relcore.fixture_delegation () in
  let base', status =
    Relcore.bounded_closure ~max_depth:2 base ~edge_pred:"delegates"
      ~reach_pred:"reachable"
  in
  assert_bool "reachable(alice,bob) holds"
    (Relcore.goal_holds base' ~pred:"reachable"
       ~args:[ Relcore.TStr "alice"; Relcore.TStr "bob" ]);
  assert_bool "reachable(alice,carol) holds (2-hop)"
    (Relcore.goal_holds base' ~pred:"reachable"
       ~args:[ Relcore.TStr "alice"; Relcore.TStr "carol" ]);
  assert_bool "reachable(bob,carol) holds"
    (Relcore.goal_holds base' ~pred:"reachable"
       ~args:[ Relcore.TStr "bob"; Relcore.TStr "carol" ]);
  (* Negative: carol is a sink, so reachable(carol,_) is empty. *)
  assert_bool "reachable(carol,_) does not hold"
    (not
       (Relcore.goal_holds base' ~pred:"reachable"
          ~args:[ Relcore.TStr "carol"; Relcore.TStr "bob" ]));
  assert_equal ~msg:"closure status Converged"
    ~printer:(function `Converged -> "Converged" | `HitBound -> "HitBound")
    `Converged status

(** bounded_closure with a too-tight cap leaves carol undiscovered →
    honest [`HitBound], and [reachable(alice,carol)] does NOT hold. *)
let test_relcore_bounded_closure_hit_bound _ =
  let base = Relcore.fixture_delegation () in
  let base', status =
    Relcore.bounded_closure ~max_depth:1 base ~edge_pred:"delegates"
      ~reach_pred:"reachable"
  in
  assert_bool "reachable(alice,bob) holds at depth1"
    (Relcore.goal_holds base' ~pred:"reachable"
       ~args:[ Relcore.TStr "alice"; Relcore.TStr "bob" ]);
  assert_bool "reachable(alice,carol) does NOT hold at depth1"
    (not
       (Relcore.goal_holds base' ~pred:"reachable"
          ~args:[ Relcore.TStr "alice"; Relcore.TStr "carol" ]));
  assert_equal ~msg:"closure status HitBound at depth1"
    ~printer:(function `Converged -> "Converged" | `HitBound -> "HitBound")
    `HitBound status

(** bounded_reachability does not hang on a cycle — the dedup guard
    terminates the frontier even with a back-edge. *)
let test_relcore_bounded_reachability_cycle _ =
  let base =
    Relcore.empty_base
    |> fun b ->
    Relcore.assert_fact b
      { Relcore.pred = "delegates"; args = [ Relcore.TStr "x"; Relcore.TStr "y" ] }
    |> fun b ->
    Relcore.assert_fact b
      { Relcore.pred = "delegates"; args = [ Relcore.TStr "y"; Relcore.TStr "x" ] }
  in
  let reached, st =
    Relcore.bounded_reachability ~max_depth:5 base ~edge_pred:"delegates"
      ~from:(Relcore.TStr "x")
  in
  assert_equal ~msg:"cycle reach = [x;y]" ~printer:(fun xs ->
      String.concat ","
        (List.map Relcore.term_to_string xs))
    [ Relcore.TStr "x"; Relcore.TStr "y" ] reached;
  assert_equal ~msg:"cycle status Converged (dedup empties frontier)"
    ~printer:(function `Converged -> "Converged" | `HitBound -> "HitBound")
    `Converged st

(** CLOG-5 residual — delegation-reachability policy via Eval_reference.

    Full residual path:
      Relcore.compile_delegation_reach → artifacts →
      Eval_reference.evaluate_validator. Accept (alice→carol at depth 2)
      → unit success; reject (depth 1 too tight, or unreachable target)
      → Failure + error term in UPLC. On-chain code is still a plain
      decision program; no graph search in UPLC. *)
let test_delegation_reach_policy _ =
  (* Accept: reachable(alice,carol) within depth 2. *)
  let out_ok =
    Relcore.compile_delegation_reach ~name:"CardaLog-delegate-ok" ~max_depth:2
      ~from:"alice" ~target:"carol" ()
  in
  (match out_ok.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out_ok.diagnostics)
      in
      assert_failure ("delegate ok artifacts: " ^ diags)
  | Some a ->
      assert_bool "delegate ok uplc" (String.length a.uplc_text > 0);
      assert_bool "delegate ok: accept UPLC has no error term"
        (not (contains_substr (String.lowercase_ascii a.uplc_text) "error"));
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "delegate ok Eval_reference unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  assert_bool "delegate ok no Error"
    (not (Diagnostic.has_error out_ok.diagnostics));
  (* Reject: depth 1 too tight — carol not reachable from alice. *)
  let out_bad =
    Relcore.compile_delegation_reach ~name:"CardaLog-delegate-tight"
      ~max_depth:1 ~from:"alice" ~target:"carol" ()
  in
  (match out_bad.artifacts with
  | None -> assert_failure "delegate reject still produces UPLC error term"
  | Some a ->
      assert_bool "delegate reject uplc" (String.length a.uplc_text > 0);
      assert_bool "delegate reject uplc carries an error term"
        (contains_substr (String.lowercase_ascii a.uplc_text) "error");
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "delegate reject Eval_reference Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  assert_bool "delegate reject no compiler Error"
    (not (Diagnostic.has_error out_bad.diagnostics));
  (* Reject: unreachable target — dave is in no edge. *)
  let out_unreach =
    Relcore.compile_delegation_reach ~name:"CardaLog-delegate-unreach"
      ~max_depth:3 ~from:"alice" ~target:"dave" ()
  in
  (match out_unreach.artifacts with
  | None -> assert_failure "unreach reject still produces UPLC error term"
  | Some a ->
      assert_bool "unreach reject uplc carries an error term"
        (contains_substr (String.lowercase_ascii a.uplc_text) "error");
      let ev = Eval_reference.evaluate_validator a in
      assert_bool
        (Printf.sprintf "unreach reject Eval_reference Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** CLOG-6 seed — [explain_plan] produces a stable, non-empty planner
    string naming rule heads, body goal counts, determinism, the
    left-to-right goal predicates, the rule NAME, and a per-rule
    mode-check marker. Deterministic for a fixed rule set. *)
let test_relcore_explain_plan _ =
  let plan = Relcore.explain_plan [ Relcore.rule_signer_role ] in
  assert_bool "plan non-empty" (String.length plan > 0);
  assert_bool "plan names rule head signer_role"
    (contains_substr plan "signer_role");
  assert_bool "plan names body goal role_holder"
    (contains_substr plan "role_holder");
  assert_bool "plan names body goal signer"
    (contains_substr plan "signer");
  assert_bool "plan records det semidet"
    (contains_substr plan "semidet");
  (* CLOG-6 expand: rule NAME field appears in the plan. *)
  assert_bool "plan names rule name= signer_role"
    (contains_substr plan "name=signer_role");
  (* CLOG-6 expand: a well-moded rule carries a mode-ok marker. *)
  assert_bool "plan has mode=ok for well-moded rule"
    (contains_substr plan "mode=ok");
  (* Deterministic: same rules → identical string. *)
  let plan2 = Relcore.explain_plan [ Relcore.rule_signer_role ] in
  assert_equal ~printer:(fun s -> s) plan plan2;
  (* NAF rule: negated literal rendered with [not_] marker. *)
  let plan_naf = Relcore.explain_plan [ Relcore.rule_safe ] in
  assert_bool "plan naf names not_blocked"
    (contains_substr plan_naf "not_blocked");
  assert_bool "plan naf names rule name= safe"
    (contains_substr plan_naf "name=safe");
  assert_bool "plan naf has mode=ok"
    (contains_substr plan_naf "mode=ok");
  (* CLOG-6 expand: an intentionally UNSAFE rule carries a mode-err marker
     (not mode=ok). Two cases: a free head var (CLOG-E1004) and an
     unbound-only-in-neg var (CLOG-E1005). The marker must distinguish
     fail from ok without dumping the whole message. *)
  let bad_head : Relcore.rule =
    {
      name = "bad_head";
      head = "bad_head";
      head_args = [ Relcore.PVar "free" ];
      body = [ Relcore.pos "q" [ Relcore.PVar "x" ] ];
      det = Relcore.SemiDet;
    }
  in
  let plan_bad_head = Relcore.explain_plan [ bad_head ] in
  assert_bool "plan bad_head names rule name= bad_head"
    (contains_substr plan_bad_head "name=bad_head");
  assert_bool "plan bad_head has mode-err marker (CLOG-E1004)"
    (contains_substr plan_bad_head "mode=err:CLOG-E1004");
  assert_bool "plan bad_head has no mode=ok"
    (not (contains_substr plan_bad_head "mode=ok"));
  let bad_neg : Relcore.rule =
    {
      name = "bad_neg";
      head = "bad_neg";
      head_args = [ Relcore.PVar "x" ];
      body =
        [
          Relcore.pos "person" [ Relcore.PVar "x" ];
          Relcore.neg "blocked" [ Relcore.PVar "y" ];
        ];
      det = Relcore.SemiDet;
    }
  in
  let plan_bad_neg = Relcore.explain_plan [ bad_neg ] in
  assert_bool "plan bad_neg has mode-err marker (CLOG-E1005)"
    (contains_substr plan_bad_neg "mode=err:CLOG-E1005");
  assert_bool "plan bad_neg has no mode=ok"
    (not (contains_substr plan_bad_neg "mode=ok"));
  (* Empty rule list still yields a non-empty header. *)
  let plan_empty = Relcore.explain_plan [] in
  assert_bool "plan empty has header"
    (contains_substr plan_empty "plan: rules=0");
  assert_bool "plan empty is non-empty" (String.length plan_empty > 0);
  (* Multi-rule plan: header counts, each rule line present, mixed
     mode markers (ok + err) coexist. *)
  let plan_multi =
    Relcore.explain_plan
      [ Relcore.rule_signer_role; Relcore.rule_safe; bad_head ]
  in
  assert_bool "multi plan header rules=3"
    (contains_substr plan_multi "plan: rules=3");
  assert_bool "multi plan has rule[0]"
    (contains_substr plan_multi "rule[0]");
  assert_bool "multi plan has rule[1]"
    (contains_substr plan_multi "rule[1]");
  assert_bool "multi plan has rule[2]"
    (contains_substr plan_multi "rule[2]");
  assert_bool "multi plan mode=ok for signer"
    (contains_substr plan_multi "name=signer_role mode=ok");
  assert_bool "multi plan mode=ok for safe"
    (contains_substr plan_multi "name=safe mode=ok");
  assert_bool "multi plan mode-err for bad_head"
    (contains_substr plan_multi "name=bad_head mode=err:CLOG-E1004");
  (* Deterministic multi-rule string. *)
  assert_equal ~printer:(fun s -> s) plan_multi
    (Relcore.explain_plan
       [ Relcore.rule_signer_role; Relcore.rule_safe; bad_head ])

(** {1 W14 — CLOG-6 cardalog CLI (explain / compile / version)}

    The [cardalog] executable drives the public bounded-auth tooling APIs
    ([Cardalog_tooling.prepare_bounded_auth], [compile_bounded_auth], …) by
    default. Legacy [Surface.compile] remains library-only for regression
    archaeology. These tests exercise BOTH layers where applicable. *)

(** Project root (where [dune-project] lives), found by walking parents of
    the test executable. Mirrors the PasCard CLI test helper. *)
let cardalog_project_root =
  let rec search dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if String.equal parent dir then
        failwith "cardalog test: could not find project root (dune-project)"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

(** Built CLI binary path (avoids nested [dune exec] under the test lock). *)
let cardalog_exe =
  Filename.concat cardalog_project_root
    "_build/default/src/cardalog/cardalog_main.exe"

(** [cardalog version] prints the language_version + language_id. Verified
    directly on the [version_string] the CLI builds from [Smoke.*], and via
    the built binary's exit code. *)
let test_cli_version _ =
  (* API layer: the version string carries language_id=cardalog. *)
  let v =
    Printf.sprintf "cardalog %s (language_id=%s)" Smoke.language_version
      Smoke.language_id
  in
  assert_bool "version names cardalog" (contains_substr v "cardalog");
  assert_bool "version carries language_id=cardalog"
    (contains_substr v "language_id=cardalog");
  assert_bool "version carries language_version"
    (contains_substr v Smoke.language_version);
  (* Binary layer: [cardalog version] exits 0. *)
  skip_if (not (Sys.file_exists cardalog_exe))
    "cardalog_main.exe not built";
  let status =
    Sys.command (Filename.quote cardalog_exe ^ " version >/dev/null 2>&1")
  in
  assert_equal ~printer:string_of_int ~msg:"cardalog version exit 0" 0 status

(** Lane 94 r25 (ADDENDUM 12(3)(7)): [cardalog explain] is a bounded-auth
    capability with no locked twin, so the command retires with its route:
    the older-route fixture refuses at the CLI and at the library entry
    with the one located CLOG-SURFACE-RETIRED diagnostic and no artifact.
    The rewritten locked example is off-route for explain by design
    (CLOG-LOCKED-ROUTE); its verdicts live in test_locked_retired_examples. *)
let test_cli_explain _ =
  let path =
    Filename.concat cardalog_project_root
      "test/cardalog/fixtures/lc2_bounded_auth.clog"
  in
  (match Cardalog_tooling.prepare_bounded_auth ~input_file:path with
  | Ok _ -> assert_failure "retired fixture must not prepare"
  | Error message ->
      assert_bool "explain prepare refuses retired"
        (contains_substr message "CLOG-SURFACE-RETIRED"));
  skip_if (not (Sys.file_exists cardalog_exe))
    "cardalog_main.exe not built";
  let err_tmp = Filename.temp_file "cardalog_cli_explain" ".err" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove err_tmp with _ -> ())
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s explain %s >/dev/null 2>%s"
             (Filename.quote cardalog_exe) (Filename.quote path)
             (Filename.quote err_tmp))
      in
      assert_equal ~printer:string_of_int ~msg:"cardalog explain exits 1" 1
        status;
      let err =
        let ic = open_in_bin err_tmp in
        Fun.protect
          ~finally:(fun () -> close_in_noerr ic)
          (fun () -> really_input_string ic (in_channel_length ic))
      in
      assert_bool "cardalog explain refuses retired"
        (contains_substr err "CLOG-SURFACE-RETIRED"))

(** [cardalog compile] lowers locked residual UPLC by default. *)
let test_cli_compile _ =
  let path =
    Filename.concat cardalog_project_root
      "examples/cardalog/shared_signer.clog"
  in
  (match Cardalog_tooling.compile_bounded_auth ~input_file:path with
   | Error message -> assert_failure message
   | Ok artifact ->
     assert_bool "cli compile: uplc non-empty"
       (String.length artifact.uplc_text > 0);
     assert_bool "cli compile: source map non-empty"
       (String.length artifact.source_map > 0));
  skip_if (not (Sys.file_exists cardalog_exe))
    "cardalog_main.exe not built";
  let out_tmp = Filename.temp_file "cardalog_cli_compile" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove out_tmp with _ -> ())
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s -o %s >/dev/null 2>&1"
             (Filename.quote cardalog_exe) (Filename.quote path)
             (Filename.quote out_tmp))
      in
      assert_equal ~printer:string_of_int ~msg:"cardalog compile exit 0" 0
        status;
      assert_bool "cardalog compile wrote non-empty .uplc"
        (Sys.file_exists out_tmp
         && (let ic = open_in out_tmp in
             let n = in_channel_length ic in
             close_in ic;
             n > 0)))

(** {1 Tier-12 W1 — L5 pluc ledger-cost measurement on residual UPLC} *)

(** [pluc_cost] parser is a pure function — these run unconditionally. The
    shape mirrors the PasCard / AdaBasic / Karda [parse_pluc_cost] so the
    four-family lanes share one cost-line grammar. *)
let test_l5_parse_pluc_cost_both _ =
  let c = Relcore.parse_pluc_cost "({cpu: 16100 | mem: 200})" in
  (match c.cpu with
   | Some n -> assert_equal ~printer:string_of_int 16100 n
   | None -> assert_failure "L5 parse cpu: expected Some 16100");
  (match c.mem with
   | Some n -> assert_equal ~printer:string_of_int 200 n
   | None -> assert_failure "L5 parse mem: expected Some 200")

let test_l5_parse_pluc_cost_large _ =
  let c = Relcore.parse_pluc_cost "({cpu: 1000000 | mem: 4096})" in
  (match c.cpu with
   | Some n -> assert_equal ~printer:string_of_int 1_000_000 n
   | None -> assert_failure "L5 parse cpu large: expected Some");
  (match c.mem with
   | Some n -> assert_equal ~printer:string_of_int 4096 n
   | None -> assert_failure "L5 parse mem large: expected Some")

let test_l5_parse_pluc_cost_garbage _ =
  let c = Relcore.parse_pluc_cost "pluc: no cost line here" in
  assert_bool "L5 parse garbage cpu: expected None" (c.cpu = None);
  assert_bool "L5 parse garbage mem: expected None" (c.mem = None)

let test_l5_string_of_pluc_cost _ =
  assert_equal ~printer:(fun s -> s) "cpu=10 mem=20"
    (Relcore.string_of_pluc_cost { Relcore.cpu = Some 10; Relcore.mem = Some 20 });
  assert_equal ~printer:(fun s -> s) "cpu=10 mem=?"
    (Relcore.string_of_pluc_cost { Relcore.cpu = Some 10; Relcore.mem = None });
  assert_equal ~printer:(fun s -> s) "?"
    (Relcore.string_of_pluc_cost { Relcore.cpu = None; Relcore.mem = None })

(** What the pluc availability guard decides. M44 (defect campaign
    2026-09-13): the guard used to skip unconditionally, so exporting
    [CABOL_REQUIRE_PLUC=1] on a pluc-less machine silently lost the L5 cost
    evidence even though ARCHITECTURE.md line 163 promises the override is
    "enforceable" for all four family suites. Mirror test/pascard
    [pluc_skip]: with [CABOL_REQUIRE_PLUC=1] a missing pluc is a FAILURE,
    not a skip. Default stays availability-guarded. *)
type pluc_guard_outcome = Guard_runs | Guard_skip of string | Guard_fail of string

let l5_pluc_guard_outcome ~pluc_available ~require_pluc =
  match (pluc_available, require_pluc) with
  | true, _ -> Guard_runs
  | false, true ->
      Guard_fail
        "CABOL_REQUIRE_PLUC=1 but pluc is not on PATH — L5 cost evidence must not self-disable"
  | false, false -> Guard_skip "pluc not on PATH"

let l5_pluc_required ?(getenv : string -> string option = Sys.getenv_opt) () =
  match getenv "CABOL_REQUIRE_PLUC" with
  | Some "1" -> true
  | _ -> false

(** Skip when pluc is absent — or FAIL when [CABOL_REQUIRE_PLUC=1] demands
    the cost evidence unconditionally. Use for every guarded pluc skip.
    [~getenv] is an injection seam for the M44 tests: it avoids mutating
    the process environment under OUnit2's environment-drift check. *)
let l5_skip_if_no_pluc ?(getenv : string -> string option = Sys.getenv_opt) () =
  match
    l5_pluc_guard_outcome ~pluc_available:(Relcore.pluc_on_path ())
      ~require_pluc:(l5_pluc_required ~getenv ())
  with
  | Guard_runs -> ()
  | Guard_skip reason -> OUnit2.skip_if true reason
  | Guard_fail reason -> assert_failure reason

(** Helper: assert a cost field is [Some n] with [n > 0].

    Mirrors the PasCard / Karda family bar: a measured pluc cost must be
    strictly positive on BOTH axes, not merely present. A zero would mean
    pluc reported no work done — i.e. the residual did not actually reduce —
    which is a stronger failure than a missing [Some]. *)
let l5_assert_some_cost ~label = function
  | None -> assert_failure (label ^ ": expected Some cost")
  | Some n ->
      if n <= 0 then
        assert_failure (Printf.sprintf "%s: expected cost > 0, got %d" label n);
      n

(** pluc measures a cost on the residual conservation UPLC (the canonical
    CardaLog residual sum/conservation program for L5). The residual is a
    two-fold conservation body; a measured {cpu; mem} pair proves the UPLC
    parses + reduces under pluc, i.e. the bracket notation the backend emits
    is real UPLC, not just text. *)
let test_l5_pluc_cost_of_residual _ =
  l5_skip_if_no_pluc ();
  (* conservation fixture: in 100+40+60 = 200 == out 150+50 = 200 (accept) *)
  let base = Relcore.fixture_payments () in
  let base =
    base
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "out"; args = [ Relcore.TInt 1; Relcore.TInt 150 ] }
    |> fun b ->
      Relcore.assert_fact b
        { Relcore.pred = "out"; args = [ Relcore.TInt 2; Relcore.TInt 50 ] }
  in
  (match
     Relcore.pluc_cost_of_residual ~name:"cardalog-L5-cost" base ~in_pred:"payment"
       ~in_col:1 ~out_pred:"out" ~out_col:1 ()
   with
  | Error e -> assert_failure ("L5 pluc cost residual: " ^ e)
  | Ok c ->
      let _ = l5_assert_some_cost ~label:"residual cpu" c.Relcore.cpu in
      let _ = l5_assert_some_cost ~label:"residual mem" c.Relcore.mem in
      ())

(** M44 `+`: with pluc present the guarded cost tests RUN — under either
    [CABOL_REQUIRE_PLUC] state, the guard never skips or fails a test when
    the binary is actually available. On a machine that really has pluc the
    wrapper itself must be a no-op. *)
let test_l5_pluc_cost_runs_when_available _ =
  assert_bool "guard runs with pluc present and REQUIRE unset"
    (l5_pluc_guard_outcome ~pluc_available:true ~require_pluc:false
     = Guard_runs);
  assert_bool "guard runs with pluc present and REQUIRE=1"
    (l5_pluc_guard_outcome ~pluc_available:true ~require_pluc:true
     = Guard_runs);
  if Relcore.pluc_on_path () then l5_skip_if_no_pluc ()

(** M44 `−`: exporting [CABOL_REQUIRE_PLUC=1] on a pluc-less machine must
    turn the guarded skip into a FAILURE naming the variable — the
    availability guard alone (unset variable) still SKIPs. The environment
    export is simulated through the [~getenv] seam: mutating the real
    process environment would trip OUnit2's environment-drift check. *)
let test_l5_pluc_cost_fails_not_skips_when_required _ =
  (match l5_pluc_guard_outcome ~pluc_available:false ~require_pluc:false with
   | Guard_skip _ -> ()
   | other ->
       assert_failure
         (Printf.sprintf "unset REQUIRE should skip, got %s"
            (match other with Guard_runs -> "runs" | Guard_fail _ -> "fail"
             | Guard_skip _ -> "skip")));
  assert_bool "REQUIRE=1 is honored via Sys.getenv_opt"
    (l5_pluc_required ~getenv:(fun _ -> Some "1") ());
  (match
     l5_pluc_guard_outcome ~pluc_available:(Relcore.pluc_on_path ())
       ~require_pluc:true
   with
   | Guard_fail message ->
       assert_bool
         "the failure names CABOL_REQUIRE_PLUC"
         (contains_substr message "CABOL_REQUIRE_PLUC=1")
   | Guard_runs -> ()
       (* pluc present: the demand is satisfiable, nothing to refuse. *)
   | Guard_skip _ ->
       assert_failure
         "M44: REQUIRE=1 still skipped — cost evidence self-disabled")

(** M44 R (reg_M44_pluc_require_enforced_cardalog): the original defect
    repro — [CABOL_REQUIRE_PLUC=1] exported, no pluc on PATH, the real
    wrapper called with the real default [getenv] (plus a fully simulated
    export through the seam for machines that have pluc). Before the fix
    the wrapper silently skipped; now the guard must raise the
    [CABOL_REQUIRE_PLUC] failure (which fails the suite — never a silent
    skip). OUnit2 does not re-export its exception constructors, so the
    demanded failure is recognized by its message and any other exception
    is re-raised unchanged. *)
let reg_M44_pluc_require_enforced_cardalog _ =
  let simulated_require_getenv (_ : string) : string option = Some "1" in
  match
    try
      l5_skip_if_no_pluc ~getenv:simulated_require_getenv ();
      `ran
    with exn ->
      let text = Printexc.to_string exn in
      if contains_substr text "CABOL_REQUIRE_PLUC=1" then `refused
      else if contains_substr text "pluc not on PATH" then `skipped
      else raise exn
  with
  | `refused -> ()
  | `ran ->
      if Relcore.pluc_on_path () then ()
      else
        assert_failure
          "reg_M44: wrapper let the L5 cost test run with CABOL_REQUIRE_PLUC=1 and no pluc"
  | `skipped ->
      assert_failure
        "reg_M44: original defect reproduced — REQUIRE=1 with no pluc still skips silently"

(** {1 Tier-12 W1 — L2 SC residual relations (field-dependent CEK)} *)

(** L2: the SC-redeemer residual projects the redeemer off the shared SC Data
    blob AT UPLC RUNTIME and accepts iff [threshold ≤ redeemer_int]. Two SC
    blobs with different redeemer fields yield opposite outcomes (the
    anti-theater bar). Uses the shared [Kernel.Sc_fixture] fixtures. *)
let test_l2_sc_residual_accept_reject _ =
  (* accept: redeemer 0 ≥ threshold 0 (c01_accept redeemer_int = 0). *)
  let _out, ev_accept =
    Relcore.eval_residual_sc_sum_threshold ~name:"CardaLog-L2-sc-accept"
      ~threshold:0
      (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
  in
  assert_bool
    (Printf.sprintf "L2 SC residual accept (redeemer 0 ≥ 0); got %s"
       (Eval_reference.string_of_outcome ev_accept))
    (Eval_reference.is_unit_success ev_accept);
  (* reject: c01_reject_redeemer redeemer_int = 9 < threshold 10. *)
  let _out, ev_reject =
    Relcore.eval_residual_sc_sum_threshold ~name:"CardaLog-L2-sc-reject"
      ~threshold:10
      (Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture ())
  in
  assert_bool
    (Printf.sprintf "L2 SC residual reject (redeemer 9 < 10); got %s"
       (Eval_reference.string_of_outcome ev_reject))
    (Eval_reference.is_failure ev_reject)

(** Anti-theater: the SC-redeemer residual reads the redeemer off the Data
    blob at UPLC runtime — same compiled residual, opposite fixture redeemer
    flips the outcome. This is the field-dependent-CEK bar for L2. *)
let test_l2_sc_residual_flip_on_redeemer _ =
  (* The accept fixture (redeemer 0) under threshold 10 must REJECT. *)
  let _out, ev_reject =
    Relcore.eval_residual_sc_sum_threshold ~name:"CardaLog-L2-flip-reject"
      ~threshold:10
      (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
  in
  assert_bool
    (Printf.sprintf "L2 SC flip: redeemer 0 < 10 rejects; got %s"
       (Eval_reference.string_of_outcome ev_reject))
    (Eval_reference.is_failure ev_reject);
  (* The reject fixture (redeemer 9) under threshold 5 must ACCEPT. *)
  let _out, ev_accept =
    Relcore.eval_residual_sc_sum_threshold ~name:"CardaLog-L2-flip-accept"
      ~threshold:5
      (Cabol_kernel.Sc_fixture.c01_reject_redeemer_fixture ())
  in
  assert_bool
    (Printf.sprintf "L2 SC flip: redeemer 9 ≥ 5 accepts; got %s"
       (Eval_reference.string_of_outcome ev_accept))
    (Eval_reference.is_unit_success ev_accept)

(** The SC-redeemer residual UPLC carries the BE-009 projection builtins
    (no host-folded redeemer constant): unConstrData/headList/
    tailList/unIData/lessThanEqualsInteger + an error term. The pair
    projections arrive as one-branch cases (PV11b: "pv11_pair_a_"
    binders), not sndPair calls. *)
let test_l2_sc_residual_uplc_no_host_constant _ =
  let out =
    Relcore.compile_residual_sc_sum_threshold ~name:"CardaLog-L2-uplc"
      ~threshold:7 ()
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("L2 SC residual compile artifacts: " ^ diags)
  | Some a ->
      let u = String.lowercase_ascii a.uplc_text in
      assert_bool "L2 SC: unConstrData in UPLC"
        (contains_substr u "unconstrdata");
      (* PV11b-r2: destructuring needs two total projections with one
         unconditional; this residual reads its pair once, so the read
         stays a sndPair builtin call. *)
      assert_bool "L2 SC: sndPair in UPLC" (contains_substr u "sndpair");
      assert_bool "L2 SC: headList in UPLC" (contains_substr u "headlist");
      assert_bool "L2 SC: tailList in UPLC" (contains_substr u "taillist");
      assert_bool "L2 SC: unIData in UPLC" (contains_substr u "unidata");
      assert_bool "L2 SC: lessThanEqualsInteger in UPLC"
        (contains_substr u "lessthanequalsinteger");
      assert_bool "L2 SC uplc carries an error term"
        (contains_substr u "error"));
  assert_bool "L2 SC residual no Error" (not (Diagnostic.has_error out.diagnostics))

(** {1 DEF-003 — residual SC outputs-list LOVELACE SUM} *)

(** DEF-003 contexts: canonical nested-Map Value (OX-H12). Teaching Constr
    Values are a fail-closed negative, not an accepted encoding. *)
let def003_context ~output_lovelaces =
  Cabol_kernel.Sc_fixture.to_script_context_data ~output_lovelaces
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let def003_eval ~name ~threshold ~output_lovelaces =
  let out =
    Relcore.compile_residual_sc_outputs_sum ~name ~threshold ~max_outputs:8 ()
  in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "DEF-003 compile failed"
    | Some arts ->
        Eval_reference.evaluate_validator_with_data arts
          (def003_context ~output_lovelaces)
  in
  (out, ev)
(* DEF-003: the SC outputs-list SUM residual projects the TxInfo outputs list
    (field 2) off the shared SC Data blob AT UPLC RUNTIME, folds every output's
    lovelace with a recursive Z-combinator walk, and accepts iff
    [need ≤ sum_outs]. Accept multi-output [6;4] (sum 10 ≥ need 5); reject [2;1]
    (sum 3 < need 5). NOT redeemer-only: the distinguishing axis is the
    outputs-list sum, not the redeemer. *)
let test_def003_sc_outputs_sum_accept _ =
  (* Accept: outputs [6;4] sum 10 ≥ threshold 5 → unit. *)
  let out, ev =
    def003_eval ~name:"CardaLog-DEF003-ok" ~threshold:5
      ~output_lovelaces:Cabol_kernel.Sc_fixture.a1_multi_output_accept_lovelaces
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("DEF-003 accept artifacts: " ^ diags)
  | Some a ->
      assert_bool "DEF-003 accept uplc non-empty" (String.length a.uplc_text > 0);
      (* The recursive outputs fold lowers to these UPLC builtins. *)
      let u = String.lowercase_ascii a.uplc_text in
      assert_bool "DEF-003: unListData in UPLC" (contains_substr u "unlistdata");
      assert_bool "DEF-003: nullList in UPLC" (contains_substr u "nulllist");
      assert_bool "DEF-003: addInteger in UPLC" (contains_substr u "addinteger");
      assert_bool "DEF-003: lessThanEqualsInteger in UPLC"
        (contains_substr u "lessthanequalsinteger");
      assert_bool "DEF-003: unMapData in UPLC (canonical nested-Map Value)"
        (contains_substr u "unmapdata");
      assert_bool "DEF-003: unBData in UPLC" (contains_substr u "unbdata");
      assert_bool "DEF-003: equalsByteString in UPLC"
        (contains_substr u "equalsbytestring"));
  assert_bool
    (Printf.sprintf "DEF-003 accept [6;4] sum 10 ≥ 5 unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev);
  assert_bool "DEF-003 accept no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

let test_def003_sc_outputs_sum_reject _ =
  (* Reject: outputs [2;1] sum 3 < threshold 5 → Failure. *)
  let out, ev =
    def003_eval ~name:"CardaLog-DEF003-bad" ~threshold:5
      ~output_lovelaces:Cabol_kernel.Sc_fixture.a1_multi_output_reject_lovelaces
  in
  (match out.artifacts with
  | None -> assert_failure "DEF-003 reject still produces UPLC"
  | Some a ->
      assert_bool "DEF-003 reject uplc non-empty" (String.length a.uplc_text > 0);
      let u = String.lowercase_ascii a.uplc_text in
      assert_bool "DEF-003 reject: addInteger in UPLC"
        (contains_substr u "addinteger");
      assert_bool "DEF-003 reject uplc carries an error term"
        (contains_substr u "error"));
  assert_bool
    (Printf.sprintf "DEF-003 reject [2;1] sum 3 < 5 Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev);
  assert_bool "DEF-003 reject no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** Anti-theater: same compiled residual, same threshold, opposite multi-output
    lists flip the outcome — proving the decision is the runtime outputs-list
    fold, not a host constant or redeemer axis. *)
let test_def003_sc_outputs_sum_flip _ =
  (* [6;4] under threshold 10: sum 10 ≥ 10 → accept. *)
  let _out_a, ev_a =
    def003_eval ~name:"CardaLog-DEF003-flipA" ~threshold:10
      ~output_lovelaces:Cabol_kernel.Sc_fixture.a1_multi_output_accept_lovelaces
  in
  assert_bool
    (Printf.sprintf "DEF-003 flip: [6;4] sum 10 ≥ 10 accept; got %s"
       (Eval_reference.string_of_outcome ev_a))
    (Eval_reference.is_unit_success ev_a);
  (* [2;1] under the SAME threshold 10: sum 3 < 10 → reject. *)
  let _out_b, ev_b =
    def003_eval ~name:"CardaLog-DEF003-flipB" ~threshold:10
      ~output_lovelaces:Cabol_kernel.Sc_fixture.a1_multi_output_reject_lovelaces
  in
  assert_bool
    (Printf.sprintf "DEF-003 flip: [2;1] sum 3 < 10 reject; got %s"
       (Eval_reference.string_of_outcome ev_b))
    (Eval_reference.is_failure ev_b)

(** NOT redeemer-only: the accept/reject fixtures for DEF-003 have the SAME
    redeemer (c01_accept redeemer_int = 0) but different outputs lists. The
    outcomes track the outputs list sum, not the redeemer axis. This is the
    distinguishing property between DEF-003 (outputs-list sum) and L2
    (redeemer-only). *)
let test_def003_not_redeemer_only _ =
  (* The redeemer axis is identical (both lists build on the same accept
     fixture inside def003_eval); only output_lovelaces differ. *)
  let _out_ok, ev_ok =
    def003_eval ~name:"CardaLog-DEF003-nored-ok" ~threshold:5
      ~output_lovelaces:Cabol_kernel.Sc_fixture.a1_multi_output_accept_lovelaces
  in
  let _out_bad, ev_bad =
    def003_eval ~name:"CardaLog-DEF003-nored-bad" ~threshold:5
      ~output_lovelaces:Cabol_kernel.Sc_fixture.a1_multi_output_reject_lovelaces
  in
  assert_bool "DEF-003 NOT redeemer-only: same redeemer, accept"
    (Eval_reference.is_unit_success ev_ok);
  assert_bool "DEF-003 NOT redeemer-only: same redeemer, reject"
    (Eval_reference.is_failure ev_bad)

(** {1 DEF-009 — N>8 residual sum via recursive X6 fold}

    [compile_residual_sum_threshold] refuses any amount list longer than
    [max_residual_sum_n] (8) with [Invalid_argument] — that honesty guard
    prevents silent truncation or host-deciding the boolean. DEF-009 lifts
    the bound: [compile_sum_threshold_any_n] dispatches on the list length
    and delegates N>8 lists to the substrate recursive Z-combinator fold
    ([Residual_list_rec.compile_recursive_fold]), which walks a [List Data]
    with a CEK loop instead of an unrolled continuation chain.

    N=12 exercise: twelve 5's sum to 60. Threshold 55 → accept (60 ≥ 55);
    threshold 65 → reject (60 < 65). The N>8 recursive path must decide the
    outcome ON-CHAIN from the folded list (not a host boolean), and the
    N≤8 unrolled path must still work for short lists. *)

(** Build an N-row [obligation]/amount bag from an int list (col 1 = amount). *)
let def009_bag_of (amounts : int list) : Relcore.fact_base =
  List.fold_left
    (fun b amt ->
      Relcore.assert_bag_fact b
        { Relcore.pred = "obligation";
          args = [ Relcore.TStr "alice"; Relcore.TInt amt ] })
    Relcore.empty_base amounts

(** Twelve rows of 5 → sum 60. N=12 exceeds the unrolled bound (8), so the
    dispatch routes to the recursive X6 fold. Accept: 60 ≥ 55 → unit. *)
let test_def009_recursive_n12_accept _ =
  let base = def009_bag_of (List.init 12 (fun _ -> 5)) in
  let out, ev =
    Relcore.eval_sum_threshold_any_n ~name:"CardaLog-DEF009-n12-ok" base
      ~pred:"obligation" ~col:1 ~threshold:55 ()
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("DEF-009 n12 accept artifacts: " ^ diags)
  | Some a ->
      assert_bool "DEF-009 n12 accept uplc non-empty"
        (String.length a.uplc_text > 0);
      (* Anti-theater: the recursive fold uses the same list/int builtins as
         the unrolled walker, plus the fix/lambda Z-combinator. *)
      let u = String.lowercase_ascii a.uplc_text in
      assert_bool "DEF-009: addInteger in UPLC" (contains_substr u "addinteger");
      assert_bool "DEF-009: lessThanEqualsInteger in UPLC"
        (contains_substr u "lessthanequalsinteger");
      assert_bool "DEF-009: nullList in UPLC" (contains_substr u "nulllist");
      assert_bool "DEF-009: headList in UPLC" (contains_substr u "headlist");
      assert_bool "DEF-009: tailList in UPLC" (contains_substr u "taillist");
      assert_bool "DEF-009: unIData in UPLC" (contains_substr u "unidata"));
  assert_bool
    (Printf.sprintf "DEF-009 n12 (sum 60 ≥ 55) accept; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev);
  assert_bool "DEF-009 n12 accept no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** Same N=12 bag (sum 60), threshold 65 → 60 < 65 → Failure. Same residual
    shape, opposite runtime outcome driven by the on-chain fold. *)
let test_def009_recursive_n12_reject _ =
  let base = def009_bag_of (List.init 12 (fun _ -> 5)) in
  let out, ev =
    Relcore.eval_sum_threshold_any_n ~name:"CardaLog-DEF009-n12-bad" base
      ~pred:"obligation" ~col:1 ~threshold:65 ()
  in
  (match out.artifacts with
  | None -> assert_failure "DEF-009 n12 reject still produces UPLC"
  | Some a ->
      assert_bool "DEF-009 n12 reject uplc non-empty"
        (String.length a.uplc_text > 0);
      let u = String.lowercase_ascii a.uplc_text in
      assert_bool "DEF-009 reject: addInteger in UPLC"
        (contains_substr u "addinteger");
      assert_bool "DEF-009 reject uplc carries an error term"
        (contains_substr u "error"));
  assert_bool
    (Printf.sprintf "DEF-009 n12 (sum 60 < 65) reject Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev);
  assert_bool "DEF-009 n12 reject no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** DEF-009 keeps the N≤8 path frozen: a short list (4 rows) still routes
    through the unrolled [compile_residual_sum_threshold] walker. This guards
    against the dispatch accidentally regressing the proven N≤8 path. *)
let test_def009_dispatch_short_list_uses_unrolled _ =
  let base = def009_bag_of [ 10; 10; 10; 20 ] in
  (* Sum 50 ≥ 45 → accept on the N≤8 unrolled path. *)
  let out, ev =
    Relcore.eval_sum_threshold_any_n ~name:"CardaLog-DEF009-short-ok" base
      ~pred:"obligation" ~col:1 ~threshold:45 ()
  in
  (match out.artifacts with
  | None -> assert_failure "DEF-009 short artifacts None"
  | Some a ->
      assert_bool "DEF-009 short uplc non-empty"
        (String.length a.uplc_text > 0);
      let u = String.lowercase_ascii a.uplc_text in
      assert_bool "DEF-009 short: mkCons in UPLC (unrolled builder)"
        (contains_substr u "mkcons");
      assert_bool "DEF-009 short: lessThanEqualsInteger in UPLC"
        (contains_substr u "lessthanequalsinteger"));
  assert_bool
    (Printf.sprintf "DEF-009 short (sum 50 ≥ 45) accept; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** {1 W8 — minimal surface facts → residual sum-threshold} *)

(** [Surface] is the file module exposed by [open Cabol_cardalog]. *)
open Surface

(** Surface WO example: two payments, threshold 25 → sum 30 ≥ 25 accept. *)
let w8_example_src () : string =
  "FACT payment(10).\nFACT payment(20).\nTHRESHOLD 25.\n"

(** Comments and blank lines are skipped; statements parse in order. *)
let test_surface_parse_basic _ =
  let src =
    "% a comment\n\n# also a comment\n\
     FACT payment(10).\nFACT payment(20).\nTHRESHOLD 25.\n"
  in
  let prog =
    match Surface.parse src with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  assert_equal ~msg:"surface: 3 statements" ~printer:(fun n -> string_of_int n)
    3 (List.length prog);
  (* Statement order preserved. First FACT is on line 4
     (comment, blank, comment, then FACT). *)
  (match prog with
   | [ Fact { pred = "payment"; args = [ 10 ]; line = 4 };
       Fact { pred = "payment"; args = [ 20 ]; _ };
       Threshold { value = 25; _ } ] ->
     ()
   | _ ->
     assert_failure
       ("surface: statement shape/order wrong: "
        ^ String.concat "; " (List.map Surface.stmt_to_string prog)))

(** A FACT may carry multiple integer args; COLUMN picks which to sum. *)
let test_surface_parse_multi_arg _ =
  let prog =
    match
      Surface.parse "FACT payment(1, 100).\nFACT payment(2, 40).\nTHRESHOLD 150.\nCOLUMN 1.\n"
    with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match prog with
   | [ Fact { pred = "payment"; args = [ 1; 100 ]; _ };
       Fact { pred = "payment"; args = [ 2; 40 ]; _ };
       Threshold { value = 150; _ };
       Column { index = 1; _ } ] ->
     ()
   | _ ->
     assert_failure
       ("surface multi-arg shape wrong: "
        ^ String.concat "; " (List.map Surface.stmt_to_string prog)))

(** PREDICATE/COLUMN directives and 0-arity facts parse to their forms. *)
let test_surface_parse_directives _ =
  let prog =
    match
      Surface.parse
        "PREDICATE obligation.\nCOLUMN 1.\nFACT z().\nTHRESHOLD 0.\n"
    with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match prog with
   | [ Predicate { name = "obligation"; _ };
       Column { index = 1; _ };
       Fact { pred = "z"; args = []; _ };
       Threshold { value = 0; _ } ] ->
     ()
   | _ ->
     assert_failure
       ("surface directives shape wrong: "
        ^ String.concat "; " (List.map Surface.stmt_to_string prog)))

(** Parse errors are located (1-based line) and carry the raw line. *)
let test_surface_parse_errors _ =
  (* Helper: assert a parse error on [line] with a predicate over (msg,raw). *)
  let parse_err ~line p src =
    match Surface.parse src with
    | Error ({ line = l; _ } as e) ->
      assert_equal ~msg:(Printf.sprintf "parse error line for %S" src)
        ~printer:(fun n -> string_of_int n) line l;
      p e.msg e.raw
    | Ok _ -> assert_failure (Printf.sprintf "%S should error" src)
  in
  (* Missing period. *)
  parse_err ~line:1 (fun msg raw ->
      assert_bool "missing-period msg mentions '.'"
        (contains_substr msg ".");
      assert_bool "missing-period raw" (contains_substr raw "payment(10)"))
    "FACT payment(10)\n";
  (* Bad keyword. *)
  parse_err ~line:1 (fun msg _ ->
      assert_bool "bad-kw msg mentions keyword"
        (contains_substr msg "GUESS"))
    "GUESS payment(10).\n";
  (* Non-integer FACT arg. *)
  parse_err ~line:1 (fun msg _ ->
      assert_bool "non-int arg msg mentions integer"
        (contains_substr msg "integer"))
    "FACT payment(abc).\n";
  (* Missing '('. *)
  parse_err ~line:1 (fun msg _ ->
      assert_bool "missing-paren msg mentions '('"
        (contains_substr msg "("))
    "FACT payment 10.\n";
  (* Bad predicate name. *)
  parse_err ~line:1 (fun _ _ -> ()) "FACT 1bad(10).\n";
  (* Garbage after closing ')'. *)
  parse_err ~line:1 (fun _ _ -> ()) "FACT p(1) oops.\n";
  (* Line number points at the offending line (error on line 2). *)
  parse_err ~line:2 (fun _ _ -> ()) "FACT p(1).\nFACT q(x).\n"

(** resolve requires THRESHOLD; error is honest when it is missing. *)
let test_surface_resolve_missing_threshold _ =
  (match Surface.parse "FACT payment(10).\n" with
   | Ok prog ->
     (match Surface.resolve prog with
      | Error { msg; _ } ->
        assert_bool "missing-threshold msg mentions THRESHOLD"
          (contains_substr msg "THRESHOLD")
      | Ok _ -> assert_failure "resolve should require THRESHOLD")
   | Error e -> assert_failure (Surface.parse_error_message e))

(** resolve requires a predicate (FACT or PREDICATE). *)
let test_surface_resolve_missing_predicate _ =
  (match Surface.parse "THRESHOLD 5.\n" with
   | Ok prog ->
     (match Surface.resolve prog with
      | Error { msg; _ } ->
        assert_bool "missing-pred msg mentions predicate"
          (contains_substr msg "predicate")
      | Ok _ -> assert_failure "resolve should require a predicate")
   | Error e -> assert_failure (Surface.parse_error_message e))

(** resolve default predicate = first FACT; COLUMN defaults to 0. *)
let test_surface_resolve_defaults _ =
  let prog =
    match Surface.parse (w8_example_src ()) with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match Surface.resolve prog with
   | Ok { Surface.pred; col; threshold; threshold_param = _; base } ->
     assert_equal ~msg:"resolve default pred" ~printer:(fun s -> s)
       "payment" pred;
     assert_equal ~msg:"resolve default col" ~printer:(fun n -> string_of_int n)
       0 col;
     assert_equal ~msg:"resolve threshold" ~printer:(fun n -> string_of_int n)
       25 threshold;
     (* Both facts loaded (SET semantics; distinct amounts). *)
     assert_equal ~msg:"resolve facts" ~printer:(fun n -> string_of_int n) 2
       (List.length (Relcore.pred_atoms base "payment"))
   | Error e -> assert_failure (Surface.parse_error_message e))

(** PREDICATE + COLUMN overrides let a multi-arg program target a column. *)
let test_surface_resolve_directives _ =
  let src =
    "FACT payment(1, 100).\nFACT payment(2, 40).\nPREDICATE payment.\n\
     COLUMN 1.\nTHRESHOLD 140.\n"
  in
  let prog =
    match Surface.parse src with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match Surface.resolve prog with
   | Ok { Surface.pred; col; threshold; _ } ->
     assert_equal ~msg:"directive pred" ~printer:(fun s -> s) "payment" pred;
     assert_equal ~msg:"directive col" ~printer:(fun n -> string_of_int n) 1 col;
     assert_equal ~msg:"directive threshold"
       ~printer:(fun n -> string_of_int n) 140 threshold
   | Error e -> assert_failure (Surface.parse_error_message e))

(** Anti-theater: the residual fold builtins appear in the UPLC text on
    BOTH accept and reject — the decision is the runtime outcome of the
    on-chain fold, not a host boolean. *)
let surface_assert_residual_builtins ~(label : string) (uplc : string) =
  let u = String.lowercase_ascii uplc in
  let need = [ "mkcons"; "idata"; "mknildata"; "headlist"; "taillist"; "unidata";
               "addinteger"; "lessthanequalsinteger" ]
  in
  List.iter
    (fun b ->
      assert_bool
        (Printf.sprintf "surface residual %s: %s in UPLC" label b)
        (contains_substr u b))
    need

(** Full residual path: Surface.compile → artifacts → Eval_reference.
    Accept: sum 30 ≥ 25 → unit. Reject: sum 30 < 100 → Failure + error term. *)
let test_surface_residual_accept_reject _ =
  let out_ok = Surface.compile ~name:"CardaLog-surface-ok" (w8_example_src ()) in
  (match out_ok.artifacts with
   | None ->
    let diags =
      String.concat "; " (List.map Diagnostic.to_string out_ok.diagnostics)
    in
    assert_failure ("surface ok artifacts: " ^ diags)
   | Some a ->
    assert_bool "surface ok uplc nonempty" (String.length a.uplc_text > 0);
    surface_assert_residual_builtins ~label:"accept" a.uplc_text;
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "surface ok Eval_reference unit; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_unit_success ev));
  assert_bool "surface ok no Error"
    (not (Diagnostic.has_error out_ok.diagnostics));
  (* Reject: same facts, higher threshold. *)
  let src_bad = "FACT payment(10).\nFACT payment(20).\nTHRESHOLD 100.\n" in
  let out_bad = Surface.compile ~name:"CardaLog-surface-bad" src_bad in
  (match out_bad.artifacts with
   | None -> assert_failure "surface reject still produces UPLC"
   | Some a ->
    assert_bool "surface reject uplc nonempty" (String.length a.uplc_text > 0);
    surface_assert_residual_builtins ~label:"reject" a.uplc_text;
    assert_bool "surface reject uplc carries an error term"
      (contains_substr (String.lowercase_ascii a.uplc_text) "error");
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "surface reject Eval_reference Failure; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_failure ev));
  assert_bool "surface reject no compiler Error"
    (not (Diagnostic.has_error out_bad.diagnostics))

(** COLUMN directive targets a non-0 column of a multi-arg relation, and the
    decision still runs in residual UPLC. *)
let test_surface_residual_column_directive _ =
  let src =
    "FACT payment(1, 100).\nFACT payment(2, 40).\nCOLUMN 1.\nTHRESHOLD 140.\n"
  in
  let out = Surface.compile ~name:"CardaLog-surface-col" src in
  (match out.artifacts with
   | None ->
    let diags =
      String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
    in
    assert_failure ("surface col artifacts: " ^ diags)
   | Some a ->
    surface_assert_residual_builtins ~label:"col" a.uplc_text;
    (* sum 140 ≥ 140 → accept. *)
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "surface col Eval_reference unit; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_unit_success ev))

(** Two facts of the SAME amount dedup under SET semantics, so the residual
    list-walk sees ONE element, not two. Sum 10 < 25 → reject (proves the
    dedup reached the on-chain fold, not a host count). At N=1 the walk's
    [tailList] folds to [nil] under the CPS optimizer, so we assert the
    build builtins + decision primitive that survive; the runtime outcome
    is the real anti-theater signal.

    At O3 the single-element sum [0 + 10] folds too, so [addInteger] goes as
    well. What survives is the part that matters: the list is built
    ([mkCons]/[mkNilData]/[iData]), walked ([headList]/[unIData]), and the
    threshold comparison runs on-chain ([lessThanEqualsInteger]). *)
let test_surface_residual_set_dedup _ =
  let src = "FACT payment(10).\nFACT payment(10).\nTHRESHOLD 25.\n" in
  let out = Surface.compile ~name:"CardaLog-surface-dedup" src in
  (match out.artifacts with
   | None -> assert_failure "surface dedup artifacts None"
   | Some a ->
    let u = String.lowercase_ascii a.uplc_text in
    List.iter
      (fun b ->
        assert_bool
          (Printf.sprintf "surface residual dedup: %s in UPLC" b)
          (contains_substr u b))
      [ "mkcons"; "idata"; "mknildata"; "headlist"; "unidata";
        "lessthanequalsinteger" ];
    assert_bool "surface residual dedup: single-element sum folds"
      (not (contains_substr u "addinteger"));
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "surface dedup (10<25) Eval_reference Failure; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_failure ev))

(** Surface.compile raises Invalid_argument on a malformed program (parse
    error surfaces to the caller, not silently swallowed). *)
let test_surface_compile_parse_error_raises _ =
  (try
     ignore (Surface.compile "FACT payment(10)\n");
     assert_failure "Surface.compile should raise on parse error"
   with Invalid_argument msg ->
     assert_bool "parse-error msg mentions line"
       (contains_substr msg "cardalog surface line"))

let assert_surface_compile_rejects ?(duplicate = true) ~label ~needle src =
  try
    ignore (Surface.compile src);
    assert_failure (label ^ ": expected compile rejection")
  with
  | Invalid_argument msg ->
      if duplicate then
        assert_bool (label ^ ": diagnostic mentions duplicate")
          (contains_substr msg "duplicate");
      assert_bool (label ^ ": diagnostic mentions " ^ needle)
        (contains_substr msg needle)

let test_surface_compile_validation_matrix _ =
  assert_surface_compile_rejects ~label:"non-threshold goal"
    ~duplicate:false
    ~needle:"unsupported goal"
    "FACT payment(10).\n:- payment(10).\n";
  assert_surface_compile_rejects ~label:"wrong-arity threshold goal"
    ~duplicate:false
    ~needle:"expected exactly one argument"
    "FACT payment(10).\n:- threshold(10, 20).\n";
  List.iter
    (fun (label, first_line, second_line, src) ->
      assert_surface_compile_rejects ~label
        ~needle:("line " ^ string_of_int second_line) src;
      assert_surface_compile_rejects ~label
        ~needle:("first declaration is on line " ^ string_of_int first_line) src)
    [
      ("duplicate THRESHOLD identical",
      2, 3,
      "FACT payment(10).\nTHRESHOLD 10.\nTHRESHOLD 10.\n");
      ("duplicate THRESHOLD conflicting",
      2, 3,
      "FACT payment(10).\nTHRESHOLD 10.\nTHRESHOLD 20.\n");
      ("duplicate PREDICATE",
      2, 3,
      "FACT payment(10).\nPREDICATE payment.\nPREDICATE other.\nTHRESHOLD 1.\n");
      ("duplicate COLUMN",
      2, 3,
      "FACT payment(10).\nCOLUMN 0.\nCOLUMN 1.\nTHRESHOLD 1.\n");
      ("duplicate FORBID",
      2, 3,
      "FACT payment(10).\nFORBID blocked.\nFORBID other.\nTHRESHOLD 1.\n");
      ("duplicate RULE",
      2, 3,
      "FACT payment(10).\nRULE ok(X) :- payment(X).\nRULE good(X) :- payment(X).\n\
       THRESHOLD 1.\n");
    ];
  assert_surface_compile_rejects ~label:"multiple threshold goals"
    ~needle:"first declaration is on line 2"
    "FACT payment(10).\n:- threshold(1).\n:- threshold(2).\n";
  assert_surface_compile_rejects ~label:"unsupported second goal"
    ~duplicate:false
    ~needle:"unsupported goal payment"
    "FACT payment(10).\n:- threshold(1).\n:- payment(10).\n";
  assert_surface_compile_rejects ~label:"unsafe surface RULE"
    ~duplicate:false
    ~needle:"CLOG-E1004"
    "FACT payment(10).\nRULE ok(Y) :- payment(X).\nTHRESHOLD 1.\n";
  let context_unsafe =
    "FACT payment(10).\nRULE ok(Y) :- payment(X).\nTHRESHOLD 1.\n"
  in
  (try
     ignore
       (Surface.compile_with_context ~context:[] context_unsafe);
     assert_failure "compile_with_context unsafe RULE should reject"
   with
   | Invalid_argument msg ->
       assert_bool "compile_with_context unsafe RULE is CLOG-E1004"
         (contains_substr msg "CLOG-E1004"));
  let duplicate_context =
    "FACT payment(10).\nTHRESHOLD 1.\nTHRESHOLD 1.\n"
  in
  (try
     ignore (Surface.compile_with_context ~context:[] duplicate_context);
     assert_failure "compile_with_context duplicate should reject"
   with
   | Invalid_argument msg ->
       assert_bool "compile_with_context duplicate is rejected"
         (contains_substr msg "duplicate"))

let assert_surface_conflict_rejected ~label ~needle ~later_line ~first_line
    compile src =
  try
    ignore (compile src);
    assert_failure (label ^ ": expected rejection")
  with
  | Invalid_argument msg ->
      assert_bool (label ^ ": error is on the later declaration")
        (contains_substr msg ("line " ^ string_of_int later_line));
      assert_bool (label ^ ": identifies the conflict")
        (contains_substr msg needle);
      assert_bool (label ^ ": identifies the first declaration")
        (contains_substr msg
           ("first declaration is on line " ^ string_of_int first_line))

let test_surface_compile_route_conflicts _ =
  let cases =
    [
      ( "FORBID plus RULE", "conflicts with FORBID", 3, 2,
        "FACT payment(10).\nFORBID blocked.\nRULE ok(X) :- payment(X).\nTHRESHOLD 1.\n" );
      ( "FORBID plus goal", "conflicts with FORBID", 3, 2,
        "FACT payment(10).\nFORBID blocked.\n:- threshold(1).\n" );
      ( "RULE plus goal", "conflicts with RULE", 3, 2,
        "FACT payment(10).\nRULE ok(X) :- payment(X).\n:- threshold(1).\n" );
      ( "THRESHOLD plus equal goal", "conflicts with THRESHOLD", 3, 2,
        "FACT payment(10).\nTHRESHOLD 1.\n:- threshold(1).\n" );
      ( "THRESHOLD plus unequal goal", "conflicts with THRESHOLD", 3, 2,
        "FACT payment(10).\nTHRESHOLD 1.\n:- threshold(2).\n" );
      ( "PREDICATE plus RULE", "conflicts with PREDICATE", 3, 2,
        "FACT payment(10).\nPREDICATE payment.\nRULE ok(X) :- payment(X).\nTHRESHOLD 1.\n" );
    ]
  in
  List.iter
    (fun (label, needle, later_line, first_line, src) ->
      assert_surface_conflict_rejected ~label ~needle ~later_line ~first_line
        (fun text -> Surface.compile text) src)
    cases;
  (* The same conflicts are rejected when the declarations are reversed; the
     later declaration remains the located error. *)
  assert_surface_conflict_rejected ~label:"RULE before FORBID"
    ~needle:"conflicts with RULE" ~later_line:3 ~first_line:2
    (fun text -> Surface.compile text)
    "FACT payment(10).\nRULE ok(X) :- payment(X).\nFORBID blocked.\nTHRESHOLD 1.\n";
  assert_surface_conflict_rejected ~label:"goal before THRESHOLD"
    ~needle:"conflicts with goal threshold" ~later_line:3 ~first_line:2
    (fun text -> Surface.compile text)
    "FACT payment(10).\n:- threshold(1).\nTHRESHOLD 1.\n"

let test_surface_compile_with_context_route_conflict _ =
  assert_surface_conflict_rejected ~label:"compile_with_context FORBID plus RULE"
    ~needle:"conflicts with FORBID" ~later_line:3 ~first_line:2
    (fun text -> Surface.compile_with_context ~context:[] text)
    "FACT payment(10).\nFORBID blocked.\nRULE ok(X) :- payment(X).\nTHRESHOLD 1.\n"

(** {1 S6 regression — compile_with_context on a THRESHOLD-less RULE}

    A [RULE] program without a [THRESHOLD] used to crash
    [compile_with_context] with a raw [Option.get] Match_failure while
    plain [compile] produced a located error. Both entries must reject the
    program with the SAME located error, at the RULE line. *)
let test_surface_compile_with_context_rule_without_threshold _ =
  let src = "FACT payment(10).\nRULE ok(X) :- payment(X).\n" in
  (try
     ignore (Surface.compile_with_context ~context:[] src);
     assert_failure "compile_with_context THRESHOLD-less RULE should reject"
   with
   | Invalid_argument msg ->
       assert_bool "context rule error names the missing THRESHOLD"
         (contains_substr msg "no THRESHOLD statement in program");
       assert_bool "context rule error is located at the RULE line"
         (contains_substr msg "cardalog surface line 2")
   | Match_failure _ ->
       assert_failure "compile_with_context crashed with Match_failure");
  (try ignore (Surface.compile src);
     assert_failure "compile THRESHOLD-less RULE should reject"
   with Invalid_argument msg ->
     assert_bool "plain compile rule error is at the RULE line too"
       (contains_substr msg "cardalog surface line 2"))

(** {1 S4 regression — MODE HOST-FOLD is a parsed pragma, never a comment}

    The teaching host-fold route is selected by an explicit
    [MODE HOST-FOLD.] statement only. Comment text (a copied
    "mode: host-fold" marker) must NOT select it, the default (no MODE)
    stays the general residual route, and conflicting/duplicate/unknown
    MODE directives are located rejections. *)
let test_surface_mode_host_fold_directive _ =
  let residual_mode_of src =
    let out = Surface.compile src in
    assert_bool "MODE compile has no Error diagnostics"
      (not (Diagnostic.has_error out.diagnostics));
    match out.artifacts with
    | Some a -> a.residual_mode
    | None -> assert_failure "MODE compile produced no artifacts"
  in
  (* The directive selects the host-fold stamp. *)
  (match
     residual_mode_of
       "FACT claim_paid(60).\nFACT claim_paid(0).\nMODE HOST-FOLD.\n\
        THRESHOLD 50.\n"
   with
   | Some Backend_artifacts.Host_fold -> ()
   | other ->
       assert_failure
         ("MODE HOST-FOLD did not stamp HOST-FOLD: "
          ^ Printf.sprintf "%s"
              (match other with
               | None -> "no stamp"
               | Some m -> Backend_artifacts.string_of_residual_mode m)));
  (* A comment naming the old marker does NOT select host-fold: the default
     is the general residual route. *)
  (match
     residual_mode_of
       "%% mode: host-fold (a copied comment must not select a lowering)\n\
        FACT claim_paid(60).\nFACT claim_paid(0).\nTHRESHOLD 50.\n"
   with
   | Some Backend_artifacts.Residual -> ()
   | other ->
       assert_failure
         ("comment-sniffed host-fold still active: "
          ^ Printf.sprintf "%s"
              (match other with
               | None -> "no stamp"
               | Some m -> Backend_artifacts.string_of_residual_mode m)));
  (* Conflicts with the other route selectors are located. *)
  assert_surface_conflict_rejected ~label:"MODE plus FORBID"
    ~needle:"conflicts with MODE" ~later_line:3 ~first_line:2
    Surface.compile
    "FACT payment(10).\nMODE HOST-FOLD.\nFORBID blocked.\nTHRESHOLD 5.\n";
  assert_surface_conflict_rejected ~label:"FORBID before MODE"
    ~needle:"conflicts with FORBID" ~later_line:3 ~first_line:2
    Surface.compile
    "FACT payment(10).\nFORBID blocked.\nMODE HOST-FOLD.\nTHRESHOLD 5.\n";
  assert_surface_conflict_rejected ~label:"MODE plus RULE"
    ~needle:"conflicts with MODE" ~later_line:3 ~first_line:2
    Surface.compile
    "FACT payment(10).\nMODE HOST-FOLD.\nRULE ok(X) :- payment(X).\n\
     THRESHOLD 5.\n";
  (* Duplicate MODE and unknown modes are located at their line. *)
  (try
     ignore
       (Surface.compile
          "FACT payment(10).\nMODE HOST-FOLD.\nMODE HOST-FOLD.\nTHRESHOLD 5.\n");
     assert_failure "duplicate MODE should reject"
   with Invalid_argument msg ->
     assert_bool "duplicate MODE is located"
       (contains_substr msg "line 3");
     assert_bool "duplicate MODE is named"
       (contains_substr msg "duplicate MODE directive"));
  (try
     ignore (Surface.compile "FACT payment(10).\nMODE NOPE.\nTHRESHOLD 5.\n");
     assert_failure "unknown MODE should reject"
   with Invalid_argument msg ->
     assert_bool "unknown MODE is located"
       (contains_substr msg "line 2");
     assert_bool "unknown MODE names what it expected"
       (contains_substr msg "MODE: expected HOST-FOLD"));
  (* The context-inject route refuses the pragma: injected facts feed the
     on-chain residual fold, which a host-decided outcome would ignore. *)
  (try
     ignore
       (Surface.compile_with_context ~context:[]
          "FACT payment(10).\nMODE HOST-FOLD.\nTHRESHOLD 5.\n");
     assert_failure "compile_with_context MODE should reject"
   with Invalid_argument msg ->
     assert_bool "context MODE refusal is located"
       (contains_substr msg "line 2");
     assert_bool "context MODE refusal explains why"
       (contains_substr msg "MODE HOST-FOLD is not supported"));
  (* EXPLAIN is honest about the route: a MODE program's note says
     host-fold, and the honesty line names the HOST-decided outcome. *)
  let tree =
    Surface.explain
      "FACT payment(10).\nMODE HOST-FOLD.\nTHRESHOLD 5.\nEXPLAIN payment.\n"
  in
  assert_bool "explain note says host-fold"
    (contains_substr tree "residual-path: host-fold");
  assert_bool "explain honesty names the host-decided outcome"
    (contains_substr tree "HOST folds the sum")

(** {1 S4 routing pin — the old fixture-residual comment marker does not
    reroute}

    The legacy `% mode: fixture` comment (the marker the scanner once used to
    detect FIXTURE-RESIDUAL mode) is inert comment text for ROUTING: a source
    carrying it must take exactly the same route as the same source without
    it, so both compiles produce identical artifacts. Routing is
    parsed-state only — a [MODE] pragma is a parsed statement; comment text
    can never select a lowering (adversarial review S4). This pins the
    all-Cardano policy shape, the one the old contains-sniff could flip from
    the canonical policy route to the scanner. *)
let test_surface_fixture_mode_comment_does_not_reroute _ =
  let source = "tx_signer_count(2,a1,a2,a3).\n:- residual_sc.\n" in
  let bare = Surface.compile source in
  let commented = Surface.compile (source ^ "% mode: fixture\n") in
  (match bare.artifacts, commented.artifacts with
   | Some bare_arts, Some commented_arts ->
       (* Same route → the canonical policy stamp and the exact same artifact
          (identical UPLC, text, fingerprint, source map). *)
       assert_equal ~msg:"comment marker must not change the residual mode"
         bare_arts.residual_mode commented_arts.residual_mode;
       assert_equal ~msg:"comment marker must not change the artifact"
         bare_arts commented_arts;
       assert_equal ~msg:"canonical policy stamp" (Some Backend_artifacts.Residual)
         bare_arts.residual_mode;
       assert_equal "[RESIDUAL-SC]"
         (Backend_artifacts.cli_stamp_of_option bare_arts.residual_mode)
   | _ ->
       assert_failure
         "fixture-mode comment pin: both compiles must produce artifacts")

(** {1 S3/grammar-routing regression — a typed Datalog source gets its own
    error, not the line grammar's}

    [Surface.compile] routes by fall-through; a typed Datalog source used
    to die in the line grammar with "expected ':-' neck". Now the line
    grammar's failure consults the typed grammar: a source the typed
    grammar ACCEPTS gets the no-general-route boundary (naming the routes
    that do compile typed sources), and a source only the typed grammar
    can diagnose gets THAT error, with the line grammar's kept as context. *)
let test_surface_typed_datalog_routing_diagnostics _ =
  (* Fully valid typed Datalog: the boundary is named, at the first
     declaration line. *)
  (try
     ignore
       (Surface.compile
          "pred tx_signatory(payment_key_hash::out) is nondet.\n\
           pred vested(integer::out) is semidet.\n\
           vested(Paid) :- Paid >= 5.\n");
     assert_failure "typed Datalog should not take the line route"
   with Invalid_argument msg ->
     assert_bool "valid typed source reports the typed boundary"
       (contains_substr msg "no general typed Datalog compile route");
     assert_bool "valid typed source names the flagship boundary"
       (contains_substr msg "--flagship");
     assert_bool "valid typed source names the native boundary"
       (contains_substr msg "cardalog compile FILE");
     assert_bool "valid typed boundary is located at line 1"
       (contains_substr msg "cardalog surface line 1"));
  (* Typed Datalog with a typed-grammar error: the TYPED error is primary,
     the line grammar's complaint is kept as context. *)
  (try
     ignore
       (Surface.compile
          "pred tx_signatory(payment_key_hash::out) is nondet.\n\
           pred vested(integer::out) is semidet.\n\
           vested(Paid) :- Paid >== 5.\n");
     assert_failure "broken typed Datalog should reject"
   with Invalid_argument msg ->
     assert_bool "typed source gets the typed grammar's error"
       (contains_substr msg "typed Datalog source");
     (* G6: `=` is a token now, so the typed grammar reports an
        invalid term (still located, still the typed grammar's). *)
     assert_bool "typed error text comes from the typed grammar"
       (contains_substr msg "invalid term");
     assert_bool "typed error is located at the typed failure line"
       (contains_substr msg "cardalog surface line 3");
     assert_bool "line grammar complaint is kept as context"
       (contains_substr msg "also rejected this source"));
  (* A pure line-grammar mistake (no typed shape, typed grammar fails no
     further) keeps the line grammar's own error. *)
  (try ignore (Surface.compile "FACT payment(10)\n");
     assert_failure "line-grammar error should still reject"
   with Invalid_argument msg ->
     assert_bool "line-grammar error stays a line-grammar error"
       (contains_substr msg "cardalog surface line 1");
     assert_bool "no typed misattribution"
       (not (contains_substr msg "typed Datalog")));
  (* [explain] shares the same routing diagnosis. *)
  (try
     ignore
       (Surface.explain
          "pred vested(integer::out) is semidet.\nvested(Paid) :- Paid >= 5.\n");
     assert_failure "typed Datalog should not explain on the line route"
   with Invalid_argument msg ->
     assert_bool "explain names the typed boundary"
       (contains_substr msg "no general typed Datalog compile route"))

(** {1 NEW-1 regression — oversized integer literals are located errors}

    [parse_int_literal] used [int_of_string], which RAISES Failure on
    overflow, so an oversized FACT/THRESHOLD/COLUMN/goal literal crashed
    compile/compile_with_context/explain with a raw Fatal error. The
    parser now reports a located "too large" diagnostic. *)
let test_surface_integer_overflow_is_located _ =
  List.iter
    (fun (label, src, line) ->
      (try
         ignore (Surface.compile src);
         assert_failure (label ^ ": expected rejection")
       with
       | Invalid_argument msg ->
           assert_bool (label ^ ": oversized literal is named")
             (contains_substr msg "too large");
           assert_bool (label ^ ": diagnostic is located")
             (contains_substr msg ("cardalog surface line " ^ string_of_int line))
       | Failure m ->
           assert_failure
             (label ^ ": raw Failure escaped: " ^ m));
      (try
         ignore (Surface.compile_with_context ~context:[] src);
         assert_failure (label ^ ": context route expected rejection")
       with
       | Invalid_argument msg ->
           assert_bool (label ^ ": context route rejects located")
             (contains_substr msg "too large")
       | Failure m ->
           assert_failure (label ^ ": context route raw Failure: " ^ m)))
    [
      ("oversized FACT",
       "FACT payment(999999999999999999999999999999).\nTHRESHOLD 50.\n", 1);
      ("oversized THRESHOLD",
       "FACT payment(10).\nTHRESHOLD 999999999999999999999999999999.\n", 2);
      ("oversized COLUMN",
       "FACT payment(10).\nCOLUMN 999999999999999999999999999999.\n\
        THRESHOLD 5.\n",
       2);
      ("oversized goal threshold",
       "FACT payment(10).\n:- threshold(999999999999999999999999999999).\n", 2);
    ];
  (* Sanity: the same sources reject through the CLI entry without a
     Fatal error (compile_with_context covered above; explain shares
     the parse). A normal negative literal still parses (COLUMN guards
     it separately). DEF-K-03 (defect packet 2026-09-27) tightened
     THRESHOLD: a negative threshold is trivially true on-chain and is
     now refused at parse time like COLUMN, where it used to be accepted
     by design. *)
  (match Surface.parse "THRESHOLD -5.\n" with
  | Ok _ ->
    assert_failure "negative THRESHOLD must be refused (DEF-K-03)"
  | Error error ->
    assert_bool "negative THRESHOLD refusal names non-negative"
      (contains_substr
         (String.lowercase_ascii (Surface.parse_error_message error))
         "non-negative"))


(** {1 W9 — surface residual NAF stand-in (FORBID directive)} *)

(** W9 example: allow sum 10+20=30 ≥ 25 AND forbid bag empty → accept. *)
let w9_example_src () : string =
  "FACT payment(10).\nFACT payment(20).\nTHRESHOLD 25.\nFORBID forbidden.\n"

(** Assert the surface NAF builtins (allow fold + forbid null check) appear
    in the UPLC text. *)
let surface_assert_naf_builtins ~(label : string) (uplc : string) =
  let u = String.lowercase_ascii uplc in
  List.iter
    (fun b ->
      assert_bool
        (Printf.sprintf "surface NAF %s: %s in UPLC" label b)
        (contains_substr u b))
    [ "mkcons"; "idata"; "mknildata"; "addinteger";
      "lessthanequalsinteger"; "nulllist" ]

(** FORBID parses to its statement form (keyword + identifier). *)
let test_surface_naf_parse_forbid _ =
  let prog =
    match Surface.parse "FACT payment(10).\nFORBID forbidden.\nTHRESHOLD 5.\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match prog with
   | [ Fact { pred = "payment"; args = [ 10 ]; _ };
       Forbid { name = "forbidden"; _ };
       Threshold { value = 5; _ } ] ->
     ()
   | _ ->
     assert_failure
       ("surface NAF parse shape wrong: "
        ^ String.concat "; " (List.map Surface.stmt_to_string prog)))

(** FORBID with a non-identifier is a located, loud parse error. *)
let test_surface_naf_parse_forbid_error _ =
  let prog = Surface.parse "FORBID 123bad.\n" in
  (match prog with
   | Ok _ -> assert_failure "FORBID 123bad should be a parse error"
   | Error e ->
     let msg = Surface.parse_error_message e in
     assert_bool "FORBID error mentions line" (contains_substr msg "line 1");
     assert_bool "FORBID error mentions FORBID" (contains_substr msg "FORBID"))

(** resolve_naf requires THRESHOLD, an allow predicate, and FORBID. *)
let test_surface_naf_resolve_missing _ =
  (* Missing FORBID → error. *)
  let no_forbid =
    match Surface.parse "FACT payment(10).\nTHRESHOLD 5.\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match Surface.resolve_naf no_forbid with
   | Ok _ -> assert_failure "resolve_naf without FORBID should error"
   | Error e ->
     assert_bool "resolve_naf missing FORBID message"
       (contains_substr (Surface.parse_error_message e) "FORBID"));
  (* Missing THRESHOLD → error. *)
  let no_thr =
    match Surface.parse "FACT payment(10).\nFORBID forbidden.\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match Surface.resolve_naf no_thr with
   | Ok _ -> assert_failure "resolve_naf without THRESHOLD should error"
   | Error e ->
     assert_bool "resolve_naf missing THRESHOLD message"
       (contains_substr (Surface.parse_error_message e) "THRESHOLD"));
  (* Missing allow predicate → error. *)
  let no_allow =
    match Surface.parse "THRESHOLD 5.\nFORBID forbidden.\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match Surface.resolve_naf no_allow with
   | Ok _ -> assert_failure "resolve_naf without allow pred should error"
   | Error e ->
     assert_bool "resolve_naf missing allow message"
       (contains_substr (Surface.parse_error_message e) "allow predicate"))

(** resolve_naf picks defaults (allow = first FACT, col = 0, forbid-col = 0)
    and the FORBID directive override. *)
let test_surface_naf_resolve_defaults _ =
  let prog =
    match Surface.parse (w9_example_src ()) with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match Surface.resolve_naf prog with
   | Error e -> assert_failure (Surface.parse_error_message e)
   | Ok p ->
     assert_equal ~msg:"naf allow pred" ~printer:(fun s -> s) "payment"
       p.Surface.naf_pred;
     assert_equal ~msg:"naf allow col" ~printer:string_of_int 0 p.Surface.naf_col;
     assert_equal ~msg:"naf threshold" ~printer:string_of_int 25
       p.Surface.naf_threshold;
     assert_equal ~msg:"naf forbid pred" ~printer:(fun s -> s) "forbidden"
       p.Surface.naf_forbid;
     assert_equal ~msg:"naf forbid col" ~printer:string_of_int 0
       p.Surface.naf_forbid_col)

(** Full NAF surface path: Surface.compile (auto-route via FORBID) →
    artifacts → Eval_reference. Accept: allow sum 30 ≥ 25 AND forbid bag
    empty → unit. The residual carries BOTH the allow fold builtins AND
    the forbid build + [nullList]. *)
let test_surface_naf_accept _ =
  let out = Surface.compile ~name:"CardaLog-surface-naf-ok" (w9_example_src ()) in
  (match out.artifacts with
   | None ->
    let diags =
      String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
    in
    assert_failure ("surface naf ok artifacts: " ^ diags)
   | Some a ->
    assert_bool "surface naf ok uplc nonempty" (String.length a.uplc_text > 0);
    surface_assert_naf_builtins ~label:"accept" a.uplc_text;
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "surface naf ok Eval_reference unit; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_unit_success ev));
  assert_bool "surface naf ok no Error"
    (not (Diagnostic.has_error out.diagnostics))

(** Surface NAF reject: a non-empty forbid bag (one FACT forbidden(7).)
    drives the on-chain [nullList] to false → error, even though the allow
    sum passes. *)
let test_surface_naf_reject_forbid _ =
  let src =
    "FACT payment(10).\nFACT payment(20).\nTHRESHOLD 25.\n\
     FORBID forbidden.\nFACT forbidden(7).\n"
  in
  let out = Surface.compile ~name:"CardaLog-surface-naf-forbid-bad" src in
  (match out.artifacts with
   | None -> assert_failure "surface naf forbid-bad still produces UPLC"
   | Some a ->
    assert_bool "surface naf forbid-bad uplc" (String.length a.uplc_text > 0);
    surface_assert_naf_builtins ~label:"reject-forbid" a.uplc_text;
    assert_bool "surface naf forbid-bad carries an error term"
      (contains_substr (String.lowercase_ascii a.uplc_text) "error");
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "surface naf forbid-bad Eval_reference Failure; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_failure ev));
  assert_bool "surface naf forbid-bad no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** Surface NAF anti-theater: SAME allow facts + threshold, but one program
    has an empty forbid bag (accept) and one a non-empty forbid bag
    (reject). The auto-routed [Surface.compile] outcome must track the
    forbid bag contents. *)
let test_surface_naf_two_forbid _ =
  let out_empty =
    Surface.compile ~name:"CardaLog-surface-naf-fe" (w9_example_src ())
  in
  let src_nonempty =
    "FACT payment(10).\nFACT payment(20).\nTHRESHOLD 25.\n\
     FORBID forbidden.\nFACT forbidden(99).\n"
  in
  let out_nonempty =
    Surface.compile ~name:"CardaLog-surface-naf-fn" src_nonempty
  in
  (match out_empty.artifacts with
   | None -> assert_failure "surface naf forbid-empty artifacts None"
   | Some a ->
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "surface naf forbid-empty unit; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_unit_success ev));
  (match out_nonempty.artifacts with
   | None -> assert_failure "surface naf forbid-nonempty artifacts None"
   | Some a ->
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "surface naf forbid-nonempty Failure; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_failure ev))

(** {1 W10 — minimal RULE surface → finite host resolve → residual} *)

(** WO surface RULE residual example (W10):

    FACT payment(5). FACT payment(15). RULE ok(X) :- payment(X). THRESHOLD 10.

    Host derives [ok(X)] for X in {5, 15} via the finite RelCore join, then
    sums the DERIVED [ok] amounts (5 + 15 = 20 ≥ 10) → accept, decided by
    the on-chain fold over the projected head column. *)
let w10_example_src () : string =
  "FACT payment(5).\nFACT payment(15).\nRULE ok(X) :- payment(X).\nTHRESHOLD 10.\n"

(** Assert the W6 residual fold builtins (the W10 rule path reuses the SAME
    frozen W6 fold over the DERIVED head column) appear in the UPLC text. *)
let surface_assert_rule_builtins ~(label : string) (uplc : string) =
  let u = String.lowercase_ascii uplc in
  List.iter
    (fun b ->
      assert_bool
        (Printf.sprintf "surface RULE %s: %s in UPLC" label b)
        (contains_substr u b))
    [ "mkcons"; "idata"; "mknildata"; "headlist"; "taillist"; "unidata";
      "addinteger"; "lessthanequalsinteger" ]

(** RULE parses to its statement form (head/body pred + vars). *)
let test_surface_rule_parse _ =
  let prog =
    match Surface.parse (w10_example_src ()) with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match prog with
   | [ Fact { pred = "payment"; args = [ 5 ]; _ };
       Fact { pred = "payment"; args = [ 15 ]; _ };
       Rule { head = "ok"; body_pred = "payment"; head_var = "X";
              body_var = "X"; _ };
       Threshold { value = 10; _ } ] ->
     ()
   | _ ->
     assert_failure
       ("surface RULE parse shape wrong: "
        ^ String.concat "; " (List.map Surface.stmt_to_string prog)))

(** RULE with distinct head/body variable names parses (the body binds its
    var; whether the head var is bound is a [Relcore.check_mode] concern, not
    a parser concern). *)
let test_surface_rule_parse_distinct_vars _ =
  let prog =
    match Surface.parse "RULE ok(Y) :- payment(X).\nTHRESHOLD 5.\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match prog with
   | [ Rule { head = "ok"; body_pred = "payment"; head_var = "Y";
              body_var = "X"; _ };
       Threshold { value = 5; _ } ] ->
     ()
   | _ ->
     assert_failure
       ("surface RULE distinct-vars shape wrong: "
        ^ String.concat "; " (List.map Surface.stmt_to_string prog)))

(** RULE parse errors are located and loud. *)
let test_surface_rule_parse_errors _ =
  (* Missing ':-' neck. *)
  let e1 = Surface.parse "RULE ok(X).\n" in
  (match e1 with
   | Ok _ -> assert_failure "RULE without ':-' should error"
   | Error e ->
     let msg = Surface.parse_error_message e in
     assert_bool "RULE neck error mentions line" (contains_substr msg "line 1");
     assert_bool "RULE neck error mentions ':-'" (contains_substr msg ":-"));
  (* Lone ':' instead of ':-'. *)
  (match Surface.parse "RULE ok(X) : payment(X).\n" with
   | Ok _ -> assert_failure "RULE lone ':' should error"
   | Error e ->
     assert_bool "RULE lone-colon error mentions ':'"
       (contains_substr (Surface.parse_error_message e) ":"));
  (* Missing '(' in head. *)
  (match Surface.parse "RULE okX :- payment(X).\n" with
   | Ok _ -> assert_failure "RULE head missing '(' should error"
   | Error e ->
     assert_bool "RULE head-paren error mentions '('"
       (contains_substr (Surface.parse_error_message e) "("));
  (* Bad predicate name in body. *)
  (match Surface.parse "RULE ok(X) :- 1bad(X).\n" with
   | Ok _ -> assert_failure "RULE bad body pred should error"
   | Error e ->
     assert_bool "RULE bad-pred error line 1"
       (contains_substr (Surface.parse_error_message e) "line 1"))

(** resolve_rule requires a THRESHOLD and a RULE. *)
let test_surface_rule_resolve_missing _ =
  (* Missing RULE → error. *)
  let no_rule =
    match Surface.parse "FACT payment(5).\nTHRESHOLD 5.\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match Surface.resolve_rule no_rule with
   | Ok _ -> assert_failure "resolve_rule without RULE should error"
   | Error e ->
     assert_bool "resolve_rule missing RULE message"
       (contains_substr (Surface.parse_error_message e) "RULE"));
  (* Missing THRESHOLD → error. *)
  let no_thr =
    match Surface.parse "FACT payment(5).\nRULE ok(X) :- payment(X).\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match Surface.resolve_rule no_thr with
   | Ok _ -> assert_failure "resolve_rule without THRESHOLD should error"
   | Error e ->
     assert_bool "resolve_rule missing THRESHOLD message"
       (contains_substr (Surface.parse_error_message e) "THRESHOLD"))

(** resolve_rule picks defaults (sum pred = rule HEAD, col = 0) and the
    derived head relation is populated by the finite join (2 atoms from
    payment(5), payment(15)). *)
let test_surface_rule_resolve_defaults _ =
  let prog =
    match Surface.parse (w10_example_src ()) with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match Surface.resolve_rule prog with
   | Error e -> assert_failure (Surface.parse_error_message e)
   | Ok p ->
     assert_equal ~msg:"rule sum pred = head" ~printer:(fun s -> s) "ok"
       p.Surface.pred;
     assert_equal ~msg:"rule col default" ~printer:string_of_int 0 p.Surface.col;
     assert_equal ~msg:"rule threshold" ~printer:string_of_int 10
       p.Surface.threshold;
     (* The derived [ok] relation has 2 atoms (X=5 and X=15) after the
        finite host join. *)
     assert_equal ~msg:"derived ok atoms" ~printer:string_of_int 2
       (List.length (Relcore.pred_atoms p.Surface.base "ok")))

(** Full W10 rule path: Surface.compile (auto-route via RULE) → artifacts →
    Eval_reference. Accept: derived ok amounts 5+15=20 ≥ 10 → unit. The
    residual carries the W6 fold builtins over the DERIVED head column. *)
let test_surface_rule_accept _ =
  let out = Surface.compile ~name:"CardaLog-surface-rule-ok" (w10_example_src ())
  in
  (match out.artifacts with
   | None ->
    let diags =
      String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
    in
    assert_failure ("surface rule ok artifacts: " ^ diags)
   | Some a ->
    assert_bool "surface rule ok uplc nonempty" (String.length a.uplc_text > 0);
    surface_assert_rule_builtins ~label:"accept" a.uplc_text;
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "surface rule ok Eval_reference unit; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_unit_success ev));
  assert_bool "surface rule ok no Error"
    (not (Diagnostic.has_error out.diagnostics))

(** W10 reject: same rule derivation (derived ok amounts 5+15=20) but a
    higher THRESHOLD (100) → the on-chain fold decides reject (20 < 100).
    Anti-theater: the fold builtins still appear on the reject path. *)
let test_surface_rule_reject _ =
  let src =
    "FACT payment(5).\nFACT payment(15).\nRULE ok(X) :- payment(X).\n\
     THRESHOLD 100.\n"
  in
  let out = Surface.compile ~name:"CardaLog-surface-rule-bad" src in
  (match out.artifacts with
   | None -> assert_failure "surface rule reject still produces UPLC"
   | Some a ->
    assert_bool "surface rule reject uplc nonempty"
      (String.length a.uplc_text > 0);
    surface_assert_rule_builtins ~label:"reject" a.uplc_text;
    assert_bool "surface rule reject carries an error term"
      (contains_substr (String.lowercase_ascii a.uplc_text) "error");
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "surface rule reject Eval_reference Failure; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_failure ev));
  assert_bool "surface rule reject no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** W10 anti-theater: SAME [RULE ok(X) :- payment(X)] derivation, but the
    BODY facts differ so the derived [ok] amounts differ. The on-chain fold
    outcome must track the derived head column via the finite host join:
    body {5,15} → derived sum 20 ≥ 10 accept; body {5} → derived sum 5 < 10
    reject. Both share builtins + [lessThanEqualsInteger]. *)
let test_surface_rule_two_bodies _ =
  let out_accept =
    Surface.compile ~name:"CardaLog-surface-rule-2body-ok"
      (w10_example_src ())
  in
  let src_one = "FACT payment(5).\nRULE ok(X) :- payment(X).\nTHRESHOLD 10.\n" in
  let out_reject =
    Surface.compile ~name:"CardaLog-surface-rule-2body-bad" src_one
  in
  (match out_accept.artifacts with
   | None -> assert_failure "surface rule 2body-ok artifacts None"
   | Some a ->
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "surface rule 2body-ok unit; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_unit_success ev));
  (match out_reject.artifacts with
   | None -> assert_failure "surface rule 2body-bad artifacts None"
   | Some a ->
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "surface rule 2body-bad Failure; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_failure ev))

(** W10 AUDIT-honesty: there is NO multi-stratum UPLC engine. The rule is
    resolved HOST-SIDE by the finite RelCore join ([saturate]/[derive_rule]
    over a finite extensional relation), and the residual is the SAME plain
    W6 fold — it carries the list/int builtins but NO rule engine, NO
    choicepoint/search machinery. Assert the residual is structurally a W6
    fold (not a relational interpreter): it lacks on-chain recursion and
    carries the same builtins as a plain sum-threshold. *)
let test_surface_rule_audit_no_engine _ =
  let out = Surface.compile ~name:"CardaLog-surface-rule-audit"
      (w10_example_src ())
  in
  (match out.artifacts with
   | None -> assert_failure "surface rule audit artifacts None"
   | Some a ->
    let u = String.lowercase_ascii a.uplc_text in
    (* The residual carries the W6 scalar fold builtins (over the DERIVED
       head column). *)
    surface_assert_rule_builtins ~label:"audit" a.uplc_text;
    (* AUDIT-honesty: there is no recursive/relational engine on-chain. The
       walk is UNROLLED (no self-application), and there is no multi-stratum
       scheduler machinery. We assert the absence of the host-side join
       builtins — there is nothing to recurse/search with on-chain. *)
    assert_bool "audit: no on-chain relational engine marker"
      (not (contains_substr u "saturate"));
    assert_bool "audit: no choicepoint/deriver marker"
      (not (contains_substr u "derive_rule")));
  assert_bool "surface rule audit no Error"
    (not (Diagnostic.has_error out.diagnostics))

(** {1 W11 — minimal EXPLAIN planner surface (host explain tree + residual note)} *)

(** [EXPLAIN <pred>.] parses to its statement form. *)
let test_surface_explain_parse _ =
  let prog =
    match
      Surface.parse "FACT payment(10).\nFACT payment(20).\nTHRESHOLD 25.\n\
                     EXPLAIN payment.\n"
    with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (* The EXPLAIN statement is the last one (line 4). *)
  (match List.rev prog with
   | Surface.Explain { pred = "payment"; line = 4 } :: _ -> ()
   | _ ->
     assert_failure
       ("surface EXPLAIN parse shape wrong: "
        ^ String.concat "; " (List.map Surface.stmt_to_string prog)));
  (* stmt_to_string renders the canonical one-line form. *)
  assert_bool "EXPLAIN stmt_to_string"
    (contains_substr (Surface.stmt_to_string (List.hd (List.rev prog)))
       "EXPLAIN payment")

(** [EXPLAIN] requires a single identifier predicate; non-idents error. *)
let test_surface_explain_parse_errors _ =
  (* Missing predicate (empty). *)
  (match Surface.parse "EXPLAIN .\n" with
   | Ok _ -> assert_failure "EXPLAIN with empty pred should error"
   | Error e ->
    assert_bool "EXPLAIN empty-pred line 1"
      (contains_substr (Surface.parse_error_message e) "line 1");
    assert_bool "EXPLAIN empty-pred mentions identifier"
      (contains_substr e.Surface.msg "identifier"));
  (* Non-identifier predicate (starts with a digit). *)
  (match Surface.parse "EXPLAIN 1bad.\n" with
   | Ok _ -> assert_failure "EXPLAIN non-ident pred should error"
   | Error e ->
    assert_bool "EXPLAIN non-ident line 1"
      (contains_substr (Surface.parse_error_message e) "line 1"));
  (* EXPLAIN is on the right line (error on line 2). *)
  (match Surface.parse "FACT payment(10).\nEXPLAIN 1bad.\n" with
   | Ok _ -> assert_failure "EXPLAIN non-ident (line 2) should error"
   | Error e ->
    assert_bool "EXPLAIN non-ident line 2"
      (contains_substr (Surface.parse_error_message e) "line 2"))

(** [EXPLAIN] produces a non-empty host explain tree: the goal atom line, an
    ACCEPT/REJECT decision, a witness line, and a residual-path note. *)
let test_surface_explain_tree _ =
  (* Sum 30 ≥ 25 → ACCEPT. The explain tree should name the goal, record
     ACCEPT, and point at the sum-threshold residual path. *)
  let tree =
    Surface.explain
      "FACT payment(10).\nFACT payment(20).\nTHRESHOLD 25.\nEXPLAIN payment.\n"
  in
  assert_bool "explain tree non-empty" (String.length tree > 0);
  assert_bool "explain names goal payment"
    (contains_substr tree "payment");
  assert_bool "explain records ACCEPT" (contains_substr tree "ACCEPT");
  assert_bool "explain has residual-path note"
    (contains_substr tree "residual-path:");
  assert_bool "explain points at sum-threshold path"
    (contains_substr tree "sum-threshold")

(** [EXPLAIN] on a relation with NO atoms (closed-world: the predicate is
    unknown / empty) → the explain tree records REJECT (goal membership fails),
    still with the residual-path note. Note: the explain tree describes goal
    MEMBERSHIP, NOT the sum-threshold outcome — the sum decision is a residual
    (on-chain) concern named by the residual-path note. *)
let test_surface_explain_reject _ =
  (* EXPLAIN a predicate with no FACTs: the relation is empty → membership
     REJECT. (A relation that DOES have atoms shows ACCEPT per atom — see
     [test_surface_explain_tree].) *)
  let tree =
    Surface.explain "THRESHOLD 5.\nEXPLAIN nope.\n"
  in
  assert_bool "explain reject non-empty" (String.length tree > 0);
  assert_bool "explain reject records REJECT"
    (contains_substr tree "REJECT");
  assert_bool "explain reject has residual-path note"
    (contains_substr tree "residual-path:")

(** [EXPLAIN] with a [FORBID] directive points at the NAF stand-in residual
    path; with a [RULE] directive it points at the rule-head path (and the
    derived head relation is explained via the finite host join). *)
let test_surface_explain_residual_paths _ =
  (* FORBID present → NAF stand-in residual path. *)
  let tree_naf =
    Surface.explain
      "FACT payment(10).\nFORBID forbidden.\nTHRESHOLD 5.\nEXPLAIN payment.\n"
  in
  assert_bool "explain naf path" (contains_substr tree_naf "naf-stand-in");
  (* RULE present → rule-head residual path; the derived [ok] relation is
     populated host-side (2 atoms from payment(5), payment(15)) and explained. *)
  let tree_rule =
    Surface.explain
      "FACT payment(5).\nFACT payment(15).\nRULE ok(X) :- payment(X).\n\
       THRESHOLD 10.\nEXPLAIN ok.\n"
  in
  assert_bool "explain rule-head path"
    (contains_substr tree_rule "rule-head");
  assert_bool "explain rule names derived goal ok"
    (contains_substr tree_rule "ok(")

(** [EXPLAIN] requires an EXPLAIN directive (no directive → loud error), and
    raises [Invalid_argument] consistent with [Surface.compile]. *)
let test_surface_explain_missing_directive _ =
  (try
     ignore
       (Surface.explain "FACT payment(10).\nFACT payment(20).\nTHRESHOLD 25.\n");
     assert_failure "Surface.explain should raise without EXPLAIN"
   with Invalid_argument _ -> ());
  (* A parse error inside explain also raises Invalid_argument. *)
  (try
     ignore (Surface.explain "FACT payment(10)\nEXPLAIN payment.\n");
     assert_failure "Surface.explain should raise on parse error"
   with Invalid_argument _ -> ())

let test_surface_compile_duplicate_explain _ =
  assert_surface_compile_rejects ~label:"duplicate EXPLAIN"
    ~needle:"EXPLAIN"
    "FACT payment(10).\nTHRESHOLD 1.\nEXPLAIN payment.\nEXPLAIN payment.\n"

let test_surface_explain_uses_shared_validation _ =
  let assert_explain_rejects ?first_line ~label ~needle ~later_line src =
    try
      ignore (Surface.explain src);
      assert_failure (label ^ ": expected rejection")
    with
    | Invalid_argument msg ->
        assert_bool (label ^ ": error is on the later declaration")
          (contains_substr msg ("line " ^ string_of_int later_line));
        assert_bool (label ^ ": diagnostic contains " ^ needle)
          (contains_substr msg needle);
        (match first_line with
         | None -> ()
         | Some line ->
             assert_bool (label ^ ": identifies the first declaration")
               (contains_substr msg
                  ("first declaration is on line " ^ string_of_int line)))
  in
  assert_explain_rejects ~label:"explain unsupported goal"
    ~needle:"unsupported goal payment" ~later_line:3
    "FACT payment(10).\nTHRESHOLD 1.\n:- payment(10).\nEXPLAIN payment.\n";
  assert_explain_rejects ~label:"explain duplicate THRESHOLD"
    ~needle:"duplicate THRESHOLD" ~later_line:3 ~first_line:2
    "FACT payment(10).\nTHRESHOLD 1.\nTHRESHOLD 1.\nEXPLAIN payment.\n";
  assert_explain_rejects ~label:"explain duplicate RULE"
    ~needle:"duplicate RULE" ~later_line:3 ~first_line:2
    "FACT payment(10).\nRULE ok(X) :- payment(X).\nRULE good(X) :- payment(X).\nTHRESHOLD 1.\nEXPLAIN ok.\n";
  assert_explain_rejects ~label:"explain duplicate EXPLAIN"
    ~needle:"duplicate EXPLAIN" ~later_line:4 ~first_line:3
    "FACT payment(10).\nTHRESHOLD 1.\nEXPLAIN payment.\nEXPLAIN payment.\n";
  assert_explain_rejects ~label:"explain FORBID plus RULE"
    ~needle:"conflicts with FORBID" ~later_line:3 ~first_line:2
    "FACT payment(10).\nFORBID blocked.\nRULE ok(X) :- payment(X).\nTHRESHOLD 1.\nEXPLAIN ok.\n";
  (* EXPLAIN remains an inspection directive and does not conflict with a
     valid compile route. *)
  let tree =
    Surface.explain
      "FACT payment(10).\nFORBID blocked.\nTHRESHOLD 1.\nEXPLAIN payment.\n"
  in
  assert_bool "valid explain with FORBID route remains available"
    (contains_substr tree "residual-path: naf-stand-in")

(** W5-004 — explain documents the FACT/RULE → residual fold mapping WITHOUT
    claiming Prolog / unbounded resolution. Every explain tree carries a
    one-line "finite RelCore; residual fold on-chain" honesty note, on all
    three residual paths (sum-threshold, rule-head, naf-stand-in). The note
    explicitly names the finite engine and the on-chain fold; it must NOT use
    the Prolog vocabulary (no "prolog", no "unbounded resolution"). *)
let test_surface_explain_w5_004_honesty _ =
  (* Plain sum-threshold path. *)
  let tree_sum =
    Surface.explain
      "FACT payment(10).\nFACT payment(20).\nTHRESHOLD 25.\nEXPLAIN payment.\n"
  in
  assert_bool "sum explain: finite RelCore honesty note"
    (contains_substr tree_sum "finite RelCore");
  assert_bool "sum explain: residual fold on-chain note"
    (contains_substr tree_sum "residual fold on-chain");
  (* RULE path: the Horn-rule shape is mapped to the finite fold, not to a
     logic-engine resolution. *)
  let tree_rule =
    Surface.explain
      "FACT payment(5).\nFACT payment(15).\nRULE ok(X) :- payment(X).\n\
       THRESHOLD 10.\nEXPLAIN ok.\n"
  in
  assert_bool "rule explain: finite RelCore honesty note"
    (contains_substr tree_rule "finite RelCore");
  assert_bool "rule explain: residual fold on-chain note"
    (contains_substr tree_rule "residual fold on-chain");
  (* NAF path also carries the honesty note. *)
  let tree_naf =
    Surface.explain
      "FACT payment(10).\nFORBID forbidden.\nTHRESHOLD 5.\nEXPLAIN payment.\n"
  in
  assert_bool "naf explain: finite RelCore honesty note"
    (contains_substr tree_naf "finite RelCore");
  (* Honesty anti-claim: the explain output must NOT use Prolog vocabulary. *)
  let lc_sum = String.lowercase_ascii tree_sum in
  let lc_rule = String.lowercase_ascii tree_rule in
  let lc_naf = String.lowercase_ascii tree_naf in
  assert_bool "sum explain: no prolog claim" (not (contains_substr lc_sum "prolog"));
  assert_bool "rule explain: no prolog claim"
    (not (contains_substr lc_rule "prolog"));
  assert_bool "naf explain: no prolog claim" (not (contains_substr lc_naf "prolog"));
  assert_bool "rule explain: no unbounded resolution claim"
    (not (contains_substr lc_rule "unbounded resolution"))

(** W5-010 — when a FORBID directive is present, explain traces the forbidden
    predicate and the NAF stand-in residual path. The forbid line names the
    forbidden predicate and points at the allow-sum ∧ forbid-bag null path. A
    program WITHOUT a FORBID must NOT emit a forbid line. *)
let test_surface_explain_w5_010_forbid _ =
  (* FORBID present → forbid line names the predicate + NAF path. *)
  let tree =
    Surface.explain
      "FACT payment(10).\nFORBID forbidden.\nTHRESHOLD 5.\nEXPLAIN payment.\n"
  in
  assert_bool "forbid line names the predicate"
    (contains_substr tree "forbid: predicate forbidden");
  assert_bool "forbid line names NAF stand-in"
    (contains_substr tree "naf stand-in");
  assert_bool "forbid line names the null-check path"
    (contains_substr tree "forbid-bag null");
  (* The residual-path label still points at NAF (the two notes agree). *)
  assert_bool "forbid residual-path is naf-stand-in"
    (contains_substr tree "residual-path: naf-stand-in");
  (* A different forbidden predicate name flows through the forbid line. *)
  let tree2 =
    Surface.explain
      "FACT payment(10).\nFORBID blocked.\nTHRESHOLD 5.\nEXPLAIN payment.\n"
  in
  assert_bool "forbid line names the 'blocked' predicate"
    (contains_substr tree2 "forbid: predicate blocked");
  (* WITHOUT a FORBID directive, no forbid line is emitted (sum-threshold). *)
  let tree_noforbid =
    Surface.explain
      "FACT payment(10).\nTHRESHOLD 5.\nEXPLAIN payment.\n"
  in
  assert_bool "no FORBID → no forbid line"
    (not (contains_substr tree_noforbid "forbid:"));
  (* WITHOUT a FORBID directive, no forbid line even on the RULE path. *)
  let tree_rule_noforbid =
    Surface.explain
      "FACT payment(5).\nRULE ok(X) :- payment(X).\nTHRESHOLD 5.\nEXPLAIN ok.\n"
  in
  assert_bool "RULE without FORBID → no forbid line"
    (not (contains_substr tree_rule_noforbid "forbid:"))

(** {1 W10+ — extra RULE negative parse test (missing body after ':-')} *)

(** A [RULE] with an empty body after the [:-] neck errors loudly. The W10
    error suite covers the missing neck / lone ':' / missing '(' / bad pred
    cases; this closes the residual "empty body" gap. *)
let test_surface_rule_parse_empty_body _ =
  (match Surface.parse "RULE ok(X) :- .\n" with
   | Ok _ -> assert_failure "RULE with empty body should error"
   | Error e ->
    assert_bool "RULE empty-body line 1"
      (contains_substr (Surface.parse_error_message e) "line 1");
    assert_bool "RULE empty-body mentions body"
      (contains_substr e.Surface.msg "body"))

(** {1 W6-030 — bare Horn dual-parse (Prolog/Datalog sugar)}

    CardaLog accepts TWO surface shapes for ground facts and Horn rules: the
    keyword form ([FACT payment(5).] / [RULE ok(X) :- payment(X).]) and the
    bare Prolog/Datalog form ([payment(5).] / [ok(X) :- payment(X).]). Both
    lower to the SAME [stmt] variants ([Fact]/[Rule]) so [resolve] and
    [compile] are unchanged — the bare form is pure syntactic sugar. A leading
    [:- pred(args).] goal directive is also parsed (partial surface). These
    tests pin the dual-parse: bare forms parse to the same [stmt] shapes,
    keyword forms still parse, and bare + keyword mix in one program. *)

(** A bare fact [payment(5).] parses to the SAME [Fact] variant as
    [FACT payment(5).] — pure syntactic sugar. *)
let test_surface_bare_fact_parses_as_fact _ =
  let prog =
    match Surface.parse "payment(5).\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match prog with
   | [ Fact { pred = "payment"; args = [ 5 ]; line = 1 } ] -> ()
   | _ ->
     assert_failure
       ("surface bare fact shape wrong: "
        ^ String.concat "; " (List.map Surface.stmt_to_string prog)))

(** A bare multi-arg fact [payment(1, 100).] parses to the SAME [Fact]
    variant with the full arg list — dual-parse is not arity-limited. *)
let test_surface_bare_fact_multi_arg _ =
  let prog =
    match Surface.parse "payment(1, 100).\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match prog with
   | [ Fact { pred = "payment"; args = [ 1; 100 ]; _ } ] -> ()
   | _ ->
     assert_failure
       ("surface bare fact multi-arg shape wrong: "
        ^ String.concat "; " (List.map Surface.stmt_to_string prog)))

(** A bare 0-arity fact [foo().] parses to a [Fact] with an empty arg list. *)
let test_surface_bare_fact_zero_arity _ =
  let prog =
    match Surface.parse "foo().\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match prog with
   | [ Fact { pred = "foo"; args = []; _ } ] -> ()
   | _ ->
     assert_failure
       ("surface bare 0-arity shape wrong: "
        ^ String.concat "; " (List.map Surface.stmt_to_string prog)))

(** A bare rule [ok(X) :- payment(X).] parses to the SAME [Rule] variant as
    the [RULE ok(X) :- payment(X).] keyword form. *)
let test_surface_bare_rule_parses_as_rule _ =
  let prog =
    match Surface.parse "ok(X) :- payment(X).\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match prog with
   | [ Rule { head = "ok"; body_pred = "payment"; head_var = "X";
              body_var = "X"; line = 1 } ] ->
     ()
   | _ ->
     assert_failure
       ("surface bare rule shape wrong: "
        ^ String.concat "; " (List.map Surface.stmt_to_string prog)))

(** A bare rule with distinct head/body variable names parses (mode/safety
    is a [Relcore.check_mode] concern, not a parser concern). *)
let test_surface_bare_rule_distinct_vars _ =
  let prog =
    match Surface.parse "ok(Y) :- payment(X).\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match prog with
   | [ Rule { head = "ok"; body_pred = "payment"; head_var = "Y";
              body_var = "X"; _ } ] ->
     ()
   | _ ->
     assert_failure
       ("surface bare rule distinct-vars shape wrong: "
        ^ String.concat "; " (List.map Surface.stmt_to_string prog)))

(** Bare + keyword forms coexist in one program and lower through the full
    residual path. This is the W8 example rewritten with bare facts:
    [payment(10).\npayment(20).\nTHRESHOLD 25.] compiles and the on-chain
    fold decides accept (sum 30 ≥ 25). *)
let test_surface_bare_and_keyword_mix_compile _ =
  let src = "payment(10).\npayment(20).\nTHRESHOLD 25.\n" in
  let out = Surface.compile ~name:"CardaLog-surface-bare-mix" src in
  (match out.artifacts with
   | None ->
    let diags =
      String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
    in
    assert_failure ("surface bare-mix artifacts: " ^ diags)
   | Some a ->
    assert_bool "surface bare-mix uplc nonempty" (String.length a.uplc_text > 0);
    surface_assert_residual_builtins ~label:"bare-mix" a.uplc_text;
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "surface bare-mix Eval_reference unit; got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_unit_success ev));
  assert_bool "surface bare-mix no Error"
    (not (Diagnostic.has_error out.diagnostics))

(** A bare rule program (no [RULE] keyword) routes to the W10 rule-head
    residual path and the on-chain fold decides accept over the DERIVED head
    column. Bare facts + bare rule + keyword THRESHOLD. *)
let test_surface_bare_rule_residual_accept _ =
  let src = "payment(5).\npayment(15).\nok(X) :- payment(X).\nTHRESHOLD 10.\n" in
  let prog =
    match Surface.parse src with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (* The bare program classifies as the rule-head residual path. *)
  assert_equal ~msg:"bare rule residual path"
    ~printer:Surface.residual_path_label Surface.RRuleHead
    (Surface.residual_path_of prog);
  let out = Surface.compile ~name:"CardaLog-surface-bare-rule" src in
  (match out.artifacts with
   | None ->
    let diags =
      String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
    in
    assert_failure ("surface bare-rule artifacts: " ^ diags)
   | Some a ->
    assert_bool "surface bare-rule uplc nonempty"
      (String.length a.uplc_text > 0);
    surface_assert_rule_builtins ~label:"bare-rule" a.uplc_text;
    let ev = Eval_reference.evaluate_validator a in
    assert_bool
      (Printf.sprintf "surface bare-rule Eval_reference unit (derived 5+15≥10); got %s"
         (Eval_reference.string_of_outcome ev))
      (Eval_reference.is_unit_success ev));
  assert_bool "surface bare-rule no Error"
    (not (Diagnostic.has_error out.diagnostics))

(** A bare goal directive [:- payment(5).] remains parseable as a [Goal]
    statement, but compilation validation rejects it because it has no
    lowering path. *)
let test_surface_bare_goal_parses _ =
  let prog =
    match Surface.parse ":- payment(5).\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match prog with
   | [ Goal { pred = "payment"; args = [ 5 ]; line = 1 } ] -> ()
   | _ ->
     assert_failure
       ("surface bare goal shape wrong: "
        ^ String.concat "; " (List.map Surface.stmt_to_string prog)))

(** A bare goal with a bad predicate name is a located, loud parse error. *)
let test_surface_bare_goal_parse_error _ =
  (match Surface.parse ":- 1bad(5).\n" with
   | Ok _ -> assert_failure "bare goal with bad pred should error"
   | Error e ->
    assert_bool "bare goal error mentions line"
      (contains_substr (Surface.parse_error_message e) "line 1");
    assert_bool "bare goal error mentions goal"
      (contains_substr e.Surface.msg "goal"))

(** A bare fact with a non-integer argument is a located parse error — the
    bare path reuses [parse_fact], so it inherits the same loud discipline. *)
let test_surface_bare_fact_bad_arg _ =
  (match Surface.parse "payment(abc).\n" with
  | Ok _ -> assert_failure "bare fact with non-int arg should error"
  | Error e ->
    assert_bool "bare fact error mentions integer"
      (contains_substr e.Surface.msg "integer"))

(** {1 W6-031 — goal directive `:-` drives the residual sum-threshold path}

    Wave 6 only PARSED goals ([test_surface_bare_goal_parses]). W6-031 makes
    a goal directive actually DRIVE residual accept/reject: [:- threshold(N).]
    carries the threshold N and the facts name the relation to sum, so the
    on-chain fold decides the outcome WITHOUT a separate [THRESHOLD]
    directive (the goal IS the threshold). Parse-only was FAIL. *)

(** A [:- threshold(N).] goal parses to [Goal] carrying its threshold arg. *)
let test_surface_goal_threshold_parse _ =
  let prog =
    match Surface.parse ":- threshold(25).\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match prog with
   | [ Goal { pred = "threshold"; args = [ 25 ]; line = 1 } ] -> ()
   | _ ->
     assert_failure
       ("surface goal-threshold parse shape wrong: "
        ^ String.concat "; " (List.map Surface.stmt_to_string prog)))

(** A [threshold] goal with the wrong arity (0 or 2+ args) is parsed but does
    NOT drive the goal-threshold path ([has_goal_threshold] is false). *)
let test_surface_goal_threshold_wrong_arity_not_drive _ =
  let assert_not_drive src =
    match Surface.parse src with
    | Ok prog ->
      assert_bool
        (Printf.sprintf "goal-threshold: wrong-arity goal should not drive: %s"
           src)
        (not (Surface.has_goal_threshold prog))
    | Error _ ->
      assert_failure
        (Printf.sprintf "goal-threshold: wrong-arity goal should still parse: %s"
           src)
  in
  (* 0-arity and 2-arity are both parsed but neither drives the path. *)
  List.iter assert_not_drive [ ":- threshold().\n"; ":- threshold(1, 2).\n" ];
  (* A non-threshold predicate never drives the goal-threshold path. *)
  assert_not_drive ":- payment_sum(25).\n"

(** A goal-threshold program resolves to a policy with the goal's threshold
    (no separate [THRESHOLD] directive needed) and the first [FACT] predicate. *)
let test_surface_goal_threshold_resolve _ =
  let src = "payment(10).\npayment(20).\n:- threshold(25).\n" in
  let prog =
    match Surface.parse src with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match Surface.resolve_goal_threshold prog with
   | Ok { Surface.pred; col; threshold; threshold_param = _; base } ->
     assert_equal ~msg:"goal-threshold pred=first FACT" ~printer:(fun x -> x)
       "payment" pred;
     assert_equal ~msg:"goal-threshold col default 0" ~printer:string_of_int 0 col;
     assert_equal ~msg:"goal-threshold from goal arg" ~printer:string_of_int 25
       threshold;
     assert_bool "goal-threshold base has 2 facts"
       (List.length (Relcore.pred_atoms base "payment") = 2)
   | Error e -> assert_failure (Surface.parse_error_message e))

(** A program WITHOUT a [:- threshold(N).] goal fails to resolve on the
    goal-threshold path with a located error. *)
let test_surface_goal_threshold_missing _ =
  let prog =
    match Surface.parse "payment(10).\nTHRESHOLD 25.\n" with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  (match Surface.resolve_goal_threshold prog with
   | Ok _ -> assert_failure "goal-threshold resolve should fail without goal"
   | Error e ->
    assert_bool "goal-threshold missing mentions goal"
      (contains_substr e.Surface.msg "goal"))

(** W6-031 goal-drive ACCEPT: facts sum 30 >= threshold 25 (carried by the
    goal) → the on-chain fold decides unit. This is the BE-009 observational
    test: the outcome comes from [Eval_reference] on the residual UPLC, NOT
    from a host boolean, and there is NO separate [THRESHOLD] directive. *)
let test_surface_goal_threshold_accept _ =
  let src = "payment(10).\npayment(20).\n:- threshold(25).\n" in
  let out = Surface.compile ~name:"CardaLog-surface-goal-ok" src in
  assert_bool "goal-threshold accept no Error"
    (not (Diagnostic.has_error out.diagnostics));
  let a =
    match out.artifacts with
    | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("goal-threshold accept artifacts: " ^ diags)
    | Some a -> a
  in
  assert_bool "goal-threshold accept uplc nonempty"
    (String.length a.uplc_text > 0);
  (* Anti-theater: the residual fold builtins decide on-chain. *)
  surface_assert_residual_builtins ~label:"goal-accept" a.uplc_text;
  let ev = Eval_reference.evaluate_validator a in
  assert_bool
    (Printf.sprintf "goal-threshold accept (30>=25) unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** W6-031 goal-drive REJECT: same facts, higher threshold (carried by goal)
    → the on-chain fold fails. Same residual shape (anti-theater: the
    accept/reject distinction is the runtime fold outcome). *)
let test_surface_goal_threshold_reject _ =
  let src = "payment(10).\npayment(20).\n:- threshold(100).\n" in
  let out = Surface.compile ~name:"CardaLog-surface-goal-bad" src in
  assert_bool "goal-threshold reject no Error"
    (not (Diagnostic.has_error out.diagnostics));
  let a =
    match out.artifacts with
    | None -> assert_failure "goal-threshold reject still produces UPLC"
    | Some a -> a
  in
  surface_assert_residual_builtins ~label:"goal-reject" a.uplc_text;
  assert_bool "goal-threshold reject uplc carries an error term"
    (contains_substr (String.lowercase_ascii a.uplc_text) "error");
  let ev = Eval_reference.evaluate_validator a in
  assert_bool
    (Printf.sprintf "goal-threshold reject (30<100) Failure; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** W6-031 goal-drive routes via [residual_path_of] to [RGoalThreshold], and
    [compile] selects the goal-threshold path over the plain W8 path when a
    goal is present (mirrors the auto-routing precedence). *)
let test_surface_goal_threshold_path _ =
  let src = "payment(10).\n:- threshold(5).\n" in
  let prog =
    match Surface.parse src with
    | Ok p -> p
    | Error e -> assert_failure (Surface.parse_error_message e)
  in
  assert_equal ~msg:"goal-threshold residual path" ~printer:Surface.residual_path_label
    Surface.RGoalThreshold (Surface.residual_path_of prog);
  assert_bool "goal-threshold label"
    (String.equal (Surface.residual_path_label Surface.RGoalThreshold)
       "goal-threshold")

(** {1 W6-033 — context-fact inject (host facts before residual)}

    A host may hold finite facts (signer/redeemer/projected outputs) not in
    the `.clog` source. [compile_with_context] INJECTS them into the fact base
    before the residual compile, so the on-chain fold genuinely sums over
    source facts ∪ injected host facts (anti-theater: flipping the injected
    amounts flips the runtime verdict). *)

(** Injecting context facts raises the on-chain sum and flips ACCEPT: source
    facts sum 10 < 25 (reject), but adding an injected context fact of 20
    makes the residual sum 30 >= 25 (accept). The injected fact reaches the
    SAME residual fold. *)
let test_surface_context_inject_drives_accept _ =
  let src = "payment(10).\nTHRESHOLD 25.\n" in
  (* Without inject: sum 10 < 25 → reject. *)
  let out_no_inject = Surface.compile ~name:"CardaLog-ctx-none" src in
  (match out_no_inject.artifacts with
   | Some a ->
     let ev = Eval_reference.evaluate_validator a in
     assert_bool
       (Printf.sprintf "ctx no-inject (10<25) Failure; got %s"
          (Eval_reference.string_of_outcome ev))
       (Eval_reference.is_failure ev)
   | None -> assert_failure "ctx no-inject artifacts None");
  (* With inject: add payment(20) → sum 30 >= 25 → accept. *)
  let cx = [ { Surface.ca_pred = "payment"; ca_args = [ Relcore.TInt 20 ] } ] in
  let out =
    Surface.compile_with_context ~name:"CardaLog-ctx-inject" ~context:cx src
  in
  assert_bool "ctx inject no Error"
    (not (Diagnostic.has_error out.diagnostics));
  let a =
    match out.artifacts with
    | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("ctx inject artifacts: " ^ diags)
    | Some a -> a
  in
  surface_assert_residual_builtins ~label:"ctx-inject" a.uplc_text;
  let ev = Eval_reference.evaluate_validator a in
  assert_bool
    (Printf.sprintf "ctx inject (30>=25) unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** Anti-theater for context inject: the residual fold depends on the
    injected amounts. Injecting 20 accepts (30 >= 25); injecting 5 still
    rejects (10+5=15 < 25). Same residual shape, different runtime outcome. *)
let test_surface_context_inject_anti_theater _ =
  let src = "payment(10).\nTHRESHOLD 25.\n" in
  (* Inject 5 → sum 15 < 25 → reject. *)
  let cx_low = [ { Surface.ca_pred = "payment"; ca_args = [ Relcore.TInt 5 ] } ] in
  let out_low =
    Surface.compile_with_context ~name:"CardaLog-ctx-low" ~context:cx_low src
  in
  (match out_low.artifacts with
   | Some a ->
     let ev = Eval_reference.evaluate_validator a in
     assert_bool
       (Printf.sprintf "ctx inject low (15<25) Failure; got %s"
          (Eval_reference.string_of_outcome ev))
       (Eval_reference.is_failure ev)
   | None -> assert_failure "ctx inject low artifacts None");
  (* Inject 20 → sum 30 >= 25 → accept. *)
  let cx_hi = [ { Surface.ca_pred = "payment"; ca_args = [ Relcore.TInt 20 ] } ] in
  let out_hi =
    Surface.compile_with_context ~name:"CardaLog-ctx-hi" ~context:cx_hi src
  in
  (match out_hi.artifacts with
   | Some a ->
     let ev = Eval_reference.evaluate_validator a in
     assert_bool
       (Printf.sprintf "ctx inject hi (30>=25) unit; got %s"
          (Eval_reference.string_of_outcome ev))
       (Eval_reference.is_unit_success ev)
   | None -> assert_failure "ctx inject hi artifacts None")

(** Context inject dedups with source facts under SET semantics: injecting a
    fact that duplicates a source fact collapses to one tuple, so the residual
    list-walk sees the dedup'd count. payment(10) + inject payment(10) ⇒ one
    10, sum 10 < 25 → reject (the inject did NOT double-count). *)
let test_surface_context_inject_dedup _ =
  let src = "payment(10).\nTHRESHOLD 25.\n" in
  let cx =
    [ { Surface.ca_pred = "payment"; ca_args = [ Relcore.TInt 10 ] (* dup *) } ]
  in
  let out =
    Surface.compile_with_context ~name:"CardaLog-ctx-dedup" ~context:cx src
  in
  (match out.artifacts with
   | Some a ->
     (* sum 10 (dedup'd, not 20) < 25 → reject. *)
     let ev = Eval_reference.evaluate_validator a in
     assert_bool
       (Printf.sprintf "ctx inject dedup (10<25) Failure; got %s"
          (Eval_reference.string_of_outcome ev))
       (Eval_reference.is_failure ev)
   | None -> assert_failure "ctx inject dedup artifacts None")

(** Context inject works with the W6-031 goal-drive path: a [:- threshold(N).]
    goal carries the threshold, and injected facts raise the summed relation. *)
let test_surface_context_inject_goal_drive _ =
  let src = "payment(10).\n:- threshold(25).\n" in
  let cx = [ { Surface.ca_pred = "payment"; ca_args = [ Relcore.TInt 20 ] } ] in
  let out =
    Surface.compile_with_context ~name:"CardaLog-ctx-goal" ~context:cx src
  in
  assert_bool "ctx inject goal-drive no Error"
    (not (Diagnostic.has_error out.diagnostics));
  let a =
    match out.artifacts with
    | None -> assert_failure "ctx inject goal-drive artifacts None"
    | Some a -> a
  in
  (* sum 30 >= 25 → accept, decided by the on-chain fold over source+inject. *)
  let ev = Eval_reference.evaluate_validator a in
  assert_bool
    (Printf.sprintf "ctx inject goal-drive (30>=25) unit; got %s"
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** Context inject works with the W10 RULE path: injected body facts derive
    new head atoms that feed the residual fold. payment(5) + inject payment(15)
    ⇒ derived ok sums 20 >= 10 → accept. *)
let test_surface_context_inject_rule _ =
  let src = "payment(5).\nok(X) :- payment(X).\nTHRESHOLD 10.\n" in
  (* Without inject: derived ok sums 5 < 10 → reject. *)
  let out_no_inject = Surface.compile ~name:"CardaLog-ctx-rule-none" src in
  (match out_no_inject.artifacts with
   | Some a ->
     let ev = Eval_reference.evaluate_validator a in
     assert_bool
       (Printf.sprintf "ctx rule no-inject (5<10) Failure; got %s"
          (Eval_reference.string_of_outcome ev))
       (Eval_reference.is_failure ev)
   | None -> assert_failure "ctx rule no-inject artifacts None");
  (* With inject payment(15): derived ok sums 5+15=20 >= 10 → accept. *)
  let cx = [ { Surface.ca_pred = "payment"; ca_args = [ Relcore.TInt 15 ] } ] in
  let out =
    Surface.compile_with_context ~name:"CardaLog-ctx-rule" ~context:cx src
  in
  (match out.artifacts with
   | Some a ->
     surface_assert_rule_builtins ~label:"ctx-rule" a.uplc_text;
     let ev = Eval_reference.evaluate_validator a in
     assert_bool
       (Printf.sprintf "ctx rule inject (20>=10) unit; got %s"
          (Eval_reference.string_of_outcome ev))
       (Eval_reference.is_unit_success ev)
   | None -> assert_failure "ctx rule inject artifacts None")


(** {1 DEF-021 — examples/cardalog/ compile via the default route}

    Each shipped example under [examples/cardalog/] (top level, not
    [legacy/]) is compiled through [Cardalog_tooling.compile_bounded_auth]
    and asserted to produce UPLC with a trustworthy source map. Lane 94
    r25 (ADDENDUM 12(3)(7)): every shipped example is a locked module, so
    the entry lowers them on the locked route (not residual mode — the
    residual-mode stamp pinned the retired route and goes with it).
    The binary layer is covered by [make examples-cardalog]. *)

let assert_bounded_auth_example ~(label : string) (name : string) =
  let path =
    Filename.concat
      (Filename.concat cardalog_project_root "examples/cardalog")
      (name ^ ".clog")
  in
  match Cardalog_tooling.compile_bounded_auth ~input_file:path with
  | Error message -> assert_failure (Printf.sprintf "%s: %s" label message)
  | Ok artifact ->
      assert_bool (Printf.sprintf "%s: uplc non-empty" label)
        (String.length artifact.uplc_text > 0);
      assert_bool (Printf.sprintf "%s: source map non-empty" label)
        (String.length artifact.source_map > 0);
      (* Lane 94 r25: the locked lowering stamps Some Residual
         (locked_lower.ml:1424); the retired-route None stamp goes with
         the retired route. *)
      assert_equal ~msg:(label ^ ": locked lowering residual stamp")
        (Some Backend_artifacts.Residual) artifact.residual_mode

(** The bounded-auth example is a locked allow-minus-deny module since
    lane 94 r25, so the default compile route produces a locked artifact
    for it like the other shipped examples. *)
let test_example_bounded_auth _ =
  assert_bounded_auth_example ~label:"example-bounded-auth" "bounded_auth"

let test_example_shared_signer _ =
  assert_bounded_auth_example ~label:"example-shared-signer" "shared_signer"

(** Hand-built locked spending contexts shared by the shipped-example
    verdict cells below (mirrors the locked sc-fixture envelope: tag-0
    ScriptContext over a 16-field TxInfo). Fully qualified: [module U]
    is defined further below in this file. *)
let locked_eval_constr tag fields =
  Cabol_uplc.Uplc_ast.Constr (Z.of_int tag, fields)

let locked_eval_b s = Cabol_uplc.Uplc_ast.B (Bytes.of_string s)

let locked_eval_list items = Cabol_uplc.Uplc_ast.DataList items

let locked_eval_txinfo signatories =
  locked_eval_constr 0
    [ locked_eval_list []; locked_eval_list []; locked_eval_list [];
      Cabol_uplc.Uplc_ast.I Z.zero; Cabol_uplc.Uplc_ast.Map [];
      locked_eval_list []; Cabol_uplc.Uplc_ast.Map [];
      locked_eval_constr 0
        [ locked_eval_constr 1 [ Cabol_uplc.Uplc_ast.I Z.zero ];
          locked_eval_constr 1 [] ];
      locked_eval_list (List.map locked_eval_b signatories);
      Cabol_uplc.Uplc_ast.Map []; Cabol_uplc.Uplc_ast.Map [];
      locked_eval_b "synthetic-tx"; Cabol_uplc.Uplc_ast.Map [];
      locked_eval_list []; locked_eval_constr 1 []; locked_eval_constr 1 [] ]

let locked_eval_context signatories =
  locked_eval_constr 0
    [ locked_eval_txinfo signatories;
      Cabol_uplc.Uplc_ast.I Z.zero;
      locked_eval_constr 1
        [ locked_eval_constr 0
            [ locked_eval_b "synthetic-outref"; Cabol_uplc.Uplc_ast.I Z.zero ];
          locked_eval_constr 1 [] ] ]

let locked_eval_arts ~label path source =
  match Locked_lower.compile ~filename:path source with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: locked compile refused: %s: %s" label
           error.Locked_lower.code error.Locked_lower.message)
  | Ok lowered -> (
      match lowered.Locked_lower.outcome.Compile.artifacts with
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts")
      | Some arts -> arts)

(** Lane 94 r25: bounded_auth verdicts on the locked route at the same
    strength the retired route pinned — the allow-listed unblocked key
    (alice) accepts; the blocked key (bob) and the unlisted key
    (mallory) reject. *)
let test_example_bounded_auth_verdicts _ =
  let path =
    Filename.concat cardalog_project_root "examples/cardalog/bounded_auth.clog"
  in
  let source =
    let ic = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () -> really_input_string ic (in_channel_length ic))
  in
  let pad name = name ^ String.make (28 - String.length name) '_' in
  let alice = pad "alice" and bob = pad "bob" and mallory = pad "mallory" in
  let arts = locked_eval_arts ~label:"example-bounded-auth" path source in
  let evaled signatories =
    Eval_reference.evaluate_validator_with_data arts
      (locked_eval_context signatories)
  in
  assert_bool "bounded_auth eval with alice should Accept"
    (Eval_reference.is_unit_success (evaled [ alice ]));
  assert_bool "bounded_auth eval with blocked bob should Reject"
    (Eval_reference.is_failure (evaled [ bob ]));
  assert_bool "bounded_auth eval with unlisted mallory should Reject"
    (Eval_reference.is_failure (evaled [ mallory ]))

let shared_ben_pkh_hex =
  "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let shared_ben_pkh =
  match Cabol_backend.Residual_line_dsl.decode_hex shared_ben_pkh_hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure "shared ben PaymentKeyHash hex is invalid"

let test_example_shared_signer_ben_exact_pkh_binding _ =
  let path =
    Filename.concat cardalog_project_root "examples/cardalog/shared_signer.clog"
  in
  let source =
    let ic = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () -> really_input_string ic (in_channel_length ic))
  in
  assert_bool "shared_signer binds exact ben PaymentKeyHash hex"
    (contains_substr source shared_ben_pkh_hex);
  assert_bool "shared_signer must not use raw atom ben in allow_member"
    (not (contains_substr source "allow_member(ben)"));
  match Cardalog_tooling.compile_bounded_auth ~input_file:path with
  | Error message -> assert_failure message
  | Ok artifact ->
      assert_bool "artifact retains decoded ben hex"
        (contains_substr artifact.uplc_text shared_ben_pkh_hex);
      (* Dynamic verdicts through the locked route: the shipped module
         lowers via Locked_lower and evaluates on hand-built spending
         contexts. The enrolled key accepts; anyone else — including the
         legacy 3-byte teaching atom — rejects. *)
      let constr tag fields = Cabol_uplc.Uplc_ast.Constr (Z.of_int tag, fields) in
      let b s = Cabol_uplc.Uplc_ast.B (Bytes.of_string s) in
      let list items = Cabol_uplc.Uplc_ast.DataList items in
      let txinfo signatories =
        constr 0
          [ list []; list []; list [];
            Cabol_uplc.Uplc_ast.I Z.zero; Cabol_uplc.Uplc_ast.Map [];
            list []; Cabol_uplc.Uplc_ast.Map [];
            constr 0
              [ constr 1 [ Cabol_uplc.Uplc_ast.I Z.zero ]; constr 1 [] ];
            list (List.map b signatories);
            Cabol_uplc.Uplc_ast.Map []; Cabol_uplc.Uplc_ast.Map [];
            b "synthetic-tx"; Cabol_uplc.Uplc_ast.Map []; list [];
            constr 1 []; constr 1 [] ]
      in
      let context signatories =
        constr 0
          [ txinfo signatories;
            Cabol_uplc.Uplc_ast.I Z.zero;
            constr 1
              [ constr 0 [ b "synthetic-outref"; Cabol_uplc.Uplc_ast.I Z.zero ];
                constr 1 [] ] ]
      in
      (match Cabol_cardalog.Locked_lower.compile ~filename:path source with
      | Error error ->
          assert_failure
            (Printf.sprintf "locked compile refused: %s: %s" error.Locked_lower.code
               error.Locked_lower.message)
      | Ok lowered -> (
          match lowered.Locked_lower.outcome.Compile.artifacts with
          | None -> assert_failure "locked lowering produced no artifacts"
          | Some arts ->
              let evaled signatories =
                Eval_reference.evaluate_validator_with_data arts
                  (context signatories)
              in
              assert_bool "shared_signer eval with ben PKH bytes should Accept"
                (Eval_reference.is_unit_success (evaled [ shared_ben_pkh ]));
              assert_bool "shared_signer eval without ben PKH should Reject"
                (Eval_reference.is_failure (evaled [ "mallory" ]));
              assert_bool
                "shared_signer must reject legacy 3-byte teaching atom ben"
                (Eval_reference.is_failure (evaled [ "ben" ]))))

let shared_fc03_a1_hex =
  "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let shared_fc03_a2_hex =
  "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"

let shared_fc03_a3_hex =
  "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"

let test_example_shared_signer_count_exact_pkh_bindings _ =
  let path =
    Filename.concat cardalog_project_root
      "examples/cardalog/shared_signer_count.clog"
  in
  let source =
    let ic = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () -> really_input_string ic (in_channel_length ic))
  in
  assert_bool "shared_signer_count binds frozen a1 PaymentKeyHash"
    (contains_substr source shared_fc03_a1_hex);
  assert_bool "shared_signer_count binds frozen a2 PaymentKeyHash"
    (contains_substr source shared_fc03_a2_hex);
  assert_bool "shared_signer_count binds frozen a3 PaymentKeyHash"
    (contains_substr source shared_fc03_a3_hex);
  assert_bool "shared_signer_count must not use teaching atom a1"
    (not (contains_substr source "authorized_signer(a1)"));
  assert_bool "shared_signer_count must not use teaching atom a2"
    (not (contains_substr source "authorized_signer(a2)"));
  assert_bool "shared_signer_count must not use teaching atom a3"
    (not (contains_substr source "authorized_signer(a3)"));
  match Surface.compile ~name:path source with
  | { Compile.artifacts = None; diagnostics; _ } ->
      assert_failure
        (String.concat "; " (List.map Diagnostic.to_string diagnostics))
  | { Compile.artifacts = Some artifact; _ } ->
      assert_bool "shared_signer_count artifact retains a1 hex"
        (contains_substr artifact.uplc_text shared_fc03_a1_hex);
      assert_bool "shared_signer_count artifact retains a2 hex"
        (contains_substr artifact.uplc_text shared_fc03_a2_hex);
      assert_bool "shared_signer_count artifact retains a3 hex"
        (contains_substr artifact.uplc_text shared_fc03_a3_hex)

(** The shipped shared example checks clean on the locked route through
    the product API (the accept/reject verdicts live in the binding test
    above and the portfolio agreement test). *)
let test_example_shared_signer_eval_accepts_ben _ =
  let path =
    Filename.concat cardalog_project_root "examples/cardalog/shared_signer.clog"
  in
  match Cardalog_tooling.check_route_structured ~input_file:path with
  | Error failure ->
      assert_failure
        (Printf.sprintf "shared_signer check refused: %s" failure.Cardalog_tooling.code)
  | Ok manifest ->
      assert_bool "shared_signer checks on the locked route"
        (contains_substr manifest "locked-surface")


(** [tx_lower_bound(1000)] reaches the shared predicate decoder. *)
let test_tx_lower_bound_closure_tag _ =
  let source = "tx_lower_bound(1000).\n:- residual_sc.\n" in
  let out = Surface.compile source in
  let arts =
    match out.artifacts with
    | Some arts when not (Diagnostic.has_error out.diagnostics) -> arts
    | _ ->
        assert_failure
          ("tx_lower_bound compile: "
          ^ String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics))
  in
  let module U = Cabol_uplc.Uplc_ast in
  let idx = Cabol_common.Plutus_v3.TxInfo.valid_range in
  let set_closure closure = function
    | U.Constr (sc_tag, txinfo :: rest) -> (
        match txinfo with
        | U.Constr (ti_tag, fields) ->
            let fields =
              List.mapi
                (fun i field ->
                  if i <> idx then field
                  else
                    match field with
                    | U.Constr (iv_tag, [ lower; upper ]) -> (
                        match lower with
                        | U.Constr (b_tag, ext :: _) ->
                            U.Constr
                              ( iv_tag,
                                [ U.Constr (b_tag, [ ext; closure ]); upper ]
                              )
                        | _ -> assert_failure "lower bound shape")
                    | _ -> assert_failure "interval shape")
                fields
            in
            U.Constr (sc_tag, U.Constr (ti_tag, fields) :: rest)
        | _ -> assert_failure "txinfo shape")
    | _ -> assert_failure "context shape"
  in
  let ctx ~time ~tag =
    let base =
      Cabol_kernel.Sc_fixture.to_script_context_data ~validity_lower:time
        (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
    in
    set_closure (U.Constr (Z.of_int tag, [])) base
  in
  let eval data = Eval_reference.evaluate_validator_with_data arts data in
  let accept ~msg data =
    assert_bool
      (msg ^ ": " ^ Eval_reference.string_of_outcome (eval data))
      (Eval_reference.is_unit_success (eval data))
  in
  let error_term ~msg data =
    match eval data with
    | Eval_reference.Failure "error term" -> ()
    | other ->
        assert_failure
          (msg ^ ": expected the error term; got "
          ^ Eval_reference.string_of_outcome other)
  in
  accept ~msg:"closed 1000" (ctx ~time:1000 ~tag:1);
  accept ~msg:"open 999" (ctx ~time:999 ~tag:0);
  error_term ~msg:"closed 999" (ctx ~time:999 ~tag:1);
  error_term ~msg:"tag 3" (ctx ~time:1000 ~tag:3);
  let shaped ~time closure =
    let base =
      Cabol_kernel.Sc_fixture.to_script_context_data ~validity_lower:time
        (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
    in
    set_closure closure base
  in
  error_term ~msg:"open Constr 0 [I 5]"
    (shaped ~time:999 (U.Constr (Z.zero, [ U.I (Z.of_int 5) ])));
  error_term ~msg:"closed Constr 1 [I 5]"
    (shaped ~time:1000 (U.Constr (Z.one, [ U.I (Z.of_int 5) ])));
  error_term ~msg:"integer closure" (shaped ~time:1000 (U.I (Z.of_int 0)))

(** W8-001 residual SC wrappers (−/+ BE-009 via FE Residual_sc). *)
let test_w8_001_residual_sc_wrappers _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let sc_ok =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "cust"; "ben" ]
      ~validity_lower:2000
      ~output_addrs:[ ("other", 10); ("ben", 50) ]
      fx
  in
  let sc_bad_sig =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "other" ]
      ~validity_lower:2000
      ~output_addrs:[ ("ben", 50) ]
      fx
  in
  let sc_bad_pay =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~signatories:[ "ben" ]
      ~validity_lower:2000
      ~output_addrs:[ ("ben", 5) ]
      fx
  in
  let out_s, ev_s = Residual_sc.eval_signer_member ~pkh:"ben" sc_ok in
  let _, ev_s_bad = Residual_sc.eval_signer_member ~pkh:"ben" sc_bad_sig in
  let _out_v, ev_v = Residual_sc.eval_validity_lower_ok ~deadline:1000 sc_ok in
  let _out_p, ev_p =
    Residual_sc.eval_value_paid_to_ge ~addr:"ben" ~need:40 sc_ok
  in
  let _, ev_p_bad =
    Residual_sc.eval_value_paid_to_ge ~addr:"ben" ~need:40 sc_bad_pay
  in
  assert_bool "W8-001 signer +" (Residual_sc.is_unit_success ev_s);
  assert_bool "W8-001 signer −" (Residual_sc.is_failure ev_s_bad);
  assert_bool "W8-001 validity +" (Residual_sc.is_unit_success ev_v);
  assert_bool "W8-001 paid +" (Residual_sc.is_unit_success ev_p);
  assert_bool "W8-001 paid −" (Residual_sc.is_failure ev_p_bad);
  assert_bool "W8-001 stamp residual-sc"
    (String.equal (Residual_sc.cli_stamp_of_outcome out_s) "[RESIDUAL-SC]");
  let legs =
    Residual_sc.eval_vault_s3_claim ~beneficiary:"ben" ~deadline:1000
      ~min_payout:40 sc_ok
  in
  assert_bool "W8-002 S3 claim +" (Residual_sc.vault_s3_claim_ok legs);
  let legs_bad =
    Residual_sc.eval_vault_s3_claim ~beneficiary:"ben" ~deadline:1000
      ~min_payout:40 sc_bad_sig
  in
  assert_bool "W8-002 S3 claim −" (not (Residual_sc.vault_s3_claim_ok legs_bad))



(** W8-001: CardaLog tx_signed_by / tx_paid_to surface residual SC. *)
let test_w8_001_surface_source_residual_sc _ =
  let src =
    "tx_signed_by(ben).\ntx_lower_bound(1000).\ntx_paid_to(ben, 40).\n:- residual_sc.\n"
  in
  let out = Surface.compile src in
  match out.artifacts with
  | None -> assert_failure "CLOG residual SC surface compile"
  | Some a ->
      assert_bool "mode Residual"
        (a.residual_mode = Some Backend_artifacts.Residual);
      let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
      let sc_ok =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ "ben" ] ~validity_lower:2000
          ~output_addrs:[ ("ben", 50) ] fx
      in
      let sc_bad =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ "ben" ] ~validity_lower:2000
          ~output_addrs:[ ("ben", 5) ] fx
      in
      let ev_ok = Eval_reference.evaluate_validator_with_data a sc_ok in
      let ev_bad = Eval_reference.evaluate_validator_with_data a sc_bad in
      assert_bool "CLOG surface residual +"
        (Eval_reference.is_unit_success ev_ok);
      assert_bool "CLOG surface residual −"
        (Eval_reference.is_failure ev_bad)

let assert_surface_residual_artifacts ~label
    (out : Compile.compile_outcome) =
  match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "%s: expected artifacts; diags=[%s]" label diags)
  | Some arts ->
      assert_bool (label ^ ": no Error diagnostics")
        (not (Diagnostic.has_error out.diagnostics));
      assert_equal ~msg:(label ^ ": residual mode")
        (Some Backend_artifacts.Residual) arts.residual_mode;
      assert_equal ~msg:(label ^ ": residual stamp") "[RESIDUAL-SC]"
        (Backend_artifacts.cli_stamp_of_option arts.residual_mode);
      arts

let assert_surface_count_error ~label source =
  let out = Surface.compile source in
  assert_bool (label ^ ": no artifacts") (out.artifacts = None);
  assert_bool (label ^ ": Error diagnostic") (Diagnostic.has_error out.diagnostics);
  assert_bool (label ^ ": signer-count diagnostic")
    (List.exists
       (fun d -> contains_substr (String.lowercase_ascii d.Diagnostic.message)
          "tx_signer_count")
       out.diagnostics)

let test_w11_b_surface_signer_count _ =
  let source =
    "tx_signer_count(2,a1,a2,a3).\n:- residual_sc.\n"
  in
  let out = Surface.compile source in
  let arts = assert_surface_residual_artifacts ~label:"W11-B count" out in
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let ctx signatories =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories fx
  in
  let ev_ok =
    Eval_reference.evaluate_validator_with_data arts (ctx [ "a1"; "a2" ])
  in
  let ev_one =
    Eval_reference.evaluate_validator_with_data arts (ctx [ "a1" ])
  in
  let ev_unauthorized =
    Eval_reference.evaluate_validator_with_data arts (ctx [ "a1"; "evil" ])
  in
  assert_bool "W11-B count accepts two authorized"
    (Eval_reference.is_unit_success ev_ok);
  assert_bool "W11-B count rejects one authorized"
    (Eval_reference.is_failure ev_one);
  assert_bool "W11-B count ignores unauthorized signer"
    (Eval_reference.is_failure ev_unauthorized);
  (* Routing is parsed-directive-only (S4): the old `% mode: fixture`
     comment marker must NOT reroute — the commented source takes the same
     canonical policy route and stamp as the bare source above (see also
     the dedicated routing pin [test_surface_fixture_mode_comment_does_
     not_reroute]) — while the parsed [mode(fixture_residual).] directive
     is load-bearing and does select the scanner route. *)
  let comment_out = Surface.compile (source ^ "% mode: fixture\n") in
  (match comment_out.artifacts with
   | None -> assert_failure "W11-B comment-marked count artifacts"
   | Some comment_arts ->
       assert_equal (Some Backend_artifacts.Residual)
         comment_arts.residual_mode;
       assert_equal "[RESIDUAL-SC]"
         (Backend_artifacts.cli_stamp_of_option comment_arts.residual_mode));
  let fixture_out = Surface.compile (source ^ "mode(fixture_residual).\n") in
  match fixture_out.artifacts with
  | None -> assert_failure "W11-B fixture-residual count artifacts"
  | Some fixture_arts ->
      assert_equal (Some Backend_artifacts.Fixture_residual)
        fixture_arts.residual_mode;
      assert_equal "[FIXTURE-RESIDUAL]"
        (Backend_artifacts.cli_stamp_of_option fixture_arts.residual_mode)

let test_w11_b_surface_signer_count_validation _ =
  let goal = "\n:- residual_sc.\n" in
  let invalid_sources =
    [
      ("non-integer threshold", "tx_signer_count(nope,a1,a2,a3).");
      ("zero threshold", "tx_signer_count(0,a1,a2,a3).");
      ("negative threshold", "tx_signer_count(-1,a1,a2,a3).");
      ("threshold greater than M", "tx_signer_count(4,a1,a2,a3).");
      ("no authorized signer", "tx_signer_count(2).");
      ("leading empty CSV position", "tx_signer_count(2,,a2,a3).");
      ("middle empty CSV position", "tx_signer_count(2,a1,,a3).");
      ("trailing empty CSV position", "tx_signer_count(2,a1,a2,).");
      ("duplicate authorized signer", "tx_signer_count(2,a1,a1,a3).");
      ("missing opening parenthesis", "tx_signer_count 2,a1,a2,a3.");
      ("missing closing parenthesis", "tx_signer_count(2,a1,a2,a3.");
      ("extra closing parenthesis", "tx_signer_count(2,a1,a2,a3)).");
      ( "trailing junk",
        "tx_signer_count(2,a1,a2,a3) trailing-junk." );
      ( "nested parentheses",
        "tx_signer_count((2),a1,a2,a3)." );
      ( "multiple count facts",
        "tx_signer_count(2,a1,a2,a3).\ntx_signer_count(1,a1)." );
    ]
  in
  List.iter
    (fun (label, fact) -> assert_surface_count_error ~label (fact ^ goal))
    invalid_sources;
  List.iter
    (fun (label, mixed_fact) ->
      assert_surface_count_error ~label
        (mixed_fact ^ "\ntx_signer_count(2,a1,a2,a3)." ^ goal))
    [
      ("mixed tx_signed_by", "tx_signed_by(a1).");
      ("mixed tx_lower_bound", "tx_lower_bound(1000).");
      ("mixed tx_paid_to", "tx_paid_to(a1,1).");
    ]

let assert_surface_error ~label ?contains source =
  let out = Surface.compile source in
  assert_bool (label ^ ": no artifacts") (out.artifacts = None);
  assert_bool (label ^ ": Error diagnostic") (Diagnostic.has_error out.diagnostics);
  match contains with
  | None -> ()
  | Some needle ->
      assert_bool
        (label ^ ": diagnostic mentions " ^ needle)
        (List.exists
           (fun d ->
             contains_substr (String.lowercase_ascii d.Diagnostic.message)
               (String.lowercase_ascii needle))
           out.diagnostics)

let assert_surface_residual_syntax_error ~label source =
  let out = Surface.compile source in
  assert_bool (label ^ ": no artifacts") (out.artifacts = None);
  assert_bool (label ^ ": Error diagnostic") (Diagnostic.has_error out.diagnostics);
  assert_bool (label ^ ": CLOG-RESIDUAL-SC diagnostic")
    (List.exists
       (fun d -> String.equal d.Diagnostic.code "CLOG-RESIDUAL-SC")
       out.diagnostics)

(* ------------------------------------------------------------------ *)
(* Adversarial review 2026-08-21: the MODE directive selects the stamp
   (S4 — a copied comment no longer flips the artifact class), and an
   always_accept mix is a located refusal instead of an Invalid_argument
   crash (S6).                                                        *)
(* ------------------------------------------------------------------ *)

let test_adv0821_mode_directive_not_comments _ =
  let base = "tx_signed_by(ben).\ntx_lower_bound(1000).\n" in
  let directive = Surface.compile (base ^ "mode(fixture_residual).\n") in
  (match directive.artifacts with
  | None -> assert_failure "adv0821: directive compile artifacts"
  | Some a ->
      assert_equal (Some Backend_artifacts.Fixture_residual) a.residual_mode);
  (* The comment text that used to flip the stamp now compiles as a plain
     Residual — pin the fix. *)
  let comment = Surface.compile (base ^ "% mode: fixture\n% fixture-residual\n") in
  (match comment.artifacts with
  | None -> assert_failure "adv0821: comment-only compile artifacts"
  | Some a ->
      assert_equal (Some Backend_artifacts.Residual) a.residual_mode);
  (* A malformed or duplicated directive is a located error. *)
  assert_surface_residual_syntax_error ~label:"adv0821 malformed MODE"
    (base ^ "mode(nonsense).\n");
  assert_surface_residual_syntax_error ~label:"adv0821 duplicate MODE"
    (base ^ "mode(residual).\nmode(fixture_residual).\n")

let test_adv0821_always_accept_mix_located _ =
  (* always_accept states no condition; mixed with a signer fact this used
     to escape try_compile as a raw Invalid_argument. Now: a located
     CLOG-RESIDUAL-SC refusal. *)
  let out = Surface.compile "always_accept.\ntx_signed_by(ben).\n" in
  assert_bool "adv0821: no artifacts" (out.artifacts = None);
  assert_bool "adv0821: located refusal"
    (List.exists
       (fun d ->
          String.equal d.Diagnostic.code "CLOG-RESIDUAL-SC"
          && contains_substr (String.lowercase_ascii d.Diagnostic.message)
               "always_accept states no condition")
       out.diagnostics)

let test_w11_b_surface_residual_statement_boundaries _ =
  let goal = "\n:- residual_sc.\n" in
  let malformed =
    [
      ("tx_signed_by missing period", "tx_signed_by(ben)\n");
      ("tx_signed_by trailing junk", "tx_signed_by(ben) FACT evil.\n");
      ("tx_lower_bound missing period", "tx_lower_bound(1000)\n");
      ("tx_lower_bound trailing junk", "tx_lower_bound(1000) FACT evil.\n");
      ("tx_paid_to missing period", "tx_paid_to(ben,40)\n");
      ("tx_paid_to trailing junk", "tx_paid_to(ben,40) FACT evil.\n");
    ]
  in
  List.iter
    (fun (label, fact) -> assert_surface_residual_syntax_error ~label (fact ^ goal))
    malformed;
  List.iter
    (fun (label, fact) ->
      assert_surface_residual_syntax_error ~label
        ("tx_signed_by(ben).\n" ^ fact ^ "tx_paid_to(ben,40).\n" ^ goal))
    [
      ("malformed lower bound between valid clauses", "tx_lower_bound(1000) FACT evil.\n");
    ];
  List.iter
    (fun (label, fact) ->
      assert_surface_residual_syntax_error ~label
        ("tx_lower_bound(1000).\n" ^ fact ^ "tx_signed_by(ben).\n" ^ goal))
    [
      ("malformed paid-to between valid clauses", "tx_paid_to(ben,40) FACT evil.\n");
    ]

let test_w11_b_surface_residual_order_integrity _ =
  let residual = "tx_signed_by(ben).\n:- residual_sc.\n" in
  let cases =
    [
      ("FACT before residual", "FACT payment(1).\n" ^ residual);
      ("FACT after residual", residual ^ "FACT payment(1).\n");
      ("RULE before residual", "RULE ok(X) :- payment(X).\n" ^ residual);
      ("RULE after residual", residual ^ "RULE ok(X) :- payment(X).\n");
      ("unknown before residual", "NOT_A_CARDALOG_STATEMENT.\n" ^ residual);
      ("unknown after residual", residual ^ "NOT_A_CARDALOG_STATEMENT.\n");
      ( "explicit goal with FACT",
        "FACT payment(1).\n:- residual_sc.\n" );
    ]
  in
  List.iter
    (fun (label, source) -> assert_surface_error ~label ~contains:"residual" source)
    cases

let test_w11_b_surface_residual_normal_program_unchanged _ =
  let source =
    "FACT payment(10).\nRULE ok(X) :- payment(X).\nTHRESHOLD 5.\n"
  in
  let out = Surface.compile source in
  assert_bool "normal FACT/RULE program has artifacts"
    (Option.is_some out.artifacts);
  assert_bool "normal FACT/RULE program has no Error"
    (not (Diagnostic.has_error out.diagnostics))

let test_w11_b_surface_residual_singleton_duplicates _ =
  let cases =
    [
      ( "duplicate lower bound same, other legs before/after",
        "tx_signed_by(ben).\ntx_lower_bound(1000).\n\
         tx_paid_to(ben,40).\ntx_lower_bound(1000).\n:- residual_sc.\n",
        "duplicate tx_lower_bound" );
      ( "duplicate lower bound differing, other legs before/after",
        "tx_lower_bound(1000).\ntx_signed_by(ben).\n\
         tx_paid_to(ben,40).\ntx_lower_bound(2000).\n:- residual_sc.\n",
        "duplicate tx_lower_bound" );
      ( "duplicate lower bound reversed around other legs",
        "tx_lower_bound(1000).\ntx_lower_bound(2000).\n\
         tx_signed_by(ben).\ntx_paid_to(ben,40).\n:- residual_sc.\n",
        "duplicate tx_lower_bound" );
      ( "duplicate paid-to same, other legs before/after",
        "tx_lower_bound(1000).\ntx_paid_to(ben,40).\n\
         tx_signed_by(ben).\ntx_paid_to(ben,40).\n:- residual_sc.\n",
        "duplicate tx_paid_to" );
      ( "duplicate paid-to differing, other legs before/after",
        "tx_paid_to(ben,40).\ntx_signed_by(ben).\n\
         tx_lower_bound(1000).\ntx_paid_to(ben,50).\n:- residual_sc.\n",
        "duplicate tx_paid_to" );
      ( "duplicate paid-to reversed around other legs",
        "tx_paid_to(ben,40).\ntx_paid_to(ben,50).\n\
         tx_signed_by(ben).\ntx_lower_bound(1000).\n:- residual_sc.\n",
        "duplicate tx_paid_to" );
    ]
  in
  List.iter
    (fun (label, source, needle) ->
      assert_surface_error ~label ~contains:needle source)
    cases

let test_w11_b_surface_signer_count_integrity _ =
  let goal = "\n:- residual_sc.\n" in
  let malformed_quotes =
    [
      ("unmatched opening quote", "tx_signer_count(2,\"a1,a2,a3).");
      ("unmatched closing quote", "tx_signer_count(2,a1\",a2,a3).");
      ("embedded quote", "tx_signer_count(2,a\"1,a2,a3).");
      ("multiple quotes", "tx_signer_count(2,\"a1\"\"b\",a2,a3).");
    ]
  in
  List.iter
    (fun (label, fact) ->
      assert_surface_error ~label ~contains:"malformed" (fact ^ goal))
    malformed_quotes;
  let reserved =
    [
      "OF";
      "FACT";
      "RULE";
      "THRESHOLD";
      "FORBID";
      "PREDICATE";
      "COLUMN";
      "RESIDUAL_SC";
      "tx_signed_by";
      "tx_lower_bound";
      "tx_paid_to";
      "tx_signer_count";
    ]
  in
  List.iter
    (fun token ->
      List.iter
        (fun (label, signer) ->
          assert_surface_error ~label ~contains:"reserved"
            ("tx_signer_count(2," ^ signer ^ ",a2,a3)." ^ goal))
        [
          (token ^ " bare", token);
          (token ^ " quoted", "\"" ^ token ^ "\"");
        ])
    reserved;
  List.iter
    (fun operator ->
      assert_surface_error ~label:("operator " ^ operator) ~contains:"operator"
        ("tx_signer_count(2," ^ operator ^ ",a2,a3)." ^ goal))
    [ "="; "<>"; "<"; ">"; "<="; ">=" ];
  assert_surface_error ~label:"structural goal spelling" ~contains:"structural"
    ("tx_signer_count(2,:-,a2,a3)." ^ goal);
  assert_surface_error ~label:"quoted structural goal spelling"
    ~contains:"structural"
    ("tx_signer_count(2,\":-\",a2,a3)." ^ goal);
  assert_surface_error ~label:"quoted signer duplicate" ~contains:"duplicates"
    ("tx_signer_count(2,\"a1\",a1,a3)." ^ goal);
  let valid =
    Surface.compile
      "tx_signer_count(2,\"alice signer\",bob).\n:- residual_sc.\n"
  in
  assert_bool "balanced quoted ordinary signer compiles"
    (Option.is_some valid.artifacts);
  assert_bool "balanced quoted ordinary signer has no Error"
    (not (Diagnostic.has_error valid.diagnostics))

let test_w11_b_surface_signer_count_requires_goal _ =
  (* [:- residual_sc.] is optional sugar: the tx_signer_count fact already
     states the query. *)
  let arts =
    assert_surface_residual_artifacts ~label:"W11-B count without residual_sc"
      (Surface.compile "tx_signer_count(2,a1,a2,a3).\n")
  in
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let ctx signatories =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories fx
  in
  assert_bool "W11-B count without residual_sc accepts two authorized"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts (ctx [ "a1"; "a2" ])))

let test_w11_b_surface_vesting_claim _ =
  let source =
    "tx_signed_by(ben).\ntx_lower_bound(1000).\n:- residual_sc.\n"
  in
  let arts = assert_surface_residual_artifacts ~label:"W11-B claim" (Surface.compile source) in
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let ctx ~signatories ~validity_lower =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower fx
  in
  let ev_ok =
    Eval_reference.evaluate_validator_with_data arts
      (ctx ~signatories:[ "ben" ] ~validity_lower:1000)
  in
  let ev_early =
    Eval_reference.evaluate_validator_with_data arts
      (ctx ~signatories:[ "ben" ] ~validity_lower:999)
  in
  let ev_wrong_signer =
    Eval_reference.evaluate_validator_with_data arts
      (ctx ~signatories:[ "cust" ] ~validity_lower:1000)
  in
  assert_bool "W11-B claim accepts beneficiary at deadline"
    (Eval_reference.is_unit_success ev_ok);
  assert_bool "W11-B claim rejects early lower bound"
    (Eval_reference.is_failure ev_early);
  assert_bool "W11-B claim rejects wrong signer"
    (Eval_reference.is_failure ev_wrong_signer)

let test_w11_b_surface_vesting_refund _ =
  let source = "tx_signed_by(cust).\n:- residual_sc.\n" in
  let arts =
    assert_surface_residual_artifacts ~label:"W11-B refund" (Surface.compile source)
  in
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let ctx signatories =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories fx
  in
  let ev_ok =
    Eval_reference.evaluate_validator_with_data arts (ctx [ "cust" ])
  in
  let ev_wrong =
    Eval_reference.evaluate_validator_with_data arts (ctx [ "ben" ])
  in
  assert_bool "W11-B refund accepts custodian"
    (Eval_reference.is_unit_success ev_ok);
  assert_bool "W11-B refund rejects wrong signer"
    (Eval_reference.is_failure ev_wrong)

let test_w11_b_surface_vesting_programs_distinct _ =
  let claim =
    Surface.compile
      "tx_signed_by(ben).\ntx_lower_bound(1000).\n:- residual_sc.\n"
  in
  let refund = Surface.compile "tx_signed_by(cust).\n:- residual_sc.\n" in
  let claim_arts =
    assert_surface_residual_artifacts ~label:"W11-B distinct claim" claim
  in
  let refund_arts =
    assert_surface_residual_artifacts ~label:"W11-B distinct refund" refund
  in
  assert_bool
    "W11-B claim and refund are distinct residual programs"
    (claim_arts.uplc_text <> refund_arts.uplc_text)


(** C7: the datum(...) binding source used by the C7 tests. The beneficiary
    and the deadline are read from the spending datum at run time, so the
    ONE artifact compiled from this source serves every agreement. *)
let c7_datum_source =
  "datum(beneficiary(B)::bytes, deadline(D)::int).\n\
   tx_signed_by(B).\n\
   tx_lower_bound(D).\n\
   :- residual_sc.\n"

let c7_vesting_context ~beneficiary ~deadline ~signatories ~validity_lower =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = deadline; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = beneficiary })

(** C7: compile ONCE, evaluate the same artifact against several datums.
    Recompiling per case would defeat the point — a constant-folding
    frontend would pass every case while still baking the beneficiary in.
    Only the datum and the transaction change between evaluations. *)
let test_c7_datum_bound_one_artifact_many_contexts _ =
  let arts =
    assert_surface_residual_artifacts ~label:"C7 datum-bound"
      (Surface.compile c7_datum_source)
  in
  let eval ctx = Eval_reference.evaluate_validator_with_data arts ctx in
  assert_bool "C7 accepts datum ben signed by ben"
    (Eval_reference.is_unit_success
       (eval
          (c7_vesting_context ~beneficiary:"ben" ~deadline:1000
             ~signatories:[ "ben" ] ~validity_lower:2000)));
  (* A different beneficiary in the datum, same signature: the artifact must
     now reject, which a baked-in "ben" could not do. *)
  assert_bool "C7 rejects datum cust signed by ben"
    (Eval_reference.is_failure
       (eval
          (c7_vesting_context ~beneficiary:"cust" ~deadline:1000
             ~signatories:[ "ben" ] ~validity_lower:2000)));
  assert_bool "C7 accepts datum cust signed by cust"
    (Eval_reference.is_unit_success
       (eval
          (c7_vesting_context ~beneficiary:"cust" ~deadline:1000
             ~signatories:[ "cust" ] ~validity_lower:2000)));
  (* The deadline is read the same way: raising it in the datum makes the
     same transaction too early, and meeting it accepts again. *)
  assert_bool "C7 rejects before the datum deadline"
    (Eval_reference.is_failure
       (eval
          (c7_vesting_context ~beneficiary:"ben" ~deadline:5000
             ~signatories:[ "ben" ] ~validity_lower:2000)));
  assert_bool "C7 accepts at the datum deadline"
    (Eval_reference.is_unit_success
       (eval
          (c7_vesting_context ~beneficiary:"ben" ~deadline:5000
             ~signatories:[ "ben" ] ~validity_lower:5000)));
  (* The datum-bound route still honours the fixture-residual marker. *)
  let fixture_out = Surface.compile (c7_datum_source ^ "mode(fixture_residual).\n") in
  (match fixture_out.artifacts with
  | None -> assert_failure "C7 fixture-residual artifacts"
  | Some fixture_arts ->
      assert_equal (Some Backend_artifacts.Fixture_residual)
        fixture_arts.residual_mode)

(** C7: the route reads a spending datum, so a Minting context has no datum
    to read and must fail closed — the S-02 purpose gate. *)
let test_c7_datum_bound_minting_rejected _ =
  let arts =
    assert_surface_residual_artifacts ~label:"C7 mint gate"
      (Surface.compile c7_datum_source)
  in
  assert_bool "C7 rejects a Minting context"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (Cabol_kernel.Sc_fixture.to_script_context_data
             ~signatories:[ "ben" ] ~validity_lower:2000
             (Cabol_kernel.Sc_fixture.Minting
                { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
                  lovelace_need = 0 }))))

(** C7: a datum declaration alone is a shape gate, and literal legs compose
    with bound ones (a constant deadline under a bound beneficiary, and a
    literal signer under a bound deadline). *)
let test_c7_datum_shape_gate_and_literals _ =
  let shape_only = "datum(beneficiary(B)::bytes, deadline(D)::int).\n:- residual_sc.\n" in
  let arts =
    assert_surface_residual_artifacts ~label:"C7 shape gate"
      (Surface.compile shape_only)
  in
  assert_bool "C7 shape gate accepts a well-formed spending datum"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (c7_vesting_context ~beneficiary:"ben" ~deadline:1000
             ~signatories:[] ~validity_lower:0)));
  let literal_deadline =
    "datum(beneficiary(B)::bytes).\ntx_signed_by(B).\ntx_lower_bound(1000).\n\
     :- residual_sc.\n"
  in
  let bound_arts =
    assert_surface_residual_artifacts ~label:"C7 literal deadline"
      (Surface.compile literal_deadline)
  in
  let eval = Eval_reference.evaluate_validator_with_data bound_arts in
  assert_bool "C7 literal deadline accepts on time"
    (Eval_reference.is_unit_success
       (eval
          (c7_vesting_context ~beneficiary:"ben" ~deadline:1
             ~signatories:[ "ben" ] ~validity_lower:1000)));
  assert_bool "C7 literal deadline rejects early"
    (Eval_reference.is_failure
       (eval
          (c7_vesting_context ~beneficiary:"ben" ~deadline:1
             ~signatories:[ "ben" ] ~validity_lower:999)))

(** C7: an uppercase signer operand with no datum(...) declaration keeps the
    pre-C7 literal reading. *)
let test_c7_uppercase_literal_without_datum _ =
  let arts =
    assert_surface_residual_artifacts ~label:"C7 literal uppercase"
      (Surface.compile "tx_signed_by(Ben).\n:- residual_sc.\n")
  in
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let ctx signatories =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories fx
  in
  assert_bool "C7 uppercase literal accepts its signer"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts (ctx [ "Ben" ])));
  assert_bool "C7 uppercase literal rejects another signer"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts (ctx [ "other" ])))

(** C7: diagnostics name a line — an unknown datum variable at its use, a
    wrongly-typed use at its line, and declaration errors at the datum line. *)
let assert_c7_located_error ~label source ~line needle =
  let out = Surface.compile source in
  assert_bool (label ^ ": no artifacts") (out.artifacts = None);
  let clog_diags =
    List.filter
      (fun d -> String.equal d.Diagnostic.code "CLOG-RESIDUAL-SC")
      out.diagnostics
  in
  (match clog_diags with
  | [] -> assert_failure (label ^ ": no CLOG-RESIDUAL-SC diagnostic")
  | d :: _ ->
      assert_bool (label ^ ": mentions " ^ needle)
        (contains_substr (String.lowercase_ascii d.Diagnostic.message)
           (String.lowercase_ascii needle));
      (match d.Diagnostic.primary with
      | Some loc ->
          assert_equal ~msg:(label ^ ": diagnostic line") line loc.line_start
      | None -> assert_failure (label ^ ": diagnostic is not located")))

let test_c7_datum_bound_diagnostics _ =
  let goal = "\n:- residual_sc.\n" in
  assert_c7_located_error ~label:"C7 unknown datum variable"
    ("datum(beneficiary(B)::bytes).\ntx_signed_by(X)." ^ goal)
    ~line:2 "does not bind";
  assert_c7_located_error ~label:"C7 unknown validity variable"
    ("datum(beneficiary(B)::bytes).\ntx_lower_bound(Nope)." ^ goal)
    ~line:2 "does not bind";
  assert_c7_located_error ~label:"C7 bytes field used as signer"
    ("datum(deadline(D)::int).\ntx_signed_by(D)." ^ goal)
    ~line:2 "int field";
  assert_c7_located_error ~label:"C7 int field used as deadline"
    ("datum(beneficiary(B)::bytes).\ntx_lower_bound(B)." ^ goal)
    ~line:2 "bytes field";
  assert_c7_located_error ~label:"C7 missing kind annotation"
    ("datum(beneficiary(B))." ^ goal)
    ~line:1 "annotation";
  assert_c7_located_error ~label:"C7 lowercase datum variable"
    ("datum(beneficiary(b)::bytes)." ^ goal)
    ~line:1 "uppercase";
  assert_c7_located_error ~label:"C7 bad kind"
    ("datum(beneficiary(B)::string)." ^ goal)
    ~line:1 "::bytes or ::int";
  assert_c7_located_error ~label:"C7 tx_paid_to mix"
    ("datum(beneficiary(B)::bytes).\ntx_paid_to(ben, 40)." ^ goal)
    ~line:2 "cannot be combined";
  assert_c7_located_error ~label:"C7 datum_deadline mix"
    ("datum(deadline(D)::int).\ntx_lower_bound(datum_deadline)." ^ goal)
    ~line:2 "cannot be combined";
  assert_c7_located_error ~label:"C7 duplicate datum facts"
    ("datum(beneficiary(B)::bytes).\ndatum(beneficiary(B)::bytes)." ^ goal)
    ~line:2 "duplicate datum";
  assert_c7_located_error ~label:"C7 validity without a declaration"
    ("tx_lower_bound(D)." ^ goal)
    ~line:1 "no datum(...) declaration";
  ignore
    (assert_surface_residual_artifacts ~label:"C7 nine datum fields"
       (Surface.compile
          ( "datum(a(A)::bytes, b(B)::bytes, c(C)::bytes, d(D)::bytes, \
             e(E)::bytes, f(F)::bytes, g(G)::bytes, h(H)::bytes, i(I)::bytes)."
          ^ goal )))

(** Record view (WO "the script argument as a record"): the work order's
    proposal source, kept verbatim. The datum and redeemer are records the
    source declares; [redeemer(_).] is the explicit ignore marker. *)
let record_vesting_source =
  ":- plutus(v3).\n\
   :- purpose(spending).\n\
   datum_type(vesting_datum, beneficiary(B)::bytes, deadline(D)::int).\n\
   redeemer(_).\n\
   tx_signed_by(B).\n\
   tx_lower_bound(D).\n\
   :- residual_sc.\n"

let record_vesting_context = c7_vesting_context

(** Substitute one field of the outer ScriptContext Constr — field 1 is the
    redeemer, field 2 the ScriptInfo — so tests can vary what a fixture
    carries without a bespoke fixture shape. *)
module U = Cabol_uplc.Uplc_ast

let record_with_script_context_field ~index (value : U.data) = function
  | U.Constr (tag, fields) ->
      U.Constr
        (tag, List.mapi (fun i field -> if i = index then value else field) fields)
  | other -> other

let record_redeemer_bytes name = U.B (Bytes.of_string name)

(** A record redeemer whose field 0 (skipped) can be anything and whose field
    1 carries the beneficiary. *)
let record_redeemer_record name =
  U.Constr
    ( Z.of_int 0,
      [ U.B (Bytes.of_string "skipped-position-0");
        U.B (Bytes.of_string name) ] )

(** The proposal surface compiles, and the datum property holds through it:
    compile once, evaluate the same artifact against several datums, and the
    verdicts differ the way the datums do. *)
let test_record_view_one_artifact_many_datums _ =
  let arts =
    assert_surface_residual_artifacts ~label:"record vesting"
      (Surface.compile record_vesting_source)
  in
  let eval ctx = Eval_reference.evaluate_validator_with_data arts ctx in
  assert_bool "record accepts datum ben signed by ben"
    (Eval_reference.is_unit_success
       (eval
          (record_vesting_context ~beneficiary:"ben" ~deadline:1000
             ~signatories:[ "ben" ] ~validity_lower:2000)));
  assert_bool "record rejects datum cust signed by ben"
    (Eval_reference.is_failure
       (eval
          (record_vesting_context ~beneficiary:"cust" ~deadline:1000
             ~signatories:[ "ben" ] ~validity_lower:2000)));
  assert_bool "record accepts datum cust signed by cust"
    (Eval_reference.is_unit_success
       (eval
          (record_vesting_context ~beneficiary:"cust" ~deadline:1000
             ~signatories:[ "cust" ] ~validity_lower:2000)));
  assert_bool "record rejects before the datum deadline"
    (Eval_reference.is_failure
       (eval
          (record_vesting_context ~beneficiary:"ben" ~deadline:5000
             ~signatories:[ "ben" ] ~validity_lower:2000)));
  assert_bool "record accepts at the datum deadline"
    (Eval_reference.is_unit_success
       (eval
          (record_vesting_context ~beneficiary:"ben" ~deadline:5000
             ~signatories:[ "ben" ] ~validity_lower:5000)));
  (* The record view keeps the fixture-residual marker semantics. *)
  let fixture_out = Surface.compile (record_vesting_source ^ "mode(fixture_residual).\n") in
  (match fixture_out.artifacts with
  | None -> assert_failure "record fixture-residual artifacts"
  | Some fixture_arts ->
      assert_equal (Some Backend_artifacts.Fixture_residual)
        fixture_arts.residual_mode)

(** The version seam is real: a source declaring V1 or V2 sets
    [Backend_config.target] accordingly and is refused by the backend with
    BE-E011 — the diagnostic's origin is the backend's, which is what
    distinguishes "wired" from "the frontend always says V3". *)
let test_record_view_version_seam _ =
  let source version =
    Printf.sprintf
      ":- plutus(%s).\n\
       :- purpose(spending).\n\
       datum(_).\n\
       redeemer(_).\n\
       tx_signed_by(ben).\n\
       :- residual_sc.\n"
      version
  in
  List.iter
    (fun version ->
      let out = Surface.compile (source version) in
      assert_bool
        (Printf.sprintf "plutus(%s): no artifacts" version)
        (out.artifacts = None);
      match
        List.find_opt
          (fun d -> String.equal d.Diagnostic.code "BE-E011")
          out.diagnostics
      with
      | None ->
          assert_failure
            (Printf.sprintf "plutus(%s): expected a BE-E011 diagnostic" version)
      | Some d ->
          assert_bool
            (Printf.sprintf "plutus(%s): refusal comes from the backend" version)
            (d.Diagnostic.origin = Diagnostic.Backend);
          assert_bool
            (Printf.sprintf "plutus(%s): refusal names the version" version)
            (contains_substr d.Diagnostic.message
               (Printf.sprintf "Plutus %s" (String.uppercase_ascii version))))
    [ "v1"; "v2" ];
  ignore
    (assert_surface_residual_artifacts ~label:"record v3"
       (Surface.compile (source "v3")))

(** Declaredness is the frontend's to enforce: no version or no purpose
    declaration is a located error, an unknown version is refused at its
    line, and a purpose this backend cannot guard is refused at its line. *)
let test_record_view_missing_declarations_located _ =
  assert_c7_located_error ~label:"record missing version"
    ":- purpose(spending).\n\
     datum(_).\n\
     redeemer(_).\n\
     tx_signed_by(ben).\n\
     :- residual_sc.\n"
    ~line:1 "Plutus version";
  assert_c7_located_error ~label:"record missing purpose"
    ":- plutus(v3).\n\
     datum(_).\n\
     redeemer(_).\n\
     tx_signed_by(ben).\n\
     :- residual_sc.\n"
    ~line:1 "script purpose";
  assert_c7_located_error ~label:"record unknown version"
    ":- plutus(v4).\n\
     :- purpose(spending).\n\
     datum(_).\n\
     redeemer(_).\n\
     tx_signed_by(ben).\n\
     :- residual_sc.\n"
    ~line:1 "expected plutus(v1)";
  assert_c7_located_error ~label:"record unwired purpose"
    ":- plutus(v3).\n\
     :- purpose(voting).\n\
     datum(_).\n\
     redeemer(_).\n\
     tx_signed_by(ben).\n\
     :- residual_sc.\n"
    ~line:2 "spending and minting";
  assert_c7_located_error ~label:"record duplicate plutus"
    ":- plutus(v3).\n\
     :- plutus(v3).\n\
     :- purpose(spending).\n\
     datum(_).\n\
     redeemer(_).\n\
     tx_signed_by(ben).\n\
     :- residual_sc.\n"
    ~line:2 "duplicate :- plutus";
  assert_c7_located_error ~label:"record goal takes no argument"
    ":- residual_sc(extra).\n\
     :- plutus(v3).\n\
     :- purpose(spending).\n\
     datum(_).\n\
     redeemer(_).\n\
     tx_signed_by(ben).\n\
     :- residual_sc.\n"
    ~line:1 "takes no argument"

(** The purpose narrows ScriptInfo: the datum is reachable only under
    spending, and the mint facts / deadline leg contradict a declared purpose
    loudly rather than composing into a mis-gated program. *)
let test_record_view_purpose_narrows _ =
  assert_c7_located_error ~label:"record datum_type under minting"
    ":- plutus(v3).\n\
     :- purpose(minting).\n\
     datum_type(v, beneficiary(B)::bytes).\n\
     redeemer(_).\n\
     tx_signed_by(B).\n\
     :- residual_sc.\n"
    ~line:3 "Spending variant";
  assert_c7_located_error ~label:"record datum(_) under minting"
    ":- plutus(v3).\n\
     :- purpose(minting).\n\
     datum(_).\n\
     redeemer(_).\n\
     mints_exactly_one.\n\
     :- residual_sc.\n"
    ~line:3 "cannot name a datum";
  assert_c7_located_error ~label:"record mint facts under spending"
    ":- plutus(v3).\n\
     :- purpose(spending).\n\
     datum(_).\n\
     redeemer(_).\n\
     mints_exactly_one.\n\
     :- residual_sc.\n"
    ~line:5 "Minting purpose";
  assert_c7_located_error ~label:"record deadline under minting"
    ":- plutus(v3).\n\
     :- purpose(minting).\n\
     redeemer(_).\n\
     mints_exactly_one.\n\
     tx_lower_bound(1000).\n\
     :- residual_sc.\n"
    ~line:5 "deadline leg gates the spending purpose";
  assert_c7_located_error ~label:"record minting without a carrier"
    ":- plutus(v3).\n\
     :- purpose(minting).\n\
     redeemer(_).\n\
     tx_signed_by(ben).\n\
     :- residual_sc.\n"
    ~line:2 "nothing carries the Minting purpose"

(** Ignore markers mean what they say: [datum(_).] does not consult the
    datum, so a Spending context with no datum at all is accepted — while a
    [datum_type] program must fail closed on the same context. [redeemer(_)]
    is proved the same way by every fixture-based test above: the fixtures
    carry an integer redeemer and nothing decodes it. *)
let test_record_view_ignore_markers _ =
  let source =
    ":- plutus(v3).\n\
     :- purpose(spending).\n\
     datum(_).\n\
     redeemer(_).\n\
     tx_signed_by(ben).\n\
     :- residual_sc.\n"
  in
  let arts =
    assert_surface_residual_artifacts ~label:"record ignores"
      (Surface.compile source)
  in
  let spending_ctx signatories =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      ~validity_lower:0
      (Cabol_kernel.Sc_fixture.Spending
         { tx_id = "tx"; out_index = 0; redeemer_int = 0;
           deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = "unused" })
  in
  let with_no_datum ctx =
    record_with_script_context_field ~index:2
      (Cabol_kernel.Sc_fixture.data_script_info_spending_no_datum ~tx_id:"tx"
         ~index:0)
      ctx
  in
  assert_bool "datum(_) accepts a context with no datum at all"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts
          (with_no_datum (spending_ctx [ "ben" ]))));
  assert_bool "the signer still gates"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts
          (with_no_datum (spending_ctx [ "cust" ]))));
  let datum_source =
    ":- plutus(v3).\n\
     :- purpose(spending).\n\
     datum_type(v, beneficiary(B)::bytes).\n\
     redeemer(_).\n\
     tx_signed_by(B).\n\
     :- residual_sc.\n"
  in
  let datum_arts =
    assert_surface_residual_artifacts ~label:"record datum gate"
      (Surface.compile datum_source)
  in
  assert_bool "datum_type fails closed without a datum"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data datum_arts
          (with_no_datum (spending_ctx [ "ben" ]))))

(** A declared-but-never-used binding is reported at its declaration, a use
    of an unbound variable at its use, a wrongly-typed use at its use, and a
    variable bound by two declarations at the later declaration. *)
let test_record_view_binding_diagnostics _ =
  assert_c7_located_error ~label:"record unused datum field"
    ":- plutus(v3).\n\
     :- purpose(spending).\n\
     datum_type(v, b(B)::bytes, d(D)::int).\n\
     redeemer(_).\n\
     tx_signed_by(B).\n\
     :- residual_sc.\n"
    ~line:3 "d(D) is declared but never used";
  assert_c7_located_error ~label:"record unused redeemer binding"
    ":- plutus(v3).\n\
     :- purpose(spending).\n\
     datum(_).\n\
     redeemer(K::bytes).\n\
     tx_signed_by(ben).\n\
     :- residual_sc.\n"
    ~line:4 "K is declared but never used";
  assert_c7_located_error ~label:"record unknown variable"
    ":- plutus(v3).\n\
     :- purpose(spending).\n\
     datum(_).\n\
     redeemer(_).\n\
     tx_signed_by(X).\n\
     :- residual_sc.\n"
    ~line:5 "no datum_type or redeemer declaration binds";
  assert_c7_located_error ~label:"record int binding used as signer"
    ":- plutus(v3).\n\
     :- purpose(spending).\n\
     datum_type(v, deadline(D)::int).\n\
     redeemer(_).\n\
     tx_signed_by(D).\n\
     :- residual_sc.\n"
    ~line:5 "int binding";
  assert_c7_located_error ~label:"record bytes binding used as deadline"
    ":- plutus(v3).\n\
     :- purpose(spending).\n\
     datum_type(v, beneficiary(B)::bytes).\n\
     redeemer(_).\n\
     tx_lower_bound(B).\n\
     :- residual_sc.\n"
    ~line:5 "bytes binding";
  assert_c7_located_error ~label:"record variable bound twice"
    ":- plutus(v3).\n\
     :- purpose(spending).\n\
     datum_type(v, b(B)::bytes).\n\
     redeemer(other(B)::bytes).\n\
     tx_signed_by(B).\n\
     :- residual_sc.\n"
    ~line:4 "bound by both the datum and the redeemer";
  assert_c7_located_error ~label:"record pre-record datum mix"
    ":- plutus(v3).\n\
     :- purpose(spending).\n\
     datum(beneficiary(B)::bytes).\n\
     redeemer(_).\n\
     tx_signed_by(B).\n\
     :- residual_sc.\n"
    ~line:3 "pre-record declaration";
  assert_c7_located_error ~label:"record no demand"
    ":- plutus(v3).\n\
     :- purpose(spending).\n\
     datum(_).\n\
     redeemer(_).\n\
     :- residual_sc.\n"
    ~line:1 "states no demand"

(** Redeemer binding, bare form: one artifact, different redeemers, different
    verdicts, and no key baked into the emitted text. Outcome tests alone
    would pass even with a constant embedded and never matched, so the hex is
    asserted absent directly. *)
let test_record_view_redeemer_bound_bare _ =
  let source =
    ":- plutus(v3).\n\
     :- purpose(spending).\n\
     datum(_).\n\
     redeemer(K::bytes).\n\
     tx_signed_by(K).\n\
     :- residual_sc.\n"
  in
  let arts =
    assert_surface_residual_artifacts ~label:"record redeemer bare"
      (Surface.compile source)
  in
  assert_bool "the test beneficiary is not baked in (ben = 62656e)"
    (not (contains_substr arts.Backend_artifacts.uplc_text "62656e"));
  assert_bool "the alternate beneficiary is not baked in (cust = 63757374)"
    (not (contains_substr arts.Backend_artifacts.uplc_text "63757374"));
  let ctx who signatories =
    record_with_script_context_field ~index:1 (record_redeemer_bytes who)
      (record_vesting_context ~beneficiary:"unused" ~deadline:0 ~signatories
         ~validity_lower:0)
  in
  let eval c = Eval_reference.evaluate_validator_with_data arts c in
  assert_bool "redeemer ben, ben signs: accept"
    (Eval_reference.is_unit_success (eval (ctx "ben" [ "ben" ])));
  assert_bool "redeemer ben, cust signs: reject"
    (Eval_reference.is_failure (eval (ctx "ben" [ "cust" ])));
  assert_bool "same artifact, redeemer cust, cust signs: accept"
    (Eval_reference.is_unit_success (eval (ctx "cust" [ "cust" ])));
  assert_bool "same artifact, redeemer cust, ben signs: reject"
    (Eval_reference.is_failure (eval (ctx "cust" [ "ben" ])))

(** Redeemer binding, record form with a skipped position: field 0 is [_]
    (consumed positionally, never bound), field 1 carries the signer, so the
    artifact binds redeemer field 1 and the verdict follows that field. *)
let test_record_view_redeemer_record _ =
  let source =
    ":- plutus(v3).\n\
     :- purpose(spending).\n\
     datum(_).\n\
     redeemer(_, beneficiary(B)::bytes).\n\
     tx_signed_by(B).\n\
     :- residual_sc.\n"
  in
  let arts =
    assert_surface_residual_artifacts ~label:"record redeemer record"
      (Surface.compile source)
  in
  assert_bool "no key is baked into the record-redeemer artifact"
    (not (contains_substr arts.Backend_artifacts.uplc_text "62656e"));
  let ctx who signatories =
    record_with_script_context_field ~index:1 (record_redeemer_record who)
      (record_vesting_context ~beneficiary:"unused" ~deadline:0 ~signatories
         ~validity_lower:0)
  in
  let eval c = Eval_reference.evaluate_validator_with_data arts c in
  assert_bool "record redeemer ben, ben signs: accept"
    (Eval_reference.is_unit_success (eval (ctx "ben" [ "ben" ])));
  assert_bool "record redeemer ben, cust signs: reject"
    (Eval_reference.is_failure (eval (ctx "ben" [ "cust" ])));
  assert_bool "record redeemer cust, cust signs: accept"
    (Eval_reference.is_unit_success (eval (ctx "cust" [ "cust" ])))

(** The composition rule from the work order: a minting policy that requires
    a signature is expressible, because the redeemer binding's declared
    purpose is outermost and the inner signer leg cannot override it. *)
let test_record_view_minting_policy_requires_signature _ =
  let source =
    ":- plutus(v3).\n\
     :- purpose(minting).\n\
     redeemer(K::bytes).\n\
     tx_signed_by(K).\n\
     :- residual_sc.\n"
  in
  let arts =
    assert_surface_residual_artifacts ~label:"record minting signature"
      (Surface.compile source)
  in
  let minting_ctx who signatories =
    record_with_script_context_field ~index:1 (record_redeemer_bytes who)
      (Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
         ~validity_lower:0
         (Cabol_kernel.Sc_fixture.Minting
            { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
              lovelace_need = 0 }))
  in
  let eval c = Eval_reference.evaluate_validator_with_data arts c in
  assert_bool "minting: redeemer ben, ben signs: accept"
    (Eval_reference.is_unit_success (eval (minting_ctx "ben" [ "ben" ])));
  assert_bool "minting: redeemer ben, cust signs: reject"
    (Eval_reference.is_failure (eval (minting_ctx "ben" [ "cust" ])));
  assert_bool "minting: redeemer cust, cust signs: accept"
    (Eval_reference.is_unit_success (eval (minting_ctx "cust" [ "cust" ])));
  (* The gate is the declared purpose: the same Spending context a vesting
     program would accept is not this program's business. *)
  assert_bool "minting policy rejects a Spending context"
    (Eval_reference.is_failure
       (eval
          (record_with_script_context_field ~index:1
             (record_redeemer_bytes "ben")
             (record_vesting_context ~beneficiary:"ben" ~deadline:0
                ~signatories:[ "ben" ] ~validity_lower:2000))))

(** Mint facts in the record view: exactly-one-token under the script's own
    policy, with the redeemer explicitly ignored and the purpose gate keeping
    Spending contexts out. *)
let test_record_view_mint_facts _ =
  let source =
    ":- plutus(v3).\n\
     :- purpose(minting).\n\
     redeemer(_).\n\
     mints_exactly_one.\n\
     :- residual_sc.\n"
  in
  let arts =
    assert_surface_residual_artifacts ~label:"record mint one"
      (Surface.compile source)
  in
  let mint_ctx entries =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries)
      (Cabol_kernel.Sc_fixture.Minting
         { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
           lovelace_need = 0 })
  in
  let eval c = Eval_reference.evaluate_validator_with_data arts c in
  assert_bool "exactly one token under the own policy: accept"
    (Eval_reference.is_unit_success (eval (mint_ctx [ ("pol", [ ("nft", 1) ]) ])));
  assert_bool "quantity two: reject"
    (Eval_reference.is_failure (eval (mint_ctx [ ("pol", [ ("nft", 2) ]) ])));
  assert_bool "empty mint: reject"
    (Eval_reference.is_failure (eval (mint_ctx [])));
  assert_bool "the mint fact still gates on Minting"
    (Eval_reference.is_failure
       (eval
          (record_vesting_context ~beneficiary:"ben" ~deadline:0
             ~signatories:[ "ben" ] ~validity_lower:2000)))

(** {1 S3 regression — mint facts mix with deadline/paid legs in NO order}

    The plain scanner used to accept [mints_exactly_one.] FOLLOWED by a
    [tx_lower_bound(N).] / [tx_paid_to(...)] leg and silently DROP the leg
    (the mint classification carries no legs), while the reversed order,
    the record view ("a minting program cannot state tx_lower_bound"), and
    the canonical policy route all rejected the same policy — the
    minting/deadline policy accepted by one residual view, rejected by its
    equivalent. Every order now refuses identically, located at the
    offending line: the refusing views are the right ones, because the
    mint fragments claim the Minting purpose and the deadline leg gates
    Spending, so the mix has no honest lowering. *)
let test_scanner_mint_mix_is_order_independent _ =
  List.iter
    (fun (label, src, line) ->
      assert_c7_located_error ~label src ~line
        "claim the Minting purpose and cannot be mixed")
    [
      ("mint then deadline",
       "mints_exactly_one.\ntx_lower_bound(1000).\n:- residual_sc.\n", 2);
      ("deadline then mint",
       "tx_lower_bound(1000).\nmints_exactly_one.\n:- residual_sc.\n", 2);
      ("mint then paid",
       "mints_exactly_one.\ntx_paid_to(ben, 5).\n:- residual_sc.\n", 2);
      ("paid then mint",
       "tx_paid_to(ben, 5).\nmints_exactly_one.\n:- residual_sc.\n", 2);
      ("authority then deadline",
       "authority_spent(\"auth\", 0).\ntx_lower_bound(1000).\n\
        :- residual_sc.\n",
       2);
      ("mint then signer",
       "mints_exactly_one.\ntx_signed_by(ben).\n:- residual_sc.\n", 2);
    ];
  (* The mint facts alone keep compiling: the refusal is about the MIX,
     not the mint route. *)
  let mint_only =
    assert_surface_residual_artifacts ~label:"scanner mint only"
      (Surface.compile "mints_exactly_one.\n:- residual_sc.\n")
  in
  let mint_ctx entries =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries)
      (Cabol_kernel.Sc_fixture.Minting
         { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
           lovelace_need = 0 })
  in
  assert_bool "mint-only still accepts exactly one token"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data mint_only
          (mint_ctx [ ("pol", [ ("nft", 1) ]) ])));
  assert_bool "mint-only still rejects quantity two"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data mint_only
          (mint_ctx [ ("pol", [ ("nft", 2) ]) ])))

(** {1 NEW-3 regression — canonical authority_spent rejects negative index}

    The canonical policy parser accepted [authority_spent("aa", -1)] and
    baked [(con integer -1)] into the UPLC while the residual scanner
    rejected it ("expects (<tx-id>, <non-negative index>)") — the views
    disagreed. Both now refuse; the canonical route reports at the
    authority line, and the composed mint+authority program still
    compiles with a non-negative index. *)
let test_canonical_authority_negative_index_rejected _ =
  (* Canonical view (no residual_sc sugar): located Invalid_argument. *)
  (try
     ignore
       (Surface.compile "authority_spent(\"auth\", -1).\nmints_exactly_one.\n");
     assert_failure "canonical negative authority index should reject"
   with Invalid_argument msg ->
     assert_bool "canonical rejection is located at the authority line"
       (contains_substr msg "cardalog surface line 1");
     assert_bool "canonical rejection names the rule"
       (contains_substr msg "authority_spent: output index must be non-negative"));
  (* Scanner view (:- residual_sc sugar): its own located rejection — the
     two views agree on refusing. *)
  assert_c7_located_error ~label:"scanner negative authority index"
    "authority_spent(\"auth\", -1).\nmints_exactly_one.\n:- residual_sc.\n"
    ~line:1 "non-negative";
  (* A non-negative index still composes mint + authority. *)
  let arts =
    assert_surface_residual_artifacts ~label:"authority zero index"
      (Surface.compile "authority_spent(\"auth\", 0).\nmints_exactly_one.\n")
  in
  let refs =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~input_refs:[ ("auth", 0) ]
      ~mint:(Cabol_kernel.Sc_fixture.data_mint_value [ ("pol", [ ("nft", 1) ]) ])
      (Cabol_kernel.Sc_fixture.Minting
         { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
           lovelace_need = 0 })
  in
  assert_bool "authority(0) + mint-one still accepts the referenced mint"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts refs));
  assert_bool "no negative index constant is baked into the UPLC"
    (not (contains_substr arts.Backend_artifacts.uplc_text "(con integer -1)"))

(** The WO boundary: the previous round's [datum(...)] syntax keeps compiling
    unchanged — the record view is a parallel surface, not a replacement. *)
let test_record_view_leaves_c7_sources_compiling _ =
  let c7_arts =
    assert_surface_residual_artifacts ~label:"C7 datum(...) still compiles"
      (Surface.compile c7_datum_source)
  in
  let record_arts =
    assert_surface_residual_artifacts ~label:"record vesting"
      (Surface.compile record_vesting_source)
  in
  assert_bool "the two surfaces build distinct programs"
    (c7_arts.Backend_artifacts.uplc_text
    <> record_arts.Backend_artifacts.uplc_text)

(* -------------------------------------------------------------------------- *)
(* m8 narrowing view: one argument, paths from it, narrowing as the single
   operation that proves a constructor. *)

(** The m8 work order's CardaLog example, kept verbatim — commas included,
   two goals on one line included. *)
let narrowing_vesting_source =
  ":- plutus(v3).\n\
   :- context(Ctx).\n\
   \n\
   script(Ctx, spending(_Ref, just(D))),\n\
   datum(D, vesting_datum(Beneficiary, Deadline)),\n\
   tx(Ctx, Tx),\n\
   signatories(Tx, Signers), member(Beneficiary, Signers),\n\
   validity_from(Tx, From), From >= Deadline.\n\
   :- residual_sc.\n"

(** The design example compiles verbatim, and the datum property holds
    through it: one artifact, several datums, verdicts that follow the datum
    — with the test keys asserted absent from the emitted text, because a
    frontend that folded the keys in would pass every outcome check. *)
let test_narrowing_design_example_one_artifact_many_datums _ =
  let arts =
    assert_surface_residual_artifacts ~label:"narrowing vesting"
      (Surface.compile narrowing_vesting_source)
  in
  assert_bool "the test beneficiary is not baked in (ben = 62656e)"
    (not (contains_substr arts.Backend_artifacts.uplc_text "62656e"));
  assert_bool "the alternate beneficiary is not baked in (cust = 63757374)"
    (not (contains_substr arts.Backend_artifacts.uplc_text "63757374"));
  let eval ctx = Eval_reference.evaluate_validator_with_data arts ctx in
  assert_bool "narrowing accepts datum ben signed by ben"
    (Eval_reference.is_unit_success
       (eval
          (record_vesting_context ~beneficiary:"ben" ~deadline:1000
             ~signatories:[ "ben" ] ~validity_lower:2000)));
  assert_bool "narrowing rejects datum cust signed by ben"
    (Eval_reference.is_failure
       (eval
          (record_vesting_context ~beneficiary:"cust" ~deadline:1000
             ~signatories:[ "ben" ] ~validity_lower:2000)));
  assert_bool "narrowing accepts datum cust signed by cust"
    (Eval_reference.is_unit_success
       (eval
          (record_vesting_context ~beneficiary:"cust" ~deadline:1000
             ~signatories:[ "cust" ] ~validity_lower:2000)));
  assert_bool "narrowing rejects before the datum deadline"
    (Eval_reference.is_failure
       (eval
          (record_vesting_context ~beneficiary:"ben" ~deadline:5000
             ~signatories:[ "ben" ] ~validity_lower:2000)));
  assert_bool "narrowing accepts at the datum deadline"
    (Eval_reference.is_unit_success
       (eval
          (record_vesting_context ~beneficiary:"ben" ~deadline:5000
             ~signatories:[ "ben" ] ~validity_lower:5000)));
  let fixture_out =
    Surface.compile (narrowing_vesting_source ^ "mode(fixture_residual).\n")
  in
  (match fixture_out.artifacts with
  | None -> assert_failure "narrowing fixture-residual artifacts"
  | Some fixture_arts ->
      assert_equal (Some Backend_artifacts.Fixture_residual)
        fixture_arts.residual_mode)

(** Frozen family PaymentKeyHash bytes used by FC01 claim and FC07 gift.
    The narrowing source never mentions them; they arrive only in the
    spending datum and the signatory list. *)
let frozen_fc01_fc07_ben_hex =
  "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let frozen_fc01_fc07_attacker_hex =
  "865a8e2ab14d2dc3b6f68e244b03af75c9bdaa6e0d62b8ae57ca0458"

let frozen_pkh_bytes ~label hex =
  match Residual_line_dsl.decode_hex hex with
  | Some bytes when Bytes.length bytes = 28 -> Bytes.to_string bytes
  | Some bytes ->
      assert_failure
        (Printf.sprintf "%s: expected 28-byte PaymentKeyHash, got %d"
           label (Bytes.length bytes))
  | None -> assert_failure (label ^ ": invalid PaymentKeyHash hex")

let frozen_fc01_fc07_ben_pkh =
  frozen_pkh_bytes ~label:"frozen FC01/FC07 beneficiary" frozen_fc01_fc07_ben_hex

let frozen_fc01_fc07_attacker_pkh =
  frozen_pkh_bytes ~label:"frozen FC01/FC07 attacker"
    frozen_fc01_fc07_attacker_hex

(** PLUS: the same narrowing artifact that the teaching-atom cases already
    cover, evaluated against the exact frozen 28-byte hashes. FC01 and FC07
    share those hashes; FC01 also rejects early, and FC07 still accepts a
    wrong Constr redeemer (noninterference). *)
let test_narrowing_frozen_fc01_fc07_pkh_verdicts _ =
  let arts =
    assert_surface_residual_artifacts ~label:"narrowing frozen PKH"
      (Surface.compile narrowing_vesting_source)
  in
  let uplc = arts.Backend_artifacts.uplc_text in
  assert_bool "frozen beneficiary hex is not baked into the UPLC"
    (not (contains_substr uplc frozen_fc01_fc07_ben_hex));
  assert_bool "frozen attacker hex is not baked into the UPLC"
    (not (contains_substr uplc frozen_fc01_fc07_attacker_hex));
  let eval ctx = Eval_reference.evaluate_validator_with_data arts ctx in
  let ctx ~beneficiary ~signatories ~validity_lower =
    record_vesting_context ~beneficiary ~deadline:1000 ~signatories
      ~validity_lower
  in
  let accept =
    ctx ~beneficiary:frozen_fc01_fc07_ben_pkh
      ~signatories:[ frozen_fc01_fc07_ben_pkh ] ~validity_lower:1000
  in
  let wrong_beneficiary =
    ctx ~beneficiary:frozen_fc01_fc07_attacker_pkh
      ~signatories:[ frozen_fc01_fc07_ben_pkh ] ~validity_lower:1000
  in
  let wrong_signer =
    ctx ~beneficiary:frozen_fc01_fc07_ben_pkh
      ~signatories:[ frozen_fc01_fc07_attacker_pkh ] ~validity_lower:1000
  in
  let missing_signer =
    ctx ~beneficiary:frozen_fc01_fc07_ben_pkh ~signatories:[]
      ~validity_lower:1000
  in
  let early =
    ctx ~beneficiary:frozen_fc01_fc07_ben_pkh
      ~signatories:[ frozen_fc01_fc07_ben_pkh ] ~validity_lower:999
  in
  let wrong_redeemer =
    record_with_script_context_field ~index:1 (U.Constr (Z.of_int 1, [])) accept
  in
  let observe label want ctx =
    let outcome = eval ctx in
    let ok =
      match want with
      | `Accept -> Eval_reference.is_unit_success outcome
      | `Reject -> Eval_reference.is_failure outcome
    in
    assert_bool
      (Printf.sprintf "%s wanted %s, observed %s" label
         (match want with `Accept -> "accept" | `Reject -> "reject")
         (Eval_reference.string_of_outcome outcome))
      ok
  in
  observe "FC01 accept" `Accept accept;
  observe "FC01 wrong beneficiary" `Reject wrong_beneficiary;
  observe "FC01 wrong signer" `Reject wrong_signer;
  observe "FC01 missing signer" `Reject missing_signer;
  observe "FC01 early" `Reject early;
  observe "FC07 accept" `Accept accept;
  observe "FC07 wrong beneficiary" `Reject wrong_beneficiary;
  observe "FC07 wrong signer" `Reject wrong_signer;
  observe "FC07 missing signer" `Reject missing_signer;
  observe "FC07 wrong redeemer noninterference" `Accept wrong_redeemer

(** The Maybe is honest, both directions: a program that narrows the datum
    rejects a context whose ScriptInfo carries Nothing, and a program that
    leaves the position as [_] accepts that context — and still accepts one
    with a datum. The model is the record view's datum(_) test. *)
let test_narrowing_maybe_honest _ =
  let narrowed_source =
    ":- plutus(v3).\n\
     :- context(Ctx).\n\
     script(Ctx, spending(_Ref, just(D))),\n\
     datum(D, vesting_datum(Beneficiary, _)),\n\
     tx(Ctx, Tx),\n\
     signatories(Tx, Signers), member(Beneficiary, Signers),\n\
     :- residual_sc.\n"
  in
  let narrowed_arts =
    assert_surface_residual_artifacts ~label:"narrowing just(D)"
      (Surface.compile narrowed_source)
  in
  let unnarrowed_source =
    ":- plutus(v3).\n\
     :- context(Ctx).\n\
     script(Ctx, spending(_, _)),\n\
     tx(Ctx, Tx),\n\
     signatories(Tx, Signers), member(\"ben\", Signers),\n\
     :- residual_sc.\n"
  in
  let unnarrowed_arts =
    assert_surface_residual_artifacts ~label:"narrowing maybe ignored"
      (Surface.compile unnarrowed_source)
  in
  let spending_ctx ~signatories ~datum beneficiary =
    if datum then
      record_vesting_context ~beneficiary ~deadline:0 ~signatories
        ~validity_lower:0
    else
      record_with_script_context_field ~index:2
        (Cabol_kernel.Sc_fixture.data_script_info_spending_no_datum ~tx_id:"tx"
           ~index:0)
        (record_vesting_context ~beneficiary ~deadline:0 ~signatories
           ~validity_lower:0)
  in
  let eval_narrowed ctx =
    Eval_reference.evaluate_validator_with_data narrowed_arts ctx
  in
  assert_bool "just(D) accepts a context with a datum"
    (Eval_reference.is_unit_success
       (eval_narrowed (spending_ctx ~signatories:[ "ben" ] ~datum:true "ben")));
  assert_bool "just(D) rejects a context with no datum at all"
    (Eval_reference.is_failure
       (eval_narrowed (spending_ctx ~signatories:[ "ben" ] ~datum:false "ben")));
  let eval_un ctx =
    Eval_reference.evaluate_validator_with_data unnarrowed_arts ctx
  in
  assert_bool "_ accepts a context with no datum at all"
    (Eval_reference.is_unit_success
       (eval_un (spending_ctx ~signatories:[ "ben" ] ~datum:false "ben")));
  assert_bool "_ also accepts a context with a datum"
    (Eval_reference.is_unit_success
       (eval_un (spending_ctx ~signatories:[ "ben" ] ~datum:true "ben")));
  assert_bool "the signer still gates under _"
    (Eval_reference.is_failure
       (eval_un (spending_ctx ~signatories:[ "cust" ] ~datum:false "ben")))

(** The scoping rules: an unresolved name is an error (never a literal), a
    name bound twice is reported at the later binding, every binding is
    read, and the path to every read value is written in the source. *)
let test_narrowing_scoping _ =
  let goal = "\n:- residual_sc.\n" in
  assert_c7_located_error ~label:"narrowing unresolved name"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, _)),\n\
       tx(Ctx, Tx),\n\
       signatories(Tx, Signers), member(Beneficiary, Signers)."
      ^ goal )
    ~line:5 "no datum or redeemer narrowing binds";
  assert_c7_located_error ~label:"narrowing name bound twice"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_Ref, just(D))),\n\
       datum(D, r(Beneficiary, _)),\n\
       redeemer(Ctx, s(Beneficiary)),\n\
       tx(Ctx, Tx),\n\
       signatories(Tx, Signers), member(Beneficiary, Signers)."
      ^ goal )
    ~line:5 "bound twice";
  assert_c7_located_error ~label:"narrowing unused datum field"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_Ref, just(D))),\n\
       datum(D, vesting_datum(Beneficiary, Deadline)),\n\
       tx(Ctx, Tx),\n\
       signatories(Tx, Signers), member(Beneficiary, Signers)."
      ^ goal )
    ~line:4 "never read";
  assert_c7_located_error ~label:"narrowing unused path binding"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, _)),\n\
       tx(Ctx, Tx)."
      ^ goal )
    ~line:4 "never read";
  assert_c7_located_error ~label:"narrowing member without signatories"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, _)),\n\
       member(\"ben\", Signers)."
      ^ goal )
    ~line:4 "signatories(Tx, Signers); state that goal";
  assert_c7_located_error ~label:"narrowing comparison without validity_from"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, _)),\n\
       From >= 5."
      ^ goal )
    ~line:4 "state validity_from(Tx, From)";
  assert_c7_located_error ~label:"narrowing kind conflict"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_Ref, just(D))),\n\
       datum(D, v(B, T)),\n\
       tx(Ctx, Tx),\n\
       signatories(Tx, Signers), member(B, Signers),\n\
       validity_from(Tx, From), From >= B."
      ^ goal )
    ~line:7 "read both as a public key hash";
  assert_c7_located_error ~label:"narrowing path value in member"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, _)),\n\
       tx(Ctx, Tx),\n\
       signatories(Tx, Signers), member(Tx, Signers)."
      ^ goal )
    ~line:5 "member compares public key hashes";
  assert_c7_located_error ~label:"narrowing wrong comparison left side"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, _)),\n\
       tx(Ctx, Tx),\n\
       validity_from(Tx, From), Other >= 5."
      ^ goal )
    ~line:5 "is not it";
  assert_c7_located_error ~label:"narrowing wrong context name"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, _)),\n\
       tx(Other, Tx)."
      ^ goal )
    ~line:4 "the argument is Ctx"

(** The three removed declarations are gone from this surface, and refusing
    them points at the narrowing spelling rather than at the old one. *)
let test_narrowing_declarations_removed _ =
  let goal = "\n:- residual_sc.\n" in
  assert_c7_located_error ~label:"narrowing refuses :- purpose"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       :- purpose(spending).\n\
       script(Ctx, spending(_, _))"
      ^ goal )
    ~line:3 "the purpose is the narrowing";
  (try
     ignore
       (Surface.compile
          ( ":- plutus(v3).\n\
             :- context(Ctx).\n\
             script(Ctx, spending(_, _)),\n\
             datum_type(v, b(B)::bytes)."
            ^ goal ));
     assert_failure "syntax-invalid narrowing datum_type should reject"
   with Invalid_argument msg ->
     assert_bool "narrowing datum_type stops at canonical syntax"
       (contains_substr msg "CLOG-LC2-E-PARSE");
     assert_bool "narrowing datum_type parse error is precisely located"
       (contains_substr msg "CardaLog-surface-residual:4:19");
     assert_bool "narrowing datum_type keeps the canonical parser message"
       (contains_substr msg "expected `,` or `)` between terms"));
  assert_c7_located_error ~label:"narrowing refuses the datum ignore marker"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, _)),\n\
       datum(_)."
      ^ goal )
    ~line:4 "the earlier views";
  assert_c7_located_error ~label:"narrowing refuses the redeemer declaration"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, _)),\n\
       redeemer(_)."
      ^ goal )
    ~line:4 "the redeemer declaration is the record view's";
  assert_c7_located_error ~label:"narrowing refuses redeemer(Ctx, _)"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, _)),\n\
       redeemer(Ctx, _)."
      ^ goal )
    ~line:4 "no ignore marker";
  assert_c7_located_error ~label:"narrowing refuses the old legs"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, _)),\n\
       tx_signed_by(ben)."
      ^ goal )
    ~line:4 "hide the path";
  assert_c7_located_error ~label:"narrowing requires the context declaration"
    (":- plutus(v3).\nscript(Ctx, spending(_, _))." ^ goal)
    ~line:1 "does not name its script argument";
  assert_c7_located_error ~label:"narrowing requires the script narrowing"
    (":- plutus(v3).\n:- context(Ctx)." ^ goal)
    ~line:2 "does not narrow its script purpose";
  assert_c7_located_error ~label:"narrowing narrows once"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, _)),\n\
       script(Ctx, minting(_))."
      ^ goal )
    ~line:4 "narrowed twice"

(** The script narrowing is checked against the shared Ledger_v3 vocabulary:
    unknown variants, wrong arities, and unbinddable fields are located
    errors whose text comes from the shared shape, not a local copy. *)
let test_narrowing_variant_vocabulary _ =
  let goal = "\n:- residual_sc.\n" in
  assert_c7_located_error ~label:"narrowing unknown variant"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, staking(_))."
      ^ goal )
    ~line:3 "six V3 ScriptInfo variants";
  assert_c7_located_error ~label:"narrowing variant arity"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(just(D)))."
      ^ goal )
    ~line:3 "the pattern has 1";
  assert_c7_located_error ~label:"narrowing unbinddable ref"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(Ref, _))."
      ^ goal )
    ~line:3 "no leg reads it yet";
  assert_c7_located_error ~label:"narrowing refuses requiring Nothing"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, nothing))."
      ^ goal )
    ~line:3 "cannot prove Nothing";
  assert_c7_located_error ~label:"narrowing refuses a record inside just"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, just(vesting_datum(B, T))))."
      ^ goal )
    ~line:3 "narrows the record, not the Maybe";
  assert_c7_located_error ~label:"narrowing just without a datum goal"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, just(D))),\n\
       tx(Ctx, Tx),\n\
       signatories(Tx, S), member(\"ben\", S)."
      ^ goal )
    ~line:3 "follow it with datum(D, name(Fields))";
  assert_c7_located_error ~label:"narrowing datum without just"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, _)),\n\
       datum(D, v(B)),\n\
       tx(Ctx, Tx),\n\
       signatories(Tx, S), member(B, S)."
      ^ goal )
    ~line:4 "write just(D)"

(** All six V3 purposes gate, with the variant list, tags and arities taken
    from Ledger_v3: each bare narrowing accepts a context carrying its own
    ScriptInfo variant and rejects a Spending one (and vice versa). This is
    [declare_purpose] doing what the work order says it exists for. *)
let test_narrowing_six_purposes_gate _ =
  let module LV = Cabol_common.Ledger_v3 in
  let variants = LV.script_info in
  let pattern (v : LV.variant_def) =
    Printf.sprintf "%s(%s)"
      (String.lowercase_ascii v.LV.variant_name)
      (String.concat ", " (List.map (fun _ -> "_") v.LV.variant_fields))
  in
  let source (v : LV.variant_def) =
    Printf.sprintf ":- plutus(v3).\n:- context(Ctx).\nscript(Ctx, %s).\n\
                    :- residual_sc.\n"
      (pattern v)
  in
  (* A context whose ScriptInfo is exactly this variant: the gate checks the
     tag and the arity, so dummy fields carry the right shape. *)
  let variant_ctx (v : LV.variant_def) =
    let fields =
      List.init (List.length v.LV.variant_fields)
        (fun _ -> U.B (Bytes.of_string "field"))
    in
    record_with_script_context_field ~index:2
      (U.Constr (Z.of_int v.LV.variant_tag, fields))
      (record_vesting_context ~beneficiary:"x" ~deadline:0 ~signatories:[]
         ~validity_lower:0)
  in
  let spending_ctx =
    record_vesting_context ~beneficiary:"ben" ~deadline:0
      ~signatories:[ "ben" ] ~validity_lower:0
  in
  List.iter
    (fun (v : LV.variant_def) ->
      let arts =
        assert_surface_residual_artifacts
          ~label:("narrowing gate " ^ v.LV.variant_name)
          (Surface.compile (source v))
      in
      let label = v.LV.variant_name in
      assert_bool
        (Printf.sprintf "%s: accepts its own variant" label)
        (Eval_reference.is_unit_success
           (Eval_reference.evaluate_validator_with_data arts (variant_ctx v)));
      if not (String.equal label "Spending") then
        assert_bool
          (Printf.sprintf "%s: rejects a Spending context" label)
          (Eval_reference.is_failure
             (Eval_reference.evaluate_validator_with_data arts spending_ctx)))
    variants;
  (* The purpose gate is real in both directions: the spending program
     rejects a Minting context. *)
  let spending_arts =
    assert_surface_residual_artifacts ~label:"narrowing gate Spending"
      (Surface.compile (source (List.find (fun (v : LV.variant_def) ->
           String.equal v.LV.variant_name "Spending") variants)))
  in
  assert_bool "Spending: rejects a Minting context"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data spending_arts
          (Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
             ~validity_lower:0
             (Cabol_kernel.Sc_fixture.Minting
                { currency_symbol = "pol"; redeemer_int = 0;
                  lovelace_have = 0; lovelace_need = 0 }))))

(** Redeemer paths, bare and record, with kinds inferred from use: one
    artifact serves every redeemer, and nothing is baked into the text. *)
let test_narrowing_redeemer_paths _ =
  let bare_source =
    ":- plutus(v3).\n\
     :- context(Ctx).\n\
     script(Ctx, spending(_, _)),\n\
     redeemer(Ctx, K),\n\
     tx(Ctx, Tx),\n\
     signatories(Tx, Signers), member(K, Signers),\n\
     :- residual_sc.\n"
  in
  let bare_arts =
    assert_surface_residual_artifacts ~label:"narrowing redeemer bare"
      (Surface.compile bare_source)
  in
  assert_bool "the redeemer route bakes no key in (ben = 62656e)"
    (not (contains_substr bare_arts.Backend_artifacts.uplc_text "62656e"));
  assert_bool "the redeemer route bakes no key in (cust = 63757374)"
    (not (contains_substr bare_arts.Backend_artifacts.uplc_text "63757374"));
  let ctx who signatories =
    record_with_script_context_field ~index:1 (record_redeemer_bytes who)
      (record_vesting_context ~beneficiary:"unused" ~deadline:0 ~signatories
         ~validity_lower:0)
  in
  let eval c = Eval_reference.evaluate_validator_with_data bare_arts c in
  assert_bool "redeemer ben, ben signs: accept"
    (Eval_reference.is_unit_success (eval (ctx "ben" [ "ben" ])));
  assert_bool "redeemer ben, cust signs: reject"
    (Eval_reference.is_failure (eval (ctx "ben" [ "cust" ])));
  assert_bool "same artifact, redeemer cust, cust signs: accept"
    (Eval_reference.is_unit_success (eval (ctx "cust" [ "cust" ])));
  (* The same inference reads the redeemer as an integer when the use is a
     comparison: the artifact follows the redeemer's time, not a source
     constant. *)
  let int_source =
    ":- plutus(v3).\n\
     :- context(Ctx).\n\
     script(Ctx, spending(_, _)),\n\
     redeemer(Ctx, T),\n\
     tx(Ctx, Tx),\n\
     validity_from(Tx, From), From >= T,\n\
     :- residual_sc.\n"
  in
  let int_arts =
    assert_surface_residual_artifacts ~label:"narrowing redeemer int"
      (Surface.compile int_source)
  in
  let int_ctx ~redeemer ~validity_lower =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
      ~validity_lower
      (Cabol_kernel.Sc_fixture.Spending
         { tx_id = "tx"; out_index = 0; redeemer_int = redeemer;
           deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = "unused" })
  in
  assert_bool "redeemer as the deadline: accept on time"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data int_arts
          (int_ctx ~redeemer:1000 ~validity_lower:1000)));
  assert_bool "redeemer as the deadline: reject early"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data int_arts
          (int_ctx ~redeemer:1000 ~validity_lower:999)));
  (* The record form with a skipped position: field 0 is [_], field 1 carries
     the key, and the verdict follows field 1. *)
  let record_source =
    ":- plutus(v3).\n\
     :- context(Ctx).\n\
     script(Ctx, spending(_, _)),\n\
     redeemer(Ctx, claim(_, K)),\n\
     tx(Ctx, Tx),\n\
     signatories(Tx, Signers), member(K, Signers),\n\
     :- residual_sc.\n"
  in
  let record_arts =
    assert_surface_residual_artifacts ~label:"narrowing redeemer record"
      (Surface.compile record_source)
  in
  let rctx who signatories =
    record_with_script_context_field ~index:1 (record_redeemer_record who)
      (record_vesting_context ~beneficiary:"unused" ~deadline:0 ~signatories
         ~validity_lower:0)
  in
  assert_bool "record redeemer ben, ben signs: accept"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data record_arts
          (rctx "ben" [ "ben" ])));
  assert_bool "record redeemer ben, cust signs: reject"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data record_arts
          (rctx "ben" [ "cust" ])))

(** The version seam is the narrowing view's too: V1/V2 reach the backend
    and are refused there with BE-E011. *)
let test_narrowing_version_seam _ =
  let source version =
    Printf.sprintf
      ":- plutus(%s).\n:- context(Ctx).\nscript(Ctx, spending(_, _)).\n\
       :- residual_sc.\n"
      version
  in
  List.iter
    (fun version ->
      let out = Surface.compile (source version) in
      assert_bool
        (Printf.sprintf "narrowing plutus(%s): no artifacts" version)
        (out.artifacts = None);
      match
        List.find_opt
          (fun d -> String.equal d.Diagnostic.code "BE-E011")
          out.diagnostics
      with
      | None ->
          assert_failure
            (Printf.sprintf "narrowing plutus(%s): expected BE-E011" version)
      | Some d ->
          assert_bool
            (Printf.sprintf "narrowing plutus(%s): refusal from the backend"
               version)
            (d.Diagnostic.origin = Diagnostic.Backend))
    [ "v1"; "v2" ];
  ignore
    (assert_surface_residual_artifacts ~label:"narrowing v3"
       (Surface.compile (source "v3")))

(** Minting under the narrowing: a policy that requires the redeemer's
    signature, the mint facts, and the authority leg — with mint facts under
    spending a located error, because the facts claim what the narrowing
    disproves. *)
let test_narrowing_minting _ =
  let signature_source =
    ":- plutus(v3).\n\
     :- context(Ctx).\n\
     script(Ctx, minting(_)),\n\
     redeemer(Ctx, K),\n\
     tx(Ctx, Tx),\n\
     signatories(Tx, Signers), member(K, Signers),\n\
     :- residual_sc.\n"
  in
  let sig_arts =
    assert_surface_residual_artifacts ~label:"narrowing minting signature"
      (Surface.compile signature_source)
  in
  let minting_ctx who signatories =
    record_with_script_context_field ~index:1 (record_redeemer_bytes who)
      (Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
         ~validity_lower:0
         (Cabol_kernel.Sc_fixture.Minting
            { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
              lovelace_need = 0 }))
  in
  let eval c = Eval_reference.evaluate_validator_with_data sig_arts c in
  assert_bool "minting: redeemer ben, ben signs: accept"
    (Eval_reference.is_unit_success (eval (minting_ctx "ben" [ "ben" ])));
  assert_bool "minting: redeemer ben, cust signs: reject"
    (Eval_reference.is_failure (eval (minting_ctx "ben" [ "cust" ])));
  assert_bool "minting policy rejects a Spending context"
    (Eval_reference.is_failure
       (eval
          (record_with_script_context_field ~index:1
             (record_redeemer_bytes "ben")
             (record_vesting_context ~beneficiary:"ben" ~deadline:0
                ~signatories:[ "ben" ] ~validity_lower:2000))));
  let mint_source =
    ":- plutus(v3).\n\
     :- context(Ctx).\n\
     script(Ctx, minting(_)),\n\
     mints_exactly_one.\n\
     :- residual_sc.\n"
  in
  let mint_arts =
    assert_surface_residual_artifacts ~label:"narrowing mint one"
      (Surface.compile mint_source)
  in
  let mint_ctx entries =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries)
      (Cabol_kernel.Sc_fixture.Minting
         { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
           lovelace_need = 0 })
  in
  let meval c = Eval_reference.evaluate_validator_with_data mint_arts c in
  assert_bool "narrowing mint: exactly one token accepts"
    (Eval_reference.is_unit_success
       (meval (mint_ctx [ ("pol", [ ("nft", 1) ]) ])));
  assert_bool "narrowing mint: quantity two rejects"
    (Eval_reference.is_failure
       (meval (mint_ctx [ ("pol", [ ("nft", 2) ]) ])));
  assert_bool "narrowing mint: empty mint rejects"
    (Eval_reference.is_failure (meval (mint_ctx [])));
  let authority_source =
    ":- plutus(v3).\n\
     :- context(Ctx).\n\
     script(Ctx, minting(_)),\n\
     authority_spent(\"auth\", 0).\n\
     :- residual_sc.\n"
  in
  let authority_arts =
    assert_surface_residual_artifacts ~label:"narrowing mint authority"
      (Surface.compile authority_source)
  in
  let authority_ctx refs =
    Cabol_kernel.Sc_fixture.to_script_context_data ~input_refs:refs
      (Cabol_kernel.Sc_fixture.Minting
         { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
           lovelace_need = 0 })
  in
  assert_bool "narrowing authority: the reference spent once accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data authority_arts
          (authority_ctx [ ("auth", 0) ])));
  assert_bool "narrowing authority: reference not spent rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data authority_arts
          (authority_ctx [])));
  assert_c7_located_error ~label:"narrowing mint facts under spending"
    ( ":- plutus(v3).\n\
       :- context(Ctx).\n\
       script(Ctx, spending(_, _)),\n\
       mints_exactly_one."
      ^ "\n:- residual_sc.\n" )
    ~line:4 "claim the Minting purpose"

(** The comma and the dot spell one conjunction: the design's multi-line
    comma body and the one-fact-per-line body compile to the same program. *)
let test_narrowing_terminator_freedom _ =
  let dotted =
    ":- plutus(v3).\n\
     :- context(Ctx).\n\
     script(Ctx, spending(_Ref, just(D))).\n\
     datum(D, vesting_datum(Beneficiary, Deadline)).\n\
     tx(Ctx, Tx).\n\
     signatories(Tx, Signers), member(Beneficiary, Signers).\n\
     validity_from(Tx, From), From >= Deadline.\n\
     :- residual_sc.\n"
  in
  let comma_arts =
    assert_surface_residual_artifacts ~label:"narrowing commas"
      (Surface.compile narrowing_vesting_source)
  in
  let dotted_arts =
    assert_surface_residual_artifacts ~label:"narrowing dots"
      (Surface.compile dotted)
  in
  assert_equal ~msg:"comma and dot bodies are one program"
    comma_arts.Backend_artifacts.uplc_text
    dotted_arts.Backend_artifacts.uplc_text

(** A bare narrowing is a complete program: the purpose gate alone, which is
    what [declare_purpose] exists for. *)
let test_narrowing_bare_gate _ =
  let source =
    ":- plutus(v3).\n\
     :- context(Ctx).\n\
     script(Ctx, spending(_, _)).\n\
     :- residual_sc.\n"
  in
  let arts =
    assert_surface_residual_artifacts ~label:"narrowing bare spending gate"
      (Surface.compile source)
  in
  let eval c = Eval_reference.evaluate_validator_with_data arts c in
  assert_bool "bare spending gate accepts a spending context"
    (Eval_reference.is_unit_success
       (eval
          (record_vesting_context ~beneficiary:"ben" ~deadline:0
             ~signatories:[] ~validity_lower:0)));
  assert_bool "bare spending gate rejects a Minting context"
    (Eval_reference.is_failure
       (eval
          (Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
             ~validity_lower:0
             (Cabol_kernel.Sc_fixture.Minting
                { currency_symbol = "pol"; redeemer_int = 0;
                  lovelace_have = 0; lovelace_need = 0 }))))

(** The WO boundary: the narrowing view supersedes the record view as the
    preferred spelling but changes none of the earlier routes — the record
    view, C7 and the plain legs still build, each to its own program. *)
let test_narrowing_previous_surfaces_still_build _ =
  let record_arts =
    assert_surface_residual_artifacts ~label:"record view still compiles"
      (Surface.compile record_vesting_source)
  in
  let c7_arts =
    assert_surface_residual_artifacts ~label:"C7 still compiles"
      (Surface.compile c7_datum_source)
  in
  let plain_arts =
    assert_surface_residual_artifacts ~label:"plain legs still compile"
      (Surface.compile "tx_signed_by(ben).\ntx_lower_bound(1000).\n\
                        :- residual_sc.\n")
  in
  let narrowing_arts =
    assert_surface_residual_artifacts ~label:"narrowing vesting"
      (Surface.compile narrowing_vesting_source)
  in
  let texts =
    [ record_arts.Backend_artifacts.uplc_text;
      c7_arts.Backend_artifacts.uplc_text;
      plain_arts.Backend_artifacts.uplc_text;
      narrowing_arts.Backend_artifacts.uplc_text ]
  in
  assert_equal ~msg:"the four surfaces build four distinct programs"
    (List.length texts)
    (List.length (List.sort_uniq String.compare texts))

(** MINUS: member/2 already states the query. The narrowing program without
    [:- residual_sc.] must compile; it must not fail "requires :- residual_sc". *)
let test_member_without_residual_sc _ =
  let source =
    ":- plutus(v3).\n\
     :- context(Ctx).\n\
     script(Ctx, spending(_Ref, just(D))),\n\
     datum(D, vesting_datum(Beneficiary, Deadline)),\n\
     tx(Ctx, Tx),\n\
     signatories(Tx, Signers), member(Beneficiary, Signers),\n\
     validity_from(Tx, From), From >= Deadline.\n"
  in
  let out = Surface.compile source in
  (match out.diagnostics with
  | diags ->
      assert_bool "member/2 without residual_sc must not require :- residual_sc"
        (not
           (List.exists
              (fun d ->
                contains_substr (String.lowercase_ascii d.Diagnostic.message)
                  "requires :- residual_sc")
              diags)));
  let arts =
    assert_surface_residual_artifacts ~label:"member/2 without residual_sc" out
  in
  assert_bool "the test beneficiary is not baked in"
    (not (contains_substr arts.Backend_artifacts.uplc_text "62656e"));
  let eval ctx = Eval_reference.evaluate_validator_with_data arts ctx in
  assert_bool "member/2 without residual_sc accepts datum ben signed by ben"
    (Eval_reference.is_unit_success
       (eval
          (record_vesting_context ~beneficiary:"ben" ~deadline:1000
             ~signatories:[ "ben" ] ~validity_lower:2000)));
  assert_bool "member/2 without residual_sc rejects the wrong signer"
    (Eval_reference.is_failure
       (eval
          (record_vesting_context ~beneficiary:"ben" ~deadline:1000
             ~signatories:[ "cust" ] ~validity_lower:2000)));
  (* Limit removal, 2026-10-14: membership reads the whole signatory list. *)
  let ninth = "s9" in
  let nine =
    [ "s1"; "s2"; "s3"; "s4"; "s5"; "s6"; "s7"; "s8"; ninth ]
  in
  assert_bool "nine signers accept when the beneficiary is last"
    (Eval_reference.is_unit_success
       (eval
          (record_vesting_context ~beneficiary:ninth ~deadline:1000
             ~signatories:nine ~validity_lower:2000)))

(** PLUS: the design example with [:- residual_sc.] still compiles. *)
let test_member_with_residual_sc_still_compiles _ =
  ignore
    (assert_surface_residual_artifacts ~label:"member/2 with residual_sc sugar"
       (Surface.compile narrowing_vesting_source))

let minting_script_context () =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
    ~validity_lower:0
    (Cabol_kernel.Sc_fixture.Minting
       { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
         lovelace_need = 0 })

let spending_script_context () =
  record_vesting_context ~beneficiary:"ben" ~deadline:0 ~signatories:[]
    ~validity_lower:0

(** PLUS: FC00 [always_accept.] / [accept.] is a unit residual with the S-02
    Spending gate. MINUS: it is not a special-case record-view error. *)
let test_always_accept_fc00_unit_residual _ =
  let eval_src label source =
    let arts =
      assert_surface_residual_artifacts ~label (Surface.compile source)
    in
    let eval ctx = Eval_reference.evaluate_validator_with_data arts ctx in
    assert_bool (label ^ ": spending accepts")
      (Eval_reference.is_unit_success (eval (spending_script_context ())));
    assert_bool (label ^ ": S-02 rejects minting")
      (Eval_reference.is_failure (eval (minting_script_context ())));
    arts
  in
  ignore (eval_src "always_accept." "always_accept.\n");
  ignore (eval_src "always_accept. with residual_sc sugar"
            "always_accept.\n:- residual_sc.\n");
  ignore (eval_src "accept." "accept.\n");
  ignore
    (eval_src "record-view always_accept"
       ":- plutus(v3).\n\
        :- purpose(spending).\n\
        always_accept.\n")

module Cardalog_syntax = Cardalog.Syntax

let syntax_parse_ok source =
  match Cardalog_syntax.parse ~filename:"syntax-test.clog" source with
  | Ok program -> program
  | Error error ->
      assert_failure ("unexpected syntax error: "
                      ^ Cardalog_syntax.format_error error)

let syntax_assert_error ~source ~contains =
  match Cardalog_syntax.parse ~filename:"syntax-test.clog" source with
  | Ok _ -> assert_failure ("expected syntax error containing " ^ contains)
  | Error error ->
      let message = Cardalog_syntax.format_error error in
      assert_bool
        ("syntax error should contain " ^ contains ^ "; got " ^ message)
        (contains_substr message contains);
      error

let assert_error_span ~source ~contains ~start_line ~start_column ~end_line
    ~end_column =
  let error = syntax_assert_error ~source ~contains in
  assert_equal "syntax-test.clog" error.span.start_pos.filename;
  assert_equal start_line error.span.start_pos.line;
  assert_equal start_column error.span.start_pos.column;
  assert_equal end_line error.span.end_pos.line;
  assert_equal end_column error.span.end_pos.column;
  error

let assert_lower_snake_case_error ~source ~start_column ~end_column =
  assert_error_span ~source ~contains:"lower_snake_case" ~start_line:1
    ~start_column ~end_line:1 ~end_column

let test_syntax_lower_snake_case_valid_names _ =
  let program =
    syntax_parse_ok
      "pred tx_signatory(p2pkh::in, phase_2::out) is det.\n\
       tx_signatory(p2pkh_value, wrap_2(foo_3)).\n"
  in
  assert_equal 2 (List.length program)

let test_syntax_lower_snake_case_predicate_names _ =
  let invalid_names = [ "camelCase"; "trailing_"; "double__gap"; "CamelCase" ] in
  List.iter
    (fun name ->
      ignore
        (syntax_assert_error
           ~source:(Printf.sprintf "pred %s(integer::in) is det.\n" name)
           ~contains:"lower_snake_case"))
    invalid_names;
  let error =
    assert_lower_snake_case_error
      ~source:"pred camelCase(integer::in) is det.\n" ~start_column:6
      ~end_column:15
  in
  assert_bool "predicate diagnostic names the invalid identifier"
    (contains_substr error.message "invalid predicate name `camelCase`")

let test_syntax_lower_snake_case_predicate_usage _ =
  ignore
    (assert_error_span
       ~source:
         "pred p(integer::in) is det.\n\
          p(X) :- camelCase(X).\n"
       ~contains:"lower_snake_case" ~start_line:2 ~start_column:9
       ~end_line:2 ~end_column:18);
  ignore
    (syntax_assert_error
       ~source:
         "pred p(integer::in) is det.\n\
          p(X) :- CamelCase(X).\n"
       ~contains:"lower_snake_case")

let test_syntax_lower_snake_case_terms_and_types _ =
  ignore
    (assert_error_span
       ~source:
         "pred p(camelCase::in) is det.\n"
       ~contains:"lower_snake_case" ~start_line:1 ~start_column:8
       ~end_line:1 ~end_column:17);
  ignore
    (syntax_assert_error
       ~source:
         "pred p(integer::in) is det.\n\
          p(camelCase).\n"
       ~contains:"lower_snake_case");
  ignore
    (assert_error_span
       ~source:
         "pred p(integer::in) is det.\n\
          p(CamelCase(X)).\n"
       ~contains:"lower_snake_case" ~start_line:2 ~start_column:3
       ~end_line:2 ~end_column:12);
  ignore
    (assert_error_span
       ~source:
         "pred p(integer::in) is det.\n\
          p(_functor(X)).\n"
       ~contains:"lower_snake_case" ~start_line:2 ~start_column:3
       ~end_line:2 ~end_column:11);
  ignore
    (syntax_assert_error
       ~source:
         "pred p(integer::in) is det.\n\
          p(double__gap).\n"
       ~contains:"lower_snake_case")

let test_syntax_lower_snake_case_comparison_and_aggregate _ =
  ignore
    (assert_error_span
       ~source:
         "pred p(integer::in) is det.\n\
          q(X) :- foo(X) >= CamelCase(X).\n"
       ~contains:"lower_snake_case" ~start_line:2 ~start_column:19
       ~end_line:2 ~end_column:28);
  ignore
    (assert_error_span
       ~source:"?- count(CamelCase(X), C).\n" ~contains:"lower_snake_case"
       ~start_line:1 ~start_column:10 ~end_line:1 ~end_column:19)

let syntax_term_equal
    (left : Cardalog_syntax.term Cardalog_syntax.located)
    (right : Cardalog_syntax.term Cardalog_syntax.located) =
  let rec equal
      (left : Cardalog_syntax.term Cardalog_syntax.located)
      (right : Cardalog_syntax.term Cardalog_syntax.located) =
    match (left.node, right.node) with
    | Cardalog_syntax.Atom a, Cardalog_syntax.Atom b -> String.equal a b
    | Variable a, Variable b -> String.equal a b
    | Integer_literal a, Integer_literal b -> Z.equal a b
    | String_literal a, String_literal b -> String.equal a b
    | Compound a, Compound b ->
        String.equal a.name.node b.name.node
        && List.length a.arguments = List.length b.arguments
        && List.for_all2 equal a.arguments b.arguments
    | _ -> false
  in
  equal left right

let syntax_atom_equal
    (left : Cardalog_syntax.atom Cardalog_syntax.located)
    (right : Cardalog_syntax.atom Cardalog_syntax.located) =
  String.equal left.node.predicate.node right.node.predicate.node
  && List.length left.node.arguments = List.length right.node.arguments
  && List.for_all2 syntax_term_equal left.node.arguments right.node.arguments

let syntax_goal_equal
    (left : Cardalog_syntax.goal Cardalog_syntax.located)
    (right : Cardalog_syntax.goal Cardalog_syntax.located) =
  Bool.equal left.node.negated right.node.negated
  && syntax_atom_equal left.node.atom right.node.atom

let syntax_statement_equal
    (left : Cardalog_syntax.statement Cardalog_syntax.located)
    (right : Cardalog_syntax.statement Cardalog_syntax.located) =
  match (left.node, right.node) with
  | Cardalog_syntax.Predicate a, Predicate b ->
      String.equal a.name.node b.name.node
      && List.length a.arguments = List.length b.arguments
      && List.for_all2
           (fun (x : Cardalog_syntax.argument Cardalog_syntax.located)
                (y : Cardalog_syntax.argument Cardalog_syntax.located) ->
             x.node.typ.node = y.node.typ.node
             && x.node.mode.node = y.node.mode.node)
           a.arguments b.arguments
      && a.determinism.node = b.determinism.node
  | Fact a, Fact b -> syntax_atom_equal a b
  | Rule a, Rule b ->
      syntax_atom_equal a.head b.head
      && List.length a.body = List.length b.body
      && List.for_all2 syntax_goal_equal a.body b.body
  | Query a, Query b ->
      List.length a = List.length b && List.for_all2 syntax_goal_equal a b
  | _ -> false

let syntax_program_equal left right =
  List.length left = List.length right
  && List.for_all2 syntax_statement_equal left right

let test_syntax_declarations _ =
  let source =
    "pred p(integer::in, string::out) is det.\n\
     pred q(integer::out, string::in) is semidet.\n\
     pred r(integer::in) is multi.\n\
     pred s(string::out) is nondet.\n"
  in
  let program = syntax_parse_ok source in
  assert_equal 4 (List.length program);
  let modes_and_dets =
    List.map
      (fun (statement : Cardalog_syntax.statement Cardalog_syntax.located) ->
        match statement.node with
        | Cardalog_syntax.Predicate declaration ->
            ( List.map
                (fun (arg : Cardalog_syntax.argument Cardalog_syntax.located) ->
                  arg.node.mode.node)
                declaration.arguments,
              declaration.determinism.node )
        | _ -> assert_failure "expected only predicate declarations")
      program
  in
  assert_equal
    [ ([ Cardalog_syntax.In; Cardalog_syntax.Out ], Cardalog_syntax.Det);
      ([ Cardalog_syntax.Out; Cardalog_syntax.In ], Cardalog_syntax.Semidet);
      ([ Cardalog_syntax.In ], Cardalog_syntax.Multi);
      ([ Cardalog_syntax.Out ], Cardalog_syntax.Nondet) ]
    modes_and_dets

let test_syntax_terms_and_horn _ =
  let source =
    "% comments are line-oriented\n\
     pred authorized(integer::in, string::out) is semidet.\n\
     authorized(-123456789012345678901234567890, \"alice\\n\\\\quoted\\\"\").\n\
     sample(foo(bar(1), _), \"hello\\tworld\").\n\
     allowed(X, Name) :- authorized(X, Name), not blocked(Name).\n\
     ?- allowed(1, Who), not forbidden(Who).\n"
  in
  let program = syntax_parse_ok source in
  assert_equal 5 (List.length program);
  (match (List.nth program 1).node with
  | Cardalog_syntax.Fact atom ->
      (match List.nth atom.node.arguments 0 with
      | { node = Integer_literal value; _ } ->
          assert_equal
            ~printer:(fun value -> value)
            "-123456789012345678901234567890" (Z.to_string value)
      | _ -> assert_failure "expected arbitrary-size integer");
      (match List.nth atom.node.arguments 1 with
      | { node = String_literal value; _ } ->
          assert_equal "alice\n\\quoted\"" value
      | _ -> assert_failure "expected escaped string")
  | _ -> assert_failure "expected fact");
  (match (List.nth program 3).node with
  | Cardalog_syntax.Rule rule ->
      assert_equal 2 (List.length rule.body);
      assert_bool "second rule goal is negated"
        (List.nth rule.body 1).node.negated
  | _ -> assert_failure "expected multi-goal rule");
  (match (List.nth program 4).node with
  | Cardalog_syntax.Query goals ->
      assert_equal 2 (List.length goals);
      assert_bool "query has negation" (List.nth goals 1).node.negated
  | _ -> assert_failure "expected source query")

let test_syntax_preserves_source_order _ =
  let source =
    "pred triple(integer::in, string::out, named::in) is det.\n\
     triple(first, second, third).\n\
     wrapper(first(second, third, fourth), fifth, sixth).\n"
  in
  let first = syntax_parse_ok source in
  let extract_arguments
      (statement : Cardalog_syntax.statement Cardalog_syntax.located) =
    match statement.node with
    | Cardalog_syntax.Predicate declaration ->
        List.map
          (fun (argument : Cardalog_syntax.argument Cardalog_syntax.located) ->
            argument.node.typ.node)
          declaration.arguments
    | Cardalog_syntax.Fact atom ->
        List.map
          (fun (term : Cardalog_syntax.term Cardalog_syntax.located) ->
            match term.node with
            | Cardalog_syntax.Atom name -> Cardalog_syntax.Named name
            | _ -> assert_failure "expected atom argument")
          atom.node.arguments
    | _ -> assert_failure "expected predicate declaration or fact"
  in
  let compound_arguments
      (statement : Cardalog_syntax.statement Cardalog_syntax.located) =
    match statement.node with
    | Cardalog_syntax.Fact atom ->
        (match List.nth atom.node.arguments 0 with
        | { node = Cardalog_syntax.Compound { arguments; _ }; _ } ->
            List.map
              (fun (term : Cardalog_syntax.term Cardalog_syntax.located) ->
                match term.node with
                | Cardalog_syntax.Atom name -> name
                | _ -> assert_failure "expected compound atom argument")
              arguments
        | _ -> assert_failure "expected compound term")
    | _ -> assert_failure "expected fact"
  in
  assert_equal
    [ Cardalog_syntax.Integer; Cardalog_syntax.String;
      Cardalog_syntax.Named "named" ]
    (extract_arguments (List.nth first 0));
  assert_equal
    [ Cardalog_syntax.Named "first"; Cardalog_syntax.Named "second";
      Cardalog_syntax.Named "third" ]
    (extract_arguments (List.nth first 1));
  assert_equal
    [ "second"; "third"; "fourth" ]
    (compound_arguments
       (syntax_parse_ok "wrapper(first(second, third, fourth), fifth, sixth).\n"
       |> List.hd));
  let second = syntax_parse_ok (Cardalog_syntax.pretty first) in
  assert_equal
    (Cardalog_syntax.pretty first)
    (Cardalog_syntax.pretty second);
  assert_equal
    [ "second"; "third"; "fourth" ]
    (compound_arguments
       (List.nth (syntax_parse_ok (Cardalog_syntax.pretty first)) 2))

let test_syntax_nested_spans _ =
  let program =
    syntax_parse_ok
      "pred p(integer::in) is det.\n\
       outer(inner(7), X).\n\
       ?- not outer(inner(7), X).\n"
  in
  let declaration_span = (List.nth program 0).span in
  assert_equal "syntax-test.clog" declaration_span.start_pos.filename;
  assert_equal 1 declaration_span.start_pos.line;
  assert_equal 1 declaration_span.start_pos.column;
  assert_equal 1 declaration_span.end_pos.line;
  assert_equal 28 declaration_span.end_pos.column;
  let fact =
    match (List.nth program 1).node with
    | Cardalog_syntax.Fact atom -> atom
    | _ -> assert_failure "expected fact"
  in
  assert_equal 2 fact.span.start_pos.line;
  assert_equal 1 fact.span.start_pos.column;
  assert_equal 19 fact.span.end_pos.column;
  (match List.nth fact.node.arguments 0 with
  | { node = Compound { name; arguments }; span } ->
      assert_equal "inner" name.node;
      assert_equal 2 span.start_pos.line;
      assert_equal 15 span.end_pos.column;
      assert_equal 1 (List.length arguments)
  | _ -> assert_failure "expected located nested compound");
  let query_goal =
    match (List.nth program 2).node with
    | Cardalog_syntax.Query goals -> List.hd goals
    | _ -> assert_failure "expected query"
  in
  assert_equal 3 query_goal.span.start_pos.line;
  assert_equal 4 query_goal.span.start_pos.column;
  assert_equal 26 query_goal.span.end_pos.column;
  let arity_error =
    syntax_assert_error
      ~source:"pred p(integer::in) is det.\np(1, 2).\n"
      ~contains:"arity"
  in
  assert_equal "syntax-test.clog" arity_error.span.start_pos.filename;
  assert_equal 2 arity_error.span.start_pos.line;
  assert_equal 1 arity_error.span.start_pos.column;
  assert_equal 2 arity_error.span.end_pos.line;
  assert_equal 2 arity_error.span.end_pos.column

let test_syntax_pretty_parse_stability _ =
  let source =
    "pred allowed(integer::in, string::out) is semidet.\n\
     allowed(X, Name):-authorized(X,Name),not blocked(Name).\n\
     ?- allowed(1,Who), not forbidden(Who).\n"
  in
  let first = syntax_parse_ok source in
  let canonical = Cardalog_syntax.pretty first in
  let second = syntax_parse_ok canonical in
  assert_bool "canonical parse ignores spans only" (syntax_program_equal first second);
  assert_equal canonical (Cardalog_syntax.pretty second);
  assert_equal
    "pred allowed(integer::in, string::out) is semidet.\n\
     allowed(X, Name) :- authorized(X, Name), not blocked(Name).\n\
     ?- allowed(1, Who), not forbidden(Who)."
    canonical

let test_syntax_errors_are_specific _ =
  let cases =
    [ ("missing period", "p(1)", ".");
      ("missing parenthesis", "p(1.", ")");
      ("missing comma", "p(1 2).", ",");
      ("malformed neck", "p(X) : q(X).", ":-");
      ("malformed query", "? p(1).", "?-");
      ("missing declaration mode separator",
       "pred p(integer:in) is det.", "::");
      ("invalid mode", "pred p(integer::sideways) is det.", "invalid mode");
      ("invalid determinism", "pred p(integer::in) is maybe.", "det");
      ("invalid term", "p(@).", "invalid character");
      ("unterminated string", "p(\"hello).", "unterminated string") ]
  in
  List.iter
    (fun (label, source, needle) ->
      ignore (syntax_assert_error ~source ~contains:needle);
      assert_bool (label ^ " is located")
        (match Cardalog_syntax.parse ~filename:"syntax-test.clog" source with
        | Error error -> error.span.start_pos.line = 1
        | Ok _ -> false))
    cases

let test_syntax_declaration_and_use_arities _ =
  let duplicate =
    syntax_assert_error
      ~source:
        "pred p(integer::in) is det.\n\
         pred p(integer::in) is semidet.\n"
      ~contains:"duplicate predicate declaration"
  in
  assert_equal 2 duplicate.span.start_pos.line;
  let conflicts =
    [ "pred p(integer::in) is det.\np(1, 2).\n", "arity";
      "pred p(integer::in) is det.\nq(X) :- p(1, 2).\n", "arity";
      "pred p(integer::in) is det.\n?- p(1, 2).\n", "arity";
      "p(1).\np(1, 2).\n", "arity" ]
  in
  List.iter
    (fun (source, needle) ->
      ignore (syntax_assert_error ~source ~contains:needle))
    conflicts

let test_syntax_accepts_unsafe_rule _ =
  let program =
    syntax_parse_ok
      "unsafe(X) :- known(Y), not blocked(X).\n"
  in
  match (List.hd program).node with
  | Cardalog_syntax.Rule rule ->
      assert_equal "unsafe" rule.head.node.predicate.node;
      assert_equal 2 (List.length rule.body)
  | _ -> assert_failure "Syntax should accept structurally valid unsafe rule"

let test_syntax_legacy_surface_is_unchanged _ =
  let source = "FACT payment(1).\nTHRESHOLD 1.\n" in
  (match Surface.parse source with
  | Ok [ Surface.Fact { pred; args; line } ;
         Surface.Threshold { value; line = threshold_line } ] ->
      assert_equal "payment" pred;
      assert_equal [ 1 ] args;
      assert_equal 1 line;
      assert_equal 1 value;
      assert_equal 2 threshold_line
  | Ok _ -> assert_failure "legacy Surface AST shape changed"
  | Error error -> assert_failure (Surface.parse_error_message error));
  let compiled = Surface.compile source in
  assert_bool "legacy Surface.compile still emits artifacts"
    (Option.is_some compiled.artifacts);
  let mixed_case_source = "FACT CamelCase(1).\nTHRESHOLD 1.\n" in
  (match Surface.parse mixed_case_source with
  | Ok [ Surface.Fact { pred; args = [ 1 ]; _ }; Surface.Threshold { value = 1; _ } ] ->
      assert_equal "CamelCase" pred
  | Ok _ -> assert_failure "legacy Surface mixed-case AST shape changed"
  | Error error ->
      assert_failure (Surface.parse_error_message error));
  let mixed_case_compiled = Surface.compile mixed_case_source in
  assert_bool "legacy Surface.compile accepts mixed-case predicate"
    (Option.is_some mixed_case_compiled.artifacts);
  ignore
    (syntax_assert_error ~source ~contains:"lower_snake_case")



(* M46-adjacent — L46: the CardaLog facade aliases (Facts, RelCore,
   Residual_sc, Surface, Nongoal) are exported by cardalog.mli, matching
   the facade's documented promise. *)

(** L46 `+`: every newly exported facade alias is reachable and functional
    from outside the library. A de-export would break this suite at compile
    time, which is the detection the original dead-alias defect lacked. *)
let test_l46_facade_aliases_exported _ =
  ignore Cabol_cardalog.Cardalog.Facts.empty;
  assert_bool "RelCore alias is live (pluc_on_path)"
    (Cabol_cardalog.Cardalog.RelCore.pluc_on_path () = Relcore.pluc_on_path ());
  assert_equal ~msg:"Residual_sc alias is live"
    ~printer:(fun s -> s) "cardalog"
    Cabol_cardalog.Cardalog.Residual_sc.language_id;
  assert_bool "Surface alias is live (narrowing header routing)"
    (Cabol_cardalog.Cardalog.Surface.has_narrowing_header ":- context(Ctx).\n");
  assert_equal ~msg:"Nongoal alias is live" ~printer:(fun s -> s)
    "CLOG-E2815" Cabol_cardalog.Cardalog.Nongoal.unbounded_recursion

(** L46 R (reg_L46_facade_aliases_live): the exported aliases agree with
    the underlying modules — the facade is the real API, not a stale
    snapshot. *)
let reg_L46_facade_aliases_live _ =
  let src = ":- context(Ctx).\nscript(Ctx, spending(_Ref, just(D))).\n" in
  assert_bool "reg_L46: facade Surface agrees with the direct module"
    (Cabol_cardalog.Cardalog.Surface.has_narrowing_header src
     = Cabol_cardalog.Surface.has_narrowing_header src);
  assert_equal ~msg:"reg_L46: facade Nongoal agrees with the direct module"
    Nongoal.unbounded_recursion Cabol_cardalog.Cardalog.Nongoal.unbounded_recursion

(* L51 — the four fc0X live lanes share one skeleton (Fc_live_common). *)

(** L51 `+`: parity pins across the four lanes — every plan module formats
    errors identically through the shared skeleton, every cps module stamps
    the same language identity, and the shared source_loc applies the
    one-based → zero-based column conversion. `−` n/a: a pure factoring has
    no refusal path (noted explicitly per the test law). Each plan's
    [error] is its interface's nominal record, so the parity pin compares
    the rendered strings. *)
let test_l51_fc0x_skeleton_parity _ =
  let span =
    { Syntax.start_pos = { filename = "t.clog"; line = 3; column = 7 };
      end_pos = { filename = "t.clog"; line = 3; column = 9 } }
  in
  let shared =
    Fc_live_common.format_error
      { Fc_live_common.code = "CLOG-X"; span; message = "m" }
  in
  let formats =
    [ Fc01_live_plan.format_error
        { Fc01_live_plan.code = "CLOG-X"; span; message = "m" };
      Fc03_live_plan.format_error
        { Fc03_live_plan.code = "CLOG-X"; span; message = "m" };
      Fc05_cancel_plan.format_error
        { Fc05_cancel_plan.code = "CLOG-X"; span; message = "m" };
      Fc05_claim_plan.format_error
        { Fc05_claim_plan.code = "CLOG-X"; span; message = "m" } ]
  in
  List.iter
    (fun fmt -> assert_equal ~msg:"L51: every lane formats identically" shared fmt)
    formats;
  assert_bool "L51: the shared formatter is the documented shape"
    (String.length shared > 0 && String.sub shared 0 7 = "CLOG-X:");
  (* language identity parity across the cps skeletons *)
  List.iter
    (fun (id, version) ->
      assert_equal ~msg:"L51: language parity" "cardalog" id;
      assert_equal ~msg:"L51: version parity" "0.0.0" version)
    [ Fc01_live_cps.language_id, Fc01_live_cps.language_version;
      Fc03_live_cps.language_id, Fc03_live_cps.language_version;
      Fc05_cancel_cps.language_id, Fc05_cancel_cps.language_version;
      Fc05_claim_cps.language_id, Fc05_claim_cps.language_version ];
  (* the shared loc conversion is explicit about the column bases *)
  let loc = Fc_live_common.source_loc span in
  assert_equal ~msg:"L51: line kept one-based" 3 loc.line_start;
  assert_equal ~msg:"L51: column converted zero-based" 6 loc.col_start

(** L51 R (reg_L51_fc0x_skeleton_parity): if any lane regresses to a
    divergent local copy of the skeleton, the format agreement between the
    four plans and the shared module breaks — that divergence is the
    original defect. *)
let reg_L51_fc0x_skeleton_parity _ =
  let span =
    { Syntax.start_pos = { filename = "r.clog"; line = 1; column = 1 };
      end_pos = { filename = "r.clog"; line = 1; column = 1 } }
  in
  let first =
    Fc01_live_plan.format_error
      { Fc01_live_plan.code = "C"; span; message = "x" }
  in
  List.iter
    (fun other -> assert_equal ~msg:"reg_L51: skeleton divergence detected" first other)
    [ Fc03_live_plan.format_error
        { Fc03_live_plan.code = "C"; span; message = "x" };
      Fc05_cancel_plan.format_error
        { Fc05_cancel_plan.code = "C"; span; message = "x" };
      Fc05_claim_plan.format_error
        { Fc05_claim_plan.code = "C"; span; message = "x" };
      Fc_live_common.format_error
        { Fc_live_common.code = "C"; span; message = "x" } ]

let suite =
  "cardalog"
  >::: [
         "W8-001 surface source residual SC compile+BE-009"
         >:: test_w8_001_surface_source_residual_sc;

         "tx_lower_bound closure tag is a bool"
         >:: test_tx_lower_bound_closure_tag;
         "W8-001 residual SC wrappers + S3 claim multi-blob"
         >:: test_w8_001_residual_sc_wrappers;
         "adv0821 S4: mode(...) directive selects the stamp, comments do not"
         >:: test_adv0821_mode_directive_not_comments;
         "adv0821 S6: always_accept mix is a located refusal"
         >:: test_adv0821_always_accept_mix_located;
         "W11-B signer count compile/evaluate"
         >:: test_w11_b_surface_signer_count;
         "W11-B signer count validation"
         >:: test_w11_b_surface_signer_count_validation;
         "W11-B residual integrity is order-independent"
         >:: test_w11_b_surface_residual_order_integrity;
         "W11-B residual tx_* statements require exact boundaries"
         >:: test_w11_b_surface_residual_statement_boundaries;
         "W11-B normal FACT/RULE surface remains unchanged"
         >:: test_w11_b_surface_residual_normal_program_unchanged;
         "W11-B residual singleton duplicates are rejected"
         >:: test_w11_b_surface_residual_singleton_duplicates;
         "W11-B signer count token integrity"
         >:: test_w11_b_surface_signer_count_integrity;
         "W11-B signer count requires residual goal"
         >:: test_w11_b_surface_signer_count_requires_goal;
         "W11-B vesting claim compile/evaluate"
         >:: test_w11_b_surface_vesting_claim;
         "W11-B vesting refund compile/evaluate"
         >:: test_w11_b_surface_vesting_refund;
         "W11-B distinct vesting residual programs"
         >:: test_w11_b_surface_vesting_programs_distinct;

         "C7 datum binding: one artifact, many datums"
         >:: test_c7_datum_bound_one_artifact_many_contexts;
         "C7 datum binding rejects a Minting context"
         >:: test_c7_datum_bound_minting_rejected;
         "C7 datum shape gate and literal legs"
         >:: test_c7_datum_shape_gate_and_literals;
         "C7 uppercase operand stays a literal without datum(...)"
         >:: test_c7_uppercase_literal_without_datum;
         "C7 datum binding diagnostics are located"
         >:: test_c7_datum_bound_diagnostics;
         "record view: one artifact, many datums"
         >:: test_record_view_one_artifact_many_datums;
         "record view: version seam is real (BE-E011 from the backend)"
         >:: test_record_view_version_seam;
         "record view: missing declarations are located errors"
         >:: test_record_view_missing_declarations_located;
         "record view: purpose narrows ScriptInfo"
         >:: test_record_view_purpose_narrows;
         "record view: ignore markers mean not consulted"
         >:: test_record_view_ignore_markers;
         "record view: binding diagnostics are located"
         >:: test_record_view_binding_diagnostics;
         "record view: redeemer binding, bare, no key baked in"
         >:: test_record_view_redeemer_bound_bare;
         "record view: redeemer binding, record with skipped position"
         >:: test_record_view_redeemer_record;
         "record view: minting policy that requires a signature"
         >:: test_record_view_minting_policy_requires_signature;
         "record view: mint facts under the declared purpose"
         >:: test_record_view_mint_facts;
         "S3 scanner: mint mixes refuse in every order (no silent drop)"
         >:: test_scanner_mint_mix_is_order_independent;
         "record view: C7 datum(...) sources still compile"
         >:: test_record_view_leaves_c7_sources_compiling;

         "narrowing view: the design example, one artifact, many datums"
         >:: test_narrowing_design_example_one_artifact_many_datums;
         "narrowing view: frozen FC01/FC07 28-byte PaymentKeyHash verdicts"
         >:: test_narrowing_frozen_fc01_fc07_pkh_verdicts;
         "narrowing view: the Maybe is honest, both directions"
         >:: test_narrowing_maybe_honest;
         "narrowing view: scoping rules are located errors"
         >:: test_narrowing_scoping;
         "narrowing view: the three declarations are gone"
         >:: test_narrowing_declarations_removed;
         "narrowing view: the script pattern is checked against Ledger_v3"
         >:: test_narrowing_variant_vocabulary;
         "narrowing view: all six purposes gate"
         >:: test_narrowing_six_purposes_gate;
         "narrowing view: redeemer paths, kinds inferred from use"
         >:: test_narrowing_redeemer_paths;
         "narrowing view: version seam is real (BE-E011 from the backend)"
         >:: test_narrowing_version_seam;
         "narrowing view: minting policy, mint facts, authority"
         >:: test_narrowing_minting;
         "narrowing view: comma and dot spell one conjunction"
         >:: test_narrowing_terminator_freedom;
         "narrowing view: a bare narrowing is a complete program"
         >:: test_narrowing_bare_gate;
         "narrowing view: earlier surfaces still build"
         >:: test_narrowing_previous_surfaces_still_build;
         "member/2 without :- residual_sc compiles"
         >:: test_member_without_residual_sc;
         "member/2 with :- residual_sc sugar still compiles"
         >:: test_member_with_residual_sc_still_compiles;
         "FC00 always_accept/accept is a unit residual with S-02"
         >:: test_always_accept_fc00_unit_residual;

         "compile_smoke → artifacts Some, no Error" >:: test_compile_smoke_artifacts;
         "smoke_program name/params" >:: test_smoke_program_is_named;
         "facts query holds → accept" >:: test_facts_query_holds_accept;
         "facts query miss → reject" >:: test_facts_query_miss_reject;
         "rule allowed(X) derive → accept" >:: test_rule_derive_allowed;
         "rule body miss → reject" >:: test_rule_miss_reject;
         "witness label stable + reject compile" >:: test_witness_label_stable;
         "C2 syntax accepts canonical lower_snake_case names"
         >:: test_syntax_lower_snake_case_valid_names;
         "C2 syntax rejects invalid predicate names with spans"
         >:: test_syntax_lower_snake_case_predicate_names;
         "C2 syntax rejects invalid predicate usages"
         >:: test_syntax_lower_snake_case_predicate_usage;
         "C2 syntax rejects invalid term and type names"
         >:: test_syntax_lower_snake_case_terms_and_types;
         "C2 syntax rejects invalid comparison and aggregate names"
         >:: test_syntax_lower_snake_case_comparison_and_aggregate;
         "CLOG-ID-02 syntax declarations" >:: test_syntax_declarations;
         "CLOG-ID-02 syntax terms and Horn clauses"
         >:: test_syntax_terms_and_horn;
         "CLOG-ID-02 syntax source order and pretty round-trip"
         >:: test_syntax_preserves_source_order;
         "CLOG-ID-02 syntax nested half-open spans"
         >:: test_syntax_nested_spans;
         "CLOG-ID-02 syntax pretty/parse stability"
         >:: test_syntax_pretty_parse_stability;
         "CLOG-ID-02 syntax errors are specific"
         >:: test_syntax_errors_are_specific;
         "CLOG-ID-02 syntax declaration/use arities"
         >:: test_syntax_declaration_and_use_arities;
         "CLOG-ID-02 syntax accepts unsafe-looking rules"
         >:: test_syntax_accepts_unsafe_rule;
         "CLOG-ID-02 syntax leaves legacy Surface unchanged"
         >:: test_syntax_legacy_surface_is_unchanged;
         (* M3 — Relational Core *)
         "relcore set semantics (dedup)" >:: test_relcore_set_semantics;
         "relcore mode check (accept + reject)" >:: test_relcore_mode_check;
         "relcore negation binder ordering" >:: test_relcore_negation_binder_order;
         "relcore intensional negation guard" >::
         test_relcore_intensional_negation_guard;
         "relcore intensional negation rejections" >::
         test_relcore_intensional_negation_rejections;
         "relcore extensional negation + positive saturation" >::
         test_relcore_extensional_negation_and_positive_saturation;
         "relcore join terminates + finite" >:: test_relcore_join_terminates;
         "relcore derive shared-var join" >:: test_relcore_derive_join;
         "relcore det int join" >:: test_relcore_derive_int_join;
         "relcore saturate terminates (fixpoint)" >::
         test_relcore_saturate_terminates;
         "relcore policy accept compile" >:: test_relcore_policy_accept_compile;
         "relcore policy reject compile" >:: test_relcore_policy_reject_compile;
         "relcore witness + recheck" >:: test_relcore_witness;
         "CLOG-0 explain_goal host tree (ACCEPT + REJECT)"
         >:: test_relcore_explain_goal;
         "CLOG-1 check_determinism (SemiDet multi + Det zero)"
         >:: test_relcore_check_determinism;
         "CLOG-2 recovery-vault policy compile+explain"
         >:: test_recovery_vault_policy;
         "CLOG-2 recovery-vault reject → error term in UPLC"
         >:: test_recovery_vault_reject_is_error_term;
         "CLOG-2 signer-role policy compile + Eval_reference"
         >:: test_signer_role_policy;
         "CLOG-2 witness recheck hardening (label ≠ trust)"
         >:: test_witness_recheck_hardening;
         (* CLOG-3 — host aggregates over finite relations *)
         "CLOG-3 count_atoms (SET cardinality)" >:: test_relcore_count_atoms;
         "CLOG-3 count_atoms set semantics" >::
         test_relcore_count_atoms_set_semantics;
         "CLOG-3 sum_int_column (finite sum)" >:: test_relcore_sum_int_column;
         "CLOG-3 sum_int_column fails loud" >::
         test_relcore_sum_int_column_fail_loud;
         "CLOG-3 aggregate sum-threshold policy (accept + reject)"
         >:: test_aggregate_sum_threshold_policy;
         "CLOG-3 aggregate count-threshold policy (accept + reject)"
         >:: test_aggregate_count_threshold_policy;
         "CLOG-3 bags (multiset count + distinct_of)"
         >:: test_relcore_bags;
         "CLOG-3 bag-count policy (accept + reject)"
         >:: test_obligation_bag_count_policy;
         "CLOG-3 all_holds (universal over finite relation)"
         >:: test_relcore_all_holds;
         "CLOG-3 any_holds (existential over finite relation)"
         >:: test_relcore_any_holds;
         "CLOG-3 all/any fail loud (non-TBool + out-of-range)"
         >:: test_relcore_all_any_fail_loud;
         "CLOG-3 quantifier policy (any accept / all reject) via Eval_reference"
         >:: test_quantifier_policy;
         (* W6 — residual bag/relation sum under BE-009 (list-walk fold) *)
         "W6 residual sum-threshold (accept + reject) on-chain fold"
         >:: test_residual_sum_threshold_policy;
         "W6 residual sum-threshold two bags (anti-theater)"
         >:: test_residual_sum_threshold_two_bags;
         "CLOG-3 residual bag-multiplicity vs SET dedup (on-chain fold)"
         >:: test_residual_sum_threshold_bag_multiplicity;
         "W6 residual sum-threshold empty relation (0 in UPLC)"
         >:: test_residual_sum_threshold_empty;
         "W6 amounts_of_column host projection" >:: test_amounts_of_column;
         "W6 residual sum-threshold bound (N > max rejects)"
         >:: test_residual_sum_threshold_bound;
         (* W7 — residual two-bag conservation / join-sum (two folds + PEq/PLte) *)
         "W7 residual conservation (accept) two-fold PEq on-chain"
         >:: test_residual_conservation_accept;
         "W7 residual conservation (reject disagreeing totals)"
         >:: test_residual_conservation_reject;
         "W7 residual conservation two bags (anti-theater)"
         >:: test_residual_conservation_two_bags;
         "W7 residual join-obligation (accept) two-fold PLte on-chain"
         >:: test_residual_join_obligation_accept;
         "W7 residual join-obligation (reject) obligation > out"
         >:: test_residual_join_obligation_reject;
         "W7 residual conservation/join empty relations (0 == 0 / 0 <= 0)"
         >:: test_residual_join_empty;
         "W7 residual join bound (N > max rejects)" >:: test_residual_join_bound;
         (* W9 — residual NAF stand-in (sum-threshold AND forbid-bag null check) *)
         "W9 residual NAF stand-in (accept) sum≥thr + empty forbid"
         >:: test_residual_naf_stand_in_accept;
         "W9 residual NAF stand-in reject (allow sum < threshold)"
         >:: test_residual_naf_stand_in_reject_sum;
         "W9 residual NAF stand-in reject (forbid bag non-empty)"
         >:: test_residual_naf_stand_in_reject_forbid;
         "W9 residual NAF stand-in two forbid bags (anti-theater)"
         >:: test_residual_naf_stand_in_two_forbid;
         "W9 residual NAF stand-in empty allow (0 ≥ 0 + empty forbid)"
         >:: test_residual_naf_stand_in_empty_allow;
         "W9 residual NAF stand-in bound (N > max rejects)"
         >:: test_residual_naf_stand_in_bound;
         (* W14 — CLOG-4 stratified-negation witness FIELDS (two-stratum stand-in) *)
         "CLOG-4 residual NAF two-strata witness fields (stratum0 + stratum1)"
         >:: test_residual_naf_two_strata_witness_fields;
         "CLOG-4 residual NAF stratum-1 witness drives reject (sum held)"
         >:: test_residual_naf_stratum1_witness_drives_reject;
         "CLOG-4 residual NAF stratum-0 witness drives reject (forbid held)"
         >:: test_residual_naf_stratum0_witness_drives_reject;
         (* W8 — minimal surface facts → residual sum-threshold (BE-009) *)
         "W8 surface parse basic (comments/blanks/order)"
         >:: test_surface_parse_basic;
         "W8 surface parse multi-arg FACT" >:: test_surface_parse_multi_arg;
         "W8 surface parse directives (PREDICATE/COLUMN/0-arity)"
         >:: test_surface_parse_directives;
         "W8 surface parse errors located + loud" >:: test_surface_parse_errors;
         "W8 surface resolve missing threshold" >::
         test_surface_resolve_missing_threshold;
         "W8 surface resolve missing predicate" >::
         test_surface_resolve_missing_predicate;
         "W8 surface resolve defaults (pred=first FACT, col=0)"
         >:: test_surface_resolve_defaults;
         "W8 surface resolve directives (PREDICATE/COLUMN override)"
         >:: test_surface_resolve_directives;
         "W8 surface residual accept/reject via Eval_reference"
         >:: test_surface_residual_accept_reject;
         "W8 surface residual COLUMN directive on-chain fold"
         >:: test_surface_residual_column_directive;
         "W8 surface residual SET dedup reaches fold"
         >:: test_surface_residual_set_dedup;
         "W8 surface compile parse error raises Invalid_argument"
         >:: test_surface_compile_parse_error_raises;
         "W8 surface compile validation matrix (goals/directives/rules)"
         >:: test_surface_compile_validation_matrix;
         (* W9 — surface residual NAF stand-in (FORBID directive) *)
         "W9 surface NAF parse FORBID" >:: test_surface_naf_parse_forbid;
         "W9 surface NAF parse FORBID error (non-ident)"
         >:: test_surface_naf_parse_forbid_error;
         "W9 surface NAF resolve missing (THRESHOLD/allow/FORBID)"
         >:: test_surface_naf_resolve_missing;
         "W9 surface NAF resolve defaults (allow=first FACT, forbid-col=0)"
         >:: test_surface_naf_resolve_defaults;
         "W9 surface NAF accept (sum≥thr + empty forbid) via Eval_reference"
         >:: test_surface_naf_accept;
         "W9 surface NAF reject (forbid bag non-empty)"
         >:: test_surface_naf_reject_forbid;
         "W9 surface NAF two forbid bags (anti-theater)"
         >:: test_surface_naf_two_forbid;
         (* W10 — minimal RULE surface → finite host resolve → residual *)
         "W10 surface RULE parse (head/body pred + vars)"
         >:: test_surface_rule_parse;
         "W10 surface RULE parse distinct vars"
         >:: test_surface_rule_parse_distinct_vars;
         "W10 surface RULE parse errors (located + loud)"
         >:: test_surface_rule_parse_errors;
         "W10 surface RULE resolve missing (THRESHOLD/RULE)"
         >:: test_surface_rule_resolve_missing;
         "W10 surface RULE resolve defaults (pred=head, col=0, derived ok/2)"
         >:: test_surface_rule_resolve_defaults;
         "W10 surface RULE accept (derived sum ≥ thr) via Eval_reference"
         >:: test_surface_rule_accept;
         "W10 surface RULE reject (derived sum < thr)"
         >:: test_surface_rule_reject;
         "W10 surface RULE two bodies (anti-theater)"
         >:: test_surface_rule_two_bodies;
         "W10 surface RULE AUDIT-honesty (no multi-stratum engine)"
         >:: test_surface_rule_audit_no_engine;
         "W10 surface RULE empty body errors (located + loud)"
         >:: test_surface_rule_parse_empty_body;
         (* W6-030 — bare Horn dual-parse (Prolog/Datalog sugar) *)
         "W6-030 bare fact parses as Fact"
         >:: test_surface_bare_fact_parses_as_fact;
         "W6-030 bare fact multi-arg parses as Fact"
         >:: test_surface_bare_fact_multi_arg;
         "W6-030 bare 0-arity fact parses as Fact"
         >:: test_surface_bare_fact_zero_arity;
         "W6-030 bare rule parses as Rule"
         >:: test_surface_bare_rule_parses_as_rule;
         "W6-030 bare rule distinct vars parses as Rule"
         >:: test_surface_bare_rule_distinct_vars;
         "W6-030 bare + keyword mix compile (W8 accept)"
         >:: test_surface_bare_and_keyword_mix_compile;
         "W6-030 bare rule program → rule-head residual (accept)"
         >:: test_surface_bare_rule_residual_accept;
         "W6-030 bare goal directive parses as Goal"
         >:: test_surface_bare_goal_parses;
         "W6-030 bare goal bad pred errors (located + loud)"
         >:: test_surface_bare_goal_parse_error;
         "W6-030 bare fact bad arg errors (integer)"
         >:: test_surface_bare_fact_bad_arg;
         (* W6-031 — goal directive `:-` drives the residual sum-threshold path *)
         "W6-031 goal threshold parses (pred + arg kept)"
         >:: test_surface_goal_threshold_parse;
         "W6-031 goal wrong arity / non-threshold does not drive"
         >:: test_surface_goal_threshold_wrong_arity_not_drive;
         "W6-031 goal resolve (threshold from goal, pred=first FACT)"
         >:: test_surface_goal_threshold_resolve;
         "W6-031 goal missing → resolve error (mentions goal)"
         >:: test_surface_goal_threshold_missing;
         "W6-031 goal-drive ACCEPT (30>=25) via Eval_reference"
         >:: test_surface_goal_threshold_accept;
         "W6-031 goal-drive REJECT (30<100) via Eval_reference"
         >:: test_surface_goal_threshold_reject;
         "W6-031 goal-drive residual path (RGoalThreshold)"
         >:: test_surface_goal_threshold_path;
         (* W6-033 — context-fact inject (host facts before residual) *)
         "W6-033 context inject drives accept (10+20>=25)"
         >:: test_surface_context_inject_drives_accept;
         "W6-033 context inject anti-theater (low reject / hi accept)"
         >:: test_surface_context_inject_anti_theater;
         "W6-033 context inject dedup (SET semantics, no double-count)"
         >:: test_surface_context_inject_dedup;
         "W6-033 context inject + goal-drive (W6-031)"
         >:: test_surface_context_inject_goal_drive;
         "W6-033 context inject + RULE (derived head from injected body)"
         >:: test_surface_context_inject_rule;
         "C1 surface route conflicts are rejected"
         >:: test_surface_compile_route_conflicts;
         "C1 compile_with_context route conflict is rejected"
         >:: test_surface_compile_with_context_route_conflict;
         "S6 compile_with_context THRESHOLD-less RULE is a located error"
         >:: test_surface_compile_with_context_rule_without_threshold;
         "S4 MODE HOST-FOLD pragma (no comment sniffing)"
         >:: test_surface_mode_host_fold_directive;
         "S4 routing pin: fixture-residual comment marker does not reroute"
         >:: test_surface_fixture_mode_comment_does_not_reroute;
         "S3 typed Datalog sources get typed-grammar diagnostics"
         >:: test_surface_typed_datalog_routing_diagnostics;
         "NEW-1 oversized integer literals are located errors"
         >:: test_surface_integer_overflow_is_located;
         "NEW-3 canonical authority_spent rejects negative index"
         >:: test_canonical_authority_negative_index_rejected;
         (* W11 — minimal EXPLAIN planner surface (host explain + residual note) *)
         "W11 surface EXPLAIN parse (pred + line)"
         >:: test_surface_explain_parse;
         "W11 surface EXPLAIN parse errors (located + loud)"
         >:: test_surface_explain_parse_errors;
         "W11 surface EXPLAIN tree (ACCEPT + residual-path note)"
         >:: test_surface_explain_tree;
         "W11 surface EXPLAIN reject (REJECT + residual-path note)"
         >:: test_surface_explain_reject;
         "W11 surface EXPLAIN residual paths (NAF + rule-head)"
         >:: test_surface_explain_residual_paths;
         "W11 surface EXPLAIN missing directive raises Invalid_argument"
         >:: test_surface_explain_missing_directive;
         "C1 duplicate EXPLAIN is rejected by compile"
         >:: test_surface_compile_duplicate_explain;
         "C1 EXPLAIN uses shared surface validation"
         >:: test_surface_explain_uses_shared_validation;
         (* W5-004/010 — explain Horn/FORBID honesty *)
         "W5-004 explain Horn honesty (finite RelCore; no Prolog claim)"
         >:: test_surface_explain_w5_004_honesty;
         "W5-010 explain FORBID trace (predicate + NAF path note)"
         >:: test_surface_explain_w5_010_forbid;
         (* DEF-021 — examples/cardalog/ default bounded-auth compile *)
         "DEF-021 example bounded_auth.clog (default route)"
         >:: test_example_bounded_auth;
         "DEF-021 example bounded_auth.clog locked allow-deny verdicts"
         >:: test_example_bounded_auth_verdicts;
         "DEF-021 example shared_signer.clog (bounded-auth compile)"
         >:: test_example_shared_signer;
         "DEF-021 example shared_signer.clog ben exact PKH binding"
         >:: test_example_shared_signer_ben_exact_pkh_binding;
         "DEF-021 example shared_signer.clog eval accepts ben"
         >:: test_example_shared_signer_eval_accepts_ben;
         "DEF-021 example shared_signer_count.clog exact a1/a2/a3 PKH bindings"
         >:: test_example_shared_signer_count_exact_pkh_bindings;
         (* CLOG-4 seed — stratified NOT on finite extensional facts *)
         "CLOG-4 not_holds closed-world NAF" >:: test_relcore_not_holds;
         "CLOG-4 safe(Who) NAF derive + witness" >:: test_relcore_naf_safe_derive;
         "CLOG-4 safe policy compile + Eval_reference"
         >:: test_naf_safe_policy;
         "CLOG-4 eligible policy compile + Eval_reference (second NAF)"
         >:: test_naf_eligible_policy;
         "CLOG-4 explain_goal witness branches (ACCEPT witness / REJECT missing)"
         >:: test_naf_explain_witness_branches;
         (* CLOG-5 seed — bounded transitive closure on a finite graph *)
         "CLOG-5 bounded_reachability (depth + status)"
         >:: test_relcore_bounded_reachability;
         "CLOG-5 bounded_reachability HitBound honest"
         >:: test_relcore_bounded_reachability_hit_bound;
         "CLOG-5 bounded_closure materializes reachable/2"
         >:: test_relcore_bounded_closure;
         "CLOG-5 bounded_closure HitBound honest"
         >:: test_relcore_bounded_closure_hit_bound;
         "CLOG-5 bounded_reachability cycle (no hang)"
         >:: test_relcore_bounded_reachability_cycle;
         "CLOG-5 delegation-reach policy compile + Eval_reference"
         >:: test_delegation_reach_policy;
         (* CLOG-6 seed — planner string over a rule set *)
         "CLOG-6 explain_plan planner string"
         >:: test_relcore_explain_plan;
         (* W14 — CLOG-6 cardalog CLI (explain / compile / version) *)
         "CLOG-6 cardalog CLI version (API + binary)"
         >:: test_cli_version;
         "CLOG-6 cardalog CLI explain (API + binary)"
         >:: test_cli_explain;
         "CLOG-6 cardalog CLI compile (API + binary)"
         >:: test_cli_compile;
         (* Tier-12 W1 — L5 pluc ledger-cost measurement on residual UPLC *)
         "L5 parse pluc cost (both axes)"
         >:: test_l5_parse_pluc_cost_both;
         "L5 parse pluc cost (large values)"
         >:: test_l5_parse_pluc_cost_large;
         "L5 parse pluc cost garbage → None"
         >:: test_l5_parse_pluc_cost_garbage;
         "L5 string_of_pluc_cost rendering"
         >:: test_l5_string_of_pluc_cost;
         "L5 pluc cost of residual conservation (skip if no pluc)"
         >:: test_l5_pluc_cost_of_residual;
         (* M44 — CABOL_REQUIRE_PLUC honored in cardalog like pascard/adabasic *)
         "M44 L5 pluc cost tests run when pluc is available"
         >:: test_l5_pluc_cost_runs_when_available;
         "M44 REQUIRE_PLUC=1 without pluc fails, never skips"
         >:: test_l5_pluc_cost_fails_not_skips_when_required;
         "M44 reg: REQUIRE_PLUC=1 enforced on pluc-less machine"
         >:: reg_M44_pluc_require_enforced_cardalog;
         (* L46 — the CardaLog facade aliases are exported *)
         "L46 facade aliases are exported and live"
         >:: test_l46_facade_aliases_exported;
         "L46 reg: facade aliases agree with the direct modules"
         >:: reg_L46_facade_aliases_live;
         (* L51 — the four fc0X lanes share one skeleton *)
         "L51 fc0X skeleton parity across the four lanes"
         >:: test_l51_fc0x_skeleton_parity;
         "L51 reg: skeleton divergence would be detected"
         >:: reg_L51_fc0x_skeleton_parity;
         (* Tier-12 W1 — L2 SC residual relations (field-dependent CEK) *)
         "L2 SC residual accept/reject via evaluate_validator_with_data"
         >:: test_l2_sc_residual_accept_reject;
         "L2 SC residual flips on redeemer (anti-theater)"
         >:: test_l2_sc_residual_flip_on_redeemer;
         "L2 SC residual UPLC no host constant (BE-009 builtins)"
         >:: test_l2_sc_residual_uplc_no_host_constant;
         (* DEF-003 — residual SC outputs-list lovelace sum *)
         "DEF-003 SC outputs-list sum accept [6;4] ≥ 5"
         >:: test_def003_sc_outputs_sum_accept;
         "DEF-003 SC outputs-list sum reject [2;1] < 5"
         >:: test_def003_sc_outputs_sum_reject;
         "DEF-003 SC outputs-list sum flips on outputs (anti-theater)"
         >:: test_def003_sc_outputs_sum_flip;
         "DEF-003 NOT redeemer-only (same redeemer, outputs-driven)"
         >:: test_def003_not_redeemer_only;
         (* DEF-009 — N>8 residual sum via recursive X6 fold *)
         "DEF-009 recursive N=12 accept (sum 60 ≥ 55)"
         >:: test_def009_recursive_n12_accept;
         "DEF-009 recursive N=12 reject (sum 60 < 65)"
         >:: test_def009_recursive_n12_reject;
         "DEF-009 dispatch keeps N≤8 unrolled path"
         >:: test_def009_dispatch_short_list_uses_unrolled;
       ]

let () = run_test_tt_main suite
