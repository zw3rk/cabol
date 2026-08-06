(** KERN-002a — spending-purpose view (C01-style "what is being spent").

    Host-side types for the spending ScriptInfo arm and a minimal resolved
    output sketch. Built on [Script_context] purpose tags, [Types] nominals,
    and [Value] — {e no} Plutus [Data] decode from chain bytes in this slice.

    {2 ScriptInfo spending layout (reminder)}

    {[
      SpendingScript = Constr 1 [ TxOutRef; Maybe Datum ]
      TxOutRef       = Constr 0 [ TxId; Integer index ]
    ]}

    [spending_view] captures the purpose-local metadata (own out-ref + optional
    datum hash from ScriptInfo). Full UTxO resolution (address / value from
    [TxInfo.inputs]) remains for a later decode slice; [output] is the host
    shape that resolution will fill.

    {2 Purpose gating}

    [of_purpose] succeeds only for [Script_context.Spending]. Other purposes
    yield [Error] with [Rejection.Phase1] (purpose mismatch at the ledger
    boundary). Auth rejections are reserved for signer/credential failures. *)

(** Transaction output reference: [TxId] × output index. *)
type out_ref = {
  tx_id : Types.Tx_id.t;
  index : int;
}

(** Minimal resolved output sketch (host).

    [address_hint] is an opaque string for fixtures until KERN-006 address
    types land. [value] is the sparse multi-asset bag; [datum_hash] is set
    when the output carries a hash datum (inline datum remains Data-decode). *)
type output = {
  address_hint : string option;
  value : Value.t;
  datum_hash : Types.Datum_hash.t option;
}

(** Spending-purpose view: own out-ref + optional ScriptInfo datum hash.

    [is_stub] distinguishes the purpose-gate placeholder from a filled view:
    - [true]  — returned by [of_purpose Spending]; fields are empty placeholders
    - [false] — returned by [make]; fields are intentional (possibly empty)

    Callers that only need a purpose check can ignore field contents when
    [is_stub] is [true]; replace via [make] once decode or fixtures supply
    real values. *)
type spending_view = {
  own_ref : out_ref;
  maybe_datum_hash : Types.Datum_hash.t option;
  is_stub : bool;
}

(** [make_out_ref tx_id ~index] builds an out-ref. [index] is the TxOut index
    within the referenced transaction (non-negative on-chain). *)
val make_out_ref : Types.Tx_id.t -> index:int -> out_ref

(** [make_output ?address_hint ~value ?datum_hash ()] builds a minimal output. *)
val make_output :
  ?address_hint:string ->
  value:Value.t ->
  ?datum_hash:Types.Datum_hash.t ->
  unit ->
  output

(** [make ~own_ref ?maybe_datum_hash ()] builds a filled spending view
    ([is_stub = false]). *)
val make :
  own_ref:out_ref ->
  ?maybe_datum_hash:Types.Datum_hash.t ->
  unit ->
  spending_view

(** Purpose gate for the spending view.

    - [Spending] → [Ok] stub view with [is_stub = true]
      ([own_ref] empty [Tx_id], [index] 0, [maybe_datum_hash] = [None]).
      Distinct from [make] with the same field values ([is_stub = false]).
      Callers should replace fields via [make] when real metadata is available.
    - any other purpose → [Error] [Rejection.Phase1] with code
      ["PURPOSE_MISMATCH"]. *)
val of_purpose :
  Script_context.purpose -> (spending_view, Rejection.t) result

(** Structural equality on [out_ref]. *)
val out_ref_equal : out_ref -> out_ref -> bool

(** Structural equality on [output] ([Value.equal] for the bag). *)
val output_equal : output -> output -> bool

(** Structural equality on [spending_view] (includes [is_stub]). *)
val equal : spending_view -> spending_view -> bool
