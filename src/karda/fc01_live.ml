(** Public FC01 live facade — sealed by {!fc01_live.mli}.

    Implementation lives in private {!Fc01_live_core}. The [type … = Core.t =]
    equations keep the sealed public record types compatible with the core. *)

type specialization = Fc01_live_core.specialization = {
  beneficiary : Cabol_kernel.Types.Pub_key_hash.t;
  minimum : Z.t;
  deadline : Z.t;
}

type plan = Fc01_live_core.plan
type compiled = Fc01_live_core.compiled

let lower_source = Fc01_live_core.lower_source
let array_plan = Fc01_live_core.array_plan
let checked_program = Fc01_live_core.checked_program
let specialization = Fc01_live_core.specialization
let source = Fc01_live_core.source
let path = Fc01_live_core.path
let guard_id = Fc01_live_core.guard_id
let maximum = Fc01_live_core.maximum
let compile_with ?requested_optimization plan = Fc01_live_core.compile_with ?requested_optimization plan
let compile __p1 =
  compile_with __p1

let plan = Fc01_live_core.plan
let cps_program = Fc01_live_core.cps_program
let input = Fc01_live_core.input
let artifact = Fc01_live_core.artifact
let evaluate = Fc01_live_core.evaluate
let probe_context = Fc01_live_core.probe_context
let cross_validate_specialization = Fc01_live_core.cross_validate_specialization
let string_of_error = Fc01_live_core.string_of_error
