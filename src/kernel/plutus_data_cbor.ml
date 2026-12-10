module Data = Cabol_uplc.Uplc_ast

type error = { offset : int; message : string }

type head = {
  major : int;
  additional : int;
  argument : Z.t option;
  next : int;
}

let ( let* ) = Result.bind
let max_depth = 512

let fail offset message = Error { offset; message }

let error_to_string error =
  Printf.sprintf "Plutus Data CBOR byte %d: %s" error.offset error.message

let byte raw offset = Char.code (Bytes.get raw offset)

let read_uint raw ~offset ~width =
  let limit = Bytes.length raw in
  if width < 0 || offset > limit - width then
    fail offset "truncated CBOR argument"
  else
    let rec loop cursor remaining value =
      if remaining = 0 then Ok (value, cursor)
      else
        let value =
          Z.logor (Z.shift_left value 8) (Z.of_int (byte raw cursor))
        in
        loop (cursor + 1) (remaining - 1) value
    in
    loop offset width Z.zero

let read_head raw offset =
  if offset >= Bytes.length raw then fail offset "unexpected end of input"
  else
    let initial = byte raw offset in
    let major = initial lsr 5 in
    let additional = initial land 0x1f in
    let finish argument next = Ok { major; additional; argument; next } in
    if additional < 24 then
      finish (Some (Z.of_int additional)) (offset + 1)
    else
      match additional with
      | 24 | 25 | 26 | 27 ->
          let width = 1 lsl (additional - 24) in
          let* argument, next = read_uint raw ~offset:(offset + 1) ~width in
          finish (Some argument) next
      | 31 -> finish None (offset + 1)
      | _ -> fail offset "reserved CBOR additional-information value"

let length_of_argument ~offset = function
  | None -> fail offset "indefinite length is not valid here"
  | Some value when Z.sign value < 0 -> fail offset "negative CBOR length"
  | Some value when Z.gt value (Z.of_int max_int) ->
      fail offset "CBOR length exceeds the host integer domain"
  | Some value -> Ok (Z.to_int value)

let bytes_range raw ~offset ~length =
  if length < 0 || offset > Bytes.length raw - length then
    fail offset "truncated CBOR byte string"
  else Ok (Bytes.sub raw offset length, offset + length)

let z_of_big_endian bytes =
  let rec loop index value =
    if index = Bytes.length bytes then value
    else
      loop (index + 1)
        (Z.logor (Z.shift_left value 8) (Z.of_int (byte bytes index)))
  in
  loop 0 Z.zero

let rec parse_data raw ~depth offset =
  if depth > max_depth then fail offset "maximum CBOR nesting depth exceeded"
  else
    let start = offset in
    let* header = read_head raw offset in
    match (header.major, header.argument) with
    | 0, Some value -> Ok (Data.I value, header.next)
    | 0, None -> fail start "indefinite unsigned integer"
    | 1, Some value -> Ok (Data.I Z.(neg (succ value)), header.next)
    | 1, None -> fail start "indefinite negative integer"
    | 2, _ ->
        let* bytes, next = parse_byte_string raw ~depth header start in
        Ok (Data.B bytes, next)
    | 3, _ -> fail start "CBOR text is not Plutus Data"
    | 4, _ ->
        let* values, next = parse_array raw ~depth:(depth + 1) header start in
        Ok (Data.DataList values, next)
    | 5, _ ->
        let* entries, next = parse_map raw ~depth:(depth + 1) header start in
        Ok (Data.Map entries, next)
    | 6, Some tag -> parse_tag raw ~depth header start tag
    | 6, None -> fail start "indefinite CBOR tag"
    | 7, _ -> fail start "CBOR simple/float value is not Plutus Data"
    | _ -> fail start "unsupported CBOR major type"

and parse_byte_string raw ~depth header start =
  match header.argument with
  | Some _ ->
      let* length = length_of_argument ~offset:start header.argument in
      bytes_range raw ~offset:header.next ~length
  | None ->
      if depth > max_depth then fail start "maximum CBOR nesting depth exceeded"
      else
        let rec chunks cursor total reversed =
          if cursor >= Bytes.length raw then
            fail cursor "unterminated indefinite byte string"
          else if byte raw cursor = 0xff then
            Ok (Bytes.concat Bytes.empty (List.rev reversed), cursor + 1)
          else
            let chunk_start = cursor in
            let* chunk_header = read_head raw cursor in
            if chunk_header.major <> 2 || Option.is_none chunk_header.argument
            then
              fail chunk_start
                "indefinite byte string requires definite byte-string chunks"
            else
              let* length =
                length_of_argument ~offset:chunk_start chunk_header.argument
              in
              if total > max_int - length then
                fail chunk_start "byte-string length exceeds the host domain"
              else
                let* chunk, next =
                  bytes_range raw ~offset:chunk_header.next ~length
                in
                chunks next (total + length) (chunk :: reversed)
        in
        chunks header.next 0 []

and parse_array raw ~depth header start =
  let rec definite remaining cursor reversed =
    if remaining = 0 then Ok (List.rev reversed, cursor)
    else
      let* value, next = parse_data raw ~depth cursor in
      definite (remaining - 1) next (value :: reversed)
  in
  let rec indefinite cursor reversed =
    if cursor >= Bytes.length raw then
      fail cursor "unterminated indefinite array"
    else if byte raw cursor = 0xff then Ok (List.rev reversed, cursor + 1)
    else
      let* value, next = parse_data raw ~depth cursor in
      indefinite next (value :: reversed)
  in
  match header.argument with
  | None -> indefinite header.next []
  | Some _ ->
      let* length = length_of_argument ~offset:start header.argument in
      definite length header.next []

and parse_map raw ~depth header start =
  let entry cursor =
    let* key, after_key = parse_data raw ~depth cursor in
    if after_key < Bytes.length raw && byte raw after_key = 0xff then
      fail after_key "map break occurred where a value was required"
    else
      let* value, after_value = parse_data raw ~depth after_key in
      Ok ((key, value), after_value)
  in
  let rec definite remaining cursor reversed =
    if remaining = 0 then Ok (List.rev reversed, cursor)
    else
      let* pair, next = entry cursor in
      definite (remaining - 1) next (pair :: reversed)
  in
  let rec indefinite cursor reversed =
    if cursor >= Bytes.length raw then fail cursor "unterminated indefinite map"
    else if byte raw cursor = 0xff then Ok (List.rev reversed, cursor + 1)
    else
      let* pair, next = entry cursor in
      indefinite next (pair :: reversed)
  in
  match header.argument with
  | None -> indefinite header.next []
  | Some _ ->
      let* length = length_of_argument ~offset:start header.argument in
      definite length header.next []

and parse_tag raw ~depth header start tag =
  let* payload, next = parse_data raw ~depth:(depth + 1) header.next in
  let constructor (index : Z.t) fields =
    Ok ((Data.Constr (index, fields) : Data.data), next)
  in
  if Z.geq tag (Z.of_int 121) && Z.leq tag (Z.of_int 127) then
    match payload with
    | Data.DataList fields -> constructor Z.(tag - of_int 121) fields
    | _ -> fail header.next "constructor tag payload must be an array"
  else if Z.geq tag (Z.of_int 1280) && Z.leq tag (Z.of_int 1400) then
    match payload with
    | Data.DataList fields -> constructor Z.(tag - of_int 1280 + of_int 7) fields
    | _ -> fail header.next "constructor tag payload must be an array"
  else if Z.equal tag (Z.of_int 102) then
    match payload with
    | Data.DataList [ Data.I index; Data.DataList fields ] when Z.sign index >= 0
      -> constructor index fields
    | _ ->
        fail header.next
          "constructor tag 102 requires [non-negative integer, fields array]"
  else if Z.equal tag (Z.of_int 2) || Z.equal tag (Z.of_int 3) then
    match payload with
    | Data.B magnitude ->
        let value = z_of_big_endian magnitude in
        if Z.equal tag (Z.of_int 2) then Ok (Data.I value, next)
        else Ok (Data.I Z.(neg (succ value)), next)
    | _ -> fail header.next "bignum tag payload must be a byte string"
  else fail start (Printf.sprintf "unsupported CBOR tag %s" (Z.to_string tag))

let decode raw =
  let* value, next = parse_data raw ~depth:0 0 in
  if next = Bytes.length raw then Ok value
  else fail next "trailing bytes after Plutus Data"

let hex_nibble = function
  | '0' .. '9' as value -> Ok (Char.code value - Char.code '0')
  | 'a' .. 'f' as value -> Ok (10 + Char.code value - Char.code 'a')
  | 'A' .. 'F' as value -> Ok (10 + Char.code value - Char.code 'A')
  | _ -> Error ()

let bytes_of_hex source =
  let compact = Buffer.create (String.length source) in
  String.iter
    (function
      | ' ' | '\t' | '\r' | '\n' -> ()
      | character -> Buffer.add_char compact character)
    source;
  let hex = Buffer.contents compact in
  let length = String.length hex in
  if length mod 2 <> 0 then
    fail (length / 2) "hex input ends with an incomplete byte"
  else
    let bytes = Bytes.create (length / 2) in
    let rec loop index =
      if index = length then Ok bytes
      else
        match (hex_nibble hex.[index], hex_nibble hex.[index + 1]) with
        | Ok high, Ok low ->
            Bytes.set bytes (index / 2) (Char.chr ((high lsl 4) lor low));
            loop (index + 2)
        | _ -> fail (index / 2) "invalid hexadecimal digit"
    in
    loop 0

let decode_hex source =
  let* raw = bytes_of_hex source in
  decode raw
