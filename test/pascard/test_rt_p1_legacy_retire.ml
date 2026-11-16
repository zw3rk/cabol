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
     retirement diagnostic with migration guidance. FAM-1 retirement
     (lane 88 r9): the current-route controls (canonical + script-record)
     no longer compile — they retire with located 1:1
     [PASC-SURFACE-RETIRED] naming their surface and the locked form,
     with no artifact.
   − rt_p1_neg_no_generic_e010_for_legacy — no legacy-class source reports
     the generic [PASC-P5-E010] anymore.
   R reg_RT_P1_expected_semicolon_gone — the review's captured refusal
     (runtime evidence P11: [PASC-P5-E010] "expected ';'") is asserted
     against the new diagnostic: the same source that produced it now
     produces the retire code, and neither the code nor the captured text
     appears.
   R reg_RT_P1_retired_fixtures_pinned — R2 lane (review N4, 2026-11-03):
     the 15 retired v1 fixture files themselves (every legacy-classified
     file under test/pascard/fixtures except require_chain.pascard,
     which the L31 fence already reads) are pinned as expected
     [PASC-CLI-LEGACY-RETIRE] refusals, so the kept evidence is
     exercised. *)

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

let contains_sub hay needle =
  let n = String.length needle and len = String.length hay in
  let rec go i =
    if i + n > len then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  go 0

(* FAM-1 retirement (lane 88 r9) control: [src] is an older-route program.
   It must refuse through [P.compile_source] with located 1:1
   [PASC-SURFACE-RETIRED] naming [route_label] and the locked form, and
   produce no artifact. *)
let assert_surface_retired ~label ~route_label src =
  let outcome = P.compile_source src in
  (match outcome.Compile.artifacts with
  | None -> ()
  | Some _ -> assert_failure (label ^ ": retired source must be refused"));
  assert_bool (label ^ ": reports an error")
    (Diag.has_error outcome.Compile.diagnostics);
  (match
     List.find_opt
       (fun (d : Diag.t) -> d.Diag.code = "PASC-SURFACE-RETIRED")
       outcome.Compile.diagnostics
   with
  | None -> assert_failure (label ^ ": retire diagnostic missing")
  | Some d ->
      assert_bool (label ^ ": names " ^ route_label)
        (contains_sub d.Diag.message route_label);
      assert_bool (label ^ ": names the locked form")
        (contains_sub d.Diag.message "locked surface");
      (match d.Diag.primary with
      | None -> assert_failure (label ^ ": retire diagnostic unlocated")
      | Some loc ->
          assert_equal ~msg:(label ^ ": retire primary line") 1
            loc.Diag.line_start;
          assert_equal ~msg:(label ^ ": retire primary column") 1
            loc.Diag.col_start))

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
  (* FAM-1 retirement (lane 88 r9): the older-route controls retire at
     the product route — located 1:1 [PASC-SURFACE-RETIRED] naming their
     surface and the locked form, with no artifact. *)
  assert_surface_retired ~label:"canonical control"
    ~route_label:"canonical v2 surface is retired" canonical_source;
  assert_surface_retired ~label:"script-record control"
    ~route_label:"menhir script-record surface is retired" script_record_source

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

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let fixture_path name =
  Filename.concat
    (Filename.concat project_root "test/pascard/fixtures")
    name

(* Every legacy-classified fixture file except require_chain.pascard
   (read by the L31 fence through the sealed legacy parser). Verified
   2026-11-03: each refuses through the product route with exactly the
   retirement diagnostic (main-exe probe and this loop). *)
let retired_fixture_files =
  [ "accept.pascard"; "c01_live_case.pascard"; "c01_live_sc.pascard";
    "c06_live_sc.pascard"; "let_bind.pascard"; "lovelace_leq_ok.pascard";
    "multi_require.pascard"; "purpose_minting.pascard";
    "purpose_minting_params_first.pascard"; "redeemer_unit.pascard";
    "reject.pascard"; "reject_bare.pascard"; "require_eq_ok.pascard";
    "require_eq_var.pascard"; "require_false.pascard" ]

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let test_reg_RT_P1_retired_fixtures_pinned _ =
  assert_equal ~msg:"retired fixture count" 15
    (List.length retired_fixture_files);
  List.iter
    (fun name ->
      let path = fixture_path name in
      assert_bool (name ^ ": fixture file exists") (Sys.file_exists path);
      let src = read_file path in
      let outcome = P.compile_source src in
      assert_equal ~msg:(name ^ ": no artifacts") None
        outcome.Compile.artifacts;
      let codes =
        List.map (fun (d : Diag.t) -> d.Diag.code) outcome.Compile.diagnostics
      in
      assert_bool
        (name ^ ": carries the retirement diagnostic, got: "
        ^ String.concat ", " codes)
        (List.mem retire_code codes);
      assert_bool (name ^ ": no generic E010")
        (not (List.mem "PASC-P5-E010" codes));
      (match
         List.find_opt (fun (d : Diag.t) -> d.Diag.code = retire_code)
           outcome.Compile.diagnostics
       with
      | None -> assert_failure (name ^ ": retire diagnostic missing")
      | Some d -> (
          match d.Diag.primary with
          | Some loc -> assert_equal ~msg:(name ^ ": primary line") 1 loc.Diag.line_start
          | None -> assert_failure (name ^ ": retire diagnostic unlocated")));
      (* check_source agrees with compile on the file. *)
      let check = P.check_source src in
      let check_codes = List.map (fun (d : Diag.t) -> d.Diag.code) check in
      assert_bool (name ^ ": check carries the retirement diagnostic")
        (List.mem retire_code check_codes);
      assert_bool (name ^ ": check has an error")
        (Diag.has_error check))
    retired_fixture_files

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
           "reg_RT_P1_retired_fixtures_pinned"
           >:: test_reg_RT_P1_retired_fixtures_pinned;
         ])
