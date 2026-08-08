open Syntax
open Syntax_ast

module Core = Basic_core

type error = Syntax.error

let key name = String.lowercase_ascii name

let signer_present_name = "signer_present"
let validity_starts_at_or_after_name = "validity_starts_at_or_after"

let signer_present_arity = "ABAS-E2231"
let signer_present_list_type = "ABAS-E2232"
let signer_present_signer_type = "ABAS-E2233"
let signer_present_function_collision = "ABAS-E2234"
let validity_starts_at_or_after_arity = "ABAS-E2237"
let validity_starts_at_or_after_lower_type = "ABAS-E2238"
let validity_starts_at_or_after_deadline_type = "ABAS-E2239"
let validity_starts_at_or_after_function_collision = "ABAS-E2240"

let error_at span code message = Error { code; message; span }

let is_signer_present (callee : identifier) =
  String.equal (key callee.spelling) signer_present_name

let is_validity_starts_at_or_after (callee : identifier) =
  String.equal (key callee.spelling) validity_starts_at_or_after_name

let is_intrinsic callee =
  is_signer_present callee || is_validity_starts_at_or_after callee

let reserved_function_collision (name : identifier) =
  if is_signer_present name then
    Some
      (signer_present_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for the SIGNER_PRESENT intrinsic"
         name.spelling)
  else if is_validity_starts_at_or_after name then
    Some
      (validity_starts_at_or_after_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for the VALIDITY_STARTS_AT_OR_AFTER intrinsic"
         name.spelling)
  else None

let is_signer_list_type = function
  | Core.List (_, Core.PaymentKeyHash, _) -> true
  | _ -> false

type check_expr = Syntax_ast.expr -> (Core.expr, error) result

let check_signer_present (check : check_expr) (source : Syntax_ast.expr)
    (arguments : Syntax_ast.expr list) =
  match arguments with
  | [ signers_source; signer_source ] ->
      (match check signers_source with
       | Error error -> Error error
       | Ok (signers : Core.expr) when not (is_signer_list_type signers.Core.typ) ->
           error_at signers_source.span signer_present_list_type
             "SIGNER_PRESENT first argument must be a declared LIST OF PaymentKeyHash"
       | Ok signers ->
           (match check signer_source with
            | Error error -> Error error
            | Ok (signer : Core.expr) when signer.Core.typ <> Core.PaymentKeyHash ->
                error_at signer_source.span signer_present_signer_type
                  "SIGNER_PRESENT second argument must be PaymentKeyHash"
            | Ok signer ->
                Ok
                  ({ Core.node = Core.Signer_present { signers; signer };
                     typ = Core.Boolean; span = source.span } : Core.expr)))
  | _ ->
      error_at source.span signer_present_arity
        (Printf.sprintf "SIGNER_PRESENT expects exactly 2 arguments, got %d"
           (List.length arguments))

let check_validity_starts_at_or_after (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  match arguments with
  | [ lower_source; deadline_source ] ->
      (match check lower_source with
       | Error error -> Error error
       | Ok (lower : Core.expr) when lower.Core.typ <> Core.PosixTime ->
           error_at lower_source.span validity_starts_at_or_after_lower_type
             "VALIDITY_STARTS_AT_OR_AFTER first argument must be PosixTime"
       | Ok lower ->
           (match check deadline_source with
            | Error error -> Error error
            | Ok (deadline : Core.expr) when deadline.Core.typ <> Core.PosixTime ->
                error_at deadline_source.span
                  validity_starts_at_or_after_deadline_type
                  "VALIDITY_STARTS_AT_OR_AFTER second argument must be PosixTime"
            | Ok deadline ->
                Ok
                  ({ Core.node =
                       Core.Validity_starts_at_or_after
                         { validity_lower = lower; deadline };
                     typ = Core.Boolean; span = source.span } : Core.expr)))
  | _ ->
      error_at source.span validity_starts_at_or_after_arity
        (Printf.sprintf
           "VALIDITY_STARTS_AT_OR_AFTER expects exactly 2 arguments, got %d"
           (List.length arguments))

let check_call (check : check_expr) (source : Syntax_ast.expr)
    (callee : Syntax_ast.identifier) (arguments : Syntax_ast.expr list) =
  if is_signer_present callee then check_signer_present check source arguments
  else check_validity_starts_at_or_after check source arguments
