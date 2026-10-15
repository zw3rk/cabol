(** Located map source surface for CardaLog's approved Midnight C1/C2/C4/C5 map
    subset.

    The parser and lexer infrastructure is shared with the finite Boolean
    route ({!Midnight_syntax}): map sources are ordinary CardaLog
    directive/clause sources, and this module adds no new token or grammar
    production. The map grammar is identified lexically by
    {!claims_source}: a source is a map candidate when it declares the
    map-only [read_after_success] directive at statement level, unless actual
    C3 privacy markers ([host_callback] or [entry_local]) select the composed
    map/privacy route. Contract,
    cell, entry, role and argument names are never consulted here. *)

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

(** Lexically identify a CardaLog map source before any resolver runs.
    True only when a statement-level [:- read_after_success(] directive is
    present and the source does not declare an actual C3 privacy marker.
    Finite Boolean sources (which stage writes with [write_after_success/4]
    but never stage a [read_after_success]), privacy sources and Cardano
    sources are not claimed. *)
val claims_source : filename:string -> source:string -> bool
