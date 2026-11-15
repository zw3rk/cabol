(** Frontend-neutral checked input for public Bytes32/Uint64 map entries. *)
type declaration_id = { frontend : string; ordinal : int }
type span = { filename : string; line_start : int; col_start : int; line_end : int; col_end : int }
type value_type =
  | Bytes32
  | Uint64
  | Field
  | Map_bytes32_uint64
  | Map_bytes32_field
  | Unit
type target = Midnight_zkir_v1 | Unsupported_target of string
type storage = Public_ledger | Public_argument
type initial_value = Empty_map | No_initial_value
type source_metadata = { group_path : string list; picture : string option; usage : string option }
type declaration = { id : declaration_id; name : string; value_type : value_type; storage : storage; initial_value : initial_value; source_metadata : source_metadata option; span : span }
type expression = Reference of declaration_id * span | Uint64_literal of string * span | Map_read of { map : declaration_id; key : expression; span : span }
type adjustment = Credit | Debit
type rejection = { code : string; message : string; span : span }
type statement =
  | Insert_disclosed of { map : declaration_id; key : expression; value : expression; span : span }
  (** Checked Uint64 arithmetic on an existing key. Missing keys and arithmetic
      overflow/underflow reject; an adjustment never creates an absent account. *)
  | Adjust_disclosed of { map : declaration_id; key : expression; amount : expression; operation : adjustment; span : span }
  (* Atomic two-key transfer. The source and target must be distinct; both
     old values and both checked results are computed before either insert. *)
  | Transfer_disclosed of { map : declaration_id; source_key : expression; target_key : expression; amount : expression; same_key_rejection : rejection; span : span }
  (** Atomic transfer across the two declared map cells. The shared public key
      identifies one entry in each cell; both checked results precede writes. *)
  | Cross_cell_transfer_disclosed of { source_map : declaration_id; target_map : declaration_id; key : expression; amount : expression; span : span }
  | Return_uint64 of { value : expression; span : span }
  | Return_field of { value : expression; span : span }
  | Exit_circuit of { span : span }
type entry = { id : declaration_id; name : string; arguments : declaration_id list; effects : statement list; result_type : value_type; span : span }
type contract = { frontend : string; name : string; target : target; map : declaration_id; additional_maps : declaration_id list; declarations : declaration list; entries : entry list; span : span }
type diagnostic = { code : string; message : string; span : span }
type checked
val map_type_format_id : string
val check : contract -> (checked, diagnostic list) result
val contract : checked -> contract
val native_name : checked -> declaration_id -> string
val provenance : checked -> Yojson.Safe.t
