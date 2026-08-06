(** S-SC — ScriptContext-shaped **fixtures** for FE/backend observational tests.

    Provides:
    1. Host records for Spending / Minting validators
    2. Materialization to [Spending.spending_view] / [Purpose_view]
    3. Encode/decode of a *minimal* Plutus Data skeleton (Constr tree) so
       tests exercise fixture Data → host view, not Unit-dummy alone

    Not a full V3 CEK decoder. Fields not needed by C01/C06 fixtures are
    empty lists / zeros. FEs must still compile under [No_fields]. *)

module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

(** Minimal spending fixture for C01-style policies. *)
type spending_t = {
  tx_id : string;
  out_index : int;
  redeemer_int : int;
  (** Stand-in redeemer as integer tag (not full Data). *)
  deadline_posix_ms : int;
  (** Host-folded deadline; also encoded into inline VestingDatum. *)
  lovelace_have : int;
  lovelace_need : int;
  datum_beneficiary : string;
  (** PubKeyHash stand-in embedded as [Just (Constr 0 [B; I deadline])]. *)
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

(* -------------------------------------------------------------------------- *)
(* Data helpers                                                               *)
(* -------------------------------------------------------------------------- *)

let i n = U.I (Z.of_int n)
let b s = U.B (Bytes.of_string s)
let constr tag fields = U.Constr (Z.of_int tag, fields)
let list xs = U.DataList xs

let _nothing = constr P.Maybe.nothing_tag []
let just (d : U.data) = constr P.Maybe.just_tag [ d ]

(** VestingDatum product (matches PasCard Host_codec / KERN-007a order):
    [Constr 0 [ B beneficiary; I deadline_ms ]]. *)
let data_vesting_datum ~(beneficiary : string) ~(deadline_ms : int) : U.data =
  constr 0 [ b beneficiary; i deadline_ms ]

(** TxOutRef = Constr 0 [TxId, Integer] (simplified: TxId as bytes). *)
let data_tx_out_ref ~(tx_id : string) ~(index : int) : U.data =
  constr 0 [ b tx_id; i index ]

(** ScriptInfo Spending = Constr 1 [TxOutRef, Maybe Datum].
    Datum is [Just VestingDatum] when [beneficiary] non-empty or always
    for teaching fixtures (Just with fields). *)
let data_script_info_spending ~(tx_id : string) ~(index : int)
    ~(beneficiary : string) ~(deadline_ms : int) : U.data =
  let maybe_datum =
    just (data_vesting_datum ~beneficiary ~deadline_ms)
  in
  constr P.ScriptInfo.spending_tag
    [ data_tx_out_ref ~tx_id ~index; maybe_datum ]

(** ScriptInfo Minting = Constr 0 [CurrencySymbol as bytes] *)
let data_script_info_minting ~(currency_symbol : string) : U.data =
  constr P.ScriptInfo.minting_tag [ b currency_symbol ]

(** Minimal TxInfo stub: 16 fields, mostly empty; signatories empty.

    Teaching residual path (NR-SC-DATA-CEK): the [fee] field carries
    [lovelace_have] as [I n] so CEK residuals can project a lovelace axis
    without a full multi-asset Value map decode. Real chain fees are not
    this encoding — document as fixture teaching convention only. *)
let data_txinfo_stub ~(lovelace_have : int) : U.data =
  let empty_list = list [] in
  constr P.TxInfo.constr_tag
    [
      empty_list;
      (* inputs *)
      empty_list;
      (* ref inputs *)
      empty_list;
      (* outputs *)
      i lovelace_have;
      (* fee — teaching stand-in for lovelace_have (see above) *)
      empty_list;
      (* mint map stand-in *)
      empty_list;
      empty_list;
      empty_list;
      (* valid range stub *)
      empty_list;
      (* signatories *)
      empty_list;
      empty_list;
      empty_list;
      (* tx id placeholder *)
      empty_list;
      empty_list;
      empty_list;
      empty_list;
    ]

(** ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo] *)
let to_script_context_data (fx : t) : U.data =
  match fx with
  | Spending s ->
      constr P.ScriptContext.constr_tag
        [
          data_txinfo_stub ~lovelace_have:s.lovelace_have;
          i s.redeemer_int;
          data_script_info_spending ~tx_id:s.tx_id ~index:s.out_index
            ~beneficiary:s.datum_beneficiary ~deadline_ms:s.deadline_posix_ms;
        ]
  | Minting m ->
      constr P.ScriptContext.constr_tag
        [
          data_txinfo_stub ~lovelace_have:m.lovelace_have;
          i m.redeemer_int;
          data_script_info_minting ~currency_symbol:m.currency_symbol;
        ]

(* -------------------------------------------------------------------------- *)
(* Decode minimal ScriptInfo / purpose                                        *)
(* -------------------------------------------------------------------------- *)

let decode_purpose (d : U.data) : (Script_context.purpose, string) result =
  match d with
  | U.Constr (tag, _) -> (
      match Script_context.purpose_of_script_info_tag (Z.to_int tag) with
      | Some p -> Ok p
      | None -> Error (Printf.sprintf "unknown ScriptInfo tag %s" (Z.to_string tag)))
  | _ -> Error "ScriptInfo: expected Constr"

let decode_spending_out_ref (d : U.data) :
    (string * int, string) result =
  match d with
  | U.Constr (tag, [ U.Constr (_, [ U.B txb; U.I idx ]); _maybe ])
    when Z.to_int tag = P.ScriptInfo.spending_tag ->
      Ok (Bytes.to_string txb, Z.to_int idx)
  | U.Constr (tag, [ U.Constr (_, [ U.I _; U.I idx ]); _ ])
    when Z.to_int tag = P.ScriptInfo.spending_tag ->
      (* tolerate int-encoded tx id in tests *)
      Ok ("", Z.to_int idx)
  | _ -> Error "Spending ScriptInfo: expected Constr 1 [TxOutRef, Maybe]"

(** Extract [Just (Constr 0 [B ben; I deadline])] from Spending ScriptInfo. *)
let decode_spending_datum (d : U.data) : (string * int, string) result =
  match d with
  | U.Constr (tag, [ _out_ref; maybe_d ])
    when Z.to_int tag = P.ScriptInfo.spending_tag -> (
      match maybe_d with
      | U.Constr (mt, []) when Z.to_int mt = P.Maybe.nothing_tag -> Ok ("", 0)
      | U.Constr (mt, [ U.Constr (dt, [ U.B ben; U.I dl ]) ])
        when Z.to_int mt = P.Maybe.just_tag && Z.equal dt Z.zero ->
          Ok (Bytes.to_string ben, Z.to_int dl)
      | U.Constr (mt, [ U.Constr (dt, [ U.I _; U.I dl ]) ])
        when Z.to_int mt = P.Maybe.just_tag && Z.equal dt Z.zero ->
          Ok ("", Z.to_int dl)
      | _ -> Error "Spending Maybe Datum: expected Nothing or Just VestingDatum")
  | _ -> Error "Spending ScriptInfo for datum: expected Constr 1"

let of_script_context_data (d : U.data) : (t, string) result =
  match d with
  | U.Constr (tag, [ _txinfo; redeemer; script_info ])
    when Z.to_int tag = P.ScriptContext.constr_tag -> (
      match decode_purpose script_info with
      | Error e -> Error e
      | Ok Script_context.Spending -> (
          match decode_spending_out_ref script_info with
          | Error e -> Error e
          | Ok (tx_id, out_index) ->
              let redeemer_int =
                match redeemer with U.I z -> Z.to_int z | _ -> 0
              in
              let datum_beneficiary, deadline_posix_ms =
                match decode_spending_datum script_info with
                | Ok pair -> pair
                | Error _ -> ("", 0)
              in
              Ok
                (Spending
                   {
                     tx_id;
                     out_index;
                     redeemer_int;
                     deadline_posix_ms;
                     lovelace_have = 0;
                     lovelace_need = 0;
                     datum_beneficiary;
                   }))
      | Ok Script_context.Minting -> (
          match script_info with
          | U.Constr (t, [ U.B cs ])
            when Z.to_int t = P.ScriptInfo.minting_tag ->
              let redeemer_int =
                match redeemer with U.I z -> Z.to_int z | _ -> 0
              in
              Ok
                (Minting
                   {
                     currency_symbol = Bytes.to_string cs;
                     redeemer_int;
                     lovelace_have = 0;
                     lovelace_need = 0;
                   })
          | _ -> Error "Minting ScriptInfo shape")
      | Ok other ->
          Error
            ("fixture decode only supports Spending/Minting, got "
            ^ Script_context.purpose_to_string other))
  | _ -> Error "ScriptContext: expected Constr 0 [TxInfo, Redeemer, ScriptInfo]"

(* -------------------------------------------------------------------------- *)
(* Materialize host views + flat params for FE inject                         *)
(* -------------------------------------------------------------------------- *)

let to_spending_view (s : spending_t) : Spending.spending_view =
  let own_ref =
    Spending.make_out_ref (Types.Tx_id.of_string s.tx_id) ~index:s.out_index
  in
  Spending.make ~own_ref ()

let to_purpose_view (fx : t) : (Purpose_view.t, Rejection.t) result =
  match fx with
  | Spending s -> Ok (Purpose_view.Spending (to_spending_view s))
  | Minting m ->
      Ok
        (Purpose_view.Minting
           {
             currency_symbol_hint = Some m.currency_symbol;
             is_stub = false;
           })

(** Flat integer params FEs can inject as [Let]/params for residual checks.

    Spending also aliases [deadline] (= [deadline_ms]) so Host_codec
    VestingDatum field names match fixture inject without TSelect. *)
let flat_int_params (fx : t) : (string * int) list =
  match fx with
  | Spending s ->
      [
        ("own_ref_index", s.out_index);
        ("redeemer_tag", s.redeemer_int);
        ("deadline_ms", s.deadline_posix_ms);
        ("deadline", s.deadline_posix_ms);
        ("lovelace_have", s.lovelace_have);
        ("lovelace_need", s.lovelace_need);
      ]
  | Minting m ->
      [
        ("redeemer_tag", m.redeemer_int);
        ("lovelace_have", m.lovelace_have);
        ("lovelace_need", m.lovelace_need);
      ]

let purpose (fx : t) : Script_context.purpose =
  match fx with Spending _ -> Spending | Minting _ -> Minting

let c01_beneficiary = "c01_beneficiary_pkh"

(** Canonical C01 accept fixture: redeemer 0, enough lovelace, deadline ok. *)
let c01_accept_fixture () : t =
  Spending
    {
      tx_id = "c01tx";
      out_index = 0;
      redeemer_int = 0;
      deadline_posix_ms = 1_000;
      lovelace_have = 10;
      lovelace_need = 5;
      datum_beneficiary = c01_beneficiary;
    }

(** C01 reject: redeemer wrong. *)
let c01_reject_redeemer_fixture () : t =
  Spending
    {
      tx_id = "c01tx";
      out_index = 0;
      redeemer_int = 9;
      deadline_posix_ms = 1_000;
      lovelace_have = 10;
      lovelace_need = 5;
      datum_beneficiary = c01_beneficiary;
    }

(** C01 reject: deadline fails teaching check [500 < deadline_ms]
    (aligned with CABOL family [NOW-MS < DEADLINE-MS] reject vector:
    host [now=500] style lower bound vs past/short deadline). *)
let c01_reject_deadline_fixture () : t =
  Spending
    {
      tx_id = "c01tx";
      out_index = 0;
      redeemer_int = 0;
      deadline_posix_ms = 400;
      lovelace_have = 10;
      lovelace_need = 5;
      datum_beneficiary = c01_beneficiary;
    }

(** C01 reject: lovelace need > have (mirrors CABOL lovelace-insufficient). *)
let c01_reject_lovelace_fixture () : t =
  Spending
    {
      tx_id = "c01tx";
      out_index = 0;
      redeemer_int = 0;
      deadline_posix_ms = 1_000;
      lovelace_have = 3;
      lovelace_need = 5;
      datum_beneficiary = c01_beneficiary;
    }

(** C06 mint accept fixture: redeemer 0, need ≤ have. *)
let c06_mint_accept_fixture () : t =
  Minting
    {
      currency_symbol = "deadbeef";
      redeemer_int = 0;
      lovelace_have = 10;
      lovelace_need = 5;
    }

(** C06 mint reject: wrong redeemer (teaching require-eq redeemer_tag 0). *)
let c06_mint_reject_redeemer_fixture () : t =
  Minting
    {
      currency_symbol = "deadbeef";
      redeemer_int = 9;
      lovelace_have = 10;
      lovelace_need = 5;
    }

(** C06 mint reject: lovelace need > have (require-le lovelace_need have). *)
let c06_mint_reject_lovelace_fixture () : t =
  Minting
    {
      currency_symbol = "deadbeef";
      redeemer_int = 0;
      lovelace_have = 3;
      lovelace_need = 5;
    }
