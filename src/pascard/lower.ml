(** Lower PasCard host IR → CPS ([Cps_builder] only; no [TSelect]).

    [Seq] desugars left-hand [Require] / [RequireLovelaceLeq] /
    [RequireValueLeq] into [If]/[Accept]/[Reject] before emit.
    Value checks and constant [Eq]/[Lt]/[Le] fold entirely at lower
    time via [Cabol_kernel.Value] / host int/bool algebra. *)

open Cabol_backend
open Cabol_kernel

let span_for (name : string) : Cps_builder.span =
  Cps_builder.synthetic_span ~filename:("pascard:" ^ name) ()

(** Recursively host-fold comparisons when both sides are constant
    [Int]/[Bool]. Residual non-constant comparisons are errors (Gate 3). *)
let rec fold_expr (e : Ast.expr) : (Ast.expr, string) result =
  match e with
  | Ast.Unit | Ast.Bool _ | Ast.Int _ -> Ok e
  | Ast.Eq (a, b) -> (
      match (fold_expr a, fold_expr b) with
      | Error msg, _ | _, Error msg -> Error msg
      | Ok (Ast.Int x), Ok (Ast.Int y) -> Ok (Ast.Bool (x = y))
      | Ok (Ast.Bool x), Ok (Ast.Bool y) -> Ok (Ast.Bool (x = y))
      | Ok _, Ok _ ->
          Error
            "PasCard lower: Eq requires constant Int or Bool operands \
             (host-fold only)")
  | Ast.Lt (a, b) -> (
      match (fold_expr a, fold_expr b) with
      | Error msg, _ | _, Error msg -> Error msg
      | Ok (Ast.Int x), Ok (Ast.Int y) -> Ok (Ast.Bool (x < y))
      | Ok _, Ok _ ->
          Error
            "PasCard lower: Lt requires constant Int operands (host-fold only)")
  | Ast.Le (a, b) -> (
      match (fold_expr a, fold_expr b) with
      | Error msg, _ | _, Error msg -> Error msg
      | Ok (Ast.Int x), Ok (Ast.Int y) -> Ok (Ast.Bool (x <= y))
      | Ok _, Ok _ ->
          Error
            "PasCard lower: Le requires constant Int operands (host-fold only)")

let lower_expr (sp : Cps_builder.span) (e : Ast.expr) :
    (Cabol_cps.Cps_ast.term, string) result =
  match fold_expr e with
  | Error msg -> Error msg
  | Ok Ast.Unit -> Ok (Cps_builder.unit sp)
  | Ok (Ast.Bool b) -> Ok (Cps_builder.bool sp b)
  | Ok (Ast.Int n) -> Ok (Cps_builder.int sp n)
  | Ok (Ast.Eq _ | Ast.Lt _ | Ast.Le _) ->
      Error "PasCard lower: residual comparison after fold (internal)"

(** Rewrite [Require] so success continues as [success], failure rejects.
    Folds [Eq]/[Lt]/[Le] constants before truthiness. *)
let desugar_require (e : Ast.expr) (msg : string) (success : Ast.stmt) :
    (Ast.stmt, string) result =
  match fold_expr e with
  | Error m -> Error m
  | Ok Ast.Unit -> Ok (Ast.Reject "require unit")
  | Ok (Ast.Bool b) -> Ok (Ast.If (Ast.Bool b, success, Ast.Reject msg))
  | Ok (Ast.Int n) ->
      Ok (Ast.If (Ast.Bool (n <> 0), success, Ast.Reject msg))
  | Ok (Ast.Eq _ | Ast.Lt _ | Ast.Le _) ->
      Error
        "PasCard lower: Require condition must fold to Bool/Int/Unit"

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

(** Build host [Value.t] from lovelace + [(policy, name, amount)] assets. *)
let value_of_fixture ~(lovelace : int)
    ~(assets : (string * string * int) list) : Value.t =
  let base =
    Value.of_lovelace (Types.Lovelace.of_z (Z.of_int lovelace))
  in
  List.fold_left
    (fun v (policy, name, amt) ->
      let ac : Value.asset_class =
        {
          policy = Types.Policy_id.of_string policy;
          name = Types.Token_name.of_string name;
        }
      in
      let qty = Types.Token_amount.of_z (Z.of_int amt) in
      Value.add v (Value.singleton ac qty))
    base assets

(** Host-evaluate multi-asset [Value.leq need have]. *)
let desugar_value_leq ~(need_lovelace : int) ~(have_lovelace : int)
    ~(need_assets : (string * string * int) list)
    ~(have_assets : (string * string * int) list) ~(message : string)
    (success : Ast.stmt) : Ast.stmt =
  let need_v =
    value_of_fixture ~lovelace:need_lovelace ~assets:need_assets
  in
  let have_v =
    value_of_fixture ~lovelace:have_lovelace ~assets:have_assets
  in
  if Value.leq need_v have_v then success else Ast.Reject message

let rec lower_stmt (sp : Cps_builder.span) (s : Ast.stmt) :
    (Cabol_cps.Cps_ast.term, string) result =
  match s with
  | Ast.Accept -> Ok (Cps_builder.halt sp (Cps_builder.unit sp))
  | Ast.Reject msg -> Ok (Cps_builder.error sp msg)
  | Ast.If (cond, then_s, else_s) -> (
      match (lower_expr sp cond, lower_stmt sp then_s, lower_stmt sp else_s)
      with
      | Ok c, Ok t, Ok e -> Ok (Cps_builder.if_ sp c t e)
      | Error msg, _, _ | _, Error msg, _ | _, _, Error msg -> Error msg)
  | Ast.Require (e, msg) -> (
      (* Standalone: success → Accept *)
      match desugar_require e msg Ast.Accept with
      | Error m -> Error m
      | Ok s' -> lower_stmt sp s')
  | Ast.RequireLovelaceLeq { need; have; message } ->
      lower_stmt sp (desugar_lovelace_leq ~need ~have ~message Ast.Accept)
  | Ast.RequireValueLeq
      { need_lovelace; have_lovelace; need_assets; have_assets; message } ->
      lower_stmt sp
        (desugar_value_leq ~need_lovelace ~have_lovelace ~need_assets
           ~have_assets ~message Ast.Accept)
  | Ast.Seq (a, b) -> (
      match a with
      | Ast.Require (e, msg) -> (
          match desugar_require e msg b with
          | Error m -> Error m
          | Ok s' -> lower_stmt sp s')
      | Ast.RequireLovelaceLeq { need; have; message } ->
          lower_stmt sp (desugar_lovelace_leq ~need ~have ~message b)
      | Ast.RequireValueLeq
          {
            need_lovelace;
            have_lovelace;
            need_assets;
            have_assets;
            message;
          } ->
          lower_stmt sp
            (desugar_value_leq ~need_lovelace ~have_lovelace ~need_assets
               ~have_assets ~message b)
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
