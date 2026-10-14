(** Public FC05 live facade — sealed by {!fc05_live.mli}.

    Implementation lives in private {!Fc05_live_core}. The [type … = Core.t =]
    equations keep the sealed public record types compatible with the core. *)

type specialization = Fc05_live_core.specialization = {
  beneficiary : Cabol_kernel.Types.Pub_key_hash.t;
  custodian : Cabol_kernel.Types.Pub_key_hash.t;
  minimum : Z.t;
  deadline : Z.t;
}

type plan = Fc05_live_core.plan
type compiled = Fc05_live_core.compiled
type error = Fc05_live_core.error

let lower_source = Fc05_live_core.lower_source
let array_plan = Fc05_live_core.array_plan
let checked_program = Fc05_live_core.checked_program
let specialization = Fc05_live_core.specialization
let action_tags = Fc05_live_core.action_tags
let source = Fc05_live_core.source
let path = Fc05_live_core.path
let output_guard_id = Fc05_live_core.output_guard_id
let signer_guard_id = Fc05_live_core.signer_guard_id
let output_maximum = Fc05_live_core.output_maximum
let signer_maximum = Fc05_live_core.signer_maximum
let compile_with ?requested_optimization plan = Fc05_live_core.compile_with ?requested_optimization plan
let compile __p1 =
  compile_with __p1

let plan = Fc05_live_core.plan
let cps_program = Fc05_live_core.cps_program
let input = Fc05_live_core.input
let artifact = Fc05_live_core.artifact
let evaluate = Fc05_live_core.evaluate
let probe_context = Fc05_live_core.probe_context
let cancel_probe_context = Fc05_live_core.cancel_probe_context
let cross_validate_specialization = Fc05_live_core.cross_validate_specialization
let string_of_error = Fc05_live_core.string_of_error
