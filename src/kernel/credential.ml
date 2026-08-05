(** KERN-006 — credentials / address host types (implementation).

    Pure host constructors + equal/compare. No bech32, no Plutus Data. *)

type payment_credential =
  | PubKey of Types.Pub_key_hash.t
  | Script of Types.Script_hash.t

type stake_credential =
  | PubKey of Types.Pub_key_hash.t
  | Script of Types.Script_hash.t

type address = {
  payment : payment_credential;
  stake : stake_credential option;
  network : int option;
}

let payment_pubkey h : payment_credential = PubKey h
let payment_script h : payment_credential = Script h
let stake_pubkey h : stake_credential = PubKey h
let stake_script h : stake_credential = Script h

let make ~payment ?stake ?network () = { payment; stake; network }

(* Type annotations disambiguate shared PubKey/Script constructors. *)
let payment_credential_equal (a : payment_credential) (b : payment_credential) =
  match (a, b) with
  | PubKey x, PubKey y -> Types.Pub_key_hash.equal x y
  | Script x, Script y -> Types.Script_hash.equal x y
  | PubKey _, Script _ | Script _, PubKey _ -> false

let payment_credential_compare (a : payment_credential) (b : payment_credential) =
  match (a, b) with
  | PubKey x, PubKey y -> Types.Pub_key_hash.compare x y
  | Script x, Script y -> Types.Script_hash.compare x y
  | PubKey _, Script _ -> -1
  | Script _, PubKey _ -> 1

let stake_credential_equal (a : stake_credential) (b : stake_credential) =
  match (a, b) with
  | PubKey x, PubKey y -> Types.Pub_key_hash.equal x y
  | Script x, Script y -> Types.Script_hash.equal x y
  | PubKey _, Script _ | Script _, PubKey _ -> false

let stake_credential_compare (a : stake_credential) (b : stake_credential) =
  match (a, b) with
  | PubKey x, PubKey y -> Types.Pub_key_hash.compare x y
  | Script x, Script y -> Types.Script_hash.compare x y
  | PubKey _, Script _ -> -1
  | Script _, PubKey _ -> 1

let option_equal eq a b =
  match (a, b) with
  | None, None -> true
  | Some x, Some y -> eq x y
  | None, Some _ | Some _, None -> false

let option_compare cmp a b =
  match (a, b) with
  | None, None -> 0
  | None, Some _ -> -1
  | Some _, None -> 1
  | Some x, Some y -> cmp x y

let equal (a : address) (b : address) =
  payment_credential_equal a.payment b.payment
  && option_equal stake_credential_equal a.stake b.stake
  && option_equal Int.equal a.network b.network

let compare (a : address) (b : address) =
  match payment_credential_compare a.payment b.payment with
  | 0 -> (
      match option_compare stake_credential_compare a.stake b.stake with
      | 0 -> option_compare Int.compare a.network b.network
      | c -> c)
  | c -> c
