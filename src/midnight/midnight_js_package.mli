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
  pure_circuits:string list ->
  provable_circuits:string list ->
  string

(* Lane A (compactc parity): [pure]/[proof] mirror compactc 0.31.1
   contract-info.json circuit flags: pure = no transcript-producing
   operations; proof = platform-provable (ledger-touching). *)
type circuit_files = {
  circuit : string;
  bzkir_source : string option;
  prover_source : string option;
  verifier_source : string option;
  trusted : bool;
  pure : bool;
  proof : bool;
}

(* Emit contract/index.js, zkir/, keys/, and compiler/contract-info.json
   under [output_dir]. Source paths are relative to [output_dir]; missing
   sources yield available:false rows (never a crash). *)
val emit_package :
  output_dir:string ->
  contract_name:string ->
  backend_mode:string ->
  ir_minor:int ->
  ir_major:int ->
  exec_ir_text:string ->
  circuits:circuit_files list ->
  unit
