(** CardaLog ledger vocabulary signatures (see [cardalog_vocab.ml]). *)

module IR := Cabol_backend.Cardano_ir

type barg =
  | B_tx
  | B_in
  | B_out of IR.ty
  | B_either of IR.ty
  | B_ownref
  | B_raw
  | B_pattern
  | B_optdata

type builtin = {
  b_args : barg list;
  b_semidet : bool;
  b_generator : bool;
}

val builtin : string -> int -> builtin option
