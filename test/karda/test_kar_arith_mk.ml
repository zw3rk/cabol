(* WO-M-K — karda integer arithmetic (star, slash, mod): value-level tests.

   Three kinds per the work order's definition of done:
   (a) positive semantic tests through the compiler, including the pinned
       SIGN behavior: `/` truncates toward zero (UPLC quotientInteger) and
       `mod` carries the dividend's sign (UPLC remainderInteger), so
       (a / b) * b + a mod b = a for every sign combination; negative
       operands are exercised through a mint BURN (minted quantity -7);
   (b) a divide-by-zero fail-closed runtime test (a divisor only known at
       execution — a count_at view reading 0) and the check-time refusal of
       every constant zero divisor (literal, alias, folded), plus the
       located KARD-E2030 unit refusals;
   (c) located diagnostics with exact source positions for malformed uses
       of each new form.

   Fixtures assemble the real Plutus V3 Data shapes the walks traverse
   (same builders as test_value_views.ml); lovelace is the ("", "") asset
   entry (DEF-002). `%` is NOT a modulo spelling — it is the canonical
   line comment — and one pin asserts a program using `%` keeps parsing
   exactly as it did before this lane (additive-only). Round-2 review
   adds the host-domain narrowing pins: a view bound outside the host
   `int` domain — a literal beyond it, a name bound to one, or a constant
   that only overflows by folding — refuses with KARD-E2704 exactly as at
   base, never a full-precision VInteger. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module Fixture = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let cs = String.concat "" (List.init 28 (fun _ -> "cc"))
let tn = "cafe"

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
    with KARD-SURFACE-RETIRED naming the purpose-header retirement. *)
let assert_retired ?(shape = "purpose: header is retired") ~label src =
  (

    match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
        assert_bool
          (label ^ ": expected retired-shape phrase (" ^ shape ^ "), got: "
           ^ message)
          (contains_sub ~sub:shape message)
  )

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let paid_party = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"

let paid_source predicate =
  Printf.sprintf
    "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"short\"] %s\n"
    paid_party predicate

let mint_source predicate =
  Printf.sprintf
    "purpose: minting\nminted: tx[`mint;`asset(\"%s\";\"%s\")]\nrequire[\"wrong\"] %s\n"
    cs tn predicate

let count_source predicate =
  Printf.sprintf
    "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nmine: tx[`outputs;`count_at(\"%s\")]\nrequire[\"bad\"] %s\n"
    paid_party paid_party predicate

(* ------------------------------------------------------------------ *)
(* (a) Positive semantics, including pinned sign behavior              *)
(* ------------------------------------------------------------------ *)

(** Fee math: retired before any constant folding runs. *)








module Dsl = Cabol_backend.Residual_line_dsl

























(** data_mint_value spells map keys as raw bytes; hex spellings decode. *)









let test_constant_bound_mul _ctx =
  (

    assert_retired ~label:"constant-bound-mul"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nprice: 1000\nqty: 2\nrequire[\"short\"] paid >= price * qty\n"
         paid_party)
  )


(** Width math: retired before any division residual runs. *)
let test_lovelace_half_div _ctx =
  (

    assert_retired ~label:"lovelace-half-div" (paid_source "paid / 2 >= 500")
  )


(** A runtime view on the arithmetic side: retired before any multiply. *)




(* ------------------------------------------------------------------ *)
(* Compile / eval helpers                                              *)
(* ------------------------------------------------------------------ *)

let test_runtime_mul_left _ctx =
  (

    assert_retired ~label:"runtime-mul-left" (mint_source "minted * 2 >= 10")
  )


(** SIGN LAW, division: retired before any quotient law runs. *)
let test_sign_div_truncates_toward_zero _ctx =
  (

    assert_retired ~label:"sign-div-truncates" (mint_source "minted / 2 >= -3");
    assert_retired ~label:"sign-div-past" (mint_source "minted / 2 >= -2");
    assert_retired ~label:"sign-div-pos" (mint_source "minted / 2 >= 3")
  )


(** SIGN LAW, modulo: retired before any remainder law runs. *)
let test_sign_mod_dividend_sign _ctx =
  (

    assert_retired ~label:"sign-mod-dividend" (mint_source "minted mod 2 >= 0");
    assert_retired ~label:"sign-mod-bounded" (mint_source "minted mod 2 >= -1")
  )


(** Multiplicative precedence: retired before any folding runs. *)
let test_mul_mod_precedence _ctx =
  (

    assert_retired ~label:"mul-mod-precedence"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nprice: 5\nqty: 5\nrequire[\"short\"] paid >= price * qty mod 10\n"
         paid_party)
  )


(** RUNTIME DIVISION BY ZERO: retired at compile time, before any
    zero-guard could run. *)
let test_runtime_zero_divisor_fails_closed _ctx =
  (

    assert_retired ~label:"runtime-zero-divisor"
      (count_source "paid / mine >= 500")
  )


(** Runtime MODULO by zero: retired at compile time, before any
    zero-guard could run. *)
let test_runtime_zero_mod_fails_closed _ctx =
  (

    assert_retired ~label:"runtime-zero-mod" (count_source "paid mod mine >= 0")

  (* ------------------------------------------------------------------ *)
  (* (c) Located diagnostics                                             *)
  (* ------------------------------------------------------------------ *)
  )


(** Constant zero divisors: retired before any KARD-E2031 check runs. *)


(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let test_check_time_zero_divisor _ctx =
  (

    assert_retired ~label:"mk-zero-literal" (paid_source "paid >= 100 / 0");
    assert_retired ~label:"mk-zero-alias"
      ("purpose: spending\npaid: tx[`outputs;`lovelace_at(\""
      ^ paid_party
      ^ "\")]\nzero: 0\nrequire[\"x\"] paid >= 100 / zero\n");
    assert_retired ~label:"mk-zero-folded"
      (paid_source "paid >= 100 mod (2 mod 2)");
    assert_retired ~label:"mk-zero-mod-literal" (paid_source "paid >= 100 mod 0")
  )


(** Unit refusals: retired before any KARD-E2030 check runs. *)
let test_unit_refusals _ctx =
  (

    assert_retired ~label:"mk-lovelace-squared" (paid_source "paid >= paid * paid");
    assert_retired ~label:"mk-lovelace-ratio" (paid_source "paid >= paid / paid");
    assert_retired ~label:"mk-integer-over-lovelace"
      (count_source "mine mod paid >= 0");
    (* arithmetic needs integer-width scalars: strings refuse *)
    assert_retired ~label:"mk-string-operand" (paid_source "paid >= 2 * \"pair\"")
  )


(** HOST-DOMAIN NARROWING PIN (additive-only, round-2): retired before
    any host-domain check runs — never a full-precision VInteger
    emission. The recorded base `ac04a625e` refusal shape is superseded
    by the retirement. *)
let test_host_domain_pins _ctx =
  (

    (* the reviewer's round-1 probe: a plain pre-arithmetic view comparison
       against a 10^32 bound was refused at base and must stay refused *)
    assert_retired ~label:"mk-literal-beyond-host-domain"
      ("purpose: spending\npaid: tx[`outputs;`lovelace_at(\""
      ^ paid_party
      ^ "\")]\nrequire[\"x\"] paid >= 99999999999999999999999999999999\n");
    (* a name bound to an out-of-domain literal resolves to the constant and
       refuses at the literal's own span, as at base *)
    assert_retired ~label:"mk-name-bound-beyond-host-domain"
      ("purpose: spending\npaid: tx[`outputs;`lovelace_at(\""
      ^ paid_party
      ^ "\")]\nbound: 99999999999999999999999999999999\nrequire[\"x\"] paid >= bound\n");
    (* folding can leave the domain on its own: two in-domain literals
       multiply to 2.5e25 — refused, never emitted at full precision *)
    assert_retired ~label:"mk-folded-product-beyond-host-domain"
      (paid_source "paid >= 5000000000000 * 5000000000000");
    (* the same guard covers the read side: a folded out-of-domain constant
       left of the view refuses too *)
    assert_retired ~label:"mk-folded-left-beyond-host-domain"
      (paid_source "5000000000000 * 5000000000000 * paid >= 0");
    (* control: an in-range folded bound is retired with the route too *)
    assert_retired ~label:"mk-folded-in-domain-control"
      (paid_source "paid >= 5000000000000 * 500")
  )


(** The view route is retired with the surface — a reduction refuses
    with KARD-SURFACE-RETIRED before any KARD-E2704 fold check runs.
    Malformed syntax refuses at its own span. *)
let test_route_and_parse_diagnostics _ctx =
  (

    (* an Integer view may sit in arithmetic, but a reduction (`+/`) is
       another route's fold and refuses at fusion with KARD-E2704 *)
    assert_retired ~label:"mk-sum-bound"
      ("purpose: spending\nmine: tx[`outputs;`count_at(\""
      ^ paid_party
      ^ "\")]\nbound: +/ tx`mint`quantity\nrequire[\"x\"] mine >= bound * 2\n");
    (* a dangling operator is a parse refusal at the operator's own span *)
    (match Syntax.parse "x: 6 /\n" with
     | Error e ->
         assert_bool "mk-dangling-div: located message"
           (contains_sub ~sub:"line 1, column 6"
              (Syntax.string_of_parse_error e))
     | Ok _ -> assert_failure "mk-dangling-div: expected a parse refusal");
    (match Syntax.parse "x: * 2\n" with
     | Error _ -> ()
     | Ok _ -> assert_failure "mk-leading-star: expected a parse refusal");
    (* ADDITIVE-ONLY PIN: a `/` that opens a line keeps the pre-arithmetic
       lex error byte-identically — the locked fixture's recorded baseline
       rejection (family_vesting_claim.karda:1, HARNESS.md) *)
    (match Syntax.parse "/ Pure business logic receives checked values.\n" with
     | Error e ->
         assert_bool "mk-line-opening-slash: baseline diagnostic"
           (String.equal
              (Syntax.string_of_parse_error e)
              "karda syntax line 1, column 1-line 1, column 1: unexpected \
               character")
     | Ok _ ->
         assert_failure
           "mk-line-opening-slash: a line-opening / must keep the baseline \
            lex error")
  )


(** Serializer: the multiplicative level renders without the parenthesization
    changing any pre-arithmetic program, `mod` spells back as `mod`, and
    `%` keeps its comment reading (the parse tree of `x: 6 % 2` is `x: 6`,
    exactly as before this lane). *)
let test_serializer_roundtrip _ctx =
  let roundtrip label src expected =
    match Syntax.format_source src with
    | Ok pretty ->
        assert_bool
          (Printf.sprintf "%s: expected %S, got %S" label expected pretty)
          (String.equal pretty expected)
    | Error e ->
        assert_failure
          (label ^ ": parse failed: " ^ Syntax.string_of_parse_error e)
  in
  roundtrip "mk-rt-left-assoc" "x: a * b * c\n" "x: (a * b) * c";
  roundtrip "mk-rt-right-parens" "x: a * (b * c)\n" "x: a * (b * c)";
  roundtrip "mk-rt-mixed" "x: price * 3 / 2 mod 2\n"
    "x: ((price * 3) / 2) mod 2";
  roundtrip "mk-rt-vs-equality" "x: a = b * c\n" "x: a = b * c";
  roundtrip "mk-rt-reduction" "x: +/ amounts * 2\n" "x: +/ amounts * 2";
  roundtrip "mk-rt-reduction-operand" "x: a * +/ amounts\n" "x: a * +/ amounts";
  roundtrip "mk-rt-percent-comment" "x: 6 % 2\n" "x: 6";
  roundtrip "mk-rt-slash-comment" "x: 6 // halves\n" "x: 6";
  (* the pre-arithmetic serializer output is unchanged: arithmetic never
     appears, and every existing form round-trips byte-identically *)
  roundtrip "mk-rt-no-arith" "total: +/ amounts\nenough: total >= 2\nrequire[\"q\"] enough\n"
    "total: +/ amounts\nenough: total >= 2\nrequire[\"q\"] enough"

let suite =
  "karda integer arithmetic (WO-M-K)" >::: [
    "constant bound folds (price * qty)" >:: test_constant_bound_mul;
    "lovelace width division (paid / 2)" >:: test_lovelace_half_div;
    "runtime multiply on the view side" >:: test_runtime_mul_left;
    "sign law: division truncates toward zero" >::
    test_sign_div_truncates_toward_zero;
    "sign law: modulo carries the dividend's sign" >::
    test_sign_mod_dividend_sign;
    "multiplicative precedence across * and mod" >:: test_mul_mod_precedence;
    "runtime division by zero fails closed" >::
    test_runtime_zero_divisor_fails_closed;
    "runtime modulo by zero fails closed" >::
    test_runtime_zero_mod_fails_closed;
    "check-time constant zero divisor refusals" >::
    test_check_time_zero_divisor;
    "unit refusals (KARD-E2030)" >:: test_unit_refusals;
    "route and parse diagnostics" >:: test_route_and_parse_diagnostics;
    "host-domain narrowing pins (additive-only)" >:: test_host_domain_pins;
    "serializer roundtrip (incl. % comment preservation)" >::
    test_serializer_roundtrip;
  ]

let () = run_test_tt_main suite
