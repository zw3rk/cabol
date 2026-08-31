(** Wave-6 SC predicate projectors (host) — see [sc_predicates.mli]. *)

module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

type error = string

let txinfo_of_ctx (ctx : U.data) : (U.data, error) result =
  match ctx with
  | U.Constr (_, txinfo :: _) -> Ok txinfo
  | _ -> Error "Sc_predicates: ScriptContext expected Constr [TxInfo; …]"

let project_signatories (txinfo : U.data) : (string list, error) result =
  match txinfo with
  | U.Constr (_, fields) -> (
      match List.nth_opt fields P.TxInfo.signatories with
      | Some (U.DataList xs) ->
          let rec go acc = function
            | [] -> Ok (List.rev acc)
            | U.B b :: rest -> go (Bytes.to_string b :: acc) rest
            | _ -> Error "Sc_predicates.signatories: expected list of B"
          in
          go [] xs
      | Some _ -> Error "Sc_predicates.signatories: expected DataList"
      | None -> Error "Sc_predicates.signatories: missing field 8")
  | _ -> Error "Sc_predicates.signatories: TxInfo expected Constr"

let project_signatories_from_ctx (ctx : U.data) : (string list, error) result =
  match txinfo_of_ctx ctx with
  | Error e -> Error e
  | Ok ti -> project_signatories ti

let has_signed_by ~(sc : U.data) ~(pkh : string) : (bool, error) result =
  match project_signatories_from_ctx sc with
  | Error e -> Error e
  | Ok xs -> Ok (List.exists (String.equal pkh) xs)

(** Effective lower bound of a REAL Plutus V3 Interval (S1):

    Interval = Constr 0 [LowerBound, UpperBound];
    Bound = Constr 0 [Extended, Closure];
    Extended = Finite (Constr 1 [I t]) | NegInf | PosInf;
    Closure = True (Constr 0 []) | False (Constr 1 []).

    Honors the closure boolean with kernel interval.ml effective-endpoint
    semantics: an open (strict) lower bound t is effective t+1.  ±∞ bounds
    are not decidable finite lower bounds and error (the residual walks
    reject them on chain, fail-closed). *)
let project_validity_lower (txinfo : U.data) : (int, error) result =
  let effective_lower (bound : U.data) : (int, error) result =
    match bound with
    | U.Constr (_, [ extended; closure ]) -> (
        match (extended, closure) with
        | U.Constr (tag, [ U.I z ]), U.Constr (cl, [])
          when Z.equal tag (Z.of_int P.Interval.Extended.finite_tag) ->
            (* Plutus Bool encoding: False = Constr 0, True = Constr 1.
               Tag 1 is closed; tag 0 is strict and advances the effective
               lower bound by one.  Perform that step in [Z] so [max_int]
               cannot wrap before the public host-int boundary check. *)
            let effective =
              if Z.equal cl Z.one then Ok z
              else if Z.equal cl Z.zero then Ok (Z.succ z)
              else Error "Sc_predicates.valid_range: bad closure tag"
            in
            (match effective with
            | Error _ as error -> error
            | Ok value ->
                if Z.fits_int value then Ok (Z.to_int value)
                else Error "Sc_predicates.valid_range: Z overflow")
        | U.Constr (tag, _), _
          when Z.equal tag (Z.of_int P.Interval.Extended.neg_inf_tag) ->
            Error "Sc_predicates.valid_range: NegInf lower bound"
        | U.Constr (tag, _), _
          when Z.equal tag (Z.of_int P.Interval.Extended.pos_inf_tag) ->
            Error "Sc_predicates.valid_range: PosInf lower bound"
        | _ -> Error "Sc_predicates.valid_range: expected Finite Extended bound")
    | _ -> Error "Sc_predicates.valid_range: expected Bound Constr [Extended; Closure]"
  in
  match txinfo with
  | U.Constr (_, fields) -> (
      match List.nth_opt fields P.TxInfo.valid_range with
      | Some (U.Constr (_, [ lower; _upper ])) -> effective_lower lower
      | Some _ ->
          Error "Sc_predicates.valid_range: expected Interval Constr [lb; ub]"
      | None -> Error "Sc_predicates.valid_range: missing field 7")
  | _ -> Error "Sc_predicates.valid_range: TxInfo expected Constr"

let project_validity_lower_from_ctx (ctx : U.data) : (int, error) result =
  match txinfo_of_ctx ctx with
  | Error e -> Error e
  | Ok ti -> project_validity_lower ti

(** Project a REAL TxOut (S1): Constr 0 [Address, Value, …] with
    Address = Constr 0 [Credential, Maybe Staking] and Credential =
    Constr 0 [B pkh] (PubKey) | Constr 1 [B script_hash] (Script).

    A PubKey credential yields (pkh, ada).  A Script credential yields
    ("", 0): valid chain data, but no PubKey hash to compare, so every
    beneficiary filter skips it. *)
let project_txout_address_lovelace (o : U.data) : (string * int, error) result =
  match o with
  | U.Constr (_, address :: value :: _) -> (
      match address with
      | U.Constr (_, credential :: _) -> (
          match credential with
          | U.Constr (tag, [ U.B pkh ]) when Z.equal tag Z.zero -> (
              match Sc_fixture.project_lovelace_from_value value with
              | Error e -> Error e
              | Ok n -> Ok (Bytes.to_string pkh, n))
          | U.Constr (tag, [ U.B _ ]) when Z.equal tag Z.one -> Ok ("", 0)
          | _ ->
              Error
                "Sc_predicates.TxOut: Credential expected Constr 0/1 [B hash]")
      | _ -> Error "Sc_predicates.TxOut: Address expected Constr [Credential; …]")
  | _ -> Error "Sc_predicates.TxOut: expected Constr [Address; Value; …]"

let value_paid_to ~(sc : U.data) ~(address : string) : (int, error) result =
  match txinfo_of_ctx sc with
  | Error e -> Error e
  | Ok (U.Constr (_, fields) as _ti) -> (
      match List.nth_opt fields P.TxInfo.outputs with
      | Some (U.DataList xs) ->
          (* Set semantics (S1 parity with the residual walk and the
             CardaLog reference model): byte-identical duplicate outputs
             are counted once. *)
          let rec go acc seen = function
            | [] ->
                if Z.fits_int acc then Ok (Z.to_int acc)
                else
                  Error
                    "Sc_predicates.value_paid_to: aggregate is outside the host integer domain"
            | o :: rest ->
                (* structural equality: two byte-identical outputs are the
                   same Set element even when allocated apart *)
                if List.mem o seen then go acc seen rest
                else
                  match project_txout_address_lovelace o with
                  | Error e -> Error e
                  | Ok (addr, n) ->
                      let acc' =
                        if String.equal addr address then
                          Z.add acc (Z.of_int n)
                        else acc
                      in
                      go acc' (o :: seen) rest
          in
          go Z.zero [] xs
      | Some _ -> Error "Sc_predicates.outputs: expected DataList"
      | None -> Error "Sc_predicates.outputs: missing field 2")
  | Ok _ -> Error "Sc_predicates.value_paid_to: TxInfo expected Constr"

type vault_datum = {
  beneficiary : string;
  custodian : string;
  deadline_ms : int;
  min_payout : int;
}

let data_vault_datum ~(beneficiary : string) ~(custodian : string)
    ~(deadline_ms : int) ~(min_payout : int) : U.data =
  U.Constr
    ( Z.zero,
      [
        U.B (Bytes.of_string beneficiary);
        U.B (Bytes.of_string custodian);
        U.I (Z.of_int deadline_ms);
        U.I (Z.of_int min_payout);
      ] )

let project_vault_datum (d : U.data) : (vault_datum, error) result =
  match d with
  | U.Constr (_, [ U.B ben; U.B cust; U.I dl; U.I min_p ]) -> (
      try
        Ok
          {
            beneficiary = Bytes.to_string ben;
            custodian = Bytes.to_string cust;
            deadline_ms = Z.to_int dl;
            min_payout = Z.to_int min_p;
          }
      with Z.Overflow -> Error "Sc_predicates.vault_datum: Z overflow")
  | _ ->
      Error
        "Sc_predicates.vault_datum: expected Constr 0 [B ben; B cust; I deadline; I min]"
