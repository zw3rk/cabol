(** Public FC03 residual facade — sealed by {!fc03_residual.mli}.

    Implementation lives in private {!Fc03_residual_core}. Prepared
    {!Fc03_residual_core.lower_checked} and
    {!Fc03_residual_core.extract_from_lowered} are intentionally not
    re-exported. *)

type error = Fc03_residual_core.error
type extracted = Fc03_residual_core.extracted
type compiled_artifact = Fc03_residual_core.compiled_artifact

let plan = Fc03_residual_core.plan
let authorized = Fc03_residual_core.authorized
let threshold = Fc03_residual_core.threshold
let require_message = Fc03_residual_core.require_message
let source_span = Fc03_residual_core.source_span
let compile_artifact_with ?requested_optimization = Fc03_residual_core.compile_artifact_with ?requested_optimization
let compile_artifact = compile_artifact_with ?requested_optimization:None

let backend_artifact = Fc03_residual_core.backend_artifact
let compiled_plan = Fc03_residual_core.compiled_plan
let extract = Fc03_residual_core.extract
let lower_source = Fc03_residual_core.lower_source
let compile_source_with ?requested_optimization = Fc03_residual_core.compile_source_with ?requested_optimization
let compile_source = compile_source_with ?requested_optimization:None

