(** Public FC03 live facade — sealed by {!fc03_live.mli}.

    Implementation lives in private {!Fc03_live_core}. Prepared
    {!Fc03_live_core.lower_checked} is intentionally not re-exported. *)

type plan = Fc03_live_core.plan
type compiled = Fc03_live_core.compiled

let lower_source = Fc03_live_core.lower_source
let array_plan = Fc03_live_core.array_plan
let checked_program = Fc03_live_core.checked_program
let authorized = Fc03_live_core.authorized
let threshold = Fc03_live_core.threshold
let require_message = Fc03_live_core.require_message
let source = Fc03_live_core.source
let path = Fc03_live_core.path
let guard_id = Fc03_live_core.guard_id
let maximum = Fc03_live_core.maximum
let compile_with ?requested_optimization plan = Fc03_live_core.compile_with ?requested_optimization plan
let compile __p1 =
  compile_with __p1

let plan = Fc03_live_core.plan
let cps_program = Fc03_live_core.cps_program
let input = Fc03_live_core.input
let artifact = Fc03_live_core.artifact
let evaluate = Fc03_live_core.evaluate
let string_of_error = Fc03_live_core.string_of_error
