(** Specializations for validated ledger reads. *)
open Cardano_ir

(** A per-policy predicate and the remaining token step, when a foreign
    policy cannot change state, observe the token, or advance a used index. *)
val mint_policy :
  mentions:(var -> expr -> bool) -> fold_spec -> (expr * fold_spec) option

(** Reuse a dominating first-match mint lookup on the same lexical key. *)
val reuse_policy :
  mentions:(var -> expr -> bool) -> fresh:(unit -> var) -> expr -> expr option

(** Invariant target of an existential signatory fold. *)
val signer_target : fold_spec -> expr option
