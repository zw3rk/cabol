(** FC05 claim/cancel Constr+datum family port — public compile route.

    Recognizes the frozen typed-Horn dispatch shape and lowers it to ONE
    residual UPLC through the shared backend fragments:

      - Constr redeemer action dispatch
        ([Fragment.dispatch_redeemer_constr_in_context]): Claim = Constr 0 [],
        Cancel = Constr 1 []; unknown tags / wrong arities reject;
      - Spending Just-datum Constr 0 [beneficiary; custodian; deadline; minimum];
      - claim branch reads beneficiary/deadline/minimum only;
      - cancel branch reads custodian only.

    Fail-closed: the program must state the Constr+datum skeleton. Anything
    else that still carries the [selected_claim]/[selected_cancel] marker is
    refused with a located diagnostic rather than silently lowered. *)

module Enrolled = Cabol_backend.Enrolled_sc_fragment

module Backend = Cabol_backend
module Fragment = Backend.Residual_sc_fragment

let language_id = "cardalog"
let language_version = "0.0.0"
let scope_name = "cardalog-fc05-dispatch-family"
let seed = "cardalog-fc05-dispatch-family-constr-v1"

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
  {
    filename = span.start_pos.filename;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    col_start = column span.start_pos.column;
    col_end = column span.end_pos.column;
  }

let site stable_name span : Fragment.site =
  { Fragment.stable_name; loc = source_loc span }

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
      | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ ->
          None)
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
  match List.find_opt (fun (r : Checked.rule) -> head_name r = name) (rules program)
  with
  | Some rule -> Ok rule
  | None ->
      error "CLOG-E2772" span
        (Printf.sprintf "FC05 dispatch port: rule `%s` is missing" name)

let int_of_term (term : Checked.term) =
  match term.source with
  | Syntax.Integer_literal value ->
      if Z.sign value < 0 then None
      else if Z.gt value (Z.of_int max_int) then None
      else (try Some (Z.to_int value) with Z.Overflow -> None)
  | _ -> None

let term_var (term : Checked.term) =
  match term.source with Syntax.Variable name -> Some name | _ -> None

let plain_goal (goal : Checked.goal) =
  (not goal.negated) && Option.is_none goal.aggregate && Option.is_none goal.comparison

let is_dispatch_port (program : Checked.program) =
  let heads = List.map (fun (r : Checked.rule) -> head_name r) (rules program) in
  List.mem "selected_claim" heads && List.mem "selected_cancel" heads

let canonical_declarations =
  [
    ("tx_signatory", [ (`Pkh, `Out) ], `Nondet);
    ("tx_redeemer_constr", [ (`Integer, `Out) ], `Semidet);
    ("claim_tag", [ (`Integer, `In) ], `Semidet);
    ("cancel_tag", [ (`Integer, `In) ], `Semidet);
    ("vault_datum", [ (`Pkh, `Out); (`Pkh, `Out); (`Integer, `Out); (`Integer, `Out) ], `Semidet);
    ("tx_validity_lower", [ (`Integer, `Out) ], `Semidet);
    ("tx_output", [ (`Pkh, `Out); (`Integer, `Out) ], `Nondet);
    ("selected_claim", [ (`Integer, `Out) ], `Semidet);
    ("selected_cancel", [ (`Integer, `Out) ], `Semidet);
    ("fc05_claim", [ (`Integer, `Out); (`Integer, `Out) ], `Semidet);
    ("fc05_cancel", [ (`Pkh, `Out) ], `Semidet);
  ]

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
      match
        List.map
          (fun (a : Checked.declaration_argument) -> a.typ, a.mode)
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
               "FC05 dispatch port: declaration `%s` does not match the Constr \
                family shape"
               name))
  | Some { span; _ } ->
      error "CLOG-E2770" span
        (Printf.sprintf "FC05 dispatch port: `%s` is not a predicate declaration" name)
  | None ->
      error "CLOG-E2770" fallback
        (Printf.sprintf "FC05 dispatch port: declaration `%s` is missing" name)

let single_fact program pred span =
  match facts program pred with
  | [ atom ] -> Ok atom
  | _ ->
      error "CLOG-E2771" span
        (Printf.sprintf
           "FC05 dispatch port: expected exactly one `%s` fact in the family \
            shape"
           pred)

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
                integer"
               pred))
  | _ ->
      error "CLOG-E2771" atom.span
        (Printf.sprintf "FC05 dispatch port: `%s` fact must be unary" pred)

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
         && redeemer.atom.predicate = "tx_redeemer_constr"
         && tag.atom.predicate = tag_predicate ->
      let* bound = goal_var redeemer in
      let* checked = goal_var tag in
      if bound = action && checked = action then Ok rule
      else
        error "CLOG-E2772" rule.span
          (Printf.sprintf
             "FC05 dispatch port: `%s` rule must pass one shared action \
              variable through tx_redeemer_constr and %s"
             rule.head.predicate tag_predicate)
  | _ ->
      error "CLOG-E2772" rule.span
        (Printf.sprintf
           "FC05 dispatch port: `%s` rule must be `%s(A) :- \
            tx_redeemer_constr(A), %s(A).` with the canonical goal order"
           rule.head.predicate rule.head.predicate tag_predicate)

type claim_legs = {
  claim_rule : Checked.rule;
  signer_goal : Checked.goal;
  aggregate_goal : Checked.goal;
  payout_comparison : Checked.goal;
  validity_goal : Checked.goal;
  validity_comparison : Checked.goal;
  datum_goal : Checked.goal;
}

(** Canonical logical binders must be pairwise distinct except the explicit
    repeated ties already checked (alpha-renaming allowed). Extra aliases are
    Horn equalities the specialized residual ignores. *)
let require_distinct_binders ~code ~span ~label names =
  let rec has_dup = function
    | [] | [ _ ] -> false
    | x :: xs -> List.mem x xs || has_dup xs
  in
  if has_dup names then
    error code span
      (Printf.sprintf
         "FC05 dispatch port: %s introduces illicit variable aliases; each \
          canonical binder must be distinct except the explicit repeated ties"
         label)
  else Ok ()

let validate_claim_rule (rule : Checked.rule) =
  let head_paid_lower () =
    match rule.head.predicate, rule.head.arguments with
    | "fc05_claim", [ paid_term; lower_term ] -> (
        match term_var paid_term, term_var lower_term with
        | Some paid, Some lower when paid <> lower -> Ok (paid, lower)
        | _ ->
            error "CLOG-E2772" rule.head.span
              "FC05 dispatch port: fc05_claim head must be fc05_claim(Paid, \
               Lower) with two distinct variables")
    | "fc05_claim", _ ->
        error "CLOG-E2772" rule.head.span
          "FC05 dispatch port: fc05_claim head must be fc05_claim(Paid, Lower)"
    | _ ->
        error "CLOG-E2772" rule.head.span
          "FC05 dispatch port: claim rule head must be fc05_claim/2"
  in
  let* paid_var, lower_var = head_paid_lower () in
  match rule.body with
  | [ selection; datum; signer; aggregate; payout; validity; deadline ]
    when plain_goal selection && plain_goal datum && plain_goal signer
         && plain_goal validity
         && Option.is_some aggregate.aggregate
         && Option.is_some payout.comparison
         && Option.is_some deadline.comparison
         && selection.atom.predicate = "selected_claim"
         && datum.atom.predicate = "vault_datum"
         && signer.atom.predicate = "tx_signatory"
         && validity.atom.predicate = "tx_validity_lower" -> (
      match
        ( selection.atom.arguments,
          datum.atom.arguments,
          signer.atom.arguments,
          aggregate.aggregate,
          aggregate.atom.arguments,
          payout.comparison,
          validity.atom.arguments,
          deadline.comparison )
      with
      | ( [ selection_term ],
          [ ben_term; cust_term; deadline_term; minimum_term ],
          [ signer_term ],
          Some (Checked.Sum { value; result; _ }),
          [ out_ben_term; out_amount_term ],
          Some
            {
              operator = Syntax.Greater_equal;
              left = payout_left;
              right = payout_right;
              _;
            },
          [ lower_term ],
          Some
            {
              operator = Syntax.Greater_equal;
              left = deadline_left;
              right = deadline_right;
              _;
            } ) -> (
          match
            ( term_var selection_term,
              term_var ben_term,
              term_var cust_term,
              term_var deadline_term,
              term_var minimum_term,
              term_var out_amount_term,
              term_var value,
              term_var result,
              term_var signer_term,
              term_var out_ben_term,
              term_var payout_left,
              term_var payout_right,
              term_var lower_term,
              term_var deadline_left,
              term_var deadline_right )
          with
          | ( Some action,
              Some ben,
              Some cust,
              Some deadline_v,
              Some minimum,
              Some amount,
              Some value_v,
              Some result_v,
              Some signer_v,
              Some out_ben,
              Some payout_l,
              Some payout_r,
              Some lower_t,
              Some deadline_l,
              Some deadline_r )
            when ben = signer_v && ben = out_ben && amount = value_v
                 && result_v = paid_var && payout_l = paid_var
                 && payout_r = minimum && lower_t = lower_var
                 && deadline_l = lower_var && deadline_r = deadline_v
                 && aggregate.atom.predicate = "tx_output" -> (
              let* () =
                require_distinct_binders ~code:"CLOG-E2772" ~span:rule.span
                  ~label:"fc05_claim"
                  [ action; ben; cust; deadline_v; minimum; amount; paid_var;
                    lower_var ]
              in
              Ok
                {
                  claim_rule = rule;
                  signer_goal = signer;
                  aggregate_goal = aggregate;
                  payout_comparison = payout;
                  validity_goal = validity;
                  validity_comparison = deadline;
                  datum_goal = datum;
                })
          | _ ->
              error "CLOG-E2772" rule.span
                "FC05 dispatch port: the fc05_claim rule does not match the \
                 Constr family shape (selected_claim/1, vault_datum/4, \
                 tx_signatory(Ben), sum(tx_output(Ben, Amount), Amount, Paid), \
                 Paid >= Minimum, tx_validity_lower(Lower), Lower >= Deadline)")
      | _ ->
          error "CLOG-E2772" rule.span
            "FC05 dispatch port: the fc05_claim rule does not match the Constr \
             family shape (selected_claim/1, vault_datum/4, tx_signatory(Ben), \
             sum(tx_output(Ben, Amount), Amount, Paid), Paid >= Minimum, \
             tx_validity_lower(Lower), Lower >= Deadline)")
  | _ ->
      error "CLOG-E2772" rule.span
        "FC05 dispatch port: the fc05_claim rule must state the seven canonical \
         goals in order (selected_claim, vault_datum, tx_signatory, \
         sum(tx_output), Paid >= Minimum, tx_validity_lower, Lower >= Deadline)"

let validate_cancel_rule (rule : Checked.rule) =
  let head_custodian () =
    match rule.head.predicate, rule.head.arguments with
    | "fc05_cancel", [ head_term ] -> (
        match term_var head_term with
        | Some name -> Ok name
        | None ->
            error "CLOG-E2772" rule.head.span
              "FC05 dispatch port: fc05_cancel head must carry the custodian \
               variable")
    | "fc05_cancel", _ ->
        error "CLOG-E2772" rule.head.span
          "FC05 dispatch port: fc05_cancel head must be unary"
    | _ ->
        error "CLOG-E2772" rule.head.span
          "FC05 dispatch port: cancel rule head must be fc05_cancel/1"
  in
  let* head_var = head_custodian () in
  match rule.body with
  | [ selection; datum; signer ]
    when plain_goal selection && plain_goal datum && plain_goal signer
         && selection.atom.predicate = "selected_cancel"
         && datum.atom.predicate = "vault_datum"
         && signer.atom.predicate = "tx_signatory" -> (
      match
        ( selection.atom.arguments,
          datum.atom.arguments,
          signer.atom.arguments )
      with
      | [ selection_term ], [ ben_term; cust_term; deadline_term; minimum_term ],
        [ signer_term ] -> (
          match
            ( term_var selection_term,
              term_var ben_term,
              term_var cust_term,
              term_var deadline_term,
              term_var minimum_term,
              term_var signer_term )
          with
          | ( Some action,
              Some ben,
              Some cust,
              Some deadline_v,
              Some minimum,
              Some signer_v )
            when cust = head_var && signer_v = head_var -> (
              let* () =
                require_distinct_binders ~code:"CLOG-E2772" ~span:rule.span
                  ~label:"fc05_cancel"
                  [ action; ben; cust; deadline_v; minimum ]
              in
              Ok (rule, signer, datum))
          | _ ->
              error "CLOG-E2772" rule.span
                "FC05 dispatch port: the fc05_cancel rule must use one \
                 selection variable and the same custodian variable in \
                 vault_datum field 1, the head, and tx_signatory")
      | _ ->
          error "CLOG-E2772" rule.span
            "FC05 dispatch port: the fc05_cancel rule must use one selection \
             variable and the same custodian variable in vault_datum field 1, \
             the head, and tx_signatory")
  | _ ->
      error "CLOG-E2772" rule.span
        "FC05 dispatch port: the fc05_cancel rule must state the three canonical \
         goals in order (selected_cancel, vault_datum, tx_signatory)"

let exact_name_set ~code ~span ~label found expected =
  let sort = List.sort String.compare in
  if sort found = sort expected then Ok ()
  else
    error code span
      (Printf.sprintf
         "FC05 dispatch port: unexpected %s set (found: %s)" label
         (String.concat ", " found))

let validate_rule_set program span =
  let names = List.map (fun (r : Checked.rule) -> head_name r) (rules program) in
  exact_name_set ~code:"CLOG-E2772" ~span ~label:"rule" names
    [ "selected_claim"; "selected_cancel"; "fc05_claim"; "fc05_cancel" ]

let validate_fact_set program span =
  let names =
    List.filter_map
      (fun (statement : Checked.statement) ->
        match statement.form with
        | Checked.Fact atom -> Some atom.predicate
        | Checked.Predicate _ | Checked.Rule _ | Checked.Query _ -> None)
      program
  in
  exact_name_set ~code:"CLOG-E2771" ~span ~label:"fact" names
    [ "claim_tag"; "cancel_tag" ]

let validate_declaration_set program span =
  let names =
    List.filter_map
      (fun (statement : Checked.statement) ->
        match statement.form with
        | Checked.Predicate declaration -> Some declaration.name
        | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
      program
  in
  let expected =
    List.map (fun (name, _, _) -> name) canonical_declarations
  in
  exact_name_set ~code:"CLOG-E2770" ~span ~label:"declaration" names expected

let validate_no_queries program _span =
  match
    List.find_map
      (fun (statement : Checked.statement) ->
        match statement.form with
        | Checked.Query query -> Some query.span
        | _ -> None)
      program
  with
  | None -> Ok ()
  | Some query_span ->
      error "CLOG-E2772" query_span
        "FC05 dispatch port: source queries are outside this finite family route"

let fragment_failure span label fragment_error =
  error "CLOG-E2775" span
    (Printf.sprintf "%s: %s: %s" label (Fragment.error_code fragment_error)
       (Fragment.error_message fragment_error))

type dispatch = {
  claim_tag : int;
  cancel_tag : int;
  program : Cabol_cps.Cps_ast.program;
  source_map_locs : Backend.Backend_input.source_map_locs;
}

let build_dispatch ?output_file (claim : claim_legs)
    ((cancel_rule : Checked.rule), (cancel_signer : Checked.goal),
     (cancel_datum : Checked.goal)) ~(claim_selection : Checked.rule) ~claim_tag
    ~cancel_tag span =
  let* scope =
    match Fragment.make_scope scope_name with
    | Ok scope -> Ok scope
    | Error e -> fragment_failure span "FC05 dispatch scope" e
  in
  let projection_span = claim_selection.Checked.span in
  let projection_site = site "fc05_dispatch_projection" projection_span in
  let dispatch_site = site "fc05_dispatch" claim_selection.span in
  let* claim_done =
    match
      Fragment.unit_success ~scope
        ~site:(site "fc05_claim_finish" claim.claim_rule.head.span)
    with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure span "FC05 claim finish" e
  in
  let* cancel_done =
    match
      Fragment.unit_success ~scope
        ~site:(site "fc05_cancel_finish" cancel_rule.head.span)
    with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure span "FC05 cancel finish" e
  in
  let* claim_branch =
    match
      Fragment.with_datum_field ~scope ~context_var:"ctx" ~index:0
        ~element:Fragment.Datum_bytes
        ~site:(site "fc05_datum_beneficiary" claim.datum_goal.span)
        ~reject:"FC05 claim: beneficiary unreadable"
        ~body:(fun beneficiary ->
          Fragment.with_datum_field ~scope ~context_var:"ctx" ~index:2
            ~element:Fragment.Datum_int
            ~site:(site "fc05_datum_deadline" claim.validity_comparison.span)
            ~reject:"FC05 claim: deadline unreadable"
            ~body:(fun deadline ->
              Fragment.with_datum_field ~scope ~context_var:"ctx" ~index:3
                ~element:Fragment.Datum_int
                ~site:(site "fc05_datum_minimum" claim.payout_comparison.span)
                ~reject:"FC05 claim: minimum unreadable"
                ~body:(fun minimum ->
                  let* claim_paid =
                    Enrolled.bounded_value_paid_to_at_least_bound
                      ~bounds:Enrolled.bounds ~scope
                      ~context_var:"ctx" ~beneficiary_var:beneficiary
                      ~minimum_var:minimum
                      ~loop_site:(site "fc05_claim_paid_loop" claim.aggregate_goal.span)
                      ~projection_site:
                        (site "fc05_claim_paid_projection" claim.aggregate_goal.span)
                      ~filter_site:
                        (site "fc05_claim_paid_filter" claim.aggregate_goal.span)
                      ~sum_site:(site "fc05_claim_paid_sum" claim.aggregate_goal.span)
                      ~threshold_site:
                        (site "fc05_claim_paid_threshold" claim.payout_comparison.span)
                      ~overflow_site:
                        (site "fc05_claim_paid_overflow" claim.payout_comparison.span)
                      ~reject:"FC05 claim: paid to beneficiary is below the minimum"
                      ~overflow_reject:"FC05 claim: output walk exceeded its bound"
                      ~success:claim_done
                  in
                  let* claim_valid =
                    Fragment.validity_starts_at_or_after_bound ~scope
                      ~context_var:"ctx" ~deadline_var:deadline
                      ~site:(site "fc05_claim_validity" claim.validity_comparison.span)
                      ~reject:"FC05 claim: validity is before the deadline"
                      ~success:claim_paid
                  in
                  Enrolled.signer_present_bound
                    ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
                    ~pkh_var:beneficiary
                    ~overflow_site:(site "fc05_claim_signer" claim.signer_goal.span)
                    ~overflow_reject:"CardaLog signatories exceed enrolled bound"
                    ~site:(site "fc05_claim_signer" claim.signer_goal.span)
                    ~reject:"FC05 claim: beneficiary did not sign"
                    ~success:claim_valid)))
    with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure span "FC05 claim branch" e
  in
  let* cancel_branch =
    match
      Fragment.with_datum_field ~scope ~context_var:"ctx" ~index:1
        ~element:Fragment.Datum_bytes
        ~site:(site "fc05_datum_custodian" cancel_datum.span)
        ~reject:"FC05 cancel: custodian unreadable"
        ~body:(fun custodian ->
          Enrolled.signer_present_bound
            ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
            ~pkh_var:custodian
            ~overflow_site:(site "fc05_cancel_signer" cancel_signer.span)
            ~overflow_reject:"CardaLog signatories exceed enrolled bound"
            ~site:(site "fc05_cancel_signer" cancel_signer.span)
            ~reject:"FC05 cancel: custodian did not sign" ~success:cancel_done)
    with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure span "FC05 cancel branch" e
  in
  let claim_br =
    {
      Fragment.constr_tag = claim_tag;
      constr_arity = 0;
      constr_site = site "fc05_claim_branch" claim.claim_rule.span;
      constr_branch = claim_branch;
    }
  in
  let cancel_br =
    {
      Fragment.constr_tag = cancel_tag;
      constr_arity = 0;
      constr_site = site "fc05_cancel_branch" cancel_rule.span;
      constr_branch = cancel_branch;
    }
  in
  let first, second =
    if claim_tag < cancel_tag then claim_br, cancel_br else cancel_br, claim_br
  in
  let* fragment =
    match
      Fragment.with_decoded_context ~purpose:Fragment.Guard_spending ~scope
        ~context_var:"ctx" ~decoder_use_site:projection_site
        ~stable_projection_site:(Some projection_site)
        ~reject:"FC05 dispatch: redeemer action is unknown or malformed"
        ~body:(fun context ->
          Fragment.dispatch_redeemer_constr_in_context ~context
            ~branches:[ first; second ] ~dispatch_site
            ~reject:"FC05 dispatch: redeemer action is unknown or malformed")
    with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure span "FC05 dispatch context" e
  in
  let* fragment =
    match
      Fragment.guard_spending_datum_constr ~scope ~context_var:"ctx" ~constr_tag:0
        ~constr_arity:4
        ~site:(site "fc05_datum_constr" claim.datum_goal.span)
        ~reject:"FC05 dispatch: datum constructor shape mismatch"
        ~success:fragment
    with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure span "FC05 datum guard" e
  in
  let cps_program =
    Backend.Cps_builder.program ~name:"CardaLog-FC05-claim-cancel-dispatch"
      ~params:[ "ctx" ] ~body:(Fragment.term fragment) ()
  in
  let* source_map_locs =
    match
      Fragment.to_source_map_locs
        ~output_file:(Option.value output_file ~default:"fc05_dispatch.uplc")
        fragment
    with
    | Ok locs -> Ok locs
    | Error e -> fragment_failure span "FC05 dispatch source map" e
  in
  Ok { claim_tag; cancel_tag; program = cps_program; source_map_locs }

let config ~optimization =
  let base = Backend.Backend_config.default () in
  {
    base with
    language_id;
    language_version;
    compiler_version = "cardalog-fc05-dispatch-family";
    deterministic_seed = seed;
    optimization;
    emit_source_map = true;
    pretty = true;
    validate_semantics = false;
    residual_mode = Some Backend.Backend_artifacts.Residual;
  }

let compile ?output_file
    ?(optimization = Cabol_common.Optimization_level.O1) ~filename ~source
    (program : Checked.program) =
  let outcome_of ~span built =
    let input =
      {
        Backend.Backend_input.program = built.program;
        source_files = [ { path = filename; content = Some source } ];
        field_strategy = Backend.Backend_input.No_fields;
        language_id;
        language_version;
        purpose = Some Cabol_kernel.Script_context.Spending;
        source_map_locs = Some (Cardalog_public_private.node_source_map_locs built.source_map_locs);
      }
    in
    let outcome = Backend.Compile.compile_from_cps (config ~optimization) input in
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
          {
            code = "CLOG-E2775";
            span;
            message = "FC05 dispatch port: backend rejected the residual: " ^ detail;
          }
  in
  let built =
    let span =
      match program with
      | first :: _ -> first.span
      | [] ->
          {
            Syntax.start_pos = { filename; line = 1; column = 1 };
            end_pos = { filename; line = 1; column = 1 };
          }
    in
    let* () = validate_no_queries program span in
    let* () = validate_rule_set program span in
    let* () = validate_fact_set program span in
    let* () = validate_declaration_set program span in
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
    let* claim_selection =
      validate_selection_rule claim_selection_rule "claim_tag"
    in
    let* _cancel_selection =
      validate_selection_rule cancel_selection_rule "cancel_tag"
    in
    let* claim = validate_claim_rule claim_rule in
    let* cancel = validate_cancel_rule cancel_rule in
    let* claim_tag, claim_tag_span = integer_fact program "claim_tag" span in
    let* cancel_tag, cancel_tag_span = integer_fact program "cancel_tag" span in
    let* () =
      if claim_tag = 0 then Ok ()
      else
        error "CLOG-E2773" claim_tag_span
          "FC05 dispatch port: claim_tag must be exactly 0 (frozen Claim Constr \
           tag)"
    in
    let* () =
      if cancel_tag = 1 then Ok ()
      else
        error "CLOG-E2773" cancel_tag_span
          "FC05 dispatch port: cancel_tag must be exactly 1 (frozen Cancel \
           Constr tag)"
    in
    let* lowered =
      build_dispatch ?output_file claim cancel ~claim_selection ~claim_tag
        ~cancel_tag span
    in
    Ok (lowered, claim_selection.span)
  in
  match built with
  | Ok (dispatch, dispatch_span) -> outcome_of ~span:dispatch_span dispatch
  | Error e -> program_error e

let try_compile ~filename ~source (program : Checked.program) =
  if not (is_dispatch_port program) then None
  else
    match Cardalog_public_private.current () with
    | Some context ->
        Some
          (compile ~output_file:context.output_file
             ~optimization:context.optimization ~filename ~source program)
    | None -> Some (compile ~filename ~source program)
