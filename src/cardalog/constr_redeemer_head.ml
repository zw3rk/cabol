(** R-L (gap-closure 2026-10-03) — [constr_redeemer] redeemer-payload clause
    schema: typed Constr redeemer tag + positional payload binding.

    Closes the cardalog half of the redeemer-payload-binding gap: until now
    only the constructor TAG was readable ([tx_redeemer_constr/1] /
    [tx_redeemer_int/1]); payload fields were unreachable, so corpus legs
    reading a redeemer payload ("no relation reads an integer redeemer") were
    gapped (CLG-15, census class [redeemer-payload-binding]).

    The form is a reserved relation in the [tx_redeemer_constr/1] family:

      {v
      pred constr_redeemer(integer::in, integer::out, payment_key_hash::out)
        is semidet.
      pred claim(integer::out) is semidet.

      claim(Choice) :- constr_redeemer(1, Choice), tx_signatory(Choice).
      claim(L) :- constr_redeemer(0, _Proof), tx_validity_lower(L),
                  L >= 100.
      v}

    - Argument 0 is the constructor tag, declared [integer::in]: the author
      states the tag the clause matches (the checked In discipline therefore
      requires a ground literal — exactly a pattern position). Tag mismatch is
      ordinary clause failure: the next constr_redeemer clause tries, and a
      context matching no clause rejects.
    - Arguments 1.. enumerate the payload fields positionally, declared
      [integer::out] (an integer field) or [payment_key_hash::out] (a byte
      field usable as a signer key). They bind as ordinary Out variables for
      later grounded use (CLG-07); [_]-prefixed fields are the CLG-05 ignored
      spellings and are still schema-checked (LD-D1: an ignored position is
      never an unchecked one — every field is projected and decoded).
    - The declaration IS the schema: field arity and field types are the
      declared terms, so a malformed use fails the checked schema with the
      located CLOG-E20xx diagnostics (arity E2002, type E2004/E2013, unground
      comparison input E2003, unfresh Out E2009).

    Body language (fail-closed beyond it): [tx_signatory(Field)], and
    [tx_validity_lower(L)] followed by [L >= Field|Integer] (or the same
    comparison spelled [Field|Integer <= L]) — the field is the comparison
    operand, so a bound field provably reaches a body comparison. Everything
    else in a marked program is refused with a located diagnostic: this route
    recognises the program, so it never silently falls through.

    Lowering mirrors [Fc05_dispatch_family]: one [dispatch_redeemer_constr]
    arm per clause (exact tag + exact field arity before the arm body), each
    field projected by [with_redeemer_field] (decode, never assume), signer
    legs by [signer_present_bound], validity legs by
    [validity_starts_at_or_after_bound]/[validity_starts_at_or_after]. *)

module Backend = Cabol_backend
module Fragment = Backend.Residual_sc_fragment

let language_id = "cardalog"
let language_version = "0.0.0"
let scope_name = "cardalog-constr-redeemer-head"
let seed = "cardalog-rl-constr-redeemer-v1"

(* The route-local diagnostic range CLOG-E2900..E2909 is owned here. *)
let code_schema = "CLOG-E2900"
let code_first_goal = "CLOG-E2901"
let code_tag = "CLOG-E2902"
let code_fields = "CLOG-E2903"
let code_body = "CLOG-E2904"
let code_inventory = "CLOG-E2905"
let code_entry = "CLOG-E2906"
let code_external = "CLOG-E2907"
let code_validity_shape = "CLOG-E2909"

type error = { code : string; span : Syntax.span; message : string }

let format_error (e : error) =
  Printf.sprintf "%s: %s: %s" e.code (Syntax.string_of_span e.span) e.message

let string_of_error = format_error

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let error code span message = Error { code; span; message }

let default_span filename =
  { Syntax.start_pos = { filename; line = 1; column = 1 };
    end_pos = { filename; line = 1; column = 1 } }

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

let fragment_failure span what (e : Fragment.error) =
  error "CLOG-E2775" span
    (Printf.sprintf "constr_redeemer route: %s: %s" what
       (Fragment.error_message e))

(** {1 Recognition} *)

let schema_name = "constr_redeemer"

let rules (program : Checked.program) =
  List.filter_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Rule rule -> Some rule
      | Checked.Predicate _ | Checked.Fact _ | Checked.Query _ -> None)
    program

let find_declaration (program : Checked.program) name =
  List.find_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Predicate declaration when declaration.name = name ->
          Some declaration
      | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ ->
          None)
    program

let declaration_names (program : Checked.program) =
  List.filter_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Predicate declaration -> Some declaration.name
      | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
    program

let is_constr_redeemer_goal (goal : Checked.goal) =
  (not goal.negated)
  && goal.aggregate = None
  && goal.comparison = None
  && goal.atom.predicate = schema_name

(** The marker: a [constr_redeemer] declaration plus at least one goal use.
    Without both, the program is not this route's (fall through). *)
let is_constr_redeemer_port (program : Checked.program) =
  match find_declaration program schema_name with
  | None -> false
  | Some _ ->
      List.exists
        (fun (rule : Checked.rule) ->
          List.exists is_constr_redeemer_goal rule.body)
        (rules program)

type field_kind = Int_field | Bytes_field

let field_kind_of (argument : Checked.declaration_argument) :
    (field_kind, error) result =
  match (argument.typ, argument.mode) with
  | Checked.Integer, Checked.Out -> Ok Int_field
  | Checked.Named "payment_key_hash", Checked.Out -> Ok Bytes_field
  | _ ->
      error code_schema argument.span
        "constr_redeemer field schema terms must be `integer::out` (an \
         integer field) or `payment_key_hash::out` (a byte field)"

(** The clause schema carried by the author's own declaration. *)
type schema = {
  span : Syntax.span;
  fields : field_kind list;  (** payload fields, positional; tag excluded *)
}

let check_schema (program : Checked.program) : (schema, error) result =
  match find_declaration program schema_name with
  | None -> error code_schema (default_span "<none>") "no constr_redeemer declaration"
  | Some (declaration : Checked.declaration) -> (
      match declaration.arguments with
      | [] ->
          error code_schema declaration.span
            "constr_redeemer needs the tag schema term `integer::in` (and its \
             payload field terms)"
      | tag :: fields ->
          let* () =
            match (tag.typ, tag.mode) with
            | Checked.Integer, Checked.In -> Ok ()
            | _ ->
                error code_schema tag.span
                  "constr_redeemer argument 0 is the constructor tag and must \
                   be declared `integer::in` (the tag is a pattern position; a \
                   variable there cannot bind in this route)"
          in
          let* () =
            if
              declaration.determinism = Checked.Semidet
              && declaration.multiplicity = Checked.Set
            then Ok ()
            else
              error code_schema declaration.span
                "constr_redeemer must be declared `is semidet.` set-semantics"
          in
          let* kinds =
            List.fold_left
              (fun acc argument ->
                let* acc = acc in
                let* kind = field_kind_of argument in
                Ok (acc @ [ kind ]))
              (Ok []) fields
          in
          Ok { span = declaration.span; fields = kinds })

(** One lowered clause: the pattern tag, its field kinds, and the post-pattern
    body legs in source order. The lowering nests them last-first (each leg
    wraps the fragment of the one before it), so at runtime the LAST listed
    leg runs first; all legs are conjunctive pure guards, so accept/reject is
    order-independent — only the reject-message priority is reversed. *)
type leg =
  | Signer of {
      goal_span : Syntax.span;
      key : string;  (** field variable consumed as a signer key *)
    }
  | Validity_at_least_field of {
      comparison_span : Syntax.span;
      field : string;  (** integer field consumed as the validity deadline *)
    }
  | Validity_at_least_literal of {
      comparison_span : Syntax.span;
      deadline : int;
    }

type clause = {
  index : int;
  entry : string;
  tag : int;
  tag_span : Syntax.span;
  rule_span : Syntax.span;
  fields : field_kind list;
  field_names : string list;  (** positional payload variables (may be _) *)
  legs : leg list;
}

let variable_name (term : Checked.term) =
  match term.source with Syntax.Variable name -> Some name | _ -> None

let int_literal (term : Checked.term) =
  match term.source with
  | Syntax.Integer_literal value ->
      if Z.sign value < 0 then None
      else if Z.gt value (Z.of_int max_int) then None
      else (try Some (Z.to_int value) with Z.Overflow -> None)
  | _ -> None

(** The payload-field table for one clause: name -> (index, kind), in
    positional order (tag argument excluded). *)
let field_table (schema : schema) (arguments : Checked.term list) span :
    ((string * (int * field_kind)) list, error) result =
  let payload = List.tl arguments in
  let* () =
    if List.length payload = List.length schema.fields then Ok ()
    else
      error code_fields span
        "constr_redeemer clause arity does not match its declaration"
  in
  let indexed = List.mapi (fun index term -> (index, term)) payload in
  let kinds = Array.of_list schema.fields in
  List.fold_left
    (fun acc (index, term) ->
      let* acc = acc in
      match variable_name term with
      | None ->
          error code_fields term.span
            "constr_redeemer payload field positions must be variables (a \
             _-prefixed variable is the CLG-05 ignored spelling)"
      | Some name ->
          if List.mem_assoc name acc then
            error code_fields term.span
              (Printf.sprintf
                 "constr_redeemer field variable `%s` occurs twice in one \
                  pattern" name)
          else Ok (acc @ [ (name, (index, kinds.(index))) ]))
    (Ok []) indexed

let field_index name table = List.assoc_opt name table

(** Resolve the deadline operand of a validity comparison: an integer field
    variable of this clause, or an integer literal. [None] leaves the cause
    to [validity_leg_error]. *)
let deadline_operand table (term : Checked.term) =
  match variable_name term with
  | Some name -> (
      match field_index name table with
      | Some (_, Int_field) -> Some (`Field name)
      | _ -> Option.map (fun literal -> `Literal literal) (int_literal term))
  | None -> Option.map (fun literal -> `Literal literal) (int_literal term)

(** The CLG-07 grounding refusal for a comparison deadline operand that is a
    variable neither bound by the clause's redeemer pattern nor a literal.
    The declarative checker does not schedule goals, so this route owns the
    located grounding diagnostic. Note: a [payment_key_hash] field in the
    deadline position never reaches this diagnostic — the checked type law
    (CLOG-E2004) refuses the comparison first, before the route (verified by
    probe, round-2 review F8 disposition). *)
let validity_leg_error table (term : Checked.term) span =
  let named_unbound =
    match variable_name term with
    | Some name -> (
        match field_index name table with
        | Some _ -> None
        | None ->
            if String.length name > 0 && name.[0] = '_' then None else Some (name, term.span))
    | None -> None
  in
  match named_unbound with
  | Some (name, operand_span) ->
      error code_validity_shape operand_span
        (Printf.sprintf
           "comparison input variable `%s` is not ground before this goal: it \
            is neither a redeemer field of this clause nor an integer literal \
            (a field binds when the constr_redeemer goal consumes it; CLG-07 \
            grounds before comparing)" name)
  | None ->
      error code_validity_shape span
        "spell the validity leg as `tx_validity_lower(L), L >= Field` (or \
         `Field <= L`); the deadline side is an integer redeemer field or an \
         integer literal"

let is_validity_variable validity_name (term : Checked.term) =
  match variable_name term with
  | Some name -> Some name = validity_name
  | None -> false

(** Walk one entry rule's post-pattern goals into legs. [pending_validity]
    carries a [tx_validity_lower(L)] goal whose comparison partner is the next
    goal (the typed surface states the validity leg as that pair). *)
let rec legs_of_goals table pending_validity (goals : Checked.goal list) :
    (leg list, error) result =
  match goals with
  | [] ->
      if pending_validity = None then Ok []
      else
        error code_validity_shape
          (Option.get pending_validity : Checked.goal).span
          "tx_validity_lower must be followed by a >= comparison in this route"
  | goal :: rest -> (
      match goal.comparison with
      | Some comparison ->
          let* () =
            match pending_validity with
            | Some _ -> Ok ()
            | None ->
                error code_body goal.span
                  "a comparison in a constr_redeemer clause must follow \
                   `tx_validity_lower(L)` and pair its variable"
          in
          let validity_name =
            match pending_validity with
            | Some pending -> (
                match pending.atom.arguments with
                | [ term ] -> variable_name term
                | _ -> None)
            | None -> None
          in
          let validity_goal_span =
            match pending_validity with Some goal -> goal.span | None -> goal.span
          in
          let* () =
            match validity_name with
            | Some _ -> Ok ()
            | None ->
                error code_validity_shape validity_goal_span
                  "tx_validity_lower binds its variable; write \
                   `tx_validity_lower(L)`"
          in
          let name = Option.get validity_name in
          let left = comparison.left in
          let right = comparison.right in
          let* leg =
            if is_validity_variable (Some name) left then
              if comparison.operator = Syntax.Greater_equal then
                (match deadline_operand table right with
                 | Some (`Field field) ->
                     Ok (Validity_at_least_field { comparison_span = goal.span; field })
                 | Some (`Literal deadline) ->
                     Ok
                       (Validity_at_least_literal
                          { comparison_span = goal.span; deadline })
                 | None -> validity_leg_error table right comparison.span)
              else
                error code_validity_shape comparison.span
                  "the validity lower bound only raises the bar: spell `L >=                    Field` (or `Field <= L`), not `L <= Field`"
            else if is_validity_variable (Some name) right then
              if comparison.operator = Syntax.Less_equal then
                (match deadline_operand table left with
                 | Some (`Field field) ->
                     Ok (Validity_at_least_field { comparison_span = goal.span; field })
                 | Some (`Literal deadline) ->
                     Ok
                       (Validity_at_least_literal
                          { comparison_span = goal.span; deadline })
                 | None -> validity_leg_error table left comparison.span)
              else
                error code_validity_shape comparison.span
                  "the validity lower bound only raises the bar: spell `L >=                    Field` (or `Field <= L`), not `Field >= L`"
            else
              error code_validity_shape goal.span
                "the comparison after tx_validity_lower must pair its variable"
          in
          let* rest_legs = legs_of_goals table None rest in
          Ok (leg :: rest_legs)
      | None -> (
          match goal.aggregate with
          | Some _ ->
              error code_body goal.span
                "aggregates are not in the constr_redeemer body language \
                 (tx_signatory/1 and tx_validity_lower/1 + a >= comparison)"
          | None when goal.negated ->
              error code_body goal.span
                "negated goals are not in the constr_redeemer body language"
          | None -> (
              match goal.atom.predicate with
              | "tx_signatory" -> (
                  match goal.atom.arguments with
                  | [ key ] -> (
                      match variable_name key with
                      | Some name -> (
                          match field_index name table with
                          | Some (_, Bytes_field) ->
                              let* rest_legs =
                                legs_of_goals table pending_validity rest
                              in
                              Ok
                                (Signer { goal_span = goal.span; key = name }
                                :: rest_legs)
                          | Some _ ->
                              error code_body key.span
                                "tx_signatory consumes a \
                                 `payment_key_hash::out` redeemer field; this \
                                 field is declared integer"
                          | None ->
                              error code_body key.span
                                "tx_signatory must consume a redeemer field \
                                 variable in this route")
                      | None ->
                          error code_body key.span
                            "tx_signatory needs a redeemer field variable in \
                             this route")
                  | _ ->
                      error code_body goal.span
                        "tx_signatory takes exactly one argument")
              | "tx_validity_lower" ->
                  let* () =
                    if pending_validity = None then Ok ()
                    else
                      error code_validity_shape goal.span
                        "tx_validity_lower must be followed by its comparison \
                         before the next validity goal"
                  in
                  legs_of_goals table (Some goal) rest
              | other ->
                  error code_body goal.atom.span
                    (Printf.sprintf
                       "`%s` is not in the constr_redeemer body language \
                        (tx_signatory/1 and tx_validity_lower/1 + a >= \
                        comparison)" other))))

let clause_uses_tx_signatory (clause : clause) =
  List.exists (function Signer _ -> true | _ -> false) clause.legs

let clause_uses_validity (clause : clause) =
  List.exists
    (function Validity_at_least_field _ | Validity_at_least_literal _ -> true
             | _ -> false)
    clause.legs

let clause_of_rule ~(schema : schema) ~index (rule : Checked.rule) :
    (clause, error) result =
  match rule.body with
  | [] -> error code_first_goal rule.span "empty clause body"
  | first :: rest ->
      if not (is_constr_redeemer_goal first) then
        error code_first_goal first.span
          "the first goal of a constr_redeemer clause must be the \
           constr_redeemer schema goal"
      else
        let arguments = first.atom.arguments in
        match arguments with
        | [] -> error code_tag first.atom.span "constr_redeemer needs a tag argument"
        | tag_term :: _payload -> (
            match int_literal tag_term with
            | None ->
                error code_tag tag_term.span
                  "the constr_redeemer tag must be a non-negative integer \
                   literal (the checked In mode makes the tag a pattern \
                   position; a variable tag cannot bind in this route)"
            | Some tag ->
                let* table = field_table schema arguments first.atom.span in
                let* legs = legs_of_goals table None rest in
                Ok
                  {
                    index;
                    entry = rule.head.predicate;
                    tag;
                    tag_span = tag_term.span;
                    rule_span = rule.span;
                    fields = schema.fields;
                    field_names = List.map fst table;
                    legs;
                  })

let external_signature_ok
    (declaration : Checked.declaration) expected_typ expected_mode determinism =
  (match declaration.arguments with
   | [ argument ] ->
       argument.Checked.typ = expected_typ
       && argument.mode = expected_mode
   | _ -> false)
  && declaration.determinism = determinism
  && declaration.multiplicity = Checked.Set

(** {1 Full program plan} *)

type plan = {
  filename : string;
  entry : string;
  clauses : clause list;
  schema : schema;
}

let build_plan ~(filename : string) (program : Checked.program) :
    (plan, error) result =
  let* schema = check_schema program in
  let marked =
    List.filter
      (fun (rule : Checked.rule) -> List.exists is_constr_redeemer_goal rule.body)
      (rules program)
  in
  let* () =
    if marked = [] then
      error code_entry (default_span filename)
        "a declared constr_redeemer schema needs at least one clause using it"
    else Ok ()
  in
  let entry = (List.hd marked).head.predicate in
  let* () =
    if List.for_all (fun (rule : Checked.rule) -> rule.head.predicate = entry) marked
    then Ok ()
    else
      error code_entry (List.hd marked).span
        "constr_redeemer clauses must form exactly one entry predicate"
  in
  let entry_rules =
    List.filter (fun (rule : Checked.rule) -> rule.head.predicate = entry)
      (rules program)
  in
  let* () =
    if List.length entry_rules = List.length marked then Ok ()
    else
      error code_entry (List.hd marked).span
        "every clause of the entry predicate must pattern the redeemer (mixed \
         constr_redeemer and plain heads are not dispatchable)"
  in
  let* () =
    match find_declaration program entry with
    | Some (declaration : Checked.declaration)
      when declaration.determinism = Checked.Semidet
           && declaration.multiplicity = Checked.Set
           && List.for_all
                (fun (argument : Checked.declaration_argument) ->
                  argument.mode = Checked.Out)
                declaration.arguments ->
        Ok ()
    | Some declaration ->
        error code_entry declaration.span
          "the entry predicate must be declared semidet, set-semantics, with \
           every argument `out`"
    | None ->
        error code_entry (default_span filename)
          "the entry predicate has no declaration"
  in
  let* clauses =
    List.fold_left
      (fun acc rule ->
        let* acc = acc in
        let index = List.length acc in
        let* clause = clause_of_rule ~schema ~index rule in
        Ok (acc @ [ clause]))
      (Ok []) entry_rules
  in
  let* () =
    let tags = List.map (fun (clause : clause) -> clause.tag) clauses in
    if List.length (List.sort_uniq compare tags) = List.length tags then Ok ()
    else
      let duplicated = List.find_all (fun tag -> List.mem tag (List.tl tags)) tags in
      let duplicated_tag = List.hd duplicated in
      (* Locate the SECOND occurrence: the first clause of the tag already
         reads as a legitimate arm; the repeat is the actionable span
         (review F6). *)
      let occurrences =
        List.find_all
          (fun (clause : clause) -> clause.tag = duplicated_tag)
          clauses
      in
      let culprit = List.nth occurrences 1 in
      error code_tag culprit.tag_span
        "constr_redeemer clause tags must be distinct (each tag is one dispatch \
         arm)"
  in
  let uses_signer = List.exists clause_uses_tx_signatory clauses in
  let uses_validity = List.exists clause_uses_validity clauses in
  (* The two external relations are boilerplate: they may be declared even
     when no clause consumes them, but nothing else may be declared. *)
  let allowed = [ schema_name; entry; "tx_signatory"; "tx_validity_lower" ] in
  let* () =
    let extras =
      List.filter (fun name -> not (List.mem name allowed))
        (declaration_names program)
    in
    if extras = [] then Ok ()
    else
      let offending = List.hd extras in
      (* Locate at the offending declaration (review F5), like every other
         refusal in this route. *)
      let span =
        match find_declaration program offending with
        | Some (declaration : Checked.declaration) -> declaration.span
        | None -> default_span filename
      in
      error code_inventory span
        (Printf.sprintf
           "unrelated predicate declaration `%s` in the constr_redeemer route \
            (allowed: the constr_redeemer schema, the entry predicate, \
            tx_signatory, tx_validity_lower)"
           offending)
  in
  let* () =
    match
      List.find_opt
        (fun (statement : Checked.statement) ->
          match statement.form with
          | Checked.Fact _ | Checked.Query _ -> true
          | Checked.Predicate _ | Checked.Rule _ -> false)
        program
    with
    | None -> Ok ()
    | Some statement ->
        error code_inventory statement.span
          "facts and queries are not in the constr_redeemer route (the policy \
           is the entry clauses alone)"
  in
  let* () =
    if uses_signer then
      match find_declaration program "tx_signatory" with
      | Some declaration
        when external_signature_ok declaration
               (Checked.Named "payment_key_hash") Checked.Out Checked.Nondet ->
          Ok ()
      | Some declaration ->
          error code_external declaration.span
            "tx_signatory must be `pred tx_signatory(payment_key_hash::out) is \
             nondet.`"
      | None ->
          error code_external (default_span filename)
            "tx_signatory is used but not declared"
    else Ok ()
  in
  let* () =
    if uses_validity then
      match find_declaration program "tx_validity_lower" with
      | Some declaration
        when external_signature_ok declaration Checked.Integer Checked.Out
               Checked.Semidet ->
          Ok ()
      | Some declaration ->
          error code_external declaration.span
            "tx_validity_lower must be `pred tx_validity_lower(integer::out) \
             is semidet.`"
      | None ->
          error code_external (default_span filename)
            "tx_validity_lower is used but not declared"
    else Ok ()
  in
  Ok { filename; entry; clauses; schema }

(** {1 Lowering} *)

let field_index_of (clause : clause) name =
  let rec loop index = function
    | [] -> None
    | candidate :: rest ->
        if candidate = name then Some index else loop (index + 1) rest
  in
  loop 0 clause.field_names

let fragment_of_clause ~scope (clause : clause) :
    (Fragment.fragment, Fragment.error) result =
  let entry = clause.entry in
  let tag_note = Printf.sprintf "(tag %d)" clause.tag in
  let clause_index = clause.index in
  let* finished =
    Fragment.unit_success ~scope
      ~site:
        (site (Printf.sprintf "rl_c%d_finish" clause_index) clause.rule_span)
  in
  (* The binder for field [index] is derived from the SAME site the
     projection passes to [with_redeemer_field]: the backend reserves and
     binds the name at that exact site, so a pre-computed binder under a
     different site would dangle as a free CPS variable. *)
  let projection_site_of index =
    site
      (Printf.sprintf "rl_c%d_project%d" clause_index index)
      clause.rule_span
  in
  let field_binder_of name =
    match field_index_of clause name with
    | Some index ->
        Fragment.redeemer_field_binder ~scope ~site:(projection_site_of index)
          ~index
    | None -> invalid_arg "constr_redeemer: field name lost from its clause"
  in
  let post_legs acc legs =
    List.fold_left
      (fun acc leg ->
        let* acc = acc in
        match leg with
        | Signer { goal_span; key } ->
            Fragment.signer_present_bound ~d2_checks:false ~scope ~context_var:"ctx"
              ~pkh_var:(field_binder_of key)
              ~site:
                (site (Printf.sprintf "rl_c%d_signer" clause_index) goal_span)
              ~reject:
                (Printf.sprintf
                   "%s: required redeemer-field signer did not sign %s" entry
                   tag_note)
              ~success:acc
        | Validity_at_least_field { comparison_span; field } ->
            Fragment.validity_starts_at_or_after_bound ~d2_checks:false ~scope
              ~context_var:"ctx" ~deadline_var:(field_binder_of field)
              ~site:
                (site
                   (Printf.sprintf "rl_c%d_validity" clause_index)
                   comparison_span)
              ~reject:
                (Printf.sprintf
                   "%s: validity lower bound is before the redeemer-field \
                    deadline %s" entry tag_note)
              ~success:acc
        | Validity_at_least_literal { comparison_span; deadline } ->
            Fragment.validity_starts_at_or_after ~d2_checks:false ~scope ~context_var:"ctx"
              ~deadline
              ~site:
                (site
                   (Printf.sprintf "rl_c%d_validity" clause_index)
                   comparison_span)
              ~reject:
                (Printf.sprintf
                   "%s: validity lower bound is before the stated deadline %s"
                   entry tag_note)
              ~success:acc)
      acc legs
  in
  let* after_legs =
    match post_legs (Ok finished) clause.legs with
    | Ok fragment -> Ok fragment
    | Error e -> Error e
  in
  (* Project the payload fields so the whole declared schema decodes before
     any leg consumes a binder: every enumerated field is projected and
     decoded even when ignored (an ignored position is checked, LD-D1).
     Field 0 is projected first and wraps outermost; the last field wraps
     innermost, directly around the legs. *)
  let count = List.length clause.fields in
  let rec project_fields index inner =
    if index >= count then Ok inner
    else
      let element =
        match (List.nth clause.fields index : field_kind) with
        | Int_field -> Fragment.Datum_int
        | Bytes_field -> Fragment.Datum_bytes
      in
      Fragment.with_redeemer_field ~purpose:Fragment.Guard_spending ~scope
        ~context_var:"ctx" ~index ~element
        ~site:(projection_site_of index)
        ~reject:
          (Printf.sprintf
             "%s: redeemer field %d does not decode at its declared schema \
              type %s" entry index tag_note)
        ~body:(fun _binder -> project_fields (index + 1) inner)
  in
  project_fields 0 after_legs

let build_dispatch ?output_file ~(plan : plan) () =
  let first_span =
    match plan.clauses with clause :: _ -> clause.rule_span | [] -> default_span plan.filename
  in
  let* scope =
    match Fragment.make_scope scope_name with
    | Ok scope -> (Ok scope : (Fragment.scope, error) result)
    | Error e -> fragment_failure first_span "scope" e
  in
  let projection_site = site "rl_projection" first_span in
  let dispatch_site = site "rl_dispatch" first_span in
  let clause_fragment (clause : clause) =
    match fragment_of_clause ~scope clause with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure clause.rule_span "clause branch" e
  in
  let rec collect acc = function
    | [] -> Ok (List.rev acc)
    | clause :: rest -> (
        match clause_fragment clause with
        | Error _ as e -> e
        | Ok fragment ->
            collect
              ({
                 Fragment.constr_tag = clause.tag;
                 constr_arity = List.length clause.fields;
                 constr_site =
                   site (Printf.sprintf "rl_c%d_branch" clause.index)
                     clause.rule_span;
                 constr_branch = fragment;
               }
              :: acc)
              rest)
  in
  let* branches = collect [] plan.clauses in
  let* fragment =
    match
      Fragment.dispatch_redeemer_constr ~d2_checks:false ~purpose:Fragment.Guard_spending ~scope
        ~context_var:"ctx" ~projection_site ~branches ~dispatch_site
        ~reject:
          (Printf.sprintf
             "%s: no constr_redeemer clause matches the redeemer (tag or field \
              arity mismatch)" plan.entry)
    with
    | Ok fragment ->
        (Ok fragment : (Fragment.fragment, error) result)
    | Error e -> fragment_failure first_span "dispatch" e
  in
  let cps_program =
    Backend.Cps_builder.program
      ~name:("CardaLog-constr-redeemer-" ^ plan.entry)
      ~params:[ "ctx" ] ~body:(Fragment.term fragment) ()
  in
  let* source_map_locs =
    match
      Fragment.to_source_map_locs
        ~output_file:(Option.value output_file ~default:"constr_redeemer.uplc")
        fragment
    with
    | Ok locs ->
        (Ok locs
          : (Cabol_backend.Backend_input.source_map_locs, error) result)
    | Error e -> fragment_failure first_span "source map" e
  in
  Ok (cps_program, source_map_locs)

let config ~optimization =
  let base = Backend.Backend_config.default () in
  {
    base with
    language_id;
    language_version;
    compiler_version = "cardalog-constr-redeemer-head";
    deterministic_seed = seed;
    optimization;
    emit_source_map = true;
    pretty = true;
    validate_semantics = false;
    residual_mode = Some Backend.Backend_artifacts.Residual;
  }

let compile_with ?requested_optimization ?output_file
    ?(optimization = Cabol_common.Optimization_level.default) ~filename ~source
    (program : Checked.program) : Backend.Compile.compile_outcome =
  let outcome_of ~span built =
    let program_term, source_map_locs = built in
    let input =
      {
        Backend.Backend_input.program = program_term;
        source_files = [ { path = filename; content = Some source } ];
        field_strategy = Backend.Backend_input.No_fields;
        language_id;
        language_version;
        purpose = Some Cabol_kernel.Script_context.Spending;
        source_map_locs =
          Some (Cardalog_public_private.node_source_map_locs source_map_locs);
      }
    in
    let outcome =
      Backend.Compile.compile_from_cps ?requested_optimization (config ~optimization) input
    in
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
            message =
              "constr_redeemer route: backend rejected the residual: " ^ detail;
          }
  in
  match build_plan ~filename program with
  | Error e -> program_error e
  | Ok plan -> (
      let span =
        match plan.clauses with
        | clause :: _ -> clause.rule_span
        | [] -> default_span filename
      in
      match build_dispatch ?output_file ~plan () with
      | Error e -> program_error e
      | Ok built -> outcome_of ~span built)

let compile ?output_file ?optimization ~filename ~source __p1 =
  compile_with ?output_file ?optimization ~filename ~source __p1

let try_compile_with ?requested_optimization ~filename ~source (program : Checked.program) :
    Backend.Compile.compile_outcome option =
  if not (is_constr_redeemer_port program) then None
  else
    match Cardalog_public_private.current () with
    | Some context ->
        Some
          (compile_with ?requested_optimization ~output_file:context.output_file
             ~optimization:context.optimization ~filename ~source program)
    | None -> Some (compile_with ?requested_optimization ~filename ~source program)
let try_compile ~filename ~source __p1 =
  try_compile_with ~filename ~source __p1

