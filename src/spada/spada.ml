(** SPADA facade: parse/check/flow entry points over the pure
    [cabol.spada] library (browser-safe: no [unix]/[yojson]). *)
module Ast = Spada_ast
module Lex = Spada_lex
module Parse = Spada_parse
module Pp = Spada_pp
module Prelude = Spada_prelude
module Check = Spada_check
module Flow = Spada_flow
module Vc = Spada_vc
module Lower = Spada_lower

let language_id = "spada"

let parse_source ~path source =
  try Ok (Parse.parse_source ~path source)
  with
  | Spada_ast.Refuse (code, sp, msg) ->
      Error
        [ Cabol_backend.Diagnostic.error ~code ~message:msg ~primary:sp
            ~origin:Cabol_backend.Diagnostic.Parser ~language_id:"spada" () ]

let check_source ~path source = Check.check_source ~path source
let flow_source ~path source = Flow.check_source ~path source

let flow_program ck = Flow.check_flow ck
let wire_ty ck name = Check.wire_ty ck name
let vc_program ck = Vc.generate_and_prove ck
