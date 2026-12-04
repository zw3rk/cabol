(** Public Array_live facade (FL-W2 topology).

    Semantics and staged Typing/Lowering live in private {!Array_live_impl}.
    This module seals the installed API to match base [array_live.mli]. *)

type plan = Array_live_impl.plan
type compiled = Array_live_impl.compiled

let lower_source = Array_live_impl.lower_source

let compile_with ?requested_optimization plan = Array_live_impl.compile_with ?requested_optimization plan

let compile __p1 =
  compile_with __p1

let array_plan = Array_live_impl.array_plan
let checked_program = Array_live_impl.checked_program
let source = Array_live_impl.source
let path = Array_live_impl.path
let artifact = Array_live_impl.artifact
let plan = Array_live_impl.plan
let string_of_error = Array_live_impl.string_of_error
let recognises_program = Array_live_impl.recognises_program
let family_policy_declines = Array_live_impl.family_policy_declines
