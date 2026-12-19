(** Command-line argument parsing for CABOL compiler *)

type output_dest =
  | File of string
  | Stdout

type compile_options = {
  input_file : string;
  output : output_dest;
  source_map : bool;
  source_map_file : string option;
  optimization_level : Cabol_common.Optimization_level.t;
  compact : bool;
  pretty : bool;
  copy_dirs : string list;
  validate : bool;
  verbose : bool;
  params_sidecar : string option;
  (** [--params FILE] — the deployment sidecar (SUB-PARAM-1) supplying
      the SCRIPT-PARAMETERS values for this compile (compile command
      only). [None] with a parameterized program compiles the curried
      audit form, which is not deployable. *)
  midnight_backend : Cabol_midnight.Backend.backend_mode;
  midnight_managed_reference_root : string option;
  midnight_official_serializer_pin : string option;
  midnight_summary_json : bool;
  midnight_zkir_version : string option;
  midnight_ledger_version : string option;
  midnight_ir_major : int option;
  midnight_product_common : Midnight_product_cli.common;
  blaster_dir : string option;
  blaster_prep_fuel : int;
  blaster_solver_timeout : int;
  (** [--unchecked] / [--checked] as given. Merged with source directives
      at the compile site. Default [Check_policy.empty_cli] leaves every
      check on. *)
  check_cli : Cabol_common.Check_policy.cli;
  compile_target : string option;
  flat : bool;
}

type batch_options = {
  input_pattern : string;  (* Glob pattern for input files *)
  output_dir : string;     (* Output directory *)
  source_map : bool;
  optimization_level : Cabol_common.Optimization_level.t;
  copy_dirs : string list;
  validate : bool;
  verbose : bool;
  (* DEF-F-06 / decision D-4: the unimplemented `parallel` field is
     removed; --parallel is no longer accepted. *)
  midnight_backend : Cabol_midnight.Backend.backend_mode;
  midnight_managed_reference_root : string option;
  midnight_official_serializer_pin : string option;
  midnight_summary_json : bool;
}

type watch_options = {
  watch_dirs : string list;  (* Directories to watch *)
  output_dir : string;       (* Output directory *)
  source_map : bool;
  optimization_level : Cabol_common.Optimization_level.t;
  copy_dirs : string list;
  validate : bool;
  verbose : bool;
  midnight_backend : Cabol_midnight.Backend.backend_mode;
  midnight_managed_reference_root : string option;
  midnight_official_serializer_pin : string option;
  midnight_summary_json : bool;
}

type run_options = {
  input_file : string;
  optimization_level : Cabol_common.Optimization_level.t;
  copy_dirs : string list;
  verbose : bool;
  pluc_args : string list;  (** Extra arguments passed to pluc *)
  datum : string option;
  redeemer : string option;
  context : string option;
  (** Uniform [--datum]/[--redeemer]/[--context] values (CBOR hex or
      [@FILE] / file path; parsed by [Cabol_backend.Cli_eval]). *)
  pluc : bool;
  (** [--pluc]: evaluate through the external pluc evaluator instead of
      the in-tree reference evaluator. *)
  separator_seen : bool;
  (** A literal [--] appeared: legacy pluc forwarding route. *)
  check_cli : Cabol_common.Check_policy.cli;
}

(** Options for the [cost] subcommand (uniform across all 5 binaries). *)
type cost_options = {
  input_file : string;
  optimization_level : Cabol_common.Optimization_level.t;
  copy_dirs : string list;
  verbose : bool;
  datum : string option;
  redeemer : string option;
  context : string option;
  pluc : bool;
  check_cli : Cabol_common.Check_policy.cli;
}

(** Options for the [test] subcommand (uniform across all 5 binaries). *)
type test_options = {
  input_file : string;
  optimization_level : Cabol_common.Optimization_level.t;
  copy_dirs : string list;
  cases : int;
  seed : string;
  max_shrinks : int;
  pluc : bool;
  check_cli : Cabol_common.Check_policy.cli;
}

(** Options for the [replay] subcommand. *)
type replay_options = {
  input_path : string;
  replay_json : bool;
  verbose : bool;
}

(** Options for the [blueprint] subcommand. *)
type blueprint_options = {
  input_file : string;
  output : output_dest;
  optimization_level : Cabol_common.Optimization_level.t;
  copy_dirs : string list;
  verbose : bool;
  check_cli : Cabol_common.Check_policy.cli;
}

(** Options for the [cip171] subcommand. *)
type cip171_options = {
  input_file : string;
  output : output_dest;
  copy_dirs : string list;
  source_url : string option;
  commit_hash : string option;
  source_path : string option;
  compiler_version : string option;
  constructor_id : int;
  verbose : bool;
}

type command =
  | Parse of string * string list  (* filename, copy_dirs *)
  | Ast of string * string list    (* filename, copy_dirs *)
  | Cps of string * string list    (* filename, copy_dirs *)
  | Compile of compile_options
  | Check of string * string list (* filename, copy_dirs *)
  | Cost of cost_options
  | Version
  | Batch of batch_options
  | Watch of watch_options
  | Run of run_options
  | Replay of replay_options
  | Preprocess of string * string list  (* filename, copy_dirs *)
  | Blueprint of blueprint_options
    (** Emit a CIP-57 Plutus blueprint JSON. *)
  | Cip171 of cip171_options
  | Test of test_options
    (** Emit a CIP-0171 source-verification manifest JSON. *)

val parse_args : ?raise_errors:bool -> unit -> command
