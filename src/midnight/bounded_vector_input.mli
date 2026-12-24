(** Checked, fixed two-element Uint64 inputs for the native Midnight route. *)
type span = {
  filename : string;
  line_start : int;
  col_start : int;
  line_end : int;
  col_end : int;
}

type target = Midnight_zkir_v1 | Unsupported_target of string
type index = First | Second
type set_result = Selected_local | Ledger_read | Selected_element

type operation =
  | Read_ledger
  | Set_from_vector of { index : index; result : set_result }

type entry = {
  name : string;
  operation : operation;
  (** The ledger name the entry writes, [None] for a read-only entry.
      Frontends must carry the actual source write target so the shared
      seam can reject a target that is not the declared ledger. *)
  write_target : string option;
  (** The name the entry returns: the ledger name for a ledger return,
      the vector name for a direct element return, or the selected local
      binder name for [Selected_local]. *)
  return_name : string;
  (** The vector operand the entry indexes, [None] for a read-only
      entry. Must be the declared vector parameter. *)
  vector_operand : string option;
  (** The declared vector length on this entry's vector parameter,
      [None] for a read-only entry. Every entry must declare the same
      length, exactly 2 on this boundary. *)
  vector_length : int option;
  span : span;
}
type contract = {
  frontend : string;
  name : string;
  target : target;
  ledger_name : string;
  ledger_span : span;
  vector_name : string;
  vector_span : span;
  entries : entry list;
  span : span;
}

type diagnostic = { code : string; message : string; span : span }
type checked

val check : contract -> (checked, diagnostic list) result
val contract : checked -> contract
val index_number : index -> int
val provenance : checked -> Yojson.Safe.t
