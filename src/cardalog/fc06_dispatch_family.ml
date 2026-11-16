(** FC06 claim/refund Constr+datum family port — public compile route.

    One residual UPLC: Constr claim_tag [preimage] Claim, Constr refund_tag []
    Refund (source integers; distinct, not frozen 0/1); Spending Just-datum
    Constr 0 [seller; buyer; hashlock; deadline]. Claim reads buyer/hashlock +
    redeemer preimage; Refund reads seller/deadline with strict validity
    lower > deadline. *)

module Enrolled = Cabol_backend.Enrolled_sc_fragment

module Backend = Cabol_backend
module Fragment = Backend.Residual_sc_fragment

let language_id = "cardalog"
let language_version = "0.0.0"
let scope_name = "cardalog-fc06-dispatch-family"
let seed = "cardalog-fc06-dispatch-family-constr-v1"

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
      error "CLOG-E2792" span
        (Printf.sprintf "FC06 dispatch port: rule `%s` is missing" name)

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
  List.mem "selected_claim" heads && List.mem "selected_refund" heads

let canonical_declarations =
  [
    ("tx_signatory", [ (`Pkh, `Out) ], `Nondet);
    ("tx_redeemer_constr", [ (`Integer, `Out) ], `Semidet);
    ("claim_tag", [ (`Integer, `In) ], `Semidet);
    ("refund_tag", [ (`Integer, `In) ], `Semidet);
    ("claim_preimage", [ (`String, `Out) ], `Semidet);
    ("htlc_datum", [ (`Pkh, `Out); (`Pkh, `Out); (`String, `Out); (`Integer, `Out) ], `Semidet);
    ("tx_validity_strict_after", [ (`Integer, `In) ], `Semidet);
    ("sha256_eq", [ (`String, `In); (`String, `In) ], `Semidet);
    ("selected_claim", [ (`Integer, `Out) ], `Semidet);
    ("selected_refund", [ (`Integer, `Out) ], `Semidet);
    ("fc06_claim", [ (`Pkh, `Out) ], `Semidet);
    ("fc06_refund", [ (`Pkh, `Out) ], `Semidet);
  ]

let expected_typ = function
  | `Integer -> Checked.Integer
  | `String -> Checked.String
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
          error "CLOG-E2790" span
            (Printf.sprintf
               "FC06 dispatch port: declaration `%s` does not match the Constr \
                family shape"
               name))
  | Some { span; _ } ->
      error "CLOG-E2790" span
        (Printf.sprintf "FC06 dispatch port: `%s` is not a predicate declaration" name)
  | None ->
      error "CLOG-E2790" fallback
        (Printf.sprintf "FC06 dispatch port: declaration `%s` is missing" name)

let single_fact program pred span =
  match facts program pred with
  | [ atom ] -> Ok atom
  | _ ->
      error "CLOG-E2791" span
        (Printf.sprintf
           "FC06 dispatch port: expected exactly one `%s` fact in the family \
            shape"
           pred)

let integer_fact program pred span =
  let* atom = single_fact program pred span in
  match atom.arguments with
  | [ term ] -> (
      match int_of_term term with
      | Some value -> Ok (value, term.span)
      | None ->
          error "CLOG-E2793" term.span
            (Printf.sprintf
               "FC06 dispatch port: `%s` fact must be a nonnegative machine \
                integer"
               pred))
  | _ ->
      error "CLOG-E2791" atom.span
        (Printf.sprintf "FC06 dispatch port: `%s` fact must be unary" pred)

let validate_selection_rule (rule : Checked.rule) tag_predicate =
  let head_var () =
    match rule.head.arguments with
    | [ term ] -> (
        match term_var term with
        | Some name -> Ok name
        | None ->
            error "CLOG-E2792" rule.head.span
              (Printf.sprintf
                 "FC06 dispatch port: `%s` head must carry one variable"
                 rule.head.predicate))
    | _ ->
        error "CLOG-E2792" rule.head.span
          (Printf.sprintf "FC06 dispatch port: `%s` head must be unary"
             rule.head.predicate)
  in
  let goal_var (goal : Checked.goal) =
    match goal.atom.arguments with
    | [ term ] -> (
        match term_var term with
        | Some name -> Ok name
        | None ->
            error "CLOG-E2792" goal.span
              (Printf.sprintf
                 "FC06 dispatch port: `%s` body goal must carry one variable"
                 goal.atom.predicate))
    | _ ->
        error "CLOG-E2792" goal.span
          (Printf.sprintf "FC06 dispatch port: `%s` body goal must be unary"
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
        error "CLOG-E2792" rule.span
          (Printf.sprintf
             "FC06 dispatch port: `%s` rule must pass one shared action \
              variable through tx_redeemer_constr and %s"
             rule.head.predicate tag_predicate)
  | _ ->
      error "CLOG-E2792" rule.span
        (Printf.sprintf
           "FC06 dispatch port: `%s` rule must be `%s(A) :- \
            tx_redeemer_constr(A), %s(A).`"
           rule.head.predicate rule.head.predicate tag_predicate)

type claim_legs = {
  claim_rule : Checked.rule;
  preimage_goal : Checked.goal;
  datum_goal : Checked.goal;
  hash_goal : Checked.goal;
  signer_goal : Checked.goal;
}

let require_distinct_binders ~code ~span ~label names =
  let rec has_dup = function
    | [] | [ _ ] -> false
    | x :: xs -> List.mem x xs || has_dup xs
  in
  if has_dup names then
    error code span
      (Printf.sprintf
         "FC06 dispatch port: %s introduces illicit variable aliases; each \
          canonical binder must be distinct except the explicit repeated ties"
         label)
  else Ok ()

let validate_claim_rule (rule : Checked.rule) =
  let head_buyer () =
    match rule.head.predicate, rule.head.arguments with
    | "fc06_claim", [ buyer_term ] -> (
        match term_var buyer_term with
        | Some name -> Ok name
        | None ->
            error "CLOG-E2792" rule.head.span
              "FC06 dispatch port: fc06_claim head must carry the buyer variable")
    | "fc06_claim", _ ->
        error "CLOG-E2792" rule.head.span
          "FC06 dispatch port: fc06_claim head must be unary"
    | _ ->
        error "CLOG-E2792" rule.head.span
          "FC06 dispatch port: claim rule head must be fc06_claim/1"
  in
  let* buyer_var = head_buyer () in
  match rule.body with
  | [ selection; preimage; datum; hash; signer ]
    when plain_goal selection && plain_goal preimage && plain_goal datum
         && plain_goal hash && plain_goal signer
         && selection.atom.predicate = "selected_claim"
         && preimage.atom.predicate = "claim_preimage"
         && datum.atom.predicate = "htlc_datum"
         && hash.atom.predicate = "sha256_eq"
         && signer.atom.predicate = "tx_signatory" -> (
      match
        ( selection.atom.arguments,
          preimage.atom.arguments,
          datum.atom.arguments,
          hash.atom.arguments,
          signer.atom.arguments )
      with
      | ( [ selection_term ],
          [ pre_term ],
          [ seller_term; buyer_term; hashlock_term; deadline_term ],
          [ left; right ],
          [ signer_term ] ) -> (
          match
            ( term_var selection_term,
              term_var pre_term,
              term_var seller_term,
              term_var buyer_term,
              term_var hashlock_term,
              term_var deadline_term,
              term_var left,
              term_var right,
              term_var signer_term )
          with
          | ( Some action,
              Some preimage_v,
              Some seller,
              Some buyer,
              Some hashlock,
              Some deadline_v,
              Some left_v,
              Some right_v,
              Some signer_v )
            when buyer = buyer_var && signer_v = buyer_var
                 && left_v = preimage_v && right_v = hashlock -> (
              let* () =
                require_distinct_binders ~code:"CLOG-E2792" ~span:rule.span
                  ~label:"fc06_claim"
                  [ action; preimage_v; seller; buyer; hashlock; deadline_v ]
              in
              Ok
                {
                  claim_rule = rule;
                  preimage_goal = preimage;
                  datum_goal = datum;
                  hash_goal = hash;
                  signer_goal = signer;
                })
          | _ ->
              error "CLOG-E2792" rule.span
                "FC06 dispatch port: the fc06_claim rule must wire \
                 selected_claim/1, claim_preimage, htlc_datum buyer/hashlock, \
                 sha256_eq(Preimage, Hashlock), and tx_signatory(Buyer) with \
                 the head buyer")
      | _ ->
          error "CLOG-E2792" rule.span
            "FC06 dispatch port: the fc06_claim rule must wire selected_claim/1, \
             claim_preimage, htlc_datum buyer/hashlock, sha256_eq(Preimage, \
             Hashlock), and tx_signatory(Buyer) with the head buyer")
  | _ ->
      error "CLOG-E2792" rule.span
        "FC06 dispatch port: the fc06_claim rule must state the five canonical \
         goals in order (selected_claim, claim_preimage, htlc_datum, sha256_eq, \
         tx_signatory)"

type refund_legs = {
  refund_rule : Checked.rule;
  datum_goal : Checked.goal;
  signer_goal : Checked.goal;
  after_goal : Checked.goal;
}

let validate_refund_rule (rule : Checked.rule) =
  let head_seller () =
    match rule.head.predicate, rule.head.arguments with
    | "fc06_refund", [ seller_term ] -> (
        match term_var seller_term with
        | Some name -> Ok name
        | None ->
            error "CLOG-E2792" rule.head.span
              "FC06 dispatch port: fc06_refund head must carry the seller \
               variable")
    | "fc06_refund", _ ->
        error "CLOG-E2792" rule.head.span
          "FC06 dispatch port: fc06_refund head must be unary"
    | _ ->
        error "CLOG-E2792" rule.head.span
          "FC06 dispatch port: refund rule head must be fc06_refund/1"
  in
  let* seller_var = head_seller () in
  match rule.body with
  | [ selection; datum; signer; after ]
    when plain_goal selection && plain_goal datum && plain_goal signer
         && plain_goal after
         && selection.atom.predicate = "selected_refund"
         && datum.atom.predicate = "htlc_datum"
         && signer.atom.predicate = "tx_signatory"
         && after.atom.predicate = "tx_validity_strict_after" -> (
      match
        ( selection.atom.arguments,
          datum.atom.arguments,
          signer.atom.arguments,
          after.atom.arguments )
      with
      | ( [ selection_term ],
          [ seller_term; buyer_term; hashlock_term; deadline_term ],
          [ signer_term ],
          [ after_term ] ) -> (
          match
            ( term_var selection_term,
              term_var seller_term,
              term_var buyer_term,
              term_var hashlock_term,
              term_var deadline_term,
              term_var signer_term,
              term_var after_term )
          with
          | ( Some action,
              Some seller,
              Some buyer,
              Some hashlock,
              Some deadline_v,
              Some signer_v,
              Some after_v )
            when seller = seller_var && signer_v = seller_var
                 && after_v = deadline_v -> (
              let* () =
                require_distinct_binders ~code:"CLOG-E2792" ~span:rule.span
                  ~label:"fc06_refund"
                  [ action; seller; buyer; hashlock; deadline_v ]
              in
              Ok
                {
                  refund_rule = rule;
                  datum_goal = datum;
                  signer_goal = signer;
                  after_goal = after;
                })
          | _ ->
              error "CLOG-E2792" rule.span
                "FC06 dispatch port: the fc06_refund rule must wire \
                 selected_refund/1, htlc_datum seller/deadline, \
                 tx_signatory(Seller), and tx_validity_strict_after(Deadline) \
                 with the head seller")
      | _ ->
          error "CLOG-E2792" rule.span
            "FC06 dispatch port: the fc06_refund rule must wire selected_refund/1, \
             htlc_datum seller/deadline, tx_signatory(Seller), and \
             tx_validity_strict_after(Deadline) with the head seller")
  | _ ->
      error "CLOG-E2792" rule.span
        "FC06 dispatch port: the fc06_refund rule must state the four canonical \
         goals in order (selected_refund, htlc_datum, tx_signatory, \
         tx_validity_strict_after)"

let exact_name_set ~code ~span ~label found expected =
  let sort = List.sort String.compare in
  if sort found = sort expected then Ok ()
  else
    error code span
      (Printf.sprintf
         "FC06 dispatch port: unexpected %s set (found: %s)" label
         (String.concat ", " found))

let validate_rule_set program span =
  let names = List.map (fun (r : Checked.rule) -> head_name r) (rules program) in
  exact_name_set ~code:"CLOG-E2792" ~span ~label:"rule" names
    [ "selected_claim"; "selected_refund"; "fc06_claim"; "fc06_refund" ]

let validate_fact_set program span =
  let names =
    List.filter_map
      (fun (statement : Checked.statement) ->
        match statement.form with
        | Checked.Fact atom -> Some atom.predicate
        | Checked.Predicate _ | Checked.Rule _ | Checked.Query _ -> None)
      program
  in
  exact_name_set ~code:"CLOG-E2791" ~span ~label:"fact" names
    [ "claim_tag"; "refund_tag" ]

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
  exact_name_set ~code:"CLOG-E2790" ~span ~label:"declaration" names expected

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
      error "CLOG-E2792" query_span
        "FC06 dispatch port: source queries are outside this finite family route"

let fragment_failure span label fragment_error =
  error "CLOG-E2795" span
    (Printf.sprintf "%s: %s: %s" label (Fragment.error_code fragment_error)
       (Fragment.error_message fragment_error))

type dispatch = {
  claim_tag : int;
  refund_tag : int;
  program : Cabol_cps.Cps_ast.program;
  source_map_locs : Backend.Backend_input.source_map_locs;
}

let build_dispatch ?output_file
    ?(check_policy = Cabol_common.Check_policy.all_on)
    (claim : claim_legs) (refund : refund_legs)
    ~(claim_selection : Checked.rule) ~claim_tag ~refund_tag span =
  let* scope =
    match Fragment.make_scope scope_name with
    | Ok scope -> Ok scope
    | Error e -> fragment_failure span "FC06 dispatch scope" e
  in
  let projection_site = site "fc06_dispatch_projection" claim_selection.Checked.span in
  let dispatch_site = site "fc06_dispatch" claim_selection.span in
  let* claim_done =
    match
      Fragment.unit_success ~scope
        ~site:(site "fc06_claim_finish" claim.claim_rule.head.span)
    with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure span "FC06 claim finish" e
  in
  let* refund_done =
    match
      Fragment.unit_success ~scope
        ~site:(site "fc06_refund_finish" refund.refund_rule.head.span)
    with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure span "FC06 refund finish" e
  in
  (* One datum decode shared by both branches: the checked envelope checks
     the Maybe wrapper (Just alongside the retained explicit Nothing
     rejection) and the Constr 0 / 4-field envelope once, and each branch
     projects its fields from that decoded pair instead of re-walking
     ScriptContext, ScriptInfo, Maybe, and the datum constructor per field.
     The signer, validity and redeemer reads likewise reuse the one decoded
     context (raw signatories, validity range and redeemer) instead of
     re-decoding ScriptContext/TxInfo per read; the constructor-shape
     site/reject that used to guard the repeated walks now guards this
     single scope, so the envelope check is unchanged.
     Order is purpose gate -> one Maybe/datum envelope -> context/TxInfo
     decode -> dispatch -> field reads: the envelope rejects a malformed
     datum before any TxInfo decode, and the shared Nothing predicate covers
     both arms since both project datum fields. Per-field reads stay inside
     their own arm so the other arm's fields cannot reject a well-formed arm. *)
  let* fragment =
    match
      Fragment.with_spending_datum_checked_in_context ~d2_checks:false ~scope
        ~context_var:"ctx" ~constr_tag:0 ~constr_arity:4
        ~envelope_site:(site "fc06_datum_constr" claim.datum_goal.span)
        ~envelope_reject:"FC06 dispatch: datum constructor shape mismatch"
        ~decoder_use_site:projection_site
        ~stable_projection_site:(Some projection_site)
        ~context_reject:"FC06 dispatch: redeemer action is unknown or malformed"
        ~body:(fun datum context ->
              let* claim_branch =
                Fragment.with_datum_field_in_decoded ~d2_checks:false ~datum ~index:1
                  ~element:Fragment.Datum_bytes
                  ~site:(site "fc06_datum_buyer" claim.datum_goal.span)
                  ~reject:"FC06 claim: buyer unreadable"
                  ~body:(fun buyer ->
                    Fragment.with_datum_field_in_decoded ~d2_checks:false ~datum ~index:2
                      ~element:Fragment.Datum_bytes
                      ~site:(site "fc06_datum_hashlock" claim.hash_goal.span)
                      ~reject:"FC06 claim: hashlock unreadable"
                      ~body:(fun hashlock ->
                        Fragment.with_redeemer_field_in_context ~context
                          ~index:0
                          ~element:Fragment.Datum_bytes
                          ~site:(site "fc06_claim_preimage" claim.preimage_goal.span)
                          ~reject:"FC06 claim: preimage unreadable"
                          ~body:(fun preimage ->
                            let* hash_ok =
                              Fragment.sha2_256_bound_equals ~scope
                                ~context_var:"ctx" ~preimage_var:preimage
                                ~digest_var:hashlock
                                ~site:(site "fc06_claim_hash" claim.hash_goal.span)
                                ~reject:"FC06 claim: hashlock mismatch"
                                ~success:claim_done
                            in
                            Enrolled.signer_present_bound_in_context
                              ~bounds:Enrolled.bounds ~context
                              ~pkh_var:buyer
                              ~overflow_site:
                                (site "fc06_claim_signer" claim.signer_goal.span)
                              ~overflow_reject:
                                "CardaLog signatories exceed enrolled bound"
                              ~site:(site "fc06_claim_signer" claim.signer_goal.span)
                              ~reject:"FC06 claim: buyer did not sign"
                              ~success:hash_ok ())))
              in
              let* refund_branch =
                Fragment.with_datum_field_in_decoded ~d2_checks:false ~datum ~index:0
                  ~element:Fragment.Datum_bytes
                  ~site:(site "fc06_datum_seller" refund.datum_goal.span)
                  ~reject:"FC06 refund: seller unreadable"
                  ~body:(fun seller ->
                    Fragment.with_datum_field_in_decoded ~d2_checks:false ~datum ~index:3
                      ~element:Fragment.Datum_int
                      ~site:(site "fc06_datum_deadline" refund.after_goal.span)
                      ~reject:"FC06 refund: deadline unreadable"
                      ~body:(fun deadline ->
                        let* refund_valid =
                          Fragment.validity_starts_after_bound_in_context
                            ~context ~deadline_var:deadline
                            ~site:(site "fc06_refund_validity" refund.after_goal.span)
                            ~reject:
                              "FC06 refund: validity is not strictly after the \
                               deadline"
                            ~success:refund_done
                        in
                        Enrolled.signer_present_bound_in_context ~d2_checks:false
                          ~bounds:Enrolled.bounds ~context
                          ~pkh_var:seller
                          ~overflow_site:
                            (site "fc06_refund_signer" refund.signer_goal.span)
                          ~overflow_reject:
                            "CardaLog signatories exceed enrolled bound"
                          ~site:(site "fc06_refund_signer" refund.signer_goal.span)
                          ~reject:"FC06 refund: seller did not sign"
                          ~success:refund_valid ()))
              in
              let claim_br =
                {
                  Fragment.constr_tag = claim_tag;
                  constr_arity = 1;
                  constr_site = site "fc06_claim_branch" claim.claim_rule.span;
                  constr_branch = claim_branch;
                }
              in
              let refund_br =
                {
                  Fragment.constr_tag = refund_tag;
                  constr_arity = 0;
                  constr_site = site "fc06_refund_branch" refund.refund_rule.span;
                  constr_branch = refund_branch;
                }
              in
              let first, second =
                if claim_tag < refund_tag then claim_br, refund_br
                else refund_br, claim_br
              in
              Fragment.dispatch_redeemer_constr_in_context ~context
                ~branches:[ first; second ] ~dispatch_site
                ~reject:"FC06 dispatch: redeemer action is unknown or malformed")
    with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure span "FC06 dispatch context" e
  in
  (* B2 (ledger-shape review r1; user decision 2026-11-09): the arms
     read datum fields but never the spent TxOutRef, so prove the
     Spending ScriptInfo payload shape here -- the outref tag, arity and
     field kinds plus the Maybe envelope. The gate wraps the shared
     fragment term, so the Maybe/datum envelope still rejects a malformed
     datum first (the F2 envelope-before-TxInfo order pin is unchanged).
     Lane 67 (ruling 18, D2): the gate also proves the TxInfo envelope
     (tag 0, exactly 16 Conway fields), which no walk on this route
     decoded; the arms never read TxInfo fields, but the shared
     context unwrap still destructures the ScriptContext whose field
     0 is the TxInfo constr, so a malformed TxInfo faulted a raw
     unConstrData instead of a named check. This dispatch route threads
     the effective check policy ([try_compile_with]'s [check_policy],
     defaulting to [all_on]) into the gate, matching the sibling FC05 /
     locked ledger-context-off semantics. Datum
     contents inside Just stay readers' business, as do per-variant TxCert
     arities (the envelope-only law). *)
  (* Lane 63: the outer policy gate already proves tag, arity and the
     payload, so the discharged backend tag walk would be dead code;
     skip it. *)
  let term = Fragment.term ~skip_guard:true fragment in
  let gate_names = Purpose_shape_gate.binder_names term in
  let gate_term =
    Purpose_shape_gate.gate_term
      ~policy:check_policy
      ~purpose:Cabol_kernel.Script_context.Spending ~context_var:"ctx"
      ~reject:"FC06 dispatch: malformed Spending ScriptInfo" ~body:term
      ~sp:(Backend.Cps_builder.synthetic_span ())
      ()
  in
  let gate_locs = List.map (fun name -> (name, projection_site.loc)) gate_names in
  let cps_program =
    Backend.Cps_builder.program ~name:"CardaLog-FC06-claim-refund-dispatch"
      ~params:[ "ctx" ] ~body:gate_term ()
  in
  let* source_map_locs =
    match
      Fragment.to_source_map_locs
        ~output_file:(Option.value output_file ~default:"fc06_dispatch.uplc")
        fragment
    with
    | Ok locs -> Ok locs
    | Error e -> fragment_failure span "FC06 dispatch source map" e
  in
  let source_map_locs =
    Backend.Backend_input.
      {
        source_map_locs with
        loc_map = gate_locs @ source_map_locs.loc_map;
        use_locs = gate_locs @ source_map_locs.use_locs;
        use_site_names = gate_names @ source_map_locs.use_site_names;
      }
  in
  Ok { claim_tag; refund_tag; program = cps_program; source_map_locs }

let config ~optimization =
  let base = Backend.Backend_config.default () in
  {
    base with
    language_id;
    language_version;
    compiler_version = "cardalog-fc06-dispatch-family";
    deterministic_seed = seed;
    optimization;
    emit_source_map = true;
    pretty = true;
    validate_semantics = false;
    residual_mode = Some Backend.Backend_artifacts.Residual;
  }

let compile ?requested_optimization ?output_file
    ?(optimization = Cabol_common.Optimization_level.default)
    ?(check_policy = Cabol_common.Check_policy.all_on) ~filename ~source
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
    let outcome = Backend.Compile.compile_from_cps ?requested_optimization (config ~optimization) input in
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
            code = "CLOG-E2795";
            span;
            message = "FC06 dispatch port: backend rejected the residual: " ^ detail;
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
    let* refund_selection_rule = rule_for program "selected_refund" span in
    let* claim_rule = rule_for program "fc06_claim" span in
    let* refund_rule = rule_for program "fc06_refund" span in
    let* claim_selection =
      validate_selection_rule claim_selection_rule "claim_tag"
    in
    let* _refund_selection =
      validate_selection_rule refund_selection_rule "refund_tag"
    in
    let* claim = validate_claim_rule claim_rule in
    let* refund = validate_refund_rule refund_rule in
    let* claim_tag, claim_tag_span = integer_fact program "claim_tag" span in
    let* refund_tag, _refund_tag_span = integer_fact program "refund_tag" span in
    let* () =
      if claim_tag <> refund_tag then Ok ()
      else
        error "CLOG-E2793" claim_tag_span
          "FC06 dispatch port: claim_tag and refund_tag must be distinct Constr \
           tags"
    in
    let* lowered =
      build_dispatch ?output_file ~check_policy claim refund ~claim_selection
        ~claim_tag ~refund_tag span
    in
    Ok (lowered, claim_selection.span)
  in
  match built with
  | Ok (dispatch, dispatch_span) -> outcome_of ~span:dispatch_span dispatch
  | Error e -> program_error e

let try_compile_with ?requested_optimization ~filename ~source
    (program : Checked.program) =
  (* Lane 78 (channel corrected lane 78r4): honor check classes from the
     effective policy, but stay D2-off: the checked baseline predates
     the D2 reject-kind rule and stays byte-identical. The policy
     arrives through the private ambient cell ([Cardalog_public_private],
     set by [Family_ports.with_policy] on the product route) instead of
     a [~check_policy] argument, so this pinned public signature is
     unchanged; library callers leave the cell unset and get all-on.
     The D2 bit is cleared locally: [Check_policy.t] is transparent,
     so no [Check_policy] interface addition is needed. *)
  let check_policy =
    let offered = Cardalog_public_private.offered_check_policy_or_all_on () in
    { offered with Cabol_common.Check_policy.d2 = false }
  in
  if not (is_dispatch_port program) then None
  else
    match Cardalog_public_private.current () with
    | Some context ->
        Some
          (compile ?requested_optimization ~output_file:context.output_file
             ~optimization:context.optimization ~check_policy ~filename ~source
             program)
    | None ->
        Some
          (compile ?requested_optimization ~check_policy ~filename ~source
             program)
let try_compile ~filename ~source __p1 =
  try_compile_with ~filename ~source __p1

