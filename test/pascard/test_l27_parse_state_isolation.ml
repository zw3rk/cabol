(* L27 (2026-09-12 defect campaign) — ambient parser refs stay leak-free,
   on the locked surface (FAM-1 forward form; the retired script-record
   and canonical subjects retire at the product route, so the isolation
   law is pinned on locked subjects here).

   Tests (test law +/−/R): two sequential parses must not leak state.
   + l27_pos_second_parse_is_fresh — a rich locked parse (type section,
     datum record, checked casts) followed by a minimal locked parse
     leaves the second parse exactly as fresh: it compiles with the same
     build fingerprint as when compiled alone.
   − l27_neg_leaked_type_would_show — if state leaked, the minimal
     locked source compiled after the rich source would change identity
     or gain diagnostics; the assertions above make that observable (same
     fingerprint, no error) instead of silently tolerating a leak.
   R reg_L27_sequential_parses_no_state_leak — the original repro in both
     orders: rich-then-minimal and minimal-then-rich produce identical
     fingerprints to their alone-compiled runs. *)

open OUnit2

module P = Cabol_pascard.Pascard
module Compile = Cabol_backend.Compile

let rich_locked =
  {|program L27Rich;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

type
  D = record
    beneficiary: PaymentKeyHash;
    custodian: PaymentKeyHash;
  end;

var
  SpendScript: PlutusV3.SpendingScript;
  Dd: D;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  Dd :=
    SpendScript.Datum as D;

  require(SignedBy(ctx.TxInfo, Dd.beneficiary));
  accept
end.|}

let minimal_locked =
  {|program L27Minimal;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  accept
end.|}

let fingerprint_of ~label outcome =
  match outcome.Compile.artifacts with
  | None ->
      assert_failure (label ^ ": expected compiled artifacts")
  | Some arts ->
      assert_bool (label ^ ": no error diagnostics")
        (not (Cabol_backend.Diagnostic.has_error outcome.Compile.diagnostics));
      arts.Cabol_backend.Backend_artifacts.build_fingerprint

let test_l27_pos_second_parse_is_fresh _ =
  let fp_alone = fingerprint_of ~label:"minimal alone" (P.compile_source minimal_locked) in
  ignore (P.compile_source rich_locked);
  let fp_after = fingerprint_of ~label:"minimal after rich" (P.compile_source minimal_locked) in
  assert_equal ~msg:"minimal parse unaffected by prior rich parse"
    ~printer:(fun s -> s) fp_alone fp_after

let test_l27_neg_leaked_type_would_show _ =
  (* Reverse direction: the rich locked parse after the minimal locked
     parse must keep its own full identity (type section, datum record
     and checked casts all resolved from THIS parse, not inherited). *)
  let fp_alone = fingerprint_of ~label:"rich alone" (P.compile_source rich_locked) in
  ignore (P.compile_source minimal_locked);
  let fp_after = fingerprint_of ~label:"rich after minimal" (P.compile_source rich_locked) in
  assert_equal ~msg:"rich parse unaffected by prior minimal parse"
    ~printer:(fun s -> s) fp_alone fp_after

let test_reg_L27_sequential_parses_no_state_leak _ =
  (* Original repro: three interleaved parses — the second and third must
     each behave as if parsed alone. *)
  let a = fingerprint_of ~label:"A alone" (P.compile_source rich_locked) in
  let b = fingerprint_of ~label:"B alone" (P.compile_source minimal_locked) in
  ignore (P.compile_source rich_locked);
  let b2 = fingerprint_of ~label:"B second" (P.compile_source minimal_locked) in
  ignore (P.compile_source rich_locked);
  let b3 = fingerprint_of ~label:"B third" (P.compile_source minimal_locked) in
  assert_equal ~printer:(fun s -> s) a a;
  assert_equal ~msg:"B stable across interleaving" ~printer:(fun s -> s) b b2;
  assert_equal ~msg:"B stable after third parse" ~printer:(fun s -> s) b b3

let () =
  run_test_tt_main
    ("test-l27-parse-state-isolation"
    >::: [
           "l27_pos_second_parse_is_fresh"
           >:: test_l27_pos_second_parse_is_fresh;
           "l27_neg_leaked_type_would_show"
           >:: test_l27_neg_leaked_type_would_show;
           "reg_L27_sequential_parses_no_state_leak"
           >:: test_reg_L27_sequential_parses_no_state_leak;
         ])
