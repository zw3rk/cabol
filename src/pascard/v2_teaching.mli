(** Baseline public v2 teaching surface (installed) — frozen at 4c769021d.

    Nullary [Validity_datum] and [compile_legs : leg list -> outcome] are part
    of the installed contract. Located / source-aware / purpose-span machinery
    is private {!V2_teaching_core} only; Canonical_v2 calls the core directly. *)

type leg =
  | Signer of string
  | Signer_datum of string
  | Validity of int
  | Validity_datum
  | Paid of string * int
  | Redeemer_message of string
  | Redeemer_sha256 of string
  | Authority of string * int
  | Mint_one

val compile_legs :
  leg list -> Cabol_backend.Compile.compile_outcome

val compile_typed :
  Pascore.v2_program -> Cabol_backend.Compile.compile_outcome
