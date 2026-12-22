type empty_policy = Allow_empty | Require_nonempty

type stats = {
  byte_count : int;
  source_count : int;
  name_count : int;
  segment_count : int;
  located_segment_count : int;
  named_segment_count : int;
  distinct_mapped_name_count : int;
}

type named_mapping = {
  name : string;
  source : string;
  original_line : int;
  original_column : int;
}

type decoded = {
  stats : stats;
  named_mappings : named_mapping list;
  mapped_names : string list;
}
type error = { code : string; message : string }

let error code message = { code; message }

let error_to_string error = error.code ^ ": " ^ error.message

let invalid_json_code = "SMAP-E001"
let root_code = "SMAP-E002"
let version_code = "SMAP-E003"
let missing_field_code = "SMAP-E004"
let field_type_code = "SMAP-E005"
let invalid_alphabet_code = "SMAP-E006"
let unterminated_vlq_code = "SMAP-E007"
let overflow_code = "SMAP-E008"
let field_count_code = "SMAP-E009"
let empty_segment_code = "SMAP-E010"
let generated_column_code = "SMAP-E011"
let source_negative_code = "SMAP-E012"
let source_bounds_code = "SMAP-E013"
let name_negative_code = "SMAP-E014"
let name_bounds_code = "SMAP-E015"
let original_line_code = "SMAP-E016"
let original_column_code = "SMAP-E017"
let nonempty_code = "SMAP-E018"
let duplicate_field_code = "SMAP-E019"
let generated_line_bounds_code = "SMAP-E020"
let generated_column_bounds_code = "SMAP-E021"

let ( let* ) result continuation =
  match result with Ok value -> continuation value | Error error -> Error error

let context ~line ~segment message =
  Printf.sprintf "generated line %d, segment %d: %s" line segment message

let rec find_duplicate_field seen = function
  | [] -> None
  | (field, _) :: rest ->
      if List.exists (String.equal field) seen then Some field
      else find_duplicate_field (field :: seen) rest

let find_field name fields =
  List.find_opt (fun (field, _) -> String.equal field name) fields

let required_field name fields =
  match find_field name fields with
  | Some (_, value) -> Ok value
  | None ->
      Error
        (error missing_field_code
           (Printf.sprintf "source map is missing required field %S" name))

let string_array field_name = function
  | `List values ->
      let rec collect reversed = function
        | [] -> Ok (List.rev reversed)
        | `String value :: rest -> collect (value :: reversed) rest
        | _ ->
            Error
              (error field_type_code
                 (Printf.sprintf "source map field %S must contain only strings"
                    field_name))
      in
      collect [] values
  | _ ->
      Error
        (error field_type_code
           (Printf.sprintf "source map field %S must be an array of strings"
              field_name))

let base64_value = function
  | 'A' .. 'Z' as character -> Ok (Char.code character - Char.code 'A')
  | 'a' .. 'z' as character ->
      Ok (Char.code character - Char.code 'a' + 26)
  | '0' .. '9' as character ->
      Ok (Char.code character - Char.code '0' + 52)
  | '+' -> Ok 62
  | '/' -> Ok 63
  | character ->
      Error
        (error invalid_alphabet_code
           (Printf.sprintf "invalid Base64-VLQ character %C" character))

let max_int_z = Z.of_int max_int
let min_int_z = Z.of_int min_int

let max_abs_int_z =
  let positive = Z.abs max_int_z in
  let negative = Z.abs min_int_z in
  if Z.compare positive negative >= 0 then positive else negative

(* A signed VLQ uses one bit for the sign.  The bound admits every value
   representable by an OCaml integer, including [min_int]. *)
let max_raw_z = Z.add (Z.mul (Z.of_int 2) max_abs_int_z) Z.one

let max_vlq_digits = if Sys.word_size = 64 then 13 else 7

let decode_vlq ~line ~segment encoded start =
  let length = String.length encoded in
  let rec loop index digit_count raw =
    if digit_count >= max_vlq_digits then
      Error
        (error overflow_code
           (context ~line ~segment "VLQ integer overflows bounded integer"))
    else if index >= length then
      Error
        (error unterminated_vlq_code
           (context ~line ~segment "VLQ continuation is unterminated"))
    else
      match base64_value encoded.[index] with
      | Error _ ->
          Error
            (error invalid_alphabet_code
               (context ~line ~segment
                  (Printf.sprintf "invalid Base64-VLQ character %C"
                     encoded.[index])))
      | Ok digit ->
          let payload = Z.of_int (digit land 31) in
          let raw' = Z.add raw (Z.shift_left payload (digit_count * 5)) in
          if Z.compare raw' max_raw_z > 0 then
            Error
              (error overflow_code
                 (context ~line ~segment
                    "VLQ integer overflows bounded integer"))
          else if digit land 32 <> 0 then
            loop (index + 1) (digit_count + 1) raw'
          else
            let magnitude = Z.shift_right raw' 1 in
            let signed =
              if Z.testbit raw' 0 then Z.neg magnitude else magnitude
            in
            Ok (signed, index + 1)
  in
  loop start 0 Z.zero

let decode_segment ~line ~segment encoded =
  if String.equal encoded "" then
    Error
      (error empty_segment_code
         (context ~line ~segment "mapping segment is empty"))
  else
    let length = String.length encoded in
    let rec fields index reversed =
      if index = length then Ok (List.rev reversed)
      else
        let* value, next = decode_vlq ~line ~segment encoded index in
        fields next (value :: reversed)
    in
    let* values = fields 0 [] in
    match values with
    | [ _ ] | [ _; _; _; _ ] | [ _; _; _; _; _ ] -> Ok values
    | _ ->
        Error
          (error field_count_code
             (context ~line ~segment
                (Printf.sprintf
                   "mapping segment has %d fields; expected 1, 4, or 5"
                   (List.length values))))

type state = {
  source_index : Z.t;
  original_line : Z.t;
  original_column : Z.t;
  name_index : Z.t;
  segment_count : int;
  located_segment_count : int;
  named_segment_count : int;
  named_mappings : named_mapping list;
}

let initial_state =
  {
    source_index = Z.zero;
    original_line = Z.zero;
    original_column = Z.zero;
    name_index = Z.zero;
    segment_count = 0;
    located_segment_count = 0;
    named_segment_count = 0;
    named_mappings = [];
  }

let add_bounded ~line ~segment kind current delta =
  let next = Z.add current delta in
  if Z.compare next min_int_z < 0 || Z.compare next max_int_z > 0 then
    Error
      (error overflow_code
         (context ~line ~segment
            (Printf.sprintf "%s overflows bounded integer" kind)))
  else Ok next

let add_nonnegative ~line ~segment ~negative_code kind current delta =
  let* next = add_bounded ~line ~segment kind current delta in
  if Z.sign next < 0 then
    Error
      (error negative_code
         (context ~line ~segment (Printf.sprintf "%s became negative" kind)))
  else Ok next

let add_index ~line ~segment ~negative_code ~bounds_code kind count current delta =
  let* next = add_bounded ~line ~segment kind current delta in
  if Z.sign next < 0 then
    Error
      (error negative_code
         (context ~line ~segment (Printf.sprintf "%s became negative" kind)))
  else if Z.compare next (Z.of_int count) >= 0 then
    Error
      (error bounds_code
         (context ~line ~segment
            (Printf.sprintf "%s %s is outside 0..%d" kind (Z.to_string next)
               (count - 1))))
  else Ok next

let bounded_int ~line ~segment kind value =
  if Z.compare value min_int_z < 0 || Z.compare value max_int_z > 0 then
    Error
      (error overflow_code
         (context ~line ~segment
            (Printf.sprintf "%s overflows bounded integer" kind)))
  else Ok (Z.to_int value)

(* Callers validate [index] against the array length with arbitrary-precision
   [Z] bounds first ([add_index]); this re-checks in [Z] before the conversion
   so [Z.to_int] is only reached for an in-range, nonnegative index. *)
let nth_z_array index values =
  if Z.sign index < 0 || Z.compare index (Z.of_int (Array.length values)) >= 0
  then None
  else Some values.(Z.to_int index)

let apply_segment ~line ~segment ~source_count ~sources ~name_count ~names
    generated_column state values =
  match values with
  | [ generated_delta ] ->
      let* generated_column =
        add_nonnegative ~line ~segment ~negative_code:generated_column_code
          "generated column" generated_column generated_delta
      in
      let state = { state with segment_count = state.segment_count + 1 } in
      Ok (generated_column, state)
  | [ generated_delta; source_delta; line_delta; column_delta ]
  | [ generated_delta; source_delta; line_delta; column_delta; _ ] ->
      let* generated_column =
        add_nonnegative ~line ~segment ~negative_code:generated_column_code
          "generated column" generated_column generated_delta
      in
      let* source_index =
        add_index ~line ~segment ~negative_code:source_negative_code
          ~bounds_code:source_bounds_code "source index" source_count
          state.source_index source_delta
      in
      let* original_line =
        add_nonnegative ~line ~segment ~negative_code:original_line_code
          "original line" state.original_line line_delta
      in
      let* original_column =
        add_nonnegative ~line ~segment ~negative_code:original_column_code
          "original column" state.original_column column_delta
      in
      let named =
        match values with [ _; _; _; _; _ ] -> true | _ -> false
      in
      let* name_index, named_mappings =
        if not named then Ok (state.name_index, state.named_mappings)
        else
          match values with
          | [ _; _; _; _; name_delta ] ->
              let* name_index =
                add_index ~line ~segment ~negative_code:name_negative_code
                  ~bounds_code:name_bounds_code "name index" name_count
                  state.name_index name_delta
              in
              let* mapped_name =
                match nth_z_array name_index names with
                | Some mapped_name -> Ok mapped_name
                | None ->
                    Error
                      (error name_bounds_code
                         (context ~line ~segment
                            "validated name index has no corresponding name"))
              in
              let* source =
                match nth_z_array source_index sources with
                | Some source -> Ok source
                | None ->
                    Error
                      (error source_bounds_code
                         (context ~line ~segment
                            "validated source index has no corresponding source"))
              in
              let* original_line =
                bounded_int ~line ~segment "original line" original_line
              in
              let* original_column =
                bounded_int ~line ~segment "original column" original_column
              in
              Ok
                ( name_index,
                  {
                    name = mapped_name;
                    source;
                    original_line;
                    original_column;
                  }
                  :: state.named_mappings )
          | _ ->
              Error
                (error field_count_code
                   (context ~line ~segment "invalid five-field mapping segment"))
      in
      let state =
        {
          source_index;
          original_line;
          original_column;
          name_index;
          segment_count = state.segment_count + 1;
          located_segment_count = state.located_segment_count + 1;
          named_segment_count =
            state.named_segment_count + if named then 1 else 0;
          named_mappings;
        }
      in
      Ok (generated_column, state)
  | _ ->
      (* [decode_segment] already rejects this; retaining a total fallback
         keeps this function safe if its callers change later. *)
      Error
        (error field_count_code
           (context ~line ~segment "invalid mapping segment field count"))

let generated_line_length generated_line_lengths ~line ~segment =
  match generated_line_lengths with
  | None -> Ok None
  | Some line_lengths when line <= Array.length line_lengths ->
      Ok (Some line_lengths.(line - 1))
  | Some line_lengths ->
      Error
        (error generated_line_bounds_code
           (context ~line ~segment
              (Printf.sprintf
                 "generated line %d does not exist in emitted text (%d lines)"
                 line (Array.length line_lengths))))

let validate_generated_column ~line ~segment line_length generated_column =
  match line_length with
  | None -> Ok ()
  | Some line_length ->
      if Z.compare generated_column (Z.of_int line_length) <= 0 then Ok ()
      else
        Error
          (error generated_column_bounds_code
             (context ~line ~segment
                (Printf.sprintf
                   "generated column %s is outside line length %d in emitted text"
                   (Z.to_string generated_column) line_length)))

let decode_line ~generated_line_lengths ~line ~source_count ~sources ~name_count
    ~names encoded_line state =
  if String.equal encoded_line "" then Ok state
  else
    let encoded_segments = String.split_on_char ',' encoded_line in
    (* Direct-style matching (no [let*] continuation around the recursive
       call): js_of_ocaml grows the JS stack through bind continuations,
       so a [let*]-wrapped loop over ~500 segments in one generated line
       overflows a Web Worker stack. Here [loop] is in tail position. *)
    let rec loop segment_number generated_column state = function
      | [] -> Ok state
      | encoded_segment :: rest -> (
          match
            generated_line_length generated_line_lengths ~line
              ~segment:segment_number
          with
          | Error _ as error -> error
          | Ok line_length -> (
              match
                decode_segment ~line ~segment:segment_number encoded_segment
              with
              | Error _ as error -> error
              | Ok values -> (
                  match
                    apply_segment ~line ~segment:segment_number ~source_count
                      ~sources ~name_count ~names generated_column state values
                  with
                  | Error _ as error -> error
                  | Ok (generated_column, state) -> (
                      match
                        validate_generated_column ~line
                          ~segment:segment_number line_length generated_column
                      with
                      | Error _ as error -> error
                      | Ok () ->
                          loop (segment_number + 1) generated_column state rest))))
    in
    loop 1 Z.zero state encoded_segments

let decode_mappings ?generated_line_lengths ~source_count ~sources ~names
    mappings =
  let sources = Array.of_list sources in
  let names = Array.of_list names in
  let name_count = Array.length names in
  let lines = String.split_on_char ';' mappings in
  (* Direct-style tail loop; see [decode_line] for the js_of_ocaml
     stack rationale. *)
  let rec loop line state = function
    | [] -> Ok state
    | encoded_line :: rest -> (
        match
          decode_line ~generated_line_lengths ~line ~source_count ~sources
            ~name_count ~names encoded_line state
        with
        | Error _ as error -> error
        | Ok state -> loop (line + 1) state rest)
  in
  loop 1 initial_state lines

let decode_with_generated_lines ?(empty_policy = Allow_empty)
    ?generated_line_lengths text =
  let json =
    try Ok (Yojson.Safe.from_string text)
    with Yojson.Json_error message ->
      Error
        (error invalid_json_code
           (Printf.sprintf "source map JSON is invalid: %s" message))
  in
  let* json = json in
  match json with
  | `Assoc fields ->
      let* () =
        match find_duplicate_field [] fields with
        | None -> Ok ()
        | Some field ->
            Error
              (error duplicate_field_code
                 (Printf.sprintf
                    "source map contains duplicate top-level field %S; remove the duplicate"
                    field))
      in
      let* version = required_field "version" fields in
      let* () =
        match version with
        | `Int 3 | `Intlit "3" -> Ok ()
        | _ ->
            Error
              (error version_code "source map version must be the integer 3")
      in
      let* sources_json = required_field "sources" fields in
      let* sources = string_array "sources" sources_json in
      let* names_json = required_field "names" fields in
      let* names = string_array "names" names_json in
      let* mappings_json = required_field "mappings" fields in
      let* mappings =
        match mappings_json with
        | `String value -> Ok value
        | _ ->
            Error
              (error field_type_code
                 "source map field \"mappings\" must be a string")
      in
      let source_count = List.length sources in
      let name_count = List.length names in
      let* state =
        decode_mappings ?generated_line_lengths ~source_count ~sources ~names
          mappings
      in
      if state.segment_count = 0 && empty_policy = Require_nonempty then
        Error
          (error nonempty_code
             "source map contains no decoded mapping segments; at least one is required")
      else
        let named_mappings = List.rev state.named_mappings in
        let mapped_names =
          named_mappings
          |> List.map (fun named_mapping -> named_mapping.name)
          |> List.sort_uniq String.compare
        in
        let stats =
          {
            byte_count = String.length text;
            source_count;
            name_count;
            segment_count = state.segment_count;
            located_segment_count = state.located_segment_count;
            named_segment_count = state.named_segment_count;
            distinct_mapped_name_count = List.length mapped_names;
          }
        in
        Ok { stats; named_mappings; mapped_names }
  | _ -> Error (error root_code "source map JSON root must be an object")

let decode ?empty_policy text = decode_with_generated_lines ?empty_policy text

let validate_generated_text ?empty_policy ~generated_text text =
  let generated_line_lengths =
    generated_text |> String.split_on_char '\n' |> Array.of_list
    |> Array.map String.length
  in
  decode_with_generated_lines ?empty_policy ~generated_line_lengths text
