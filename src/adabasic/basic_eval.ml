module String_map = Map.Make (String)
(* M33: moved out of the shipped cabol.adabasic library into the
   test-support library (test-only evaluator). [Cabol_adabasic] is opened
   for the sibling modules that used to be library-local. *)
open Cabol_adabasic
open Basic_eval_validation

type decision = Accepted | Rejected of string

type tx_output = { payment_credential : string; lovelace : Z.t }

type value =
  | Integer of Z.t
  | Boolean of bool
  | ByteString of string
  | PaymentKeyHash of string
  | TxId of string
  | Credential of string
  | PosixTime of Z.t
  | Lovelace of Z.t
  | TxOutput of tx_output
  | Enum of { type_name : string; constructor : string }
  | Record of { type_name : string; fields : (string * value) list }
  | List of { type_name : string; elements : value list; max_size : Z.t }

type trace_event =
  | Statement of { id : int; span : Syntax.span; label : string }
  | Function_enter of { name : string; span : Syntax.span; depth : int }
  | Function_return of { name : string; span : Syntax.span; depth : int }

type error = {
  code : string;
  span : Syntax.span;
  message : string;
  trace : trace_event list;
}

type execution = { decision : decision; trace : trace_event list }

type transaction_context = {
  signer_bytes : string list;
  validity_lower : Z.t;
  outputs : tx_output list;
}

let invalid_max_call_depth = "ABAS-EVAL-MAX-CALL-DEPTH"
let unknown_validator = "ABAS-EVAL-UNKNOWN-VALIDATOR"
let validator_arity_mismatch = "ABAS-EVAL-VALIDATOR-ARITY"
let invalid_injected_value = "ABAS-EVAL-INJECTION"
let malformed_core = "ABAS-EVAL-MALFORMED-CORE"
let unassigned_dim = "ABAS-EVAL-UNASSIGNED-DIM"
let second_assignment = "ABAS-EVAL-SECOND-ASSIGNMENT"
let immutable_assignment = "ABAS-EVAL-IMMUTABLE-ASSIGNMENT"
let divide_by_zero = "ABAS-EVAL-DIVIDE-BY-ZERO"
let call_depth_exceeded = "ABAS-EVAL-CALL-DEPTH"
let missing_terminal = "ABAS-EVAL-MISSING-TERMINAL"
let require_failed_message = "REQUIRE failed"

let key = String.lowercase_ascii

let trace_event_to_string = function
  | Statement { id; span; label } ->
      Printf.sprintf "statement#%d@%d:%d:%s" id span.start.line
        span.start.column label
  | Function_enter { name; span; depth } ->
      Printf.sprintf "call-enter:%s@%d:%d:d%d" name span.start.line
        span.start.column depth
  | Function_return { name; span; depth } ->
      Printf.sprintf "call-return:%s@%d:%d:d%d" name span.start.line
        span.start.column depth

let error_to_string error =
  let p = error.span.start in
  let trace =
    match error.trace with
    | [] -> ""
    | events ->
        " trace="
        ^ String.concat ">" (List.map trace_event_to_string events)
  in
  Printf.sprintf "%s:%d:%d: [%s] %s%s" p.filename p.line p.column error.code
    error.message trace

type slot = Unassigned of Basic_core.binding | Assigned of Basic_core.binding * value
type environment = slot String_map.t
type outcome = Continue of environment | Halt of decision

let fail trace span code message =
  Error { code; span; message; trace = List.rev trace }

let ok trace value = Ok (value, trace)

let normalize_value declarations expected value span trace =
  let bad message = fail trace span invalid_injected_value message in
  let rec normalize expected value =
    match expected, value with
    | Basic_core.Integer, Integer n -> Ok (Integer n, trace)
    | Basic_core.Boolean, Boolean b -> Ok (Boolean b, trace)
    | Basic_core.ByteString, ByteString s -> Ok (ByteString s, trace)
    | Basic_core.PaymentKeyHash, PaymentKeyHash s -> Ok (PaymentKeyHash s, trace)
    | Basic_core.TxId, TxId s -> Ok (TxId s, trace)
    | Basic_core.Credential, Credential s -> Ok (Credential s, trace)
    | Basic_core.PosixTime, PosixTime n -> Ok (PosixTime n, trace)
    | Basic_core.Lovelace, Lovelace n when Z.sign n >= 0 ->
        Ok (Lovelace n, trace)
    | Basic_core.TxOutput, TxOutput ({ lovelace; _ } as output)
      when Z.sign lovelace >= 0 -> Ok (TxOutput output, trace)
    | Basic_core.Enum reference, Enum { type_name; constructor } ->
        (match find_enum declarations reference.name with
        | None -> bad "expected enum declaration is missing"
        | Some declaration when
            not (String.equal (key type_name) (key declaration.enum_name)) ->
            bad "enum value has the wrong nominal type"
        | Some declaration ->
            (match find_enum_constructor declaration constructor with
            | None -> bad "enum constructor is not declared"
            | Some canonical ->
                Ok
                  (Enum
                     { type_name = declaration.enum_name;
                       constructor = canonical.name },
                   trace)))
    | Basic_core.Record reference, Record { type_name; fields } ->
        (match find_record declarations reference.name with
        | None -> bad "expected record declaration is missing"
        | Some declaration when
            not (String.equal (key type_name) (key declaration.record_name)) ->
            bad "record value has the wrong nominal type"
        | Some declaration ->
            let rec collect seen normalized = function
              | [] ->
                  let rec ordered result = function
                    | [] -> Ok (Record { type_name = declaration.record_name;
                                         fields = List.rev result }, trace)
                    | (field : Basic_core.record_field) :: rest ->
                        (match
                           List.find_opt
                             (fun (name, _) ->
                               String.equal (key name) (key field.field_name))
                             normalized
                         with
                        | None ->
                            bad
                              (Printf.sprintf "record field %S is missing"
                                 field.field_name)
                        | Some (_, value) ->
                            ordered ((field.field_name, value) :: result) rest)
                  in
                  ordered [] declaration.fields
              | (name, value) :: rest ->
                  if String_map.mem (key name) seen then
                    bad (Printf.sprintf "record field %S is duplicated" name)
                  else
                    (match find_record_field declaration name with
                    | None -> bad (Printf.sprintf "record field %S is extra" name)
                    | Some field ->
                        (match normalize field.typ value with
                        | Error error -> Error error
                        | Ok (value, _) ->
                            collect (String_map.add (key name) () seen)
                              ((field.field_name, value) :: normalized) rest))
            in
            collect String_map.empty [] fields)
    | Basic_core.List (reference, element, max_size),
      List { type_name; elements; max_size = actual_max } ->
        (match find_list declarations reference.name with
        | None -> bad "expected list declaration is missing"
        | Some declaration when
            not (String.equal (key type_name) (key declaration.list_name)) ->
            bad "list value has the wrong nominal type"
        | Some declaration when
            not (Z.equal max_size actual_max)
            || not (Z.equal max_size declaration.max_size) ->
            bad "list value has the wrong maximum bound"
        | Some _ when Z.of_int (List.length elements) > max_size ->
            bad "list value exceeds its declared maximum bound"
        | Some _ ->
            let rec values result = function
              | [] ->
                  Ok
                    (List { type_name = reference.name;
                            elements = List.rev result; max_size }, trace)
              | value :: rest ->
                  (match normalize element value with
                  | Error error -> Error error
                  | Ok (value, _) -> values (value :: result) rest)
            in
            values [] elements)
    | Basic_core.Integer, _ -> bad "expected an Integer value"
    | Basic_core.Boolean, _ -> bad "expected a Boolean value"
    | Basic_core.ByteString, _ -> bad "expected a ByteString value"
    | Basic_core.PaymentKeyHash, _ -> bad "expected a PaymentKeyHash value"
    | Basic_core.TxId, _ -> bad "expected a TxId value"
    | Basic_core.Credential, _ -> bad "expected a Credential value"
    | Basic_core.PosixTime, _ -> bad "expected a PosixTime value"
    | Basic_core.Lovelace, _ -> bad "expected a Lovelace value"
    | Basic_core.TxOutput, _ -> bad "expected a TxOutput value"
    | Basic_core.Enum _, _ -> bad "expected an enum value"
    | Basic_core.Record _, _ -> bad "expected a record value"
    | Basic_core.List _, _ -> bad "expected a bounded list value"
    | Basic_core.ScriptContext, _ -> bad "expected a ScriptContext value"
    | Basic_core.Constr _, _ -> bad "expected a constructor value"
  in
  normalize expected value

let rec value_equal left right =
  match left, right with
  | Integer a, Integer b -> Z.equal a b
  | PosixTime a, PosixTime b -> Z.equal a b
  | Lovelace a, Lovelace b -> Z.equal a b
  | TxOutput a, TxOutput b ->
      String.equal a.payment_credential b.payment_credential
      && Z.equal a.lovelace b.lovelace
  | Boolean a, Boolean b -> Bool.equal a b
  | ByteString a, ByteString b
  | PaymentKeyHash a, PaymentKeyHash b
  | TxId a, TxId b
  | Credential a, Credential b -> String.equal a b
  | Enum a, Enum b ->
      String.equal (key a.type_name) (key b.type_name)
      && String.equal (key a.constructor) (key b.constructor)
  | Record a, Record b ->
      String.equal (key a.type_name) (key b.type_name)
      && let rec fields left right =
           match left, right with
           | [], [] -> true
           | (na, va) :: left, (nb, vb) :: right ->
               String.equal (key na) (key nb) && value_equal va vb
               && fields left right
           | _ -> false
         in
         fields a.fields b.fields
  | List a, List b ->
      String.equal (key a.type_name) (key b.type_name)
      && Z.equal a.max_size b.max_size
      && let rec elements left right =
           match left, right with
           | [], [] -> true
           | left :: left_rest, right :: right_rest ->
               value_equal left right && elements left_rest right_rest
           | _ -> false
         in
         elements a.elements b.elements
  | _ -> false

let binding_slot (binding : Basic_core.binding) value declarations span trace =
  match normalize_value declarations binding.typ value span trace with
  | Error error -> Error error
  | Ok (value, trace) -> Ok (Assigned (binding, value), trace)

let execute ?context declarations function_index (validator : Basic_core.validator)
    arguments max_call_depth =
  let rec initial result bindings values =
    match bindings, values with
    | [], [] -> Ok result
    | (binding : Basic_core.binding) :: bindings, value :: values ->
        (match normalize_value declarations binding.typ value binding.span [] with
        | Error error -> Error error
        | Ok (value, _) ->
            initial
              (String_map.add (key binding.declared_name)
                 (Assigned (binding, value)) result)
              bindings values)
    | _ -> fail [] validator.span validator_arity_mismatch "parameter arity changed"
  in
  match initial String_map.empty validator.parameters arguments with
  | Error error -> Error error
  | Ok environment ->
      let rec expression depth environment trace (e : Basic_core.expr) =
        let finish value trace =
          match normalize_value declarations e.typ value e.span trace with
          | Error error -> Error error
          | Ok (value, trace) -> ok trace value
        in
        match e.node with
        | Basic_core.Int n ->
            if e.typ = Basic_core.Lovelace then finish (Lovelace n) trace
            else finish (Integer n) trace
        | Basic_core.Bool b -> finish (Boolean b) trace
        | Basic_core.Bytes_literal bytes ->
            if e.typ = Basic_core.TxId then
              finish (TxId (Bytes.to_string bytes)) trace
            else finish (ByteString (Bytes.to_string bytes)) trace
        (* Source-stated literals (review item 4): a PosixTime deadline and
           a 56-hex PaymentKeyHash evaluate as their plain values. *)
        | Basic_core.Time n -> finish (PosixTime n) trace
        | Basic_core.Keyhash b ->
            finish (PaymentKeyHash (Bytes.to_string b)) trace
        | Basic_core.Enum_constructor c ->
            finish (Enum { type_name = c.enum_name; constructor = c.name }) trace
        | Basic_core.Signer_present { signers; signer } ->
            (match expression depth environment trace signers with
            | Error error -> Error error
            | Ok (List { elements; _ }, trace) ->
                (match expression depth environment trace signer with
                | Error error -> Error error
                | Ok (PaymentKeyHash required, trace) ->
                    let rec member = function
                      | [] -> Ok false
                      | PaymentKeyHash candidate :: rest ->
                          if String.equal candidate required then Ok true
                          else member rest
                      | _ -> Error ()
                    in
                    (match member elements with
                    | Ok present -> finish (Boolean present) trace
                    | Error () ->
                        fail trace e.span malformed_core
                          "SIGNER_PRESENT list contains a non-PaymentKeyHash value")
                | Ok (_, trace) ->
                    fail trace e.span malformed_core
                      "SIGNER_PRESENT signer operand was not PaymentKeyHash")
            | Ok (_, trace) ->
                fail trace e.span malformed_core
                  "SIGNER_PRESENT list operand was not a bounded list")
        | Basic_core.Validity_starts_at_or_after { validity_lower; deadline } ->
            (match expression depth environment trace validity_lower with
             | Error error -> Error error
             | Ok (PosixTime lower, trace) ->
                 (match expression depth environment trace deadline with
                  | Error error -> Error error
                  | Ok (PosixTime deadline, trace) ->
                      finish (Boolean (Z.compare lower deadline >= 0)) trace
                  | Ok (_, trace) ->
                      fail trace e.span malformed_core
                        "VALIDITY_STARTS_AT_OR_AFTER deadline was not PosixTime")
             | Ok (_, trace) ->
                 fail trace e.span malformed_core
                   "VALIDITY_STARTS_AT_OR_AFTER lower bound was not PosixTime")
        | Basic_core.Output_paid_to { output; beneficiary } ->
            (match expression depth environment trace output with
             | Error error -> Error error
             | Ok (TxOutput output, trace) ->
                 (match expression depth environment trace beneficiary with
                  | Error error -> Error error
                  | Ok (PaymentKeyHash expected, trace) ->
                      finish
                        (Boolean
                           (String.equal output.payment_credential expected)) trace
                  | Ok (_, trace) ->
                      fail trace e.span malformed_core
                        "OUTPUT_PAID_TO beneficiary was not PaymentKeyHash")
             | Ok (_, trace) ->
                 fail trace e.span malformed_core
                   "OUTPUT_PAID_TO output was not TxOutput")
        | Basic_core.Transaction_signed_by { signer } ->
            (match context with
             | None -> fail trace e.span malformed_core
                         "TRANSACTION_SIGNED_BY requires a transaction context"
             | Some context ->
                 (match expression depth environment trace signer with
                  | Error error -> Error error
                  | Ok (PaymentKeyHash required, trace) ->
                      finish
                        (Boolean
                           (List.exists (String.equal required)
                              context.signer_bytes)) trace
                  | Ok (_, trace) ->
                      fail trace e.span malformed_core
                        "TRANSACTION_SIGNED_BY signer was not PaymentKeyHash"))
        | Basic_core.Transaction_redeemer_message _
        | Basic_core.Transaction_authority_spent _
        | Basic_core.Transaction_mints_exactly_one ->
            fail trace e.span malformed_core
              "residual transaction intrinsic is not evaluated by Basic_eval"
        | Basic_core.Transaction_validity_starts_at_or_after { deadline } ->
            (match context with
             | None -> fail trace e.span malformed_core
                         "TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER requires a transaction context"
             | Some context ->
                 (match expression depth environment trace deadline with
                  | Error error -> Error error
                  | Ok (PosixTime expected, trace) ->
                      finish
                        (Boolean (Z.compare context.validity_lower expected >= 0))
                        trace
                  | Ok (_, trace) ->
                      fail trace e.span malformed_core
                        "transaction validity deadline was not PosixTime"))
        | Basic_core.Transaction_validity_starts_after { deadline } ->
            (match context with
             | None -> fail trace e.span malformed_core
                         "TRANSACTION_VALIDITY_STARTS_AFTER requires a transaction context"
             | Some context ->
                 (match expression depth environment trace deadline with
                  | Error error -> Error error
                  | Ok (PosixTime expected, trace) ->
                      finish
                        (Boolean (Z.compare context.validity_lower expected > 0))
                        trace
                  | Ok (_, trace) ->
                      fail trace e.span malformed_core
                        "transaction validity deadline was not PosixTime"))
        | Basic_core.Value_paid_to_at_least _ | Basic_core.Sha2_256_equals _
        | Basic_core.Outputs_pay_asset_at_least _
        | Basic_core.Inputs_pay_asset_at_least _
        | Basic_core.Mints_asset_at_least _
        | Basic_core.Mints_asset_exactly _
        | Basic_core.Output_paid_any_asset _
        | Basic_core.Continuation_datum_int_at_least _
        | Basic_core.Continuation_datum_bytes_equal _
        | Basic_core.Own_script_credential_eq _
        | Basic_core.Outputs_pay_asset_at_least_own_script _
        | Basic_core.Output_paid_any_asset_own_script _
        | Basic_core.Reward_credential_eq _
        | Basic_core.Reward_pays_to_key _
        | Basic_core.Reward_withdrawn_present
        | Basic_core.Reward_withdrawn_at_least _
        | Basic_core.Mints_own_asset_at_least _
        | Basic_core.Mints_own_asset_present _
        | Basic_core.Mints_own_assets_exactly _
        | Basic_core.Cert_at_index _
        | Basic_core.Cert_credential_is _
        | Basic_core.Voter_is_committee
        | Basic_core.Voter_is_drep
        | Basic_core.Voter_is_stake_pool
        | Basic_core.Voter_credential_is _
        | Basic_core.Proposal_deposit_at_least _
        | Basic_core.Proposal_action_is _ ->
            fail trace e.span malformed_core
              "CONTEXT residual intrinsics are not evaluated by Basic_eval"
        (* Gap-closure 2026-10-03 lane T-A: the validity-end projection and
           fences lower only through Basic_validity_end_residual, which the
           teaching eval route does not model (its transaction context
           carries no validity upper bound). Compile the validator and
           evaluate the residual artifact instead. *)
        | Basic_core.Context_validity_end
        | Basic_core.Validity_ends_at_or_before _
        | Basic_core.Validity_ends_before _ ->
            fail trace e.span malformed_core
              "the validity-end fence is not evaluated by Basic_eval (compile and evaluate the residual artifact)"
        | Basic_core.Context_signers | Basic_core.Context_validity_start
        | Basic_core.Redeemer_constr_tag
        (* Lane 89 r2: the redeemer/script-field value views are context
           reads too (compile and evaluate the residual artifact). *)
        | Basic_core.Redeemer_int | Basic_core.Redeemer_time
        | Basic_core.Redeemer_key | Basic_core.Script_ref
        | Basic_core.Script_ref_id | Basic_core.Script_policy ->
            fail trace e.span malformed_core
              "context reads are not evaluated by Basic_eval (compile and evaluate the residual artifact)"
        | Basic_core.Transaction_outputs { max_outputs; _ } ->
            (match context with
             | None -> fail trace e.span malformed_core
                         "TRANSACTION OUTPUTS requires a transaction context"
             | Some context ->
                 let max_size =
                   match max_outputs with
                   | Some cap -> cap
                   | None -> Z.of_int (List.length context.outputs)
                 in
                 ok trace
                   (List { type_name = "TransactionOutputs";
                           elements =
                             List.map (fun output -> TxOutput output)
                               context.outputs;
                           max_size }))
        | Basic_core.Parenthesized inner ->
            expression depth environment trace inner
        | Basic_core.Name binding ->
            (match String_map.find_opt (key binding.declared_name) environment with
            | None -> fail trace e.span malformed_core "name is not bound"
            | Some (Unassigned visible) ->
                if binding_equal binding visible then
                  fail trace e.span unassigned_dim
                    (Printf.sprintf "DIM %S was read before assignment"
                       binding.declared_name)
                else fail trace e.span malformed_core "name binding is inconsistent"
            | Some (Assigned (visible, value)) ->
                if binding_equal binding visible then finish value trace
                else fail trace e.span malformed_core "name binding is inconsistent")
        | Basic_core.Unary (operator, inner) ->
            (match expression depth environment trace inner with
            | Error error -> Error error
            | Ok (Integer n, trace) ->
                (match operator with
                 | Basic_core.Negate -> finish (Integer (Z.neg n)) trace
                 | Basic_core.Positive -> finish (Integer n) trace
                 | Basic_core.Not ->
                     fail trace e.span malformed_core "unary NOT operand was not Boolean")
            | Ok (Boolean b, trace) ->
                (match operator with
                 | Basic_core.Not -> finish (Boolean (not b)) trace
                 | Basic_core.Negate | Basic_core.Positive ->
                     fail trace e.span malformed_core "unary operand was not Integer")
            | Ok (_, trace) ->
                fail trace e.span malformed_core "unary operand type is inconsistent")
        | Basic_core.Binary (Basic_core.And, left, right) ->
            (match expression depth environment trace left with
            | Error error -> Error error
            | Ok (Boolean false, trace) -> finish (Boolean false) trace
            | Ok (Boolean true, trace) -> (
                (* DEF-I-08: the short-circuit path handed the right operand's
                   value straight through unvalidated; mirror the left
                   operand's Boolean check so a non-Boolean right arm is a
                   malformed-core error, not an Integer result. *)
                match expression depth environment trace right with
                | Error error -> Error error
                | Ok (Boolean value, trace) -> finish (Boolean value) trace
                | Ok (_, trace) ->
                    fail trace e.span malformed_core "AND operand was not Boolean")
            | Ok (_, trace) ->
                fail trace e.span malformed_core "AND operand was not Boolean")
        | Basic_core.Binary (Basic_core.Or, left, right) ->
            (match expression depth environment trace left with
            | Error error -> Error error
            | Ok (Boolean true, trace) -> finish (Boolean true) trace
            | Ok (Boolean false, trace) -> (
                (* DEF-I-08: same right-operand re-validation as AND. *)
                match expression depth environment trace right with
                | Error error -> Error error
                | Ok (Boolean value, trace) -> finish (Boolean value) trace
                | Ok (_, trace) ->
                    fail trace e.span malformed_core "OR operand was not Boolean")
            | Ok (_, trace) ->
                fail trace e.span malformed_core "OR operand was not Boolean")
        | Basic_core.Binary (operator, left, right) ->
            (match expression depth environment trace left with
            | Error error -> Error error
            | Ok (left, trace) ->
                (match expression depth environment trace right with
                | Error error -> Error error
                | Ok (right, trace) ->
                    let integer operation =
                      match left, right with
                      | Integer a, Integer b -> finish (Integer (operation a b)) trace
                      | _ -> fail trace e.span malformed_core "arithmetic operand type"
                    in
                    let lovelace operation =
                      match left, right with
                      | Lovelace a, Lovelace b ->
                          finish (Lovelace (operation a b)) trace
                      | _ -> fail trace e.span malformed_core "arithmetic operand type"
                    in
                    match operator with
                    | Basic_core.Add ->
                        (match left, right with
                         | Lovelace _, Lovelace _ -> lovelace Z.add
                         | _ -> integer Z.add)
                    | Basic_core.Subtract -> integer Z.sub
                    | Basic_core.Multiply -> integer Z.mul
                    | Basic_core.Divide ->
                        (* UPLC DivideInteger audit (2026-08-22, adversarial
                           review item 3): the chain builtin is Haskell [div]
                           — FLOOR division, rounds toward -∞
                           (PlutusTx.Builtins.Internal: [divideInteger = coerce
                           (div @Integer)]), so [divideInteger (-7) 2 = -4].
                           zarith ≥1.13 redefined [Z.div] to TRUNCATE toward
                           zero ([Z.div (-7) 2 = -3]; verified against the
                           pinned zarith 1.14 z.mli, which says "truncated
                           towards zero" — floor moved to [Z.fdiv]). Using
                           [Z.div] here made AdaBasic's [/] disagree with the
                           chain on every negative inexact division, so this
                           is [Z.fdiv]: [fdiv (-7) 2 = -4], [fdiv 7 (-2) =
                           -4], [fdiv (-7) (-2) = 3]. Lane M-A added [MOD];
                           its evaluator below is the same Haskell-[mod]
                           family, so [a = b * (a / b) + (a MOD b)] holds on
                           the evaluator exactly as on chain. *)
                        (match left, right with
                        | Integer _, Integer b when Z.equal b Z.zero ->
                            fail trace e.span divide_by_zero "integer division by zero"
                        | Integer a, Integer b -> finish (Integer (Z.fdiv a b)) trace
                        | _ -> fail trace e.span malformed_core "division operand type")
                    | Basic_core.Mod ->
                        (* Lane M-A: MOD is UPLC modInteger — Haskell [mod],
                           remainder with the SIGN OF THE DIVISOR
                           (eval_reference.ml derives it from [Z.rem] the
                           same way): [(-7) MOD 2 = 1], [7 MOD -2 = -1],
                           [(-7) MOD -2 = -1]. Zero divisor is the same
                           fail-closed rejection as `/`. *)
                        (match left, right with
                        | Integer _, Integer b when Z.equal b Z.zero ->
                            fail trace e.span divide_by_zero "integer modulo by zero"
                        | Integer a, Integer b ->
                            let r = Z.rem a b in
                            let r =
                              if Z.sign r = 0 || Z.sign r = Z.sign b then r
                              else Z.add r b
                            in
                            finish (Integer r) trace
                        | _ -> fail trace e.span malformed_core "modulo operand type")
                    | Basic_core.Equal | Basic_core.Not_equal ->
                        let equal = value_equal left right in
                        finish
                          (Boolean
                             (if operator = Basic_core.Equal then equal
                              else not equal))
                          trace
                    | Basic_core.Less | Basic_core.Less_equal
                    | Basic_core.Greater | Basic_core.Greater_equal ->
                        let comparison =
                          match left, right with
                          | Integer a, Integer b -> Some (Z.compare a b)
                          | Lovelace a, Lovelace b -> Some (Z.compare a b)
                          | PosixTime a, PosixTime b -> Some (Z.compare a b)
                          | _ -> None
                        in
                        (match comparison with
                        | None -> fail trace e.span malformed_core "ordering operand type"
                        | Some c ->
                            finish
                              (Boolean
                                 (match operator with
                                 | Basic_core.Less -> c < 0
                                 | Basic_core.Less_equal -> c <= 0
                                 | Basic_core.Greater -> c > 0
                                 | Basic_core.Greater_equal -> c >= 0
                                 | _ -> false))
                              trace)
                    | Basic_core.And | Basic_core.Or ->
                        fail trace e.span malformed_core
                          "logical operator reached eager binary evaluator"))
        | Basic_core.Field_projection (receiver, field) ->
            (match expression depth environment trace receiver with
            | Error error -> Error error
            | Ok (Record { fields; _ }, trace) ->
                let rec find = function
                  | [] -> fail trace e.span malformed_core "record field is missing"
                  | (name, value) :: rest ->
                      if String.equal (key name) (key field.field_name) then
                        finish value trace
                      else find rest
                in
                find fields
            | Ok (TxOutput output, trace)
              when String.equal (key field.record_name) "txoutput"
                   && String.equal (key field.field_name) "lovelace"
                   && field.typ = Basic_core.Lovelace ->
                finish (Lovelace output.lovelace) trace
            | Ok (_, trace) ->
                fail trace e.span malformed_core "projection receiver is not a record")
        | Basic_core.Call (signature, arguments) ->
            (match find_function function_index signature.name with
            | None -> fail trace e.span malformed_core "unknown function"
            | Some (definition : Basic_core.function_definition) when
                not (signature_equal signature definition.signature) ->
                fail trace e.span malformed_core "embedded call signature is inconsistent"
            | Some (_ : Basic_core.function_definition)
              when depth >= max_call_depth ->
                fail trace e.span call_depth_exceeded
                  (Printf.sprintf "maximum function call depth %d exceeded"
                     max_call_depth)
            | Some (definition : Basic_core.function_definition) ->
                let rec args result trace parameters arguments =
                  match parameters, arguments with
                  | [], [] -> Ok (List.rev result, trace)
                  | (parameter : Basic_core.function_parameter) :: parameters,
                    (argument : Basic_core.expr) :: arguments ->
                      (match expression depth environment trace argument with
                      | Error error -> Error error
                      | Ok (value, trace) ->
                          (match
                             normalize_value declarations parameter.typ value
                               argument.span trace
                           with
                          | Error error -> Error error
                          | Ok (value, trace) ->
                              args (value :: result) trace parameters arguments))
                  | _ -> fail trace e.span malformed_core "call arity changed"
                in
                (match
                   args [] trace definition.signature.parameters arguments
                 with
                | Error error -> Error error
                | Ok (values, trace) ->
                    let call_depth = depth + 1 in
                    let trace =
                      Function_enter
                        { name = definition.signature.name; span = e.span;
                          depth = call_depth }
                      :: trace
                    in
                    let rec bind_parameters result remaining values =
                      match remaining, values with
                      | [], [] -> Ok result
                      | (parameter : Basic_core.function_parameter) :: remaining,
                        value :: values ->
                          let binding =
                            { Basic_core.declared_name = parameter.declared_name;
                              typ = parameter.typ; kind = Basic_core.Parameter;
                              span = parameter.span; origin = Basic_core.Origin_dynamic }
                          in
                          bind_parameters
                            (String_map.add (key binding.declared_name)
                               (Assigned (binding, value)) result)
                            remaining values
                      | _ -> fail trace e.span malformed_core "parameter arity changed"
                    in
                    (match
                       bind_parameters String_map.empty definition.signature.parameters
                         values
                     with
                    | Error error -> Error error
                    | Ok environment ->
                        (match expression call_depth environment trace definition.body with
                        | Error error -> Error error
                        | Ok (value, trace) ->
                            finish value
                              (Function_return
                                 { name = definition.signature.name; span = e.span;
                                   depth = call_depth }
                               :: trace)))))
      in
      let project outer environment =
        String_map.fold
          (fun name _ result ->
            match String_map.find_opt name environment with
            | None -> result
            | Some slot -> String_map.add name slot result)
          outer String_map.empty
      in
      let event (statement : Basic_core.statement) label trace =
        Statement { id = statement.id; span = statement.span; label } :: trace
      in
      let require_label (expression : Basic_core.expr) accepted =
        match expression.node with
        | Basic_core.Transaction_signed_by _ -> "require-signer"
        | Basic_core.Transaction_redeemer_message _ -> "require-redeemer"
        | Basic_core.Transaction_authority_spent _ -> "require-authority"
        | Basic_core.Transaction_mints_exactly_one -> "require-mint"
        | Basic_core.Transaction_validity_starts_at_or_after _ ->
            "require-validity"
        | Basic_core.Binary (_, left, right)
          when left.typ = Basic_core.Lovelace
               && right.typ = Basic_core.Lovelace -> "require-threshold"
        | _ -> if accepted then "require-continue" else "require-reject"
      in
      let rec statements outer environment trace = function
        | [] -> Ok (Continue environment, trace)
        | (statement : Basic_core.statement) :: rest ->
            let tail environment trace =
              statements outer environment trace rest
            in
            match statement.node with
            | Basic_core.Declare binding ->
                if String_map.mem (key binding.declared_name) environment then
                  fail trace statement.span malformed_core "duplicate declaration"
                else
                  tail
                    (String_map.add (key binding.declared_name)
                       (Unassigned binding) environment)
                    (event statement "declare" trace)
            | Basic_core.Bind (binding, e) ->
                (match expression 0 environment trace e with
                | Error error -> Error error
                | Ok (value, trace) ->
                    (match binding_slot binding value declarations statement.span trace with
                    | Error error -> Error error
                    | Ok (slot, trace) ->
                        tail
                          (String_map.add (key binding.declared_name) slot environment)
                          (event statement "bind" trace)))
            | Basic_core.Assign (binding, e) ->
                (match String_map.find_opt (key binding.declared_name) environment with
                | None -> fail trace statement.span malformed_core "assignment target is not visible"
                | Some (Assigned (visible, _)) when binding_equal binding visible ->
                    fail trace statement.span second_assignment
                      (Printf.sprintf "DIM %S was assigned more than once"
                         visible.declared_name)
                | Some (Unassigned visible) when binding_equal binding visible ->
                    if visible.kind <> Basic_core.Dim then
                      fail trace statement.span immutable_assignment
                        "cannot assign to immutable binding"
                    else
                      (match expression 0 environment trace e with
                      | Error error -> Error error
                      | Ok (value, trace) ->
                          (match binding_slot visible value declarations statement.span trace with
                          | Error error -> Error error
                          | Ok (slot, trace) ->
                              tail
                                (String_map.add (key visible.declared_name) slot environment)
                                (event statement "assign" trace)))
                | Some _ -> fail trace statement.span malformed_core "assignment binding is inconsistent")
            | Basic_core.Reduce_transaction_outputs
                { output; max_outputs; bound_span; accumulator; predicate; contribution;
                  loop_span; sum_span; _ } ->
                (match context with
                 | None -> fail trace loop_span malformed_core
                             "live transaction-output reduction requires a transaction context"
                 | Some context ->
                     (match
                        String_map.find_opt (key accumulator.declared_name)
                          environment
                      with
                 | Some (Unassigned visible)
                        when binding_equal visible accumulator ->
                          let rec rows index total trace = function
                            | [] ->
                                (match
                                   binding_slot accumulator (Lovelace total)
                                     declarations sum_span trace
                                 with
                                 | Error error -> Error error
                                 | Ok (slot, trace) ->
                                     let loop_statement =
                                       { statement with span = loop_span }
                                     in
                                     let trace =
                                       if index = 1 then
                                         event loop_statement "live-loop-empty" trace
                                       else trace
                                     in
                                     tail
                                       (String_map.add
                                          (key accumulator.declared_name) slot
                                          environment)
                                       (event loop_statement "live-loop-complete" trace))
                            | _ :: _
                              when
                                (match max_outputs with
                                 | Some cap -> Z.gt (Z.of_int index) cap
                                 | None -> false) ->
                                let cap = Option.get max_outputs in
                                fail
                                  (event { statement with span = bound_span }
                                     "live-overflow" trace)
                                     bound_span malformed_core
                                  (Printf.sprintf
                                     "transaction output overflow: bound %s exceeded before decoding output %d"
                                     (Z.to_string cap) index)
                            | output_value :: rest ->
                                let row_trace =
                                  event statement
                                    (Printf.sprintf "live-loop-row-%d" index)
                                    trace
                                in
                                (match
                                   normalize_value declarations Basic_core.TxOutput
                                     (TxOutput output_value) loop_span row_trace
                                 with
                                 | Error error -> Error error
                                 | Ok (row, trace) ->
                                     (match row with
                                      | TxOutput normalized_output ->
                                          let row_environment =
                                            String_map.add (key output.declared_name)
                                              (Assigned
                                                 (output, TxOutput normalized_output))
                                              environment
                                          in
                                          (match
                                             expression 0 row_environment trace predicate
                                           with
                                           | Error error -> Error error
                                           | Ok (Boolean false, trace) ->
                                               rows (index + 1) total
                                                 (event
                                                    { statement with span = predicate.span }
                                                    "live-filter-false" trace)
                                                 rest
                                           | Ok (Boolean true, trace) ->
                                               (match
                                                  expression 0 row_environment
                                                    (event
                                                       { statement with span = predicate.span }
                                                       "live-filter-true" trace)
                                                    contribution
                                                with
                                                | Error error -> Error error
                                                | Ok (Lovelace amount, trace) ->
                                                    rows (index + 1) (Z.add total amount)
                                                      (event
                                                         { statement with span = sum_span }
                                                         "live-sum" trace)
                                                      rest
                                                | Ok (_, trace) ->
                                                    fail trace sum_span malformed_core
                                                      "live SUM contribution was not Lovelace")
                                           | Ok (_, trace) ->
                                               fail trace predicate.span malformed_core
                                                 "live filter was not Boolean")
                                      | _ ->
                                          fail trace loop_span malformed_core
                                            "normalized transaction output changed type"))
                          in
                          rows 1 Z.zero trace context.outputs
                      | _ ->
                          fail trace sum_span malformed_core
                            "live reduction accumulator is not an unassigned visible DIM"))
            | Basic_core.Require e ->
                (match expression 0 environment trace e with
                | Error error -> Error error
                | Ok (Boolean true, trace) ->
                    tail environment (event statement (require_label e true) trace)
                | Ok (Boolean false, trace) ->
                    Ok
                      (Halt (Rejected require_failed_message),
                       event statement (require_label e false) trace)
                | Ok (_, trace) -> fail trace statement.span malformed_core "REQUIRE was not Boolean")
            | Basic_core.Accept -> Ok (Halt Accepted, event statement "accept" trace)
            | Basic_core.Reject message ->
                Ok (Halt (Rejected message), event statement "reject" trace)
            | Basic_core.If (test, then_body, else_body) ->
                (match expression 0 environment trace test with
                | Error error -> Error error
                | Ok (Boolean condition, trace) ->
                    let body = if condition then then_body else else_body in
                    let label = if condition then "if-then" else "if-else" in
                    (match statements environment environment (event statement label trace) body with
                    | Error error -> Error error
                    | Ok (Halt decision, trace) -> Ok (Halt decision, trace)
                    | Ok (Continue branch, trace) -> tail (project environment branch) trace)
                | Ok (_, trace) -> fail trace statement.span malformed_core "IF was not Boolean")
            | Basic_core.Select (scrutinee, cases, default_body) ->
                (match expression 0 environment trace scrutinee with
                | Error error -> Error error
                | Ok (scrutinee, trace) ->
                    let rec choose index trace = function
                      | [] ->
                          (match default_body with
                          | None -> tail environment (event statement "select-fallthrough" trace)
                          | Some body ->
                              (match statements environment environment
                                       (event statement "select-default" trace) body with
                              | Error error -> Error error
                              | Ok (Halt decision, trace) -> Ok (Halt decision, trace)
                              | Ok (Continue branch, trace) ->
                                  tail (project environment branch) trace))
                      | (case : Basic_core.case) :: rest ->
                          (match expression 0 environment trace case.pattern with
                          | Error error -> Error error
                          | Ok (pattern, trace) ->
                              if value_equal scrutinee pattern then
                                (match statements environment environment
                                         (event statement
                                            (Printf.sprintf "select-case-%d" index)
                                            trace)
                                         case.body with
                                | Error error -> Error error
                                | Ok (Halt decision, trace) -> Ok (Halt decision, trace)
                                | Ok (Continue branch, trace) ->
                                    tail (project environment branch) trace)
                              else choose (index + 1) trace rest)
                    in
                    choose 1 trace cases)
            | Basic_core.For_each (binding, iterable, body) ->
                (match expression 0 environment trace iterable with
                 | Error error -> Error error
                 | Ok (List { elements; _ }, trace) ->
                     let rec iterate index environment trace = function
                       | [] -> tail environment trace
                       | element :: rest ->
                           let label =
                             Printf.sprintf "for-each-iteration-%d" index
                           in
                           let body_trace = event statement label trace in
                           let body_environment =
                             String_map.add (key binding.declared_name)
                               (Assigned (binding, element)) environment
                           in
                           (match
                              statements environment body_environment body_trace body
                            with
                            | Error error -> Error error
                            | Ok (Halt decision, trace) ->
                                Ok (Halt decision, trace)
                            | Ok (Continue branch, trace) ->
                                iterate (index + 1)
                                  (project environment branch) trace rest)
                     in
                     (match elements with
                      | [] ->
                          tail environment
                            (event statement "for-each-empty" trace)
                      | _ -> iterate 1 environment trace elements)
                 | Ok (_, trace) ->
                     fail trace statement.span malformed_core
                       "FOR EACH iterable was not a bounded list")
            | Basic_core.With_as _ | Basic_core.Match_as _ ->
                fail trace statement.span malformed_core
                  "CONTEXT narrowing is not interpreted by Basic_eval"
      in
      match statements environment environment [] validator.body with
      | Error error -> Error error
      | Ok (Halt decision, trace) -> Ok { decision; trace = List.rev trace }
      | Ok (Continue _, trace) ->
          fail trace validator.span missing_terminal
            "validator execution reached the end without ACCEPT or REJECT"

let evaluate_validator_with_context ?(max_call_depth = 64)
    (contract : Basic_core.contract) ~validator context arguments =
  if max_call_depth <= 0 then
    fail [] contract.span invalid_max_call_depth
      "max_call_depth must be greater than zero"
  else
    match build_declarations contract with
    | Error (span, message) -> fail [] span malformed_core message
    | Ok declarations ->
        (match validate_declarations declarations with
        | Error (span, message) -> fail [] span malformed_core message
        | Ok () ->
            (match build_functions contract, build_validators contract with
            | Error (span, message), _ | _, Error (span, message) ->
                fail [] span malformed_core message
            | Ok function_index, Ok validator_index ->
                (match preflight_contract declarations function_index contract with
                | Error (span, message) -> fail [] span malformed_core message
                | Ok () ->
                    (match find_validator validator_index validator with
                    | None ->
                        fail [] contract.span unknown_validator
                          (Printf.sprintf "unknown validator %S" validator)
                    | Some validator ->
                        if List.length arguments <> List.length validator.parameters then
                          fail [] validator.span validator_arity_mismatch
                            (Printf.sprintf "validator %S expects %d parameter(s), got %d"
                               validator.name (List.length validator.parameters)
                               (List.length arguments))
                        else
                          execute ~context declarations function_index validator
                            arguments max_call_depth))))

let evaluate_validator ?(max_call_depth = 64) (contract : Basic_core.contract)
    ~validator arguments =
  if max_call_depth <= 0 then
    fail [] contract.span invalid_max_call_depth
      "max_call_depth must be greater than zero"
  else
    match build_declarations contract with
    | Error (span, message) -> fail [] span malformed_core message
    | Ok declarations ->
        (match validate_declarations declarations with
        | Error (span, message) -> fail [] span malformed_core message
        | Ok () ->
            (match build_functions contract, build_validators contract with
            | Error (span, message), _ | _, Error (span, message) ->
                fail [] span malformed_core message
            | Ok function_index, Ok validator_index ->
                (match preflight_contract declarations function_index contract with
                | Error (span, message) -> fail [] span malformed_core message
                | Ok () ->
                    (match find_validator validator_index validator with
                    | None ->
                        fail [] contract.span unknown_validator
                          (Printf.sprintf "unknown validator %S" validator)
                    | Some validator ->
                        if List.length arguments <> List.length validator.parameters then
                          fail [] validator.span validator_arity_mismatch
                            (Printf.sprintf "validator %S expects %d parameter(s), got %d"
                               validator.name (List.length validator.parameters)
                               (List.length arguments))
                        else
                          execute declarations function_index validator arguments
                            max_call_depth))))
