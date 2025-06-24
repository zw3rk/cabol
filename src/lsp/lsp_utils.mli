(** Utility functions for LSP operations *)

open Cabol_common.Ast
open Lsp.Types

(** Extract text at a given range from document content *)
val get_text_at_range : string -> Range.t -> string option

(** Check if a position is within a location *)
val position_in_loc : Position.t -> loc -> bool

(** Find identifier at position in AST.
    Returns the identifier name and its location if found. *)
val find_identifier_at_pos : program -> Position.t -> (string * loc) option

(** Collect all symbol definitions from AST.
    Returns a hashtable mapping symbol names to their information. *)
val collect_symbols : program -> (string, Lsp_state.symbol_info) Hashtbl.t

(** Collect all references to symbols in the AST.
    Updates the references field in the symbol_info records. *)
val collect_references : program -> (string, Lsp_state.symbol_info) Hashtbl.t -> unit

(** Build document symbols hierarchy for outline view *)
val build_document_symbols : program -> DocumentSymbol.t list

(** Format CABOL code with proper indentation *)
val format_document : string -> string