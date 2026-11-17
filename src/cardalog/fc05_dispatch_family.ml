(** FC05 claim/cancel Constr+datum family port — public compile route.

    Recognizes the typed-Horn dispatch shape and lowers it to ONE residual
    UPLC through the shared backend fragments:

      - Constr redeemer action dispatch
        ([Fragment.dispatch_redeemer_constr_in_context]): tags are the source
        [claim_tag] / [cancel_tag] integers (distinct; not frozen 0/1);
      - Spending Just-datum Constr 0 with the declared product arity;
      - field index = argument position of that product predicate;
      - claim/cancel legs read the fields they use (signer / deadline /
        minimum), not English vault slots.

    Fail-closed: the program must state a datum product and the Constr
    skeleton. Anything else that still carries the
    [selected_claim]/[selected_cancel] marker, or a generic two-arm
    selection graph with source tags, is refused with a located diagnostic
    rather than silently lowered. Named [fc05_claim] heads remain valid
    when the source declares them; they are not required. User heads
    [take]/[drop] with [take_tag]/[drop_tag] compile on the same port. *)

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

type dispatch_names = {
  claim_tag : string;
  cancel_tag : string;
  selected_claim : string;
  selected_cancel : string;
}

let classic_dispatch_names =
  {
    claim_tag = "claim_tag";
    cancel_tag = "cancel_tag";
    selected_claim = "selected_claim";
    selected_cancel = "selected_cancel";
  }

let unary_var_of atom =
  match atom.Checked.arguments with
  | [ term ] -> term_var term
  | _ -> None

let selection_tag_of_rule (rule : Checked.rule) =
  match rule.head.arguments, rule.body with
  | [ head_arg ], [ redeemer; tag ]
    when plain_goal redeemer && plain_goal tag
         && redeemer.atom.predicate = "tx_redeemer_constr"
         && List.length redeemer.atom.arguments = 1
         && List.length tag.atom.arguments = 1 -> (
      match term_var head_arg, unary_var_of redeemer.atom, unary_var_of tag.atom with
      | Some action, Some bound, Some checked
        when action = bound && bound = checked ->
          Some (rule.head.predicate, tag.atom.predicate)
      | _ -> None)
  | _ -> None

let selection_pairs program = List.filter_map selection_tag_of_rule (rules program)

let body_has_pred (rule : Checked.rule) name =
  List.exists (fun (g : Checked.goal) -> g.atom.predicate = name) rule.body

let is_claim_like (rule : Checked.rule) =
  body_has_pred rule "tx_validity_lower" || body_has_pred rule "tx_output"

let discover_generic_dispatch_names program span =
  match selection_pairs program with
  | [ (sel_a, tag_a); (sel_b, tag_b) ]
    when sel_a <> sel_b && tag_a <> tag_b -> (
      let legs =
        List.filter
          (fun (r : Checked.rule) ->
            let name = head_name r in
            name <> sel_a && name <> sel_b)
          (rules program)
      in
      match legs with
      | [ leg1; leg2 ] -> (
          let uses sel (rule : Checked.rule) = body_has_pred rule sel in
          let assign ~claim_sel ~cancel_sel ~claim_tag ~cancel_tag =
            Ok
              {
                claim_tag;
                cancel_tag;
                selected_claim = claim_sel;
                selected_cancel = cancel_sel;
              }
          in
          match uses sel_a leg1, uses sel_b leg1, uses sel_a leg2, uses sel_b leg2 with
          | true, false, false, true ->
              if is_claim_like leg1 && not (is_claim_like leg2) then
                assign ~claim_sel:sel_a ~cancel_sel:sel_b ~claim_tag:tag_a
                  ~cancel_tag:tag_b
              else if is_claim_like leg2 && not (is_claim_like leg1) then
                assign ~claim_sel:sel_b ~cancel_sel:sel_a ~claim_tag:tag_b
                  ~cancel_tag:tag_a
              else
                error "CLOG-E2772" span
                  "FC05 dispatch port: expected one take/claim rule with a \
                   paid or validity comparison and one drop/cancel rule that \
                   only checks a signer"
          | false, true, true, false ->
              if is_claim_like leg1 && not (is_claim_like leg2) then
                assign ~claim_sel:sel_b ~cancel_sel:sel_a ~claim_tag:tag_b
                  ~cancel_tag:tag_a
              else if is_claim_like leg2 && not (is_claim_like leg1) then
                assign ~claim_sel:sel_a ~cancel_sel:sel_b ~claim_tag:tag_a
                  ~cancel_tag:tag_b
              else
                error "CLOG-E2772" span
                  "FC05 dispatch port: expected one take/claim rule with a \
                   paid or validity comparison and one drop/cancel rule that \
                   only checks a signer"
          | _ ->
              error "CLOG-E2772" span
                "FC05 dispatch port: expected one policy rule per selection \
                 predicate")
      | _ ->
          error "CLOG-E2772" span
            "FC05 dispatch port: expected two policy heads besides the two \
             selection rules")
  | _ ->
      error "CLOG-E2772" span
        "FC05 dispatch port: expected two selection rules of the form \
         Sel(A) :- tx_redeemer_constr(A), Tag(A)."

let discover_dispatch_names program span =
  let heads = List.map head_name (rules program) in
  if
    List.mem classic_dispatch_names.selected_claim heads
    && List.mem classic_dispatch_names.selected_cancel heads
  then Ok classic_dispatch_names
  else discover_generic_dispatch_names program span

let is_dispatch_port (program : Checked.program) =
  let heads = List.map (fun (r : Checked.rule) -> head_name r) (rules program) in
  (List.mem "selected_claim" heads && List.mem "selected_cancel" heads)
  ||
  match selection_pairs program with
  | [ (sel_a, tag_a); (sel_b, tag_b) ]
    when sel_a <> sel_b && tag_a <> tag_b && List.length (rules program) = 4 ->
      true
  | _ -> false

let tx_relation_specs =
  [
    ("tx_signatory", [ (`Pkh, `Out) ], `Nondet);
    ("tx_redeemer_constr", [ (`Integer, `Out) ], `Semidet);
    ("tx_validity_lower", [ (`Integer, `Out) ], `Semidet);
    ("tx_output", [ (`Pkh, `Out); (`Integer, `Out) ], `Nondet);
  ]

let dispatch_relation_specs (names : dispatch_names) =
  tx_relation_specs
  @ [
      (names.claim_tag, [ (`Integer, `In) ], `Semidet);
      (names.cancel_tag, [ (`Integer, `In) ], `Semidet);
      (names.selected_claim, [ (`Integer, `Out) ], `Semidet);
      (names.selected_cancel, [ (`Integer, `Out) ], `Semidet);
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

type field_kind = Field_pkh | Field_int

type datum_layout = {
  predicate : string;
  fields : field_kind list;
  arity : int;
}

type claim_legs = {
  claim_rule : Checked.rule;
  signer_goal : Checked.goal;
  signer_index : int;
  aggregate_goal : Checked.goal option;
  payout_comparison : Checked.goal option;
  minimum_index : int option;
  validity_goal : Checked.goal option;
  validity_comparison : Checked.goal option;
  deadline_index : int option;
  datum_goal : Checked.goal;
  layout : datum_layout;
}

type cancel_legs = {
  cancel_rule : Checked.rule;
  signer_goal : Checked.goal;
  signer_index : int;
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

let reserved_pred (names : dispatch_names) = function
  | "tx_signatory" | "tx_redeemer_constr" | "tx_validity_lower" | "tx_output" ->
      true
  | name ->
      name = names.claim_tag || name = names.cancel_tag
      || name = names.selected_claim || name = names.selected_cancel

let plain_pred_names (rule : Checked.rule) =
  List.filter_map
    (fun (g : Checked.goal) ->
      if plain_goal g then Some g.atom.predicate else None)
    rule.body

let field_kind_of_typ = function
  | Checked.Named "payment_key_hash" -> Some Field_pkh
  | Checked.Integer -> Some Field_int
  | Checked.String | Checked.Named _ -> None

let inspect_datum_declaration (declaration : Checked.declaration) span =
  if
    declaration.determinism <> Checked.Semidet
    || declaration.multiplicity <> Checked.Set
  then
    error "CLOG-E2770" span
      (Printf.sprintf
         "FC05 dispatch port: datum product `%s` must be semidet Set"
         declaration.name)
  else
    let rec loop index kinds unplaceable = function
      | [] ->
          if unplaceable <> [] then
            error "CLOG-E2770" span
              (Printf.sprintf
                 "FC05 dispatch port: datum product `%s` has an extra field \
                  that cannot be placed in Constr 0 (index %s is not \
                  payment_key_hash or integer)"
                 declaration.name
                 (String.concat ", " (List.map string_of_int (List.rev unplaceable))))
          else if kinds = [] then
            error "CLOG-E2770" span
              (Printf.sprintf
                 "FC05 dispatch port: datum product `%s` must declare at least \
                  one field"
                 declaration.name)
          else
            let fields = List.rev kinds in
            Ok
              {
                predicate = declaration.name;
                fields;
                arity = List.length fields;
              }
      | (arg : Checked.declaration_argument) :: rest ->
          if arg.mode <> Checked.Out then
            error "CLOG-E2770" arg.span
              (Printf.sprintf
                 "FC05 dispatch port: datum product `%s` field %d must be an \
                  output"
                 declaration.name index)
          else (
            match field_kind_of_typ arg.typ with
            | Some kind -> loop (index + 1) (kind :: kinds) unplaceable rest
            | None -> loop (index + 1) kinds (index :: unplaceable) rest)
    in
    loop 0 [] [] declaration.arguments

let find_datum_layout program ~dispatch (claim_rule : Checked.rule)
    (cancel_rule : Checked.rule) span =
  let claim_plain = plain_pred_names claim_rule in
  let cancel_plain = plain_pred_names cancel_rule in
  let shared =
    List.filter
      (fun name ->
        (not (reserved_pred dispatch name)) && List.mem name cancel_plain)
      claim_plain
    |> List.sort_uniq String.compare
  in
  match shared with
  | [] ->
      error "CLOG-E2770" span
        "FC05 dispatch port: no datum product predicate is declared; claim \
         and cancel must share one product whose argument order is the Constr \
         0 layout"
  | _ :: _ :: _ as extra ->
      error "CLOG-E2770" span
        (Printf.sprintf
           "FC05 dispatch port: unexpected extra datum predicate set (found: \
            %s)"
           (String.concat ", " extra))
  | [ name ] -> (
      match find_declaration program name with
      | Some { form = Checked.Predicate declaration; span = decl_span; _ } ->
          inspect_datum_declaration declaration decl_span
      | Some { span = decl_span; _ } ->
          error "CLOG-E2770" decl_span
            (Printf.sprintf
               "FC05 dispatch port: `%s` is not a predicate declaration" name)
      | None ->
          error "CLOG-E2770" span
            (Printf.sprintf
               "FC05 dispatch port: datum product declaration `%s` is missing"
               name))

let exact_name_set ~code ~span ~label found expected =
  let sort = List.sort String.compare in
  if sort found = sort expected then Ok ()
  else
    error code span
      (Printf.sprintf
         "FC05 dispatch port: unexpected %s set (found: %s)" label
         (String.concat ", " found))

let find_claim_cancel_rules program ~dispatch span =
  let all = rules program in
  let rule_names = List.map head_name all in
  let legs =
    List.filter
      (fun (r : Checked.rule) ->
        let name = head_name r in
        name <> dispatch.selected_claim && name <> dispatch.selected_cancel)
      all
  in
  if List.length all <> 4 then
    error "CLOG-E2772" span
      (Printf.sprintf "FC05 dispatch port: unexpected rule set (found: %s)"
         (String.concat ", " rule_names))
  else
    let claims =
      List.filter (fun r -> body_has_pred r dispatch.selected_claim) legs
    in
    let cancels =
      List.filter (fun r -> body_has_pred r dispatch.selected_cancel) legs
    in
    match claims, cancels with
    | [ claim_rule ], [ cancel_rule ]
      when head_name claim_rule <> head_name cancel_rule ->
        let* () =
          exact_name_set ~code:"CLOG-E2772" ~span ~label:"rule" rule_names
            [
              dispatch.selected_claim;
              dispatch.selected_cancel;
              head_name claim_rule;
              head_name cancel_rule;
            ]
        in
        Ok (claim_rule, cancel_rule)
    | _ ->
        error "CLOG-E2772" span
          (Printf.sprintf
             "FC05 dispatch port: expected one claim rule that calls `%s` \
              and one cancel rule that calls `%s`"
             dispatch.selected_claim dispatch.selected_cancel)

let validate_fact_set program ~dispatch span =
  let fact_names =
    List.filter_map
      (fun (statement : Checked.statement) ->
        match statement.form with
        | Checked.Fact atom -> Some atom.predicate
        | Checked.Predicate _ | Checked.Rule _ | Checked.Query _ -> None)
      program
  in
  exact_name_set ~code:"CLOG-E2771" ~span ~label:"fact" fact_names
    [ dispatch.claim_tag; dispatch.cancel_tag ]

let validate_declaration_set program ~dispatch ~layout ~claim_rule ~cancel_rule
    span =
  let decl_names =
    List.filter_map
      (fun (statement : Checked.statement) ->
        match statement.form with
        | Checked.Predicate declaration -> Some declaration.name
        | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
      program
  in
  let expected =
    [
      "tx_signatory";
      "tx_redeemer_constr";
      dispatch.claim_tag;
      dispatch.cancel_tag;
      dispatch.selected_claim;
      dispatch.selected_cancel;
      layout.predicate;
      head_name claim_rule;
      head_name cancel_rule;
    ]
  in
  let expected =
    if body_has_pred claim_rule "tx_validity_lower"
       || body_has_pred cancel_rule "tx_validity_lower"
    then "tx_validity_lower" :: expected
    else expected
  in
  let expected =
    if body_has_pred claim_rule "tx_output" || body_has_pred cancel_rule "tx_output"
    then "tx_output" :: expected
    else expected
  in
  exact_name_set ~code:"CLOG-E2770" ~span ~label:"declaration" decl_names
    expected

let validate_present_relations program ~dispatch ~claim_rule ~cancel_rule span =
  let needed name =
    match name with
    | "tx_validity_lower" ->
        body_has_pred claim_rule name || body_has_pred cancel_rule name
    | "tx_output" ->
        body_has_pred claim_rule name || body_has_pred cancel_rule name
    | _ -> true
  in
  List.fold_left
    (fun acc spec ->
      let* () = acc in
      let name, _, _ = spec in
      if needed name then
        let* _ = validate_declaration program ~fallback:span spec in
        Ok ()
      else Ok ())
    (Ok ()) (dispatch_relation_specs dispatch)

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

let unary_var_goal ~label (goal : Checked.goal) =
  match goal.atom.arguments with
  | [ term ] -> (
      match term_var term with
      | Some name -> Ok name
      | None ->
          error "CLOG-E2772" goal.span
            (Printf.sprintf
               "FC05 dispatch port: %s must carry one variable" label))
  | _ ->
      error "CLOG-E2772" goal.span
        (Printf.sprintf "FC05 dispatch port: %s must be unary" label)

let datum_field_vars ~layout (goal : Checked.goal) =
  if goal.atom.predicate <> layout.predicate then
    error "CLOG-E2772" goal.span
      (Printf.sprintf
         "FC05 dispatch port: expected datum product `%s`" layout.predicate)
  else if List.length goal.atom.arguments <> layout.arity then
    error "CLOG-E2772" goal.span
      (Printf.sprintf
         "FC05 dispatch port: datum product `%s` must have %d arguments"
         layout.predicate layout.arity)
  else
    let rec loop index acc = function
      | [], [] -> Ok (List.rev acc)
      | term :: terms, kind :: kinds -> (
          match term_var term with
          | Some name -> loop (index + 1) ((index, name, kind) :: acc) (terms, kinds)
          | None ->
              error "CLOG-E2772" term.span
                (Printf.sprintf
                   "FC05 dispatch port: datum product field %d must be a \
                    variable"
                   index))
      | _ ->
          error "CLOG-E2772" goal.span
            "FC05 dispatch port: datum product arity mismatch"
    in
    loop 0 [] (goal.atom.arguments, layout.fields)

let lookup_field fields name =
  List.find_opt (fun (_index, var, _kind) -> var = name) fields

let collect_goals ~layout_pred ~selection_pred (body : Checked.goal list) =
  let rec loop sel dat sigg sums vals cmps extras = function
    | [] ->
        Ok
          ( List.rev sel,
            List.rev dat,
            List.rev sigg,
            List.rev sums,
            List.rev vals,
            List.rev cmps,
            List.rev extras )
    | (goal : Checked.goal) :: rest ->
        if Option.is_some goal.comparison then
          loop sel dat sigg sums vals (goal :: cmps) extras rest
        else if Option.is_some goal.aggregate then (
          match goal.aggregate with
          | Some (Checked.Sum _) when goal.atom.predicate = "tx_output" ->
              loop sel dat sigg (goal :: sums) vals cmps extras rest
          | _ -> loop sel dat sigg sums vals cmps (goal :: extras) rest)
        else if not (plain_goal goal) then
          loop sel dat sigg sums vals cmps (goal :: extras) rest
        else if goal.atom.predicate = selection_pred then
          loop (goal :: sel) dat sigg sums vals cmps extras rest
        else if goal.atom.predicate = layout_pred then
          loop sel (goal :: dat) sigg sums vals cmps extras rest
        else if goal.atom.predicate = "tx_signatory" then
          loop sel dat (goal :: sigg) sums vals cmps extras rest
        else if goal.atom.predicate = "tx_validity_lower" then
          loop sel dat sigg sums (goal :: vals) cmps extras rest
        else loop sel dat sigg sums vals cmps (goal :: extras) rest
  in
  loop [] [] [] [] [] [] [] body

let ge_operands (goal : Checked.goal) =
  match goal.comparison with
  | Some
      {
        operator = Syntax.Greater_equal;
        left;
        right;
        _;
      } -> (
      match term_var left, term_var right with
      | Some l, Some r -> Ok (l, r)
      | _ ->
          error "CLOG-E2772" goal.span
            "FC05 dispatch port: comparison operands must be variables")
  | Some _ ->
      error "CLOG-E2772" goal.span
        "FC05 dispatch port: claim comparisons must use >="
  | None ->
      error "CLOG-E2772" goal.span
        "FC05 dispatch port: expected a comparison goal"

let validate_claim_rule ~layout ~selection_pred (rule : Checked.rule) =
  let* sel, dat, sigg, sums, vals, cmps, extras =
    collect_goals ~layout_pred:layout.predicate ~selection_pred rule.body
  in
  match extras with
  | extra :: _ ->
      error "CLOG-E2772" extra.span
        (Printf.sprintf
           "FC05 dispatch port: unexplained extra predicate `%s` in the claim \
            rule"
           extra.atom.predicate)
  | [] -> (
      match sel, dat, sigg with
      | [ selection ], [ datum ], [ signer ] ->
          let* action = unary_var_goal ~label:selection_pred selection in
          let* fields = datum_field_vars ~layout datum in
          let* signer_v = unary_var_goal ~label:"tx_signatory" signer in
          let* signer_index, signer_kind =
            match lookup_field fields signer_v with
            | Some (index, _, kind) -> Ok (index, kind)
            | None ->
                error "CLOG-E2772" signer.span
                  "FC05 dispatch port: tx_signatory must use a datum product \
                   argument (signer index = that argument position)"
          in
          let* () =
            match signer_kind with
            | Field_pkh -> Ok ()
            | Field_int ->
                error "CLOG-E2772" signer.span
                  "FC05 dispatch port: claim signer must be a \
                   payment_key_hash datum field"
          in
          let* paid =
            match sums with
            | [] -> Ok None
            | [ aggregate ] -> (
                match
                  ( aggregate.aggregate,
                    aggregate.atom.arguments )
                with
                | ( Some (Checked.Sum { value; result; _ }),
                    [ out_payee; out_amount ] ) -> (
                    match
                      ( term_var out_payee,
                        term_var out_amount,
                        term_var value,
                        term_var result )
                    with
                    | Some payee, Some amount, Some value_v, Some paid_v
                      when payee = signer_v && amount = value_v ->
                        Ok (Some (aggregate, amount, paid_v))
                    | _ ->
                        error "CLOG-E2772" aggregate.span
                          "FC05 dispatch port: paid fold must be \
                           sum(tx_output(Signer, Amount), Amount, Paid) using \
                           the claim signer")
                | _ ->
                    error "CLOG-E2772" aggregate.span
                      "FC05 dispatch port: paid fold must be a tx_output sum")
            | extra :: _ ->
                error "CLOG-E2772" extra.span
                  "FC05 dispatch port: claim rule states more than one paid fold"
          in
          let* lower =
            match vals with
            | [] -> Ok None
            | [ validity ] ->
                let* lower_v =
                  unary_var_goal ~label:"tx_validity_lower" validity
                in
                Ok (Some (validity, lower_v))
            | extra :: _ ->
                error "CLOG-E2772" extra.span
                  "FC05 dispatch port: claim rule states more than one \
                   tx_validity_lower"
          in
          let assign_cmp ~paid_var ~lower_var remaining (goal : Checked.goal) =
            let* left, right = ge_operands goal in
            match remaining, paid_var, lower_var with
            | `Need_both, Some paid_v, Some _lower_v when left = paid_v -> (
                match lookup_field fields right with
                | Some (index, _, Field_int) ->
                    Ok (`Need_deadline, Some (goal, index), None)
                | Some _ | None ->
                    error "CLOG-E2772" goal.span
                      "FC05 dispatch port: paid comparison must be Paid >= a \
                       datum integer field (minimum index = that argument \
                       position)")
            | `Need_both, Some _, Some lower_v when left = lower_v -> (
                match lookup_field fields right with
                | Some (index, _, Field_int) ->
                    Ok (`Need_minimum, None, Some (goal, index))
                | Some _ | None ->
                    error "CLOG-E2772" goal.span
                      "FC05 dispatch port: validity comparison must be Lower \
                       >= a datum integer field (deadline index = that \
                       argument position)")
            | `Need_minimum, Some paid_v, _ when left = paid_v -> (
                match lookup_field fields right with
                | Some (index, _, Field_int) ->
                    Ok (`Done, Some (goal, index), None)
                | Some _ | None ->
                    error "CLOG-E2772" goal.span
                      "FC05 dispatch port: paid comparison must be Paid >= a \
                       datum integer field")
            | `Need_deadline, _, Some lower_v when left = lower_v -> (
                match lookup_field fields right with
                | Some (index, _, Field_int) ->
                    Ok (`Done, None, Some (goal, index))
                | Some _ | None ->
                    error "CLOG-E2772" goal.span
                      "FC05 dispatch port: validity comparison must be Lower \
                       >= a datum integer field")
            | `Need_paid, Some paid_v, _ when left = paid_v -> (
                match lookup_field fields right with
                | Some (index, _, Field_int) ->
                    Ok (`Done, Some (goal, index), None)
                | Some _ | None ->
                    error "CLOG-E2772" goal.span
                      "FC05 dispatch port: paid comparison must be Paid >= a \
                       datum integer field")
            | `Need_deadline_only, _, Some lower_v when left = lower_v -> (
                match lookup_field fields right with
                | Some (index, _, Field_int) ->
                    Ok (`Done, None, Some (goal, index))
                | Some _ | None ->
                    error "CLOG-E2772" goal.span
                      "FC05 dispatch port: validity comparison must be Lower \
                       >= a datum integer field")
            | _ ->
                error "CLOG-E2772" goal.span
                  "FC05 dispatch port: unexplained extra comparison in the \
                   claim rule"
          in
          let paid_var = Option.map (fun (_, _, p) -> p) paid in
          let lower_var = Option.map snd lower in
          let initial_state =
            match paid, lower with
            | Some _, Some _ -> `Need_both
            | Some _, None -> `Need_paid
            | None, Some _ -> `Need_deadline_only
            | None, None -> `Need_none
          in
          let* payout, deadline_cmp =
            match initial_state, cmps with
            | `Need_none, [] -> Ok (None, None)
            | `Need_none, extra :: _ ->
                error "CLOG-E2772" extra.span
                  "FC05 dispatch port: unexplained extra comparison in the \
                   claim rule"
            | _, [] ->
                error "CLOG-E2772" rule.span
                  "FC05 dispatch port: claim must compare a datum field to \
                   the paid sum and/or tx_validity_lower"
            | state, first :: rest ->
                let rec walk state payout deadline = function
                  | [] -> (
                      match state with
                      | `Done | `Need_none -> Ok (payout, deadline)
                      | `Need_both | `Need_minimum | `Need_deadline
                      | `Need_paid | `Need_deadline_only ->
                          error "CLOG-E2772" rule.span
                            "FC05 dispatch port: claim must compare a datum \
                             field to the paid sum and/or tx_validity_lower")
                  | goal :: more ->
                      let* next, pay_part, dead_part =
                        assign_cmp ~paid_var ~lower_var state goal
                      in
                      let payout =
                        match pay_part with
                        | Some _ as v -> v
                        | None -> payout
                      in
                      let deadline =
                        match dead_part with
                        | Some _ as v -> v
                        | None -> deadline
                      in
                      walk next payout deadline more
                in
                walk state None None (first :: rest)
          in
          let* () =
            match paid, payout with
            | None, None | Some _, Some _ -> Ok ()
            | Some _, None | None, Some _ ->
                error "CLOG-E2772" rule.span
                  "FC05 dispatch port: paid fold and Paid >= Minimum must \
                   occur together"
          in
          let* () =
            match lower, deadline_cmp with
            | None, None | Some _, Some _ -> Ok ()
            | Some _, None | None, Some _ ->
                error "CLOG-E2772" rule.span
                  "FC05 dispatch port: tx_validity_lower and Lower >= \
                   Deadline must occur together"
          in
          let* () =
            match paid, lower with
            | None, None ->
                error "CLOG-E2772" rule.span
                  "FC05 dispatch port: claim must compare a datum field to \
                   the paid sum and/or tx_validity_lower"
            | _ -> Ok ()
          in
          let* () =
            let expected_head =
              match paid_var, lower_var with
              | Some paid_v, Some lower_v -> [ paid_v; lower_v ]
              | Some paid_v, None -> [ paid_v ]
              | None, Some lower_v -> [ lower_v ]
              | None, None -> []
            in
            let head_vars =
              List.filter_map term_var rule.head.arguments
            in
            if
              List.length head_vars = List.length rule.head.arguments
              && head_vars = expected_head
            then Ok ()
            else
              error "CLOG-E2772" rule.head.span
                "FC05 dispatch port: claim head must bind the paid sum \
                 and/or validity lower variables the body computes"
          in
          let distinct =
            let datum_names = List.map (fun (_i, name, _) -> name) fields in
            let amount =
              match paid with Some (_, amount, _) -> [ amount ] | None -> []
            in
            let paid_name =
              match paid_var with Some name -> [ name ] | None -> []
            in
            let lower_name =
              match lower_var with Some name -> [ name ] | None -> []
            in
            [ action ] @ datum_names @ amount @ paid_name @ lower_name
          in
          let* () =
            require_distinct_binders ~code:"CLOG-E2772" ~span:rule.span
              ~label:rule.head.predicate distinct
          in
          Ok
            {
              claim_rule = rule;
              signer_goal = signer;
              signer_index;
              aggregate_goal = Option.map (fun (g, _, _) -> g) paid;
              payout_comparison = Option.map fst payout;
              minimum_index = Option.map snd payout;
              validity_goal = Option.map fst lower;
              validity_comparison = Option.map fst deadline_cmp;
              deadline_index = Option.map snd deadline_cmp;
              datum_goal = datum;
              layout;
            }
      | _ ->
          error "CLOG-E2772" rule.span
            (Printf.sprintf
               "FC05 dispatch port: the claim rule must use `%s`, the datum \
                product, and tx_signatory"
               selection_pred))

let validate_cancel_rule ~layout ~selection_pred (rule : Checked.rule) =
  let* sel, dat, sigg, sums, vals, cmps, extras =
    collect_goals ~layout_pred:layout.predicate ~selection_pred rule.body
  in
  match extras, sums, vals, cmps with
  | extra :: _, _, _, _ ->
      error "CLOG-E2772" extra.span
        (Printf.sprintf
           "FC05 dispatch port: unexplained extra predicate `%s` in the \
            cancel rule"
           extra.atom.predicate)
  | [], extra :: _, _, _ ->
      error "CLOG-E2772" extra.span
        (Printf.sprintf
           "FC05 dispatch port: the cancel rule must state `%s`, the datum \
            product, and tx_signatory only"
           selection_pred)
  | [], [], extra :: _, _ ->
      error "CLOG-E2772" extra.span
        (Printf.sprintf
           "FC05 dispatch port: the cancel rule must state `%s`, the datum \
            product, and tx_signatory only"
           selection_pred)
  | [], [], [], extra :: _ ->
      error "CLOG-E2772" extra.span
        (Printf.sprintf
           "FC05 dispatch port: the cancel rule must state `%s`, the datum \
            product, and tx_signatory only"
           selection_pred)
  | [], [], [], [] -> (
      match sel, dat, sigg with
      | [ selection ], [ datum ], [ signer ] ->
          let* action = unary_var_goal ~label:selection_pred selection in
          let* fields = datum_field_vars ~layout datum in
          let* signer_v = unary_var_goal ~label:"tx_signatory" signer in
          let* head_var =
            match rule.head.arguments with
            | [ term ] -> (
                match term_var term with
                | Some name -> Ok name
                | None ->
                    error "CLOG-E2772" rule.head.span
                      "FC05 dispatch port: cancel head must carry the signer \
                       variable")
            | _ ->
                error "CLOG-E2772" rule.head.span
                  "FC05 dispatch port: cancel head must be unary"
          in
          let* signer_index, signer_kind =
            match lookup_field fields signer_v with
            | Some (index, _, kind) -> Ok (index, kind)
            | None ->
                error "CLOG-E2772" signer.span
                  "FC05 dispatch port: cancel tx_signatory must use a datum \
                   product argument"
          in
          let* () =
            match signer_kind with
            | Field_pkh -> Ok ()
            | Field_int ->
                error "CLOG-E2772" signer.span
                  "FC05 dispatch port: cancel signer must be a \
                   payment_key_hash datum field"
          in
          if signer_v <> head_var then
            error "CLOG-E2772" rule.span
              "FC05 dispatch port: the cancel rule must use the same signer \
               variable in the datum product, the head, and tx_signatory"
          else
            let datum_names = List.map (fun (_i, name, _) -> name) fields in
            let* () =
              require_distinct_binders ~code:"CLOG-E2772" ~span:rule.span
                ~label:rule.head.predicate (action :: datum_names)
            in
            Ok
              {
                cancel_rule = rule;
                signer_goal = signer;
                signer_index;
                datum_goal = datum;
              }
      | _ ->
          error "CLOG-E2772" rule.span
            (Printf.sprintf
               "FC05 dispatch port: the cancel rule must state `%s`, the \
                datum product, and tx_signatory"
               selection_pred))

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

let rec with_datum_reads_in_decoded ~datum reads k =
  match reads with
  | [] -> k []
  | (index, element, site_name, span, reject) :: rest ->
      Fragment.with_datum_field_in_decoded ~d2_checks:false ~datum ~index ~element
        ~site:(site site_name span) ~reject
        ~body:(fun binder ->
          with_datum_reads_in_decoded ~datum rest (fun acc ->
              k ((index, binder) :: acc)))

let build_dispatch ?output_file
    ?(check_policy = Cabol_common.Check_policy.all_on)
    (claim : claim_legs) (cancel : cancel_legs)
    ~(claim_selection : Checked.rule) ~claim_tag ~cancel_tag span =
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
        ~site:(site "fc05_cancel_finish" cancel.cancel_rule.head.span)
    with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure span "FC05 cancel finish" e
  in
  let claim_reads =
    let signer =
      [
        ( claim.signer_index,
          Fragment.Datum_bytes,
          "fc05_datum_claim_signer",
          claim.signer_goal.span,
          "FC05 claim: signer unreadable" );
      ]
    in
    let deadline =
      match claim.deadline_index, claim.validity_comparison with
      | Some index, Some goal ->
          [
            ( index,
              Fragment.Datum_int,
              "fc05_datum_deadline",
              goal.span,
              "FC05 claim: deadline unreadable" );
          ]
      | _ -> []
    in
    let minimum =
      match claim.minimum_index, claim.payout_comparison with
      | Some index, Some goal ->
          [
            ( index,
              Fragment.Datum_int,
              "fc05_datum_minimum",
              goal.span,
              "FC05 claim: minimum unreadable" );
          ]
      | _ -> []
    in
    signer @ deadline @ minimum
  in
  let cancel_reads =
    [
      ( cancel.signer_index,
        Fragment.Datum_bytes,
        "fc05_datum_cancel_signer",
        cancel.datum_goal.span,
        "FC05 cancel: signer unreadable" );
    ]
  in
  (* One decoded context per path: the checked envelope checks the Maybe
     wrapper (Just alongside the retained explicit Nothing rejection) and the
     Constr 0 envelope once, then decodes ScriptContext/TxInfo once; each arm
     projects its datum fields from that decoded datum and runs its signer,
     validity and paid reads against the decoded context instead of
     re-walking ScriptContext per read. Order is purpose gate -> one
     Maybe/datum envelope -> context/TxInfo decode -> dispatch -> field
     reads, so a malformed datum still rejects with the envelope error
     before any TxInfo decode. Per-arm reads stay inside their own arm so
     the other arm's fields cannot reject a well-formed arm. *)
  let* fragment =
    match
      Fragment.with_spending_datum_checked_in_context ~d2_checks:false ~scope
        ~context_var:"ctx" ~constr_tag:0 ~constr_arity:claim.layout.arity
        ~envelope_site:(site "fc05_datum_constr" claim.datum_goal.span)
        ~envelope_reject:"FC05 dispatch: datum constructor shape mismatch"
        ~decoder_use_site:projection_site
        ~stable_projection_site:(Some projection_site)
        ~context_reject:"FC05 dispatch: redeemer action is unknown or malformed"
        ~body:(fun datum context ->
          let* claim_branch =
            with_datum_reads_in_decoded ~datum claim_reads (fun binders ->
                  let signer_var = List.assoc claim.signer_index binders in
                  let* after_paid =
                    match
                      ( claim.aggregate_goal,
                        claim.payout_comparison,
                        claim.minimum_index )
                    with
                    | Some aggregate, Some payout, Some minimum_index ->
                        let minimum_var = List.assoc minimum_index binders in
                        Enrolled.bounded_value_paid_to_at_least_bound_in_context
                          ~bounds:Enrolled.bounds ~context
                          ~beneficiary_var:signer_var ~minimum_var
                          ~loop_site:
                            (site "fc05_claim_paid_loop" aggregate.span)
                          ~projection_site:
                            (site "fc05_claim_paid_projection" aggregate.span)
                          ~filter_site:
                            (site "fc05_claim_paid_filter" aggregate.span)
                          ~sum_site:(site "fc05_claim_paid_sum" aggregate.span)
                          ~threshold_site:
                            (site "fc05_claim_paid_threshold" payout.span)
                          ~overflow_site:
                            (site "fc05_claim_paid_overflow" payout.span)
                          ~reject:
                            "FC05 claim: paid to signer is below the minimum"
                          ~overflow_reject:
                            "FC05 claim: output walk exceeded its bound"
                          ~success:claim_done
                    | None, None, None -> Ok claim_done
                    | _ ->
                        Error
                          {
                            code = "CLOG-E2775";
                            message =
                              "FC05 claim: paid fold is only partially stated";
                          }
                  in
                  let* after_valid =
                    match claim.validity_comparison, claim.deadline_index with
                    | Some vcmp, Some deadline_index ->
                        let deadline_var =
                          List.assoc deadline_index binders
                        in
                        Fragment
                        .validity_starts_at_or_after_bound_in_context ~context
                          ~deadline_var
                          ~site:(site "fc05_claim_validity" vcmp.span)
                          ~reject:"FC05 claim: validity is before the deadline"
                          ~success:after_paid
                    | None, None -> Ok after_paid
                    | _ ->
                        Error
                          {
                            code = "CLOG-E2775";
                            message =
                              "FC05 claim: validity comparison is only \
                               partially stated";
                          }
                  in
                  Enrolled.signer_present_bound_in_context ~d2_checks:false
                    ~bounds:Enrolled.bounds ~context ~pkh_var:signer_var
                    ~overflow_site:
                      (site "fc05_claim_signer" claim.signer_goal.span)
                    ~overflow_reject:
                      "CardaLog signatories exceed enrolled bound"
                    ~site:(site "fc05_claim_signer" claim.signer_goal.span)
                    ~reject:"FC05 claim: required signer did not sign"
                    ~success:after_valid ())
          in
          let* cancel_branch =
            with_datum_reads_in_decoded ~datum cancel_reads (fun binders ->
                let signer_var = List.assoc cancel.signer_index binders in
                Enrolled.signer_present_bound_in_context ~d2_checks:false
                  ~bounds:Enrolled.bounds ~context ~pkh_var:signer_var
                  ~overflow_site:
                    (site "fc05_cancel_signer" cancel.signer_goal.span)
                  ~overflow_reject:
                    "CardaLog signatories exceed enrolled bound"
                  ~site:(site "fc05_cancel_signer" cancel.signer_goal.span)
                  ~reject:"FC05 cancel: required signer did not sign"
                  ~success:cancel_done ())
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
              constr_site = site "fc05_cancel_branch" cancel.cancel_rule.span;
              constr_branch = cancel_branch;
            }
          in
          let first, second =
            if claim_tag < cancel_tag then claim_br, cancel_br
            else cancel_br, claim_br
          in
          Fragment.dispatch_redeemer_constr_in_context ~context
            ~branches:[ first; second ] ~dispatch_site
            ~reject:"FC05 dispatch: redeemer action is unknown or malformed")
    with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure span "FC05 dispatch context" e
  in
  (* Lane 61: the arms read datum fields but never the spent TxOutRef, so
     prove the Spending ScriptInfo payload shape here. The policy-aware
     gate checks first-level Data kinds, the TxOutRef / Credential / Maybe
     envelopes and the TxCert tag bound; this dispatch route threads the
     effective check policy ([try_compile_with]'s [check_policy],
     defaulting to [all_on]) into the gate, matching the sibling FC06 /
     locked ledger-context-off semantics. Datum
     contents inside Just stay readers' business, as do per-variant TxCert
     arities (the envelope-only law). *)
  (* Lane 63: the outer policy gate already proves tag, arity and the
     full payload, so the discharged backend tag walk would be dead code;
     skip it. *)
  let term = Fragment.term ~skip_guard:true fragment in
  let gate_names = Purpose_shape_gate.binder_names term in
  let gate_term =
    Purpose_shape_gate.gate_term
      ~policy:check_policy
      ~purpose:Cabol_kernel.Script_context.Spending ~context_var:"ctx"
      ~reject:"FC05 dispatch: malformed Spending ScriptInfo" ~body:term
      ~sp:(Backend.Cps_builder.synthetic_span ())
      ()
  in
  let gate_locs = List.map (fun name -> (name, projection_site.loc)) gate_names in
  let cps_program =
    Backend.Cps_builder.program ~name:"CardaLog-FC05-claim-cancel-dispatch"
      ~params:[ "ctx" ] ~body:gate_term ()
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
  let source_map_locs =
    Backend.Backend_input.
      {
        source_map_locs with
        loc_map = gate_locs @ source_map_locs.loc_map;
        use_locs = gate_locs @ source_map_locs.use_locs;
        use_site_names = gate_names @ source_map_locs.use_site_names;
      }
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
    let* names = discover_dispatch_names program span in
    let* claim_rule, cancel_rule =
      find_claim_cancel_rules program ~dispatch:names span
    in
    let* () = validate_fact_set program ~dispatch:names span in
    let* layout =
      find_datum_layout program ~dispatch:names claim_rule cancel_rule span
    in
    let* () =
      validate_declaration_set program ~dispatch:names ~layout ~claim_rule
        ~cancel_rule span
    in
    let* () =
      validate_present_relations program ~dispatch:names ~claim_rule
        ~cancel_rule span
    in
    let* claim_selection_rule = rule_for program names.selected_claim span in
    let* cancel_selection_rule = rule_for program names.selected_cancel span in
    let* claim_selection =
      validate_selection_rule claim_selection_rule names.claim_tag
    in
    let* _cancel_selection =
      validate_selection_rule cancel_selection_rule names.cancel_tag
    in
    let* claim =
      validate_claim_rule ~layout ~selection_pred:names.selected_claim
        claim_rule
    in
    let* cancel =
      validate_cancel_rule ~layout ~selection_pred:names.selected_cancel
        cancel_rule
    in
    let* claim_tag, claim_tag_span =
      integer_fact program names.claim_tag span
    in
    let* cancel_tag, _cancel_tag_span =
      integer_fact program names.cancel_tag span
    in
    let* () =
      if claim_tag <> cancel_tag then Ok ()
      else
        error "CLOG-E2773" claim_tag_span
          (Printf.sprintf
             "FC05 dispatch port: `%s` and `%s` must be distinct Constr tags"
             names.claim_tag names.cancel_tag)
    in
    let* lowered =
      build_dispatch ?output_file ~check_policy claim cancel ~claim_selection
        ~claim_tag ~cancel_tag span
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

