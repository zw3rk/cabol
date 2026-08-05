(** Shared Cardano semantic kernel (language-family M2).

    Package [cabol.kernel] owns ledger-facing host types and semantics
    shared by CABOL and future frontends (PasCard, …).

    Owners (see [lode/language-family/m2/INVENTORY.md]):
    - KERN-001 nominal host types — [Types]
    - KERN-002 purpose-typed context views
    - KERN-003 Plutus V3 decoder/wrapper (wraps [Cabol_common.Plutus_v3])
    - KERN-004 interval predicates
    - KERN-005 sparse Value algebra
    - KERN-006 address/credential semantics
    - KERN-007 schema declaration / locks
    - KERN-008 bound policy
    - KERN-009a rejection taxonomy subset — [Rejection] *)

(** KERN-001: nominal host types (PolicyId, PubKeyHash, Lovelace, …).

    Distinct abstract types prevent accidental mixing of hash/id kinds
    that share a runtime representation. *)
module Types : module type of Types

(** KERN-009a: typed rejection taxonomy for C01–C03 style policy failures.

    Category + stable code + message; not free-form strings only. *)
module Rejection : module type of Rejection

(** KERN-005: sparse multi-asset Value algebra (lovelace + asset map).

    Host normal form: explicit lovelace field; zero asset amounts omitted.
    No Plutus Data encoding in this module. *)
module Value : module type of Value

(** KERN-003: Plutus V3 ScriptContext sketch (wraps [Cabol_common.Plutus_v3]).

    Purpose tags + layout indices are live re-exports; Data decoding and
    purpose-typed views remain stubs pending later extract from CPS. *)
module Script_context : module type of Script_context
