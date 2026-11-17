(** Family FC05/FC06 Constr+datum residual fragment builders.

    Callers supply a plan already validated from the typed V2 AST
    ([Canonical_v2]). This module never inspects raw source text and never
    emits backend artifacts — fragments feed the public compile pipeline.

    Datum constructor/arity is guarded by the outer envelope before the
    context decode; an inner reuse scope re-checks the same shape while
    projecting fields. Per-field reads happen only inside the selected
    redeemer branch so the other branch's fields cannot reject a
    well-formed arm (branch noninterference). *)

module F = Cabol_backend.Residual_sc_fragment
module E = Cabol_backend.Enrolled_sc_fragment
module S = Surface_ast

type family_spans = {
  case_span : S.span;
  claim_label : S.span;
  cancel_or_refund_label : S.span;
  claim_signer : S.span;
  claim_second : S.span;
  claim_third : S.span option;
  claim_terminal : S.span;
  other_signer : S.span;
  other_validity : S.span option;
  other_terminal : S.span;
  projection : S.span;
}

type fc05_family_plan = {
  context_name : string;
  claim_tag : int;
  cancel_tag : int;
  claim_signer_index : int;
  claim_deadline_index : int;
  claim_paid_index : int;
  claim_minimum_index : int;
  cancel_signer_index : int;
  datum_arity : int;
  spans : family_spans;
}

type fc06_family_plan = {
  context_name : string;
  claim_tag : int;
  refund_tag : int;
  claim_buyer_index : int;
  claim_hashlock_index : int;
  refund_seller_index : int;
  refund_deadline_index : int;
  datum_arity : int;
  spans : family_spans;
}

let ( let* ) = Result.bind

let site_of_span stable_name (span : S.span) : F.site =
  {
    stable_name;
    loc =
      {
        filename = span.filename;
        line_start = span.start_pos.line;
        line_end = span.end_pos.line;
        col_start = span.start_pos.column;
        col_end = span.end_pos.column;
      };
  }

let build_fc05_fragment ~scope (plan : fc05_family_plan) :
    (F.fragment, F.error) result =
  let s name span = site_of_span name span in
  let spans = plan.spans in
  let* claim_done =
    F.unit_success ~scope ~site:(s "fc05.claim.terminal" spans.claim_terminal)
  in
  let* cancel_done =
    F.unit_success ~scope
      ~site:(s "fc05.cancel.terminal" spans.other_terminal)
  in
  let paid_span =
    match spans.claim_third with Some sp -> sp | None -> spans.claim_second
  in
  (* Field indices come from Datum names. Claim and Cancel still read only
     inside their own arm so the other arm's fields cannot reject it. Both
     arms project their datum fields from the single checked envelope below
     instead of re-walking ScriptContext per field. *)
  (* Purpose gate -> one Maybe/datum envelope (Maybe Just and Nothing tags,
     datum tag, exact arity, checked once) -> one decoded ScriptContext
     (including TxInfo) -> action dispatch. The envelope rejects a malformed
     datum before any TxInfo decode, with the envelope error; the shared
     Nothing predicate in the envelope prefix covers both arms, since both
     project datum fields. Per-field reads stay inside their own arm so the
     other arm's fields cannot reject a well-formed arm (branch
     noninterference). The backend builds the envelope and the inner context
     together and hands the arms the envelope's own datum handle already
     adopted for that context; no second envelope walk runs on any path. *)
  F.with_spending_datum_checked_in_context ~d2_checks:false ~scope
    ~context_var:plan.context_name ~constr_tag:0
    ~constr_arity:plan.datum_arity
    ~envelope_site:(s "fc05.datum.constr" spans.projection)
    ~envelope_reject:"pascard-family-fc05: datum constructor shape mismatch"
    ~decoder_use_site:(s "fc05.redeemer.projection" spans.projection)
    ~stable_projection_site:
      (Some (s "fc05.redeemer.projection" spans.projection))
    ~context_reject:"pascard-family-fc05: unknown vault action"
    ~body:(fun datum context ->
      let* claim_branch =
        F.with_datum_field_in_decoded ~d2_checks:false ~datum
          ~index:plan.claim_signer_index ~element:F.Datum_bytes
          ~site:(s "fc05.claim.signer.datum" spans.claim_signer)
          ~reject:"pascard-family-fc05: claim signer unreadable"
          ~body:(fun claim_signer ->
            F.with_datum_field_in_decoded ~d2_checks:false ~datum
              ~index:plan.claim_deadline_index ~element:F.Datum_int
              ~site:(s "fc05.claim.deadline.datum" spans.claim_second)
              ~reject:"pascard-family-fc05: deadline unreadable"
              ~body:(fun deadline ->
                F.with_datum_field_in_decoded ~d2_checks:false ~datum
                  ~index:plan.claim_paid_index ~element:F.Datum_bytes
                  ~site:(s "fc05.claim.paid.datum" paid_span)
                  ~reject:"pascard-family-fc05: paid beneficiary unreadable"
                  ~body:(fun paid_beneficiary ->
                    F.with_datum_field_in_decoded ~d2_checks:false ~datum
                      ~index:plan.claim_minimum_index ~element:F.Datum_int
                      ~site:(s "fc05.claim.minimum.datum" paid_span)
                      ~reject:"pascard-family-fc05: minimum unreadable"
                      ~body:(fun minimum ->
                        let* claim_paid =
                          E.bounded_value_paid_to_at_least_bound_in_context
                            ~bounds:E.bounds ~context
                            ~beneficiary_var:paid_beneficiary
                            ~minimum_var:minimum
                            ~loop_site:(s "fc05.claim.paid.loop" paid_span)
                            ~projection_site:
                              (s "fc05.claim.paid.projection" paid_span)
                            ~filter_site:(s "fc05.claim.paid.filter" paid_span)
                            ~sum_site:(s "fc05.claim.paid.sum" paid_span)
                            ~threshold_site:
                              (s "fc05.claim.paid.threshold" paid_span)
                            ~overflow_site:
                              (s "fc05.claim.paid.overflow" paid_span)
                            ~reject:
                              "pascard-family-fc05: claim minimum payout not \
                               met"
                            ~overflow_reject:
                              "pascard-family-fc05: too many paid outputs"
                            ~success:claim_done
                        in
                        let* claim_valid =
                          F.validity_starts_at_or_after_bound_in_context
                            ~context ~deadline_var:deadline
                            ~site:(s "fc05.claim.validity" spans.claim_second)
                            ~reject:
                              "pascard-family-fc05: claim validity starts too \
                               early"
                            ~success:claim_paid
                        in
                        E.signer_present_bound_in_context ~d2_checks:false ~bounds:E.bounds
                          ~context ~pkh_var:claim_signer
                          ~overflow_site:
                            (s "fc05.claim.signer.overflow" spans.claim_signer)
                          ~overflow_reject:
                            "pascard-family: too many signatories"
                          ~site:(s "fc05.claim.signer" spans.claim_signer)
                          ~reject:"pascard-family-fc05: claim signer missing"
                          ~success:claim_valid ()))))
      in
      let* cancel_branch =
        F.with_datum_field_in_decoded ~d2_checks:false ~datum
          ~index:plan.cancel_signer_index ~element:F.Datum_bytes
          ~site:(s "fc05.cancel.signer.datum" spans.other_signer)
          ~reject:"pascard-family-fc05: cancel signer unreadable"
          ~body:(fun cancel_signer ->
            E.signer_present_bound_in_context ~d2_checks:false ~bounds:E.bounds ~context
              ~pkh_var:cancel_signer
              ~overflow_site:
                (s "fc05.cancel.signer.overflow" spans.other_signer)
              ~overflow_reject:"pascard-family: too many signatories"
              ~site:(s "fc05.cancel.signer" spans.other_signer)
              ~reject:"pascard-family-fc05: cancel signer missing"
              ~success:cancel_done ())
      in
      let claim_br =
        {
          F.constr_tag = plan.claim_tag;
          constr_arity = 0;
          constr_site = s "fc05.claim.label" spans.claim_label;
          constr_branch = claim_branch;
        }
      in
      let cancel_br =
        {
          F.constr_tag = plan.cancel_tag;
          constr_arity = 0;
          constr_site =
            s "fc05.cancel.label" spans.cancel_or_refund_label;
          constr_branch = cancel_branch;
        }
      in
      let first, second =
        if plan.claim_tag < plan.cancel_tag then claim_br, cancel_br
        else cancel_br, claim_br
      in
      F.dispatch_redeemer_constr_in_context ~context
        ~branches:[ first; second ]
        ~dispatch_site:(s "fc05.case.dispatch" spans.case_span)
        ~reject:"pascard-family-fc05: unknown vault action")

let build_fc06_fragment ~scope (plan : fc06_family_plan) :
    (F.fragment, F.error) result =
  let s name span = site_of_span name span in
  let spans = plan.spans in
  let* claim_done =
    F.unit_success ~scope ~site:(s "fc06.claim.terminal" spans.claim_terminal)
  in
  let* refund_done =
    F.unit_success ~scope
      ~site:(s "fc06.refund.terminal" spans.other_terminal)
  in
  let refund_validity_span =
    match spans.other_validity with
    | Some sp -> sp
    | None -> spans.other_signer
  in
  (* Field indices come from Datum names. Claim reads its signer/hashlock
     plus the redeemer preimage; Refund reads its signer/deadline only.
     Both arms project their datum fields from the single checked envelope
     below instead of re-walking ScriptContext per field. *)
  (* Purpose gate -> one Maybe/datum envelope (Maybe Just and Nothing tags,
     datum tag, exact arity, checked once) -> one decoded ScriptContext
     (including TxInfo) -> action dispatch. The envelope rejects a malformed
     datum before any TxInfo decode, with the envelope error; the shared
     Nothing predicate in the envelope prefix covers both arms, since both
     project datum fields. Per-field reads stay inside their own arm so the
     other arm's fields cannot reject a well-formed arm (branch
     noninterference). The backend builds the envelope and the inner context
     together and hands the arms the envelope's own datum handle already
     adopted for that context; no second envelope walk runs on any path. *)
  F.with_spending_datum_checked_in_context ~d2_checks:false ~scope
    ~context_var:plan.context_name ~constr_tag:0
    ~constr_arity:plan.datum_arity
    ~envelope_site:(s "fc06.datum.constr" spans.projection)
    ~envelope_reject:"pascard-family-fc06: datum constructor shape mismatch"
    ~decoder_use_site:(s "fc06.redeemer.projection" spans.projection)
    ~stable_projection_site:
      (Some (s "fc06.redeemer.projection" spans.projection))
    ~context_reject:"pascard-family-fc06: unknown htlc action"
    ~body:(fun datum context ->
      let* claim_fields =
            F.with_datum_field_in_decoded ~d2_checks:false ~datum
              ~index:plan.claim_buyer_index ~element:F.Datum_bytes
              ~site:(s "fc06.claim.signer.datum" spans.claim_signer)
              ~reject:"pascard-family-fc06: claim signer unreadable"
              ~body:(fun claim_signer ->
                F.with_datum_field_in_decoded ~d2_checks:false ~datum
                  ~index:plan.claim_hashlock_index ~element:F.Datum_bytes
                  ~site:(s "fc06.claim.hashlock.datum" spans.claim_second)
                  ~reject:"pascard-family-fc06: hashlock unreadable"
                  ~body:(fun hashlock ->
                    F.with_redeemer_field_in_context ~context ~index:0
                      ~element:F.Datum_bytes
                      ~site:(s "fc06.claim.preimage" spans.claim_second)
                      ~reject:"pascard-family-fc06: claim preimage unreadable"
                      ~body:(fun preimage ->
                        let* hash_ok =
                          F.sha2_256_bound_equals ~scope
                            ~context_var:plan.context_name
                            ~preimage_var:preimage ~digest_var:hashlock
                            ~site:(s "fc06.claim.hash" spans.claim_second)
                            ~reject:"pascard-family-fc06: hashlock mismatch"
                            ~success:claim_done
                        in
                        E.signer_present_bound_in_context ~d2_checks:false ~bounds:E.bounds
                          ~context ~pkh_var:claim_signer
                          ~overflow_site:
                            (s "fc06.claim.signer.overflow" spans.claim_signer)
                          ~overflow_reject:
                            "pascard-family: too many signatories"
                          ~site:(s "fc06.claim.signer" spans.claim_signer)
                          ~reject:"pascard-family-fc06: claim signer missing"
                          ~success:hash_ok ())))
          in
          let claim_br =
            {
              F.constr_tag = plan.claim_tag;
              constr_arity = 1;
              constr_site = s "fc06.claim.label" spans.claim_label;
              constr_branch = claim_fields;
            }
          in
          let* refund_branch =
            F.with_datum_field_in_decoded ~d2_checks:false ~datum
              ~index:plan.refund_seller_index ~element:F.Datum_bytes
              ~site:(s "fc06.refund.signer.datum" spans.other_signer)
              ~reject:"pascard-family-fc06: refund signer unreadable"
              ~body:(fun refund_signer ->
                F.with_datum_field_in_decoded ~d2_checks:false ~datum
                  ~index:plan.refund_deadline_index ~element:F.Datum_int
                  ~site:(s "fc06.refund.deadline.datum" refund_validity_span)
                  ~reject:"pascard-family-fc06: deadline unreadable"
                  ~body:(fun deadline ->
                    let* refund_valid =
                      F.validity_starts_after_bound_in_context ~context
                        ~deadline_var:deadline
                        ~site:(s "fc06.refund.validity" refund_validity_span)
                        ~reject:
                          "pascard-family-fc06: refund validity not strictly                            after deadline"
                        ~success:refund_done
                    in
                    E.signer_present_bound_in_context ~d2_checks:false ~bounds:E.bounds ~context
                      ~pkh_var:refund_signer
                      ~overflow_site:
                        (s "fc06.refund.signer.overflow" spans.other_signer)
                      ~overflow_reject:"pascard-family: too many signatories"
                      ~site:(s "fc06.refund.signer" spans.other_signer)
                      ~reject:"pascard-family-fc06: refund signer missing"
                      ~success:refund_valid ()))
          in
          let refund_br =
            {
              F.constr_tag = plan.refund_tag;
              constr_arity = 0;
              constr_site = s "fc06.refund.label" spans.cancel_or_refund_label;
              constr_branch = refund_branch;
            }
          in
          let first, second =
            if plan.claim_tag < plan.refund_tag then claim_br, refund_br
            else refund_br, claim_br
          in
          F.dispatch_redeemer_constr_in_context ~context
            ~branches:[ first; second ]
            ~dispatch_site:(s "fc06.case.dispatch" spans.case_span)
            ~reject:"pascard-family-fc06: unknown htlc action")
