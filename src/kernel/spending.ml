(** KERN-002a — spending-purpose view (implementation).

    Pure host types + purpose gate. No Plutus Data decode. *)

type out_ref = {
  tx_id : Types.Tx_id.t;
  index : int;
}

type output = {
  address_hint : string option;
  value : Value.t;
  datum_hash : Types.Datum_hash.t option;
}

type spending_view = {
  own_ref : out_ref;
  maybe_datum_hash : Types.Datum_hash.t option;
  is_stub : bool;
}

let make_out_ref tx_id ~index = { tx_id; index }

let make_output ?address_hint ~value ?datum_hash () =
  { address_hint; value; datum_hash }

let make ~own_ref ?maybe_datum_hash () =
  { own_ref; maybe_datum_hash; is_stub = false }

let stub_view =
  {
    own_ref = { tx_id = Types.Tx_id.of_string ""; index = 0 };
    maybe_datum_hash = None;
    is_stub = true;
  }

let purpose_mismatch purpose =
  Rejection.make Rejection.Phase1 ~code:"PURPOSE_MISMATCH"
    ~message:
      ("spending view requires Spending purpose, got "
      ^ Script_context.purpose_to_string purpose)

let of_purpose purpose =
  match purpose with
  | Script_context.Spending -> Ok stub_view
  | ( Script_context.Minting
    | Script_context.Rewarding
    | Script_context.Certifying
    | Script_context.Voting
    | Script_context.Proposing ) as other ->
      Error (purpose_mismatch other)

let out_ref_equal a b =
  Types.Tx_id.equal a.tx_id b.tx_id && a.index = b.index

let option_equal eq a b =
  match (a, b) with
  | None, None -> true
  | Some x, Some y -> eq x y
  | None, Some _ | Some _, None -> false

let output_equal a b =
  option_equal String.equal a.address_hint b.address_hint
  && Value.equal a.value b.value
  && option_equal Types.Datum_hash.equal a.datum_hash b.datum_hash

let equal a b =
  out_ref_equal a.own_ref b.own_ref
  && option_equal Types.Datum_hash.equal a.maybe_datum_hash b.maybe_datum_hash
  && a.is_stub = b.is_stub
