(* F4 of the optimization-flag review (round 2): the explicit optimization
   request must reach the backend on the legacy library paths too. Each entry
   is called with the request O0, O1, O2 and O3 and the effective level
   stamped on the artifact must equal the request; a call without a request
   keeps the default outcome (the old value and its [_with] sibling agree).
   Lane 96 (FAM-1 flip): the narrowing and legacy PROGRAM entries retire on
   every route (test_narrowing_entries, test_legacy_entries); the BasicIR
   fallback, legs compilers and cardano policy entries still forward levels. *)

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
(* Lane 89 B4 (FAM-2): key slots take exact 56-hex literals; the "ab"
   hex decodes to 28 0xab bytes. The forwarding subject is the
   optimization level, not the key. *)
let fwd_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b')

let legacy_signer =
  Printf.sprintf "PROGRAM Fwd-Signer\nREQUIRE HAS_SIGNER \"%s\"\nACCEPT\n"
    fwd_hex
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

let contains_substr hay needle =
  let n = String.length needle in
  let len = String.length hay in
  let rec loop i =
    if i + n > len then false
    else if String.sub hay i n = needle then true
    else loop (i + 1)
  in
  loop 0

(* Lane 96 (FAM-1 flip): every older route retires with the located
   ABAS-SURFACE-RETIRED diagnostic naming the forward CONTRACT model
   (vesting_fc01.abas) and no artifacts. Level behaviour on the forward
   surface is pinned by the contract-route suites. *)
let assert_retired label (out : Cabol_backend.Compile.compile_outcome) =
  assert_bool
    (label ^ ": must not produce artifacts")
    (Option.is_none out.Cabol_backend.Compile.artifacts);
  match out.Cabol_backend.Compile.diagnostics with
  | diag :: _ ->
      let text = Cabol_backend.Diagnostic.to_string diag in
      assert_bool
        (label ^ " names ABAS-SURFACE-RETIRED: " ^ text)
        (contains_substr text "ABAS-SURFACE-RETIRED");
      assert_bool
        (label ^ " names the forward model: " ^ text)
        (contains_substr text "vesting_fc01.abas")
  | [] -> assert_failure (label ^ ": retirement carried no diagnostic")

let check_retired name f =
  List.iter
    (fun level -> assert_retired (name ^ " level " ^ Level.to_string level) (f level))
    levels

let test_narrowing_entries _ =
  check_retired "Surface.parse_and_compile_with (narrowing)" (fun level ->
      Surface.parse_and_compile_with ~requested_optimization:level
        narrowing_source);
  check_retired "Adabasic_canonical_cli.compile_source_with (narrowing)"
    (fun level ->
      Adabasic_canonical_cli.compile_source_with ~requested_optimization:level
        ~filename:"narrowing.abas" narrowing_source);
  check_retired "Adabasic_canonical_cli.compile_source_for_output_with"
    (fun level ->
      Adabasic_canonical_cli.compile_source_for_output_with
        ~requested_optimization:level ~output_file:"narrowing.uplc"
        ~filename:"narrowing.abas" narrowing_source);
  check_retired "Residual_sc_surface.try_compile_with (narrowing)" (fun level ->
      some "try_compile_with"
        (Residual_sc_surface.try_compile_with ~requested_optimization:level
           narrowing_source))

let test_legacy_entries _ =
  List.iter
    (fun (label, src) ->
      check_retired ("Surface.parse_and_compile_with " ^ label) (fun level ->
          Surface.parse_and_compile_with ~requested_optimization:level src);
      check_retired ("Residual_sc_surface.try_compile_with " ^ label)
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

(* No request: the old value and its sibling agree — including on a
   retired narrowing source, where both facades return the same
   ABAS-SURFACE-RETIRED outcome (FAM-1, lane 96). *)
let test_default_unchanged _ =
  assert_equal ~msg:"parse_and_compile = parse_and_compile_with (narrowing)"
    (Surface.parse_and_compile narrowing_source)
    (Surface.parse_and_compile_with narrowing_source);
  assert_equal ~msg:"try_compile = try_compile_with (narrowing)"
    (Residual_sc_surface.try_compile narrowing_source)
    (Residual_sc_surface.try_compile_with narrowing_source);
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
