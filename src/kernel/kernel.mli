(** Shared Cardano semantic kernel (language-family M2).

    Package [cabol.kernel] owns ledger-facing host types and semantics
    shared by CABOL and future frontends (PasCard, …). Slice 0 is a
    package skeleton only: no types or operations are exported yet.

    Planned owners (see [lode/language-family/m2/INVENTORY.md]):
    - KERN-001 nominal host types
    - KERN-002 purpose-typed context views
    - KERN-003 Plutus V3 decoder/wrapper (wraps [Cabol_common.Plutus_v3])
    - KERN-004 interval predicates
    - KERN-005 sparse Value algebra
    - KERN-006 address/credential semantics
    - KERN-007 schema declaration / locks
    - KERN-008 bound policy
    - KERN-009 rejection taxonomy

    Until those land, this facade re-exports nothing. *)

(** Unit placeholder so the library is non-empty and linkable. *)
val unit : unit
