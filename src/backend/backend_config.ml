(** Configuration for [Compile.compile_from_cps]. *)

type target =
  | Cardano_uplc_v1
  | Cardano_uplc_v2
  | Cardano_uplc_v3
  | Uplcrane_v1
  | Uplcrane_v1_ext
  | Uplcrane_v2

let string_of_target = function
  | Cardano_uplc_v1 -> "Plutus V1"
  | Cardano_uplc_v2 -> "Plutus V2"
  | Cardano_uplc_v3 -> "Plutus V3"
  | Uplcrane_v1 -> "uplcrane-v1"
  | Uplcrane_v1_ext -> "uplcrane-v1-ext"
  | Uplcrane_v2 -> "uplcrane-v2"

let target_of_string_opt = function
  | "cardano-uplc-v1" | "Plutus V1" -> Some Cardano_uplc_v1
  | "cardano-uplc-v2" | "Plutus V2" -> Some Cardano_uplc_v2
  | "cardano-uplc-v3" | "Plutus V3" -> Some Cardano_uplc_v3
  | "uplcrane-v1" | "UPLCRANE-V1" | "UPLCRANE_V1" -> Some Uplcrane_v1
  | "uplcrane-v1-ext" | "UPLCRANE-V1-EXT" | "UPLCRANE_V1_EXT" ->
      Some Uplcrane_v1_ext
  | "uplcrane-v2" | "UPLCRANE-V2" | "UPLCRANE_V2" -> Some Uplcrane_v2
  | _ -> None

let target_of_string s =
  match target_of_string_opt s with
  | Some t -> t
  | None ->
      invalid_arg
        (Printf.sprintf
           "unknown compile target %S (expected cardano-uplc-v3, \
            uplcrane-v1, uplcrane-v1-ext, or uplcrane-v2)"
           s)

let is_uplcrane_target = function
  | Uplcrane_v1 | Uplcrane_v1_ext | Uplcrane_v2 -> true
  | Cardano_uplc_v1 | Cardano_uplc_v2 | Cardano_uplc_v3 -> false

let allows_uplcrane_ext = function
  | Uplcrane_v1_ext | Uplcrane_v2 -> true
  | _ -> false

let allows_uplcrane_v2 = function Uplcrane_v2 -> true | _ -> false

(** Entry shape: Plutus V3 validators vs uplcrane [main] forms. *)
type entry_mode = Validator_v3 | Main_zero | Main_string

let string_of_entry_mode = function
  | Validator_v3 -> "validator-v3"
  | Main_zero -> "main-zero"
  | Main_string -> "main-string"

let entry_mode_of_string_opt = function
  | "validator-v3" | "validator_v3" | "cardano-uplc-v3" -> Some Validator_v3
  | "main-zero" | "main_zero" | "main" -> Some Main_zero
  | "main-string" | "main_string" -> Some Main_string
  | _ -> None

let entry_mode_of_string s =
  match entry_mode_of_string_opt s with
  | Some m -> m
  | None ->
      invalid_arg
        (Printf.sprintf
           "unknown entry mode %S (expected validator-v3, main-zero, \
            or main-string)"
           s)

type script_param = {
  sp_name : string;
  sp_data : Cabol_uplc.Uplc_ast.data option;
}

type t = {
  target : target;
  entry_mode : entry_mode;
  optimization : Cabol_common.Optimization_level.t;
  pretty : bool;
  validate_semantics : bool;
  emit_source_map : bool;
  emit_blueprint : bool;
  emit_manifest : bool;
  language_id : string;
  language_version : string;
  compiler_version : string;
  deterministic_seed : string;
  residual_mode : Backend_artifacts.residual_mode option;
  script_params : script_param list;
}

let default () =
  {
    target = Cardano_uplc_v3;
    entry_mode = Validator_v3;
    optimization = Cabol_common.Optimization_level.default;
    pretty = true;
    validate_semantics = false;
    emit_source_map = false;
    emit_blueprint = false;
    emit_manifest = false;
    language_id = "cabol";
    language_version = "0.0.0";
    compiler_version = "dev";
    deterministic_seed = "";
    residual_mode = None;
    script_params = [];
  }

(* CLI spelling shared by the four language compilers; same meaning and
   messages as the CABOL flags ([src/cli_args.ml]): [-O LEVEL] with LEVEL in
   0..3 (CABOL's Arg also accepts the attached [-O1]; the four hand-rolled
   CLIs accept the attached [-O0]/[-O1]/[-O2]/[-O3] too), [--no-optimize] =
   [-O0], an explicit [-O] wins over [--no-optimize], the last [-O] wins.

   The two options are recognised only at flag positions of the command's
   own grammar: [value_options] names the options of the selected route that
   take a value, and the token after each is copied untouched (so a file
   named [-O], or [-o --no-optimize], keeps its old meaning). Nothing after a
   literal [--] is considered. Exit statuses follow CABOL: 2 for a missing
   level (Arg's "needs an argument"), 1 for an invalid one. *)
let extract_optimization_flags ~value_options args =
  let rec go level no_opt acc = function
    | [] ->
        let level =
          match (level, no_opt) with
          | Some l, _ -> Some l
          | None, true -> Some Cabol_common.Optimization_level.O0
          | None, false -> None
        in
        Ok (level, List.rev acc)
    | "--" :: _ as rest -> go_finish level no_opt acc rest
    | "-O" :: [] -> Error (2, "option '-O' needs an argument.")
    | "-O" :: value :: rest -> (
        match Cabol_common.Optimization_level.of_string value with
        | l -> go (Some l) no_opt acc rest
        | exception Failure message -> Error (1, message))
    | attached :: rest
      when String.length attached = 3 && String.sub attached 0 2 = "-O" ->
        let digit = attached.[2] in
        if digit < '0' || digit > '3' then
          go level no_opt (attached :: acc) rest
        else
          go
            (Some
               (Cabol_common.Optimization_level.of_string
                  (String.make 1 digit)))
            no_opt acc rest
    | "--no-optimize" :: rest -> go level true acc rest
    | opt :: value :: rest when List.mem opt value_options ->
        go level no_opt (value :: opt :: acc) rest
    | arg :: rest -> go level no_opt (arg :: acc) rest
  and go_finish level no_opt acc rest =
    let level =
      match (level, no_opt) with
      | Some l, _ -> Some l
      | None, true -> Some Cabol_common.Optimization_level.O0
      | None, false -> None
    in
    Ok (level, List.rev_append acc rest)
  in
  go None false [] args

(* The route is the public profile when [--source] occurs at a flag position
   of the union grammar (never as another option's value). *)
let flag_position_mem flag ~value_options args =
  let rec loop = function
    | [] -> false
    | "--" :: _ -> false
    | token :: rest ->
        if String.equal token flag then true
        else if List.mem token value_options then
          (match rest with [] -> false | _ :: tail -> loop tail)
        else loop rest
  in
  loop args

(* Public-profile (five-output) value-taking options, shared by all four. *)
let public_profile_value_options =
  [ "--source"; "--out"; "--compact-out"; "--map"; "--fingerprint";
    "--blueprint" ]

(* The one wrapper each language's [compile] command uses. [legacy_values]
   are the value-taking options of the language's legacy [compile FILE]
   grammar. Returns the requested level and the remaining arguments, or the
   exit status after printing the diagnostic. *)
let parse_optimization_flags ~tool ~legacy_values args =
  let union = legacy_values @ public_profile_value_options in
  let value_options =
    if flag_position_mem "--source" ~value_options:union args then
      public_profile_value_options
    else legacy_values
  in
  match extract_optimization_flags ~value_options args with
  | Error (code, message) ->
      prerr_endline (Printf.sprintf "%s: %s" tool message);
      Error code
  | Ok _ as ok -> ok

(* [--target] / [--flat] extraction: same flag-position discipline as
   the optimization extraction above. The last [--target] wins. *)
let extract_target_flags ~value_options args =
  let rec go target flat acc = function
    | [] -> Ok (target, flat, List.rev acc)
    | "--" :: _ as rest -> Ok (target, flat, List.rev_append acc rest)
    | "--target" :: [] -> Error (2, "option '--target' needs an argument.")
    | "--target" :: value :: rest -> (
        match target_of_string_opt value with
        | Some t -> go (Some t) flat acc rest
        | None ->
            Error
              (1,
               Printf.sprintf
                 "unknown target %S (expected cardano-uplc-v3, \
                  uplcrane-v1, uplcrane-v1-ext, or uplcrane-v2)"
                 value))
    | attached :: rest
      when String.length attached > 9
           && String.sub attached 0 9 = "--target=" -> (
        let value = String.sub attached 9 (String.length attached - 9) in
        match target_of_string_opt value with
        | Some t -> go (Some t) flat acc rest
        | None ->
            Error
              (1,
               Printf.sprintf
                 "unknown target %S (expected cardano-uplc-v3, \
                  uplcrane-v1, uplcrane-v1-ext, or uplcrane-v2)"
                 value))
    | ("--flat" | "--emit-flat") :: rest -> go target true acc rest
    | opt :: value :: rest when List.mem opt value_options ->
        go target flat (value :: opt :: acc) rest
    | arg :: rest -> go target flat (arg :: acc) rest
  in
  go None false [] args

(* Said on stderr when a route finished at a level other than the one
   requested (it never reached the shared backend with the request), so a
   request can never be ignored silently. *)
let warn_if_not_applied ~tool ~requested
    (artifacts : Backend_artifacts.t option) =
  match (requested, artifacts) with
  | Some level, Some (a : Backend_artifacts.t)
    when a.effective_optimization <> level ->
      prerr_endline
        (Printf.sprintf
           "%s: warning: -O %s was not applied: this route compiled at %s"
           tool
           (Cabol_common.Optimization_level.to_string level)
           (Cabol_common.Optimization_level.to_string a.effective_optimization))
  | _ -> ()
