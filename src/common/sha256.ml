let hex_string value = Digestif.SHA256.(to_hex (digest_string value))

let hex_bytes value = Digestif.SHA256.(to_hex (digest_bytes value))

(* ------------------------------------------------------------------ *)
(* Additional UPLC builtin digests (digestif 1.3).                     *)
(* ------------------------------------------------------------------ *)

(* Plutus blake2b_256 / blake2b_224 are BLAKE2b with a non-default digest
   length; digestif parameterizes BLAKE2B over digest_size. *)
module Blake2b_256 = Digestif.Make_BLAKE2B (struct let digest_size = 32 end)
module Blake2b_224 = Digestif.Make_BLAKE2B (struct let digest_size = 28 end)

let sha256_bytes value =
  Bytes.of_string Digestif.SHA256.(to_raw_string (digest_bytes value))

let sha3_256_bytes value =
  Bytes.of_string Digestif.SHA3_256.(to_raw_string (digest_bytes value))

let keccak_256_bytes value =
  Bytes.of_string Digestif.KECCAK_256.(to_raw_string (digest_bytes value))

let blake2b_256_bytes value =
  Bytes.of_string Blake2b_256.(to_raw_string (digest_bytes value))

let blake2b_224_bytes value =
  Bytes.of_string Blake2b_224.(to_raw_string (digest_bytes value))

let ripemd160_bytes value =
  Bytes.of_string Digestif.RMD160.(to_raw_string (digest_bytes value))
