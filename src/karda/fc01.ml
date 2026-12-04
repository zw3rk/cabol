(** Canonical fixture-only FC01 checked-plan validator and lowerer.

    FAM-1 retirement (ADDENDUM 12(3)(7), lane 90 r30 B3): the FC01
    canonical surface is deleted. Every entry refuses with the located
    KARD-SURFACE-RETIRED diagnostic naming the locked forward surface,
    so no older-surface artifact ships through any entry. *)

module S = Syntax
module T = Typed

let point =
  { S.start_pos = { line = 1; column = 1 };
    end_pos = { line = 1; column = 1 } }

let retired_message =
  "this source uses the retired FC01 canonical surface (a canonical \
   vesting-claim checked plan and lowering for the flagship route). \
   Karda's one forward surface is the locked module form: an imports: \
   header, a policy lambda over checked values, the purpose \
   combinator for the script's purpose, and a \
   PlutusV3.exportValidator entry. Rewrite the policy on the locked \
   surface, keeping the accept/reject verdicts; a payment key hash \
   spells 0x followed by 56 hex characters (FAM-2)."

let retired_error =
  { T.code = "KARD-SURFACE-RETIRED"; span = point; message = retired_message }

let validate_checked_plan _checked = Error retired_error
let require_message _checked = Error retired_error
let lower _checked = Error retired_error
let validate_plan _plan = Error retired_error
