module type NOMINAL = sig
  type t
  val of_string : string -> t option
  val to_string : t -> string
  val equal : t -> t -> bool
end

let bounded_ascii predicate maximum value =
  let length = String.length value in
  length > 0 && length <= maximum
  && String.for_all (fun character -> Char.code character < 128 && predicate character) value

let version_character character =
  (character >= 'a' && character <= 'z')
  || (character >= 'A' && character <= 'Z')
  || (character >= '0' && character <= '9')
  || character = '.' || character = '-'

let id_character character =
  (character >= 'a' && character <= 'z')
  || (character >= '0' && character <= '9')
  || character = '.' || character = '-'

let bounded_version value =
  bounded_ascii version_character 64 value
  && value <> "." && value <> ".."
  && value.[0] <> '.' && value.[String.length value - 1] <> '.'
  && value.[0] <> '-' && value.[String.length value - 1] <> '-'

let bounded_id value =
  bounded_ascii id_character 96 value
  && value <> "." && value <> ".."
  && value.[0] <> '.' && value.[String.length value - 1] <> '.'
  && value.[0] <> '-' && value.[String.length value - 1] <> '-'
  && not (String.contains value '/')
  && not (String.contains value '\\')

module Language_id = struct
  type t = string
  let of_string = function
    | ("pascard" | "adabasic" | "cardalog" | "karda") as value -> Some value
    | _ -> None
  let to_string value = value
  let equal = String.equal
end

module Language_version = struct
  type t = string
  let of_string value = if bounded_version value then Some value else None
  let to_string value = value
  let equal = String.equal
end

module Route_profile_id = struct
  type t = string
  let of_string value = if bounded_id value then Some value else None
  let to_string value = value
  let equal = String.equal
end

module Cell_id = struct
  type t = string
  let of_string = function
    | ("fc00" | "fc01" | "fc02" | "fc03" | "fc04" | "fc05" | "fc06" | "fc07"
      | "native-showcase") as value -> Some value
    | _ -> None
  let to_string value = value
  let equal = String.equal
end

module Purpose = struct
  type t = string
  let of_string = function
    | ("spending" | "minting" | "certifying" | "rewarding" | "voting" | "proposing") as value -> Some value
    | _ -> None
  let to_string value = value
  let equal = String.equal
end

module Operation = struct
  type t = string
  let of_string = function
    | ("compile" | "check" | "eval" | "cost" | "version") as value -> Some value
    | _ -> None
  let to_string value = value
  let equal = String.equal
end

module Specialization_id = struct
  type t = string
  let of_string value = if bounded_id value then Some value else None
  let to_string value = value
  let equal = String.equal
end

module Sha256_hex = struct
  type t = string
  let of_string value =
    if String.length value = 64
       && String.for_all
            (fun character ->
              (character >= '0' && character <= '9')
              || (character >= 'a' && character <= 'f')) value
    then Some value
    else None
  let to_string value = value
  let equal = String.equal
end

type identity = {
  language_id : Language_id.t;
  language_version : Language_version.t;
  route_profile_id : Route_profile_id.t;
  cell_id : Cell_id.t;
  purpose : Purpose.t;
  operation : Operation.t;
  specialization_id : Specialization_id.t option;
  route_profile_sha256 : Sha256_hex.t;
}

module Identity = struct
  type t = identity
  let equal left right =
    Language_id.equal left.language_id right.language_id
    && Language_version.equal left.language_version right.language_version
    && Route_profile_id.equal left.route_profile_id right.route_profile_id
    && Cell_id.equal left.cell_id right.cell_id
    && Purpose.equal left.purpose right.purpose
    && Operation.equal left.operation right.operation
    && (match left.specialization_id, right.specialization_id with
        | None, None -> true
        | Some left, Some right -> Specialization_id.equal left right
        | _ -> false)
    && Sha256_hex.equal left.route_profile_sha256 right.route_profile_sha256
  let language_id value = value.language_id
  let language_version value = value.language_version
  let route_profile_id value = value.route_profile_id
  let cell_id value = value.cell_id
  let purpose value = value.purpose
  let operation value = value.operation
  let specialization_id value = value.specialization_id
  let route_profile_sha256 value = value.route_profile_sha256
end

type authority = { authority_identity : identity; payload : bytes }

(* This is the sole production authority. It is intentionally empty on R1-A0. *)
let production_authority : authority array = [||]

module Route_authority = struct
  type t = authority
  let lookup profile_id =
    Array.find_opt
      (fun entry -> Route_profile_id.equal profile_id entry.authority_identity.route_profile_id)
      production_authority
  let count () = Array.length production_authority
  let identity entry = entry.authority_identity
  let profile_payload entry = Bytes.copy entry.payload
end

type error_code =
  | Input_too_large
  | Invalid_utf8
  | Byte_order_mark
  | Raw_nul
  | Invalid_json
  | Non_object_root
  | Duplicate_field
  | Unknown_field
  | Missing_field
  | Wrong_type
  | Unsupported_format
  | Invalid_nominal
  | Invalid_sha256
  | Unknown_accepted_profile
  | Accepted_profile_mismatch

type error = { code : error_code; path : string; message : string }

let make_error code path message = Error { code; path; message }
let error_code error = error.code
let error_path error = error.path
let error_message error = error.message
let ( let* ) result fn = Result.bind result fn

let json_escape value =
  let buffer = Buffer.create (String.length value + 8) in
  let hex = "0123456789abcdef" in
  String.iter
    (fun character ->
      match Char.code character with
      | 0x08 -> Buffer.add_string buffer "\\b"
      | 0x09 -> Buffer.add_string buffer "\\t"
      | 0x0a -> Buffer.add_string buffer "\\n"
      | 0x0c -> Buffer.add_string buffer "\\f"
      | 0x0d -> Buffer.add_string buffer "\\r"
      | code when code < 0x20 ->
          Buffer.add_string buffer "\\u00";
          Buffer.add_char buffer hex.[code lsr 4];
          Buffer.add_char buffer hex.[code land 0x0f]
      | 0x22 -> Buffer.add_string buffer "\\\""
      | 0x5c -> Buffer.add_string buffer "\\\\"
      | _ -> Buffer.add_char buffer character)
    value;
  Buffer.contents buffer

let unknown_path key = "$[\"" ^ json_escape key ^ "\"]"
let field_path field = "$." ^ field

let validate_utf8 raw =
  let length = Bytes.length raw in
  let continuation index =
    index < length && let value = Char.code (Bytes.get raw index) in value land 0xc0 = 0x80
  in
  let rec loop index =
    if index = length then Ok ()
    else
      let value = Char.code (Bytes.get raw index) in
      if value = 0 then make_error Raw_nul "$" "raw NUL is not allowed"
      else if value < 0x80 then loop (index + 1)
      else if value >= 0xc2 && value <= 0xdf && continuation (index + 1) then
        loop (index + 2)
      else if value = 0xe0 && index + 2 < length
              && Char.code (Bytes.get raw (index + 1)) >= 0xa0
              && Char.code (Bytes.get raw (index + 1)) <= 0xbf
              && continuation (index + 2) then loop (index + 3)
      else if value >= 0xe1 && value <= 0xec && index + 2 < length
              && continuation (index + 1) && continuation (index + 2) then loop (index + 3)
      else if value = 0xed && index + 2 < length
              && Char.code (Bytes.get raw (index + 1)) >= 0x80
              && Char.code (Bytes.get raw (index + 1)) <= 0x9f
              && continuation (index + 2) then loop (index + 3)
      else if value >= 0xee && value <= 0xef && index + 2 < length
              && continuation (index + 1) && continuation (index + 2) then loop (index + 3)
      else if value = 0xf0 && index + 3 < length
              && Char.code (Bytes.get raw (index + 1)) >= 0x90
              && Char.code (Bytes.get raw (index + 1)) <= 0xbf
              && continuation (index + 2) && continuation (index + 3) then loop (index + 4)
      else if value >= 0xf1 && value <= 0xf3 && index + 3 < length
              && continuation (index + 1) && continuation (index + 2) && continuation (index + 3) then loop (index + 4)
      else if value = 0xf4 && index + 3 < length
              && Char.code (Bytes.get raw (index + 1)) >= 0x80
              && Char.code (Bytes.get raw (index + 1)) <= 0x8f
              && continuation (index + 2) && continuation (index + 3) then loop (index + 4)
      else make_error Invalid_utf8 "$" "input is not valid UTF-8"
  in
  loop 0

let is_hex character =
  (character >= '0' && character <= '9')
  || (character >= 'a' && character <= 'f')
  || (character >= 'A' && character <= 'F')

let strict_lexical_scan raw =
  let length = Bytes.length raw in
  let token count =
    if count = 256 then make_error Invalid_json "$" "JSON token limit exceeded"
    else Ok (count + 1)
  in
  let whitespace character = character = ' ' || character = '\t'
                                  || character = '\n' || character = '\r' in
  let rec string_end index =
    if index >= length then make_error Invalid_json "$" "unterminated JSON string"
    else
      match Bytes.get raw index with
      | '"' -> Ok (index + 1)
      | character when Char.code character < 0x20 ->
          make_error Invalid_json "$" "control byte in JSON string"
      | '\\' ->
          if index + 1 >= length then make_error Invalid_json "$" "bad JSON escape"
          else (
            match Bytes.get raw (index + 1) with
            | ('"' | '\\' | '/' | 'b' | 'f' | 'n' | 'r' | 't') -> string_end (index + 2)
            | 'u' when index + 5 < length
                       && is_hex (Bytes.get raw (index + 2))
                       && is_hex (Bytes.get raw (index + 3))
                       && is_hex (Bytes.get raw (index + 4))
                       && is_hex (Bytes.get raw (index + 5)) -> string_end (index + 6)
            | _ -> make_error Invalid_json "$" "bad JSON escape")
      | _ -> string_end (index + 1)
  in
  let rec loop index depth count =
    if index = length then
      if depth = 0 then Ok () else make_error Invalid_json "$" "unclosed JSON container"
    else
      let character = Bytes.get raw index in
      if whitespace character then loop (index + 1) depth count
      else
        let* count = token count in
        match character with
        | '{' | '[' ->
            if depth = 32 then make_error Invalid_json "$" "JSON nesting limit exceeded"
            else loop (index + 1) (depth + 1) count
        | '}' | ']' ->
            if depth = 0 then make_error Invalid_json "$" "unexpected JSON close"
            else loop (index + 1) (depth - 1) count
        | '"' -> let* next = string_end (index + 1) in loop next depth count
        | ':' | ',' -> loop (index + 1) depth count
        | 't' when index + 4 <= length && Bytes.sub_string raw index 4 = "true" -> loop (index + 4) depth count
        | 'f' when index + 5 <= length && Bytes.sub_string raw index 5 = "false" -> loop (index + 5) depth count
        | 'n' when index + 4 <= length && Bytes.sub_string raw index 4 = "null" -> loop (index + 4) depth count
        | '-' | '0'..'9' ->
            let rec number_end cursor =
              if cursor = length then cursor
              else
                match Bytes.get raw cursor with
                | ' ' | '\t' | '\n' | '\r' | '{' | '}' | '[' | ']' | ':' | ',' -> cursor
                | _ -> number_end (cursor + 1)
            in
            loop (number_end (index + 1)) depth count
        | _ -> make_error Invalid_json "$" "invalid JSON token"
  in
  loop 0 0 0

let required_fields =
  [ "schema"; "format_version"; "language_id"; "language_version";
    "route_profile_id"; "cell_id"; "purpose"; "operation";
    "specialization_id"; "route_profile_sha256" ]

let find_field fields name = List.assoc_opt name fields

type parsed = {
  raw : bytes;
  identity : identity;
  raw_sha256 : Sha256_hex.t;
  transcript : bytes;
  identity_sha256 : Sha256_hex.t;
}

let parse_raw raw_input =
  if Bytes.length raw_input > 16384 then
    make_error Input_too_large "$" "receipt input exceeds 16384 bytes"
  else
    let raw = Bytes.copy raw_input in
    if Bytes.length raw >= 3
       && Bytes.get raw 0 = '\xef' && Bytes.get raw 1 = '\xbb' && Bytes.get raw 2 = '\xbf' then
      make_error Byte_order_mark "$" "UTF-8 BOM is not allowed"
    else
      let* () = validate_utf8 raw in
      let* () = strict_lexical_scan raw in
      let json =
        try Ok (Yojson.Safe.from_string (Bytes.to_string raw))
        with Yojson.Json_error _ -> make_error Invalid_json "$" "invalid JSON"
      in
      let* json = json in
      let* fields =
        match json with
        | `Assoc fields -> Ok fields
        | _ -> make_error Non_object_root "$" "receipt root must be a JSON object"
      in
      let rec duplicates seen = function
        | [] -> Ok ()
        | (key, _) :: rest ->
            if List.mem key seen then
              let path = if List.mem key required_fields then field_path key else unknown_path key in
              make_error Duplicate_field path "duplicate receipt field"
            else duplicates (key :: seen) rest
      in
      let* () = duplicates [] fields in
      let* () =
        match List.find_opt (fun (key, _) -> not (List.mem key required_fields)) fields with
        | None -> Ok ()
        | Some (key, _) -> make_error Unknown_field (unknown_path key) "unknown receipt field"
      in
      let* () =
        match List.find_opt (fun key -> find_field fields key = None) required_fields with
        | None -> Ok ()
        | Some key -> make_error Missing_field (field_path key) "missing receipt field"
      in
      let type_error path message = make_error Wrong_type path message in
      let* schema =
        match find_field fields "schema" with Some (`String value) -> Ok value | _ -> type_error "$.schema" "schema must be a string"
      in
      let* format_version =
        match find_field fields "format_version" with
        | Some (`Int value) -> Ok (`Int value)
        | Some (`Intlit value) -> Ok (`Intlit value)
        | _ -> type_error "$.format_version" "format_version must be an integer"
      in
      let string_field key =
        match find_field fields key with
        | Some (`String value) -> Ok value
        | _ -> type_error (field_path key) "receipt field must be a string"
      in
      let* language_id = string_field "language_id" in
      let* language_version = string_field "language_version" in
      let* route_profile_id = string_field "route_profile_id" in
      let* cell_id = string_field "cell_id" in
      let* purpose = string_field "purpose" in
      let* operation = string_field "operation" in
      let* specialization =
        match find_field fields "specialization_id" with
        | Some `Null -> Ok None
        | Some (`String value) -> Ok (Some value)
        | _ -> type_error "$.specialization_id" "specialization_id must be null or a string"
      in
      let* route_profile_sha256 = string_field "route_profile_sha256" in
      let* () =
        if schema = "cabol.family.receipt-identity" then Ok ()
        else make_error Unsupported_format "$.schema" "unsupported receipt schema"
      in
      let* () =
        match format_version with
        | `Int 1 -> Ok ()
        | _ -> make_error Unsupported_format "$.format_version" "unsupported receipt format version"
      in
      let nominal parser path value code_message =
        match parser value with
        | Some parsed -> Ok parsed
        | None -> make_error Invalid_nominal path code_message
      in
      let* language_id = nominal Language_id.of_string "$.language_id" language_id "invalid language_id" in
      let* language_version = nominal Language_version.of_string "$.language_version" language_version "invalid language_version" in
      let* route_profile_id = nominal Route_profile_id.of_string "$.route_profile_id" route_profile_id "invalid route_profile_id" in
      let* cell_id = nominal Cell_id.of_string "$.cell_id" cell_id "invalid cell_id" in
      let* purpose = nominal Purpose.of_string "$.purpose" purpose "invalid purpose" in
      let* operation = nominal Operation.of_string "$.operation" operation "invalid operation" in
      let* specialization_id =
        match specialization with
        | None -> Ok None
        | Some value ->
            let* parsed = nominal Specialization_id.of_string "$.specialization_id" value "invalid specialization_id" in
            Ok (Some parsed)
      in
      let* route_profile_sha256 =
        match Sha256_hex.of_string route_profile_sha256 with
        | Some parsed -> Ok parsed
        | None -> make_error Invalid_sha256 "$.route_profile_sha256" "invalid route_profile_sha256"
      in
      let identity =
        { language_id; language_version; route_profile_id; cell_id; purpose; operation;
          specialization_id; route_profile_sha256 }
      in
      let normalized_specialization =
        match specialization_id with
        | None -> "none"
        | Some value -> "some:" ^ Specialization_id.to_string value
      in
      let fields_for_transcript =
        [ ("format_version", "1");
          ("language_id", Language_id.to_string language_id);
          ("language_version", Language_version.to_string language_version);
          ("route_profile_id", Route_profile_id.to_string route_profile_id);
          ("cell_id", Cell_id.to_string cell_id);
          ("purpose", Purpose.to_string purpose);
          ("operation", Operation.to_string operation);
          ("specialization", normalized_specialization);
          ("route_profile_sha256", Sha256_hex.to_string route_profile_sha256) ]
      in
      let append_u64 buffer value =
        let value = Int64.of_int (String.length value) in
        for index = 0 to 7 do
          let shift = 56 - (8 * index) in
          let byte = Int64.logand (Int64.shift_right_logical value shift) 0xffL in
          Buffer.add_char buffer (Char.chr (Int64.to_int byte))
        done
      in
      let transcript =
        let buffer = Buffer.create 512 in
        Buffer.add_string buffer "cabol.family.receipt-identity/v1\000";
        List.iter
          (fun (name, value) -> append_u64 buffer name; Buffer.add_string buffer name;
            append_u64 buffer value; Buffer.add_string buffer value)
          fields_for_transcript;
        Bytes.of_string (Buffer.contents buffer)
      in
      let raw_sha256 =
        Option.get (Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes raw))
      in
      let identity_sha256 =
        Option.get (Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes transcript))
      in
      Ok { raw; identity; raw_sha256; transcript; identity_sha256 }

module Receipt_r1 = struct
  type nonrec error = error
  type nonrec error_code = error_code
  let error_code = error_code
  let error_path = error_path
  let error_message = error_message
  module Parsed = struct
    type t = parsed
    let identity value = value.identity
    let raw_bytes value = Bytes.copy value.raw
    let raw_sha256 value = value.raw_sha256
    let identity_transcript value = Bytes.copy value.transcript
    let identity_sha256 value = value.identity_sha256
  end
  type accepted = { accepted_identity : identity; accepted_authority : authority; accepted_raw_sha256 : Sha256_hex.t; accepted_identity_sha256 : Sha256_hex.t }
  module Accepted = struct
    type t = accepted
    let identity value = value.accepted_identity
    let authority value = value.accepted_authority
    let raw_sha256 value = value.accepted_raw_sha256
    let identity_sha256 value = value.accepted_identity_sha256
  end
  let parse_raw = parse_raw
  let authorize parsed =
    match Route_authority.lookup parsed.identity.route_profile_id with
    | None -> make_error Unknown_accepted_profile "$.route_profile_id" "no accepted route profile"
    | Some authority ->
        if Identity.equal parsed.identity (Route_authority.identity authority) then
          Ok { accepted_identity = parsed.identity; accepted_authority = authority;
               accepted_raw_sha256 = parsed.raw_sha256;
               accepted_identity_sha256 = parsed.identity_sha256 }
        else make_error Accepted_profile_mismatch "$" "receipt identity does not match accepted profile"
  let parse_accepted raw =
    match parse_raw raw with
    | Error error -> Error error
    | Ok parsed -> authorize parsed
end
