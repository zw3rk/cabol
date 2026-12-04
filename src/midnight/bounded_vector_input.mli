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

type entry = { name : string; operation : operation; span : span }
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
