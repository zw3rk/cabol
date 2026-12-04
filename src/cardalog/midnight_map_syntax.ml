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
      let has_vector =
        let rec scan = function
          | { Syntax.kind = Syntax.Neck; _ }
            :: { Syntax.kind = Syntax.Ident "argument"; _ }
            :: { Syntax.kind = Syntax.Left_paren; _ } :: rest ->
              let rec in_directive = function
                | { Syntax.kind = Syntax.Dot; _ } :: tail -> scan tail
                | { Syntax.kind = Syntax.Ident "vector"; _ } :: _ -> true
                | _ :: tail -> in_directive tail
                | [] -> false
              in in_directive rest
          | _ :: rest -> scan rest
          | [] -> false
        in scan tokens
      in
      let rec scan at_statement_start saw_privacy = function
        | [] -> saw_privacy
        | token :: rest ->
            (match token.Syntax.kind, at_statement_start, rest with
             | Syntax.Dot, _, _ -> scan true saw_privacy rest
             | Syntax.Neck, true,
               name :: opening :: _
               when opening.Syntax.kind = Syntax.Left_paren ->
                 let privacy = match name.Syntax.kind with
                   | Syntax.Ident ("host_callback" | "entry_local") -> true
                   | _ -> false in
                 scan false (saw_privacy || privacy) rest
             | _ -> scan false saw_privacy rest)
      in
      (* C3 is selected from its actual privacy declarations. A generic map
         write is never a route marker; every C1/C2/C4/C5 source continues to
         enter the map checker through read_after_success. A standalone
         insert-unit contract stages no read, so its map ledger declaration
         also selects the map checker. *)
      let has_privacy = scan true false tokens in
      if has_privacy || has_vector then false
      else
        let rec directive_has_map = function
          | [] -> false
          | token :: rest ->
              (match token.Syntax.kind with
               | Syntax.Dot -> false
               | Syntax.Ident "map" | Syntax.Ident "empty_map" -> true
               | _ -> directive_has_map rest)
        in
        let rec has_map_entry at_statement_start = function
          | [] -> false
          | token :: rest ->
              (match token.Syntax.kind, at_statement_start, rest with
               | Syntax.Dot, _, _ -> has_map_entry true rest
               | Syntax.Neck, true, name :: opening :: _
                 when name.Syntax.kind = Syntax.Ident "read_after_success"
                      && opening.Syntax.kind = Syntax.Left_paren -> true
               | Syntax.Neck, true, name :: opening :: _
                 when (name.Syntax.kind = Syntax.Ident "new_ledger"
                       || name.Syntax.kind = Syntax.Ident "ledger_state")
                      && opening.Syntax.kind = Syntax.Left_paren ->
                   if directive_has_map rest then true
                   else has_map_entry false rest
               | _ -> has_map_entry false rest)
        in
        has_map_entry true tokens
