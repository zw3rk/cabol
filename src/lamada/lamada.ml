(** LamAda facade: parse/check/expand/lower entry points over the pure
    [cabol.lamada] library (browser-safe: no [unix]/[yojson]). *)
module Ast = Lamada_ast
module Lex = Lamada_lex
module Parse = Lamada_parse
module Pp = Lamada_pp
module Expand = Lamada_expand
module Prelude = Lamada_prelude
module Check = Lamada_check
module Lower = Lamada_lower

let language_id = "lamada"
let language_version = "0.1.0"

let diag_of_refuse (code, sp, msg, help, related) =
  Cabol_backend.Diagnostic.error ~code ~message:msg ~primary:sp ?help ~related
    ~origin:Cabol_backend.Diagnostic.Parser ~language_id ()

let parse_source ~path source =
  try Ok (Parse.parse_source ~path source)
  with Ast.Refuse (code, sp, msg, help, related) -> Error [ diag_of_refuse (code, sp, msg, help, related) ]

let expand_source ~path source =
  try
    let p = Parse.parse_source ~path source in
    Ok (Expand.expand_decls p.Ast.prog_decls, p)
  with Ast.Refuse (code, sp, msg, help, related) -> Error [ diag_of_refuse (code, sp, msg, help, related) ]

let check_source ~path source =
  try
    let p = Parse.parse_source ~path source in
    let expanded = Expand.expand_decls p.Ast.prog_decls in
    ([], Some (Check.check_program p.Ast.prog_name expanded p.Ast.prog_span))
  with Ast.Refuse (code, sp, msg, help, related) ->
    ([ diag_of_refuse (code, sp, msg, help, related) ], None)

let program_of_source ~path source =
  match check_source ~path source with
  | (ds, None) -> Error ds
  | (_ds, Some ck) -> Lower.program_of_checked ck

let compile_source = Lower.compile_source

let check_diags ~path source =
  let (ds, _) = check_source ~path source in
  ds
