(* EP-PASCARD — the M4 primitive table.

   The PlutusV3 unit routines ([SignedBy], [StartsAtOrAfter],
   [ValuePaidToAtLeast]) bottom out here: each routine's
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

let of_name name =
  match String.lowercase_ascii name with
  | "signatories_member" -> Some Signatories_member
  | "interval_lower" -> Some Interval_lower
  | "value_paid_to_at_least" -> Some Value_paid_to_at_least
  | "mints_exactly_one" -> Some Mints_exactly_one
  | "authority_spent" -> Some Authority_spent
  | _ -> None

let name = function
  | Signatories_member -> "signatories_member"
  | Interval_lower -> "interval_lower"
  | Value_paid_to_at_least -> "value_paid_to_at_least"
  | Mints_exactly_one -> "mints_exactly_one"
  | Authority_spent -> "authority_spent"

let known_names =
  [
    "signatories_member";
    "interval_lower";
    "value_paid_to_at_least";
    "mints_exactly_one";
    "authority_spent";
  ]

(* Linkage arguments: [signatories_member(field)] names the TxInfo
   field holding the signatory list; [interval_lower(field, closed)]
   names the TxInfo field holding the validity range and the closure
   case that is the closed bound; [value_paid_to_at_least(field)]
   names the TxInfo field holding the outputs list;
   [mints_exactly_one(field)] names the TxInfo field holding the mint
   Value; [authority_spent(field)] names the TxInfo field holding the
   inputs list. *)
let linkage_arity = function
  | Signatories_member -> 1
  | Interval_lower -> 2
  | Value_paid_to_at_least -> 1
  | Mints_exactly_one -> 1
  | Authority_spent -> 1

(* Call operands: the context-side value first, the key or bound
   second; the value leg takes the beneficiary and the minimum; the
   mint legs take just the transaction (exactly-one) or the
   transaction plus the authority TxId and index. *)
let call_arity = function
  | Signatories_member -> 2
  | Interval_lower -> 2
  | Value_paid_to_at_least -> 3
  | Mints_exactly_one -> 1
  | Authority_spent -> 3
