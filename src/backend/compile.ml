(** Pure Cardano UPLC backend service entry point.

    Phase B: full §2.2 sequence reusing [cabol.cps] / [cabol.uplc]
    (counter reset → field admit → CPS opt → CPS WF → codegen →
    structural pre → UPLC opt → structural post → optional semantic
    validate → print → optional source maps → artifacts).

    Effect boundary: no pluc, no costing, no evaluation, no filesystem. *)

open Cabol_cps

module Phase_timings = Cabol_common.Phase_timings

type compile_outcome = {
  artifacts : Backend_artifacts.t option;
  diagnostics : Diagnostic.t list;
}

(* ------------------------------------------------------------------ *)
(* Per-call isolation (process-global counters + serialize)             *)
(* ------------------------------------------------------------------ *)

(** Name/span supplies remain process-global today
    ([Transform_utils.var_counter], [Uplc_ast.name_counter],
    [Span_tree_enhanced.span_counter]). True per-call supplies need a
    CPS/UPLC threading redesign. Interim safety: the shared compiler-state
    lock serializes every [compile_from_cps] body so a reset cannot interleave with [fresh_*] increments.

    See [lode/language-family/m2/glm-wave3/NAME-SUPPLY-IMPL.md]. *)
let reset_per_call_state () =
  Transform_utils.reset_var_counter ();
  Cabol_uplc.Span_tree_enhanced.reset_span_counter ();
  Cabol_uplc.Uplc_ast.reset_names ();
  Cabol_uplc.Optimize.clear_span_keeper_decls ()

(** Default-off continuation statistics (lane 42 W1): with
    [CABOL_DEBUG_CONT_STATS=1], each pipeline stage reports one
    [cont-stats stage ...] line with the term size. Normal builds
    (flag unset) only pay one environment lookup per call. *)
let cont_stats_enabled () =
  Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_CONT_STATS" = Some "1"

let note_cps_stage name level (prog : Cps_ast.program) =
  if cont_stats_enabled () then
    Printf.eprintf "cont-stats stage %s level=%s cps_nodes=%d\n%!" name
      (Cabol_common.Optimization_level.to_string level)
      (Cps_sweep.cps_node_count prog.body)

let note_uplc_stage name level term =
  if cont_stats_enabled () then
    Printf.eprintf "cont-stats stage %s level=%s uplc_nodes=%d\n%!" name
      (Cabol_common.Optimization_level.to_string level)
      (Cabol_uplc.Uplc_ast.node_count term)

(* ------------------------------------------------------------------ *)
(* BE-E010 — TSelect rejection under [No_fields] (ADR-039)             *)
(* ------------------------------------------------------------------ *)

(** Stable diagnostic for a [Cps_ast.TSelect] under [No_fields].

    New frontends must lower field access before CPS (or supply
    [Cabol_fields]); BE-E010 is defence-in-depth for hand-built /
    deserialized CPS that still carries hierarchical selects. *)
let error_be_e010 ?(language_id : string option) ~(field : string) () :
    Diagnostic.t =
  Diagnostic.error ~code:"BE-E010"
    ~message:
      (Printf.sprintf
         "field selection (TSelect .%s) is not admitted under No_fields; \
          lower fields before CPS or use Cabol_fields"
         field)
    ~origin:Diagnostic.Backend ?language_id
    ~help:
      "New language frontends always use Backend_input.No_fields \
       (ADR-039). CABOL supplies precomputed Field_analysis.field_info \
       via Cabol_fields."
    ()

(** Collect selected fields and their nearest enclosing source location.
    The location is an argument to each subtree visit, so a located sibling
    cannot attribute later unlocated terms. *)
let collect_tselect_fields (prog : Cps_ast.program) =
  let rec walk primary acc = function
    | Cps_ast.TLocated (loc, term) ->
        let primary : Diagnostic.loc =
          { filename = loc.filename; line_start = loc.line_start;
            line_end = loc.line_end; col_start = loc.col_start;
            col_end = loc.col_end }
        in
        walk (Some primary) acc term
    | Cps_ast.TValue _ | Cps_ast.TVar _ | Cps_ast.TError _ -> acc
    | Cps_ast.TLet (_, a, b) | Cps_ast.TLetCont (_, _, a, b) ->
        walk primary (walk primary acc a) b
    | Cps_ast.TApp (fn, args) ->
        List.fold_left (walk primary) (walk primary acc fn) args
    | Cps_ast.TContApp (_, args) | Cps_ast.TPrimApp (_, args, _) ->
        List.fold_left (walk primary) acc args
    | Cps_ast.TIf (condition, yes, no) ->
        walk primary (walk primary (walk primary acc condition) yes) no
    | Cps_ast.TSelect (inner, field) ->
        walk primary ((field, primary) :: acc) inner
    | Cps_ast.TConstr (_, fields) ->
        List.fold_left (walk primary) acc fields
    | Cps_ast.TCase (s, branches) ->
        List.fold_left (walk primary) (walk primary acc s) branches
    | Cps_ast.THalt term -> walk primary acc term
  in
  List.rev (walk None [] prog.body)

(** Admit [field_strategy]: under [No_fields], any [TSelect] yields hard
    [BE-E010] errors. Returns the field_info to feed codegen (empty when
    [No_fields] and clean). *)
let admit_field_strategy ~(language_id : string option)
    (strategy : Backend_input.field_strategy) (prog : Cps_ast.program) :
    Field_analysis.field_info * Diagnostic.t list =
  match strategy with
  | Backend_input.Cabol_fields info -> (info, [])
  | Backend_input.No_fields ->
      let fields = collect_tselect_fields prog in
      if fields = [] then (Field_analysis.empty_field_info, [])
      else
        let diags =
          List.map
            (fun (field, primary) ->
              { (error_be_e010 ?language_id ~field ()) with Diagnostic.primary })
            fields
        in
        (Field_analysis.empty_field_info, diags)

(* ------------------------------------------------------------------ *)
(* Diagnostic mapping helpers                                          *)
(* ------------------------------------------------------------------ *)
let language_id_of (input : Backend_input.t) : string option =
  match input.language_id with
  | "" -> None
  | id -> Some id

(** IR-routed frontend ids (Wave P0): [Backend_input.language_id]
    remains the optimizer route id — every IR compile arrives as
    ["cardano-ir"] ([Cardano_ir_lower.compile] documents why), while
    the legacy CABOL CPS route arrives as ["cabol"]. The gates below
    recognise the full IR-routed set so a hand-built input carrying
    a frontend id (tests, direct CPS callers) gets the same
    optimisation behaviour it would have had as ["cardano-ir"]:
    round-trips on for IR routes, off for legacy ["cabol"]; outline
    rescue on for both. *)
let ir_sibling_language_ids =
  [
    "pascard"; "adabasic"; "cardalog"; "karda"; "cardaql"; "uplc-c";
    "spada"; "forthano"; "lamada"; "linada"; "adatalk"; "obj-uplc";
  ]

let data_roundtrips_for = function
  | Some "cardano-ir" -> true
  | Some id -> List.mem id ir_sibling_language_ids
  | None -> false

let allow_outline_for = function
  | Some "cardano-ir" | Some "cabol" -> true
  | Some id -> List.mem id ir_sibling_language_ids
  | None -> false

let cps_wf_diagnostics ~language_id (check : Cps_validator.result) :
    Diagnostic.t list =
  (* Source-name errors have already been diagnosed before IR construction.
     A free variable in generated CPS indicates an internal error. *)
  let one issue =
    let message = Cps_validator.string_of_issue issue in
    match issue with
    | Cps_validator.FreeVar (v, _) ->
        Diagnostic.error
          ~code:"BE-CPS-WF"
          ~message:
            (Printf.sprintf "Free variable in CPS (compiler bug): %s" v)
          ~origin:Diagnostic.Backend ?language_id
          ~notes:
            [
              "CPS well-formedness failed after optimize; this is a \
               frontend/compiler bug, not a user program error.";
            ]
          ()
    | Cps_validator.FfiTarget _ ->
        Diagnostic.error ~code:"BE-FFI-TARGET" ~message
          ~origin:Diagnostic.Backend ?language_id ()
    | _ ->
        Diagnostic.error ~code:"BE-CPS-WF" ~message
          ~origin:Diagnostic.Backend ?language_id
          ~notes:
            [
              "CPS well-formedness failed after optimize; this is a \
               frontend/compiler bug, not a user program error.";
            ]
          ()
  in
  List.map one check.errors

(* Ruling 1 (lane 91 r10): the depth ladder ended still over the
   evaluator's nesting limit (e.g. CABOL CU-229). There is no artifact:
   a located backend refusal naming the measured depth and the limit,
   so the compile fails loudly instead of emitting a term the
   evaluator cannot load. Languages locate it at their input file the
   way they locate every backend error. *)
let depth_limit_diagnostic ~language_id ~optimization ~input_file program_term =
  Diagnostic.error ~code:"BE-UPLC-DEPTH"
    ~primary:
      {
        Diagnostic.filename = input_file;
        line_start = 1;
        line_end = 1;
        col_start = 1;
        col_end = 1;
      }
    ~message:
      (Printf.sprintf
         "UPLC program nesting depth %d exceeds the pinned evaluator limit %d after %s optimization and semantics-preserving rescue shaping; refusing instead of emitting an artifact the evaluator cannot load"
         (Cabol_uplc.Optimize.program_nesting_depth program_term)
         Cabol_uplc.Optimize.max_encodable_program_depth
         (Cabol_common.Optimization_level.to_string optimization))
    ~origin:Diagnostic.Backend ?language_id ()

let structural_issue_to_diag ~language_id ~phase ~severity issue =
  let code =
    match severity with
    | `Error -> "BE-UPLC-STRUCT"
    | `Warning -> "BE-UPLC-STRUCT-W"
  in
  let msg =
    Printf.sprintf "[%s] %s" phase
      (Cabol_uplc.Structural_validator.string_of_structural_issue issue)
  in
  match severity with
  | `Error ->
      Diagnostic.error ~code ~message:msg ~origin:Diagnostic.Backend
        ?language_id ()
  | `Warning ->
      Diagnostic.warning ~code ~message:msg ~origin:Diagnostic.Backend
        ?language_id ()

let structural_diagnostics ~language_id ~phase
    (result : Cabol_uplc.Structural_validator.structural_result) :
    Diagnostic.t list =
  let errs =
    List.map
      (structural_issue_to_diag ~language_id ~phase ~severity:`Error)
      result.errors
  in
  let warns =
    List.map
      (structural_issue_to_diag ~language_id ~phase ~severity:`Warning)
      result.warnings
  in
  errs @ warns

let semantic_diagnostics ~language_id errors =
  List.map
    (fun err ->
      Diagnostic.error ~code:"BE-UPLC-SEM"
        ~message:(Cabol_uplc.Validator.string_of_validation_error err)
        ~origin:Diagnostic.Backend ?language_id ())
    errors

let source_map_diagnostic ~language_id
    (source_map_error : Source_map_v3_reader.error) =
  Diagnostic.error ~code:source_map_error.code
    ~message:
      ("source map does not describe the emitted UPLC: "
      ^ source_map_error.message)
    ~origin:Diagnostic.Backend ?language_id ()

let primary_source_path (input : Backend_input.t) : string =
  match input.source_files with
  | { path; _ } :: _ when path <> "" -> path
  | _ -> "unknown"

(* ------------------------------------------------------------------ *)
(* Print + optional source map                                         *)
(* ------------------------------------------------------------------ *)

let origin_matches_source (input : Backend_input.t) (loc : Cabol_common.Ast.loc) =
  List.exists (fun (source : Backend_input.source_file) ->
    source.path <> "" && source.path = loc.filename) input.source_files

(** The low-level UPLC printer accepts provenance without a source inventory.
    Apply the backend's exact filename boundary before passing nodes to it. *)
let qualified_map_term input term =
  let open Cabol_uplc.Uplc_ast in
  let rec walk = function
    | TLocated (loc, body) ->
        let body = walk body in
        if origin_matches_source input loc then TLocated (loc, body) else body
    | Lambda (name, body) -> Lambda (name, walk body)
    | Apply (fn, arg) -> Apply (walk fn, walk arg)
    | Delay body -> Delay (walk body)
    | Force body -> Force (walk body)
    | Constr (tag, fs) -> Constr (tag, List.map walk fs)
    | Case (c, bs) -> Case (walk c, List.map walk bs)
    | (Var _ | Constant _ | Builtin _ | Error) as term -> term
  in
  walk term

(** The O3 name->loc table: explicit declaration facts win per name;
    qualified optimized CPS bindings fill missing names. The map printer
    below consumes the whole table; the beta2 span keeper takes only the
    explicit keys (see step 8). *)
let loc_map_for ~(input : Backend_input.t)
    ~(optimized_cps : Cps_ast.program) : (string * Cabol_common.Ast.loc) list
    =
  let loc_map =
    match input.source_map_locs with
    | Some locs -> locs.loc_map
    | None -> []
  in
  let explicit = Hashtbl.create (List.length loc_map) in
  List.iter (fun (name, _) -> Hashtbl.replace explicit name ()) loc_map;
  let derived =
    Add_locations_enhanced.cps_binding_locations optimized_cps.body
    |> List.filter (fun (name, (loc : Cabol_common.Ast.loc)) ->
        not (Hashtbl.mem explicit name) && origin_matches_source input loc)
  in
  loc_map @ derived

(** Print UPLC text and optional source-map v3 JSON. Explicit declaration
    facts win per name; qualified optimized CPS bindings fill missing names.
    Occurrence queues remain explicit: node provenance carries derived uses. *)
let print_uplc ~(config : Backend_config.t) ~(input : Backend_input.t)
    ~(optimized_cps : Cps_ast.program)
    (uplc_prog : Cabol_uplc.Uplc_ast.program) :
    string * string option * string option =
  let allow_ffi, allow_ext = Foreign_ffi.gate_for_target config.target in
  let allow_v2 = Foreign_ffi.gate_for_target_v2 config.target in
  let uplcrane = Backend_config.is_uplcrane_target config.target in
  let compact =
    if uplcrane then
      Cabol_uplc.Uplc_pp.string_of_program_compact_gated
        ~allow_uplcrane_ffi:allow_ffi ~allow_uplcrane_ext:allow_ext ~allow_uplcrane_v2:allow_v2 uplc_prog
    else Cabol_uplc.Uplc_pp.string_of_program_compact uplc_prog
  in
  if uplcrane then (compact, Some compact, None)
  else if config.emit_source_map then
    let use_locs, synthetic_names, output_file =
      match input.source_map_locs with
      | Some locs ->
          let tbl = Hashtbl.create (List.length locs.use_site_names) in
          List.iter (fun k -> Hashtbl.replace tbl k ()) locs.use_site_names;
          (locs.use_locs, tbl, locs.output_file)
      | None ->
          ([], Hashtbl.create 1, primary_source_path input ^ ".uplc")
    in
    let loc_map = loc_map_for ~input ~optimized_cps in
    let uplc_text, enhanced =
      Cabol_uplc.Span_final_complete.generate_complete ~pretty:config.pretty
        ~use_locs ~loc_map ~synthetic_names (qualified_map_term input uplc_prog.term)
    in
    let mappings =
      Cabol_uplc.Span_final_complete.enhanced_to_source_map enhanced
    in
    let input_file = primary_source_path input in
    let map_json =
      Cabol_uplc.Source_map_v3_writer.generate ~input_file ~output_file ~mappings
    in
    (uplc_text, Some compact, Some map_json)
  else
    let uplc_text =
      if config.pretty then
        Cabol_uplc.Uplc_pp.string_of_program uplc_prog
      else compact
    in
    (uplc_text, Some compact, None)

let fingerprint_of (uplc_text : string) : string =
  Digest.to_hex (Digest.string uplc_text)

(* ------------------------------------------------------------------ *)
(* Outcome constructors (BE-006 invariant)                             *)
(* ------------------------------------------------------------------ *)

let outcome_error diags : compile_outcome =
  (* Defence: never return artifacts with Error diagnostics. *)
  { artifacts = None; diagnostics = diags }

let outcome_ok ~(artifacts : Backend_artifacts.t)
    (diags : Diagnostic.t list) : compile_outcome =
  if Diagnostic.has_error diags then outcome_error diags
  else { artifacts = Some artifacts; diagnostics = diags }

(* ------------------------------------------------------------------ *)
(* Main entry                                                          *)
(* ------------------------------------------------------------------ *)

(** Default-off artifact-gate kill switch (lane 42 R7): with
    [CABOL_DEBUG_NO_GATE=1] the continuation-sharing artifact gate is
    skipped and the swept pipeline's artifacts are returned as-is
    (bisection against [CABOL_DEBUG_NO_SWEEP=1], which yields the
    unswept pipeline). Normal builds are unaffected. *)
let gate_disabled_by_env () =
  Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_NO_GATE" = Some "1"

(** Lane-42 R8 forced swept-pipeline failure (S3 test hook): with
    [CABOL_DEBUG_SWEEP_FAIL=1] the unsuppressed (swept) pipeline
    refuses with an error diagnostic; with [=raise] it raises instead.
    Suppressed (plain) runs are unaffected, so cells can force the
    swept path to fail and check the gate still emits the plain
    pipeline's result. Default-off; normal builds are unaffected. *)
let sweep_fail_mode () = Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_SWEEP_FAIL"

let sweep_suppressed_here () =
  !Cps_sweep.sweep_suppressed_by_flag
  || Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_NO_SWEEP" = Some "1"

let forced_sweep_refusal language_id : compile_outcome =
  outcome_error
    [
      Diagnostic.error ~code:"BE-SWEEP-FORCED"
        ~message:
          "CABOL_DEBUG_SWEEP_FAIL forced the swept pipeline to refuse \
           (lane-42 R8 test hook); the artifact gate keeps the plain \
           pipeline's result"
        ~origin:Diagnostic.Backend ?language_id ();
    ]

(** Exact flat size in bytes of a complete final program: the byte
    length of the same bytes the CLI writes (its flat payload comes
    from [pluc --output-format flat]), measured with the bit-exact
    encoder ([Cabol_uplc.Flat_encode], validated byte-for-byte
    against pluc on the 212-case battery). [None] when the program is
    unencodable (fail-closed), or on any internal anomaly (never on
    compiler-produced terms). The encoder models the flat codec
    bit-for-bit but NOT pluc's nesting-depth rejection: three survey
    programs encode in the gate (plain 4562/12549 bytes) while pluc
    rejects the plain variant ("Term nesting too deep in flat
    encode"); the gate then keeps the swept variant (2267/4335),
    which pluc accepts and which values-identical (see the R8
    report). Those three are measured cases, not a general guarantee
    that a selected program satisfies pluc's depth limit. *)
let exact_flat_bytes (prog : Cabol_uplc.Uplc_ast.program) : int option =
  match
    (try
       Cabol_uplc.Flat_encode.encode_program prog.version prog.term
     with _ -> None)
  with
  | None -> None
  | Some bytes -> Some (Bytes.length bytes)

(** Lane-42 R8 artifact gate. Guarantee (with the gate enabled):
    for every program, the emitted UPLC is either the plain
    pipeline's output, or the swept output when both encode and the
    swept encoding is strictly smaller. [CABOL_DEBUG_NO_GATE=1]
    bypasses the comparison by design and returns the swept
    pipeline's result unchecked. The plain pipeline is byte-identical
    to main when the sweep shares nothing (S2: the sweep returns its
    input tree physically unchanged with zero shares, codegen
    emit-once is gated on the [shared_k_] prefix, and the guard
    re-check never fires on guard-passing input) -- except on CardaLog
    gate programs, where the purpose-shape gate itself emits
    [shared_k_clog_join_*] join binders through the plain pipeline
    (lane 67r2), so the prefix is no longer sweep-only there. Hence the
    flat size never exceeds main's wherever main's size is measurable
    (both variants pluc-encodable): the encoder is byte-exact against
    pluc there (212-case battery; every survey firing cross-checked,
    0 kept-larger). Where main's artifact exceeds pluc's nesting
    limit (unmeasurable, undeployable via the CLI flat path), the
    encoder still yields bytes and the gate keeps the swept variant,
    which pluc accepts and which is values-identical (3 measured
    survey programs, not a general guarantee that a selected program
    satisfies pluc's depth limit). The gate decides on flat bytes
    only; it does not bound CPU, memory, fee, or latency. Fee can
    rise when a size win is smaller than the added execution cost.

    The swept pipeline runs first (unchanged behavior, including its
    diagnostics and stderr). When it shares at least one group
    ([Cps_sweep.sweep_last_shared] > 0), the pipeline reruns
    with the sweep suppressed ([sweep_suppressed_by_flag], reset
    afterwards) and the two COMPLETE final programs are compared by
    exact encoded bytes: the swept variant is kept only when both
    encode and [swept_bytes < plain_bytes]; every other case (either
    variant unencodable, encoder [None], an in-process exception, a
    compile error or refusal in either pipeline) keeps the plain
    (unswept) variant. An external timeout or kill of the compiler
    process cannot trigger this in-process fallback. Either kept
    outcome is numbering-identical to a standalone run of its mode
    (each run resets per-call state at entry), and source maps stay
    consistent with the kept variant because whole outcomes are
    swapped. Only programs where the sweep fires pay the second
    pipeline. *)
let gate_pick_winner first second =
  let log decision =
    if cont_stats_enabled () then
      Printf.eprintf "cont-stats gate decision=%s\n%!" decision
  in
  match (first.artifacts, second.artifacts) with
  | Some swept_arts, Some plain_arts -> (
      let swept_len =
        exact_flat_bytes
          swept_arts.Backend_artifacts.uplc_program
      in
      let plain_len =
        exact_flat_bytes plain_arts.Backend_artifacts.uplc_program
      in
      match (swept_len, plain_len) with
      | Some s, Some p when s < p ->
          log (Printf.sprintf "swept flat=%d plain=%d" s p);
          first
      | Some s, Some p ->
          log (Printf.sprintf "plain flat=%d swept=%d" p s);
          second
      | _ ->
          (* Either variant unencodable: fail closed to plain. *)
          log "plain(unencodable)";
          second)
  | _ ->
      (* Either pipeline failed or refused: the result is what the
         unswept pipeline alone gives (the plain outcome, success or
         error, never the swept one). *)
      log "plain(pipeline-failed)";
      second

(** Unlocked body of [compile_from_cps]. Caller holds the shared
    [Transform_utils] compiler-state lock. *)
let compile_once ?requested_optimization ?size_rescue_threshold (config : Backend_config.t)
    (input : Backend_input.t) : compile_outcome =
  (* 0–1. Reset process-global name/span counters for this call. *)
  reset_per_call_state ();

  let language_id = language_id_of input in
  let diags_acc : Diagnostic.t list ref = ref [] in
  let add ds = diags_acc := !diags_acc @ ds in

  (* 2. Refuse a target this backend cannot compile.

     Every ScriptContext walk here assumes the V3 shape — one argument,
     Constr 0 [TxInfo, Redeemer, ScriptInfo], datum inside the Spending
     variant. A V1/V2 script is applied to two or three arguments with a
     different context record, so admitting one would not be a flag change
     but a second set of walks. Refusing by name here means a frontend can
     carry whatever its source declared and get one honest error, rather than
     each frontend inventing its own refusal. *)
  let uplcrane_target =
    Backend_config.is_uplcrane_target config.Backend_config.target
  in
  let allow_ffi, allow_ext = Foreign_ffi.gate_for_target config.target in
  let allow_v2 = Foreign_ffi.gate_for_target_v2 config.target in
  let target_diags =
    match config.Backend_config.target with
    | Backend_config.Cardano_uplc_v3 | Backend_config.Uplcrane_v1
    | Backend_config.Uplcrane_v1_ext | Backend_config.Uplcrane_v2 ->
        []
    | other ->
        [ Diagnostic.error ~code:"BE-E011"
            ~message:
              (Printf.sprintf
                 "%s is not supported; this backend compiles Plutus V3 only"
                 (Backend_config.string_of_target other))
            ~notes:
              [ "V3 passes a single ScriptContext argument, with the datum \
                 inside the Spending variant of ScriptInfo; V1 and V2 pass \
                 the datum and redeemer as separate arguments." ]
            ~help:"declare Plutus V3 in the source, or target a V3 ledger"
            ~origin:Diagnostic.Backend ?language_id ()
        ]
  in
  if target_diags <> [] then outcome_error target_diags
  else

  (* 3. Admit field strategy (BE-E010 under No_fields). *)
  let field_info, field_diags =
    admit_field_strategy ~language_id input.field_strategy input.program
  in
  if field_diags <> [] then outcome_error field_diags
  else
    (* 3b. R4-P0 script parameters — binder-order law (design review §2a
       option i-a): declared script parameters must equal the LEADING
       entries of the program's entry binders. With no declaration this
       compiles exactly as before R4-P0. *)
    let declared = config.Backend_config.script_params in
    let binder_diags =
      if declared = [] then []
      else
        Apply_params.check_declared_binders ?language_id ~declared
          ~entry_binders:input.program.params
          ()
    in
    if binder_diags <> [] then outcome_error binder_diags
    else
      (* 3c. Audit-mode honesty: a declared-but-unvalued parameter keeps
         the full curried form, which is NOT deployable — warn with the
         unvalued names before any compilation work. *)
      let audit_warning =
        if declared = [] || Apply_params.all_valued declared then []
        else
          [
            Diagnostic.warning ~code:"BE-PARAM-AUDIT"
              ~message:
                (Printf.sprintf
                   "declared-unvalued script parameter(s) %s: emitting the \
                    curried audit form, which is not deployable — apply all \
                    parameters from the deployment sidecar; the applied \
                    instance is the only deployable artifact"
                   (String.concat ", " (Apply_params.unvalued_names declared)))
              ~notes:
                [
                  "Parameter values are deployment configuration (sidecar), \
                   never source text; the applied instance's hash is the \
                   deployment hash (hash-after-apply).";
                ]
              ~origin:Diagnostic.Backend ?language_id ();
          ]
      in
      add audit_warning;
    (* 4. CPS optimize at configured level.

       Residual artifacts that ship WITHOUT a source map are force-raised
       to O3 at minimum. This is a deliberate, documented policy — not a
       silent override: constant residuals only fold at O3+, and at O1 a
       residual would walk a constant list on chain to recompute an
       answer the compiler already knew (commit 922c07a0 measured a
       CardaLog sample at 2,421 → 814 bytes). Mapped routes are exempt
       because O3's CSE and eta reduction rewrite the very bindings a
       source map refers to (12 suites asserted exact map structure).

       The raise is now honest: whenever the effective level exceeds the
       request, a BE-OPT-FORCE info diagnostic documents it and the
       artifact stamps the level actually used. *)
    let explicit_request = requested_optimization in
    let requested_optimization =
      Option.value explicit_request ~default:config.optimization
    in
    let optimization =
      match (explicit_request, config.residual_mode, config.emit_source_map) with
      | Some level, _, _ -> level
      | None, Some Backend_artifacts.Residual, false ->
          Cabol_common.Optimization_level.at_least
            Cabol_common.Optimization_level.O3 config.optimization
      | None, _, _ -> config.optimization
    in
    let opt_diags =
      if Cabol_common.Optimization_level.rank optimization
         > Cabol_common.Optimization_level.rank requested_optimization then
        [
          Diagnostic.info ~code:"BE-OPT-FORCE"
            ~message:
              (Printf.sprintf
                 "residual artifact without source map forces optimization \
                  %s (requested %s): constant residuals fold only at O3+, \
                  and O3 rewrites bindings a source map refers to — mapped \
                  routes are exempt"
                 (Cabol_common.Optimization_level.to_string optimization)
                 (Cabol_common.Optimization_level.to_string
                    requested_optimization))
            ~origin:Diagnostic.Backend ?language_id ();
        ]
      else []
    in
    add opt_diags;
    note_cps_stage "cps-in" optimization input.program;
    let final_prog =
      Phase_timings.with_phase Phase_timings.Cps_optimize (fun () ->
        Optimize.optimize_at_level optimization input.program)
    in
    note_cps_stage "post-cps-opt" optimization final_prog;

    (* 5. CPS well-formedness (always on). *)
    let cps_check =
      Phase_timings.with_phase Phase_timings.Cps_wf (fun () ->
        Cps_validator.validate_program_gated ~allow_uplcrane_ffi:allow_ffi
          ~allow_uplcrane_ext:allow_ext ~allow_uplcrane_v2:allow_v2 final_prog)
    in
    let cps_diags = cps_wf_diagnostics ~language_id cps_check in
    if cps_diags <> [] then outcome_error cps_diags
    else
      (* 6. UPLC codegen (Plutus V3 / UPLC 1.1.0). *)
      let uplc_prog_or_err =
        Phase_timings.with_phase Phase_timings.Codegen (fun () ->
          try
            Ok
              (Cabol_uplc.Codegen_textual
               .generate_validator_program_with_field_info field_info
                 final_prog.params final_prog.body)
          with
        | Failure msg ->
            Error
              [
                Diagnostic.error ~code:"BE-CODEGEN" ~message:msg
                  ~origin:Diagnostic.Backend ?language_id
                  ~help:"internal compiler error — please report"
                  ();
              ]
        | Invalid_argument msg ->
            Error
              [
                Diagnostic.error ~code:"BE-INTERNAL"
                  ~message:
                    ("internal compiler error in UPLC codegen: " ^ msg)
                  ~origin:Diagnostic.Backend ?language_id
                  ~help:"internal compiler error — please report"
                  ();
              ]
        | Assert_failure _ as exn ->
            Error
              [
                Diagnostic.error ~code:"BE-INTERNAL"
                  ~message:
                    ("internal compiler error in UPLC codegen: "
                    ^ Printexc.to_string exn)
                  ~origin:Diagnostic.Backend ?language_id
                  ~help:"internal compiler error — please report"
                  ();
              ]
        | Purpose_gate.Purpose_gate_error msg ->
            Error
              [
                Diagnostic.error ~code:"BE-INTERNAL"
                  ~message:
                    ("internal compiler error in UPLC codegen: " ^ msg)
                  ~origin:Diagnostic.Backend ?language_id
                  ~help:"internal compiler error — please report"
                  ();
              ]
        | exn ->
            Error
              [
                Diagnostic.error ~code:"BE-INTERNAL"
                  ~message:
                    ("internal compiler error in UPLC codegen: "
                    ^ Printexc.to_string exn)
                  ~origin:Diagnostic.Backend ?language_id
                  ~help:"internal compiler error — please report"
                  ();
              ])
      in
      match uplc_prog_or_err with
      | Error diags -> outcome_error diags
      | Ok uplc_prog ->
          note_uplc_stage "post-codegen" optimization uplc_prog.term;
          (* 6b. R4-P0 parameter application — substitute the declared
             leading binders with the sidecar's raw Data values as
             constants, PRE-optimize, so constant folding treats the
             parameters as constants and the emitted instance is the
             deployable artifact (hash-after-apply). The binder-order law
             was checked at 3b, so the leading binders are exactly the
             declared parameters; arity is defence-in-depth here. *)
          let uplc_prog_or_applied =
            if declared = [] || not (Apply_params.all_valued declared) then
              Ok uplc_prog (* audit form: full curried shape *)
            else
              let values =
                List.filter_map
                  (fun (p : Backend_config.script_param) -> p.sp_data)
                  declared
              in
              match Apply_params.apply_leading uplc_prog ~values with
              | Ok applied -> Ok applied
              | Error message ->
                  Error
                    [
                      Diagnostic.error ~code:"BE-PARAM-ARITY" ~message
                        ~origin:Diagnostic.Backend ?language_id ();
                    ]
          in
          match uplc_prog_or_applied with
          | Error diags -> outcome_error diags
          | Ok uplc_prog ->
              (* 7. Structural validate pre-opt. *)
          let pre =
            Phase_timings.with_phase Phase_timings.Uplc_pre_validate
              (fun () ->
                 Cabol_uplc.Structural_validator
                 .validate_program_structure_gated
                   ~allow_uplcrane_ffi:allow_ffi
                   ~allow_uplcrane_ext:allow_ext ~allow_uplcrane_v2:allow_v2 uplc_prog)
          in
          let pre_diags =
            structural_diagnostics ~language_id ~phase:"pre-opt" pre
          in
          add pre_diags;
          if pre.errors <> [] then outcome_error !diags_acc
          else
            (* 8. UPLC optimize. The beta2 span keeper gets the explicit
               source-declaration keys of the O3 name->loc table (a
               subset of [loc_map_for]: derived optimized-CPS bindings
               are excluded). Only explicit declaration spans can die in
               a beta2 inline — derived spans ride on lowered-node
               provenance, so their binders need no keeper and the other
               four languages (whose beta2 redexes bind only derived
               temps) are untouched. Without map facts the set is empty
               and the keeper pre-pass is inert, so mapless outputs are
               trivially identical to the keeper-less run. *)
            let span_keeper_decls =
              match input.source_map_locs with
              | Some locs -> List.map fst locs.loc_map
              | None -> []
            in
            (* ADDENDUM 6(2) (user decision 2026-11-17): -O1 keeps
               full source maps for every language. The former
               pascard-only O1 reduction prepass (beta/fold/case/share,
               72568a583 + 2b1de2dc7) is removed: O1 runs its native
               identity+deadbind pipeline on the frontend term, so no
               node the source map pins is absorbed before mapping. The
               -O1 cost cap is met by lowering work in the frontend
               instead of optimizer cleanup. *)
            (* Lane 91 r9b (R2-B2) + ruling 1 (lane 91 r10):
               nesting-depth guard. Sub-O2 levels run no depth
               compression, so a long goal chain can come out deeper
               than the pinned evaluator loads (its O2/O3 twin compresses
               below it). Terms at or under the limit return physically
               unchanged, so every encodable program in every language
               keeps byte-identical output; only over-limit terms climb
               the rescue ladder, and only where the unguarded term
               cannot load at all. When the ladder ends still over the
               limit, the compile refuses (BE-UPLC-DEPTH) instead of
               emitting an unloadable term. *)
            let level_term, rescued_opt =
              Phase_timings.with_phase Phase_timings.Uplc_optimize
                (fun () ->
                  Cabol_uplc.Optimize.set_span_keeper_decls span_keeper_decls;
                  Fun.protect
                    ~finally:Cabol_uplc.Optimize.clear_span_keeper_decls
                    (fun () ->
                      let level_term =
                        Cabol_uplc.Optimize.optimize_at_level
                          ~data_roundtrips:(data_roundtrips_for language_id)
                          ~uplcrane_mode:uplcrane_target
                          ?size_rescue_threshold
                          optimization uplc_prog.term
                      in
                      ( level_term,
                        if uplcrane_target then Some level_term
                        else
                          Cabol_uplc.Optimize.ensure_encodable_depth
                            ~allow_outline:(allow_outline_for language_id)
                            ~pre_opt:uplc_prog.term level_term )))
            in
            let finish optimized_term =
              note_uplc_stage "post-uplc-opt" optimization optimized_term;
              let uplc_prog =
                { uplc_prog with Cabol_uplc.Uplc_ast.term = optimized_term }
              in

              (* 9. Structural validate post-opt. *)
              let post =
                Phase_timings.with_phase Phase_timings.Uplc_post_validate
                  (fun () ->
                     Cabol_uplc.Structural_validator
                     .validate_program_structure_gated
                       ~allow_uplcrane_ffi:allow_ffi
                       ~allow_uplcrane_ext:allow_ext ~allow_uplcrane_v2:allow_v2 uplc_prog)
              in
              let post_diags =
                structural_diagnostics ~language_id ~phase:"post-opt" post
              in
              add post_diags;
              if post.errors <> [] then outcome_error !diags_acc
              else
                (* 10. Optional semantic UPLC validate. *)
                let sem_fail =
                  Phase_timings.with_phase Phase_timings.Semantic_validate
                    (fun () ->
                       if not config.validate_semantics then false
                       else
                         match
                           Cabol_uplc.Validator.validate_program_gated
                             ~allow_uplcrane_ffi:allow_ffi
                             ~allow_uplcrane_ext:allow_ext ~allow_uplcrane_v2:allow_v2 uplc_prog
                         with
                         | Cabol_uplc.Validator.Valid -> false
                         | Cabol_uplc.Validator.Invalid errors ->
                             add (semantic_diagnostics ~language_id errors);
                             true)
                in
                if sem_fail then outcome_error !diags_acc
                else
                  (* 11–12. Print / optional source maps / artifact. *)
                  let uplc_text, uplc_compact_text, source_map_v3 =
                    Phase_timings.with_phase Phase_timings.Print (fun () ->
                      print_uplc ~config ~input ~optimized_cps:final_prog
                        uplc_prog)
                  in
                  let source_map_error =
                    match source_map_v3 with
                    | None -> None
                    | Some source_map -> (
                        match
                          Source_map_v3_reader.validate_generated_text
                            ~generated_text:uplc_text source_map
                        with
                        | Ok _ -> None
                        | Error error -> Some error)
                  in
                  (match source_map_error with
                  | Some error ->
                      outcome_error
                        (!diags_acc
                        @ [ source_map_diagnostic ~language_id error ])
                  | None ->
                      let structural_report :
                          Backend_artifacts.structural_report =
                        {
                          pre_opt_ok = pre.errors = [];
                          post_opt_ok = post.errors = [];
                          messages =
                            List.map Diagnostic.to_string
                              (List.filter
                                 (fun d ->
                                   d.Diagnostic.code = "BE-UPLC-STRUCT"
                                   || d.Diagnostic.code = "BE-UPLC-STRUCT-W")
                                 !diags_acc);
                        }
                      in
                      let script_params_info =
                        if declared = [] then None
                        else
                          Some
                            {
                              Backend_artifacts.params_digest =
                                Apply_params.digest declared;
                              params_names =
                                Apply_params.declared_names declared;
                              params_mode =
                                if Apply_params.all_valued declared then
                                  Backend_artifacts.Params_applied
                                else Backend_artifacts.Params_audit;
                            }
                      in
                      let artifacts : Backend_artifacts.t =
                        {
                          uplc_program = uplc_prog;
                          uplc_text;
                          uplc_compact_text;
                          source_map_v3;
                          structural_report;
                          build_fingerprint = fingerprint_of uplc_text;
                          residual_mode = config.residual_mode;
                          effective_optimization = optimization;
                          script_params_info;
                        }
                      in
                      outcome_ok ~artifacts !diags_acc)
            in
            (* Ruling 1 (lane 91 r10): the ladder ended still over the
               limit — no artifact exists, so the compile refuses loudly
               (BE-UPLC-DEPTH) instead of emitting a term the evaluator
               cannot load. The diagnostic is backend-wide; each
               language locates it at its input file the way it
               locates every backend error. *)
            (match rescued_opt with
            | Some optimized_term -> finish optimized_term
            | None ->
                add
                  [
                    depth_limit_diagnostic ~language_id ~optimization
                      ~input_file:(primary_source_path input)
                      level_term;
                  ];
                outcome_error !diags_acc)

(** Gated body of [compile_from_cps]: the swept pipeline runs first;
    when it shares ([Cps_sweep.sweep_last_shared] > 0) and the
    gate is enabled, the pipeline reruns with the sweep suppressed and
    the exact-size winner is kept ([gate_pick_winner]). When the swept
    pipeline fails, refuses, or raises in-process, the plain pipeline
    still runs and its result is returned (the result is always what
    the unswept pipeline alone gives). An external timeout or kill of
    the compiler process cannot trigger this in-process fallback.
    Runs under the compiler-state lock held by [compile_from_cps], so
    the suppression flag cannot leak to a concurrent compile. *)
let compile_from_cps_body ?requested_optimization ?size_rescue_threshold (config : Backend_config.t)
    (input : Backend_input.t) : compile_outcome =
  let run_plain () =
    let t0 = Unix.gettimeofday () in
    Cps_sweep.sweep_suppressed_by_flag := true;
    Fun.protect
      ~finally:(fun () ->
        Cps_sweep.sweep_suppressed_by_flag := false)
      (fun () ->
        let second = compile_once ?requested_optimization ?size_rescue_threshold config input in
        let dt = Unix.gettimeofday () -. t0 in
        (if cont_stats_enabled () then
           Printf.eprintf "cont-stats gate rerun_s=%.3f\n%!" dt);
        second)
  in
  let run_swept () =
    match sweep_fail_mode () with
    | Some mode when not (sweep_suppressed_here ()) ->
        if mode = "raise" then
          raise
            (Failure "CABOL_DEBUG_SWEEP_FAIL=raise (lane-42 R8 test hook)")
        else forced_sweep_refusal (language_id_of input)
    | _ -> compile_once ?requested_optimization ?size_rescue_threshold config input
  in
  (* An in-process raise in the swept pipeline means the result is
     whatever the plain pipeline gives (its outcome, or its own
     exception, exactly as the unswept pipeline alone). An external
     timeout or kill cannot land here. A plain-pipeline exception
     propagates. *)
  let first, fell_back =
    try (run_swept (), false) with _ -> (run_plain (), true)
  in
  if fell_back then begin
    (if cont_stats_enabled () then
       Printf.eprintf "cont-stats gate decision=plain(swept-raised)\n%!");
    first
  end else
    match first.artifacts with
    | None ->
        (* The swept pipeline failed or refused (or the forced-failure
           hook fired): run the plain pipeline and return its result,
           whatever it is. *)
        (if cont_stats_enabled () then
           Printf.eprintf "cont-stats gate decision=plain(swept-failed)\n%!");
        run_plain ()
    | Some _ ->
        if gate_disabled_by_env () then first
        else if !Cps_sweep.sweep_last_shared <= 0 then first
        else gate_pick_winner first (run_plain ())

(** Coded internal-compiler-error outcome (Wave P0): an unexpected
    raise anywhere in the backend becomes a [BE-INTERNAL] diagnostic
    with the report-request [help] and the exception rendered by
    [Printexc.to_string], so intermittent faults (e.g. a fresh-worker
    [Stack_overflow] before JIT warmup) are diagnosable from the
    diagnostic alone instead of a bare "unexpected exception". *)
let internal_error_outcome ?(language_id : string option) message :
    compile_outcome =
  outcome_error
    [
      Diagnostic.error ~code:"BE-INTERNAL"
        ~message:("internal compiler error: " ^ message)
        ~origin:Diagnostic.Backend ?language_id
        ~help:"internal compiler error — please report"
        ();
    ]

let compile_from_cps ?requested_optimization ?size_rescue_threshold (config : Backend_config.t)
    (input : Backend_input.t) : compile_outcome =
  (* Serialize concurrent in-process compiles so process-global name
     supplies are not interleaved. Unlock on every exit path (success
     or exception). Full per-call supplies remain a future redesign. *)
  let attempt () =
    Transform_utils.with_compiler_state_lock (fun () ->
        compile_from_cps_body ?requested_optimization ?size_rescue_threshold
          config input)
  in
  try
    (* Fresh-worker stack-boundary retry (M-3): deepest first
       compiles sit right at the V8 worker stack limit before JIT
       warmup and intermittently raised [Stack_overflow] (~1/15,
       obj-uplC auction checked) while warm compiles passed. The
       stack unwinds to here and the lock releases via [Fun.protect]
       before the single retry; a second overflow falls through to
       the [exn] handler below and is reported by name. *)
    (try attempt () with Stack_overflow -> attempt ())
  with
  | Failure msg -> internal_error_outcome ?language_id:(language_id_of input) msg
  | Invalid_argument msg ->
      internal_error_outcome ?language_id:(language_id_of input) msg
  | Assert_failure _ as exn ->
      internal_error_outcome ?language_id:(language_id_of input)
        (Printexc.to_string exn)
  | Purpose_gate.Purpose_gate_error msg ->
      internal_error_outcome ?language_id:(language_id_of input) msg
  | exn ->
      internal_error_outcome ?language_id:(language_id_of input)
        (Printexc.to_string exn)
