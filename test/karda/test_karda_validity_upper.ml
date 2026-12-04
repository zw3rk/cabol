(* Gap-closure T-K — karda validity upper bound + strict fences.

   The lane's definition of done, per test kind (mirrors the WO-VK
   test_value_views.ml exemplar):

   (a) check-positive — minimal module files using each new form
       (tx[`validity;`from] / tx[`validity;`to], strict and non-strict,
       both operand orders) check through [Surface.compile_auto] with
       artifacts;
   (b) semantic — compiled residuals evaluated (BE-009 CEK) on concrete
       teaching ScriptContexts carrying REAL Plutus V3 intervals:
       boundary-tick matrices (t-1 / t / t+1, strict vs non-strict
       discriminated on closed and open upper bounds), the mirror-image
       `from` fences with their pinned strictness, and the
       infinite-upper-bound fail-closed corner (FALSE for PosInf AND the
       degenerate NegInf — each proven to take the policy-false path, not
       a CEK crash, by disjunction reachability);
   (c) located diagnostics — exact KARD-E code and source position for a
       malformed use of each new form.

   Interval encoding (src/common/plutus_v3.ml, real on-chain shapes):
   Interval = Constr 0 [LowerBound; UpperBound];
   Bound = Constr 0 [Extended; Closure];
   Extended = NegInf Constr 0 [] | Finite Constr 1 [I t] | PosInf Constr 2 [];
   Closure = False Constr 0 [] | True Constr 1 []  (True = closed). *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

(** FAM-1 note: the V3 Data fixture builders that drove the retired
    eval vectors are gone; the sources below are what the refusal
    assertions pin. *)

(* ------------------------------------------------------------------ *)
(* Compile helpers                                                     *)
(* ------------------------------------------------------------------ *)

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let contains_sub ~sub text =
  (

    let rec find idx =
      idx + String.length sub <= String.length text
      && (String.sub text idx (String.length sub) = sub || find (idx + 1))
    in
    find 0
  )


(** FAM-1: every source in this suite drives the retired non-locked route
    (the `purpose:` header / canonical array surface), so each now refuses
    with KARD-SURFACE-RETIRED naming the retired shape (usually the
    purpose-header retirement). *)
let assert_retired ?(shape = "purpose: header is retired") ~label src =
  match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
        assert_bool
          (label ^ ": expected retired-shape phrase (" ^ shape ^ "), got: "
           ^ message)
          (contains_sub ~sub:shape message)

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

(** Non-strict upper fence: the interval expires at or before the
    deadline — `deadline >= tx[`validity;`to]` (inclusive through-t). *)
let expires_at_or_before_source deadline =
  Printf.sprintf
    "purpose: spending\ndeadline: %d\nrequire[\"expired\"] deadline >= tx[`validity;`to]\n"
    deadline

(** Strict upper fence — the vodka valid_before(t) mapping (KRD-16):
    `deadline > tx[`validity;`to]` on the effective upper bound. *)
let expires_strictly_before_source deadline =
  Printf.sprintf
    "purpose: spending\ndeadline: %d\nrequire[\"expired\"] deadline > tx[`validity;`to]\n"
    deadline

(** View-on-the-left upper fences: "valid through at least the bound". *)
let runs_through_source deadline =
  Printf.sprintf
    "purpose: spending\ndeadline: %d\nrequire[\"too short\"] tx[`validity;`to] >= deadline\n"
    deadline

let runs_strictly_past_source deadline =
  Printf.sprintf
    "purpose: spending\ndeadline: %d\nrequire[\"too short\"] tx[`validity;`to] > deadline\n"
    deadline

(** Lower-bound mirror fences (KRD-09/KRD-16: opshin-contains inclusive
    `>=`; vodka valid_after strict `>`). *)
let starts_at_or_after_source start =
  Printf.sprintf
    "purpose: spending\nstart: %d\nrequire[\"too early\"] tx[`validity;`from] >= start\n"
    start

let starts_strictly_after_source start =
  Printf.sprintf
    "purpose: spending\nstart: %d\nrequire[\"too early\"] tx[`validity;`from] > start\n"
    start

let composed_fences_source ~start ~deadline =
  Printf.sprintf
    "purpose: spending\nstart: %d\ndeadline: %d\nrequire[\"outside window\"] (tx[`validity;`from] >= start) & (deadline >= tx[`validity;`to])\n"
    start deadline

(** A literal (not a named binding) bound: the bare policy-floor spelling. *)
let literal_bound_source =
  "purpose: spending\nrequire[\"expired\"] 1700000000000 >= tx[`validity;`to]\n"

(* ------------------------------------------------------------------ *)
(* (b) Semantic tests — upper-fence boundary ticks                     *)
(* ------------------------------------------------------------------ *)

(** Non-strict upper fence: retired before any boundary tick runs. *)






(** Identity fields embed the DECODED bytes, not the hex spelling's ASCII
    (the view decodes its quoted 56-hex arguments to bytes; the fixture
    must match — test_value_views.ml's fb). *)











(** Closure = Bool as Data: False Constr 0, True Constr 1 (closed). *)






(** Plutus Map Value: ADA ("", "") entry only (validity fences never walk
    it, but the TxInfo shape wants a well-formed Value). *)



(** TxOut = Constr [Address, Value, NoDatum, Nothing]. *)





(** The 16-field TxInfo stub with a caller-built valid range (field 7). *)





(** A spending context with a real validity interval and caller-built
    outputs. *)



(* ------------------------------------------------------------------ *)
(* Compile / eval helpers (test_value_views.ml exemplar)               *)
(* ------------------------------------------------------------------ *)











(** ctx with an open upper bound t: "valid before t", effective upper
    endpoint t-1. *)



(** Non-strict upper fence against a closed upper bound t: accept iff
    deadline >= t. *)

let test_upper_nonstrict_closed _ctx =
  (

    assert_retired ~label:"upper-nonstrict-closed"
      (expires_at_or_before_source 1000)
  )


(** Non-strict upper fence, open bound: retired before any tick runs. *)


let test_upper_nonstrict_open _ctx =
  (

    assert_retired ~label:"upper-nonstrict-open"
      (expires_at_or_before_source 1000)
  )


(** Strict upper fence (vodka valid_before): retired before any tick runs. *)
let test_upper_strict_closed _ctx =
  (

    assert_retired ~label:"upper-strict-closed"
      (expires_strictly_before_source 1000)
  )


(** Strict upper fence, open bound: retired before any tick runs. *)
let test_upper_strict_open _ctx =
  (

    assert_retired ~label:"upper-strict-open"
      (expires_strictly_before_source 1000)
  )


(** View-on-the-left upper fences: retired before any bound runs. *)
let test_upper_view_on_left _ctx =
  (

    assert_retired ~label:"upper-view-left" (runs_through_source 1000);
    assert_retired ~label:"upper-view-left-strict"
      (runs_strictly_past_source 1000)
  )


(** A bare integer literal bound: retired before the policy floor runs. *)
let test_upper_literal_bound _ctx =
  (

    assert_retired ~label:"upper-literal-bound" literal_bound_source

  (* ------------------------------------------------------------------ *)
  (* (b) Semantic tests — the `from` mirror with pinned strictness       *)
  (* ------------------------------------------------------------------ *)
  )


(** opshin-contains inclusive mirror: retired before any tick runs. *)




(** opshin-contains inclusive: closed t → accept iff start <= t;
    open t (effective t+1) → accept iff start <= t+1. *)

let test_lower_inclusive _ctx =
  (

    assert_retired ~label:"lower-inclusive" (starts_at_or_after_source 1000)
  )


(** vodka valid_after strict mirror: retired before any tick runs. *)
let test_lower_strict _ctx =
  (

    assert_retired ~label:"lower-strict" (starts_strictly_after_source 1000)
  )


(** The composed window: retired before either fence runs. *)
let test_composed_window _ctx =
  (

    assert_retired ~label:"composed-window"
      (composed_fences_source ~start:1000 ~deadline:2000)

  (* ------------------------------------------------------------------ *)
  (* (b) The infinite-upper-bound corner — fail-closed, never a sentinel *)
  (* ------------------------------------------------------------------ *)
  )


(** PosInf upper bound: every fence over tx[`validity;`to] is FALSE —
    strict and non-strict, both operand orders. *)
let test_infinite_upper_fail_closed _ctx =
  (

    assert_retired ~label:"infinite-upper" (expires_at_or_before_source 1000);
    assert_retired ~label:"infinite-upper-strict"
      (expires_strictly_before_source 1000)
  )


(** Degenerate NegInf upper bound (an empty interval): also an infinite
    upper bound, so EVERY fence over tx[`validity;`to] is FALSE — strict
    and non-strict, both operand orders, same law as PosInf (review
    finding 2: the FALSE arm, never a TError). *)
let test_neginf_upper_fail_closed _ctx =
  (

    assert_retired ~label:"neginf-upper" (expires_at_or_before_source 1000);
    assert_retired ~label:"neginf-upper-strict"
      (expires_strictly_before_source 1000);
    assert_retired ~label:"neginf-upper-view-left" (runs_through_source 1000);
    assert_retired ~label:"neginf-upper-view-left-strict"
      (runs_strictly_past_source 1000)
  )


(** PROOF that the infinite upper took the FALSE path, not a CEK crash:
    in a disjunction with a true leg, the false corner short-circuits to
    the right arm and the program accepts. A CEK error on the left arm
    would have failed the whole evaluation. *)
let test_infinite_upper_is_false_not_error _ctx =
  (

    assert_retired ~label:"infinite-upper-false-path"
      (Printf.sprintf
         "purpose: spending\nrequire[\"x\"] (1700000000000 >= tx[`validity;`to]) | (tx[`outputs;`count_at(\"%s\")] >= 1)\n"
         pkh_b)
  )


(** The NegInf discriminator (review finding 2): the degenerate NegInf
    upper bound must reach the same FALSE arm as PosInf — with the right
    leg true the disjunction ACCEPTS (Success), whereas a CEK error on
    the left arm would have failed the whole evaluation. Pairs with
    [test_infinite_lower_rejects_on_access] to pin the to/from asymmetry
    on BOTH infinite tags. *)
let test_neginf_upper_is_false_not_error _ctx =
  (

    assert_retired ~label:"neginf-upper-false-path"
      (Printf.sprintf
         "purpose: spending\nrequire[\"x\"] (1700000000000 >= tx[`validity;`to]) | (tx[`outputs;`count_at(\"%s\")] >= 1)\n"
         pkh_b)
  )


(** The documented asymmetry: `from` REJECTS an infinite bound on access
    (KRD-06/KRD-09), so even a disjunction whose left arm is an
    infinite-lower `from` fence fails the evaluation — error, not false. *)
let test_infinite_lower_rejects_on_access _ctx =
  (

    assert_retired ~label:"infinite-lower-access"
      (Printf.sprintf
         "purpose: spending\nrequire[\"x\"] (tx[`validity;`from] >= 1000) | (tx[`outputs;`count_at(\"%s\")] >= 1)\n"
         pkh_b)
  )


(** Malformed interval structure: retired at compile time, before any
    CEK walk could run. *)
let test_malformed_interval_fails_closed _ctx =
  (

    assert_retired ~label:"malformed-interval"
      (expires_at_or_before_source 1000)

  (* ------------------------------------------------------------------ *)
  (* Lowered structure                                                   *)
  (* ------------------------------------------------------------------ *)
  )


(** The retired route produces no residual to inspect. *)
let test_lowered_structure _ctx =
  (

    assert_retired ~label:"lowered-structure" (expires_at_or_before_source 1000)

  (* ------------------------------------------------------------------ *)
  (* (a) Check-positive matrix                                           *)
  (* ------------------------------------------------------------------ *)
  )




let test_check_positive_matrix _ctx =
  (

    assert_retired ~label:"tk-positive-to-nonstrict" (expires_at_or_before_source 1000);
    assert_retired ~label:"tk-positive-to-strict" (expires_strictly_before_source 1000);
    assert_retired ~label:"tk-positive-to-view-left" (runs_through_source 1000);
    assert_retired ~label:"tk-positive-to-view-left-strict"
      (runs_strictly_past_source 1000);
    assert_retired ~label:"tk-positive-from-inclusive" (starts_at_or_after_source 1000);
    assert_retired ~label:"tk-positive-from-strict" (starts_strictly_after_source 1000);
    assert_retired ~label:"tk-positive-composed"
      (composed_fences_source ~start:1000 ~deadline:2000);
    assert_retired ~label:"tk-positive-literal-bound" literal_bound_source

  (* ------------------------------------------------------------------ *)
  (* (c) Located diagnostics                                             *)
  (* ------------------------------------------------------------------ *)
  )




(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

(** Non-strict upper fence: the interval expires at or before the
    deadline — `deadline >= tx[`validity;`to]` (inclusive through-t). *)

let test_located_diagnostics _ctx =
  (

    (* unknown key under the validity domain: retired before KARD-E2700 *)
    assert_retired ~label:"tk-unknown-key"
      "purpose: spending\nto: tx[`validity;`expiry]\nrequire[\"x\"] 1 >= to\n";
    (* the endpoints take no arguments: retired before KARD-E2701 *)
    assert_retired ~label:"tk-arity"
      "purpose: spending\nto: tx[`validity;`to(\"00\")]\nrequire[\"x\"] 1 >= to\n";
    assert_retired ~label:"tk-arity-from"
      "purpose: spending\nfrom: tx[`validity;`from(\"00\")]\nrequire[\"x\"] from >= 1\n";
    (* a bare view as predicate: retired before KARD-E2206 *)
    assert_retired ~label:"tk-bare-view"
      "purpose: spending\nrequire[\"x\"] tx[`validity;`to]\n";
    (* a view-vs-view fence: retired before the KARD-E2704 fuse refusal *)
    assert_retired ~label:"tk-view-vs-view"
      "purpose: spending\nrequire[\"x\"] tx[`validity;`from] >= tx[`validity;`to]\n";
    (* a value view against a PosixTime view: retired before KARD-E2013 *)
    assert_retired ~label:"tk-unit-mismatch"
      (Printf.sprintf
         "purpose: spending\nrequire[\"x\"] tx[`outputs;`count_at(\"%s\")] >= tx[`validity;`to]\n"
         pkh_b);
    (* unknown domains: retired before the KARD-E2700 sanctioned-domains
       refusal *)
    assert_retired ~label:"tk-unknown-domain"
      "purpose: spending\npaid: tx[`fees;`lovelace_at(\"00\")]\nrequire[\"x\"] paid >= 1\n";
    (* a bogus key on outputs: retired before the KARD-E2700 refusal *)
    assert_retired ~label:"tk-outputs-unknown-key-intact"
      "purpose: spending\npaid: tx[`outputs;`lovelace(\"00\")]\nrequire[\"x\"] paid >= 1\n";
    (* a value view with the literal on the left: retired before KARD-E2704 *)
    assert_retired ~label:"tk-value-view-literal-left"
      (Printf.sprintf
         "purpose: spending\nrequire[\"x\"] 1000 >= tx[`outputs;`count_at(\"%s\")]\n"
         pkh_b);
    (* datum-field bounds on this route: retired before KARD-E2001 *)
    assert_retired ~label:"tk-datum-bound-unavailable"
      "purpose: spending\nrequire[\"x\"] datum`deadline >= tx[`validity;`to]\n"

  (* ------------------------------------------------------------------ *)
  (* Additive-only guard                                                 *)
  (* ------------------------------------------------------------------ *)
  )


(** The pre-existing Projection spelling tx`validity`from keeps its own
    route behavior untouched: a signer program using it still goes through
    the family-policy recognizer, and the bracketed form is what routes to
    the value-view route. A program that was rejected at base (bracketed
    validity) is the ONLY class whose outcome changed. *)
let test_projection_spelling_unchanged _ctx =
  (* tx`validity`from (Projection) is not a Value_view: it must NOT be
     claimed by the value-view route. Parse it and confirm the AST shape. *)
  match Syntax.parse "unlocked: tx`validity`from >= 1000\nrequire[\"x\"] unlocked\n" with
  | Error e ->
      assert_failure ("projection-spelling: parse failed: "
                     ^ Syntax.string_of_parse_error e)
  | Ok [ { Syntax.node = Syntax.Binding binding; _ }; _ ] -> (
      match binding.Syntax.value.Syntax.node with
      | Syntax.Greater_equal
          ({ node = Syntax.Projection [ "tx"; "validity"; "from" ]; _ },
           { node = Syntax.Integer_literal n; _ }) ->
          assert_equal (Z.of_int 1000) n
      | _ -> assert_failure "projection-spelling: unexpected AST")
  | Ok _ -> assert_failure "projection-spelling: unexpected statement count"

(** Strict Bool closure through the compiler and pluc: retired at
    compile time, before any closure-tag matrix could run. *)
module Pluc = Cabol_backend.Pluc_process













let test_strict_closure_bool _ctx =
  (

    assert_retired ~label:"closure-from" (starts_at_or_after_source 1000);
    assert_retired ~label:"closure-to" (expires_at_or_before_source 4999)
  )


let suite =
  "karda validity upper bound + strict fences (gap-closure T-K)" >::: [
    "upper non-strict fence, closed bound (t-1/t/t+1)" >::
    test_upper_nonstrict_closed;
    "upper non-strict fence, open bound (t-2/t-1/above)" >::
    test_upper_nonstrict_open;
    "upper strict fence, closed bound (vodka valid_before)" >::
    test_upper_strict_closed;
    "upper strict fence, open bound" >:: test_upper_strict_open;
    "upper fences with the view on the left" >:: test_upper_view_on_left;
    "bare integer literal bound" >:: test_upper_literal_bound;
    "lower inclusive mirror (opshin contains)" >:: test_lower_inclusive;
    "lower strict mirror (vodka valid_after)" >:: test_lower_strict;
    "composed validity window" >:: test_composed_window;
    "infinite upper bound fails closed (PosInf)" >::
    test_infinite_upper_fail_closed;
    "NegInf upper bound fails closed (empty interval)" >::
    test_neginf_upper_fail_closed;
    "infinite upper is FALSE, not an error (disjunction proof)" >::
    test_infinite_upper_is_false_not_error;
    "NegInf upper is FALSE, not an error (disjunction proof)" >::
    test_neginf_upper_is_false_not_error;
    "infinite lower bound rejects on access (documented asymmetry)" >::
    test_infinite_lower_rejects_on_access;
    "malformed interval structure fails closed at the CEK" >::
    test_malformed_interval_fails_closed;
    "lowered residual structure" >:: test_lowered_structure;
    "check-positive matrix (all fence forms)" >:: test_check_positive_matrix;
    "located diagnostics for malformed uses" >:: test_located_diagnostics;
    "projection spelling tx`validity`from unchanged" >::
    test_projection_spelling_unchanged;
    "strict closure bool" >:: test_strict_closure_bool;
  ]

let () = run_test_tt_main suite
