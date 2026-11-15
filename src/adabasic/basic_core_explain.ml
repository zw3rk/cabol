(** A5 checked-Core explanation.

    Every location suffix has the form [ [at FILENAME:LINE:COLUMN] ] and uses
    the start of the checked Core node.  The renderer is deliberately
    structural: it traverses [Basic_core] and never evaluates an expression
    or consults the source text. *)

open Basic_core

let location (span : Syntax.span) =
  Printf.sprintf "[at %s:%d:%d]" span.start.filename span.start.line
    span.start.column

let type_name = function
  | Basic_core.Integer -> "INTEGER"
  | Boolean -> "BOOLEAN"
  | ByteString -> "BYTESTRING"
  | PosixTime -> "POSIXTIME"
  | Lovelace -> "LOVELACE"
  | PaymentKeyHash -> "PAYMENTKEYHASH"
  | TxId -> "TXID"
  | Credential -> "CREDENTIAL"
  | TxOutput -> "TXOUTPUT"
  | ScriptContext -> "SCRIPTCONTEXT"
  | Enum reference -> reference.name
  | Record reference -> reference.name
  | Constr reference -> reference.name
  | List (reference, _, _) -> reference.name

let purpose_name = Basic_core.purpose_name

let binding_type (binding : Basic_core.binding) = type_name binding.typ

let transaction_outputs_text max_outputs =
  match max_outputs with
  | Some cap -> "TRANSACTION OUTPUTS UP TO " ^ Z.to_string cap
  | None -> "TRANSACTION OUTPUTS"

let transaction_outputs_bound_text max_outputs =
  match max_outputs with
  | Some cap -> Z.to_string cap
  | None -> "none"

let binary_operator = function
  | Basic_core.Multiply -> "*"
  | Divide -> "/"
  | Mod -> "MOD"
  | Add -> "+"
  | Subtract -> "-"
  | Equal -> "="
  | Not_equal -> "<>"
  | Less -> "<"
  | Less_equal -> "<="
  | Greater -> ">"
  | Greater_equal -> ">="
  | And -> "AND"
  | Or -> "OR"

let unary_operator = function
  | Basic_core.Negate -> "-"
  | Positive -> "+"
  | Not -> "NOT "

let precedence (node : Basic_core.expr_node) =
  match node with
  | Basic_core.Int _ | Bool _ | Bytes_literal _ | Name _
  | Enum_constructor _ | Time _
  | Keyhash _
  | Signer_present _ | Validity_starts_at_or_after _ | Output_paid_to _
  | Transaction_signed_by _ | Transaction_validity_starts_at_or_after _
  | Transaction_redeemer_message _ | Transaction_authority_spent _
  | Transaction_mints_exactly_one
  | Transaction_validity_starts_after _
  | Context_validity_end | Context_signers | Context_validity_start
  | Redeemer_constr_tag
  | Redeemer_int | Redeemer_time | Redeemer_key
  | Script_ref | Script_ref_id | Script_policy
  | Validity_ends_at_or_before _
  | Validity_ends_before _
  | Value_paid_to_at_least _ | Sha2_256_equals _
  | Outputs_pay_asset_at_least _ | Inputs_pay_asset_at_least _
  | Mints_asset_at_least _ | Mints_asset_exactly _
  | Output_paid_any_asset _
  | Continuation_datum_int_at_least _ | Continuation_datum_bytes_equal _
  | Own_script_credential_eq _ | Outputs_pay_asset_at_least_own_script _
  | Output_paid_any_asset_own_script _
  | Reward_credential_eq _ | Reward_pays_to_key _
  | Reward_withdrawn_present | Reward_withdrawn_at_least _
  | Mints_own_asset_at_least _ | Mints_own_asset_present _
  | Mints_own_assets_exactly _
  | Cert_at_index _ | Cert_credential_is _ | Voter_is_committee
  | Voter_is_drep | Voter_is_stake_pool | Voter_credential_is _
  | Proposal_deposit_at_least _ | Proposal_action_is _
  | Transaction_outputs _ | Call _ | Field_projection _ | Parenthesized _ ->
      6
  | Unary _ -> 5
  | Binary ((Multiply | Divide | Mod), _, _) -> 4
  | Binary ((Add | Subtract), _, _) -> 3
  | Binary
      ((Equal | Not_equal | Less | Less_equal | Greater | Greater_equal), _, _) ->
      2
  | Binary (And, _, _) -> 1
  | Binary (Or, _, _) -> 0

let quote_string value =
  "\"" ^ String.concat "\"\"" (String.split_on_char '"' value) ^ "\""

let hex_bytes bytes =
  String.concat ""
    (List.init (Bytes.length bytes) (fun i ->
         Printf.sprintf "%02x" (Char.code (Bytes.get bytes i))))

let quote_hex bytes = "\"" ^ hex_bytes bytes ^ "\""

let rec expression ?(parent_precedence = 0) (value : Basic_core.expr) =
  let own_precedence = precedence value.node in
  let text =
    match value.node with
    | Basic_core.Int number -> Z.to_string number
    | Bool true -> "TRUE"
    | Bool false -> "FALSE"
    | Bytes_literal bytes ->
        (* Render from the nominal type: TxId is canonical lowercase hex.
           Other byte literals keep their quoted source-byte rendering. *)
        (match value.typ with
         | Basic_core.TxId -> quote_hex bytes
         | _ -> quote_string (Bytes.to_string bytes))
    | Name binding -> binding.declared_name
    | Enum_constructor constructor -> constructor.name
    (* Source-stated literals render back in their canonical literal form:
       a deadline as its posix-ms integer, a keyhash as the 56-hex string. *)
    | Time number -> Z.to_string number
    | Keyhash bytes -> quote_hex bytes
    | Signer_present { signers; signer } ->
        Printf.sprintf "SIGNER_PRESENT(%s, %s)" (expression signers)
          (expression signer)
    | Validity_starts_at_or_after { validity_lower; deadline } ->
        Printf.sprintf "VALIDITY_STARTS_AT_OR_AFTER(%s, %s)"
          (expression validity_lower) (expression deadline)
    | Output_paid_to { output; beneficiary } ->
        Printf.sprintf "OUTPUT_PAID_TO(%s, %s)" (expression output)
          (expression beneficiary)
    | Transaction_signed_by { signer } ->
        Printf.sprintf "TRANSACTION_SIGNED_BY(%s)" (expression signer)
    | Transaction_redeemer_message { message } ->
        Printf.sprintf "TRANSACTION_REDEEMER_MESSAGE(%s)" (expression message)
    | Transaction_authority_spent { tx_id; index } ->
        Printf.sprintf "TRANSACTION_AUTHORITY_SPENT(%s, %s)"
          (expression tx_id) (expression index)
    | Transaction_mints_exactly_one -> "TRANSACTION_MINTS_EXACTLY_ONE()"
    | Transaction_validity_starts_at_or_after { deadline } ->
        Printf.sprintf "TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(%s)"
          (expression deadline)
    | Transaction_validity_starts_after { deadline } ->
        Printf.sprintf "TRANSACTION_VALIDITY_STARTS_AFTER(%s)"
          (expression deadline)
    | Context_validity_end -> "Ctx.ValidityEnd"
    | Context_signers -> "Ctx.Signers"
    | Context_validity_start -> "Ctx.ValidityStart"
    | Redeemer_constr_tag -> "REDEEMER CONSTR TAG"
    (* Lane 89 r2: the redeemer/script-field value views render as the
       surface spelling they elaborate from. *)
    | Redeemer_int -> "Ctx.Redeemer AS Integer"
    | Redeemer_time -> "Ctx.Redeemer AS PosixTime"
    | Redeemer_key -> "Ctx.Redeemer AS PaymentKeyHash"
    | Script_ref -> "Ctx.Script.Ref"
    | Script_ref_id -> "Ctx.Script.Ref.Id"
    | Script_policy -> "Ctx.Script.Policy"
    | Validity_ends_at_or_before { bound } ->
        Printf.sprintf "VALIDITY_ENDS_AT_OR_BEFORE(%s)" (expression bound)
    | Validity_ends_before { bound } ->
        Printf.sprintf "VALIDITY_ENDS_BEFORE(%s)" (expression bound)
    | Value_paid_to_at_least { beneficiary; minimum } ->
        Printf.sprintf "VALUE_PAID_TO_AT_LEAST(%s, %s)" (expression beneficiary)
          (expression minimum)
    | Sha2_256_equals { preimage; digest } ->
        Printf.sprintf "SHA2_256_EQ(%s, %s)" (expression preimage)
          (expression digest)
    | Outputs_pay_asset_at_least { beneficiary; policy; name; bound } ->
        Printf.sprintf "OUTPUTS_PAY_ASSET_AT_LEAST(%s, %s, %s, %s)"
          (expression beneficiary) (expression policy) (expression name)
          (expression bound)
    | Inputs_pay_asset_at_least { policy; name; bound } ->
        Printf.sprintf "INPUTS_PAY_ASSET_AT_LEAST(%s, %s, %s)"
          (expression policy) (expression name) (expression bound)
    | Mints_asset_at_least { policy; name; bound } ->
        Printf.sprintf "MINTS_ASSET_AT_LEAST(%s, %s, %s)" (expression policy)
          (expression name) (expression bound)
    | Mints_asset_exactly { policy; name; quantity } ->
        Printf.sprintf "MINTS_ASSET_EXACTLY(%s, %s, %s)" (expression policy)
          (expression name) (expression quantity)
    | Output_paid_any_asset { beneficiary; policy; name } ->
        Printf.sprintf "OUTPUT_PAID_ANY_ASSET(%s, %s, %s)"
          (expression beneficiary) (expression policy) (expression name)
    | Continuation_datum_int_at_least { party; tag; arity; field; bound } ->
        Printf.sprintf "CONTINUATION_DATUM_INT_AT_LEAST(%s, %s, %d, %d, %s)"
          (expression party) (Z.to_string tag) arity field (expression bound)
    | Continuation_datum_bytes_equal { party; tag; arity; field; own } ->
        Printf.sprintf "CONTINUATION_DATUM_BYTES_EQUAL(%s, %s, %d, %d, %s)"
          (expression party) (Z.to_string tag) arity field (expression own)
    | Own_script_credential_eq { credential } ->
        Printf.sprintf "OWN_SCRIPT_CREDENTIAL_EQ(%s)" (expression credential)
    | Outputs_pay_asset_at_least_own_script { policy; name; bound } ->
        Printf.sprintf "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(%s, %s, %s)"
          (expression policy) (expression name) (expression bound)
    | Output_paid_any_asset_own_script { policy; name } ->
        Printf.sprintf "OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(%s, %s)"
          (expression policy) (expression name)
    | Reward_credential_eq { credential } ->
        Printf.sprintf "REWARD_CREDENTIAL_EQ(%s)" (expression credential)
    | Reward_pays_to_key { key } ->
        Printf.sprintf "REWARD_PAYS_TO_KEY(%s)" (expression key)
    | Reward_withdrawn_present -> "REWARD_WITHDRAWN_PRESENT"
    | Reward_withdrawn_at_least { bound } ->
        Printf.sprintf "REWARD_WITHDRAWN_AT_LEAST(%s)" (expression bound)
    | Mints_own_asset_at_least { name; bound } ->
        Printf.sprintf "MINTS_OWN_ASSET_AT_LEAST(%s, %s)" (expression name)
          (expression bound)
    | Mints_own_asset_present { name } ->
        Printf.sprintf "MINTS_OWN_ASSET_PRESENT(%s)" (expression name)
    | Mints_own_assets_exactly { count } ->
        Printf.sprintf "MINTS_OWN_ASSETS_EXACTLY(%s)" (expression count)
    | Cert_at_index { index } ->
        Printf.sprintf "CERT_AT_INDEX(%s)" (expression index)
    | Cert_credential_is { credential } ->
        Printf.sprintf "CERT_CREDENTIAL_IS(%s)" (expression credential)
    | Voter_is_committee -> "VOTER_IS_COMMITTEE"
    | Voter_is_drep -> "VOTER_IS_DREP"
    | Voter_is_stake_pool -> "VOTER_IS_STAKE_POOL"
    | Voter_credential_is { credential } ->
        Printf.sprintf "VOTER_CREDENTIAL_IS(%s)" (expression credential)
    | Proposal_deposit_at_least { bound } ->
        Printf.sprintf "PROPOSAL_DEPOSIT_AT_LEAST(%s)" (expression bound)
    | Proposal_action_is { kind } ->
        let kind_name =
          List.assoc
            (Basic_core.governance_action_kind_tag kind)
            [ (0, "PARAMETER_CHANGE"); (1, "HARD_FORK_INITIATION");
              (2, "TREASURY_WITHDRAWALS"); (3, "NO_CONFIDENCE");
              (4, "UPDATE_COMMITTEE"); (5, "NEW_CONSTITUTION"); (6, "INFO") ]
        in
        Printf.sprintf "PROPOSAL_ACTION_IS(%s)" kind_name
    | Transaction_outputs { max_outputs; _ } ->
        transaction_outputs_text max_outputs
    | Call (signature, arguments) ->
        Printf.sprintf "%s(%s)" signature.name
          (String.concat ", " (List.map expression arguments))
    | Field_projection (receiver, field) ->
        Printf.sprintf "%s.%s" (expression receiver) field.field_name
    | Parenthesized inner -> "(" ^ expression inner ^ ")"
    | Unary (operator, inner) ->
        let inner_text =
          if precedence inner.node < own_precedence then
            "(" ^ expression inner ^ ")"
          else expression inner
        in
        unary_operator operator ^ inner_text
    | Binary (operator, left, right) ->
        let left_text = expression ~parent_precedence:own_precedence left in
        let right_needs_parens =
          precedence right.node < own_precedence
          || precedence right.node = own_precedence
        in
        let right_text =
          if right_needs_parens then "(" ^ expression right ^ ")"
          else expression right
        in
        left_text ^ " " ^ binary_operator operator ^ " " ^ right_text
  in
  if own_precedence < parent_precedence then "(" ^ text ^ ")" else text

let line ?(level = 0) text = String.make level ' ' ^ text
let located span text = text ^ " " ^ location span

let render_type_declaration declaration =
  match declaration with
  | Basic_core.Enum_declaration enum ->
      [line ~level:2
         (located enum.span
            (Printf.sprintf "TYPE %s AS ENUM (%s)" enum.enum_name
               (String.concat ", "
                  (List.map
                     (fun (constructor : Basic_core.enum_constructor) ->
                       constructor.name)
                     enum.constructors))))]
  | Basic_core.Record_declaration record ->
      let header =
        line ~level:2
          (located record.span
             (Printf.sprintf "TYPE %s AS RECORD" record.record_name))
      in
      let fields =
        List.map
          (fun (field : Basic_core.record_field) ->
            line ~level:4
              (located field.span
                 (Printf.sprintf "%s AS %s" field.field_name
                    (type_name field.typ))))
          record.fields
      in
      header :: fields
      @ [line ~level:2 "END TYPE"]
  | Basic_core.List_declaration list ->
      [line ~level:2
         (located list.span
            (Printf.sprintf "TYPE %s AS LIST OF %s MAX %s" list.list_name
               (type_name list.element_type) (Z.to_string list.max_size)))]
  | Basic_core.Constr_declaration constr ->
      let header =
        line ~level:2
          (located constr.span
             (Printf.sprintf "TYPE %s AS CONSTR %s ("
                constr.constr_name (Z.to_string constr.tag)))
      in
      let fields =
        List.map
          (fun (field : Basic_core.constr_field) ->
            line ~level:4
              (located field.span
                 (Printf.sprintf "%s AS %s," field.field_name
                    (type_name field.typ))))
          constr.fields
      in
      header :: fields @ [ line ~level:2 ")" ]

let render_function (definition : Basic_core.function_definition) =
  let signature = definition.signature in
  let parameters =
    String.concat ", "
      (List.map
         (fun (parameter : Basic_core.function_parameter) ->
           Printf.sprintf "%s AS %s" parameter.declared_name
             (type_name parameter.typ))
         signature.parameters)
  in
  [line ~level:2
     (located definition.span
        (Printf.sprintf "FUNCTION %s(%s) AS %s" signature.name parameters
           (type_name signature.return_type)))]
  @ [line ~level:4
       (located definition.body.span
          (Printf.sprintf "RETURN %s" (expression definition.body)));
     line ~level:2 "END FUNCTION"]

let statement_prefix (statement : Basic_core.statement) text =
  located statement.span
    (Printf.sprintf "[statement %d] %s" statement.id text)

let rec render_statements ~level statements =
  List.concat_map (render_statement ~level) statements

and render_statement ~level (statement : Basic_core.statement) =
  let at text = line ~level (statement_prefix statement text) in
  match statement.node with
  | Basic_core.Declare binding ->
      [at (Printf.sprintf "DIM %s AS %s" binding.declared_name
             (binding_type binding))]
  | Bind (binding, value) ->
      [at
         (Printf.sprintf "%s %s AS %s = %s"
            (match binding.kind with
             | Basic_core.Let -> "LET"
             | Basic_core.Compute -> "COMPUTE"
             | Basic_core.Const -> "CONST"
             | Basic_core.Parameter -> "PARAMETER"
             | Basic_core.Dim -> "DIM"
             | Basic_core.Loop_variable -> "LOOP")
            binding.declared_name (binding_type binding) (expression value))]
  | Assign (binding, value) ->
      [at (Printf.sprintf "%s = %s" binding.declared_name (expression value))]
  | Require condition ->
      [at (Printf.sprintf "REQUIRE %s" (expression condition))]
  | Accept -> [at "ACCEPT"]
  | Reject message -> [at (Printf.sprintf "REJECT %s" (quote_string message))]
  | If (condition, then_body, else_body) ->
      [at (Printf.sprintf "IF %s THEN" (expression condition))]
      @ render_statements ~level:(level + 2) then_body
      @ [line ~level "ELSE"]
      @ render_statements ~level:(level + 2) else_body
      @ [line ~level "END IF"]
  | Select (scrutinee, cases, default_body) ->
      [at (Printf.sprintf "SELECT CASE %s" (expression scrutinee))]
      @ List.concat_map
          (fun (arm : Basic_core.case) ->
            [line ~level
               (located arm.span
                  (Printf.sprintf "CASE %s" (expression arm.pattern)))]
            @ render_statements ~level:(level + 2) arm.body)
          cases
      @ (match default_body with
         | None -> []
         | Some body ->
             [line ~level "CASE ELSE"]
             @ render_statements ~level:(level + 2) body)
      @ [line ~level "END SELECT"]
  | For_each (binding, iterable, body) ->
      [at
         (Printf.sprintf "FOR EACH %s IN %s" binding.declared_name
            (expression iterable))]
      @ render_statements ~level:(level + 2) body
      @ [line ~level (Printf.sprintf "NEXT %s" binding.declared_name)]
  | Reduce_transaction_outputs reduction ->
      let loop_at text =
        line ~level
          (located reduction.loop_span
             (Printf.sprintf "[statement %d] %s" statement.id text))
      in
      [loop_at
         (Printf.sprintf "FOR EACH %s IN %s" reduction.output.declared_name
            (transaction_outputs_text reduction.max_outputs));
       line ~level:(level + 2)
         (located reduction.output.span
            (Printf.sprintf "REM CHECKED OUTPUT %s AS %s"
               reduction.output.declared_name
               (binding_type reduction.output)));
       line ~level:(level + 2)
         (located reduction.bound_span
            (Printf.sprintf "REM CHECKED BOUND %s"
               (transaction_outputs_bound_text reduction.max_outputs)));
       line ~level:(level + 2)
         (located reduction.predicate.span
            (Printf.sprintf "IF %s THEN" (expression reduction.predicate)));
       line ~level:(level + 4)
         (located reduction.contribution.span
            (Printf.sprintf "REM CHECKED CONTRIBUTION %s"
               (expression reduction.contribution)));
       line ~level:(level + 4)
         (located reduction.sum_span
            (Printf.sprintf "SUM %s INTO %s"
               (expression reduction.contribution)
               reduction.accumulator.declared_name));
       line ~level:(level + 4)
         (located reduction.accumulator.span
            (Printf.sprintf "REM CHECKED ACCUMULATOR %s AS %s"
               reduction.accumulator.declared_name
               (binding_type reduction.accumulator)));
       line ~level:(level + 4)
         (located reduction.accumulator_use_span
            (Printf.sprintf "REM CHECKED ACCUMULATOR USE %s"
               reduction.accumulator.declared_name));
       line ~level:(level + 2) "END IF";
       line ~level (Printf.sprintf "NEXT %s" reduction.output.declared_name)]
  | Basic_core.With_as (path, typ, body) ->
      [ at
          (Printf.sprintf "WITH %s AS %s"
             (expression path) (type_name typ)) ]
      @ render_statements ~level:(level + 2) body
      @ [ line ~level "END WITH" ]
  | Basic_core.Match_as (path, arms, default_body) ->
      [ at (Printf.sprintf "MATCH %s" (expression path)) ]
      @ List.concat_map
          (fun (arm : Basic_core.match_arm) ->
            [ line ~level
                (located arm.span
                   (Printf.sprintf "WHEN AS %s" arm.constr.constr_name)) ]
            @ render_statements ~level:(level + 2) arm.body)
          arms
      @ [ line ~level "WHEN OTHER" ]
      @ render_statements ~level:(level + 2) default_body
      @ [ line ~level "END MATCH" ]

let render_validator_lines (validator : Basic_core.validator) =
  [line ~level:2
     (located validator.span
        (match validator.purpose with
         (* EP-ADABASIC M1: the new forms. *)
         | None ->
             Printf.sprintf "VALIDATOR %s (no purpose)" validator.name
         | Some purpose ->
             Printf.sprintf "VALIDATOR %s %s" validator.name
               (purpose_name purpose)))]
  @ (match validator.context with
     | None -> []
     | Some name ->
         [ line ~level:4
             (located validator.span
                (match validator.purpose with
                 | Some Basic_core.Any ->
                     Printf.sprintf "ANY CONTEXT %s" name
                 | _ ->
                     Printf.sprintf "CONTEXT %s AS SCRIPTCONTEXT" name)) ])
  @ List.map
      (fun (parameter : Basic_core.binding) ->
        line ~level:4
          (located parameter.span
             (Printf.sprintf "PARAMETER %s AS %s" parameter.declared_name
                (binding_type parameter))))
      validator.parameters
  @ render_statements ~level:4 validator.body
  @ [line ~level:2 "END VALIDATOR"]

let render (contract : Basic_core.contract) =
  let lines =
    [located contract.span (Printf.sprintf "CONTRACT %s" contract.name);
     line ~level:2
       (Printf.sprintf "TARGET %s"
          (match contract.target with
           | Basic_core.PlutusV3 -> "Cardano.PlutusV3"))]
    @ List.concat_map render_type_declaration contract.type_declarations
    @ List.concat_map render_function contract.functions
    @ List.concat_map render_validator_lines contract.validators
    @ ["END CONTRACT"]
  in
  String.concat "\n" lines ^ "\n"

let render_validator (validator : Basic_core.validator) =
  String.concat "\n" (render_validator_lines validator) ^ "\n"

let explain_source ~filename source =
  match Basic_check.check_source ~filename source with
  | Error error -> Error error
  | Ok contract -> Ok (render contract)
