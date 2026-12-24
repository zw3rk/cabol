(* LSP Protocol helpers and type conversions (M18: live surface only) *)

open Lsp.Types

(** UTF-8 byte column -> UTF-16 code-unit column within one line.
    Columns clamp to the line; a byte column inside a multi-byte
    codepoint counts only whole codepoints before it. *)
val utf16_col_of_utf8_byte_col : string -> int -> int

(** UTF-16 code-unit column -> UTF-8 byte column within one line.
    A column inside a surrogate pair clamps to the codepoint start. *)
val utf8_byte_col_of_utf16_col : string -> int -> int

(** Convert CABOL AST location to LSP range. Legacy content-less form:
    columns pass through as parser byte offsets. *)
val ast_loc_to_range : Cabol_common.Ast.loc -> Range.t

(** Convert CABOL AST location to LSP range (primary name) *)
val range_of_loc : Cabol_common.Ast.loc -> Range.t

(** Content-aware [range_of_loc]: parser byte columns are converted to
    UTF-16 code-unit columns against the document [content]. *)
val range_of_loc_in_content : string -> Cabol_common.Ast.loc -> Range.t
