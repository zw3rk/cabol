(* F5 of the optimization-flag review (round 2): the line-policy library
   entries must forward the explicit request to the backend builders they
   call (minting, redeemer and scalar legs, and the always-accept fallback).
   Each entry is compiled with O0, O1, O2 and O3 and the effective level
   stamped on the artifact must equal the request. Without a request the old
   value and its [_with] sibling agree. *)

open OUnit2
open Cabol_cardalog
module Level = Cabol_common.Optimization_level

let levels = [ Level.O0; Level.O1; Level.O2; Level.O3 ]

let effective name (out : Cabol_backend.Compile.compile_outcome) =
  match out.artifacts with
  | Some a -> a.Cabol_backend.Backend_artifacts.effective_optimization
  | None -> assert_failure (name ^ ": no artifacts")

let check_levels name f =
  List.iter
    (fun level ->
      assert_equal
        ~msg:(Printf.sprintf "%s: request %s" name (Level.to_string level))
        ~printer:Level.to_string level (effective name (f level)))
    levels

let some name = function Some out -> out | None -> assert_failure (name ^ ": None")

let policies =
  [ ("mint", [ Surface.Clog_mints_one ]);
    ("redeemer", [ Surface.Clog_redeemer_message "Hello"; Surface.Clog_signed_by "ben" ]);
    ("signer", [ Surface.Clog_signed_by "ben" ]);
    ("signer+validity", [ Surface.Clog_signed_by "ben"; Surface.Clog_lower_bound 1000 ]);
    ("signer+validity+paid",
     [ Surface.Clog_signed_by "ben"; Surface.Clog_lower_bound 1000;
       Surface.Clog_paid_to ("ben", 5) ]);
    ("always-accept", [ Surface.Clog_always_accept ]) ]

let test_cardano_policy _ =
  List.iter
    (fun (label, legs) ->
      check_levels ("Surface.compile_cardano_policy_with " ^ label) (fun level ->
          some label
            (Surface.compile_cardano_policy_with ~requested_optimization:level
               legs)))
    policies

let test_line_sources _ =
  List.iter
    (fun (label, src) ->
      check_levels ("Surface.compile_with " ^ label) (fun level ->
          Surface.compile_with ~requested_optimization:level src))
    [ ("signer", "tx_signed_by(ben).\n");
      ("message", "tx_redeemer_message(\"Hello\").\ntx_signed_by(ben).\n") ]

let test_residual_legs _ =
  check_levels "Residual_sc_surface.compile_legs_with [Signer]" (fun level ->
      Residual_sc_surface.compile_legs_with ~requested_optimization:level
        [ Residual_sc_surface.Signer "ben" ]);
  check_levels "Residual_sc_surface.compile_legs_with [Signer; Valid; Paid]"
    (fun level ->
      Residual_sc_surface.compile_legs_with ~requested_optimization:level
        [ Residual_sc_surface.Signer "ben"; Residual_sc_surface.Valid 1000;
          Residual_sc_surface.Paid ("ben", 5) ]);
  check_levels "Residual_sc_surface.compile_legs_with [Always_accept]"
    (fun level ->
      Residual_sc_surface.compile_legs_with ~requested_optimization:level
        [ Residual_sc_surface.Always_accept ])

let test_default_unchanged _ =
  List.iter
    (fun (label, legs) ->
      assert_equal ~msg:("compile_cardano_policy = _with, " ^ label)
        (Surface.compile_cardano_policy legs)
        (Surface.compile_cardano_policy_with legs))
    policies;
  assert_equal ~msg:"compile_legs = compile_legs_with"
    (Residual_sc_surface.compile_legs [ Residual_sc_surface.Signer "ben" ])
    (Residual_sc_surface.compile_legs_with [ Residual_sc_surface.Signer "ben" ])

let () =
  run_test_tt_main
    ("cardalog request forwarding"
     >::: [ "cardano policy legs" >:: test_cardano_policy;
            "line sources" >:: test_line_sources;
            "residual legs" >:: test_residual_legs;
            "default unchanged" >:: test_default_unchanged ])
