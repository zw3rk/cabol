(* Midnight-js consumable package emission (Lane X item 3). *)

val executor_name : string
val executor_version : string

(* (filename, sha256) for the three embedded Lane E executor sources. *)
val executor_source_digests : (string * string) list

(* (filename, content) for the three embedded sources. *)
val executor_sources : (string * string) list

val assemble_index_js :
  contract_name:string ->
  exec_ir_json:string ->
  exec_ir_digest:string ->
  string

type circuit_files = {
  circuit : string;
  bzkir_source : string option;
  prover_source : string option;
  verifier_source : string option;
  trusted : bool;
}

(* Emit contract/index.js, zkir/, keys/, and compiler/contract-info.json
   under [output_dir]. Source paths are relative to [output_dir]; missing
   sources yield available:false rows (never a crash). *)
val emit_package :
  output_dir:string ->
  contract_name:string ->
  backend_mode:string ->
  ir_minor:int ->
  exec_ir_text:string ->
  circuits:circuit_files list ->
  unit
