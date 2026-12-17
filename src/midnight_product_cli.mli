(** Grammar for the Midnight product commands. Parsing has no provider or
    filesystem side effects. Argument values are never copied into errors. *)

type common = {
  profile_path : string option;
  network : string option;
  state_directory : string option;
  witness_config_path : string option;
  timeout_seconds : int option;
  json : bool;
  zkir_version : string option;
  ledger_version : string option;
  ir_major : int option;
}

type contract_action =
  | Read
  | Describe
  | Call of { entrypoint : string; arguments : string list;
              arguments_file : string option }

type command =
  | Check of { path : string; scenarios_file : string option;
               copy_dirs : string list; common : common }
  | Deploy of { bundle : string; common : common }
  | Contract of { address : string; package : string option;
                  action : contract_action; common : common }
  | Transaction of { operation_id : string; resume : bool; common : common }

type parse_result = Unhandled | Parsed of command | Help of string | Error of string

val parse : string list -> parse_result
val common : command -> common
val help : string

(** Uniform [<lang> midnight [FLAGS] FILE] grammar shared by all five
    binaries. Flags may appear before or after FILE. An optional leading
    [midnight] token and an optional [check]/[compile] subcommand are
    accepted; without a subcommand the route is direct: a directory FILE
    is a bundle to check/prove, a regular FILE is a source to admit and
    lower. [--prove] takes an optional scenarios value: the following
    token is consumed only when FILE is already seen or it ends in
    [.json]; bare [--prove] is recorded as [Prove_bare]. *)
type midnight_format = Compact | Zkir | Abi | Json | Bundle | All

type midnight_prove = No_prove | Prove_bare | Prove_file of string

type midnight_mode = MCheck | MCompile | MDirect

type midnight_direct = {
  mode : midnight_mode;
  source_path : string;
  output_dir : string option;
  format : midnight_format option;
  prove : midnight_prove;
  verify : bool;
  common : common;
}

type midnight_parse_result =
  | MParsed of midnight_direct
  | MHelp of string
  | MError of { message : string; json : bool }

val parse_midnight_direct : string list -> midnight_parse_result
val midnight_format_name : midnight_format -> string
val midnight_help : string
