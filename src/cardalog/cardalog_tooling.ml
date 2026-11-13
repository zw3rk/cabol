module J = Yojson.Safe
module Backend = Cabol_backend
module Fixture = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

(** L47 (defect campaign 2026-09-13): [bounded_manifest] used to [failwith]
    when the semantic checked program could not be round-tripped, and the
    CLI had no top-level handler — an unhandled [Failure] crash. The
    failure is now typed and converted to a CLOG-E-INTERNAL diagnostic at
    the [cardalog_main] boundary. *)
exception Manifest_internal_error of string

let field name value = (name, value)
let obj fields = `Assoc fields
let list values = `List values
let str value = `String value
let bool value = `Bool value
let int value = `Int value
let z value = `Intlit (Z.to_string value)
let null = `Null

let position_json (position : Syntax.position) =
  obj [ field "filename" (str position.filename); field "line" (int position.line);
        field "column" (int position.column) ]

let span_json (span : Syntax.span) =
  obj [ field "start" (position_json span.start_pos);
        field "end" (position_json span.end_pos) ]


let type_json = function
  | Checked.Integer -> str "integer"
  | Checked.String -> str "string"
  | Checked.Named name -> obj [ field "kind" (str "named"); field "name" (str name) ]

let mode_json mode = str (Checked.string_of_mode mode)
let determinism_json value = str (Checked.string_of_determinism value)
let multiplicity_json value = str (Fact_catalog.multiplicity_name value)

(* FAM-1: the located checked-term renderers retired with the bounded-auth
   manifest. *)

(* This is deliberately semantic: source locations are omitted so the input
   file may be a temporary copy while the canonical plan keeps its retained
   module filename. Exact source bytes are checked independently. *)
let rec semantic_syntax_term_json = function
  | Syntax.Atom name -> obj [ field "kind" (str "atom"); field "name" (str name) ]
  | Syntax.Variable name -> obj [ field "kind" (str "variable"); field "name" (str name) ]
  | Syntax.Integer_literal value -> obj [ field "kind" (str "integer"); field "value" (z value) ]
  | Syntax.String_literal value -> obj [ field "kind" (str "string"); field "value" (str value) ]
  | Syntax.Compound { name; arguments } ->
      obj [ field "kind" (str "compound"); field "name" (str name.node);
            field "arguments" (list (List.map (fun (argument : Syntax.term Syntax.located) ->
              semantic_syntax_term_json argument.node) arguments)) ]

let semantic_term_json (term : Checked.term) =
  obj [ field "term" (semantic_syntax_term_json term.source); field "type" (type_json term.typ) ]

let semantic_atom_json (atom : Checked.atom) =
  obj [ field "predicate" (str atom.predicate);
        field "arguments" (list (List.map semantic_term_json atom.arguments)) ]

let semantic_goal_json (goal : Checked.goal) =
  obj [ field "negated" (bool goal.negated); field "atom" (semantic_atom_json goal.atom);
        field "binding_before" (list (List.map str goal.binding_before));
        field "binding_after" (list (List.map str goal.binding_after));
        field "aggregate" (match goal.aggregate with
          | None -> null
          | Some (Checked.Count { result; _ }) -> obj [ field "kind" (str "count"); field "result" (semantic_term_json result) ]
          | Some (Checked.Sum { value; result; _ }) -> obj [ field "kind" (str "sum"); field "value" (semantic_term_json value); field "result" (semantic_term_json result) ]);
        field "comparison" (match goal.comparison with
          | None -> null
          | Some comparison -> obj [ field "left" (semantic_term_json comparison.left);
                                    field "operator" (str (Syntax.string_of_comparison_operator comparison.operator));
                                    field "right" (semantic_term_json comparison.right) ]);
        field "arithmetic" (match goal.arithmetic with
          | None -> null
          | Some arithmetic -> obj [ field "left" (semantic_term_json arithmetic.left);
                                    field "operator" (str (Syntax.string_of_arithmetic_operator arithmetic.operator));
                                    field "right" (semantic_term_json arithmetic.right);
                                    field "result" (semantic_term_json arithmetic.result) ]) ]

let semantic_rule_json (rule : Checked.rule) =
  obj [ field "head" (semantic_atom_json rule.head);
        field "body" (list (List.map semantic_goal_json rule.body)) ]

let semantic_query_json (query : Checked.query) =
  obj [ field "goals" (list (List.map semantic_goal_json query.goals)) ]

let semantic_checked_program program =
  let declarations, facts, rules, queries =
    List.fold_left
      (fun (declarations, facts, rules, queries) (statement : Checked.statement) ->
        match statement.form with
        | Checked.Predicate declaration ->
            let args = List.map (fun (argument : Checked.declaration_argument) ->
              obj [ field "type" (type_json argument.typ); field "mode" (mode_json argument.mode) ])
              declaration.arguments
            in
            (obj [ field "name" (str declaration.name); field "arguments" (list args);
                   field "determinism" (determinism_json declaration.determinism);
                   field "multiplicity" (multiplicity_json declaration.multiplicity) ] :: declarations,
             facts, rules, queries)
        | Checked.Fact atom -> declarations, semantic_atom_json atom :: facts, rules, queries
        | Checked.Rule rule -> declarations, facts, semantic_rule_json rule :: rules, queries
        | Checked.Query query -> declarations, facts, rules, semantic_query_json query :: queries)
      ([], [], [], []) program
  in
  J.to_string (obj [ field "declarations" (list (List.rev declarations));
                     field "facts" (list (List.rev facts));
                     field "rules" (list (List.rev rules));
                     field "queries" (list (List.rev queries)) ])


let rec proof_json (proof : Reference_types.proof) =
  match proof with
  | Reference_types.Source_fact { predicate; row_id; span } ->
      obj [ field "kind" (str "source_fact"); field "predicate" (str predicate);
            field "row_id" (str row_id); field "span" (span_json span) ]
  | External_signatory { row_id; fixture_index } ->
      obj [ field "kind" (str "external_signatory"); field "row_id" (str row_id);
            field "fixture_index" (z fixture_index) ]
  | External_typed { relation; row_id; fixture_index } ->
      obj [ field "kind" (str "external_typed"); field "relation" (str relation);
            field "row_id" (str row_id); field "fixture_index" (z fixture_index) ]
  | Negative_absence { predicate; grounded_tuple; source_index; scheduled_index;
                       goal_span; finite_bound; caller_stratum; callee_stratum;
                       inspected_row_ids } ->
      obj [ field "kind" (str "negative_absence"); field "predicate" (str predicate);
            field "grounded_tuple" (str (Fact_catalog.string_of_tuple grounded_tuple));
            field "source_index" (int source_index);
            field "scheduled_index" (int scheduled_index);
            field "goal_span" (span_json goal_span);
            field "finite_bound" (z finite_bound);
            field "caller_stratum" (int caller_stratum);
            field "callee_stratum" (int callee_stratum);
            field "inspected_row_ids" (list (List.map str inspected_row_ids)) ]
  | Rule_application { predicate; rule_span; goals } ->
      obj [ field "kind" (str "rule_application"); field "predicate" (str predicate);
            field "rule_span" (span_json rule_span);
            field "goals" (list (List.map goal_witness_json goals)) ]
  | Computed_sum { relation; enumeration; key; total } ->
      obj [ field "kind" (str "computed_sum"); field "relation" (str relation);
            field "enumeration" (str enumeration);
            field "key" (str (Fact_catalog.string_of_tuple key));
            field "total" (z total) ]
  | Validity_strict_before { relation; bound; upper } ->
      obj [ field "kind" (str "validity_strict_before"); field "relation" (str relation);
            field "bound" (z bound); field "upper" (z upper) ]

and goal_witness_json (witness : Reference_types.goal_witness) =
  obj [ field "scheduled_index" (int witness.scheduled_index);
        field "source_index" (int witness.source_index); field "predicate" (str witness.predicate);
        field "row_id" (str witness.row_id); field "goal_span" (span_json witness.goal_span);
        field "proof" (proof_json witness.proof);
        field "aggregate" (match witness.count_observation with None -> null | Some check -> aggregate_check_json check);
        field "comparison" (match witness.comparison_observation with None -> null | Some check -> comparison_check_json check);
        field "arithmetic" (match witness.arithmetic_observation with None -> null | Some check -> arithmetic_check_json check) ]

and aggregate_check_json (check : Reference_types.aggregate_check) =
  obj [ field "relation" (str check.relation); field "key" (str (Fact_catalog.string_of_tuple check.key));
        field "result_name" (str check.result_name); field "count" (z check.count);
        field "result" (z check.result); field "match_count" (z check.match_count);
        field "multiplicity" (multiplicity_json check.multiplicity); field "finite_bound" (z check.finite_bound);
        field "aggregate_source_index" (int check.aggregate_source_index);
        field "aggregate_span" (span_json check.aggregate_span);
        field "matched" (list (List.map (fun (match_ : Reference_types.count_match) ->
          obj [ field "row_id" (str match_.matched_row_id); field "proof" (proof_json match_.matched_proof) ]) check.matched));
        field "yielded_solutions" (z check.yielded_solutions); field "passed" (bool check.passed) ]

and comparison_check_json (check : Reference_types.comparison_check) =
  obj [ field "left" (z check.left); field "right" (z check.right);
        field "operator" (str (Syntax.string_of_comparison_operator check.operator));
        field "goal_span" (span_json check.goal_span);
        field "comparison_span" (span_json check.comparison_span);
        field "source_index" (int check.source_index); field "passed" (bool check.passed) ]

(* M-L: observed evidence of one executed mul/div/mod evaluation goal. *)
and arithmetic_check_json (check : Reference_types.arithmetic_check) =
  obj [ field "operator" (str (Syntax.string_of_arithmetic_operator check.operator));
        field "left" (z check.left); field "right" (z check.right);
        field "result" (z check.result); field "result_name" (str check.result_name);
        field "goal_span" (span_json check.goal_span);
        field "arithmetic_span" (span_json check.arithmetic_span);
        field "source_index" (int check.source_index) ]

let row_json (row : Reference_types.row) =
  obj [ field "id" (str row.id); field "predicate" (str row.predicate);
        field "values" (str (Fact_catalog.string_of_tuple row.values));
        field "proof" (proof_json row.proof);
        field "discarded_derivations" (list (List.map proof_json row.discarded_derivations)) ]

let reference_json (reference : Reference_executor.t) =
  let status = function
    | Reference_types.Supported -> str "supported"
    | Reference_types.Deferred -> str "deferred"
  in
  let limitations = reference.limitations in
  obj [ field "relations" (list (List.map (fun relation ->
          obj [ field "predicate" (str relation.Reference_types.declaration.name);
                field "rows" (list (List.map row_json relation.rows)) ]) reference.relations));
        field "call_checks" (list (List.map (fun check ->
          obj [ field "predicate" (str check.Reference_types.predicate);
                field "determinism" (determinism_json check.determinism);
                field "inputs" (str (Fact_catalog.string_of_tuple check.inputs));
                field "match_count" (z check.match_count); field "passed" (bool check.passed);
                field "span" (span_json check.goal_span) ]) reference.call_checks));
        field "aggregate_checks" (list (List.map aggregate_check_json reference.aggregate_checks));
        field "comparison_checks" (list (List.map comparison_check_json reference.comparison_checks));
        field "arithmetic_checks" (list (List.map arithmetic_check_json reference.arithmetic_checks));
        field "limitations" (obj [
          field "negation" (status limitations.negation);
          field "recursion" (status limitations.recursion);
          field "aggregates" (status limitations.aggregates);
          field "script_context_decoding" (status limitations.script_context_decoding);
          field "residual_uplc_lowering" (status limitations.residual_uplc_lowering);
          field "tx_output_residual_sum_multiplicity"
            (status limitations.tx_output_residual_sum_multiplicity);
          field "tx_output_residual_sum_multiplicity_reason" (str
            "the reference model materializes tx_output with Set semantics \
             (duplicate identical outputs collapse to one row) and since the \
             S1 ABI migration the shared on-chain residual paid-value walk \
             deduplicates byte-identical outputs the same way (a \
             PEqualsData seen-list over the outputs fold), so duplicate \
             identical outputs no longer diverge") ]) ]


(* Source Map v3 original lines are zero-based, while [Ast.loc.line_start]
   is one-based.  Both original columns and [Ast.loc.col_start] are
   zero-based.  Normalize repeated leading [./] components symmetrically;
   otherwise preserve paths exactly. *)
let normalize_source_filename filename =
  let rec drop_leading_dot_slash offset =
    if offset + 1 < String.length filename
       && filename.[offset] = '.' && filename.[offset + 1] = '/' then
      drop_leading_dot_slash (offset + 2)
    else String.sub filename offset (String.length filename - offset)
  in
  drop_leading_dot_slash 0

let source_mapping_matches (mapping : Cabol_backend.Source_map_v3.named_mapping)
    name (loc : Cabol_common.Ast.loc) =
  let mapping_source = normalize_source_filename mapping.source in
  let location_source = normalize_source_filename loc.filename in
  mapping.name = name
  && String.trim mapping_source <> ""
  && String.trim location_source <> ""
  && mapping_source = location_source
  && loc.line_start >= 1
  && loc.col_start >= 0
  && mapping.original_line = loc.line_start - 1
  && mapping.original_column = loc.col_start

let source_map_site_status (decoded : Cabol_backend.Source_map_v3.decoded) name loc =
  if List.exists (fun mapping ->
      source_mapping_matches mapping name loc) decoded.named_mappings
  then "mapped" else "retained-but-unemitted"

let report_error message =
  prerr_endline ("cardalog plan: " ^ message);
  1

type flagship = Fc01 | Fc03 | Fc05
type native = Bounded_auth

let flagship_of_string = function
  | "fc01" -> Some Fc01
  | "fc03" -> Some Fc03
  | "fc05" -> Some Fc05
  | _ -> None

type parser_config = {
  allow_compile_options : bool;
  require_flagship : bool;
  indexed_errors : bool;
  unknown_option_label : string;
  multiple_file_message : string;
}

type parsed_arguments = {
  input_file : string option;
  output_file : string option;
  source_map : bool;
  flagship : flagship option;
  native : native option;
  params_sidecar : string option;
  blueprint : string option;
}

let parse_args config args =
  let rec has_explicit_flagship = function
    | "-o" :: _output :: rest when config.allow_compile_options ->
        has_explicit_flagship rest
    | "--flagship" :: _ -> true
    | _ :: rest -> has_explicit_flagship rest
    | [] -> false
  in
  let indexed_errors = config.indexed_errors || has_explicit_flagship args in
  let error index message =
    if indexed_errors then Error (Printf.sprintf "%s (argument %d)" message index)
    else Error message
  in
  let rec loop index file output_file source_map selected native params_sidecar blueprint = function
    | [] ->
        (match file, selected, config.require_flagship with
         | None, _, _ -> error index "missing FILE"
         | Some _, None, true -> error index "missing --flagship"
         | Some input_file, flagship, false ->
             Ok { input_file = Some input_file; output_file; source_map; flagship; native; params_sidecar; blueprint }
         | Some input_file, Some flagship, true ->
             Ok { input_file = Some input_file; output_file; source_map; flagship = Some flagship; native; params_sidecar; blueprint })
    | "-o" :: [] when config.allow_compile_options ->
        error index "-o requires an argument"
    | "-o" :: output :: rest when config.allow_compile_options ->
        if output_file <> None then error index "duplicate -o"
        else loop (index + 2) file (Some output) source_map selected native params_sidecar blueprint rest
    | "--source-map" :: rest when config.allow_compile_options ->
        if source_map then error index "duplicate --source-map"
        else loop (index + 1) file output_file true selected native params_sidecar blueprint rest
    | "--blueprint" :: [] when config.allow_compile_options ->
        error index "--blueprint requires an argument"
    | "--blueprint" :: value :: rest when config.allow_compile_options ->
        if blueprint <> None then error index "duplicate --blueprint"
        else loop (index + 2) file output_file source_map selected native params_sidecar (Some value) rest
    | "--params" :: [] when config.allow_compile_options ->
        error index "--params requires an argument"
    | "--params" :: value :: rest when config.allow_compile_options ->
        (* R4-P1 (CLG-28): the deployment sidecar — the ONLY source of
           parameter values (SUB-PARAM-1: never source text). *)
        if params_sidecar <> None then error index "duplicate --params"
        else loop (index + 2) file output_file source_map selected native (Some value) blueprint rest
    | "--flagship" :: [] ->
        error index "--flagship requires a value"
    | "--flagship" :: value :: rest ->
        if selected <> None then error index "duplicate --flagship"
        else
          (match flagship_of_string value with
           | None -> error (index + 1) (Printf.sprintf "unknown --flagship value %S" value)
           | Some parsed -> loop (index + 2) file output_file source_map (Some parsed) native params_sidecar blueprint rest)
    | "--native" :: _ when config.allow_compile_options ->
        error index "retired option --native (bounded-auth is the default route)"
    | token :: _ when String.length token > 0 && token.[0] = '-' ->
        error index (Printf.sprintf "%s %S" config.unknown_option_label token)
    | path :: rest ->
        if file <> None then error index config.multiple_file_message
        else loop (index + 1) (Some path) output_file source_map selected native params_sidecar blueprint rest
  in
  loop 1 None None false None None None None args

let parse_flagship_args args =
  let config =
    { allow_compile_options = false; require_flagship = true; indexed_errors = true;
      unknown_option_label = "unknown option"; multiple_file_message = "multiple FILE arguments" }
  in
  match parse_args config args with
  | Error message -> Error message
  | Ok { input_file = Some input_file; flagship = Some flagship; _ } -> Ok (input_file, flagship)
  | Ok _ -> Error "invalid plan arguments"

type compile_options = {
  input_file : string;
  output_file : string option;
  source_map : bool;
  flagship : flagship option;
  native : native option;
  (* R4-P1 (CLG-28): the deployment sidecar path ([--params FILE]); values
     come ONLY from this file (SUB-PARAM-1). *)
  params_sidecar : string option;
  (* CIP-57 blueprint path ([--blueprint FILE]), annotated with the
     effective check policy. *)
  blueprint : string option;
}

let parse_compile_args args =
  let config =
    { allow_compile_options = true; require_flagship = false; indexed_errors = false;
      unknown_option_label = "unknown flag"; multiple_file_message = "unexpected extra argument" }
  in
  match parse_args config args with
  | Error message -> Error message
  | Ok { input_file = Some input_file; output_file; source_map; flagship; native; params_sidecar; blueprint } ->
      (match flagship, native with
       | Some _, Some _ -> Error "cannot combine --flagship with --native"
       | _ -> Ok { input_file; output_file; source_map; flagship; native; params_sidecar; blueprint })
  | Ok _ -> Error "missing FILE"

let read_file path : (string, string) result =
  try
    let channel = open_in_bin path in
    Ok (Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
      let length = in_channel_length channel in
      really_input_string channel length))
  with Sys_error message -> Error message

let parse_and_check ~filename source =
  match Syntax.parse ~filename source with
  | Error error -> Error (Syntax.string_of_parse_error error)
  | Ok syntax ->
      (match Checked.check_declarative_program syntax with
       | Ok checked -> Ok checked
       | Error error -> Error (Checked.string_of_error error))

let require_source_map_locs ~flagship = function
  | Some locs -> Ok locs
  | None ->
      Error (Printf.sprintf
        "selected %s flagship compiler returned no source_map_locs evidence; cannot produce a source-map-backed plan report"
        flagship)

(* FAM-1: the flagship plan-report metric/artifact records retired with
   the plan renderer. *)
let decode_source_map source_map =
  match Cabol_backend.Source_map_v3.decode
          ~empty_policy:Cabol_backend.Source_map_v3.Require_nonempty source_map with
  | Ok decoded -> Ok decoded
  | Error error -> Error (Cabol_backend.Source_map_v3.error_to_string error)

(* The live flagship compilers deliberately retain canonical template
   filenames while compiling.  The public API is a different provenance
   boundary: its canonical source entries are replaced with the actual input
   path after the canonical artifact has been compiled.  Decode before and
   after the rewrite so this remains a structural v3 operation, never a text
   substitution. *)

let rewrite_source_map_provenance ~canonical_sources ~actual_source source_map =
  if canonical_sources = [] then
    Error "source-map provenance rewrite requires a nonempty canonical source set"
  else if String.equal actual_source "" then
    Error "source-map provenance rewrite: actual source filename is empty"
  else
    match decode_source_map source_map with
    | Error message -> Error ("source-map provenance rewrite: " ^ message)
    | Ok _ ->
        (try
           match J.from_string source_map with
           | `Assoc fields ->
               (match List.assoc_opt "sources" fields with
                | Some (`List sources) ->
                    let source_names =
                      List.filter_map (function `String source -> Some source | _ -> None) sources
                    in
                    if List.length source_names <> List.length sources then
                      Error "source-map provenance rewrite requires sources to be an array of strings"
                    else if List.sort_uniq String.compare source_names <>
                            List.sort_uniq String.compare canonical_sources
                         || List.length source_names <> List.length canonical_sources then
                      Error
                        (Printf.sprintf
                           "source-map provenance rewrite found an unexpected canonical source set (expected %s)"
                           (String.concat "," canonical_sources))
                    else
                      let fields =
                        List.map
                          (fun (name, value) ->
                            if String.equal name "sources" then
                              name, `List (List.map (fun _ -> `String actual_source) sources)
                            else name, value)
                          fields
                      in
                      let rewritten = J.to_string (`Assoc fields) in
                      (match decode_source_map rewritten with
                       | Ok _ -> Ok rewritten
                       | Error message ->
                           Error ("source-map provenance rewrite produced an invalid map: " ^ message))
                | Some _ ->
                    Error "source-map provenance rewrite requires sources to be an array of strings"
                | None ->
                    Error "source-map provenance rewrite requires a sources field")
           | _ -> Error "source-map provenance rewrite requires an object root"
         with Yojson.Json_error message ->
           Error ("source-map provenance rewrite received invalid JSON: " ^ message))


type compile_artifact = {
  uplc_text : string;
  compact_uplc : string;
  source_map : string;
  build_fingerprint : string;
  residual_mode : Backend.Backend_artifacts.residual_mode option;
  fail_closed_stub : string option;
}

(** Lane 48 (G3): record the fail-closed stub fact in the map/blueprint,
    following the ruling-20 [Check_policy.annotate_json] pattern (an extra
    top-level field, present only when the stub fired). *)
let annotate_fail_closed_stub json message =
  let escape s =
    let buf = Buffer.create (String.length s) in
    String.iter
      (function
        | '"' -> Buffer.add_string buf "\\\""
        | '\\' -> Buffer.add_string buf "\\\\"
        | '\n' -> Buffer.add_string buf "\\n"
        | c -> Buffer.add_char buf c)
      s;
    Buffer.contents buf
  in
  let field = Printf.sprintf "\"fail_closed\":\"%s\"" (escape message) in
  match String.rindex_opt json '}' with
  | None -> json
  | Some brace ->
      let rec rend j =
        if
          j > 0
          && (json.[j - 1] = ' ' || json.[j - 1] = '\t'
             || json.[j - 1] = '\n' || json.[j - 1] = '\r')
        then rend (j - 1)
        else j
      in
      let body_end = rend brace in
      let needs_comma =
        body_end > 0 && json.[body_end - 1] <> '{' && json.[body_end - 1] <> '['
      in
      let insert = (if needs_comma then "," else "") ^ field in
      String.sub json 0 body_end
      ^ insert
      ^ String.sub json body_end (String.length json - body_end)

type failure_phase =
  | Phase_io
  | Phase_parse
  | Phase_checked
  | Phase_planner
  | Phase_recursion
  | Phase_specialization
  | Phase_surface
  | Phase_bounded_auth

type compile_failure = {
  phase : failure_phase;
  code : string;
  span : Syntax.span;
  message : string;
}

let phase_name = function
  | Phase_io -> "io"
  | Phase_parse -> "parse"
  | Phase_checked -> "checked"
  | Phase_planner -> "planner"
  | Phase_recursion -> "recursion"
  | Phase_specialization -> "specialization"
  | Phase_surface -> "surface"
  | Phase_bounded_auth -> "bounded-auth"

let default_failure_span filename =
  {
    Syntax.start_pos = { filename; line = 1; column = 1 };
    end_pos = { filename; line = 1; column = 1 };
  }

let format_compile_failure (failure : compile_failure) =
  match failure.phase with
  | Phase_io -> failure.message
  | Phase_surface ->
      (* Preserve machine FE codes (E277x/E278x/…) in human CLI output so
         Surface/family refusals do not collapse to message-only text. *)
      if
        String.length failure.code >= 6
        && String.sub failure.code 0 5 = "CLOG-"
        && failure.code <> "CLOG-SURFACE"
      then
        Printf.sprintf "%s: %s: %s" failure.code
          (Syntax.string_of_span failure.span) failure.message
      else failure.message
  | Phase_parse | Phase_checked | Phase_planner | Phase_recursion
  | Phase_specialization | Phase_bounded_auth ->
      Printf.sprintf "%s: %s: %s" failure.code
        (Syntax.string_of_span failure.span) failure.message

let failure_origin = function
  | Phase_io | Phase_parse -> Cabol_backend.Diagnostic.Parser
  | Phase_checked -> Cabol_backend.Diagnostic.Typing
  | Phase_planner | Phase_recursion -> Cabol_backend.Diagnostic.Domain
  | Phase_specialization | Phase_surface | Phase_bounded_auth ->
      Cabol_backend.Diagnostic.Lowering

let compile_failure_diagnostics (failure : compile_failure) =
  let column value = max 0 (value - 1) in
  let primary =
    {
      Cabol_backend.Diagnostic.filename = failure.span.start_pos.filename;
      line_start = failure.span.start_pos.line;
      line_end = failure.span.end_pos.line;
      col_start = column failure.span.start_pos.column;
      col_end = column failure.span.end_pos.column;
    }
  in
  [
    Cabol_backend.Diagnostic.error ~code:failure.code ~message:failure.message
      ~primary ~origin:(failure_origin failure.phase) ~language_id:"cardalog"
      ~notes:
        [ Printf.sprintf "cardalog phase %s" (phase_name failure.phase) ]
      ();
  ]

(** Closed [cabol.family.diagnostic/v1] line: schema + code + span only.
    D-DIAG spans are protocol 1-based source columns from [failure.span]
    ([Span.make] requires values > 0). Backend [Diagnostic.loc] stays
    0-based via [compile_failure_diagnostics]. *)
let family_diagnostic_json (failure : compile_failure) =
  let line_start = failure.span.start_pos.line in
  let column_start = max 1 failure.span.start_pos.column in
  let line_end = failure.span.end_pos.line in
  let column_end = max 1 failure.span.end_pos.column in
  let code = failure.code in
  match
    Cabol_family_evidence.Family_diagnostic_cli.stderr_line ~code ~line_start
      ~column_start ~line_end ~column_end
  with
  | Some line -> line
  | None ->
      Yojson.Safe.to_string
        (`Assoc
           [
             ("schema", `String "cabol.family.diagnostic/v1");
             ("code", `String code);
             ( "span",
               `Assoc
                 [
                   ("line_start", `Int line_start);
                   ("column_start", `Int column_start);
                   ("line_end", `Int line_end);
                   ("column_end", `Int column_end);
                 ] );
           ])
      ^ "\n"

let phase_of_plan = function
  | Bounded_auth_plan.Parse -> Phase_parse
  | Bounded_auth_plan.Checked -> Phase_checked
  | Bounded_auth_plan.Planner -> Phase_planner
  | Bounded_auth_plan.Recursion -> Phase_recursion
  | Bounded_auth_plan.Specialization -> Phase_specialization
  | Bounded_auth_plan.Bounded_auth -> Phase_bounded_auth

let failure_of_structured_error (error : Bounded_auth_plan.structured_error) =
  {
    phase = phase_of_plan error.phase;
    code = error.code;
    span = error.span;
    message = error.message;
  }

type prepared_bounded_auth = {
  input_file : string;
  source : string;
  formatted_source : string;
  candidate : Bounded_auth_plan.candidate;
  compiled : Bounded_auth_cps.compiled;
  artifact : Bounded_auth_cps.artifact_view;
  metrics : Bounded_auth_cps.artifact_metrics;
  manifest : string;
  plan_evidence : string;
  explanation : string;
}

(* FAM-1: the JSON value/mode shapers retired with the bounded-auth
   manifest renderer. *)

(* L53 / LD-D2 bounded first step (defect campaign 2026-09-13): the ONE
   canonical general-route plan builder. Plan and compile both derive their
   printed evidence from the same compiled artifact: the plan prints
   exactly what compile lowers — the artifact identity (stamp, residual
   mode, byte counts, build fingerprint) — and invents no new evidence. *)
type general_plan = {
  input_file : string;
  stamp : string;
  residual_mode : string;
  uplc_bytes : int;
  compact_bytes : int;
  source_map_bytes : int;
  build_fingerprint : string;
}

let general_plan_of_artifact ~input_file (artifact : compile_artifact) :
    general_plan =
  { input_file;
    stamp = Backend.Backend_artifacts.cli_stamp_of_option artifact.residual_mode;
    residual_mode =
      (match artifact.residual_mode with
       | Some mode -> Backend.Backend_artifacts.string_of_residual_mode mode
       | None -> "none");
    uplc_bytes = String.length artifact.uplc_text;
    compact_bytes = String.length artifact.compact_uplc;
    source_map_bytes = String.length artifact.source_map;
    build_fingerprint = artifact.build_fingerprint }

let general_plan_stamp (plan : general_plan) : string = plan.stamp

let general_plan_render (plan : general_plan) : string =
  Printf.sprintf
    "file=%s\nroute=general\nstamp=%s\nresidual_mode=%s\nuplc_bytes=%d\ncompact_bytes=%d\nsource_map_bytes=%d\nbuild_fingerprint=%s\n"
    plan.input_file plan.stamp plan.residual_mode plan.uplc_bytes
    plan.compact_bytes plan.source_map_bytes plan.build_fingerprint

(* FAM-1: the bounded-auth plan/manifest/explain renderers are retired with
   the route (the lowering modules stay for direct tests). [plan],
   [check], [format], [explain] evidence for locked modules comes from
   the locked checker (LD-D2, item 4). *)
let narrowing_marker_line source =
  let rec go n = function
    | [] -> 1
    | line :: rest ->
        if Residual_sc_narrowing.is_marker line then n else go (n + 1) rest
  in
  go 1 (String.split_on_char '\n' source)

(* Q-R route landing (gap-closure 2026-10-04): the locked FC01 module
   surface. The base `check` route owns its acceptance (the locked fixture
   and the accepted-pending-route corpus rows flip from route-rejected to
   parsed-clean); every other command refuses with a final, located
   boundary naming the owning route — lowering stays closed (A6). *)
let locked_skeleton_line source =
  let rec go n = function
    | [] -> 1
    | line :: rest ->
        let trimmed = String.trim line in
        if trimmed <> "" && trimmed.[0] <> '%' && String.length trimmed >= 2
           && trimmed.[0] = ':' && trimmed.[1] = '-'
        then n
        else go (n + 1) rest
  in
  go 1 (String.split_on_char '\n' source)

let locked_route_failure ~input_file source =
  let line = locked_skeleton_line source in
  { phase = Phase_parse;
    code = "CLOG-LOCKED-ROUTE";
    span =
      { Syntax.start_pos = { filename = input_file; line; column = 1 };
        end_pos = { filename = input_file; line; column = 1 } };
    message =
      Printf.sprintf
        "locked-surface module program (its `:- module(...)` skeleton starts at \
         line %d); the locked route is `cardalog check`, `cardalog compile`, \
         `cardalog cost`, and `cardalog map` (general lowering, EP-F1 M2), and \
         this command is not on it"
        line }

let legacy_keyword_line (line : string) : bool =
  let t = String.lowercase_ascii (String.trim line) in
  String.length t >= 4
  && (String.sub t 0 4 = "fact"
     || (String.length t >= 9 && String.sub t 0 9 = "threshold")
     || (String.length t >= 9 && String.sub t 0 9 = "predicate")
     || (String.length t >= 6 && String.sub t 0 6 = "column"))

let legacy_line_surface (source : string) : bool =
  (* L51: shared line-sniffer. Deliberate edge-case unification: this
     sniffer previously missed a "pred<TAB>" declaration where the other
     two accepted it; the shared predicate accepts both spellings
     everywhere. *)
  if
    String.split_on_char '\n' source
    |> List.exists Syntax.looks_like_typed_declaration
  then false
  else String.split_on_char '\n' source |> List.exists legacy_keyword_line

(** FAM-1 (Phase-8, 2026-11-13): the locked module surface (Prolog
    directives) is the one forward surface. Every older surface retires
    with [CLOG-SURFACE-RETIRED] naming the forward form and never produces
    an artifact. *)
type retired_shape =
  | Retired_legacy
  | Retired_narrowing
  | Retired_typed
  | Retired_surface

let first_matching_line (predicate : string -> bool) (source : string) : int =
  let rec go n = function
    | [] -> 1
    | line :: rest -> if predicate line then n else go (n + 1) rest
  in
  go 1 (String.split_on_char '\n' source)

let classify_retired (source : string) : retired_shape =
  if legacy_line_surface source then Retired_legacy
  else if Surface.has_narrowing_header source then Retired_narrowing
  else if Family_ports.typed_shape source then Retired_typed
  else Retired_surface

let retired_shape_name = function
  | Retired_legacy -> "legacy line-oriented"
  | Retired_narrowing -> "narrowing"
  | Retired_typed -> "Mercury `pred ...` typed"
  | Retired_surface -> "residual line-oriented"

let retired_route_failure ~input_file source =
  let shape = classify_retired source in
  let line =
    match shape with
    | Retired_legacy -> first_matching_line legacy_keyword_line source
    | Retired_narrowing -> narrowing_marker_line source
    | Retired_typed ->
        first_matching_line Syntax.looks_like_typed_declaration source
    | Retired_surface -> 1
  in
  {
    phase = Phase_parse;
    code = "CLOG-SURFACE-RETIRED";
    span =
      { Syntax.start_pos = { filename = input_file; line; column = 1 };
        end_pos = { filename = input_file; line; column = 1 } };
    message =
      Printf.sprintf
        "the %s surface is retired; the locked module surface (Prolog \
         directives: `:- module/2`, `:- use_module/1`, `:- \
         export_validator/1`) is the one forward surface and the only \
         compiling route. Rewrite the program as a locked module; the \
         retired route never produces an artifact"
        (retired_shape_name shape);
  }

let failure_of_locked_error (error : Locked_surface.locked_error) =
  { phase =
      (match error.Locked_core.kind with
       | `Parse -> Phase_parse
       | `Checked -> Phase_checked);
    code = error.Locked_core.code;
    span = error.Locked_core.span;
    message = error.Locked_core.message }

let locked_check_ok ~input_file ~source = function
  | Error error -> Error (failure_of_locked_error error)
  | Ok summary ->
      Ok (Locked_surface.manifest_json ~input_file ~source summary)

let prepare_bounded_auth_structured_with ~requested_optimization:_ ~input_file =
  match read_file input_file with
  | Error message ->
      Error
        {
          phase = Phase_io;
          code = "CLOG-E-IO";
          span = default_failure_span input_file;
          message = Printf.sprintf "cannot read %S: %s" input_file message;
        }
  | Ok source when Locked_surface.has_module_skeleton source ->
      Error (locked_route_failure ~input_file source)
  | Ok source when Surface.has_narrowing_header source ->
      (* FAM-1: the narrowing route is retired (no artifact); the span
         still names the route-selecting prelude line. *)
      Error (retired_route_failure ~input_file source)
  | Ok source when legacy_line_surface source ->
      (* FAM-1: the legacy line route is retired (no artifact); the span
         still names the first legacy keyword line. *)
      Error (retired_route_failure ~input_file source)
  | Ok source -> (
      match Syntax.parse ~filename:input_file source with
      | Error parse_error ->
          (* R4-P1 (CLG-28): a canonical source declaring PARAM binders is
             not a typed-grammar file. Without this branch it would die in
             the typed parser with a misleading lower_snake_case complaint;
             it gets its own located route-boundary refusal instead: the
             default compile route does not lower the canonical parameter
             surface yet (accepted-pending-route, A6), the carrier itself is
             proven at the compile invocation (Surface.compile
             ~script_params), and the applied instance is the only
             deployable artifact (SUB-PARAM-1). *)
          (match Surface.parse source with
           | Ok prog when List.exists (function Surface.Param _ -> true | _ -> false) prog -> (
               match
                 List.find_map
                   (function Surface.Param { name; line } -> Some (name, line) | _ -> None)
                   prog
               with
               | Some (_name, line) ->
                   Error
                     {
                       phase = Phase_parse;
                       code = "CLOG-CANONICAL-PARAM";
                       span =
                         { Syntax.start_pos =
                             { filename = input_file; line; column = 1 };
                           end_pos = { filename = input_file; line; column = 1 };
                         };
                       message =
                         Printf.sprintf
                           "canonical PARAM declaration at line %d: cardalog \
                            compile does not lower the canonical parameter \
                            surface yet (accepted-pending-route, A6); the \
                            declared deployment fact compiles through the \
                            compile invocation with its bound script_params, \
                            and the applied instance is the only deployable \
                            artifact (SUB-PARAM-1)"
                           line;
                     }
               | None ->
                   Error
                     {
                       phase = Phase_parse;
                       code = "CLOG-LC2-E-PARSE";
                       span = parse_error.Syntax.span;
                       message = parse_error.Syntax.message;
                     })
           | _ ->
               (* Mirror Bounded_auth_plan.parse_error_result without double work. *)
               (match Bounded_auth_plan.build_structured ~filename:input_file source with
                | Error error -> Error (failure_of_structured_error error)
                | Ok _ ->
                    (* build should not succeed if parse failed; keep parse envelope. *)
                    Error
                      {
                        phase = Phase_parse;
                        code = "CLOG-LC2-E-PARSE";
                        span = parse_error.span;
                        message = parse_error.message;
                      }))
      | Ok _syntax ->
          (* FAM-1: the typed bounded-auth route is retired: a source that
             parses but is not a locked module never produces an artifact.
             The lowering modules stay for direct tests and installed API
             clients; the product route does not lower them. *)
          Error (retired_route_failure ~input_file source))

let prepare_bounded_auth_structured ~input_file =
  prepare_bounded_auth_structured_with ~requested_optimization:None ~input_file

let prepare_bounded_auth_with ~requested_optimization ~input_file =
  match prepare_bounded_auth_structured_with ~requested_optimization ~input_file with
  | Ok prepared -> Ok prepared
  | Error failure -> Error (format_compile_failure failure)

let prepare_bounded_auth ~input_file =
  prepare_bounded_auth_with ~requested_optimization:None ~input_file

let check_bounded_auth prepared = prepared.manifest
let format_bounded_auth prepared = prepared.formatted_source
let plan_bounded_auth prepared = prepared.plan_evidence
let explain_bounded_auth prepared = prepared.explanation
let map_bounded_auth prepared = prepared.artifact.source_map


(* Q-R route landing: the base check route. Locked modules run the locked
   checker (well-formedness against the locked register); every other
   source runs the bounded-auth preparation exactly as before, so no
   existing check outcome can change. *)
let check_route_structured ~input_file =
  match read_file input_file with
  | Error message ->
      Error
        {
          phase = Phase_io;
          code = "CLOG-E-IO";
          span = default_failure_span input_file;
          message = Printf.sprintf "cannot read %S: %s" input_file message;
        }
  | Ok source when Surface.has_narrowing_header source ->
      (* FAM-1: narrowing is retired; prepare retires every other
         non-locked shape. *)
      Error (retired_route_failure ~input_file source)
  | Ok source when Locked_surface.has_module_skeleton source ->
      locked_check_ok ~input_file ~source
        (Locked_surface.check_program ~filename:input_file source)
  | Ok _source -> (
      match prepare_bounded_auth_structured ~input_file with
      | Ok prepared -> Ok (check_bounded_auth prepared)
      | Error failure -> Error failure)

type bounded_runtime = Accept | Reject of string | Unsupported of string

let nonempty_detail fallback detail = if String.trim detail = "" then fallback else detail

let bounded_context signers =
  Fixture.to_script_context_data ~signatories:signers ~validity_lower:0
    (Fixture.Spending
       { tx_id = "cardalog-lc1a"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "cardalog-lc1a" })

let evaluate_bounded prepared signers =
  match Bounded_auth_cps.evaluate prepared.compiled (bounded_context signers) with
  | Backend.Eval_reference.Success (Backend.Eval_reference.VConst U.Unit) -> Accept
  | Backend.Eval_reference.Success _ -> Unsupported "reference evaluator returned non-unit success"
  | Backend.Eval_reference.Failure message ->
      Reject (nonempty_detail "reference evaluator returned a real failure" message)
  | Backend.Eval_reference.Unsupported message ->
      Unsupported (nonempty_detail "reference evaluator does not support this result" message)

let bounded_runtime_json = function
  | Accept -> obj [ field "status" (str "Accept"); field "detail" null ]
  | Reject message -> obj [ field "status" (str "Reject"); field "detail" (str message) ]
  | Unsupported message -> obj [ field "status" (str "Unsupported"); field "detail" (str message) ]

let signers_json signers = list (List.map str signers)

type bounded_auth_status =
  | Bounded_auth_accept
  | Bounded_auth_reject
  | Bounded_auth_unsupported

let bounded_auth_status = function
  | Accept -> Bounded_auth_accept
  | Reject _ -> Bounded_auth_reject
  | Unsupported _ -> Bounded_auth_unsupported

let eval_bounded_auth_with_status prepared signers =
  let runtime = evaluate_bounded prepared signers in
  (J.to_string (obj [ field "schema" (str "cardalog.lc1a.eval.v1");
                      field "route" (str "bounded-auth"); field "signers" (signers_json signers);
                      field "runtime" (bounded_runtime_json runtime) ]),
   bounded_auth_status runtime)

let eval_bounded_auth prepared signers =
  fst (eval_bounded_auth_with_status prepared signers)

let cost_bounded_auth_with_status prepared signers =
  let runtime = evaluate_bounded prepared signers in
  let metrics = prepared.metrics in
  (J.to_string (obj [ field "schema" (str "cardalog.lc1a.cost.v1");
                      field "route" (str "bounded-auth"); field "signers" (signers_json signers);
                      field "runtime" (bounded_runtime_json runtime);
                      field "cost_status" (str "Uncosted"); field "cpu" null; field "memory" null;
                      field "reason" (str "the in-tree evaluator is unmetered; no Cardano execution-unit meter was run");
                      field "artifacts" (obj [ field "pretty_uplc_bytes" (int metrics.pretty_bytes);
                        field "compact_uplc_bytes" (int metrics.compact_bytes);
                        field "source_map_bytes" (int metrics.source_map_bytes) ]) ]),
   bounded_auth_status runtime)

(* EP-F1 M2: the locked compile route. A locked module that lowers
   produces the same artifact shape as the bounded route; a module with
   an unlowerable goal refuses with the located CLOG-E31xx refusal. *)
type locked_prepared = {
  locked_input_file : string;
  locked_source : string;
  locked_artifacts : Backend.Backend_artifacts.t;
  locked_artifact : compile_artifact;
}

let failure_of_locked_lower (error : Locked_lower.error) =
  { phase = Phase_surface; code = error.code; span = error.span; message = error.message }

let compile_locked_structured ~requested_optimization ~input_file ~source =
  match Locked_lower.compile_with ?requested_optimization ~filename:input_file source with
  | Error error -> Error (failure_of_locked_lower error)
  | Ok compiled -> (
      match compiled.outcome.Backend.Compile.artifacts with
      | None ->
          Error
            {
              phase = Phase_surface;
              code = "CLOG-E3104";
              span = default_failure_span input_file;
              message = "backend returned no artifacts for the lowered locked module";
            }
      | Some artifacts -> (
          match (artifacts.uplc_compact_text, artifacts.source_map_v3) with
          | Some compact, Some source_map ->
              let source_map =
                if !Locked_lower.offered_policy = None then
                  Cabol_common.Check_policy.annotate_json source_map
                    compiled.policy
                else source_map
              in
              Ok
                { uplc_text = artifacts.uplc_text;
                  compact_uplc = compact;
                  source_map;
                  build_fingerprint = artifacts.build_fingerprint;
                  residual_mode = artifacts.residual_mode;
                  fail_closed_stub = compiled.fail_closed_stub;
                }
          | None, _ ->
              Error
                {
                  phase = Phase_surface;
                  code = "CLOG-E3104";
                  span = default_failure_span input_file;
                  message = "backend returned no compact UPLC for the lowered locked module";
                }
          | _, None ->
              Error
                {
                  phase = Phase_surface;
                  code = "CLOG-E3104";
                  span = default_failure_span input_file;
                  message = "backend returned no source map for the lowered locked module";
                }))

(* [None] when the file is not a locked module; [Error] when it is one
   but does not compile. *)
let prepare_locked_if_module ~input_file =
  match read_file input_file with
  | Error message ->
      Error
        {
          phase = Phase_io;
          code = "CLOG-E-IO";
          span = default_failure_span input_file;
          message = Printf.sprintf "cannot read %S: %s" input_file message;
        }
  | Ok source when not (Locked_surface.has_module_skeleton source) -> Ok None
  | Ok source -> (
      match Locked_lower.compile ~filename:input_file source with
      | Error error -> Error (failure_of_locked_lower error)
      | Ok compiled -> (
          match compiled.outcome.Backend.Compile.artifacts with
          | None ->
              Error
                {
                  phase = Phase_surface;
                  code = "CLOG-E3104";
                  span = default_failure_span input_file;
                  message = "backend returned no artifacts for the lowered locked module";
                }
          | Some artifacts -> (
              match (artifacts.uplc_compact_text, artifacts.source_map_v3) with
              | Some compact, Some source_map ->
                  let source_map =
                    if !Locked_lower.offered_policy = None then
                      Cabol_common.Check_policy.annotate_json source_map
                        compiled.policy
                    else source_map
                  in
                  let artifact =
                    { uplc_text = artifacts.uplc_text;
                      compact_uplc = compact;
                      source_map;
                      build_fingerprint = artifacts.build_fingerprint;
                      residual_mode = artifacts.residual_mode;
                      fail_closed_stub = None;
                    }
                  in
                  Ok
                    (Some
                       { locked_input_file = input_file;
                         locked_source = source;
                         locked_artifacts = artifacts;
                         locked_artifact = artifact;
                       })
              | _ ->
                  Error
                    {
                      phase = Phase_surface;
                      code = "CLOG-E3104";
                      span = default_failure_span input_file;
                      message =
                        "backend returned no compact UPLC or source map for the lowered locked module";
                    })))

let map_locked prepared = prepared.locked_artifact.source_map

let evaluate_locked prepared signers =
  match
    Backend.Eval_reference.evaluate_validator_with_data prepared.locked_artifacts
      (bounded_context signers)
  with
  | Backend.Eval_reference.Success (Backend.Eval_reference.VConst U.Unit) -> Accept
  | Backend.Eval_reference.Success _ -> Unsupported "reference evaluator returned non-unit success"
  | Backend.Eval_reference.Failure message ->
      Reject (nonempty_detail "reference evaluator returned a real failure" message)
  | Backend.Eval_reference.Unsupported message ->
      Unsupported (nonempty_detail "reference evaluator does not support this result" message)

let cost_locked_with_status prepared signers =
  let runtime = evaluate_locked prepared signers in
  let artifact = prepared.locked_artifact in
  (J.to_string (obj [ field "schema" (str "cardalog.locked.cost.v1");
                      field "route" (str "locked-surface"); field "signers" (signers_json signers);
                      field "runtime" (bounded_runtime_json runtime);
                      field "cost_status" (str "Uncosted"); field "cpu" null; field "memory" null;
                      field "reason" (str "the in-tree evaluator is unmetered; no Cardano execution-unit meter was run");
                      field "artifacts" (obj [ field "pretty_uplc_bytes" (int (String.length artifact.uplc_text));
                        field "compact_uplc_bytes" (int (String.length artifact.compact_uplc));
                        field "source_map_bytes" (int (String.length artifact.source_map)) ]) ]),
   bounded_auth_status runtime)

let cost_bounded_auth prepared signers =
  fst (cost_bounded_auth_with_status prepared signers)

type canonical_compiled =
  | Compiled_fc01 of Fc01_live_plan.candidate * Fc01_live_cps.compiled
  | Compiled_fc03 of Fc03_live_plan.candidate * Fc03_live_cps.compiled
  | Compiled_fc05 of Fc05_dispatch_plan.candidate * Fc05_dispatch_cps.compiled

(** The first 1-based line at which [actual] differs from [canonical]
    (including one file having more lines than the other). *)
let first_differing_line ~canonical ~actual : (int * string) option =
  let rec go n canonical_lines actual_lines =
    match (canonical_lines, actual_lines) with
    | [], [] -> None
    | canonical_line :: rest_c, actual_line :: rest_a ->
        if canonical_line <> actual_line then Some (n, actual_line)
        else go (n + 1) rest_c rest_a
    | [], actual_line :: _ -> Some (n, actual_line)
    | _ :: _, [] -> Some (n, "")
  in
  go 1
    (String.split_on_char '\n' canonical)
    (String.split_on_char '\n' actual)

(** The flagship canonical-source refusal: a LOCATED, explanatory boundary.

    The refusal itself is the honest boundary (the flagship route's plan and
    lowering are pinned to the retained canonical fixture program — it is a
    canonical-fixture compiler, not a general one), so the diagnostic says
    exactly that: which route was selected, which canonical file (and bytes)
    it accepts, the first line of the GIVEN source that differs, and which
    route compiles a modified policy instead. *)
let canonical_mismatch_message ~input_file ~flagship_name ~canonical_source
    ~canonical_filename (source : string) : string =
  let boundary =
    Printf.sprintf
      "the --flagship %s route accepts ONLY the retained canonical source \
       %s: this route's plan and lowering are pinned to that exact program, \
       so any edited source cannot take it. To compile a modified policy, \
       use the general route: cardalog compile FILE (no --flagship)"
      flagship_name canonical_filename
  in
  match first_differing_line ~canonical:canonical_source ~actual:source with
  | Some (line, actual_line) ->
      Printf.sprintf "%s:%d:1: canonical-source mismatch: %s First \
                      difference from %s is at line %d: %S"
        input_file line boundary canonical_filename line actual_line
  | None ->
      (* Byte-identical sources reach the checked-structure comparison; a
         mismatch there is an internal inconsistency, still located at the
         whole input file. *)
      Printf.sprintf "%s:1:1: canonical-source mismatch: %s (the source \
                      bytes match %s, but the checked semantic structure \
                      differs from the retained plan)"
        input_file boundary canonical_filename

let compile_canonical_checked ?requested_optimization ~input_file ~source ~checked_input flagship =
  match flagship with
  | Fc01 ->
      (match Fc01_live_plan.build () with
       | Error error -> Error (Fc01_live_plan.string_of_error error)
       | Ok plan ->
           if source <> Fc01_live_plan.canonical_source then
             Error (canonical_mismatch_message ~input_file ~flagship_name:"fc01"
                      ~canonical_source:Fc01_live_plan.canonical_source
                      ~canonical_filename:Fc01_live_plan.canonical_filename
                      source)
           else if semantic_checked_program checked_input <>
                   semantic_checked_program plan.checked_program then
             Error (canonical_mismatch_message ~input_file ~flagship_name:"fc01"
                      ~canonical_source:Fc01_live_plan.canonical_source
                      ~canonical_filename:Fc01_live_plan.canonical_filename
                      source)
           else
             (match Fc01_live_cps.compile_with ?requested_optimization plan with
              | Error error -> Error (Fc01_live_cps.string_of_error error)
              | Ok compiled -> Ok (Compiled_fc01 (plan, compiled))))
  | Fc03 ->
      (match Fc03_live_plan.build () with
       | Error error -> Error (Fc03_live_plan.string_of_error error)
       | Ok plan ->
           if source <> Fc03_live_plan.canonical_source then
             Error (canonical_mismatch_message ~input_file ~flagship_name:"fc03"
                      ~canonical_source:Fc03_live_plan.canonical_source
                      ~canonical_filename:Fc03_live_plan.canonical_filename
                      source)
           else if semantic_checked_program checked_input <>
                   semantic_checked_program plan.checked_program then
             Error (canonical_mismatch_message ~input_file ~flagship_name:"fc03"
                      ~canonical_source:Fc03_live_plan.canonical_source
                      ~canonical_filename:Fc03_live_plan.canonical_filename
                      source)
           else
             (match Fc03_live_cps.compile_with ?requested_optimization plan with
              | Error error -> Error (Fc03_live_cps.string_of_error error)
              | Ok compiled -> Ok (Compiled_fc03 (plan, compiled))))
  | Fc05 ->
      (match Fc05_dispatch_plan.build () with
       | Error error -> Error (Fc05_dispatch_plan.string_of_error error)
       | Ok plan ->
           if source <> Fc05_dispatch_plan.canonical_source then
             Error (canonical_mismatch_message ~input_file ~flagship_name:"fc05"
                      ~canonical_source:Fc05_dispatch_plan.canonical_source
                      ~canonical_filename:Fc05_dispatch_plan.canonical_filename
                      source)
           else if semantic_checked_program checked_input <>
                   semantic_checked_program plan.checked_program then
             Error (canonical_mismatch_message ~input_file ~flagship_name:"fc05"
                      ~canonical_source:Fc05_dispatch_plan.canonical_source
                      ~canonical_filename:Fc05_dispatch_plan.canonical_filename
                      source)
           else
             (match Fc05_dispatch_cps.compile_with ?requested_optimization plan with
              | Error error -> Error (Fc05_dispatch_cps.string_of_error error)
              | Ok compiled -> Ok (Compiled_fc05 (plan, compiled))))

let compile_canonical_file ?requested_optimization ~input_file flagship =
  match read_file input_file with
  | Error message -> Error (Printf.sprintf "cannot read %S: %s" input_file message)
  | Ok source ->
      (match parse_and_check ~filename:input_file source with
       | Error message -> Error message
       | Ok checked_input -> compile_canonical_checked ?requested_optimization ~input_file ~source ~checked_input flagship)

let compile_artifact ~input_file = function
  | Compiled_fc01 (plan, compiled) ->
      let artifact : Fc01_live_cps.artifact_view = Fc01_live_cps.artifacts compiled in
      (match rewrite_source_map_provenance ~canonical_sources:[ plan.filename ]
               ~actual_source:input_file artifact.source_map with
       | Error message -> Error message
       | Ok source_map ->
           Ok { uplc_text = artifact.uplc_text; compact_uplc = artifact.compact_uplc;
                source_map; build_fingerprint = artifact.build_fingerprint;
                residual_mode = Fc01_live_cps.residual_mode compiled;
                fail_closed_stub = None })
  | Compiled_fc03 (plan, compiled) ->
      let artifact : Fc03_live_cps.artifact_view = Fc03_live_cps.artifacts compiled in
      (match rewrite_source_map_provenance ~canonical_sources:[ plan.filename ]
               ~actual_source:input_file artifact.source_map with
       | Error message -> Error message
       | Ok source_map ->
           Ok { uplc_text = artifact.uplc_text; compact_uplc = artifact.compact_uplc;
                source_map; build_fingerprint = artifact.build_fingerprint;
                residual_mode = (Fc03_live_cps.metadata compiled).residual_mode;
                fail_closed_stub = None })
  | Compiled_fc05 (_plan, compiled) ->
      let artifact : Fc05_dispatch_cps.artifact_view = Fc05_dispatch_cps.artifacts compiled in
      (match rewrite_source_map_provenance
               ~canonical_sources:[ Fc05_dispatch_plan.canonical_filename;
                                    Fc05_claim_plan.canonical_filename;
                                    Fc05_cancel_plan.canonical_filename ]
               ~actual_source:input_file artifact.source_map with
       | Error message -> Error message
       | Ok source_map ->
           Ok { uplc_text = artifact.uplc_text; compact_uplc = artifact.compact_uplc;
                source_map; build_fingerprint = artifact.build_fingerprint;
                residual_mode = (Fc05_dispatch_cps.metadata compiled).residual_mode;
                fail_closed_stub = None })

(* Library/plan specialized compiler. CLI [compile --flagship] does not
   call this (GEN-8): it uses [compile_bounded_auth_structured]. *)
let compile_flagship_with ?requested_optimization ~input_file flagship =
  match compile_canonical_file ?requested_optimization ~input_file flagship with
  | Error message -> Error message
  | Ok compiled -> compile_artifact ~input_file compiled

let compile_flagship ~input_file __p1 =
  compile_flagship_with ~input_file __p1

(* FAM-1: the location shaper retired with the surface routes it served. *)

(** {1 R4-P1 — deployment sidecar binding (CLG-28, SUB-PARAM-1)}

    The canonical surface's [PARAM name/1.] declarations name the leading
    binders; the VALUES come only from the deployment sidecar referenced by
    [cardalog compile FILE --params SIDECAR]. This section binds that file
    against the source's declared names through the substrate contract
    ([Apply_params.parse_and_bind]: exact names, declaration order, Plutus
    Data CBOR values, fail-closed) and maps the substrate's located
    [BE-PARAM-*] diagnostics onto the CLI failure envelope with the
    sidecar's own primary location. *)

(** The canonical [PARAM name/1.] declarations of a source, in declaration
    order. Programs the canonical grammar cannot parse (typed, locked,
    residual-sc) declare no parameters on this route. *)
let declared_param_names (source : string) : string list =
  match Surface.parse source with
  | Ok prog ->
      List.filter_map
        (function Surface.Param { name; _ } -> Some name | _ -> None)
        prog
  | Error _ -> []

(* FAM-1: the PARAM sidecar binder and the surface-compile wrapper are
   retired with the routes they served ([Surface.compile] itself stays
   for direct tests and the family portfolio). The diagnostics mapper
   retired with the binder. *)
let code_check_route = "CLOG-E2840"

let failure_of_checked (error : Locked_core.locked_error) =
  {
    phase = Phase_surface;
    code = error.code;
    span = error.span;
    message = error.message;
  }

let span_of_policy ~filename (policy : Cabol_common.Check_policy.t) =
  (* D4 (lane 36 R3): the stored column is 0-based; cardalog Syntax
     positions are 1-based. *)
  let point file line column =
    let pos = { Syntax.filename = file; line; column = column + 1 } in
    { Syntax.start_pos = pos; end_pos = pos }
  in
  match
    List.find_map
      (fun (_, origin) ->
        match origin with
        | Cabol_common.Check_policy.Source { file; line; column } ->
            Some (point file line column)
        | Cabol_common.Check_policy.Command_line -> None)
      policy.suppressed
  with
  | Some span -> span
  | None -> default_failure_span filename

let directives_of ~filename source =
  if Locked_surface.has_module_skeleton source then
    match Locked_surface.check_program_typed ~filename source with
    | Error error -> Error (failure_of_checked error)
    | Ok typed -> Ok (Locked_surface.unchecked_directives ~filename typed)
  else
    match Locked_surface.scan_unchecked ~filename source with
    | Error error -> Error (failure_of_checked error)
    | Ok directives -> Ok directives

(* When the product compile already merged and warned, use that policy.
   Otherwise merge the source directives and warn once. *)
let policy_now ~filename source =
  match !Locked_lower.offered_policy with
  | Some policy -> Ok policy
  | None -> (
      match directives_of ~filename source with
      | Error _ as error -> error
      | Ok source_directives ->
          let policy =
            Cabol_common.Check_policy.merge
              ~cli:Cabol_common.Check_policy.empty_cli ~source:source_directives
          in
          Cabol_common.Check_policy.report policy;
          Ok policy)

let product_route source =
  if legacy_line_surface source then "legacy"
  else if Locked_surface.has_module_skeleton source then "locked"
  else if Surface.has_narrowing_header source then "narrowing"
  else if Family_ports.typed_shape source then "typed"
  else "surface"

let public_route source =
  if Family_ports.typed_shape source then "typed"
  else if Surface.has_narrowing_header source then "narrowing"
  else if legacy_line_surface source then "legacy"
  else "line"

let refusal_failure ~filename ~route policy =
  match Cabol_common.Check_policy.refusal ~route policy with
  | None -> None
  | Some message ->
      Some
        {
          phase = Phase_surface;
          code = code_check_route;
          span = span_of_policy ~filename policy;
          message;
        }

(* Lane 78 (predicate relocated lane 78r4): the effective policy when it
   suppresses a check class the bounded-auth port cannot drop ([None]
   when the port may compile). Same predicate [Family_ports] applies on
   its residual path; this copy reads the same private ambient offered
   policy instead of a [Family_ports] export, so the installed
   [Family_ports] interface keeps its approved digest. FAM-1: retired
   with the route (the guard keeps its E2840 precedence in
   [guard_route]). *)
(** Lane 48, narrowed lane 78r2 B1: the typed route honours
    [ledger-context] and [fault-guards] on its purpose-gated and
    dispatch paths ([Family_ports]) and refuses them with CLOG-E2840 on
    the fixed exact ports, so on the product route only a [purpose]
    suppression is refused here. Every other product route, and every
    public route, keeps the historical rule: any suppression is
    refused. *)
let product_typed_refusal ~filename ~route policy =
  if Cabol_common.Check_policy.class_on policy Cabol_common.Check_policy.Purpose then
    None
  else refusal_failure ~filename ~route policy

let prepare_check_policy ~where ~filename ~source cli =
  match directives_of ~filename source with
  | Error _ as error -> error
  | Ok source_directives ->
      let policy =
        Cabol_common.Check_policy.merge ~cli ~source:source_directives
      in
      let refusal =
        match where with
        | `Product when String.equal (product_route source) "locked" -> None
        | `Product when String.equal (product_route source) "typed" ->
            product_typed_refusal ~filename ~route:(product_route source)
              policy
        | `Product ->
            refusal_failure ~filename ~route:(product_route source) policy
        | `Public ->
            refusal_failure ~filename ~route:(public_route source) policy
      in
      Ok (policy, refusal)

let guard_route ~where ~filename ~route source =
  match policy_now ~filename source with
  | Error _ as error -> error
  | Ok policy -> (
      let refusal =
        match where with
        | `Product when String.equal route "typed" ->
            product_typed_refusal ~filename ~route policy
        | `Product | `Public ->
            refusal_failure ~filename ~route policy
      in
      match refusal with
      | Some failure -> Error failure
      | None -> Ok ())

let compile_bounded_auth_structured_with ~requested_optimization ~params_sidecar:_
    ~input_file =
  match read_file input_file with
  | Error message ->
      Error
        {
          phase = Phase_io;
          code = "CLOG-E-IO";
          span = default_failure_span input_file;
          message = Printf.sprintf "cannot read %S: %s" input_file message;
        }
  | Ok source ->
      if Locked_surface.has_module_skeleton source then
        (* EP-F1 M2: locked modules lower on the default route. *)
        compile_locked_structured ~requested_optimization ~input_file ~source
      else
        (* FAM-1: every older surface is retired (CLOG-SURFACE-RETIRED, no
           artifact). The guard keeps its --unchecked refusal precedence
           for direct callers (CLOG-E2840 names the retired route). *)
        match guard_route ~where:`Product ~filename:input_file ~route:(product_route source) source with
        | Error _ as error -> error
        | Ok () -> Error (retired_route_failure ~input_file source)

let compile_bounded_auth_structured ~(params_sidecar : string option) ~input_file =
  compile_bounded_auth_structured_with ~requested_optimization:None ~params_sidecar ~input_file

let compile_bounded_auth_with ~requested_optimization ~input_file =
  match compile_bounded_auth_structured_with ~requested_optimization ~params_sidecar:None ~input_file with
  | Ok artifact -> Ok artifact
  | Error failure -> Error (format_compile_failure failure)

let compile_bounded_auth ~input_file =
  compile_bounded_auth_with ~requested_optimization:None ~input_file

let public_failure ?span ?(phase = Phase_surface) ~input_file code message =
  { phase;
    code;
    span = Option.value span ~default:(default_failure_span input_file);
    message }

(* FAM-1: the per-route public lowerers (typed, narrowing, line) are
   retired with the `--source` profile they served. The lowering modules
   stay for direct tests. *)
let compile_public_structured_with ~requested_optimization:_ ~input_file ~output_file:_ =
  (* FAM-1: the public `--source` compile profile served only retired
     routes (typed, narrowing, line); it is retired wholesale. Locked
     modules publish through the default `cardalog compile -o --blueprint`
     route. The per-route lowerers stay for direct tests. *)
  match read_file input_file with
  | Error message ->
      Error
        (public_failure ~phase:Phase_io ~input_file "CLOG-E-IO"
           (Printf.sprintf "cannot read %S: %s" input_file message))
  | Ok source ->
      let failure = retired_route_failure ~input_file source in
      Error
        (public_failure ~phase:failure.phase ~span:failure.span ~input_file
           failure.code
           (failure.message
           ^ " The public `--source` compile profile is retired with the \
              routes it served; compile the locked module with `cardalog \
              compile`."))

(* [plan --flagship] retired with the flagship route (FAM-1); plain [plan]
   is served through [prepare_bounded_auth_structured] (item 4 serves
   locked modules there). *)

let compile_public_structured ~input_file ~output_file =
  compile_public_structured_with ~requested_optimization:None ~input_file ~output_file

let run_plan args =
  (* Ruling 25: plan accepts the shared -O LEVEL / --no-optimize spelling
     so map-fidelity checks can request O1; the default is unchanged. *)
  match Cabol_backend.Backend_config.extract_optimization_flags
          ~value_options:[ "--flagship" ] args with
  | Error (code, message) ->
      prerr_endline ("cardalog plan: " ^ message);
      code
  | Ok (_requested_optimization, rest) -> (
      match parse_flagship_args rest with
      | Error message -> report_error message
      | Ok (input_file, flagship) ->
          (* FAM-1: the flagship plan route is retired with the fixed exact
             ports it served (item 4's "retired with the route it served").
             The pinned lowerers stay for direct tests. *)
          ignore flagship;
          (match read_file input_file with
           | Error message ->
               report_error
                 (Printf.sprintf "cannot read %S: %s" input_file message)
           | Ok source ->
               let failure = retired_route_failure ~input_file source in
               report_error
                 (Printf.sprintf "%s: %s:%d:%d: %s" failure.code
                    failure.span.Syntax.start_pos.Syntax.filename
                    failure.span.Syntax.start_pos.Syntax.line
                    failure.span.Syntax.start_pos.Syntax.column
                    failure.message)))

module For_test = struct
  type decoded = Cabol_backend.Source_map_v3.decoded

  let decode_source_map = decode_source_map
  let rewrite_source_map_provenance = rewrite_source_map_provenance
  let source_map_site_status = source_map_site_status
  let semantic_checked_program = semantic_checked_program
  let require_source_map_locs = require_source_map_locs
  let reference_json = reference_json
  let candidate prepared = prepared.candidate
  let with_candidate prepared candidate = { prepared with candidate = candidate }
  let compiled prepared = prepared.compiled
end
