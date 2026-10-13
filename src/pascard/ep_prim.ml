(* EP-PASCARD — the M4 primitive table.

   The PlutusV3 unit routines ([SignedBy], [StartsAtOrAfter]) bottom
   out here: each routine's [primitive name(args)] linkage names one
   entry, and the checker resolves the linkage arguments against the
   unit's types ([Ep_schema]). The legs themselves ([Ep_lower]) are the
   prim implementations, fed schema numbers from the unit. Two prims,
   no more: the table is closed. *)

type prim = Signatories_member | Interval_lower

let of_name name =
  match String.lowercase_ascii name with
  | "signatories_member" -> Some Signatories_member
  | "interval_lower" -> Some Interval_lower
  | _ -> None

let name = function
  | Signatories_member -> "signatories_member"
  | Interval_lower -> "interval_lower"

let known_names = [ "signatories_member"; "interval_lower" ]

(* Linkage arguments: [signatories_member(field)] names the TxInfo
   field holding the signatory list; [interval_lower(field, closed)]
   names the TxInfo field holding the validity range and the closure
   case that is the closed bound. *)
let linkage_arity = function
  | Signatories_member -> 1
  | Interval_lower -> 2

(* Call operands: the context-side value first, the key or bound
   second. *)
let call_arity = function
  | Signatories_member -> 2
  | Interval_lower -> 2
