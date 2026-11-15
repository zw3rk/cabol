type supplied = Text of string list | Json of Yojson.Safe.t
type error = { code : string; message : string; exit_code : int }
exception Invalid
let fail () = raise Invalid
let fields = function `Assoc xs -> xs | _ -> fail ()
let get key json = Option.value (List.assoc_opt key (fields json)) ~default:`Null
let string = function `String s -> s | _ -> fail ()
let rows = function `List xs -> xs | _ -> fail ()
let require_unique xs =
  if List.length xs <> List.length (List.sort_uniq String.compare xs) then fail ()

type scalar = Uint of int | Field | Boolean | Bytes of int * bool
let scalar row =
  if get "occursCount" row <> `Null || get "mapOf" row <> `Null then fail ();
  let compact = string (get "compactType" row) in
  let width prefix =
    if not (String.starts_with ~prefix compact && String.ends_with ~suffix:">" compact)
    then fail ();
    let text = String.sub compact (String.length prefix)
      (String.length compact - String.length prefix - 1) in
    if text = "" || not (String.for_all (fun c -> c >= '0' && c <= '9') text) then fail ();
    match int_of_string_opt text with Some n -> n | None -> fail ()
  in
  let boundary = get "boundaryKind" row in
  let consistent expected = if boundary <> `Null && boundary <> `String expected then fail () in
  match compact with
  | "Field" ->
      consistent "field";
      if get "fieldPayloadKind" row = `String "raw-data" || get "usage" row = `String "DATA" then fail ();
      Field
  | "Boolean" -> consistent "boolean"; Boolean
  | _ when String.starts_with ~prefix:"Uint<" compact ->
      consistent "uint";
      let n = width "Uint<" in
      if n < 8 || n > 64 || n mod 8 <> 0 then fail ();
      Uint n
  | _ when String.starts_with ~prefix:"Bytes<" compact ->
      consistent "bytes";
      let n = width "Bytes<" in
      if n > 524287 then fail ();
      (match get "exactByteLength" row with `Null -> () | `Int m when m = n -> () | _ -> fail ());
      let pad_text = match get "byteLengthPolicy" row with
        | `String "max" -> true | `String "exact" | `Null -> false | _ -> fail ()
      in Bytes (n, pad_text)
  | _ -> fail ()

let to_hex text =
  let digits = "0123456789abcdef" in
  String.init (String.length text * 2) (fun i ->
    let c = Char.code text.[i / 2] in digits.[if i mod 2 = 0 then c lsr 4 else c land 15])
let valid_hex s = String.length s mod 2 = 0 &&
  String.for_all (fun c -> (c >= '0' && c <= '9') ||
    (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')) s
let decimal maximum s =
  if s = "" || not (String.for_all (fun c -> c >= '0' && c <= '9') s) then fail ();
  let value = Z.of_string s in
  if Z.compare value maximum > 0 then fail ();
  Z.to_string value
let kind = function Uint _ -> "uint" | Field -> "field" | Boolean -> "boolean" | Bytes _ -> "bytes"
let wire spec ~text value =
  let payload = if text then value else begin
    let xs = fields value in
    require_unique (List.map fst xs);
    let key = match spec with Uint _ | Field -> "decimal" | Bytes _ -> "hex" | Boolean -> "value" in
    if List.sort String.compare (List.map fst xs) <> List.sort String.compare ["kind"; key]
       || get "kind" value <> `String (kind spec) then fail ();
    get key value
  end in
  let key, value = match spec with
    | Uint bits -> "decimal", `String (decimal (Z.pred (Z.shift_left Z.one bits)) (string payload))
    | Field -> "decimal", `String (decimal (Z.of_string Cabol_midnight.Field_policy.maximum_value) (string payload))
    | Boolean ->
        let b = match payload with
          | `Bool b when not text -> b
          | `String "true" when text -> true | `String "false" when text -> false
          | _ -> fail ()
        in "value", `Bool b
    | Bytes (width, pad_text) ->
        let s = string payload in
        let hex = if not text || String.starts_with ~prefix:"hex:" s then begin
          let hex = if text then String.sub s 4 (String.length s - 4) else s in
          if not (valid_hex hex) || String.length hex / 2 <> width then fail ();
          String.lowercase_ascii hex
        end else begin
          if not pad_text || not (String.is_valid_utf_8 s) || String.length s > width then fail ();
          to_hex s ^ String.make ((width - String.length s) * 2) '0'
        end in "hex", `String hex
  in
  `Assoc [("kind", `String (kind spec)); (key, value)]

let matches name row = Cabol_midnight.Input_adapter.adapter_circuit_matches_name name row
let has_field_map abi =
  try
    let storage = rows (get "storage" (get "declarationAbi" abi)) in
    let ledger_rows =
      List.filter (fun row -> get "storage" row = `String "ledger") storage
    in
    match ledger_rows with
    | [ row ] ->
        get "compactType" row = `String "Map<Bytes<32>, Field>"
        && get "storage" row = `String "ledger"
        && get "boundaryKind" row = `String "map"
        && get "occursCount" row = `Null
        && (let map_of = get "mapOf" row in
            get "key_type" map_of = `String "BYTESTRING"
            && get "value_type" map_of = `String "DATA")
        && (let boundary = get "mapBoundary" row in
            let key = get "key" boundary in
            get "mapType" key = `String "BYTESTRING"
            && get "compactType" key = `String "Bytes<32>"
            && get "exactByteLength" key = `Int 32
            && get "boundaryKind" key = `String "bytes"
            && get "byteLengthPolicy" key = `String "exact"
            && (let value = get "value" boundary in
                get "mapType" value = `String "DATA"
                && get "compactType" value = `String "Field"
                && get "boundaryKind" value = `String "field"
                && get "exactByteLength" value = `Null
                && get "byteLengthPolicy" value = `Null
                && get "minimumInteger" value = `Null
                && get "fieldPayloadKind" value = `String "raw-data"
                && get "fieldPayloadShape" value = `String "non-empty-data-payload"
                && get "fieldRangePolicy" value = `Null
                && get "fieldMinimumInteger" value = `Null
                && get "fieldMaximumInteger" value = `Null
                && get "fieldModulus" value = `Null))
    | _ -> false
  with Invalid -> false
let is_raw_field_linkage row =
  get "compactType" row = `String "Field"
  && get "boundaryKind" row = `String "field"
  && get "storage" row = `String "linkage"
  && get "fieldPayloadKind" row = `String "raw-data"
  && get "fieldPayloadShape" row = `String "non-empty-data-payload"
  && get "fieldRangePolicy" row = `Null
  && get "fieldMinimumInteger" row = `Null
  && get "fieldMaximumInteger" row = `Null
  && get "fieldModulus" row = `Null
  && get "occursCount" row = `Null
  && get "mapOf" row = `Null
let scalar_with_map ~allow_raw_field row =
  if allow_raw_field && is_raw_field_linkage row then Field else scalar row
let encode_arguments ~abi ~entrypoint supplied =
  try
    let entries = rows (get "entries" (get "declarationAbi" abi)) in
    let entry = match List.filter (matches entrypoint) entries with [entry] -> entry | _ -> fail () in
    let declarations = rows (get "publicArgs" entry) in
    let allow_raw_field = has_field_map abi in
    let values, text = match supplied with
      | Text xs -> List.map (fun s -> `String s) xs, true
      | Json (`List xs) -> xs, false
      | Json (`Assoc xs) ->
          require_unique (List.map fst xs);
          List.iter (fun (name, _) ->
            if List.length (List.filter (matches name) declarations) <> 1 then fail ()) xs;
          let values = List.map (fun row ->
            match List.filter (fun (name, _) -> matches name row) xs with
            | [(_, value)] -> value | _ -> fail ()) declarations in
          values, false
      | Json _ -> fail ()
    in
    if List.length declarations <> List.length values then fail ();
    let values =
      List.map2 (fun row value -> wire (scalar_with_map ~allow_raw_field row) ~text value) declarations values
    in
    Ok (string (get "compactName" entry), values)
  with Invalid | Invalid_argument _ ->
    Error {code = "MIDNIGHT-PRODUCT-INPUT"; message = "Invalid contract arguments"; exit_code = 2}
