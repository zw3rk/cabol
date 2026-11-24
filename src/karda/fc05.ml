(** Exact FC05 claim/cancel source graph and Array_ir plan.

    FAM-1 retirement (ADDENDUM 12(3)(7), lane 90 r30 B3): the FC05
    canonical surface is deleted. Every entry refuses with the located
    KARD-SURFACE-RETIRED diagnostic naming the locked forward surface
    ([Fc05_residual.lower_source] funnels through here), so no
    older-surface artifact ships through any entry. Result-typed
    entries return [Error]; pure projections raise {!Typed.Refuse}.
    [checked_plan] stays abstract and unconstructible: the only former
    constructor, [lower_source], never produces a value. *)

module S = Syntax
module T = Typed

type checked_plan
type error = Typed.error

let point =
  { S.start_pos = { line = 1; column = 1 };
    end_pos = { line = 1; column = 1 } }

let retired_message =
  "this source uses the retired FC05 canonical surface (a canonical \
   claim/cancel program for the flagship route). Karda's one forward \
   surface is the locked module form: an imports: header, a policy \
   lambda over checked values, the purpose combinator for the \
   script's purpose, and a PlutusV3.exportValidator entry. Rewrite \
   the policy on the locked surface, keeping the accept/reject \
   verdicts; a payment key hash spells 0x followed by 56 hex \
   characters (FAM-2)."

let retired_error =
  { T.code = "KARD-SURFACE-RETIRED"; span = point; message = retired_message }

let refuse () = raise (T.Refuse retired_error)

let lower_source ~output_guard_id:_ ~signer_guard_id:_ ~output_source:_
    ~signer_source:_ ?output_maximum:_ ?signer_maximum:_ _source =
  Error retired_error

let validate_checked_plan _checked = Error retired_error
let validate_plan _plan = Error retired_error
let lower _checked = Error retired_error
let checked _value = refuse ()
let plan _value = refuse ()
let source_span _value = refuse ()
let source _value = refuse ()
