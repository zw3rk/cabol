(** Typed family FC port compile — portfolio [Surface.compile] hook.

    Parses typed Horn via [Syntax.parse] + [Checked.check_declarative_program],
    then lowers structurally to the shared residual builders — no comment-marker
    desugar hacks. *)

module BA = Bounded_auth_plan
module BAC = Bounded_auth_cps
module R = Cabol_backend.Residual_sc_pred
module Dsl = Cabol_backend.Residual_line_dsl

let typed_shape src =
  let lines = String.split_on_char '\n' src in
  let looks_typed line =
    let t = String.lowercase_ascii (String.trim line) in
    String.length t >= 5
    && (String.sub t 0 5 = "pred " || String.sub t 0 5 = "pred\t")
  in
  List.exists looks_typed lines

let bounded_outcome compiled = BAC.compile_outcome compiled

let try_bounded ~filename src =
  match BA.build ~filename src with
  | Error _ -> None
  | Ok plan -> (
      match BAC.compile plan with
      | Error _ -> None
      | Ok compiled -> Some (bounded_outcome compiled))

(** A located family-port refusal: the program was RECOGNISED as this port's
    shape, so it must not fall through to the generic typed-port boundary
    error — it is refused here, with the precise reason. *)
let refused ~code ~span message =
  let column value = max 0 (value - 1) in
  let primary =
    { Cabol_backend.Diagnostic.filename = span.Syntax.start_pos.Syntax.filename;
      line_start = span.Syntax.start_pos.Syntax.line;
      line_end = span.Syntax.end_pos.Syntax.line;
      col_start = column span.Syntax.start_pos.Syntax.column;
      col_end = column span.Syntax.end_pos.Syntax.column }
  in
  {
    Cabol_backend.Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code ~message ~primary
          ~origin:Cabol_backend.Diagnostic.Lowering ~language_id:"cardalog" ();
      ];
  }

let string_literals atoms =
  List.filter_map
    (fun (atom : Checked.atom) ->
      match atom.arguments with
      | [ arg ] -> (
          match arg.source with
          | Syntax.String_literal value -> Some (value, atom.span)
          | _ -> None)
      | _ -> None)
    atoms

let atom_name (t : Checked.term) =
  match t.source with Syntax.Atom name -> Some name | _ -> None

let int_literal (t : Checked.term) =
  match t.source with Syntax.Integer_literal n -> Some n | _ -> None

(** Finite non-negative host [int] from [Z.t]. Never lets [Z.Overflow] escape. *)
let int_of_z_finite z =
  if Z.sign z < 0 then None
  else if Z.gt z (Z.of_int max_int) then None
  else (try Some (Z.to_int z) with Z.Overflow -> None)

let refused_int_out_of_range ~span ~label z =
  refused ~code:"CLOG-E2759" ~span
    (Printf.sprintf
       "%s is outside the supported lowering range: %s" label (Z.to_string z))

let facts program pred =
  List.filter_map
    (function
      | { Checked.form = Checked.Fact atom; _ } when atom.predicate = pred -> Some atom
      | _ -> None)
    program

let rules program =
  List.filter_map
    (function
      | { Checked.form = Checked.Rule rule; _ } -> Some rule
      | _ -> None)
    program

let pkh_atoms atoms =
  List.filter_map
    (fun (atom : Checked.atom) ->
      match atom.arguments with
      | [ arg ] -> atom_name arg
      | _ -> None)
    atoms

(** Authorized-signer facts: quoted literals must be exact 56-hex → 28 bytes
    at this domain boundary; teaching atom names stay raw. Refusals are
    located on the fact span. *)
let authorized_signer_values (atoms : Checked.atom list) :
    (string list, Cabol_backend.Compile.compile_outcome) result =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | (atom : Checked.atom) :: rest -> (
        match atom.arguments with
        | [ arg ] -> (
            match arg.source with
            | Syntax.String_literal hex ->
                if String.length hex <> 56 then
                  Error
                    (refused ~code:"CLOG-E2781" ~span:arg.span
                       "authorized_signer quoted literal must be exactly 56 \
                        hexadecimal characters (28 bytes)")
                else (
                  match
                    Dsl.normalize_source_keyhash ~line:arg.span.start_pos.line
                      hex
                  with
                  | Ok key when String.length key = 28 -> loop (key :: acc) rest
                  | Ok _ ->
                      Error
                        (refused ~code:"CLOG-E2781" ~span:arg.span
                           "authorized_signer quoted literal must be exactly 56 \
                            hexadecimal characters (28 bytes)")
                  | Error (msg, _line) ->
                      Error (refused ~code:"CLOG-E2781" ~span:arg.span msg))
            | Syntax.Atom name -> loop (name :: acc) rest
            | _ ->
                Error
                  (refused ~code:"CLOG-E2781" ~span:arg.span
                     "authorized_signer fact expects a keyhash atom or quoted \
                      56-hex literal"))
        | _ ->
            Error
              (refused ~code:"CLOG-E2781" ~span:atom.span
                 "authorized_signer fact expects one payment_key_hash argument"))
  in
  loop [] atoms

let head_name (rule : Checked.rule) = rule.head.predicate

(** Exact residual admission: declaration/fact inventory, single rule, no
    deferred recursion/negation/self-call, exact body goal kinds, and the
    checked term identities that the residual consumes (variable flow,
    aggregate source/target, comparison operands). Predicate/arity slots alone
    are insufficient. *)
let sorted_unique names = List.sort_uniq String.compare names

let sorted_multiset names = List.sort String.compare names

let declaration_names (checked : Checked.program) =
  List.filter_map
    (function
      | { Checked.form = Checked.Predicate declaration; _ } ->
          Some declaration.name
      | _ -> None)
    checked
  |> sorted_unique

let declaration_name_multiset (checked : Checked.program) =
  List.filter_map
    (function
      | { Checked.form = Checked.Predicate declaration; _ } ->
          Some declaration.name
      | _ -> None)
    checked
  |> sorted_multiset

let fact_predicate_names (checked : Checked.program) =
  List.filter_map
    (function
      | { Checked.form = Checked.Fact atom; _ } -> Some atom.predicate
      | _ -> None)
    checked
  |> sorted_unique

let fact_predicate_multiset (checked : Checked.program) =
  List.filter_map
    (function
      | { Checked.form = Checked.Fact atom; _ } -> Some atom.predicate
      | _ -> None)
    checked
  |> sorted_multiset

let statement_form_counts (checked : Checked.program) =
  List.fold_left
    (fun (preds, facts, rules, queries) (statement : Checked.statement) ->
      match statement.form with
      | Checked.Predicate _ -> preds + 1, facts, rules, queries
      | Checked.Fact _ -> preds, facts + 1, rules, queries
      | Checked.Rule _ -> preds, facts, rules + 1, queries
      | Checked.Query _ -> preds, facts, rules, queries + 1)
    (0, 0, 0, 0) checked

let no_queries (checked : Checked.program) =
  let _, _, _, queries = statement_form_counts checked in
  queries = 0

let no_positive_recursion (checked : Checked.program) =
  match Planner.positive_recursion_predicates checked with
  | Ok [] -> true
  | Ok _ | Error _ -> false

let no_negated_goals (body : Checked.goal list) =
  List.for_all (fun (g : Checked.goal) -> not g.negated) body

let no_head_self_call (rule : Checked.rule) =
  let head = head_name rule in
  List.for_all
    (fun (g : Checked.goal) -> not (String.equal g.atom.predicate head))
    rule.body

let exact_name_set actual expected =
  sorted_unique actual = sorted_unique expected

let exact_multiset actual expected = sorted_multiset actual = sorted_multiset expected

type decl_sig = {
  name : string;
  arguments : (Checked.typ * Checked.mode) list;
  determinism : Checked.determinism;
  multiplicity : Checked.multiplicity;
}

let pkh = Checked.Named "payment_key_hash"
let ty_int = Checked.Integer
let ty_string = Checked.String

let find_declaration (checked : Checked.program) name =
  List.find_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Predicate declaration when String.equal declaration.name name ->
          Some declaration
      | _ -> None)
    checked

let declaration_matches (declaration : Checked.declaration) (expected : decl_sig) =
  String.equal declaration.name expected.name
  && declaration.determinism = expected.determinism
  && declaration.multiplicity = expected.multiplicity
  && List.map
       (fun (a : Checked.declaration_argument) -> a.typ, a.mode)
       declaration.arguments
     = expected.arguments

let exact_declaration_signatures (checked : Checked.program)
    (expected : decl_sig list) =
  exact_multiset (declaration_name_multiset checked)
    (List.map (fun (d : decl_sig) -> d.name) expected)
  && List.for_all
       (fun (expected : decl_sig) ->
         match find_declaration checked expected.name with
         | Some declaration -> declaration_matches declaration expected
         | None -> false)
       expected

type term_id =
  | Tid_var of string
  | Tid_atom of string
  | Tid_int of Z.t
  | Tid_string of string

let term_id (t : Checked.term) =
  match t.source with
  | Syntax.Variable name -> Some (Tid_var name)
  | Syntax.Atom name -> Some (Tid_atom name)
  | Syntax.Integer_literal n -> Some (Tid_int n)
  | Syntax.String_literal s -> Some (Tid_string s)
  | Syntax.Compound _ -> None

let same_term (a : Checked.term) (b : Checked.term) =
  match term_id a, term_id b with
  | Some x, Some y -> x = y
  | _ -> false

let sole_arg (atom : Checked.atom) =
  match atom.arguments with
  | [ term ] -> Some term
  | _ -> None

let nth_arg (atom : Checked.atom) index =
  match List.nth_opt atom.arguments index with
  | Some term -> Some term
  | None -> None

let key_string (t : Checked.term) =
  match term_id t with
  | Some (Tid_atom name) -> Some name
  | _ -> None

(** Ground a key variable via a unary fact predicate, or accept an atom
    literal that equals that fact. A mismatched atom (e.g. head [attacker]
    with fact [buyer(buyer)]) must refuse — never launder the fact into an
    unrelated residual while the rule names a different key. *)
let resolve_key ~fact_pred (checked : Checked.program) (t : Checked.term) =
  match pkh_atoms (facts checked fact_pred), term_id t with
  | [ fact_name ], Some (Tid_atom name) when String.equal name fact_name ->
      Some name
  | [ fact_name ], Some (Tid_var _) -> Some fact_name
  | _ -> None

type body_slot =
  | Atom_slot of { predicate : string; arity : int }
  | Sum_slot of { relation : string }
  | Count_slot of { relation : string }
  | Comparison_ge_slot
  | Comparison_le_left_int_slot

let matches_slot (goal : Checked.goal) = function
  | Atom_slot { predicate; arity } ->
      Option.is_none goal.aggregate
      && Option.is_none goal.comparison
      && String.equal goal.atom.predicate predicate
      && List.length goal.atom.arguments = arity
  | Sum_slot { relation } -> (
      match goal.aggregate with
      | Some (Checked.Sum _) ->
          Option.is_none goal.comparison
          && String.equal goal.atom.predicate relation
      | _ -> false)
  | Count_slot { relation } -> (
      match goal.aggregate with
      | Some (Checked.Count _) ->
          Option.is_none goal.comparison
          && String.equal goal.atom.predicate relation
      | _ -> false)
  | Comparison_ge_slot -> (
      match goal.comparison with
      | Some { operator = Syntax.Greater_equal; _ } ->
          Option.is_none goal.aggregate
      | _ -> false)
  | Comparison_le_left_int_slot -> (
      match goal.comparison with
      | Some { operator = Syntax.Less_equal; left; _ } ->
          Option.is_none goal.aggregate && Option.is_some (int_literal left)
      | _ -> false)

let exact_body (body : Checked.goal list) (slots : body_slot list) =
  List.length body = List.length slots
  && List.for_all2 matches_slot body slots

(** Complete Checked inventory: no queries, exact declaration set+signatures,
    exact fact multiset (no silently filtered statements), exact rule count. *)
let residual_program_ok (checked : Checked.program) (rule : Checked.rule)
    ~declaration_sigs ~fact_predicates ~body_slots ~required_head =
  let expected_decl_names =
    List.map (fun (d : decl_sig) -> d.name) declaration_sigs
  in
  let _, fact_count, rule_count, query_count = statement_form_counts checked in
  String.equal (head_name rule) required_head
  && query_count = 0
  && exact_declaration_signatures checked declaration_sigs
  && exact_name_set (declaration_names checked) expected_decl_names
  && exact_multiset (fact_predicate_multiset checked) fact_predicates
  && fact_count = List.length fact_predicates
  && rule_count = 1
  && List.length (rules checked) = 1
  && no_positive_recursion checked
  && no_negated_goals rule.body
  && no_head_self_call rule
  && exact_body rule.body body_slots

let span_to_loc (span : Syntax.span) : Cabol_common.Ast.loc =
  let column value = max 0 (value - 1) in
  {
    filename = span.start_pos.filename;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    col_start = column span.start_pos.column;
    col_end = column span.end_pos.column;
  }

let source_map_text_ok ~input_file text =
  match
    Cabol_backend.Source_map_v3.decode
      ~empty_policy:Cabol_backend.Source_map_v3.Require_nonempty text
  with
  | Error _ -> false
  | Ok decoded ->
      decoded.stats.segment_count > 0
      && decoded.named_mappings <> []
      && List.exists
           (fun (m : Cabol_backend.Source_map_v3.named_mapping) ->
             m.source = input_file)
           decoded.named_mappings

(** After a successful residual compile that omitted maps, regenerate a real
    Source Map v3 from the UPLC term using Checked head/rule spans. Never
    fabricate line-1 anchors or basename-only provenance. *)
let ensure_residual_source_map ~input_file ~site_name ~use_span
    (outcome : Cabol_backend.Compile.compile_outcome) =
  match outcome.Cabol_backend.Compile.artifacts with
  | None -> outcome
  | Some arts -> (
      let map_ok =
        match arts.source_map_v3 with
        | None -> false
        | Some text when String.trim text = "" -> false
        | Some text -> source_map_text_ok ~input_file text
      in
      if map_ok then outcome
      else
        let use_loc =
          let loc = span_to_loc use_span in
          { loc with filename = input_file }
        in
        (* Root program loc gives the pretty-printer a real source site;
           head name is the semantic label for named mappings. *)
        let loc_map = [ ("_program", use_loc); (site_name, use_loc) ] in
        let use_locs = [ (site_name, use_loc) ] in
        let synthetic_names = Hashtbl.create 1 in
        let _uplc_text, enhanced =
          Cabol_uplc.Span_final_complete.generate_complete ~pretty:true
            ~use_locs ~loc_map ~synthetic_names arts.uplc_program.term
        in
        let generated =
          Cabol_uplc.Span_final_complete.enhanced_to_source_map enhanced
        in
        (* Retitle the structural PROGRAM root (fed by [_program]) to the
           Checked head name — generated positions stay those of the real
           UPLC pretty-print, not a fabricated line-1 anchor. *)
        let mappings =
          List.map
            (fun (m : Cabol_uplc.Position_tracker.mapping) ->
              match m.name with
              | Some "PROGRAM"
                when m.source_loc.Cabol_common.Ast.filename = input_file ->
                  { m with name = Some site_name }
              | _ -> m)
            generated
        in
        let map_json =
          Cabol_uplc.Source_map_v3_writer.generate ~input_file
            ~output_file:(input_file ^ ".uplc") ~mappings
        in
        if source_map_text_ok ~input_file map_json then
          {
            outcome with
            artifacts = Some { arts with source_map_v3 = Some map_json };
          }
        else
          refused ~code:"CLOG-SURFACE" ~span:use_span
            "successful residual compile omitted a nonempty Source Map v3 \
             with exact input provenance")

let with_residual_map ~filename (checked : Checked.program) outcome =
  let site_name, use_span =
    match rules checked with
    | rule :: _ -> (rule.head.predicate, rule.head.span)
    | [] -> (
        match checked with
        | statement :: _ -> ("cardalog", statement.span)
        | [] ->
            ( "cardalog",
              {
                Syntax.start_pos = { filename; line = 1; column = 1 };
                end_pos = { filename; line = 1; column = 1 };
              } ))
  in
  ensure_residual_source_map ~input_file:filename ~site_name ~use_span outcome

let try_signer_count (checked : Checked.program) =
  (* Frozen FC03-shaped teaching residual with term flow:
     present(Signer) :- authorized_signer(Signer), tx_signatory(Signer).
     threshold_met(Count) :- count(present(_), Count), N <= Count. *)
  let signer_facts = facts checked "authorized_signer" in
  let signer_sigs =
    [
      {
        name = "tx_signatory";
        arguments = [ (pkh, Checked.Out) ];
        determinism = Checked.Nondet;
        multiplicity = Checked.Set;
      };
      {
        name = "authorized_signer";
        arguments = [ (pkh, Checked.In) ];
        determinism = Checked.Semidet;
        multiplicity = Checked.Set;
      };
      {
        name = "present";
        arguments = [ (pkh, Checked.Out) ];
        determinism = Checked.Nondet;
        multiplicity = Checked.Set;
      };
      {
        name = "threshold_met";
        arguments = [ (ty_int, Checked.Out) ];
        determinism = Checked.Semidet;
        multiplicity = Checked.Set;
      };
    ]
  in
  if signer_facts = [] then None
  else
    match authorized_signer_values signer_facts with
    | Error outcome -> Some outcome
    | Ok authorized -> (
        let _, fact_count, rule_count, query_count =
          statement_form_counts checked
        in
        match rules checked with
        | [ rule_a; rule_b ]
          when query_count = 0
               && exact_declaration_signatures checked signer_sigs
               && exact_multiset (fact_predicate_multiset checked)
                    (List.map (fun _ -> "authorized_signer") signer_facts)
               && fact_count = List.length signer_facts
               && rule_count = 2
               && no_positive_recursion checked
               && List.for_all
                    (fun (r : Checked.rule) ->
                      no_negated_goals r.body && no_head_self_call r)
                    [ rule_a; rule_b ] -> (
            let present_rule, threshold_rule =
              if
                String.equal (head_name rule_a) "present"
                && String.equal (head_name rule_b) "threshold_met"
              then rule_a, rule_b
              else if
                String.equal (head_name rule_a) "threshold_met"
                && String.equal (head_name rule_b) "present"
              then rule_b, rule_a
              else rule_a, rule_b
            in
            let present_flow =
              match
                ( sole_arg present_rule.head,
                  present_rule.body,
                  exact_body present_rule.body
                    [
                      Atom_slot { predicate = "authorized_signer"; arity = 1 };
                      Atom_slot { predicate = "tx_signatory"; arity = 1 };
                    ] )
              with
              | Some head_key, [ auth_goal; sig_goal ], true -> (
                  match sole_arg auth_goal.atom, sole_arg sig_goal.atom with
                  | Some auth_key, Some sig_key
                    when same_term head_key auth_key && same_term head_key sig_key
                    ->
                      true
                  | _ -> false)
              | _ -> false
            in
            let threshold_flow =
              match
                ( sole_arg threshold_rule.head,
                  threshold_rule.body,
                  exact_body threshold_rule.body
                    [
                      Count_slot { relation = "present" };
                      Comparison_le_left_int_slot;
                    ] )
              with
              | Some head_count, [ count_goal; cmp_goal ], true -> (
                  match count_goal.aggregate, cmp_goal.comparison with
                  | ( Some (Checked.Count { result; _ }),
                      Some { left; operator = Syntax.Less_equal; right; _ } )
                    when same_term head_count result && same_term result right ->
                      (match int_literal left with
                       | Some n when Z.gt n Z.zero -> Some n
                       | _ -> None)
                  | _ -> None)
              | _ -> None
            in
            if present_flow then
              match threshold_flow with
              | Some n -> (
                  match int_of_z_finite n with
                  | Some threshold ->
                      Some
                        (Residual_sc_surface.compile_signer_count_ge
                           ~authorized ~threshold ())
                  | None ->
                      Some
                        (refused_int_out_of_range ~span:threshold_rule.span
                           ~label:"signer-count threshold" n))
              | None -> None
            else None)
        | _ -> None)

let try_fc05_claim (checked : Checked.program) =
  match pkh_atoms (facts checked "beneficiary"), rules checked with
  | [ ben_fact ], [ rule ]
    when residual_program_ok checked rule
           ~declaration_sigs:
             [
               {
                 name = "tx_signatory";
                 arguments = [ (pkh, Checked.Out) ];
                 determinism = Checked.Nondet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "beneficiary";
                 arguments = [ (pkh, Checked.In) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "tx_validity_lower";
                 arguments = [ (ty_int, Checked.Out) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "tx_output";
                 arguments = [ (pkh, Checked.Out); (ty_int, Checked.Out) ];
                 determinism = Checked.Nondet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "fc05_claim";
                 arguments = [ (ty_int, Checked.Out); (ty_int, Checked.Out) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
             ]
           ~fact_predicates:[ "beneficiary" ]
           ~body_slots:
             [
               Atom_slot { predicate = "beneficiary"; arity = 1 };
               Atom_slot { predicate = "tx_signatory"; arity = 1 };
               Sum_slot { relation = "tx_output" };
               Comparison_ge_slot;
               Atom_slot { predicate = "tx_validity_lower"; arity = 1 };
               Comparison_ge_slot;
             ]
           ~required_head:"fc05_claim" -> (
      match rule.head.arguments, rule.body with
      | ( [ head_paid; head_lower ],
          [ ben_goal; sig_goal; sum_goal; paid_cmp; lower_goal; lower_cmp ] ) -> (
          match
            ( sole_arg ben_goal.atom,
              sole_arg sig_goal.atom,
              sum_goal.aggregate,
              nth_arg sum_goal.atom 0,
              nth_arg sum_goal.atom 1,
              paid_cmp.comparison,
              sole_arg lower_goal.atom,
              lower_cmp.comparison )
          with
          | ( Some ben_key,
              Some sig_key,
              Some (Checked.Sum { value; result; _ }),
              Some out_payee,
              Some out_amount,
              Some
                {
                  left = paid_left;
                  operator = Syntax.Greater_equal;
                  right = paid_right;
                  _;
                },
              Some lower_key,
              Some
                {
                  left = lower_left;
                  operator = Syntax.Greater_equal;
                  right = lower_right;
                  _;
                } )
            when same_term ben_key sig_key
                 && same_term ben_key out_payee
                 && same_term out_amount value
                 && same_term result paid_left
                 && same_term result head_paid
                 && same_term lower_key lower_left
                 && same_term lower_key head_lower -> (
              match
                ( resolve_key ~fact_pred:"beneficiary" checked ben_key,
                  int_literal paid_right,
                  int_literal lower_right )
              with
              | Some ben, Some paid_amt, Some bound
                when String.equal ben ben_fact -> (
                  match int_of_z_finite bound, int_of_z_finite paid_amt with
                  | Some deadline, Some paid ->
                      Some
                        (R.compile_residual_sc_legs ~signers:[ ben ] ~deadline
                           ~paid:(ben, paid) ())
                  | None, _ ->
                      Some
                        (refused_int_out_of_range ~span:lower_cmp.span
                           ~label:"FC05 claim deadline" bound)
                  | _, None ->
                      Some
                        (refused_int_out_of_range ~span:paid_cmp.span
                           ~label:"FC05 claim paid minimum" paid_amt))
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

(** FC06 claim — hashlock + buyer, typed Horn. The hashlock fact carries the
    frozen sha256 digest; the residual recomputes sha256 over the live
    redeemer bytes on chain (W10-D004), so supplying the digest itself as the
    preimage rejects. *)
let try_fc06_claim (checked : Checked.program) =
  match
    ( pkh_atoms (facts checked "buyer"),
      string_literals (facts checked "hashlock"),
      rules checked )
  with
  | [ buyer_fact ], [ (digest_hex, digest_span) ], [ rule ]
    when residual_program_ok checked rule
           ~declaration_sigs:
             [
               {
                 name = "tx_signatory";
                 arguments = [ (pkh, Checked.Out) ];
                 determinism = Checked.Nondet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "buyer";
                 arguments = [ (pkh, Checked.In) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "hashlock";
                 arguments = [ (ty_string, Checked.In) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "fc06_claim";
                 arguments = [ (pkh, Checked.Out) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
             ]
           ~fact_predicates:[ "buyer"; "hashlock" ]
           ~body_slots:
             [
               Atom_slot { predicate = "buyer"; arity = 1 };
               Atom_slot { predicate = "hashlock"; arity = 1 };
               Atom_slot { predicate = "tx_signatory"; arity = 1 };
             ]
           ~required_head:"fc06_claim" -> (
      match sole_arg rule.head, rule.body with
      | Some head_key, [ buyer_goal; hash_goal; sig_goal ] -> (
          match
            ( sole_arg buyer_goal.atom,
              sole_arg hash_goal.atom,
              sole_arg sig_goal.atom )
          with
          | Some buyer_key, Some _digest_var, Some sig_key
            when same_term head_key buyer_key && same_term head_key sig_key -> (
              match resolve_key ~fact_pred:"buyer" checked head_key with
              | Some buyer when String.equal buyer buyer_fact -> (
                  let is_hex c =
                    (c >= '0' && c <= '9')
                    || (c >= 'a' && c <= 'f')
                    || (c >= 'A' && c <= 'F')
                  in
                  let hex_digit c =
                    match c with
                    | '0' .. '9' -> Some (Char.code c - Char.code '0')
                    | 'a' .. 'f' -> Some (Char.code c - Char.code 'a' + 10)
                    | 'A' .. 'F' -> Some (Char.code c - Char.code 'A' + 10)
                    | _ -> None
                  in
                  let decode digest =
                    let n = String.length digest in
                    if n <> 64 then None
                    else if not (String.for_all is_hex digest) then None
                    else
                      try
                        Some
                          (Bytes.init (n / 2) (fun i ->
                               let high =
                                 Option.get (hex_digit digest.[2 * i])
                               in
                               let low =
                                 Option.get (hex_digit digest.[2 * i + 1])
                               in
                               Char.chr ((high * 16) + low)))
                      with _ -> None
                  in
                  match decode digest_hex with
                  | Some digest ->
                      Some
                        (R.compile_redeemer_legs
                           ~scope_name:"cardalog-fc06-claim"
                           ~accept_site:"fc06-accept" ~signer_site:"fc06-signer"
                           ~digest_site:"fc06-hashlock" ~digest
                           ~signers:[ buyer ] ())
                  | None ->
                      Some
                        (refused ~code:"CLOG-E2780" ~span:digest_span
                           (Printf.sprintf
                              "FC06 claim port: the hashlock fact must be a \
                               sha256 digest of 64 hex characters (32 bytes), \
                               found %S"
                              (String.escaped digest_hex))))
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

(** FC06 refund — after the deadline + seller signed, typed Horn. *)
let try_fc06_refund (checked : Checked.program) =
  match pkh_atoms (facts checked "seller"), rules checked with
  | [ seller_fact ], [ rule ]
    when residual_program_ok checked rule
           ~declaration_sigs:
             [
               {
                 name = "tx_signatory";
                 arguments = [ (pkh, Checked.Out) ];
                 determinism = Checked.Nondet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "seller";
                 arguments = [ (pkh, Checked.In) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "tx_validity_lower";
                 arguments = [ (ty_int, Checked.Out) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "fc06_refund";
                 arguments = [ (pkh, Checked.Out) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
             ]
           ~fact_predicates:[ "seller" ]
           ~body_slots:
             [
               Atom_slot { predicate = "seller"; arity = 1 };
               Atom_slot { predicate = "tx_signatory"; arity = 1 };
               Atom_slot { predicate = "tx_validity_lower"; arity = 1 };
               Comparison_ge_slot;
             ]
           ~required_head:"fc06_refund" -> (
      match sole_arg rule.head, rule.body with
      | Some head_key, [ seller_goal; sig_goal; lower_goal; cmp_goal ] -> (
          match
            ( sole_arg seller_goal.atom,
              sole_arg sig_goal.atom,
              sole_arg lower_goal.atom,
              cmp_goal.comparison )
          with
          | ( Some seller_key,
              Some sig_key,
              Some lower_key,
              Some
                {
                  left = lower_left;
                  operator = Syntax.Greater_equal;
                  right = lower_right;
                  _;
                } )
            when same_term head_key seller_key
                 && same_term head_key sig_key
                 && same_term lower_key lower_left -> (
              match
                ( resolve_key ~fact_pred:"seller" checked head_key,
                  int_literal lower_right )
              with
              | Some seller, Some bound
                when String.equal seller seller_fact -> (
                  match int_of_z_finite bound with
                  | Some deadline ->
                      Some
                        (R.compile_residual_sc_legs ~signers:[ seller ]
                           ~deadline ())
                  | None ->
                      Some
                        (refused_int_out_of_range ~span:cmp_goal.span
                           ~label:"FC06 refund deadline" bound))
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

(** Shipped FC05 cancel portfolio shape:
      fc05_cancel(Pkh) :- custodian(Pkh), tx_signatory(Pkh).
    Body order is custodian then signatory (opposite of the teaching
    [cancel] fallback). *)
let try_fc05_cancel (checked : Checked.program) =
  match pkh_atoms (facts checked "custodian"), rules checked with
  | [ cust_fact ], [ rule ]
    when residual_program_ok checked rule
           ~declaration_sigs:
             [
               {
                 name = "tx_signatory";
                 arguments = [ (pkh, Checked.Out) ];
                 determinism = Checked.Nondet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "custodian";
                 arguments = [ (pkh, Checked.In) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "fc05_cancel";
                 arguments = [ (pkh, Checked.Out) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
             ]
           ~fact_predicates:[ "custodian" ]
           ~body_slots:
             [
               Atom_slot { predicate = "custodian"; arity = 1 };
               Atom_slot { predicate = "tx_signatory"; arity = 1 };
             ]
           ~required_head:"fc05_cancel" -> (
      match sole_arg rule.head, rule.body with
      | Some head_key, [ cust_goal; sig_goal ] -> (
          match sole_arg cust_goal.atom, sole_arg sig_goal.atom with
          | Some cust_key, Some sig_key
            when same_term head_key cust_key && same_term head_key sig_key -> (
              match resolve_key ~fact_pred:"custodian" checked head_key with
              | Some cust when String.equal cust cust_fact ->
                  Some (R.compile_residual_sc_legs ~signers:[ cust ] ())
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_custodian_cancel (checked : Checked.program) =
  (* Retained fallback positive admits only [cancel]. Shipped [fc05_cancel]
     uses [try_fc05_cancel] (custodian then tx_signatory body order). *)
  match pkh_atoms (facts checked "custodian"), rules checked with
  | [ cust_fact ], [ rule ]
    when residual_program_ok checked rule
           ~declaration_sigs:
             [
               {
                 name = "tx_signatory";
                 arguments = [ (pkh, Checked.Out) ];
                 determinism = Checked.Nondet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "custodian";
                 arguments = [ (pkh, Checked.In) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "cancel";
                 arguments = [ (pkh, Checked.Out) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
             ]
           ~fact_predicates:[ "custodian" ]
           ~body_slots:
             [
               Atom_slot { predicate = "tx_signatory"; arity = 1 };
               Atom_slot { predicate = "custodian"; arity = 1 };
             ]
           ~required_head:"cancel" -> (
      match sole_arg rule.head, rule.body with
      | Some head_key, [ sig_goal; cust_goal ] -> (
          match sole_arg sig_goal.atom, sole_arg cust_goal.atom with
          | Some sig_key, Some cust_key
            when same_term head_key sig_key && same_term head_key cust_key -> (
              match resolve_key ~fact_pred:"custodian" checked head_key with
              | Some cust when String.equal cust cust_fact ->
                  Some (R.compile_residual_sc_legs ~signers:[ cust ] ())
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_signer_validity (checked : Checked.program) =
  match rules checked with
  | [ rule ]
    when residual_program_ok checked rule
           ~declaration_sigs:
             [
               {
                 name = "tx_signatory";
                 arguments = [ (pkh, Checked.Out) ];
                 determinism = Checked.Nondet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "tx_validity_lower";
                 arguments = [ (ty_int, Checked.Out) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "fc01_claim";
                 arguments = [ (ty_int, Checked.Out) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
             ]
           ~fact_predicates:[]
           ~body_slots:
             [
               Atom_slot { predicate = "tx_signatory"; arity = 1 };
               Atom_slot { predicate = "tx_validity_lower"; arity = 1 };
               Comparison_ge_slot;
             ]
           ~required_head:"fc01_claim" -> (
      match sole_arg rule.head, rule.body with
      | Some head_lower, [ sig_goal; lower_goal; cmp_goal ] -> (
          match
            ( sole_arg sig_goal.atom,
              sole_arg lower_goal.atom,
              cmp_goal.comparison )
          with
          | ( Some sig_key,
              Some lower_key,
              Some
                {
                  left = lower_left;
                  operator = Syntax.Greater_equal;
                  right = lower_right;
                  _;
                } )
            when same_term head_lower lower_key
                 && same_term lower_key lower_left -> (
              match key_string sig_key, int_literal lower_right with
              | Some signer, Some bound -> (
                  match int_of_z_finite bound with
                  | Some deadline ->
                      Some
                        (R.compile_residual_sc_legs ~signers:[ signer ]
                           ~deadline ())
                  | None ->
                      Some
                        (refused_int_out_of_range ~span:cmp_goal.span
                           ~label:"FC01 claim deadline" bound))
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_signer_only (checked : Checked.program) =
  match rules checked with
  | [ rule ]
    when residual_program_ok checked rule
           ~declaration_sigs:
             [
               {
                 name = "tx_signatory";
                 arguments = [ (pkh, Checked.Out) ];
                 determinism = Checked.Nondet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "fc01_refund";
                 arguments = [ (pkh, Checked.Out) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
             ]
           ~fact_predicates:[]
           ~body_slots:[ Atom_slot { predicate = "tx_signatory"; arity = 1 } ]
           ~required_head:"fc01_refund" -> (
      match sole_arg rule.head, rule.body with
      | Some head_key, [ sig_goal ] -> (
          match sole_arg sig_goal.atom with
          | Some sig_key when same_term head_key sig_key -> (
              match key_string sig_key with
              | Some signer ->
                  Some (R.compile_residual_sc_legs ~signers:[ signer ] ())
              | None -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_paid_sum (checked : Checked.program) =
  match rules checked with
  | [ rule ]
    when residual_program_ok checked rule
           ~declaration_sigs:
             [
               {
                 name = "tx_output";
                 arguments = [ (pkh, Checked.Out); (ty_int, Checked.Out) ];
                 determinism = Checked.Nondet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "shared_paid_to";
                 arguments = [ (ty_int, Checked.Out) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
             ]
           ~fact_predicates:[]
           ~body_slots:
             [ Sum_slot { relation = "tx_output" }; Comparison_ge_slot ]
           ~required_head:"shared_paid_to" -> (
      match sole_arg rule.head, rule.body with
      | Some head_paid, [ sum_goal; cmp_goal ] -> (
          match
            ( sum_goal.aggregate,
              nth_arg sum_goal.atom 0,
              nth_arg sum_goal.atom 1,
              cmp_goal.comparison )
          with
          | ( Some (Checked.Sum { value; result; _ }),
              Some payee,
              Some amount_arg,
              Some
                {
                  left = paid_left;
                  operator = Syntax.Greater_equal;
                  right = paid_right;
                  _;
                } )
            when same_term amount_arg value
                 && same_term result paid_left
                 && same_term result head_paid -> (
              match key_string payee, int_literal paid_right with
              | Some payee_name, Some amount -> (
                  match int_of_z_finite amount with
                  | Some paid ->
                      Some
                        (R.compile_residual_sc_legs ~paid:(payee_name, paid) ())
                  | None ->
                      Some
                        (refused_int_out_of_range ~span:cmp_goal.span
                           ~label:"shared_paid_to minimum" amount))
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_validity_only (checked : Checked.program) =
  match rules checked with
  | [ rule ]
    when residual_program_ok checked rule
           ~declaration_sigs:
             [
               {
                 name = "tx_validity_lower";
                 arguments = [ (ty_int, Checked.Out) ];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
               {
                 name = "shared_valid_from";
                 arguments = [];
                 determinism = Checked.Semidet;
                 multiplicity = Checked.Set;
               };
             ]
           ~fact_predicates:[]
           ~body_slots:
             [
               Atom_slot { predicate = "tx_validity_lower"; arity = 1 };
               Comparison_ge_slot;
             ]
           ~required_head:"shared_valid_from" -> (
      match rule.body with
      | [ lower_goal; cmp_goal ] -> (
          match sole_arg lower_goal.atom, cmp_goal.comparison with
          | ( Some lower_key,
              Some
                {
                  left = lower_left;
                  operator = Syntax.Greater_equal;
                  right = lower_right;
                  _;
                } )
            when same_term lower_key lower_left -> (
              match int_literal lower_right with
              | Some bound -> (
                  match int_of_z_finite bound with
                  | Some deadline ->
                      Some (R.compile_residual_sc_legs ~deadline ())
                  | None ->
                      Some
                        (refused_int_out_of_range ~span:cmp_goal.span
                           ~label:"shared_valid_from bound" bound))
              | None -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let rec first_some = function
  | [] -> None
  | (Some _ as ok) :: _ -> ok
  | None :: rest -> first_some rest

let payment_key_hash_literal_error_outcome (error : Checked.error) =
  let column value = max 0 (value - 1) in
  let primary =
    {
      Cabol_backend.Diagnostic.filename = error.span.start_pos.filename;
      line_start = error.span.start_pos.line;
      line_end = error.span.end_pos.line;
      col_start = column error.span.start_pos.column;
      col_end = column error.span.end_pos.column;
    }
  in
  {
    Cabol_backend.Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:error.code ~message:error.message
          ~primary ~origin:Cabol_backend.Diagnostic.Typing
          ~language_id:"cardalog" ();
      ];
  }

let try_typed_residual ~filename src =
  match Syntax.parse ~filename src with
  | Error _ -> None
  | Ok syntax -> (
      match Checked.check_declarative_program syntax with
      | Error error when String.equal error.code "CLOG-E2013" ->
          Some (payment_key_hash_literal_error_outcome error)
      | Error _ -> None
      | Ok checked ->
          let wrap = function
            | None -> None
            | Some outcome ->
                Some (with_residual_map ~filename checked outcome)
          in
          first_some
            [
              wrap (try_bounded ~filename src);
              wrap
                (Fc05_dispatch_family.try_compile ~filename ~source:src checked);
              wrap
                (Fc06_dispatch_family.try_compile ~filename ~source:src checked);
              wrap (try_fc05_claim checked);
              wrap (try_fc05_cancel checked);
              wrap (try_custodian_cancel checked);
              wrap (try_fc06_claim checked);
              wrap (try_fc06_refund checked);
              wrap (try_signer_count checked);
              wrap (try_signer_validity checked);
              wrap (try_signer_only checked);
              wrap (try_paid_sum checked);
              wrap (try_validity_only checked);
            ])

let try_compile ~filename src =
  if not (typed_shape src) then None else try_typed_residual ~filename src
