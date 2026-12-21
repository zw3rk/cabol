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

let language_version = "0.8.0"

let compile_source = Lower.compile_source

(** All diagnostics of the [spada check] route (parse + nominal check
    + SPARK flow + VC classification). Shared by LSP/DAP frontends. *)
let check_diags ~path source =
  let (ds, ck_opt) = check_source ~path source in
  match ck_opt with
  | None -> ds
  | Some ck ->
      let report = Vc.generate_and_prove ck in
      ds @ Flow.check_flow ck @ report.Vc.diags

(** [Cardano_ir.program] for a source package (parse -> check -> flow
    -> VC -> lower), the sibling-frontend seam used by DAP/LSP. *)
let program_of_source ~path source =
  match parse_source ~path source with
  | Error ds -> Error ds
  | Ok _ -> (
      let (ds, ck_opt) = check_source ~path source in
      match ck_opt with
      | None -> Error ds
      | Some ck ->
          let report = Vc.generate_and_prove ck in
          let all = ds @ Flow.check_flow ck @ report.Vc.diags in
          if Cabol_backend.Diagnostic.has_error all then Error all
          else
            match Lower.program_of_ck Vc.Erase_proven report ck with
            | Ok prog -> Ok prog
            | Error ds2 -> Error (all @ ds2))
