(** Additive typed composition of an enrolled private-key ownership guard and
    a checked Bytes32/Uint64 or Bytes32/Field map operation. The guard contains
    only one GET-LOCAL-WITNESS → domain-separated hash → key equality check.
    Adjustments and atomic transfers remain typed and checked by [Map_input].
    On a [Map<Bytes<32>, Field>] ledger, a witness-guarded entry is admitted
    only for the three checked C1 shapes (guarded-insert-present-read,
    guarded-insert-unit and guarded-present-read) with the public key first
    and bound identically to the privacy guard key. *)
type contract = {
  privacy : Privacy_input.contract;
  map : Map_input.contract;
}

type diagnostic = {
  code : string;
  message : string;
  span : Privacy_input.span;
}

type checked

val check : contract -> (checked, diagnostic list) result
val contract : checked -> contract
val protected_map_entry_names : checked -> string list
val provenance : checked -> Yojson.Safe.t
val checked_map : checked -> Map_input.checked
