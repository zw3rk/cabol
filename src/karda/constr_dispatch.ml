(** Neutral Constr-redeemer dispatcher for typed checked plans.

    Parameterized by datum field order, Constr tags/arities, and per-arm
    operators. Does not inspect source text, file names, policy names, action
    spellings, case ids, or expected outcomes. Callers supply a plan already
    validated from typed projections and declared record order.

    Datum and redeemer field reads are owned by each arm body so an unused
    sibling field may be type-malformed without rejecting the selected arm. *)

module F = Cabol_backend.Residual_sc_fragment
module E = Cabol_backend.Enrolled_sc_fragment
module S = Syntax

type site = F.site

type element = F.datum_element

type field = {
  index : int;
  element : element;
  site : site;
  reject : string;
}

(** The non-redeemer side of a [Payload_eq]. Element agreement against the
    redeemer field is checked by the plan builder ({!Constr_case_impl});
    lowering trusts it the way it trusts every op index. *)
type payload_operand =
  | Datum_field of field
  | Int_literal of int
  | Bytes_literal of bytes

type op =
  | Signer_bound of { field : field; site : site; reject : string }
  | Validity_ge of { field : field; site : site; reject : string }
  | Validity_gt of { field : field; site : site; reject : string }
  | Paid_bound of {
      beneficiary : field;
      minimum : field;
      site : site;
      reject : string;
    }
  | Sha256_eq of {
      preimage : field; (* redeemer field *)
      digest : field; (* datum field *)
      site : site;
      reject : string;
    }
  | Payload_eq of {
      redeemer : field;
          (** Exactly one side of the comparison is the redeemer payload
              bind; the source's operand order is normalized away here. *)
      operand : payload_operand;
      site : site;
      reject : string;
    }

type arm = {
  constr_tag : int;
  constr_arity : int;
  constr_site : site;
  redeemer_fields : field list;
      (** Bound before [ops], in index order. *)
  ops : op list;
  terminal_site : site;
  validated_program : Syntax.program;
      (** Narrowing-validated Syntax.program body; not Typed.checked_program. *)
}

type plan = {
  context_var : string;
  scope_id : string;
  datum_constr_tag : int;
  datum_constr_arity : int;
  datum_guard_site : site;
  datum_guard_reject : string;
  projection_site : site;
  dispatch_site : site;
  reject : string;
  arms : arm list;
}

let ( let* ) = Result.bind

let unit_success ~scope ~site = F.unit_success ~scope ~site

(* The binder maps are built from the very [field] values the ops carry
   ([bind_redeemer_fields] / [bind_datum_fields] / [datum_fields_used]), so
   every op index must resolve. A miss means a caller assembled an arm whose
   op references a field the arm never binds: name the side and index
   instead of the bare [Not_found] a [List.assoc] would raise (DEF-J-05). *)
let binder_of ~role ~index binders =
  match List.assoc_opt index binders with
  | Some var -> var
  | None ->
      invalid_arg
        (Printf.sprintf
           "karda constr-dispatch: op references %s field index %d that the \
            arm does not bind (internal plan invariant broken)"
           role index)

(** Every op reads the already decoded context.

    The previous shape called the scope/context-var readers once per leg,
    and each decoding leg re-decoded ScriptContext on its way to TxInfo. The
    arms are now built inside the decoded context nested in
    {!F.with_spending_datum_checked_in_context}, so the signer, validity and
    paid legs project from the decoded signatories, validity range and
    outputs instead. The bound comparisons ([Sha256_eq], [Payload_eq]) only
    compare already bound values and emit no decode; they run inside the
    same context so op order — and which check fires first — is unchanged.
    The shared envelope already performs the purpose gate and the
    ScriptContext/TxInfo shape checks once before dispatch, so no check is
    lost and no decode is added on any path. Sites, rejects, op order and
    binder names are unchanged. *)
let rec lower_ops ~context ~redeemer_binders ~datum_binders
    success =
  function
  | [] -> Ok success
  | Signer_bound { field; site; reject } :: rest ->
      let* inner =
        lower_ops ~context ~redeemer_binders ~datum_binders
          success rest
      in
      let pkh_var = binder_of ~role:"datum" ~index:field.index datum_binders in
      E.signer_present_bound_in_context ~d2_checks:false ~bounds:E.bounds
        ~overflow_site:{ site with stable_name = site.stable_name ^ "-overflow" }
        ~overflow_reject:"tx.signatories length exceeds the enrolled bound"
        ~context ~pkh_var ~site ~reject ~success:inner ()
  | Validity_ge { field; site; reject } :: rest ->
      let* inner =
        lower_ops ~context ~redeemer_binders ~datum_binders
          success rest
      in
      let deadline_var =
        binder_of ~role:"datum" ~index:field.index datum_binders
      in
      F.validity_starts_at_or_after_bound_in_context ~context ~deadline_var
        ~site ~reject ~success:inner
  | Validity_gt { field; site; reject } :: rest ->
      let* inner =
        lower_ops ~context ~redeemer_binders ~datum_binders
          success rest
      in
      let deadline_var =
        binder_of ~role:"datum" ~index:field.index datum_binders
      in
      F.validity_starts_after_bound_in_context ~context ~deadline_var ~site
        ~reject ~success:inner
  | Paid_bound { beneficiary; minimum; site; reject } :: rest ->
      let* inner =
        lower_ops ~context ~redeemer_binders ~datum_binders
          success rest
      in
      let beneficiary_var =
        binder_of ~role:"datum" ~index:beneficiary.index datum_binders
      in
      let minimum_var =
        binder_of ~role:"datum" ~index:minimum.index datum_binders
      in
      let role suffix : F.site =
        { site with stable_name = site.stable_name ^ "-" ^ suffix }
      in
      E.bounded_value_paid_to_at_least_bound_in_context ~bounds:E.bounds ~context
        ~beneficiary_var ~minimum_var
        ~loop_site:(role "loop") ~projection_site:(role "projection")
        ~filter_site:(role "filter") ~sum_site:(role "sum")
        ~threshold_site:(role "threshold") ~overflow_site:(role "overflow")
        ~reject
        ~overflow_reject:"karda constr-dispatch: too many paid outputs"
        ~success:inner
  | Sha256_eq { preimage; digest; site; reject } :: rest ->
      let* inner =
        lower_ops ~context ~redeemer_binders ~datum_binders
          success rest
      in
      let preimage_var =
        binder_of ~role:"redeemer" ~index:preimage.index redeemer_binders
      in
      let digest_var =
        binder_of ~role:"datum" ~index:digest.index datum_binders
      in
      F.sha2_256_bound_equals_in_context ~context ~preimage_var ~digest_var
        ~site ~reject ~success:inner
  | Payload_eq { redeemer; operand; site; reject } :: rest ->
      let* inner =
        lower_ops ~context ~redeemer_binders ~datum_binders
          success rest
      in
      let left_var =
        binder_of ~role:"redeemer" ~index:redeemer.index redeemer_binders
      in
      (* The element agreement between [redeemer] and [operand] is a plan
         invariant owned by the builder; a miss here is the same class of
         internal breakage as an unbound op index (DEF-J-05), not a source
         diagnostic. *)
      match (redeemer.element, operand) with
      | Datum_int, Datum_field other ->
          let right_var =
            binder_of ~role:"datum" ~index:other.index datum_binders
          in
          F.bound_int_equal_in_context ~context ~left_var
            ~right:(`Bound right_var) ~site ~reject ~success:inner
      | Datum_int, Int_literal n ->
          F.bound_int_equal_in_context ~context ~left_var ~right:(`Literal n)
            ~site ~reject ~success:inner
      | Datum_bytes, Datum_field other ->
          let right_var =
            binder_of ~role:"datum" ~index:other.index datum_binders
          in
          F.bound_bytes_equal_in_context ~context ~left_var
            ~right:(`Bound right_var) ~site ~reject ~success:inner
      | Datum_bytes, Bytes_literal b ->
          F.bound_bytes_equal_in_context ~context ~left_var
            ~right:(`Literal b) ~site ~reject ~success:inner
      | (Datum_int, Bytes_literal _ | Datum_bytes, Int_literal _) ->
          invalid_arg
            "karda constr-dispatch: Payload_eq operand element disagrees with \
             the redeemer field element (internal plan invariant broken)"

(** Bind the arm's redeemer fields from the already decoded context.

    The previous shape called {!F.with_redeemer_field} once per field, and
    each call re-decoded ScriptContext on its way to the redeemer. The arms
    are now built inside the decoded context nested in
    {!F.with_spending_datum_checked_in_context}, so each field projects
    from the decoded redeemer value instead. Binder names are unchanged. *)
let rec bind_redeemer_fields ~context fields body =
  match fields with
  | [] -> body []
  | field :: rest ->
      F.with_redeemer_field_in_context ~context ~index:field.index
        ~element:field.element ~site:field.site ~reject:field.reject
        ~body:(fun binder ->
          bind_redeemer_fields ~context rest (fun binders ->
              body ((field.index, binder) :: binders)))

(** Bind the arm's datum fields from the shared decoded datum.

    The previous shape called {!F.with_datum_field} once per field, and
    each call re-walked ScriptContext to ScriptInfo to the Maybe datum to
    the datum constructor. The arms are now built inside the one
    {!F.with_spending_datum_checked_in_context} envelope, so each field
    projects from the once-decoded field list instead. The envelope carries
    the single shared explicit Nothing rejection next to its Just test.
    Binder names are unchanged. *)
let rec bind_datum_fields ~datum fields body =
  match fields with
  | [] -> body []
  | field :: rest ->
      F.with_datum_field_in_decoded ~d2_checks:false ~datum ~index:field.index
        ~element:field.element ~site:field.site ~reject:field.reject
        ~body:(fun binder ->
          bind_datum_fields ~datum rest (fun binders ->
              body ((field.index, binder) :: binders)))

let datum_fields_used (arm : arm) =
  let add acc field =
    if List.exists (fun (f : field) -> f.index = field.index) acc then acc
    else field :: acc
  in
  List.fold_left
    (fun acc op ->
      match op with
      | Signer_bound { field; _ }
      | Validity_ge { field; _ }
      | Validity_gt { field; _ } ->
          add acc field
      | Paid_bound { beneficiary; minimum; _ } ->
          add (add acc beneficiary) minimum
      | Sha256_eq { digest; _ } -> add acc digest
      | Payload_eq { operand = Datum_field f; _ } -> add acc f
      | Payload_eq { operand = Int_literal _ | Bytes_literal _; _ } -> acc)
    [] arm.ops
  |> List.sort (fun (a : field) b -> compare a.index b.index)

let lower_arm ~scope ~context ~datum (arm : arm) =
  let* done_ =
    unit_success ~scope ~site:arm.terminal_site
  in
  let datum_fields = datum_fields_used arm in
  bind_datum_fields ~datum datum_fields (fun datum_binders ->
      bind_redeemer_fields ~context arm.redeemer_fields
        (fun redeemer_binders ->
          lower_ops ~context ~redeemer_binders ~datum_binders
            done_
            arm.ops))

let build_fragment (plan : plan) : (F.fragment, F.error) result =
  let* scope = F.scope plan.scope_id in
  (* Purpose gate -> one Maybe/datum envelope (Maybe Just plus one explicit
     Nothing rejection, datum tag, exact arity, fields bound once) ->
     context/TxInfo decode -> dispatch -> per-arm field reads. The single
     checked envelope performs the outer guard's checks once, so the legacy
     separate {!F.guard_spending_datum_constr} is gone: keeping it would
     repeat the Maybe arity, datum arity, Just and tag checks on every path.
     The envelope rejects a malformed datum before any TxInfo decode. Its
     shared Nothing predicate covers every arm that projects datum fields;
     arms that project no datum field (unknown redeemer tags) carry no
     per-arm Nothing test. Reject messages are unchanged. *)
  F.with_spending_datum_checked_in_context ~d2_checks:false ~scope
    ~context_var:plan.context_var ~constr_tag:plan.datum_constr_tag
    ~constr_arity:plan.datum_constr_arity ~envelope_site:plan.datum_guard_site
    ~envelope_reject:plan.datum_guard_reject
    ~decoder_use_site:plan.projection_site
    ~stable_projection_site:(Some plan.projection_site)
    ~context_reject:plan.reject
    ~body:(fun datum context ->
      let* branches =
        List.fold_left
          (fun acc (arm : arm) ->
            let* reversed = acc in
            let* branch =
              lower_arm ~scope ~context ~datum
                arm
            in
            Ok
              ({ F.constr_tag = arm.constr_tag;
                 constr_arity = arm.constr_arity;
                 constr_site = arm.constr_site;
                 constr_branch = branch }
              :: reversed))
          (Ok []) plan.arms
      in
      let branches = List.rev branches in
      F.dispatch_redeemer_constr_in_context ~context ~branches
        ~dispatch_site:plan.dispatch_site ~reject:plan.reject)

let outcome_of_fragment_error ~(site : site) (error : F.error) :
    Cabol_backend.Compile.compile_outcome =
  let primary : Cabol_backend.Diagnostic.loc =
    { filename = site.loc.filename;
      line_start = site.loc.line_start;
      line_end = site.loc.line_end;
      col_start = site.loc.col_start;
      col_end = site.loc.col_end }
  in
  { Cabol_backend.Compile.artifacts = None;
    diagnostics =
      [ Cabol_backend.Diagnostic.error ~code:(F.error_code error)
          ~message:("karda constr-dispatch: " ^ F.error_message error)
          ~primary ~language_id:"karda"
          ~origin:Cabol_backend.Diagnostic.Lowering () ] }

let compile_plan_with ?requested_optimization ~path ~name (plan : plan) :
    Cabol_backend.Compile.compile_outcome =
  match build_fragment plan with
  | Error error ->
      outcome_of_fragment_error ~site:plan.dispatch_site error
  | Ok fragment -> (
      match F.to_source_map_locs ~output_file:(path ^ ".uplc") fragment with
      | Error error ->
          outcome_of_fragment_error ~site:plan.dispatch_site error
      | Ok locs ->
          let program =
            Cabol_backend.Cps_builder.program ~name ~params:[ plan.context_var ]
              ~body:(F.term fragment) ()
          in
          let config =
            let c = Cabol_backend.Backend_config.default () in
            { c with
              language_id = "karda";
              language_version = "0.0.0";
              pretty = true;
              emit_source_map = true;
              residual_mode = Some Cabol_backend.Backend_artifacts.Residual }
          in
          let input : Cabol_backend.Backend_input.t =
            { program;
              source_files = [ { path; content = None } ];
              field_strategy = No_fields;
              language_id = "karda";
              language_version = "0.0.0";
              purpose = Some Cabol_kernel.Script_context.Spending;
              source_map_locs = Some { locs with use_locs = []; use_site_names = [] } }
          in
          Cabol_backend.Compile.compile_from_cps ?requested_optimization config input)
let compile_plan ~path ~name __p1 =
  compile_plan_with ~path ~name __p1

