(** Utility functions for LSP operations *)

open Cabol_common.Ast
open Lsp.Types

(** Extract symbols from AST.
    Returns a list of all symbols (variables, paragraphs, etc.) found in the program. *)
val extract_symbols : program -> Lsp_types.symbol_info list

(** Content-aware [extract_symbols]: definition ranges are UTF-16
    code-unit columns converted against [content]. *)
val extract_symbols_in_content : string -> program -> Lsp_types.symbol_info list

(** Find all references to a symbol in the AST.
    Returns a list of locations where the symbol is referenced. *)
val find_references : program -> string -> loc list

(** Find symbol definition location.
    Returns the location where the symbol is defined, if found. *)
val find_definition : program -> string -> loc option

(** Content-aware [find_definition]: the returned byte columns are
    converted back from the symbol's UTF-16 range against [content]. *)
val find_definition_in_content : string -> program -> string -> loc option

(** Extract text at a given range from document content *)
val get_text_at_range : string -> Range.t -> string option

(** Check if a position is within a location (legacy byte columns) *)
val position_in_loc : Position.t -> loc -> bool

(** Content-aware [position_in_loc]: [loc] byte columns are converted
    to UTF-16 code units against the content first. *)
val position_in_loc_in_content : string -> Position.t -> loc -> bool

(** Find identifier at position in AST.
    Returns the identifier name and its location if found. *)
val find_identifier_at_pos : program -> Position.t -> (string * loc) option

(** Content-aware [find_identifier_at_pos]: symbol ranges are UTF-16
    code-unit columns, matching LSP positions. *)
val find_identifier_at_pos_in_content :
  string -> program -> Position.t -> (string * loc) option

(** Collect all symbol definitions from AST.
    Returns a hashtable mapping symbol names to their information. *)
val collect_symbols : program -> (string, Lsp_types.symbol_info) Hashtbl.t

(** Content-aware [collect_symbols]: UTF-16 definition ranges. *)
val collect_symbols_in_content :
  string -> program -> (string, Lsp_types.symbol_info) Hashtbl.t

(** Collect all references to symbols in the AST.
    Updates the references field in the symbol_info records. *)
val collect_references : program -> (string, Lsp_types.symbol_info) Hashtbl.t -> unit

(** Content-aware [collect_references]: UTF-16 reference ranges. *)
val collect_references_in_content :
  string -> program -> (string, Lsp_types.symbol_info) Hashtbl.t -> unit

(** Build document symbols hierarchy for outline view *)
val build_document_symbols : program -> DocumentSymbol.t list

(** Content-aware [build_document_symbols]: every range is UTF-16
    code-unit columns converted against [content]. *)
val build_document_symbols_in_content :
  string -> program -> DocumentSymbol.t list

(** Format CABOL code with proper indentation *)
val format_document : string -> string

(** Decode PIC clause into human-readable type description.
    For example, PIC S9(18) returns "signed 18-digit number". *)
val pic_clause_example : string -> string

(** Get children of a data item for hover display.
    Returns the list of subordinate data entries. *)
val get_data_item_children : program -> string -> data_entry node list