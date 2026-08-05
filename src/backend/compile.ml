(** Pure Cardano UPLC backend service entry point.

    Phase A: types + package skeleton only. Phase B wires the §2.2 sequence
    (counter reset → field admit → CPS opt → CPS WF → codegen → validate →
    UPLC opt → validate → print → optional source maps → artifacts). *)

type compile_outcome = {
  artifacts : Backend_artifacts.t option;
  diagnostics : Diagnostic.t list;
}

let compile_from_cps (config : Backend_config.t) (input : Backend_input.t) :
    compile_outcome =
  let _ = config in
  let _ = input in
  {
    artifacts = None;
    diagnostics =
      [
        Diagnostic.error ~code:"BE-000"
          ~message:
            "compile_from_cps is not yet implemented (Phase A skeleton; \
             Phase B wires the Cardano UPLC pipeline)"
          ~origin:Diagnostic.Backend ~language_id:input.language_id ();
      ];
  }
