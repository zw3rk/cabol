open Lamada_ast

let lovelace_max = Lamada_ast.lovelace_max
let lovelace_range = (Z.zero, lovelace_max)
let bps_range = (Z.zero, Z.of_string "10000")

let scalar_ty = function
  | "int" | "integer" -> Some TInt
  | "bool" | "boolean" -> Some TBool
  | "bytes" | "byte-string" | "bytestring" -> Some TBytes
  | "pkh" | "pub-key-hash" | "payment-key-hash" -> Some (THash28_nom "pkh")
  | "policy-id" | "policy" -> Some (THash28_nom "policy-id")
  | "script-hash" -> Some (THash28_nom "script-hash")
  | "hash32" | "tx-id" -> Some THash32
  | "asset-name" -> Some TAssetName
  | "posix-time" | "posix" -> Some TPosix
  | "lovelace" -> Some TLovelace
  | "basis-points" -> Some TBps
  | "data" | "opaque-data" -> Some TOpaque
  | "unit" -> Some TUnit
  | "bls-g1" -> Some TBls_g1
  | "bls-g2" -> Some TBls_g2
  | "bls-ml-result" -> Some TBls_ml
  | _ -> None

let ty_names =
  [
    "int"; "bool"; "bytes"; "pkh"; "policy-id"; "script-hash"; "hash32";
    "asset-name"; "posix-time"; "lovelace"; "basis-points"; "data"; "unit";
    "bls-g1"; "bls-g2"; "bls-ml-result";
  ]

let combinators =
  [
    "foldl"; "fold-range"; "fold-mint"; "fold-outputs"; "find-unique";
    "any?"; "every?"; "filter";
  ]

let ledger_atoms =
  [
    "tx/signatories"; "tx/inputs"; "tx/ref-inputs"; "tx/outputs"; "tx/mint";
    "tx/withdrawals"; "tx/certs"; "tx/votes"; "tx/proposals"; "tx/redeemers";
    "tx/datums"; "tx/fee"; "tx/id"; "tx/validity-range";
  ]

let conversions =
  [
    "lovelace->int"; "int->lovelace"; "bps->int"; "int->bps"; "basis-points->int";
    "int->basis-points"; "posix->int"; "int->posix"; "posix-time->int";
    "int->posix-time"; "pkh->bytes"; "bytes->pkh"; "policy-id->bytes";
    "bytes->policy-id"; "policy->bytes"; "bytes->policy"; "script-hash->bytes";
    "bytes->script-hash"; "asset-name->bytes"; "bytes->asset-name";
    "hash32->bytes"; "bytes->hash32";
  ]

let builtin_names =
  combinators @ ledger_atoms @ conversions
  @ [
      "signed-by?"; "paid-to"; "paid-to-script";
      "starts-after?"; "starts-at-or-after?"; "ends-before?";
      "ends-strictly-before?"; "ends-at-or-before?";
      "own-policy"; "own-script-hash"; "own-tx-out-ref";
      "require!"; "error";
      "+"; "-"; "*"; "quotient"; "remainder"; "modulo"; "floor-quotient";
      "="; "/="; "<"; "<="; ">"; ">=";
      "bytes=?"; "bytes-length"; "append-bytes"; "slice-bytes";
      "blake2b-256"; "sha2-256"; "sha2-224"; "sha3-256"; "keccak-256";
      "ripemd160"; "verify-ed25519";
      "bls-g1-add"; "bls-g1-equal"; "bls-g1-scalar-mul"; "bls-g1-hash-to-group";
      "bls-g1-neg"; "bls-g1-compress"; "bls-g1-uncompress";
      "bls-g2-add"; "bls-g2-equal"; "bls-g2-scalar-mul"; "bls-g2-hash-to-group";
      "bls-g2-neg"; "bls-g2-compress"; "bls-g2-uncompress";
      "bls-miller-loop"; "bls-mul-ml-result"; "bls-final-verify";
      "mint-qty"; "value-qty"; "value-lovelace";
      "mint-entry-policy"; "mint-entry-token"; "mint-entry-quantity";
      "tx-out-lovelace"; "tx-out-pays-pkh?"; "tx-out-pays-script?";
      "tx-out-payment-pkh"; "tx-out-script-hash"; "tx-out-has-inline-datum?";
      "tx-out-inline-datum"; "tx-out-datum-hash"; "tx-out-value";
      "length"; "first"; "list-ref"; "cons"; "nil?";
      "encode-utf8"; "decode-utf8"; "serialise-data";
      "data-kind"; "unconstr-tag"; "unconstr-fields"; "uninate";
      "unidata"; "unbdata"; "listdata"; "mapdata"; "idata"; "bdata";
    ]

let is_builtin_name n = List.mem n builtin_names
