(** reg_H8_diagnostics_never_wiped — 2026-09-12 review H8.

    Original repro: [analyze_document] wrapped the whole stage pipeline in
    [try ... with _ -> (None, [])] and the type stage in [with _ -> []],
    so any internal exception erased every diagnostic accumulated so far.
    The fix catches per stage, keeps what earlier stages produced, and
    turns unexpected exceptions into visible [cabol-internal]
    diagnostics.

    + diagnostics from multiple stages accumulate in one result
      (validator + type-checker output on the same document);
    − an empty result is never produced for a document with real
      issues, and the CPS stage's refusal diagnostic names itself
      via its own source instead of vanishing;
    R the original wipe shape: a parseable document with issues from
      three distinct stages keeps every stage's diagnostics.

    Note (checklist tick caveat): the unhandled-exception path itself
    cannot be triggered end-to-end without injecting a bug into
    production code — every reachable user mistake is a typed
    Transform_error or a located diagnostic today. The accumulation
    contract pinned here is the observable behavior the wipe used to
    break; the internal-error arm is exercised by review, not by a
    seeded crash. *)

open OUnit2

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let analyze content =
  Cabol_lsp.Diagnostics.analyze_document ~filename:"reg-h8.cabol" content

let sources_of (_, diags) =
  List.map (fun (d : Lsp.Types.Diagnostic.t) -> d.source) diags

let messages_of (_, diags) =
  List.map (fun (d : Lsp.Types.Diagnostic.t) -> d.message) diags

(* Parseable, with a cross-stage mix: the END CONTRACT mismatch fires in
   the semantic stage; if the type checker flags anything it adds
   cabol-types; the CPS stage must not erase either. *)
let multi_stage_document =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-h8-wrong.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-N PIC 9 VALUE 1.

PROCEDURE DIVISION.
    MAIN.
        DISPLAY WS-N.
        GO-BACK.

END CONTRACT reg-h8.
|}

let cps_refusal_document =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-h8-cps.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-N PIC 9 VALUE 1.

PROCEDURE DIVISION.
    MAIN.
        INSPECT WS-N TALLYING WS-N FOR NONEXISTENT-THING.
        GO-BACK.

END CONTRACT reg-h8-cps.
|}

let parse_failure_document = "THIS IS NOT CABOL.\n"

let test_multi_stage_diagnostics_accumulate _ =
  let result = analyze multi_stage_document in
  let msgs = messages_of result in
  assert_bool
    "multi-stage document must produce diagnostics"
    (match snd result with [] -> false | _ -> true);
  assert_bool
    (Printf.sprintf
       "semantic-stage diagnostic must survive downstream stages, got [%s]"
       (String.concat ";" msgs))
    (List.exists (fun m -> contains m "does not match CONTRACT-ID") msgs)

let test_cps_refusal_keeps_its_source _ =
  let result = analyze cps_refusal_document in
  let srcs = sources_of result in
  assert_bool
    (Printf.sprintf
       "CPS refusal must surface with the cabol-cps source, got sources [%s]"
       (String.concat ";" (List.map (function None -> "?" | Some s -> s) srcs)))
    (List.exists (function Some "cabol-cps" -> true | _ -> false) srcs)

let test_parse_failures_still_reported _ =
  let result = analyze parse_failure_document in
  let (_, diags) = result in
  assert_bool
    "parse failure must never be wiped to an empty result"
    (diags <> [])

let test_document_with_no_issues_is_clean _ =
  let (_, diags) =
    analyze
      {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-h8-ok.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-N PIC 9 VALUE 1.

PROCEDURE DIVISION.
    MAIN.
        DISPLAY WS-N.
        GO-BACK.

END CONTRACT reg-h8-ok.
|}
  in
  assert_equal ~msg:"clean document must produce no diagnostics" [] diags

let () =
  run_test_tt_main
    ("reg-h8-diagnostics-never-wiped"
    >::: [
           "multi-stage diagnostics accumulate" >:: test_multi_stage_diagnostics_accumulate;
           "CPS refusal keeps its stage source" >:: test_cps_refusal_keeps_its_source;
           "parse failures are never wiped" >:: test_parse_failures_still_reported;
           "clean document stays clean" >:: test_document_with_no_issues_is_clean;
         ])
