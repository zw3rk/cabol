(** S-SC — synthetic ScriptContext-shaped fixtures.

    These values are built directly as Plutus Data for tests. They are not
    serialized or ledger-derived live-chain evidence. *)

type fixture_class = Synthetic

val fixture_class : fixture_class
val fixture_class_name : string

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

(** The host fixture model intentionally supports Spending and Minting only.
    [of_script_context_data] rejects Rewarding, Certifying, Voting, and
    Proposing until exact host payload records exist for those purposes. *)

(** Value encoding for fixtures (DEF-002). *)
type value_encoding =
  | Teaching_constr
      (** Constr 0 [I lovelace] — residual-friendly, not Plutus Map. *)
  | Map_ada
      (** Nested Map CurrencySymbol→TokenName→Integer for ADA-only. *)

(** Encode fixture to ScriptContext Data.

    - TxInfo [outputs] (field 2): DataList of teaching TxOut.
    - TxInfo [inputs] (field 0): DataList of teaching TxIn (DEF-011).
    - Optional [~output_lovelaces] / [~input_lovelaces] /
      [~output_addrs] (address, lovelace) pairs for W6-003.
    - Optional [~signatories] (W6-001), [~validity_lower] (W6-002).
    - [~value_encoding]: teaching Constr vs Map ADA (DEF-002).
    - TxInfo [fee] (field 3): still [I lovelace_have] for legacy walks.
    - Optional [~wdrl]: withdrawals Map (field 6); default empty. A
      Rewarding ScriptInfo for credential C needs C as a map key to be
      ledger-shaped. *)
val to_script_context_data :
  ?output_lovelaces:int list ->
  ?input_lovelaces:int list ->
  ?output_addrs:(string * int) list ->
  ?signatories:string list ->
  ?validity_lower:int ->
  ?value_encoding:value_encoding ->
  ?mint:Cabol_uplc.Uplc_ast.data ->
  ?input_refs:(string * int) list ->
  ?wdrl:Cabol_uplc.Uplc_ast.data ->
  t ->
  Cabol_uplc.Uplc_ast.data
val of_script_context_data : Cabol_uplc.Uplc_ast.data -> (t, string) result

(** Plutus-shaped mint Value: [Map CurrencySymbol (Map TokenName Integer)].

    Names real policies and token names, so a minting residual can search for
    its own CurrencySymbol among unrelated ones and inspect exactly the token
    entries under it. Entry order is the caller's. *)
val data_mint_value : (string * (string * int) list) list -> Cabol_uplc.Uplc_ast.data

(** Teaching helpers for Wave-6 SC predicates. *)

(** ScriptInfo Spending with no datum = Constr 1 [TxOutRef, Nothing].
    For fixtures whose validator never reads a datum. *)
val data_script_info_spending_no_datum :
  tx_id:string -> index:int -> Cabol_uplc.Uplc_ast.data

val data_teaching_valid_range :
  lower:int -> ?upper:int -> unit -> Cabol_uplc.Uplc_ast.data

val data_teaching_signatories : string list -> Cabol_uplc.Uplc_ast.data

(** Project lovelace from teaching Constr or Map ADA Value. *)
val project_lovelace_from_value :
  Cabol_uplc.Uplc_ast.data -> (int, string) result

(** Project lovelace amounts from TxInfo outputs list. *)
val project_output_lovelaces :
  Cabol_uplc.Uplc_ast.data -> (int list, string) result

val project_output_lovelaces_from_ctx :
  Cabol_uplc.Uplc_ast.data -> (int list, string) result

(** Project lovelace amounts from TxInfo inputs list (DEF-011). *)
val project_input_lovelaces :
  Cabol_uplc.Uplc_ast.data -> (int list, string) result

val project_input_lovelaces_from_ctx :
  Cabol_uplc.Uplc_ast.data -> (int list, string) result

(** Plutus-shaped ADA-only Map Value. *)
val data_map_value_ada : lovelace:int -> Cabol_uplc.Uplc_ast.data

(** REAL Plutus V3 Address, PubKey credential, no staking (S1):
    [Constr 0 [Constr 0 [B pkh], Nothing]]. *)
val data_ledger_address : pkh:string -> Cabol_uplc.Uplc_ast.data

(** REAL Address with a Script credential (tag 1) — negative-test twin of
    {!data_ledger_address}: decodes, but no PubKey comparison matches. *)
val data_ledger_script_address : script_hash:string -> Cabol_uplc.Uplc_ast.data

(** TxOut in the REAL Plutus V3 shape (S1; name kept for Karda live
    routes): [Constr 0 [Address, Value, NoDatum, Nothing]].  [~address] is
    the beneficiary PubKeyHash; Value defaults to the chain-shaped Map
    form ([~value_encoding] keeps the legacy teaching Constr form for the
    fenced legacy FE walks — DEBT-S1-LEGACY-WALKS). *)
val data_teaching_txout :
  address:string ->
  lovelace:int ->
  ?token_amount:int option ->
  ?value_encoding:value_encoding ->
  unit ->
  Cabol_uplc.Uplc_ast.data

(** TxInInfo in the REAL Plutus V3 shape (S1): [Constr 0 [TxOutRef, TxOut]]
    with [TxOutRef = Constr 0 [TxId, Integer]]. *)
val data_teaching_txin :
  tx_id:string ->
  index:int ->
  lovelace:int ->
  ?value_encoding:value_encoding ->
  unit ->
  Cabol_uplc.Uplc_ast.data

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

(** A1 multi-output teaching lovelace lists ([6;4] sum 10 / [2;1] sum 3). *)
val a1_multi_output_accept_lovelaces : int list
val a1_multi_output_reject_lovelaces : int list

(** Full ScriptContext Data with multi-output teaching TxOut list. *)
val a1_multi_output_accept_ctx : unit -> Cabol_uplc.Uplc_ast.data
val a1_multi_output_reject_ctx : unit -> Cabol_uplc.Uplc_ast.data

val c06_mint_accept_fixture : unit -> t

(** C06 reject: redeemer_int ≠ 0 (fails require-eq redeemer_tag 0). *)
val c06_mint_reject_redeemer_fixture : unit -> t

(** C06 reject: lovelace_need > lovelace_have. *)
val c06_mint_reject_lovelace_fixture : unit -> t
