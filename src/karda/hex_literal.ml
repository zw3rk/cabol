(** Exact 56/64-hex source literals → 28/32 bytes on the approved Karda
    canonical paths:

    - FC03 authorized array members in {!Fc03_residual} extraction
    - Family-policy / vector authorized signer lists (shared_signer, FC02, N-of-M)
    - Vector PAID-TO and family paid payment credentials
    - FC04 Family_policy authority TxId literal
    - Input-axis authority TxId literal fused by {!Array_live}

    Teaching labels (["alice"], ["a1"], ["auth-tx"], …) stay unchanged.
    Wrong-width refusals apply only to near-digest hex-alphabet lengths on
    those paths — never to unrelated family/vector policies. *)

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

(** Near-digest widths only: botched 56-hex attempts, not short teaching
    tokens such as ["a1"] / ["deadbeef"]. *)
let keyhash_near_width len = len >= 54 && len <= 58 && len <> 56

(** Near-digest widths only: botched 64-hex attempts, not ["auth-tx"]. *)
let txid_near_width len = len >= 62 && len <= 66 && len <> 64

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
  else if is_hex_alphabet value && keyhash_near_width len then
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
  else if is_hex_alphabet value && txid_near_width len then
    error "KARD-E2502" span
      (Printf.sprintf
         "quoted authority TxId must be exactly 64 hexadecimal characters \
          (32 bytes), got %d characters"
         len)
  else Ok value
