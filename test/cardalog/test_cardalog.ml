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

let test_relcore_explain_goal _ =
  (* Use empty rules + empty base: goal missing → REJECT line present. *)
  let lines =
    Relcore.explain_goal Relcore.empty_base [] ~pred:"g"
      ~args:[ Relcore.TInt 1 ]
  in
  let joined = String.concat "\n" lines in
  assert_bool "has goal line" (String.length joined > 0);
  assert_bool "decision REJECT"
    (List.exists (fun l -> String.equal l "decision REJECT") lines);
  assert_bool "witness missing"
    (List.exists
       (fun l -> String.length l > 8 && String.sub l 0 8 = "witness ")
       lines)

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

let suite =
  "cardalog"
  >::: [
         "compile_smoke → artifacts Some, no Error" >:: test_compile_smoke_artifacts;
         "smoke_program name/params" >:: test_smoke_program_is_named;
         "facts query holds → accept" >:: test_facts_query_holds_accept;
         "facts query miss → reject" >:: test_facts_query_miss_reject;
         "rule allowed(X) derive → accept" >:: test_rule_derive_allowed;
         "rule body miss → reject" >:: test_rule_miss_reject;
         "witness label stable + reject compile" >:: test_witness_label_stable;
         (* M3 — Relational Core *)
         "relcore set semantics (dedup)" >:: test_relcore_set_semantics;
         "relcore mode check (accept + reject)" >:: test_relcore_mode_check;
         "relcore join terminates + finite" >:: test_relcore_join_terminates;
         "relcore derive shared-var join" >:: test_relcore_derive_join;
         "relcore det int join" >:: test_relcore_derive_int_join;
         "relcore saturate terminates (fixpoint)" >::
         test_relcore_saturate_terminates;
         "relcore policy accept compile" >:: test_relcore_policy_accept_compile;
         "relcore policy reject compile" >:: test_relcore_policy_reject_compile;
         "relcore witness + recheck" >:: test_relcore_witness;
         "relcore explain_goal host tree" >:: test_relcore_explain_goal;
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
         (* CLOG-4 seed — stratified NOT on finite extensional facts *)
         "CLOG-4 not_holds closed-world NAF" >:: test_relcore_not_holds;
         "CLOG-4 safe(Who) NAF derive + witness" >:: test_relcore_naf_safe_derive;
         "CLOG-4 safe policy compile + Eval_reference"
         >:: test_naf_safe_policy;
       ]

let () = run_test_tt_main suite
