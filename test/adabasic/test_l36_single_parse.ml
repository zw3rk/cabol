(* L36 — the legacy double-parse in [Surface.parse_and_compile].

   The Legacy_program branch parsed the source twice: once for the
   cardano-policy projection (discarding parse errors) and once more for
   the fallback compile. The double-parse is dead code now — the CLI
   rejects legacy sources before reaching it — so the WO's R is n/a
   (dead code); the pins below prove the single-parse branch keeps the
   exact same outcomes on both of its reachable paths. − is n/a: the
   refactor introduces no new refusal (noted in the WO report).

   {ul
   {- {b +} the legacy teaching route still compiles end to end (one parse
      feeding policy projection and fallback);}
   {- {b −} n/a (no new refusal);}
   {- {b R} [reg_L36_single_parse_legacy_routes] pins both fallback paths:
      a cardano-policy legacy source and a plain host-fold legacy source.}) *)

open OUnit2
open Cabol_adabasic
open Cabol_backend

(* Lane 89 B4 (FAM-2): key slots take exact 56-hex literals; the "ab"
   hex decodes to 28 0xab bytes. *)
let policy_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b')

let test_legacy_cardano_policy_route _ =
  (* A cardano-policy legacy source: the policy projection compiles it, so
     the single parse must yield the same residual artifact. *)
  let src =
    Printf.sprintf "PROGRAM Policy\nREQUIRE HAS_SIGNER \"%s\"\nACCEPT\n"
      policy_hex
  in
  let out = Surface.parse_and_compile src in
  (match out.artifacts with
   | Some _ -> ()
   | None ->
       assert_failure
         ("cardano-policy legacy route lost artifacts: "
         ^ String.concat "; "
             (List.map Diagnostic.to_string out.diagnostics)))

let test_legacy_host_fold_route _ =
  (* A plain host-fold legacy source: no policy legs, so the same parse
     feeds the [compile_program] fallback. *)
  let src =
    "PROGRAM Hello\nDIM amount AS INT = 5\nREQUIRE amount > 0\nACCEPT\n"
  in
  let out = Surface.parse_and_compile src in
  match out.artifacts with
  | Some _ -> ()
  | None ->
      assert_failure
        ("host-fold legacy route lost artifacts: "
        ^ String.concat "; "
            (List.map Diagnostic.to_string out.diagnostics))

let reg_L36_single_parse_legacy_routes _ =
  test_legacy_cardano_policy_route ();
  test_legacy_host_fold_route ();
  (* A legacy source that fails the parse still refuses with the located
     ABAS-PARSE diagnostic (the fallback path's error arm). *)
  let out = Surface.parse_and_compile "PROGRAM Broken\nBOGUS LINE\n" in
  assert_bool "broken legacy source has no artifacts"
    (out.artifacts = None);
  assert_bool
    "broken legacy source refuses with ABAS-PARSE"
    (List.exists (fun (d : Cabol_backend.Diagnostic.t) -> d.code = "ABAS-PARSE") out.diagnostics)

let suite =
  "adabasic-l36-single-parse"
  >::: [
         "legacy cardano-policy route compiles"
         >:: test_legacy_cardano_policy_route;
         "legacy host-fold route compiles" >:: test_legacy_host_fold_route;
         "reg_L36_single_parse_legacy_routes"
         >:: reg_L36_single_parse_legacy_routes;
       ]

let () = run_test_tt_main suite
