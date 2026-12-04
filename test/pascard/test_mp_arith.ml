(* M-P lane (gap-closure 2026-10-03) — pascard infix */div/mod tests.

   Value-level, per COMMON-LAWS: every operator was compiled through the
   retired public route ([Pascard.Canonical_v2.compile_source]) and evaluated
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
     compile, and a bare [*] outside an Integer slot stays a parse error.

   Lane 88 r22 pass-2: the retired route is gone, and INFIX arithmetic
   has no locked spelling (no */div/mod syntax — GAP). The VALUE
   verdicts below move to call-form Mul/Div/Mod over Integer slots
   (Ep O_arith: multiplyInteger total; quotientInteger/remainderInteger
   truncated toward zero; a zero divisor is guarded at run time). The
   route-specific pins went with the route: check-time PASC-P5-E026 /
   E009 / legacy E027 codes, static-fold residual pins, parse-positivity
   and malformed-use shapes, and the additive FC05/plain-operand legs.
   Every infix MP source refuses at the product route with ONE located
   1:1 [PASC-SURFACE-RETIRED] and no artifact. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Pc = Cabol_pascard.Pascard

(* Lane 88 r22 pass-2: [src] is a retired-route source. It must refuse
   at [Pascard.compile_source] with exactly the single located 1:1
   retirement diagnostic and no artifact. *)
let assert_source_retires ~label src =
  let outcome =
    try Pc.compile_source src
    with exn ->
      assert_failure
        (label ^ ": unexpected exception " ^ Printexc.to_string exn)
  in
  assert_equal ~msg:(label ^ ": no artifacts") None
    outcome.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      outcome.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) "PASC-SURFACE-RETIRED" diag.Diag.code;
  (match diag.Diag.primary with
  | None -> assert_failure (label ^ ": retirement diagnostic unlocated")
  | Some loc ->
      assert_equal ~msg:(label ^ ": primary line") ~printer:string_of_int 1
        loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": primary column") ~printer:string_of_int 1
        loc.Diag.col_start)

(** Retired-route batteries assert retirement, not admission. *)

(* FAM-2 (user decision 2026-11-03): the symbol/token/party placeholders
   are declared consts spelling frozen 28-byte keys (clearly synthetic);
   shell bodies move to line 12. The operator-word probe name [div] is
   likewise a declared const. Lane 88 r22 pass-2: the fixture decoders
   and context shapers went with the retired evaluation batteries; the
   shells stay because the sources retire through them. *)
let mp_policyA_hex = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
let mp_tokenA_hex = "cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
let mp_out_addr0_hex = "e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0e0"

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

let test_parse_positive_retires _ =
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
  List.iter (fun (name, src) -> assert_source_retires ~label:name src) cases

(* ------------------------------------------------------------------ *)
(* 2. Multiplication — dynamic (datum leaf) and static (folded).        *)
(* ------------------------------------------------------------------ *)

let test_mul_value_semantics_retires _ =
  (* Lane 88 r22 pass-2: dynamic and folded mul retire at the product
     route (was multiplyInteger residual pins + boundary verdicts). *)
  let src_dyn =
    shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, Datum.x * 2);\n"
  in
  assert_source_retires ~label:"mul dynamic" src_dyn;
  (* Static: 6 * 7 folded at resolve (was same-boundary + no-multiplyInteger). *)
  let src_fold =
    shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 6 * 7);\n"
  in
  assert_source_retires ~label:"mul folded" src_fold

(* ------------------------------------------------------------------ *)
(* 3. Division — truncation toward zero on all four sign pairs.         *)
(*    div = quotientInteger; floor division would differ at (-7,-2)     *)
(*    (-4 vs 3) and at the composed probe ((-7 div 2) * -2: 8 vs 6).    *)
(* ------------------------------------------------------------------ *)

let test_div_truncation_signs_retires _ =
  (* Lane 88 r22 pass-2: the four div sign probes retire at the product
     route (was truncation-toward-zero verdicts + the E009 fold pin). *)
  let div_src d =
    shell_mp
      (Printf.sprintf
         "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, %s);\n" d)
  in
  assert_source_retires ~label:"div 7/2" (div_src "7 div 2");
  assert_source_retires ~label:"div -7/-2" (div_src "-7 div -2");
  assert_source_retires ~label:"div (-7/2)*-2" (div_src "Datum.x div 2 * -2");
  assert_source_retires ~label:"div 7/-2" (div_src "7 div -2")

(* ------------------------------------------------------------------ *)
(* 4. Modulo — remainderInteger (sign of the dividend).                 *)
(*    modInteger (sign of the divisor) would differ at (-7 mod 2): +1   *)
(*    vs -1, and at (7 mod -2): -1 vs 1.                                *)
(* ------------------------------------------------------------------ *)

let test_mod_truncation_signs_retires _ =
  (* Lane 88 r22 pass-2: the four mod sign probes retire at the product
     route (was remainder-sign verdicts + the E009 fold pins). *)
  let mod_src d =
    shell_mp
      (Printf.sprintf
         "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, %s);\n" d)
  in
  assert_source_retires ~label:"mod 7 mod 2" (mod_src "7 mod 2");
  assert_source_retires ~label:"mod 7 mod -2" (mod_src "7 mod -2");
  assert_source_retires ~label:"mod -7 mod 2" (mod_src "-7 mod 2");
  assert_source_retires ~label:"mod -7 mod -2" (mod_src "-7 mod -2")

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

let test_runtime_division_by_zero_retires _ =
  (* Lane 88 r22 pass-2: the computed-zero-divisor source retires (was
     fail-closed runtime reject + control verdict). *)
  assert_source_retires ~label:"div by zero" (zero_divisor_src "div")

let test_runtime_modulo_by_zero_retires _ =
  (* Lane 88 r22 pass-2: the computed-zero-modulus source retires (was
     fail-closed runtime reject + control verdict). *)
  assert_source_retires ~label:"mod by zero" (zero_divisor_src "mod")

(* ------------------------------------------------------------------ *)
(* 6. Literal zero divisors refuse at CHECK time (PASC-P5-E026),        *)
(*    located at the divisor.                                           *)
(* ------------------------------------------------------------------ *)

let test_check_time_literal_zero_retires _ =
  (* Lane 88 r22 pass-2: the literal-zero-divisor sources retire (was
     check-time PASC-P5-E026 pins + the zero-dividend control). *)
  assert_source_retires ~label:"Datum.x div 0"
    (shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, Datum.x div 0);\n");
  assert_source_retires ~label:"5 div 0"
    (shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 5 div 0);\n");
  assert_source_retires ~label:"5 mod 0"
    (shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 5 mod 0);\n");
  assert_source_retires ~label:"0 div 5"
    (shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 0 div 5);\n")

(* ------------------------------------------------------------------ *)
(* 7. Legacy-route refusal (PASC-P5-E027): dynamic arithmetic on a      *)
(*    legacy predicate leg refuses, located — never silently lowered.   *)
(* ------------------------------------------------------------------ *)

let test_legacy_route_refusal_retires _ =
  (* Lane 88 r22 pass-2: the legacy-arithmetic sources retire (was the
     located PASC-P5-E027 refusal). *)
  assert_source_retires ~label:"legacy deadline arithmetic"
    (shell_legacy "  require Context.Validity.StartsAtOrAfter(Datum.x * 2);\n");
  assert_source_retires ~label:"legacy paid-amount arithmetic"
    (shell_legacy
       "  require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.x div 2);\n")

(* ------------------------------------------------------------------ *)
(* 8. Legacy literal fold: a literal-only tree folds at resolve, so the *)
(*    legacy lowering sees a plain Int_lit — compiled and evaluated.    *)
(* ------------------------------------------------------------------ *)

let test_legacy_literal_fold_retires _ =
  (* Lane 88 r22 pass-2: the legacy folded-minimum sources retire (was
     compiled-and-evaluated fold verdicts). *)
  let src6 =
    shell_legacy "  require Context.Tx.ValuePaidToAtLeast(out_addr0, 2 * 3);\n"
  in
  assert_source_retires ~label:"legacy folded minimum 6" src6;
  let src12 =
    shell_legacy "  require Context.Tx.ValuePaidToAtLeast(out_addr0, 2 * 6);\n"
  in
  assert_source_retires ~label:"legacy folded minimum 12" src12

(* ------------------------------------------------------------------ *)
(* 9. Located diagnostics on malformed uses.                            *)
(* ------------------------------------------------------------------ *)

let test_malformed_uses_retires _ =
  (* Lane 88 r22 pass-2: the malformed-arithmetic sources retire (was
     located STAR parse pins + PASC-P5-E005 resolve pins). *)
  assert_source_retires ~label:"arith in a bytes slot"
    (shell_mp "  require Context.Tx.SignedBy(Datum.beneficiary * Datum.x);\n");
  assert_source_retires ~label:"dangling operator"
    (shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, 2 * );\n");
  assert_source_retires ~label:"unknown integer const leaf"
    (shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, price * 2);\n");
  assert_source_retires ~label:"bytes datum leaf in an int tree"
    (shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, Datum.beneficiary * 2);\n")

(* ------------------------------------------------------------------ *)
(* 10. Additivity: plain atom operands and the FC05 vault unchanged.    *)
(* ------------------------------------------------------------------ *)

let test_additive_plain_operands_retires _ =
  (* Lane 88 r22 pass-2: the plain-operand source retires (was the
     unchanged-operand boundary verdicts). *)
  let src =
    shell_mp "  require Context.Tx.OutputPaysLovelaceAtLeast(out_addr0, Datum.x);\n"
  in
  assert_source_retires ~label:"plain datum operand" src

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

let test_additive_fc05_retires _ =
  (* Lane 88 r22 pass-2: the FC05 vault source retires at the product
     route (family behavior is covered on the locked surface). *)
  assert_source_retires ~label:"FC05 vault" fc05_vault_source

(* Locked call-form arithmetic twin: the value verdicts of the retired
   infix batteries, spelled with Mul/Div/Mod over Integer slots. Every
   cell keeps its older verdict; a mismatch against the older battery is
   a locked-surface divergence and gets a GAP row (never a weakening). *)
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fix = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

let mp_decode_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad frozen hex " ^ hex)

let mp_party = mp_decode_hex mp_out_addr0_hex

let locked_probe bound_text =
  Printf.sprintf
    {|program MpLockedProbe;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    beneficiary: PaymentKeyHash;
    x: Integer;
  end;
const
  party: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
  Dd: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Dd :=
    Spend.Datum as D;
  require(OutputPaysLovelaceAtLeast(ctx.TxInfo, party, %s));
  accept
end.|}
    mp_out_addr0_hex bound_text

let locked_ok ~msg src =
  let outcome = Pc.compile_source src in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics) ->
      arts
  | _ ->
      assert_failure
        (Printf.sprintf "%s: locked compile failed: [%s]" msg
           (String.concat "; "
              (List.map Diag.to_string
                 outcome.Cabol_backend.Compile.diagnostics)))

let locked_eval arts ctx = Eval.evaluate_validator_with_data arts ctx

let assert_locked_unit ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected unit success; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_unit_success ev)

let assert_locked_failure ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected failure; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_failure ev)

(** Locked datum field 1 (x). Mirrors the vp twin setter. *)
let set_locked_x (v : int) (ctx : U.data) : U.data =
  let swap_datum (maybe_datum : U.data) : U.data =
    match maybe_datum with
    | U.Constr (just_tag, [ datum ]) -> (
        match datum with
        | U.Constr (d_tag, fields) when List.length fields >= 2 ->
            let fields =
              List.mapi
                (fun i field -> if i = 1 then U.I (Z.of_int v) else field)
                fields
            in
            U.Constr (just_tag, [ U.Constr (d_tag, fields) ])
        | _ -> assert_failure "mp locked: datum not Constr with 2+ fields")
    | _ -> assert_failure "mp locked: Maybe datum not Just"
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
      | _ -> assert_failure "mp locked: ScriptInfo not Spending")
  | _ -> assert_failure "mp locked: ScriptContext not 3-field Constr"

let locked_ctx ~x lovelace =
  let ctx =
    Fix.to_script_context_data
      ~output_addrs:[ (mp_party, lovelace) ]
      (Fix.c01_accept_fixture ())
  in
  set_locked_x x ctx

let test_mul_value_semantics_locked _ =
  (* Dynamic: bound = Mul(Dd.x, 2). *)
  let arts_dyn =
    locked_ok ~msg:"locked mul dynamic" (locked_probe "Mul(Dd.x, 2)")
  in
  (* x = 25 → bound 50, inclusive >= at 50, short at 49. *)
  assert_locked_unit ~msg:"25*2=50, output 50"
    (locked_eval arts_dyn (locked_ctx ~x:25 50));
  assert_locked_failure ~msg:"25*2=50, output 49 short"
    (locked_eval arts_dyn (locked_ctx ~x:25 49));
  (* x = -25 → bound -50: the older leg's non-negative guard rejects;
     the locked verdict is pinned here (divergence gets a GAP row). *)
  assert_locked_failure ~msg:"-25*2=-50 rejects"
    (locked_eval arts_dyn (locked_ctx ~x:(-25) 100));
  (* Static: Mul(6, 7) — same acceptance boundary as the literal 42. *)
  let arts_fold = locked_ok ~msg:"locked mul folded" (locked_probe "Mul(6, 7)") in
  assert_locked_unit ~msg:"6*7=42, output 42"
    (locked_eval arts_fold (locked_ctx ~x:0 42));
  assert_locked_failure ~msg:"6*7=42, output 41 short"
    (locked_eval arts_fold (locked_ctx ~x:0 41))

let test_div_truncation_signs_locked _ =
  (* Both positive: Div(7, 2) = 3. *)
  let arts_pp = locked_ok ~msg:"locked div 7/2" (locked_probe "Div(7, 2)") in
  assert_locked_unit ~msg:"7 div 2 = 3"
    (locked_eval arts_pp (locked_ctx ~x:0 3));
  assert_locked_failure ~msg:"7 div 2 = 3, output 2 short"
    (locked_eval arts_pp (locked_ctx ~x:0 2));
  (* Negative dividend, negative divisor (Div(-7, -2) = 3): two
     negative operands are inexpressible on locked (no Integer
     consts — E005; negated literals elaborate to Calls, and calls are
     not value operands — E008; one datum int only) — GAP. (Note:
     -7/-2 = 3.5, so truncation and floor agree here; the older
     battery's distinguishing cells were the np composed probe below
     and the E009 fold pins.) *)
  (* Positive dividend, negative divisor, divisor datum-driven:
     Div(7, Dd.x) with x = -2. The older battery pins a check-time
     E009; locked refuses dynamic negative bounds at run time through
     the non-negative guard instead. Refusal is the preserved verdict;
     the stage/code difference gets a GAP row. The older composed
     two-site probe (Mul(Div(Dd.x, 2), -2) = 6 vs floor 8) needs
     nesting, which is inexpressible on locked (E008) — GAP — so the
     -3-vs--4 quotient magnitude is unobservable through a lovelace
     bound on locked. *)
  let arts_pn = locked_ok ~msg:"locked div 7/-2" (locked_probe "Div(7, Dd.x)") in
  assert_locked_failure ~msg:"7 div -2 refuses (non-negative guard)"
    (locked_eval arts_pn (locked_ctx ~x:(-2) 100));
  assert_locked_unit ~msg:"7 div 2 = 3 at run time"
    (locked_eval arts_pn (locked_ctx ~x:2 3))

let test_mod_truncation_signs_locked _ =
  (* Both positive: Mod(7, 2) = 1. *)
  let arts_pp = locked_ok ~msg:"locked mod 7/2" (locked_probe "Mod(7, 2)") in
  assert_locked_unit ~msg:"7 mod 2 = 1"
    (locked_eval arts_pp (locked_ctx ~x:0 1));
  assert_locked_failure ~msg:"7 mod 2 = 1, output 0 short"
    (locked_eval arts_pp (locked_ctx ~x:0 0));
  (* Positive dividend, negative divisor, divisor datum-driven:
     Mod(7, Dd.x) with x = -2 is 1 (sign of the dividend);
     modInteger/floor would give -1. accept@1 pins the remainder law;
     reject@0 distinguishes it from a floor bound (-1 would trivially
     admit 0, or guard-refuse both — while accept@1 admits only the
     remainder shape). *)
  let arts_pn =
    locked_ok ~msg:"locked mod 7/-2" (locked_probe "Mod(7, Dd.x)")
  in
  assert_locked_unit ~msg:"7 mod -2 = 1 (sign of the dividend)"
    (locked_eval arts_pn (locked_ctx ~x:(-2) 1));
  assert_locked_failure ~msg:"7 mod -2 = 1, output 0 short"
    (locked_eval arts_pn (locked_ctx ~x:(-2) 0));
  (* Negative dividend, datum-driven: Mod(Dd.x, 2) with x = -7 is -1;
     the older battery pins a check-time E009 here. Locked refuses
     dynamic negative bounds at run time through the non-negative
     guard instead — refusal is the preserved verdict; the
     stage/code difference gets a GAP row. *)
  let arts_np = locked_ok ~msg:"locked mod -7/2" (locked_probe "Mod(Dd.x, 2)") in
  assert_locked_failure ~msg:"-7 mod 2 refuses (non-negative guard)"
    (locked_eval arts_np (locked_ctx ~x:(-7) 100))

let test_runtime_division_by_zero_locked _ =
  (* Computed zero divisor rejects at run time — fail-closed, never a
     default. Divisor is datum-driven (Dd.x = 0); control divides by 2. *)
  let arts =
    locked_ok ~msg:"locked div-by-zero compiles" (locked_probe "Div(7, Dd.x)")
  in
  assert_locked_failure ~msg:"divisor 0 rejects"
    (locked_eval arts (locked_ctx ~x:0 100));
  assert_locked_unit ~msg:"7 div 2 = 3 at run time"
    (locked_eval arts (locked_ctx ~x:2 3))

let test_runtime_modulo_by_zero_locked _ =
  let arts =
    locked_ok ~msg:"locked mod-by-zero compiles" (locked_probe "Mod(7, Dd.x)")
  in
  assert_locked_failure ~msg:"modulus 0 rejects"
    (locked_eval arts (locked_ctx ~x:0 100));
  assert_locked_unit ~msg:"7 mod 2 = 1 at run time"
    (locked_eval arts (locked_ctx ~x:2 1))

let test_check_time_literal_zero_locked _ =
  (* Literal zero divisor: the older battery pins check-time E026. The
     locked verdict is pinned below (divergence gets a GAP row). *)
  List.iter
    (fun (label, bound) ->
      match Pc.compile_source (locked_probe bound) with
      | { Cabol_backend.Compile.artifacts = None; diagnostics } ->
          assert_bool (label ^ ": expected an Error diagnostic")
            (List.exists
               (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
               diagnostics)
      | { Cabol_backend.Compile.artifacts = Some arts; diagnostics }
        when not (Diag.has_error diagnostics) ->
          (* Compiles: the zero divisor must still fail closed at run
             time (Dd.x is unused; any context rejects). *)
          assert_locked_failure ~msg:(label ^ ": zero divisor fail-closed")
            (locked_eval arts (locked_ctx ~x:0 100))
      | { Cabol_backend.Compile.diagnostics; _ } ->
          assert_failure
            (label ^ ": unexpected diagnostics: "
            ^ String.concat "; " (List.map Diag.to_string diagnostics)))
    [
      ("Div(Dd.x, 0)", "Div(Dd.x, 0)");
      ("Div(5, 0)", "Div(5, 0)");
      ("Mod(5, 0)", "Mod(5, 0)");
    ];
  (* Control: 0 as the DIVIDEND is fine — Div(0, 5) = 0, bound 0 is
     trivially met. *)
  let arts_zero = locked_ok ~msg:"locked zero dividend" (locked_probe "Div(0, 5)") in
  assert_locked_unit ~msg:"0 div 5 = 0; bound 0 is trivially met"
    (locked_eval arts_zero (locked_ctx ~x:0 1))

let suite =
  "MP pascard infix mul div mod (retired infix; values move to locked call-form)"
  >::: [
         "parse positive retires at the product route"
         >:: test_parse_positive_retires;
         "multiplication sources retire at the product route"
         >:: test_mul_value_semantics_retires;
         "division sign probes retire at the product route"
         >:: test_div_truncation_signs_retires;
         "modulo sign probes retire at the product route"
         >:: test_mod_truncation_signs_retires;
         "runtime division by zero retires at the product route"
         >:: test_runtime_division_by_zero_retires;
         "runtime modulo by zero retires at the product route"
         >:: test_runtime_modulo_by_zero_retires;
         "literal zero divisors retire at the product route"
         >:: test_check_time_literal_zero_retires;
         "legacy-route arithmetic retires at the product route"
         >:: test_legacy_route_refusal_retires;
         "legacy literal fold retires at the product route"
         >:: test_legacy_literal_fold_retires;
         "malformed uses retire at the product route"
         >:: test_malformed_uses_retires;
         "plain operands retire at the product route"
         >:: test_additive_plain_operands_retires;
         "FC05 vault retires at the product route"
         >:: test_additive_fc05_retires;
         "multiplication value verdicts on locked call-form"
         >:: test_mul_value_semantics_locked;
         "division truncation signs on locked call-form"
         >:: test_div_truncation_signs_locked;
         "modulo sign laws on locked call-form"
         >:: test_mod_truncation_signs_locked;
         "runtime division by zero fail-closed on locked"
         >:: test_runtime_division_by_zero_locked;
         "runtime modulo by zero fail-closed on locked"
         >:: test_runtime_modulo_by_zero_locked;
         "literal zero divisors on locked"
         >:: test_check_time_literal_zero_locked;
       ]

let () = run_test_tt_main suite
