(** CardaLog lexer: Edinburgh / ISO Prolog tokens with source locations.

    Spans use [Diagnostic.loc]: 1-based lines, 0-based columns, end column
    exclusive. The lexer only reports lexical errors ([CLOG-E1001]); the
    refused-drift vocabulary ([!], [assertz], [FACT], ...) is policed by the
    parser so the located diagnostic names the construct. *)

type loc = Cabol_backend.Diagnostic.loc

type kind =
  | Atom of string  (** [foo], or a symbolic atom such as [=:=] or [\+]. *)
  | Quoted of string  (** ['text'] (quotes removed, [''] unescaped). *)
  | Var of string  (** [Name], [_Name] or [_]. *)
  | Int of Z.t
  | Str of string  (** ["text"]. *)
  | Lparen
  | Rparen
  | Lbracket
  | Rbracket
  | Comma
  | Bar
  | Semi
  | Cut  (** [!]. *)
  | End  (** The clause-terminating full stop. *)
  | Eof

type token = {
  kind : kind;
  loc : loc;
  layout_before : bool;
      (** Whitespace or a comment precedes the token; a functor's [(]
          must have [layout_before = false]. *)
}

(** Tokenise a whole source. The final token is [Eof]. *)
val lex :
  filename:string -> string -> (token list, Cabol_backend.Diagnostic.t) result
