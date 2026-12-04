(** L2 canonical route for the shared family policy shape: a signer threshold
    conjoined with optional validity lower bound and paid-to legs, plus the
    enrolled always-accept policy for FC00 and the FC05 two-arm redeemer-action
    dispatch.

    Exists because the canonical FC01/FC03/FC05 recognisers match richer
    contracts than the family ports state, so no family port could reach a
    canonical route. See the implementation for why the legs are read off the
    surface program while {!Typed.check_program} is what proves the
    projections legal. *)

(** One arm of a redeemer-action dispatch: the selector equality and the
    guard legs that arm states. The frozen FC05 shape is a claim arm (signer
    threshold + optional validity bound + optional paid fold) beside a cancel
    arm (signer threshold only); anything richer is refused by [recognise]
    rather than half-lowered. The threshold must equal the authorized
    cardinality — every authorized key signs — since a genuine N-of-M inside
    one dispatch arm has no shared lowering yet. *)
type action_branch = {
  tag : string;  (** the literal the arm selects on, ["CLAIM"] or ["CANCEL"] *)
  tag_span : Syntax.span;
      (** where the selector equality was stated, so a non-canonical tag is
          refused at its own site by the lowering rather than generically. *)
  authorized : string list;
  threshold : int;
  deadline : int option;
  paid : (string * int) option;
}

type legs = {
  authorized : string list;
  threshold : int;
  deadline : int option;
  signer_datum_field : string option;
      (** [datum.<field> in tx.signatories] -- signer read from the datum at
          the Constr 0 index of [field] in [datum_fields]. Exclusive with a
          non-empty [authorized]. Any field name is legal; typical
          [datum.beneficiary] is index 0 only because it appears first. *)
  validity_datum_field : string option;
      (** [tx.validity.from >= datum.<field>] -- exclusive with [deadline].
          Any int field name is legal; typical [datum.deadline] is index 1
          only because it is the second unique [datum.<name>]. *)
  datum_fields : string list;
      (** First unique [datum.<name>] appearance in the program. Constr 0
          field index is the position in this list. *)
  message : string option;  (** [redeemer.message = "..."] *)
  sha256 : (string * Syntax.span) option;
      (** [sha256' redeemer.message = "hex"] -- paired with the span of the
          conjunct that stated it, so a malformed digest is reported where it
          was written. *)
  authority : (string * int * Syntax.span) option;
      (** [|/ (tx.inputs.txid = t & tx.inputs.index = i)]; the span is the
          quoted TxId literal's own span for exact 64-hex decode diagnostics. *)
  mints_one : bool;  (** [(+/ tx.mint.quantity) = 1] *)
  paid : (string * int) option;
      (** address-filtered output lovelace sum ≥ need — the FC01/FC05 paid fold
          with a compile-time credential literal rather than a datum signer field. *)
  always : bool;
      (** [require_always_accept["..."]] as the WHOLE program — the enrolled
          unconditional policy. True only for the exact single-statement
          program; any binding or second require around it is a different
          program than "no condition" and is refused by the lowering. *)
  dispatch : (action_branch * action_branch) option;
      (** [(claim, cancel)] — the whole program is a two-arm redeemer-action
          dispatch ([...] & claim_ok | [...] & cancel_ok). Exclusive with every
          other leg: the top-level fields are empty when this is set. The
          lowering owns the CLAIM/CANCEL tag association and refuses anything
          else where the selector was written. *)
}

(** [recognise program] is the legs of a whole-program family policy, or
    [None] if the program states anything else. Fails closed: an unrecognised
    conjunct rejects the whole program rather than being dropped. *)
val recognise : Syntax.program -> legs option
