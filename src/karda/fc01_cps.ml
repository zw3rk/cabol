(** Private, bounded CPS builder for the canonical FC01 fixture.

    This follows the same alternating tag/amount [List Data] representation as
    [Array_core.tagged_sum_list_walk_residual_program]. The host supplies every
    row and the three nominal scalar encodings; this builder performs tag
    selection, selected sum, both inclusive comparisons, conjunction, and the
    final decision in one residual program. *)

module Cps_builder = Cabol_backend.Cps_builder
module Cps_ast = Cabol_cps.Cps_ast

let max_rows = Array_core.max_bulk_residual_n

let program ~name ~(pairs : (int * int) list) ~payment_threshold ~deadline
    ~validity_from ~reject_message =
  let row_count = List.length pairs in
  if row_count > max_rows then
    Error
      (Printf.sprintf "FC01 output cardinality %d exceeds residual bound %d"
         row_count max_rows)
  else
    let span =
      Cps_builder.synthetic_span ~filename:("karda:fc01:" ^ name) ()
    in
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
    let accept = Cps_builder.halt span (Cps_builder.unit span) in
    let reject = Cps_builder.error span reject_message in
    let validity_check =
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
                   (Cps_builder.letcont span tag_cont [ tag ]
                      (Cps_builder.letcont span amount_cont [ amount ]
                         (Cps_builder.letcont span keep_cont [ keep ]
                            (Cps_builder.if_ span (Cps_builder.var span keep)
                               (Cps_builder.letcont span add_cont
                                  [ next_accumulator ]
                                  (walk tail_amount next_accumulator
                                     (remaining - 1))
                                  (Cps_builder.prim span Cps_ast.PAdd
                                     [ Cps_builder.var span accumulator;
                                       Cps_builder.var span amount ]
                                     add_cont))
                               (walk tail_amount accumulator (remaining - 1)))
                            (Cps_builder.prim span Cps_ast.PEq
                               [ Cps_builder.int span 1;
                                 Cps_builder.var span tag ]
                               keep_cont))
                         (Cps_builder.prim span Cps_ast.PUnIData
                            [ Cps_builder.var span head_amount ] amount_cont))
                      (Cps_builder.prim span Cps_ast.PUnIData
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
          Cps_builder.let_ span "fc01_acc0" (Cps_builder.int span 0)
            (walk list "fc01_acc0" row_count))
    in
    let body =
      Cps_builder.letcont span "k_fc01_claim" [ "claim_ok" ]
        (Cps_builder.if_ span (Cps_builder.var span "claim_ok") accept reject)
        walk_body
    in
    Ok (Cps_builder.program ~name ~params:[ "ctx" ] ~body ())
