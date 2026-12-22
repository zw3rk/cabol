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
  (** [Some path] — the deployment sidecar (SUB-PARAM-1) supplying the
      SCRIPT-PARAMETERS values for this compile: JSON
      [ {"params":[{"name":"…","data":"<plutus-data cbor hex>"}]} ],
      one file per deployment. Values are compile-time configuration,
      never source text; the applied instance is the only deployable
      artifact. [None] with a program that declares SCRIPT-PARAMETERS
      compiles the curried AUDIT form (not deployable, warning). *)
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
  check_cli : Cabol_common.Check_policy.cli;
  compile_target : string option;
  (** [--target] spelling ([cardano-uplc-v3] / [uplcrane-v1] /
      [uplcrane-v1-ext] / [uplcrane-v2]); [None] = default Cardano V3. *)
  flat : bool;
  (** [--flat]: emit flat-encoded bytes directly via the gated
      [Flat_encode] encoder (never [pluc --output-format flat]). *)
}

type batch_options = {
  input_pattern : string;  (* Glob pattern for input files *)
  output_dir : string;     (* Output directory *)
  source_map : bool;
  optimization_level : Cabol_common.Optimization_level.t;
  copy_dirs : string list;
  validate : bool;
  verbose : bool;
  (* DEF-F-06 / decision D-4: the old `parallel` field is removed — the
     --parallel flag was accepted but nothing ever read it (no reader of
     batch_options.parallel existed), a dead promise. See the ROADMAP
     deferred-todo entry before re-introducing real parallelism. *)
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
  pluc_args : string list;
  datum : string option;
  redeemer : string option;
  context : string option;
  pluc : bool;
  separator_seen : bool;
  check_cli : Cabol_common.Check_policy.cli;
}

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

type replay_options = {
  input_path : string;
  replay_json : bool;
  verbose : bool;
}

type blueprint_options = {
  input_file : string;
  output : output_dest;
  optimization_level : Cabol_common.Optimization_level.t;
  copy_dirs : string list;
  verbose : bool;
  check_cli : Cabol_common.Check_policy.cli;
}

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
  | Check of string * string list
  | Cost of cost_options
  | Version
  | Batch of batch_options
  | Watch of watch_options
  | Run of run_options
  | Replay of replay_options
  | Preprocess of string * string list  (* filename, copy_dirs *)
  | Blueprint of blueprint_options
  | Cip171 of cip171_options
  | Test of test_options

let parse_args ?(raise_errors=false) () =
  let command = ref None in
  let input_file = ref "" in
  let positional_input_explicit = ref false in
  let output_file = ref None in
  let use_stdout = ref false in
  let source_map = ref false in
  let source_map_file = ref None in
  let optimization_level = ref None in
  let no_optimize = ref false in
  let compact = ref false in
  let pretty = ref false in
  let copy_dirs = ref [] in
  let validate = ref false in
  let params_sidecar = ref None in
  let compile_target = ref None in
  let flat_flag = ref false in
  let verbose = ref false in
  let watch_dirs = ref [] in
  let output_dir = ref "" in
  let _input_pattern = ref "" in
  let source_url = ref None in
  let commit_hash = ref None in
  let source_path = ref None in
  let compiler_version = ref None in
  let constructor_id = ref Cabol_common.Cip171.default_constructor_id in
  let blaster_dir = ref None in
  let blaster_prep_fuel = ref 10000 in
  let blaster_solver_timeout = ref 10 in
  let check_cli = ref Cabol_common.Check_policy.empty_cli in
  let midnight_backend = ref Cabol_midnight.Backend.default_backend_mode in
  let backend_explicit = ref false in
  let midnight_managed_reference_root = ref None in
  let midnight_summary_json = ref false in
  let midnight_profile_path = ref None in
  let midnight_network = ref None in
  let midnight_state_directory = ref None in
  let midnight_timeout_seconds = ref None in
  let midnight_zkir_version = ref None in
  let midnight_ledger_version = ref None in
  let midnight_ir_major = ref None in
  let version_flag = ref false in
  let check_only_flag = ref false in
  let datum_arg = ref None in
  let redeemer_arg = ref None in
  let context_arg = ref None in
  let pluc_flag = ref false in
  let test_cases = ref 100 in
  let test_seed = ref "42" in
  let test_max_shrinks = ref 500 in
  let separator_seen = ref false in
  let replay_json = ref false in
  let replay_json_explicit = ref false in
  let replay_json_alias_explicit = ref false in
  let replay_input_explicit = ref false in
  let midnight_official_serializer_pin =
    ref
      (match Sys.getenv_opt "CABOL_MIDNIGHT_SERIALIZER_PIN" with
       | Some path -> Some path
       | None -> Cabol_midnight.Direct_zkir_emit.official_serializer_pin_path_from_env ())
  in

  let midnight_backend_of_string value =
    match String.trim value with
    | "compact-managed-zkir" -> Cabol_midnight.Backend.Compact_managed_zkir
    | "experimental-direct-handoff" ->
        Cabol_midnight.Backend.Experimental_direct_handoff
    | "direct-zkir" | "official-direct-zkir" -> Cabol_midnight.Backend.Official_direct_zkir
    | other ->
        raise
          (Arg.Bad
             (Printf.sprintf
                "unknown --midnight-backend %S; expected direct-zkir, compact-managed-zkir, or experimental-direct-handoff"
                other))
  in
  
  let set_command cmd =
    match !command with
    | None -> command := Some cmd
    | Some _ -> failwith "Multiple commands specified"
  in
  
  let specs = [
    ("--version", Arg.Set version_flag,
     " Print cabol version and exit");
    ("--check", Arg.Set check_only_flag,
     " Check only: parse, validate, and typecheck without writing artifacts");
    ("--datum", Arg.String (fun s -> datum_arg := Some s),
     "DATA|@FILE Plutus Data CBOR hex (or @file) for run/eval/cost");
    ("--redeemer", Arg.String (fun s -> redeemer_arg := Some s),
     "DATA|@FILE Plutus Data CBOR hex (or @file) for run/eval/cost");
    ("--context", Arg.String (fun s -> context_arg := Some s),
     "DATA|@FILE ScriptContext Data CBOR hex (or @file) for run/eval/cost");
    ("--pluc", Arg.Set pluc_flag,
     " Evaluate through the external pluc evaluator (run/eval/cost/test)");
    ("--cases", Arg.Int (fun n -> test_cases := n),
     "N Property cases per property (test only, default 100)");
    ("--seed", Arg.String (fun s -> test_seed := s),
     "N Deterministic PRNG seed (test only, default 42)");
    ("--max-shrinks", Arg.Int (fun n -> test_max_shrinks := n),
     "N Shrink evaluation budget (test only, default 500)");
    ("-o", Arg.String (fun s -> output_file := Some s), 
     "FILE Output to FILE (use '-' for stdout)");
    ("--output", Arg.String (fun s -> output_file := Some s),
     "FILE Output to FILE (use '-' for stdout)");
    ("--stdout", Arg.Set use_stdout,
     " Output to stdout");
    ("--source-map", Arg.Set source_map,
     " Generate source map file");
    ("--source-map-file", Arg.String (fun s -> source_map_file := Some s),
     "FILE Write source map to FILE");
    ("-O", Arg.String (fun s -> optimization_level := Some (Cabol_common.Optimization_level.of_string s)),
     "LEVEL Set optimization level (0, 1, 2, 3; default 3)");
    (* Attached spellings -O0..-O3, accepted exactly like "-O 0".."-O 3"
       (CardaLog lane 94 r26 parity; USAGE spells -O1 throughout). Each sets
       the level and the last -O wins, as with the split form; anything else
       starting with -O (e.g. -O4) still fails closed as an unknown option. *)
    ("-O0", Arg.Unit (fun () -> optimization_level := Some Cabol_common.Optimization_level.O0),
     " Same as -O 0");
    ("-O1", Arg.Unit (fun () -> optimization_level := Some Cabol_common.Optimization_level.O1),
     " Same as -O 1");
    ("-O2", Arg.Unit (fun () -> optimization_level := Some Cabol_common.Optimization_level.O2),
     " Same as -O 2");
    ("-O3", Arg.Unit (fun () -> optimization_level := Some Cabol_common.Optimization_level.O3),
     " Same as -O 3");
    ("--no-optimize", Arg.Set no_optimize,
     " Disable optimizations (same as -O0)");
    ("--compact", Arg.Set compact,
     " Use compact output format (no indentation)");
    ("--pretty", Arg.Set pretty,
     " Pretty-print UPLC (newlines + indentation; works with --source-map)");
    ("-I", Arg.String (fun s -> copy_dirs := s :: !copy_dirs),
     "DIR Add DIR to copybook search path");
    ("--copy-path", Arg.String (fun s -> copy_dirs := s :: !copy_dirs),
     "DIR Add DIR to copybook search path");
    ("--validate", Arg.Set validate,
     " Run validation checks on the contract");
    ("--target", Arg.String (fun s -> compile_target := Some s),
     " compile target: cardano-uplc-v3 (default), uplcrane-v1, uplcrane-v1-ext, or uplcrane-v2");
    ("--flat", Arg.Set flat_flag,
     " emit flat-encoded program bytes (gated Flat_encode; never pluc)");
    ("--emit-flat", Arg.Set flat_flag,
     " Alias of --flat (family CLI parity)");
    ("--params", Arg.String (fun s -> params_sidecar := Some s),
     "FILE Compile-time script parameters sidecar (SUB-PARAM-1): JSON \
      {\"params\":[{\"name\":\"…\",\"data\":\"<cbor hex>\"}]} supplying \
      the SCRIPT-PARAMETERS values; compile only");
    ("-v", Arg.Set verbose,
     " Enable verbose output");
    ("--verbose", Arg.Set verbose,
     " Enable verbose output");
    ("--watch", Arg.String (fun s -> watch_dirs := s :: !watch_dirs),
     "DIR Watch directory for changes");
    ("--output-dir", Arg.String (fun s -> output_dir := s),
     "DIR Output directory for batch/watch modes");
    ("--source-url", Arg.String (fun s -> source_url := Some s),
     "URL CIP-0171 source repository URL");
    ("--commit-hash", Arg.String (fun s -> commit_hash := Some s),
     "HEX CIP-0171 source commit hash (20-byte SHA-1 or 32-byte SHA-256)");
    ("--source-path", Arg.String (fun s -> source_path := Some s),
     "PATH CIP-0171 source path inside the repository");
    ("--compiler-version", Arg.String (fun s -> compiler_version := Some s),
     "VERSION CIP-0171 compiler version string");
    ("--constructor-id", Arg.Int (fun n -> constructor_id := n),
     "N CIP-0171 compiler constructor id");
    ("--blaster", Arg.String (fun s -> blaster_dir := Some s),
     "DIR Generate a Blaster/Lake verification scaffold in DIR");
    ("--blaster-prep-fuel", Arg.Int (fun n ->
       if n <= 0 then
         raise (Arg.Bad "--blaster-prep-fuel must be a positive integer");
       blaster_prep_fuel := n),
     "N Fuel passed to generated #prep_uplc commands (default: 10000)");
    ("--blaster-solver-timeout", Arg.Int (fun n ->
       if n <= 0 then
         raise (Arg.Bad "--blaster-solver-timeout must be a positive integer");
       blaster_solver_timeout := n),
     "N Timeout seconds passed to generated blaster tactics (default: 10)");
    ("--unchecked", Arg.String (fun s ->
       match Cabol_common.Check_policy.add_unchecked !check_cli s with
       | Ok cli -> check_cli := cli
       | Error message -> raise (Arg.Bad message)),
     "CLASS[,CLASS...] Turn run-time check classes off (ledger-context, fault-guards, purpose, payload-shape, purpose-tag, scriptinfo-payload, txinfo-arity, txoutref-walk, field-kinds)");
    ("--checked", Arg.String (fun s ->
       match Cabol_common.Check_policy.add_checked !check_cli s with
       | Ok cli -> check_cli := cli
       | Error message -> raise (Arg.Bad message)),
     "CLASS|all Turn run-time check classes back on; beats --unchecked and the source");
    ("--backend", Arg.String (function
       | "cardano-ir" -> backend_explicit := true
       | "legacy-cps" ->
           raise (Arg.Bad "[CABOL-BACKEND-RETIRED] legacy-cps has been retired. Remove --backend or use --backend=cardano-ir.")
       | other -> raise (Arg.Bad (Printf.sprintf "unknown --backend %S; expected cardano-ir" other))),
     "BACKEND Cardano lowering backend: cardano-ir (default; compile/batch/watch only)");
    ("--midnight-backend", Arg.String (fun s ->
       midnight_backend := midnight_backend_of_string s),
     "MODE Midnight backend: direct-zkir (default), compact-managed-zkir, or experimental-direct-handoff; official-direct-zkir is a deprecated alias");
    ("--midnight-summary-json", Arg.Set midnight_summary_json,
     " Print the legacy Midnight audit summary (product compile uses --json)");
    ("--json", Arg.Unit (fun () ->
       replay_json := true;
       replay_json_explicit := true),
     " Print machine-readable JSON for commands that support it");
    ("--replay-json", Arg.Unit (fun () ->
       replay_json := true;
       replay_json_explicit := true;
       replay_json_alias_explicit := true),
     " Print a machine-readable replay validation summary JSON object to stdout");
    ("--replay-input", Arg.String (fun s ->
       if !positional_input_explicit then
         raise
           (Arg.Bad
              "--replay-input cannot be combined with a positional replay input");
       input_file := s;
       replay_input_explicit := true),
     "PATH Read replay input from PATH for `cabol replay`");
    ("--midnight-managed-reference-root",
     Arg.String (fun s -> midnight_managed_reference_root := Some s),
     "DIR Read managed Midnight ZKIR/key reference artifacts from DIR for direct comparison");
    ( "--midnight-serializer-pin",
      Arg.String
        (fun s ->
          midnight_official_serializer_pin := Some s),
      "FILE Explicit serializer provenance pin (normally supplied by the tool profile)" );
    ( "--midnight-official-serializer-pin",
      Arg.String
        (fun s ->
          let path =
            Cabol_midnight.Direct_zkir_emit.official_serializer_pin_path_from_sources
              ~cli_path:s ()
          in
          midnight_official_serializer_pin := path),
      "FILE Deprecated alias of --midnight-serializer-pin" );
    ("--profile", Arg.String (fun s ->
       if s = "" || !midnight_profile_path <> None then raise (Arg.Bad "Invalid or repeated --profile");
       midnight_profile_path := Some s), "FILE Midnight product tool/runtime profile");
    ("--network", Arg.String (fun s ->
       if not (List.mem s ["devnet";"preprod"]) || !midnight_network <> None then raise (Arg.Bad "Invalid or repeated --network");
       midnight_network := Some s), "NAME Midnight devnet or preprod profile");
    ("--state-dir", Arg.String (fun s ->
       if s = "" || !midnight_state_directory <> None then raise (Arg.Bad "Invalid or repeated --state-dir");
       midnight_state_directory := Some s), "DIR Midnight product state directory");
    ("--timeout", Arg.String (fun s ->
       match int_of_string_opt s with
       | Some n when n > 0 && n <= 86400 && !midnight_timeout_seconds = None -> midnight_timeout_seconds := Some n
       | _ -> raise (Arg.Bad "Invalid or repeated --timeout")), "SECONDS Midnight product deadline");
    ("--zkir-version", Arg.String (fun s ->
       let t = String.trim s in
       if t = "" || !midnight_zkir_version <> None then raise (Arg.Bad "Invalid or repeated --zkir-version");
       midnight_zkir_version := Some t), "VERSION Explicit ZKIR version allowlist (2.1.0 default; 3.0/3.1 need a v9 profile)");
    ("--ledger-version", Arg.String (fun s ->
       let t = String.trim s in
       if t = "" || !midnight_ledger_version <> None then raise (Arg.Bad "Invalid or repeated --ledger-version");
       midnight_ledger_version := Some t), "VERSION Explicit ledger version allowlist (8.0.3 default; 9.1.0.x need a v9 profile)");
    ("--ir-major", Arg.String (fun s ->
       match int_of_string_opt (String.trim s) with
       | Some n when (n = 2 || n = 3) && !midnight_ir_major = None -> midnight_ir_major := Some n
       | _ -> raise (Arg.Bad "Invalid or repeated --ir-major (want 2 or 3)")), "N Explicit IR major version (2 default; 3 needs a v9 profile)");
  ] in
  
  let usage_msg =
    "Usage: cabol <command> [options] <file>\n\
     Commands:\n\
     \ \ parse       Parse and validate a CABOL source file\n\
     \ \ ast         Parse and display the AST\n\
     \ \ cps         Transform to CPS and display\n\
     \ \ midnight    Uniform Midnight route: midnight [FLAGS] FILE\n\
     \ \ compile     Compile to UPLC or a Midnight bundle\n\
     \ \ check       Check a source or Midnight bundle offline\n\
     \ \ deploy      Deploy a checked Midnight bundle\n\
     \ \ contract    Read, describe, or call a Midnight contract\n\
     \ \ transaction Inspect or resume a recorded Midnight operation\n\
     \ \ replay      Validate Midnight replay artifacts from a file or directory\n\
     \ \ run         Compile and evaluate (alias: eval)\n\
     \ \ eval        Compile and evaluate (legacy alias of run)\n\
     \ \ cost        Compile and print flat_bytes/ast_size/ExBudget\n\
     \ \ version     Print version\n\
     \ \ batch       Compile multiple files matching a pattern\n\
     \ \ watch       Watch directories and compile on changes\n\
     \ \ preprocess  Show preprocessed source (after COPY expansion)\n\
     \ \ blueprint   Emit a CIP-57 Plutus blueprint JSON\n\
     \ \ cip171      Emit a CIP-0171 source-verification manifest JSON\n\
     \n\
     Options:"
  in
  
  let pluc_args = ref [] in
  let anon_fun arg =
    if !command = None && !check_only_flag && !input_file = "" then begin
      input_file := arg;
      positional_input_explicit := true
    end
    else if !command = None then
      set_command arg
    else if !input_file = "" then begin
      input_file := arg;
      positional_input_explicit := true
    end
    else
      raise (Arg.Bad ("Unexpected argument: " ^ arg))
  in
  (* [cabol run FILE -- ARGS...]: Arg treats "--" as an option, so it is
     registered here; everything after it goes to pluc unchanged. *)
  let specs =
    specs
    @ [ ("--", Arg.Rest (fun arg ->
           separator_seen := true;
           pluc_args := arg :: !pluc_args),
         "ARGS Forward the remaining arguments to pluc (run only)") ]
  in
  (* Bare [--unchecked] (next token is not a valid class list) erases
     every class, matching the family CLIs; Arg.String would otherwise
     swallow the FILE/flag that follows it. Tokens after [--] and
     values of known string options are left untouched. *)
  let argv =
    let value_taking =
      [ "-o"; "--output"; "--source-map-file"; "-O"; "-I"; "--copy-path";
        "--target"; "--params"; "--cases"; "--seed"; "--max-shrinks";
        "--datum"; "--redeemer"; "--context"; "--watch"; "--output-dir";
        "--source-url"; "--commit-hash"; "--source-path";
        "--compiler-version"; "--constructor-id"; "--blaster";
        "--blaster-prep-fuel"; "--blaster-solver-timeout"; "--checked";
        "--backend"; "--midnight-backend"; "--midnight-managed-reference-root";
        "--midnight-serializer-pin"; "--midnight-official-serializer-pin";
        "--profile"; "--network"; "--state-dir"; "--timeout";
        "--zkir-version"; "--ledger-version"; "--ir-major"; "--replay-input" ]
    in
    let is_classes s =
      match String.split_on_char '=' s with
      | [ _ ] -> (
          match Cabol_common.Check_policy.add_unchecked
                  Cabol_common.Check_policy.empty_cli s with
          | Ok _ -> true
          | Error _ -> false)
      | _ -> false
    in
    let rec norm prev_value after_dd acc = function
      | [] -> List.rev acc
      | "--" :: rest when not prev_value && not after_dd ->
          norm false true ("--" :: acc) rest
      | token :: rest when not after_dd && not prev_value && token = "--unchecked" ->
          (match rest with
           | next :: _ when is_classes next -> norm false false (token :: acc) rest
           | _ -> norm false false ("--unchecked=all" :: acc) rest)
      | token :: rest ->
          let takes_value =
            not after_dd
            && (List.mem token value_taking
                || (String.length token > 3 && String.sub token 0 3 = "-O"
                    && not (List.mem token [ "-O0"; "-O1"; "-O2"; "-O3" ])))
          in
          norm takes_value after_dd (token :: acc) rest
    in
    match Array.to_list Sys.argv with
    | [] -> Sys.argv
    | prog :: rest -> Array.of_list (prog :: norm false false [] rest)
  in
  if raise_errors then Arg.parse_argv argv specs anon_fun usage_msg
  else
    (try Arg.parse_argv argv specs anon_fun usage_msg
     with Arg.Bad msg ->
       Arg.usage specs usage_msg;
       prerr_endline msg;
       exit 2);
  
  (* Validate arguments *)
  let cmd_raw = match !command with
    | None ->
        if !version_flag then "version"
        else if !check_only_flag then "check"
        else failwith "No command specified"
    | Some c -> c
  in
  let cmd =
    if !check_only_flag && cmd_raw = "compile" then "check" else cmd_raw
  in
  if !version_flag && cmd_raw <> "version" && !command <> None then
    failwith "--version is only valid on its own (or as the version command)";
  if cmd <> "run" && cmd <> "eval" && cmd <> "cost" && cmd <> "test"
     && (!datum_arg <> None || !redeemer_arg <> None || !context_arg <> None
         || !pluc_flag) then
    failwith "--datum/--redeemer/--context/--pluc are only valid with run, eval, cost, and test";
  if cmd = "test"
     && (!datum_arg <> None || !redeemer_arg <> None || !context_arg <> None) then
    failwith "--datum/--redeemer/--context are not valid with test (inline tests generate their own contexts)";
  if cmd <> "test" && (!test_cases <> 100 || !test_seed <> "42" || !test_max_shrinks <> 500) then
    failwith "--cases/--seed/--max-shrinks are only valid with test";
  if !separator_seen && cmd <> "run" && cmd <> "eval" then begin
    (* [--] before FILE on other commands: the trailing tokens are the
       positional input, not pluc arguments. *)
    match List.rev !pluc_args with
    | [ f ] when !input_file = "" ->
        input_file := f;
        positional_input_explicit := true;
        pluc_args := [];
        separator_seen := false
    | _ ->
        failwith "Arguments after -- are only valid with run/eval (or a single FILE)"
  end;

  if cmd <> "replay" && !replay_input_explicit then
    failwith "--replay-input is only valid with the replay command";
  if cmd <> "replay" && !replay_json_alias_explicit then
    failwith "--replay-json is only valid with the replay command";
  if cmd <> "replay" && cmd <> "compile" && !replay_json_explicit then
    failwith "--json/--replay-json is only valid with the replay command";
  if cmd <> "compile" &&
     (!midnight_profile_path <> None || !midnight_network <> None ||
      !midnight_state_directory <> None || !midnight_timeout_seconds <> None ||
      !midnight_zkir_version <> None || !midnight_ledger_version <> None ||
      !midnight_ir_major <> None) then
    failwith "Midnight product profile options require the compile command";
  if cmd <> "compile" && !params_sidecar <> None then
    failwith
      "--params is only valid with the compile command (script parameters \
       are applied at compile time from the deployment sidecar)";
  if !backend_explicit && cmd <> "compile" && cmd <> "batch" && cmd <> "watch" then
    failwith "--backend is only valid with the compile, batch, and watch commands";
  if cmd <> "compile" && cmd <> "blueprint" && cmd <> "run" && cmd <> "eval"
     && cmd <> "cost" && cmd <> "check" && cmd <> "test"
     && Cabol_common.Check_policy.cli_requested !check_cli then
    failwith
      "--unchecked/--checked are only valid with the compile, blueprint, run, eval, cost, and check commands";

  if !input_file = "" && cmd <> "batch" && cmd <> "watch" && cmd <> "version" then
    failwith "No input file specified";
  
  (* Determine output destination *)
  let output_dest = match !output_file, !use_stdout with
    | Some "-", _ | _, true -> Stdout
    | Some f, false -> File f
    | None, false ->
        (* Default output filename based on input *)
        match cmd with
        | "compile" ->
            (* M6: chop_extension raises on extension-less inputs. *)
            let base =
              try Filename.chop_extension !input_file
              with Invalid_argument _ -> !input_file
            in
            File (base ^ ".uplc")
        | _ -> Stdout
  in
  
  (* Build command *)
  match cmd with
  | "version" -> Version
  | "check" -> Check (!input_file, List.rev !copy_dirs)
  | "cost" ->
      Cost
        {
          input_file = !input_file;
          optimization_level =
            (match !optimization_level, !no_optimize with
             | Some level, _ -> level
             | None, true -> Cabol_common.Optimization_level.O0
             | None, false -> Cabol_common.Optimization_level.default);
          copy_dirs = List.rev !copy_dirs;
          verbose = !verbose;
          datum = !datum_arg;
          redeemer = !redeemer_arg;
          context = !context_arg;
          pluc = !pluc_flag;
          check_cli = !check_cli;
        }
  | "parse" -> Parse (!input_file, List.rev !copy_dirs)
  | "ast" -> Ast (!input_file, List.rev !copy_dirs)
  | "cps" -> Cps (!input_file, List.rev !copy_dirs)
  | "preprocess" -> Preprocess (!input_file, List.rev !copy_dirs)
  | "blueprint" ->
      let opts = {
        input_file = !input_file;
        output = output_dest;
        optimization_level =
          (match !optimization_level, !no_optimize with
           | Some level, _ -> level
           | None, true -> Cabol_common.Optimization_level.O0
           | None, false -> Cabol_common.Optimization_level.default);
        copy_dirs = List.rev !copy_dirs;
        verbose = !verbose;
        check_cli = !check_cli;
      } in
      Blueprint opts
  | "test" ->
      Test
        {
          input_file = !input_file;
          optimization_level =
            (match !optimization_level, !no_optimize with
             | Some level, _ -> level
             | None, true -> Cabol_common.Optimization_level.O0
             | None, false -> Cabol_common.Optimization_level.default);
          copy_dirs = List.rev !copy_dirs;
          cases = !test_cases;
          seed = !test_seed;
          max_shrinks = !test_max_shrinks;
          pluc = !pluc_flag;
          check_cli = !check_cli;
        }
  | "cip171" | "manifest" ->
      let opts = {
        input_file = !input_file;
        output = output_dest;
        copy_dirs = List.rev !copy_dirs;
        source_url = !source_url;
        commit_hash = !commit_hash;
        source_path = !source_path;
        compiler_version = !compiler_version;
        constructor_id = !constructor_id;
        verbose = !verbose;
      } in
      Cip171 opts
  | "compile" ->
      let opts = {
        input_file = !input_file;
        output = output_dest;
        source_map = !source_map;
        source_map_file = !source_map_file;
        optimization_level = 
          (match !optimization_level, !no_optimize with
           | Some level, _ -> level
           | None, true -> Cabol_common.Optimization_level.O0
           | None, false -> Cabol_common.Optimization_level.default);
        compact = !compact || (!source_map && not !pretty);
        (* Compact is the default when --source-map is on (existing
           behaviour: single-line UPLC alongside the .uplc.map).
           --pretty opts back into multi-line layout — the new
           source map handles per-line positions correctly. *)
        pretty = !pretty;
        copy_dirs = List.rev !copy_dirs;  (* Reverse to maintain order *)
        validate = !validate;
        verbose = !verbose;
        params_sidecar = !params_sidecar;
        compile_target = !compile_target;
        flat = !flat_flag;
        midnight_backend = !midnight_backend;
        midnight_managed_reference_root = !midnight_managed_reference_root;
        midnight_official_serializer_pin = !midnight_official_serializer_pin;
        midnight_summary_json = !midnight_summary_json;
        midnight_zkir_version = !midnight_zkir_version;
        midnight_ledger_version = !midnight_ledger_version;
        midnight_ir_major = !midnight_ir_major;
        midnight_product_common = {
          Midnight_product_cli.profile_path = !midnight_profile_path;
          network = !midnight_network; state_directory = !midnight_state_directory;
          witness_config_path = None; timeout_seconds = !midnight_timeout_seconds;
          json = !replay_json; zkir_version = !midnight_zkir_version;
          ledger_version = !midnight_ledger_version; ir_major = !midnight_ir_major };
        blaster_dir = !blaster_dir;
        blaster_prep_fuel = !blaster_prep_fuel;
        blaster_solver_timeout = !blaster_solver_timeout;
        check_cli = !check_cli;
      } in
      Compile opts
  | "replay" ->
      Replay
        {
          input_path = !input_file;
          replay_json = !replay_json;
          verbose = !verbose;
        }
  | "batch" ->
      if !input_file = "" then
        input_file := "*.cabol";  (* Default pattern *)
      if !output_dir = "" then
        output_dir := "_build/batch";  (* Default output dir *)
      let opts = {
        input_pattern = !input_file;
        output_dir = !output_dir;
        source_map = !source_map;
        optimization_level = 
          (match !optimization_level, !no_optimize with
           | Some level, _ -> level
           | None, true -> Cabol_common.Optimization_level.O0
           | None, false -> Cabol_common.Optimization_level.default);
        copy_dirs = List.rev !copy_dirs;
        validate = !validate;
        verbose = !verbose;
        midnight_backend = !midnight_backend;
        midnight_managed_reference_root = !midnight_managed_reference_root;
        midnight_official_serializer_pin = !midnight_official_serializer_pin;
        midnight_summary_json = !midnight_summary_json;
      } in
      Batch opts
  | "watch" ->
      if !watch_dirs = [] then
        failwith "Watch mode requires at least one --watch directory";
      if !output_dir = "" then
        failwith "Watch mode requires --output-dir";
      let opts = {
        watch_dirs = List.rev !watch_dirs;
        output_dir = !output_dir;
        source_map = !source_map;
        optimization_level = 
          (match !optimization_level, !no_optimize with
           | Some level, _ -> level
           | None, true -> Cabol_common.Optimization_level.O0
           | None, false -> Cabol_common.Optimization_level.default);
        copy_dirs = List.rev !copy_dirs;
        validate = !validate;
        verbose = !verbose;
        midnight_backend = !midnight_backend;
        midnight_managed_reference_root = !midnight_managed_reference_root;
        midnight_official_serializer_pin = !midnight_official_serializer_pin;
        midnight_summary_json = !midnight_summary_json;
      } in
      Watch opts
  | "run" | "eval" ->
      let opts = {
        input_file = !input_file;
        optimization_level =
          (match !optimization_level, !no_optimize with
           | Some level, _ -> level
           | None, true -> Cabol_common.Optimization_level.O0
           | None, false -> Cabol_common.Optimization_level.default);
        copy_dirs = List.rev !copy_dirs;
        verbose = !verbose;
        pluc_args = List.rev !pluc_args;
        datum = !datum_arg;
        redeemer = !redeemer_arg;
        context = !context_arg;
        pluc = !pluc_flag;
        separator_seen = !separator_seen;
        check_cli = !check_cli;
      } in
      Run opts
  | _ -> failwith ("Unknown command: " ^ cmd)
