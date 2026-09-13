(* RT-P1 (2026-09-12 defect campaign) — dedicated legacy-surface retirement
   diagnostic.

   Legacy line-oriented PROGRAM sources (the retired W6-era surface:
   `program <Name>` without the current `;`/params/const headers, or
   `begin` directly after the header) used to die inside the canonical v2
   parser as a generic [PASC-P5-E010] "expected ';'" / "expected params".
   The route owner now refuses them up front with
   [PASC-CLI-LEGACY-RETIRE] naming the migration path (contrast AdaBasic's
   ABAS-CLI-LEGACY-RETIRE).

   Tests (test law +/−/R), through the public [Pascard] facade:
   + rt_p1_pos_legacy_gets_retire_diagnostic — legacy sources get the
     retirement diagnostic with migration guidance, and current-route
     sources (canonical + script-record) still compile untouched.
   − rt_p1_neg_no_generic_e010_for_legacy — no legacy-class source reports
     the generic [PASC-P5-E010] anymore.
   R reg_RT_P1_expected_semicolon_gone — the review's captured refusal
     (runtime evidence P11: [PASC-P5-E010] "expected ';'") is asserted
     against the new diagnostic: the same source that produced it now
     produces the retire code, and neither the code nor the captured text
     appears. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module P = Cabol_pascard.Pascard

let retire_code = "PASC-CLI-LEGACY-RETIRE"

(* The captured legacy refusal class: `program <Name>` + params/require
   lines without the current `;`-terminated headers. *)
let legacy_sources =
  [ ("wirth_accept", {|program WirthAccept
params ctx
purpose spending
{
accept
}|});
    ("require_chain", {|program RequireChain
params ctx
require-eq 1 1
lovelace-leq 5 10
accept|});
    ("wirth_begin_end", {|program WirthBeginEnd;
begin
  accept
end.|});
    ("missing_semi", {|program MissingSemi
params Context
const ben: PaymentKeyHash = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3";
begin
  require Context.Tx.SignedBy(ben);
  accept
end.|}) ]

let canonical_source =
  {|program Rtp1Canonical;
params Context
const ben: PaymentKeyHash = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3";
begin
  require Context.Tx.SignedBy(ben);
  accept
end.|}

let script_record_source =
  {|program Rtp1ScriptRecord;
plutus v3
purpose spending
type GiftDatum record beneficiary:PubKeyHash
params Context: ScriptContext of GiftDatum
redeemer _
begin
  require Context.Tx.SignedBy(Context.Datum.beneficiary);
  accept
end.|}

let test_rt_p1_pos_legacy_gets_retire_diagnostic _ =
  List.iter
    (fun (label, src) ->
      let outcome = P.compile_source src in
      (match outcome.Compile.artifacts with
      | None -> ()
      | Some _ ->
          assert_failure (label ^ ": legacy source must be refused"));
      let codes =
        List.map (fun (d : Diag.t) -> d.Diag.code) outcome.Compile.diagnostics
      in
      assert_bool
        (label ^ ": carries the retirement diagnostic, got: "
        ^ String.concat ", " codes)
        (List.mem retire_code codes);
      (match
         List.find_opt (fun (d : Diag.t) -> d.Diag.code = retire_code)
           outcome.Compile.diagnostics
      with
      | None -> assert_failure (label ^ ": retire diagnostic missing")
      | Some d ->
          assert_bool (label ^ ": names the migration path")
            (let msg = d.Diag.message in
             let contains sub =
               let n = String.length sub and len = String.length msg in
               let rec go i =
                 if i + n > len then false
                 else if String.sub msg i n = sub then true
                 else go (i + 1)
               in
               go 0
             in
             contains "migrate" && contains "examples/pascard/legacy");
          (* Located at the program header (line 1), not EOF. *)
          (match d.Diag.primary with
          | Some loc -> assert_equal ~msg:(label ^ ": primary line") 1 loc.Diag.line_start
          | None -> assert_failure (label ^ ": retire diagnostic unlocated"))))
    legacy_sources;
  (* Positive control: current sources are untouched. *)
  (match (P.compile_source canonical_source).Compile.artifacts with
  | Some _ -> () | None -> assert_failure "canonical control broke");
  (match (P.compile_source script_record_source).Compile.artifacts with
  | Some _ -> () | None -> assert_failure "script-record control broke")

let test_rt_p1_neg_no_generic_e010_for_legacy _ =
  List.iter
    (fun (label, src) ->
      let outcome = P.compile_source src in
      let e010 =
        List.exists
          (fun (d : Diag.t) -> d.Diag.code = "PASC-P5-E010")
          outcome.Compile.diagnostics
      in
      assert_bool (label ^ ": generic E010 no longer appears") (not e010);
      (* check_source agrees with compile. *)
      let check = P.check_source src in
      let e010_check =
        List.exists (fun (d : Diag.t) -> d.Diag.code = "PASC-P5-E010") check
      in
      assert_bool (label ^ ": check_source also refuses without E010")
        (Diag.has_error check && not e010_check))
    legacy_sources

let test_reg_RT_P1_expected_semicolon_gone _ =
  (* Runtime evidence P11: `program WirthAccept / params ctx …` compiled to
     "[PASC-P5-E010] expected ';'". The same shape now carries the retire
     code and neither the generic code nor the captured text. *)
  let src = "program WirthAccept\nparams ctx\npurpose spending\n{\naccept\n}" in
  let outcome = P.compile_source src in
  assert_bool "legacy refusal still refuses"
    (match outcome.Compile.artifacts with None -> true | Some _ -> false);
  let text =
    String.concat "\n"
      (List.map
         (fun (d : Diag.t) -> d.Diag.code ^ ": " ^ d.Diag.message)
         outcome.Compile.diagnostics)
  in
  assert_bool ("captured generic refusal text must be gone: " ^ text)
    (not
       (let n = String.length "expected ';'" and m = String.length text in
        let rec go i =
          if i + n > m then false
          else if String.sub text i n = "expected ';'" then true
          else go (i + 1)
        in
        go 0
        && String.length text > 0));
  assert_bool "retire code present in the refusal text"
    (let n = String.length retire_code and m = String.length text in
     let rec go i =
       if i + n > m then false
       else if String.sub text i n = retire_code then true
       else go (i + 1)
     in
     go 0)

let () =
  run_test_tt_main
    ("test-rt-p1-legacy-retire"
    >::: [
           "rt_p1_pos_legacy_gets_retire_diagnostic"
           >:: test_rt_p1_pos_legacy_gets_retire_diagnostic;
           "rt_p1_neg_no_generic_e010_for_legacy"
           >:: test_rt_p1_neg_no_generic_e010_for_legacy;
           "reg_RT_P1_expected_semicolon_gone"
           >:: test_reg_RT_P1_expected_semicolon_gone;
         ])
