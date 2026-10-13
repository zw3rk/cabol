(** FC03's bounded, fixture-residual CPS bridge.

    The residual receives no ScriptContext fields.  It embeds only the raw
    fixture bytes and performs membership, required-Set admission, counting,
    and the terminal threshold decision at UPLC runtime. *)

type error = Fc03_fixture_plan.error

type compiled = {
  plan : Fc03_fixture_plan.candidate;
  program : Cabol_cps.Cps_ast.program;
  input : Cabol_backend.Backend_input.t;
  outcome : Cabol_backend.Compile.compile_outcome;
  evaluation : Cabol_backend.Eval_reference.t;
}

val language_id : string
val language_version : string

val build_program :
  fixture:Fc03_fixture_plan.fixture ->
  Fc03_fixture_plan.candidate ->
  (Cabol_cps.Cps_ast.program, error) result

val lower :
  fixture:Fc03_fixture_plan.fixture ->
  Fc03_fixture_plan.candidate ->
  (Cabol_cps.Cps_ast.program, error) result

val make_input : Cabol_cps.Cps_ast.program -> Cabol_backend.Backend_input.t
val config : unit -> Cabol_backend.Backend_config.t

val compile :
  fixture:Fc03_fixture_plan.fixture ->
  Fc03_fixture_plan.candidate ->
  (compiled, error) result

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  fixture:Fc03_fixture_plan.fixture ->
  Fc03_fixture_plan.candidate ->
  (compiled, error) result

val compile_plan :
  fixture:Fc03_fixture_plan.fixture ->
  Fc03_fixture_plan.candidate ->
  (compiled, error) result

(** [compile_plan] with an explicit optimization request for this call. *)
val compile_plan_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  fixture:Fc03_fixture_plan.fixture ->
  Fc03_fixture_plan.candidate ->
  (compiled, error) result

val evaluate :
  fixture:Fc03_fixture_plan.fixture ->
  Fc03_fixture_plan.candidate ->
  (Cabol_backend.Eval_reference.t, error) result

(** [evaluate] with an explicit optimization request for this call. *)
val evaluate_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  fixture:Fc03_fixture_plan.fixture ->
  Fc03_fixture_plan.candidate ->
  (Cabol_backend.Eval_reference.t, error) result

val compile_fixture :
  ?filename:string ->
  Fc03_fixture_plan.fixture ->
  (compiled, error) result

(** [compile_fixture] with an explicit optimization request for this call. *)
val compile_fixture_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?filename:string ->
  Fc03_fixture_plan.fixture ->
  (compiled, error) result

val string_of_error : error -> string
val format_error : error -> string
