(** Shared Cardano semantic kernel (language-family M2).

    Package [cabol.kernel] owns ledger-facing host types and semantics
    shared by CABOL and future frontends (PasCard, …).

    Owners (see [lode/language-family/m2/INVENTORY.md]):
    - KERN-001 nominal host types — [Types]
    - KERN-002a spending purpose view — [Spending]
    - KERN-003 Plutus V3 decoder/wrapper (wraps [Cabol_common.Plutus_v3])
    - KERN-004 interval predicates — [Interval]
    - KERN-005 sparse Value algebra
    - KERN-006 address/credential semantics — [Credential]
    - KERN-007 schema declaration / locks
    - KERN-008a static-bound declaration — [Bounds]
    - KERN-008 bound policy (full)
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

    Purpose tags + layout indices are live re-exports. The independent
    serialized-Data decoder is [Plutus_data_cbor]. Purpose-typed spending view
    is [Spending]. *)
module Script_context : module type of Script_context

(** KERN-002b: purpose-local host views (Spending full; others stub). *)
module Purpose_view : module type of Purpose_view

(** S-SC: ScriptContext-shaped fixtures (Data skeleton + host materialize). *)
module Sc_fixture : module type of Sc_fixture

(** OX-D04: independent fail-closed Plutus Data CBOR decoder. *)
module Plutus_data_cbor : module type of Plutus_data_cbor

(** S2: Constr field projection from Plutus Data (host; no FE TSelect). *)
module Data_project : module type of Data_project

(** Wave-6: SC predicate projectors (signers, validity, valuePaidTo, vault datum). *)
module Sc_predicates : module type of Sc_predicates

(** KERN-002a: spending-purpose view (own out-ref + optional datum hash).

    Purpose-gated via [Spending.of_purpose]; no Plutus Data decode yet.
    Minimal [output] sketch for C01-style spent-UTxO metadata. *)
module Spending : module type of Spending

(** KERN-004: POSIX time interval predicates over [Types.Posix_time].

    Closed finite bounds; [always] / [never] / [before] / [after] /
    [contains]. Host algebra only (no Plutus Interval decode). *)
module Interval : module type of Interval

(** KERN-008a: minimal static collection bound ([name] × [max_len]).

    [check_len] fails with [Rejection.Other "Bound"] / [BOUND_EXCEEDED].
    Full bound policy is KERN-008. *)
module Bounds : module type of Bounds

(** KERN-006: payment / stake credentials and minimal Address host types.

    Separate payment vs stake credential types; optional network stub.
    No bech32 parse, no Plutus Data encode/decode. *)
module Credential : module type of Credential

(** KERN-007a: schema declaration stub + content fingerprint (provisional ADR-038).

    Identity is schema content hash; script hash is manifest-only until
    ADR-038 finalizes. Field list is as-given (order-sensitive). *)
module Schema : module type of Schema
