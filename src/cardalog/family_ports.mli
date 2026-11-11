module BA = Bounded_auth_plan
module BAC = Bounded_auth_cps
module R = Cabol_backend.Residual_sc_pred
module Dsl = Cabol_backend.Residual_line_dsl

val typed_shape : string -> bool
val bounded_outcome : BAC.compiled -> Cabol_backend.Compile.compile_outcome

(** Lane 48: the check policy the product compile resolved (CLI merged
    with in-source directives). The typed purpose-gated path honours
    [ledger-context] and [fault-guards]; [purpose] off stays refused.
    Unset means everything on (the historical strict behaviour). *)
val with_policy : Cabol_common.Check_policy.t -> (unit -> 'a) -> 'a

val try_bounded :
  filename:string -> string -> Cabol_backend.Compile.compile_outcome option

(** [try_bounded] with an explicit optimization request for this call. *)
val try_bounded_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string -> string -> Cabol_backend.Compile.compile_outcome option

(** Lane 78: the effective policy when it suppresses a check class the
    bounded-auth port cannot drop; [None] when the port may compile. *)
val bounded_refusal_policy : unit -> Cabol_common.Check_policy.t option

val refused :
  code:string ->
  span:Syntax.span -> string -> Cabol_backend.Compile.compile_outcome

val string_literals : Checked.atom list -> (string * Syntax.span) list
val atom_name : Checked.term -> string option
val int_literal : Checked.term -> Z.t option
val int_of_z_finite : Z.t -> int option

val refused_int_out_of_range :
  span:Syntax.span ->
  label:string -> Z.t -> Cabol_backend.Compile.compile_outcome

val facts : Checked.statement list -> string -> Checked.atom list
val rules : Checked.statement list -> Checked.rule list
val pkh_atoms : Checked.atom list -> string list
(** Unary payment_key_hash fact values: teaching atoms stay raw; quoted
    56-hex decodes to 28 bytes. *)

val authorized_signer_values :
  Checked.atom list ->
  (string list, Cabol_backend.Compile.compile_outcome) result

val head_name : Checked.rule -> string
val sorted_unique : String.t list -> String.t list
val sorted_multiset : String.t list -> String.t list
val declaration_names : Checked.program -> String.t list
val declaration_name_multiset : Checked.program -> String.t list
val fact_predicate_names : Checked.program -> String.t list
val fact_predicate_multiset : Checked.program -> String.t list
val statement_form_counts : Checked.program -> int * int * int * int
val no_queries : Checked.program -> bool
val no_positive_recursion : Checked.program -> bool
val no_negated_goals : Checked.goal list -> bool
val no_head_self_call : Checked.rule -> bool
val exact_name_set : String.t list -> String.t list -> bool
val exact_multiset : String.t list -> String.t list -> bool

type decl_sig = {
  name : string;
  arguments : (Checked.typ * Checked.mode) list;
  determinism : Checked.determinism;
  multiplicity : Checked.multiplicity;
}

val pkh : Checked.typ
val ty_int : Checked.typ
val ty_string : Checked.typ
val find_declaration : Checked.program -> String.t -> Checked.declaration option
val declaration_matches : Checked.declaration -> decl_sig -> bool
val exact_declaration_signatures : Checked.program -> decl_sig list -> bool

type term_id =
  | Tid_var of string
  | Tid_atom of string
  | Tid_int of Z.t
  | Tid_string of string

val term_id : Checked.term -> term_id option
val same_term : Checked.term -> Checked.term -> bool
val sole_arg : Checked.atom -> Checked.term option
val nth_arg : Checked.atom -> int -> Checked.term option
val key_string : Checked.term -> string option

val resolve_key :
  fact_pred:string -> Checked.program -> Checked.term -> string option

type body_slot =
  | Atom_slot of { predicate : string; arity : int }
  | Sum_slot of { relation : string }
  | Count_slot of { relation : string }
  | Comparison_ge_slot
  | Comparison_le_left_int_slot

val matches_slot : Checked.goal -> body_slot -> bool
val exact_body : Checked.goal list -> body_slot list -> bool

val residual_program_ok :
  Checked.program ->
  Checked.rule ->
  declaration_sigs:decl_sig list ->
  fact_predicates:String.t list ->
  body_slots:body_slot list -> required_head:String.t -> bool

val span_to_loc : Syntax.span -> Cabol_common.Ast.loc

module Fragment = Cabol_backend.Residual_sc_fragment
module Cps_builder = Cabol_backend.Cps_builder

val loc_at : input_file:string -> Syntax.span -> Cabol_common.Ast.loc
val fragment_site : input_file:string -> string -> Syntax.span -> Fragment.site
val cps_span : input_file:string -> Syntax.span -> Cps_builder.span
val family_fragment_config : seed:string -> Cabol_backend.Backend_config.t

val compile_family_fragment :
  filename:string ->
  source:string ->
  seed:string ->
  program_name:string ->
  params:Cabol_cps.Cps_ast.var list ->
  body:Cabol_cps.Cps_ast.term ->
  error_span:Syntax.span ->
  Fragment.fragment -> Cabol_backend.Compile.compile_outcome

val compile_fc05_cancel_fragment :
  filename:string ->
  source:string ->
  Checked.rule ->
  sig_goal:Checked.goal ->
  cust:string -> Cabol_backend.Compile.compile_outcome option

val compile_signer_count_fragment :
  filename:string ->
  source:string ->
  present_rule:Checked.rule ->
  threshold_rule:Checked.rule ->
  auth_goal:Checked.goal ->
  sig_goal:Checked.goal ->
  count_span:Syntax.span ->
  cmp_span:Syntax.span ->
  authorized:string list ->
  threshold:int -> Cabol_backend.Compile.compile_outcome option

val compile_custodian_cancel_fragment :
  filename:string ->
  source:string ->
  Checked.rule ->
  sig_goal:Checked.goal ->
  cust:string -> Cabol_backend.Compile.compile_outcome option

val compile_signer_only_fragment :
  filename:string ->
  source:string ->
  Checked.rule ->
  sig_goal:Checked.goal ->
  signer:string -> Cabol_backend.Compile.compile_outcome option

val compile_validity_only_fragment :
  filename:string ->
  source:string ->
  Checked.rule ->
  lower_goal:Checked.goal ->
  deadline:int ->
  cmp_operator_span:Syntax.span ->
  Cabol_backend.Compile.compile_outcome option

val live_identity_body :
  filename:string ->
  head_param:Cabol_cps.Cps_ast.var ->
  head_span:Syntax.span ->
  context_var:Cabol_cps.Cps_ast.var ->
  context_span:Syntax.span ->
  middles:(Cabol_cps.Cps_ast.var * Syntax.span) list ->
  Fragment.fragment -> Cabol_cps.Cps_ast.term

val compile_signer_and_validity_fragment :
  filename:string ->
  source:string ->
  seed:string ->
  program_name:string ->
  head_param:Cabol_cps.Cps_ast.var ->
  rule:Checked.rule ->
  sig_goal:Checked.goal ->
  lower_goal:Checked.goal ->
  signer:string ->
  deadline:int ->
  cmp_operator_span:Syntax.span ->
  reject_signer:string ->
  reject_validity:string ->
  scope_name:string -> Cabol_backend.Compile.compile_outcome option

val compile_signer_validity_fragment :
  filename:string ->
  source:string ->
  Checked.rule ->
  sig_goal:Checked.goal ->
  lower_goal:Checked.goal ->
  signer:string ->
  deadline:int ->
  cmp_operator_span:Syntax.span ->
  Cabol_backend.Compile.compile_outcome option

val compile_fc06_refund_fragment :
  filename:string ->
  source:string ->
  Checked.rule ->
  sig_goal:Checked.goal ->
  lower_goal:Checked.goal ->
  signer:string ->
  deadline:int ->
  cmp_operator_span:Syntax.span ->
  Cabol_backend.Compile.compile_outcome option

val compile_paid_sum_fragment :
  filename:string ->
  source:string ->
  Checked.rule ->
  sum_goal:Checked.goal ->
  payee:string ->
  minimum:int ->
  sum_span:Syntax.span ->
  cmp_operator_span:Syntax.span ->
  Cabol_backend.Compile.compile_outcome option

val compile_signer_paid_fragment :
  filename:string ->
  source:string ->
  Checked.rule ->
  sig_goal:Checked.goal ->
  sum_goal:Checked.goal ->
  payee:string ->
  minimum:int ->
  sum_span:Syntax.span ->
  paid_cmp_operator_span:Syntax.span ->
  Cabol_backend.Compile.compile_outcome option

val compile_fc05_claim_fragment :
  filename:string ->
  source:string ->
  Checked.rule ->
  sig_goal:Checked.goal ->
  sum_goal:Checked.goal ->
  lower_goal:Checked.goal ->
  beneficiary:string ->
  minimum:int ->
  deadline:int ->
  sum_span:Syntax.span ->
  paid_cmp_operator_span:Syntax.span ->
  validity_cmp_operator_span:Syntax.span ->
  Cabol_backend.Compile.compile_outcome option

val compile_fc06_claim_fragment :
  filename:string ->
  source:string ->
  Checked.rule ->
  hash_goal:Checked.goal ->
  sig_goal:Checked.goal ->
  buyer:string -> digest:bytes -> Cabol_backend.Compile.compile_outcome option

val try_signer_count :
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

(** [try_signer_count] with an explicit optimization request for this call. *)
val try_signer_count_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

val try_fc05_claim :
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

(** [try_fc05_claim] with an explicit optimization request for this call. *)
val try_fc05_claim_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

val try_sha256_signer :
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

(** [try_sha256_signer] with an explicit optimization request for this call. *)
val try_sha256_signer_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

val try_fc06_claim :
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

(** [try_fc06_claim] with an explicit optimization request for this call. *)
val try_fc06_claim_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

val try_fc06_refund :
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

(** [try_fc06_refund] with an explicit optimization request for this call. *)
val try_fc06_refund_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

val try_fc05_cancel :
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

(** [try_fc05_cancel] with an explicit optimization request for this call. *)
val try_fc05_cancel_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

val try_custodian_cancel :
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

(** [try_custodian_cancel] with an explicit optimization request for this call. *)
val try_custodian_cancel_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

val try_signer_validity :
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

(** [try_signer_validity] with an explicit optimization request for this call. *)
val try_signer_validity_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

val try_signer_only :
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

(** [try_signer_only] with an explicit optimization request for this call. *)
val try_signer_only_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

val try_paid_sum :
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

(** [try_paid_sum] with an explicit optimization request for this call. *)
val try_paid_sum_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

val try_signer_paid :
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

(** [try_signer_paid] with an explicit optimization request for this call. *)
val try_signer_paid_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

val try_validity_only :
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

(** [try_validity_only] with an explicit optimization request for this call. *)
val try_validity_only_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string ->
  source:string ->
  Checked.program -> Cabol_backend.Compile.compile_outcome option

val first_some : 'a option list -> 'a option

val payment_key_hash_literal_error_outcome :
  Checked.error -> Cabol_backend.Compile.compile_outcome

val try_typed_residual :
  filename:string -> string -> Cabol_backend.Compile.compile_outcome option

(** [try_typed_residual] with an explicit optimization request for this call. *)
val try_typed_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string -> string -> Cabol_backend.Compile.compile_outcome option

val try_compile :
  filename:string -> string -> Cabol_backend.Compile.compile_outcome option

(** [try_compile] with an explicit optimization request for this call. *)
val try_compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string -> string -> Cabol_backend.Compile.compile_outcome option

(* DEF-K-01 (defect packet 2026-09-27) test seam: unfold a finite acyclic
   non-recursive helper DAG, or [None] when no helper admits unfolding. Used
   by the lane regression tests to observe the spliced variables directly. *)
val unfold_helper_dag : Checked.program -> Checked.program option
