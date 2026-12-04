(** FC06 HTLC family residual compiler (post-L4 FC05+FC06 repair).

    Frozen FC06 law (examples/family/contracts/FC06-htlc-hashlock/CABOL.md
    + cabol/ref.cabol): CLAIM opens the sha256 hashlock and the buyer signs;
    REFUND releases after the deadline with the seller's signature; any other
    action rejects. The family ports state one action per file —
    [FamilyHashlock] carries Claim, [FamilyHashlockRefund] carries Refund —
    and the action operands (buyer, seller, deadline, digest) are injected at
    compile time exactly like the FC01/FC03/FC05 residual routes.

    The claim artifact hashes the redeemer on chain and compares against the
    frozen digest, so supplying the digest itself as the preimage rejects;
    the refund artifact compares the validity lower bound against the
    deadline. Both carry the Spending purpose gate (S-02). *)

module Core = Basic_core
module Fragment = Cabol_backend.Residual_sc_fragment
module Enrolled = Cabol_backend.Enrolled_sc_fragment
module Builder = Cabol_backend.Cps_builder
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Eval_reference = Cabol_backend.Eval_reference
module Runtime = Basic_signer_runtime

type validator = Claim | Refund
type error = Syntax.error

let backend_failure = "ABAS-FC06-BACKEND"
let malformed_core = "ABAS-FC06-CORE"
let parameter_error = "ABAS-FC06-PARAMETERS"
let envelope_error = "ABAS-FC06-ENVELOPE"
let error_to_string = Syntax.error_to_string
let key = String.lowercase_ascii
let ( let* ) = Result.bind

type claim_policy = { buyer : bytes; digest : bytes }
type refund_policy = { seller : bytes; deadline : Z.t }

type plan = {
  kind : validator;
  contract : Core.contract;
  selected : Core.validator;
  filename : string;
  source : string;
  claim_policy : claim_policy option;
  refund_policy : refund_policy option;
  signer_span : Syntax.span;
  validity_span : Syntax.span option;
  accept_span : Syntax.span;
}

type compiled = { plan : plan; artifacts : Artifacts.t }

let error_at span code message = Error { Syntax.code; message; span }

let safe span f =
  try f () with
  | exn ->
      error_at span backend_failure
        (Printf.sprintf "FC06 backend exception: %s" (Printexc.to_string exn))

let canonical_name expected actual = String.equal (key expected) (key actual)

let rec same_type left right =
  match left, right with
  | Core.Integer, Core.Integer | Core.Boolean, Core.Boolean
  | Core.ByteString, Core.ByteString | Core.PosixTime, Core.PosixTime
  | Core.Lovelace, Core.Lovelace | Core.PaymentKeyHash, Core.PaymentKeyHash
  | Core.Credential, Core.Credential | Core.TxOutput, Core.TxOutput -> true
  | Core.Enum l, Core.Enum r | Core.Record l, Core.Record r ->
      String.equal (key l.Core.name) (key r.Core.name)
  | Core.List (lr, le, lm), Core.List (rr, re, rm) ->
      String.equal (key lr.Core.name) (key rr.Core.name)
      && Z.equal lm rm && same_type le re
  | _ -> false

let same_binding (left : Core.binding) (right : Core.binding) =
  String.equal (key left.declared_name) (key right.declared_name)
  && left.kind = right.kind && same_type left.typ right.typ
  && left.span = right.span

let parameter_at (validator : Core.validator) index name typ =
  match List.nth_opt validator.Core.parameters index with
  | Some parameter
    when String.equal (key parameter.declared_name) (key name)
         && parameter.kind = Core.Parameter && same_type parameter.typ typ ->
      Ok parameter
  | Some parameter ->
      error_at parameter.span parameter_error
        (Printf.sprintf "parameter %S is not canonical %S"
           parameter.declared_name name)
  | None ->
      error_at validator.Core.span parameter_error
        "FC06 validator parameter arity is not canonical"

let name_is (expression : Core.expr) (binding : Core.binding) =
  match expression.Core.node with
  | Core.Name actual when same_binding actual binding -> Ok ()
  | Core.Name _ ->
      error_at expression.Core.span malformed_core
        "FC06 intrinsic operand binding is not canonical"
  | _ ->
      error_at expression.Core.span malformed_core
        "FC06 intrinsic operand must be a visible name"

let check_envelope (contract : Core.contract) :
    (validator * Core.validator, error) result =
  let identity = key contract.name in
  if not (String.equal identity "familyhashlock")
     && not (String.equal identity "familyhashlockrefund") then
    error_at contract.Core.span envelope_error
      "FC06 contract identity must be FamilyHashlock or FamilyHashlockRefund"
  else if contract.Core.functions <> [] then
    error_at contract.Core.span envelope_error
      "FC06 canonical envelope does not admit FUNCTION declarations"
  else
    let expected_name, kind =
      if String.equal identity "familyhashlock" then ("Claim", Claim)
      else ("Refund", Refund)
    in
    match contract.Core.validators with
    | [ (only : Core.validator) ] when canonical_name expected_name only.name
      ->
        if only.purpose <> Some Core.Spending then
          error_at only.Core.span envelope_error
            "FC06 validators must have SPENDING purpose"
        else Ok (kind, only)
    | _ ->
        error_at contract.Core.span envelope_error
          (Printf.sprintf "FC06 %s envelope requires exactly one %s validator"
             contract.Core.name expected_name)

let claim_body (validator : Core.validator) (buyer : Core.binding) =
  match validator.Core.body with
  | [ { Core.node = Core.Require expression; span = signer_span; _ };
      { Core.node = Core.Accept; span = accept_span; _ } ] -> (
      match expression.Core.node with
      | Core.Transaction_signed_by { signer } ->
          let* () = name_is signer buyer in
          Ok (signer_span, accept_span)
      | _ ->
          error_at expression.Core.span malformed_core
            "FC06 Claim requires TRANSACTION_SIGNED_BY(Buyer)")
  | _ ->
      error_at validator.Core.span malformed_core
        "FC06 Claim body must be REQUIRE buyer followed by ACCEPT"

let refund_body (validator : Core.validator) (seller : Core.binding)
    (deadline : Core.binding) =
  match validator.Core.body with
  | [ { Core.node = Core.Require validity; span = validity_span; _ };
      { Core.node = Core.Require signer; span = signer_span; _ };
      { Core.node = Core.Accept; span = accept_span; _ } ] -> (
      match (validity.Core.node, signer.Core.node) with
      | Core.Transaction_validity_starts_at_or_after { deadline = bound },
        Core.Transaction_signed_by { signer } ->
          let* () = name_is bound deadline in
          let* () = name_is signer seller in
          Ok (validity_span, signer_span, accept_span)
      | _ ->
          error_at validity.Core.span malformed_core
            "FC06 Refund requires TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline) \
             then TRANSACTION_SIGNED_BY(Seller), in that order")
  | _ ->
      error_at validator.Core.span malformed_core
        "FC06 Refund body must be deadline REQUIRE, seller REQUIRE, then ACCEPT"

let checked_int span label value =
  if Z.sign value < 0 || not (Z.fits_int value) then
    error_at span parameter_error
      (Printf.sprintf "%s must be a bounded non-negative integer" label)
  else Ok (Z.to_int value)

let fragment_site name span : Fragment.site =
  { stable_name = name; loc = Runtime.backend_loc span }

let fragment_result span result =
  Result.map_error
    (fun error ->
      { Syntax.code = backend_failure; span;
        message = Fragment.error_code error ^ ": " ^ Fragment.error_message error })
    result

let compile_claim_plan ~filename ~source contract buyer digest =
  let span = contract.Core.span in
  if Bytes.length digest <> 32 then
    error_at span parameter_error
      "FC06 hashlock digest must be exactly 32 bytes (sha256)"
  else
    let* kind, selected = check_envelope contract in
    if kind <> Claim then
      error_at selected.Core.span envelope_error
        "FC06 FamilyHashlock sources compile the Claim validator"
    else
      let* buyer_parameter = parameter_at selected 0 "Buyer" Core.PaymentKeyHash in
      let* signer_span, accept_span = claim_body selected buyer_parameter in
      Ok
        { kind = Claim; contract; selected; filename; source;
          claim_policy = Some { buyer = Bytes.copy buyer; digest = Bytes.copy digest };
          refund_policy = None; signer_span; validity_span = None; accept_span }

let compile_refund_plan ~filename ~source contract seller deadline =
  let* kind, selected = check_envelope contract in
  if kind <> Refund then
    error_at selected.Core.span envelope_error
      "FC06 FamilyHashlockRefund sources compile the Refund validator"
  else
    let* seller_parameter =
      parameter_at selected 0 "Seller" Core.PaymentKeyHash
    in
    let* deadline_parameter =
      parameter_at selected 1 "Deadline" Core.PosixTime
    in
    let* validity_span, signer_span, accept_span =
      refund_body selected seller_parameter deadline_parameter
    in
    let* () =
      match checked_int validity_span "Deadline" deadline with
      | Ok _ -> Ok ()
      | Error error -> Error error
    in
    Ok
      { kind = Refund; contract; selected; filename; source;
        claim_policy = None;
        refund_policy = Some { seller = Bytes.copy seller; deadline };
        signer_span; validity_span = Some validity_span; accept_span }

let lower ?(d2_checks = false) plan =
  let accept_span = plan.accept_span in
  match plan.kind with
  | Claim ->
      let { buyer; digest } = Option.get plan.claim_policy in
      let* scope =
        fragment_result plan.selected.Core.span
          (Fragment.make_scope "adabasic-fc06-claim")
      in
      let* success =
        fragment_result accept_span
          (Fragment.unit_success ~scope
             ~site:(fragment_site "accept" accept_span))
      in
      let* signed =
        fragment_result plan.signer_span
          (Enrolled.signer_present_d2 ~bounds:Enrolled.bounds ~scope ~d2_checks
             ~context_var:"ctx"
             ~overflow_site:(fragment_site "signer-overflow" plan.signer_span)
             ~overflow_reject:
               "AdaBasic FC06 claim signatory list exceeds approved MAX 8"
             ~pkh:buyer
             ~site:(fragment_site "signer" plan.signer_span)
             ~reject:"AdaBasic FC06 claim buyer signer REQUIRE failed"
             ~success)
      in
      let* fragment =
        fragment_result plan.signer_span
          (Fragment.redeemer_hash_is_d2 ~scope ~context_var:"ctx" ~digest
             ~d2_checks
             ~site:(fragment_site "hashlock" plan.signer_span)
             ~reject:
               "AdaBasic FC06 claim: redeemer does not open the hashlock \
                (unknown HTLC action)"
             ~success:signed)
      in
      Ok
        ( Builder.program ~name:"FamilyHashlock-fc06-claim" ~params:[ "ctx" ]
            ~body:(Basic_spent_ref.guard ~d2_checks ~context_var:"ctx" (Fragment.term fragment)) (),
          fragment )
  | Refund ->
      let { seller; deadline } = Option.get plan.refund_policy in
      let validity_span = Option.get plan.validity_span in
      let* deadline = checked_int validity_span "Deadline" deadline in
      let* scope =
        fragment_result plan.selected.Core.span
          (Fragment.make_scope "adabasic-fc06-refund")
      in
      let* success =
        fragment_result accept_span
          (Fragment.unit_success ~scope
             ~site:(fragment_site "accept" accept_span))
      in
      let* signed =
        fragment_result plan.signer_span
          (Enrolled.signer_present_d2 ~bounds:Enrolled.bounds ~scope ~d2_checks
             ~context_var:"ctx"
             ~overflow_site:(fragment_site "signer-overflow" plan.signer_span)
             ~overflow_reject:
               "AdaBasic FC06 refund signatory list exceeds approved MAX 8"
             ~pkh:seller
             ~site:(fragment_site "signer" plan.signer_span)
             ~reject:"AdaBasic FC06 refund seller signer REQUIRE failed"
             ~success)
      in
      let* fragment =
        fragment_result validity_span
          (Fragment.validity_starts_at_or_after_d2 ~scope ~context_var:"ctx" ~d2_checks
             ~deadline
             ~site:(fragment_site "validity" validity_span)
             ~reject:"AdaBasic FC06 refund deadline not reached" ~success:signed)
      in
      Ok
        ( Builder.program ~name:"FamilyHashlockRefund-fc06-refund"
            ~params:[ "ctx" ] ~body:(Basic_spent_ref.guard ~d2_checks ~context_var:"ctx" (Fragment.term fragment)) (),
          fragment )

let backend_input plan program locs =
  { Input.program;
    source_files = [ { path = plan.filename; content = Some plan.source } ];
    field_strategy = Input.No_fields; language_id = "adabasic";
    language_version = "fc06-family";
    purpose = Some Cabol_kernel.Script_context.Spending;
    source_map_locs = Some locs }

let backend_config () =
  let config = Config.default () in
  { config with
    language_id = "adabasic"; language_version = "fc06-family";
    compiler_version = "adabasic-fc06-family";
    deterministic_seed = "adabasic-fc06-family";
    emit_source_map = true; residual_mode = Some Artifacts.Residual }

let compile_plan ?requested_optimization plan =
  (* D2 (user decision 2026-11-05): the decided kind checks ride the
     level, like the policy's D2 bit. *)
  let d2_checks =
    Cabol_common.Check_policy.d2_checks_wanted requested_optimization
  in
  let* program, fragment = lower ~d2_checks plan in
  let* explicit =
    fragment_result plan.selected.Core.span
      (Fragment.to_source_map_locs ~output_file:(plan.filename ^ ".uplc") fragment)
  in
  let program, locs =
    Runtime.Cps_spans.attach_program
      ~program_loc:(Runtime.Cps_spans.loc_of_span plan.selected.Core.span)
      ~explicit ~filename:plan.filename ~source:plan.source program
  in
  let outcome =
    Compile.compile_from_cps ?requested_optimization (backend_config ()) (backend_input plan program locs)
  in
  match outcome.artifacts with
  | Some artifacts -> Ok { plan; artifacts }
  | None ->
      let detail =
        String.concat "\n"
          (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics)
      in
      error_at plan.selected.Core.span backend_failure
        (if detail = "" then "FC06 backend produced no artifact"
         else "FC06 backend produced no artifact: " ^ detail)

let compile_claim_source_with ~requested_optimization ~filename ~source ~buyer ~digest =
  safe { Syntax.start = { filename; line = 1; column = 0 };
         stop = { filename; line = 1; column = 0 } }
    (fun () ->
      let* contract = Basic_check.check_source ~skip_single_validator_rule:true ~filename source in
      let* plan = compile_claim_plan ~filename ~source contract buyer digest in
      compile_plan ?requested_optimization plan)

let compile_claim_source ~filename ~source ~buyer ~digest =
  compile_claim_source_with ~requested_optimization:None ~filename ~source ~buyer ~digest

let compile_refund_source_with ~requested_optimization ~filename ~source ~seller ~deadline =
  safe { Syntax.start = { filename; line = 1; column = 0 };
         stop = { filename; line = 1; column = 0 } }
    (fun () ->
      let* contract = Basic_check.check_source ~skip_single_validator_rule:true ~filename source in
      let* plan = compile_refund_plan ~filename ~source contract seller deadline in
      compile_plan ?requested_optimization plan)

let compile_refund_source ~filename ~source ~seller ~deadline =
  compile_refund_source_with ~requested_optimization:None ~filename ~source ~seller ~deadline

let compile_outcome compiled =
  { Compile.artifacts = Some compiled.artifacts; diagnostics = [] }

let evaluate_data compiled data =
  safe compiled.plan.selected.Core.span (fun () ->
      Ok (Eval_reference.evaluate_validator_with_data compiled.artifacts data))
