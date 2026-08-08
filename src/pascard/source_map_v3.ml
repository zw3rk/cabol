type parsed = {
  byte_count : int;
  source_count : int;
  name_count : int;
  decoded_vlq_segments : int;
  mapped_names : string list;
}

let json_field name fields =
  let rec loop = function
    | [] -> None
    | (key, value) :: rest ->
        if String.equal key name then Some value else loop rest
  in
  loop fields

let json_string_array name fields =
  match json_field name fields with
  | Some (`List values) ->
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | `String value :: rest -> collect (value :: acc) rest
        | _ -> Error (name ^ " must contain only strings")
      in
      collect [] values
  | Some _ -> Error (name ^ " must be an array")
  | None -> Error ("source map is missing " ^ name)

let base64_vlq_value = function
  | 'A' .. 'Z' as c -> Some (Char.code c - Char.code 'A')
  | 'a' .. 'z' as c -> Some (Char.code c - Char.code 'a' + 26)
  | '0' .. '9' as c -> Some (Char.code c - Char.code '0' + 52)
  | '+' -> Some 62
  | '/' -> Some 63
  | _ -> None

let decode_vlq_segment segment =
  let length = String.length segment in
  let max_vlq_raw = 4294967295L in
  let rec one index shift raw =
    if index >= length then Error "unterminated VLQ value"
    else
      match base64_vlq_value segment.[index] with
      | None -> Error "invalid base64 VLQ character"
      | Some value ->
          let continuation = value land 32 <> 0 in
          let next = index + 1 in
          let payload = Int64.of_int (value land 31) in
          if shift > 60 then Error "VLQ value has excessive shift"
          else if payload > Int64.shift_right_logical max_vlq_raw shift then
            Error "VLQ value overflows Int64"
          else
            let contribution = Int64.shift_left payload shift in
            if raw > Int64.sub max_vlq_raw contribution then
              Error "VLQ value overflows bounded source-map integer"
            else
              let raw = Int64.add raw contribution in
              if continuation && shift >= 60 then
                Error "VLQ value has excessive shift"
              else if continuation then one next (shift + 5) raw
              else
                let magnitude = Int64.shift_right_logical raw 1 in
                let decoded =
                  if Int64.logand raw 1L = 0L then magnitude
                  else Int64.neg magnitude
                in
                Ok (decoded, next)
  in
  let rec all index acc =
    if index = length then Ok (List.rev acc)
    else
      match one index 0 0L with
      | Error _ as error -> error
      | Ok (value, next) -> all next (value :: acc)
  in
  all 0 []

let add_index ~kind ~limit current delta =
  if delta > 0L && current > Int64.sub Int64.max_int delta then
    Error (kind ^ " index overflows Int64")
  else if delta < 0L && current < Int64.sub Int64.min_int delta then
    Error (kind ^ " index overflows Int64")
  else
    let next = Int64.add current delta in
    if next < 0L then Error (kind ^ " index became negative")
    else if next >= Int64.of_int limit then
      Error (Printf.sprintf "%s index %Ld is outside 0..%d" kind next (limit - 1))
    else Ok next

let decode_mappings ~source_count ~name_count ~names mappings =
  let lines = String.split_on_char ';' mappings in
  let rec decode_lines count source_index name_index mapped_indices = function
    | [] -> Ok (count, List.rev mapped_indices)
    | line :: rest ->
        let segments = String.split_on_char ',' line in
        let rec decode_segments count source_index name_index mapped_indices = function
          | [] -> Ok (count, source_index, name_index, mapped_indices)
          | "" :: more ->
              decode_segments count source_index name_index mapped_indices more
          | segment :: more -> (
              match decode_vlq_segment segment with
              | Error message -> Error ("invalid mappings segment: " ^ message)
              | Ok values ->
                  let arity = List.length values in
                  if arity = 1 || arity = 4 || arity = 5 then
                    match values with
                    | _generated :: source_delta :: _ -> (
                        match
                          add_index ~kind:"source" ~limit:source_count source_index
                            source_delta
                        with
                        | Error _ as error -> error
                        | Ok source_index ->
                            if arity = 5 then
                              (match values with
                              | _generated :: _source_delta :: _line_delta :: _column_delta
                                :: name_delta :: [] -> (
                                  match
                                    add_index ~kind:"name" ~limit:name_count name_index
                                      name_delta
                                  with
                                  | Error _ as error -> error
                                  | Ok name_index ->
                                      (match
                                         List.nth_opt names (Int64.to_int name_index)
                                       with
                                      | Some mapped_name ->
                                          decode_segments (count + 1) source_index
                                            name_index (mapped_name :: mapped_indices) more
                                      | None ->
                                          Error
                                            "source map internal consistency error: validated name index is absent"))
                              | _ -> Error "invalid five-field VLQ segment")
                            else
                              decode_segments (count + 1) source_index name_index
                                mapped_indices more)
                    | _ ->
                        decode_segments (count + 1) source_index name_index
                          mapped_indices more
                  else
                    Error
                      (Printf.sprintf
                         "invalid mappings segment arity %d (expected 1, 4, or 5)"
                         arity))
        in
        (match decode_segments count source_index name_index mapped_indices segments with
        | Error _ as error -> error
        | Ok (next, source_index, name_index, mapped_indices) ->
            decode_lines next source_index name_index mapped_indices rest)
  in
  decode_lines 0 0L 0L [] lines

let parse text =
  try
    match Yojson.Safe.from_string text with
    | `Assoc fields -> (
        match json_field "version" fields with
        | Some (`Int 3) -> (
            match
              (json_string_array "sources" fields,
               json_string_array "names" fields,
               json_field "mappings" fields)
            with
            | Ok sources, Ok names, Some (`String mappings) -> (
                match
                  decode_mappings ~source_count:(List.length sources)
                    ~name_count:(List.length names) ~names mappings
                with
                | Ok (decoded_vlq_segments, mapped_names) ->
                    Ok
                      { byte_count = String.length text;
                        source_count = List.length sources;
                        name_count = List.length names;
                        decoded_vlq_segments;
                        mapped_names = List.sort_uniq String.compare mapped_names }
                | Error _ as error -> error)
            | Error message, _, _ | _, Error message, _ -> Error message
            | _, _, Some _ -> Error "source map mappings must be a string"
            | _, _, None -> Error "source map is missing mappings")
        | Some _ -> Error "source map version must be integer 3"
        | None -> Error "source map is missing version")
    | _ -> Error "source map must be a JSON object"
  with Yojson.Json_error message -> Error ("invalid source map JSON: " ^ message)
