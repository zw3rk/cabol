(** CardaLog ledger vocabulary: builtin signatures for
    [:- use_module(cardano_plutus_v3).].

    Wave 3c-2 unlocks the Wave 3c-1 [Cardano_ir] surface in authentic
    Edinburgh/ISO Prolog: multi-purpose dispatch is expressed by several
    entry clauses (checked in [Cardalog_check]), while every other new
    primitive is a builtin signature here plus a lowering in
    [Cardalog_lower]. [tx_validity/2] binds the raw validity interval
    ([EValidTime]) so a contract can decode the finite endpoint and its
    closure instead of the effective-bound fences.

    Wave 3d-3 exposes the Phase 3d-1 [Cardano_ir] unlocks: TxInfo
    datum/redeemer lookups, datum-hash and raw-Value views, cert/vote/
    proposal/mint projections, governance ScriptInfo payloads
    (voter, reward credential, cert/proposal indices), map keys/entries,
    Int<->Bytes and bitwise builtins, [Ripemd_160], [ExpModInteger],
    generic [BuiltinData] constructors/destructors with statically bounded
    structural folds over list/data and map entries, and the full
    BLS12-381 suite. Option positions ([tx_datum_by_hash/3],
    [tx_redeemer_lookup/3]) take [just(Datum)]/[nothing], matching the
    entry-head datum convention. *)

module IR = Cabol_backend.Cardano_ir

type barg =
  | B_tx
  | B_in
  | B_out of IR.ty
  | B_either of IR.ty
  | B_ownref
  | B_raw
  | B_pattern
  | B_optdata
      (** An option-of-opaque-Data position: [just(Pattern)] matches the
          [Some] payload against [Pattern] (whose type is [TOpaqueData];
          use [decode_data/2] for a further typed destructuring),
          [nothing] requires [None], and a bare variable binds the whole
          option value. *)

type builtin = { b_args : barg list; b_semidet : bool; b_generator : bool }

let bi ?(semidet = false) ?(generator = false) args =
  Some { b_args = args; b_semidet = semidet; b_generator = generator }

(** The raw multi-asset Value map: policy bytes to token bytes to quantity. *)
let value_map_ty =
  IR.TMap
    { key = IR.TBytes;
      value = IR.TMap { key = IR.TBytes; value = IR.TInt } }

(** [TxInfo] field 12: voter Data to the governance-action map Data. *)
let gov_votes_ty =
  IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData }

(** The per-voter governance-action map named by [tx_vote/4]. *)
let gov_votes_inner_ty = IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData }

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
  | "own_out_ref", 3 -> bi [ B_tx; B_ownref; B_either IR.TOpaqueData ]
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
  (* Wave 3d-3: TxInfo maps, datum hash and raw-Value views, governance. *)
  | "tx_datum_by_hash", 3 -> bi [ B_tx; B_in; B_optdata ]
  | "out_datum_hash", 2 -> bi [ B_in; B_either IR.THash32 ]
  | "out_value_data", 2 -> bi [ B_in; B_either value_map_ty ]
  | "tx_redeemer_lookup", 3 -> bi [ B_tx; B_in; B_optdata ]
  | "tx_certs", 2 -> bi [ B_tx; B_either (IR.TList IR.TOpaqueData) ]
  | "tx_votes", 2 -> bi [ B_tx; B_either gov_votes_ty ]
  | "tx_proposals", 2 -> bi [ B_tx; B_either (IR.TList IR.TOpaqueData) ]
  | "tx_mint_data", 2 -> bi [ B_tx; B_either value_map_ty ]
  | "voting_voter", 2 -> bi [ B_tx; B_either IR.TOpaqueData ]
  | "rewarding_cred", 2 -> bi [ B_tx; B_either IR.TOpaqueData ]
  | "certifying_idx", 2 -> bi [ B_tx; B_either IR.TInt ]
  | "proposing_idx", 2 -> bi [ B_tx; B_either IR.TInt ]
  | "map_keys", 2 -> bi [ B_in; B_pattern ]
  | "map_entries", 2 -> bi [ B_in; B_pattern ]
  (* Wave 3f: bounded integer ranges (EForRange) and value-map
     projections (EValueQty, EValueLovelace). [between/3] yields each
     integer [I] in [[Lo], [Hi]]; it is a generator (usable bare or as
     the head of [sum_all/3]/[count_all/3]). The static backend cap is
     [Cardano_ir.max_for_range_bound]; a wider dynamic range fails
     closed at run time. [value_qty/4] reads one token quantity out of
     an arbitrary value map (an input value via [out_value_data/2], the
     mint via [tx_mint_data/2]); [value_lovelace/2] reads the ADA
     quantity. Map folds ([sum_all]/[count_all] over [map_entry/4])
     lower via [EMapFold]. *)
  | "between", 3 ->
      bi ~generator:true [ B_in; B_in; B_either IR.TInt ] (* [Lo..Hi] inclusive *)
  | "value_qty", 4 -> bi [ B_in; B_in; B_in; B_either IR.TInt ]
  | "value_lovelace", 2 -> bi [ B_in; B_either IR.TInt ]
  (* Wave 3f: [foldl_between(Step, Lo, Hi, V0, V)] is [foldl/4] over the
     integers [Lo..Hi] of [between/3]: [Step] names a user predicate
     [Step(Extra..., I, Acc0, Acc1)] (a det function; the closure is
     [step(Extra...)]). It lowers to one [EForRange] under the static
     cap, so an accumulating walk (hash chain, cursor) needs no
     recursion. The checker and lowering special-case it (the closure is
     not a value argument); the signature only registers the name. *)
  | "foldl_between", 5 ->
      bi [ B_pattern; B_in; B_in; B_in; B_pattern ]
  (* [foldl_list(Step, List, V0, V)]: the same accumulating fold over a
     list value; [Step(Extra..., I, Elem, Acc0, Acc1)] also receives the
     zero-based index and the element. One structural [EFold]. *)
  | "foldl_list", 4 -> bi [ B_pattern; B_in; B_in; B_pattern ]
  (* Wave 3d-3: ledger generators for bounded structural folds. *)
  | "tx_cert", 3 ->
      bi ~generator:true [ B_tx; B_either IR.TInt; B_either IR.TOpaqueData ]
  | "tx_proposal", 3 ->
      bi ~generator:true [ B_tx; B_either IR.TInt; B_either IR.TOpaqueData ]
  | "tx_vote", 4 ->
      bi ~generator:true
        [ B_tx; B_either IR.TInt; B_either IR.TOpaqueData; B_either gov_votes_inner_ty ]
  | "list_elem", 3 ->
      bi ~generator:true [ B_in; B_either IR.TInt; B_pattern ]
  | "map_entry", 4 ->
      bi ~generator:true [ B_in; B_either IR.TInt; B_pattern; B_pattern ]
  (* Wave 3d-3: Int<->Bytes, bitwise, Ripemd_160, ExpModInteger. *)
  | "integer_to_bytestring", 4 -> bi [ B_in; B_in; B_in; B_either IR.TBytes ]
  | "bytestring_to_integer", 3 -> bi [ B_in; B_in; B_either IR.TInt ]
  | "shift_bytes", 3 -> bi [ B_in; B_in; B_either IR.TBytes ]
  | "rotate_bytes", 3 -> bi [ B_in; B_in; B_either IR.TBytes ]
  | "read_bit", 3 -> bi [ B_in; B_in; B_either IR.TBool ]
  | "write_bits", 4 -> bi [ B_in; B_in; B_in; B_either IR.TBytes ]
  | "count_set_bits", 2 -> bi [ B_in; B_either IR.TInt ]
  | "find_first_set_bit", 2 -> bi [ B_in; B_either IR.TInt ]
  | "replicate_byte", 3 -> bi [ B_in; B_in; B_either IR.TBytes ]
  | "ripemd_160", 2 -> bi [ B_in; B_either IR.TBytes ]
  | "exp_mod_integer", 4 -> bi [ B_in; B_in; B_in; B_either IR.TInt ]
  (* Wave 3d-3: generic BuiltinData constructors and destructors. *)
  | "constr_data", 3 -> bi [ B_in; B_in; B_either IR.TOpaqueData ]
  | "list_data", 2 -> bi [ B_in; B_either IR.TOpaqueData ]
  | "map_data", 2 -> bi [ B_in; B_either IR.TOpaqueData ]
  | "i_data", 2 -> bi [ B_in; B_either IR.TOpaqueData ]
  | "b_data", 2 -> bi [ B_in; B_either IR.TOpaqueData ]
  | "un_constr_tag", 2 -> bi [ B_in; B_either IR.TInt ]
  | "un_constr_fields", 2 -> bi [ B_in; B_either (IR.TList IR.TOpaqueData) ]
  | "un_i_data", 2 -> bi [ B_in; B_either IR.TInt ]
  | "un_b_data", 2 -> bi [ B_in; B_either IR.TBytes ]
  | "un_list_data", 2 -> bi [ B_in; B_either (IR.TList IR.TOpaqueData) ]
  | "un_map_data", 2 ->
      bi [ B_in; B_either (IR.TList (IR.TTuple [ IR.TOpaqueData; IR.TOpaqueData ])) ]
  (* Wave 3d-3: the full BLS12-381 suite. *)
  | "bls_g1_add", 3 -> bi [ B_in; B_in; B_either IR.TBlsG1 ]
  | "bls_g1_neg", 2 -> bi [ B_in; B_either IR.TBlsG1 ]
  | "bls_g1_scalar_mul", 3 -> bi [ B_in; B_in; B_either IR.TBlsG1 ]
  | "bls_g1_equal", 2 -> bi ~semidet:true [ B_in; B_in ]
  | "bls_g1_compress", 2 -> bi [ B_in; B_either IR.TBytes ]
  | "bls_g1_uncompress", 2 -> bi [ B_in; B_either IR.TBlsG1 ]
  | "bls_g1_hash_to_group", 3 -> bi [ B_in; B_in; B_either IR.TBlsG1 ]
  | "bls_g2_add", 3 -> bi [ B_in; B_in; B_either IR.TBlsG2 ]
  | "bls_g2_neg", 2 -> bi [ B_in; B_either IR.TBlsG2 ]
  | "bls_g2_scalar_mul", 3 -> bi [ B_in; B_in; B_either IR.TBlsG2 ]
  | "bls_g2_equal", 2 -> bi ~semidet:true [ B_in; B_in ]
  | "bls_g2_compress", 2 -> bi [ B_in; B_either IR.TBytes ]
  | "bls_g2_uncompress", 2 -> bi [ B_in; B_either IR.TBlsG2 ]
  | "bls_g2_hash_to_group", 3 -> bi [ B_in; B_in; B_either IR.TBlsG2 ]
  | "bls_miller_loop", 3 -> bi [ B_in; B_in; B_either IR.TBlsMlResult ]
  | "bls_mul_ml_result", 3 -> bi [ B_in; B_in; B_either IR.TBlsMlResult ]
  | "bls_final_verify", 2 -> bi ~semidet:true [ B_in; B_in ]
  (* Wave 4b-2c IR-1: lexicographic ByteString comparisons on
     bytes-like operands (TBytes/THash28/THash32/TAssetName), the named
     forms of the @< @=< @> @>= goal operators. *)
  | ("bytes_lt" | "bytes_lte" | "bytes_gt" | "bytes_gte"), 2 ->
      bi ~semidet:true [ B_in; B_in ]
  (* Wave 4b-2c IR-2: whole ledger collections bound as one value
     (ETxInputs/ETxRefInputs/ETxOutputs/ETxWithdrawals/ETxSignatories/
     ETxRedeemers/ETxDatums), plus the index-carrying ledger-order
     generators over the redeemer/datum maps (collection elements are
     (purpose, redeemer) / (hash, datum) tuples in ledger order). *)
  | "tx_inputs", 2 -> bi [ B_tx; B_either (IR.TList IR.TOpaqueData) ]
  | "tx_ref_inputs", 2 -> bi [ B_tx; B_either (IR.TList IR.TOpaqueData) ]
  | "tx_outputs", 2 -> bi [ B_tx; B_either (IR.TList IR.TOpaqueData) ]
  | "tx_withdrawals", 2 ->
      bi [ B_tx; B_either (IR.TMap { key = IR.TOpaqueData; value = IR.TInt }) ]
  | "tx_signatories", 2 -> bi [ B_tx; B_either (IR.TList IR.TBytes) ]
  | "tx_redeemers", 2 ->
      bi
        [ B_tx;
          B_either (IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData })
        ]
  | "tx_datums", 2 ->
      bi [ B_tx; B_either (IR.TMap { key = IR.THash32; value = IR.TOpaqueData }) ]
  | "tx_redeemer", 4 ->
      bi ~generator:true
        [ B_tx; B_either IR.TInt; B_either IR.TOpaqueData; B_either IR.TOpaqueData ]
  | "tx_datum", 4 ->
      bi ~generator:true
        [ B_tx; B_either IR.TInt; B_either IR.THash32; B_either IR.TOpaqueData ]
  (* Wave 4b-2c IR-2 pure list ops: reverse/2 (EListRev), nth0/3 and
     list_at/3 (EListAt bind-or-fail), map_at/4 + map_nth0/4 and the /3
     pair forms (EMapAt in exact ledger map order). The checker and
     lowering special-case them (element/entry types follow the input);
     the signatures only register the names. *)
  | "reverse", 2 -> bi [ B_pattern; B_pattern ]
  | ("nth0" | "list_at"), 3 -> bi [ B_pattern; B_pattern; B_pattern ]
  | ("map_at" | "map_nth0"), 3 -> bi [ B_pattern; B_pattern; B_pattern ]
  | ("map_at" | "map_nth0"), 4 ->
      bi [ B_pattern; B_pattern; B_pattern; B_pattern ]
  | _ -> None
