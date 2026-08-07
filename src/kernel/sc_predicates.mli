(** Wave-6 SC predicate projectors (host) over teaching ScriptContext Data.

    Residual CEK counterparts live in [Cabol_backend.Residual_sc_pred].
    Teaching encodings match [Sc_fixture] (TxOut address as B, Value teaching
    Constr, validRange Constr 0 [I lower; I upper], signatories DataList B). *)

module U = Cabol_uplc.Uplc_ast

type error = string

(** Project TxInfo from ScriptContext Constr. *)
val txinfo_of_ctx : U.data -> (U.data, error) result

(** W6-001: list of signatory PubKeyHash stand-ins (bytes as string). *)
val project_signatories : U.data -> (string list, error) result

val project_signatories_from_ctx : U.data -> (string list, error) result

(** W6-001: [true] if [pkh] is a member of signatories. *)
val has_signed_by : sc:U.data -> pkh:string -> (bool, error) result

(** W6-002: validity interval lower bound (teaching Constr). *)
val project_validity_lower : U.data -> (int, error) result

val project_validity_lower_from_ctx : U.data -> (int, error) result

(** W6-003: sum lovelace paid to [address] across TxInfo outputs. *)
val value_paid_to : sc:U.data -> address:string -> (int, error) result

(** W6-004: vault-shaped datum [Constr 0 [B ben; B cust; I deadline; I min]]. *)
type vault_datum = {
  beneficiary : string;
  custodian : string;
  deadline_ms : int;
  min_payout : int;
}

val data_vault_datum :
  beneficiary:string ->
  custodian:string ->
  deadline_ms:int ->
  min_payout:int ->
  U.data

val project_vault_datum : U.data -> (vault_datum, error) result
