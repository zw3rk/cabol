(** Lower PasCard host IR → CPS ([Cps_builder] only; no [TSelect]). *)

open Cabol_backend

let span_for (name : string) : Cps_builder.span =
  Cps_builder.synthetic_span ~filename:("pascard:" ^ name) ()

let lower_expr (sp : Cps_builder.span) (e : Ast.expr) : Cabol_cps.Cps_ast.term =
  match e with
  | Ast.Unit -> Cps_builder.unit sp
  | Ast.Bool b -> Cps_builder.bool sp b
  | Ast.Int n -> Cps_builder.int sp n

let rec lower_stmt (sp : Cps_builder.span) (s : Ast.stmt) : Cabol_cps.Cps_ast.term
    =
  match s with
  | Ast.Accept -> Cps_builder.halt sp (Cps_builder.unit sp)
  | Ast.Reject msg -> Cps_builder.error sp msg
  | Ast.If (cond, then_s, else_s) ->
      Cps_builder.if_ sp (lower_expr sp cond) (lower_stmt sp then_s)
        (lower_stmt sp else_s)

let to_cps (p : Ast.program) : (Cabol_cps.Cps_ast.program, string) result =
  if String.trim p.name = "" then Error "PasCard lower: empty program name"
  else
    let sp = span_for p.name in
    let body = lower_stmt sp p.body in
    Ok (Cps_builder.program ~name:p.name ~params:p.params ~body ())
