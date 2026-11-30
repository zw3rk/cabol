(** PasCard frontend package — locked Ep surface only (lane 88 r26).

    {b Scope (LD-P1):} PasCard is a {e closed-world recognizer} for a small
    Pascal-shaped Cardano contract surface — not a Pascal. Only the
    documented locked constructs are recognized; everything else is refused
    with a located diagnostic (retirement diagnostics name the locked
    forward form). The recognizer will not grow toward general Pascal.

    Vertical path: locked source → [Ep_compile] → backend. Also keeps the
    C00 [compile_smoke] fixture and CPS-level residual/cost helpers. The
    retired host-AST surface (Menhir chain, host AST, lowering, residual
    cardano plans) moved to the test-only pascard_legacy_regression
    library; nothing installed parses or lowers an older-surface program.
    No field selection. *)

(** Language id stamped into [Backend_input] / [Backend_config]. *)
val language_id : string

(** Frontend version string for this skeleton. *)
val language_version : string

(** Enrolled public-route purpose ledger (OX-E01). Internal product metadata;
    not a second compile entry. *)
module Route_capability : sig
  type purpose_claim = Enforced of Cabol_kernel.Script_context.purpose

  type enrolled = {
    id : string;
    rel_source : string;
    required_purpose : Cabol_kernel.Script_context.purpose;
    parsed_purposes : Cabol_kernel.Script_context.purpose list;
    claim : purpose_claim;
  }

  val enrolled : enrolled list
end

(** {1 Smoke / compile helpers} *)

(** Minimal always-accept CPS program used by the smoke path. *)
val smoke_program : unit -> Cabol_cps.Cps_ast.program

(** Build a [Backend_input.t] (defaults: [No_fields], purpose
    [Some Script_context.Spending]).

    C01 step 1: spending-purpose metadata stamp. Pass [~purpose] to
    override (e.g. [None], or [Some Minting] for non-spending fixtures). *)
val make_input :
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  Cabol_cps.Cps_ast.program ->
  Cabol_backend.Backend_input.t

(** Host spending view stub via [Spending.of_purpose Spending]
    ([is_stub = true]). For docs/tests; not yet attached to CPS. *)
val default_spending_view : unit -> Cabol_kernel.Spending.spending_view

(** Compile the C00 smoke program via [Compile.compile_from_cps].

    Success means [artifacts = Some _] and no [Error] diagnostics
    (warnings are allowed). *)
val compile_smoke :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_smoke] with an explicit optimization request for this call. *)
val compile_smoke_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** Scan [{$LEDGERCHECKS OFF}], [{$FAULTGUARDS OFF}] and
    [{$PURPOSECHECKS OFF}]. The string is a refusal when a route other
    than the locked surface still has a class off. *)
val resolve_check_policy :
  filename:string ->
  string ->
  Cabol_common.Check_policy.cli ->
  ( Cabol_common.Check_policy.t * string option,
    Cabol_backend.Diagnostic.t )
  result

(** Parse source then compile through the singular locked Ep product route.

    [params_sidecar] (PAS-26 / SUB-PARAM-1) is the deployment sidecar as
    [(path, text)]: the values are bound against the script parameters the
    program declares on its params line (locked surface) and ride
    [Backend_config.script_params] into the R4-P0 seam, which emits the
    applied instance — the only deployable artifact. With no sidecar a
    program that declares parameters compiles as the curried audit form and
    the outcome carries the [BE-PARAM-AUDIT] warning. A sidecar entry for a
    program that declares no parameters is a [BE-PARAM-ARITY] refusal.
    Sidecar diagnostics ([BE-PARAM-*]) are located in the sidecar file. *)
val compile_source :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?params_sidecar:string * string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** [compile_source] with an explicit optimization request for this call. *)
val compile_source_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?params_sidecar:string * string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** Static admission + Typing + lowering check — no backend compile and no
    artifacts. Additive. *)
val check_source :
  ?filename:string -> string -> Cabol_backend.Diagnostic.t list

val check_file : string -> Cabol_backend.Diagnostic.t list

(** Parse [path] then compile through the singular locked Ep product route.

    I/O or parse failure → [artifacts = None] + one located v2 Error.
    [params_sidecar] (PAS-26 / SUB-PARAM-1) threads the deployment sidecar
    as [(path, text)] — see [compile_source]. *)
val compile_file :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?output_file:string ->
  ?params_sidecar:string * string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** [compile_file] with an explicit optimization request for this call. *)
val compile_file_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?output_file:string ->
  ?params_sidecar:string * string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** W9 / NR-SC-DATA-CEK: combined residual that projects **all three** axes —
    redeemer, vesting deadline, and lovelace_have (TxInfo fee field) — and
    accepts iff [redeemer == 0] **and** [deadline_lower_bound < deadline]
    **and** [lovelace_need ≤ have]. Each axis re-projects from [ctx] with
    disjoint continuation names (short-circuit conjunction over the BE-009
    CEK fragment). Same compiled residual, four SC Data blobs (accept /
    reject redeemer / reject deadline / reject lovelace) → opposite outcomes
    is the four-way anti-theater bar for combined field-dependent CEK. *)
val residual_project_three_axes_cps :
  ?name:string ->
  ?deadline_lower_bound:int ->
  ?lovelace_need:int ->
  unit ->
  Cabol_cps.Cps_ast.program

val compile_residual_project_three_axes :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_residual_project_three_axes] with an explicit optimization request for this call. *)
val compile_residual_project_three_axes_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

val eval_residual_project_three_axes :
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** W11 / NR-SC-DATA-CEK (product rung): surface C01 that evaluates via the
    **residual three-axis** path on ScriptContext [Data]
    ([redeemer == 0 ∧ deadline_lower_bound < deadline ∧ lovelace_need ≤ have])
    rather than the flat [Host_eval] scalar inject. Compiles the same residual
    as {!eval_residual_project_three_axes} and evaluates it against the
    fixture's SC [Data] blob via
    {!Eval_reference.evaluate_validator_with_data}. The four-way accept /
    reject-redeemer / reject-deadline / reject-lovelace anti-theater bar holds.

    This is the **residual product path** (C01 requirements lowered directly
    to residual CEK primops on SC Data); the full lower-from-surface
    multi-require lowering is still partial. *)
val eval_c01_residual_sc_data :
  Cabol_kernel.Sc_fixture.t ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t




(** {1 W14 / PASC-2: multi-path residual on projected Constr tag} *)


(** {1 W14 / PASC-4: nullList termination residual} *)


(** {1 PASC-5 artifacts (cost report + blueprint)} *)

val pluc_costs : string -> (int * int) option

(** Compact JSON cost report from a compile outcome.

    Reports UPLC / source-map **character lengths** and build fingerprint.
    When [pluc] is on PATH, also appends ledger-era execution units as
    [{"cpu":N,"mem":M,"unit":"pluc-exunits"}] (measured by
    [pluc --costs-stdout]); when pluc is absent or the program fails to
    evaluate, the report stays honest with
    [{"unit":"text-chars-not-ledger"}] and the character counts (no fake
    budget). Always returns a JSON object; [ok] is [false] when
    [artifacts = None]. *)
val cost_report_json : Cabol_backend.Compile.compile_outcome -> string

(** CIP-57-shaped blueprint JSON for a successful compile.

    Monorepo [Cabol_common.Cip57] targets CABOL surface AST (identification /
    LINKAGE); PasCard emits a native minimal stub instead. [None] when
    compile produced no artifacts. [compiledCode] is the real double-CBOR
    hex via [pluc] flat-encode when pluc is present; [pascardStub] is
    [false] then. Without pluc, [compiledCode] is empty and
    [pascardStub] is [true]. The {Js {blueprint_json}} name below aliases
    this function for callers that want the non-stub spelling once pluc is
    wired. *)
val blueprint_stub_json :
  title:string -> Cabol_backend.Compile.compile_outcome -> string option

(** Alias for [blueprint_stub_json]. Same implementation; the stub flag
    ([pascardStub]) is [false] when [pluc] produces a real [compiledCode]. *)
val blueprint_json :
  title:string -> Cabol_backend.Compile.compile_outcome -> string option
