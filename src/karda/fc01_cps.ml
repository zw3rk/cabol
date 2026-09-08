(** Private, bounded CPS builder for the canonical FC01 fixture.

    This follows the same alternating tag/amount [List Data] representation as
    [Array_core.tagged_sum_list_walk_residual_program]. The host supplies every
    row and the three nominal scalar encodings; this builder performs tag
    selection, selected sum, both inclusive comparisons, conjunction, and the
    final decision in one residual program. *)

module Cps_builder = Cabol_backend.Cps_builder
module Cps_ast = Cabol_cps.Cps_ast

let located (span : Cps_builder.span) body =
  Cps_ast.located Cabol_common.Ast.{filename = span.filename;
    line_start = span.line_start; line_end = span.line_end;
    col_start = span.col_start; col_end = span.col_end} body

(** A generated operation is owned by its checked RHS, never by a name's
    declaration coordinate. Only the explicit program anchor uses a whole
    declaration range. Unknown roles are an internal construction error. *)
let span_of_checked ~path ~source_span checked role =
  let span = if role = "_program" then source_span else
    match List.find_map (function
      | Typed.Checked_require require when role = "_terminal" ->
          Some require.source_require.Syntax.span
      | Typed.Checked_binding binding
        when binding.source_binding.Syntax.node.Syntax.name.Syntax.node = role ->
          Some binding.value.Typed.source.Syntax.span
      | _ -> None) checked with
    | Some span -> span
    | None -> invalid_arg ("missing checked CPS operation: " ^ role)
  in
  Cabol_backend.Diagnostic.{filename = path;
    line_start = span.Syntax.start_pos.line; line_end = span.Syntax.end_pos.line;
    col_start = span.Syntax.start_pos.column - 1; col_end = span.Syntax.end_pos.column - 1}

let max_rows = Array_core.max_bulk_residual_n

let program ~span_of ~name ~(pairs : (int * int) list) ~payment_threshold ~deadline
    ~validity_from ~reject_message =
  let row_count = List.length pairs in
  if row_count > max_rows then
    Error
      (Printf.sprintf "FC01 output cardinality %d exceeds residual bound %d"
         row_count max_rows)
  else
    (* Traversal/selection, comparison, and reduction are separate checked
       operations even when the residual fuses them into one list walk. *)
    let span = span_of "selected" in
    (* A per-call supply makes repeated construction byte deterministic and
       cannot affect any other residual builder. *)
    let serial = ref 0 in
    let fresh prefix =
      let value = !serial in
      serial := value + 1;
      prefix ^ string_of_int value
    in
    let rec build_list values done_with =
      match values with
      | [] ->
          let continuation = fresh "k_fc01_nil" in
          let value = fresh "fc01_nil" in
          Cps_builder.letcont span continuation [ value ] (done_with value)
            (Cps_builder.prim span Cps_ast.PMkNilData
               [ Cps_builder.unit span ] continuation)
      | head :: tail ->
          let data_continuation = fresh "k_fc01_idata" in
          let cons_continuation = fresh "k_fc01_cons" in
          let data = fresh "fc01_data" in
          let list = fresh "fc01_list" in
          build_list tail (fun tail_list ->
              Cps_builder.letcont span data_continuation [ data ]
                (Cps_builder.letcont span cons_continuation [ list ]
                   (done_with list)
                   (Cps_builder.prim span Cps_ast.PMkCons
                      [ Cps_builder.var span data;
                        Cps_builder.var span tail_list ]
                      cons_continuation))
                (Cps_builder.prim span Cps_ast.PIData
                   [ Cps_builder.int span head ] data_continuation))
    in
    let terminal_span = span_of "_terminal" in
    let accept = Cps_builder.halt terminal_span (Cps_builder.unit terminal_span) in
    let reject = Cps_builder.error terminal_span reject_message in
    let validity_check =
      let span = span_of "unlocked" in
      let continuation = fresh "k_fc01_time" in
      Cps_builder.letcont span continuation [ "unlocked" ]
        (Cps_builder.cont_app span "k_fc01_claim"
           [ Cps_builder.var span "unlocked" ])
        (Cps_builder.prim span Cps_ast.PLte
           [ Cps_builder.int span deadline;
             Cps_builder.int span validity_from ]
           continuation)
    in
    let payment_check sum =
      let span = span_of "paid_enough" in
      let continuation = fresh "k_fc01_payment" in
      Cps_builder.letcont span continuation [ "paid_enough" ]
        (* Scalar Boolean [&]: do not evaluate the time comparison when the
           selected payment is insufficient. *)
        (Cps_builder.if_ span (Cps_builder.var span "paid_enough")
           validity_check
           (Cps_builder.cont_app span "k_fc01_claim"
              [ Cps_builder.bool span false ]))
        (Cps_builder.prim span Cps_ast.PLte
           [ Cps_builder.int span payment_threshold;
             Cps_builder.var span sum ]
           continuation)
    in
    let rec walk list accumulator remaining =
      if remaining = 0 then payment_check accumulator
      else
        let head_tag_cont = fresh "k_fc01_head_tag" in
        let tail_tag_cont = fresh "k_fc01_tail_tag" in
        let head_amount_cont = fresh "k_fc01_head_amount" in
        let tail_amount_cont = fresh "k_fc01_tail_amount" in
        let tag_cont = fresh "k_fc01_tag" in
        let amount_cont = fresh "k_fc01_amount" in
        let keep_cont = fresh "k_fc01_keep" in
        let add_cont = fresh "k_fc01_add" in
        let head_tag = fresh "fc01_head_tag" in
        let tail_tag = fresh "fc01_tail_tag" in
        let head_amount = fresh "fc01_head_amount" in
        let tail_amount = fresh "fc01_tail_amount" in
        let tag = fresh "fc01_tag" in
        let amount = fresh "fc01_amount" in
        let keep = fresh "fc01_keep" in
        let next_accumulator = fresh "fc01_acc" in
        Cps_builder.letcont span head_tag_cont [ head_tag ]
          (Cps_builder.letcont span tail_tag_cont [ tail_tag ]
             (Cps_builder.letcont span head_amount_cont [ head_amount ]
                (Cps_builder.letcont span tail_amount_cont [ tail_amount ]
                   (Cps_builder.letcont (span_of "credentials") tag_cont [ tag ]
                      (Cps_builder.letcont span amount_cont [ amount ]
                         (Cps_builder.letcont (span_of "matches") keep_cont [ keep ]
                            (Cps_builder.if_ span (Cps_builder.var span keep)
                               (Cps_builder.letcont (span_of "paid") add_cont
                                  [ next_accumulator ]
                                  (walk tail_amount next_accumulator
                                     (remaining - 1))
                                  (let span = span_of "paid" in
                                   Cps_builder.prim span Cps_ast.PAdd
                                     [ Cps_builder.var span accumulator;
                                       Cps_builder.var span amount ]
                                     add_cont))
                               (walk tail_amount accumulator (remaining - 1)))
                            (let span = span_of "matches" in
                             Cps_builder.prim span Cps_ast.PEq
                               [ Cps_builder.int span 1;
                                 Cps_builder.var span tag ]
                               keep_cont))
                         (Cps_builder.prim span Cps_ast.PUnIData
                            [ Cps_builder.var span head_amount ] amount_cont))
                      (let span = span_of "credentials" in
                       Cps_builder.prim span Cps_ast.PUnIData
                         [ Cps_builder.var span head_tag ] tag_cont))
                   (Cps_builder.prim span Cps_ast.PTailList
                      [ Cps_builder.var span tail_tag ] tail_amount_cont))
                (Cps_builder.prim span Cps_ast.PHeadList
                   [ Cps_builder.var span tail_tag ] head_amount_cont))
             (Cps_builder.prim span Cps_ast.PTailList
                [ Cps_builder.var span list ] tail_tag_cont))
          (Cps_builder.prim span Cps_ast.PHeadList
             [ Cps_builder.var span list ] head_tag_cont)
    in
    let flattened =
      List.concat_map (fun (tag, amount) -> [ tag; amount ]) pairs
    in
    let walk_body =
      build_list flattened (fun list ->
          Cps_builder.let_ (span_of "paid") "fc01_acc0"
            (Cps_builder.int (span_of "paid") 0)
            (walk list "fc01_acc0" row_count))
    in
    let body =
      let span = span_of "claim_ok" in
      Cps_builder.letcont span "k_fc01_claim" [ "claim_ok" ]
        (Cps_builder.if_ span (Cps_builder.var span "claim_ok") accept reject)
        walk_body
    in
    let body = located (span_of "_program") body in
    Ok (Cps_builder.program ~name ~params:[ "ctx" ] ~body ())

(** Source-owned FC05 builder. The installed Fc05_cps facade strips all
    locations and retains its original source-agnostic call shape. *)
module Fc05 = struct
let program ~span_of ~name ~(output_pairs : (int * int) list)
    ~(signer_pairs : (int * int) list) ~action_tag ~amount ~deadline
    ~validity_from ~reject_message =
  if List.length output_pairs > max_rows then
    Error (Printf.sprintf "FC05 output cardinality %d exceeds residual bound %d"
             (List.length output_pairs) max_rows)
  else if List.length signer_pairs > max_rows then
    Error (Printf.sprintf "FC05 signer cardinality %d exceeds residual bound %d"
             (List.length signer_pairs) max_rows)
  else
    (* Traversal/selection, comparison, and reduction are separate checked
       operations even when the residual fuses them into one list walk. *)
    let span = span_of "selected" in
    let serial = ref 0 in
    let fresh prefix =
      let value = !serial in
      serial := value + 1;
      prefix ^ string_of_int value
    in
    let rec build_list span values done_with =
      match values with
      | [] ->
          let k = fresh "k_fc05_nil" in
          let value = fresh "fc05_nil" in
          Cps_builder.letcont span k [ value ] (done_with value)
            (Cps_builder.prim span Cps_ast.PMkNilData
               [ Cps_builder.unit span ] k)
      | head :: tail ->
          let k_data = fresh "k_fc05_idata" in
          let k_cons = fresh "k_fc05_cons" in
          let data = fresh "fc05_data" in
          let list = fresh "fc05_list" in
          build_list span tail (fun tail_list ->
              Cps_builder.letcont span k_data [ data ]
                (Cps_builder.letcont span k_cons [ list ]
                   (done_with list)
                   (Cps_builder.prim span Cps_ast.PMkCons
                      [ Cps_builder.var span data;
                        Cps_builder.var span tail_list ] k_cons))
                (Cps_builder.prim span Cps_ast.PIData
                   [ Cps_builder.int span head ] k_data))
    in
    let terminal_span = span_of "_terminal" in
    let accept = Cps_builder.halt terminal_span (Cps_builder.unit terminal_span) in
    let reject = Cps_builder.error terminal_span reject_message in
    let rec walk_outputs list accumulator remaining =
      if remaining = 0 then
        let span = span_of "paid" in
        Cps_builder.cont_app span "k_fc05_paid" [Cps_builder.var span accumulator]
      else
        let k_head_tag = fresh "k_fc05_out_head_tag" in
        let k_tail_tag = fresh "k_fc05_out_tail_tag" in
        let k_head_amount = fresh "k_fc05_out_head_amount" in
        let k_tail_amount = fresh "k_fc05_out_tail_amount" in
        let k_tag = fresh "k_fc05_out_tag" in
        let k_amount = fresh "k_fc05_out_amount" in
        let k_keep = fresh "k_fc05_out_keep" in
        let k_added = fresh "k_fc05_out_added" in
        let head_tag = fresh "fc05_out_head_tag" in
        let tail_tag = fresh "fc05_out_tail_tag" in
        let head_amount = fresh "fc05_out_head_amount" in
        let tail_amount = fresh "fc05_out_tail_amount" in
        let tag = fresh "fc05_out_tag" in
        let amount = fresh "fc05_out_amount" in
        let keep = fresh "fc05_out_keep" in
        let next = fresh "fc05_out_acc" in
        Cps_builder.letcont span k_head_tag [ head_tag ]
          (Cps_builder.letcont span k_tail_tag [ tail_tag ]
             (Cps_builder.letcont span k_head_amount [ head_amount ]
                (Cps_builder.letcont span k_tail_amount [ tail_amount ]
                   (Cps_builder.letcont (span_of "credentials") k_tag [ tag ]
                      (Cps_builder.letcont span k_amount [ amount ]
                         (Cps_builder.letcont (span_of "matches") k_keep [ keep ]
                            (Cps_builder.if_ span (Cps_builder.var span keep)
                               (Cps_builder.letcont (span_of "paid") k_added [ next ]
                                  (walk_outputs tail_amount next (remaining - 1))
                                  (let span = span_of "paid" in
                                   Cps_builder.prim span Cps_ast.PAdd
                                     [ Cps_builder.var span accumulator;
                                       Cps_builder.var span amount ] k_added))
                               (walk_outputs tail_amount accumulator (remaining - 1)))
                            (let span = span_of "matches" in
                             Cps_builder.prim span Cps_ast.PEq
                               [ Cps_builder.int span 1;
                                 Cps_builder.var span tag ] k_keep))
                         (Cps_builder.prim span Cps_ast.PUnIData
                            [ Cps_builder.var span head_amount ] k_amount))
                      (let span = span_of "credentials" in
                       Cps_builder.prim span Cps_ast.PUnIData
                         [ Cps_builder.var span head_tag ] k_tag))
                   (Cps_builder.prim span Cps_ast.PTailList
                      [ Cps_builder.var span tail_tag ] k_tail_amount))
                (Cps_builder.prim span Cps_ast.PHeadList
                   [ Cps_builder.var span tail_tag ] k_head_amount))
             (Cps_builder.prim span Cps_ast.PTailList
                [ Cps_builder.var span list ] k_tail_tag))
          (Cps_builder.prim span Cps_ast.PHeadList
             [ Cps_builder.var span list ] k_head_tag)
    in
    let rec walk_signers list beneficiary custodian remaining =
      let span = span_of "beneficiary_signed" in
      let custodian_span = span_of "custodian_signed" in
      if remaining = 0 then
        Cps_builder.cont_app terminal_span "k_fc05_signers"
          [ beneficiary; custodian ]
      else
        let k_head_b = fresh "k_fc05_sig_head_b" in
        let k_tail_b = fresh "k_fc05_sig_tail_b" in
        let k_head_c = fresh "k_fc05_sig_head_c" in
        let k_tail_c = fresh "k_fc05_sig_tail_c" in
        let k_b = fresh "k_fc05_sig_b" in
        let k_c = fresh "k_fc05_sig_c" in
        let k_b_tag = fresh "k_fc05_sig_b_tag" in
        let k_c_tag = fresh "k_fc05_sig_c_tag" in
        let b_head = fresh "fc05_sig_b_head" in
        let b_tail = fresh "fc05_sig_b_tail" in
        let c_head = fresh "fc05_sig_c_head" in
        let c_tail = fresh "fc05_sig_c_tail" in
        let b_tag = fresh "fc05_sig_b_tag" in
        let c_tag = fresh "fc05_sig_c_tag" in
        let b_hit = fresh "fc05_sig_b_hit" in
        let c_hit = fresh "fc05_sig_c_hit" in
        let next_b value next_c = walk_signers c_tail value next_c (remaining - 1) in
        Cps_builder.letcont span k_head_b [ b_head ]
          (Cps_builder.letcont span k_tail_b [ b_tail ]
             (Cps_builder.letcont custodian_span k_head_c [ c_head ]
                (Cps_builder.letcont custodian_span k_tail_c [ c_tail ]
                   (Cps_builder.letcont span k_b_tag [ b_tag ]
                      (Cps_builder.letcont custodian_span k_c_tag [ c_tag ]
                         (Cps_builder.letcont span k_b [ b_hit ]
                            (Cps_builder.letcont custodian_span k_c [ c_hit ]
                               (Cps_builder.if_ span (Cps_builder.var span b_hit)
                                  (Cps_builder.if_ custodian_span
                                     (Cps_builder.var custodian_span c_hit)
                                     (next_b (Cps_builder.bool span true)
                                        (Cps_builder.bool custodian_span true))
                                     (next_b (Cps_builder.bool span true)
                                        custodian))
                                  (Cps_builder.if_ custodian_span
                                     (Cps_builder.var custodian_span c_hit)
                                     (next_b beneficiary
                                        (Cps_builder.bool custodian_span true))
                                     (next_b beneficiary custodian)))
                               (let span = custodian_span in
                                Cps_builder.prim span Cps_ast.PEq
                                  [ Cps_builder.int span 1;
                                    Cps_builder.var span c_tag ] k_c))
                            (Cps_builder.prim span Cps_ast.PEq
                               [ Cps_builder.int span 1;
                                 Cps_builder.var span b_tag ] k_b))
                         (let span = custodian_span in
                          Cps_builder.prim span Cps_ast.PUnIData
                            [ Cps_builder.var span c_head ] k_c_tag))
                      (Cps_builder.prim span Cps_ast.PUnIData
                         [ Cps_builder.var span b_head ] k_b_tag))
                (let span = custodian_span in
                 Cps_builder.prim span Cps_ast.PTailList
                   [ Cps_builder.var span b_tail ] k_tail_c))
             (let span = custodian_span in
              Cps_builder.prim span Cps_ast.PHeadList
                [ Cps_builder.var span b_tail ] k_head_c))
          (Cps_builder.prim span Cps_ast.PTailList
             [ Cps_builder.var span list ] k_tail_b))
          (Cps_builder.prim span Cps_ast.PHeadList
             [ Cps_builder.var span list ] k_head_b)
    in
    let claim_path beneficiary_signed unlocked paid_enough =
      let span = span_of "claim_ok" in
      Cps_builder.if_ span beneficiary_signed
        (Cps_builder.if_ span unlocked
           (Cps_builder.if_ span paid_enough
              accept reject)
           reject)
        reject
    in
    let dispatch paid custodian_signed =
      let span = span_of "authorized" in
      let k_paid = fresh "k_fc05_paid_check" in
      let k_unlocked = fresh "k_fc05_unlocked_check" in
      let k_claim_action = fresh "k_fc05_claim_action" in
      let k_cancel_action = fresh "k_fc05_cancel_action" in
      let paid_enough = fresh "fc05_paid_enough" in
      let unlocked = fresh "fc05_unlocked" in
      let claim_action = fresh "fc05_claim_action" in
      let cancel_action = fresh "fc05_cancel_action" in
      Cps_builder.letcont span k_paid [ paid_enough ]
        (Cps_builder.letcont span k_unlocked [ unlocked ]
           (Cps_builder.letcont span k_claim_action [ claim_action ]
              (Cps_builder.letcont span k_cancel_action [ cancel_action ]
                 (Cps_builder.if_ span (Cps_builder.var span claim_action)
                    (claim_path (Cps_builder.var span "fc05_beneficiary_signed")
                       (Cps_builder.var span unlocked)
                       (Cps_builder.var span paid_enough))
                    (Cps_builder.if_ span (Cps_builder.var span cancel_action)
                       (Cps_builder.if_ span
                          (Cps_builder.var span custodian_signed) accept reject)
                       reject))
                 (let span = span_of "cancel_action" in
                 Cps_builder.prim span Cps_ast.PEq
                   [ Cps_builder.int span 2;
                      Cps_builder.int span action_tag ] k_cancel_action))
              (let span = span_of "claim_action" in
                 Cps_builder.prim span Cps_ast.PEq
                   [ Cps_builder.int span 1;
                   Cps_builder.int span action_tag ] k_claim_action))
           (let span = span_of "unlocked" in
                 Cps_builder.prim span Cps_ast.PLte
                   [ Cps_builder.int span deadline;
                Cps_builder.int span validity_from ] k_unlocked))
        (let span = span_of "paid_enough" in
                 Cps_builder.prim span Cps_ast.PLte
                   [ Cps_builder.int span amount; Cps_builder.var span paid ] k_paid)
    in
    let signer_values =
      List.concat_map (fun (beneficiary, custodian) -> [ beneficiary; custodian ])
        signer_pairs
    in
    let output_values =
      List.concat_map (fun (tag, row_amount) -> [ tag; row_amount ]) output_pairs
    in
    let signer_body list =
      Cps_builder.let_ (span_of "beneficiary_signed") "fc05_beneficiary_seed"
        (Cps_builder.bool (span_of "beneficiary_signed") false)
        (Cps_builder.let_ (span_of "custodian_signed") "fc05_custodian_seed"
           (Cps_builder.bool (span_of "custodian_signed") false)
           (walk_signers list
              (Cps_builder.var (span_of "beneficiary_signed") "fc05_beneficiary_seed")
              (Cps_builder.var (span_of "custodian_signed") "fc05_custodian_seed")
              (List.length signer_pairs)))
    in
    let output_body list =
      Cps_builder.let_ (span_of "paid") "fc05_acc0"
        (Cps_builder.int (span_of "paid") 0)
        (walk_outputs list "fc05_acc0" (List.length output_pairs))
    in
    let body =
      Cps_builder.letcont (span_of "paid") "k_fc05_paid" [ "fc05_paid" ]
        (Cps_builder.letcont terminal_span "k_fc05_signers"
           [ "fc05_beneficiary_signed"; "fc05_custodian_signed" ]
           (dispatch "fc05_paid" "fc05_custodian_signed")
           (build_list terminal_span signer_values signer_body))
        (build_list span output_values output_body)
    in
    let body = located (span_of "_program") body in
    Ok (Cps_builder.program ~name ~params:[ "ctx" ] ~body ())

end
