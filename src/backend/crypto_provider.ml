(** Native crypto provider — see [crypto_provider.mli] for the seam
    contract. This is the exact wiring [Eval_reference] used before
    the provider refactor: [Cabol_common.Sha256] (digestif) hashes,
    [Hacl_star] Ed25519, [Secp256k1_verify] over libsecp256k1, and
    [Bls12_381] (blst) at compressed-bytes level. *)

(* Types mirror [crypto_provider.mli] (this library compiles
   implementations with [-intf-suffix .ml], so the implementation
   carries its own type definitions, as [Secp256k1_verify] does). *)
type verify_status =
  | Valid
  | Invalid
  | Invalid_pubkey
  | Invalid_signature

type bls_error = Invalid_encoding | Library_failure | Zero_ml_result

type t = {
  sha2_256 : bytes -> bytes;
  sha3_256 : bytes -> bytes;
  blake2b_256 : bytes -> bytes;
  blake2b_224 : bytes -> bytes;
  keccak_256 : bytes -> bytes;
  ripemd_160 : bytes -> bytes;
  verify_ed25519 : pk:bytes -> msg:bytes -> signature:bytes -> bool;
  verify_ecdsa_secp256k1 : pk:bytes -> msg:bytes -> signature:bytes -> verify_status;
  verify_schnorr_secp256k1 : pk:bytes -> msg:bytes -> signature:bytes -> verify_status;
  bls_g1_add : bytes -> bytes -> (bytes, bls_error) result;
  bls_g1_neg : bytes -> (bytes, bls_error) result;
  bls_g1_scalar_mul : Z.t -> bytes -> (bytes, bls_error) result;
  bls_g1_equal : bytes -> bytes -> (bool, bls_error) result;
  bls_g1_canonical : bytes -> (bytes, bls_error) result;
  bls_g1_hash_to_group : bytes -> bytes -> (bytes, bls_error) result;
  bls_g2_add : bytes -> bytes -> (bytes, bls_error) result;
  bls_g2_neg : bytes -> (bytes, bls_error) result;
  bls_g2_scalar_mul : Z.t -> bytes -> (bytes, bls_error) result;
  bls_g2_equal : bytes -> bytes -> (bool, bls_error) result;
  bls_g2_canonical : bytes -> (bytes, bls_error) result;
  bls_g2_hash_to_group : bytes -> bytes -> (bytes, bls_error) result;
  bls_miller_loop : bytes -> bytes -> (bytes, bls_error) result;
  bls_mul_ml_result : bytes -> bytes -> (bytes, bls_error) result;
  bls_final_verify : bytes -> bytes -> (bool, bls_error) result;
}

let bls_r =
  Z.of_string
    "52435875175126190479447740508185965837690552500527637822603658699938581184513"

let scalar_to_be32 z =
  let v = Z.erem z bls_r in
  let out = Bytes.make 32 '\x00' in
  let acc = ref v in
  for i = 31 downto 0 do
    Bytes.set out i (Char.chr (Z.to_int (Z.logand !acc (Z.of_int 0xff))));
    acc := Z.shift_right !acc 8
  done;
  out

let status_of_secp : Secp256k1_verify.status -> verify_status = function
  | Secp256k1_verify.Valid -> Valid
  | Secp256k1_verify.Invalid -> Invalid
  | Secp256k1_verify.Invalid_pubkey -> Invalid_pubkey
  | Secp256k1_verify.Invalid_signature -> Invalid_signature

(* G1 at compressed-bytes level. Decode failures (bad encoding,
   off-curve, wrong subgroup) are [Invalid_encoding]; library
   exceptions are [Library_failure]. Canonical compressed output is
   the identity on valid inputs, matching compress/uncompress. *)
let g1_decode_result b =
  try
    match Bls12_381.G1.of_compressed_bytes_opt b with
    | Some p -> Ok p
    | None -> Error Invalid_encoding
  with _ -> Error Library_failure

let g2_decode_result b =
  try
    match Bls12_381.G2.of_compressed_bytes_opt b with
    | Some p -> Ok p
    | None -> Error Invalid_encoding
  with _ -> Error Library_failure

let fq12_decode_result b =
  try
    match Bls12_381.Fq12.of_bytes_opt b with
    | Some p -> Ok p
    | None -> Error Invalid_encoding
  with _ -> Error Library_failure

let try_encode f p =
  try Ok (f p) with _ -> Error Library_failure

let bind2 r1 r2 f =
  match r1 with
  | Error e -> Error e
  | Ok a -> (match r2 with Error e -> Error e | Ok b -> f a b)

let native : t =
  {
    sha2_256 = Cabol_common.Sha256.sha256_bytes;
    sha3_256 = Cabol_common.Sha256.sha3_256_bytes;
    blake2b_256 = Cabol_common.Sha256.blake2b_256_bytes;
    blake2b_224 = Cabol_common.Sha256.blake2b_224_bytes;
    keccak_256 = Cabol_common.Sha256.keccak_256_bytes;
    ripemd_160 = Cabol_common.Sha256.ripemd160_bytes;
    verify_ed25519 =
      (fun ~pk ~msg ~signature ->
        Hacl_star.Hacl.Ed25519.verify ~pk ~msg ~signature);
    verify_ecdsa_secp256k1 =
      (fun ~pk ~msg ~signature ->
        status_of_secp (Secp256k1_verify.ecdsa_verify ~pk ~msg ~signature));
    verify_schnorr_secp256k1 =
      (fun ~pk ~msg ~signature ->
        status_of_secp (Secp256k1_verify.schnorr_verify ~pk ~msg ~signature));
    bls_g1_add =
      (fun a b ->
        bind2 (g1_decode_result a) (g1_decode_result b) (fun x y ->
            try_encode Bls12_381.G1.to_compressed_bytes
              (Bls12_381.G1.add x y)));
    bls_g1_neg =
      (fun a ->
        match g1_decode_result a with
        | Error e -> Error e
        | Ok x ->
            try_encode Bls12_381.G1.to_compressed_bytes
              (Bls12_381.G1.negate x));
    bls_g1_scalar_mul =
      (fun n a ->
        match g1_decode_result a with
        | Error e -> Error e
        | Ok x ->
            try_encode Bls12_381.G1.to_compressed_bytes
              (Bls12_381.G1.mul x (Bls12_381.Fr.of_z n)));
    bls_g1_equal =
      (fun a b ->
        bind2 (g1_decode_result a) (g1_decode_result b) (fun x y ->
            try Ok (Bls12_381.G1.eq x y) with _ -> Error Library_failure));
    bls_g1_canonical =
      (fun a ->
        match g1_decode_result a with
        | Error e -> Error e
        | Ok x -> try_encode Bls12_381.G1.to_compressed_bytes x);
    bls_g1_hash_to_group =
      (fun msg dst ->
        try_encode Bls12_381.G1.to_compressed_bytes
          (Bls12_381.G1.hash_to_curve msg dst));
    bls_g2_add =
      (fun a b ->
        bind2 (g2_decode_result a) (g2_decode_result b) (fun x y ->
            try_encode Bls12_381.G2.to_compressed_bytes
              (Bls12_381.G2.add x y)));
    bls_g2_neg =
      (fun a ->
        match g2_decode_result a with
        | Error e -> Error e
        | Ok x ->
            try_encode Bls12_381.G2.to_compressed_bytes
              (Bls12_381.G2.negate x));
    bls_g2_scalar_mul =
      (fun n a ->
        match g2_decode_result a with
        | Error e -> Error e
        | Ok x ->
            try_encode Bls12_381.G2.to_compressed_bytes
              (Bls12_381.G2.mul x (Bls12_381.Fr.of_z n)));
    bls_g2_equal =
      (fun a b ->
        bind2 (g2_decode_result a) (g2_decode_result b) (fun x y ->
            try Ok (Bls12_381.G2.eq x y) with _ -> Error Library_failure));
    bls_g2_canonical =
      (fun a ->
        match g2_decode_result a with
        | Error e -> Error e
        | Ok x -> try_encode Bls12_381.G2.to_compressed_bytes x);
    bls_g2_hash_to_group =
      (fun msg dst ->
        try_encode Bls12_381.G2.to_compressed_bytes
          (Bls12_381.G2.hash_to_curve msg dst));
    bls_miller_loop =
      (fun a b ->
        (* millerLoop validates encodings (uncompress) but, following
           the historical [miller_loop_simple] call, does not require
           subgroup membership beyond what decoding enforces; our
           decode does enforce it as [of_compressed_bytes_opt] does.
           Points reaching here were produced by validated builtins,
           so the distinction is unobservable in [Eval_reference]. *)
        bind2 (g1_decode_result a) (g2_decode_result b) (fun x y ->
            try_encode Bls12_381.Fq12.to_bytes
              (Bls12_381.Pairing.miller_loop_simple x y)));
    bls_mul_ml_result =
      (fun a b ->
        bind2 (fq12_decode_result a) (fq12_decode_result b) (fun x y ->
            try_encode Bls12_381.Fq12.to_bytes (Bls12_381.Fq12.mul x y)));
    bls_final_verify =
      (fun a b ->
        bind2 (fq12_decode_result a) (fq12_decode_result b) (fun x y ->
            try
              match
                ( Bls12_381.Pairing.final_exponentiation_opt x,
                  Bls12_381.Pairing.final_exponentiation_opt y )
              with
              | Some gx, Some gy -> Ok (Bls12_381.GT.eq gx gy)
              | _ -> Error Zero_ml_result
            with _ -> Error Library_failure));
  }

let current_provider = ref native

let current () = !current_provider

let install t = current_provider := t
