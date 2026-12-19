(** CardaQL's public source-to-IR and source-to-UPLC entry points. *)
let language_id = "cardaql"
let language_version = "0.8.0"
module Ast = Cardaql_ast
module Lex = Cardaql_lex
module Parse = Cardaql_parse
module Lower = Cardaql_lower
let program_of_source = Lower.program_of_source
let check_source = Lower.check_source
let compile_source = Lower.compile_source
