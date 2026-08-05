(** KERN-007a — schema declaration stub (provisional ADR-038).

    Minimal host-side record of a named, versioned field layout for
    artifact-identity experiments. Full schema locks (constructor tags,
    nested types, bounds, lock-file JSON) are KERN-007b once ADR-038
    identity rules settle.

    {2 Identity policy (provisional ADR-038)}

    - {b Schema identity} is the content fingerprint of this record
      ([content_fingerprint]): name, version, and fields in declaration
      order. Two schemas are the same ABI only when fingerprints match.
    - {b Script hash} (UPLC / compiled validator hash) is {b not}
      identity-bearing for schema comparison. It may appear in product
      manifests for deployment tracking only until ADR-038 is final.
    - All identity fields on this type are {b provisional}.

    {2 Field order policy}

    Fingerprint and [equal] treat [fields] {b as-given} (declaration
    order). Reordering fields yields a different fingerprint. This
    matches Plutus Data ABI rules: field position is part of the
    encoding, not a bag of named slots. (Sorted-by-name is {b not}
    used; that would hide ABI breaks from source reorder.)

    [typ] is a placeholder string for now (e.g. ["PubKeyHash"],
    ["PosixTime"]); structured type refs come later. *)

(** One named field; [typ] is a provisional type name string. *)
type field = {
  name : string;
  typ : string;
}

(** Declared schema: logical name, integer version, ordered fields. *)
type t = {
  name : string;
  version : int;
  fields : field list;
}

(** [make ~name ~version ~fields] builds a schema declaration.

    [fields] order is preserved and is ABI-significant (see module doc). *)
val make : name:string -> version:int -> fields:field list -> t

(** Stable content fingerprint of [name], [version], and [fields]
    (as-given order).

    Encoding (provisional, version-tagged): a line-oriented canonical
    form digested with [Digest.string] (MD5) and rendered as lowercase
    hex via [Digest.to_hex]. Same inputs always yield the same hex
    string on a given OCaml runtime.

    Not a cryptographic commitment for mainnet locks — sufficient for
    M2 host experiments and golden tests. Algorithm may change when
    KERN-007b / ADR-038 finalize lock format. *)
val content_fingerprint : t -> string

(** Structural equality: same name, version, and field list in order
    (name and typ per field). Equivalent to fingerprint equality for
    values built via [make]. *)
val equal : t -> t -> bool
