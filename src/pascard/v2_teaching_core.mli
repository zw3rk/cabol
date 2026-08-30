(** Private source-aware v2 teaching core (not installed).

    Canonical_v2 and the installed public {!V2_teaching} compatibility bridge
    call into this module. Located / purpose / accept_span machinery stays here. *)

val compile_typed :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?filename:string ->
  ?output_file:string ->
  source:string ->
  Pascore.v2_program ->
  Cabol_backend.Compile.compile_outcome

(** Public-API leg shape (nullary [Validity_datum]) for the installed bridge.
    Compiles compositionally — every listed operand is load-bearing; duplicates
    are not collapsed via [find_map]. *)
module Public_leg : sig
  type t =
    | Signer of string
    | Signer_datum of string
    | Validity of int
    | Validity_datum
    | Paid of string * int
    | Redeemer_message of string
    | Redeemer_sha256 of string
    | Authority of string * int
    | Mint_one
end

type public_leg = Public_leg.t

val compile_public_legs :
  public_leg list -> Cabol_backend.Compile.compile_outcome
