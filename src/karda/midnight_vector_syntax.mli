(** Located parser selection for Karda's bounded Midnight vector source. *)
type span = Midnight_privacy_syntax.span
type expression = Midnight_privacy_syntax.expression
type statement = Midnight_privacy_syntax.statement
type lambda = Midnight_privacy_syntax.lambda
type top_declaration = Midnight_privacy_syntax.top_declaration
type export_decl = Midnight_privacy_syntax.export_decl
type program = Midnight_privacy_syntax.program
type diagnostic = Midnight_privacy_syntax.diagnostic

val parse : filename:string -> string -> (program, diagnostic list) result
val claims_source : filename:string -> source:string -> bool
