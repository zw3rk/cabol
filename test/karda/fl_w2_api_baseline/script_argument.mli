(** The script argument as a record (script-argument round, 2026-08-20).

    Plutus V3 applies a script to ONE argument:
    {[
    ScriptContext = Constr 0 [ TxInfo; Redeemer; ScriptInfo ]
    ]}
    with the datum living inside the Spending variant of [ScriptInfo]. So
    binding script arguments is ordinary record-field projection, not a
    bespoke datum syntax, and a source says up front what record it expects:

    {[
    plutus: v3
    purpose: spending
    datum: [beneficiary: PaymentKeyHash; deadline: PosixTime]
    redeemer: _

    signed:   datum.beneficiary in tx.signatories
    unlocked: tx.validity.from >= datum.deadline
    require["vesting claim failed"] signed & unlocked
    ]}

    The declaration header is what makes the projections legal: the typed
    schema for the body is derived from the declared fields, the field order
    fixes the datum index each projection lowers to, and an argument the
    program does not consult must be declared ignored ([_]) rather than
    silently absent.

    Every rule the header encodes is enforced here, because the backend
    cannot know whether a source said anything:

    - a source with a header must declare its Plutus version; a declared
      V1/V2 flows into [Backend_config.target] and is refused by the backend
      with BE-E011, which is the seam proving the declaration is real;
    - the purpose narrows ScriptInfo: the datum is reachable only under a
      spending purpose, and a minting program's gate rides on its redeemer
      binding, so a minting source that ignores the redeemer is refused;
    - a declared field that is never read is a located error, and a read of
      an undeclared or ignored field is too.

    A source with no declaration lines at all takes the older routes
    unchanged; see {!Surface.compile_auto}. *)

type target = Decl_v1 | Decl_v2 | Decl_v3
type purpose = Decl_spending | Decl_minting

type element =
  | Ele_payment_key_hash  (** [PaymentKeyHash] -- bytes, a signer needle *)
  | Ele_posix_time  (** [PosixTime] -- int, a validity deadline *)
  | Ele_lovelace  (** [Lovelace] -- int *)
  | Ele_integer  (** [Integer] -- int *)
  | Ele_string  (** [String] -- bytes, hashable text *)

type field = {
  name : string;
  element : element;
  line : int;
      (** The 1-based header line the field is declared on. *)
  column : int;
      (** The 1-based column of the field name. *)
}

type datum_decl =
  | Datum_ignored  (** [datum: _] *)
  | Datum_record of field list  (** [datum: [f: T; ...]]; order fixes indices *)

type redeemer_decl =
  | Redeemer_ignored  (** [redeemer: _] *)
  | Redeemer_record of field list  (** [redeemer: [f: T; ...]] *)

type header = {
  target : target;
  purpose : purpose;
  datum : datum_decl;
  redeemer : redeemer_decl;
}

(** A source split into its declaration header and its program body. The
    body keeps the header's lines (blanked) so body diagnostics point at the
    original source lines. *)
type split = {
  header : header;
  body : string;
  first_line : int;
      (** The first header line, for errors about the header as a whole. *)
}

(** [split source] is [Ok None] when the source has no declaration lines (an
    ordinary source, which keeps the older routes), [Ok (Some …)] when it
    opens with a declaration header, and [Error _] — located — when the
    header is malformed or internally inconsistent. A declaration line after
    the program has started is an error, not a silent ignore. *)
val split : string -> (split option, Typed.error) result

(** Compile a split source through [Residual_sc_fragment] bindings and
    [Compile.compile_from_cps].

    The declared target flows into [Backend_config.target], so a V1/V2
    declaration surfaces the backend's own BE-E011 rather than a frontend
    imitation. Refusals are raised as [Invalid_argument] carrying a located
    [Typed.string_of_error] message, the established [Surface.compile_auto]
    contract that [Surface.compile_located] converts back into diagnostics. *)
val compile : path:string -> split -> Cabol_backend.Compile.compile_outcome

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  path:string -> split -> Cabol_backend.Compile.compile_outcome
