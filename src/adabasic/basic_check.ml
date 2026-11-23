open Syntax
open Syntax_ast
module String_map = Basic_check_function.String_map
module String_set = Set.Make (String)
type error = Syntax.error

(* Lane 96 (R3-N3 option (a)): see the .mli. Plain errors carry no notes. *)
type detailed_error = { error : error; multi_notes : string list option }

let detailed_of_error error = { error; multi_notes = None }
let unknown_type = Basic_type_check.unknown_type
let duplicate_type = Basic_type_check.duplicate_type
let duplicate_constructor = Basic_type_check.duplicate_constructor
let duplicate_field = Basic_type_check.duplicate_field
let unknown_constructor = Basic_type_check.unknown_constructor
let ambiguous_constructor = Basic_type_check.ambiguous_constructor
let unknown_field = Basic_type_check.unknown_field
let invalid_projection_receiver = "ABAS-E2219"
let invalid_collection_bound = Basic_type_check.invalid_collection_bound
let invalid_list_element = Basic_type_check.invalid_list_element
let invalid_recursive_type = Basic_type_check.invalid_recursive_type
let txoutput_context_only = Basic_type_check.txoutput_context_only
let duplicate_binding = "ABAS-E2202"
let shadowed_binding = "ABAS-E2203"
let undefined_name = "ABAS-E2204"
let use_before_assignment = "ABAS-E2205"
let type_mismatch = "ABAS-E2206"
let invalid_operator = "ABAS-E2207"
let invalid_condition = "ABAS-E2208"
let invalid_txid_literal = "ABAS-E2241"
(* Lane M-A: a `/` or `MOD` whose divisor is the integer literal 0 can never
   run — the runtime contract is a located fail-closed rejection, and a
   literal-zero divisor is detectable now, so it is rejected at check time. *)
let divide_by_zero_literal = "ABAS-E2278"
(* Route landing 2026-10-03 lane QR-A: [DIM name AS Type = expr] is the
   locked fixture's typed local with an initializer. The parse route accepts
   it (route landing); the checked routes had no lowering for an
   initialized typed local — its sanctioned use decodes a datum through a
   USES module. Residual-closure 2026-10-05 lane AD closed that gate for
   the datum-module decode (basic_datum_module); the code stays as the
   gate for every other initialized shape. *)
let dim_initializer_lowering = "ABAS-E2279"
(* Residual-closure 2026-10-05 stage R4 wave 1 lane A (ABA-35): a PARAMETER
   name is the deployment sidecar's entry name AND the CPS leading binder
   name; names in the fragment generators' reserved `a4g_` space would risk
   capture with machine-generated binders (residual_sc_fragment.ml
   binder_name), so they are refused at check time, located at the name. *)
let parameter_reserved_name = "ABAS-E2307"
let immutable_assignment = "ABAS-E2209"
let second_assignment = "ABAS-E2248"
let invalid_for_each_iterable = "ABAS-E2235"
let invalid_for_each_body = "ABAS-E2236"
let unsupported_surface = "ABAS-E2210"
let missing_terminal = "ABAS-E2211"
let unreachable_statement = "ABAS-E2212"
(* DEF-I-05: two CASE arms with the same literal can never both run — the
   evaluator picks the first match (basic_eval), so every later duplicate is
   silently dead. Reported at the duplicate arm. *)
let duplicate_case_literal = "ABAS-E2252"
(* R-A redeemer payload binds ([CASE Label (Name AS Type, …)]): a
   non-label arm inside a redeemer dispatch; more binds than the CONSTR
   declares fields; two arms dispatching the same CONSTR tag. *)
let redeemer_select_label = "ABAS-E2253"
let redeemer_select_arity = "ABAS-E2254"
let redeemer_select_duplicate_tag = "ABAS-E2255"
let duplicate_function = "ABAS-E2223"
let function_name_collision = "ABAS-E2224"
let duplicate_function_parameter = "ABAS-E2225"
let unknown_function = "ABAS-E2226"
let function_arity_mismatch = "ABAS-E2227"
let function_argument_mismatch = "ABAS-E2228"
let function_return_mismatch = "ABAS-E2229"
let recursive_function = "ABAS-E2230"
let signer_present_arity = Basic_check_intrinsic.signer_present_arity
let signer_present_list_type = Basic_check_intrinsic.signer_present_list_type
let signer_present_signer_type = Basic_check_intrinsic.signer_present_signer_type
let signer_present_function_collision =
  Basic_check_intrinsic.signer_present_function_collision
let validity_starts_at_or_after_arity =
  Basic_check_intrinsic.validity_starts_at_or_after_arity
let validity_starts_at_or_after_lower_type =
  Basic_check_intrinsic.validity_starts_at_or_after_lower_type
let validity_starts_at_or_after_deadline_type =
  Basic_check_intrinsic.validity_starts_at_or_after_deadline_type
let validity_starts_at_or_after_function_collision =
  Basic_check_intrinsic.validity_starts_at_or_after_function_collision
let validity_end_fence_operator =
  Basic_check_intrinsic.validity_end_fence_operator
let validity_end_bound_type = Basic_check_intrinsic.validity_end_bound_type
let max_static_collection_bound =
  Basic_type_check.max_static_collection_bound
let error_to_string = Syntax.error_to_string
let error_at span code message = Error { code; message; span }
let key name = String.lowercase_ascii name
let parse_type resolver (name : type_name) =
  Basic_type_check.resolve_ordinary_type resolver name
let purpose = function
  | None -> Ok None
  | Some Spending -> Ok (Some Basic_core.Spending)
  | Some Minting -> Ok (Some Basic_core.Minting)
  | Some Certifying -> Ok (Some Basic_core.Certifying)
  | Some Rewarding -> Ok (Some Basic_core.Rewarding)
  | Some Voting -> Ok (Some Basic_core.Voting)
  | Some Proposing -> Ok (Some Basic_core.Proposing)
  | Some Any -> Ok (Some Basic_core.Any)
  | Some (Unsupported_purpose identifier) ->
      error_at identifier.span unsupported_surface
        (Printf.sprintf "unsupported validator purpose %S" identifier.spelling)
type environment = Basic_core.binding String_map.t
type function_environment = Basic_core.function_signature String_map.t

(* Lane 99 r18 (ADDENDUM 12(8), family-wide txid slot rule), narrowed
   lane 99 r20 per the r18 REVISE: the compile-time provenance of a
   source expression for the txid slot gate. Only [Known_bytes]/
   [Known_key] mark a value the slot refuses with ABAS-E2317; every
   other origin is either an allowed txid origin (gated 64-hex const,
   ledger read, or a value already typed TxId) or a dynamic value the
   existing diagnostics keep. A helper parameter is always dynamic, so
   known bytes passed through a pass-through helper parameter, or stored
   through a DIM assignment (which never updates the origin), keep the
   nominal-TxId-type refusals (ABAS-E2206 / E2228 / E2245). Names resolve
   through LET/CONST aliases; calls resolve to the callee's recorded
   return origin (functions see only their params, so a bare name in a
   helper body is dynamic). *)
let rec txid_origin_of_source environment functions
    (source : Syntax_ast.expr) =
  match source.node with
  | String value ->
      Basic_core.Origin_known_bytes (String.length value)
  | Call (callee, _)
    when String.equal (key callee.spelling) "paymentkeyhash" ->
      Basic_core.Origin_known_key
  | Identifier name -> (
      match String_map.find_opt (key name.spelling) environment with
      | Some binding -> binding.Basic_core.origin
      | None -> Basic_core.Origin_dynamic)
  | Parenthesized inner -> txid_origin_of_source environment functions inner
  | Call (callee, _) -> (
      match String_map.find_opt (key callee.spelling) functions with
      | Some signature -> signature.Basic_core.return_origin
      | None -> Basic_core.Origin_dynamic)
  | _ -> Basic_core.Origin_dynamic
type flow = {
  statements : Basic_core.statement list;
  environment : environment;
  scope_keys : String_set.t;
  assigned : String_set.t;
  maybe_assigned : String_set.t;
  falls_through : bool;
  next_id : int;
}
let binding_keys environment =
  String_map.fold (fun name _ names -> String_set.add name names)
    environment String_set.empty
let keep_visible environment assigned =
  String_set.filter (fun name -> String_map.mem name environment) assigned

let add_binding (environment : environment) scope_keys assigned
    (binding : Basic_core.binding) name_span =
  let name = key binding.Basic_core.declared_name in
  if String_set.mem name scope_keys then
    error_at name_span duplicate_binding
      (Printf.sprintf "duplicate or case-folded binding %S"
         binding.Basic_core.declared_name)
  else if String_map.mem name environment then
    error_at name_span shadowed_binding
      (Printf.sprintf "binding %S shadows a visible outer binding"
         binding.Basic_core.declared_name)
  else Ok (String_map.add name binding environment, assigned)
let lookup_assigned (environment : environment) assigned
    (name : Syntax_ast.identifier) =
  match String_map.find_opt (key name.spelling) environment with
  | None ->
      error_at name.span undefined_name
        (Printf.sprintf "undefined name %S" name.spelling)
  | Some binding ->
      let binding_key = key binding.Basic_core.declared_name in
      if not (String_set.mem binding_key assigned) then
        error_at name.span use_before_assignment
          (Printf.sprintf "name %S is used before definite assignment"
             name.spelling)
      else Ok binding
let expr span typ node : Basic_core.expr = { node; typ; span }

(* Lane 99 r18 (ADDENDUM 12(8)): the slot-side half of the txid allow-list.
   A quoted literal in a txid slot either decodes (exactly 64 hex
   characters, origin (i)) or is the located ABAS-E2317 refusal;
   [txid_slot_refusal] reports the ABAS-E2317 message for a checked
   operand that resolves to known bytes of disallowed origin
   ([None] keeps the existing diagnostic). *)
let rec txid_quoted_operand (source : Syntax_ast.expr) =
  match source.node with
  | String hex -> Some hex
  | Parenthesized inner -> txid_quoted_operand inner
  | _ -> None

let txid_literal_gate span hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes when Bytes.length bytes = 32 ->
      Ok (expr span Basic_core.TxId (Basic_core.Bytes_literal bytes))
  | _ ->
      error_at span Basic_check_intrinsic.txid_slot_code
        (Basic_check_intrinsic.txid_slot_literal_message hex)

let rec txid_slot_refusal environment functions
    (checked : Basic_core.expr) =
  let is_txid typ = Basic_check_type.same_type typ Basic_core.TxId in
  match checked.Basic_core.node with
  | Basic_core.Name binding when is_txid binding.Basic_core.typ -> None
  | Basic_core.Name binding -> (
      match binding.Basic_core.origin with
      | Basic_core.Origin_known_bytes n ->
          Some
            (Basic_check_intrinsic.txid_slot_bytes_message
               binding.Basic_core.declared_name n)
      | Basic_core.Origin_known_key ->
          Some
            (Basic_check_intrinsic.txid_slot_key_message
               binding.Basic_core.declared_name)
      | Basic_core.Origin_dynamic -> None)
  | Basic_core.Call (signature, _)
    when is_txid signature.Basic_core.return_type ->
      None
  | Basic_core.Call (signature, _) -> (
      match signature.Basic_core.return_origin with
      | Basic_core.Origin_known_bytes n ->
          Some (Basic_check_intrinsic.txid_slot_call_bytes_message n)
      | Basic_core.Origin_known_key ->
          Some Basic_check_intrinsic.txid_slot_inline_key_message
      | Basic_core.Origin_dynamic -> None)
  | Basic_core.Keyhash _ ->
      Some Basic_check_intrinsic.txid_slot_inline_key_message
  | Basic_core.Field_projection (_, field) when is_txid field.Basic_core.typ ->
      None
  | Basic_core.Script_ref_id -> None
  | Basic_core.Parenthesized inner ->
      txid_slot_refusal environment functions inner
  | Basic_core.Bytes_literal _ when is_txid checked.Basic_core.typ -> None
  | Basic_core.Bytes_literal bytes ->
      Some
        (Basic_check_intrinsic.txid_slot_anonymous_bytes_message
           (Bytes.length bytes))
  | _ -> None

(* Lane 89 r2: a bare redeemer read is the opaque ScriptContext projection
   of the [Redeemer] field (through parentheses). The value-view
   elaboration below re-checks such a read where the operand position
   demands Integer, PosixTime, or PaymentKeyHash. *)
let rec redeemer_projection (checked : Basic_core.expr) =
  match checked.Basic_core.node with
  | Basic_core.Field_projection (_, (rf : Basic_core.record_field))
    when String.equal (key rf.Basic_core.field_name) "redeemer" ->
      checked.Basic_core.typ = Basic_core.ScriptContext
  | Basic_core.Parenthesized inner -> redeemer_projection inner
  | _ -> false

let constructor_expr resolver ?expected span
    (identifier : Syntax_ast.identifier) =
  match Basic_type_check.resolve_constructor resolver ?expected identifier with
  | Error error -> Error error
  | Ok { Basic_type_check.constructor; typ } ->
      Ok (expr span typ (Basic_core.Enum_constructor constructor))

(* FAM-2 (lane 89): the PaymentKeyHash("...") constructor — the one
   key-hash slot that takes a quoted string. The argument must be exactly
   56 hexadecimal characters (28 bytes); anything else (wrong arity, a
   non-string, bad length, non-hex) is a located ABAS-E2315 refusal. A
   declared FUNCTION of that name is already refused at declaration time
   (E2224: it collides with the type name); the guard below keeps the
   call site fail-closed if one ever reaches it. *)
let check_payment_keyhash_constructor ~functions
    (source : Syntax_ast.expr) (callee : Syntax_ast.identifier)
    (arguments : Syntax_ast.expr list) =
  let code = Basic_check_intrinsic.payment_keyhash_constructor in
  match String_map.find_opt (key callee.spelling) functions with
  | Some _ ->
      error_at callee.span code
        "PaymentKeyHash is reserved for the key-hash constructor"
  | None -> (
      match arguments with
      | [ argument ] -> (
          match argument.node with
          | String _ -> (
              match
                Basic_check_intrinsic.keyhash_literal ~code argument with
              | Some (Ok value) -> Ok value
              | Some (Error error) -> Error error
              | None ->
                  error_at argument.span code
                    "PaymentKeyHash(\"...\") takes a quoted 56-hex string \
                     argument")
          | _ ->
              error_at argument.span code
                "PaymentKeyHash(\"...\") takes exactly one quoted 56-hex \
                 string argument")
      | _ ->
          error_at source.span code
            (Printf.sprintf
               "PaymentKeyHash(\"...\") takes exactly 1 argument, got %d"
               (List.length arguments)))
let literal_expr resolver ?expected span = function
  | Integer_literal value ->
      Ok (expr span Basic_core.Integer (Basic_core.Int value))
  | Boolean_literal value ->
      Ok (expr span Basic_core.Boolean (Basic_core.Bool value))
  | String_literal _ ->
      error_at span unsupported_surface
        "string literals are diagnostic text, not a typed expression"
  | Enum_constructor_literal identifier ->
      constructor_expr resolver ?expected span identifier

let operator_name = function
  | Multiply -> "*"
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
let core_binary_operator = function
  | Multiply -> Basic_core.Multiply
  | Divide -> Basic_core.Divide
  | Mod -> Basic_core.Mod
  | Add -> Basic_core.Add
  | Subtract -> Basic_core.Subtract
  | Equal -> Basic_core.Equal
  | Not_equal -> Basic_core.Not_equal
  | Less -> Basic_core.Less
  | Less_equal -> Basic_core.Less_equal
  | Greater -> Basic_core.Greater
  | Greater_equal -> Basic_core.Greater_equal
  | And -> Basic_core.And
  | Or -> Basic_core.Or
let rec check_expr resolver
    ?(functions : function_environment = String_map.empty)
    ~(gate : Basic_purpose_read.gate) environment assigned ?expected
    (source : Syntax_ast.expr) =
  match source.node with
  | Integer value ->
      Ok (expr source.span Basic_core.Integer (Basic_core.Int value))
  | Boolean value ->
      Ok (expr source.span Basic_core.Boolean (Basic_core.Bool value))
  | Transaction_outputs (max_outputs, bound_span) -> (
      (* EP-ADABASIC M1: the live outputs list reads the transaction. *)
      match
        Basic_purpose_read.require_gate gate ~span:source.span
          ~read:"TRANSACTION OUTPUTS" Basic_purpose_read.Transaction
      with
      | Error error -> Error error
      | Ok () ->
          let type_max = Option.value max_outputs ~default:Z.minus_one in
          Ok
            (expr source.span
               (Basic_core.List
                  ({ Basic_core.name = "TransactionOutputs";
                     span = source.span }, Basic_core.TxOutput, type_max))
               (Basic_core.Transaction_outputs { max_outputs; bound_span })))
  | String value -> (
      (* FUNCTION/assignment ByteString arguments. SHA2_256_EQ digest hex
         is still decoded in the intrinsic checker, not here. *)
      match expected with
      | Some Basic_core.ByteString ->
          Ok
            (expr source.span Basic_core.ByteString
               (Basic_core.Bytes_literal (Bytes.of_string value)))
      | _ ->
          error_at source.span unsupported_surface
            "string literals are only valid as REJECT messages")
  | Identifier name ->
      (match String_map.find_opt (key name.spelling) environment with
       | Some _ ->
           (match lookup_assigned environment assigned name with
            | Error error -> Error error
            | Ok (binding : Basic_core.binding) ->
                Ok
                  (expr source.span binding.Basic_core.typ
                     (Basic_core.Name binding)))
       | None ->
           constructor_expr resolver ?expected source.span name)
  | Call (callee, arguments)
    when String.equal (key callee.spelling) "paymentkeyhash" ->
      check_payment_keyhash_constructor ~functions source callee arguments
  | Call (callee, arguments) when Basic_check_intrinsic.is_intrinsic callee -> (
      (* Lane 99 r18 (ADDENDUM 12(8)): the authority/spent-ref txid slot.
         A non-literal first argument that resolves to known bytes of
         disallowed origin is the located ABAS-E2317 refusal (quoted
         literals are gated inside the intrinsic checker, which decodes
         a 64-hex literal). *)
      let txid_slot_pregate =
        if Basic_check_intrinsic.is_transaction_authority_spent callee then
          match arguments with
          | tx_source :: _ -> (
              match txid_quoted_operand tx_source with
              | Some _ -> None
              | None -> (
                  match
                    check_expr resolver ~functions ~gate environment assigned
                      tx_source
                  with
                  | Error error -> Some (Error error)
                  | Ok checked -> (
                      match txid_slot_refusal environment functions checked with
                      | None -> None
                      | Some message ->
                          Some
                            (error_at tx_source.span
                               Basic_check_intrinsic.txid_slot_code message))))
          | [] -> None
        else None
      in
      (match txid_slot_pregate with
       | Some result -> result
       | None ->
          (* EP-ADABASIC M1: the read table gates every intrinsic call. *)
          match Basic_purpose_read.of_intrinsic callee.spelling with
      | Some requirement -> (
          match
            Basic_purpose_read.require_gate gate ~span:callee.span
              ~read:
                (Printf.sprintf "%s()"
                   (String.uppercase_ascii callee.spelling))
              requirement
          with
          | Error error -> Error error
          | Ok () ->
              Basic_check_intrinsic.check_call
                (fun expression ->
                  check_expr resolver ~functions ~gate environment assigned
                    expression)
                source callee arguments)
      | None ->
          Basic_check_intrinsic.check_call
            (fun expression ->
              check_expr resolver ~functions ~gate environment assigned
                expression)
            source callee arguments))
  | Call (callee, arguments) ->
      (match String_map.find_opt (key callee.spelling) functions with
       | None ->
          error_at callee.span unknown_function
            (Printf.sprintf "unknown function %S" callee.spelling)
       | Some signature ->
          if List.length arguments <> List.length signature.parameters then
            error_at source.span function_arity_mismatch
              (Printf.sprintf "function %S expects %d argument(s), got %d"
                 signature.name (List.length signature.parameters)
                 (List.length arguments))
          else
            let rec check_arguments reversed parameters arguments =
              match parameters, arguments with
              | [], [] -> Ok (List.rev reversed)
              | (parameter : Basic_core.function_parameter) :: parameters,
                argument :: arguments ->
                  (* Lane 99 r18 (ADDENDUM 12(8)): a TxId parameter is a
                     txid slot entry route. A quoted literal either decodes
                     (64 hex, origin (i)) or is the ABAS-E2317 refusal; a
                     non-literal argument that resolves to known bytes of
                     disallowed origin is likewise ABAS-E2317. Every other
                     shape keeps the existing path below. *)
                  let is_txid_param =
                    Basic_check_type.same_type parameter.Basic_core.typ
                      Basic_core.TxId
                  in
                  (match
                     ( is_txid_param,
                       txid_quoted_operand argument )
                   with
                   | true, Some hex -> (
                       match txid_literal_gate argument.span hex with
                       | Error error -> Error error
                       | Ok checked ->
                           check_arguments (checked :: reversed) parameters
                             arguments)
                   | _ -> (
                       match
                         check_expr resolver ~functions ~gate environment
                           assigned ~expected:parameter.Basic_core.typ argument
                       with
                       | Error error -> Error error
                       | Ok checked -> (
                           match
                             (if is_txid_param then
                                txid_slot_refusal environment functions
                                  checked
                              else None)
                           with
                           | Some message ->
                               error_at argument.span
                                 Basic_check_intrinsic.txid_slot_code message
                           | None ->
                               if not
                                   (Basic_check_type.same_type parameter.typ
                                      checked.typ)
                               then
                                 error_at argument.span
                                   function_argument_mismatch
                                   (Printf.sprintf
                                      "argument for %s requires %s, got %s"
                                      parameter.declared_name
                                      (Basic_core.typ_name parameter.typ)
                                      (Basic_core.typ_name checked.typ))
                               else
                                 check_arguments (checked :: reversed)
                                   parameters arguments)))
              | [], _ | _, [] ->
                  error_at source.span function_arity_mismatch
                    (Printf.sprintf
                       "function %S argument traversal lost arity agreement"
                       signature.name)
            in
            (match check_arguments [] signature.parameters arguments with
             | Error error -> Error error
             | Ok checked_arguments ->
                 Ok
                   (expr source.span signature.return_type
                      (Basic_core.Call (signature, checked_arguments)))))
  | Field_projection (receiver, field) ->
      (match check_expr resolver ~functions ~gate environment assigned receiver with
       | Error error -> Error error
       | Ok checked_receiver ->
           (match checked_receiver.typ with
            | Basic_core.Record reference ->
                (match
                   Basic_type_check.find_record_field resolver reference field
                 with
                 | Error error -> Error error
                 | Ok core_field ->
                     Ok
                       (expr source.span core_field.typ
                          (Basic_core.Field_projection
                             (checked_receiver, core_field))))
            | Basic_core.TxOutput ->
                if String.equal (key field.spelling) "lovelace" then
                  Ok
                    (expr source.span Basic_core.Lovelace
                       (Basic_core.Field_projection
                          (checked_receiver,
                           { Basic_core.record_name = "TxOutput";
                             field_name = "Lovelace"; typ = Basic_core.Lovelace;
                             span = field.span })))
                else
                  error_at field.span unknown_field
                    (Printf.sprintf "unknown TxOutput field %S" field.spelling)
            | Basic_core.ScriptContext -> (
                (* EP-ADABASIC M4: the field names and their requirements
                   come from the shipped PlutusV3 module. Unknown fields
                   keep their existing refusal. *)
                let read =
                  match checked_receiver.node with
                  | Basic_core.Name binding ->
                      binding.Basic_core.declared_name ^ "." ^ field.spelling
                  | _ -> field.spelling
                in
                let gated requirement make =
                  match
                    Basic_purpose_read.require_gate gate ~span:field.span ~read
                      requirement
                  with
                  | Error error -> Error error
                  | Ok () -> Ok (make ())
                in
                let unknown () =
                  error_at field.span unknown_field
                    (Printf.sprintf "unknown ScriptContext field %S"
                       field.spelling)
                in
                (* Lane 89 r2 (FAM-1 parity): the script-field value views.
                   [Ctx.Script.Ref] / [Ctx.Script.Policy] project the named
                   purpose's ScriptInfo (the spent output reference / the
                   minting CurrencySymbol); [Ctx.Script.Ref.Id] reads the
                   spent output's transaction id. These are not flat Ctx
                   fields, so they match on the receiver node before the
                   shipped-module table. Anything else falls through to the
                   table (and its E2218 refusal). *)
                let script_view () =
                  match checked_receiver.node with
                  | Basic_core.Field_projection
                      (_, (rf : Basic_core.record_field))
                    when String.equal (key rf.Basic_core.field_name) "script" -> (
                      match key field.spelling with
                      | "ref" ->
                          Some
                            (Basic_purpose_read.require_gate gate
                               ~span:field.span ~read:"Ctx.Script.Ref"
                               (Basic_purpose_read.Named Basic_core.Spending)
                            |> Result.map (fun () ->
                                   expr source.span Basic_core.ScriptContext
                                     Basic_core.Script_ref))
                      | "policy" ->
                          Some
                            (Basic_purpose_read.require_gate gate
                               ~span:field.span ~read:"Ctx.Script.Policy"
                               (Basic_purpose_read.Named Basic_core.Minting)
                            |> Result.map (fun () ->
                                   expr source.span Basic_core.PaymentKeyHash
                                     Basic_core.Script_policy))
                      | _ -> None)
                  | Basic_core.Script_ref
                    when String.equal (key field.spelling) "id" ->
                      (* Lane 89 r3: the spent outref's transaction id is a
                         32-byte TxId, not a PaymentKeyHash. Typing it
                         [TxId] makes PaymentKeyHash positions
                         ([IN Ctx.Signers], [= PaymentKeyHash(...)])
                         located type errors instead of ledger-impossible
                         comparisons that can only be true on a 28-byte
                         txid. The older narrowing route keeps comparing
                         REF.ID raw bytes (see test_eq_spent_ref). *)
                      Some
                        (Basic_purpose_read.require_gate gate ~span:field.span
                           ~read:"Ctx.Script.Ref.Id"
                           (Basic_purpose_read.Named Basic_core.Spending)
                        |> Result.map (fun () ->
                               expr source.span Basic_core.TxId
                                 Basic_core.Script_ref_id))
                  | _ -> None
                in
                match script_view () with
                | Some result -> result
                | None -> (
                    match Basic_plutus_v3.find_field field.spelling with
                    | None -> unknown ()
                    | Some entry -> (
                        match entry.Basic_plutus_v3.primitive with
                        | Basic_plutus_v3.Intrinsic _ -> unknown ()
                        | Basic_plutus_v3.Field field_primitive -> (
                            match field_primitive with
                            | Basic_plutus_v3.Script ->
                                gated entry.Basic_plutus_v3.requirement
                                  (fun () ->
                                    expr source.span Basic_core.ScriptContext
                                      (Basic_core.Field_projection
                                         (checked_receiver,
                                          { Basic_core.record_name =
                                              "ScriptContext";
                                            field_name = field.spelling;
                                            typ = Basic_core.ScriptContext;
                                            span = field.span })))
                            | Basic_plutus_v3.Redeemer -> (
                                (* Lane 89 r2: value views on the script
                                   redeemer. A bare [Ctx.Redeemer] stays the
                                   opaque context value (the SELECT/MATCH
                                   scrutinee); where the operand position
                                   demands a value type, the matching raw
                                   decode is elaborated — the same reads
                                   the residual routes lower (raw unIData
                                   for int/time, raw unBData for keys). *)
                                match expected with
                                | Some (Basic_core.PaymentKeyHash) ->
                                    gated entry.Basic_plutus_v3.requirement
                                      (fun () ->
                                        expr source.span
                                          Basic_core.PaymentKeyHash
                                          Basic_core.Redeemer_key)
                                | Some (Basic_core.PosixTime) ->
                                    gated entry.Basic_plutus_v3.requirement
                                      (fun () ->
                                        expr source.span Basic_core.PosixTime
                                          Basic_core.Redeemer_time)
                                | Some (Basic_core.Integer) ->
                                    gated entry.Basic_plutus_v3.requirement
                                      (fun () ->
                                        expr source.span Basic_core.Integer
                                          Basic_core.Redeemer_int)
                                | _ ->
                                    gated entry.Basic_plutus_v3.requirement
                                      (fun () ->
                                        expr source.span
                                          Basic_core.ScriptContext
                                          (Basic_core.Field_projection
                                             (checked_receiver,
                                              { Basic_core.record_name =
                                                  "ScriptContext";
                                                field_name = field.spelling;
                                                typ = Basic_core.ScriptContext;
                                                span = field.span }))))
                        | Basic_plutus_v3.Validity_end ->
                            (* Gap-closure 2026-10-03 lane T-A: the
                               readable validity-interval UPPER bound
                               (finite case), typed PosixTime. Only the
                               fence shapes can decide the infinite-upper
                               corner fail-closed; a bare read is refused
                               by the LD-A2 post-pass (ABAS-E2401). *)
                            gated entry.Basic_plutus_v3.requirement (fun () ->
                                expr source.span Basic_core.PosixTime
                                  Basic_core.Context_validity_end)
                        | Basic_plutus_v3.Signers ->
                            (* EP-ADABASIC M2: the readable signatories
                               list. The lowering validates every element
                               (28-byte bytes) and walks a list of any
                               length: no count is enforced at run time.
                               The type carries the compiler-private
                               nominal name "<context-signers>" (also named in
                               [Basic_core.typ_name]), which no
                               source identifier can spell, so it is never
                               the same type as a source-declared bounded
                               list (no assignment or COMPUTE into one). The
                               bound 256 is only the checker's internal
                               representation of "some list"; it is not an
                               enforced count. *)
                            gated entry.Basic_plutus_v3.requirement (fun () ->
                                expr source.span
                                  (Basic_core.List
                                     ( { Basic_core.name = "<context-signers>";
                                         span = field.span },
                                       Basic_core.PaymentKeyHash,
                                       max_static_collection_bound ))
                                  Basic_core.Context_signers)
                        | Basic_plutus_v3.Validity_start ->
                            (* EP-ADABASIC M2: the readable effective
                               validity lower bound (closed t reads t,
                               open t reads t + 1; infinite or malformed
                               rejects). *)
                            gated entry.Basic_plutus_v3.requirement (fun () ->
                                expr source.span Basic_core.PosixTime
                                  Basic_core.Context_validity_start)
                        | Basic_plutus_v3.Datum ->
                            (* Datum is DIM-only sugar, never a bare
                               projection; it keeps the unknown-field
                               refusal. *)
                            unknown ()))) )
            | _ ->
                error_at source.span invalid_projection_receiver
                  "record projection requires a record receiver"))
  | Parenthesized inner ->
      (match
         check_expr resolver ~functions ~gate environment assigned ?expected inner
       with
       | Error error -> Error error
       | Ok checked ->
           Ok (expr source.span checked.typ (Basic_core.Parenthesized checked)))
  | Unary (operator, inner) ->
      (match check_expr resolver ~functions ~gate environment assigned inner with
       | Error error -> Error error
       | Ok checked ->
           (match operator with
            | Not ->
                if checked.typ <> Basic_core.Boolean then
                  error_at source.span invalid_operator
                    "unary NOT requires Boolean"
                else
                  Ok
                    (expr source.span Basic_core.Boolean
                       (Basic_core.Unary (Basic_core.Not, checked)))
            | Negate | Positive ->
                if checked.typ <> Basic_core.Integer then
                  error_at source.span invalid_operator
                    (Printf.sprintf "unary %s requires Integer"
                       (match operator with Negate -> "-" | Positive -> "+"
                        | Not -> "NOT"))
                else
                  let core_operator =
                    match operator with
                    | Negate -> Basic_core.Negate
                    | Positive -> Basic_core.Positive
                    | Not -> Basic_core.Not
                  in
                  Ok
                    (expr source.span Basic_core.Integer
                       (Basic_core.Unary (core_operator, checked)))))
  | Membership (element_source, collection_source) ->
      (match
         check_expr resolver ~functions ~gate environment assigned element_source,
         check_expr resolver ~functions ~gate environment assigned collection_source
       with
       | Error error, _ | _, Error error -> Error error
       | Ok element, Ok collection ->
           (* Lane 89 r2: a bare redeemer read in a key slot elaborates the
              key view (raw unBData of the redeemer, as on the residual
              routes). Every other shape keeps its existing refusal. *)
           let element =
             match collection.typ with
             | Basic_core.List (_, Basic_core.PaymentKeyHash, _)
               when element.Basic_core.typ <> Basic_core.PaymentKeyHash
                    && redeemer_projection element -> (
                 match
                   check_expr resolver ~functions ~gate environment assigned
                     ~expected:Basic_core.PaymentKeyHash element_source
                 with
                 | Ok viewed
                   when viewed.Basic_core.typ = Basic_core.PaymentKeyHash ->
                     viewed
                 | Ok _ | Error _ -> element)
             | _ -> element
           in
           (match collection.typ with
            | Basic_core.List (_, Basic_core.PaymentKeyHash, _)
              when element.typ = Basic_core.PaymentKeyHash ->
                Ok
                  (expr source.span Basic_core.Boolean
                     (Basic_core.Signer_present
                        { signers = collection; signer = element }))
            | _ ->
                error_at source.span invalid_operator
                  "IN membership requires PaymentKeyHash IN LIST OF PaymentKeyHash"))
  | Binary (operator, left, right) ->
      let rec constructor_shaped (expression : Syntax_ast.expr) =
        match expression.node with
        | Identifier _ -> true
        | Parenthesized inner -> constructor_shaped inner
        | Integer _ | Boolean _ | String _ | Call _ | Transaction_outputs _
        | Field_projection _ | Unary _ | Binary _ | Membership _ -> false
      in
      let check_equality_operands () =
        let check_other ~expected source =
          if constructor_shaped source then
           check_expr resolver ~functions ~gate environment assigned ~expected source
          else check_expr resolver ~functions ~gate environment assigned source
        in
        let existing_path () =
          match check_expr resolver ~functions ~gate environment assigned left with
          | Ok checked_left ->
              (match
                 check_other ~expected:checked_left.typ right
               with
               | Ok checked_right -> Ok (checked_left, checked_right)
               | Error error -> Error error)
          | Error left_error
            when constructor_shaped left
                 && (left_error.code = undefined_name
                   || left_error.code = ambiguous_constructor) ->
              (match check_expr resolver ~functions ~gate environment assigned right with
               | Error _ -> Error left_error
               | Ok checked_right ->
                  (match
                     check_expr resolver ~functions ~gate environment assigned
                       ~expected:checked_right.typ left
                   with
                   | Ok checked_left -> Ok (checked_left, checked_right)
                   | Error _ -> Error left_error))
          | Error error -> Error error
        in
        (* Lane 99 r18: a quoted literal in a txid comparison slot. The
           non-literal side is checked first; when it is TxId the literal
           either decodes (64 hex, origin (i)) or is the located
           ABAS-E2317 refusal. Every other shape keeps the existing path
           (and its diagnostics) above. *)
        match txid_quoted_operand left, txid_quoted_operand right with
        | Some hex, None -> (
            match check_expr resolver ~functions ~gate environment assigned right with
            | Error error -> Error error
            | Ok checked_right
              when Basic_check_type.same_type checked_right.Basic_core.typ
                     Basic_core.TxId -> (
                match txid_literal_gate left.span hex with
                | Error error -> Error error
                | Ok checked_left -> Ok (checked_left, checked_right))
            | Ok checked_right ->
                (match
                   check_expr resolver ~functions ~gate environment assigned
                     left
                 with
                 | Error error -> Error error
                 | Ok checked_left -> Ok (checked_left, checked_right)))
        | None, Some hex -> (
            match check_expr resolver ~functions ~gate environment assigned left with
            | Error error -> Error error
            | Ok checked_left
              when Basic_check_type.same_type checked_left.Basic_core.typ
                     Basic_core.TxId -> (
                match txid_literal_gate right.span hex with
                | Error error -> Error error
                | Ok checked_right -> Ok (checked_left, checked_right))
            | Ok checked_left ->
                (match check_other ~expected:checked_left.typ right with
                 | Error error -> Error error
                 | Ok checked_right -> Ok (checked_left, checked_right)))
        | _ -> existing_path ()
      in
      (match
         match operator with
         | Equal | Not_equal -> check_equality_operands ()
         | Multiply | Divide | Mod | Add | Subtract | Less | Less_equal
         | Greater | Greater_equal | And | Or ->
             (match check_expr resolver ~functions ~gate environment assigned left,
                   check_expr resolver ~functions ~gate environment assigned right with
              | Error error, _ | _, Error error -> Error error
              | Ok checked_left, Ok checked_right ->
                  (* Lane 89 r2: a bare redeemer read on either side of an
                     ordering elaborates the view the other side demands
                     (raw unIData, as on the residual routes). Arithmetic,
                     equality, and logic keep the opaque read and their
                     existing refusals — the older routes have no legs for
                     those shapes. *)
                  let view_redeemer other_typ source checked =
                    match operator, other_typ with
                    | ( Less | Less_equal | Greater | Greater_equal ),
                      (Basic_core.Integer | Basic_core.PosixTime)
                      when redeemer_projection checked -> (
                        match
                          check_expr resolver ~functions ~gate environment
                            assigned ~expected:other_typ source
                        with
                        | Ok viewed
                          when Basic_check_type.same_type
                                 viewed.Basic_core.typ other_typ ->
                            viewed
                        | Ok _ | Error _ -> checked)
                    | _ -> checked
                  in
                  let checked_left =
                    view_redeemer checked_right.Basic_core.typ left checked_left
                  in
                  let checked_right =
                    view_redeemer checked_left.Basic_core.typ right
                      checked_right
                  in
                  Ok (checked_left, checked_right))
       with
       | Error error -> Error error
       | Ok (left, right) ->
           let invalid message =
             error_at source.span invalid_operator
               (Printf.sprintf "%s: %s" (operator_name operator) message)
           in
           (match operator with
            | Add | Subtract | Multiply | Divide | Mod ->
                if left.typ = Basic_core.Integer
                   && right.typ = Basic_core.Integer then (
                  (* Lane M-A division law: `/` and `MOD` by the literal 0
                     reject at check time (located); a non-literal zero
                     divisor rejects at runtime with the same contract. *)
                  let rec literal_zero (operand : Basic_core.expr) =
                    match operand.node with
                    | Basic_core.Int value -> Z.sign value = 0
                    | Basic_core.Parenthesized inner -> literal_zero inner
                    | Basic_core.Unary
                        ((Basic_core.Negate | Basic_core.Positive), inner) ->
                        (* Review round 2: [-(0)] / [+(0)] (nested spellings
                           included) are still the literal zero. A negated
                           non-literal stays dynamic — the runtime zero-check
                           rejects it, unchanged. *)
                        literal_zero inner
                    | _ -> false
                  in
                  if (operator = Divide || operator = Mod)
                     && literal_zero right then
                    error_at right.span divide_by_zero_literal
                      (Printf.sprintf
                         "%s by the literal 0 can never succeed; use a \
                          non-zero divisor (runtime rejects with the same \
                          fail-closed contract)"
                         (operator_name operator))
                  else
                    Ok
                      (expr source.span Basic_core.Integer
                         (Basic_core.Binary
                            (core_binary_operator operator,
                              left, right )))
                )
                else if operator = Add
                        && left.typ = Basic_core.Lovelace
                        && right.typ = Basic_core.Lovelace then
                  Ok
                    (expr source.span Basic_core.Lovelace
                       (Basic_core.Binary
                          (core_binary_operator operator, left, right)))
                else invalid "arithmetic operands must both be Integer"
            | Equal | Not_equal ->
                (* Lane 99 r18 (ADDENDUM 12(8)): a TxId comparison whose
                   other side resolves to compile-time-known bytes of
                   disallowed origin is the located ABAS-E2317 refusal.
                   TxId-typed and dynamic sides keep the existing path. *)
                let refusal =
                  let is_txid typ =
                    Basic_check_type.same_type typ Basic_core.TxId
                  in
                  if is_txid left.typ && not (is_txid right.typ) then
                    Option.map
                      (fun message -> (right.span, message))
                      (txid_slot_refusal environment functions right)
                  else if is_txid right.typ && not (is_txid left.typ) then
                    Option.map
                      (fun message -> (left.span, message))
                      (txid_slot_refusal environment functions left)
                  else None
                in
                (match refusal with
                 | Some (span, message) ->
                     error_at span Basic_check_intrinsic.txid_slot_code
                       message
                 | None ->
                     if Basic_check_type.same_type left.typ right.typ then
                       Ok
                         (expr source.span Basic_core.Boolean
                            (Basic_core.Binary
                               (core_binary_operator operator,
                                 left, right )))
                     else
                       error_at source.span type_mismatch
                         (Printf.sprintf
                            "cannot compare %s with %s"
                            (Basic_core.typ_name left.typ)
                            (Basic_core.typ_name right.typ)))
            | And | Or ->
                if left.typ = Basic_core.Boolean
                   && right.typ = Basic_core.Boolean then
                  Ok
                    (expr source.span Basic_core.Boolean
                       (Basic_core.Binary
                          (core_binary_operator operator, left, right)))
                else invalid "logical operands must both be Boolean"
            | Less | Less_equal | Greater | Greater_equal ->
                (* Gap-closure 2026-10-03 lane T-A: the validity-end fences.
                   The sanctioned spellings are `REQUIRE Ctx.ValidityEnd <
                   bound` (strict) and `REQUIRE Ctx.ValidityEnd <= bound`
                   (valid through); the projection takes the left operand,
                   always. A mirrored spelling (`bound > Ctx.ValidityEnd`)
                   is a located rejection that names the sanctioned shape,
                   keeping the helper-pinned strictness (ABA-21) visible at
                   the error site. Operands were checked first, so a record
                   field that merely shares the spelling keeps the ordinary
                   ordering comparison; only a checked Context_validity_end
                   routes here. *)
                if left.Basic_core.node = Basic_core.Context_validity_end then
                  if operator = Less || operator = Less_equal then
                    Basic_check_intrinsic.validity_end_fence source
                      ~checked_right:right ~strict:(operator = Less)
                  else Basic_check_intrinsic.validity_end_mirrored source
                else if
                  right.Basic_core.node = Basic_core.Context_validity_end
                then Basic_check_intrinsic.validity_end_mirrored source
                else
                  (* EP-ADABASIC M2: a posix-ms integer literal against
                     Ctx.ValidityStart coerces to PosixTime (the fence
                     precedent); every other Integer/PosixTime mix stays a
                     mismatch. *)
                  let left, right =
                    match left.Basic_core.node, right.Basic_core.node with
                    | Basic_core.Context_validity_start, Basic_core.Int ms ->
                        ( left,
                          { right with
                            Basic_core.node = Basic_core.Time ms;
                            typ = Basic_core.PosixTime } )
                    | Basic_core.Int ms, Basic_core.Context_validity_start ->
                        ( { left with
                            Basic_core.node = Basic_core.Time ms;
                            typ = Basic_core.PosixTime },
                          right )
                    | _ -> (left, right)
                  in
                  if Basic_check_type.same_type left.typ right.typ
                     && (left.typ = Basic_core.Integer
                        || left.typ = Basic_core.PosixTime
                        || left.typ = Basic_core.Lovelace) then
                    Ok
                      (expr source.span Basic_core.Boolean
                         (Basic_core.Binary
                            (core_binary_operator operator,
                              left, right )))
                  else invalid
                      "ordering operands must both be Integer, Lovelace, or PosixTime"))

let condition resolver
    ?(functions : function_environment = String_map.empty)
    ~(gate : Basic_purpose_read.gate) environment assigned source =
  match check_expr resolver ~functions ~gate environment assigned source with
  | Error error -> Error error
  | Ok checked when checked.typ = Basic_core.Boolean -> Ok checked
  | Ok checked ->
      error_at source.span invalid_condition
        (Printf.sprintf "condition must be Boolean, got %s"
           (Basic_core.typ_name checked.typ))
let statement id span node : Basic_core.statement =
  { id; span; node }

let next_statement id span node = (statement id span node, id + 1)
let check_live_reduction resolver ~functions
    ~(gate : Basic_purpose_read.gate) environment _scope_keys assigned
    maybe_assigned next_id
    (source : Syntax_ast.statement) (name : Syntax_ast.identifier)
    (iterable_source : Syntax_ast.expr) (body : Syntax_ast.block) =
  match
    Basic_check_reduction.check
      ~check_expr:(fun environment assigned expression ->
        check_expr resolver ~functions ~gate environment assigned expression)
      ~functions ~environment ~assigned ~next_id ~source ~name ~iterable_source ~body
  with
  | Error error -> Error error
  | Ok result ->
      Ok
        { statements = [ result.statement ]; environment; scope_keys = _scope_keys;
          assigned = result.assigned;
          maybe_assigned = String_set.union maybe_assigned result.assigned;
          falls_through = true;
          next_id = result.next_id }
let immutable_kind = function
  | Basic_core.Parameter -> "parameter"
  | Basic_core.Let -> "LET binding"
  | Basic_core.Compute -> "COMPUTE binding"
  | Basic_core.Const -> "CONST binding"
  | Basic_core.Loop_variable -> "FOR EACH loop variable"
  | Basic_core.Dim -> ""

let rec first_outer_dim_assignment ~outer_environment statements =
  let in_statement (statement : Basic_core.statement) =
    match statement.node with
    | Basic_core.Assign (binding, _) ->
        if binding.kind = Basic_core.Dim
           && String_map.mem (key binding.declared_name) outer_environment
        then Some statement
        else None
    | Basic_core.If (_, then_body, else_body) -> (
        match first_outer_dim_assignment ~outer_environment then_body with
        | Some _ as found -> found
        | None -> first_outer_dim_assignment ~outer_environment else_body)
    | Basic_core.For_each (_, _, body) ->
        first_outer_dim_assignment ~outer_environment body
    | Basic_core.Select (_, cases, default_body) ->
        let rec walk_cases = function
          | [] ->
              (match default_body with
               | None -> None
               | Some body ->
                   first_outer_dim_assignment ~outer_environment body)
          | (case : Basic_core.case) :: rest -> (
              match first_outer_dim_assignment ~outer_environment case.body
              with
              | Some _ as found -> found
              | None -> walk_cases rest)
        in
        walk_cases cases
    | Basic_core.With_as (_, _, body) ->
        first_outer_dim_assignment ~outer_environment body
    | Basic_core.Match_as (_, arms, default_body) ->
        let rec walk_arms = function
          | [] -> first_outer_dim_assignment ~outer_environment default_body
          | (arm : Basic_core.match_arm) :: rest -> (
              match first_outer_dim_assignment ~outer_environment arm.body with
              | Some _ as found -> found
              | None -> walk_arms rest)
        in
        walk_arms arms
    | Basic_core.Declare _ | Basic_core.Bind _ | Basic_core.Require _
    | Basic_core.Accept | Basic_core.Reject _
    | Basic_core.Reduce_transaction_outputs _ ->
        None
  in
  let rec walk = function
    | [] -> None
    | statement :: rest -> (
        match in_statement statement with
        | Some _ as found -> found
        | None -> walk rest)
  in
  walk statements

let narrow_error = "ABAS-E-NARROW"

let purpose_of_narrowing_name (name : string) =
  match String.uppercase_ascii name with
  | "SPENDING" -> Some Basic_core.Spending
  | "MINTING" -> Some Basic_core.Minting
  | "CERTIFYING" -> Some Basic_core.Certifying
  | "REWARDING" -> Some Basic_core.Rewarding
  | "VOTING" -> Some Basic_core.Voting
  | "PROPOSING" -> Some Basic_core.Proposing
  | _ -> None

let rec path_spelling (expression : Syntax_ast.expr) =
  match expression.node with
  | Syntax_ast.Identifier name -> [ key name.spelling ]
  | Syntax_ast.Field_projection (receiver, field) ->
      path_spelling receiver @ [ key field.spelling ]
  | _ -> []

let path_is_datum expression =
  match path_spelling expression with
  | [ "datum" ] -> true
  | _ -> false

(* Gap-closure 2026-10-03 lane X-R: [WITH PAYLOAD AS <record>] — the rewarding
   boundary's payload-record decode. RewardingScript (Constr 2 [Credential])
   carries no datum, so the purpose payload rides the position every purpose
   shares: the redeemer (the CABOL family model binds REWARD-REDEEMER the
   same way). Rewarding-only: under any other purpose the pre-lane refusal
   stands, unchanged.
   Residual-closure 2026-10-05 stage R3 lane MA: MintingScript (Constr 0
   [CurrencySymbol]) carries no datum either, so the minting boundary opens
   the same purpose payload record — `MINTING CONTEXT` joins REWARDING.
   Residual-closure 2026-10-05 stage R3 wave 2 lane XA: the governance
   purposes join the same payload position — CertifyingScript (Constr 3
   [Integer, TxCert]), VotingScript (Constr 4 [Voter]), and ProposingScript
   (Constr 5 [Integer, ProposalProcedure]) all carry no datum either — so
   `CERTIFYING CONTEXT`, `VOTING CONTEXT`, and `PROPOSING CONTEXT` open the
   payload record for their own leg families (Basic_governance_residual). *)
let path_is_payload expression =
  match path_spelling expression with
  | [ "payload" ] -> true
  | _ -> false

let purpose_opens_payload = function
  | Some
      ( Basic_core.Rewarding | Basic_core.Minting | Basic_core.Certifying
      | Basic_core.Voting | Basic_core.Proposing ) ->
      true
  | Some (Basic_core.Spending | Basic_core.Any) | None -> false

(* EP-ADABASIC M1: a WITH DATUM decode needs SPENDING. *)
let is_non_spending_named = function
  | Some Basic_core.Spending | Some Basic_core.Any | None -> false
  | Some _ -> true

let path_ends_with expression suffix =
  match List.rev (path_spelling expression) with
  | head :: _ -> String.equal head suffix
  | [] -> false

let open_record_bindings (record : Basic_core.record_declaration) environment
    scope_keys assigned =
  List.fold_left
    (fun acc (field : Basic_core.record_field) ->
      let binding =
        { Basic_core.declared_name = field.field_name; typ = field.typ;
          kind = Basic_core.Parameter; span = field.span;
          origin = Basic_core.Origin_dynamic }
      in
      match acc with
      | Error error -> Error error
      | Ok (environment, scope_keys, assigned) -> (
          match add_binding environment scope_keys assigned binding field.span with
          | Error error -> Error error
          | Ok (environment, assigned) ->
              Ok
                ( environment,
                  String_set.add (key field.field_name) scope_keys,
                  String_set.add (key field.field_name) assigned )))
    (Ok (environment, scope_keys, assigned))
    record.fields

let open_constr_bindings (constr : Basic_core.constr_declaration) environment
    scope_keys assigned =
  List.fold_left
    (fun acc (field : Basic_core.constr_field) ->
      let binding =
        { Basic_core.declared_name = field.field_name; typ = field.typ;
          kind = Basic_core.Parameter; span = field.span;
          origin = Basic_core.Origin_dynamic }
      in
      match acc with
      | Error error -> Error error
      | Ok (environment, scope_keys, assigned) -> (
          match add_binding environment scope_keys assigned binding field.span with
          | Error error -> Error error
          | Ok (environment, assigned) ->
              Ok
                ( environment,
                  String_set.add (key field.field_name) scope_keys,
                  String_set.add (key field.field_name) assigned )))
    (Ok (environment, scope_keys, assigned))
    constr.fields

let rec check_items resolver
    ?(functions : function_environment = String_map.empty)
    ~(validator_purpose : Basic_core.purpose option) environment scope_keys
    assigned maybe_assigned next_id items =
  match items with
  | [] ->
      Ok
        { statements = []; environment; scope_keys; assigned; maybe_assigned;
          falls_through = true; next_id }
  | item :: rest ->
      (match
         check_item resolver ~functions ~validator_purpose environment scope_keys
           assigned maybe_assigned next_id item
       with
       | Error error -> Error error
       | Ok first ->
           if not first.falls_through then
             (match rest with
              | [] -> Ok first
              | next :: _ ->
                  let next_span =
                    match next with
                    | Declaration declaration -> declaration.span
                    | Statement statement -> statement.span
                  in
                  error_at next_span unreachable_statement
                    "unreachable statement after a terminal")
           else
             (match
                check_items resolver ~functions ~validator_purpose first.environment
                  first.scope_keys first.assigned first.maybe_assigned first.next_id
                  rest
              with
              | Error error -> Error error
              | Ok tail ->
                  Ok
                    { statements = first.statements @ tail.statements;
                      environment = tail.environment;
                      scope_keys = tail.scope_keys;
                      assigned = tail.assigned;
                      maybe_assigned = tail.maybe_assigned;
                      falls_through = tail.falls_through;
      next_id = tail.next_id }))
and check_item resolver
    ?(functions : function_environment = String_map.empty)
    ~(validator_purpose : Basic_core.purpose option) environment scope_keys
    assigned maybe_assigned next_id =
  let gate = Basic_purpose_read.Validator validator_purpose in
  function
  | Declaration declaration ->
      (match declaration.node with
       | Dim (name, type_name) ->
           (match parse_type resolver type_name with
            | Error error -> Error error
            | Ok typ ->
                let binding =
                  { Basic_core.declared_name = name.spelling; typ;
                    kind = Basic_core.Dim; span = declaration.span;
                    origin = Basic_core.Origin_dynamic }
                in
                (match
                   add_binding environment scope_keys assigned binding name.span
                 with
                 | Error error -> Error error
                 | Ok (environment, assigned) ->
                     let node = Basic_core.Declare binding in
                     let checked, next_id =
                       next_statement next_id declaration.span node
                     in
                     Ok
                       { statements = [ checked ]; environment;
                         scope_keys =
                           String_set.add (key name.spelling) scope_keys;
                         assigned; maybe_assigned; falls_through = true; next_id }))
       | Dim_init (name, type_name, init_expr) ->
           (* Route landing 2026-10-03 lane QR-A: resolve the declared type
              first so an unresolved USES-module type reports the real
              problem. Residual-closure 2026-10-05 lane AD: the sanctioned
              datum-module form (first body item of a SPENDING CONTEXT
              validator, `= <Ctx>.Datum`, type declared by a USES module)
              no longer reaches this gate — basic_datum_module lowered it
              before check. Everything else keeps the gate, with the
              message naming the sanctioned shape.
              EP-ADABASIC M1: a datum DIM needs SPENDING.
              Lane 50 (A2, W2): `DIM Flag AS Bool = 5` is a type error, not
              a datum-shape problem. When the declared type is a scalar and
              the (non-datum) initializer checks with a different scalar
              type, report the mismatch (the legacy ABAS-COERCE law: no
              implicit coercion) instead of ABAS-E2279. Matching types,
              non-scalar declarations, datum reads, and initializers that
              do not check keep the existing gate byte for byte. *)
           let is_datum_read =
             match init_expr.node with
             | Field_projection ({ node = Identifier _; _ }, field) ->
                 String.equal (key field.spelling) "datum"
             | _ -> false
           in
           (* EP-ADABASIC M4: the Datum requirement comes from the
              shipped module (the shape match above stays: it detects
              the sanctioned DIM form). *)
           let datum_requirement =
             match Basic_purpose_read.of_context_field "datum" with
             | Some requirement -> requirement
             | None -> Basic_purpose_read.Named Basic_core.Spending
           in
           let gated =
             if not is_datum_read then Ok ()
             else
               Basic_purpose_read.require_gate gate ~span:declaration.span
                 ~read:"DIM … = … .Datum" datum_requirement
           in
           (match gated with
            | Error error -> Error error
            | Ok () -> (
                match parse_type resolver type_name with
                | Error error -> Error error
                | Ok declared_typ -> (
                    let mismatch =
                      if is_datum_read then None
                      else
                        match declared_typ with
                        | Basic_core.Integer | Basic_core.Boolean
                        | Basic_core.ByteString | Basic_core.PosixTime
                        | Basic_core.Lovelace | Basic_core.PaymentKeyHash
                        | Basic_core.TxId | Basic_core.Credential -> (
                            match
                              check_expr resolver ~functions ~gate environment
                                assigned init_expr
                            with
                            | Ok inferred
                              when not
                                     (Basic_check_type.same_type declared_typ
                                        inferred.Basic_core.typ) ->
                                Some
                                  { Syntax.code = type_mismatch;
                                    message =
                                      (Printf.sprintf
                                         "DIM %s declares %s but the \
                                          initializer has type %s — no \
                                          implicit coercion"
                                         name.spelling
                                         (Basic_core.typ_name declared_typ)
                                         (Basic_core.typ_name
                                            inferred.Basic_core.typ));
                                    span = declaration.span; }
                            | _ -> None)
                        | _ -> None
                    in
                    match mismatch with
                    | Some error -> Error error
                    | None ->
                        error_at declaration.span dim_initializer_lowering
                          Basic_datum_module.gate_message)))
       | Let (name, source) ->
           check_binding_declaration resolver ~functions ~gate environment scope_keys
            assigned maybe_assigned next_id declaration name source Basic_core.Let
       | Const (name, source) ->
           check_const_declaration resolver ~functions ~gate environment scope_keys
             assigned maybe_assigned next_id declaration name None source
       | Typed_const (name, type_name, source) ->
           check_const_declaration resolver ~functions ~gate environment scope_keys
             assigned maybe_assigned next_id declaration name (Some type_name) source)
  | Statement source ->
      check_statement resolver ~functions ~validator_purpose environment scope_keys
        assigned maybe_assigned next_id source
and check_const_initializer resolver
    ?(functions : function_environment = String_map.empty)
    ~(gate : Basic_purpose_read.gate) environment assigned ?declared_type
    (source : Syntax_ast.expr) =
  let mismatch typ expected =
    error_at source.span type_mismatch
      (Printf.sprintf "CONST AS %s requires %s"
         (Basic_core.typ_name typ) expected)
  in
  match declared_type, source.node with
  | None, String value ->
      Ok
        (expr source.span Basic_core.ByteString
           (Basic_core.Bytes_literal (Bytes.of_string value)))
  | None, _ -> check_expr resolver ~functions ~gate environment assigned source
  | Some Basic_core.ByteString, String value ->
      Ok
        (expr source.span Basic_core.ByteString
           (Basic_core.Bytes_literal (Bytes.of_string value)))
  | Some Basic_core.PaymentKeyHash, String _ ->
      error_at source.span Basic_check_intrinsic.plain_string_key_slot
        "CONST AS PaymentKeyHash requires PaymentKeyHash(\"...\") with 56 \
         hexadecimal characters (28 bytes) — a plain string is not a key"
  | Some Basic_core.PaymentKeyHash, Syntax_ast.Call _ -> (
      match
        check_expr resolver ~functions ~gate environment assigned source
      with
      | Error error -> Error error
      | Ok value when value.Basic_core.typ = Basic_core.PaymentKeyHash ->
          Ok value
      | Ok _ ->
          mismatch Basic_core.PaymentKeyHash
            "PaymentKeyHash(\"...\") with 56 hexadecimal characters (28 bytes)")
  | Some Basic_core.TxId, String hex when String.length hex <> 64 ->
      error_at source.span invalid_txid_literal
        (Printf.sprintf
           "a TxId literal is a quoted string of exactly 64 hexadecimal characters (32 bytes); %d characters given"
           (String.length hex))
  | Some Basic_core.TxId, String hex -> (
      match Cabol_backend.Residual_line_dsl.decode_hex hex with
      | Some bytes when Bytes.length bytes = 32 ->
          Ok (expr source.span Basic_core.TxId (Basic_core.Bytes_literal bytes))
      | _ ->
          error_at source.span invalid_txid_literal
            "a TxId literal must contain only hexadecimal characters")
  | Some Basic_core.PosixTime, Integer value ->
      Ok (expr source.span Basic_core.PosixTime (Basic_core.Time value))
  | Some Basic_core.Lovelace, Integer value when Z.sign value >= 0 ->
      Ok (expr source.span Basic_core.Lovelace (Basic_core.Int value))
  | Some Basic_core.Integer, Integer value ->
      Ok (expr source.span Basic_core.Integer (Basic_core.Int value))
  | Some Basic_core.Boolean, Boolean value ->
      Ok (expr source.span Basic_core.Boolean (Basic_core.Bool value))
  | Some (Basic_core.Enum _ as typ), Identifier name ->
      constructor_expr resolver ~expected:typ source.span name
  | Some Basic_core.PaymentKeyHash, _ ->
      mismatch Basic_core.PaymentKeyHash
        "a quoted string of exactly 56 hexadecimal characters (28 bytes)"
  | Some Basic_core.TxId, _ ->
      mismatch Basic_core.TxId
        "a quoted string of exactly 64 hexadecimal characters (32 bytes)"
  | Some Basic_core.ByteString, _ ->
      mismatch Basic_core.ByteString "a quoted string literal"
  | Some Basic_core.PosixTime, _ ->
      mismatch Basic_core.PosixTime "an integer literal"
  | Some Basic_core.Lovelace, Integer _ ->
      mismatch Basic_core.Lovelace "a non-negative integer literal"
  | Some Basic_core.Lovelace, _ ->
      mismatch Basic_core.Lovelace "a non-negative integer literal"
  | Some Basic_core.Integer, _ ->
      mismatch Basic_core.Integer "an integer literal"
  | Some Basic_core.Boolean, _ ->
      mismatch Basic_core.Boolean "a Boolean literal"
  | Some typ, _ ->
      mismatch typ "a literal of that type"
and bind_checked_declaration environment scope_keys assigned maybe_assigned next_id
    (declaration : Syntax_ast.declaration) (name : Syntax_ast.identifier)
    kind origin (value : Basic_core.expr) =
  let binding =
    { Basic_core.declared_name = name.spelling; typ = value.Basic_core.typ;
      kind; span = declaration.span; origin }
  in
  match add_binding environment scope_keys assigned binding name.span with
  | Error error -> Error error
  | Ok (environment, assigned) ->
      let name_key = key name.spelling in
      let assigned = String_set.add name_key assigned in
      let maybe_assigned = String_set.add name_key maybe_assigned in
      let checked, next_id =
        next_statement next_id declaration.span
          (Basic_core.Bind (binding, value))
      in
      Ok
        { statements = [ checked ]; environment;
          scope_keys = String_set.add name_key scope_keys;
          assigned; maybe_assigned; falls_through = true; next_id }
and check_const_declaration resolver
    ?(functions : function_environment = String_map.empty)
    ~(gate : Basic_purpose_read.gate) environment scope_keys assigned
    maybe_assigned next_id declaration name declared_type_name source =
  let checked_type =
    match declared_type_name with
    | None -> Ok None
    | Some type_name ->
        Result.map (fun typ -> Some typ) (parse_type resolver type_name)
  in
  match checked_type with
  | Error error -> Error error
  | Ok declared_type -> (
      match
        check_const_initializer resolver ~functions ~gate environment assigned
          ?declared_type source
      with
      | Error error -> Error error
      | Ok value ->
          let origin = txid_origin_of_source environment functions source in
          bind_checked_declaration environment scope_keys assigned maybe_assigned
            next_id declaration name Basic_core.Const origin value)
and check_binding_declaration resolver
   ?(functions : function_environment = String_map.empty)
   ~(gate : Basic_purpose_read.gate) environment scope_keys assigned
   maybe_assigned next_id declaration name source kind =
  match check_expr resolver ~functions ~gate environment assigned source with
  | Error error -> Error error
  | Ok value ->
      let origin = txid_origin_of_source environment functions source in
      bind_checked_declaration environment scope_keys assigned maybe_assigned
        next_id declaration name kind origin value
and check_with_as resolver ~functions ~validator_purpose environment scope_keys
    assigned maybe_assigned next_id (stmt : Syntax_ast.statement) (path : Syntax_ast.expr)
    (type_name : Syntax_ast.type_name) (items : Syntax_ast.item list) =
  let gate = Basic_purpose_read.Validator validator_purpose in
  let statement_id = next_id in
  let body_next_id = next_id + 1 in
  (* EP-ADABASIC M1: every WITH path reads context. *)
  let with_read =
    if path_is_datum path then "WITH DATUM"
    else if path_is_payload path then "WITH PAYLOAD"
    else Printf.sprintf "WITH … SCRIPT AS %s" type_name.spelling
  in
  if validator_purpose = None then
    Error
      (Basic_purpose_read.refuse_r1_context path.span ~read:with_read)
  else if validator_purpose = Some Basic_core.Any && path_is_datum path then
    Error
      (Basic_purpose_read.refuse path.span ~validator_purpose ~read:with_read
         (Basic_purpose_read.Named Basic_core.Spending))
  else if validator_purpose = Some Basic_core.Any && path_is_payload path then
    Error (Basic_purpose_read.refuse_r2_narrowing path.span ~read:with_read)
  else if path_is_datum path && is_non_spending_named validator_purpose then
    Error
      (Basic_purpose_read.refuse path.span ~validator_purpose ~read:with_read
         (Basic_purpose_read.Named Basic_core.Spending))
  else if path_is_payload path then
    (* Gap-closure 2026-10-03 lane X-R: the rewarding boundary opens the
       purpose payload record. The purpose line already fixed the purpose, so
       the payload decode is a REWARDING-only form; under any other purpose
       the pre-lane refusal stands (same code, same message).
       Residual-closure 2026-10-05 stage R3 lane MA: the minting boundary
       opens the same purpose payload record (MintingScript carries no
       datum), so `MINTING CONTEXT` joins REWARDING.
       Residual-closure 2026-10-05 stage R3 wave 2 lane XA: the governance
       purposes open the same payload record for their own leg families. *)
    if not (purpose_opens_payload validator_purpose) then
      error_at path.span narrow_error
        "WITH path must narrow DATUM or … SCRIPT for CONTEXT validators"
    else
      match Basic_type_check.find_record_declaration resolver type_name with
      | Error error -> Error error
      | Ok record ->
          let checked_path =
            expr path.span Basic_core.ScriptContext
              (Basic_core.Name
                 { Basic_core.declared_name = "PAYLOAD";
                   typ = Basic_core.ScriptContext; kind = Basic_core.Parameter;
                   span = path.span; origin = Basic_core.Origin_dynamic })
          in
          (match open_record_bindings record environment scope_keys assigned with
           | Error error -> Error error
           | Ok (environment, scope_keys, assigned) ->
               let maybe_assigned = String_set.union maybe_assigned assigned in
               (match
                  check_items resolver ~functions ~validator_purpose environment
                    scope_keys assigned maybe_assigned body_next_id items
                with
                | Error error -> Error error
                | Ok flow ->
                    if flow.falls_through then
                      error_at stmt.span missing_terminal
                        "WITH block must terminate on every path"
                    else
                      let checked =
                        statement statement_id stmt.span
                          (Basic_core.With_as
                             (checked_path,
                              Basic_core.Record
                                { name = record.record_name;
                                  span = record.span },
                              flow.statements))
                      in
                      Ok
                        { statements = [ checked ]; environment; scope_keys;
                          assigned = flow.assigned;
                          maybe_assigned = flow.maybe_assigned;
                          falls_through = false;
                          next_id = flow.next_id }))
  else if path_is_datum path then
    (match Basic_type_check.find_record_declaration resolver type_name with
     | Error error -> Error error
     | Ok record ->
         let checked_path =
           expr path.span Basic_core.ScriptContext
             (Basic_core.Name
                { Basic_core.declared_name = "DATUM";
                  typ = Basic_core.ScriptContext; kind = Basic_core.Parameter;
                  span = path.span; origin = Basic_core.Origin_dynamic })
         in
         (match open_record_bindings record environment scope_keys assigned with
          | Error error -> Error error
          | Ok (environment, scope_keys, assigned) ->
              let maybe_assigned = String_set.union maybe_assigned assigned in
              (match
                 check_items resolver ~functions ~validator_purpose environment
                   scope_keys assigned maybe_assigned body_next_id items
               with
               | Error error -> Error error
               | Ok flow ->
                   if flow.falls_through then
                     error_at stmt.span missing_terminal
                       "WITH block must terminate on every path"
                   else
                     let checked =
                       statement statement_id stmt.span
                         (Basic_core.With_as
                            (checked_path,
                             Basic_core.Record
                               { name = record.record_name; span = record.span },
                             flow.statements))
                     in
                     Ok
                       { statements = [ checked ]; environment; scope_keys;
                         assigned = flow.assigned;
                         maybe_assigned = flow.maybe_assigned;
                         falls_through = false;
                         next_id = flow.next_id })))
  else
    match check_expr resolver ~functions ~gate environment assigned path with
    | Error error -> Error error
    | Ok _ when not (path_ends_with path "script") ->
        error_at path.span narrow_error
          "WITH path must narrow DATUM or … SCRIPT for CONTEXT validators"
    | Ok checked_path -> (
        match purpose_of_narrowing_name type_name.spelling with
        | None ->
            error_at type_name.span narrow_error
              (Printf.sprintf
                 "WITH … SCRIPT AS %S is not a supported script purpose"
                 type_name.spelling)
        | Some narrowed -> (
            match validator_purpose with
            (* EP-ADABASIC M1: no narrowing under ANY (role branching is
               out of scope). R1 never reaches here. *)
            | Some Basic_core.Any ->
                Error
                  (Basic_purpose_read.refuse type_name.span ~validator_purpose
                     ~read:with_read
                     (Basic_purpose_read.Named narrowed))
            | None ->
                Error
                  (Basic_purpose_read.refuse_r1_context type_name.span
                     ~read:with_read)
            | Some mine when narrowed <> mine ->
                error_at type_name.span narrow_error
                  (Printf.sprintf
                     "WITH … SCRIPT AS %S disagrees with validator purpose %s"
                     type_name.spelling
                     (Basic_core.purpose_name mine))
            | Some _ -> (
            match
              check_items resolver ~functions ~validator_purpose environment
                scope_keys assigned maybe_assigned body_next_id items
            with
            | Error error -> Error error
            | Ok flow ->
                if flow.falls_through then
                  error_at stmt.span missing_terminal
                    "WITH block must terminate on every path"
                else
                  let checked =
                    statement statement_id stmt.span
                      (Basic_core.With_as
                         (checked_path,
                          Basic_core.Enum
                            { name = type_name.spelling; span = type_name.span },
                          flow.statements))
                  in
                  Ok
                    { statements = [ checked ]; environment; scope_keys;
                      assigned = flow.assigned;
                      maybe_assigned = flow.maybe_assigned;
                      falls_through = false;
                      next_id = flow.next_id })))

and check_match_as resolver ~functions ~validator_purpose environment scope_keys
    assigned maybe_assigned next_id (stmt : Syntax_ast.statement) (path : Syntax_ast.expr)
    (arms : Syntax_ast.match_arm list) (default_arm : Syntax_ast.default_arm) =
  let gate = Basic_purpose_read.Validator validator_purpose in
  (* EP-ADABASIC M1: MATCH reads the redeemer. *)
  if validator_purpose = None then
    Error
      (Basic_purpose_read.refuse path.span ~validator_purpose
         ~read:"MATCH … REDEEMER" Basic_purpose_read.Redeemer)
  else if not (path_ends_with path "redeemer") then
    error_at path.span narrow_error
      "MATCH path must narrow the script redeemer (… REDEEMER)"
  else
    let statement_id = next_id in
    let body_next_id = next_id + 1 in
    (match check_expr resolver ~functions ~gate environment assigned path with
     | Error error -> Error error
     | Ok checked_path ->
         let rec validate_match_arm_tags seen = function
           | [] -> Ok ()
           | (arm : Syntax_ast.match_arm) :: rest ->
               (match
                  Basic_type_check.find_constr_declaration resolver arm.type_name
                with
                | Error error -> Error error
                | Ok constr ->
                    let tag_key = Z.to_string constr.tag in
                    if String_map.mem tag_key seen then
                      error_at arm.span duplicate_type
                        (Printf.sprintf
                           "MATCH arms %S and %S share CONSTR tag %s; tags \
                            must be distinct within one MATCH"
                           (String_map.find tag_key seen)
                           arm.type_name.spelling tag_key)
                    else
                      validate_match_arm_tags
                        (String_map.add tag_key arm.type_name.spelling seen)
                        rest)
         in
         (match validate_match_arm_tags String_map.empty arms with
          | Error error -> Error error
          | Ok () ->
              let rec check_arms next_id reversed =
                function
                | [] -> Ok (List.rev reversed, next_id)
                | (arm : Syntax_ast.match_arm) :: rest ->
                    (match
                       Basic_type_check.find_constr_declaration resolver
                         arm.type_name
                     with
                     | Error error -> Error error
                     | Ok constr ->
                         (match
                            open_constr_bindings constr environment
                              String_set.empty assigned
                          with
                          | Error error -> Error error
                          | Ok (environment, _, assigned) ->
                              let maybe_assigned =
                                String_set.union maybe_assigned assigned
                              in
                              (match
                                 check_items resolver ~functions
                                   ~validator_purpose environment
                                   (binding_keys environment) assigned
                                   maybe_assigned next_id
                                   arm.body.items
                               with
                               | Error error -> Error error
                               | Ok flow ->
                                   if flow.falls_through then
                                     error_at arm.span missing_terminal
                                       "MATCH arm must terminate on every path"
                                   else
                                     let checked_arm =
                                       { Basic_core.constr;
                                         binds = None;
                                         body = flow.statements;
                                         span = arm.span }
                                     in
                                     check_arms flow.next_id
                                       (checked_arm :: reversed) rest)))
              in
              (match check_arms body_next_id [] arms with
               | Error error -> Error error
               | Ok (checked_arms, next_id) ->
                   (match
                      check_items resolver ~functions ~validator_purpose
                        environment scope_keys assigned maybe_assigned next_id
                        default_arm.body.items
                    with
                    | Error error -> Error error
                    | Ok default_flow ->
                        if default_flow.falls_through then
                          error_at default_arm.span missing_terminal
                            "WHEN OTHER must terminate on every path"
                        else
                          let checked =
                            statement statement_id stmt.span
                              (Basic_core.Match_as
                                 (checked_path, checked_arms,
                                  default_flow.statements))
                          in
                          Ok
                            { statements = [ checked ]; environment;
                              scope_keys; assigned = default_flow.assigned;
                              maybe_assigned = default_flow.maybe_assigned;
                              falls_through = false;
                              next_id = default_flow.next_id }))))

(* R-A: SELECT CASE REDEEMER with [CASE Label (Name AS Type, …)] payload
   binds. Detection is per-statement (an arm carrying binds opts in), so a
   SELECT whose arms all carry no binds keeps the literal-arm checking above
   unchanged — additive-only. The checked shape is exactly the MATCH … WHEN
   AS dispatch: arm labels resolve to declared CONSTR types (tags fix the
   wire dispatch), binds are positional (zero-based) reads of the declared
   fields, typed as declared, scoped to the arm body, and CASE ELSE is the
   required unmatched-redeemer fallback. Non-constructor redeemer shapes and
   tag misses fail the arm/validator exactly as MATCH does; the residual
   fragment rejects a malformed redeemer fail-closed. *)
and check_select_redeemer resolver ~functions ~validator_purpose environment
    scope_keys assigned maybe_assigned next_id (stmt : Syntax_ast.statement)
    (scrutinee : Syntax_ast.expr) (cases : case_arm list)
    (default_arm : default_arm option) =
  let gate = Basic_purpose_read.Validator validator_purpose in
  let statement_id = next_id in
  let body_next_id = next_id + 1 in
  (* EP-ADABASIC M1: the redeemer dispatch reads the redeemer. *)
  if validator_purpose = None then
    Error
      (Basic_purpose_read.refuse scrutinee.span ~validator_purpose
         ~read:"SELECT CASE REDEEMER" Basic_purpose_read.Redeemer)
  else if not (path_ends_with scrutinee "redeemer") then
    error_at scrutinee.span narrow_error
      "SELECT CASE redeemer dispatch requires the script REDEEMER as the \
       scrutinee"
  else
    let checked_path =
      match scrutinee.node with
      | Identifier _ ->
          (* LD-A4's bare-REDEEMER spelling is not an environment name; the
             dispatch reads the context redeemer directly (the residual
             fragment ignores the path expression, which only carries the
             diagnostic span downstream). *)
          Ok
            (expr scrutinee.span Basic_core.ScriptContext
               (Basic_core.Name
                  { Basic_core.declared_name = "REDEEMER";
                    typ = Basic_core.ScriptContext;
                    kind = Basic_core.Parameter;
                    span = scrutinee.span;
                    origin = Basic_core.Origin_dynamic }))
      | _ -> check_expr resolver ~functions ~gate environment assigned scrutinee
    in
    (match checked_path with
     | Error error -> Error error
     | Ok checked_path ->
         let resolve_arm_label (arm : case_arm) =
           match arm.pattern with
           | Enum_constructor_literal identifier ->
               Basic_type_check.find_constr_declaration resolver
                 { spelling = identifier.spelling; span = identifier.span }
           | _ ->
               error_at arm.span redeemer_select_label
                 "REDEEMER SELECT CASE arms must be constructor labels"
         in
         let rec validate_arm_tags seen = function
           | [] -> Ok ()
           | (arm : case_arm) :: rest -> (
               match resolve_arm_label arm with
               | Error error -> Error error
               | Ok constr ->
                   let tag_key = Z.to_string constr.Basic_core.tag in
                   if String_map.mem tag_key seen then
                     error_at arm.span redeemer_select_duplicate_tag
                       (Printf.sprintf
                          "SELECT CASE arms %S and %S share CONSTR tag %s; \
                           tags must be distinct within one SELECT"
                          (String_map.find tag_key seen)
                          constr.Basic_core.constr_name tag_key)
                   else
                     validate_arm_tags
                       (String_map.add tag_key constr.Basic_core.constr_name
                          seen)
                       rest)
         in
         (match validate_arm_tags String_map.empty cases with
          | Error error -> Error error
          | Ok () -> (
              match default_arm with
              | None ->
                  error_at stmt.span missing_terminal
                    "SELECT CASE REDEEMER requires CASE ELSE (an unmatched \
                     redeemer must reject)"
              | Some default_arm
                when List.for_all
                       (fun (arm : case_arm) -> arm.binds = [])
                       cases ->
                  (* EP-ADABASIC M3: every arm bindless — a tag dispatch.
                     Labels already resolved (distinct tags); each arm and
                     ELSE must terminate (same rule as MATCH arms). The
                     scrutinee is the synthesized redeemer Constr tag; the
                     general lowering decodes it before the dispatch. *)
                  let rec check_tag_arms next_id reversed = function
                    | [] -> Ok (List.rev reversed, next_id)
                    | (arm : case_arm) :: rest -> (
                        match resolve_arm_label arm with
                        | Error error -> Error error
                        | Ok constr -> (
                            match
                              check_items resolver ~functions
                                ~validator_purpose environment scope_keys
                                assigned maybe_assigned next_id arm.body.items
                            with
                            | Error error -> Error error
                            | Ok flow ->
                                if flow.falls_through then
                                  error_at arm.span missing_terminal
                                    "CASE arm must terminate on every path"
                                else
                                  let pattern =
                                    expr arm.span Basic_core.Integer
                                      (Basic_core.Int constr.Basic_core.tag)
                                  in
                                  let checked_case =
                                    { Basic_core.pattern;
                                      body = flow.statements;
                                      span = arm.span }
                                  in
                                  check_tag_arms flow.next_id
                                    (checked_case :: reversed)
                                    rest))
                  in
                  (match check_tag_arms body_next_id [] cases with
                  | Error error -> Error error
                  | Ok (checked_cases, next_id) -> (
                      match
                        check_items resolver ~functions ~validator_purpose
                          environment scope_keys assigned maybe_assigned
                          next_id default_arm.body.items
                      with
                      | Error error -> Error error
                      | Ok default_flow ->
                          if default_flow.falls_through then
                            error_at default_arm.span missing_terminal
                              "CASE ELSE must terminate on every path"
                          else
                            let scrutinee_tag =
                              expr scrutinee.span Basic_core.Integer
                                Basic_core.Redeemer_constr_tag
                            in
                            let checked =
                              statement statement_id stmt.span
                                (Basic_core.Select
                                   ( scrutinee_tag, checked_cases,
                                     Some default_flow.statements ))
                            in
                            Ok
                              { statements = [ checked ]; environment;
                                scope_keys; assigned = default_flow.assigned;
                                maybe_assigned = default_flow.maybe_assigned;
                                falls_through = false;
                                next_id = default_flow.next_id }))
              | Some default_arm -> (
                  (* Positional binds of one arm: bind i reads CONSTR field i
                     (zero-based), typed as declared, scoped to the arm body.
                     Fewer binds than fields is allowed — the remaining
                     fields stay unread. *)
                  let rec check_binds constr arm bind_environment scope_keys
                      assigned index reversed = function
                    | [] ->
                        Ok
                          ( List.rev reversed, bind_environment, scope_keys,
                            assigned )
                    | (bind : case_bind) :: rest -> (
                        let fields = constr.Basic_core.fields in
                        if index >= List.length fields then
                          error_at bind.span redeemer_select_arity
                            (Printf.sprintf
                               "CASE %s declares %d bind(s) but CONSTR %s has \
                                %d field(s)"
                               constr.Basic_core.constr_name
                               (List.length arm.Syntax_ast.binds)
                               constr.Basic_core.constr_name
                               (List.length fields))
                        else
                          let field = List.nth fields index in
                          match parse_type resolver bind.bind_type with
                          | Error error -> Error error
                          | Ok bind_typ -> (
                              if
                                not
                                  (Basic_check_type.same_type bind_typ
                                     field.Basic_core.typ)
                              then
                                error_at bind.span type_mismatch
                                  (Printf.sprintf
                                     "CASE bind %S declares %s but CONSTR %s \
                                      field %d is %s"
                                     bind.bind_name.spelling
                                     (Basic_core.typ_name bind_typ)
                                     constr.Basic_core.constr_name index
                                     (Basic_core.typ_name field.Basic_core.typ))
                              else
                                let binding : Basic_core.binding =
                                  { Basic_core.declared_name =
                                      bind.bind_name.spelling;
                                    typ = field.Basic_core.typ;
                                    kind = Basic_core.Parameter;
                                    span = bind.bind_name.span;
                                    origin = Basic_core.Origin_dynamic }
                                in
                                (match
                                   add_binding bind_environment scope_keys
                                     assigned binding bind.span
                                 with
                                 | Error error -> Error error
                                 | Ok (bind_environment, assigned) ->
                                     check_binds constr arm bind_environment
                                       (String_set.add
                                          (key bind.bind_name.spelling)
                                          scope_keys)
                                       (String_set.add
                                          (key bind.bind_name.spelling)
                                          assigned)
                                       (index + 1)
                                       ((binding, index) :: reversed)
                                       rest)))
                  in
                  let rec check_arms next_id reversed = function
                    | [] -> Ok (List.rev reversed, next_id)
                    | (arm : case_arm) :: rest -> (
                        match resolve_arm_label arm with
                        | Error error -> Error error
                        | Ok constr -> (
                            (* Binds are arm-local: the outer environment is
                               only read for shadow detection, and the arm
                               body sees exactly the outer bindings plus the
                               arm's own binds (MATCH arm scoping). *)
                            match
                              check_binds constr arm environment
                                String_set.empty assigned 0 [] arm.binds
                            with
                            | Error error -> Error error
                            | Ok
                                (bind_entries, arm_environment, _, arm_assigned)
                              -> (
                                let arm_maybe =
                                  String_set.union maybe_assigned arm_assigned
                                in
                                match
                                  check_items resolver ~functions
                                    ~validator_purpose arm_environment
                                    (binding_keys arm_environment) arm_assigned
                                    arm_maybe next_id arm.body.items
                                with
                                | Error error -> Error error
                                | Ok flow ->
                                    if flow.falls_through then
                                      error_at arm.span missing_terminal
                                        "CASE arm must terminate on every path"
                                    else
                                      let checked_arm =
                                        { Basic_core.constr = constr;
                                          binds = Some bind_entries;
                                          body = flow.statements;
                                          span = arm.span }
                                      in
                                      check_arms flow.next_id
                                        (checked_arm :: reversed) rest)))
                  in
                  (match check_arms body_next_id [] cases with
                   | Error error -> Error error
                   | Ok (checked_arms, next_id) -> (
                       match
                         check_items resolver ~functions ~validator_purpose
                           environment scope_keys assigned maybe_assigned
                           next_id default_arm.body.items
                       with
                       | Error error -> Error error
                       | Ok default_flow ->
                           if default_flow.falls_through then
                             error_at default_arm.span missing_terminal
                               "CASE ELSE must terminate on every path"
                           else
                             let checked =
                               statement statement_id stmt.span
                                 (Basic_core.Match_as
                                    ( checked_path, checked_arms,
                                      default_flow.statements ))
                             in
                             Ok
                               { statements = [ checked ]; environment;
                                 scope_keys; assigned = default_flow.assigned;
                                 maybe_assigned = default_flow.maybe_assigned;
                                 falls_through = false;
                                 next_id = default_flow.next_id }))))))


and check_statement resolver
    ?(functions : function_environment = String_map.empty)
    ~(validator_purpose : Basic_core.purpose option) environment scope_keys
    assigned maybe_assigned next_id source =
  let gate = Basic_purpose_read.Validator validator_purpose in
  match source.node with
  | Require expression ->
      (match condition resolver ~functions ~gate environment assigned expression with
       | Error error -> Error error
       | Ok expression ->
           let checked, next_id =
             next_statement next_id source.span (Basic_core.Require expression)
           in
           Ok
             { statements = [ checked ]; environment; scope_keys; assigned;
               maybe_assigned; falls_through = true; next_id })
  | Accept ->
      let checked, next_id =
        next_statement next_id source.span Basic_core.Accept
      in
      Ok
        { statements = [ checked ]; environment; scope_keys; assigned;
          maybe_assigned; falls_through = false; next_id }
  | Reject message ->
      let checked, next_id =
        next_statement next_id source.span (Basic_core.Reject message)
      in
      Ok
          { statements = [ checked ]; environment; scope_keys; assigned;
            maybe_assigned; falls_through = false; next_id }
  | Sum_into (_, _) ->
      error_at source.span "ABAS-A4G-SUM-OUTSIDE-LOOP"
        "SUM is only supported inside a live transaction-output loop"
  (* Lane M-A: [COMPUTE Fee AS INT = expr] — a fresh immutable COMPUTE-kind
     local bound to the checked initializer, whose type must equal the
     declared one. (Round-2 review N1: the kind is its own [Compute]
     constructor, NOT [Let] — a legacy [LET x = expr] elaborates to a
     [Let]-kind Bind, and the lowering plans must be able to require the
     new COMPUTE form specifically. Assign still targets only Dim;
     re-computation is a second COMPUTE under a new name, in the
     language's linear style.) *)
  | Compute (name, type_name, source_expression) ->
      (match parse_type resolver type_name with
       | Error error -> Error error
       | Ok declared ->
           (match
              check_expr resolver ~functions ~gate environment assigned
                ~expected:declared source_expression
            with
            | Error error -> Error error
            | Ok value ->
                if not (Basic_check_type.same_type declared value.typ) then
                  error_at source_expression.span type_mismatch
                    (Printf.sprintf "COMPUTE %s requires %s, got %s"
                       name.spelling
                       (Basic_core.typ_name declared)
                       (Basic_core.typ_name value.typ))
                else
                  let origin =
                    txid_origin_of_source environment functions
                      source_expression
                  in
                  let binding =
                    { Basic_core.declared_name = name.spelling; typ = declared;
                      kind = Basic_core.Compute; span = source.span;
                      origin }
                  in
                  (match
                     add_binding environment scope_keys assigned binding
                       name.span
                   with
                   | Error error -> Error error
                   | Ok (environment, assigned) ->
                       let name_key = key name.spelling in
                       let checked, next_id =
                         next_statement next_id source.span
                           (Basic_core.Bind (binding, value))
                       in
                       Ok
                         { statements = [ checked ]; environment;
                           scope_keys = String_set.add name_key scope_keys;
                           assigned = String_set.add name_key assigned;
                           maybe_assigned =
                             String_set.add name_key maybe_assigned;
                           falls_through = true; next_id }))
      )
  | Assign (name, source_expression) ->
      (match lookup_assigned_or_declared environment name with
       | Error error -> Error error
       | Ok binding ->
           if binding.Basic_core.kind <> Basic_core.Dim then
             error_at name.span immutable_assignment
               (Printf.sprintf "cannot assign to immutable %s %S"
                  (immutable_kind binding.kind) name.spelling)
           else if String_set.mem (key binding.declared_name) maybe_assigned then
             error_at name.span second_assignment
               (Printf.sprintf "DIM %S was assigned more than once"
                  binding.declared_name)
           else
             (match
                check_expr resolver ~functions ~gate environment assigned
                  ~expected:binding.typ source_expression
              with
              | Error error -> Error error
              | Ok value ->
                  if not
                      (Basic_check_type.same_type binding.typ value.typ)
                  then
                    error_at source_expression.span type_mismatch
                      (Printf.sprintf "assignment to %s requires %s, got %s"
                         binding.declared_name (Basic_core.typ_name binding.typ)
                         (Basic_core.typ_name value.typ))
                  else
                    let name_key = key binding.declared_name in
                    let checked, next_id =
                      next_statement next_id source.span
                        (Basic_core.Assign (binding, value))
                    in
                    Ok
                      { statements = [ checked ]; environment; scope_keys;
                        assigned = String_set.add name_key assigned;
                        maybe_assigned = String_set.add name_key maybe_assigned;
                        falls_through = true; next_id }))
  | For_each (name, iterable_source, body) ->
      (match iterable_source.node with
       | Transaction_outputs _ -> (
           (* EP-ADABASIC M1: the live-outputs loop reads the transaction. *)
           match
             Basic_purpose_read.require_gate gate ~span:iterable_source.span
               ~read:"TRANSACTION OUTPUTS" Basic_purpose_read.Transaction
           with
           | Error error -> Error error
           | Ok () ->
               check_live_reduction resolver ~functions ~gate environment
                 scope_keys assigned maybe_assigned next_id source name
                 iterable_source body)
       | _ ->
      match check_expr resolver ~functions ~gate environment assigned iterable_source with
       | Error error -> Error error
       | Ok iterable ->
           (match iterable.typ with
            | Basic_core.List (_, element, _) when
                Basic_check_type.declared_list_type resolver iterable.typ ->
                let binding =
                  { Basic_core.declared_name = name.spelling; typ = element;
                    kind = Basic_core.Loop_variable; span = name.span;
                    origin = Basic_core.Origin_dynamic }
                in
                (match
                   add_binding environment String_set.empty assigned binding name.span
                 with
                 | Error error -> Error error
                 | Ok (body_environment, _) ->
                     if body.items = [] then
                       error_at source.span invalid_for_each_body
                         "FOR EACH requires a non-empty body"
                     else
                       let loop_key = key name.spelling in
                       let body_assigned = String_set.add loop_key assigned in
                       let body_maybe = String_set.add loop_key maybe_assigned in
                       (match
                          check_items resolver ~functions ~validator_purpose
                            body_environment String_set.empty body_assigned
                            body_maybe (next_id + 1) body.items
                        with
                        | Error error -> Error error
                        | Ok body_flow ->
                            (match
                               first_outer_dim_assignment ~outer_environment:environment
                                 body_flow.statements
                             with
                             | Some assigned_stmt -> (
                                 match assigned_stmt.node with
                                 | Basic_core.Assign (target, _) ->
                                     error_at assigned_stmt.span second_assignment
                                       (Printf.sprintf
                                          "DIM %S is assigned inside FOR EACH; the loop repeats"
                                          target.declared_name)
                                 | _ ->
                                     error_at assigned_stmt.span second_assignment
                                       "DIM is assigned inside FOR EACH; the loop repeats")
                             | None ->
                                 let checked, _ =
                                   next_statement next_id source.span
                                     (Basic_core.For_each
                                        (binding, iterable, body_flow.statements))
                                 in
                                 Ok
                                   { statements = [ checked ]; environment;
                                     scope_keys; assigned; maybe_assigned;
                                     falls_through = true;
                                     next_id = body_flow.next_id })))
            | _ ->
                error_at iterable_source.span invalid_for_each_iterable
                  "FOR EACH requires an explicitly declared bounded LIST iterable"))
  | If (test, then_block, else_block) ->
      (match condition resolver ~functions ~gate environment assigned test with
       | Error error -> Error error
       | Ok test ->
           let statement_id = next_id in
           let body_next_id = next_id + 1 in
           (match
              check_items resolver ~functions ~validator_purpose environment
                String_set.empty assigned maybe_assigned body_next_id
                then_block.items
            with
            | Error error -> Error error
            | Ok then_flow ->
                (match
                   check_items resolver ~functions ~validator_purpose environment
                     String_set.empty assigned maybe_assigned then_flow.next_id
                     else_block.items
                 with
                 | Error error -> Error error
                 | Ok else_flow ->
                let outer = binding_keys environment in
                let visible set =
                  String_set.filter (fun name -> String_set.mem name outer) set
                in
                let then_assigned = visible then_flow.assigned in
                let else_assigned = visible else_flow.assigned in
                let then_maybe = visible then_flow.maybe_assigned in
                let else_maybe = visible else_flow.maybe_assigned in
                let falls_through =
                  then_flow.falls_through || else_flow.falls_through
                in
                (* Intersection: definitely assigned for use-before-assign.
                   Union: maybe assigned for E2248 second-assign. *)
                let merged =
                  match then_flow.falls_through, else_flow.falls_through with
                  | true, true -> String_set.inter then_assigned else_assigned
                  | true, false -> then_assigned
                  | false, true -> else_assigned
                  | false, false -> assigned
                in
                let merged_maybe =
                  match then_flow.falls_through, else_flow.falls_through with
                  | true, true -> String_set.union then_maybe else_maybe
                  | true, false -> then_maybe
                  | false, true -> else_maybe
                  | false, false -> maybe_assigned
                in
                let checked =
                  statement statement_id source.span
                    (Basic_core.If
                       (test, then_flow.statements, else_flow.statements))
                in
                Ok
                  { statements = [ checked ]; environment; scope_keys;
                    assigned = merged;
                    maybe_assigned = String_set.union maybe_assigned merged_maybe;
                    falls_through;
                    next_id = else_flow.next_id })))
  (* SELECT without CASE ELSE deliberately remains fall-through; complete
     enum exhaustiveness analysis is deferred. *)
  | Select (scrutinee, cases, default_arm) ->
      (* R-A: an arm carrying [Name AS Type] payload binds opts the whole
         SELECT into the redeemer constr dispatch. A SELECT whose arms all
         carry no binds never takes this path — its checking is unchanged
         below, byte for byte.
         EP-ADABASIC M3: a bindless SELECT over a bare, unbound REDEEMER
         whose arm labels resolve to declared CONSTR types (a module's,
         or in-file) also dispatches: labels from nowhere keep the
         literal path (and its undefined-REDEEMER refusal), so programs
         that meant anything before keep meaning it. *)
      let has_binds =
        List.exists (fun (arm : case_arm) -> arm.binds <> []) cases
      in
      let redeemer_labels_resolve =
        match path_spelling scrutinee with
        | [ "redeemer" ]
          when not (String_map.mem "redeemer" environment) ->
            List.exists
              (fun (arm : case_arm) ->
                match arm.pattern with
                | Enum_constructor_literal identifier -> (
                    match
                      Basic_type_check.find_constr_declaration resolver
                        { spelling = identifier.spelling;
                          span = identifier.span }
                    with
                    | Ok _ -> true
                    | Error _ -> false)
                | _ -> false)
              cases
        | _ -> false
      in
      if has_binds || redeemer_labels_resolve then
        check_select_redeemer resolver ~functions ~validator_purpose
          environment scope_keys assigned maybe_assigned next_id source
          scrutinee cases default_arm
      else
      (match check_expr resolver ~functions ~gate environment assigned scrutinee with
       | Error error -> Error error
       | Ok scrutinee ->
           let statement_id = next_id in
           let body_next_id = next_id + 1 in
           (match
              check_cases resolver ~functions ~validator_purpose environment
                assigned maybe_assigned body_next_id scrutinee cases
            with
            | Error error -> Error error
            | Ok (checked_cases, case_flows, next_id) ->
                let default_result =
                  match default_arm with
                  | None -> Ok None
                  | Some arm ->
                      (match
                         check_items resolver ~functions ~validator_purpose
                           environment String_set.empty assigned maybe_assigned
                           next_id arm.body.items
                       with
                       | Error error -> Error error
                       | Ok flow -> Ok (Some flow))
                in
                (match default_result with
                 | Error error -> Error error
                 | Ok default_flow ->
                     let flows =
                       case_flows
                       @ (match default_flow with None -> [] | Some flow -> [ flow ])
                     in
                     let continuing =
                       List.filter (fun flow -> flow.falls_through) flows
                     in
                     let assigned_paths =
                       (if default_flow = None then
                          [ keep_visible environment assigned ]
                        else [])
                       @ List.map
                           (fun flow -> keep_visible environment flow.assigned)
                           continuing
                     in
                     let maybe_paths =
                       (if default_flow = None then
                          [ keep_visible environment maybe_assigned ]
                        else [])
                       @ List.map
                           (fun flow ->
                             keep_visible environment flow.maybe_assigned)
                           continuing
                     in
                     let merged =
                       match assigned_paths with
                       | [] -> assigned
                       | first :: rest ->
                           List.fold_left String_set.inter first rest
                     in
                     let merged_maybe =
                       match maybe_paths with
                       | [] -> maybe_assigned
                       | first :: rest ->
                           List.fold_left String_set.union first rest
                     in
                     let falls_through =
                       default_flow = None
                       || List.exists (fun flow -> flow.falls_through) flows
                     in
                     let checked =
                       statement statement_id source.span
                         (Basic_core.Select
                            (scrutinee, checked_cases,
                             Option.map (fun flow -> flow.statements)
                               default_flow))
                     in
                     Ok
                       { statements = [ checked ]; environment; scope_keys;
                         assigned = merged;
                         maybe_assigned =
                           String_set.union maybe_assigned merged_maybe;
                         falls_through;
                         next_id =
                           (match default_flow with
                            | Some flow -> flow.next_id
                             | None -> next_id) })))
  | With_as (path, type_name, body) ->
      check_with_as resolver ~functions ~validator_purpose environment scope_keys
        assigned maybe_assigned next_id source path type_name body.items
  | Match_as (path, arms, default_arm) ->
      check_match_as resolver ~functions ~validator_purpose environment scope_keys
        assigned maybe_assigned next_id source path arms default_arm
and lookup_assigned_or_declared environment (name : Syntax_ast.identifier) =
  match String_map.find_opt (key name.spelling) environment with
  | None ->
      error_at name.span undefined_name
        (Printf.sprintf "undefined name %S" name.spelling)
  | Some binding -> Ok binding
and check_cases resolver
    ?(functions : function_environment = String_map.empty)
    ~(validator_purpose : Basic_core.purpose option) environment assigned
    maybe_assigned next_id scrutinee
    (cases : Syntax_ast.case_arm list) =
  (* DEF-I-05: CASE literals must be distinct — the evaluator picks the first
     matching arm (basic_eval), so a repeated literal makes every later arm
     with that value silently dead. Pattern literals here are Int, Bool, or
     an enum constructor (literal_expr); equal values compare equal. *)
  let same_literal (a : Basic_core.expr) (b : Basic_core.expr) =
    match a.Basic_core.node, b.Basic_core.node with
    | Basic_core.Int x, Basic_core.Int y -> Z.equal x y
    | Basic_core.Time x, Basic_core.Time y -> Z.equal x y
    | Basic_core.Bool x, Basic_core.Bool y -> Bool.equal x y
    | Basic_core.Enum_constructor x, Basic_core.Enum_constructor y ->
        String.equal (key x.Basic_core.enum_name) (key y.Basic_core.enum_name)
        && String.equal (key x.Basic_core.name) (key y.Basic_core.name)
    | _ -> false
  in
  let rec loop next_id seen checked reversed_flows = function
    | [] -> Ok (List.rev checked, List.rev reversed_flows, next_id)
    | (arm : Syntax_ast.case_arm) :: rest ->
        (match
           literal_expr resolver ~expected:scrutinee.typ arm.span arm.pattern
         with
         | Error error -> Error error
         | Ok pattern ->
             if not
                 (Basic_check_type.same_type pattern.typ scrutinee.typ)
             then
               error_at arm.span type_mismatch
                 (Printf.sprintf "CASE pattern type %s does not match %s"
                    (Basic_core.typ_name pattern.typ)
                    (Basic_core.typ_name scrutinee.typ))
             else if List.exists (same_literal pattern) seen then
               error_at arm.span duplicate_case_literal
                 "CASE literal repeats an earlier CASE arm; the repeated arm \
                  can never run (the first match wins)"
             else
               (match
                  check_items resolver ~functions ~validator_purpose
                    environment String_set.empty assigned maybe_assigned
                    next_id arm.body.items
                with
                | Error error -> Error error
                | Ok flow ->
                    let checked_case =
                      { Basic_core.pattern; body = flow.statements;
                        span = arm.span }
                    in
                    loop flow.next_id (pattern :: seen) (checked_case :: checked)
                      (flow :: reversed_flows) rest))
  in
  loop next_id [] [] [] cases
let source_validator (program : Syntax_ast.program) =
  match program.validators with
  | _ :: _ -> program.validators
  | [] ->
      [ { name = program.envelope.name; purpose = Some Spending;
          parameters = []; context = None; items = program.items;
          span = program.span; locked_header = false } ]
let check_validator resolver
    ?(functions : function_environment = String_map.empty)
    ~(function_reads : Basic_purpose_read.reads Basic_purpose_read.String_map.t)
    (validator : Syntax_ast.validator) =
  match purpose validator.purpose with
  | Error error -> Error error
  | Ok purpose ->
      (* Residual-closure 2026-10-05 stage R4 wave 1 lane A (ABA-35,
         citing SUB-PARAM-1): the CONTEXT validators cannot declare
         PARAMETER bindings refusal is lifted — a canonical purpose-line
         CONTEXT validator may declare the LEADING PARAMETER section whose
         values arrive from the deployment sidecar at compile time. The
         parser still refuses PARAMETER after the pre-lock CONTEXT-prefix
         header and inside the body, so any CONTEXT+PARAMETER validator
         that reaches here used the sanctioned spelling. The parameters
         enter the environment exactly like the factory-route parameters
         did (kind = Parameter, immutable), and the lowering binds them as
         the CPS program's LEADING entry binders, `ctx` remaining the
         final binder (SUB-PARAM-1 binder-order law). *)
      let rec parameters environment scope_keys assigned next_id reversed = function
        | [] -> Ok (environment, scope_keys, assigned, next_id, List.rev reversed)
        | (parameter : Syntax_ast.parameter) :: rest ->
            (match parse_type resolver parameter.type_name with
             | Error error -> Error error
             | Ok typ ->
                 (* The lowering names the CPS leading binder after the
                    source parameter, so a name in the fragment generators'
                    reserved space (`a4g_…` — binder_name,
                    residual_sc_fragment.ml) would risk capture with
                    machine-generated binders. Refuse it here, located at
                    the parameter name. *)
                 if
                   String.length parameter.name.spelling >= 4
                   && String.equal "a4g_"
                        (String.lowercase_ascii
                           (String.sub parameter.name.spelling 0 4))
                 then
                   error_at parameter.name.span parameter_reserved_name
                     (Printf.sprintf
                        "parameter name %S is reserved for generated \
                         script binders; rename the parameter"
                        parameter.name.spelling)
                 else
                 let binding =
                   { Basic_core.declared_name = parameter.name.spelling; typ;
                     kind = Basic_core.Parameter; span = parameter.span;
                     origin = Basic_core.Origin_dynamic }
                 in
                 (match
                    add_binding environment scope_keys assigned binding
                      parameter.name.span
                  with
                  | Error error -> Error error
                  | Ok (environment, assigned) ->
                      parameters environment
                        (String_set.add (key parameter.name.spelling) scope_keys)
                        (String_set.add (key parameter.name.spelling) assigned)
                        next_id (binding :: reversed) rest))
      in
      let context_env =
        match validator.context with
        | None -> String_map.empty
        | Some name ->
            String_map.add (key name.spelling)
              { Basic_core.declared_name = name.spelling;
                typ = Basic_core.ScriptContext; kind = Basic_core.Parameter;
                span = name.span; origin = Basic_core.Origin_dynamic }
              String_map.empty
      in
      let context_scope =
        match validator.context with
        | None -> String_set.empty
        | Some name -> String_set.add (key name.spelling) String_set.empty
      in
      let context_assigned = context_scope in
      (match
         parameters context_env context_scope context_assigned 0 []
           validator.parameters
       with
       | Error error -> Error error
       | Ok (environment, _scope_keys, assigned, next_id, parameters) ->
           (match
              check_items resolver ~functions ~validator_purpose:purpose
                environment (binding_keys environment) assigned assigned next_id
                validator.items
            with
            | Error error -> Error error
            | Ok flow ->
                if flow.falls_through then
                  error_at validator.span missing_terminal
                    (Printf.sprintf
                       "validator %S must terminate on every path"
                       validator.name.spelling)
                else
                  (* EP-ADABASIC M1: FUNCTION calls inherit the callee's
                     reads; enforce them against this validator. *)
                  (match
                     Basic_purpose_read.check_calls
                       ~validator_purpose:purpose ~reads:function_reads
                       flow.statements
                   with
                  | Some error -> Error error
                  | None -> (
                      (* EP-ADABASIC M2, LD-A2: bare Ctx.ValidityEnd reads
                         have no lowering; refuse them here, at span. *)
                      match
                        Basic_purpose_read.refuse_bare_validity_end
                          flow.statements
                      with
                      | Some error -> Error error
                      | None -> (
                      let checked_validator : Basic_core.validator =
                        { name = validator.name.spelling;
                          purpose;
                          parameters;
                          context =
                            Option.map
                              (fun (name : Syntax_ast.identifier) ->
                                name.spelling)
                              validator.context;
                          body = flow.statements;
                          span = validator.span }
                      in
                      Ok checked_validator)))))

let source_type_names (program : Syntax_ast.program) =
  List.fold_left
    (fun names (declaration : Syntax_ast.type_declaration) ->
      let name =
        match declaration.node with
        | Enum (name, _) | Record (name, _) | Constr (name, _, _)
        | List (name, _, _, _) -> name
      in
      String_set.add (key name.spelling) names)
    String_set.empty program.type_declarations

let source_validator_names validators =
  List.fold_left
    (fun names (validator : Syntax_ast.validator) ->
      String_set.add (key validator.name.spelling) names)
    String_set.empty validators
let check_function resolver (functions : function_environment)
    (declaration : Syntax_ast.function_declaration) =
  (* EP-ADABASIC M1: FUNCTION bodies carry no purpose; their reads are
     enforced at each call site against the calling validator. *)
  let gate = Basic_purpose_read.Lenient in
  let name_key = key declaration.name.spelling in
  match String_map.find_opt name_key functions with
  | None ->
      error_at declaration.name.span unknown_function
         (Printf.sprintf
            "missing collected signature for FUNCTION %S"
            declaration.name.spelling)
  | Some signature ->
      let rec parameters environment assigned = function
         | [] -> Ok (environment, assigned)
         | (parameter : Basic_core.function_parameter) :: rest ->
             let binding =
               { Basic_core.declared_name = parameter.declared_name;
                 typ = parameter.typ; kind = Basic_core.Parameter;
                 span = parameter.span; origin = Basic_core.Origin_dynamic }
             in
             (match
                add_binding environment String_set.empty assigned binding parameter.span
              with
             | Error error -> Error error
             | Ok (environment, _) ->
                 parameters environment
                   (String_set.add (key parameter.declared_name) assigned) rest)
      in
      (match parameters String_map.empty String_set.empty signature.parameters with
       | Error error -> Error error
       | Ok (environment, assigned) ->
            (* Lane 99 r18 (ADDENDUM 12(8)): a TxId RETURN is a txid slot
               entry route. A quoted literal either decodes (64 hex,
               origin (i)) or is the ABAS-E2317 refusal; a non-literal
               RETURN that resolves to known bytes of disallowed origin
               is likewise ABAS-E2317. *)
            let is_txid_return =
              Basic_check_type.same_type signature.return_type
                Basic_core.TxId
            in
            (match
               (match
                  ( is_txid_return,
                    txid_quoted_operand declaration.return_expression )
                with
                | true, Some hex ->
                    txid_literal_gate declaration.return_expression.span
                      hex
                | _ ->
                    check_expr resolver ~functions ~gate environment
                      assigned ~expected:signature.return_type
                      declaration.return_expression)
             with
             | Error error -> Error error
             | Ok body -> (
                 match
                   (if is_txid_return then
                      txid_slot_refusal environment functions body
                    else None)
                 with
                 | Some message ->
                     error_at declaration.return_expression.span
                       Basic_check_intrinsic.txid_slot_code message
                 | None ->
                     if not
                         (Basic_check_type.same_type signature.return_type
                            body.typ)
                     then
                       error_at declaration.return_expression.span
                         function_return_mismatch
                         (Printf.sprintf "FUNCTION %S returns %s, declared %s"
                            signature.name
                            (Basic_core.typ_name body.typ)
                            (Basic_core.typ_name signature.return_type))
                     else
                       Ok
                         { Basic_core.signature; body;
                           span = declaration.span })))

let check_functions resolver functions declarations =
  let rec loop reversed = function
    | [] -> Ok (List.rev reversed)
    | declaration :: rest ->
        (match check_function resolver functions declaration with
         | Error error -> Error error
         | Ok definition -> loop (definition :: reversed) rest)
  in
  loop [] declarations
let recursion_error (edge : Basic_function_graph.call_edge) =
  error_at edge.span recursive_function
    (Printf.sprintf "recursive FUNCTION call involving %S" edge.callee)

let reject_recursive_functions definitions =
  match Basic_function_graph.first_recursive_edge definitions with
  | None -> Ok ()
  | Some edge -> recursion_error edge
(* Residual-closure 2026-10-05 lane AD: the initialized datum-module DIM
   (the locked ABA-27 skeleton's decode) lowers through the WITH-DATUM
   shape, its record synthesized from the mined Family_datums set — see
   basic_datum_module. Programs without the form pass through unchanged. *)
let rec check_with_filename ?(filename : string option) ?(skip_single_validator_rule = false) program =
  check_with_filename_detailed ?filename ~skip_single_validator_rule program
  |> Result.map_error (fun detailed -> detailed.error)

and check_with_filename_detailed ?(filename : string option) ?(skip_single_validator_rule = false)
    ?(skip_route_admission = false) program =
  match Basic_datum_module.expand ?filename program with
  | Error error -> Error (detailed_of_error error)
  | Ok program ->
      check_expanded ~skip_single_validator_rule ~skip_route_admission program

and check_expanded ?(skip_single_validator_rule = false) ?(skip_route_admission = false) program =
  match Basic_type_check.resolve_declarations program.type_declarations with
  | Error error -> Error (detailed_of_error error)
  | Ok resolver ->
      let target =
        match program.target with
        | None -> Ok Basic_core.PlutusV3
        | Some target when
            String.lowercase_ascii target.spelling = "cardano.plutusv3"
            || String.lowercase_ascii target.spelling = "plutusv3" ->
            (* Route landing 2026-10-03 lane QR-A: the locked fixture spells
               the target undotted (`TARGET PlutusV3`); the pre-lock dotted
               spelling keeps meaning the same target. *)
            Ok Basic_core.PlutusV3
        | Some target ->
            error_at target.span unsupported_surface
              (Printf.sprintf "unsupported target %S" target.spelling)
            |> Result.map_error detailed_of_error
      in
      (match target with
       | Error error -> Error error
       | Ok target ->
           (* EP-ADABASIC M4: TARGET PlutusV3 imports the shipped
              primitive module. *)
           Basic_plutus_v3.require_target ();
           let validators = source_validator program in
           let type_names = source_type_names program in
           let validator_names = source_validator_names validators in
           let builtin_type_names =
             List.fold_left
               (fun names name -> String_set.add (key name) names)
               String_set.empty Basic_type_check.builtin_type_names
           in
           (match
              Basic_check_function.collect_function_signatures resolver
                ~envelope_name:program.envelope.name.spelling ~type_names
                ~validator_names ~builtin_type_names program.functions
            with
            | Error error -> Error (detailed_of_error error)
            | Ok (functions, _signatures) ->
                (match check_functions resolver functions program.functions with
                 | Error error -> Error (detailed_of_error error)
                 | Ok checked_functions ->
                     (match reject_recursive_functions checked_functions with
                      | Error error -> Error (detailed_of_error error)
                      | Ok () ->
           (* EP-ADABASIC M1: each FUNCTION's reads, enforced per call. *)
           let function_reads =
             Basic_purpose_read.function_reads checked_functions
           in
           let rec check_validators names reversed = function
             | [] -> Ok (List.rev reversed)
             | (validator : Syntax_ast.validator) :: rest ->
                 let validator_key = key validator.name.spelling in
                 if String_set.mem validator_key names then
                   error_at validator.name.span duplicate_binding
                     (Printf.sprintf "duplicate validator %S"
                        validator.name.spelling)
                   |> Result.map_error detailed_of_error
                 else
                   (match
                      check_validator resolver ~functions ~function_reads
                        validator
                    with
                    | Error error -> Error (detailed_of_error error)
                    | Ok checked ->
                        check_validators
                          (String_set.add validator_key names)
                          (checked :: reversed) rest)
           in
           (match check_validators String_set.empty [] validators with
            | Error error -> Error error
            | Ok validators ->
                let contract =
                  { Basic_core.name = program.envelope.name.spelling;
                    target;
                    type_declarations =
                      Basic_type_check.declarations resolver;
                    functions = checked_functions;
                    validators; span = program.span }
                in
                (* EP-ADABASIC M2, LD-A2 (lane 89 r3): the unlowered-shape
                   refusal runs here, once, on the assembled contract, in
                   validator order (first refusal wins). It needs the whole
                   contract because the only name-sensitive exemption — the
                   lane-50 factory-hint predicate — evaluates the overlay
                   envelope over every validator; per-validator evaluation
                   would see a partial contract. Single-validator programs
                   observe no change (same inputs, same refusal). *)
                let rec refuse_unlowered = function
                  | [] -> Ok contract
                  | validator :: rest -> (
                      match
                        Basic_purpose_read.refuse_unlowered
                          ~skip_single_validator_rule
                          ~contract_name:contract.Basic_core.name
                          ~contract ~validator
                          ~functions_bodies:contract.Basic_core.functions
                          ()
                      with
                      | Some (error, multi_notes) ->
                          Error { error; multi_notes }
                      | None -> refuse_unlowered rest)
                in
                if skip_route_admission then Ok contract
                else refuse_unlowered contract.Basic_core.validators)))))
let check ?(skip_single_validator_rule = false) program = check_with_filename ~skip_single_validator_rule program
let check_program = check
let check_source ~filename ?(skip_single_validator_rule = false) source =
  match Syntax_parser.parse ~filename source with
  | Error error -> Error error
  | Ok program -> check_with_filename ~skip_single_validator_rule ~filename program

(* Lane 99 r8 (class (iii)): the evaluation-semantics entry. Runs the same
   parse, type, flow and FUNCTION checks as [check_source], but not the
   LD-A2 route-admission post-pass ([refuse_unlowered]), so tests of LET /
   IF / IN / enum / arithmetic evaluation semantics keep driving the
   evaluator on the typed program without claiming public-check acceptance
   of an uncompilable shape. Never used by `adabasic check` or `compile`. *)
let typecheck_for_eval ?(filename : string option) program =
  check_with_filename_detailed ?filename ~skip_route_admission:true program
  |> Result.map_error (fun detailed -> detailed.error)

let check_source_for_eval ~filename source =
  match Syntax_parser.parse ~filename source with
  | Error error -> Error error
  | Ok program -> typecheck_for_eval ~filename program
