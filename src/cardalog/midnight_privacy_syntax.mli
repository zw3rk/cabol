(** Located privacy source surface for CardaLog's approved Midnight privacy
    subset.

    The parser and lexer infrastructure is shared with the finite Boolean
    route ({!Midnight_syntax}): privacy sources are ordinary CardaLog
    directive/clause sources, and this module adds no new token or grammar
    production. The privacy grammar is identified lexically by
    {!claims_source}: a source is a privacy candidate when it declares one of
    the privacy-only directives ([host_callback], [entry_local],
    [require_after_success]) at statement level. Board names, hash domain
    contents, guard codes and public names are never consulted here. *)

type span = Midnight_syntax.span
type position = Midnight_syntax.position
type 'a located = 'a Midnight_syntax.located

type term = Midnight_syntax.term
type directive = Midnight_syntax.directive
type clause = Midnight_syntax.clause
type statement = Midnight_syntax.statement
type program = Midnight_syntax.program
type parse_error = Midnight_syntax.parse_error

val parse : ?filename:string -> string -> (program, parse_error) result

(** Lexically identify a CardaLog privacy source before any resolver runs.
    True only when a statement-level [:- host_callback(],
    [:- entry_local(] or [:- require_after_success(] directive is present.
    Finite Boolean sources (which use [target]/[new_ledger]/[public_input]
    only) and Cardano sources are not claimed. *)
val claims_source : filename:string -> source:string -> bool
