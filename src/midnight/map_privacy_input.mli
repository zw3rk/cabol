(** Additive typed composition of an enrolled private key proof and a checked
    Bytes32/Uint64 map operation. The privacy entry contains only one
    GET-LOCAL-WITNESS → domain-separated hash → key equality guard; map
    operations remain owned by [Map_input]. *)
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
