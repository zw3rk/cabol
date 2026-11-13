(* EP-PASCARD — the M4 primitive table.

   The PlutusV3 unit routines ([SignedBy], [StartsAtOrAfter],
   [ValuePaidToAtLeast], [Sha256]) bottom out here: each routine's
   [primitive name(args)] linkage names one entry, and the checker
   resolves the linkage arguments against the unit's types
   ([Ep_schema]). The legs themselves ([Ep_lower]) are the prim
   implementations, fed schema numbers from the unit. *)

type prim =
  | Signatories_member
  | Interval_lower
  | Value_paid_to_at_least
  | Mints_exactly_one
  | Authority_spent
  | Sha256_preimage

let of_name name =
  match String.lowercase_ascii name with
  | "signatories_member" -> Some Signatories_member
  | "interval_lower" -> Some Interval_lower
  | "value_paid_to_at_least" -> Some Value_paid_to_at_least
  | "mints_exactly_one" -> Some Mints_exactly_one
  | "authority_spent" -> Some Authority_spent
  | "sha256" -> Some Sha256_preimage
  | _ -> None

let name = function
  | Signatories_member -> "signatories_member"
  | Interval_lower -> "interval_lower"
  | Value_paid_to_at_least -> "value_paid_to_at_least"
  | Mints_exactly_one -> "mints_exactly_one"
  | Authority_spent -> "authority_spent"
  | Sha256_preimage -> "sha256"

let known_names =
  [
    "signatories_member";
    "interval_lower";
    "value_paid_to_at_least";
    "mints_exactly_one";
    "authority_spent";
    "sha256";
  ]

(* Linkage arguments: [signatories_member(field)] names the TxInfo
   field holding the signatory list; [interval_lower(field, closed)]
   names the TxInfo field holding the validity range and the closure
   case that is the closed bound; [value_paid_to_at_least(field)]
   names the TxInfo field holding the outputs list;
   [mints_exactly_one(field)] names the TxInfo field holding the mint
   Value; [authority_spent(field)] names the TxInfo field holding the
   inputs list; [sha256()] names no field — the walk projects only
   the redeemer out of the context (the slot is fixed by schema
   resolution, not by linkage), so there is no TxInfo slot to
   validate. *)
let linkage_arity = function
  | Signatories_member -> 1
  | Interval_lower -> 2
  | Value_paid_to_at_least -> 1
  | Mints_exactly_one -> 1
  | Authority_spent -> 1
  | Sha256_preimage -> 0

(* Call operands: the context-side value first, the key or bound
   second; the value leg takes the beneficiary and the minimum; the
   mint legs take just the transaction (exactly-one) or the
   transaction plus the authority TxId and index; the sha256 leg takes
   the transaction and the expected digest. *)
let call_arity = function
  | Signatories_member -> 2
  | Interval_lower -> 2
  | Value_paid_to_at_least -> 3
  | Mints_exactly_one -> 1
  | Authority_spent -> 3
  | Sha256_preimage -> 2
