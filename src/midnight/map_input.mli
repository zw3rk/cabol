(** Frontend-neutral checked input for the C1 public map read slice. *)
type declaration_id = { frontend : string; ordinal : int }
type span = { filename : string; line_start : int; col_start : int; line_end : int; col_end : int }
type value_type = Bytes32 | Uint64 | Map_bytes32_uint64 | Unit
type target = Midnight_zkir_v1 | Unsupported_target of string
type storage = Public_ledger | Public_argument
type initial_value = Empty_map | No_initial_value
type source_metadata = { group_path : string list; picture : string option; usage : string option }
type declaration = { id : declaration_id; name : string; value_type : value_type; storage : storage; initial_value : initial_value; source_metadata : source_metadata option; span : span }
type expression = Reference of declaration_id * span | Uint64_literal of string * span | Map_read of { map : declaration_id; key : expression; span : span }
type statement = Insert_disclosed of { map : declaration_id; key : expression; value : expression; span : span } | Return_uint64 of { value : expression; span : span }
type entry = { id : declaration_id; name : string; arguments : declaration_id list; effects : statement list; result_type : value_type; span : span }
type contract = { frontend : string; name : string; target : target; map : declaration_id; declarations : declaration list; entries : entry list; span : span }
type diagnostic = { code : string; message : string; span : span }
type checked
val map_type_format_id : string
val check : contract -> (checked, diagnostic list) result
val contract : checked -> contract
val native_name : checked -> declaration_id -> string
val provenance : checked -> Yojson.Safe.t
