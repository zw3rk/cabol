(** Pure scoped/type/flow checking from the located AdaBasic AST. *)

type error = Syntax.error

val unknown_type : string
val duplicate_type : string
val duplicate_constructor : string
val duplicate_field : string
val unknown_constructor : string
val ambiguous_constructor : string
val unknown_field : string
val invalid_projection_receiver : string
val invalid_collection_bound : string
val invalid_list_element : string
val invalid_recursive_type : string
val txoutput_context_only : string
val duplicate_binding : string
val shadowed_binding : string
val undefined_name : string
val use_before_assignment : string
val type_mismatch : string
val invalid_operator : string
val invalid_condition : string
val immutable_assignment : string
val second_assignment : string
val invalid_for_each_iterable : string
val invalid_for_each_body : string
val unsupported_surface : string
val missing_terminal : string
val unreachable_statement : string
val duplicate_function : string
val function_name_collision : string
val duplicate_function_parameter : string
val unknown_function : string
val function_arity_mismatch : string
val function_argument_mismatch : string
val function_return_mismatch : string
val recursive_function : string
val signer_present_arity : string
val signer_present_list_type : string
val signer_present_signer_type : string
val signer_present_function_collision : string
val validity_starts_at_or_after_arity : string
val validity_starts_at_or_after_lower_type : string
val validity_starts_at_or_after_deadline_type : string
val validity_starts_at_or_after_function_collision : string
val validity_end_fence_operator : string
val validity_end_bound_type : string
val max_static_collection_bound : Z.t

val error_to_string : error -> string

val check :
  ?skip_single_validator_rule:bool ->
  Syntax_ast.program -> (Basic_core.contract, error) result

(* EP-ADABASIC M3: like [check], but USES sibling lookup resolves against
   the importing file's directory. [None] skips the sibling step
   (embedded, then mined). *)
val check_with_filename :
  ?filename:string ->
  ?skip_single_validator_rule:bool ->
  Syntax_ast.program ->
  (Basic_core.contract, error) result

(* Lane 96 (R3-N3 option (a)): a multi-validator check refusal additionally
   carries the contract-route command notes, so the plain-compile echo can
   reproduce the lowering outcome (ABAS-LOWER wrap + notes) byte-identically.
   [multi_notes] is [Some] exactly for the multi-hint refusal and [None]
   for every other outcome. *)
type detailed_error = { error : error; multi_notes : string list option }

val check_with_filename_detailed :
  ?filename:string ->
  ?skip_single_validator_rule:bool ->
  ?skip_route_admission:bool ->
  Syntax_ast.program ->
  (Basic_core.contract, detailed_error) result

val check_program :
  ?skip_single_validator_rule:bool ->
  Syntax_ast.program -> (Basic_core.contract, error) result

val check_source :
  filename:string ->
  ?skip_single_validator_rule:bool ->
  string ->
  (Basic_core.contract, error) result

(* Lane 99 r8 (class (iii)): the evaluation-semantics entry. Runs the same
   parse, type, flow and FUNCTION checks as [check_source], but not the
   LD-A2 route-admission post-pass, so tests of LET / IF / IN / enum /
   arithmetic evaluation semantics keep driving the evaluator on the typed
   program without claiming public-check acceptance of an uncompilable
   shape. Never used by `adabasic check` or `compile`. *)
val typecheck_for_eval :
  ?filename:string ->
  Syntax_ast.program -> (Basic_core.contract, error) result

val check_source_for_eval :
  filename:string -> string -> (Basic_core.contract, error) result
