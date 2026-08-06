(** S-SC — ScriptContext-shaped fixtures (encode/decode + host materialize). *)

type spending_t = {
  tx_id : string;
  out_index : int;
  redeemer_int : int;
  deadline_posix_ms : int;
  lovelace_have : int;
  lovelace_need : int;
  (** Inline datum beneficiary (PubKeyHash stand-in); encoded as Just Datum. *)
  datum_beneficiary : string;
}

type minting_t = {
  currency_symbol : string;
  redeemer_int : int;
  lovelace_have : int;
  lovelace_need : int;
}

type t =
  | Spending of spending_t
  | Minting of minting_t

(** Encode fixture to ScriptContext Data.

    Teaching convention: TxInfo [fee] field is [I lovelace_have] so residual
    CEK paths can project a lovelace axis without full multi-asset Value
    decode (NR-SC-DATA-CEK rung). Not a claim about real chain fee layout. *)
val to_script_context_data : t -> Cabol_uplc.Uplc_ast.data
val of_script_context_data : Cabol_uplc.Uplc_ast.data -> (t, string) result

(** VestingDatum product [Constr 0 [B ben; I deadline]] (Host_codec-aligned). *)
val data_vesting_datum :
  beneficiary:string -> deadline_ms:int -> Cabol_uplc.Uplc_ast.data

val to_spending_view : spending_t -> Spending.spending_view
val to_purpose_view : t -> (Purpose_view.t, Rejection.t) result
val flat_int_params : t -> (string * int) list
val purpose : t -> Script_context.purpose

val c01_accept_fixture : unit -> t
val c01_reject_redeemer_fixture : unit -> t

(** Deadline teaching reject: [deadline_ms=400] fails [500 < deadline_ms]. *)
val c01_reject_deadline_fixture : unit -> t

(** Lovelace teaching reject: need 5 > have 3. *)
val c01_reject_lovelace_fixture : unit -> t

val c06_mint_accept_fixture : unit -> t

(** C06 reject: redeemer_int ≠ 0 (fails require-eq redeemer_tag 0). *)
val c06_mint_reject_redeemer_fixture : unit -> t

(** C06 reject: lovelace_need > lovelace_have. *)
val c06_mint_reject_lovelace_fixture : unit -> t
