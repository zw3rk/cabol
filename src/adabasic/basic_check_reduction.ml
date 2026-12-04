open Syntax
open Syntax_ast

module String_map = Basic_check_function.String_map
module String_set = Basic_check_function.String_set

type environment = Basic_core.binding String_map.t
type function_environment = Basic_core.function_signature String_map.t

type check_expr =
  environment -> String_set.t -> Syntax_ast.expr ->
  (Basic_core.expr, Syntax.error) result

type result = {
  statement : Basic_core.statement;
  assigned : String_set.t;
  next_id : int;
}

let key name = String.lowercase_ascii name
let error_at span code message = Error { code; message; span }

let binding_equal (left : Basic_core.binding) (right : Basic_core.binding) =
  String.equal (key left.declared_name) (key right.declared_name)
  && left.typ = right.typ
  && left.kind = right.kind
  && left.span = right.span

let unsupported span message =
  error_at span "ABAS-A4G-UNSUPPORTED-BODY" message

let accumulator_of_name environment assigned
    (name : Syntax_ast.identifier) =
  match String_map.find_opt (key name.spelling) environment with
  | None ->
      error_at name.span "ABAS-E2204"
        (Printf.sprintf "undefined accumulator %S" name.spelling)
  | Some (binding : Basic_core.binding) when binding.kind <> Basic_core.Dim ->
      error_at name.span "ABAS-A4G-ACCUMULATOR-KIND"
        "live reduction accumulator must be a DIM binding"
  | Some (binding : Basic_core.binding) when binding.typ <> Basic_core.Lovelace ->
      error_at name.span "ABAS-A4G-ACCUMULATOR-TYPE"
        "live reduction accumulator must have type Lovelace"
  | Some (_ : Basic_core.binding)
    when String_set.mem (key name.spelling) assigned ->
      error_at name.span "ABAS-A4G-ACCUMULATOR-ASSIGNED"
        "live reduction accumulator must be definitely unassigned"
  | Some (binding : Basic_core.binding) -> Ok binding

let check_sum ~check_expr ~environment ~assigned
    ~(output_binding : Basic_core.binding)
    (if_span : Syntax.span) sum_statement =
  match sum_statement with
  | { node = Sum_into (contribution_source, accumulator_name);
      span = sum_span;
      _ } ->
      (match accumulator_of_name environment assigned accumulator_name with
       | Error error -> Error error
       | Ok accumulator ->
           (match contribution_source.node with
            | Field_projection (receiver, field)
              when String.equal (key field.spelling) "lovelace" ->
                (match receiver.node with
                 | Identifier identifier
                   when String.equal (key identifier.spelling)
                          (key output_binding.Basic_core.declared_name) ->
                     (match
                        check_expr environment assigned contribution_source
                      with
                      | Error error -> Error error
                      | Ok (contribution : Basic_core.expr)
                        when contribution.typ <> Basic_core.Lovelace ->
                          error_at contribution.span
                            "ABAS-A4G-CONTRIBUTION-TYPE"
                            "SUM contribution must have type Lovelace"
                      | Ok contribution ->
                          Ok
                            (accumulator, accumulator_name.span, contribution, sum_span))
                 | _ ->
                     error_at contribution_source.span "ABAS-A4G-SUM-RECEIVER"
                       "SUM in the live loop must project the loop Output binding")
            | _ ->
                error_at contribution_source.span "ABAS-A4G-SUM-RECEIVER"
                  "SUM in the live loop must project the loop Output binding"))
  | _ ->
      unsupported if_span
        "live loop THEN must contain exactly SUM expression INTO accumulator"

let check ~check_expr ~(functions : function_environment)
    ~(environment : environment) ~(assigned : String_set.t) ~next_id
    ~(source : Syntax_ast.statement) ~(name : Syntax_ast.identifier)
    ~(iterable_source : Syntax_ast.expr) ~(body : Syntax_ast.block) =
  let () = ignore functions in
  let output_binding =
    { Basic_core.declared_name = name.spelling; typ = Basic_core.TxOutput;
      kind = Basic_core.Loop_variable; span = name.span; origin = Basic_core.Origin_dynamic }
  in
  if String_map.mem (key name.spelling) environment then
    error_at name.span "ABAS-A4G-LOOP-SHADOW"
      "live output loop variable must not shadow a visible binding"
  else
    match check_expr environment assigned iterable_source with
    | Error error -> Error error
    | Ok iterable ->
        (match (iterable : Basic_core.expr).node with
         | Basic_core.Transaction_outputs { max_outputs; bound_span } ->
             let source_bound =
               match (iterable_source : Syntax_ast.expr).node with
               | Syntax_ast.Transaction_outputs (bound, _) -> bound
               | _ -> Some Z.minus_one
             in
             if max_outputs <> source_bound then
               error_at bound_span "ABAS-A4G-BOUND-MISMATCH"
                 "checked live-output bound does not match its source literal"
             else
               (match body.items with
                | [ Statement
                      { node = Syntax_ast.If (predicate_source, then_block, else_block);
                        span = if_span;
                        _ } ] ->
                    let body_environment =
                      String_map.add (key name.spelling) output_binding environment
                    in
                    let body_assigned =
                      String_set.add (key name.spelling) assigned
                    in
                    (* LD-A4 (lane 89): ELSE is optional. An omitted ELSE is
                       the same skip the explicit ELSE REQUIRE TRUE filler
                       used to spell; both check to the same reduction. *)
                    (match then_block.items, else_block.items with
            | [ Statement sum_statement ],
                       ([] | [ Statement
                           { node = Require { node = Boolean true; _ }; _ } ]) ->
                         (match
                            check_sum ~check_expr ~environment:body_environment
                              ~assigned:body_assigned ~output_binding if_span
                          sum_statement
                          with
                          | Error error -> Error error
                          | Ok (accumulator, accumulator_use_span, contribution, sum_span) ->
                              (match
                                 check_expr body_environment body_assigned
                                   predicate_source
                               with
                               | Error error -> Error error
                               | Ok (predicate : Basic_core.expr) ->
                                   (match predicate.node with
                                    | Basic_core.Output_paid_to
                                        { output; beneficiary } ->
                                        let same_output =
                                          match output.node with
                                          | Basic_core.Name binding ->
                                              binding_equal binding output_binding
                                          | _ -> false
                                        in
                                        let direct_parameter =
                                          match beneficiary.node with
                                          | Basic_core.Name binding ->
                                              (match
                                                 String_map.find_opt
                                                   (key binding.declared_name)
                                                   body_environment
                                               with
                                               | Some visible
                                                 when binding_equal binding visible
                                                      && binding.kind = Basic_core.Parameter
                                                      && binding.typ = Basic_core.PaymentKeyHash ->
                                                   true
                                               | _ -> false)
                                          | _ -> false
                                        in
                                        if not same_output then
                                          error_at predicate.span
                                            "ABAS-A4G-FILTER-BINDING"
                                            "OUTPUT_PAID_TO must use the loop Output binding"
                                        else if not direct_parameter then
                                          error_at predicate.span
                                            "ABAS-A4G-BENEFICIARY-BINDING"
                                            "OUTPUT_PAID_TO must use a direct PaymentKeyHash parameter"
                                        else
                                          Ok
                                            { statement =
                                                { Basic_core.id = next_id;
                                                  span = source.span;
                                                  node =
                                                    Basic_core.Reduce_transaction_outputs
                                                      { output = output_binding;
                                                        max_outputs; bound_span;
                                                        predicate; contribution;
                                                        accumulator;
                                                        accumulator_use_span;
                                                        loop_span = source.span;
                                                        sum_span } };
                                              assigned =
                                                String_set.add
                                                  (key accumulator.declared_name)
                                                  assigned;
                                              next_id = next_id + 1 }
                                    | _ ->
                                        error_at predicate.span
                                          "ABAS-A4G-FILTER-SHAPE"
                                          "live filter must be OUTPUT_PAID_TO(Output, parameter)")))
                     | _ ->
                         unsupported if_span
                           "live output loop body must be IF ... THEN SUM ... END IF")
                | _ ->
                    unsupported source.span
                      "live output loop body shape changed during checking")
         | _ ->
             error_at iterable_source.span "ABAS-A4G-ITERABLE-SHAPE"
               "live loop iterable is not TRANSACTION OUTPUTS")
