(* M33: moved out of the shipped cabol.adabasic library into the
   test-support library — the validator-side evaluator helpers are
   exercised by tests only and must not advertise themselves as public
   API. [Cabol_adabasic] is opened for the sibling modules that used to be
   library-local. *)
open Cabol_adabasic

module String_map = Map.Make (String)

type declarations = {
  enums : Basic_core.enum_declaration String_map.t;
  records : Basic_core.record_declaration String_map.t;
  lists : Basic_core.list_declaration String_map.t;
}

type function_index = Basic_core.function_definition String_map.t
type validator_index = Basic_core.validator String_map.t

let key = String.lowercase_ascii

let typ_equal left right =
  let rec equal left right =
    match left, right with
    | Basic_core.Integer, Basic_core.Integer
    | Basic_core.Boolean, Basic_core.Boolean
    | Basic_core.ByteString, Basic_core.ByteString
    | Basic_core.PosixTime, Basic_core.PosixTime
    | Basic_core.Lovelace, Basic_core.Lovelace
    | Basic_core.PaymentKeyHash, Basic_core.PaymentKeyHash
    | Basic_core.TxId, Basic_core.TxId
    | Basic_core.Credential, Basic_core.Credential
    | Basic_core.TxOutput, Basic_core.TxOutput
    | Basic_core.ScriptContext, Basic_core.ScriptContext -> true
    | Basic_core.Enum left, Basic_core.Enum right
    | Basic_core.Record left, Basic_core.Record right
    | Basic_core.Constr left, Basic_core.Constr right ->
        String.equal (key left.name) (key right.name)
    | Basic_core.List (left_ref, left_type, left_max),
      Basic_core.List (right_ref, right_type, right_max) ->
        String.equal (key left_ref.name) (key right_ref.name)
        && Z.equal left_max right_max && equal left_type right_type
    | _ -> false
  in
  equal left right

let binding_equal (left : Basic_core.binding) (right : Basic_core.binding) =
  String.equal (key left.declared_name) (key right.declared_name)
  && left.kind = right.kind && typ_equal left.typ right.typ

let find_enum declarations name =
  String_map.find_opt (key name) declarations.enums

let find_record declarations name =
  String_map.find_opt (key name) declarations.records

let find_list declarations name =
  String_map.find_opt (key name) declarations.lists

let find_enum_constructor (declaration : Basic_core.enum_declaration) name =
  List.find_opt
    (fun (constructor : Basic_core.enum_constructor) ->
      String.equal (key constructor.name) (key name))
    declaration.constructors

let find_record_field (declaration : Basic_core.record_declaration) name =
  List.find_opt
    (fun (field : Basic_core.record_field) ->
      String.equal (key field.field_name) (key name))
    declaration.fields

let build_declarations (contract : Basic_core.contract) =
  let rec loop names enums records lists = function
    | [] -> Ok { enums; records; lists }
    | declaration :: rest ->
        let name =
          match declaration with
          | Basic_core.Enum_declaration declaration -> declaration.enum_name
          | Basic_core.Record_declaration declaration -> declaration.record_name
          | Basic_core.Constr_declaration declaration -> declaration.constr_name
          | Basic_core.List_declaration declaration -> declaration.list_name
        in
        let span =
          match declaration with
          | Basic_core.Enum_declaration declaration -> declaration.span
          | Basic_core.Record_declaration declaration -> declaration.span
          | Basic_core.Constr_declaration declaration -> declaration.span
          | Basic_core.List_declaration declaration -> declaration.span
        in
        if String.length name = 0 then Error (span, "type name must not be empty")
        else if String_map.mem (key name) names then
          Error (span, Printf.sprintf "duplicate declaration %S" name)
        else
          let names = String_map.add (key name) () names in
          match declaration with
          | Basic_core.Enum_declaration declaration ->
              loop names (String_map.add (key name) declaration enums) records lists
                rest
          | Basic_core.Record_declaration declaration ->
              loop names enums (String_map.add (key name) declaration records) lists
                rest
          | Basic_core.List_declaration declaration ->
              loop names enums records (String_map.add (key name) declaration lists)
                rest
          | Basic_core.Constr_declaration _ ->
              loop names enums records lists rest
  in
  loop String_map.empty String_map.empty String_map.empty String_map.empty
    contract.type_declarations

let rec valid_type declarations span typ =
  let invalid message = Error (span, message) in
  match typ with
  | Basic_core.Integer | Basic_core.Boolean | Basic_core.ByteString
  | Basic_core.PosixTime | Basic_core.Lovelace | Basic_core.PaymentKeyHash
  | Basic_core.TxId | Basic_core.Credential | Basic_core.ScriptContext ->
      Ok ()
  | Basic_core.TxOutput ->
      invalid "TxOutput is context-only and may not occur in an ordinary type"
  | Basic_core.Enum reference ->
      if Option.is_some (find_enum declarations reference.name) then Ok ()
      else invalid (Printf.sprintf "unknown enum type %S" reference.name)
  | Basic_core.Record reference ->
      if Option.is_some (find_record declarations reference.name) then Ok ()
      else invalid (Printf.sprintf "unknown record type %S" reference.name)
  | Basic_core.Constr _ -> Ok ()
  | Basic_core.List (reference, element, max_size) ->
      if Z.sign max_size < 0 then invalid "list bound must not be negative"
      else
        match find_list declarations reference.name with
        | None -> invalid (Printf.sprintf "unknown list type %S" reference.name)
        | Some declaration when
            not (Z.equal max_size declaration.max_size)
            || not (typ_equal element declaration.element_type) ->
            invalid "list declaration metadata is inconsistent"
        | Some _ -> valid_type declarations span element

let validate_declarations declarations =
  let enum_check (declaration : Basic_core.enum_declaration) =
    let rec loop seen = function
      | [] -> Ok ()
      | (constructor : Basic_core.enum_constructor) :: rest ->
          if not (String.equal (key constructor.enum_name) (key declaration.enum_name))
          then Error (constructor.span, "enum constructor has the wrong enum name")
          else if String.length constructor.name = 0 then
            Error (constructor.span, "enum constructor name must not be empty")
          else if String_map.mem (key constructor.name) seen then
            Error (constructor.span, "duplicate enum constructor")
          else loop (String_map.add (key constructor.name) () seen) rest
    in
    loop String_map.empty declaration.constructors
  in
  let record_check (declaration : Basic_core.record_declaration) =
    let rec loop seen = function
      | [] -> Ok ()
      | (field : Basic_core.record_field) :: rest ->
          if not (String.equal (key field.record_name) (key declaration.record_name))
          then Error (field.span, "record field has the wrong record name")
          else if String.length field.field_name = 0 then
            Error (field.span, "record field name must not be empty")
          else if String_map.mem (key field.field_name) seen then
            Error (field.span, "duplicate record field")
          else
            match valid_type declarations field.span field.typ with
            | Error error -> Error error
            | Ok () -> loop (String_map.add (key field.field_name) () seen) rest
    in
    loop String_map.empty declaration.fields
  in
  let check = function
    | Basic_core.Enum_declaration declaration -> enum_check declaration
    | Basic_core.Record_declaration declaration -> record_check declaration
    | Basic_core.List_declaration declaration ->
        if Z.sign declaration.max_size < 0 then
          Error (declaration.span, "list bound must not be negative")
        else valid_type declarations declaration.span declaration.element_type
    | Basic_core.Constr_declaration _ -> Ok ()
  in
  let rec loop = function
    | [] -> Ok ()
    | declaration :: rest ->
        (match check declaration with
        | Error error -> Error error
        | Ok () -> loop rest)
  in
  loop
    (List.map
       (fun (_, declaration) -> Basic_core.Enum_declaration declaration)
       (String_map.bindings declarations.enums)
    @ List.map
        (fun (_, declaration) -> Basic_core.Record_declaration declaration)
        (String_map.bindings declarations.records)
    @ List.map
        (fun (_, declaration) -> Basic_core.List_declaration declaration)
        (String_map.bindings declarations.lists))

let is_signer_list_type declarations = function
  | Basic_core.List (reference, Basic_core.PaymentKeyHash, max_size) ->
      (match find_list declarations reference.name with
       | Some declaration ->
           Z.equal max_size declaration.max_size
           && typ_equal declaration.element_type Basic_core.PaymentKeyHash
       | None -> false)
  | _ -> false

let signature_equal (left : Basic_core.function_signature)
    (right : Basic_core.function_signature) =
  String.equal (key left.name) (key right.name)
  && typ_equal left.return_type right.return_type
  &&
  let rec parameters left right =
    match left, right with
    | [], [] -> true
    | (left : Basic_core.function_parameter) :: left_rest,
      (right : Basic_core.function_parameter) :: right_rest ->
        String.equal (key left.declared_name) (key right.declared_name)
        && typ_equal left.typ right.typ
        && parameters left_rest right_rest
    | _ -> false
  in
  parameters left.parameters right.parameters

let build_functions (contract : Basic_core.contract) =
  let rec loop index = function
    | [] -> Ok index
    | (definition : Basic_core.function_definition) :: rest ->
        let name = definition.signature.name in
        if String.length name = 0 then
          Error (definition.span, "function name must not be empty")
        else if String_map.mem (key name) index then
          Error (definition.span, Printf.sprintf "duplicate function %S" name)
        else loop (String_map.add (key name) definition index) rest
  in
  loop String_map.empty contract.functions

let build_validators (contract : Basic_core.contract) =
  let rec loop index = function
    | [] -> Ok index
    | (validator : Basic_core.validator) :: rest ->
        if String.length validator.name = 0 then
          Error (validator.span, "validator name must not be empty")
        else if String_map.mem (key validator.name) index then
          Error (validator.span, Printf.sprintf "duplicate validator %S" validator.name)
        else loop (String_map.add (key validator.name) validator index) rest
  in
  loop String_map.empty contract.validators

let find_function index name = String_map.find_opt (key name) index
let find_validator index name = String_map.find_opt (key name) index

let preflight_expr ?(allow_tx_output = false) declarations functions environment
    (expression : Basic_core.expr) =
  let bad span message = Error (span, message) in
  let rec check (expression : Basic_core.expr) =
    match expression.node with
    | Basic_core.Int _ ->
        if typ_equal expression.typ Basic_core.Integer
           || typ_equal expression.typ Basic_core.Lovelace then Ok ()
        else bad expression.span "integer expression type is inconsistent"
    | Basic_core.Bytes_literal _ ->
        if typ_equal expression.typ Basic_core.ByteString
           || typ_equal expression.typ Basic_core.TxId then Ok ()
        else bad expression.span "bytes expression type is inconsistent"
    | Basic_core.Time _ ->
        if typ_equal expression.typ Basic_core.PosixTime then Ok ()
        else bad expression.span "time expression type is inconsistent"
    | Basic_core.Keyhash _ ->
        if typ_equal expression.typ Basic_core.PaymentKeyHash then Ok ()
        else bad expression.span "keyhash expression type is inconsistent"
    | Basic_core.Bool _ ->
        if typ_equal expression.typ Basic_core.Boolean then Ok ()
        else bad expression.span "boolean expression type is inconsistent"
    | Basic_core.Transaction_outputs { max_outputs; bound_span } ->
        let type_max = Option.value max_outputs ~default:Z.minus_one in
        let written_bound_rejected =
          match max_outputs with
          | None -> false
          | Some cap -> Z.sign cap <= 0
        in
        if written_bound_rejected then
          bad bound_span "transaction output bound must be a positive supported integer"
        else
          (match expression.typ with
           | Basic_core.List (_, Basic_core.TxOutput, bound)
             when Z.equal bound type_max -> Ok ()
           | _ -> bad expression.span "transaction output iterable type is inconsistent")
    | Basic_core.Name binding ->
        (match String_map.find_opt (key binding.declared_name) environment with
        | Some visible when binding_equal binding visible && typ_equal expression.typ binding.typ ->
            Ok ()
        | Some _ -> bad expression.span "name binding is inconsistent"
        | None -> bad expression.span "name is not bound")
    | Basic_core.Enum_constructor constructor ->
        (match find_enum declarations constructor.enum_name with
        | Some declaration when Option.is_some (find_enum_constructor declaration constructor.name) ->
            (match expression.typ with
            | Basic_core.Enum reference
              when String.equal (key reference.name) (key declaration.enum_name) ->
                Ok ()
            | _ -> bad expression.span "enum constructor type is inconsistent")
        | _ -> bad expression.span "enum constructor is not declared")
    | Basic_core.Parenthesized inner ->
        (match check inner with
        | Ok () when typ_equal expression.typ inner.typ -> Ok ()
        | Ok () -> bad expression.span "parenthesized type is inconsistent"
        | Error error -> Error error)
    | Basic_core.Unary (operator, inner) ->
        (match check inner with
        | Error error -> Error error
        | Ok () ->
            (match operator with
             | Basic_core.Not ->
                 if typ_equal inner.typ Basic_core.Boolean
                    && typ_equal expression.typ Basic_core.Boolean then Ok ()
                 else bad expression.span "unary NOT type is inconsistent"
             | Basic_core.Negate | Basic_core.Positive ->
                 if typ_equal inner.typ Basic_core.Integer
                    && typ_equal expression.typ Basic_core.Integer then Ok ()
                 else bad expression.span "unary type is inconsistent"))
    | Basic_core.Binary (operator, left, right) ->
        (match check left, check right with
        | Error error, _ | _, Error error -> Error error
        | Ok (), Ok () ->
            let arithmetic =
              match operator with
              | Basic_core.Add | Basic_core.Subtract | Basic_core.Multiply
              | Basic_core.Divide | Basic_core.Mod -> true
              | _ -> false
            in
            let ordering =
              match operator with
              | Basic_core.Less | Basic_core.Less_equal | Basic_core.Greater
              | Basic_core.Greater_equal -> true
              | _ -> false
            in
            let equality =
              match operator with
              | Basic_core.Equal | Basic_core.Not_equal -> true
              | _ -> false
            in
            let logical =
              match operator with
              | Basic_core.And | Basic_core.Or -> true
              | _ -> false
            in
            if arithmetic && typ_equal left.typ Basic_core.Integer
               && typ_equal right.typ Basic_core.Integer
               && typ_equal expression.typ Basic_core.Integer then Ok ()
            else if operator = Basic_core.Add
                    && typ_equal left.typ Basic_core.Lovelace
                    && typ_equal right.typ Basic_core.Lovelace
                    && typ_equal expression.typ Basic_core.Lovelace then Ok ()
            else if ordering && typ_equal left.typ right.typ
                    && (typ_equal left.typ Basic_core.Integer
                       || typ_equal left.typ Basic_core.PosixTime
                       || typ_equal left.typ Basic_core.Lovelace)
                    && typ_equal expression.typ Basic_core.Boolean then Ok ()
            else if equality && typ_equal left.typ right.typ
                    && typ_equal expression.typ Basic_core.Boolean then Ok ()
            else if logical && typ_equal left.typ Basic_core.Boolean
                    && typ_equal right.typ Basic_core.Boolean
                    && typ_equal expression.typ Basic_core.Boolean then Ok ()
            else if not arithmetic && not ordering && not equality && not logical then Ok ()
            else bad expression.span "binary expression type is inconsistent")
    | Basic_core.Signer_present { signers; signer } ->
        (match check signers with
         | Error error -> Error error
         | Ok () ->
             (match check signer with
              | Error error -> Error error
              | Ok ()
                when is_signer_list_type declarations signers.typ
                     && typ_equal signer.typ Basic_core.PaymentKeyHash
                     && typ_equal expression.typ Basic_core.Boolean ->
                  Ok ()
              | Ok () -> bad expression.span
                          "SIGNER_PRESENT expression type is inconsistent"))
    | Basic_core.Validity_starts_at_or_after { validity_lower; deadline } ->
        (match check validity_lower, check deadline with
         | Error error, _ | _, Error error -> Error error
         | Ok (), Ok ()
           when typ_equal validity_lower.typ Basic_core.PosixTime
                && typ_equal deadline.typ Basic_core.PosixTime
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok (), Ok () ->
             bad expression.span
               "VALIDITY_STARTS_AT_OR_AFTER expression type is inconsistent")
    | Basic_core.Output_paid_to { output; beneficiary } ->
        if not allow_tx_output then
          bad expression.span
            "OUTPUT_PAID_TO is only valid inside a live transaction-output reduction"
        else
        (match check output, check beneficiary with
         | Error error, _ | _, Error error -> Error error
         | Ok (), Ok ()
           when typ_equal output.typ Basic_core.TxOutput
                && typ_equal beneficiary.typ Basic_core.PaymentKeyHash
                && typ_equal expression.typ Basic_core.Boolean -> Ok ()
         | Ok (), Ok () -> bad expression.span "OUTPUT_PAID_TO type is inconsistent")
    | Basic_core.Transaction_signed_by { signer } ->
        (match check signer with
         | Error error -> Error error
         | Ok ()
           when typ_equal signer.typ Basic_core.PaymentKeyHash
                && typ_equal expression.typ Basic_core.Boolean -> Ok ()
         | Ok () -> bad expression.span "TRANSACTION_SIGNED_BY type is inconsistent")
    | Basic_core.Transaction_redeemer_message { message } ->
        (match check message with
         | Error error -> Error error
         | Ok ()
           when typ_equal message.typ Basic_core.ByteString
                && typ_equal expression.typ Basic_core.Boolean -> Ok ()
         | Ok () ->
             bad expression.span
               "TRANSACTION_REDEEMER_MESSAGE type is inconsistent")
    | Basic_core.Transaction_authority_spent { tx_id; index } ->
        (match check tx_id, check index with
         | Error error, _ | _, Error error -> Error error
         | Ok (), Ok ()
           when typ_equal tx_id.typ Basic_core.TxId
                && typ_equal index.typ Basic_core.Integer
                && typ_equal expression.typ Basic_core.Boolean -> Ok ()
         | Ok (), Ok () ->
             bad expression.span
               "TRANSACTION_AUTHORITY_SPENT type is inconsistent")
    | Basic_core.Transaction_mints_exactly_one ->
        if typ_equal expression.typ Basic_core.Boolean then Ok ()
        else
          bad expression.span
            "TRANSACTION_MINTS_EXACTLY_ONE type is inconsistent"
    | Basic_core.Transaction_validity_starts_at_or_after { deadline } ->
        (match check deadline with
         | Error error -> Error error
         | Ok ()
           when typ_equal deadline.typ Basic_core.PosixTime
                && typ_equal expression.typ Basic_core.Boolean -> Ok ()
         | Ok () ->
             bad expression.span
               "TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER type is inconsistent")
    | Basic_core.Transaction_validity_starts_after { deadline } ->
        (match check deadline with
         | Error error -> Error error
         | Ok ()
           when typ_equal deadline.typ Basic_core.PosixTime
                && typ_equal expression.typ Basic_core.Boolean -> Ok ()
         | Ok () ->
             bad expression.span
               "TRANSACTION_VALIDITY_STARTS_AFTER type is inconsistent")
    (* Gap-closure 2026-10-03 lane T-A: the validity-end projection reads
       PosixTime; the fences read PosixTime bounds and yield Boolean. *)
    | Basic_core.Context_validity_end ->
        if typ_equal expression.typ Basic_core.PosixTime then Ok ()
        else
          bad expression.span "Ctx.ValidityEnd type is inconsistent"
    | Basic_core.Context_validity_start ->
        if typ_equal expression.typ Basic_core.PosixTime then Ok ()
        else
          bad expression.span "Ctx.ValidityStart type is inconsistent"
    | Basic_core.Context_signers -> (
        match expression.typ with
        | Basic_core.List (_, Basic_core.PaymentKeyHash, _) -> Ok ()
        | _ -> bad expression.span "Ctx.Signers type is inconsistent")
    | Basic_core.Redeemer_constr_tag ->
        if typ_equal expression.typ Basic_core.Integer then Ok ()
        else bad expression.span "redeemer Constr tag type is inconsistent"
    (* Lane 89 r2: the redeemer/script-field value views carry the operand
       type they elaborate from. *)
    | Basic_core.Redeemer_int ->
        if typ_equal expression.typ Basic_core.Integer then Ok ()
        else bad expression.span "Ctx.Redeemer integer view type is inconsistent"
    | Basic_core.Redeemer_time ->
        if typ_equal expression.typ Basic_core.PosixTime then Ok ()
        else bad expression.span "Ctx.Redeemer time view type is inconsistent"
    | Basic_core.Redeemer_key ->
        if typ_equal expression.typ Basic_core.PaymentKeyHash then Ok ()
        else bad expression.span "Ctx.Redeemer key view type is inconsistent"
    | Basic_core.Script_ref ->
        if typ_equal expression.typ Basic_core.ScriptContext then Ok ()
        else bad expression.span "Ctx.Script.Ref type is inconsistent"
    | Basic_core.Script_ref_id ->
        (* Lane 89 r3: the Ref.Id view is TxId-typed (32-byte transaction
           id); PaymentKeyHash positions refuse it at check time. *)
        if typ_equal expression.typ Basic_core.TxId then Ok ()
        else bad expression.span "Ctx.Script.Ref.Id type is inconsistent"
    | Basic_core.Script_policy ->
        if typ_equal expression.typ Basic_core.PaymentKeyHash then Ok ()
        else bad expression.span "Ctx.Script.Policy type is inconsistent"
    | Basic_core.Validity_ends_at_or_before { bound }
    | Basic_core.Validity_ends_before { bound } -> (
        match check bound with
        | Error error -> Error error
        | Ok ()
          when typ_equal bound.typ Basic_core.PosixTime
               && typ_equal expression.typ Basic_core.Boolean -> Ok ()
        | Ok () ->
            bad expression.span "validity-end fence type is inconsistent")
    | Basic_core.Value_paid_to_at_least { beneficiary; minimum } ->
        (match check beneficiary, check minimum with
         | Error error, _ | _, Error error -> Error error
         | Ok (), Ok ()
           when typ_equal beneficiary.typ Basic_core.PaymentKeyHash
                && (typ_equal minimum.typ Basic_core.Lovelace
                   || typ_equal minimum.typ Basic_core.Integer)
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok (), Ok () ->
             bad expression.span "VALUE_PAID_TO_AT_LEAST type is inconsistent")
    | Basic_core.Sha2_256_equals { preimage; digest } ->
        (match check preimage, check digest with
         | Error error, _ | _, Error error -> Error error
         | Ok (), Ok ()
           when typ_equal preimage.typ Basic_core.ByteString
                && typ_equal digest.typ Basic_core.ByteString
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok (), Ok () -> bad expression.span "SHA2_256_EQ type is inconsistent")
    | Basic_core.Outputs_pay_asset_at_least { beneficiary; policy; name; bound }
      ->
        (match check beneficiary, check policy, check name, check bound with
         | Error error, _, _, _ | _, Error error, _, _
         | _, _, Error error, _ | _, _, _, Error error -> Error error
         | Ok (), Ok (), Ok (), Ok ()
           when typ_equal beneficiary.typ Basic_core.PaymentKeyHash
                && typ_equal policy.typ Basic_core.ByteString
                && typ_equal name.typ Basic_core.ByteString
                && typ_equal bound.typ Basic_core.Integer
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok (), Ok (), Ok (), Ok () ->
             bad expression.span
               "OUTPUTS_PAY_ASSET_AT_LEAST type is inconsistent")
    | Basic_core.Inputs_pay_asset_at_least { policy; name; bound }
    | Basic_core.Mints_asset_at_least { policy; name; bound } ->
        (match check policy, check name, check bound with
         | Error error, _, _ | _, Error error, _ | _, _, Error error ->
             Error error
         | Ok (), Ok (), Ok ()
           when typ_equal policy.typ Basic_core.ByteString
                && typ_equal name.typ Basic_core.ByteString
                && typ_equal bound.typ Basic_core.Integer
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok (), Ok (), Ok () ->
             bad expression.span "value predicate type is inconsistent")
    | Basic_core.Mints_asset_exactly { policy; name; quantity } ->
        (match check policy, check name, check quantity with
         | Error error, _, _ | _, Error error, _ | _, _, Error error ->
             Error error
         | Ok (), Ok (), Ok ()
           when typ_equal policy.typ Basic_core.ByteString
                && typ_equal name.typ Basic_core.ByteString
                && typ_equal quantity.typ Basic_core.Integer
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok (), Ok (), Ok () ->
             bad expression.span "value predicate type is inconsistent")
    | Basic_core.Output_paid_any_asset { beneficiary; policy; name } ->
        (match check beneficiary, check policy, check name with
         | Error error, _, _ | _, Error error, _ | _, _, Error error ->
             Error error
         | Ok (), Ok (), Ok ()
           when typ_equal beneficiary.typ Basic_core.PaymentKeyHash
                && typ_equal policy.typ Basic_core.ByteString
                && typ_equal name.typ Basic_core.ByteString
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok (), Ok (), Ok () ->
             bad expression.span "OUTPUT_PAID_ANY_ASSET type is inconsistent")
    | Basic_core.Continuation_datum_int_at_least { party; bound; _ }
    | Basic_core.Continuation_datum_bytes_equal { party; own = bound; _ } ->
        (match check party, check bound with
         | Error error, _ | _, Error error -> Error error
         | Ok (), Ok ()
           when typ_equal party.typ Basic_core.PaymentKeyHash
                && (typ_equal bound.typ Basic_core.Integer
                   || typ_equal bound.typ Basic_core.PosixTime
                   || typ_equal bound.typ Basic_core.PaymentKeyHash
                   || typ_equal bound.typ Basic_core.TxId
                   || typ_equal bound.typ Basic_core.ByteString)
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok (), Ok () ->
             bad expression.span
               "CONTINUATION_DATUM operand type is inconsistent")
| Basic_core.Own_script_credential_eq { credential } ->
        (match check credential with
         | Error error -> Error error
         | Ok ()
           when typ_equal credential.typ Basic_core.Credential
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok () ->
             bad expression.span
               "OWN_SCRIPT_CREDENTIAL_EQ type is inconsistent")
    | Basic_core.Outputs_pay_asset_at_least_own_script { policy; name; bound }
      ->
        (match check policy, check name, check bound with
         | Error error, _, _ | _, Error error, _ | _, _, Error error ->
             Error error
         | Ok (), Ok (), Ok ()
           when typ_equal policy.typ Basic_core.ByteString
                && typ_equal name.typ Basic_core.ByteString
                && typ_equal bound.typ Basic_core.Integer
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok (), Ok (), Ok () ->
             bad expression.span
               "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT type is inconsistent")
    | Basic_core.Output_paid_any_asset_own_script { policy; name } ->
        (match check policy, check name with
         | Error error, _ | _, Error error -> Error error
         | Ok (), Ok ()
           when typ_equal policy.typ Basic_core.ByteString
                && typ_equal name.typ Basic_core.ByteString
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok (), Ok () ->
             bad expression.span
               "OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT type is inconsistent")
    | Basic_core.Reward_credential_eq { credential } ->
        (match check credential with
         | Error error -> Error error
         | Ok ()
           when typ_equal credential.typ Basic_core.Credential
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok () ->
             bad expression.span
               "REWARD_CREDENTIAL_EQ type is inconsistent")
    | Basic_core.Reward_pays_to_key { key } ->
        (match check key with
         | Error error -> Error error
         | Ok ()
           when typ_equal key.typ Basic_core.PaymentKeyHash
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok () ->
             bad expression.span "REWARD_PAYS_TO_KEY type is inconsistent")
    | Basic_core.Reward_withdrawn_present ->
        if typ_equal expression.typ Basic_core.Boolean then Ok ()
        else
          bad expression.span "REWARD_WITHDRAWN_PRESENT type is inconsistent"
    | Basic_core.Reward_withdrawn_at_least { bound } ->
        (match check bound with
         | Error error -> Error error
         | Ok ()
           when typ_equal bound.typ Basic_core.Integer
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok () ->
             bad expression.span
               "REWARD_WITHDRAWN_AT_LEAST type is inconsistent")
    | Basic_core.Mints_own_asset_at_least { name; bound } ->
        (match check name, check bound with
         | Error error, _ | _, Error error -> Error error
         | Ok (), Ok ()
           when typ_equal name.typ Basic_core.ByteString
                && typ_equal bound.typ Basic_core.Integer
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok (), Ok () ->
             bad expression.span "MINTS_OWN_ASSET_AT_LEAST type is inconsistent")
    | Basic_core.Mints_own_asset_present { name } ->
        (match check name with
         | Error error -> Error error
         | Ok ()
           when typ_equal name.typ Basic_core.ByteString
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok () ->
             bad expression.span "MINTS_OWN_ASSET_PRESENT type is inconsistent")
    | Basic_core.Mints_own_assets_exactly { count } ->
        (match check count with
         | Error error -> Error error
         | Ok ()
           when typ_equal count.typ Basic_core.Integer
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok () ->
             bad expression.span "MINTS_OWN_ASSETS_EXACTLY type is inconsistent")
    | Basic_core.Cert_at_index { index } ->
        (match check index with
         | Error error -> Error error
         | Ok ()
           when typ_equal index.typ Basic_core.Integer
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok () -> bad expression.span "CERT_AT_INDEX type is inconsistent")
    | Basic_core.Cert_credential_is { credential }
    | Basic_core.Voter_credential_is { credential } ->
        (match check credential with
         | Error error -> Error error
         | Ok ()
           when typ_equal credential.typ Basic_core.Credential
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok () ->
             bad expression.span
               "governance credential REQUIRE type is inconsistent")
    | Basic_core.Voter_is_committee | Basic_core.Voter_is_drep
    | Basic_core.Voter_is_stake_pool ->
        if typ_equal expression.typ Basic_core.Boolean then Ok ()
        else bad expression.span "VOTER_IS_* type is inconsistent"
    | Basic_core.Proposal_deposit_at_least { bound } ->
        (match check bound with
         | Error error -> Error error
         | Ok ()
           when typ_equal bound.typ Basic_core.Integer
                && typ_equal expression.typ Basic_core.Boolean ->
             Ok ()
         | Ok () ->
             bad expression.span
               "PROPOSAL_DEPOSIT_AT_LEAST type is inconsistent")
    | Basic_core.Proposal_action_is _ ->
        if typ_equal expression.typ Basic_core.Boolean then Ok ()
        else bad expression.span "PROPOSAL_ACTION_IS type is inconsistent"
    | Basic_core.Field_projection (receiver, field) ->
        (match check receiver, receiver.typ with
        | Error error, _ -> Error error
        | Ok (), Basic_core.Record reference ->
            (match find_record declarations reference.name with
            | None -> bad expression.span "projection record is unknown"
            | Some declaration ->
                (match find_record_field declaration field.field_name with
                | Some canonical
                  when String.equal (key field.record_name)
                         (key canonical.record_name)
                       && typ_equal field.typ canonical.typ
                       && typ_equal expression.typ canonical.typ ->
                    Ok ()
                | _ -> bad expression.span "record projection metadata is inconsistent"))
        | Ok (), Basic_core.TxOutput when allow_tx_output
            && String.equal (key field.record_name) "txoutput"
            && String.equal (key field.field_name) "lovelace"
            && typ_equal field.typ Basic_core.Lovelace
            && typ_equal expression.typ Basic_core.Lovelace -> Ok ()
        | Ok (), _ -> bad expression.span "projection receiver is not a record")
    | Basic_core.Call (signature, arguments) ->
        (match find_function functions signature.name with
        | None -> bad expression.span "call names an unknown function"
        | Some (definition : Basic_core.function_definition)
          when not (signature_equal signature definition.signature) ->
            bad expression.span "embedded call signature is inconsistent"
        | Some definition ->
            if not (typ_equal expression.typ definition.signature.return_type) then
              bad expression.span "call return type is inconsistent"
            else
              let rec args parameters arguments =
                match parameters, arguments with
                | [], [] -> Ok ()
                | (parameter : Basic_core.function_parameter) :: parameters,
                  (argument : Basic_core.expr) :: arguments ->
                    if not (typ_equal parameter.typ argument.typ) then
                      bad argument.span "call argument type is inconsistent"
                    else
                      (match check argument with
                      | Error error -> Error error
                      | Ok () -> args parameters arguments)
                | _ -> bad expression.span "call argument arity is inconsistent"
              in
              args definition.signature.parameters arguments)
  in
  check expression

let preflight_binding declarations span (binding : Basic_core.binding) =
  if String.length binding.declared_name = 0 then
    Error (span, "binding name must not be empty")
  else if binding.typ = Basic_core.TxOutput then
    if binding.kind = Basic_core.Loop_variable then Ok ()
    else Error (span, "TxOutput binding is only valid for live loop variables")
  else valid_type declarations span binding.typ

let declared_list_type declarations typ =
  match typ with
  | Basic_core.List (reference, element, max_size) ->
      (match find_list declarations reference.name with
       | Some declaration when
           Z.equal max_size declaration.max_size
           && typ_equal element declaration.element_type -> true
       | _ -> false)
  | _ -> false

module Int_set = Set.Make (Int)

let validate_statement_ids (validator : Basic_core.validator) =
  let rec statements seen = function
    | [] -> Ok seen
    | (statement : Basic_core.statement) :: rest ->
        if statement.id < 0 then
          Error (statement.span, "statement ID must not be negative")
        else if Int_set.mem statement.id seen then
          Error (statement.span, "statement ID is duplicated in validator")
        else
          let seen = Int_set.add statement.id seen in
          let nested bodies =
            List.fold_left
              (fun result body ->
                match result with
                | Error _ -> result
                | Ok seen -> statements seen body)
              (Ok seen) bodies
          in
          (match statement.node with
          | Basic_core.If (_, then_body, else_body) ->
              (match nested [ then_body; else_body ] with
              | Error error -> Error error
              | Ok seen -> statements seen rest)
          | Basic_core.Select (_, cases, default_body) ->
              let bodies = List.map (fun (case : Basic_core.case) -> case.body) cases in
              let bodies =
                match default_body with None -> bodies | Some body -> bodies @ [ body ]
              in
              (match nested bodies with
              | Error error -> Error error
              | Ok seen -> statements seen rest)
          | Basic_core.For_each (_, _, body) ->
              (match nested [ body ] with
               | Error error -> Error error
               | Ok seen -> statements seen rest)
          | _ -> statements seen rest)
  in
  match statements Int_set.empty validator.body with
  | Ok _ -> Ok ()
  | Error error -> Error error

let strict_binding_equal (left : Basic_core.binding) (right : Basic_core.binding) =
  String.equal (key left.declared_name) (key right.declared_name)
  && typ_equal left.typ right.typ
  && left.kind = right.kind
  && left.span = right.span

let direct_binding environment ~typ ~kind (expression : Basic_core.expr) =
  match expression.node with
  | Basic_core.Name binding
    when binding.kind = kind && typ_equal binding.typ typ ->
      (match String_map.find_opt (key binding.declared_name) environment with
       | Some visible when strict_binding_equal binding visible -> Some visible
       | _ -> None)
  | _ -> None

let preflight_live_reduction declarations functions environment
    ~(output : Basic_core.binding) ~max_outputs ~bound_span
    ~(predicate : Basic_core.expr) ~(contribution : Basic_core.expr)
    ~(accumulator : Basic_core.binding) ~loop_span ~sum_span =
  let bad span message = Error (span, message) in
  if output.kind <> Basic_core.Loop_variable
     || output.typ <> Basic_core.TxOutput then
    bad loop_span "live reduction output binding is inconsistent"
  else if accumulator.kind <> Basic_core.Dim
          || accumulator.typ <> Basic_core.Lovelace then
    bad sum_span "live reduction accumulator is not an unassigned Lovelace DIM"
  else if
    (match max_outputs with
     | None -> false
     | Some cap -> Z.sign cap <= 0)
  then
    bad bound_span "live reduction bound must be a positive supported integer"
  else
    match String_map.find_opt (key accumulator.declared_name) environment with
    | None -> bad sum_span "live reduction accumulator is not visible"
    | Some visible when not (strict_binding_equal accumulator visible) ->
        bad sum_span "live reduction accumulator binding is inconsistent"
    | Some _ ->
        let body_environment =
          String_map.add (key output.declared_name) output environment
        in
        (match predicate.node with
         | Basic_core.Output_paid_to { output = predicate_output; beneficiary } ->
             (match direct_binding body_environment ~typ:Basic_core.TxOutput
                      ~kind:Basic_core.Loop_variable predicate_output,
                    direct_binding environment ~typ:Basic_core.PaymentKeyHash
                      ~kind:Basic_core.Parameter beneficiary with
              | Some predicate_output, Some _beneficiary
                when strict_binding_equal predicate_output output ->
                  (match
                     contribution.node with
                   | Basic_core.Field_projection
                       (receiver, { record_name; field_name; typ; _ })
                     when String.equal (key record_name) "txoutput"
                          && String.equal (key field_name) "lovelace"
                          && typ = Basic_core.Lovelace
                          && contribution.typ = Basic_core.Lovelace ->
                       (match direct_binding body_environment ~typ:Basic_core.TxOutput
                                ~kind:Basic_core.Loop_variable receiver with
                        | Some receiver when strict_binding_equal receiver output ->
                            (match preflight_expr ~allow_tx_output:true
                                     declarations functions
                                     body_environment predicate,
                                   preflight_expr ~allow_tx_output:true
                                     declarations functions
                                     body_environment contribution with
                             | Ok (), Ok () -> Ok ()
                             | Error error, _ | _, Error error -> Error error)
                        | _ -> bad sum_span
                                 "live SUM must project the loop Output binding")
                   | _ -> bad sum_span
                            "live SUM must project the Lovelace field")
              | _ -> bad predicate.span
                       "live filter bindings are not the checked closed shape")
         | _ -> bad predicate.span
                  "live filter must be OUTPUT_PAID_TO(Output, parameter)")

let preflight_statements declarations functions environment statements =
  let rec list environment = function
    | [] -> Ok true
    | (statement : Basic_core.statement) :: rest ->
        let terminal () =
          match rest with
          | [] -> Ok false
          | (following : Basic_core.statement) :: _ ->
              Error (following.span, "statement follows a terminal statement")
        in
        (match statement.node with
        | Basic_core.Declare binding ->
            (match preflight_binding declarations statement.span binding with
            | Error error -> Error error
            | Ok () when binding.kind <> Basic_core.Dim ->
                Error (statement.span, "DECLARE must contain DIM")
            | Ok () when String_map.mem (key binding.declared_name) environment ->
                Error (statement.span, "duplicate visible binding")
            | Ok () ->
                list (String_map.add (key binding.declared_name) binding environment)
                  rest)
        | Basic_core.Bind (binding, expression) ->
            (match preflight_binding declarations statement.span binding with
            | Error error -> Error error
            | Ok () when binding.kind <> Basic_core.Let
                         && binding.kind <> Basic_core.Const
                         && binding.kind <> Basic_core.Compute ->
                Error (statement.span, "BIND must contain LET, CONST, or COMPUTE")
            | Ok () when String_map.mem (key binding.declared_name) environment ->
                Error (statement.span, "duplicate visible binding")
            | Ok () ->
                (match preflight_expr declarations functions environment expression with
                | Error error -> Error error
                | Ok () when not (typ_equal binding.typ expression.typ) ->
                    Error (expression.span, "binding type is inconsistent")
                | Ok () ->
                    list (String_map.add (key binding.declared_name) binding environment)
                      rest))
        | Basic_core.Assign (binding, expression) ->
            (match String_map.find_opt (key binding.declared_name) environment with
            | Some visible when visible.kind = Basic_core.Dim
                              && binding_equal binding visible ->
                (match preflight_expr declarations functions environment expression with
                | Error error -> Error error
                | Ok () when not (typ_equal visible.typ expression.typ) ->
                    Error (expression.span, "assignment type is inconsistent")
                | Ok () -> list environment rest)
            | Some _ -> Error (statement.span, "assignment targets an immutable binding")
            | None -> Error (statement.span, "assignment target is not bound"))
        | Basic_core.For_each (binding, iterable, body) ->
            (match preflight_binding declarations statement.span binding with
             | Error error -> Error error
             | Ok () when binding.kind <> Basic_core.Loop_variable ->
                 Error (statement.span, "FOR EACH binding has the wrong kind")
             | Ok () when body = [] ->
                 Error (statement.span, "FOR EACH body must not be empty")
             | Ok () ->
                 (match
                    preflight_expr declarations functions environment iterable
                  with
                  | Error error -> Error error
                  | Ok () when not (declared_list_type declarations iterable.typ) ->
                      Error (iterable.span,
                             "FOR EACH iterable is not an exact declared LIST")
                  | Ok () ->
                      (match iterable.typ with
                       | Basic_core.List (_, element, _) when
                           not (typ_equal binding.typ element) ->
                           Error (binding.span,
                                  "FOR EACH binding type does not match the list element type")
                       | Basic_core.List _ when
                           String_map.mem (key binding.declared_name) environment ->
                           Error (binding.span, "FOR EACH binding shadows a visible binding")
                       | Basic_core.List _ ->
                           let body_environment =
                             String_map.add (key binding.declared_name) binding environment
                           in
                    (match list body_environment body with
                            | Error error -> Error error
                            | Ok _ -> list environment rest)
                       | _ ->
                           Error (iterable.span,
                                  "FOR EACH iterable is not an exact declared LIST"))))
        | Basic_core.Reduce_transaction_outputs
            { output; max_outputs; bound_span; predicate; contribution;
              accumulator; accumulator_use_span = _; loop_span; sum_span } ->
            (match
               preflight_live_reduction declarations functions environment
                 ~output ~max_outputs ~bound_span ~predicate ~contribution
                 ~accumulator ~loop_span ~sum_span
             with
             | Error error -> Error error
             | Ok () -> list environment rest)
        | Basic_core.Require expression ->
            (match preflight_expr declarations functions environment expression with
            | Ok () when typ_equal expression.typ Basic_core.Boolean -> list environment rest
            | Ok () -> Error (expression.span, "REQUIRE must be Boolean")
            | Error error -> Error error)
        | Basic_core.Accept | Basic_core.Reject _ -> terminal ()
        | Basic_core.If (test, then_body, else_body) ->
            (match preflight_expr declarations functions environment test with
            | Error error -> Error error
            | Ok () when not (typ_equal test.typ Basic_core.Boolean) ->
                Error (test.span, "IF must be Boolean")
            | Ok () ->
                (match list environment then_body, list environment else_body with
                | Error error, _ | _, Error error -> Error error
                | Ok false, Ok false -> terminal ()
                | Ok _, Ok _ -> list environment rest))
        | Basic_core.Select (scrutinee, cases, default_body) ->
            (match preflight_expr declarations functions environment scrutinee with
            | Error error -> Error error
            | Ok () ->
                let rec check_cases flows = function
                  | [] -> Ok (List.rev flows)
                  | (case : Basic_core.case) :: rest ->
                      (match case.pattern.node with
                      | Basic_core.Int _ | Basic_core.Bool _
                      | Basic_core.Enum_constructor _ ->
                          (match
                             preflight_expr declarations functions environment case.pattern
                           with
                          | Error error -> Error error
                          | Ok () when not (typ_equal case.pattern.typ scrutinee.typ) ->
                              Error (case.span, "SELECT pattern type is inconsistent")
                          | Ok () ->
                              (match list environment case.body with
                              | Error error -> Error error
                              | Ok flow -> check_cases (flow :: flows) rest))
                      | _ -> Error (case.span, "SELECT patterns must be literals"))
                in
                (match check_cases [] cases, default_body with
                | Error error, _ -> Error error
                | Ok _, None -> list environment rest
                | Ok flows, Some body ->
                    (match list environment body with
                    | Ok flow ->
                        if flow || List.exists (fun branch -> branch) flows then
                          list environment rest
                        else terminal ()
                    | Error error -> Error error)))
        | Basic_core.With_as (_, _, body) -> list environment body
        | Basic_core.Match_as (_, arms, default_body) ->
            let rec arms_loop = function
              | [] -> list environment default_body
              | (arm : Basic_core.match_arm) :: rest -> (
                  match list environment arm.body with
                  | Error error -> Error error
                  | Ok _ -> arms_loop rest)
            in
            arms_loop arms)
  in
  list environment statements

let preflight_contract declarations function_index
    (contract : Basic_core.contract) =
  let check_function (definition : Basic_core.function_definition) =
    let rec parameters environment seen = function
      | [] -> preflight_expr declarations function_index environment definition.body
      | (parameter : Basic_core.function_parameter) :: rest ->
          if String.length parameter.declared_name = 0
             || String_map.mem (key parameter.declared_name) seen then
            Error (parameter.span, "invalid or duplicate function parameter")
          else
            (match
               if parameter.typ = Basic_core.TxOutput then
                 Error (parameter.span,
                        "TxOutput function parameters are context-only")
               else valid_type declarations parameter.span parameter.typ
             with
            | Error error -> Error error
            | Ok () ->
                let binding =
                  { Basic_core.declared_name = parameter.declared_name;
                    typ = parameter.typ; kind = Basic_core.Parameter;
                    span = parameter.span; origin = Basic_core.Origin_dynamic }
                in
                parameters
                  (String_map.add (key parameter.declared_name) binding environment)
                  (String_map.add (key parameter.declared_name) () seen) rest)
    in
    (match
       if definition.signature.return_type = Basic_core.TxOutput then
         Error (definition.signature.span,
                "TxOutput function results are context-only")
       else
         valid_type declarations definition.signature.span
           definition.signature.return_type
     with
    | Error error -> Error error
    | Ok () when not (typ_equal definition.body.typ definition.signature.return_type) ->
        Error (definition.body.span, "function return type is inconsistent")
    | Ok () -> parameters String_map.empty String_map.empty
                 definition.signature.parameters)
  in
  let rec check_functions = function
    | [] -> Ok ()
    | definition :: rest ->
        (match check_function definition with
        | Error error -> Error error
        | Ok () -> check_functions rest)
  in
  let rec validators = function
    | [] -> Ok ()
    | (validator : Basic_core.validator) :: rest ->
        let rec parameters environment = function
          | [] ->
              (match
                 preflight_statements declarations function_index environment
                   validator.body
               with
              | Error error -> Error error
              | Ok _ -> Ok ())
          | (parameter : Basic_core.binding) :: rest ->
              (match preflight_binding declarations parameter.span parameter with
              | Error error -> Error error
              | Ok () when parameter.kind <> Basic_core.Parameter ->
                  Error (parameter.span, "validator parameter has wrong kind")
              | Ok () when String_map.mem (key parameter.declared_name) environment ->
                  Error (parameter.span, "duplicate validator parameter")
              | Ok () ->
                  parameters
                    (String_map.add (key parameter.declared_name) parameter environment)
                    rest)
        in
        (match validate_statement_ids validator with
        | Error error -> Error error
        | Ok () ->
            (match parameters String_map.empty validator.parameters with
            | Error error -> Error error
            | Ok () -> validators rest))
  in
  match check_functions contract.functions with
  | Error error -> Error error
  | Ok () -> validators contract.validators
