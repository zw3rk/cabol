(** Obj-uplC facade: parse/check/lower entry points over the pure
    [cabol.obj_uplc] library (browser-safe: links only
    [(libraries zarith cabol.backend)] — no unix/yojson/midnight). *)
module Ast = Obj_uplc_ast
module Lex = Obj_uplc_lex
module Parse = Obj_uplc_parse
module Pp = Obj_uplc_pp
module Check = Obj_uplc_check
module Lower = Obj_uplc_lower

let language_id = "obj-uplc"
let language_version = "0.1.0"

let diag_of_refuse (code, sp, msg, help, related) =
  Cabol_backend.Diagnostic.error ~code ~message:msg ~primary:sp ?help ~related
    ~origin:(Ast.origin_of_code code) ~language_id ()

let parse_source ~path source =
  try Ok (Parse.parse_source ~path source)
  with Ast.Refuse (code, sp, msg, help, related) ->
    Error [ diag_of_refuse (code, sp, msg, help, related) ]

let check_source ~path source =
  try
    let p = Parse.parse_source ~path source in
    ([], Some (Check.check_program p))
  with Ast.Refuse (code, sp, msg, help, related) ->
    ([ diag_of_refuse (code, sp, msg, help, related) ], None)

let program_of_source ~path source =
  match check_source ~path source with
  | (_ds, None) -> Error _ds
  | (ds, Some ck) -> (
      try
        match Lower.program_of_checked ck with
        | Ok prog -> Ok prog
        | Error ds2 -> Error (ds @ ds2)
      with Ast.Refuse (code, sp, msg, help, related) ->
        Error [ diag_of_refuse (code, sp, msg, help, related) ])

let compile_source = Lower.compile_source

let check_diags ~path source =
  let (ds, _) = check_source ~path source in
  ds
