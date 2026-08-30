(** Canonical FC05 live claim/cancel teaching residual.

    The ordinary source is the authority for the retained checked plan and
    Array IR.  The CPS fragment below is a deliberately explicit teaching ABI:

    [ScriptContext = Constr [TxInfo; I redeemer_tag; ScriptInfo]], with TxInfo
    field 2 = bounded teaching outputs, field 7 = validity lower, and field 8
    = bounded [List Data] signatories.  Those positions are not local
    folklore: they are [Cabol_common.Plutus_v3.TxInfo]'s own indices
    ([outputs], [valid_range], [signatories]), the same constants
    [Cabol_common.Ledger_v3] stamps on its TxInfo description and the backend
    fragment walks use.  Direct [B] values stand for payment-key credentials.
    This is not a ledger-complete codec.

    Datum ABI: the source reads [datum.beneficiary], [datum.custodian],
    [datum.amount] and [datum.deadline], so the locked output's datum is the
    four-field teaching product [Constr 0 [B beneficiary; B custodian; I
    amount; I deadline]] (field indices 0-3).  The residual reads those
    fields from the datum exactly as the source does -- Claim uses
    beneficiary/amount/deadline; Cancel uses custodian.  One shared
    Spending-datum envelope validates the Constr 0 / arity-4 shape once
    and encloses redeemer dispatch; field element decoding stays
    branch-local.  None of the policy operands is baked from the
    CLI specialization.  The optional specialization remains for
    probe/compatibility only: changing it must not change the emitted UPLC.
    Compile still probes Claim and Cancel against contexts whose datums carry
    the stated specialization. *)

module S = Syntax
module T = Typed
module I = Array_ir
module F = Cabol_backend.Residual_sc_fragment
module C = Cabol_cps.Cps_ast
module Cps_builder = Cabol_backend.Cps_builder

let output_source = "tx.outputs length"
let signer_source = "tx.signatories length"

type specialization = {
  beneficiary : Cabol_kernel.Types.Pub_key_hash.t;
  custodian : Cabol_kernel.Types.Pub_key_hash.t;
  minimum : Z.t;
  deadline : Z.t;
}

type error = T.error

type plan = {
  path : string;
  source : string;
  output_guard_id : string;
  signer_guard_id : string;
  output_maximum : Z.t option;
  signer_maximum : Z.t option;
  action_tags : (string * int) list;
  specialization : specialization;
  checked : Fc05.checked_plan;
  array_plan : I.plan;
}

type compiled = {
  plan : plan;
  cps_program : C.program;
  input : Cabol_backend.Backend_input.t;
  artifact : Cabol_backend.Backend_artifacts.t;
}

let point =
  { S.start_pos = { line = 1; column = 1 };
    end_pos = { line = 1; column = 1 } }

let error code span message = Error { T.code = code; span; message }

let string_of_error (value : error) =
  Printf.sprintf "%s %s: %s" value.T.code
    (S.string_of_span value.T.span) value.T.message

let program_span checked = Fc05.source_span checked

let normalized checked = I.checked_program (Fc05.plan checked)

let validate_bound ~span ~label value =
  (* Author-declared output/signer bounds are language. The teaching
     ceiling of 8 is not a refuse: only a negative bound, or a value
     outside the host [int] domain used by the residual fragment, is
     illegal here. *)
  if Z.sign value < 0 then
    error "KARD-E2450" span
      (Printf.sprintf "%s must be non-negative, got %s"
         label (Z.to_string value))
  else if not (Z.fits_int value) then
    error "KARD-E2451" span
      (Printf.sprintf "%s is outside the host integer domain" label)
  else Ok ()

let validate_residual_integer ~span ~label value =
  if not (Z.fits_int value) then
    error "KARD-E2451" span
      (Printf.sprintf "%s is outside the host integer domain" label)
  else Ok ()

let validate_specialization ~span (value : specialization) =
  if Z.sign value.minimum < 0 then
    error "KARD-E2452" span "FC05 specialization minimum must be non-negative"
  else if String.equal (Cabol_kernel.Types.Pub_key_hash.to_string value.beneficiary) ""
       || String.equal (Cabol_kernel.Types.Pub_key_hash.to_string value.custodian) "" then
    error "KARD-E2452" span "FC05 specialization credentials must not be empty"
  else
    match validate_residual_integer ~span ~label:"specialization minimum" value.minimum,
          validate_residual_integer ~span ~label:"specialization deadline" value.deadline with
    | Ok (), Ok () -> Ok ()
    | Error value, _ | _, Error value -> Error value

let binding name checked =
  let rec loop = function
    | [] -> None
    | T.Checked_binding value :: _
      when value.source_binding.S.node.S.name.S.node = name -> Some value
    | _ :: rest -> loop rest
  in
  loop checked

let checked_expr_type name checked =
  match binding name checked with
  | Some value -> Some value.T.value.T.typ
  | None -> None

let bound_matches ~guard_id ~source ?maximum = function
  | T.Unbounded -> Option.is_none maximum
  | T.Dynamic actual ->
      String.equal actual.guard_id guard_id
      && String.equal actual.source source
      && (match maximum with
          | None -> false
          | Some requested -> Z.equal actual.maximum requested)
  | T.Static _ -> false

let shape_of_type = function
  | T.Option_array (_, shape) | T.Shaped_array (_, shape) -> Some shape
  | T.Array (_, axis) -> Some { T.axis; bound = T.Unbounded }
  | _ -> None

let action_binding name checked =
  match binding name checked with
  | Some value -> Some value
  | None -> None

let extract_action_literal ~span ~name ~expected ~tag checked =
  match action_binding name checked with
  | None ->
      error "KARD-E2458" span
        (Printf.sprintf "FC05 action binding `%s` is missing" name)
  | Some binding ->
      (match binding.T.value.T.form with
       | T.Checked_equality (left, right) ->
           let projection_ok =
             left.T.typ = T.Scalar T.String
             && left.T.form = T.Checked_projection
             && (match left.T.source.S.node with
                 | S.Projection [ "redeemer"; "action" ] -> true
                 | _ -> false)
           in
           (match right.T.source.S.node, right.T.form with
            | S.String_literal source_literal, T.Checked_string_literal checked_literal
              when projection_ok && String.equal source_literal checked_literal
                   && String.equal source_literal expected ->
                Ok (source_literal, tag)
            | _ ->
                error "KARD-E2458" binding.source_binding.S.span
                  (Printf.sprintf
                     "FC05 `%s` must compare redeemer.action with the canonical literal %S"
                     name expected))
       | _ ->
           error "KARD-E2458" binding.source_binding.S.span
             (Printf.sprintf "FC05 `%s` is not the canonical action equality" name))

let extract_action_tags checked =
  let span =
    match checked with
    | T.Checked_binding binding :: _ -> binding.source_binding.S.span
    | T.Checked_require require :: _ -> require.source_require.S.span
    | T.Checked_require_always_accept message :: _ -> message.S.span
    | [] -> point
  in
  match extract_action_literal ~span ~name:"claim_action" ~expected:"CLAIM"
          ~tag:1 checked,
        extract_action_literal ~span ~name:"cancel_action" ~expected:"CANCEL"
          ~tag:2 checked with
  | Ok claim, Ok cancel when claim <> cancel -> Ok [ claim; cancel ]
  | Ok _, Ok _ ->
      error "KARD-E2458" span
        "FC05 action literals must be distinct and occupy canonical positions"
  | Error value, _ | _, Error value -> Error value

let validate_guard_shapes (value : plan) =
  let span = program_span value.checked in
  let checked = normalized value.checked in
  let output_ok =
    match checked_expr_type "credentials" checked,
          checked_expr_type "selected" checked with
    | Some (T.Option_array (T.Payment_key_hash, credentials_shape)),
      Some (T.Shaped_array (T.Value, selected_shape)) ->
        credentials_shape = selected_shape
        && credentials_shape.T.axis = T.Output
        && bound_matches ~guard_id:value.output_guard_id ~source:output_source
             ?maximum:value.output_maximum credentials_shape.T.bound
    | _ -> false
  in
  let signer_shape name =
    match binding name checked with
    | Some value ->
        (match value.T.value.T.form with
         | T.Checked_membership (_, right) -> shape_of_type right.T.typ
         | _ -> None)
    | None -> None
  in
  let signer_ok name =
    match signer_shape name with
    | Some { T.axis = T.Signer; bound } ->
        bound_matches ~guard_id:value.signer_guard_id ~source:signer_source
          ?maximum:value.signer_maximum bound
    | _ -> false
  in
  if not output_ok then
    error "KARD-E2453" span
      "FC05 live output guard is not the exact checked dynamic output guard"
  else if not (signer_ok "beneficiary_signed") then
    error "KARD-E2453" span
      "FC05 live beneficiary signer guard is not the exact checked dynamic guard"
  else if not (signer_ok "custodian_signed") then
    error "KARD-E2453" span
      "FC05 live custodian signer guard is not the exact checked dynamic guard"
  else Ok ()

let operation_equal left right =
  let rec equal left right =
    I.typ left = I.typ right
    && I.span left = I.span right
    && match I.node left, I.node right with
       | I.Constant left, I.Constant right -> left = right
       | I.Projection left, I.Projection right -> left = right
       | I.Reference left, I.Reference right -> left = right
       | I.Let (left_name, left_body), I.Let (right_name, right_body) ->
           String.equal left_name right_name && equal left_body right_body
       | I.Membership_each (left_a, left_b), I.Membership_each (right_a, right_b)
       | I.Equality_each (left_a, left_b), I.Equality_each (right_a, right_b)
       | I.Equality (left_a, left_b), I.Equality (right_a, right_b)
       | I.Mask_where (left_a, left_b), I.Mask_where (right_a, right_b)
       | I.Greater_equal (left_a, left_b), I.Greater_equal (right_a, right_b)
       | I.Boolean_and (left_a, left_b), I.Boolean_and (right_a, right_b)
       | I.Boolean_or (left_a, left_b), I.Boolean_or (right_a, right_b) ->
           equal left_a right_a && equal left_b right_b
       | I.Credential_each left, I.Credential_each right
       | I.Lovelace_of left, I.Lovelace_of right
       | I.Bool_to_int_each left, I.Bool_to_int_each right
       | I.Sum left, I.Sum right -> equal left right
       | I.Require (left_message, left_predicate),
         I.Require (right_message, right_predicate) ->
           String.equal left_message right_message
           && equal left_predicate right_predicate
       | _ -> false
  in
  equal left right

let compare_operations left right =
  let rec loop left right =
    match left, right with
    | [], [] -> Ok ()
    | supplied :: _, [] ->
        error "KARD-E2454" (I.span supplied)
          "FC05 retained Array-IR plan has an extra operation"
    | [], rebuilt :: _ ->
        error "KARD-E2454" (I.span rebuilt)
          "FC05 retained Array-IR plan is missing an operation"
    | supplied :: supplied_rest, rebuilt :: rebuilt_rest ->
        if operation_equal supplied rebuilt then loop supplied_rest rebuilt_rest
        else
          error "KARD-E2454" (I.span supplied)
            "FC05 retained Array-IR operation differs from rebuilt canonical operation"
  in
  loop left right

let compare_plans (value : plan) rebuilt =
  let checked_same = normalized value.checked = I.checked_program rebuilt in
  if not checked_same then
    error "KARD-E2454" (program_span value.checked)
      "FC05 retained checked source association differs from rebuilt canonical plan"
  else
    match compare_operations (I.operations value.array_plan)
            (I.operations rebuilt) with
    | Error value -> Error value
    | Ok () when operation_equal (I.root value.array_plan) (I.root rebuilt) -> Ok ()
    | Ok () ->
        error "KARD-E2454" (I.span (I.root value.array_plan))
          "FC05 retained Array-IR root differs from rebuilt canonical root"

let validate_plan_shape (value : plan) =
  let checked = normalized value.checked in
  match Fc05.validate_plan value.array_plan with
  | Error value -> Error value
  | Ok () ->
      (match Fc05.lower checked with
       | Error value -> Error value
       | Ok rebuilt ->
           (match Fc05.validate_plan rebuilt with
            | Error value -> Error value
            | Ok () ->
                (match compare_plans value rebuilt with
                 | Error value -> Error value
                 | Ok () ->
                     (match extract_action_tags checked with
                      | Error value -> Error value
                      | Ok extracted when extracted = value.action_tags ->
                          (match validate_guard_shapes value with
                           | Ok () -> Ok extracted
                           | Error value -> Error value)
                      | Ok _ ->
                          error "KARD-E2458" (program_span value.checked)
                            "FC05 retained action-tag association differs from checked source"))))

let lower_source ~path ~output_guard_id ~signer_guard_id ?output_maximum
    ?signer_maximum ~specialization source =
  match S.parse source with
  | Error parse -> error "KARD-E2000" parse.span parse.message
  | Ok syntax ->
      let span =
        match syntax with
        | [] -> point
        | first :: rest ->
            List.fold_left
              (fun (acc : S.span) (statement : S.statement S.located) ->
                { S.start_pos = acc.start_pos; end_pos = statement.span.end_pos })
              first.span rest
      in
      (match
         (match output_maximum with
          | None -> Ok ()
          | Some value -> validate_bound ~span ~label:"output guard maximum" value),
         (match signer_maximum with
          | None -> Ok ()
          | Some value -> validate_bound ~span ~label:"signer guard maximum" value),
         validate_specialization ~span specialization with
       | Ok (), Ok (), Ok () ->
           (match Fc05.lower_source ~output_guard_id ~signer_guard_id
                    ~output_source ~signer_source ?output_maximum ?signer_maximum source with
            | Error value -> Error value
            | Ok checked ->
                (match extract_action_tags (normalized checked) with
                 | Error value -> Error value
                 | Ok action_tags ->
                     let value =
                       { path; source; output_guard_id; signer_guard_id; output_maximum;
                         signer_maximum; action_tags; specialization; checked;
                         array_plan = Fc05.plan checked }
                     in
                     (match validate_plan_shape value with
                      | Ok _ -> Ok value
                      | Error value -> Error value)))
       | Error value, _, _ | _, Error value, _ | _, _, Error value -> Error value)

let array_plan value = value.array_plan
let checked_program value = Fc05.checked value.checked
let specialization value = value.specialization
let action_tags value = value.action_tags
let source value = value.source
let path value = value.path
let output_guard_id value = value.output_guard_id
let signer_guard_id value = value.signer_guard_id
let output_maximum value = value.output_maximum
let signer_maximum value = value.signer_maximum
let plan value = value.plan
let cps_program value = value.cps_program
let input value = value.input
let artifact value = value.artifact

let full_loc ~path (span : S.span) =
  { Cabol_common.Ast.filename = path;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    col_start = span.start_pos.column - 1;
    col_end = span.end_pos.column - 1 }

let site ~path name span : F.site =
  { F.stable_name = name; loc = full_loc ~path span }

let operation_list value =
  match I.operations value.array_plan with
  | [ credentials; matches; selected; paid; paid_lovelace;
      beneficiary_signed; custodian_signed; paid_enough; unlocked; claim_ok;
      claim_action; cancel_action; claim_selected; cancel_selected; authorized;
      terminal ] ->
      Ok (credentials, matches, selected, paid, paid_lovelace,
          beneficiary_signed, custodian_signed, paid_enough, unlocked, claim_ok,
          claim_action, cancel_action, claim_selected, cancel_selected,
          authorized, terminal)
  | first :: _ ->
      error "KARD-E2454" (I.span first)
        "FC05 live requires exactly the canonical sixteen Array-IR operations"
  | [] -> error "KARD-E2454" (program_span value.checked)
      "FC05 live Array-IR plan is empty"

let fused_span first last =
  let first_span = I.span first and last_span = I.span last in
  let start_pos =
    if first_span.start_pos.line < last_span.start_pos.line
       || (first_span.start_pos.line = last_span.start_pos.line
           && first_span.start_pos.column <= last_span.start_pos.column)
    then first_span.start_pos else last_span.start_pos
  in
  let end_pos =
    if first_span.end_pos.line > last_span.end_pos.line
       || (first_span.end_pos.line = last_span.end_pos.line
           && first_span.end_pos.column >= last_span.end_pos.column)
    then first_span.end_pos else last_span.end_pos
  in
  { S.start_pos; end_pos }

let fused_spans first rest =
  List.fold_left
    (fun span operation ->
      let operation_span = I.span operation in
      let start_pos =
        if span.S.start_pos.line < operation_span.start_pos.line
           || (span.start_pos.line = operation_span.start_pos.line
               && span.start_pos.column <= operation_span.start_pos.column)
        then span.start_pos else operation_span.start_pos
      in
      let end_pos =
        if span.end_pos.line > operation_span.end_pos.line
           || (span.end_pos.line = operation_span.end_pos.line
               && span.end_pos.column >= operation_span.end_pos.column)
        then span.end_pos else operation_span.end_pos
      in
      { S.start_pos; end_pos })
    (I.span first) rest

let require_message value =
  let rec loop = function
    | [] -> "vault action unauthorized"
    | T.Checked_require require :: _ -> require.source_require.S.node.S.message.S.node
    | _ :: rest -> loop rest
  in
  loop (Fc05.checked value.checked)

let fragment_failure value fragment_error =
  error "KARD-E2455" (program_span value.checked)
    (Printf.sprintf "FC05 live residual fragment: %s: %s"
       (F.error_code fragment_error) (F.error_message fragment_error))

let dispatch_tags ~span = function
  | [ ("CLAIM", first_tag); ("CANCEL", second_tag) ]
    when first_tag <> second_tag -> Ok (first_tag, second_tag)
  | _ ->
      error "KARD-E2458" span
        "FC05 revalidated action tags are not the canonical CLAIM/CANCEL association"

let signer_overflow_reject = "tx.signatories length exceeds the checked bound"

(* Host [int] for an already-checked optional signer maximum. [validate_bound]
   enforces non-negativity and [Z.fits_int] at lower; re-check before [Z.to_int]. *)
let host_signer_maximum value =
  match value.signer_maximum with
  | None -> Ok None
  | Some maximum when Z.fits_int maximum -> Ok (Some (Z.to_int maximum))
  | Some _ ->
      error "KARD-E2451" (program_span value.checked)
        "signer guard maximum is outside the host integer domain"

let present_signer value ~context ~signer_maximum_host ~pkh_var
    ~membership_site ~overflow_site ~success =
  match signer_maximum_host with
  | None ->
      F.signer_present_bound_in_context ~context ~pkh_var
        ~site:membership_site ~reject:(require_message value) ~success ()
  | Some max_signatories ->
      F.signer_present_bound_in_context ~max_signatories
        ~overflow_site ~overflow_reject:signer_overflow_reject ~context
        ~pkh_var ~site:membership_site ~reject:(require_message value)
        ~success ()

let build_fragment value =
  match validate_plan_shape value with
  | Error value -> Error value
  | Ok action_tags ->
      (match host_signer_maximum value with
       | Error value -> Error value
       | Ok signer_maximum_host ->
      (match operation_list value with
       | Error value -> Error value
       | Ok (credentials, matches, selected, paid, paid_lovelace,
            beneficiary_signed, custodian_signed, paid_enough, unlocked, _claim_ok,
            claim_action, cancel_action, claim_selected, _cancel_selected,
            authorized, terminal) ->
           let output_projection =
             fused_spans credentials [ matches; selected; paid; paid_lovelace ]
           in
           let paid_sum = fused_span paid paid_lovelace in
           let dispatch =
             fused_spans claim_selected [ _cancel_selected; authorized ]
           in
           let path = value.path in
           (* One shared Constr 0 / arity-4 envelope validates ScriptInfo /
              Maybe / datum once; field element decoding stays branch-local. *)
           let datum_scope_site =
             site ~path "datum"
               (fused_spans beneficiary_signed
                  [ custodian_signed; paid_enough; unlocked ])
           in
           let datum_beneficiary_site =
             site ~path "beneficiary_signed-datum" (I.span beneficiary_signed)
           in
           let datum_custodian_site =
             site ~path "custodian_signed-datum" (I.span custodian_signed)
           in
           let datum_amount_site =
             site ~path "paid_enough-datum" (I.span paid_enough)
           in
           let datum_deadline_site =
             site ~path "unlocked-datum" (I.span unlocked)
           in
           (match dispatch_tags ~span:(program_span value.checked) action_tags with
            | Error value -> Error value
            | Ok (first_tag, second_tag) ->
             (match F.scope "karda-fc05-live" with
            | Error fragment_error -> fragment_failure value fragment_error
            | Ok scope ->
                let success_site name operation =
                  site ~path name (I.span operation)
                in
                let redeemer_projection =
                  site ~path "redeemer-projection-fused"
                    (fused_span claim_action cancel_action)
                in
                (* One owned outer decode; one exact datum scope enclosing
                   dispatch. Claim projects 0/2/3; Cancel projects 1.
                   Specialization values never enter the residual. *)
                let fragment_result =
                  F.with_decoded_context ~purpose:F.Guard_spending ~scope
                    ~context_var:"ctx"
                    ~decoder_use_site:redeemer_projection
                    ~stable_projection_site:(Some redeemer_projection)
                    ~reject:(require_message value)
                    ~body:(fun context ->
                      F.with_spending_datum_in_context ~context
                        ~constr_tag:0 ~constr_arity:4 ~site:datum_scope_site
                        ~reject:(require_message value)
                        ~body:(fun datum ->
                (match F.unit_success ~scope
                         ~site:(success_site "claim-finish" terminal) with
                 | Error fragment_error -> Error fragment_error
                 | Ok claim_finish ->
                     (match
                        F.with_datum_field_in_decoded ~datum ~index:0
                          ~element:F.Datum_bytes
                          ~site:datum_beneficiary_site
                          ~reject:(require_message value)
                          ~body:(fun beneficiary_var ->
                            F.with_datum_field_in_decoded ~datum ~index:2
                              ~element:F.Datum_int
                              ~site:datum_amount_site
                              ~reject:(require_message value)
                              ~body:(fun minimum_var ->
                                F.with_datum_field_in_decoded ~datum
                                  ~index:3 ~element:F.Datum_int
                                  ~site:datum_deadline_site
                                  ~reject:(require_message value)
                                  ~body:(fun deadline_var ->
                                    match
                                      F.validity_starts_at_or_after_bound_in_context
                                        ~context ~deadline_var
                                        ~site:
                                          (success_site "unlocked" unlocked)
                                        ~reject:(require_message value)
                                        ~success:claim_finish
                                    with
                                    | Error fragment_error ->
                                        Error fragment_error
                                    | Ok claim_after_validity ->
                                        (match
                                           present_signer value ~context
                                             ~signer_maximum_host
                                             ~pkh_var:beneficiary_var
                                             ~membership_site:
                                               (site ~path
                                                  "beneficiary_signed"
                                                  (I.span beneficiary_signed))
                                             ~overflow_site:
                                               (site ~path
                                                  "beneficiary-signer-overflow"
                                                  (I.span beneficiary_signed))
                                             ~success:claim_after_validity
                                         with
                                         | Error fragment_error ->
                                             Error fragment_error
                                         | Ok claim_after_signed ->
                                             F.bounded_value_paid_to_at_least_bound_in_context
                                               ~context ~beneficiary_var
                                               ~minimum_var
                                               ?max_outputs:
                                                 (Option.map Z.to_int
                                                    value.output_maximum)
                                               ~loop_site:
                                                 (site ~path
                                                    "claim-output-loop"
                                                    (I.span selected))
                                               ~projection_site:
                                                 (site ~path
                                                    "claim-output-projection-fused"
                                                    output_projection)
                                               ~filter_site:
                                                 (site ~path "matches"
                                                    (I.span matches))
                                               ~sum_site:
                                                 (site ~path "paid-sum-fused"
                                                    paid_sum)
                                               ~threshold_site:
                                                 (site ~path "paid_enough"
                                                    (I.span paid_enough))
                                               ~overflow_site:
                                                 (site ~path
                                                    "claim-output-overflow"
                                                    output_projection)
                                               ~reject:
                                                 (require_message value)
                                               ~overflow_reject:
                                                 "tx.outputs length exceeds the checked bound"
                                               ~success:claim_after_signed))))
                      with
                      | Error fragment_error -> Error fragment_error
                      | Ok claim_branch ->
                          (match F.unit_success ~scope
                                   ~site:
                                     (success_site "cancel-finish"
                                        _cancel_selected) with
                           | Error fragment_error -> Error fragment_error
                           | Ok cancel_finish ->
                               (match
                                  F.with_datum_field_in_decoded ~datum
                                    ~index:1 ~element:F.Datum_bytes
                                    ~site:datum_custodian_site
                                    ~reject:(require_message value)
                                    ~body:(fun custodian_var ->
                                      present_signer value ~context
                                        ~signer_maximum_host
                                        ~pkh_var:custodian_var
                                        ~membership_site:
                                          (site ~path "custodian_signed"
                                             (I.span custodian_signed))
                                        ~overflow_site:
                                          (site ~path
                                             "custodian-signer-overflow"
                                             (I.span custodian_signed))
                                        ~success:cancel_finish)
                                with
                                | Error fragment_error -> Error fragment_error
                                | Ok cancel_branch ->
                                    (match F.dispatch_redeemer_int_in_context
                                             ~context
                                             ~first_tag
                                             ~first_branch_site:
                                               (site ~path
                                                  "claim-action-branch"
                                                  (I.span claim_action))
                                             ~first_branch:claim_branch
                                             ~second_tag
                                             ~second_branch_site:
                                               (site ~path
                                                  "cancel-action-branch"
                                                  (I.span cancel_action))
                                             ~second_branch:cancel_branch
                                             ~dispatch_site:
                                               (site ~path "dispatch-fused"
                                                  dispatch)
                                             ~reject:(require_message value) with
                                     | Error fragment_error ->
                                         Error fragment_error
                                     | Ok fragment -> Ok fragment)))))))
                in
                (match fragment_result with
                 | Error fragment_error -> fragment_failure value fragment_error
                 | Ok fragment -> Ok fragment)))))

let source_map value fragment =
  match F.to_source_map_locs ~output_file:(value.path ^ ".uplc") fragment with
  | Ok locations -> Ok locations
  | Error fragment_error -> fragment_failure value fragment_error

(* Teaching probe contexts built from the plan's stated specialization. The
   CLAIM probe pays the stated beneficiary exactly the stated minimum at the
   stated validity with the beneficiary signing; the CANCEL probe selects the
   cancel branch with the stated custodian signing. The specialization is
   written into the probe datum (not into the artifact); if the artifact
   rejects either probe, the compile refuses. *)
let probe_contexts (value : plan) :
  string * Cabol_uplc.Uplc_ast.data * Cabol_uplc.Uplc_ast.data =
  let open Cabol_uplc.Uplc_ast in
  let open Cabol_kernel.Sc_fixture in
  let empty = DataList [] in
  let beneficiary =
    Cabol_kernel.Types.Pub_key_hash.to_string value.specialization.beneficiary
  in
  let custodian =
    Cabol_kernel.Types.Pub_key_hash.to_string value.specialization.custodian
  in
  let minimum = Z.to_int value.specialization.minimum in
  let deadline = Z.to_int value.specialization.deadline in
  let claim_tag = function
    | (_, tag) :: _ -> tag
    | [] -> 1
  in
  let cancel_tag = function
    | _ :: (_, tag) :: _ -> tag
    | [ (_, tag) ] -> tag
    | [] -> 2
  in
  let datum =
    Constr
      (Z.zero,
       [ B (Bytes.of_string beneficiary); B (Bytes.of_string custodian);
         I (Z.of_int minimum); I (Z.of_int deadline) ])
  in
  let context ~action ~outputs ~signers ~validity_lower =
    let txinfo =
      Constr
        (Z.zero,
         [ empty; empty; DataList outputs; I Z.zero; empty; empty; empty;
           data_teaching_valid_range ~lower:validity_lower ();
           DataList signers;
           empty; empty; empty; empty; empty; empty; empty ])
    in
    let script_info =
      (* Spending with a Just datum, matching the owned Spending-datum scope. *)
      Constr
        (Z.one,
         [ Constr (Z.zero, [ B (Bytes.of_string "karda-fc05-live-probe");
                             I Z.zero ]);
           Constr (Z.zero, [ datum ]) ])
    in
    Constr (Z.zero, [ txinfo; I (Z.of_int action); script_info ])
  in
  let claim =
    context ~action:(claim_tag value.action_tags)
      ~outputs:[ data_teaching_txout ~address:beneficiary ~lovelace:minimum () ]
      ~signers:[ B (Bytes.of_string beneficiary) ]
      ~validity_lower:deadline
  in
  let cancel =
    context ~action:(cancel_tag value.action_tags)
      ~outputs:[] ~signers:[ B (Bytes.of_string custodian) ]
      ~validity_lower:0
  in
  ("claim", claim, cancel)

let probe_context (value : plan) : Cabol_uplc.Uplc_ast.data =
  let (_, claim, _) = probe_contexts value in
  claim

let cancel_probe_context (value : plan) : Cabol_uplc.Uplc_ast.data =
  let (_, _, cancel) = probe_contexts value in
  cancel

(* Refuse an artifact that does not accept the claim AND cancel probe
   contexts built from its stated specialization (written into the probe
   datum). Specialization does not enter the residual; this only checks the
   probes are self-consistent with datum-bound policy, or nothing is
   shipped. *)
let cross_validate_specialization value artifact =
  let _, claim, cancel = probe_contexts value in
  let outcome label data =
    Cabol_backend.Eval_reference.evaluate_validator_with_data artifact data
    |> fun outcome -> (label, outcome)
  in
  match List.find_map
          (fun (label, outcome) ->
             if Cabol_backend.Eval_reference.is_unit_success outcome then None
             else Some (label, outcome))
          [ outcome "claim" claim; outcome "cancel" cancel ]
  with
  | None -> Ok ()
  | Some (branch, outcome) ->
      error "KARD-E2459" (program_span value.checked)
        (Printf.sprintf
           "the compile-time specialization (beneficiary, custodian, minimum, \
            deadline) does not satisfy the compiled FC05 program: the probe \
            %s context built from those values evaluates to %s, so the \
            artifact would reject every context it was configured for"
           branch
           (Cabol_backend.Eval_reference.string_of_outcome outcome))



let compile value =
  (* This is intentionally the final validation boundary before fragment
     construction.  [Fc05.validate_plan] structurally compares every retained
     operation against a fresh lowering; [Fc05.lower] is independently
     validated here as the rebuild check. *)
  match build_fragment value with
  | Error value -> Error value
  | Ok fragment ->
      let cps_program =
        Cps_builder.program ~name:"karda-fc05-live" ~params:[ "ctx" ]
          ~body:(F.term fragment) ()
      in
      (match source_map value fragment with
       | Error value -> Error value
       | Ok source_map_locs ->
           let input =
             { Cabol_backend.Backend_input.program = cps_program;
               source_files = [ { path = value.path; content = Some value.source } ];
               field_strategy = Cabol_backend.Backend_input.No_fields;
               language_id = "karda";
               language_version = "0.0.0";
               purpose = Some Cabol_kernel.Script_context.Spending;
               source_map_locs = Some source_map_locs }
           in
           let config = Cabol_backend.Backend_config.default () in
           let config =
             { config with
               language_id = "karda";
               language_version = "0.0.0";
               compiler_version = "karda-fc05-live";
               deterministic_seed = "karda-fc05-live";
               residual_mode = Some Cabol_backend.Backend_artifacts.Residual;
               emit_source_map = true }
           in
           let outcome = Cabol_backend.Compile.compile_from_cps config input in
           match outcome.artifacts with
           | None ->
               let diagnostics =
                 String.concat "; "
                   (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics)
               in
               error "KARD-E2456" (program_span value.checked)
                 (if diagnostics = "" then
                    "FC05 live backend produced no artifact"
                  else diagnostics)
           | Some artifact ->
               (match cross_validate_specialization value artifact with
                | Error value -> Error value
                | Ok () ->
                    (match artifact.residual_mode with
                     | Some Cabol_backend.Backend_artifacts.Residual ->
                         Ok { plan = value; cps_program; input; artifact }
                     | Some mode ->
                         error "KARD-E2457" (program_span value.checked)
                           (Printf.sprintf "FC05 live backend produced unexpected mode %s"
                              (Cabol_backend.Backend_artifacts.string_of_residual_mode mode))
                     | None ->
                         error "KARD-E2457" (program_span value.checked)
                           "FC05 live backend produced no residual mode")))

let evaluate value data =
  Cabol_backend.Eval_reference.evaluate_validator_with_data value.artifact data
