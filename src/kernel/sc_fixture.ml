(** S-SC — synthetic ScriptContext-shaped fixtures for observational tests.

    Provides:
    1. Host records for Spending / Minting validators
    2. Materialization to [Spending.spending_view] / [Purpose_view]
    3. Encode/decode of a *minimal* Plutus Data skeleton (Constr tree) so
       tests exercise fixture Data → host view, not Unit-dummy alone

    These values are built directly as Plutus Data. They are not serialized or
    ledger-derived live-chain evidence. This is not a full V3 CEK decoder.
    Fields not needed by C01/C06 carry canonical empty V3 containers. FEs must
    still compile under [No_fields]. *)

module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

type fixture_class = Synthetic

let fixture_class = Synthetic
let fixture_class_name = "synthetic"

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
let constr tag fields = (U.Constr (Z.of_int tag, fields) : U.data)
let list xs = U.DataList xs

let host_int ~what value =
  if Z.fits_int value then Ok (Z.to_int value)
  else Error (what ^ ": integer is outside the host integer domain")

let _nothing = constr P.Maybe.nothing_tag []
let _no_output_datum = constr P.OutputDatum.no_datum_tag []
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

(** ScriptInfo Spending carrying no datum = Constr 1 [TxOutRef, Nothing].

    S-02 checks the purpose tag and arity, not the datum, so fixtures that
    exercise a validator which never reads a datum should use this rather than
    inventing a vesting datum they do not use. *)
let data_script_info_spending_no_datum ~(tx_id : string) ~(index : int) :
    U.data =
  constr P.ScriptInfo.spending_tag
    [ data_tx_out_ref ~tx_id ~index; constr P.Maybe.nothing_tag [] ]

(** ScriptInfo Minting = Constr 0 [CurrencySymbol as bytes] *)
let data_script_info_minting ~(currency_symbol : string) : U.data =
  constr P.ScriptInfo.minting_tag [ b currency_symbol ]

(** Teaching Value stand-in for residual CEK (Tier-12 X2).

    - primary: [Constr 0 [ I lovelace ]] — residual: UnConstr → Snd → Head → UnI
    - optional multi-asset teaching: [Constr 0 [ I lovelace; I token_amount ]]

    Prefer [data_map_value_ada] when claiming Map-shaped Value (DEF-002). *)
let data_teaching_value ~(lovelace : int) ?(token_amount : int option = None) ()
    : U.data =
  match token_amount with
  | None -> constr 0 [ i lovelace ]
  | Some tok -> constr 0 [ i lovelace; i tok ]

(** Plutus-shaped ADA-only Value: [Map CurrencySymbol (Map TokenName Integer)].

    Empty policy [B ""] maps to a single empty token-name entry holding
    lovelace. Residual walk: UnMapData → Head → SndPair → UnMapData → Head →
    SndPair → UnIData. Distinct from teaching Constr 0 [I] (DEF-002). *)
let data_map_value_ada ~(lovelace : int) : U.data =
  let tn_map =
    U.Map [ (U.B (Bytes.of_string ""), U.I (Z.of_int lovelace)) ]
  in
  U.Map [ (U.B (Bytes.of_string ""), tn_map) ]

(** REAL Plutus V3 Address with a PubKey credential, no staking (S1):

    [Constr 0 [ Credential, Nothing ]] with
    [Credential = Constr 0 [ B pkh ]] (PubKeyHash variant, tag 0).

    The residual walks unwrap the Address constr and compare the PubKey
    hash bytewise; a script-credential address (see
    {!data_ledger_script_address}) can never match a beneficiary hash. *)
let data_ledger_address ~(pkh : string) : U.data =
  constr 0 [ constr 0 [ b pkh ]; _nothing ]

(** REAL Address with a Script credential (tag 1) — the negative-test twin
    of {!data_ledger_address}: walks decode it but no PubKey beneficiary
    comparison can match it. *)
let data_ledger_script_address ~(script_hash : string) : U.data =
  constr 0 [ constr 1 [ b script_hash ]; _nothing ]

(** Plutus-shaped mint Value: [Map CurrencySymbol (Map TokenName Integer)].

    Unlike {!data_map_value_ada} this names real policies and token names, so a
    minting residual can search for its own CurrencySymbol among unrelated ones
    and inspect exactly the token entries under it. Entry order is the caller's,
    so a residual that depends on position rather than on key equality can be
    caught. *)
let data_mint_value (entries : (string * (string * int) list) list) : U.data =
  U.Map
    (List.map
       (fun (policy, tokens) ->
         ( U.B (Bytes.of_string policy),
           U.Map
             (List.map
                (fun (name, quantity) ->
                  (U.B (Bytes.of_string name), U.I (Z.of_int quantity)))
                tokens) ))
       entries)

(** Project lovelace from a Value that is teaching Constr or REAL Map-shaped.

    The Map arm sums the lovelace entry — the empty currency symbol's empty
    token-name quantity — across every symbol/token entry, so a multi-asset
    Value contributes exactly its lovelace (S1: real chain Values are
    [Map CurrencySymbol (Map TokenName Integer)]). *)
let project_lovelace_from_value (v : U.data) : (int, string) result =
  match v with
  | U.Constr (_, U.I z :: _) -> host_int ~what:"Value" z
  | U.Map entries ->
      let ada =
        List.fold_left
          (fun acc (sym, inner) ->
            match (sym, acc) with
            | U.B bs, Some n ->
                let is_ada = Bytes.length bs = 0 in
                let tn_sum =
                  match inner with
                  | U.Map ts ->
                      List.fold_left
                        (fun a (tn, q) ->
                          match (tn, a) with
                          | U.B tbs, Some s -> (
                              match q with
                              | U.I _ when not is_ada -> Some s
                              | U.I z when Bytes.length tbs = 0 ->
                                  Some (Z.add s z)
                              | U.I _ -> None
                              | _ -> None)
                          | _ -> None)
                        (Some Z.zero) ts
                  | _ -> None
                in
                (match tn_sum with
                | Some s when is_ada -> Some (Z.add n s)
                | Some _ -> Some n
                | None -> None)
            | _ -> None)
          (Some Z.zero) entries
      in
      (match ada with
      | Some n -> host_int ~what:"Value" n
      | None -> Error "Value: malformed Map Value (non-Ada entries malformed)")
  | _ -> Error "Value: expected teaching Constr [I …] or Map ADA"

type value_encoding = Teaching_constr | Map_ada

(** TxOut in the REAL Plutus V3 shape (S1 ABI migration; name kept — Karda
    live routes call it):

    [Constr 0 [ Address, Value, NoOutputDatum, Nothing ]]

    [~address] is the PubKeyHash of a ledger Address (wrapped in
    Constr 0 [Credential, Nothing] by {!data_ledger_address}).  The Value
    defaults to the chain-shaped [Map CurrencySymbol (Map TokenName
    Integer)] ({!data_map_value_ada}); [~value_encoding:Teaching_constr]
    keeps the legacy [Constr 0 [I lovelace]] stand-in for the fenced
    legacy FE walks (see DEBT-S1-LEGACY-WALKS). *)
let data_teaching_txout ~(address : string) ~(lovelace : int)
    ?(token_amount : int option = None)
    ?(value_encoding : value_encoding = Map_ada) () : U.data =
  let value =
    match value_encoding with
    | Teaching_constr -> data_teaching_value ~lovelace ~token_amount ()
    | Map_ada -> data_map_value_ada ~lovelace
  in
  constr P.TxOut.constr_tag
    [ data_ledger_address ~pkh:address; value; _no_output_datum; _nothing ]

(** TxInInfo in the REAL Plutus V3 shape (S1; name kept):

    [Constr 0 [ TxOutRef, TxOut ]] with [TxOutRef = Constr 0 [TxId, Integer]].

    The resolved TxOut carries a ledger Address and (by default) a
    Map-shaped Value, so the minting-authority and input-projecting
    residual walks exercise chain-shaped data end to end. *)
let data_teaching_txin ~(tx_id : string) ~(index : int) ~(lovelace : int)
    ?(value_encoding : value_encoding = Map_ada) () : U.data =
  constr 0
    [ data_tx_out_ref ~tx_id ~index;
      data_teaching_txout ~address:("in_addr_" ^ string_of_int index) ~lovelace
        ~value_encoding () ]

(** validRange in the REAL Plutus V3 shape (S1; name kept):

    [Interval = Constr 0 [LowerBound, UpperBound]] with each bound
    [Constr 0 [Extended, Closure]], [Extended = Finite (Constr 1 [I t])],
    and chain-default closures: lower CLOSED, upper STRICT — i.e. the
    interval is [lower, upper).  Residual walks honor the closure flags
    with kernel interval.ml effective-endpoint semantics (strict lower
    +1 / strict upper −1). *)
let data_teaching_valid_range ~(lower : int) ?(upper : int = lower + 1_000_000)
    () : U.data =
  let finite t = constr P.Interval.Extended.finite_tag [ i t ] in
  let bound extended closed = constr P.Interval.Bound.constr_tag [ extended; closed ] in
  (* Plutus Bool: False = Constr 0, True = Constr 1. *)
  let closure true_tag = constr (if true_tag then 1 else 0) [] in
  constr P.Interval.constr_tag
    [ bound (finite lower) (closure true);
      bound (finite upper) (closure false) ]

(** Teaching signatories: DataList of [B pkh] (W6-001). *)
let data_teaching_signatories (pkhs : string list) : U.data =
  list (List.map b pkhs)

(** Minimal TxInfo stub (Conway field layout).

    - [outputs] (2), [fee] (3), [valid_range] (7), [signatories] (8).

    S1 ABI migration: inputs/outputs carry REAL TxInInfo/TxOut shapes
    (ledger Address, wrapped TxOutRef), valid_range is a REAL Interval
    (closed-lower/strict-upper), and the [Value] inside each TxOut defaults
    to the chain-shaped Map form — in-tree fixtures are real-chain-shaped
    Data.  [~value_encoding:Teaching_constr] opts a context back into the
    legacy [Constr 0 [I lovelace]] stand-in for fenced compatibility tests.
    The CardaLog relcore outputs-sum walk is the one remaining decoder that
    accepts only that form and fails closed on chain-shaped Values. AdaBasic
    and PasCard now use real nested-Map Value walks; both retain the teaching
    form only as a malformed-input negative. The authoritative consumer list
    is DEBT-S1-LEGACY-WALKS in lode/DEBT.md. *)
let data_txinfo_stub ~(lovelace_have : int) ?(token_amount : int option = None)
    ?output_lovelaces ?input_lovelaces ?output_addrs
    ?(signatories : string list = []) ?(validity_lower : int = 0)
    ?(value_encoding : value_encoding = Map_ada) ?mint ?input_refs ?wdrl () :
    U.data =
  let empty_list = list [] in
  let empty_map = U.Map [] in
  let mint_field =
    match mint with
    | None -> empty_map
    | Some (U.Map _ as value) -> value
    | Some _ -> invalid_arg "Sc_fixture: mint must be a Map"
  in
  let wdrl_field =
    match wdrl with
    | None -> empty_map
    | Some (U.Map _ as value) -> value
    | Some _ -> invalid_arg "Sc_fixture: wdrl must be a Map"
  in
  let lovelace_list outs_opt =
    match outs_opt with None | Some [] -> [ lovelace_have ] | Some xs -> xs
  in
  let out_loves = lovelace_list output_lovelaces in
  let in_loves = lovelace_list input_lovelaces in
  let outputs =
    match output_addrs with
    | Some pairs when pairs <> [] ->
        list
          (List.map
             (fun (addr, lov) ->
               data_teaching_txout ~address:addr ~lovelace:lov ~token_amount
                 ~value_encoding ())
             pairs)
    | _ ->
        list
          (List.mapi
             (fun i lov ->
               data_teaching_txout
                 ~address:(Printf.sprintf "out_addr%d" i)
                 ~lovelace:lov ~token_amount ~value_encoding ())
             out_loves)
  in
  let inputs =
    match input_refs with
    | Some refs ->
        (* Caller-chosen (tx_id, index) per input, so a residual can be asked
           to find one specific authority reference among others. *)
        list
          (List.map
             (fun (tx_id, index) ->
               data_teaching_txin ~tx_id ~index ~lovelace:lovelace_have
                 ~value_encoding ())
             refs)
    | None ->
        list
          (List.mapi
             (fun i lov ->
               data_teaching_txin ~tx_id:"in_tx" ~index:i ~lovelace:lov
                 ~value_encoding ())
             in_loves)
  in
  constr P.TxInfo.constr_tag
    [
      inputs;
      (* 0 inputs — DEF-011 teaching list *)
      empty_list;
      (* 1 ref inputs *)
      outputs;
      (* 2 outputs — X2 list materialization (1+ teaching TxOut) *)
      i lovelace_have;
      (* 3 fee — legacy lovelace_have stand-in *)
      mint_field;
      (* 4 mint *)
      empty_list;
      (* 5 tx_certs *)
      wdrl_field;
      (* 6 wdrl *)
      data_teaching_valid_range ~lower:validity_lower ();
      (* 7 valid_range — W6-002 *)
      data_teaching_signatories signatories;
      (* 8 signatories — W6-001 *)
      empty_map;
      (* 9 redeemers *)
      empty_map;
      (* 10 datums *)
      b "synthetic-current-tx";
      (* 11 tx id — synthetic bytes, never a live-chain provenance claim *)
      empty_map;
      (* 12 votes *)
      empty_list;
      (* 13 proposal procedures *)
      _nothing;
      (* 14 current treasury amount *)
      _nothing;
      (* 15 treasury donation *)
    ]

(** Project lovelace amounts from a TxInfo [outputs] TxOut list.

    TxOut = Constr 0 [Address, Value, …] (S1) with either Value encoding.
    Returns [Error] if the shape is not a TxOut Constr. Used by tests and
    FE host inject helpers without TSelect. *)
let project_txout_lovelace (o : U.data) : (int, string) result =
  match o with
  | U.Constr (tag, [ _addr; value; _datum; _reference_script ])
    when Z.equal tag (Z.of_int P.TxOut.constr_tag) ->
      project_lovelace_from_value value
  | _ -> Error "TxOut: expected Constr 0 [Address; Value; OutputDatum; Maybe]"

let project_list_field_lovelaces (txinfo : U.data) ~(field_idx : int) :
    (int list, string) result =
  match txinfo with
  | U.Constr (_, fields) -> (
      match List.nth_opt fields field_idx with
      | Some (U.DataList xs) ->
          let rec go acc = function
            | [] -> Ok (List.rev acc)
            | o :: rest -> (
                match project_txout_lovelace o with
                | Error e -> (
                    (* Real TxInInfo: Constr 0 [TxOutRef, TxOut] — the
                       resolved output is field 1 (S1; the old teaching
                       TxIn carried it at field 2). *)
                    match o with
                    | U.Constr (_, [ _txout_ref; txout ]) -> (
                        match project_txout_lovelace txout with
                        | Error e2 -> Error e2
                        | Ok n -> go (n :: acc) rest)
                    | _ -> Error e)
                | Ok n -> go (n :: acc) rest)
          in
          go [] xs
      | Some _ -> Error "TxInfo field: expected DataList"
      | None -> Error (Printf.sprintf "TxInfo: missing field index %d" field_idx))
  | _ -> Error "TxInfo: expected Constr"

let project_output_lovelaces (txinfo : U.data) : (int list, string) result =
  project_list_field_lovelaces txinfo ~field_idx:2

let project_input_lovelaces (txinfo : U.data) : (int list, string) result =
  project_list_field_lovelaces txinfo ~field_idx:0

(** Project output lovelaces from a full ScriptContext Data blob. *)
let project_output_lovelaces_from_ctx (ctx : U.data) : (int list, string) result
    =
  match ctx with
  | U.Constr (_, txinfo :: _) -> project_output_lovelaces txinfo
  | _ -> Error "ScriptContext: expected Constr [TxInfo; …]"

let project_input_lovelaces_from_ctx (ctx : U.data) : (int list, string) result
    =
  match ctx with
  | U.Constr (_, txinfo :: _) -> project_input_lovelaces txinfo
  | _ -> Error "ScriptContext: expected Constr [TxInfo; …]"

(** ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo].

    Optional [~output_lovelaces] materializes multiple teaching TxOut rows in
    TxInfo.outputs (Tier-12 A1 FOR EACH / sum fold). Default: single output
    with [lovelace_have]. Fee field remains [I lovelace_have]. *)
let to_script_context_data ?output_lovelaces ?input_lovelaces ?output_addrs
    ?(signatories : string list = []) ?(validity_lower : int = 0)
    ?(value_encoding : value_encoding = Map_ada) ?mint ?input_refs ?wdrl
    (fx : t) : U.data =
  match fx with
  | Spending s ->
      constr P.ScriptContext.constr_tag
        [
          data_txinfo_stub ~lovelace_have:s.lovelace_have ?output_lovelaces
            ?input_lovelaces ?output_addrs ~signatories ~validity_lower
            ~value_encoding ?mint ?input_refs ?wdrl ();
          i s.redeemer_int;
          data_script_info_spending ~tx_id:s.tx_id ~index:s.out_index
            ~beneficiary:s.datum_beneficiary ~deadline_ms:s.deadline_posix_ms;
        ]
  | Minting m ->
      constr P.ScriptContext.constr_tag
        [
          data_txinfo_stub ~lovelace_have:m.lovelace_have ?mint ?input_refs
            ?output_lovelaces
            ?input_lovelaces ?output_addrs ~signatories ~validity_lower
            ~value_encoding ?wdrl ();
          i m.redeemer_int;
          data_script_info_minting ~currency_symbol:m.currency_symbol;
        ]

(* -------------------------------------------------------------------------- *)
(* Decode minimal ScriptInfo / purpose                                        *)
(* -------------------------------------------------------------------------- *)

let decode_purpose (d : U.data) : (Script_context.purpose, string) result =
  match d with
  | U.Constr (tag, _) -> (
      let purpose =
        if Z.fits_int tag then
          Script_context.purpose_of_script_info_tag (Z.to_int tag)
        else None
      in
      match purpose with
      | Some p -> Ok p
      | None -> Error (Printf.sprintf "unknown ScriptInfo tag %s" (Z.to_string tag)))
  | _ -> Error "ScriptInfo: expected Constr"

let validate_maybe_lovelace (d : U.data) =
  match d with
  | U.Constr (tag, []) when Z.equal tag (Z.of_int P.Maybe.nothing_tag) -> true
  | U.Constr (tag, [ U.I _ ])
    when Z.equal tag (Z.of_int P.Maybe.just_tag) ->
      true
  | _ -> false

let validate_txinfo_stub (d : U.data) : (unit, string) result =
  match d with
  | U.Constr (tag, fields)
    when Z.equal tag (Z.of_int P.TxInfo.constr_tag)
         && List.length fields = 16 ->
      let expect index predicate expected =
        match List.nth_opt fields index with
        | Some value when predicate value -> Ok ()
        | Some _ ->
            Error
              (Printf.sprintf "TxInfo field %d: expected %s" index expected)
        | None -> Error (Printf.sprintf "TxInfo: missing field %d" index)
      in
      let is_map = function U.Map _ -> true | _ -> false in
      let is_bytes = function U.B _ -> true | _ -> false in
      let rec validate = function
        | [] -> Ok ()
        | (index, predicate, expected) :: rest -> (
            match expect index predicate expected with
            | Error _ as error -> error
            | Ok () -> validate rest)
      in
      validate
        [ (P.TxInfo.mint, is_map, "Map");
          (P.TxInfo.wdrl, is_map, "Map");
          (P.TxInfo.redeemers, is_map, "Map");
          (P.TxInfo.datums, is_map, "Map");
          (P.TxInfo.tx_id, is_bytes, "TxId bytes");
          (P.TxInfo.votes, is_map, "Map");
          (P.TxInfo.current_treasury_amount, validate_maybe_lovelace,
            "Maybe Lovelace");
          (P.TxInfo.treasury_donation, validate_maybe_lovelace,
            "Maybe Lovelace") ]
  | U.Constr (tag, _)
    when not (Z.equal tag (Z.of_int P.TxInfo.constr_tag)) ->
      Error
        (Printf.sprintf "TxInfo: expected Constr tag %d" P.TxInfo.constr_tag)
  | U.Constr (_, fields) ->
      Error
        (Printf.sprintf "TxInfo: expected 16 fields, got %d"
           (List.length fields))
  | _ -> Error "TxInfo: expected Constr"

let decode_teaching_redeemer = function
  | U.I z -> host_int ~what:"fixture Redeemer" z
  | _ -> Error "fixture Redeemer: expected teaching Integer"

let decode_lovelace_have (ctx : U.data) : (int, string) result =
  match project_output_lovelaces_from_ctx ctx with
  | Ok (amount :: _) -> Ok amount
  | Ok [] -> Error "TxInfo.outputs: expected at least one TxOut"
  | Error message -> Error ("TxInfo.outputs: " ^ message)

let decode_spending_out_ref (d : U.data) :
    (string * int, string) result =
  match d with
  | U.Constr
      (tag, [ U.Constr (ref_tag, [ U.B txb; U.I idx ]); _maybe ])
    when Z.equal tag (Z.of_int P.ScriptInfo.spending_tag)
         && Z.equal ref_tag Z.zero ->
      (match
         if Z.sign idx < 0 then
           Error "Spending TxOutRef index: expected a non-negative integer"
         else host_int ~what:"Spending TxOutRef index" idx
       with
      | Error _ as error -> error
      | Ok index -> Ok (Bytes.to_string txb, index))
  | _ -> Error "Spending ScriptInfo: expected Constr 1 [TxOutRef, Maybe]"

(** Extract [Just (Constr 0 [B ben; I deadline])] from Spending ScriptInfo. *)
let decode_spending_datum (d : U.data) : (string * int, string) result =
  match d with
  | U.Constr (tag, [ _out_ref; maybe_d ])
    when Z.equal tag (Z.of_int P.ScriptInfo.spending_tag) -> (
      match maybe_d with
      | U.Constr (mt, []) when Z.equal mt (Z.of_int P.Maybe.nothing_tag) ->
          Ok ("", 0)
      | U.Constr (mt, [ U.Constr (dt, [ U.B ben; U.I dl ]) ])
        when Z.equal mt (Z.of_int P.Maybe.just_tag) && Z.equal dt Z.zero ->
          (match host_int ~what:"Spending datum deadline" dl with
          | Error _ as error -> error
          | Ok deadline -> Ok (Bytes.to_string ben, deadline))
      | _ -> Error "Spending Maybe Datum: expected Nothing or Just VestingDatum")
  | _ -> Error "Spending ScriptInfo for datum: expected Constr 1"

let of_script_context_data (d : U.data) : (t, string) result =
  match d with
  | U.Constr (tag, [ txinfo; redeemer; script_info ])
    when Z.equal tag (Z.of_int P.ScriptContext.constr_tag) -> (
      match validate_txinfo_stub txinfo with
      | Error e -> Error e
      | Ok () -> (
          match decode_teaching_redeemer redeemer with
          | Error e -> Error e
          | Ok redeemer_int -> (
              match decode_purpose script_info with
              | Error e -> Error e
              | Ok Script_context.Spending -> (
                  match decode_spending_out_ref script_info with
                  | Error e -> Error e
                  | Ok (tx_id, out_index) -> (
                      match decode_spending_datum script_info with
                      | Error e -> Error e
                      | Ok (datum_beneficiary, deadline_posix_ms) -> (
                          match decode_lovelace_have d with
                          | Error e -> Error e
                          | Ok lovelace_have ->
                              Ok
                                (Spending
                                   {
                                     tx_id;
                                     out_index;
                                     redeemer_int;
                                     deadline_posix_ms;
                                     lovelace_have;
                                     lovelace_need = 0;
                                     datum_beneficiary;
                                   }))))
              | Ok Script_context.Minting -> (
                  match script_info with
                  | U.Constr (t, [ U.B cs ])
                    when Z.equal t (Z.of_int P.ScriptInfo.minting_tag) -> (
                      match decode_lovelace_have d with
                      | Error e -> Error e
                      | Ok lovelace_have ->
                          Ok
                            (Minting
                               {
                                 currency_symbol = Bytes.to_string cs;
                                 redeemer_int;
                                 lovelace_have;
                                 lovelace_need = 0;
                               }))
                  | _ -> Error "Minting ScriptInfo shape")
              | Ok other ->
                  Error
                    ("synthetic fixture host decode only supports Spending/Minting, got "
                    ^ Script_context.purpose_to_string other))))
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

(** A1 multi-output teaching vectors (sum fold / FOR EACH residual).

    Accept: outputs [6; 4] (sum 10), fee lovelace_have = 10.
    Reject: outputs [2; 1] (sum 3), fee lovelace_have = 3. *)
let a1_multi_output_accept_lovelaces = [ 6; 4 ]
let a1_multi_output_reject_lovelaces = [ 2; 1 ]

let a1_multi_output_accept_ctx () : U.data =
  to_script_context_data
    ~output_lovelaces:a1_multi_output_accept_lovelaces
    (c01_accept_fixture ())

let a1_multi_output_reject_ctx () : U.data =
  to_script_context_data
    ~output_lovelaces:a1_multi_output_reject_lovelaces
    (c01_reject_lovelace_fixture ())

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
