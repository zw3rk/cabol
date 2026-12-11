(** CardaLog checker: declarations, Mercury-style modes and determinism,
    global type inference, and Tarjan-SCC stratification.

    Checks performed (each failure is a located [CLOG-E*] diagnostic):

    - declarations: [:- module], [:- use_module(cardano_plutus_v3)],
      [:- mode], [:- data] (lowered to [Cardano_ir.TRecord]/[TVariant]) and
      [:- param] ([SUB-PARAM-1] script parameters) — [CLOG-E2001..E2020];
    - the predicate call graph is Tarjan-decomposed: any cycle is refused,
      as [CLOG-E3201] when it runs through [\+] (non-stratified negation) and
      as [CLOG-E2815] otherwise (recursion is unbounded; every helper must
      be statically terminating);
    - forward mode analysis: every [in] argument, [is]/comparison operand
      and [\+] variable must be bound before use ([CLOG-E3101..E3110]);
    - determinism: a predicate with an output argument must be [det]
      ([CLOG-E3108]); [multi]/[nondet] are refused ([CLOG-E3109]);
    - type inference by unification over [Cardano_ir.ty] ([CLOG-E3001..]).

    The result is the analysis the lowering consumes. *)

module IR := Cabol_backend.Cardano_ir

(** Erased ledger context handles. They have no runtime representation; the
    lowering resolves each use to the matching [Cardano_ir] expression. *)
type handle = H_tx | H_raw_datum | H_raw_redeemer | H_own_ref

(** Inference types: unification variables, concrete IR types, handles. *)
type rty = TV of tv ref | Ir of IR.ty | H of handle

and tv = Unb of int | Lnk of rty

val repr : rty -> rty

(** A declared constructor of a [:- data] type. *)
type ctor = {
  c_name : string;
  c_type : string;
  c_ty : IR.ty;  (** The owning [TRecord] / [TVariant]. *)
  c_tag : int;
  c_fields : IR.ty list;
  c_raw : Cardalog_ast.term list;
      (** Field type terms as written; a bare recursive type name or
          [list(T)] over the owning type marks tree-fold fields. *)
}

type amode = In | Out

type pred = {
  p_name : string;
  p_arity : int;
  p_clauses : (int * Cardalog_ast.clause) list;  (** (clause id, clause). *)
  p_params : rty array;
  mutable p_modes : amode array;
  mutable p_semidet : bool;
  mutable p_called : bool;
  mutable p_exclusive : int option;
      (** Parameter whose head patterns are distinct variant arms (or [Some
          0] trivially for one clause). *)
  mutable p_meta : (int * int) option;
      (** Static meta-predicate goal argument [(index, rest arity)]. *)
  mutable p_tree : bool;
      (** Structurally decreasing tree predicate ([EFoldTree]). *)
  mutable p_tree_arg : int;  (** The recursive subterm argument index. *)
  mutable p_step_tree : (string * int) option;
      (** [foldl_list] step predicate of the given tree predicate. *)
  mutable p_helper : ((string * int) * int) option;
      (** Single-[foldl_list] list helper [(tree predicate, list index)]. *)
}

type entry = {
  e_pred : pred;
  e_purpose : Cabol_kernel.Script_context.purpose;
  e_tx : string option;  (** Variable bound to the [Tx] handle. *)
  e_redeemer : string option;
  e_own_ref : string option;
  e_raw_datum : string option;
  e_subject : (string * IR.ty) option;  (** Purpose payload variable. *)
  e_cid : int;
  e_clause : Cardalog_ast.clause;
}

type analysis = {
  program : Cardalog_ast.program;
  module_name : string;
  schema : (string * ctor) list;
  preds : pred list;
  entry : entry;
  entries : entry list;
  script_params : (string * IR.ty) list;
  clause_vars : (int, (string, rty) Hashtbl.t) Hashtbl.t;
  warnings : Cabol_backend.Diagnostic.t list;
}

(** Resolve a type after inference; unresolved variables default to
    [TOpaqueData]. Raises [Failure] on a context handle. *)
val resolve : rty -> IR.ty

(** Look a user predicate up by name and arity. *)
val find_pred : analysis -> string -> int -> pred option

(** Typed byte-constant functors: [pkh/1] ([THash28], 28 bytes),
    [policy_id/1], [script_hash/1] ([THash28]), [asset_name/1]
    ([TAssetName], <= 32 bytes), [tx_id/1] ([THash32]), [bytes/1]
    ([TBytes]). Returns the type and decoded bytes, or an error message. *)
val bytes_constant : string -> string -> (IR.ty * Bytes.t, string) result

(** Run every check. All diagnostics are returned, in source order. *)
val analyze :
  Cardalog_ast.program ->
  (analysis, Cabol_backend.Diagnostic.t list) result

(** Ledger vocabulary signatures ([:- use_module(cardano_plutus_v3).]).
    The table lives in {!Cardalog_vocab}; these aliases keep the checker
    interface stable. *)
type barg = Cardalog_vocab.barg =
  | B_tx  (** The [Tx] handle (bound). *)
  | B_in  (** A bound input. *)
  | B_out of IR.ty  (** Produced; an already-bound value becomes a test. *)
  | B_either of IR.ty  (** Test when bound, otherwise bind. *)
  | B_ownref
  | B_raw
  | B_pattern  (** [decode_data/2]'s target pattern. *)
  | B_optdata  (** [just(Pattern)]/[nothing]/variable option position. *)

type builtin = Cardalog_vocab.builtin = {
  b_args : barg list;
  b_semidet : bool;
  b_generator : bool;  (** Ledger generator over a bounded collection. *)
}

val builtin : string -> int -> builtin option
