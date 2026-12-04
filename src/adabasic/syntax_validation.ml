open Syntax
open Syntax_ast

module String_map = Map.Make (String)

type error = Syntax.error

let duplicate_declaration = "ABAS-E2102"
let undefined_identifier = "ABAS-E2103"

let error_at span code message = Error { code; message; span }

let declaration_name = function
  | Dim (name, _) | Dim_init (name, _, _) | Let (name, _) | Const (name, _)
  | Typed_const (name, _, _) -> name

let rec collect_items declared = function
  | [] -> Ok declared
  | Declaration declaration :: rest ->
      let name = declaration_name declaration.node in
      let key = String.lowercase_ascii name.spelling in
      if String_map.mem key declared then
        error_at name.span duplicate_declaration
          (Printf.sprintf "duplicate declaration %S" name.spelling)
      else collect_items (String_map.add key () declared) rest
  | Statement statement :: rest ->
      (match collect_statement declared statement.node with
       | Error error -> Error error
       | Ok declared -> collect_items declared rest)

and collect_statement declared = function
  | Require _ | Accept | Reject _ | Assign _ -> Ok declared
  (* Lane M-A: COMPUTE declares its name for the rest of the block (a
     duplicate name is the same duplicate-declaration defect as DIM). *)
  | Compute (name, _, _) ->
      let key = String.lowercase_ascii name.spelling in
      if String_map.mem key declared then
        error_at name.span duplicate_declaration
          (Printf.sprintf "duplicate declaration %S" name.spelling)
      else Ok (String_map.add key () declared)
  | Sum_into (_, name) ->
      if String_map.mem (String.lowercase_ascii name.spelling) declared then Ok declared
      else error_at name.span undefined_identifier
        (Printf.sprintf "undefined identifier %S" name.spelling)
  | For_each (name, _, body) ->
      let body_declared =
        String_map.add (String.lowercase_ascii name.spelling) () declared
      in
      (match collect_items body_declared body.items with
       | Error error -> Error error
       | Ok _ -> Ok declared)
  | If (_, then_block, else_block) ->
      (match collect_items declared then_block.items with
       | Error error -> Error error
       | Ok declared -> collect_items declared else_block.items)
  | Select (_, cases, otherwise) ->
      let rec collect_cases declared = function
        | [] ->
            (match otherwise with
             | None -> Ok declared
             | Some arm -> collect_items declared arm.body.items)
        | (arm : case_arm) :: rest ->
            (match collect_items declared arm.body.items with
             | Error error -> Error error
             | Ok declared -> collect_cases declared rest)
      in
      collect_cases declared cases
  | With_as (_, _, body) -> collect_items declared body.items
  | Match_as (_, arms, default_arm) ->
      let rec collect_arms declared = function
        | [] -> collect_items declared default_arm.body.items
        | (arm : match_arm) :: rest ->
            (match collect_items declared arm.body.items with
             | Error error -> Error error
             | Ok declared -> collect_arms declared rest)
      in
      collect_arms declared arms

let rec validate_items declared = function
  | [] -> Ok ()
  | Declaration declaration :: rest ->
      (match declaration.node with
       | Dim _ -> validate_items declared rest
       | Let (_, expression) | Const (_, expression)
       | Typed_const (_, _, expression) ->
           (match validate_expr declared expression with
            | Error error -> Error error
            | Ok () -> validate_items declared rest)
       (* Route landing 2026-10-03 lane QR-A: the initialized DIM's
          initializer is validated like any expression here (the PROGRAM
          envelope's static pass); the checked contract routes gate the
          whole form with ABAS-E2279. *)
       | Dim_init (_, _, expression) ->
           (match validate_expr declared expression with
            | Error error -> Error error
            | Ok () -> validate_items declared rest))
  | Statement statement :: rest ->
      (match validate_statement declared statement.node with
       | Error error -> Error error
       | Ok () -> validate_items declared rest)

and validate_statement declared = function
  | Require expression -> validate_expr declared expression
  | Accept | Reject _ -> Ok ()
  | Assign (_, expression) -> validate_expr declared expression
  | Compute (_, _, expression) -> validate_expr declared expression
  | Sum_into (expression, _) -> validate_expr declared expression
  | For_each (name, iterable, body) ->
      (match validate_expr declared iterable with
       | Error error -> Error error
       | Ok () ->
           validate_items
             (String_map.add (String.lowercase_ascii name.spelling) () declared)
             body.items)
  | If (condition, then_block, else_block) ->
      (match validate_expr declared condition with
       | Error error -> Error error
       | Ok () ->
           (match validate_items declared then_block.items with
            | Error error -> Error error
            | Ok () -> validate_items declared else_block.items))
  | Select (scrutinee, cases, otherwise) ->
      (match validate_expr declared scrutinee with
       | Error error -> Error error
       | Ok () ->
           let rec validate_cases = function
             | [] ->
                 (match otherwise with
                  | None -> Ok ()
                  | Some arm -> validate_items declared arm.body.items)
             | (arm : case_arm) :: rest ->
                 (match validate_items declared arm.body.items with
                  | Error error -> Error error
                  | Ok () -> validate_cases rest)
           in
           validate_cases cases)
  | With_as (path, _, body) ->
      (match validate_expr declared path with
       | Error error -> Error error
       | Ok () -> validate_items declared body.items)
  | Match_as (path, arms, default_arm) ->
      (match validate_expr declared path with
       | Error error -> Error error
       | Ok () ->
           let rec validate_arms = function
             | [] -> validate_items declared default_arm.body.items
             | (arm : match_arm) :: rest ->
                 (match validate_items declared arm.body.items with
                  | Error error -> Error error
                  | Ok () -> validate_arms rest)
           in
           validate_arms arms)

and validate_expr declared expression =
  match expression.node with
  | Integer _ | Boolean _ | String _ | Transaction_outputs _ -> Ok ()
  | Identifier name ->
      let key = String.lowercase_ascii name.spelling in
      if String_map.mem key declared then Ok ()
      else
        error_at name.span undefined_identifier
          (Printf.sprintf "undefined identifier %S" name.spelling)
  | Field_projection (expression, _) -> validate_expr declared expression
  | Call (_, arguments) ->
      let rec validate_arguments = function
        | [] -> Ok ()
        | argument :: rest ->
            (match validate_expr declared argument with
             | Error error -> Error error
             | Ok () -> validate_arguments rest)
      in
      validate_arguments arguments
  | Parenthesized expression | Unary (_, expression) ->
      validate_expr declared expression
  | Binary (_, left, right) | Membership (left, right) ->
      (match validate_expr declared left with
       | Error error -> Error error
       | Ok () -> validate_expr declared right)

let validate program =
  match collect_items String_map.empty program.items with
  | Error error -> Error error
  | Ok declared ->
      (match validate_items declared program.items with
       | Error error -> Error error
       | Ok () -> Ok program)
