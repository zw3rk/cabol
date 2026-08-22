open Syntax
open Syntax_ast

module Core = Basic_core

type error = Syntax.error

let key name = String.lowercase_ascii name

let signer_present_name = "signer_present"
let has_signer_name = "has_signer"
let validity_starts_at_or_after_name = "validity_starts_at_or_after"
let output_paid_to_name = "output_paid_to"
let transaction_signed_by_name = "transaction_signed_by"
let transaction_validity_starts_at_or_after_name =
  "transaction_validity_starts_at_or_after"

let signer_present_arity = "ABAS-E2231"
let signer_present_list_type = "ABAS-E2232"
let signer_present_signer_type = "ABAS-E2233"
let signer_present_function_collision = "ABAS-E2234"
let validity_starts_at_or_after_arity = "ABAS-E2237"
let validity_starts_at_or_after_lower_type = "ABAS-E2238"
let validity_starts_at_or_after_deadline_type = "ABAS-E2239"
let validity_starts_at_or_after_function_collision = "ABAS-E2240"
let output_paid_to_arity = "ABAS-A4G-E-INTRINSIC-ARITY"
let output_paid_to_output_type = "ABAS-A4G-E-OUTPUT-TYPE"
let output_paid_to_beneficiary_type = "ABAS-A4G-E-BENEFICIARY-TYPE"
let transaction_signed_by_arity = "ABAS-A4G-E-SIGNER-ARITY"
let transaction_signed_by_type = "ABAS-A4G-E-SIGNER-TYPE"
let transaction_validity_arity = "ABAS-A4G-E-VALIDITY-ARITY"
let transaction_validity_deadline_type = "ABAS-A4G-E-DEADLINE-TYPE"
let output_paid_to_function_collision = "ABAS-A4G-E-FUNCTION-COLLISION"
let transaction_signed_by_function_collision =
  "ABAS-A4G-E-FUNCTION-COLLISION"
let transaction_validity_function_collision =
  "ABAS-A4G-E-FUNCTION-COLLISION"

let error_at span code message = Error { code; message; span }

let is_signer_present (callee : identifier) =
  String.equal (key callee.spelling) signer_present_name

let is_has_signer (callee : identifier) =
  String.equal (key callee.spelling) has_signer_name

let is_validity_starts_at_or_after (callee : identifier) =
  String.equal (key callee.spelling) validity_starts_at_or_after_name

let is_output_paid_to (callee : identifier) =
  String.equal (key callee.spelling) output_paid_to_name

let is_transaction_signed_by (callee : identifier) =
  String.equal (key callee.spelling) transaction_signed_by_name

let is_transaction_validity_starts_at_or_after (callee : identifier) =
  String.equal (key callee.spelling) transaction_validity_starts_at_or_after_name

let is_intrinsic callee =
  is_signer_present callee || is_has_signer callee
  || is_validity_starts_at_or_after callee
  || is_output_paid_to callee || is_transaction_signed_by callee
  || is_transaction_validity_starts_at_or_after callee

let reserved_function_collision (name : identifier) =
  if is_signer_present name then
    Some
      (signer_present_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for the SIGNER_PRESENT intrinsic"
         name.spelling)
  else if is_has_signer name then
    Some
      (transaction_signed_by_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for the HAS_SIGNER intrinsic"
         name.spelling)
  else if is_validity_starts_at_or_after name then
    Some
      (validity_starts_at_or_after_function_collision,
       Printf.sprintf
       "FUNCTION name %S is reserved for the VALIDITY_STARTS_AT_OR_AFTER intrinsic"
         name.spelling)
  else if is_output_paid_to name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for OUTPUT_PAID_TO"
         name.spelling)
  else if is_transaction_signed_by name then
    Some
      (transaction_signed_by_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for TRANSACTION_SIGNED_BY"
         name.spelling)
  else if is_transaction_validity_starts_at_or_after name then
    Some
      (transaction_validity_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER"
         name.spelling)
  else None

let is_signer_list_type = function
  | Core.List (_, Core.PaymentKeyHash, _) -> true
  | _ -> false

(* 2026-08-22 adversarial review item 4 (FC01 source values): decode a
   56-hex string literal into its 28 PaymentKeyHash bytes, so a canonical
   source can STATE the beneficiary instead of only naming a parameter.
   Reuses the shared line-DSL decoder (same 56-hex rule as the CLI route). *)
let keyhash_literal (source : Syntax_ast.expr) =
  match source.node with
  | String hex -> (
      match Cabol_backend.Residual_line_dsl.decode_hex hex with
      | Some bytes when String.length hex = 56 && Bytes.length bytes = 28 ->
          Some
            (Ok
               { Core.node = Core.Keyhash bytes; typ = Core.PaymentKeyHash;
                 span = source.span })
      | _ ->
          Some
            (error_at source.span signer_present_signer_type
               (Printf.sprintf
                  "a PaymentKeyHash literal is a quoted string of exactly 56 \
                   hexadecimal characters (28 bytes); %d characters given"
                  (String.length hex))))
  | _ -> None

(* A PosixTime deadline stated as an integer literal (posix-ms). *)
let time_literal (source : Syntax_ast.expr) =
  match source.node with
  | Integer ms ->
      Some
        (Ok
           { Core.node = Core.Time ms; typ = Core.PosixTime; span = source.span })
  | _ -> None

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
           (match keyhash_literal signer_source with
            | Some (Ok keyhash) -> Ok
                { Core.node = Core.Signer_present { signers; signer = keyhash };
                  typ = Core.Boolean; span = source.span }
            | Some (Error error) -> Error error
            | None -> (
                match check signer_source with
                | Error error -> Error error
                | Ok (signer : Core.expr) when signer.Core.typ <> Core.PaymentKeyHash ->
                    error_at signer_source.span signer_present_signer_type
                      "SIGNER_PRESENT second argument must be PaymentKeyHash"
                | Ok signer ->
                    Ok
                      ({ Core.node = Core.Signer_present { signers; signer };
                         typ = Core.Boolean; span = source.span } : Core.expr))))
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
       | Ok lower -> (
           match time_literal deadline_source with
           | Some (Ok deadline) ->
               Ok
                 { Core.node =
                     Core.Validity_starts_at_or_after { validity_lower = lower;
                                                        deadline };
                   typ = Core.Boolean; span = source.span }
           | Some (Error error) -> Error error
           | None -> (
               match check deadline_source with
               | Error error -> Error error
               | Ok (deadline : Core.expr)
                 when deadline.Core.typ <> Core.PosixTime ->
                   error_at deadline_source.span
                     validity_starts_at_or_after_deadline_type
                     "VALIDITY_STARTS_AT_OR_AFTER second argument must be PosixTime"
               | Ok deadline ->
                   Ok
                     ({ Core.node =
                          Core.Validity_starts_at_or_after
                            { validity_lower = lower; deadline };
                        typ = Core.Boolean; span = source.span } : Core.expr))))
  | _ ->
      error_at source.span validity_starts_at_or_after_arity
        (Printf.sprintf
           "VALIDITY_STARTS_AT_OR_AFTER expects exactly 2 arguments, got %d"
           (List.length arguments))

let check_call (check : check_expr) (source : Syntax_ast.expr)
    (callee : Syntax_ast.identifier) (arguments : Syntax_ast.expr list) =
  if is_signer_present callee then check_signer_present check source arguments
  else if is_has_signer callee then
    (* HAS_SIGNER(pkh) is the ScriptContext membership expression; REQUIRE
       HAS_SIGNER name remains scanner sugar for the same walk. *)
    match arguments with
    | [ signer_source ] ->
        (match check signer_source with
         | Error error -> Error error
         | Ok signer when signer.Core.typ <> Core.PaymentKeyHash ->
             error_at signer_source.span transaction_signed_by_type
               "HAS_SIGNER expects a PaymentKeyHash"
         | Ok signer ->
             Ok
               ({ Core.node = Core.Transaction_signed_by { signer };
                  typ = Core.Boolean; span = source.span } : Core.expr))
    | _ ->
        error_at source.span transaction_signed_by_arity
          "HAS_SIGNER expects exactly 1 argument"
  else if is_validity_starts_at_or_after callee then
    check_validity_starts_at_or_after check source arguments
  else if is_output_paid_to callee then
    match arguments with
    | [ output_source; beneficiary_source ] ->
        (match check output_source, check beneficiary_source with
         | Error error, _ | _, Error error -> Error error
         | Ok output, Ok beneficiary ->
             if output.Core.typ <> Core.TxOutput then
               error_at output_source.span output_paid_to_output_type
                 "OUTPUT_PAID_TO first argument must be TxOutput"
             else if beneficiary.Core.typ <> Core.PaymentKeyHash then
               error_at beneficiary_source.span output_paid_to_beneficiary_type
                 "OUTPUT_PAID_TO second argument must be PaymentKeyHash"
             else
               Ok
                 ({ Core.node = Core.Output_paid_to { output; beneficiary };
                    typ = Core.Boolean; span = source.span } : Core.expr))
    | _ ->
        error_at source.span output_paid_to_arity
          "OUTPUT_PAID_TO expects exactly 2 arguments"
  else if is_transaction_signed_by callee then
    match arguments with
    | [ signer_source ] ->
        (match check signer_source with
         | Error error -> Error error
         | Ok signer when signer.Core.typ <> Core.PaymentKeyHash ->
             error_at signer_source.span transaction_signed_by_type
               "TRANSACTION_SIGNED_BY expects a PaymentKeyHash"
         | Ok signer ->
             Ok
               ({ Core.node = Core.Transaction_signed_by { signer };
                  typ = Core.Boolean; span = source.span } : Core.expr))
    | _ ->
        error_at source.span transaction_signed_by_arity
          "TRANSACTION_SIGNED_BY expects exactly 1 argument"
  else
    match arguments with
    | [ deadline_source ] ->
        (match check deadline_source with
         | Error error -> Error error
         | Ok deadline when deadline.Core.typ <> Core.PosixTime ->
             error_at deadline_source.span transaction_validity_deadline_type
               "TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER expects PosixTime"
         | Ok deadline ->
             Ok
               ({ Core.node = Core.Transaction_validity_starts_at_or_after
                             { deadline };
                  typ = Core.Boolean; span = source.span } : Core.expr))
    | _ ->
        error_at source.span transaction_validity_arity
          "TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER expects exactly 1 argument"
