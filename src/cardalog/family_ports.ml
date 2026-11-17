(** Typed family FC port compile — portfolio [Surface.compile] hook.

    Parses typed Horn via [Syntax.parse] + [Checked.check_declarative_program],
    then lowers structurally to the shared residual builders — no comment-marker
    desugar hacks. *)

module Enrolled = Cabol_backend.Enrolled_sc_fragment
module CP = Cabol_common.Check_policy

(* Lane 48: the check policy the product compile resolved (CLI merged
   with in-source directives; set by [Cardalog_tooling] before
   dispatch). The typed purpose-gated path honours [ledger-context]
   and [fault-guards]; [purpose] off stays refused (see
   [try_compile_checked]). Library and public callers leave it unset,
   which means "everything on" — the historical strict behaviour.
   Lane 78r4: the cell lives in the private [Cardalog_public_private]
   so the FC05/FC06 dispatch entry points (whose public signatures
   predate policy threading) can read the same offered policy without
   a module cycle or a public-interface change; installed-API pins
   ([Family_ports] inferred digest, dispatch [.mli] digests, the
   Pascard CMI digest via [Check_policy]) stay at their approved
   values. *)
let with_policy policy f =
  Cardalog_public_private.with_offered_check_policy policy f

let active_policy () =
  Cardalog_public_private.offered_check_policy_or_all_on ()

module BA = Bounded_auth_plan
module BAC = Bounded_auth_cps
module R = Cabol_backend.Residual_sc_pred
module Dsl = Cabol_backend.Residual_line_dsl

(* L51: shared line-sniffer (Syntax.looks_like_typed_declaration). *)
let typed_shape src =
  let lines = String.split_on_char '\n' src in
  List.exists Syntax.looks_like_typed_declaration lines

let bounded_outcome compiled = BAC.compile_outcome compiled

let try_bounded_with ?requested_optimization ~filename src =
  match BA.build ~filename src with
  | Error _ -> None
  | Ok plan -> (
      match BAC.compile_with ?requested_optimization plan with
      | Error _ -> None
      | Ok compiled -> Some (bounded_outcome compiled))

(** A located family-port refusal: the program was RECOGNISED as this port's
    shape, so it must not fall through to the generic typed-port boundary
    error — it is refused here, with the precise reason. *)
let try_bounded ~filename __p1 =
  try_bounded_with ~filename __p1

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

(** Ground payment_key_hash bytes for residual lowering. Quoted 56-hex
    decodes to 28 bytes. An atom stays that atom's bytes. *)
let key_bytes (t : Checked.term) =
  match t.source with
  | Syntax.String_literal value -> (
      match Checked.decode_payment_key_hash_literal value with
      | Ok bytes -> Some bytes
      | Error _ -> None)
  | Syntax.Atom name -> Some name
  | Syntax.Variable _ | Syntax.Integer_literal _ | Syntax.Compound _ -> None

(** Unary payment_key_hash fact values: teaching atoms stay raw; quoted
    56-hex decodes to 28 bytes. *)
let pkh_atoms atoms =
  List.filter_map
    (fun (atom : Checked.atom) ->
      match atom.arguments with
      | [ arg ] -> key_bytes arg
      | _ -> None)
    atoms

let unary_pkh_in_decl (d : Checked.declaration) =
  match d.arguments with
  | [ arg ] ->
      arg.typ = pkh && arg.mode = Checked.In
      && (d.determinism = Checked.Semidet || d.determinism = Checked.Det)
      && d.multiplicity = Checked.Set
  | _ -> false

(** Unary [payment_key_hash::in] facts: teaching atoms stay raw; quoted
    56-hex decodes to 28 bytes. A 56-hex string fact of another type is
    ignored, not treated as a credential. *)
let unary_pkh_facts (checked : Checked.program) =
  List.filter_map
    (function
      | { Checked.form = Checked.Fact atom; _ } -> (
          match find_declaration checked atom.predicate, atom.arguments with
          | Some decl, [ arg ]
            when unary_pkh_in_decl decl && arg.typ = pkh -> (
              match key_bytes arg with
              | Some bytes -> Some (atom.predicate, bytes)
              | None -> None)
          | _ -> None)
      | _ -> None)
    checked

(** Unary ground facts whose declaration is [payment_key_hash::in]. A 56-hex
    string fact of another type is ignored, not treated as a credential. *)
let unary_hex_pkh_facts (checked : Checked.program) =
  List.filter_map
    (function
      | { Checked.form = Checked.Fact atom; _ } -> (
          match find_declaration checked atom.predicate, atom.arguments with
          | Some decl, [ arg ]
            when unary_pkh_in_decl decl && arg.typ = pkh -> (
              match arg.source with
              | Syntax.String_literal hex -> (
                  match Checked.decode_payment_key_hash_literal hex with
                  | Ok bytes -> Some (atom.predicate, bytes)
                  | Error _ -> None)
              | _ -> None)
          | _ -> None)
      | _ -> None)
    checked

let decl_sig_of (d : Checked.declaration) : decl_sig =
  {
    name = d.name;
    arguments =
      List.map
        (fun (a : Checked.declaration_argument) -> a.typ, a.mode)
        d.arguments;
    determinism = d.determinism;
    multiplicity = d.multiplicity;
  }

let tx_signatory_sig =
  {
    name = "tx_signatory";
    arguments = [ (pkh, Checked.Out) ];
    determinism = Checked.Nondet;
    multiplicity = Checked.Set;
  }

let tx_validity_lower_sig =
  {
    name = "tx_validity_lower";
    arguments = [ (ty_int, Checked.Out) ];
    determinism = Checked.Semidet;
    multiplicity = Checked.Set;
  }

let tx_output_sig =
  {
    name = "tx_output";
    arguments = [ (pkh, Checked.Out); (ty_int, Checked.Out) ];
    determinism = Checked.Nondet;
    multiplicity = Checked.Set;
  }

let mints_exactly_one_sig =
  {
    name = "mints_exactly_one";
    arguments = [];
    determinism = Checked.Semidet;
    multiplicity = Checked.Set;
  }

let always_accept_sig name =
  {
    name;
    arguments = [];
    determinism = Checked.Semidet;
    multiplicity = Checked.Set;
  }

let unary_int_out_semidet (d : Checked.declaration) =
  match d.arguments with
  | [ arg ] ->
      arg.typ = ty_int && arg.mode = Checked.Out
      && d.determinism = Checked.Semidet
      && d.multiplicity = Checked.Set
  | _ -> false

let unary_pkh_out_semidet (d : Checked.declaration) =
  match d.arguments with
  | [ arg ] ->
      arg.typ = pkh && arg.mode = Checked.Out
      && d.determinism = Checked.Semidet
      && d.multiplicity = Checked.Set
  | _ -> false

let unary_string_in_decl (d : Checked.declaration) =
  match d.arguments with
  | [ arg ] ->
      arg.typ = ty_string && arg.mode = Checked.In
      && (d.determinism = Checked.Semidet || d.determinism = Checked.Det)
      && d.multiplicity = Checked.Set
  | _ -> false

(** Unary [string::in] facts: the ground hex (or other string) plus the fact
    span used for located digest refusals. *)
let unary_string_facts (checked : Checked.program) =
  List.filter_map
    (function
      | { Checked.form = Checked.Fact atom; _ } -> (
          match find_declaration checked atom.predicate, atom.arguments with
          | Some decl, [ arg ]
            when unary_string_in_decl decl && arg.typ = ty_string -> (
              match arg.source with
              | Syntax.String_literal value ->
                  Some (atom.predicate, value, atom.span)
              | _ -> None)
          | _ -> None)
      | _ -> None)
    checked

let binary_int_out_semidet (d : Checked.declaration) =
  match d.arguments with
  | [ first; second ] ->
      first.typ = ty_int && first.mode = Checked.Out
      && second.typ = ty_int && second.mode = Checked.Out
      && d.determinism = Checked.Semidet
      && d.multiplicity = Checked.Set
  | _ -> false

let nullary_semidet (d : Checked.declaration) =
  d.arguments = []
  && d.determinism = Checked.Semidet
  && d.multiplicity = Checked.Set

let is_tx_relation name =
  match name with
  | "tx_signatory" | "tx_validity_lower" | "tx_output" | "tx_redeemer_message"
  | "tx_redeemer_constr" | "tx_redeemer_int" ->
      true
  | _ -> false

let is_always_accept_name name =
  String.equal name "always_accept" || String.equal name "accept"

let is_purpose_predicate name =
  String.equal name "purpose" || String.equal name "script_purpose"

(** Enrolled Cardano primitives: they are not user helpers and must not be
    unfolded away. [mints_exactly_one] is the minting catalog atom.
    [always_accept] / [accept] are the GEN-7 empty-conjunction atoms.
    [purpose] / [script_purpose] are the GEN-10 Cardano purpose atoms. *)
let is_enrolled_primitive name =
  is_tx_relation name
  || String.equal name "mints_exactly_one"
  || is_always_accept_name name
  || is_purpose_predicate name

let is_var_term t =
  match term_id t with Some (Tid_var _) -> true | _ -> false

let string_literal_term (t : Checked.term) =
  match t.source with Syntax.String_literal s -> Some s | _ -> None

(** Ground a key variable via a unary fact predicate, or accept a ground
    term whose bytes equal that fact (teaching atom or decoded 56-hex).
    A mismatched atom (e.g. head [attacker] with fact [buyer(buyer)]) must
    refuse — never launder the fact into an unrelated residual while the
    rule names a different key. *)
let resolve_key ~fact_pred (checked : Checked.program) (t : Checked.term) =
  match pkh_atoms (facts checked fact_pred), key_bytes t, term_id t with
  | [ fact_bytes ], Some term_bytes, _ when String.equal term_bytes fact_bytes ->
      Some fact_bytes
  | [ fact_bytes ], _, Some (Tid_var _) -> Some fact_bytes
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

(** {1 OX-H11 fifth-rejection family residual fragment compile}

    FC05 cancel, two-rule signer-count, custodian-cancel fallback, signer-only,
    and validity-only lower through [Residual_sc_fragment] once with
    [emit_source_map = true]. Live program / continuation parameters carry
    Checked head names; sites retain exact Checked spans. No post-hoc map
    rewrite, unused marker lets, or optimizer downgrade. *)

module Fragment = Cabol_backend.Residual_sc_fragment
module Cps_builder = Cabol_backend.Cps_builder

let loc_at ~input_file (span : Syntax.span) : Cabol_common.Ast.loc =
  let loc = span_to_loc span in
  { loc with filename = input_file }

let fragment_site ~input_file stable_name (span : Syntax.span) : Fragment.site =
  { Fragment.stable_name; loc = loc_at ~input_file span }

let cps_span ~input_file (span : Syntax.span) : Cps_builder.span =
  let loc = loc_at ~input_file span in
  {
    Cabol_backend.Diagnostic.filename = loc.filename;
    line_start = loc.line_start;
    line_end = loc.line_end;
    col_start = loc.col_start;
    col_end = loc.col_end;
  }

let family_fragment_config_exact ~seed ~optimization =
  let base = Cabol_backend.Backend_config.default () in
  {
    base with
    language_id = "cardalog";
    language_version = "0.0.0";
    compiler_version = "cardalog-family-fragment";
    deterministic_seed = seed;
    optimization;
    emit_source_map = true;
    pretty = true;
    validate_semantics = false;
    residual_mode = Some Cabol_backend.Backend_artifacts.Residual;
  }

let compile_family_fragment_exact ?requested_optimization ?output_file
    ?(optimization = Cabol_common.Optimization_level.default)
    ?(purpose = Cabol_kernel.Script_context.Spending) ~filename ~source ~seed
    ~program_name ~params ~body ~error_span fragment =
  let output_file = Option.value output_file ~default:(filename ^ ".uplc") in
  match Fragment.to_source_map_locs ~output_file fragment with
  | Error e ->
      refused ~code:"CLOG-SURFACE" ~span:error_span
        (Printf.sprintf "family fragment source map: %s: %s"
           (Fragment.error_code e) (Fragment.error_message e))
  | Ok locs ->
      let program =
        Cps_builder.program ~name:program_name ~params ~body ()
      in
      let input : Cabol_backend.Backend_input.t =
        {
          program;
          source_files = [ { path = filename; content = Some source } ];
          field_strategy = Cabol_backend.Backend_input.No_fields;
          language_id = "cardalog";
          language_version = "0.0.0";
          purpose = Some purpose;
          source_map_locs = Some (Cardalog_public_private.node_source_map_locs locs);
        }
      in
      Cabol_backend.Compile.compile_from_cps ?requested_optimization
        (family_fragment_config_exact ~seed ~optimization) input

let compile_fc05_cancel_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (rule : Checked.rule) ~(sig_goal : Checked.goal) ~cust =
  let site = fragment_site ~input_file:filename in
  (* Host-resolved custodian credential; named map sites use exact predicate
     identifier spans. Diagnostics keep the broader head span. *)
  let head_pred_span = rule.head.source.predicate.span in
  let sig_pred_span = sig_goal.atom.source.predicate.span in
  match Fragment.make_scope "cardalog-family-fc05-cancel" with
  | Error e ->
      Some
        (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
           (Printf.sprintf "FC05 cancel scope: %s: %s" (Fragment.error_code e)
              (Fragment.error_message e)))
  | Ok scope -> (
      match
        Fragment.with_decoded_context ~d2_checks:false ~purpose:Fragment.Guard_spending ~scope
          ~context_var:"fc05_cancel"
          ~decoder_use_site:(site "tx_signatory_context" sig_pred_span)
          ~stable_projection_site:
            (Some (site "tx_signatory_projection" sig_pred_span))
          ~reject:"FC05 cancel: malformed ScriptContext"
          ~body:(fun context ->
            match
              Fragment.unit_success ~scope
                ~site:(site "fc05_cancel" head_pred_span)
            with
            | Error e -> Error e
            | Ok finish ->
                Enrolled.signer_present_in_context ~d2_checks:false
                  ~bounds:Enrolled.bounds ~context
                  ~pkh:(Bytes.of_string cust)
                  ~site:(site "tx_signatory" sig_pred_span)
                  ~reject:"FC05 cancel: custodian did not sign" ~success:finish
                  ())
      with
      | Error e ->
          Some
            (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
               (Printf.sprintf "FC05 cancel fragment: %s: %s"
                  (Fragment.error_code e) (Fragment.error_message e)))
      | Ok fragment ->
          Some
            (compile_family_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
               ~seed:"cardalog-family-fc05-cancel-v1"
               ~program_name:"CardaLog-family-FC05-cancel"
               ~params:[ "fc05_cancel" ]
               ~body:(Fragment.term fragment) ~error_span:rule.head.span
               fragment))

let compile_signer_count_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    ~(present_rule : Checked.rule) ~(threshold_rule : Checked.rule)
    ~(auth_goal : Checked.goal) ~(sig_goal : Checked.goal)
    ~(count_span : Syntax.span) ~(cmp_span : Syntax.span) ~authorized ~threshold
    () =
  let site = fragment_site ~input_file:filename in
  let present_pred_span = present_rule.head.source.predicate.span in
  let threshold_pred_span = threshold_rule.head.source.predicate.span in
  let auth_pred_span = auth_goal.atom.source.predicate.span in
  let sig_pred_span = sig_goal.atom.source.predicate.span in
  match Fragment.make_scope "cardalog-family-signer-count" with
  | Error e ->
      Some
        (refused ~code:"CLOG-SURFACE" ~span:present_rule.head.span
           (Printf.sprintf "signer-count scope: %s: %s" (Fragment.error_code e)
              (Fragment.error_message e)))
  | Ok scope -> (
      match
        Fragment.with_decoded_context ~d2_checks:false ~purpose:Fragment.Guard_spending ~scope
          ~context_var:"present"
          ~decoder_use_site:(site "tx_signatory_context" sig_pred_span)
          ~stable_projection_site:(Some (site "tx_signatory" sig_pred_span))
          ~reject:"signer-count: malformed ScriptContext"
          ~body:(fun context ->
            match
              Fragment.unit_success ~scope
                ~site:(site "threshold_met" threshold_pred_span)
            with
            | Error e -> Error e
            | Ok finish ->
                (* RB-01 owns the enrolled signatory limit. *)
                Enrolled.bounded_authorized_signer_count_at_least_in_context ~d2_checks:false
                  ~bounds:Enrolled.bounds
                  ~context
                  ~authorized:(List.map Bytes.of_string authorized)
                  ~threshold
                  ~loop_site:(site "present" present_pred_span)
                  ~membership_site:(site "authorized_signer" auth_pred_span)
                  ~sum_site:(site "count" count_span)
                  ~threshold_site:(site "comparison" cmp_span)
                  ~overflow_site:(site "overflow" threshold_rule.span)
                  ~reject:"signer-count: threshold not met"
                  ~overflow_reject:"signer-count: signatory bound exceeded"
                  ~success:finish)
      with
      | Error e ->
          Some
            (refused ~code:"CLOG-SURFACE" ~span:present_rule.head.span
               (Printf.sprintf "signer-count fragment: %s: %s"
                  (Fragment.error_code e) (Fragment.error_message e)))
      | Ok fragment ->
          let present_sp = cps_span ~input_file:filename present_pred_span in
          let threshold_sp =
            cps_span ~input_file:filename threshold_pred_span
          in
          let k = "cardalog_family_present_boundary" in
          (* Rule-boundary continuation: [present] is the live context binder
             consumed by fragment projections; [threshold_met] is the program
             parameter passed into that continuation. *)
          let body =
            Cps_builder.letcont present_sp k [ "present" ]
              (Fragment.term fragment)
              (Cps_builder.cont_app threshold_sp k
                 [ Cps_builder.var threshold_sp "threshold_met" ])
          in
          Some
            (compile_family_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
               ~seed:"cardalog-family-signer-count-v1"
               ~program_name:"CardaLog-family-signer-count"
               ~params:[ "threshold_met" ] ~body
               ~error_span:present_rule.head.span fragment))

let compile_custodian_cancel_fragment_exact ?requested_optimization ?output_file ?optimization ~filename
    ~source (rule : Checked.rule) ~(sig_goal : Checked.goal) ~cust =
  let site = fragment_site ~input_file:filename in
  (* Host-resolved custodian credential; named map sites use exact predicate
     identifier spans. Diagnostics keep the broader head span. *)
  let head_pred_span = rule.head.source.predicate.span in
  let sig_pred_span = sig_goal.atom.source.predicate.span in
  match Fragment.make_scope "cardalog-family-custodian-cancel" with
  | Error e ->
      Some
        (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
           (Printf.sprintf "custodian cancel scope: %s: %s"
              (Fragment.error_code e) (Fragment.error_message e)))
  | Ok scope -> (
      match
        Fragment.with_decoded_context ~d2_checks:false ~purpose:Fragment.Guard_spending ~scope
          ~context_var:"tx_signatory"
          ~decoder_use_site:(site "tx_signatory_context" sig_pred_span)
          ~stable_projection_site:
            (Some (site "tx_signatory_projection" sig_pred_span))
          ~reject:"custodian cancel: malformed ScriptContext"
          ~body:(fun context ->
            match
              Fragment.unit_success ~scope
                ~site:(site "cancel" head_pred_span)
            with
            | Error e -> Error e
            | Ok finish ->
                Enrolled.signer_present_in_context ~d2_checks:false
                  ~bounds:Enrolled.bounds ~context
                  ~pkh:(Bytes.of_string cust)
                  ~site:(site "tx_signatory" sig_pred_span)
                  ~reject:"custodian cancel: custodian did not sign"
                  ~success:finish ())
      with
      | Error e ->
          Some
            (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
               (Printf.sprintf "custodian cancel fragment: %s: %s"
                  (Fragment.error_code e) (Fragment.error_message e)))
      | Ok fragment ->
          let head_sp = cps_span ~input_file:filename head_pred_span in
          let body_sp = cps_span ~input_file:filename sig_pred_span in
          let k = "cardalog_family_custodian_cancel_boundary" in
          let body =
            Cps_builder.letcont body_sp k [ "tx_signatory" ]
              (Fragment.term fragment)
              (Cps_builder.cont_app head_sp k
                 [ Cps_builder.var head_sp "cancel" ])
          in
          Some
            (compile_family_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
               ~seed:"cardalog-family-custodian-cancel-v1"
               ~program_name:"CardaLog-family-custodian-cancel"
               ~params:[ "cancel" ] ~body ~error_span:rule.head.span
               fragment))

let compile_signer_only_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (rule : Checked.rule) ~(sig_goal : Checked.goal) ~signer =
  let site = fragment_site ~input_file:filename in
  let head_param = head_name rule in
  let head_pred_span = rule.head.source.predicate.span in
  let sig_pred_span = sig_goal.atom.source.predicate.span in
  match Fragment.make_scope "cardalog-family-signer-only" with
  | Error e ->
      Some
        (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
           (Printf.sprintf "signer-only scope: %s: %s" (Fragment.error_code e)
              (Fragment.error_message e)))
  | Ok scope -> (
      match
        Fragment.with_decoded_context ~d2_checks:false ~purpose:Fragment.Guard_spending ~scope
          ~context_var:"tx_signatory"
          ~decoder_use_site:(site "tx_signatory_context" sig_pred_span)
          ~stable_projection_site:
            (Some (site "tx_signatory_projection" sig_pred_span))
          ~reject:"signer-only: malformed ScriptContext"
          ~body:(fun context ->
            match
              Fragment.unit_success ~scope
                ~site:(site head_param head_pred_span)
            with
            | Error e -> Error e
            | Ok finish ->
                Enrolled.signer_present_in_context ~d2_checks:false
                  ~bounds:Enrolled.bounds ~context
                  ~pkh:(Bytes.of_string signer)
                  ~site:(site "tx_signatory" sig_pred_span)
                  ~reject:"signer-only: required signer missing"
                  ~success:finish ())
      with
      | Error e ->
          Some
            (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
               (Printf.sprintf "signer-only fragment: %s: %s"
                  (Fragment.error_code e) (Fragment.error_message e)))
      | Ok fragment ->
          let head_sp = cps_span ~input_file:filename head_pred_span in
          let body_sp = cps_span ~input_file:filename sig_pred_span in
          let k = "cardalog_family_signer_only_boundary" in
          let body =
            Cps_builder.letcont body_sp k [ "tx_signatory" ]
              (Fragment.term fragment)
              (Cps_builder.cont_app head_sp k
                 [ Cps_builder.var head_sp head_param ])
          in
          Some
            (compile_family_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
               ~seed:"cardalog-family-signer-only-v1"
               ~program_name:"CardaLog-family-signer-only"
               ~params:[ head_param ] ~body ~error_span:rule.head.span
               fragment))

let compile_mints_exactly_one_fragment_exact ?requested_optimization ?output_file ?optimization ~filename
    ~source (rule : Checked.rule) ~(mint_goal : Checked.goal) =
  let site = fragment_site ~input_file:filename in
  let head_param = head_name rule in
  let head_pred_span = rule.head.source.predicate.span in
  let mint_pred_span = mint_goal.atom.source.predicate.span in
  match Fragment.make_scope "cardalog-family-mints-exactly-one" with
  | Error e ->
      Some
        (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
           (Printf.sprintf "mints-exactly-one scope: %s: %s"
              (Fragment.error_code e) (Fragment.error_message e)))
  | Ok scope -> (
      match
        (match
           Fragment.unit_success ~scope
             ~site:(site head_param head_pred_span)
         with
         | Error e -> Error e
         | Ok finish ->
             Enrolled.minting_exactly_one_token ~d2_checks:false ~bounds:Enrolled.bounds ~scope
               ~context_var:"mints_exactly_one"
               ~site:(site "mints_exactly_one" mint_pred_span)
               ~reject:(head_param ^ ": policy must mint exactly one token")
               ~success:finish)
      with
      | Error e ->
          Some
            (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
               (Printf.sprintf "mints-exactly-one fragment: %s: %s"
                  (Fragment.error_code e) (Fragment.error_message e)))
      | Ok fragment ->
          let head_sp = cps_span ~input_file:filename head_pred_span in
          let mint_sp = cps_span ~input_file:filename mint_pred_span in
          let k = "cardalog_family_mints_exactly_one_boundary" in
          let body =
            Cps_builder.letcont mint_sp k [ "mints_exactly_one" ]
              (Fragment.term fragment)
              (Cps_builder.cont_app head_sp k
                 [ Cps_builder.var head_sp head_param ])
          in
          Some
            (compile_family_fragment_exact ?requested_optimization ?output_file ?optimization ~filename
               ~source ~seed:"cardalog-family-mints-exactly-one-v1"
               ~program_name:("CardaLog-family-" ^ head_param)
               ~params:[ head_param ] ~body ~error_span:rule.head.span
               ~purpose:Cabol_kernel.Script_context.Minting fragment))

(** GEN-7/GEN-10: empty enrolled conjunction under a user head. Default
    purpose is Spending (same S-02 gate as line-oriented [always_accept.]).
    A Cardano purpose atom selects another ScriptInfo constructor.

    Lane 48: the gate is CardaLog-side and policy-aware
    ([Purpose_shape_gate]): with [ledger-context] on it validates the
    full ScriptInfo payload shape for the declared purpose; with
    [ledger-context] off only the purpose tag is checked, matching the
    family. The purpose class itself is never optional on this route
    ([--unchecked=purpose] is refused in [try_compile_checked]). *)
let compile_purpose_gate_exact ?requested_optimization ?output_file
    ?(optimization = Cabol_common.Optimization_level.default)
    ?(purpose = Cabol_kernel.Script_context.Spending) ~filename ~source ~seed
    ~program_name ~params ~body ~error_span ~gate_names () =
  let output_file = Option.value output_file ~default:(filename ^ ".uplc") in
  let loc = loc_at ~input_file:filename error_span in
  let evidence_names = params @ gate_names in
  let locs : Cabol_backend.Backend_input.source_map_locs =
    {
      loc_map = List.map (fun name -> (name, loc)) evidence_names;
      use_locs = [];
      use_site_names = evidence_names;
      output_file;
    }
  in
  let program = Cps_builder.program ~name:program_name ~params ~body () in
  let input : Cabol_backend.Backend_input.t =
    {
      program;
      source_files = [ { path = filename; content = Some source } ];
      field_strategy = Cabol_backend.Backend_input.No_fields;
      language_id = "cardalog";
      language_version = "0.0.0";
      purpose = Some purpose;
      source_map_locs = Some (Cardalog_public_private.node_source_map_locs locs);
    }
  in
  Cabol_backend.Compile.compile_from_cps ?requested_optimization
    (family_fragment_config_exact ~seed ~optimization)
    input

let compile_user_head_always_accept_fragment_exact ?requested_optimization ?output_file ?optimization
    ?(purpose = Cabol_kernel.Script_context.Spending) ~filename ~source ~head
    ~head_span ~error_span () =
  let policy = active_policy () in
  if not (CP.class_on policy CP.Purpose) then
    Some
      (refused ~code:"CLOG-E2840" ~span:error_span
         (Printf.sprintf
            "route typed refuses unchecked check classes: %s"
            (String.concat ", " (CP.unchecked_names policy))))
  else
    let seed =
      match purpose with
      | Cabol_kernel.Script_context.Spending ->
          "cardalog-family-always-accept-v1"
      | other ->
          "cardalog-family-always-accept-v1-"
          ^ Cabol_kernel.Script_context.purpose_to_string other
    in
    let sp = cps_span ~input_file:filename head_span in
    let body =
      Purpose_shape_gate.gate_term ~policy ~purpose ~context_var:head
        ~reject:(head ^ ": malformed ScriptContext or ScriptInfo")
        ~body:(Cps_builder.halt sp (Cps_builder.unit sp))
        ~sp ()
    in
    let gate_names = Purpose_shape_gate.binder_names body in
    Some
      (compile_purpose_gate_exact ?requested_optimization ?output_file
         ?optimization ~purpose ~filename ~source ~seed
         ~program_name:("CardaLog-family-" ^ head)
         ~params:[ head ] ~body ~error_span ~gate_names ())

let compile_validity_only_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (rule : Checked.rule) ~(lower_goal : Checked.goal) ~deadline
    ~(cmp_operator_span : Syntax.span) =
  let site = fragment_site ~input_file:filename in
  let head_pred_span = rule.head.source.predicate.span in
  let lower_pred_span = lower_goal.atom.source.predicate.span in
  match Fragment.make_scope "cardalog-family-validity-only" with
  | Error e ->
      Some
        (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
           (Printf.sprintf "validity-only scope: %s: %s" (Fragment.error_code e)
              (Fragment.error_message e)))
  | Ok scope -> (
      match
        Fragment.with_decoded_context ~d2_checks:false ~purpose:Fragment.Guard_spending ~scope
          ~context_var:"tx_validity_lower"
          ~decoder_use_site:(site "tx_validity_lower_context" lower_pred_span)
          ~stable_projection_site:
            (Some (site "tx_validity_lower" lower_pred_span))
          ~reject:"validity-only: malformed ScriptContext"
          ~body:(fun context ->
            match
              Fragment.unit_success ~scope
                ~site:(site "shared_valid_from" head_pred_span)
            with
            | Error e -> Error e
            | Ok finish ->
                Fragment.validity_starts_at_or_after_in_context ~context
                  ~deadline
                  ~site:(site "validity_comparison" cmp_operator_span)
                  ~reject:"validity-only: validity lower before bound"
                  ~success:finish)
      with
      | Error e ->
          Some
            (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
               (Printf.sprintf "validity-only fragment: %s: %s"
                  (Fragment.error_code e) (Fragment.error_message e)))
      | Ok fragment ->
          (* Live identity chain keeps both semantic names binder-live:
             shared_valid_from (param) -> validity_comparison ->
             tx_validity_lower (context_var) -> fragment. *)
          let head_sp = cps_span ~input_file:filename head_pred_span in
          let cmp_sp = cps_span ~input_file:filename cmp_operator_span in
          let lower_sp = cps_span ~input_file:filename lower_pred_span in
          let k_cmp = "cardalog_family_validity_comparison_boundary" in
          let k_lower = "cardalog_family_validity_only_boundary" in
          let body =
            Cps_builder.letcont lower_sp k_lower [ "tx_validity_lower" ]
              (Fragment.term fragment)
              (Cps_builder.letcont cmp_sp k_cmp [ "validity_comparison" ]
                 (Cps_builder.cont_app lower_sp k_lower
                    [ Cps_builder.var cmp_sp "validity_comparison" ])
                 (Cps_builder.cont_app head_sp k_cmp
                    [ Cps_builder.var head_sp "shared_valid_from" ]))
          in
          Some
            (compile_family_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
               ~seed:"cardalog-family-validity-only-v1"
               ~program_name:"CardaLog-family-validity-only"
               ~params:[ "shared_valid_from" ] ~body
               ~error_span:rule.head.span fragment))

(** Live identity bridge: [head_param] -> [middles] (head-nearest first) ->
    [context_var] -> [Fragment.term]. Every name is a real CPS binder. *)
let live_identity_body ~filename ~head_param ~head_span ~context_var
    ~context_span ~middles fragment =
  let span_of s = cps_span ~input_file:filename s in
  let head_sp = span_of head_span in
  let chain =
    List.map
      (fun (name, span) ->
        (name, span_of span, "cardalog_family_" ^ name ^ "_boundary"))
      (middles @ [ (context_var, context_span) ])
  in
  match chain with
  | [] ->
      Cps_builder.error head_sp
        "cardalog family live identity: empty binder chain"
  | (_, _, first_k) :: _ ->
      let rec nest = function
        | [] ->
            fun _ ->
              Cps_builder.error head_sp
                "cardalog family live identity: empty binder nest"
        | [ (name, sp, k) ] ->
            fun rest ->
              Cps_builder.letcont sp k [ name ] (Fragment.term fragment) rest
        | (name, sp, k) :: (((_, next_sp, next_k) :: _) as rest_binders) ->
            let deeper = nest rest_binders in
            fun outer_rest ->
              deeper
                (Cps_builder.letcont sp k [ name ]
                   (Cps_builder.cont_app next_sp next_k
                      [ Cps_builder.var sp name ])
                   outer_rest)
      in
      nest chain
        (Cps_builder.cont_app head_sp first_k
           [ Cps_builder.var head_sp head_param ])

let compile_signer_and_validity_fragment_exact ?requested_optimization ?output_file ?optimization ~filename
    ~source ~seed ~program_name ~head_param ~(rule : Checked.rule)
    ~(sig_goal : Checked.goal)
    ~(lower_goal : Checked.goal) ~signer ~deadline
    ~(cmp_operator_span : Syntax.span) ~reject_signer ~reject_validity
    ~scope_name () =
  let site = fragment_site ~input_file:filename in
  let head_pred_span = rule.head.source.predicate.span in
  let sig_pred_span = sig_goal.atom.source.predicate.span in
  let lower_pred_span = lower_goal.atom.source.predicate.span in
  match Fragment.make_scope scope_name with
  | Error e ->
      Some
        (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
           (Printf.sprintf "%s scope: %s: %s" head_param (Fragment.error_code e)
              (Fragment.error_message e)))
  | Ok scope -> (
      match
        Fragment.with_decoded_context ~d2_checks:false ~purpose:Fragment.Guard_spending ~scope
          ~context_var:"tx_signatory"
          ~decoder_use_site:(site "tx_signatory_context" sig_pred_span)
          ~stable_projection_site:
            (Some (site "tx_validity_lower" lower_pred_span))
          ~reject:(head_param ^ ": malformed ScriptContext")
          ~body:(fun context ->
            match
              Fragment.unit_success ~scope
                ~site:(site head_param head_pred_span)
            with
            | Error e -> Error e
            | Ok finish -> (
                match
                  Fragment.validity_starts_at_or_after_in_context ~context
                    ~deadline
                    ~site:(site "validity_comparison" cmp_operator_span)
                    ~reject:reject_validity ~success:finish
                with
                | Error e -> Error e
                | Ok after_valid ->
                    Enrolled.signer_present_in_context ~d2_checks:false
                      ~bounds:Enrolled.bounds ~context
                      ~pkh:(Bytes.of_string signer)
                      ~site:(site "tx_signatory" sig_pred_span)
                      ~reject:reject_signer ~success:after_valid ()))
      with
      | Error e ->
          Some
            (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
               (Printf.sprintf "%s fragment: %s: %s" head_param
                  (Fragment.error_code e) (Fragment.error_message e)))
      | Ok fragment ->
          let body =
            live_identity_body ~filename ~head_param ~head_span:head_pred_span
              ~context_var:"tx_signatory" ~context_span:sig_pred_span
              ~middles:
                [
                  ("validity_comparison", cmp_operator_span);
                  ("tx_validity_lower", lower_pred_span);
                ]
              fragment
          in
          Some
            (compile_family_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
               ~seed ~program_name
               ~params:[ head_param ] ~body ~error_span:rule.head.span
               fragment))

let compile_signer_validity_fragment_exact ?requested_optimization ?output_file ?optimization ~filename
    ~source (rule : Checked.rule) ~(sig_goal : Checked.goal)
    ~(lower_goal : Checked.goal) ~signer ~deadline
    ~(cmp_operator_span : Syntax.span) =
  compile_signer_and_validity_fragment_exact ?requested_optimization ?output_file ?optimization ~filename
    ~source
    ~seed:"cardalog-family-signer-validity-v1"
    ~program_name:"CardaLog-family-signer-validity"
    ~head_param:(head_name rule)
    ~rule ~sig_goal ~lower_goal ~signer ~deadline ~cmp_operator_span
    ~reject_signer:"signer-validity: required signer missing"
    ~reject_validity:"signer-validity: validity lower before bound"
    ~scope_name:"cardalog-family-signer-validity" ()

let compile_fc06_refund_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (rule : Checked.rule) ~(sig_goal : Checked.goal)
    ~(lower_goal : Checked.goal) ~signer ~deadline
    ~(cmp_operator_span : Syntax.span) =
  compile_signer_and_validity_fragment_exact ?requested_optimization ?output_file ?optimization ~filename
    ~source
    ~seed:"cardalog-family-fc06-refund-v1"
    ~program_name:"CardaLog-family-FC06-refund" ~head_param:"fc06_refund" ~rule
    ~sig_goal ~lower_goal ~signer ~deadline ~cmp_operator_span
    ~reject_signer:"FC06 refund: seller did not sign"
    ~reject_validity:"FC06 refund: validity lower before bound"
    ~scope_name:"cardalog-family-fc06-refund" ()

let compile_paid_sum_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (rule : Checked.rule) ~(sum_goal : Checked.goal) ~payee ~minimum
    ~(sum_span : Syntax.span) ~(cmp_operator_span : Syntax.span) =
  let site = fragment_site ~input_file:filename in
  let head_param = head_name rule in
  let head_pred_span = rule.head.source.predicate.span in
  let output_pred_span = sum_goal.atom.source.predicate.span in
  match Fragment.make_scope "cardalog-family-paid-sum" with
  | Error e ->
      Some
        (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
           (Printf.sprintf "paid-sum scope: %s: %s" (Fragment.error_code e)
              (Fragment.error_message e)))
  | Ok scope -> (
      match
        Fragment.with_decoded_context ~d2_checks:false ~purpose:Fragment.Guard_spending ~scope
          ~context_var:"tx_output"
          ~decoder_use_site:(site "tx_output_context" output_pred_span)
          ~stable_projection_site:
            (Some (site "tx_output_projection" output_pred_span))
          ~reject:"paid-sum: malformed ScriptContext"
          ~body:(fun context ->
            match
              Fragment.unit_success ~scope
                ~site:(site head_param head_pred_span)
            with
            | Error e -> Error e
            | Ok finish ->
                (* Every enrolled output walk uses the shared RB-01 profile. *)
                Enrolled.bounded_value_paid_to_at_least_in_context
                  ~bounds:Enrolled.bounds ~context
                  ~beneficiary_credential:(Bytes.of_string payee) ~minimum
                  ~loop_site:(site "sum" sum_span)
                  ~projection_site:(site "tx_output" output_pred_span)
                  ~filter_site:(site "tx_output_filter" output_pred_span)
                  ~sum_site:(site "sum_acc" sum_span)
                  ~threshold_site:(site "paid_comparison" cmp_operator_span)
                  ~overflow_site:(site "tx_output_overflow" output_pred_span)
                  ~reject:"paid-sum: paid amount below minimum"
                  ~overflow_reject:"paid-sum: output walk exceeded its bound"
                  ~success:finish)
      with
      | Error e ->
          Some
            (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
               (Printf.sprintf "paid-sum fragment: %s: %s"
                  (Fragment.error_code e) (Fragment.error_message e)))
      | Ok fragment ->
          let body =
            live_identity_body ~filename ~head_param ~head_span:head_pred_span
              ~context_var:"tx_output" ~context_span:output_pred_span
              ~middles:
                [
                  ("paid_comparison", cmp_operator_span); ("sum", sum_span);
                ]
              fragment
          in
          Some
            (compile_family_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
               ~seed:"cardalog-family-paid-sum-v1"
               ~program_name:"CardaLog-family-paid-sum"
               ~params:[ head_param ] ~body ~error_span:rule.head.span
               fragment))

let compile_fc05_claim_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (rule : Checked.rule)
    ~(sig_goal : Checked.goal) ~(sum_goal : Checked.goal)
    ~(lower_goal : Checked.goal) ~beneficiary ~minimum ~deadline
    ~(sum_span : Syntax.span) ~(paid_cmp_operator_span : Syntax.span)
    ~(validity_cmp_operator_span : Syntax.span) =
  let site = fragment_site ~input_file:filename in
  let head_param = head_name rule in
  let reject_prefix =
    if String.equal head_param "fc05_claim" then "FC05 claim" else head_param
  in
  let head_pred_span = rule.head.source.predicate.span in
  let sig_pred_span = sig_goal.atom.source.predicate.span in
  let output_pred_span = sum_goal.atom.source.predicate.span in
  let lower_pred_span = lower_goal.atom.source.predicate.span in
  match Fragment.make_scope "cardalog-family-fc05-claim" with
  | Error e ->
      Some
        (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
           (Printf.sprintf "%s scope: %s: %s" reject_prefix
              (Fragment.error_code e) (Fragment.error_message e)))
  | Ok scope -> (
      match
        Fragment.with_decoded_context ~d2_checks:false ~purpose:Fragment.Guard_spending ~scope
          ~context_var:"tx_signatory"
          ~decoder_use_site:(site "tx_signatory_context" sig_pred_span)
          ~stable_projection_site:
            (Some (site "tx_validity_lower" lower_pred_span))
          ~reject:(reject_prefix ^ ": malformed ScriptContext")
          ~body:(fun context ->
            match
              Fragment.unit_success ~scope
                ~site:(site head_param head_pred_span)
            with
            | Error e -> Error e
            | Ok finish -> (
                match
                  Fragment.validity_starts_at_or_after_in_context ~context
                    ~deadline
                    ~site:
                      (site "validity_comparison" validity_cmp_operator_span)
                    ~reject:(reject_prefix ^ ": validity lower before bound")
                    ~success:finish
                with
                | Error e -> Error e
                | Ok after_valid -> (
                    match
                      Enrolled.bounded_value_paid_to_at_least_in_context
                        ~bounds:Enrolled.bounds
                        ~context
                        ~beneficiary_credential:(Bytes.of_string beneficiary)
                        ~minimum
                        ~loop_site:(site "sum" sum_span)
                        ~projection_site:(site "tx_output" output_pred_span)
                        ~filter_site:
                          (site "tx_output_filter" output_pred_span)
                        ~sum_site:(site "sum_acc" sum_span)
                        ~threshold_site:
                          (site "paid_comparison" paid_cmp_operator_span)
                        ~overflow_site:
                          (site "tx_output_overflow" output_pred_span)
                        ~reject:(reject_prefix ^ ": paid amount below minimum")
                        ~overflow_reject:
                          (reject_prefix ^ ": output walk exceeded its bound")
                        ~success:after_valid
                    with
                    | Error e -> Error e
                    | Ok after_paid ->
                        Enrolled.signer_present_in_context ~d2_checks:false
                          ~bounds:Enrolled.bounds ~context
                          ~pkh:(Bytes.of_string beneficiary)
                          ~site:(site "tx_signatory" sig_pred_span)
                          ~reject:(reject_prefix ^ ": required signer missing")
                          ~success:after_paid ())))
      with
      | Error e ->
          Some
            (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
               (Printf.sprintf "%s fragment: %s: %s" reject_prefix
                  (Fragment.error_code e) (Fragment.error_message e)))
      | Ok fragment ->
          let body =
            live_identity_body ~filename ~head_param ~head_span:head_pred_span
              ~context_var:"tx_signatory" ~context_span:sig_pred_span
              ~middles:
                [
                  ("validity_comparison", validity_cmp_operator_span);
                  ("tx_validity_lower", lower_pred_span);
                  ("paid_comparison", paid_cmp_operator_span);
                  ("sum", sum_span);
                  ("tx_output", output_pred_span);
                ]
              fragment
          in
          Some
            (compile_family_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
               ~seed:"cardalog-family-fc05-claim-v1"
               ~program_name:"CardaLog-family-FC05-claim"
               ~params:[ head_param ] ~body ~error_span:rule.head.span
               fragment))

let compile_signer_paid_fragment_exact ?requested_optimization ?output_file ?optimization ~filename
    ~source (rule : Checked.rule) ~(sig_goal : Checked.goal)
    ~(sum_goal : Checked.goal) ~payee ~minimum ~(sum_span : Syntax.span)
    ~(paid_cmp_operator_span : Syntax.span) =
  let site = fragment_site ~input_file:filename in
  let head_param = head_name rule in
  let head_pred_span = rule.head.source.predicate.span in
  let sig_pred_span = sig_goal.atom.source.predicate.span in
  let output_pred_span = sum_goal.atom.source.predicate.span in
  match Fragment.make_scope "cardalog-family-signer-paid" with
  | Error e ->
      Some
        (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
           (Printf.sprintf "signer-paid scope: %s: %s" (Fragment.error_code e)
              (Fragment.error_message e)))
  | Ok scope -> (
      match
        Fragment.with_decoded_context ~d2_checks:false ~purpose:Fragment.Guard_spending ~scope
          ~context_var:"tx_signatory"
          ~decoder_use_site:(site "tx_signatory_context" sig_pred_span)
          ~stable_projection_site:
            (Some (site "tx_output_projection" output_pred_span))
          ~reject:"signer-paid: malformed ScriptContext"
          ~body:(fun context ->
            match
              Fragment.unit_success ~scope
                ~site:(site head_param head_pred_span)
            with
            | Error e -> Error e
            | Ok finish -> (
                match
                  Enrolled.bounded_value_paid_to_at_least_in_context
                    ~bounds:Enrolled.bounds ~context
                    ~beneficiary_credential:(Bytes.of_string payee) ~minimum
                    ~loop_site:(site "sum" sum_span)
                    ~projection_site:(site "tx_output" output_pred_span)
                    ~filter_site:(site "tx_output_filter" output_pred_span)
                    ~sum_site:(site "sum_acc" sum_span)
                    ~threshold_site:
                      (site "paid_comparison" paid_cmp_operator_span)
                    ~overflow_site:(site "tx_output_overflow" output_pred_span)
                    ~reject:"signer-paid: paid amount below minimum"
                    ~overflow_reject:
                      "signer-paid: output walk exceeded its bound"
                    ~success:finish
                with
                | Error e -> Error e
                | Ok after_paid ->
                    Enrolled.signer_present_in_context ~d2_checks:false
                      ~bounds:Enrolled.bounds ~context
                      ~pkh:(Bytes.of_string payee)
                      ~site:(site "tx_signatory" sig_pred_span)
                      ~reject:"signer-paid: required signer missing"
                      ~success:after_paid ()))
      with
      | Error e ->
          Some
            (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
               (Printf.sprintf "signer-paid fragment: %s: %s"
                  (Fragment.error_code e) (Fragment.error_message e)))
      | Ok fragment ->
          let body =
            live_identity_body ~filename ~head_param ~head_span:head_pred_span
              ~context_var:"tx_signatory" ~context_span:sig_pred_span
              ~middles:
                [
                  ("paid_comparison", paid_cmp_operator_span);
                  ("sum", sum_span);
                  ("tx_output", output_pred_span);
                ]
              fragment
          in
          Some
            (compile_family_fragment_exact ?requested_optimization ?output_file ?optimization ~filename
               ~source ~seed:"cardalog-family-signer-paid-v1"
               ~program_name:"CardaLog-family-signer-paid"
               ~params:[ head_param ] ~body ~error_span:rule.head.span
               fragment))

(** Leftover enrolled conjuncts on a sha256-like program, in source order.
    Validity and paid wrap after the hashlock+signer fragment. Mint and
    unexplained extras stay unmatched so the shape refuse path owns them. *)
type sha256_extra =
  | Extra_validity of {
      lower_goal : Checked.goal;
      deadline : int;
      cmp_operator_span : Syntax.span;
    }
  | Extra_paid of {
      sum_goal : Checked.goal;
      payee : string;
      minimum : int;
      sum_span : Syntax.span;
      cmp_operator_span : Syntax.span;
    }

let sha256_extra_body_slots extras =
  List.concat_map
    (function
      | Extra_validity _ ->
          [
            Atom_slot { predicate = "tx_validity_lower"; arity = 1 };
            Comparison_ge_slot;
          ]
      | Extra_paid _ ->
          [ Sum_slot { relation = "tx_output" }; Comparison_ge_slot ])
    extras

let sha256_extra_decl_sigs extras =
  let rec loop acc = function
    | [] -> List.rev acc
    | Extra_validity _ :: rest ->
        if
          List.exists
            (fun (d : decl_sig) -> String.equal d.name "tx_validity_lower")
            acc
        then loop acc rest
        else loop (tx_validity_lower_sig :: acc) rest
    | Extra_paid _ :: rest ->
        if
          List.exists
            (fun (d : decl_sig) -> String.equal d.name "tx_output")
            acc
        then loop acc rest
        else loop (tx_output_sig :: acc) rest
  in
  loop [] extras

let sha256_extra_middles extras =
  extras
  |> List.rev
  |> List.concat_map (function
       | Extra_validity v ->
           [
             ("validity_comparison", v.cmp_operator_span);
             ( "tx_validity_lower",
               v.lower_goal.atom.source.predicate.span );
           ]
       | Extra_paid p ->
           [
             ("paid_comparison", p.cmp_operator_span);
             ("sum", p.sum_span);
             ("tx_output", p.sum_goal.atom.source.predicate.span);
           ])

let compile_sha256_signer_fragment_exact ?requested_optimization ?output_file ?optimization ~filename
    ~source (rule : Checked.rule) ~(hash_goal : Checked.goal)
    ~(sig_goal : Checked.goal) ~signer ~digest ~extras ~seed
    ~program_name ~scope_name ~reject_signer ~reject_hash ~label =
  let site = fragment_site ~input_file:filename in
  let head_param = head_name rule in
  let hash_pred = hash_goal.atom.predicate in
  let head_pred_span = rule.head.source.predicate.span in
  let hash_pred_span = hash_goal.atom.source.predicate.span in
  let sig_pred_span = sig_goal.atom.source.predicate.span in
  match Fragment.make_scope scope_name with
  | Error e ->
      Some
        (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
           (Printf.sprintf "%s scope: %s: %s" label (Fragment.error_code e)
              (Fragment.error_message e)))
  | Ok scope -> (
      let wrap_extra extra inner =
        match extra with
        | Extra_validity v ->
            Fragment.validity_starts_at_or_after ~d2_checks:false ~scope
              ~context_var:"tx_signatory" ~deadline:v.deadline
              ~site:(site "validity_comparison" v.cmp_operator_span)
              ~reject:(head_param ^ ": validity lower before bound")
              ~success:inner
        | Extra_paid p ->
            let output_pred_span = p.sum_goal.atom.source.predicate.span in
            Enrolled.bounded_value_paid_to_at_least ~d2_checks:false ~bounds:Enrolled.bounds
              ~scope ~context_var:"tx_signatory"
              ~beneficiary_credential:(Bytes.of_string p.payee)
              ~minimum:p.minimum ~loop_site:(site "sum" p.sum_span)
              ~projection_site:(site "tx_output" output_pred_span)
              ~filter_site:(site "tx_output_filter" output_pred_span)
              ~sum_site:(site "sum_acc" p.sum_span)
              ~threshold_site:(site "paid_comparison" p.cmp_operator_span)
              ~overflow_site:(site "tx_output_overflow" output_pred_span)
              ~reject:(head_param ^ ": paid amount below minimum")
              ~overflow_reject:
                (head_param ^ ": output walk exceeded its bound")
              ~success:inner
      in
      match
        Fragment.unit_success ~scope ~site:(site head_param head_pred_span)
      with
      | Error e ->
          Some
            (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
               (Printf.sprintf "%s finish: %s: %s" label (Fragment.error_code e)
                  (Fragment.error_message e)))
      | Ok finish -> (
          match
            List.fold_right
              (fun extra acc ->
                match acc with
                | Error e -> Error e
                | Ok nested -> wrap_extra extra nested)
              extras (Ok finish)
          with
          | Error e ->
              Some
                (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
                   (Printf.sprintf "%s extra: %s: %s" label
                      (Fragment.error_code e) (Fragment.error_message e)))
          | Ok after_extras -> (
              match
                Enrolled.signer_present ~d2_checks:false ~bounds:Enrolled.bounds ~scope
                  ~context_var:"tx_signatory" ~pkh:(Bytes.of_string signer)
                  ~overflow_site:(site "tx_signatory" sig_pred_span)
                  ~overflow_reject:"CardaLog signatories exceed enrolled bound"
                  ~site:(site "tx_signatory" sig_pred_span)
                  ~reject:reject_signer ~success:after_extras
              with
              | Error e ->
                  Some
                    (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
                       (Printf.sprintf "%s signer: %s: %s" label
                          (Fragment.error_code e) (Fragment.error_message e)))
              | Ok after_signer -> (
                  match
                    Fragment.redeemer_hash_is ~scope
                      ~context_var:"tx_signatory" ~digest
                      ~site:(site hash_pred hash_pred_span)
                      ~reject:reject_hash ~success:after_signer
                  with
                  | Error e ->
                      Some
                        (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
                           (Printf.sprintf "%s %s: %s: %s" label hash_pred
                              (Fragment.error_code e)
                              (Fragment.error_message e)))
                  | Ok fragment ->
                      let body =
                        live_identity_body ~filename ~head_param
                          ~head_span:head_pred_span
                          ~context_var:"tx_signatory"
                          ~context_span:sig_pred_span
                          ~middles:
                            (sha256_extra_middles extras
                            @ [ (hash_pred, hash_pred_span) ])
                          fragment
                      in
                      Some
                        (compile_family_fragment_exact ?requested_optimization ?output_file
                           ?optimization ~filename ~source ~seed ~program_name
                           ~params:[ head_param ] ~body
                           ~error_span:rule.head.span fragment)))))

let compile_fc06_claim_fragment_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (rule : Checked.rule) ~(hash_goal : Checked.goal)
    ~(sig_goal : Checked.goal) ~buyer ~digest =
  compile_sha256_signer_fragment_exact ?requested_optimization ?output_file ?optimization ~filename
    ~source rule ~hash_goal ~sig_goal ~signer:buyer ~digest ~extras:[]
    ~seed:"cardalog-family-fc06-claim-v1"
    ~program_name:"CardaLog-family-FC06-claim"
    ~scope_name:"cardalog-family-fc06-claim"
    ~reject_signer:"FC06 claim: buyer did not sign"
    ~reject_hash:"FC06 claim: redeemer hashlock mismatch" ~label:"FC06 claim"

let try_signer_count_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (checked : Checked.program) =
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
            let present_goals =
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
                      Some (auth_goal, sig_goal)
                  | _ -> None)
              | _ -> None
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
                  | ( Some (Checked.Count { result; span = count_span; _ }),
                      Some
                        {
                          left;
                          operator = Syntax.Less_equal;
                          right;
                          span = cmp_span;
                          _;
                        } )
                    when same_term head_count result && same_term result right ->
                      (match int_literal left with
                       | Some n when Z.gt n Z.zero ->
                           Some (n, count_span, cmp_span)
                       | _ -> None)
                  | _ -> None)
              | _ -> None
            in
            match present_goals, threshold_flow with
            | Some (auth_goal, sig_goal), Some (n, count_span, cmp_span) -> (
                match int_of_z_finite n with
                | Some threshold ->
                    compile_signer_count_fragment_exact ?requested_optimization ?output_file ?optimization
                      ~filename ~source
                      ~present_rule ~threshold_rule ~auth_goal ~sig_goal
                      ~count_span ~cmp_span ~authorized ~threshold ()
                | None ->
                    Some
                      (refused_int_out_of_range ~span:threshold_rule.span
                         ~label:"signer-count threshold" n))
            | _ -> None)
        | _ -> None)

let try_fc05_claim_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (checked : Checked.program) =
  (* Named [beneficiary] / [fc05_claim] remain a fallback of this same slot
     graph. Any unary [payment_key_hash::in] fact and any non-tx_* binary
     integer head with the exact signer+paid+validity body must compile. *)
  match unary_pkh_facts checked, rules checked with
  | [ (fact_pred, ben_fact) ], [ rule ]
    when (not (is_tx_relation (head_name rule)))
         && (match
               ( find_declaration checked (head_name rule),
                 find_declaration checked fact_pred )
             with
             | Some head_d, Some fact_d when binary_int_out_semidet head_d ->
                 residual_program_ok checked rule
                   ~declaration_sigs:
                     [
                       tx_signatory_sig;
                       decl_sig_of fact_d;
                       tx_validity_lower_sig;
                       tx_output_sig;
                       decl_sig_of head_d;
                     ]
                   ~fact_predicates:[ fact_pred ]
                   ~body_slots:
                     [
                       Atom_slot { predicate = fact_pred; arity = 1 };
                       Atom_slot { predicate = "tx_signatory"; arity = 1 };
                       Sum_slot { relation = "tx_output" };
                       Comparison_ge_slot;
                       Atom_slot { predicate = "tx_validity_lower"; arity = 1 };
                       Comparison_ge_slot;
                     ]
                   ~required_head:(head_name rule)
             | _ -> false) -> (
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
              Some (Checked.Sum { value; result; span = sum_span; _ }),
              Some out_payee,
              Some out_amount,
              Some
                {
                  left = paid_left;
                  operator = Syntax.Greater_equal;
                  right = paid_right;
                  source = paid_cmp_source;
                  _;
                },
              Some lower_key,
              Some
                {
                  left = lower_left;
                  operator = Syntax.Greater_equal;
                  right = lower_right;
                  source = validity_cmp_source;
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
                ( resolve_key ~fact_pred checked ben_key,
                  int_literal paid_right,
                  int_literal lower_right )
              with
              | Some ben, Some paid_amt, Some bound
                when String.equal ben ben_fact -> (
                  match int_of_z_finite bound, int_of_z_finite paid_amt with
                  | Some deadline, Some paid ->
                      compile_fc05_claim_fragment_exact ?requested_optimization ?output_file ?optimization
                        ~filename ~source rule
                        ~sig_goal ~sum_goal ~lower_goal ~beneficiary:ben
                        ~minimum:paid ~deadline ~sum_span
                        ~paid_cmp_operator_span:paid_cmp_source.operator.span
                        ~validity_cmp_operator_span:
                          validity_cmp_source.operator.span
                  | None, _ ->
                      Some
                        (refused_int_out_of_range ~span:lower_cmp.span
                           ~label:(head_name rule ^ " deadline") bound)
                  | _, None ->
                      Some
                        (refused_int_out_of_range ~span:paid_cmp.span
                           ~label:(head_name rule ^ " paid minimum") paid_amt))
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let named_fc06_claim_names ~pkh_pred ~digest_pred ~head =
  String.equal pkh_pred "buyer"
  && String.equal digest_pred "hashlock"
  && String.equal head "fc06_claim"

(** GEN-6 exact order [payee, lock, tx_signatory], plus GEN-11 extra sha256
    conjunct after the signer recipe [payee, tx_signatory, lock] (helper
    unfold of [signed(X) :- payee(X), tx_signatory(X)] then
    [go(X) :- signed(X), lock(D)]). Leftover paid/validity extras are
    parsed after this 3-slot prefix and composed in source order. *)
let sha256_signer_slot_orders ~pkh_pred ~digest_pred =
  let pkh = Atom_slot { predicate = pkh_pred; arity = 1 } in
  let digest = Atom_slot { predicate = digest_pred; arity = 1 } in
  let signatory = Atom_slot { predicate = "tx_signatory"; arity = 1 } in
  [ [ pkh; digest; signatory ]; [ pkh; signatory; digest ] ]

let sha256_goals_of_body ~pkh_pred ~digest_pred (body : Checked.goal list) =
  match body with
  | first :: second :: third :: rest ->
      let pred (goal : Checked.goal) = goal.atom.predicate in
      if
        String.equal (pred first) pkh_pred
        && String.equal (pred second) digest_pred
        && String.equal (pred third) "tx_signatory"
      then Some (first, third, second, rest)
      else if
        String.equal (pred first) pkh_pred
        && String.equal (pred second) "tx_signatory"
        && String.equal (pred third) digest_pred
      then Some (first, second, third, rest)
      else None
  | [] | [ _ ] | [ _; _ ] -> None

let sha256_prefix_slots ~pkh_pred ~digest_pred (body : Checked.goal list) =
  match body with
  | first :: second :: third :: _ ->
      let slot (goal : Checked.goal) =
        Atom_slot { predicate = goal.atom.predicate; arity = 1 }
      in
      let slots = [ slot first; slot second; slot third ] in
      if
        List.exists
          (fun expected -> expected = slots)
          (sha256_signer_slot_orders ~pkh_pred ~digest_pred)
      then Some slots
      else None
  | [] | [ _ ] | [ _; _ ] -> None

type sha256_rest =
  | Sha256_rest_ok of sha256_extra list
  | Sha256_rest_refuse of Cabol_backend.Compile.compile_outcome
  | Sha256_rest_uncomposed

(** Consume leftover enrolled conjuncts after the sha256 3-slot prefix.
    Validity and paid compose; mint / duplicates / unexplained stay
    unmatched so [try_refuse_uncomposed_sha256_extra] owns the shape. *)
let parse_sha256_extras ~signer_key ~signer rest =
  let rec loop seen_validity seen_paid acc = function
    | [] -> Sha256_rest_ok (List.rev acc)
    | lower_goal :: cmp_goal :: rest
      when matches_slot lower_goal
             (Atom_slot { predicate = "tx_validity_lower"; arity = 1 })
           && matches_slot cmp_goal Comparison_ge_slot -> (
        if seen_validity then Sha256_rest_uncomposed
        else
          match sole_arg lower_goal.atom, cmp_goal.comparison with
          | ( Some lower_key,
              Some
                {
                  left;
                  operator = Syntax.Greater_equal;
                  right;
                  source = cmp_source;
                  _;
                } )
            when same_term lower_key left -> (
              match int_literal right with
              | None -> Sha256_rest_uncomposed
              | Some bound -> (
                  match int_of_z_finite bound with
                  | None ->
                      Sha256_rest_refuse
                        (refused_int_out_of_range ~span:cmp_goal.span
                           ~label:"sha256+signer validity bound" bound)
                  | Some deadline ->
                      loop true seen_paid
                        (Extra_validity
                           {
                             lower_goal;
                             deadline;
                             cmp_operator_span = cmp_source.operator.span;
                           }
                        :: acc)
                        rest))
          | _ -> Sha256_rest_uncomposed)
    | sum_goal :: cmp_goal :: rest
      when matches_slot sum_goal (Sum_slot { relation = "tx_output" })
           && matches_slot cmp_goal Comparison_ge_slot -> (
        if seen_paid then Sha256_rest_uncomposed
        else
          match
            ( sum_goal.aggregate,
              nth_arg sum_goal.atom 0,
              nth_arg sum_goal.atom 1,
              cmp_goal.comparison )
          with
          | ( Some (Checked.Sum { value; result; span = sum_span; _ }),
              Some out_payee,
              Some out_amount,
              Some
                {
                  left;
                  operator = Syntax.Greater_equal;
                  right;
                  source = cmp_source;
                  _;
                } )
            when same_term out_payee signer_key
                 && same_term out_amount value
                 && same_term result left -> (
              match int_literal right with
              | None -> Sha256_rest_uncomposed
              | Some amount -> (
                  match int_of_z_finite amount with
                  | None ->
                      Sha256_rest_refuse
                        (refused_int_out_of_range ~span:cmp_goal.span
                           ~label:"sha256+signer paid minimum" amount)
                  | Some minimum ->
                      loop seen_validity true
                        (Extra_paid
                           {
                             sum_goal;
                             payee = signer;
                             minimum;
                             sum_span;
                             cmp_operator_span = cmp_source.operator.span;
                           }
                        :: acc)
                        rest))
          | _ -> Sha256_rest_uncomposed)
    | _ :: _ -> Sha256_rest_uncomposed
  in
  loop false false [] rest

(** GEN-6: sha256+signer without FC06 catalog names. Same slot graph as
    [try_fc06_claim_exact] — unary [payment_key_hash::in] fact, unary
    [string::in] digest fact, [tx_signatory], unary pkh-out head — with user
    names ([payee]/[lock]/[go]). Named [buyer]/[hashlock]/[fc06_claim] remains
    a fallback. GEN-11 also admits the extra digest conjunct after the
    signer recipe in source order. Leftover paid/validity extras wrap after
    the hashlock+signer fragment; mint and unexplained extras stay unmatched
    so they cannot drop a stated leg. The residual hashes live redeemer
    bytes (W10-D004). *)
let try_sha256_signer_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (checked : Checked.program) =
  match unary_pkh_facts checked, unary_string_facts checked, rules checked with
  | ( [ (pkh_pred, signer_fact) ],
      [ (digest_pred, digest_hex, digest_span) ],
      [ rule ] )
    when (not (is_tx_relation (head_name rule)))
         && not
              (named_fc06_claim_names ~pkh_pred ~digest_pred
                 ~head:(head_name rule)) -> (
      match
        ( find_declaration checked (head_name rule),
          find_declaration checked pkh_pred,
          find_declaration checked digest_pred )
      with
      | Some head_d, Some pkh_d, Some digest_d
        when unary_pkh_out_semidet head_d && unary_pkh_in_decl pkh_d
             && unary_string_in_decl digest_d -> (
          match
            ( sole_arg rule.head,
              sha256_goals_of_body ~pkh_pred ~digest_pred rule.body,
              sha256_prefix_slots ~pkh_pred ~digest_pred rule.body )
          with
          | Some head_key, Some (pkh_goal, sig_goal, hash_goal, rest), Some prefix_slots
            -> (
              match
                ( sole_arg pkh_goal.atom,
                  sole_arg hash_goal.atom,
                  sole_arg sig_goal.atom )
              with
              | Some pkh_key, Some digest_arg, Some sig_key
                when same_term head_key pkh_key && same_term head_key sig_key -> (
                  match resolve_key ~fact_pred:pkh_pred checked head_key with
                  | Some signer when String.equal signer signer_fact -> (
                      match parse_sha256_extras ~signer_key:head_key ~signer rest
                      with
                      | Sha256_rest_uncomposed -> None
                      | Sha256_rest_refuse outcome -> Some outcome
                      | Sha256_rest_ok extras ->
                          if
                            not
                              (residual_program_ok checked rule
                                 ~declaration_sigs:
                                   ([
                                      tx_signatory_sig;
                                      decl_sig_of pkh_d;
                                      decl_sig_of digest_d;
                                      decl_sig_of head_d;
                                    ]
                                   @ sha256_extra_decl_sigs extras)
                                 ~fact_predicates:[ pkh_pred; digest_pred ]
                                 ~body_slots:
                                   (prefix_slots
                                   @ sha256_extra_body_slots extras)
                                 ~required_head:(head_name rule))
                          then None
                          else
                            let body_witness_ok =
                              match term_id digest_arg with
                              | Some (Tid_var _) -> Ok ()
                              | Some (Tid_string body_hex)
                                when String.equal body_hex digest_hex ->
                                  Ok ()
                              | Some (Tid_string _) ->
                                  Error
                                    (refused ~code:"CLOG-E2782"
                                       ~span:digest_arg.span
                                       "sha256+signer port: digest body \
                                        literal must equal the singleton \
                                        digest fact")
                              | _ ->
                                  Error
                                    (refused ~code:"CLOG-E2782"
                                       ~span:digest_arg.span
                                       "sha256+signer port: digest body \
                                        argument must be a variable or the \
                                        fact digest string literal")
                            in
                            match body_witness_ok with
                            | Error outcome -> Some outcome
                            | Ok () -> (
                                let invalid_fact () =
                                  refused ~code:"CLOG-E2780" ~span:digest_span
                                    (Printf.sprintf
                                       "sha256+signer port: the digest fact \
                                        must be a sha256 digest of 64 hex \
                                        characters (32 bytes), found %S"
                                       (String.escaped digest_hex))
                                in
                                if String.length digest_hex <> 64 then
                                  Some (invalid_fact ())
                                else
                                  match Dsl.decode_hex digest_hex with
                                  | Some digest when Bytes.length digest = 32 ->
                                      compile_sha256_signer_fragment_exact ?requested_optimization
                                        ?output_file ?optimization ~filename
                                        ~source rule ~hash_goal ~sig_goal
                                        ~signer ~digest ~extras
                                        ~seed:"cardalog-family-sha256-signer-v1"
                                        ~program_name:
                                          ("CardaLog-family-"
                                          ^ head_name rule)
                                        ~scope_name:
                                          "cardalog-family-sha256-signer"
                                        ~reject_signer:
                                          (head_name rule
                                         ^ ": required signer missing")
                                        ~reject_hash:
                                          (head_name rule
                                         ^ ": redeemer sha256 mismatch")
                                        ~label:"sha256+signer"
                                  | _ -> Some (invalid_fact ())))
                  | _ -> None)
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

(** FC06 claim — hashlock + buyer, typed Horn. The hashlock fact carries the
    frozen sha256 digest; the residual recomputes sha256 over the live
    redeemer bytes on chain (W10-D004), so supplying the digest itself as the
    preimage rejects. Named matcher: GEN-6 admits the same slot graph under
    user names via [try_sha256_signer_exact]. *)
let try_fc06_claim_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (checked : Checked.program) =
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
          | Some buyer_key, Some digest_arg, Some sig_key
            when same_term head_key buyer_key && same_term head_key sig_key -> (
              match resolve_key ~fact_pred:"buyer" checked head_key with
              | Some buyer when String.equal buyer buyer_fact -> (
                  (* Body hashlock argument must witness the fact digest: a
                     Variable is fine; a String_literal must equal digest_hex.
                     A mismatched literal is a final located refusal so the
                     fact digest cannot be laundered into an unwitnessed rule. *)
                  let body_witness_ok =
                    match term_id digest_arg with
                    | Some (Tid_var _) -> Ok ()
                    | Some (Tid_string body_hex)
                      when String.equal body_hex digest_hex ->
                        Ok ()
                    | Some (Tid_string _) ->
                        Error
                          (refused ~code:"CLOG-E2782" ~span:digest_arg.span
                             "FC06 claim port: hashlock body literal must \
                              equal the singleton hashlock fact digest")
                    | _ ->
                        Error
                          (refused ~code:"CLOG-E2782" ~span:digest_arg.span
                             "FC06 claim port: hashlock body argument must be \
                              a variable or the fact digest string literal")
                  in
                  match body_witness_ok with
                  | Error outcome -> Some outcome
                  | Ok () -> (
                      let invalid_fact () =
                        refused ~code:"CLOG-E2780" ~span:digest_span
                          (Printf.sprintf
                             "FC06 claim port: the hashlock fact must be a \
                              sha256 digest of 64 hex characters (32 bytes), \
                              found %S"
                             (String.escaped digest_hex))
                      in
                      if String.length digest_hex <> 64 then
                        Some (invalid_fact ())
                      else
                        match Dsl.decode_hex digest_hex with
                        | Some digest when Bytes.length digest = 32 ->
                            compile_fc06_claim_fragment_exact ?requested_optimization ?output_file ?optimization
                              ~filename ~source rule
                              ~hash_goal ~sig_goal ~buyer ~digest
                        | _ -> Some (invalid_fact ())))
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

(** FC06 refund — after the deadline + seller signed, typed Horn. *)
let try_fc06_refund_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (checked : Checked.program) =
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
                  source = cmp_source;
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
                      compile_fc06_refund_fragment_exact ?requested_optimization ?output_file ?optimization
                        ~filename ~source rule
                        ~sig_goal ~lower_goal ~signer:seller ~deadline
                        ~cmp_operator_span:cmp_source.operator.span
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
let try_fc05_cancel_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (checked : Checked.program) =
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
                  compile_fc05_cancel_fragment_exact ?requested_optimization ?output_file ?optimization
                    ~filename ~source rule ~sig_goal ~cust
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_custodian_cancel_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (checked : Checked.program) =
  (* Retained fallback positive admits only [cancel]. Shipped [fc05_cancel]
     uses [try_fc05_cancel_exact] (custodian then tx_signatory body order). *)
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
                  compile_custodian_cancel_fragment_exact ?requested_optimization ?output_file ?optimization
                    ~filename ~source rule ~sig_goal ~cust
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_signer_validity_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (checked : Checked.program) =
  match rules checked with
  | [ rule ]
    when (not (is_tx_relation (head_name rule)))
         && (match find_declaration checked (head_name rule) with
             | Some head_d ->
                 residual_program_ok checked rule
                   ~declaration_sigs:
                     [
                       tx_signatory_sig; tx_validity_lower_sig;
                       decl_sig_of head_d;
                     ]
                   ~fact_predicates:[]
                   ~body_slots:
                     [
                       Atom_slot { predicate = "tx_signatory"; arity = 1 };
                       Atom_slot { predicate = "tx_validity_lower"; arity = 1 };
                       Comparison_ge_slot;
                     ]
                   ~required_head:(head_name rule)
             | None -> false) -> (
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
                  source = cmp_source;
                  _;
                } )
            when same_term head_lower lower_key
                 && same_term lower_key lower_left -> (
              match key_bytes sig_key, int_literal lower_right with
              | Some signer, Some bound -> (
                  match int_of_z_finite bound with
                  | Some deadline ->
                      compile_signer_validity_fragment_exact ?requested_optimization ?output_file ?optimization
                        ~filename ~source rule ~sig_goal ~lower_goal ~signer
                        ~deadline
                        ~cmp_operator_span:cmp_source.operator.span
                  | None ->
                      Some
                        (refused_int_out_of_range ~span:cmp_goal.span
                           ~label:"FC01 claim deadline" bound))
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let bound_hex_pkh_goals ~fact_pred (rule : Checked.rule) =
  match rule.body with
  | fact_goal :: sig_goal :: rest
    when String.equal fact_goal.atom.predicate fact_pred
         && String.equal sig_goal.atom.predicate "tx_signatory" -> (
      match sole_arg fact_goal.atom, sole_arg sig_goal.atom with
      | Some fact_key, Some sig_key
        when same_term fact_key sig_key && is_var_term fact_key ->
          Some (fact_goal, sig_goal, fact_key, rest)
      | _ -> None)
  | _ -> None

let try_signer_only_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (checked : Checked.program) =
  match rules checked with
  | [ rule ]
    when (not (is_tx_relation (head_name rule)))
         && (match find_declaration checked (head_name rule) with
             | Some head_d ->
                 residual_program_ok checked rule
                   ~declaration_sigs:[ tx_signatory_sig; decl_sig_of head_d ]
                   ~fact_predicates:[]
                   ~body_slots:
                     [ Atom_slot { predicate = "tx_signatory"; arity = 1 } ]
                   ~required_head:(head_name rule)
             | None -> false) -> (
      match sole_arg rule.head, rule.body with
      | Some head_key, [ sig_goal ] -> (
          match sole_arg sig_goal.atom with
          | Some sig_key when same_term head_key sig_key -> (
              match key_bytes sig_key with
              | Some signer ->
                  compile_signer_only_fragment_exact ?requested_optimization ?output_file ?optimization
                    ~filename ~source rule ~sig_goal ~signer
              | None -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_mints_exactly_one_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (checked : Checked.program) =
  (* User head [go :- mints_exactly_one] (or any non-enrolled 0-arity name).
     No [fc04_*] / [oneshot] / [authority_spent] catalog is required. A
     spending conjunction that also names mint stays unmatched: this port
     demands an exact mint-only body, so it cannot emit a spending residual
     that ignores mint. *)
  match rules checked with
  | [ rule ]
    when (not (is_enrolled_primitive (head_name rule)))
         && (match
               ( find_declaration checked (head_name rule),
                 find_declaration checked "mints_exactly_one" )
             with
             | Some head_d, Some mint_d
               when nullary_semidet head_d && nullary_semidet mint_d ->
                 residual_program_ok checked rule
                   ~declaration_sigs:
                     [ mints_exactly_one_sig; decl_sig_of head_d ]
                   ~fact_predicates:[]
                   ~body_slots:
                     [ Atom_slot { predicate = "mints_exactly_one"; arity = 0 } ]
                   ~required_head:(head_name rule)
             | _ -> false) -> (
      match rule.head.arguments, rule.body with
      | [], [ mint_goal ]
        when String.equal mint_goal.atom.predicate "mints_exactly_one"
             && mint_goal.atom.arguments = [] ->
          compile_mints_exactly_one_fragment_exact ?requested_optimization ?output_file ?optimization
            ~filename ~source rule ~mint_goal
      | _ -> None)
  | _ -> None

let is_user_always_accept_head name =
  (not (is_tx_relation name))
  && (not (String.equal name "mints_exactly_one"))
  && not (is_purpose_predicate name)

let user_head_inventory_ok checked ~declaration_sigs ~fact_predicates ~rule_count
    ~query_count =
  let expected_decl_names =
    List.map (fun (d : decl_sig) -> d.name) declaration_sigs
  in
  let _, fact_count, actual_rules, actual_queries =
    statement_form_counts checked
  in
  actual_queries = query_count
  && actual_rules = rule_count
  && List.length (rules checked) = rule_count
  && exact_declaration_signatures checked declaration_sigs
  && exact_name_set (declaration_names checked) expected_decl_names
  && exact_multiset (fact_predicate_multiset checked) fact_predicates
  && fact_count = List.length fact_predicates
  && no_positive_recursion checked

(** GEN-7: [pred go() is semidet. go.] / [:- go.] / [go :- always_accept]
    compile as Spending always-accept. Extra unexplained Horn stays
    unmatched, so it fail-closes at the typed-port boundary. *)
let try_user_head_always_accept_exact ?requested_optimization ?output_file ?optimization ~filename
    ~source (checked : Checked.program) =
  let queries =
    List.filter_map
      (function
        | { Checked.form = Checked.Query query; _ } -> Some query | _ -> None)
      checked
  in
  let emit ~head ~head_span ~error_span =
    compile_user_head_always_accept_fragment_exact ?requested_optimization ?output_file ?optimization
      ~filename ~source ~head ~head_span ~error_span ()
  in
  match rules checked, queries with
  | [], [] -> (
      match
        List.filter_map
          (function
            | { Checked.form = Checked.Fact atom; _ } -> Some atom | _ -> None)
          checked
      with
      | [ atom ]
        when atom.arguments = []
             && is_user_always_accept_head atom.predicate
             &&
             match find_declaration checked atom.predicate with
             | Some head_d when nullary_semidet head_d ->
                 user_head_inventory_ok checked
                   ~declaration_sigs:[ decl_sig_of head_d ]
                   ~fact_predicates:[ atom.predicate ] ~rule_count:0
                   ~query_count:0
             | _ -> false ->
          emit ~head:atom.predicate ~head_span:atom.span ~error_span:atom.span
      | _ -> None)
  | [], [ query ] -> (
      match query.goals with
      | [ goal ]
        when (not goal.negated)
             && Option.is_none goal.aggregate
             && Option.is_none goal.comparison
             && goal.atom.arguments = []
             && is_user_always_accept_head goal.atom.predicate
             &&
             match find_declaration checked goal.atom.predicate with
             | Some head_d when nullary_semidet head_d ->
                 user_head_inventory_ok checked
                   ~declaration_sigs:[ decl_sig_of head_d ]
                   ~fact_predicates:[] ~rule_count:0 ~query_count:1
             | _ -> false ->
          emit ~head:goal.atom.predicate ~head_span:goal.atom.span
            ~error_span:query.span
      | _ -> None)
  | [ rule ], []
    when is_user_always_accept_head (head_name rule)
         && rule.head.arguments = []
         && (not (is_enrolled_primitive (head_name rule))) -> (
      match rule.body with
      | [ accept_goal ]
        when (not accept_goal.negated)
             && Option.is_none accept_goal.aggregate
             && Option.is_none accept_goal.comparison
             && is_always_accept_name accept_goal.atom.predicate
             && accept_goal.atom.arguments = [] -> (
          match
            ( find_declaration checked (head_name rule),
              find_declaration checked accept_goal.atom.predicate )
          with
          | Some head_d, Some accept_d
            when nullary_semidet head_d && nullary_semidet accept_d
                 && residual_program_ok checked rule
                      ~declaration_sigs:
                        [ always_accept_sig accept_d.name; decl_sig_of head_d ]
                      ~fact_predicates:[]
                      ~body_slots:
                        [ Atom_slot { predicate = accept_d.name; arity = 0 } ]
                      ~required_head:(head_name rule) ->
              emit ~head:(head_name rule) ~head_span:rule.head.span
                ~error_span:rule.head.span
          | _ -> None)
      | _ -> None)
  | _ -> None

let purpose_facts (checked : Checked.program) =
  List.filter_map
    (function
      | { Checked.form = Checked.Fact atom; _ }
        when is_purpose_predicate atom.predicate ->
          Some atom
      | _ -> None)
    checked

let catalog_purpose_name name =
  let lower = String.lowercase_ascii name in
  String.length lower >= 3
  && String.sub lower 0 2 = "fc"
  &&
  let rec digits i =
    i = String.length lower
    || ((lower.[i] >= '0' && lower.[i] <= '9') && digits (i + 1))
  in
  digits 2

let purpose_unstated ~span detail =
  refused ~code:"CLOG-E2783" ~span
    (Printf.sprintf
       "purpose unstated: a Cardano script purpose must be a purpose atom \
        (spending, minting, rewarding, certifying, voting, proposing); %s"
       detail)

let cardano_purpose_of_term (term : Checked.term) =
  match term.source with
  | Syntax.Atom name ->
      if catalog_purpose_name name then
        Error
          (purpose_unstated ~span:term.span
             (Printf.sprintf "catalog name `%s` is forbidden" name))
      else (
        match Cabol_kernel.Script_context.purpose_of_string name with
        | Some purpose -> Ok purpose
        | None ->
            Error
              (purpose_unstated ~span:term.span
                 (Printf.sprintf "`%s` is not a Cardano script purpose" name)))
  | Syntax.String_literal value ->
      Error
        (purpose_unstated ~span:term.span
           (Printf.sprintf
              "quoted catalog names such as %S are forbidden" value))
  | Syntax.Integer_literal n ->
      Error
        (purpose_unstated ~span:term.span
           (Printf.sprintf "integer %s is not a Cardano script purpose"
              (Z.to_string n)))
  | Syntax.Variable name ->
      Error
        (purpose_unstated ~span:term.span
           (Printf.sprintf "variable `%s` does not state a script purpose" name))
  | Syntax.Compound _ ->
      Error
        (purpose_unstated ~span:term.span
           "a compound term does not state a Cardano script purpose")

let purpose_decl_sigs checked purpose_pred head_sigs =
  match find_declaration checked purpose_pred with
  | Some declaration -> decl_sig_of declaration :: head_sigs
  | None -> head_sigs

(** GEN-10: [purpose(certifying).] / [script_purpose(proposing).] plus a
    nullary user head compile as purpose-gated always-accept. Catalog
    spellings [purpose("fc00")] / [purpose(fc00)] fail closed here rather
    than silently Spending. Extra unexplained Horn is owned and refused. *)
let try_user_head_purpose_always_accept_exact ?requested_optimization ?output_file ?optimization
    ~filename ~source (checked : Checked.program) =
  match purpose_facts checked with
  | [] -> None
  | purpose_atom :: extra_purpose -> (
      let refuse_owned span message =
        Some (refused ~code:"CLOG-E2783" ~span message)
      in
      let emit ~head ~head_span ~error_span purpose =
        compile_user_head_always_accept_fragment_exact ?requested_optimization ?output_file
          ?optimization ~purpose ~filename ~source ~head ~head_span ~error_span
          ()
      in
      let resolve_purpose () =
        if extra_purpose <> [] then
          Error
            (purpose_unstated ~span:purpose_atom.span
               "the script purpose is stated more than once")
        else
          match purpose_atom.arguments with
          | [ term ] -> cardano_purpose_of_term term
          | _ ->
              Error
                (purpose_unstated ~span:purpose_atom.span
                   "the purpose fact must carry one Cardano purpose atom")
      in
      let queries =
        List.filter_map
          (function
            | { Checked.form = Checked.Query query; _ } -> Some query
            | _ -> None)
          checked
      in
      match rules checked, queries with
      | [], [] -> (
          match
            List.filter_map
              (function
                | { Checked.form = Checked.Fact atom; _ }
                  when not (is_purpose_predicate atom.predicate) ->
                    Some atom
                | _ -> None)
              checked
          with
          | [ atom ]
            when atom.arguments = []
                 && is_user_always_accept_head atom.predicate
                 &&
                 match find_declaration checked atom.predicate with
                 | Some head_d when nullary_semidet head_d ->
                     user_head_inventory_ok checked
                       ~declaration_sigs:
                         (purpose_decl_sigs checked purpose_atom.predicate
                            [ decl_sig_of head_d ])
                       ~fact_predicates:
                         [ purpose_atom.predicate; atom.predicate ]
                       ~rule_count:0 ~query_count:0
                 | _ -> false -> (
              match resolve_purpose () with
              | Error outcome -> Some outcome
              | Ok purpose ->
                  emit ~head:atom.predicate ~head_span:atom.span
                    ~error_span:atom.span purpose)
          | _ ->
              refuse_owned purpose_atom.span
                "purpose unstated: extra unexplained Horn accompanies the \
                 purpose fact; a purpose-gated accept is a nullary user head \
                 plus one Cardano purpose atom")
      | [], [ query ] -> (
          match query.goals with
          | [ goal ]
            when (not goal.negated)
                 && Option.is_none goal.aggregate
                 && Option.is_none goal.comparison
                 && goal.atom.arguments = []
                 && is_user_always_accept_head goal.atom.predicate
                 &&
                 match find_declaration checked goal.atom.predicate with
                 | Some head_d when nullary_semidet head_d ->
                     user_head_inventory_ok checked
                       ~declaration_sigs:
                         (purpose_decl_sigs checked purpose_atom.predicate
                            [ decl_sig_of head_d ])
                       ~fact_predicates:[ purpose_atom.predicate ]
                       ~rule_count:0 ~query_count:1
                 | _ -> false -> (
              match resolve_purpose () with
              | Error outcome -> Some outcome
              | Ok purpose ->
                  emit ~head:goal.atom.predicate ~head_span:goal.atom.span
                    ~error_span:query.span purpose)
          | _ ->
              refuse_owned purpose_atom.span
                "purpose unstated: extra unexplained Horn accompanies the \
                 purpose fact; a purpose-gated accept is a nullary user head \
                 plus one Cardano purpose atom")
      | [ rule ], []
        when is_user_always_accept_head (head_name rule)
             && rule.head.arguments = []
             && not (is_enrolled_primitive (head_name rule)) -> (
          match rule.body with
          | [ accept_goal ]
            when (not accept_goal.negated)
                 && Option.is_none accept_goal.aggregate
                 && Option.is_none accept_goal.comparison
                 && is_always_accept_name accept_goal.atom.predicate
                 && accept_goal.atom.arguments = [] -> (
              match
                ( find_declaration checked (head_name rule),
                  find_declaration checked accept_goal.atom.predicate )
              with
              | Some head_d, Some accept_d
                when nullary_semidet head_d && nullary_semidet accept_d
                     && residual_program_ok checked rule
                          ~declaration_sigs:
                            (purpose_decl_sigs checked purpose_atom.predicate
                               [
                                 always_accept_sig accept_d.name;
                                 decl_sig_of head_d;
                               ])
                          ~fact_predicates:[ purpose_atom.predicate ]
                          ~body_slots:
                            [
                              Atom_slot
                                { predicate = accept_d.name; arity = 0 };
                            ]
                          ~required_head:(head_name rule) -> (
                  match resolve_purpose () with
                  | Error outcome -> Some outcome
                  | Ok purpose ->
                      emit ~head:(head_name rule) ~head_span:rule.head.span
                        ~error_span:rule.head.span purpose)
              | _ ->
                  refuse_owned purpose_atom.span
                    "purpose unstated: extra unexplained Horn accompanies \
                     the purpose fact")
          | _ ->
              refuse_owned purpose_atom.span
                "purpose unstated: extra unexplained Horn accompanies the \
                 purpose fact")
      | _ ->
          refuse_owned purpose_atom.span
            "purpose unstated: extra unexplained Horn accompanies the \
             purpose fact")

let compile_signer_message_fragment_exact ?requested_optimization ?output_file ?optimization ~filename
    ~source (rule : Checked.rule) ~(sig_goal : Checked.goal)
    ~(msg_goal : Checked.goal) ~signer ~message =
  let site = fragment_site ~input_file:filename in
  let head_param = head_name rule in
  let head_pred_span = rule.head.source.predicate.span in
  let sig_pred_span = sig_goal.atom.source.predicate.span in
  let msg_pred_span = msg_goal.atom.source.predicate.span in
  match Fragment.make_scope "cardalog-family-signer-message" with
  | Error e ->
      Some
        (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
           (Printf.sprintf "signer-message scope: %s: %s" (Fragment.error_code e)
              (Fragment.error_message e)))
  | Ok scope -> (
      match
        Fragment.with_decoded_context ~d2_checks:false ~purpose:Fragment.Guard_spending ~scope
          ~context_var:"tx_signatory"
          ~decoder_use_site:(site "tx_signatory_context" sig_pred_span)
          ~stable_projection_site:
            (Some (site "redeemer_message_projection" msg_pred_span))
          ~reject:(head_param ^ ": malformed ScriptContext")
          ~body:(fun context ->
            match
              Fragment.unit_success ~scope
                ~site:(site head_param head_pred_span)
            with
            | Error e -> Error e
            | Ok finish -> (
                match
                  Fragment.redeemer_message_is ~scope ~context_var:"tx_signatory"
                    ~message:(Bytes.of_string message)
                    ~site:(site "redeemer_message" msg_pred_span)
                    ~reject:(head_param ^ ": redeemer message does not match")
                    ~success:finish
                with
                | Error e -> Error e
                | Ok after_msg ->
                    Enrolled.signer_present_in_context ~d2_checks:false
                      ~bounds:Enrolled.bounds ~context
                      ~pkh:(Bytes.of_string signer)
                      ~site:(site "tx_signatory" sig_pred_span)
                      ~reject:(head_param ^ ": required signer missing")
                      ~success:after_msg ()))
      with
      | Error e ->
          Some
            (refused ~code:"CLOG-SURFACE" ~span:rule.head.span
               (Printf.sprintf "signer-message fragment: %s: %s"
                  (Fragment.error_code e) (Fragment.error_message e)))
      | Ok fragment ->
          let body =
            live_identity_body ~filename ~head_param ~head_span:head_pred_span
              ~context_var:"tx_signatory" ~context_span:sig_pred_span
              ~middles:[ ("redeemer_message", msg_pred_span) ]
              fragment
          in
          Some
            (compile_family_fragment_exact ?requested_optimization ?output_file ?optimization ~filename
               ~source ~seed:"cardalog-family-signer-message-v1"
               ~program_name:("CardaLog-family-" ^ head_param)
               ~params:[ head_param ] ~body ~error_span:rule.head.span fragment))

let try_bound_hex_pkh_policy ?requested_optimization ?output_file ?optimization ~filename ~source
    (checked : Checked.program) =
  match unary_hex_pkh_facts checked, rules checked with
  | [ (fact_pred, signer) ], [ rule ] ->
      let head = head_name rule in
      if is_tx_relation head then None
      else
        (match
           ( find_declaration checked head,
             find_declaration checked fact_pred,
             bound_hex_pkh_goals ~fact_pred rule )
         with
         | Some head_d, Some fact_d, Some (_fact_goal, sig_goal, fact_key, rest)
           when unary_pkh_in_decl fact_d ->
             let admit sigs slots k =
               residual_program_ok checked rule ~declaration_sigs:sigs
                 ~fact_predicates:[ fact_pred ] ~body_slots:slots
                 ~required_head:head
               && k ()
             in
             let fact_sig_slots =
               [
                 Atom_slot { predicate = fact_pred; arity = 1 };
                 Atom_slot { predicate = "tx_signatory"; arity = 1 };
               ]
             in
             (match rest with
              | [] ->
                  if
                    admit
                      [ decl_sig_of fact_d; tx_signatory_sig; decl_sig_of head_d ]
                      fact_sig_slots
                      (fun () ->
                        match sole_arg rule.head with
                        | Some head_key when same_term head_key fact_key -> true
                        | _ -> false)
                  then
                    compile_signer_only_fragment_exact ?requested_optimization ?output_file ?optimization
                      ~filename ~source rule ~sig_goal ~signer
                  else None
              | [ lower_goal; cmp_goal ] -> (
                  match sole_arg rule.head, sole_arg lower_goal.atom,
                        cmp_goal.comparison
                  with
                  | ( Some head_lower,
                      Some lower_key,
                      Some
                        {
                          left = lower_left;
                          operator = Syntax.Greater_equal;
                          right = lower_right;
                          source = cmp_source;
                          _;
                        } )
                    when admit
                           [
                             decl_sig_of fact_d; tx_signatory_sig;
                             tx_validity_lower_sig; decl_sig_of head_d;
                           ]
                           (fact_sig_slots
                           @ [
                               Atom_slot
                                 { predicate = "tx_validity_lower"; arity = 1 };
                               Comparison_ge_slot;
                             ])
                           (fun () ->
                             same_term head_lower lower_key
                             && same_term lower_key lower_left) -> (
                      match int_literal lower_right with
                      | Some bound -> (
                          match int_of_z_finite bound with
                          | Some deadline ->
                              compile_signer_validity_fragment_exact ?requested_optimization
                                ?output_file ?optimization ~filename ~source
                                rule ~sig_goal ~lower_goal ~signer ~deadline
                                ~cmp_operator_span:cmp_source.operator.span
                          | None ->
                              Some
                                (refused_int_out_of_range ~span:cmp_goal.span
                                   ~label:"validity deadline" bound))
                      | None -> None)
                  | _ -> None)
              | [ msg_goal ] -> (
                  match
                    ( find_declaration checked "tx_redeemer_message",
                      sole_arg rule.head,
                      sole_arg msg_goal.atom )
                  with
                  | Some msg_d, Some head_key, Some msg_term
                    when String.equal msg_goal.atom.predicate
                           "tx_redeemer_message"
                         && same_term head_key fact_key
                         && admit
                              [
                                decl_sig_of fact_d; tx_signatory_sig;
                                decl_sig_of msg_d; decl_sig_of head_d;
                              ]
                              (fact_sig_slots
                              @ [
                                  Atom_slot
                                    {
                                      predicate = "tx_redeemer_message";
                                      arity = 1;
                                    };
                                ])
                              (fun () -> true) -> (
                      match string_literal_term msg_term with
                      | Some message ->
                          compile_signer_message_fragment_exact ?requested_optimization ?output_file
                            ?optimization ~filename ~source rule ~sig_goal
                            ~msg_goal ~signer ~message
                      | None -> None)
                  | _ -> None)
              | _ -> None)
         | _ -> None)
  | _ -> None

let try_paid_sum_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (checked : Checked.program) =
  (* Named [shared_paid_to] remains a fallback of this same slot graph.
     Any non-tx_* unary integer head with [sum(tx_output(Payee, Amount),
     Amount, Paid), Paid >= N] must compile. Payee may be a teaching atom
     or a decoded 56-hex literal. *)
  match rules checked with
  | [ rule ]
    when (not (is_tx_relation (head_name rule)))
         && (match find_declaration checked (head_name rule) with
             | Some head_d when unary_int_out_semidet head_d ->
                 residual_program_ok checked rule
                   ~declaration_sigs:[ tx_output_sig; decl_sig_of head_d ]
                   ~fact_predicates:[]
                   ~body_slots:
                     [ Sum_slot { relation = "tx_output" }; Comparison_ge_slot ]
                   ~required_head:(head_name rule)
             | _ -> false) -> (
      match sole_arg rule.head, rule.body with
      | Some head_paid, [ sum_goal; cmp_goal ] -> (
          match
            ( sum_goal.aggregate,
              nth_arg sum_goal.atom 0,
              nth_arg sum_goal.atom 1,
              cmp_goal.comparison )
          with
          | ( Some (Checked.Sum { value; result; span = sum_span; _ }),
              Some payee,
              Some amount_arg,
              Some
                {
                  left = paid_left;
                  operator = Syntax.Greater_equal;
                  right = paid_right;
                  source = cmp_source;
                  _;
                } )
            when same_term amount_arg value
                 && same_term result paid_left
                 && same_term result head_paid -> (
              match key_bytes payee, int_literal paid_right with
              | Some payee_name, Some amount -> (
                  match int_of_z_finite amount with
                  | Some paid ->
                      compile_paid_sum_fragment_exact ?requested_optimization ?output_file ?optimization
                        ~filename ~source rule ~sum_goal ~payee:payee_name
                        ~minimum:paid ~sum_span
                        ~cmp_operator_span:cmp_source.operator.span
                  | None ->
                      Some
                        (refused_int_out_of_range ~span:cmp_goal.span
                           ~label:(head_name rule ^ " minimum") amount))
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_signer_paid_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (checked : Checked.program) =
  (* Signer+paid without validity. Weaker than [try_fc05_claim_exact];
     [residual_program_ok] exact-body checks keep this port from stealing a
     paid+validity program. Extra paid must evaluate the threshold, never
     lower as signer-only. *)
  match unary_pkh_facts checked, rules checked with
  | [ (fact_pred, signer_fact) ], [ rule ]
    when (not (is_tx_relation (head_name rule)))
         && (match
               ( find_declaration checked (head_name rule),
                 find_declaration checked fact_pred )
             with
             | Some head_d, Some fact_d when unary_int_out_semidet head_d ->
                 residual_program_ok checked rule
                   ~declaration_sigs:
                     [
                       decl_sig_of fact_d;
                       tx_signatory_sig;
                       tx_output_sig;
                       decl_sig_of head_d;
                     ]
                   ~fact_predicates:[ fact_pred ]
                   ~body_slots:
                     [
                       Atom_slot { predicate = fact_pred; arity = 1 };
                       Atom_slot { predicate = "tx_signatory"; arity = 1 };
                       Sum_slot { relation = "tx_output" };
                       Comparison_ge_slot;
                     ]
                   ~required_head:(head_name rule)
             | _ -> false) -> (
      match sole_arg rule.head, rule.body with
      | Some head_paid, [ fact_goal; sig_goal; sum_goal; paid_cmp ] -> (
          match
            ( sole_arg fact_goal.atom,
              sole_arg sig_goal.atom,
              sum_goal.aggregate,
              nth_arg sum_goal.atom 0,
              nth_arg sum_goal.atom 1,
              paid_cmp.comparison )
          with
          | ( Some fact_key,
              Some sig_key,
              Some (Checked.Sum { value; result; span = sum_span; _ }),
              Some out_payee,
              Some out_amount,
              Some
                {
                  left = paid_left;
                  operator = Syntax.Greater_equal;
                  right = paid_right;
                  source = paid_cmp_source;
                  _;
                } )
            when same_term fact_key sig_key
                 && same_term fact_key out_payee
                 && same_term out_amount value
                 && same_term result paid_left
                 && same_term result head_paid -> (
              match
                ( resolve_key ~fact_pred checked fact_key,
                  int_literal paid_right )
              with
              | Some payee, Some paid_amt
                when String.equal payee signer_fact -> (
                  match int_of_z_finite paid_amt with
                  | Some paid ->
                      compile_signer_paid_fragment_exact ?requested_optimization ?output_file
                        ?optimization ~filename ~source rule ~sig_goal ~sum_goal
                        ~payee ~minimum:paid ~sum_span
                        ~paid_cmp_operator_span:paid_cmp_source.operator.span
                  | None ->
                      Some
                        (refused_int_out_of_range ~span:paid_cmp.span
                           ~label:(head_name rule ^ " paid minimum") paid_amt))
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_validity_only_exact ?requested_optimization ?output_file ?optimization ~filename ~source
    (checked : Checked.program) =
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
                  source = cmp_source;
                  _;
                } )
            when same_term lower_key lower_left -> (
              match int_literal lower_right with
              | Some bound -> (
                  match int_of_z_finite bound with
                  | Some deadline ->
                      compile_validity_only_fragment_exact ?requested_optimization ?output_file ?optimization
                        ~filename ~source rule ~lower_goal ~deadline
                        ~cmp_operator_span:cmp_source.operator.span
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

(** Compatibility wrappers retain every previously inferred public type.
    The exact installed profile uses the suffixed private implementations. *)
let family_fragment_config ~seed =
  family_fragment_config_exact ~seed
    ~optimization:Cabol_common.Optimization_level.default

let compile_family_fragment ~filename ~source ~seed ~program_name ~params ~body
    ~error_span fragment =
  compile_family_fragment_exact ~filename ~source ~seed ~program_name ~params
    ~body ~error_span fragment

let compile_fc05_cancel_fragment ~filename ~source rule ~sig_goal ~cust =
  compile_fc05_cancel_fragment_exact ~filename ~source rule ~sig_goal ~cust

let compile_signer_count_fragment ~filename ~source ~present_rule
    ~threshold_rule ~auth_goal ~sig_goal ~count_span ~cmp_span ~authorized
    ~threshold =
  compile_signer_count_fragment_exact ~filename ~source ~present_rule
    ~threshold_rule ~auth_goal ~sig_goal ~count_span ~cmp_span ~authorized
    ~threshold ()

let compile_custodian_cancel_fragment ~filename ~source rule ~sig_goal ~cust =
  compile_custodian_cancel_fragment_exact ~filename ~source rule ~sig_goal ~cust

let compile_signer_only_fragment ~filename ~source rule ~sig_goal ~signer =
  compile_signer_only_fragment_exact ~filename ~source rule ~sig_goal ~signer

let compile_validity_only_fragment ~filename ~source rule ~lower_goal ~deadline
    ~cmp_operator_span =
  compile_validity_only_fragment_exact ~filename ~source rule ~lower_goal
    ~deadline ~cmp_operator_span

let compile_signer_and_validity_fragment ~filename ~source ~seed ~program_name
    ~head_param ~rule ~sig_goal ~lower_goal ~signer ~deadline
    ~cmp_operator_span ~reject_signer ~reject_validity ~scope_name =
  compile_signer_and_validity_fragment_exact ~filename ~source ~seed
    ~program_name ~head_param ~rule ~sig_goal ~lower_goal ~signer ~deadline
    ~cmp_operator_span ~reject_signer ~reject_validity ~scope_name ()

let compile_signer_validity_fragment ~filename ~source rule ~sig_goal
    ~lower_goal ~signer ~deadline ~cmp_operator_span =
  compile_signer_validity_fragment_exact ~filename ~source rule ~sig_goal
    ~lower_goal ~signer ~deadline ~cmp_operator_span

let compile_fc06_refund_fragment ~filename ~source rule ~sig_goal ~lower_goal
    ~signer ~deadline ~cmp_operator_span =
  compile_fc06_refund_fragment_exact ~filename ~source rule ~sig_goal
    ~lower_goal ~signer ~deadline ~cmp_operator_span

let compile_paid_sum_fragment ~filename ~source rule ~sum_goal ~payee ~minimum
    ~sum_span ~cmp_operator_span =
  compile_paid_sum_fragment_exact ~filename ~source rule ~sum_goal ~payee
    ~minimum ~sum_span ~cmp_operator_span

let compile_fc05_claim_fragment ~filename ~source rule ~sig_goal ~sum_goal
    ~lower_goal ~beneficiary ~minimum ~deadline ~sum_span
    ~paid_cmp_operator_span ~validity_cmp_operator_span =
  compile_fc05_claim_fragment_exact ~filename ~source rule ~sig_goal ~sum_goal
    ~lower_goal ~beneficiary ~minimum ~deadline ~sum_span
    ~paid_cmp_operator_span ~validity_cmp_operator_span

let compile_fc06_claim_fragment ~filename ~source rule ~hash_goal ~sig_goal
    ~buyer ~digest =
  compile_fc06_claim_fragment_exact ~filename ~source rule ~hash_goal ~sig_goal
    ~buyer ~digest

let try_signer_count_with ?requested_optimization ~filename ~source checked =
  try_signer_count_exact ?requested_optimization ~filename ~source checked

let try_signer_count ~filename ~source __p1 =
  try_signer_count_with ~filename ~source __p1

let try_fc05_claim_with ?requested_optimization ~filename ~source checked =
  try_fc05_claim_exact ?requested_optimization ~filename ~source checked

let try_fc05_claim ~filename ~source __p1 =
  try_fc05_claim_with ~filename ~source __p1

let try_sha256_signer_with ?requested_optimization ~filename ~source checked =
  try_sha256_signer_exact ?requested_optimization ~filename ~source checked

let try_sha256_signer ~filename ~source __p1 =
  try_sha256_signer_with ~filename ~source __p1

let try_fc06_claim_with ?requested_optimization ~filename ~source checked =
  try_fc06_claim_exact ?requested_optimization ~filename ~source checked

let try_fc06_claim ~filename ~source __p1 =
  try_fc06_claim_with ~filename ~source __p1

let try_fc06_refund_with ?requested_optimization ~filename ~source checked =
  try_fc06_refund_exact ?requested_optimization ~filename ~source checked

let try_fc06_refund ~filename ~source __p1 =
  try_fc06_refund_with ~filename ~source __p1

let try_fc05_cancel_with ?requested_optimization ~filename ~source checked =
  try_fc05_cancel_exact ?requested_optimization ~filename ~source checked

let try_fc05_cancel ~filename ~source __p1 =
  try_fc05_cancel_with ~filename ~source __p1

let try_custodian_cancel_with ?requested_optimization ~filename ~source checked =
  try_custodian_cancel_exact ?requested_optimization ~filename ~source checked

let try_custodian_cancel ~filename ~source __p1 =
  try_custodian_cancel_with ~filename ~source __p1

let try_signer_validity_with ?requested_optimization ~filename ~source checked =
  try_signer_validity_exact ?requested_optimization ~filename ~source checked

let try_signer_validity ~filename ~source __p1 =
  try_signer_validity_with ~filename ~source __p1

let try_signer_only_with ?requested_optimization ~filename ~source checked =
  try_signer_only_exact ?requested_optimization ~filename ~source checked

let try_signer_only ~filename ~source __p1 =
  try_signer_only_with ~filename ~source __p1

let try_paid_sum_with ?requested_optimization ~filename ~source checked =
  try_paid_sum_exact ?requested_optimization ~filename ~source checked

let try_paid_sum ~filename ~source __p1 =
  try_paid_sum_with ~filename ~source __p1

let try_signer_paid_with ?requested_optimization ~filename ~source checked =
  try_signer_paid_exact ?requested_optimization ~filename ~source checked

let try_signer_paid ~filename ~source __p1 =
  try_signer_paid_with ~filename ~source __p1

let try_validity_only_with ?requested_optimization ~filename ~source checked =
  try_validity_only_exact ?requested_optimization ~filename ~source checked

let try_validity_only ~filename ~source __p1 =
  try_validity_only_with ~filename ~source __p1

let compile_signer_paid_fragment ~filename ~source rule ~sig_goal ~sum_goal
    ~payee ~minimum ~sum_span ~paid_cmp_operator_span =
  compile_signer_paid_fragment_exact ~filename ~source rule ~sig_goal ~sum_goal
    ~payee ~minimum ~sum_span ~paid_cmp_operator_span

(** GEN-4/GEN-5: unfold a finite acyclic DAG of non-recursive user helpers.

    Each helper whose head is a plain atom in another rule is spliced into
    every remaining caller, then dropped. Repeat until one query remains.
    The step count is bounded by the original rule count; a cycle, a
    self-call after splice, an aggregate use, leftover helper facts, or a
    helper nobody calls makes no progress and fail-closes. *)
let env_find name env =
  let rec loop = function
    | [] -> None
    | (n, term) :: rest ->
        if String.equal n name then Some term else loop rest
  in
  loop env

(* DEF-K-01 (defect packet 2026-09-27): the helper-DAG inliner used to splice
   helper bodies without alpha-renaming. Two calls of one helper then shared
   the same body-local (existential) names, a caller variable colliding with a
   helper local was captured, and substitution skipped Compound arguments so
   head variables nested inside compounds survived free. Splices now freshen
   every helper-local, per splice, to a name containing '#' — a character the
   CardaLog lexer never produces in an identifier, so a freshened local can
   never collide with a caller variable or with another splice's local — and
   substitution recurses into compound arguments. Head parameters are still
   substituted with the caller's argument terms ([env]). *)

let syntax_term_vars acc (term : Syntax.term) =
  let rec walk acc = function
    | Syntax.Variable name -> name :: acc
    | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _ -> acc
    | Syntax.Compound { arguments; _ } ->
        List.fold_left
          (fun acc (arg : Syntax.term Syntax.located) -> walk acc arg.node)
          acc arguments
  in
  walk acc term

let checked_term_vars acc (term : Checked.term) =
  syntax_term_vars acc term.source

let aggregate_terms = function
  | None -> []
  | Some (Checked.Count c) -> [ c.result ]
  | Some (Checked.Sum s) -> [ s.value; s.result ]

let comparison_terms = function
  | None -> []
  | Some (c : Checked.comparison) -> [ c.left; c.right ]

let goal_terms (goal : Checked.goal) =
  goal.atom.arguments
  @ aggregate_terms goal.aggregate
  @ comparison_terms goal.comparison

let rule_vars (rule : Checked.rule) =
  sorted_unique
    (List.fold_left checked_term_vars []
       (rule.head.arguments @ List.concat_map goal_terms rule.body))

let subst_term ~(env : (string * Checked.term) list)
    ~(fresh : (string * string) list) (term : Checked.term) =
  let rec walk_syntax (sterm : Syntax.term) =
    match sterm with
    | Syntax.Variable name -> (
        match env_find name env with
        | Some replacement -> replacement.source
        | None -> (
            match List.assoc_opt name fresh with
            | Some fresh_name -> Syntax.Variable fresh_name
            | None -> sterm))
    | Syntax.Compound { name; arguments } ->
        Syntax.Compound
          {
            name;
            arguments =
              List.map
                (fun (arg : Syntax.term Syntax.located) ->
                  { arg with node = walk_syntax arg.node })
                arguments;
          }
    | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _ ->
        sterm
  in
  { term with source = walk_syntax term.source }

let located_term (term : Checked.term) : Syntax.term Syntax.located =
  { Syntax.node = term.source; span = term.span }

let subst_aggregate ~env ~fresh = function
  | None -> None
  | Some (Checked.Count c) ->
      let result = subst_term ~env ~fresh c.result in
      Some
        (Checked.Count
           {
             c with
             result;
             source =
               (match c.source with
               | Syntax.Count count ->
                   Syntax.Count { count with result = located_term result }
               | other -> other);
           })
  | Some (Checked.Sum s) ->
      let value = subst_term ~env ~fresh s.value in
      let result = subst_term ~env ~fresh s.result in
      Some
        (Checked.Sum
           {
             s with
             value;
             result;
             source =
               (match s.source with
               | Syntax.Sum sum ->
                   Syntax.Sum
                     {
                       sum with
                       value = located_term value;
                       result = located_term result;
                     }
               | other -> other);
           })

let subst_comparison ~env ~fresh = function
  | None -> None
  | Some (c : Checked.comparison) ->
      let left = subst_term ~env ~fresh c.left in
      let right = subst_term ~env ~fresh c.right in
      Some
        {
          c with
          left;
          right;
          source =
            {
              c.source with
              left = located_term left;
              right = located_term right;
            };
        }

let subst_atom ~env ~fresh (atom : Checked.atom) =
  let arguments = List.map (subst_term ~env ~fresh) atom.arguments in
  {
    atom with
    arguments;
    source =
      { atom.source with arguments = List.map located_term arguments };
  }

(* Helper-body goals keep the binding states computed inside the helper, so a
   freshened local must be renamed in those states too — otherwise the port
   matchers would see binding states naming a variable that no longer occurs
   in the spliced goal. *)
let rename_binding_state ~fresh names =
  List.map
    (fun name -> Option.value (List.assoc_opt name fresh) ~default:name)
    names

let subst_goal ~env ~fresh (goal : Checked.goal) =
  let atom = subst_atom ~env ~fresh goal.atom in
  {
    goal with
    atom;
    source =
      {
        goal.source with
        atom = { Syntax.node = atom.source; span = atom.span };
      };
    aggregate = subst_aggregate ~env ~fresh goal.aggregate;
    comparison = subst_comparison ~env ~fresh goal.comparison;
    binding_before = rename_binding_state ~fresh goal.binding_before;
    binding_after = rename_binding_state ~fresh goal.binding_after;
  }

let env_of_helper_call (helper : Checked.rule) (call : Checked.atom) =
  let helper_args = helper.head.arguments in
  let call_args = call.arguments in
  if List.length helper_args <> List.length call_args then None
  else
    let rec loop acc helper_args call_args =
      match helper_args, call_args with
      | [], [] -> Some (List.rev acc)
      | (head_arg : Checked.term) :: helper_args, call_arg :: call_args -> (
          match head_arg.source with
          | Syntax.Variable name ->
              if List.exists (fun (n, _) -> String.equal n name) acc then None
              else loop ((name, call_arg) :: acc) helper_args call_args
          | Syntax.Atom _ | Syntax.Integer_literal _ | Syntax.String_literal _
          | Syntax.Compound _ ->
              None)
      | _ -> None
    in
    loop [] helper_args call_args

let plain_atom_call pred (goal : Checked.goal) =
  (not goal.negated)
  && Option.is_none goal.aggregate
  && Option.is_none goal.comparison
  && String.equal goal.atom.predicate pred

let uses_as_relation pred (goal : Checked.goal) =
  match goal.aggregate with
  | Some _ when String.equal goal.atom.predicate pred -> true
  | _ -> false

let splice_helper ~helper ~rule body =
  let helper_name = head_name helper in
  let helper_head_names =
    List.filter_map
      (fun (arg : Checked.term) ->
        match arg.source with
        | Syntax.Variable name -> Some name
        | _ -> None)
      helper.head.arguments
  in
  (* Body-local (existential) variables of the helper: everything the helper
     mentions that is not one of its head parameters. These are the names a
     splice must freshen so two calls of one helper never share locals and a
     caller variable can never capture a spliced local. *)
  let helper_local_names =
    List.filter
      (fun name -> not (List.mem name helper_head_names))
      (rule_vars helper)
  in
  (* Names a freshened local must avoid: every caller variable (head and body)
     plus every helper variable, plus fresh names already minted for earlier
     splices of this helper into the same rule. *)
  let taken0 = rule_vars rule @ rule_vars helper in
  let fresh_local taken name =
    let rec loop k =
      let candidate = Printf.sprintf "%s#%d" name k in
      if List.mem candidate taken then loop (k + 1) else candidate
    in
    loop 1
  in
  let rec loop acc taken saw = function
    | [] -> if saw then Some (List.rev acc) else None
    | goal :: rest when plain_atom_call helper_name goal -> (
        match env_of_helper_call helper goal.atom with
        | None -> None
        | Some env ->
            let fresh =
              List.map
                (fun name -> (name, fresh_local taken name))
                helper_local_names
            in
            let taken = List.map snd fresh @ taken in
            let inlined = List.map (subst_goal ~env ~fresh) helper.body in
            loop (List.rev_append inlined acc) taken true rest)
    | goal :: _rest when uses_as_relation helper_name goal -> None
    | goal :: rest -> loop (goal :: acc) taken saw rest
  in
  loop [] taken0 false body

let unfold_helper_into_callers (checked : Checked.program)
    (helper : Checked.rule) =
  let helper_name = head_name helper in
  let rec loop (acc : Checked.program) spliced (stmts : Checked.program) =
    match stmts with
    | [] -> if spliced then Some (List.rev acc) else None
    | stmt :: rest -> (
        match stmt.Checked.form with
        | Checked.Predicate declaration
          when String.equal declaration.name helper_name ->
            loop acc spliced rest
        | Checked.Rule rule when String.equal (head_name rule) helper_name ->
            loop acc spliced rest
        | Checked.Fact atom when String.equal atom.predicate helper_name ->
            None
        | Checked.Rule rule ->
            if List.exists (uses_as_relation helper_name) rule.body then None
            else if List.exists (plain_atom_call helper_name) rule.body then (
              match splice_helper ~helper ~rule rule.body with
              | None -> None
              | Some body ->
                  let rule = { rule with body } in
                  if
                    not
                      (no_head_self_call rule && no_negated_goals rule.body)
                  then None
                  else
                    loop
                      ({ stmt with form = Checked.Rule rule } :: acc)
                      true rest)
            else loop (stmt :: acc) spliced rest
        | Checked.Predicate _ | Checked.Fact _ | Checked.Query _ ->
            loop (stmt :: acc) spliced rest)
  in
  loop [] false checked

let try_unfold_one_helper (checked : Checked.program) =
  let rs = rules checked in
  let same_head name =
    List.filter (fun rule -> String.equal (head_name rule) name) rs
  in
  let called_by_others name =
    List.exists
      (fun (rule : Checked.rule) ->
        (not (String.equal (head_name rule) name))
        && (List.exists (plain_atom_call name) rule.body
           || List.exists (uses_as_relation name) rule.body))
      rs
  in
  let used_as_relation name =
    List.exists
      (fun (rule : Checked.rule) ->
        List.exists (uses_as_relation name) rule.body)
      rs
  in
  let rec try_helpers = function
    | [] -> None
    | helper :: rest ->
        let helper_name = head_name helper in
        if
          is_enrolled_primitive helper_name
          || helper.body = []
          || facts checked helper_name <> []
          || not (no_head_self_call helper && no_negated_goals helper.body)
          || List.length (same_head helper_name) <> 1
          || not (called_by_others helper_name)
          || used_as_relation helper_name
        then try_helpers rest
        else (
          match unfold_helper_into_callers checked helper with
          | Some _ as ok -> ok
          | None -> try_helpers rest)
  in
  try_helpers rs

let unfold_helper_dag (checked : Checked.program) =
  let rec loop steps_left current =
    match rules current with
    | [] -> None
    | [ _ ] -> Some current
    | rs ->
        if steps_left <= 0 then None
        else
          match try_unfold_one_helper current with
          | None -> None
          | Some next ->
              let next_n = List.length (rules next) in
              if next_n >= List.length rs then None
              else loop (steps_left - 1) next
  in
  match rules checked with
  | [] | [ _ ] -> None
  | rs -> loop (List.length rs) checked

(** GEN-11: a negated enrolled atom as the whole policy (or any leftover
    negated enrolled goal) fail-closes located. This is not general NAF
    and must not become always-accept. *)
let try_refuse_negated_enrolled_policy (checked : Checked.program) =
  let rec find_negated = function
    | [] -> None
    | (goal : Checked.goal) :: rest ->
        if goal.negated && is_enrolled_primitive goal.atom.predicate then
          Some goal
        else find_negated rest
  in
  match
    List.find_map
      (fun (rule : Checked.rule) -> find_negated rule.body)
      (rules checked)
  with
  | None -> None
  | Some goal ->
      Some
        (refused ~code:"CLOG-LC2-E-SHAPE" ~span:goal.span
           "negated enrolled atom is not a CardaLog policy (general NAF is \
            not compiled)")

(** GEN leftover: sha256+signer plus an extra enrolled primitive the
    backend cannot compose (mint, unexplained, …) fail-closes with a
    shape code rather than falling through to a named FC06 residual.
    Paid and validity extras are composed by [try_sha256_signer_exact]
    and never reach this refuse. *)
let try_refuse_uncomposed_sha256_extra (checked : Checked.program) =
  match unary_pkh_facts checked, unary_string_facts checked, rules checked with
  | [ _ ], [ _ ], [ rule ] -> (
      let extras =
        List.filter
          (fun (goal : Checked.goal) ->
            is_enrolled_primitive goal.atom.predicate
            && not (String.equal goal.atom.predicate "tx_signatory"))
          rule.body
      in
      match extras with
      | [] -> None
      | extra :: _ ->
          Some
            (refused ~code:"CLOG-LC2-E-SHAPE" ~span:extra.span
               "bounded extra enrolled conjunct cannot be composed into this \
                residual"))
  | _ -> None

(** Compile an already parsed and checked typed-family program.  The exact
    public profile uses this entry point so parsing and checking have one
    owner.  Legacy callers keep [try_compile], which performs those stages.

    Generic Cardano-relation ports run first: a unary [payment_key_hash::in]
    fact may use any name ([payee], …) and the query head may be any
    non-tx_* predicate ([ok], [go], …) when the body is an exact enrolled
    slot recipe. GEN-3 admits paid-sum and signer+paid+validity under those
    user names; named [shared_paid_to] / [beneficiary] / [fc05_claim]
    matchers remain fallbacks of the same slot graphs. GEN-6 admits
    sha256+signer under user names ([payee]/[lock]/[go]); named
    [buyer]/[hashlock]/[fc06_claim] remains a fallback of that slot graph.
    Two-arm Constr dispatch accepts user-named heads and source tags;
    named [try_fc05_*] / [try_fc06_*] remain fallbacks.
    [residual_program_ok] slot checks keep a weaker port from stealing extra
    paid/validity/hashlock legs: signer+paid must evaluate the paid
    threshold, never ignore it as signer-only. The sha256+signer port
    composes leftover paid/validity extras in source order, or leaves
    mint/unexplained extras unmatched rather than dropping those legs.

    GEN-4/GEN-5: if those ports miss, unfold a finite acyclic DAG of
    non-recursive helpers until one query remains and retry. Recursion
    and extra unexplained Horn still fail closed. A user head whose body
    is exactly [mints_exactly_one] compiles as Minting without FC04
    catalog names. GEN-7: a nullary user fact/query [go.] (or
    [go :- always_accept]) compiles as Spending always-accept without
    [fc00_*] names. GEN-10: a Cardano purpose atom
    [purpose(certifying).] gates that empty conjunction; catalog
    [purpose("fc00")] fail-closes. Two-arm Constr dispatch accepts
    user-named heads ([take]/[drop]) on the generic port; named
    [try_fc05_*] / [try_fc06_*] remain fallbacks. GEN-11: after unfold,
    one extra enrolled sha256 conjunct after the signer recipe compiles.
    Leftover paid/validity extras on that sha256-like program compose in
    source order; mint and unexplained extras, and negated enrolled
    atoms, fail-close with a shape code (not an FC06 name). *)
(* Lane 48: located refusal for check classes the typed route does not
   apply. The purpose-gated path honours [ledger-context] and
   [fault-guards] ([Purpose_shape_gate]); [--unchecked=purpose] stays
   refused everywhere on this route, and any other suppression is
   refused when no sub-route claims the program, so a dropped class is
   never silently ignored. The span names the in-source directive when
   one turned the class off, else the file start — the same rule as
   [Cardalog_tooling.span_of_policy]. *)
let typed_refusal_span ~filename (policy : CP.t) =
  let point file line column =
    (* The stored column is 0-based; Syntax positions are 1-based. *)
    let pos = { Syntax.filename = file; line; column = column + 1 } in
    { Syntax.start_pos = pos; end_pos = pos }
  in
  match
    List.find_map
      (fun (_, origin) ->
        match origin with
        | CP.Source { file; line; column } -> Some (point file line column)
        | CP.Command_line -> None)
      policy.CP.suppressed
  with
  | Some span -> span
  | None ->
      {
        Syntax.start_pos = { filename; line = 1; column = 1 };
        end_pos = { filename; line = 1; column = 1 };
      }

let typed_refusal ~filename ~source:_ policy =
  refused ~code:"CLOG-E2840" ~span:(typed_refusal_span ~filename policy)
    (Printf.sprintf "route typed refuses unchecked check classes: %s"
       (String.concat ", " (CP.unchecked_names policy)))

let try_compile_checked ?requested_optimization ?output_file ?optimization ~filename ~source checked =
  let policy = active_policy () in
  if not (CP.class_on policy CP.Purpose) then Some (typed_refusal ~filename ~source policy)
  else
    (* Lane 78r2 B1: the fixed-fragment exact ports below thread no check
       policy — their lowerings are byte-identical under every flag. A
       program one of them claims must not silently keep the checked bytes
       when [ledger-context] or [fault-guards] is off, so the claim turns
       into the located route-typed refusal (CLOG-E2840); a miss still
       falls through to the next port. Ports that already receive the
       policy (the purpose-gated nullary heads via the shared gate, the
       FC05/FC06 dispatches via [check_policy]) honour it instead and are
       not wrapped. *)
    let or_refuse_fixed ~filename ~source = function
      | Some _ as claimed ->
          if
            (not (CP.class_on policy CP.Ledger_context))
            || not (CP.class_on policy CP.Fault_guards)
          then Some (typed_refusal ~filename ~source policy)
          else claimed
      | None -> None
    in
    let run checked =
    first_some
      [
        (* R-L (gap-closure 2026-10-03): the constr_redeemer payload-clause
           route claims its marked programs FIRST — the marker (a declared
           constr_redeemer schema used by a clause) is unambiguous, and a
           recognized program must be refused HERE (located) rather than
           mismatch some FC* exact shape. *)
        or_refuse_fixed ~filename ~source
          (Constr_redeemer_head.try_compile_with ?requested_optimization ~filename ~source checked);
        or_refuse_fixed ~filename ~source
          (try_bound_hex_pkh_policy ?requested_optimization ?output_file ?optimization ~filename ~source
             checked);
        or_refuse_fixed ~filename ~source
          (try_signer_count_exact ?requested_optimization ?output_file ?optimization ~filename ~source checked);
        or_refuse_fixed ~filename ~source
          (try_signer_validity_exact ?requested_optimization ?output_file ?optimization ~filename ~source checked);
        or_refuse_fixed ~filename ~source
          (try_signer_paid_exact ?requested_optimization ?output_file ?optimization ~filename ~source checked);
        or_refuse_fixed ~filename ~source
          (try_signer_only_exact ?requested_optimization ?output_file ?optimization ~filename ~source checked);
        or_refuse_fixed ~filename ~source
          (try_paid_sum_exact ?requested_optimization ?output_file ?optimization ~filename ~source checked);
        or_refuse_fixed ~filename ~source
          (try_validity_only_exact ?requested_optimization ?output_file ?optimization ~filename ~source checked);
        or_refuse_fixed ~filename ~source
          (try_mints_exactly_one_exact ?requested_optimization ?output_file ?optimization ~filename ~source
             checked);
        try_user_head_purpose_always_accept_exact ?requested_optimization ?output_file ?optimization
          ~filename ~source checked;
        try_user_head_always_accept_exact ?requested_optimization ?output_file ?optimization ~filename
          ~source checked;
        or_refuse_fixed ~filename ~source
          (try_sha256_signer_exact ?requested_optimization ?output_file ?optimization ~filename ~source
             checked);
        (* ADDENDUM (defect campaign 2026-09-13): the FC06 dispatch family
           port must claim its marked programs (heads selected_claim +
           selected_refund) BEFORE the FC05 generic two-leg discovery. The
           FC05 generic recognizer matched any 4-rule/2-selection-pair
           program and then refused the restored FC06 dispatch source with
           CLOG-E2772 "expected one take/claim rule with a paid or validity
           comparison" — even though that dedicated FC06 port fully
           validates and lowers exactly this shape. Widening the FC05
           is_claim_like predicate instead is structurally impossible: the
           claim-leg validator refuses tx_validity_strict_after as an
           unexplained extra predicate and the FC05 port has no lowering for
           sha256_eq / claim_preimage. The FC06 port fail-closes (it returns
           None when its marker heads are absent), so every other program
           still reaches the FC05 generic discovery unchanged. *)
        (* Lane 78r4: the dispatch entries read the same offered policy
           ([policy] above) from the private ambient cell, so no
           [~check_policy] argument crosses the (pinned) public
           signature. *)
        Fc06_dispatch_family.try_compile_with ?requested_optimization
          ~filename ~source checked;
        Fc05_dispatch_family.try_compile_with ?requested_optimization
          ~filename ~source checked;
        or_refuse_fixed ~filename ~source
          (try_fc05_claim_exact ?requested_optimization ?output_file ?optimization ~filename ~source checked);
        or_refuse_fixed ~filename ~source
          (try_fc05_cancel_exact ?requested_optimization ?output_file ?optimization ~filename ~source checked);
        or_refuse_fixed ~filename ~source
          (try_custodian_cancel_exact ?requested_optimization ?output_file ?optimization ~filename ~source checked);
        or_refuse_fixed ~filename ~source
          (try_fc06_claim_exact ?requested_optimization ?output_file ?optimization ~filename ~source checked);
        or_refuse_fixed ~filename ~source
          (try_fc06_refund_exact ?requested_optimization ?output_file ?optimization ~filename ~source checked);
        try_refuse_negated_enrolled_policy checked;
        try_refuse_uncomposed_sha256_extra checked;
      ]
  in
  (* Lane 48: a suppression the typed route does not apply must not
     fall through to the generic boundary error — refuse with the
     classes, as the route guard did before [ledger-context] and
     [fault-guards] became meaningful on the purpose-gated path. *)
  let miss () =
    if
      (not (CP.class_on policy CP.Ledger_context))
      || not (CP.class_on policy CP.Fault_guards)
    then Some (typed_refusal ~filename ~source policy)
    else None
  in
  match run checked with
  | Some _ as ok -> ok
  | None -> (
      match unfold_helper_dag checked with
      | None -> miss ()
      | Some unfolded -> (match run unfolded with Some _ as ok -> ok | None -> miss ()))

let syntax_purpose_non_primitive (syntax : Syntax.program) =
  let term_is_non_primitive (term : Syntax.term Syntax.located) =
    match term.node with
    | Syntax.Atom name ->
        Option.is_none (Cabol_kernel.Script_context.purpose_of_string name)
    | Syntax.String_literal _ | Syntax.Integer_literal _ | Syntax.Variable _
    | Syntax.Compound _ ->
        true
  in
  List.find_map
    (fun (statement : Syntax.statement Syntax.located) ->
      match statement.node with
      | Syntax.Fact atom when is_purpose_predicate atom.node.predicate.node -> (
          match atom.node.arguments with
          | [ term ] when term_is_non_primitive term -> Some term.span
          | [] | _ :: _ -> Some atom.span)
      | Syntax.Fact _ | Syntax.Predicate _ | Syntax.Rule _ | Syntax.Query _ ->
          None)
    syntax

(** Lane 48 (N2): a [:- unchecked(<class>).] source directive on the
    typed route. [Syntax.parse] reads it as a single-goal [Query]; it is
    not Horn content, so it is recognised here (same class names as the
    locked route) and stripped before [Checked], exactly as
    [Locked_surface.unchecked_directives] removes it on the locked
    route. Ruling 20: the source form then means what [--unchecked]
    means. Anything else naming [unchecked] (unknown class, extra
    arguments, negation, use inside a rule body) is left in place and
    fails as before. *)
let unchecked_class_of_name = function
  | "ledger_context" -> Some CP.Ledger_context
  | "fault_guards" -> Some CP.Fault_guards
  | "purpose" -> Some CP.Purpose
  | _ -> None

let unchecked_directive_of_statement (statement : Syntax.statement Syntax.located) =
  match statement.node with
  | Syntax.Query [ goal ] ->
      let goal = goal.Syntax.node in
      if goal.Syntax.negated || goal.Syntax.aggregate <> None || goal.Syntax.comparison <> None
         || goal.Syntax.arithmetic <> None
      then None
      else
        let atom = goal.Syntax.atom.Syntax.node in
        if not (String.equal atom.Syntax.predicate.Syntax.node "unchecked") then None
        else
          (match atom.Syntax.arguments with
          | [ klass ] -> (
              match klass.Syntax.node with
              | Syntax.Atom name -> (
                  match unchecked_class_of_name name with
                  | None -> None
                  | Some klass ->
                      let span = goal.Syntax.atom.Syntax.span in
                      Some
                        {
                          CP.klass;
                          file = span.Syntax.start_pos.Syntax.filename;
                          line = span.Syntax.start_pos.Syntax.line;
                          (* D4: the stored column is 0-based; Syntax
                             positions are 1-based. *)
                          column = span.Syntax.start_pos.Syntax.column - 1;
                        })
              | _ -> None)
          | _ -> None)
  | _ -> None

(** Strip the [:- unchecked(<class>).] directives recorded by
    [Locked_surface.scan_unchecked] out of a parsed typed program. The
    strip is anchored to the scan's directive lines (same recognizer as
    the product policy merge, so a directive the scan skips is never
    silently dropped here) and re-verified by shape, so a coincidental
    statement on the same line is kept. *)
let strip_recorded_directives (directives : CP.source_directive list) (syntax : Syntax.program) =
  let lines =
    List.fold_left
      (fun acc (directive : CP.source_directive) -> directive.line :: acc)
      [] directives
  in
  List.filter
    (fun (statement : Syntax.statement Syntax.located) ->
      match unchecked_directive_of_statement statement with
      | Some _ ->
          not (List.mem statement.Syntax.span.Syntax.start_pos.Syntax.line lines)
      | None -> true)
    syntax

(* Lane 78 (timing corrected lane 78r2): the effective policy when it
   suppresses a class the bounded-auth port cannot drop ([None] when
   the port may compile). The product prepare path ([Cardalog_tooling])
   consults the same predicate: prepare already lowered by then
   ([Bounded_auth_cps.compile_with]), so the refusal fires after
   lowering but before any artifact is published. The residual path
   likewise substitutes the refusal for the already-lowered claim.
   [purpose] off never reaches either site: the product guard refuses
   it first. *)
let bounded_refusal_policy () =
  let policy = active_policy () in
  if
    (not (CP.class_on policy CP.Ledger_context))
    || not (CP.class_on policy CP.Fault_guards)
  then Some policy
  else None

let bounded_or_refusal ?requested_optimization ~filename src =
  match try_bounded_with ?requested_optimization ~filename src with
  | Some _ as claimed -> (
      match bounded_refusal_policy () with
      | Some policy -> Some (typed_refusal ~filename ~source:src policy)
      | None -> claimed)
  | None -> None

let try_typed_residual_with ?requested_optimization ~filename src =
  match Cardalog_public_private.current () with
  | Some context ->
      try_compile_checked ?requested_optimization ~output_file:context.output_file
        ~optimization:context.optimization ~filename ~source:src context.checked
  | None -> (
      match Syntax.parse ~filename src with
      | Error _ -> None
      | Ok syntax -> (
          (* Lane 48 (N2): the product compile merges [:- unchecked]
             directives into the offered policy before dispatch; a
             direct call sees none offered, so merge the scan here
             exactly as [Locked_lower.policy_of_program] does on the
             locked route. A broken directive fails the scan: the route
             does not claim (loud, as before). *)
          match Locked_surface.scan_unchecked ~filename src with
          | Error _ -> None
          | Ok source_directives -> (
              let syntax = strip_recorded_directives source_directives syntax in
              let run () =
                match Checked.check_declarative_program syntax with
                | Error error when String.equal error.code "CLOG-E2013" ->
                    Some (payment_key_hash_literal_error_outcome error)
                | Error _ -> (
                    match syntax_purpose_non_primitive syntax with
                    | Some span ->
                        Some
                          (purpose_unstated ~span
                             "catalog names such as purpose(\"fc00\") / purpose(fc00) \
                              are forbidden")
                    | None -> None)
                | Ok checked ->
                    first_some
                      [
                        bounded_or_refusal ?requested_optimization ~filename src;
                        try_compile_checked ?requested_optimization ~filename ~source:src checked;
                      ]
              in
              match source_directives with
              | [] -> run ()
              | _ :: _ -> (
                  match Cardalog_public_private.offered_check_policy () with
                  | Some _ -> run ()
                  | None ->
                      let policy = CP.merge ~cli:CP.empty_cli ~source:source_directives in
                      CP.report policy;
                      with_policy policy run))))

let try_typed_residual ~filename __p1 =
  try_typed_residual_with ~filename __p1

let try_compile_with ?requested_optimization ~filename src =
  if not (typed_shape src) then None else try_typed_residual_with ?requested_optimization ~filename src
let try_compile ~filename __p1 =
  try_compile_with ~filename __p1

