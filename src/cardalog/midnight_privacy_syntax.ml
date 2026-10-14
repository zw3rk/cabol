type span = Midnight_syntax.span
type position = Midnight_syntax.position
type 'a located = 'a Midnight_syntax.located

type term = Midnight_syntax.term
type directive = Midnight_syntax.directive
type clause = Midnight_syntax.clause
type statement = Midnight_syntax.statement
type program = Midnight_syntax.program
type parse_error = Midnight_syntax.parse_error

let parse = Midnight_syntax.parse

let claims_source ~filename ~source =
  match Syntax.lex_tokens ~filename source with
  | Error _ -> false
  | Ok tokens ->
      let rec scan at_statement_start = function
        | [] -> false
        | token :: rest ->
            (match token.Syntax.kind, at_statement_start, rest with
             | Syntax.Dot, _, _ -> scan true rest
             | Syntax.Neck, true,
               name :: opening :: _
               when (match name.Syntax.kind with
                     | Syntax.Ident
                         ("host_callback" | "entry_local"
                         | "require_after_success") ->
                         true
                     | _ -> false)
                    && opening.Syntax.kind = Syntax.Left_paren ->
                 true
             | _ -> scan false rest)
      in
      scan true tokens
