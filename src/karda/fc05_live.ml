(** Public FC05 live facade — sealed by {!fc05_live.mli}.

    FAM-1 retirement (ADDENDUM 12(3)(7), lane 90 r30 B3): the FC05
    canonical surface is deleted. Every entry refuses with the located
    KARD-SURFACE-RETIRED diagnostic naming the locked forward surface,
    so no older-surface artifact ships through any entry. Result-typed
    entries return [Error]; pure projections raise {!Typed.Refuse}.
    [plan] and [compiled] stay abstract and unconstructible: the only
    former constructor, [lower_source], never produces a value. *)

module S = Syntax
module T = Typed

type specialization = {
  beneficiary : Cabol_kernel.Types.Pub_key_hash.t;
  custodian : Cabol_kernel.Types.Pub_key_hash.t;
  minimum : Z.t;
  deadline : Z.t;
}

type plan
type compiled
type error = Typed.error

let point =
  { S.start_pos = { line = 1; column = 1 };
    end_pos = { line = 1; column = 1 } }

let retired_message =
  "this source uses the retired FC05 canonical surface (a canonical \
   claim/cancel program for the flagship live route). Karda's one \
   forward surface is the locked module form: an imports: header, a \
   policy lambda over checked values, the purpose combinator for the \
   script's purpose, and a PlutusV3.exportValidator entry. Rewrite \
   the policy on the locked surface, keeping the accept/reject \
   verdicts; a payment key hash spells 0x followed by 56 hex \
   characters (FAM-2)."

let retired_error =
  { T.code = "KARD-SURFACE-RETIRED"; span = point; message = retired_message }

let refuse () = raise (T.Refuse retired_error)

let lower_source ~path:_ ~output_guard_id:_ ~signer_guard_id:_
    ?output_maximum:_ ?signer_maximum:_ ~specialization:_ _source =
  Error retired_error

let array_plan _plan = refuse ()
let checked_program _plan = refuse ()
let specialization _plan = refuse ()
let action_tags _plan = refuse ()
let source _plan = refuse ()
let path _plan = refuse ()
let output_guard_id _plan = refuse ()
let signer_guard_id _plan = refuse ()
let output_maximum _plan = refuse ()
let signer_maximum _plan = refuse ()
let compile_with ?requested_optimization:_ _plan = Error retired_error
let compile _plan = Error retired_error
let plan _compiled = refuse ()
let cps_program _compiled = refuse ()
let input _compiled = refuse ()
let artifact _compiled = refuse ()
let evaluate _compiled _data = refuse ()
let probe_context _plan = refuse ()
let cancel_probe_context _plan = refuse ()

let cross_validate_specialization _plan _artifact = Error retired_error

let string_of_error (value : error) =
  Printf.sprintf "%s %s: %s" value.T.code
    (S.string_of_span value.T.span) value.T.message
