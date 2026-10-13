(** Shared source-file CLI for Midnight frontend executables. Parsing and source
    admission are delegated to the owning frontend; this module only admits the
    immutable checked contract into the shared product service. *)
type command = Check | Compile

type options = {
  command : command;
  source_path : string;
  output_dir : string option;
  common : Midnight_product_cli.common;
}

type parse_error = { message : string; json : bool }
type parse_result = Parsed of options | Help of string | Error of parse_error

val parse : string list -> parse_result

val run :
  check_source:(filename:string -> source:string ->
    (Cabol_midnight.Checked_input.checked,
     Cabol_midnight.Checked_input.diagnostic list) result) ->
  string list -> int
