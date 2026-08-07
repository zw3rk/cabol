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

let project_validity_lower (txinfo : U.data) : (int, error) result =
  match txinfo with
  | U.Constr (_, fields) -> (
      match List.nth_opt fields P.TxInfo.valid_range with
      | Some (U.Constr (_, U.I z :: _)) -> (
          try Ok (Z.to_int z)
          with Z.Overflow -> Error "Sc_predicates.valid_range: Z overflow")
      | Some _ -> Error "Sc_predicates.valid_range: expected Constr [I lower; …]"
      | None -> Error "Sc_predicates.valid_range: missing field 7")
  | _ -> Error "Sc_predicates.valid_range: TxInfo expected Constr"

let project_validity_lower_from_ctx (ctx : U.data) : (int, error) result =
  match txinfo_of_ctx ctx with
  | Error e -> Error e
  | Ok ti -> project_validity_lower ti

let project_txout_address_lovelace (o : U.data) : (string * int, error) result =
  match o with
  | U.Constr (_, U.B addr :: value :: _) -> (
      match Sc_fixture.project_lovelace_from_value value with
      | Error e -> Error e
      | Ok n -> Ok (Bytes.to_string addr, n))
  | _ -> Error "Sc_predicates.TxOut: expected Constr [B addr; Value; …]"

let value_paid_to ~(sc : U.data) ~(address : string) : (int, error) result =
  match txinfo_of_ctx sc with
  | Error e -> Error e
  | Ok (U.Constr (_, fields) as _ti) -> (
      match List.nth_opt fields P.TxInfo.outputs with
      | Some (U.DataList xs) ->
          let rec go acc = function
            | [] -> Ok acc
            | o :: rest -> (
                match project_txout_address_lovelace o with
                | Error e -> Error e
                | Ok (addr, n) ->
                    let acc' = if String.equal addr address then acc + n else acc in
                    go acc' rest)
          in
          go 0 xs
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
