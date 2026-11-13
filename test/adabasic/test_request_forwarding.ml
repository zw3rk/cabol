(* F4 of the optimization-flag review (round 2): the explicit optimization
   request must reach the backend on the legacy library paths too. Each entry
   is called with the request O0, O1, O2 and O3 and the effective level
   stamped on the artifact must equal the request; a call without a request
   keeps the default outcome (the old value and its [_with] sibling agree).
   FAM-1 (lane 89): the narrowing entries are retired — every level reports
   the ABAS-SURFACE-RETIRED diagnostic and no artifact. *)

open OUnit2
open Cabol_adabasic
module Level = Cabol_common.Optimization_level

let narrowing_source =
  "PLUTUS V3\n\
   TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME\n\
   CONTEXT CTX AS SCRIPTCONTEXT\n\
   WITH CTX.SCRIPT AS SPENDING\n\
  \  WITH DATUM AS VestingDatum\n\
  \    REQUIRE beneficiary IN CTX.TX.SIGNATORIES\n\
  \    REQUIRE CTX.TX.VALIDITY.FROM >= deadline\n\
  \    ACCEPT\n\
  \  END WITH\n\
   END WITH\n"

let legacy_always = "PROGRAM Fwd-Always\nREQUIRE ALWAYS_ACCEPT\nACCEPT\n"
let legacy_signer = "PROGRAM Fwd-Signer\nREQUIRE HAS_SIGNER \"alice\"\nACCEPT\n"
let legacy_host = "PROGRAM Fwd-Host\nACCEPT\n"

let levels = [ Level.O0; Level.O1; Level.O2; Level.O3 ]

let effective name (out : Cabol_backend.Compile.compile_outcome) =
  match out.artifacts with
  | Some a -> a.Cabol_backend.Backend_artifacts.effective_optimization
  | None -> assert_failure (name ^ ": no artifacts")

(* every request comes back as the effective level *)
let check_levels name f =
  List.iter
    (fun level ->
      assert_equal
        ~msg:(Printf.sprintf "%s: request %s" name (Level.to_string level))
        ~printer:Level.to_string level
        (effective name (f level)))
    levels

let some name = function Some out -> out | None -> assert_failure (name ^ ": None")

(* FAM-1 (lane 89): the narrowing surface is retired — no entry point
   produces an artifact from it at any requested level. Each entry reports
   the located ABAS-SURFACE-RETIRED diagnostic naming the forward CONTRACT
   surface instead. *)
let assert_retired name (out : Cabol_backend.Compile.compile_outcome) =
  assert_bool (name ^ ": retired surface produces no artifacts")
    (out.Cabol_backend.Compile.artifacts = None);
  match out.Cabol_backend.Compile.diagnostics with
  | [ diagnostic ] ->
      let open Cabol_backend.Diagnostic in
      assert_equal ~msg:(name ^ ": retirement code") "ABAS-SURFACE-RETIRED"
        diagnostic.code;
      assert_bool
        (name ^ ": diagnostic names the forward surface, got: "
        ^ to_string diagnostic)
        (let text = to_string diagnostic in
         let contains needle =
           let n = String.length needle in
           let rec loop i =
             i + n <= String.length text
             && (String.sub text i n = needle || loop (i + 1))
           in
           loop 0
         in
         contains "forward surface CONTRACT")
  | diagnostics ->
      assert_failure
        (name ^ ": expected exactly one retirement diagnostic, got: "
        ^ String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string diagnostics))

let test_narrowing_entries _ =
  List.iter
    (fun level ->
      assert_retired
        (Printf.sprintf "Surface.parse_and_compile_with (narrowing) %s"
           (Level.to_string level))
        (Surface.parse_and_compile_with ~requested_optimization:level
           narrowing_source);
      assert_retired
        (Printf.sprintf "compile_source_with (narrowing) %s"
           (Level.to_string level))
        (Adabasic_canonical_cli.compile_source_with ~requested_optimization:level
           ~filename:"narrowing.abas" narrowing_source);
      assert_retired
        (Printf.sprintf "compile_source_for_output_with (narrowing) %s"
           (Level.to_string level))
        (Adabasic_canonical_cli.compile_source_for_output_with
           ~requested_optimization:level ~output_file:"narrowing.uplc"
           ~filename:"narrowing.abas" narrowing_source);
      assert_retired
        (Printf.sprintf "try_compile_with (narrowing) %s"
           (Level.to_string level))
        (some "try_compile_with"
           (Residual_sc_surface.try_compile_with ~requested_optimization:level
              narrowing_source)))
    levels

let test_legacy_entries _ =
  List.iter
    (fun (label, src) ->
      check_levels ("Surface.parse_and_compile_with " ^ label) (fun level ->
          Surface.parse_and_compile_with ~requested_optimization:level src);
      check_levels ("Residual_sc_surface.try_compile_with " ^ label)
        (fun level ->
          some label
            (Residual_sc_surface.try_compile_with ~requested_optimization:level
               src)))
    [ ("always-accept", legacy_always); ("signer", legacy_signer) ]

let test_legacy_basic_ir_fallback _ =
  check_levels "Surface.parse_and_compile_with (BasicIR fallback)" (fun level ->
      Surface.parse_and_compile_with ~requested_optimization:level legacy_host)

let test_leg_compilers _ =
  check_levels "Residual_sc_surface.compile_legs_with [Always_accept]"
    (fun level ->
      Residual_sc_surface.compile_legs_with ~requested_optimization:level
        [ Residual_sc_surface.Always_accept ]);
  check_levels "Residual_sc_surface.compile_legs_with [Signer]" (fun level ->
      Residual_sc_surface.compile_legs_with ~requested_optimization:level
        [ Residual_sc_surface.Signer "ben" ])

let test_cardano_policy _ =
  List.iter
    (fun (label, legs) ->
      check_levels ("Surface.compile_cardano_policy_with " ^ label) (fun level ->
          some label
            (Surface.compile_cardano_policy_with ~requested_optimization:level
               legs)))
    [ ("always-accept", [ Basic_ir.Ada_always_accept ]);
      ("mint", [ Basic_ir.Ada_mints_one ]);
      ("redeemer", [ Basic_ir.Ada_redeemer_message "Hello"; Basic_ir.Ada_has_signer "ben" ]);
      ("signer", [ Basic_ir.Ada_has_signer "ben" ]) ]

(* No request: the old value and its sibling agree. FAM-1 (lane 89): on the
   retired narrowing surface both spellings report the retirement diagnostic. *)
let test_default_unchanged _ =
  assert_retired "parse_and_compile (narrowing)"
    (Surface.parse_and_compile narrowing_source);
  assert_retired "parse_and_compile_with (narrowing)"
    (Surface.parse_and_compile_with narrowing_source);
  assert_retired "try_compile (narrowing)"
    (some "try_compile" (Residual_sc_surface.try_compile narrowing_source));
  assert_retired "try_compile_with (narrowing)"
    (some "try_compile_with"
       (Residual_sc_surface.try_compile_with narrowing_source));
  assert_equal ~msg:"compile_legs = compile_legs_with"
    (Residual_sc_surface.compile_legs [ Residual_sc_surface.Signer "ben" ])
    (Residual_sc_surface.compile_legs_with [ Residual_sc_surface.Signer "ben" ])

let () =
  run_test_tt_main
    ("adabasic request forwarding"
     >::: [ "narrowing entries" >:: test_narrowing_entries;
            "legacy entries" >:: test_legacy_entries;
            "legacy BasicIR fallback" >:: test_legacy_basic_ir_fallback;
            "leg compilers" >:: test_leg_compilers;
            "cardano policy" >:: test_cardano_policy;
            "default unchanged" >:: test_default_unchanged ])
