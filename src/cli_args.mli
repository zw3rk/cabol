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
  copy_dirs : string list;
  validate : bool;
  verbose : bool;
}

type command =
  | Parse of string * string list  (* filename, copy_dirs *)
  | Ast of string * string list    (* filename, copy_dirs *)
  | Cps of string * string list    (* filename, copy_dirs *)
  | Compile of compile_options
  | Preprocess of string * string list  (* filename, copy_dirs *)

val parse_args : unit -> command