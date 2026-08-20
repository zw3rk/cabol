(** Which piece of the one script argument a LINKAGE item names.

    A V3 script is applied to a single value, the ScriptContext, which is
    [Constr 0 [TxInfo; Redeemer; ScriptInfo]]. The emitted program is one
    [lam ctx]. LINKAGE SECTION items are therefore not parameters — they are
    names for pieces the V3 preamble projects out of that one value, matched
    by name suffix.

    This lives in [common] because two places need the same answer: the CPS
    transform, which assigns the roles, and the validator, which refuses a
    name that claims the wrong one. Two copies of a naming convention is how
    a rename in one place silently stops matching in the other. *)

type t =
  | Datum
  | Redeemer
  | Transaction

let classify name =
  let upper = String.uppercase_ascii name in
  if String.ends_with ~suffix:"DATUM" upper then Some Datum
  else if String.ends_with ~suffix:"REDEEMER" upper then Some Redeemer
  else if String.ends_with ~suffix:"TRANSACTION" upper then Some Transaction
  else None

(** A suffix that is refused, and what to write instead.

    CONTEXT used to name the TxInfo role, so an item called [SCRIPT-CONTEXT]
    was bound to ScriptContext field 0 — TxInfo, not the ScriptContext — and
    sources read [TX-TIMESTAMP OF SALE-CONTEXT], saying "of the context" where
    they meant "of the transaction".

    It is refused rather than merely unmatched. With CONTEXT no longer
    classified, such an item falls through to positional assignment, and
    because the conventional declaration order is datum-redeemer-transaction
    it lands on the same role and keeps working — silently right for the wrong
    reason, and silently wrong the moment someone reorders the declarations. *)
let retired_suffix name =
  let upper = String.uppercase_ascii name in
  if String.ends_with ~suffix:"CONTEXT" upper then
    Some
      "was bound to TxInfo rather than to the ScriptContext; rename it to end \
       in TRANSACTION"
  else None

(** Default order for items whose names claim no role.

    This is the historical CABOL declaration convention, which is the V1/V2
    argument order rather than V3's field order [TxInfo; Redeemer;
    ScriptInfo]. It survives only as a fallback. *)
let default_order = [ Datum; Redeemer; Transaction ]
