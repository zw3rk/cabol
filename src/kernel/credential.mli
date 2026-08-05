(** KERN-006 — payment / stake credentials and minimal Address host types.

    Language-neutral host model for C01/C02-style address and credential
    checks. Built on [Types.Pub_key_hash] and [Types.Script_hash].

    {e No} bech32 / CIP-19 parse, no Plutus [Data] encode/decode in this
    slice. Network id is an optional stub ([int option]) for fixtures only.

    {2 Plutus Credential tags (reminder)}

    {[
      PubKeyCredential  = Constr 0 [ PubKeyHash ]
      ScriptCredential  = Constr 1 [ ScriptHash ]
      Address           = Constr 0 [ Credential; Maybe StakingCredential ]
    ]}

    Payment and stake credentials are {e separate} host types so call sites
    cannot silently mix payment vs stake roles even when both are key- or
    script-backed. *)

(** Payment credential: verification key hash or script hash. *)
type payment_credential =
  | PubKey of Types.Pub_key_hash.t
  | Script of Types.Script_hash.t

(** Stake (staking) credential: verification key hash or script hash.

    Distinct from [payment_credential] so role mistakes are type errors. *)
type stake_credential =
  | PubKey of Types.Pub_key_hash.t
  | Script of Types.Script_hash.t

(** Minimal host address: payment credential + optional stake pointer.

    [network] is a stub network-id tag ([None] = unspecified); not a full
    Shelley address header. *)
type address = {
  payment : payment_credential;
  stake : stake_credential option;
  network : int option;
}

(** [payment_pubkey h] = [PubKey h]. *)
val payment_pubkey : Types.Pub_key_hash.t -> payment_credential

(** [payment_script h] = [Script h]. *)
val payment_script : Types.Script_hash.t -> payment_credential

(** [stake_pubkey h] = [PubKey h]. *)
val stake_pubkey : Types.Pub_key_hash.t -> stake_credential

(** [stake_script h] = [Script h]. *)
val stake_script : Types.Script_hash.t -> stake_credential

(** [make ~payment ?stake ?network ()] builds an address.

    Defaults: no stake credential, no network tag. *)
val make :
  payment:payment_credential ->
  ?stake:stake_credential ->
  ?network:int ->
  unit ->
  address

(** Structural equality on payment credentials. *)
val payment_credential_equal : payment_credential -> payment_credential -> bool

(** Total order: [PubKey] before [Script]; then underlying hash [compare]. *)
val payment_credential_compare : payment_credential -> payment_credential -> int

(** Structural equality on stake credentials. *)
val stake_credential_equal : stake_credential -> stake_credential -> bool

(** Total order: [PubKey] before [Script]; then underlying hash [compare]. *)
val stake_credential_compare : stake_credential -> stake_credential -> int

(** Structural equality on addresses (payment, stake option, network). *)
val equal : address -> address -> bool

(** Lexicographic compare: payment, then stake option, then network option. *)
val compare : address -> address -> int
