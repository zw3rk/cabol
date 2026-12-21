(** Forthano facade: parse/check/lower entry points over the pure
    [cabol.forthano] library (browser-safe: [zarith] + [cabol.backend]
    only, no direct [unix]/[yojson]). *)
module Ast = Forthano_ast
module Lex = Forthano_lex
module Parse = Forthano_parse
module Check = Forthano_check
module Lower = Forthano_lower

let language_id = "forthano"
let language_version = "0.8.0"

let parse_source ~path source =
  try Ok (Parse.parse_source ~path source)
  with
  | Forthano_ast.Refuse (code, sp, msg) ->
      Error
        [ Cabol_backend.Diagnostic.error ~code ~message:msg ~primary:sp
            ~origin:Cabol_backend.Diagnostic.Parser ~language_id:"forthano" () ]

let check_source ~path source = Check.check_source ~path source

let check_diags ~path source =
  let (ds, _ck) = check_source ~path source in
  ds

let program_of_source ~path source =
  match parse_source ~path source with
  | Error ds -> Error ds
  | Ok _ ->
      let (ds, ck_opt) = check_source ~path source in
      (match ck_opt with
      | None -> Error ds
      | Some _ when Cabol_backend.Diagnostic.has_error ds -> Error ds
      | Some ck -> Lower.build_program ck)

let compile_source = Lower.compile_source

(** [INVARIANT ... ;] declarations preserved by the parser for Wave 3
    Blaster hooks. *)
let invariants_of = function
  | Ast.{ prog_invariants; _ } -> prog_invariants
