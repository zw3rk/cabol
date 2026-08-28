(** L2 canonical route for the shared family policy shape: a signer threshold
    conjoined with optional validity lower bound and paid-to legs, plus the
    enrolled always-accept policy for FC00.

    Exists because the canonical FC01/FC03/FC05 recognisers match richer
    contracts than the family ports state, so no family port could reach a
    canonical route. See the implementation for why the legs are read off the
    surface program while {!Typed.check_program} is what proves the
    projections legal. *)

type legs = {
  authorized : string list;
  threshold : int;
  deadline : int option;
  beneficiary : bool;
      (** [datum.beneficiary in tx.signatories] -- signer read from the datum;
          exclusive with a non-empty [authorized]. *)
  deadline_datum : bool;
      (** [tx.validity.from >= datum.deadline] -- exclusive with [deadline]. *)
  message : string option;  (** [redeemer.message = "..."] *)
  sha256 : (string * Syntax.span) option;
      (** [sha256' redeemer.message = "hex"] -- paired with the span of the
          conjunct that stated it, so a malformed digest is reported where it
          was written. *)
  authority : (string * int) option;
      (** [|/ (tx.inputs.txid = t & tx.inputs.index = i)] *)
  mints_one : bool;  (** [(+/ tx.mint.quantity) = 1] *)
  paid : (string * int) option;
      (** address-filtered output lovelace sum ≥ need — the FC01/FC05 paid fold
          with a compile-time credential literal rather than [datum.beneficiary]. *)
  always : bool;
      (** [require_always_accept["..."]] as the WHOLE program — the enrolled
          unconditional policy. True only for the exact single-statement
          program; any binding or second require around it is a different
          program than "no condition" and is refused by the lowering. *)
}

(** [recognise program] is the legs of a whole-program family policy, or
    [None] if the program states anything else. Fails closed: an unrecognised
    conjunct rejects the whole program rather than being dropped. *)
val recognise : Syntax.program -> legs option
