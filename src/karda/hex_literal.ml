(** Exact 56/64-hex source literals → 28/32 bytes on the public Karda route.

    Reuses the shared Residual_line_dsl normalizers. Teaching labels (short
    non-hex-width strings such as ["alice"] / ["a1"] / ["auth-tx"]) stay
    unchanged. A hex-alphabet string whose width is wrong for a keyhash or
    TxId is refused located — that is the family wrong-width regression —
    without turning ordinary teaching tokens into errors. *)

module S = Syntax
module T = Typed
module Dsl = Cabol_backend.Residual_line_dsl

let is_hex_alphabet value =
  String.length value > 0
  && String.for_all
       (function
         | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true
         | _ -> false)
       value

(** Lengths at or above this look like botched digests, not teaching names. *)
let keyhash_wrong_width_floor = 8
let txid_wrong_width_floor = 16

let error code span message = Error { T.code; span; message }

let decode_payment_key_hash ~(span : S.span) (value : string) :
    (string, T.error) result =
  let len = String.length value in
  if len = 56 then
    match Dsl.normalize_source_keyhash ~line:span.start_pos.line value with
    | Ok decoded when String.length decoded = 28 -> Ok decoded
    | Error (msg, _) -> error "KARD-E2501" span msg
    | Ok _ ->
        error "KARD-E2501" span
          (Printf.sprintf
             "quoted payment key hash must be exactly 56 hexadecimal \
              characters (28 bytes), got %d characters"
             len)
  else if is_hex_alphabet value && len >= keyhash_wrong_width_floor then
    error "KARD-E2501" span
      (Printf.sprintf
         "quoted payment key hash must be exactly 56 hexadecimal characters \
          (28 bytes), got %d characters"
         len)
  else Ok value

let decode_txid ~(span : S.span) (value : string) : (string, T.error) result =
  let len = String.length value in
  if len = 64 then
    match Dsl.normalize_source_txid ~line:span.start_pos.line value with
    | Ok decoded when String.length decoded = 32 -> Ok decoded
    | Error (msg, _) -> error "KARD-E2502" span msg
    | Ok _ ->
        error "KARD-E2502" span
          (Printf.sprintf
             "quoted authority TxId must be exactly 64 hexadecimal characters \
              (32 bytes), got %d characters"
             len)
  else if is_hex_alphabet value && len >= txid_wrong_width_floor then
    error "KARD-E2502" span
      (Printf.sprintf
         "quoted authority TxId must be exactly 64 hexadecimal characters \
          (32 bytes), got %d characters"
         len)
  else Ok value

let decode_payment_key_hash_list ~(span : S.span) (values : string list) :
    (string list, T.error) result =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | value :: rest -> (
        match decode_payment_key_hash ~span value with
        | Error _ as e -> e
        | Ok decoded -> go (decoded :: acc) rest)
  in
  go [] values
