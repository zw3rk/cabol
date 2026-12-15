(** Thin OCaml wrapper over [secp256k1_stubs.c] — see the [.mli]. *)

external ecdsa_verify_code : bytes -> bytes -> bytes -> int
  = "caml_secp256k1_ecdsa_verify"

external schnorr_verify_code : bytes -> bytes -> bytes -> int
  = "caml_secp256k1_schnorr_verify"

type status = Valid | Invalid | Invalid_pubkey | Invalid_signature

let status_of_code = function
  | 0 -> Valid
  | 1 -> Invalid
  | 2 -> Invalid_pubkey
  | 3 -> Invalid_signature
  | _ -> Invalid_signature

let ecdsa_verify ~pk ~msg ~signature =
  status_of_code (ecdsa_verify_code pk msg signature)

let schnorr_verify ~pk ~msg ~signature =
  status_of_code (schnorr_verify_code pk msg signature)
