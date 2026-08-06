(** AdaBasic BasicIR — thin host DSL for REQUIRE-shaped prototypes.

    Distinct from PasCard [Ast]/[Lower]: module name [Basic_ir], constructs
    [Dim] / [Require] / [Accept] / [Reject], host-fold of constant
    comparisons. Surface flavour (later): [DIM x AS INT], [REQUIRE x > 0].

    Not a full language. Host-folds where possible, then emits
    [Cps_builder] Accept/Reject under [No_fields]. *)

open Cabol_backend

(** Host types for Dim (later map onto [Cabol_kernel.Types]). *)
type host_type =
  | TInt
  | TBool

type expr =
  | Lit_int of int
  | Lit_bool of bool
  | Var of string
  | Gt of expr * expr
  | Ge of expr * expr
  | Eq of expr * expr

type stmt =
  | Accept
  | Reject of string
  | Dim of {
      name : string;
      ty : host_type;
      init : expr;
      body : stmt;
    }
  | Require of { cond : expr; message : string; cont : stmt }

type program = {
  name : string;
  params : string list;
  body : stmt;
}

type env = (string * expr) list

let span_for (name : string) : Cps_builder.span =
  Cps_builder.synthetic_span ~filename:("adabasic:" ^ name) ()

let lookup (env : env) (x : string) : expr option =
  List.find_map
    (fun (y, e) -> if String.equal x y then Some e else None)
    env

(** Host-fold expressions to literals when every operand is known. *)
let rec fold_expr (env : env) (e : expr) : (expr, string) result =
  match e with
  | Lit_int _ | Lit_bool _ -> Ok e
  | Var x -> (
      match lookup env x with
      | Some e' -> fold_expr env e'
      | None ->
          Error
            (Printf.sprintf
               "AdaBasic Basic_ir: unbound or non-foldable variable %S" x))
  | Gt (a, b) -> (
      match (fold_expr env a, fold_expr env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Lit_int x), Ok (Lit_int y) -> Ok (Lit_bool (x > y))
      | Ok _, Ok _ ->
          Error "AdaBasic Basic_ir: Gt requires Int operands")
  | Ge (a, b) -> (
      match (fold_expr env a, fold_expr env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Lit_int x), Ok (Lit_int y) -> Ok (Lit_bool (x >= y))
      | Ok _, Ok _ ->
          Error "AdaBasic Basic_ir: Ge requires Int operands")
  | Eq (a, b) -> (
      match (fold_expr env a, fold_expr env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Lit_int x), Ok (Lit_int y) -> Ok (Lit_bool (x = y))
      | Ok (Lit_bool x), Ok (Lit_bool y) -> Ok (Lit_bool (x = y))
      | Ok _, Ok _ ->
          Error "AdaBasic Basic_ir: Eq requires matching Int/Bool operands")

(** Fold a program body to Accept or Reject (host decision). *)
let rec fold_stmt (env : env) (s : stmt) : (stmt, string) result =
  match s with
  | Accept -> Ok Accept
  | Reject msg -> Ok (Reject msg)
  | Dim { name; ty = _; init; body } -> (
      match fold_expr env init with
      | Error m -> Error m
      | Ok init' -> fold_stmt ((name, init') :: env) body)
  | Require { cond; message; cont } -> (
      match fold_expr env cond with
      | Error m -> Error m
      | Ok (Lit_bool true) -> fold_stmt env cont
      | Ok (Lit_bool false) -> Ok (Reject message)
      | Ok (Lit_int n) ->
          if n <> 0 then fold_stmt env cont else Ok (Reject message)
      | Ok (Var _ | Gt _ | Ge _ | Eq _) ->
          Error "AdaBasic Basic_ir: Require condition did not fold to literal")

let to_cps (p : program) : (Cabol_cps.Cps_ast.program, string) result =
  if String.trim p.name = "" then Error "AdaBasic Basic_ir: empty program name"
  else
    let sp = span_for p.name in
    match fold_stmt [] p.body with
    | Error m -> Error m
    | Ok Accept ->
        let body = Cps_builder.halt sp (Cps_builder.unit sp) in
        Ok (Cps_builder.program ~name:p.name ~params:p.params ~body ())
    | Ok (Reject msg) ->
        let body = Cps_builder.error sp msg in
        Ok (Cps_builder.program ~name:p.name ~params:p.params ~body ())
    | Ok (Dim _ | Require _) ->
        Error "AdaBasic Basic_ir: residual Dim/Require after fold (internal)"

(** Compile a fully host-folded BasicIR program through the pure backend. *)
let compile_program ?config (p : program) : Compile.compile_outcome =
  let config =
    Option.value config ~default:(
      let c = Backend_config.default () in
      {
        c with
        language_id = "adabasic";
        language_version = "0.0.0";
        compiler_version = "adabasic-basic-ir";
        deterministic_seed = "adabasic-basic-ir";
        emit_source_map = false;
      })
  in
  match to_cps p with
  | Error msg ->
      {
        Compile.artifacts = None;
        diagnostics =
          [
            Diagnostic.error ~code:"ADABASIC-E001" ~message:msg
              ~origin:Diagnostic.Lowering ~language_id:"adabasic" ();
          ];
      }
  | Ok program ->
      let input : Backend_input.t =
        {
          program;
          source_files = [];
          field_strategy = No_fields;
          language_id = "adabasic";
          language_version = "0.0.0";
          purpose = Some Cabol_kernel.Script_context.Spending;
          source_map_locs = None;
        }
      in
      Compile.compile_from_cps config input

(** Fixture: [DIM x AS INT = n; REQUIRE x > 0; ACCEPT]. *)
let require_positive ~(name : string) ~(x : int) : program =
  {
    name;
    params = [ "ctx" ];
    body =
      Dim
        {
          name = "x";
          ty = TInt;
          init = Lit_int x;
          body =
            Require
              {
                cond = Gt (Var "x", Lit_int 0);
                message = "REQUIRE x > 0 failed";
                cont = Accept;
              };
        };
  }
