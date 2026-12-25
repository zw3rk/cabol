(** Debug compilation pipeline for [cabol-dap]: source (any of the thirteen
    CABOL-family languages, dispatched by extension) -> UPLC program +
    Source Map V3 + a span table.

    The sibling routes mirror [Cabol_lsp.Frontend_adapter] and the CABOL
    route mirrors [Cabol_lsp.Compile_helper] (O1 by default, the level
    that "preserves richest statement/binding .uplc.map entries" for all
    languages), without linking the LSP library (and hence without
    Lwt/Linol) into the debugger. *)

type span = {
  file : string;
  line : int; (** 1-based *)
  column : int; (** 1-based *)
  name : string option;
}
(** One mappable source position, from either a [TLocated] term wrapper
    or a Source Map V3 segment. *)

type compiled = {
  program : Cabol_uplc.Uplc_ast.program;
  source_map : string option;
  spans : span list;
  language_id : string;
  source_path : string;
}
(** A compiled program ready for the steppable CEK engine. [spans] is
    the union of term-location spans and source-map segments,
    deduplicated and sorted. *)

val frontend_of_filename : string -> string
(** Language id dispatched by file extension ([cabol] fallback). *)

val compile :
  ?opt_level:Cabol_common.Optimization_level.t ->
  ?unchecked:string list ->
  source_path:string ->
  string ->
  (compiled, string) result
(** Compile [source_path]/content in memory at [opt_level] (default O1).
    [unchecked] names check classes to turn off (CABOL route; e.g.
    ["ledger-context"] so a synthetic debugging context is accepted).
    Failures are rendered diagnostic strings, never raised. *)

val resolve_breakpoint : compiled -> file:string -> line:int -> int option
(** Resolve a requested 1-based [line] in [file] to the exact mappable
    line: the line itself when mappable, else the next mappable line
    after it in the same file, else the nearest mappable line before
    it. [None] when the file has no spans at all. *)

val mappable_lines : compiled -> file:string -> int list
(** Sorted distinct mappable 1-based lines for [file] (exact
    normalized path match). *)

val normalize_path : string -> string
(** Textual normalization collapsing [.], empty, and [..] parts. *)

val file_matches : string -> string -> bool
(** Exact match after [normalize_path] (no basename fallback). *)
