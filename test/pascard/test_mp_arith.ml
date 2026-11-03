(* M-P lane (gap-closure 2026-10-03) — pascard infix */div/mod tests.

   Value-level, per COMMON-LAWS: every operator is compiled through the
   shipped public route ([Pascard.Canonical_v2.compile_source]) and evaluated
   on concrete Plutus V3 ScriptContext fixtures ([Sc_fixture] chain shapes +
   [Eval_reference]) — never merely parsed. Pins:
   - the truncating division pair (div = quotientInteger, toward zero;
     mod = remainderInteger, sign of the dividend — the backend DEF-A-01
     law), on all four dividend/divisor sign combinations;
   - the division-by-zero law: literal zero divisors refuse at check time
     (PASC-P5-E026), computed zero divisors reject at run time with a
     located "pascard-arith: … by zero at file:line:col" message;
   - the legacy-route refusal (PASC-P5-E027): dynamic arithmetic on a
     legacy predicate leg refuses, located, instead of silently lowering;
   - the static fold: literal-only trees fold at resolve with exact Z
     arithmetic (no multiplyInteger in the residual);
   - additive behavior: plain atom operands and the FC05 vault still
     compile, and a bare [*] outside an Integer slot stays a parse error. *)

open OUnit2

module B = Cabol_pascard.Surface_bridge
module CV2 = Cabol_pascard.Canonical_v2
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Diag = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Fix = Cabol_kernel.Sc_fixture

let filename = "test-mp.pascard"

let assert_unit ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected unit success; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_unit_success ev)

let assert_failure_outcome ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected failure; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_failure ev)

(** Compile [src]; fail the test with the diagnostics if it does not admit. *)
let compile_ok ~msg src =
  let outcome = CV2.compile_source ~filename src in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics)
    ->
        assert_bool
          (Printf.sprintf "%s: expected a UPLC residual" msg)
          (String.length arts.Arts.uplc_text > 0);
        arts
  | _ ->
      let diags =
        String.concat "; "
          (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
      in
      assert_failure (Printf.sprintf "%s: compile failed: [%s]" msg diags)

let parse_ok ~msg src =
  match CV2.parse ~filename src with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: expected parse success; got %s" msg
           (B.error_to_string error))

(** Parse must fail, and the located error must name [line:col]. *)
let parse_fails_at ~msg ~line ~col src =
  match CV2.parse ~filename src with
  | Ok _ -> assert_failure (Printf.sprintf "%s: expected a parse error" msg)
  | Error error ->
      let text = B.error_to_string error in
      let expected =
        Printf.sprintf "%s:%d:%d" filename line col
      in
      assert_bool
        (Printf.sprintf "%s: expected the error to locate %s; got %s" msg
           expected text)
        (let n = String.length text and m = String.length expected in
         let rec scan i = i + m <= n && (String.sub text i m = expected || scan (i + 1)) in
         scan 0)

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

(** [code] must appear among the compile diagnostics, primary at [line]. *)
let assert_diagnostic ~msg ~code ~line src =
  let outcome = CV2.compile_source ~filename src in
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.code = code)
      outcome.Cabol_backend.Compile.diagnostics
  in
  match errors with
  | [] ->
      let all =
        String.concat "; "
          (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
      in
      assert_failure
        (Printf.sprintf "%s: expected %s; got [%s]" msg code all)
  | d :: _ -> (
      match d.Diag.primary with
      | Some primary ->
          assert_bool
            (Printf.sprintf
               "%s: expected primary at line %d; got %s:%d (%s)" msg line
               primary.Diag.filename primary.Diag.line_start d.Diag.message)
            (primary.Diag.line_start = line)
      | None ->
          assert_failure (Printf.sprintf "%s: diagnostic has no primary" msg))

(* FAM-2 (user decision 2026-11-03): the symbol/token/party placeholders
   are declared consts spelling frozen 28-byte keys (clearly synthetic);
   shell bodies move to line 12. Fixture vectors that must match carry
   the decoded keys. The operator-word probe name [div] is likewise a
   declared const, so the cell still proves [div] lexes as an identifier. *)
let mp_policyA_hex = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
let mp_tokenA_hex = "cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
let mp_out_addr0_hex = "e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0"

let decode_mp_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad frozen hex " ^ hex)

let mp_out_addr0 = decode_mp_hex mp_out_addr0_hex

(** FAM-2: rewrite every TxOut address in [ctx] to the frozen party key
    (TxInfo.outputs only; values and datum untouched). *)
let with_output_party pkh ctx =
  let swap_txout = function
    | U.Constr (tag, _ :: value :: rest) ->
        U.Constr (tag, Fix.data_ledger_address ~pkh :: value :: rest)
    | _ -> assert_failure "mp: TxOut not Constr[addr; Value; …]"
  in
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) ->
          let fields =
            List.mapi
              (fun i field ->
                if i = 2 then
                  match field with
                  | U.DataList outs -> U.DataList (List.map swap_txout outs)
                  | _ -> assert_failure "mp: outputs not DataList"
                else field)
              fields
          in
          U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest)
      | _ -> assert_failure "mp: TxInfo not Constr")
  | _ -> assert_failure "mp: ScriptContext not Constr"

(** Rebuild SC→TxInfo outputs, replacing each TxOut Value (field 1). *)
let map_output_values (f : unit -> U.data) (ctx : U.data) : U.data =
  let swap_txout (o : U.data) : U.data =
    match o with
    | U.Constr (tag, addr :: _value :: rest) ->
        U.Constr (tag, addr :: f () :: rest)
    | _ -> assert_failure "mp: TxOut not Constr[addr; Value; …]"
  in
  let swap_outputs (field : U.data) : U.data =
    match field with
    | U.DataList outs -> U.DataList (List.map swap_txout outs)
    | _ -> assert_failure "mp: outputs not DataList"
  in
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) ->
          let fields =
            List.mapi
              (fun i field -> if i = 2 then swap_outputs field else field)
              fields
          in
          U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest)
      | _ -> assert_failure "mp: TxInfo not Constr")
  | _ -> assert_failure "mp: ScriptContext not Constr"

(** The single c01 output carries exactly [n] lovelace (chain-shaped Map
    Value with the ("", "") Ada pair). *)
let set_output_lovelace (n : int) (ctx : U.data) : U.data =
  map_output_values (fun _ -> Fix.data_map_value_ada ~lovelace:n) ctx

(** Replace the spending datum's Constr field [index] with [v], extending
    the datum with integer zeros when the declared record is wider than
    the c01 fixture's two fields. *)
let set_datum_int_at (index : int) (v : int) (ctx : U.data) : U.data =
  let swap_datum (maybe_datum : U.data) : U.data =
    match maybe_datum with
    | U.Constr (just_tag, [ datum ]) -> (
        match datum with
        | U.Constr (d_tag, fields) ->
            let rec extend fields =
              if List.length fields > index then fields
              else extend (fields @ [ U.I (Z.of_int 0) ])
            in
            let fields =
              List.mapi
                (fun i field ->
                  if i = index then U.I (Z.of_int v) else field)
                (extend fields)
            in
            U.Constr (just_tag, [ U.Constr (d_tag, fields) ])
        | _ -> assert_failure "mp: datum not Constr")
    | _ -> assert_failure "mp: Maybe datum not Just"
  in
  match ctx with
  | U.Constr (sc_tag, [ txinfo; redeemer; script_info ]) -> (
      match script_info with
      | U.Constr (si_tag, [ ref; maybe_datum ]) ->
          U.Constr
            ( sc_tag,
              [
                txinfo;
                redeemer;
                U.Constr (si_tag, [ ref; swap_datum maybe_datum ]);
              ] )
      | _ -> assert_failure "mp: ScriptInfo not Spending")
  | _ -> assert_failure "mp: ScriptContext not 3-field Constr"

(** FAM-2: the c01 default output pays the stale placeholder label;
    rewrite it to the frozen party key so output-reading programs match. *)
let base_ctx () =
  with_output_party mp_out_addr0
    (Fix.to_script_context_data (Fix.c01_accept_fixture ()))

(* ------------------------------------------------------------------ *)
(* Sources (PAS-17 shell 1, clauseless route register). The datum is   *)
(* [Constr 0 [B beneficiary; I x; I y]] — indices 0/1/2.               *)
(* ------------------------------------------------------------------ *)

let mp_div_hex = "d1d1d1d1d1d1d1d1d1d1d1d1d1d1d1d1d1d1d1d1d1d1d1d1d1d1d1d1"

let shell_consts =
  Printf.sprintf
    "const policyA: PaymentKeyHash = \"%s\";\nconst tokenA: PaymentKeyHash = \
     \"%s\";\nconst out_addr0: PaymentKeyHash = \"%s\"; const div: \
     PaymentKeyHash = \"%s\";\n"
    mp_policyA_hex mp_tokenA_hex mp_out_addr0_hex mp_div_hex

let shell_mp program_body =
  Printf.sprintf
    "program MpProbe;\nparams Context\ntype D record\n  beneficiary: \
     PaymentKeyHash;\n  x: Integer;\n  y: Integer;\nend;\n%sbegin\n%s  \
     accept\nend.\n"
    shell_consts program_body

(* The legacy shell: a legacy predicate leg and no value predicates, so
   the program stays on the canonical/teaching routes. *)
let shell_legacy program_body =
  Printf.sprintf
    "program MpLegacy;\nparams Context\ntype D record\n  beneficiary: \
     PaymentKeyHash;\n  x: Integer;\n  y: Integer;\nend;\n%sbegin\n%s  \
     accept\nend.\n"
    shell_consts program_body

(* ------------------------------------------------------------------ *)
(* 1. Parse positivity — all three operators, all Integer slots, the    *)
(*    chain shape, negative literal factors, and case spellings.        *)
(* ------------------------------------------------------------------ *)

let test_parse_positive _ =
  let cases =
    [
      ("mul-lovelace-slot",
       shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 2 * 3);\n");
      ("div-lovelace-slot",
       shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, Datum.x div 2);\n");
      ("mod-lovelace-slot",
       shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, Datum.x mod 2);\n");
      ("tight-spacing",
       shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 2*3);\n");
      ("left-chain",
       shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 24 div 2 div 3);\n");
      ("mixed-chain",
       shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 2 * 3 div 1 mod 4);\n");
      ("negative-literal-factor",
       shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, Datum.x * -3);\n");
      ("capitalized-operator-words",
       shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, Datum.x DIV 2);\n");
      ("quantity-slot",
       shell_mp "  require Context.Tx.OutputPaysAssetAtLeast(Datum.beneficiary, policyA, tokenA, Datum.x * 2);\n");
      ("asset-bound-slot",
       shell_mp "  require Context.Tx.AssetPaidToAtLeast(Datum.beneficiary, policyA, tokenA, Datum.x * 2);\n");
      ("mint-bound-slot",
       shell_mp "  require Context.Tx.MintsAssetAtLeast(policyA, tokenA, Datum.x div 2);\n");
      ("spend-bound-slot",
       shell_mp "  require Context.Tx.SpendsAssetAtLeast(policyA, tokenA, Datum.x mod 2);\n");
      ("validity-deadline-slot",
       shell_mp "  require Context.Validity.StartsAtOrAfter(Datum.x * 2);\n");
      ("paid-amount-slot",
       shell_mp "  require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.x * 2);\n");
      ("operator-words-stay-identifiers",
       shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(div, 5);\n");
    ]
  in
  List.iter (fun (name, src) -> parse_ok ~msg:name src) cases

(* ------------------------------------------------------------------ *)
(* 2. Multiplication — dynamic (datum leaf) and static (folded).        *)
(* ------------------------------------------------------------------ *)

let test_mul_value_semantics _ =
  (* Dynamic: bound = Datum.x * 2. *)
  let src_dyn =
    shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, Datum.x * 2);\n"
  in
  let arts_dyn = compile_ok ~msg:"mul dynamic" src_dyn in
  assert_bool
    "dynamic mul lowers to the multiplyInteger builtin"
    (let text = arts_dyn.Arts.uplc_text in
     let needle = "multiplyInteger" in
     let n = String.length text and m = String.length needle in
     let rec scan i = i + m <= n && (String.sub text i m = needle || scan (i + 1)) in
     scan 0);
  (* x = 25 → bound 50: inclusive >= at 50, short at 49. *)
  assert_unit ~msg:"25*2=50, output 50"
    (eval arts_dyn (set_output_lovelace 50 (set_datum_int_at 1 25 (base_ctx ()))));
  assert_failure_outcome ~msg:"25*2=50, output 49 short"
    (eval arts_dyn (set_output_lovelace 49 (set_datum_int_at 1 25 (base_ctx ()))));
  (* x = -25 → bound -50: a negative live minimum rejects (the leg's
     non-negative guard), never accepts trivially. *)
  assert_failure_outcome ~msg:"-25*2=-50 rejects"
    (eval arts_dyn (set_output_lovelace 100 (set_datum_int_at 1 (-25) (base_ctx ()))));
  (* Static: 6 * 7 folds at resolve — same acceptance boundary as the
     literal 42, and NO multiplyInteger reaches the residual. *)
  let src_fold =
    shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 6 * 7);\n"
  in
  let arts_fold = compile_ok ~msg:"mul folded" src_fold in
  assert_bool
    "folded mul emits no multiplyInteger"
    (not
       (let text = arts_fold.Arts.uplc_text in
        let needle = "multiplyInteger" in
        let n = String.length text and m = String.length needle in
        let rec scan i = i + m <= n && (String.sub text i m = needle || scan (i + 1)) in
        scan 0));
  assert_unit ~msg:"6*7=42, output 42"
    (eval arts_fold (set_output_lovelace 42 (base_ctx ())));
  assert_failure_outcome ~msg:"6*7=42, output 41 short"
    (eval arts_fold (set_output_lovelace 41 (base_ctx ())))

(* ------------------------------------------------------------------ *)
(* 3. Division — truncation toward zero on all four sign pairs.         *)
(*    div = quotientInteger; floor division would differ at (-7,-2)     *)
(*    (-4 vs 3) and at the composed probe ((-7 div 2) * -2: 8 vs 6).    *)
(* ------------------------------------------------------------------ *)

let test_div_truncation_signs _ =
  let div_src d =
    shell_mp
      (Printf.sprintf
         "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, %s);\n" d)
  in
  (* Both positive: 7 div 2 = 3. *)
  let arts_pp = compile_ok ~msg:"div 7/2" (div_src "7 div 2") in
  assert_unit ~msg:"7 div 2 = 3" (eval arts_pp (set_output_lovelace 3 (base_ctx ())));
  assert_failure_outcome ~msg:"7 div 2 = 3, output 2 short"
    (eval arts_pp (set_output_lovelace 2 (base_ctx ())));
  (* Negative dividend, negative divisor: -7 div -2 = 3 (truncation);
     floor division would give -4 and the negative-bound guard would
     reject. Accepting at 3 PINS truncate-toward-zero. *)
  let arts_nn = compile_ok ~msg:"div -7/-2" (div_src "-7 div -2") in
  assert_unit ~msg:"-7 div -2 = 3 (truncating, not flooring)"
    (eval arts_nn (set_output_lovelace 3 (base_ctx ())));
  (* Negative dividend, positive divisor, composed so the result is
     positive (left-assoc chains, no parens on this surface):
     Datum.x div 2 * -2 = (Datum.x div 2) * -2 = 6 (truncation); floor
     division would give (-4) * -2 = 8. Bound exactly 6: accept at 6,
     reject at 5 — a floor-bound of 8 would reject both. *)
  let arts_np =
    compile_ok ~msg:"div (-7/2)*-2" (div_src "Datum.x div 2 * -2")
  in
  assert_unit ~msg:"(-7 div 2) * -2 = 6"
    (eval arts_np
       (set_output_lovelace 6 (set_datum_int_at 1 (-7) (base_ctx ()))));
  assert_failure_outcome ~msg:"(-7 div 2) * -2 = 6, output 5 short"
    (eval arts_np
       (set_output_lovelace 5 (set_datum_int_at 1 (-7) (base_ctx ()))));
  (* Positive dividend, negative divisor: 7 div -2 = -3 (truncation);
     the FOLD produces Int_lit -3, and the use-site non-negative law
     refuses a negative literal bound at check time (PASC-P5-E009).
     Folding to -3 (truncation) rather than -4 (floor) is what the
     located refusal proves; the runtime twin is the mod -7 mod 2 case
     in the check-time test below. *)
  assert_diagnostic ~msg:"7 div -2 folds to -3; negative literal bound refuses"
    ~code:"PASC-P5-E009" ~line:12
    (div_src "7 div -2")

(* ------------------------------------------------------------------ *)
(* 4. Modulo — remainderInteger (sign of the dividend).                 *)
(*    modInteger (sign of the divisor) would differ at (-7 mod 2): +1   *)
(*    vs -1, and at (7 mod -2): -1 vs 1.                                *)
(* ------------------------------------------------------------------ *)

let test_mod_truncation_signs _ =
  let mod_src d =
    shell_mp
      (Printf.sprintf
         "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, %s);\n" d)
  in
  (* Both positive: 7 mod 2 = 1. *)
  let arts_pp = compile_ok ~msg:"mod 7%%2" (mod_src "7 mod 2") in
  assert_unit ~msg:"7 mod 2 = 1" (eval arts_pp (set_output_lovelace 1 (base_ctx ())));
  assert_failure_outcome ~msg:"7 mod 2 = 1, output 0 short"
    (eval arts_pp (set_output_lovelace 0 (base_ctx ())));
  (* Positive dividend, negative divisor: 7 mod -2 = 1 (sign of the
     dividend); modInteger would give -1 and reject. *)
  let arts_pn = compile_ok ~msg:"mod 7%%-2" (mod_src "7 mod -2") in
  assert_unit ~msg:"7 mod -2 = 1 (sign of the dividend)"
    (eval arts_pn (set_output_lovelace 1 (base_ctx ())));
  (* Negative dividend, positive divisor: -7 mod 2 = -1 (sign of the
     dividend); modInteger would give +1 and compile. The fold lands on
     Int_lit -1, and the use-site non-negative law refuses a negative
     literal bound at CHECK time (PASC-P5-E009, located) — the refusal
     itself PINS the sign law. *)
  assert_diagnostic ~msg:"-7 mod 2 folds to -1; negative literal bound refuses"
    ~code:"PASC-P5-E009" ~line:12
    (mod_src "-7 mod 2");
  (* Negative dividend, negative divisor: -7 mod -2 = -1 → the same
     check-time refusal. *)
  assert_diagnostic ~msg:"-7 mod -2 folds to -1; negative literal bound refuses"
    ~code:"PASC-P5-E009" ~line:12
    (mod_src "-7 mod -2")
  (* The division identity (a div b)*b + (a mod b) = a is pinned by the
     pair of tests above: 7 = 3*2+1, -7 = 3*-2+(-1), -7 = (-3)*2+(-1). *)

(* ------------------------------------------------------------------ *)
(* 5. Division by zero — the house law: a computed zero divisor rejects *)
(*    at run time — never a default, never a silent accept. The reject  *)
(*    carries a located message at the CPS layer (TLocated span +       *)
(*    TError "pascard-arith: … by zero at file:line:col"); the shipped  *)
(*    UPLC `error` builtin is payload-less (src/uplc/codegen_textual.ml *)
(*    emits bare Error for every TError, the VP lane's rejects          *)
(*    included), so the eval-level assertion is the fail-closed         *)
(*    outcome, and the fully located static twin is PASC-P5-E026        *)
(*    (check-time, next test).                                          *)
(* ------------------------------------------------------------------ *)

let zero_divisor_src op =
  shell_mp
    (Printf.sprintf
       "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, Datum.x %s Datum.y);\n"
       op)

let test_runtime_division_by_zero _ =
  let arts = compile_ok ~msg:"div-by-zero compiles" (zero_divisor_src "div") in
  (* Divisor 0 from the datum: the guard rejects even against a large
     output — fail-closed, never a default value. *)
  assert_failure_outcome ~msg:"divisor 0 rejects"
    (eval arts
       (set_output_lovelace 100
          (set_datum_int_at 2 0 (set_datum_int_at 1 7 (base_ctx ())))));
  (* Control: a non-zero divisor divides (7 div 2 = 3). *)
  assert_unit ~msg:"7 div 2 = 3 at run time"
    (eval arts
       (set_output_lovelace 3
          (set_datum_int_at 2 2 (set_datum_int_at 1 7 (base_ctx ())))))

let test_runtime_modulo_by_zero _ =
  let arts = compile_ok ~msg:"mod-by-zero compiles" (zero_divisor_src "mod") in
  assert_failure_outcome ~msg:"modulus 0 rejects"
    (eval arts
       (set_output_lovelace 100
          (set_datum_int_at 2 0 (set_datum_int_at 1 7 (base_ctx ())))));
  (* Control: a non-zero modulus reduces (7 mod 2 = 1). *)
  assert_unit ~msg:"7 mod 2 = 1 at run time"
    (eval arts
       (set_output_lovelace 1
          (set_datum_int_at 2 2 (set_datum_int_at 1 7 (base_ctx ())))))

(* ------------------------------------------------------------------ *)
(* 6. Literal zero divisors refuse at CHECK time (PASC-P5-E026),        *)
(*    located at the divisor.                                           *)
(* ------------------------------------------------------------------ *)

let test_check_time_literal_zero _ =
  (* Dynamic dividend, literal zero divisor: refused before lowering. *)
  assert_diagnostic ~msg:"Datum.x div 0 must refuse at check time"
    ~code:"PASC-P5-E026" ~line:12
    (shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, Datum.x div 0);\n");
  (* Literal-only tree: the folded path refuses too. *)
  assert_diagnostic ~msg:"5 div 0 must refuse at check time"
    ~code:"PASC-P5-E026" ~line:12
    (shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 5 div 0);\n");
  assert_diagnostic ~msg:"5 mod 0 must refuse at check time"
    ~code:"PASC-P5-E026" ~line:12
    (shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 5 mod 0);\n");
  (* Control: 0 as the DIVIDEND is fine — it folds to bound 0, which is
     trivially met (the family's absent/zero-bound semantics). *)
  let arts =
    compile_ok ~msg:"zero dividend ok"
      (shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 0 div 5);\n")
  in
  assert_unit ~msg:"0 div 5 = 0; bound 0 is trivially met"
    (eval arts (set_output_lovelace 1 (base_ctx ())))

(* ------------------------------------------------------------------ *)
(* 7. Legacy-route refusal (PASC-P5-E027): dynamic arithmetic on a      *)
(*    legacy predicate leg refuses, located — never silently lowered.   *)
(* ------------------------------------------------------------------ *)

let test_legacy_route_refusal _ =
  assert_diagnostic ~msg:"dynamic validity-deadline arithmetic must refuse"
    ~code:"PASC-P5-E027" ~line:12
    (shell_legacy "  require Context.Validity.StartsAtOrAfter(Datum.x * 2);\n");
  assert_diagnostic ~msg:"dynamic paid-amount arithmetic must refuse"
    ~code:"PASC-P5-E027" ~line:12
    (shell_legacy
       "  require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.x div 2);\n")

(* ------------------------------------------------------------------ *)
(* 8. Legacy literal fold: a literal-only tree folds at resolve, so the *)
(*    legacy lowering sees a plain Int_lit — compiled and evaluated.    *)
(* ------------------------------------------------------------------ *)

let test_legacy_literal_fold _ =
  let src6 =
    shell_legacy "  require Context.Tx.ValuePaidToAtLeast(out_addr0, 2 * 3);\n"
  in
  let arts6 = compile_ok ~msg:"legacy folded minimum 6" src6 in
  (* FAM-2: the keyed c01 output pays the frozen party key 10 lovelace. *)
  assert_unit ~msg:"folded 2*3=6 <= 10" (eval arts6 (base_ctx ()));
  let src12 =
    shell_legacy "  require Context.Tx.ValuePaidToAtLeast(out_addr0, 2 * 6);\n"
  in
  let arts12 = compile_ok ~msg:"legacy folded minimum 12" src12 in
  assert_failure_outcome ~msg:"folded 2*6=12 > 10"
    (eval arts12 (base_ctx ()))

(* ------------------------------------------------------------------ *)
(* 9. Located diagnostics on malformed uses.                            *)
(* ------------------------------------------------------------------ *)

let test_malformed_uses _ =
  (* Arithmetic in a bytes slot (SignedBy) — the multiplicative level only
     parses at Integer slots; the STAR position is located. *)
  parse_fails_at ~msg:"arith in a bytes slot must refuse" ~line:12 ~col:49
    (shell_mp "  require Context.Tx.SignedBy(Datum.beneficiary * Datum.x);\n");
  (* Dangling operator. *)
  parse_fails_at ~msg:"dangling operator must refuse" ~line:12 ~col:63
    (shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 2 * );\n");
  (* Unknown const leaf — a located resolve diagnostic. *)
  assert_diagnostic ~msg:"unknown integer const leaf must refuse"
    ~code:"PASC-P5-E005" ~line:12
    (shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, price * 2);\n");
  (* A wrong-typed datum leaf is located. *)
  assert_diagnostic ~msg:"bytes datum leaf in an int tree must refuse"
    ~code:"PASC-P5-E005" ~line:12
    (shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, Datum.beneficiary * 2);\n")

(* ------------------------------------------------------------------ *)
(* 10. Additivity: plain atom operands and the FC05 vault unchanged.    *)
(* ------------------------------------------------------------------ *)

let test_additive_plain_operands _ =
  let src =
    shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, Datum.x);\n"
  in
  let arts = compile_ok ~msg:"plain datum operand" src in
  assert_unit ~msg:"plain bound 10 >= 10"
    (eval arts (set_output_lovelace 10 (set_datum_int_at 1 10 (base_ctx ()))));
  assert_failure_outcome ~msg:"plain bound 11 > 10"
    (eval arts (set_output_lovelace 10 (set_datum_int_at 1 11 (base_ctx ()))))

let fc05_vault_source =
  {|program VaultClaimCancelV2;
params Context
type VaultDatum record
  beneficiary: PaymentKeyHash;
  custodian: PaymentKeyHash;
  deadline: Integer;
  minimum: Integer;
end;
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(Datum.beneficiary);
    require Context.Validity.StartsAtOrAfter(Datum.deadline);
    require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(Datum.custodian);
    accept
  end
  end
end.|}

let test_additive_fc05_still_compiles _ =
  let outcome = CV2.compile_source ~filename:"vault.pascard" fc05_vault_source in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics)
    ->
        assert_bool "FC05 residual non-empty"
          (String.length arts.Arts.uplc_text > 0)
  | _ ->
      let diags =
        String.concat "; "
          (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
      in
      assert_failure (Printf.sprintf "FC05 vault regressed: [%s]" diags)

let suite =
  "MP pascard infix mul div mod"
  >::: [
         "parse positive (operators, slots, chains, spellings)"
         >:: test_parse_positive;
         "multiplication value semantics (dynamic + folded)"
         >:: test_mul_value_semantics;
         "division truncation signs (all four quadrants)"
         >:: test_div_truncation_signs;
         "modulo remainder signs (all four quadrants)"
         >:: test_mod_truncation_signs;
         "runtime division by zero rejects, located"
         >:: test_runtime_division_by_zero;
         "runtime modulo by zero rejects, located"
         >:: test_runtime_modulo_by_zero;
         "literal zero divisors refuse at check time (PASC-P5-E026)"
         >:: test_check_time_literal_zero;
         "legacy-route dynamic arithmetic refuses (PASC-P5-E027)"
         >:: test_legacy_route_refusal;
         "legacy literal fold compiles and evaluates"
         >:: test_legacy_literal_fold;
         "located diagnostics on malformed uses" >:: test_malformed_uses;
         "additive: plain operands unchanged" >:: test_additive_plain_operands;
         "additive: FC05 vault still compiles"
         >:: test_additive_fc05_still_compiles;
       ]

let () = run_test_tt_main suite
