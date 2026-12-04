(** KERN-007a — schema declaration stub (implementation). *)

type field = {
  name : string;
  typ : string;
}

type t = {
  name : string;
  version : int;
  fields : field list;
}

let make ~name ~version ~fields = { name; version; fields }

(** Canonical line form for fingerprinting.

    Policy: fields are listed {b as-given} (not sorted). Field order is
    ABI-bearing under Plutus Data encoding; sorting would collapse
    reorder breaks into the same hash. *)
let canonical (s : t) : string =
  let field_line (f : field) = f.name ^ "\t" ^ f.typ in
  let lines =
    "kern-007a-schema-v1"
    :: s.name
    :: string_of_int s.version
    :: string_of_int (List.length s.fields)
    :: List.map field_line s.fields
  in
  String.concat "\n" lines

let content_fingerprint (s : t) : string =
  Digest.to_hex (Digest.string (canonical s))

let field_equal (a : field) (b : field) : bool =
  String.equal a.name b.name && String.equal a.typ b.typ

let equal (a : t) (b : t) : bool =
  String.equal a.name b.name
  && a.version = b.version
  && List.length a.fields = List.length b.fields
  && List.for_all2 field_equal a.fields b.fields
