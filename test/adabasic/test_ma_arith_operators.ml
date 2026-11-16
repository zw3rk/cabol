(* Gap-closure 2026-10-03 lane M-A — adabasic arithmetic beyond +/-.

   Pins the mul/div/mod semantics end to end:

   - reference semantics (Basic_eval): [a / b] is FLOOR division
     (divideInteger, rounds toward -infinity) and [a MOD b] is the paired
     Haskell [mod] (remainder with the SIGN OF THE DIVISOR, modInteger), so
     [a = b * (a / b) + (a MOD b)] holds for every b <> 0; division or
     modulo by zero is a fail-closed located evaluator error, never a
     default value.
   - on-chain semantics (compile + Eval_reference): the parameterized
     arithmetic route emits multiplyInteger / the division family at UPLC
     runtime, computes over the leading parameter lambdas, and rejects
     zero divisors through an explicit located error term. The floor
     quotient is derived on chain from the truncating substrate pieces as
     [(a - (a MOD b)) quotientInteger b], so the on-chain sign matrix MUST
     equal the reference one.
   - check-time division law: a literal-zero divisor ([/ 0], [MOD 0]) is a
     located check error (ABAS-E2278) — the program never reaches lowering.
   - surface: MOD is a soft keyword (a program that names a binding MOD
     keeps parsing); COMPUTE is the typed linear arithmetic statement;
     malformed uses carry exact positions. *)

open OUnit2
open Cabol_adabasic

module E = Cabol_backend.Eval_reference
module Diagnostic = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast

let literal_zero_code = "ABAS-E2278"

let includes hay needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length hay && (String.sub hay i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

(* ------------------------------------------------------------------ *)
(* Reference semantics (Basic_eval over checked Basic_core)            *)
(* ------------------------------------------------------------------ *)

let reference_source operator =
  String.concat "\n"
    [ "CONTRACT MaRef";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Claim SPENDING";
      "PARAMETER A AS INT";
      "PARAMETER B AS INT";
      "PARAMETER Expected AS INT";
      "COMPUTE Q AS INT = A " ^ operator ^ " B";
      "REQUIRE Q = Expected";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let reference_checked operator =
  match Basic_check.check_source ~filename:"ma-ref.abas" (reference_source operator) with
  | Ok contract -> contract
  | Error error ->
      assert_failure
        (Printf.sprintf "reference %s check failed: %s" operator
           (Basic_check.error_to_string error))

let reference_verdict operator a b expected =
  match
    Basic_eval.evaluate_validator (reference_checked operator) ~validator:"Claim"
      [ Basic_eval.Integer (Z.of_int a);
        Basic_eval.Integer (Z.of_int b);
        Basic_eval.Integer (Z.of_int expected) ]
  with
  | Error error -> `Error error
  | Ok { Basic_eval.decision = Basic_eval.Accepted; _ } -> `Accepted
  | Ok { Basic_eval.decision = Basic_eval.Rejected _; _ } -> `Rejected

let assert_reference_accept operator a b expected =
  assert_equal ~msg:(Printf.sprintf "ref %s: %d op %d = %d" operator a b expected)
    `Accepted (reference_verdict operator a b expected)

let assert_reference_reject operator a b expected =
  assert_equal ~msg:(Printf.sprintf "ref %s: %d op %d <> %d" operator a b expected)
    `Rejected (reference_verdict operator a b expected)

let test_eval_mul () =
  assert_reference_accept "*" 7 6 42;
  assert_reference_accept "*" (-7) 6 (-42);
  assert_reference_accept "*" (-7) (-6) 42;
  assert_reference_accept "*" 0 5 0;
  assert_reference_reject "*" 7 6 43

(* Floor: rounds toward -infinity on every negative inexact division. *)
let test_eval_div_floor_signs () =
  assert_reference_accept "/" 7 2 3;
  assert_reference_accept "/" (-7) 2 (-4);
  assert_reference_accept "/" 7 (-2) (-4);
  assert_reference_accept "/" (-7) (-2) 3;
  assert_reference_accept "/" 6 3 2;
  assert_reference_accept "/" 6 (-3) (-2);
  assert_reference_accept "/" (-6) 3 (-2);
  assert_reference_accept "/" (-6) (-3) 2;
  assert_reference_reject "/" (-7) 2 (-3);
  assert_reference_reject "/" 7 (-2) (-3)

(* MOD: sign of the DIVISOR (Haskell mod / modInteger). *)
let test_eval_mod_signs () =
  assert_reference_accept "MOD" 7 2 1;
  assert_reference_accept "MOD" (-7) 2 1;
  assert_reference_accept "MOD" 7 (-2) (-1);
  assert_reference_accept "MOD" (-7) (-2) (-1);
  assert_reference_accept "MOD" 8 3 2;
  assert_reference_accept "MOD" 0 5 0;
  assert_reference_accept "MOD" 7 7 0;
  assert_reference_reject "MOD" (-7) 2 (-1);
  assert_reference_reject "MOD" 7 (-2) 1

(* The div/mod invariant both routes must preserve:
   [a = b * (a div b) + (a mod b)] with Haskell div/mod semantics. *)
let haskell_mod a b =
  let r = a mod b in
  if r = 0 || (r < 0) = (b < 0) then r else r + b

let haskell_div a b = (a - haskell_mod a b) / b

let test_eval_invariant () =
  List.iter
    (fun (a, b) ->
      let expected_div = haskell_div a b in
      let expected_mod = haskell_mod a b in
      match
        ( reference_verdict "/" a b expected_div,
          reference_verdict "MOD" a b expected_mod )
      with
      | `Accepted, `Accepted -> ()
      | verdict, _ ->
          assert_failure
            (Printf.sprintf "invariant broken at a=%d b=%d: %s" a b
               (match verdict with `Accepted -> "accepted" | `Rejected -> "rejected"
                              | `Error e -> Basic_eval.error_to_string e)))
    [ (7, 2); (-7, 2); (7, -2); (-7, -2); (37, 5); (-37, 5) ]

let test_eval_division_by_zero_located () =
  match
    Basic_eval.evaluate_validator (reference_checked "/") ~validator:"Claim"
      [ Basic_eval.Integer (Z.of_int 7);
        Basic_eval.Integer Z.zero;
        Basic_eval.Integer (Z.of_int 0) ]
  with
  | Ok _ -> assert_failure "division by zero must not produce a verdict"
  | Error error ->
      assert_equal ~msg:"divide_by_zero code" Basic_eval.divide_by_zero
        error.Basic_eval.code;
      assert_bool "evaluator names division"
        (includes (Basic_eval.error_to_string error) "division by zero");
      (* Located: the failing Binary's span starts at its left operand —
         the `A` of "COMPUTE Q AS INT = A / B" on line 7, column 20. *)
      assert_equal ~msg:"error line" 7 error.Basic_eval.span.start.line;
      assert_equal ~msg:"error column" 20 error.Basic_eval.span.start.column

let test_eval_modulo_by_zero_located () =
  match
    Basic_eval.evaluate_validator (reference_checked "MOD") ~validator:"Claim"
      [ Basic_eval.Integer (Z.of_int 7);
        Basic_eval.Integer Z.zero;
        Basic_eval.Integer (Z.of_int 0) ]
  with
  | Ok _ -> assert_failure "modulo by zero must not produce a verdict"
  | Error error ->
      assert_equal ~msg:"divide_by_zero code" Basic_eval.divide_by_zero
        error.Basic_eval.code;
      assert_bool "evaluator names modulo"
        (includes (Basic_eval.error_to_string error) "modulo by zero")

(* ------------------------------------------------------------------ *)
(* On-chain semantics (compile + reference CEK over concrete inputs)   *)
(* ------------------------------------------------------------------ *)

let chain_source operator =
  String.concat "\n"
    [ "CONTRACT MaChain";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Claim SPENDING";
      "PARAMETER A AS INT";
      "PARAMETER B AS INT";
      "PARAMETER Expected AS INT";
      "COMPUTE Q AS INT = A " ^ operator ^ " B";
      "REQUIRE Q = Expected";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let compile_chain operator =
  let outcome =
    Adabasic_canonical_cli.compile_source ~filename:"ma-chain.abas"
      (chain_source operator)
  in
  let diagnostics =
    String.concat "; "
      (List.map Diagnostic.to_string outcome.diagnostics)
  in
  assert_bool
    (Printf.sprintf "chain %s compile failed: %s" operator diagnostics)
    (not (Diagnostic.has_error outcome.diagnostics));
  match outcome.artifacts with
  | None -> assert_failure ("chain " ^ operator ^ ": no artifacts")
  | Some artifacts -> artifacts

let spending_ctx () =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
    ~validity_lower:0 ~output_addrs:[] ~value_encoding:Map_ada
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "ma-arith"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "" })

let chain_verdict operator a b expected =
  let artifacts = compile_chain operator in
  E.run_applied artifacts.uplc_program
    [ U.Integer (Z.of_int a); U.Integer (Z.of_int b);
      U.Integer (Z.of_int expected); U.Data (spending_ctx ()) ]

let assert_chain_accept operator a b expected =
  let outcome =
    chain_verdict operator a b expected in
  assert_bool
    (Printf.sprintf "chain %s: %d op %d = %d expected unit success, got %s"
       operator a b expected (E.string_of_outcome outcome))
    (E.is_unit_success outcome)

let assert_chain_failure operator a b expected =
  let outcome = chain_verdict operator a b expected in
  assert_bool
    (Printf.sprintf "chain %s: %d op %d <> %d expected failure, got %s"
       operator a b expected (E.string_of_outcome outcome))
    (E.is_failure outcome)

(* The on-chain sign matrix must be the reference floor/mod matrix — this
   is the derived-quotient correctness proof (the substrate only exposes
   truncating quotientInteger, the derivation must restore floor). *)
let test_chain_div_floor_signs () =
  assert_chain_accept "/" 7 2 3;
  assert_chain_accept "/" (-7) 2 (-4);
  assert_chain_accept "/" 7 (-2) (-4);
  assert_chain_accept "/" (-7) (-2) 3;
  assert_chain_accept "/" 6 (-3) (-2);
  assert_chain_accept "/" (-6) 3 (-2);
  assert_chain_accept "/" (-6) (-3) 2;
  assert_chain_failure "/" (-7) 2 (-3)

let test_chain_mod_signs () =
  assert_chain_accept "MOD" 7 2 1;
  assert_chain_accept "MOD" (-7) 2 1;
  assert_chain_accept "MOD" 7 (-2) (-1);
  assert_chain_accept "MOD" (-7) (-2) (-1);
  assert_chain_accept "MOD" 0 5 0;
  assert_chain_failure "MOD" (-7) 2 (-1)

let test_chain_mul () =
  let artifacts = compile_chain "*" in
  let outcome price quantity threshold =
    E.run_applied artifacts.uplc_program
      [ U.Integer (Z.of_int price); U.Integer (Z.of_int quantity);
        U.Integer (Z.of_int threshold); U.Data (spending_ctx ()) ]
  in
  assert_bool "gross 42 >= 42 accepts"
    (E.is_unit_success (outcome 7 6 42));
  assert_bool "gross 42 < 43 rejects"
    (E.is_failure (outcome 7 6 43));
  (* negative * positive is negative: below the zero threshold -> reject;
     negative * negative is positive: 42 >= 42 -> accept. *)
  assert_bool "gross -42 >= 0 rejects"
    (E.is_failure (outcome (-7) 6 0));
  assert_bool "gross 42 >= 42 accepts (negative factors)"
    (E.is_unit_success (outcome (-7) (-6) 42))

(* Runtime zero divisor: fail-closed, on both division and modulo, never a
   default value. On chain the verdict is the whole story UPLC can tell —
   the `error` builtin carries no payload (codegen_textual drops the TError
   message) — so the runtime site's location evidence is the source map,
   asserted here alongside the fail-closed verdicts; the check-time twin
   (ABAS-E2278) carries the exact position for literal zeros. *)
let test_chain_zero_divisor_fail_closed () =
  let artifacts = compile_chain "/" in
  let outcome = chain_verdict "/" 7 0 0 in
  assert_bool "division by zero fails closed" (E.is_failure outcome);
  let outcome = chain_verdict "MOD" 7 0 0 in
  assert_bool "modulo by zero fails closed" (E.is_failure outcome);
  (match artifacts.source_map_v3 with
   | Some map ->
       assert_bool "source map references the AdaBasic source"
         (includes map "ma-chain.abas")
   | None -> assert_failure "arithmetic artifacts must carry a source map");
  (* The zero check is really in the program: a validator whose comparison
     leg is [>=] needs exactly one equalsInteger — the divisor==0 test. *)
  let guarded = String.concat "\n"
      [ "CONTRACT MaGuarded";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "PARAMETER B AS INT";
        "COMPUTE Q AS INT = A / B";
        "REQUIRE Q >= 0";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  match
    Adabasic_canonical_cli.compile_source ~filename:"ma-guarded.abas" guarded
  with
  | { artifacts = Some guarded_arts; _ } ->
      let count_occurrences text part =
        let n = String.length part in
        let rec loop i count =
          if i + n > String.length text then count
          else
            loop (i + 1)
              (if String.sub text i n = part then count + 1 else count)
        in
        loop 0 0
      in
      assert_equal ~msg:"the explicit divisor zero-check is in the program" 1
        (count_occurrences guarded_arts.uplc_text "equalsInteger");
      let verdict =
        E.run_applied guarded_arts.uplc_program
          [ U.Integer (Z.of_int 7); U.Integer Z.zero; U.Data (spending_ctx ()) ]
      in
      assert_bool "guarded zero divisor fails closed" (E.is_failure verdict)
  | _ -> assert_failure "guarded arithmetic compile failed"

(* The lowered UPLC really computes at runtime (residual builtins present),
   it does not host-fold the answer away. *)
let test_chain_uplc_builtins () =
  let artifacts = compile_chain "*" in
  assert_bool "emits multiplyInteger"
    (includes artifacts.uplc_text "multiplyInteger");
  let artifacts = compile_chain "/" in
  assert_bool "emits quotientInteger (derived floor quotient)"
    (includes artifacts.uplc_text "quotientInteger");
  assert_bool "emits modInteger (sign-of-divisor remainder)"
    (includes artifacts.uplc_text "modInteger");
  let artifacts = compile_chain "MOD" in
  assert_bool "pure MOD emits modInteger"
    (includes artifacts.uplc_text "modInteger")

(* ------------------------------------------------------------------ *)
(* Additive-only pins (review rounds 2 F1 and 3 N1)                    *)
(*                                                                     *)
(* The arithmetic plan requires >=1 bind of the elaboration-level      *)
(* [Compute] kind (round-3 N1: NOT the generic Let kind, which legacy  *)
(* LET also elaborates to). A body that uses no new form must keep its *)
(* pre-lane compile result exactly:                                    *)
(*   P2: accept-only        -> legacy structural-accept (purpose-gd)   *)
(*   P1: cmp-only           -> ABAS-E2401, as before the lane          *)
(*   P3: legacy LET + arith -> ABAS-E2401, as before the lane          *)
(* ------------------------------------------------------------------ *)

(* P2: [PARAMETER A AS INT / ACCEPT]. The legacy structural-accept route
   decodes the script context and rejects a non-Spending purpose; the
   parameter is erased (pre-existing base behavior). The arithmetic plan
   must NOT capture this shape — its 77-byte unconditional unit would
   silently drop the purpose guard. *)
let test_chain_additive_only_accept_only_keeps_legacy_purpose_guard () =
  let source = String.concat "\n"
      [ "CONTRACT MaAcceptOnly";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  match
    Adabasic_canonical_cli.compile_source ~filename:"ma-accept-only.abas"
      source
  with
  | { artifacts = None; diagnostics; _ } ->
      assert_failure
        (Printf.sprintf "accept-only validator must still compile: %s"
           (String.concat "; " (List.map Diagnostic.to_string diagnostics)))
  | { artifacts = Some arts; diagnostics; _ } ->
      assert_bool
        (Printf.sprintf "accept-only compile failed: %s"
           (String.concat "; " (List.map Diagnostic.to_string diagnostics)))
        (not (Diagnostic.has_error diagnostics));
      (* Legacy route markers: the route's version name (printed hex-encoded
         by the residual fragment) and the purpose-guard branch machinery. *)
      let encoded_version =
        "x61x64x61x62x61x73x69x63x2dx73x74x72x75x63x74x75x72x61x6cx2dx61x63x63x65x70x74"
      in
      assert_bool "artifact is the legacy structural-accept route"
        (includes arts.uplc_text encoded_version);
      (* PV11: the purpose guard compiles to UPLC 1.1.0 case ("(case",
         not bare "case", which also occurs in choose_data_case binders). *)
      assert_bool "artifact carries the purpose-guard branch"
        (includes arts.uplc_text "(case");
      assert_bool
        (Printf.sprintf
           "artifact must not be the degenerate unconditional unit (%d bytes)"
           (String.length arts.uplc_text))
        (String.length arts.uplc_text > 1000);
      (* The purpose guard really guards: Spending accepts, Minting rejects.
         The legacy artifact erases the parameter (base behavior), so only
         the context is applied. *)
      let verdict =
        E.run_applied arts.uplc_program [ U.Data (spending_ctx ()) ] in
      assert_bool "accept-only accepts a Spending context"
        (E.is_unit_success verdict);
      let minting_ctx =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~value_encoding:Map_ada
          (Cabol_kernel.Sc_fixture.Minting
             { currency_symbol = "ma-accept-only"; redeemer_int = 0;
               lovelace_have = 0; lovelace_need = 0 })
      in
      let foreign = E.run_applied arts.uplc_program [ U.Data minting_ctx ] in
      assert_bool
        "accept-only rejects a non-Spending context (purpose guard kept)"
        (E.is_failure foreign)

(* P1: [PARAMETER A/B AS INT / REQUIRE A >= B / ACCEPT] — comparison-only,
   no COMPUTE, no new form. This was ABAS-E2401 before the lane and must
   stay ABAS-E2401 with no artifacts. *)
let test_chain_additive_only_comparison_only_stays_e2401 () =
  let source = String.concat "\n"
      [ "CONTRACT MaCmpOnly";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "PARAMETER B AS INT";
        "REQUIRE A >= B";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  match
    Adabasic_canonical_cli.compile_source ~filename:"ma-cmp-only.abas" source
  with
  | { artifacts = Some _; _ } ->
      assert_failure
        "comparison-only body must not compile (no new form used: additive law)"
  | { artifacts = None; diagnostics; _ } ->
      (* Lane 99 item 4 (DEBT-DEFECTS-3): the E2401-law refusal renders
         with the bare message under code ABAS-LOWER. *)
      assert_bool
        "expected the E2401-law refusal among the diagnostics"
        (List.exists
           (fun diagnostic ->
              String.equal diagnostic.Diagnostic.code "ABAS-LOWER"
              && includes diagnostic.Diagnostic.message
                   "checked validator body has no supported AdaBasic lowering")
           diagnostics)

(* P3 (review round 3, N1): [PARAMETER A AS INT / LET X = A + 1 /
   REQUIRE X >= A / ACCEPT] — arithmetic through the PRE-LANE legacy LET
   statement, no COMPUTE anywhere. It was ABAS-E2401 before the lane; the
   round-2 >=1-bind floor still admitted it because legacy LET elaborates
   to a Let-kind Core.Bind exactly like COMPUTE did. The plan now requires
   the elaboration-level [Compute] binding kind, so this body must stay
   ABAS-E2401 with no artifacts. *)
let test_chain_additive_only_legacy_let_arith_stays_e2401 () =
  let source = String.concat "\n"
      [ "CONTRACT MaLetArith";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "LET X = A + 1";
        "REQUIRE X >= A";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  match
    Adabasic_canonical_cli.compile_source ~filename:"ma-let-arith.abas" source
  with
  | { artifacts = Some _; _ } ->
      assert_failure
        "legacy LET-arith body must not compile through the arithmetic plan \
         (no COMPUTE used: additive law, round-2 finding N1)"
  | { artifacts = None; diagnostics; _ } ->
      (* Lane 99 item 4 (DEBT-DEFECTS-3): the E2401-law refusal renders
         with the bare message under code ABAS-LOWER. *)
      assert_bool
        "expected the E2401-law refusal among the diagnostics"
        (List.exists
           (fun diagnostic ->
              String.equal diagnostic.Diagnostic.code "ABAS-LOWER"
              && includes diagnostic.Diagnostic.message
                   "checked validator body has no supported AdaBasic lowering")
           diagnostics)

(* ------------------------------------------------------------------ *)
(* Check-time division law and located diagnostics                     *)
(* ------------------------------------------------------------------ *)

let check_error ~filename source =
  match Adabasic_canonical_cli.check_source ~filename source with
  | Ok _ -> assert_failure (filename ^ ": check unexpectedly succeeded")
  | Error error -> error

let test_check_literal_zero_divisor_located () =
  (* The `0` token sits at column 24 of "COMPUTE X AS INT = A / 0" (line 5). *)
  let bad = String.concat "\n"
      [ "CONTRACT MaZero";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "COMPUTE X AS INT = A / 0";
        "REQUIRE X >= 0";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let error = check_error ~filename:"ma-zero.abas" bad in
  assert_equal ~msg:"literal-zero divisor code" literal_zero_code
    error.Syntax.code;
  assert_equal ~msg:"zero token line" 5 error.Syntax.span.start.line;
  assert_equal ~msg:"zero token column" 24 error.Syntax.span.start.column;
  assert_bool "message names the operator"
    (includes error.Syntax.message "/ by the literal 0")

let test_check_literal_zero_modulo_located () =
  let bad = String.concat "\n"
      [ "CONTRACT MaZeroMod";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "COMPUTE X AS INT = A MOD 0";
        "REQUIRE X >= 0";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let error = check_error ~filename:"ma-zero-mod.abas" bad in
  assert_equal ~msg:"literal-zero modulo code" literal_zero_code
    error.Syntax.code;
  assert_equal ~msg:"zero token line" 5 error.Syntax.span.start.line;
  assert_equal ~msg:"zero token column" 26 error.Syntax.span.start.column;
  assert_bool "message names the operator"
    (includes error.Syntax.message "MOD by the literal 0")

(* A parenthesized literal zero is still a literal zero. *)
let test_check_parenthesized_zero_divisor () =
  let bad = String.concat "\n"
      [ "CONTRACT MaZeroParen";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "COMPUTE X AS INT = A / (0)";
        "REQUIRE X >= 0";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let error = check_error ~filename:"ma-zero-paren.abas" bad in
  assert_equal literal_zero_code error.Syntax.code

(* Review round 2 (F2): a NEGATED literal zero is still a literal zero —
   the check catches [A / -(0)] at the "-" position; [+(0)] and nested
   spellings stay caught too, while a negated NON-literal divisor remains
   dynamic (the runtime zero-check rejects it, unchanged). *)
let test_check_negated_zero_divisor_located () =
  let bad = String.concat "\n"
      [ "CONTRACT MaZeroNeg";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "COMPUTE X AS INT = A / -(0)";
        "REQUIRE X >= 0";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let error = check_error ~filename:"ma-zero-neg.abas" bad in
  assert_equal ~msg:"negated-zero divisor code" literal_zero_code
    error.Syntax.code;
  assert_equal ~msg:"negated zero token line" 5 error.Syntax.span.start.line;
  assert_equal ~msg:"negated zero token column" 24
    error.Syntax.span.start.column;
  let zero_spelling operator divisor =
    String.concat "\n"
      [ "CONTRACT MaZeroSpell";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "COMPUTE X AS INT = A " ^ operator ^ " " ^ divisor;
        "REQUIRE X >= 0";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  List.iter
    (fun (operator, divisor) ->
       let error =
         check_error ~filename:"ma-zero-spell.abas"
           (zero_spelling operator divisor) in
       assert_equal
         ~msg:(Printf.sprintf "%s %s must stay a literal-zero divisor"
                 operator divisor)
         literal_zero_code error.Syntax.code)
    [ ("MOD", "-(0)"); ("MOD", "+(0)"); ("/", "-(-(0))"); ("/", "+(0)") ];
  let dynamic = String.concat "\n"
      [ "CONTRACT MaZeroDyn";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "PARAMETER B AS INT";
        "COMPUTE X AS INT = A / -(B)";
        "REQUIRE X >= 0";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  match
    Adabasic_canonical_cli.check_source ~filename:"ma-zero-dyn.abas" dynamic
  with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        (Printf.sprintf "negated dynamic divisor must still check: %s"
           (Syntax.error_to_string error))

(* A non-literal zero divisor must still CHECK (it is a runtime rejection,
   not a static one) — fail-closed on chain, tested above. *)
let test_check_dynamic_zero_divisor_checks () =
  match
    Adabasic_canonical_cli.check_source ~filename:"ma-dyn.abas"
      (chain_source "/")
  with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        (Printf.sprintf "dynamic zero divisor must check: %s"
           (Syntax.error_to_string error))

(* ------------------------------------------------------------------ *)
(* Surface: soft keyword, malformed uses, types, formatting            *)
(* ------------------------------------------------------------------ *)

let test_mod_is_a_soft_keyword () =
  (* MOD as a binding name keeps parsing and checking. *)
  let source = String.concat "\n"
      [ "CONTRACT MaSoft";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "COMPUTE MOD AS INT = A + 1";
        "REQUIRE MOD >= 0";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  match Adabasic_canonical_cli.check_source ~filename:"ma-soft.abas" source with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        (Printf.sprintf "MOD-as-name must stay legal: %s"
           (Syntax.error_to_string error))

let test_malformed_mod_is_located () =
  let source = String.concat "\n"
      [ "CONTRACT MaBad";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "COMPUTE X AS INT = A MOD";
        "REQUIRE X >= 0";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  match Syntax_parser.parse ~filename:"ma-bad.abas" source with
  | Ok _ -> assert_failure "trailing MOD must not parse"
  | Error error ->
      assert_equal ~msg:"malformed code" "ABAS-E2101" error.Syntax.code;
      assert_equal ~msg:"error line" 5 error.Syntax.span.start.line;
      assert_equal ~msg:"error column" 25 error.Syntax.span.start.column;
      assert_bool "message says what is missing"
        (includes error.Syntax.message "expected an expression")

let test_compute_type_mismatch_located () =
  let bad = String.concat "\n"
      [ "CONTRACT MaType";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "COMPUTE X AS PosixTime = A";
        "REQUIRE X >= 0";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let error = check_error ~filename:"ma-type.abas" bad in
  assert_equal ~msg:"type mismatch code" "ABAS-E2206" error.Syntax.code;
  assert_equal ~msg:"mismatch line" 5 error.Syntax.span.start.line;
  assert_bool "message names COMPUTE and both types"
    (includes error.Syntax.message "COMPUTE X requires PosixTime, got Integer")

let test_arithmetic_operand_type_located () =
  let bad = String.concat "\n"
      [ "CONTRACT MaOperand";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "PARAMETER H AS PaymentKeyHash";
        "COMPUTE X AS INT = A * H";
        "REQUIRE X >= 0";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let error = check_error ~filename:"ma-operand.abas" bad in
  assert_equal ~msg:"invalid operator code" "ABAS-E2207" error.Syntax.code;
  assert_equal ~msg:"operator line" 6 error.Syntax.span.start.line;
  assert_bool "message names the operand rule"
    (includes error.Syntax.message "arithmetic operands must both be Integer")

let test_compute_duplicate_name_located () =
  let bad = String.concat "\n"
      [ "CONTRACT MaDup";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER A AS INT";
        "COMPUTE X AS INT = A + 1";
        "COMPUTE X AS INT = A + 2";
        "REQUIRE X >= 0";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let error = check_error ~filename:"ma-dup.abas" bad in
  assert_equal ~msg:"duplicate code" "ABAS-E2202" error.Syntax.code;
  assert_equal ~msg:"duplicate line" 6 error.Syntax.span.start.line

let test_format_roundtrip () =
  let source = chain_source "/" in
  match Adabasic_canonical_cli.format_source ~filename:"ma-fmt.abas" source with
  | Error error ->
      assert_failure (Printf.sprintf "format failed: %s" (Syntax.error_to_string error))
  | Ok formatted ->
      assert_bool "COMPUTE survives formatting"
        (includes formatted "COMPUTE Q AS INT = A / B");
      (* The formatted text re-parses and re-checks to the same verdict. *)
      match Adabasic_canonical_cli.check_source ~filename:"ma-fmt2.abas" formatted with
      | Ok _ -> ()
      | Error error ->
          assert_failure
            (Printf.sprintf "formatted source must re-check: %s"
               (Syntax.error_to_string error))

let () =
  run_test_tt_main
    (test_list
       [ "eval-mul" >:: (fun _ -> test_eval_mul ());
         "eval-div-floor-signs" >:: (fun _ -> test_eval_div_floor_signs ());
         "eval-mod-signs" >:: (fun _ -> test_eval_mod_signs ());
         "eval-invariant" >:: (fun _ -> test_eval_invariant ());
         "eval-division-by-zero-located" >:: (fun _ -> test_eval_division_by_zero_located ());
         "eval-modulo-by-zero-located" >:: (fun _ -> test_eval_modulo_by_zero_located ());
         "chain-div-floor-signs" >:: (fun _ -> test_chain_div_floor_signs ());
         "chain-mod-signs" >:: (fun _ -> test_chain_mod_signs ());
         "chain-mul" >:: (fun _ -> test_chain_mul ());
         "chain-zero-divisor-fail-closed" >:: (fun _ -> test_chain_zero_divisor_fail_closed ());
         "chain-uplc-builtins" >:: (fun _ -> test_chain_uplc_builtins ());
         "chain-additive-only-accept-only-keeps-legacy-route" >::
         (fun _ -> test_chain_additive_only_accept_only_keeps_legacy_purpose_guard ());
         "chain-additive-only-comparison-only-stays-e2401" >::
         (fun _ -> test_chain_additive_only_comparison_only_stays_e2401 ());
         "chain-additive-only-legacy-let-arith-stays-e2401" >::
         (fun _ -> test_chain_additive_only_legacy_let_arith_stays_e2401 ());
         "check-literal-zero-divisor-located" >:: (fun _ -> test_check_literal_zero_divisor_located ());
         "check-literal-zero-modulo-located" >:: (fun _ -> test_check_literal_zero_modulo_located ());
         "check-parenthesized-zero-divisor" >:: (fun _ -> test_check_parenthesized_zero_divisor ());
         "check-negated-zero-divisor-located" >:: (fun _ -> test_check_negated_zero_divisor_located ());
         "check-dynamic-zero-divisor-checks" >:: (fun _ -> test_check_dynamic_zero_divisor_checks ());
         "mod-is-a-soft-keyword" >:: (fun _ -> test_mod_is_a_soft_keyword ());
         "malformed-mod-is-located" >:: (fun _ -> test_malformed_mod_is_located ());
         "compute-type-mismatch-located" >:: (fun _ -> test_compute_type_mismatch_located ());
         "arithmetic-operand-type-located" >:: (fun _ -> test_arithmetic_operand_type_located ());
         "compute-duplicate-name-located" >:: (fun _ -> test_compute_duplicate_name_located ());
         "format-roundtrip" >:: (fun _ -> test_format_roundtrip ()) ])
