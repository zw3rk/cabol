(** FC05 claim/cancel action-dispatch family port — public compile route.

    Recognizes the frozen typed-Horn dispatch shape and lowers it to ONE
    residual UPLC through the shared backend fragments — the same public
    fragment API the C6b flagship compiler uses, but parameterized by the
    source's own facts and comparisons instead of the retained canonical
    fixture:

      - integer redeemer action dispatch
        ([Fragment.dispatch_redeemer_int_in_context]): the claim tag selects
        the claim branch, the cancel tag the cancel branch, and any other
        integer or a malformed redeemer rejects;
      - claim branch: beneficiary signed ∧ paid-to-beneficiary ≥ minimum ∧
        validity ≥ deadline;
      - cancel branch: custodian signed.

    The recognizer is deliberately strict (fail-closed): the program must
    state the whole frozen skeleton — the twelve declarations, the four facts,
    and the four rules in the canonical goal order — with only the atoms,
    tags, minimum, and deadline free. Anything else that still carries the
    [selected_claim]/[selected_cancel] marker is refused with a located
    diagnostic rather than silently lowered. *)

module Backend = Cabol_backend
module Fragment = Backend.Residual_sc_fragment

let language_id = "cardalog"
let language_version = "0.0.0"
let scope_name = "cardalog-fc05-dispatch-family"
let seed = "cardalog-fc05-dispatch-family-v1"

type error = { code : string; span : Syntax.span; message : string }

let error code span message = Error { code; span; message }

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let program_error (e : error) : Backend.Compile.compile_outcome =
  let column value = max 0 (value - 1) in
  let primary =
    {
      Backend.Diagnostic.filename = e.span.start_pos.filename;
      line_start = e.span.start_pos.line;
      line_end = e.span.end_pos.line;
      col_start = column e.span.start_pos.column;
      col_end = column e.span.end_pos.column;
    }
  in
  {
    Backend.Compile.artifacts = None;
    diagnostics =
      [
        Backend.Diagnostic.error ~code:e.code ~message:e.message ~primary
          ~origin:Backend.Diagnostic.Lowering ~language_id ();
      ];
  }

let source_loc (span : Syntax.span) : Cabol_common.Ast.loc =
  let column value = max 0 (value - 1) in
  { filename = span.start_pos.filename; line_start = span.start_pos.line;
    line_end = span.end_pos.line; col_start = column span.start_pos.column;
    col_end = column span.end_pos.column }

let site stable_name span : Fragment.site = { Fragment.stable_name; loc = source_loc span }

(* ---------- checked-program views ---------- *)

let rules (program : Checked.program) =
  List.filter_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Rule rule -> Some rule
      | Checked.Predicate _ | Checked.Fact _ | Checked.Query _ -> None)
    program

let facts (program : Checked.program) pred =
  List.filter_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Fact atom when atom.predicate = pred -> Some atom
      | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
    program

let find_declaration (program : Checked.program) name =
  List.find_opt
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Predicate declaration -> declaration.name = name
      | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> false)
    program

let head_name (rule : Checked.rule) = rule.head.predicate

let rule_for program name span =
  match List.find_opt (fun (r : Checked.rule) -> head_name r = name) (rules program) with
  | Some rule -> Ok rule
  | None ->
      error "CLOG-E2772" span
        (Printf.sprintf "FC05 dispatch port: rule `%s` is missing" name)

let int_of_term (term : Checked.term) =
  match term.source with
  | Syntax.Integer_literal value ->
      if Z.sign value < 0 || Z.compare value (Z.of_int max_int) > 0 then None
      else Some (Z.to_int value)
  | _ -> None

let atom_name (term : Checked.term) =
  match term.source with Syntax.Atom name -> Some name | _ -> None

let term_var (term : Checked.term) =
  match term.source with Syntax.Variable name -> Some name | _ -> None

let plain_goal (goal : Checked.goal) =
  (not goal.negated) && Option.is_none goal.aggregate && Option.is_none goal.comparison

(* ---------- shape validation ---------- *)

(** The dispatch marker: both branch-selection rules are present. A program
    carrying the marker is either compiled by this port or refused by it. *)
let is_dispatch_port (program : Checked.program) =
  let heads = List.map (fun (r : Checked.rule) -> head_name r) (rules program) in
  List.mem "selected_claim" heads && List.mem "selected_cancel" heads

(** The canonical declaration table: name, argument (type, mode), determinism.
    The multiplicity is [Set] throughout (the parser grammar admits no other). *)
let canonical_declarations =
  [ ("tx_signatory", [ (`Pkh, `Out) ], `Nondet);
    ("tx_redeemer_int", [ (`Integer, `Out) ], `Semidet);
    ("claim_tag", [ (`Integer, `In) ], `Semidet);
    ("cancel_tag", [ (`Integer, `In) ], `Semidet);
    ("beneficiary", [ (`Pkh, `In) ], `Semidet);
    ("custodian", [ (`Pkh, `In) ], `Semidet);
    ("tx_validity_lower", [ (`Integer, `Out) ], `Semidet);
    ("tx_output", [ (`Pkh, `Out); (`Integer, `Out) ], `Nondet);
    ("selected_claim", [ (`Integer, `Out) ], `Semidet);
    ("selected_cancel", [ (`Integer, `Out) ], `Semidet);
    ("fc05_claim", [ (`Integer, `Out); (`Integer, `Out) ], `Semidet);
    ("fc05_cancel", [ (`Pkh, `Out) ], `Semidet) ]

let expected_typ = function
  | `Integer -> Checked.Integer
  | `Pkh -> Checked.Named "payment_key_hash"

let expected_mode = function `In -> Checked.In | `Out -> Checked.Out

let expected_determinism = function
  | `Nondet -> Checked.Nondet
  | `Semidet -> Checked.Semidet

let validate_declaration program ~fallback (name, arguments, determinism) =
  match find_declaration program name with
  | Some { form = Checked.Predicate declaration; span; _ } -> (
      match List.map (fun (a : Checked.declaration_argument) -> a.typ, a.mode)
             declaration.arguments
            with
      | checked_args
        when checked_args
             = List.map (fun (t, m) -> (expected_typ t, expected_mode m)) arguments
             && declaration.determinism = expected_determinism determinism
             && declaration.multiplicity = Checked.Set
              && declaration.source.name.node = name ->
          Ok span
      | _ ->
          error "CLOG-E2770" span
            (Printf.sprintf
               "FC05 dispatch port: declaration `%s` does not match the frozen \
                family shape" name))
  | Some { span; _ } ->
      error "CLOG-E2770" span
        (Printf.sprintf "FC05 dispatch port: `%s` is not a predicate declaration" name)
  | None ->
      error "CLOG-E2770" fallback
        (Printf.sprintf "FC05 dispatch port: declaration `%s` is missing" name)

(** The unary facts under [pred], exactly one. *)
let single_fact program pred span =
  match facts program pred with
  | [ atom ] -> Ok atom
  | _ ->
      error "CLOG-E2771" span
        (Printf.sprintf
           "FC05 dispatch port: expected exactly one `%s` fact in the family \
            shape" pred)

let integer_fact program pred span =
  let* atom = single_fact program pred span in
  match atom.arguments with
  | [ term ] -> (
      match int_of_term term with
      | Some value -> Ok (value, term.span)
      | None ->
          error "CLOG-E2773" term.span
            (Printf.sprintf
               "FC05 dispatch port: `%s` fact must be a nonnegative machine \
                integer" pred))
  | _ ->
      error "CLOG-E2771" atom.span
        (Printf.sprintf "FC05 dispatch port: `%s` fact must be unary" pred)

let pkh_fact program pred span =
  let* atom = single_fact program pred span in
  match atom.arguments with
  | [ term ] -> (
      match atom_name term with
      | Some name when name <> "" -> Ok name
      | _ ->
          error "CLOG-E2771" term.span
          (Printf.sprintf
             "FC05 dispatch port: `%s` fact must name one payment key hash \
              atom" pred))
  | _ ->
      error "CLOG-E2771" atom.span
        (Printf.sprintf "FC05 dispatch port: `%s` fact must be unary" pred)

(** [selected_X(A) :- tx_redeemer_int(A), tag_X(A).] *)
let validate_selection_rule (rule : Checked.rule) tag_predicate =
  let head_var () =
    match rule.head.arguments with
    | [ term ] -> (
        match term_var term with
        | Some name -> Ok name
        | None ->
            error "CLOG-E2772" rule.head.span
              (Printf.sprintf
                 "FC05 dispatch port: `%s` head must carry one variable"
                 rule.head.predicate))
    | _ ->
        error "CLOG-E2772" rule.head.span
          (Printf.sprintf "FC05 dispatch port: `%s` head must be unary"
             rule.head.predicate)
  in
  let goal_var (goal : Checked.goal) =
    match goal.atom.arguments with
    | [ term ] -> (
        match term_var term with
        | Some name -> Ok name
        | None ->
            error "CLOG-E2772" goal.span
              (Printf.sprintf
                 "FC05 dispatch port: `%s` body goal must carry one variable"
                 goal.atom.predicate))
    | _ ->
        error "CLOG-E2772" goal.span
          (Printf.sprintf "FC05 dispatch port: `%s` body goal must be unary"
             goal.atom.predicate)
  in
  let* action = head_var () in
  match rule.body with
  | [ redeemer; tag ]
    when plain_goal redeemer && plain_goal tag
         && redeemer.atom.predicate = "tx_redeemer_int"
         && tag.atom.predicate = tag_predicate ->
      let* bound = goal_var redeemer in
      let* checked = goal_var tag in
      if bound = action && checked = action then Ok rule
      else
        error "CLOG-E2772" rule.span
          (Printf.sprintf
             "FC05 dispatch port: `%s` rule must pass one shared action \
              variable through tx_redeemer_int and %s"
             rule.head.predicate tag_predicate)
  | _ ->
      error "CLOG-E2772" rule.span
        (Printf.sprintf
           "FC05 dispatch port: `%s` rule must be `%s(A) :- tx_redeemer_int(A), \
            %s(A).` with the canonical goal order"
           rule.head.predicate rule.head.predicate tag_predicate)

(** [fc05_claim(Paid, Lower) :- selected_claim(A), beneficiary(Ben),
      tx_signatory(Ben), sum(tx_output(Ben, Amount), Amount, Paid),
      Paid >= Minimum, tx_validity_lower(Lower), Lower >= Deadline.] *)
type claim_legs = {
  claim_rule : Checked.rule;
  signer_goal : Checked.goal;
  aggregate_goal : Checked.goal;
  payout_comparison : Checked.goal;
  validity_goal : Checked.goal;
  validity_comparison : Checked.goal;
  minimum : int;
  deadline : int;
}

let validate_claim_rule (rule : Checked.rule) =
  match rule.body with
  | [ selection; beneficiary; signer; aggregate; payout; validity; deadline ]
    when plain_goal selection && plain_goal beneficiary && plain_goal signer
         && plain_goal validity
         && Option.is_some aggregate.aggregate
         && Option.is_some payout.comparison
         && Option.is_some deadline.comparison
         && selection.atom.predicate = "selected_claim"
         && beneficiary.atom.predicate = "beneficiary"
         && signer.atom.predicate = "tx_signatory"
         && validity.atom.predicate = "tx_validity_lower" -> (
      match
        ( beneficiary.atom.arguments,
          signer.atom.arguments,
          aggregate.aggregate,
          payout.comparison,
          validity.atom.arguments,
          deadline.comparison )
      with
      | ( [ ben_term ], [ signer_term ],
          Some (Checked.Sum { result; _ }),
          Some { operator = Syntax.Greater_equal; left = payout_left; right = payout_right; _ },
          [ lower_term ],
          Some { operator = Syntax.Greater_equal; left = deadline_left; right = deadline_right; _ } )
        when term_var ben_term = term_var signer_term
             && term_var ben_term <> None
             && term_var lower_term <> None
             && term_var payout_left <> None
             && term_var deadline_left <> None
             && aggregate.atom.predicate = "tx_output"
             && List.length aggregate.atom.arguments = 2 -> (
          match term_var payout_left, term_var result with
          | Some payout_var, Some result_var when payout_var = result_var -> (
              match int_of_term payout_right, int_of_term deadline_right with
              | Some minimum, Some deadline_bound -> (
                  match term_var deadline_left with
                  | Some deadline_var when Some deadline_var = term_var lower_term ->
                      Ok
                        { claim_rule = rule; signer_goal = signer;
                          aggregate_goal = aggregate; payout_comparison = payout;
                          validity_goal = validity; validity_comparison = deadline;
                          minimum; deadline = deadline_bound }
                  | _ ->
                      error "CLOG-E2772" deadline.span
                        "FC05 dispatch port: the claim deadline comparison must \
                         range over the tx_validity_lower variable")
              | _ ->
                  error "CLOG-E2772" payout.span
                    "FC05 dispatch port: the claim bounds must be nonnegative \
                     machine integers (`Paid >= N`, `Lower >= D`)")
          | _ ->
              error "CLOG-E2772" payout.span
                "FC05 dispatch port: the claim payout comparison must compare \
                 the sum result variable against an integer literal")
      | _ ->
          error "CLOG-E2772" rule.span
            "FC05 dispatch port: the fc05_claim rule does not match the frozen \
             family shape (shared beneficiary/tx_signatory variable, \
             sum(tx_output(Ben, Amount)), Paid >= N, tx_validity_lower(Lower), \
             Lower >= D)")
  | _ ->
      error "CLOG-E2772" rule.span
        "FC05 dispatch port: the fc05_claim rule must state the seven canonical \
         goals in order (selected_claim, beneficiary, tx_signatory, \
         sum(tx_output), Paid >= N, tx_validity_lower, Lower >= D)"

(** [fc05_cancel(Pkh) :- selected_cancel(A), custodian(Pkh), tx_signatory(Pkh).] *)
let validate_cancel_rule (rule : Checked.rule) =
  match rule.body with
  | [ selection; custodian; signer ]
    when plain_goal selection && plain_goal custodian && plain_goal signer
         && selection.atom.predicate = "selected_cancel"
         && custodian.atom.predicate = "custodian"
         && signer.atom.predicate = "tx_signatory" -> (
      match (custodian.atom.arguments, signer.atom.arguments) with
      | [ cust_term ], [ signer_term ] when term_var cust_term = term_var signer_term ->
          Ok (rule, signer)
      | _ ->
          error "CLOG-E2772" rule.span
            "FC05 dispatch port: the fc05_cancel rule must check the custodian \
             variable against tx_signatory")
  | _ ->
      error "CLOG-E2772" rule.span
        "FC05 dispatch port: the fc05_cancel rule must state the three canonical \
         goals in order (selected_cancel, custodian, tx_signatory)"

(** Exactly the four canonical rules — no extra rule may ride along. *)
let validate_rule_set program span =
  match List.map (fun (r : Checked.rule) -> head_name r) (rules program) with
  | [ "selected_claim"; "selected_cancel"; "fc05_claim"; "fc05_cancel" ] -> Ok ()
  | names ->
      error "CLOG-E2772" span
        (Printf.sprintf
           "FC05 dispatch port: the family shape states exactly the four rules \
            selected_claim, selected_cancel, fc05_claim, fc05_cancel (found: %s)"
           (String.concat ", " names))

(** Exactly the four canonical facts — no extra fact may ride along. *)
let validate_fact_set program span =
  let names =
    List.filter_map
      (fun (statement : Checked.statement) ->
        match statement.form with
        | Checked.Fact atom -> Some atom.predicate
        | Checked.Predicate _ | Checked.Rule _ | Checked.Query _ -> None)
      program
  in
  match names with
  | [ "claim_tag"; "cancel_tag"; "beneficiary"; "custodian" ] -> Ok ()
  | _ ->
      error "CLOG-E2771" span
        (Printf.sprintf
           "FC05 dispatch port: the family shape states exactly the four facts \
            claim_tag, cancel_tag, beneficiary, custodian (found: %s)"
           (String.concat ", " names))

(* ---------- lowering ---------- *)

let fragment_failure span label fragment_error =
  error "CLOG-E2775" span
    (Printf.sprintf "%s: %s: %s" label (Fragment.error_code fragment_error)
       (Fragment.error_message fragment_error))

type dispatch = {
  claim_tag : int;
  cancel_tag : int;
  beneficiary : string;
  custodian : string;
  minimum : int;
  deadline : int;
  program : Cabol_cps.Cps_ast.program;
  source_map_locs : Backend.Backend_input.source_map_locs;
}

let build_dispatch program (claim : claim_legs)
    ((cancel_rule : Checked.rule), (cancel_signer : Checked.goal))
    ~(claim_selection : Checked.rule) ~claim_tag ~cancel_tag ~beneficiary ~custodian
    span =
  let* scope =
    match Fragment.make_scope scope_name with
    | Ok scope -> Ok scope
    | Error e -> fragment_failure span "FC05 dispatch scope" e
  in
  let projection_span =
    match find_declaration program "tx_redeemer_int" with
    | Some { span = declaration_span; _ } -> declaration_span
    | None -> claim_selection.span
  in
  let projection_site = site "fc05_dispatch_projection" projection_span in
  let dispatch_site = site "fc05_dispatch" claim_selection.span in
  let* fragment =
    match
      Fragment.with_decoded_context ~purpose:Fragment.Guard_spending ~scope
        ~context_var:"ctx" ~decoder_use_site:projection_site
        ~stable_projection_site:(Some projection_site)
        ~reject:"FC05 dispatch: redeemer action is unknown or malformed"
        ~body:(fun context ->
          let* claim_finish =
            match
              Fragment.unit_success ~scope
                ~site:(site "fc05_claim_finish" claim.claim_rule.head.span)
            with
            | Ok fragment -> Ok fragment
            | Error e -> Error e
          in
          let* claim_validity =
            match
              Fragment.validity_starts_at_or_after_in_context ~context
                ~deadline:claim.deadline
                ~site:(site "fc05_claim_validity" claim.validity_comparison.span)
                ~reject:"FC05 claim: validity is before the deadline"
                ~success:claim_finish
            with
            | Ok fragment -> Ok fragment
            | Error e -> Error e
          in
          let* claim_paid =
            match
              Fragment.bounded_value_paid_to_at_least_in_context ~context
                ~beneficiary_credential:(Bytes.of_string beneficiary)
                ~minimum:claim.minimum ?max_outputs:None
                ~loop_site:(site "fc05_claim_paid_loop" claim.aggregate_goal.span)
                ~projection_site:
                  (site "fc05_claim_output_projection" claim.aggregate_goal.span)
                ~filter_site:
                  (site "fc05_claim_beneficiary_filter" claim.aggregate_goal.span)
                ~sum_site:(site "fc05_claim_paid_sum" claim.aggregate_goal.span)
                ~threshold_site:
                  (site "fc05_claim_paid_threshold" claim.payout_comparison.span)
                ~overflow_site:
                  (site "fc05_claim_paid_overflow" claim.payout_comparison.span)
                ~reject:"FC05 claim: paid to beneficiary is below the minimum"
                ~overflow_reject:"FC05 claim: output walk exceeded its bound"
                ~success:claim_validity
            with
            | Ok fragment -> Ok fragment
            | Error e -> Error e
          in
          let* claim_branch =
            match
              Fragment.signer_present_in_context ~context
                ~pkh:(Bytes.of_string beneficiary)
                ~site:(site "fc05_claim_signer" claim.signer_goal.span)
                ~reject:"FC05 claim: beneficiary did not sign" ~success:claim_paid ()
            with
            | Ok fragment -> Ok fragment
            | Error e -> Error e
          in
          let* cancel_finish =
            match
              Fragment.unit_success ~scope
                ~site:(site "fc05_cancel_finish" cancel_rule.head.span)
            with
            | Ok fragment -> Ok fragment
            | Error e -> Error e
          in
          let* cancel_branch =
            match
              Fragment.signer_present_in_context ~context
                ~pkh:(Bytes.of_string custodian)
                ~site:(site "fc05_cancel_signer" cancel_signer.span)
                ~reject:"FC05 cancel: custodian did not sign" ~success:cancel_finish
                ()
            with
            | Ok fragment -> Ok fragment
            | Error e -> Error e
          in
          Fragment.dispatch_redeemer_int_in_context ~context ~first_tag:claim_tag
            ~first_branch_site:(site "fc05_claim_branch" claim.claim_rule.span)
            ~first_branch:claim_branch ~second_tag:cancel_tag
            ~second_branch_site:(site "fc05_cancel_branch" cancel_rule.span)
            ~second_branch:cancel_branch ~dispatch_site
            ~reject:"FC05 dispatch: redeemer action is unknown or malformed")
    with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure span "FC05 dispatch context" e
  in
  let cps_program =
    Backend.Cps_builder.program ~name:"CardaLog-FC05-claim-cancel-dispatch"
      ~params:[ "ctx" ] ~body:(Fragment.term fragment) ()
  in
  let* source_map_locs =
    match Fragment.to_source_map_locs ~output_file:"fc05_dispatch.uplc" fragment with
    | Ok locs -> Ok locs
    | Error e -> fragment_failure span "FC05 dispatch source map" e
  in
  Ok
    { claim_tag; cancel_tag; beneficiary; custodian; minimum = claim.minimum;
      deadline = claim.deadline; program = cps_program; source_map_locs }

let config () =
  let base = Backend.Backend_config.default () in
  { base with
    language_id;
    language_version;
    compiler_version = "cardalog-fc05-dispatch-family";
    deterministic_seed = seed;
    emit_source_map = true;
    pretty = true;
    validate_semantics = false;
    residual_mode = Some Backend.Backend_artifacts.Residual }

let compile ~filename ~source (program : Checked.program) =
  let outcome_of ~span built =
    let input =
      {
        Backend.Backend_input.program = built.program;
        source_files = [ { path = filename; content = Some source } ];
        field_strategy = Backend.Backend_input.No_fields;
        language_id; language_version;
        purpose = Some Cabol_kernel.Script_context.Spending;
        source_map_locs = Some built.source_map_locs;
      }
    in
    let outcome = Backend.Compile.compile_from_cps (config ()) input in
    match outcome.Backend.Compile.artifacts with
    | Some _ -> outcome
    | None ->
        let detail =
          match
            List.find_opt
              (fun (item : Backend.Diagnostic.t) ->
                item.severity = Backend.Diagnostic.Error)
              outcome.Backend.Compile.diagnostics
          with
          | Some item -> item.message
          | None -> "the backend produced no artifact"
        in
        program_error
          { code = "CLOG-E2775"; span;
            message = "FC05 dispatch port: backend rejected the residual: " ^ detail }
  in
  let built =
    let span =
      match program with
      | first :: _ -> first.span
      | [] ->
          { Syntax.start_pos = { filename; line = 1; column = 1 };
            end_pos = { filename; line = 1; column = 1 } }
    in
    let* () = validate_rule_set program span in
    let* () = validate_fact_set program span in
    let* () =
      List.fold_left
        (fun acc expected ->
          let* () = acc in
          let* _ = validate_declaration program ~fallback:span expected in
          Ok ())
        (Ok ()) canonical_declarations
    in
    let* claim_selection_rule = rule_for program "selected_claim" span in
    let* cancel_selection_rule = rule_for program "selected_cancel" span in
    let* claim_rule = rule_for program "fc05_claim" span in
    let* cancel_rule = rule_for program "fc05_cancel" span in
    let* claim_selection = validate_selection_rule claim_selection_rule "claim_tag" in
    let* _cancel_selection = validate_selection_rule cancel_selection_rule "cancel_tag" in
    let* claim = validate_claim_rule claim_rule in
    let* cancel = validate_cancel_rule cancel_rule in
    let* claim_tag, _claim_tag_span = integer_fact program "claim_tag" span in
    let* cancel_tag, cancel_tag_span = integer_fact program "cancel_tag" span in
    let* () =
      if claim_tag <> cancel_tag then Ok ()
      else
        error "CLOG-E2773" cancel_tag_span
          "FC05 dispatch port: claim_tag and cancel_tag must be distinct"
    in
    let* beneficiary = pkh_fact program "beneficiary" span in
    let* custodian = pkh_fact program "custodian" span in
    let* lowered =
      build_dispatch program claim cancel
        ~claim_selection:claim_selection
        ~claim_tag ~cancel_tag ~beneficiary ~custodian span
    in
    Ok (lowered, claim_selection.span)
  in
  match built with
  | Ok (dispatch, dispatch_span) -> outcome_of ~span:dispatch_span dispatch
  | Error e -> program_error e

let try_compile ~filename ~source (program : Checked.program) =
  if is_dispatch_port program then Some (compile ~filename ~source program) else None
