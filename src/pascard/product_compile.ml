(* PasCard product compiler: singular locked v2 source route →
    [Compile.compile_from_cps] (lane 88 r26: the retired host-AST route
    moved to the test-only pascard_legacy_regression library).

    Gate 3 + C01 steps 1–5+: product track produces UPLC without the CABOL
    surface frontend. Source compilation has one locked route; no v1/RD
    fallback, no host-AST entry. *)

open Cabol_backend

let language_id = "pascard"

(* W5 / PASC-6 freeze stamp (matches examples/pascard/AUDIT-FREEZE.md). *)
let language_version = "0.1.0-rc1"


(** Minimal always-accept CPS via [Cps_builder] (safe under [No_fields]). *)
let smoke_program () : Cabol_cps.Cps_ast.program =
  Cps_builder.c00_accept ~name:"PasCard-smoke" ()

(** Build [Backend_input.t] for a PasCard program.

    Purpose is the typed kernel ADT ([Script_context.Spending] by default).
    C01 step 1: spending-purpose metadata stamp on the compile path. *)
let make_input
    ?(purpose = Some Cabol_kernel.Script_context.Spending)
    (program : Cabol_cps.Cps_ast.program) : Backend_input.t =
  {
    program;
    source_files = [];
    field_strategy = No_fields;
    language_id;
    language_version;
    purpose;
    source_map_locs = None;
  }

(** Host-side spending view stub (KERN-002a) for docs/tests.

    [Spending.of_purpose Spending] — [is_stub = true], empty out-ref
    placeholders. Not yet attached to CPS; metadata only for C01 fixtures. *)
let default_spending_view () : Cabol_kernel.Spending.spending_view =
  match
    Cabol_kernel.Spending.of_purpose Cabol_kernel.Script_context.Spending
  with
  | Ok view -> view
  | Error _ ->
      (* [of_purpose Spending] is total by construction (see kernel tests). *)
      failwith "PasCard.default_spending_view: of_purpose Spending failed"


let default_config () : Backend_config.t =
  let c = Backend_config.default () in
  {
    c with
    language_id;
    language_version;
    compiler_version = "pascard-dev";
    deterministic_seed = "pascard-smoke";
    (* PASC-5: emit source-map v3 skeleton (empty locs tables ok). *)
    emit_source_map = true;
  }

(** Compile the C00-style smoke program through the pure backend.

    Returns the full [Compile.compile_outcome]. Callers (tests) assert
    [artifacts = Some _] and no [Error]-severity diagnostics. *)
let compile_smoke_with ?requested_optimization ?config () : Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let input = make_input (smoke_program ()) in
  Compile.compile_from_cps ?requested_optimization config input

(* -------------------------------------------------------------------------- *)
(* Host-AST fixtures (Gate 3 deepen)                                          *)
(* -------------------------------------------------------------------------- *)

let compile_smoke ?config __p1 =
  compile_smoke_with ?config __p1





(** FAM-1 (lane 88 r22, ADDENDUM 12(3)(7)): only the locked surface ships.
    Every source that is not the locked surface refuses at the product
    route with ONE plain located [PASC-SURFACE-RETIRED] diagnostic naming
    the locked forward form, and never produces an artifact. Legacy,
    nongoal, Menhir script-record and canonical v2 shapes all fold into
    this one refusal — no older route compiles. *)
let surface_retire_code = "PASC-SURFACE-RETIRED"

let surface_retire_message : string =
  "older PasCard surface is not supported; write the locked surface \
   instead: `uses PlutusV3;` with `plutus v3;`, typed `params`, and entry \
   casts - see examples/pascard/README.md for the supported shape"

let surface_retire_diagnostics ~filename : Diagnostic.t list =
  [
    Diagnostic.error ~code:surface_retire_code
      ~message:surface_retire_message
      ~primary:
        { filename; line_start = 1; line_end = 1; col_start = 1; col_end = 2 }
      ~origin:Diagnostic.Parser ~language_id ();
  ]

(** A route other than the locked surface. [None] means the locked
    compiler owns [src] and may apply unchecked classes; [Some "retired"]
    refuses [--unchecked] classes first with [PASC-CHECK-ROUTE] (the policy
    refusal precedes the retirement, as documented). Lexer-free: the locked
    predicate ([Ep_compile.is_locked_surface], lenient over lex errors per
    R16) is the whole classifier — every other source retires. *)
let non_locked_route ~filename:_ src =
  if Ep_compile.is_locked_surface src then None else Some "retired"

let switch_diagnostic (err : Ep_lex.error) =
  Diagnostic.error ~code:"PASC-CHECK-CLASS" ~message:err.message
    ~origin:Diagnostic.Parser ~language_id
    ~primary:(Ep_syntax.to_loc err.at) ()

(** The route refusal points at the source directive that suppresses a
    class, or at the input file point for a command-line-only
    suppression. *)
let refusal_diagnostic ~filename policy message =
  let open Cabol_common.Check_policy in
  let primary =
    match
      List.find_map
        (fun (_, origin) ->
          match origin with
          | Source directive ->
              (* D4 (lane 36 R3): the stored column is 0-based;
                 Diagnostic locs are 1-based. *)
              Some
                {
                  Diagnostic.filename = directive.file;
                  line_start = directive.line;
                  line_end = directive.line;
                  col_start = directive.column + 1;
                  col_end = directive.column + 2;
                }
          | Command_line -> None)
        policy.suppressed
    with
    | Some primary -> primary
    | None ->
        {
          Diagnostic.filename;
          line_start = 1;
          line_end = 1;
          col_start = 1;
          col_end = 2;
        }
  in
  Diagnostic.error ~code:"PASC-CHECK-ROUTE" ~message ~origin:Diagnostic.Lowering
    ~language_id ~primary ()

let resolve_check_policy ~filename src cli =
  match Ep_lex.compiler_switches ~file:filename src with
  | Error lex -> Error (switch_diagnostic lex)
  | Ok source ->
      let policy = Cabol_common.Check_policy.merge ~cli ~source in
      let refusal =
        match non_locked_route ~filename src with
        | None -> None
        | Some route -> Cabol_common.Check_policy.refusal ~route policy
      in
      Ok (policy, refusal)

let compile_source_v2_with ?requested_optimization ?config ?purpose ?(filename = "<input>") ?output_file
    ?(params_sidecar : (string * string) option) ?check_policy
    (src : string) : Compile.compile_outcome =
  let stop_or_policy =
    match check_policy with
    | Some policy -> (
        match non_locked_route ~filename src with
        | None -> Ok policy
        | Some route -> (
            match Cabol_common.Check_policy.refusal ~route policy with
            | None -> Ok policy
            | Some message -> Error (refusal_diagnostic ~filename policy message)))
    | None -> (
        match
          resolve_check_policy ~filename src Cabol_common.Check_policy.empty_cli
        with
        | Error diag -> Error diag
        | Ok (policy, Some message) ->
            Cabol_common.Check_policy.report policy;
            Error (refusal_diagnostic ~filename policy message)
        | Ok (policy, None) ->
            Cabol_common.Check_policy.report policy;
            Ok policy)
  in
  match stop_or_policy with
  | Error diag -> { artifacts = None; diagnostics = [ diag ] }
  | Ok policy ->
  (* Singular v2 owner continues below. [policy] is the merged check
     policy. The locked compiler is the only route that lowers it.
     D2 (user decision 2026-11-05) keys off the effective level
     (requested, else the config the backend compiles with, else the
     O3 backend default): at default/O3 the D2-eligible kind probes
     drop, at -O0/-O1/-O2 every named check stays. *)
  let level =
    match requested_optimization with
    | Some level -> level
    | None -> (
        match config with
        | Some c -> c.Cabol_backend.Backend_config.optimization
        | None -> Cabol_common.Optimization_level.default)
  in
  let policy = Cabol_common.Check_policy.with_d2_for_level level policy in
  (* ADDENDUM 12(3)(7): the locked compiler is the only route. A locked
     source compiles with the Ep compiler (which binds the program's own
     PAS-26 script parameters from the sidecar); every other source
     refuses with the single located retirement diagnostic — no artifact,
     no fallback, no params-sidecar arity question. *)
  if Ep_compile.is_locked_surface src then
    Ep_compile.compile_source_with ?requested_optimization ?config ?purpose
      ?params_sidecar ~filename ?output_file ~check_policy:policy src
  else
    {
      artifacts = None;
      diagnostics = surface_retire_diagnostics ~filename;
    }

let compile_source_v2 ?config ?purpose ?filename ?output_file ?params_sidecar
    ?check_policy __p1 =
  compile_source_v2_with ?config ?purpose ?filename ?output_file ?params_sidecar
    ?check_policy __p1

let compile_source_with ?requested_optimization ?config ?purpose ?params_sidecar
    ?check_policy (src : string) =
  compile_source_v2_with ?requested_optimization ?config ?purpose ?params_sidecar
    ?check_policy src

(** Static admission check — no backend compile / no UPLC emit.

    The locked surface checks with the Ep compiler; every other source
    refuses with the single located retirement diagnostic. *)
let compile_source ?config ?purpose ?params_sidecar ?check_policy __p1 =
  compile_source_with ?config ?purpose ?params_sidecar ?check_policy __p1

let check_source ?(filename = "<input>") (src : string) : Diagnostic.t list =
  match
    resolve_check_policy ~filename src Cabol_common.Check_policy.empty_cli
  with
  | Error diag -> [ diag ]
  | Ok (policy, Some message) ->
      [ refusal_diagnostic ~filename policy message ]
  | Ok _ ->
      if Ep_compile.is_locked_surface src then
        Ep_compile.check_source ~filename src
      else surface_retire_diagnostics ~filename

(** Syntax-only parse result for the one forward surface. Private to the
    product unit: the public facade ([Pascard]) does not re-export it, and
    the shipped executable binds it locally against this unit's private CMI. *)
type parsed_current =
  | Parsed_locked of Ep_syntax.program
        (** Locked-surface program ([Ep_parse], syntax only). *)

(** Parse [src] syntax-only with the locked owner. A locked source parses
    with [Ep_parse] (its located parse diagnostic is final — no typing,
    lowering, or backend compile runs here); every other source refuses
    with the single located retirement diagnostic. *)
let parse_source ?(filename = "<input>") (src : string) :
    (parsed_current, Diagnostic.t list) result =
  match
    resolve_check_policy ~filename src Cabol_common.Check_policy.empty_cli
  with
  | Error diag -> Error [ diag ]
  | Ok (policy, Some message) ->
      Error [ refusal_diagnostic ~filename policy message ]
  | Ok _ ->
      if Ep_compile.is_locked_surface src then
        Result.map
          (fun p -> Parsed_locked p)
          (Ep_compile.parse_source ~filename src)
      else Error (surface_retire_diagnostics ~filename)

let check_file (path : string) : Diagnostic.t list =
  match
    try Ok (In_channel.with_open_text path In_channel.input_all) with
    | Sys_error msg -> Error msg
  with
  | Error msg ->
      [
        Diagnostic.error ~code:"PC-PARSE" ~message:msg ~language_id
          ~origin:Diagnostic.Parser ();
      ]
  | Ok src -> check_source ~filename:path src

let compile_file_with ?requested_optimization ?config ?purpose ?output_file
    ?(params_sidecar : (string * string) option) ?check_policy
    (path : string) : Compile.compile_outcome =
  match
    try Ok (In_channel.with_open_text path In_channel.input_all) with
    | Sys_error msg -> Error msg
  with
  | Error msg ->
      {
        artifacts = None;
        diagnostics =
          [
            Diagnostic.error ~code:"PC-PARSE" ~message:msg
              ~language_id ~origin:Diagnostic.Parser
              ~primary:
                {
                  Diagnostic.filename = path;
                  line_start = 1;
                  line_end = 1;
                  col_start = 1;
                  col_end = 2;
                }
              ();
          ];
      }
  | Ok src ->
      compile_source_v2_with ?requested_optimization ?config ?purpose ~filename:path ?output_file
        ?params_sidecar ?check_policy src

let compile_file ?config ?purpose ?output_file ?params_sidecar ?check_policy __p1 =
  compile_file_with ?config ?purpose ?output_file ?params_sidecar ?check_policy __p1


let json_escape (s : string) : string =
  let buf = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let residual_project_three_axes_cps
    ?(name = "PasCard-project-three-axes")
    ?(deadline_lower_bound = 500) ?(lovelace_need = 5) () :
    Cabol_cps.Cps_ast.program =
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  (* Lovelace descent: a fresh continuation chain (names prefixed [k_lv_…],
     disjoint from the redeemer and deadline chains) that re-projects [ctx]
     into the TxInfo fee field and accepts iff [lovelace_need ≤ have]. This
     whole chain becomes the success branch of the deadline [TIf]. *)
  let lovelace_descent =
    Cps_builder.letcont sp "k_lv_ctx_uc" [ "pair" ]
      (Cps_builder.letcont sp "k_lv_sc_snd" [ "fields" ]
         (Cps_builder.letcont sp "k_lv_head_txinfo" [ "txinfo" ]
            (Cps_builder.letcont sp "k_lv_ti_uc" [ "ti_pair" ]
               (Cps_builder.letcont sp "k_lv_ti_snd" [ "ti_fields" ]
                  (Cps_builder.letcont sp "k_lv_tail1" [ "after_inputs" ]
                     (Cps_builder.letcont sp "k_lv_tail2"
                        [ "after_refinputs" ]
                        (Cps_builder.letcont sp "k_lv_tail3"
                           [ "after_outputs" ]
                           (Cps_builder.letcont sp "k_lv_fee_data"
                              [ "fee_data" ]
                              (Cps_builder.letcont sp "k_lv_have" [ "have" ]
                                 (Cps_builder.letcont sp "k_lv_le" [ "ok" ]
                                    (Cps_builder.if_ sp
                                       (Cps_builder.var sp "ok")
                                       (Cps_builder.halt sp
                                          (Cps_builder.unit sp))
                                       (Cps_builder.error sp "lovelace"))
                                    (Cps_builder.prim sp Cps_ast.PLte
                                       [
                                         Cps_builder.int sp lovelace_need;
                                         Cps_builder.var sp "have";
                                       ]
                                       "k_lv_le"))
                                 (Cps_builder.prim sp Cps_ast.PUnIData
                                    [ Cps_builder.var sp "fee_data" ]
                                    "k_lv_have"))
                              (Cps_builder.prim sp Cps_ast.PHeadList
                                 [ Cps_builder.var sp "after_outputs" ]
                                 "k_lv_fee_data"))
                           (Cps_builder.prim sp Cps_ast.PTailList
                              [ Cps_builder.var sp "after_refinputs" ]
                              "k_lv_tail3"))
                        (Cps_builder.prim sp Cps_ast.PTailList
                           [ Cps_builder.var sp "after_inputs" ] "k_lv_tail2"))
                     (Cps_builder.prim sp Cps_ast.PTailList
                        [ Cps_builder.var sp "ti_fields" ] "k_lv_tail1"))
                  (Cps_builder.prim sp Cps_ast.PSndPair
                     [ Cps_builder.var sp "ti_pair" ] "k_lv_ti_snd"))
               (Cps_builder.prim sp Cps_ast.PUnConstrData
                  [ Cps_builder.var sp "txinfo" ] "k_lv_ti_uc"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "fields" ] "k_lv_head_txinfo"))
         (Cps_builder.prim sp Cps_ast.PSndPair
            [ Cps_builder.var sp "pair" ] "k_lv_sc_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_lv_ctx_uc")
  in
  (* Deadline descent: a fresh continuation chain that re-projects [ctx] into
     the vesting deadline integer; on [deadline_lower_bound < deadline] it
     descends into the lovelace axis above, otherwise rejects. *)
  let deadline_descent =
    Cps_builder.letcont sp "k_ctx_uc" [ "sc_pair" ]
      (Cps_builder.letcont sp "k_sc_snd" [ "sc_fields" ]
         (Cps_builder.letcont sp "k_skip_txinfo" [ "after_txinfo" ]
            (Cps_builder.letcont sp "k_skip_redeemer" [ "just_script_info" ]
               (Cps_builder.letcont sp "k_script_info" [ "script_info" ]
                  (Cps_builder.letcont sp "k_si_uc" [ "si_pair" ]
                     (Cps_builder.letcont sp "k_si_snd" [ "si_fields" ]
                        (Cps_builder.letcont sp "k_skip_outref"
                           [ "after_outref" ]
                           (Cps_builder.letcont sp "k_maybe" [ "maybe_datum" ]
                              (Cps_builder.letcont sp "k_mb_uc" [ "mb_pair" ]
                                 (Cps_builder.letcont sp "k_mb_snd"
                                    [ "mb_fields" ]
                                    (Cps_builder.letcont sp "k_datum"
                                       [ "datum" ]
                                       (Cps_builder.letcont sp "k_vd_uc"
                                          [ "vd_pair" ]
                                          (Cps_builder.letcont sp "k_vd_snd"
                                             [ "vd_fields" ]
                                             (Cps_builder.letcont sp
                                                "k_skip_beneficiary"
                                                [ "after_ben" ]
                                                (Cps_builder.letcont sp
                                                   "k_ddl_data" [ "ddl_data" ]
                                                   (Cps_builder.letcont sp
                                                      "k_ddl_int"
                                                      [ "ddl_int" ]
                                                      (Cps_builder.letcont sp
                                                         "k_lt" [ "ok" ]
                                                         (Cps_builder.if_ sp
                                                            (Cps_builder.var sp
                                                               "ok")
                                                            (* deadline ok →
                                                               require the
                                                               lovelace axis
                                                               too *)
                                                            lovelace_descent
                                                            (Cps_builder.error
                                                               sp "deadline"))
                                                         (Cps_builder.prim sp
                                                            Cps_ast.PLt
                                                            [
                                                              Cps_builder.int sp
                                                                deadline_lower_bound;
                                                              Cps_builder.var sp
                                                                "ddl_int";
                                                            ]
                                                            "k_lt"))
                                                      (Cps_builder.prim sp
                                                         Cps_ast.PUnIData
                                                         [
                                                           Cps_builder.var sp
                                                             "ddl_data";
                                                         ]
                                                         "k_ddl_int"))
                                                   (Cps_builder.prim sp
                                                      Cps_ast.PHeadList
                                                      [
                                                        Cps_builder.var sp
                                                          "after_ben";
                                                      ]
                                                      "k_ddl_data"))
                                                (Cps_builder.prim sp
                                                   Cps_ast.PTailList
                                                   [
                                                     Cps_builder.var sp
                                                       "vd_fields";
                                                   ]
                                                   "k_skip_beneficiary"))
                                          (Cps_builder.prim sp Cps_ast.PSndPair
                                             [ Cps_builder.var sp "vd_pair" ]
                                             "k_vd_snd"))
                                       (Cps_builder.prim sp
                                          Cps_ast.PUnConstrData
                                          [ Cps_builder.var sp "datum" ]
                                          "k_vd_uc"))
                                    (Cps_builder.prim sp Cps_ast.PHeadList
                                       [ Cps_builder.var sp "mb_fields" ]
                                       "k_datum"))
                                 (Cps_builder.prim sp Cps_ast.PSndPair
                                    [ Cps_builder.var sp "mb_pair" ] "k_mb_snd"))
                              (Cps_builder.prim sp Cps_ast.PUnConstrData
                                 [ Cps_builder.var sp "maybe_datum" ] "k_mb_uc"))
                           (Cps_builder.prim sp Cps_ast.PHeadList
                              [ Cps_builder.var sp "after_outref" ] "k_maybe"))
                        (Cps_builder.prim sp Cps_ast.PTailList
                           [ Cps_builder.var sp "si_fields" ] "k_skip_outref"))
                     (Cps_builder.prim sp Cps_ast.PSndPair
                        [ Cps_builder.var sp "si_pair" ] "k_si_snd"))
                  (Cps_builder.prim sp Cps_ast.PUnConstrData
                     [ Cps_builder.var sp "script_info" ] "k_si_uc"))
               (Cps_builder.prim sp Cps_ast.PHeadList
                  [ Cps_builder.var sp "just_script_info" ] "k_script_info"))
            (Cps_builder.prim sp Cps_ast.PTailList
               [ Cps_builder.var sp "after_txinfo" ] "k_skip_redeemer"))
         (Cps_builder.prim sp Cps_ast.PTailList
            [ Cps_builder.var sp "sc_fields" ] "k_skip_txinfo"))
      (Cps_builder.prim sp Cps_ast.PSndPair
         [ Cps_builder.var sp "sc_pair" ] "k_sc_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_ctx_uc")
  in
  (* Redeemer walk: project the redeemer integer and, iff it is 0, descend
     into the deadline axis (which in turn gates the lovelace axis);
     otherwise reject. Continuation/variable names ([k_uc]/[pair]/…) are
     disjoint from the deadline and lovelace chains above. *)
  let body =
    Cps_builder.letcont sp "k_uc" [ "pair" ]
      (Cps_builder.letcont sp "k_snd" [ "fields" ]
         (Cps_builder.letcont sp "k_tail" [ "rest" ]
            (Cps_builder.letcont sp "k_head" [ "rdata" ]
               (Cps_builder.letcont sp "k_uni" [ "rint" ]
                  (Cps_builder.letcont sp "k_eq" [ "is_zero" ]
                     (Cps_builder.if_ sp
                        (Cps_builder.var sp "is_zero")
                        (* redeemer ok → require the deadline axis too *)
                        deadline_descent
                        (Cps_builder.error sp "redeemer"))
                     (Cps_builder.prim sp Cps_ast.PEq
                        [ Cps_builder.var sp "rint"; Cps_builder.int sp 0 ]
                        "k_eq"))
                  (Cps_builder.prim sp Cps_ast.PUnIData
                     [ Cps_builder.var sp "rdata" ] "k_uni"))
               (Cps_builder.prim sp Cps_ast.PHeadList
                  [ Cps_builder.var sp "rest" ] "k_head"))
            (Cps_builder.prim sp Cps_ast.PTailList
               [ Cps_builder.var sp "fields" ] "k_tail"))
         (Cps_builder.prim sp Cps_ast.PSndPair
            [ Cps_builder.var sp "pair" ] "k_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_uc")
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let compile_residual_project_three_axes_with ?requested_optimization ?config () :
    Compile.compile_outcome =
  let config =
    Option.value config
      ~default:
        (let c = Backend_config.default () in
         {
           c with
           language_id;
           language_version;
           (* DEF-012: hand residual locs=None — no empty map *) emit_source_map = false;
         })
  in
  let program = residual_project_three_axes_cps () in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id;
      language_version;
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

let compile_residual_project_three_axes ?config __p1 =
  compile_residual_project_three_axes_with ?config __p1

let eval_residual_project_three_axes (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_residual_project_three_axes () in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "compile residual_project_three_axes failed"
    | Some arts ->
        let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

(** W11 / NR-SC-DATA-CEK (product rung): surface C01 that evaluates via the
    **residual three-axis** path on ScriptContext [Data] —
    [redeemer == 0 ∧ deadline_lower_bound < deadline ∧ lovelace_need ≤ have] —
    not the flat [Host_eval] scalar inject. This compiles the same residual as
    [eval_residual_project_three_axes] (a CPS program whose [ctx] parameter is
    walked with [UnConstrData]/[SndPair]/[TailList]/[HeadList]/[UnIData] and
    gated with [PEq]/[PLt]/[PLte] over the BE-009 CEK fragment) and evaluates
    it against the fixture's ScriptContext [Data] blob via
    [Eval_reference.evaluate_validator_with_data]. The four-way accept /
    reject-redeemer / reject-deadline / reject-lovelace anti-theater bar holds.

    This is the **residual product path**: the C01 requirement set is lowered
    directly to residual CEK primops on SC Data. The full
    surface-multi-require lowering (where arbitrary surface [require] chains
    lower from the high-level AST rather than a hand-written residual CPS) is
    still partial — do not read this as the completed
    lower-from-surface path. *)
let eval_c01_residual_sc_data (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  eval_residual_project_three_axes fx


(** W11 / PASC-5: ledger-era execution cost via [pluc --costs-stdout].

    Writes the program's UPLC text to a temp file and runs
    [pluc --costs-stdout] with an applied argument. Scalar residuals force
    under [(con unit ())]; ScriptContext validators need a [con data …]
    fixture (same spelling as [Flagship_envelope.pluc_data_argument]). When
    pluc is absent or neither argument yields a cost line, returns [None] —
    callers then fall back to the honest non-ledger text-size unit.

    M25: the invocation runs through the bounded [Flagship_process] runner
    (wall-clock timeout, live output policing, captured stderr, terminate +
    reap) instead of an unbounded [Sys.command] shell redirect that
    discarded stderr, and the cost line is parsed by the shared strict
    backend grammar ([Pluc_process.cost_line_of_output]) instead of a
    PasCard-private copy. The OX-I03 contract is preserved: measured units
    are accepted only on a clean, non-timed-out exit 0; a nonzero pluc that
    still prints a cost line must not become [pluc-exunits]. *)
let pluc_costs (uplc_text : string) : (int * int) option =
  (* Same bounded budget as [Measurement_tools] (raised from 5.0 on
     2026-08-17 for parallel-load flakiness). *)
  let timeout_seconds = 20.0 in
  let run_cost_attempt arg =
    let input_path = ref None in
    let cleanup () =
      Option.iter
        (fun path -> try Sys.remove path with Sys_error _ -> ())
        !input_path
    in
    Fun.protect ~finally:cleanup (fun () ->
        try
          input_path := Some (Filename.temp_file "pascard_cost_" ".uplc");
          Option.iter
            (fun path -> try Unix.chmod path 0o600 with Unix.Unix_error _ -> ())
            !input_path;
          match !input_path with
          | None -> None
          | Some input_path -> (
              Out_channel.with_open_bin input_path (fun channel ->
                  Out_channel.output_string channel uplc_text);
              let result =
                Flagship_process.run ~timeout_seconds ~command:"pluc"
                  (Array.of_list
                     ("pluc"
                     :: Pluc_process.argv_costs_stdout ~arg ~input:input_path))
              in
              match result.status with
              | Flagship_process.Process_exited 0
                when not result.timed_out -> (
                  match result.stdout with
                  | Error _ -> None
                  | Ok stdout -> (
                      match
                        Measurement_tools.parse_cost_line (Bytes.to_string stdout)
                      with
                      | Some cost -> Some cost
                      | None -> None))
              | _ -> None)
        with Sys_error _ -> None)
  in
  match run_cost_attempt "(con unit ())" with
  | Some _ as ok -> ok
  | None ->
      (* ScriptContext validators reject [unit]; apply a C01-shaped
         ScriptContext Data constant so pluc still emits exunits.
         FAM-2 (user decision 2026-11-03): v2 key-hash slots carry
         28-byte keys, so the probe carries the family frozen ben
         credential, not the retired "ben" teaching atom, to match
         current v2 programs. *)
      let probe_keyhash =
        match
          Residual_line_dsl.decode_hex
            "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
        with
        | Some bytes -> Bytes.to_string bytes
        | None -> "ben"
      in
      let data =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ probe_keyhash ] ~validity_lower:1000
          ~output_addrs:[ (probe_keyhash, 40) ]
          (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
      in
      let printed =
        Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data
      in
      let replace_all ~needle ~replacement text =
        let n = String.length needle in
        let buf = Buffer.create (String.length text) in
        let rec loop i =
          if i >= String.length text then Buffer.contents buf
          else if
            i + n <= String.length text
            && String.sub text i n = needle
          then (
            Buffer.add_string buf replacement;
            loop (i + n))
          else (
            Buffer.add_char buf text.[i];
            loop (i + 1))
        in
        loop 0
      in
      let arg =
        List.fold_left
          (fun text (lower, upper) ->
            replace_all ~needle:lower ~replacement:upper text)
          printed
          [
            ("(constr ", "(Constr ");
            ("(map ", "(Map ");
            ("(list ", "(List ");
            ("(i ", "(I ");
            ("(b ", "(B ");
          ]
      in
      run_cost_attempt arg

(** PASC-5 cost report from a compile outcome.

    Reports UPLC / source-map **character lengths** and build fingerprint, and
    — when [pluc] is on PATH — appends ledger-era execution units
    ([{"cpu":N,"mem":M,"unit":"pluc-exunits"}]) measured by
    [pluc --costs-stdout]. When pluc is absent or the program fails to
    evaluate, the report stays honest with
    [{"unit":"text-chars-not-ledger"}] and the character counts (no fake
    budget). Always returns a compact JSON object; [ok] is false when
    [artifacts = None]. *)
let cost_report_json (out : Compile.compile_outcome) : string =
  let diag_n = List.length out.diagnostics in
  let has_err = Diagnostic.has_error out.diagnostics in
  match out.artifacts with
  | None ->
      Printf.sprintf
        {|{"ok":false,"language_id":"%s","language_version":"%s","uplc_chars":0,"uplc_compact_chars":0,"source_map_chars":0,"has_source_map":false,"build_fingerprint":null,"diagnostic_count":%d,"has_error":%s,"unit":"text-chars-not-ledger"}|}
        language_id language_version diag_n
        (if has_err then "true" else "false")
  | Some arts ->
      let compact_n =
        match arts.uplc_compact_text with
        | None -> 0
        | Some t -> String.length t
      in
      let map_n, has_map =
        match arts.source_map_v3 with
        | None -> (0, false)
        | Some t -> (String.length t, true)
      in
      (match pluc_costs arts.uplc_text with
       | Some (cpu, mem) ->
           Printf.sprintf
             {|{"ok":true,"language_id":"%s","language_version":"%s","uplc_chars":%d,"uplc_compact_chars":%d,"source_map_chars":%d,"has_source_map":%s,"build_fingerprint":"%s","diagnostic_count":%d,"has_error":%s,"cpu":%d,"mem":%d,"unit":"pluc-exunits"}|}
             language_id language_version
             (String.length arts.uplc_text)
             compact_n map_n
             (if has_map then "true" else "false")
             (json_escape arts.build_fingerprint)
             diag_n
             (if has_err then "true" else "false")
             cpu mem
       | None ->
           Printf.sprintf
             {|{"ok":true,"language_id":"%s","language_version":"%s","uplc_chars":%d,"uplc_compact_chars":%d,"source_map_chars":%d,"has_source_map":%s,"build_fingerprint":"%s","diagnostic_count":%d,"has_error":%s,"unit":"text-chars-not-ledger"}|}
             language_id language_version
             (String.length arts.uplc_text)
             compact_n map_n
             (if has_map then "true" else "false")
             (json_escape arts.build_fingerprint)
             diag_n
             (if has_err then "true" else "false"))

(** Flat-encode UPLC text via [pluc] (same approach as [cabol.ml] blueprint).
    Returns [Error] when pluc is missing or conversion fails.

    M25: routed through the bounded [Measurement_tools] runner — the raw
    [Sys.command] shell redirect (no timeout, discarded stderr, duplicated
    temp-file plumbing) is gone; timeout, live output policing and stderr
    capture come from the shared harness instead. Accept/refuse behavior is
    unchanged: only a clean exit 0 with nonempty flat output is [Ok]. *)
let pluc_flat_encode (uplc_text : string) : (bytes, string) result =
  Measurement_tools.flat_encode uplc_text

(** PASC-5 CIP-57-shaped blueprint with **real** double-CBOR [compiledCode]
    when [pluc] is available; otherwise reports failure (no silent empty
    compiledCode). [pascardStub] is [false] when hex is present. *)
let blueprint_stub_json ~(title : string) (out : Compile.compile_outcome) :
    string option =
  match out.artifacts with
  | None -> None
  | Some arts ->
      let uplc_chars = String.length arts.uplc_text in
      let compiled_code, is_stub, note =
        match pluc_flat_encode arts.uplc_text with
        | Ok flat ->
            let hex = Cabol_common.Cip57.double_cbor_wrap_hex flat in
            (hex, false, "double-CBOR hex via pluc flat encode")
        | Error msg ->
            ("", true, "compiledCode unavailable: " ^ msg)
      in
      let body =
        Printf.sprintf
          {|{"preamble":{"title":"%s","description":"PasCard CIP-57 blueprint (%s)","version":"%s","plutusVersion":"v3","license":"Apache-2.0","language":"%s"},"validators":[{"title":"%s","compiledCode":"%s","compiledCodeNote":"%s","sourceMapPresent":%s,"uplcTextChars":%d}],"definitions":{},"pascardStub":%s,"buildFingerprint":"%s"}|}
          (json_escape title) (json_escape note) language_version language_id
          (json_escape title) (json_escape compiled_code) (json_escape note)
          (match arts.source_map_v3 with
          | Some _ -> "true"
          | None -> "false")
          uplc_chars
          (if is_stub then "true" else "false")
          (json_escape arts.build_fingerprint)
      in
      Some body

(** W11: alias for [blueprint_stub_json]. Same implementation; the
    [pascardStub] flag is [false] when [pluc] produces a real
    [compiledCode]. Exposed so callers can use the non-stub spelling now that
    pluc ledger costs and flat-encode are wired. *)
let blueprint_json ~(title : string) (out : Compile.compile_outcome) :
    string option =
  blueprint_stub_json ~title out
