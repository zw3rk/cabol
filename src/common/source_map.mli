(** Source map generation for CABOL to UPLC compilation *)

type source_loc = {
  file: string;
  start_line: int;
  start_col: int;
  end_line: int;
  end_col: int;
}

type source_info = {
  loc: source_loc;
  original_name: string option;  (* CABOL identifier *)
  context: string option;         (* e.g., "IF statement", "COMPUTE" *)
}

type mapping = {
  generated_line: int;
  generated_col: int;
  source: source_info;
}

type t

(** Annotated type that carries source location *)
type 'a with_loc = {
  node: 'a;
  source: source_info option;
}

(** Create an empty source map *)
val create : output_file:string -> source_files:string list -> t

(** Add a mapping *)
val add_mapping : t -> generated_line:int -> generated_col:int -> source_info:source_info -> t

(** Convert source map to JSON *)
val to_json : t -> string

(** Write source map to file *)
val write_to_file : t -> string -> unit