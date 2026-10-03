(* Cabol CALL-spelling resolution for the shared datum-schema product
   library. See datum_schema.mli for the contract. *)

open Family_datums

type resolved = {
  schema : Family_datums.schema;
  canonical : string;
}

let resolve name =
  Option.map
    (fun (schema, canonical) -> { schema; canonical })
    (Family_datums.resolve_call_spelling name)

let is_family_spelling = Family_datums.is_call_spelling

let primary_tag r = primary r.schema |> Option.map (fun c -> c.ctag)

let prefix_rest name =
  String.sub name (String.length Family_datums.call_spelling_prefix)
    (String.length name - String.length Family_datums.call_spelling_prefix)

let unknown_module_message name =
  let rest = prefix_rest name in
  (* Suggest known modules whose normalized name starts with the same
     first three letters, else the first few known spellings; every
     suggestion is a module that does resolve. *)
  let all = Family_datums.load () in
  let key = String.sub (Family_datums.normalize rest) 0 (min 3 (String.length (Family_datums.normalize rest))) in
  let starts_key s =
    let sn = s.snake_name in
    String.length sn >= 3 && String.sub sn 0 3 = key in
  let suggestions =
    match List.filter starts_key all with
    | [] -> (match all with s :: _ -> [ s ] | [] -> [])
    | picked -> picked in
  let spellings =
    List.map Family_datums.call_spelling_of_module suggestions |> List.sort compare in
  match spellings with
  | [] ->
      Printf.sprintf
        "unknown datum-schema module '%s': the mined corpus datum library is empty" rest
  | _ ->
      Printf.sprintf
        "unknown datum-schema module '%s': not a mined corpus datum module (known spellings include %s)"
        rest (String.concat ", " spellings)

let unrecorded_shape_message r =
  Printf.sprintf
    "datum-schema module '%s' is name-resolvable but its constr shape is unrecorded \
     in the mined library (no tag to yield); see the unit records cited in the library"
    r.canonical

let using_params_message r = Printf.sprintf "%s takes no USING params" r.canonical

let missing_returning_message r =
  Printf.sprintf "%s requires a RETURNING variable" r.canonical
