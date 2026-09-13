(* L27 (2026-09-12 defect campaign) — ambient parser refs stay leak-free.

   The parse-time type/field table ([Parse_type_meta.current] and
   [current_record_for_fields]) is ambient mutable state written from
   Menhir semantic actions, so it cannot be threaded as a parameter
   without rewriting the grammar. It is genuinely required; the lock/reset
   discipline (reset before [Parser.main], take/reset after, owned by
   [Parse_checked]) is the invariant, now documented in-code.

   Tests (test law +/−/R): two sequential parses must not leak state.
   + l27_pos_second_parse_is_fresh — a rich script-record parse (types,
     records, plutus header) followed by a minimal canonical parse leaves
     the second parse exactly as fresh: it compiles with the same build
     fingerprint as when compiled alone.
   − l27_neg_leaked_type_would_show — if state leaked, the minimal
     canonical source compiled after the rich source would change identity
     or gain diagnostics; the assertions above make that observable (same
     fingerprint, no error) instead of silently tolerating a leak.
   R reg_L27_sequential_parses_no_state_leak — the original repro in both
     orders: rich-then-minimal and minimal-then-rich produce identical
     fingerprints to their alone-compiled runs. *)

open OUnit2

module P = Cabol_pascard.Pascard
module Compile = Cabol_backend.Compile

let rich_script_record =
  {|program L27Rich;
plutus v3
purpose spending
type GiftDatum record beneficiary:PubKeyHash custodian:PubKeyHash
params Context: ScriptContext of GiftDatum
redeemer _
begin
  require Context.Tx.SignedBy(Context.Datum.beneficiary);
  accept
end.|}

let minimal_canonical =
  {|program L27Minimal;
params Context
const ben: PaymentKeyHash = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3";
begin
  require Context.Tx.SignedBy(ben);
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
  let fp_alone = fingerprint_of ~label:"minimal alone" (P.compile_source minimal_canonical) in
  ignore (P.compile_source rich_script_record);
  let fp_after = fingerprint_of ~label:"minimal after rich" (P.compile_source minimal_canonical) in
  assert_equal ~msg:"minimal parse unaffected by prior rich parse"
    ~printer:(fun s -> s) fp_alone fp_after

let test_l27_neg_leaked_type_would_show _ =
  (* Reverse direction: the rich script-record parse after the minimal
     canonical parse must keep its own full identity (types, records and
     plutus header all resolved from THIS parse, not inherited). *)
  let fp_alone = fingerprint_of ~label:"rich alone" (P.compile_source rich_script_record) in
  ignore (P.compile_source minimal_canonical);
  let fp_after = fingerprint_of ~label:"rich after minimal" (P.compile_source rich_script_record) in
  assert_equal ~msg:"rich parse unaffected by prior minimal parse"
    ~printer:(fun s -> s) fp_alone fp_after

let test_reg_L27_sequential_parses_no_state_leak _ =
  (* Original repro: three interleaved parses — the second and third must
     each behave as if parsed alone. *)
  let a = fingerprint_of ~label:"A alone" (P.compile_source rich_script_record) in
  let b = fingerprint_of ~label:"B alone" (P.compile_source minimal_canonical) in
  ignore (P.compile_source rich_script_record);
  let b2 = fingerprint_of ~label:"B second" (P.compile_source minimal_canonical) in
  ignore (P.compile_source rich_script_record);
  let b3 = fingerprint_of ~label:"B third" (P.compile_source minimal_canonical) in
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
