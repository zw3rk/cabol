(* LSP Protocol helpers and type conversions.

   M18: this module once carried ~300 lines of capability factories,
   symbol-kind mappings and response builders that no code consumed (the
   server builds capabilities and responses inline via the Linol/LSP
   libraries). Only the location-range conversion is live. *)

open Lsp.Types

(* Convert CABOL AST location to LSP range *)
let range_of_loc (loc : Cabol_common.Ast.loc) : Range.t =
  (* CABOL uses 1-based lines but 0-based columns *)
  let start_pos = Position.create ~line:(loc.line_start - 1) ~character:loc.col_start in
  let end_pos = Position.create ~line:(loc.line_end - 1) ~character:loc.col_end in
  Range.create ~start:start_pos ~end_:end_pos

(* Alias for interface compatibility *)
let ast_loc_to_range = range_of_loc
