(** Private CPS runtime helpers for the bounded A4c/A4d signer fixture.

    This module is intentionally not part of the AdaBasic facade.  It owns the
    deterministic name supply and the reusable, bounded list walk while the
    public residual module owns validation and orchestration. *)

module Core = Basic_core
module Cps = Cabol_cps.Cps_ast
module Builder = Cabol_backend.Cps_builder

type lower_state = {
  next_name : int;
  locations : (string * Syntax.span) list;
}

let initial_state = { next_name = 0; locations = [] }

let locations state = state.locations

let fresh state prefix span =
  let name = Printf.sprintf "a4c_%s_%d" prefix state.next_name in
  (name,
   { next_name = state.next_name + 1;
     locations = (name, span) :: state.locations })

let backend_loc (span : Syntax.span) : Cabol_common.Ast.loc =
  { filename = span.Syntax.start.filename;
    line_start = span.Syntax.start.line;
    line_end = span.Syntax.stop.line;
    col_start = span.Syntax.start.column;
    col_end = span.Syntax.stop.column }

let builder_span (span : Syntax.span) : Builder.span =
  { Cabol_backend.Diagnostic.filename = span.Syntax.start.filename;
    line_start = span.Syntax.start.line;
    line_end = span.Syntax.stop.line;
    col_start = span.Syntax.start.column;
    col_end = span.Syntax.stop.column }

let rec build_signer_list state tag (values : string list) span after =
  match values with
  | [] ->
      let k_nil, state = fresh state (tag ^ "_nil_k") span in
      let nil, state = fresh state (tag ^ "_nil") span in
      (match after state nil with
       | Error error -> Error error
       | Ok (body, state) ->
           Ok
             (Builder.letcont (builder_span span) k_nil [ nil ] body
                (Builder.prim (builder_span span) Cps.PMkNilData
                   [ Builder.unit (builder_span span) ] k_nil),
              state))
  | value :: rest ->
      let k_data, state = fresh state (tag ^ "_bdata_k") span in
      let data, state = fresh state (tag ^ "_data") span in
      let k_cons, state = fresh state (tag ^ "_cons_k") span in
      let cons, state = fresh state (tag ^ "_cons") span in
      (match
         build_signer_list state tag rest span (fun state tail ->
             match after state cons with
             | Error error -> Error error
             | Ok (body, state) ->
                 Ok
                   (Builder.letcont (builder_span span) k_data [ data ]
                      (Builder.letcont (builder_span span) k_cons [ cons ] body
                         (Builder.prim (builder_span span) Cps.PMkCons
                            [ Builder.var (builder_span span) data;
                              Builder.var (builder_span span) tail ] k_cons))
                      (Builder.prim (builder_span span) Cps.PBData
                         [ Builder.value (builder_span span)
                             (Cps.VByteString (Bytes.of_string value)) ] k_data),
                    state))
       with
       | Error error -> Error error
       | Ok (term, state) -> Ok (term, state))

let rec walk_signers state tag required span remaining list_var result_cont =
  if remaining = 0 then
    Ok
      (Builder.cont_app (builder_span span) result_cont
         [ Builder.bool (builder_span span) false ],
       state)
  else
    let k_head, state = fresh state (tag ^ "_head_k") span in
    let head, state = fresh state (tag ^ "_head") span in
    let k_bytes, state = fresh state (tag ^ "_unbdata_k") span in
    let bytes, state = fresh state (tag ^ "_bytes") span in
    let k_equal, state = fresh state (tag ^ "_equals_k") span in
    let equal, state = fresh state (tag ^ "_equals") span in
    let k_tail, state = fresh state (tag ^ "_tail_k") span in
    let tail, state = fresh state (tag ^ "_tail") span in
    (match walk_signers state tag required span (remaining - 1) tail result_cont
     with
     | Error error -> Error error
     | Ok (after_tail, state) ->
         let after_match =
           Builder.if_ (builder_span span) (Builder.var (builder_span span) equal)
             (Builder.cont_app (builder_span span) result_cont
                [ Builder.bool (builder_span span) true ])
             (Builder.letcont (builder_span span) k_tail [ tail ] after_tail
                (Builder.prim (builder_span span) Cps.PTailList
                   [ Builder.var (builder_span span) list_var ] k_tail))
         in
         let compare =
           Builder.letcont (builder_span span) k_equal [ equal ] after_match
             (Builder.prim (builder_span span) Cps.PEqualsByteString
                [ required;
                  Builder.var (builder_span span) bytes ] k_equal)
         in
         let unbytes =
           Builder.letcont (builder_span span) k_bytes [ bytes ] compare
             (Builder.prim (builder_span span) Cps.PUnBData
                [ Builder.var (builder_span span) head ] k_bytes)
         in
         let head_term =
           Builder.letcont (builder_span span) k_head [ head ] unbytes
             (Builder.prim (builder_span span) Cps.PHeadList
                [ Builder.var (builder_span span) list_var ] k_head)
         in
         Ok (head_term, state))

let rec first_signer_present_expression (expression : Core.expr) =
  match expression.Core.node with
  | Core.Signer_present { signers; signer } ->
      Some (expression.Core.span, signers.Core.span, signer.Core.span)
  | Core.Parenthesized inner -> first_signer_present_expression inner
  | Core.Binary (_, left, right) ->
      (match first_signer_present_expression left with
       | Some spans -> Some spans
       | None -> first_signer_present_expression right)
  | Core.Validity_starts_at_or_after _ -> None
  | Core.Output_paid_to _ | Core.Transaction_signed_by _
  | Core.Transaction_redeemer_message _ | Core.Transaction_authority_spent _
  | Core.Transaction_mints_exactly_one
  | Core.Transaction_validity_starts_at_or_after _
  | Core.Transaction_validity_starts_after _
  | Core.Value_paid_to_at_least _ | Core.Sha2_256_equals _
  | Core.Transaction_outputs _ -> None
  | Core.Bool _ | Core.Int _ | Core.Bytes_literal _ | Core.Name _
  | Core.Enum_constructor _
  | Core.Time _ | Core.Keyhash _
  | Core.Call _ | Core.Field_projection _ | Core.Unary _ -> None

let rec first_signer_present_statement (statement : Core.statement) =
  match statement.Core.node with
  | Core.Require expression -> first_signer_present_expression expression
  | Core.If (test, then_body, else_body) ->
      (match first_signer_present_expression test with
       | Some spans -> Some spans
       | None ->
           (match first_signer_present_statement_list then_body with
            | Some spans -> Some spans
            | None -> first_signer_present_statement_list else_body))
  | Core.Accept | Core.Reject _ | Core.Declare _ | Core.Assign _
  | Core.Bind _ | Core.Select _ | Core.For_each _
  | Core.Reduce_transaction_outputs _ | Core.With_as _ | Core.Match_as _ -> None

and first_signer_present_statement_list = function
  | [] -> None
  | statement :: rest ->
      (match first_signer_present_statement statement with
       | Some spans -> Some spans
       | None -> first_signer_present_statement_list rest)

let shared_signer_spans (validator : Core.validator) =
  match first_signer_present_statement_list validator.Core.body with
  | Some spans -> spans
  | None ->
      (validator.Core.span, validator.Core.span, validator.Core.span)

let build_membership_lambda state signer_bytes list_var query_var span =
  let result_cont, state = fresh state "signer_result_k" span in
  let tag, state = fresh state "signer_member" span in
  let result, state = fresh state "signer_member_result" span in
  let query = Builder.var (builder_span span) query_var in
  (match
     walk_signers state tag query span (List.length signer_bytes) list_var
       result_cont
   with
   | Error error -> Error error
   | Ok (walk, state) ->
       let body =
         Builder.letcont (builder_span span) result_cont [ result ]
           (Builder.var (builder_span span) result) walk
       in
       Ok
         (Builder.app (builder_span span)
            (Builder.value (builder_span span) (Cps.VBuiltin "lambda"))
            [ Builder.var (builder_span span) query_var; body ],
          state))

let build_shared_signer_scope signer_bytes state ~list_var ~membership_var
    ~list_span membership_lambda body =
  let span = list_span in
  let list_result_cont, state = fresh state "signer_list_result_k" span in
  let list_result, state = fresh state "signer_list_result" span in
  let list_tag, state = fresh state "signer_list" span in
  let list_rhs_after state built_list =
    Ok
      (Builder.cont_app (builder_span span) list_result_cont
         [ Builder.var (builder_span span) built_list ],
       state)
  in
  match build_signer_list state list_tag signer_bytes span list_rhs_after with
  | Error error -> Error error
  | Ok (list_rhs_body, state) ->
      let list_rhs =
        Builder.letcont (builder_span span) list_result_cont [ list_result ]
          (Builder.var (builder_span span) list_result) list_rhs_body
      in
      Ok
        (Builder.let_ (builder_span span) list_var list_rhs
           (Builder.let_ (builder_span span) membership_var membership_lambda body),
         state)
