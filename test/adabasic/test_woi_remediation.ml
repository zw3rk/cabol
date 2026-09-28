(* WO-I defect remediation regressions (DEFECT-REMEDIATION-PACKET-2026-09-27,
   AdaBasic lane). Value-level checks: each test compiles a source snippet
   through the public Surface routes (or calls the fixed function directly)
   and asserts the observable result — a located error where a silently
   weaker validator used to be accepted, and unchanged acceptance for the
   still-legal spellings. *)

open OUnit2
open Cabol_backend
open Cabol_adabasic

let contains haystack needle =
  let alen = String.length needle and hlen = String.length haystack in
  let rec loop index =
    if index + alen > hlen then false
    else if String.sub haystack index alen = needle then true
    else loop (index + 1)
  in
  alen = 0 || loop 0

let render diags =
  String.concat "; " (List.map Diagnostic.to_string diags)

let parse_outcome src = Surface.parse_and_compile src

let assert_compiles name src =
  let out = parse_outcome src in
  assert_bool
    (Printf.sprintf "%s: must compile; diags=[%s]" name (render out.diagnostics))
    (Option.is_some out.artifacts && not (Diagnostic.has_error out.diagnostics))

(* Diagnostics must contain at least one Error whose message mentions
   [needle] — the offending construct must be named, not just any refusal. *)
let assert_error_mentions name src needle =
  let out = parse_outcome src in
  assert_bool
    (Printf.sprintf
       "%s: expected an Error diagnostic mentioning %S; got [%s]" name needle
       (render out.diagnostics))
    (Diagnostic.has_error out.diagnostics
    && List.exists
         (fun (d : Diagnostic.t) -> contains d.Diagnostic.message needle)
         out.diagnostics)

(* ------------------------------------------------------------------ *)
(* DEF-I-01 — the shared numbered_lines pre-pass treated any line
   starting with "REM" as a comment, so a typo'd requirement keyword
   (REMQIRE …) vanished silently and the legs route compiled a weaker
   validator. After the fix the line survives filtering and produces a
   located error; REM<space>… and a bare REM still comment. *)

let i01_typo_src =
  "PROGRAM WO-I01-Typo\n\
   REQUIRE HAS_SIGNER \"alice\"\n\
   REMQIRE TX_LOWER_BOUND >= 1000\n\
   ACCEPT\n"

let test_i01_typo_remqire_is_an_error _ =
  assert_error_mentions "REMQIRE typo is refused" i01_typo_src "REMQIRE"

let i01_rem_src =
  "PROGRAM WO-I01-Rem\n\
   REM deadline check is deferred\n\
   REM\n\
   REQUIRE HAS_SIGNER \"alice\"\n\
   ACCEPT\n"

let test_i01_rem_spellings_still_comment _ =
  assert_compiles "REM / REM<space> still comments" i01_rem_src

let suite =
  "woi_remediation"
  >::: [ "DEF-I-01: typo'd REMQIRE is a located error, not a dropped line"
         >:: test_i01_typo_remqire_is_an_error;
         "DEF-I-01: REM and REM-space lines still comment"
         >:: test_i01_rem_spellings_still_comment ]

let () = run_test_tt_main suite
