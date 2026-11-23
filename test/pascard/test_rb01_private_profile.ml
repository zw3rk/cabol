open OUnit2

module E = Cabol_backend.Enrolled_sc_fragment
module F = Cabol_backend.Residual_sc_fragment
module Core = Rb01_private_core.Teaching

(* The installed FC00 test owns the observable nine-signatory/nine-output
   controls. This private compiled seam characterizes its otherwise
   unobservable selection of the sealed profile without adding a public API. *)
let test_fc00_accepts_sealed_configuration_without_dummy_walk _ =
  let span = Core.synthetic_span ~line:3 ~column:1 in
  let build ?bounds () =
    match
      Core.build_fragment_legs ?bounds
        ~purpose:Cabol_kernel.Script_context.Spending
        ~accept_span:span ~purpose_span:span []
    with
    | Ok fragment -> F.term fragment
    | Error diagnostics ->
        assert_failure
          (String.concat "; " (List.map Cabol_backend.Diagnostic.to_string diagnostics))
  in
  let configured = build ~bounds:E.bounds () in
  let compatibility = build () in
  assert_bool "sealed configuration introduces no FC00 ledger walk"
    (Cabol_cps.Cps_ast.semantic_equal configured compatibility)


(* Lane 88 r22 pass-2: the B05 exact-occurrences CPS leg pinned the retired
   route (Canonical_v2.parse shapes, private CPS occurrence identities) and
   was removed with it — occurrence entry into CPS has no locked spelling
   (GAP: the locked EP lowering threads no source occurrences). *)

let () =
  run_test_tt_main
    ("rb01-private-profile"
     >::: [ "FC00 selects sealed bounds without a dummy walk"
            >:: test_fc00_accepts_sealed_configuration_without_dummy_walk ])
