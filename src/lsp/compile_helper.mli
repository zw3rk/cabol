(** In-memory CABOL → UPLC compile, used by the LSP's
    [cabol.compileToUplc] executeCommand handler. *)

type ok = {
  uplc : string;
  sourcemap : string;
}

type error =
  | Parse_error of Cabol_parser.Parse.parse_error
  | Cps_error of string
  | Codegen_error of string

(** Compile the given source content as if it were [filename]. Returns
    the textual UPLC plus the Source Map V3 JSON, or an [error] tagging
    which stage failed. Always uses O1; no validator chain (the LSP
    [Diagnostics.analyze_document] already runs the full chain on
    document changes). *)
val compile_to_uplc :
  filename:string -> string -> (ok, error) result
