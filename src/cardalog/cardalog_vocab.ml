(** CardaLog ledger vocabulary: builtin signatures for
    [:- use_module(cardano_plutus_v3).].

    Wave 3c-2 unlocks the Wave 3c-1 [Cardano_ir] surface in authentic
    Edinburgh/ISO Prolog: multi-purpose dispatch is expressed by several
    entry clauses (checked in [Cardalog_check]), while every other new
    primitive is a builtin signature here plus a lowering in
    [Cardalog_lower]. [tx_validity/2] binds the raw validity interval
    ([EValidTime]) so a contract can decode the finite endpoint and its
    closure instead of the effective-bound fences. *)

module IR = Cabol_backend.Cardano_ir

type barg =
  | B_tx
  | B_in
  | B_out of IR.ty
  | B_either of IR.ty
  | B_ownref
  | B_raw
  | B_pattern

type builtin = { b_args : barg list; b_semidet : bool; b_generator : bool }

let bi ?(semidet = false) ?(generator = false) args =
  Some { b_args = args; b_semidet = semidet; b_generator = generator }

let builtin name arity =
  match (name, arity) with
  | "tx_signed_by", 2 -> bi ~semidet:true [ B_tx; B_in ]
  | ( ( "validity_ends_before" | "validity_ends_at_or_before"
      | "validity_starts_at_or_after" | "validity_starts_after" ),
      2 ) ->
      bi ~semidet:true [ B_tx; B_in ]
  | "tx_validity", 2 -> bi [ B_tx; B_either IR.TOpaqueData ]
  | "out_lovelace", 2 -> bi [ B_in; B_either IR.TInt ]
  | "out_asset", 4 -> bi [ B_in; B_in; B_in; B_either IR.TInt ]
  | "out_pkh", 2 -> bi [ B_in; B_either IR.THash28 ]
  | "out_script_hash", 2 -> bi [ B_in; B_either IR.THash28 ]
  | "out_inline_datum", 2 -> bi [ B_in; B_out IR.TOpaqueData ]
  | "out_address", 2 -> bi [ B_in; B_out IR.TOpaqueData ]
  | "out_has_inline_datum", 1 -> bi ~semidet:true [ B_in ]
  | "own_script_hash", 3 -> bi [ B_tx; B_ownref; B_either IR.THash28 ]
  | "decode_data", 2 -> bi [ B_raw; B_pattern ]
  | "tx_output", 3 ->
      bi ~generator:true [ B_tx; B_either IR.TInt; B_either IR.TOpaqueData ]
  | "tx_signer", 3 ->
      bi ~generator:true [ B_tx; B_either IR.TInt; B_either IR.TBytes ]
  | "tx_withdrawal", 4 ->
      bi ~generator:true
        [ B_tx; B_either IR.TInt; B_either IR.TOpaqueData; B_either IR.TInt ]
  | "tx_input", 4 ->
      bi ~generator:true
        [ B_tx; B_either IR.TInt; B_either IR.THash32; B_either IR.TInt ]
  | "tx_input", 3 ->
      bi ~generator:true [ B_tx; B_either IR.TInt; B_either IR.TOpaqueData ]
  | "tx_ref_input", 3 ->
      bi ~generator:true [ B_tx; B_either IR.TInt; B_either IR.TOpaqueData ]
  | "tx_mint", 5 ->
      bi ~generator:true
        [ B_tx; B_either IR.TInt; B_either IR.THash28; B_either IR.TAssetName;
          B_either IR.TInt ]
  | "in_out_ref", 2 -> bi [ B_in; B_either IR.TOpaqueData ]
  | "in_out_ref_txid", 2 -> bi [ B_in; B_either IR.THash32 ]
  | "in_out_ref_idx", 2 -> bi [ B_in; B_either IR.TInt ]
  | "in_output", 2 -> bi [ B_in; B_either IR.TOpaqueData ]
  | "tx_fee", 2 -> bi [ B_tx; B_either IR.TInt ]
  | "tx_id", 2 -> bi [ B_tx; B_either IR.THash32 ]
  | "tx_withdrawal_of", 3 -> bi [ B_tx; B_in; B_either IR.TInt ]
  | "tx_mint_qty", 4 -> bi [ B_tx; B_in; B_in; B_either IR.TInt ]
  | "certifying_cert", 2 -> bi [ B_tx; B_either IR.TOpaqueData ]
  | "proposing_proc", 2 -> bi [ B_tx; B_either IR.TOpaqueData ]
  | "sha2_256", 2 -> bi [ B_in; B_either IR.TBytes ]
  | "sha3_256", 2 -> bi [ B_in; B_either IR.TBytes ]
  | "blake2b_256", 2 -> bi [ B_in; B_either IR.TBytes ]
  | "blake2b_224", 2 -> bi [ B_in; B_either IR.TBytes ]
  | "keccak_256", 2 -> bi [ B_in; B_either IR.TBytes ]
  | "verify_ed25519", 3 -> bi ~semidet:true [ B_in; B_in; B_in ]
  | "verify_ecdsa_secp256k1", 3 -> bi ~semidet:true [ B_in; B_in; B_in ]
  | "verify_schnorr_secp256k1", 3 -> bi ~semidet:true [ B_in; B_in; B_in ]
  | "slice_bytes", 4 -> bi [ B_in; B_in; B_in; B_either IR.TBytes ]
  | "append_bytes", 3 -> bi [ B_in; B_in; B_either IR.TBytes ]
  | "cons_byte", 3 -> bi [ B_in; B_in; B_either IR.TBytes ]
  | "index_byte", 3 -> bi [ B_in; B_in; B_either IR.TInt ]
  | "byte_length", 2 -> bi [ B_in; B_either IR.TInt ]
  | "complement_bytes", 2 -> bi [ B_in; B_either IR.TBytes ]
  | "bit_and_bytes", 3 -> bi [ B_in; B_in; B_either IR.TBytes ]
  | "bit_or_bytes", 3 -> bi [ B_in; B_in; B_either IR.TBytes ]
  | "bit_xor_bytes", 3 -> bi [ B_in; B_in; B_either IR.TBytes ]
  | "serialise_data", 2 -> bi [ B_in; B_either IR.TBytes ]
  | "map_lookup", 3 -> bi [ B_in; B_in; B_pattern ]
  | "length", 2 -> bi [ B_in; B_either IR.TInt ]
  | "member", 2 -> bi ~semidet:true [ B_in; B_in ]
  | _ -> None
