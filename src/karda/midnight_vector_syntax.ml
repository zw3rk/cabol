module P = Midnight_privacy_syntax

type span = P.span
type expression = P.expression
type statement = P.statement
type lambda = P.lambda
type top_declaration = P.top_declaration
type export_decl = P.export_decl
type program = P.program
type diagnostic = P.diagnostic

let parse = P.parse

let claims_source ~filename:_ ~source =
  match Midnight_lex.lex source with
  | Error _ -> false
  | Ok tokens ->
      let has_import = List.exists (fun (token : Midnight_lex.ltoken) ->
        token.tok = Midnight_lex.TIdent "imports") tokens in
      let has_vector_entry = List.exists (fun (token : Midnight_lex.ltoken) ->
        token.tok = Midnight_lex.TIdent "vectorEntry") tokens in
      has_import && has_vector_entry
