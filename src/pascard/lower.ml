(** Lower PasCard host IR → CPS ([Cps_builder] only; no [TSelect]).

    [Seq] desugars left-hand [Require] / [RequireLovelaceLeq] into
    [If]/[Accept]/[Reject] before emit. [RequireLovelaceLeq] is resolved
    entirely at lower time via [Cabol_kernel.Value]. *)

open Cabol_backend
open Cabol_kernel

let span_for (name : string) : Cps_builder.span =
  Cps_builder.synthetic_span ~filename:("pascard:" ^ name) ()

let lower_expr (sp : Cps_builder.span) (e : Ast.expr) : Cabol_cps.Cps_ast.term =
  match e with
  | Ast.Unit -> Cps_builder.unit sp
  | Ast.Bool b -> Cps_builder.bool sp b
  | Ast.Int n -> Cps_builder.int sp n

(** Rewrite [Require] so success continues as [success], failure rejects. *)
let desugar_require (e : Ast.expr) (msg : string) (success : Ast.stmt) :
    Ast.stmt =
  match e with
  | Ast.Unit -> Ast.Reject "require unit"
  | Ast.Bool b -> Ast.If (Ast.Bool b, success, Ast.Reject msg)
  | Ast.Int n -> Ast.If (Ast.Bool (n <> 0), success, Ast.Reject msg)

(** Host-evaluate lovelace leq; success continues as [success]. *)
let desugar_lovelace_leq ~(need : int) ~(have : int) ~(message : string)
    (success : Ast.stmt) : Ast.stmt =
  let need_v =
    Value.of_lovelace (Types.Lovelace.of_z (Z.of_int need))
  in
  let have_v =
    Value.of_lovelace (Types.Lovelace.of_z (Z.of_int have))
  in
  if Value.leq need_v have_v then success else Ast.Reject message

let rec lower_stmt (sp : Cps_builder.span) (s : Ast.stmt) :
    (Cabol_cps.Cps_ast.term, string) result =
  match s with
  | Ast.Accept -> Ok (Cps_builder.halt sp (Cps_builder.unit sp))
  | Ast.Reject msg -> Ok (Cps_builder.error sp msg)
  | Ast.If (cond, then_s, else_s) -> (
      match (lower_stmt sp then_s, lower_stmt sp else_s) with
      | Ok t, Ok e ->
          Ok (Cps_builder.if_ sp (lower_expr sp cond) t e)
      | Error msg, _ | _, Error msg -> Error msg)
  | Ast.Require (e, msg) ->
      (* Standalone: success → Accept *)
      lower_stmt sp (desugar_require e msg Ast.Accept)
  | Ast.RequireLovelaceLeq { need; have; message } ->
      lower_stmt sp (desugar_lovelace_leq ~need ~have ~message Ast.Accept)
  | Ast.Seq (a, b) -> (
      match a with
      | Ast.Require (e, msg) -> lower_stmt sp (desugar_require e msg b)
      | Ast.RequireLovelaceLeq { need; have; message } ->
          lower_stmt sp (desugar_lovelace_leq ~need ~have ~message b)
      | Ast.Accept -> lower_stmt sp Ast.Accept (* ignore b *)
      | Ast.Reject m -> lower_stmt sp (Ast.Reject m)
      | Ast.If _ | Ast.Seq _ ->
          Error
            "PasCard lower: Seq left must be Require*|Accept|Reject for now")

let to_cps (p : Ast.program) : (Cabol_cps.Cps_ast.program, string) result =
  if String.trim p.name = "" then Error "PasCard lower: empty program name"
  else
    let sp = span_for p.name in
    match lower_stmt sp p.body with
    | Error msg -> Error msg
    | Ok body -> Ok (Cps_builder.program ~name:p.name ~params:p.params ~body ())
