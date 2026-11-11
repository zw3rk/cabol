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
