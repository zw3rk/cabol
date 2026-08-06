(** Karda facade — smoke vertical path + table/ArrayCore host IR.

    [Table] is the C1–C3 sparse-Value host IR; [Array_core] is the M3
    bulk-algebra module (map/filter/group/reduce + conservation/obligation
    proofs). Both compile decisions through the shared CPS path. *)

module Table = Table
module Array_core = Array_core
include Smoke
