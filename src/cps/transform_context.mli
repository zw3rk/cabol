(** Shared declaration collection and the residual lookup context.

    The former AST-to-CPS lowering context (transaction-info caches,
    lane-34/37/38/76/86 lowering state, paragraph bodies and the
    like) is gone with the lowering that consumed it. What remains
    live is the CBL-77 DATA DIVISION declaration snapshot used by the
    source-level checks, plus the minimal [vars] lookup context still
    exercised directly by tests. *)

(** CBL-77 (user decision 2026-10-30): one denotable DATA DIVISION
    declaration. [c77_path] runs outermost-first (the top-level group
    or LINKAGE record first); [c77_parent] is the innermost enclosing
    item. *)
type cbl77_decl = {
  c77_spelling : string;
  c77_ws : bool;
  c77_path : string list;
  c77_parent : string option;
  c77_cond : bool;
  c77_loc : Cabol_common.Ast.loc;
  (** The declaration entry's span (same convention as CBL-61). G1
      (user decision 2026-10-30 "Restrict WS duplicates") reports the
      declaration rule at the second declaration's span. *)
  c77_alias : bool;
  (** True when the item carries its own REDEFINES clause. *)
  c77_group_leaf : bool;
  (** True when the item sits strictly under a redefining entry (an
      ancestor carries REDEFINES). Together with [c77_alias] this is
      the structural form of [desc_is_redefines_alias]. *)
}

(** G1 (user decision 2026-10-30 "Restrict WS duplicates"): the 01
    (or 77) record a WS declaration belongs to, uppercase (its own
    spelling for a top-level 01/77). *)
val cbl77_record_key : cbl77_decl -> string

(** The display spelling of the record a declaration belongs to. *)
val cbl77_record_display : cbl77_decl -> string

(** Collect every denotable declaration, in declaration order
    (WORKING-STORAGE pre-order, then LINKAGE records in order).
    FILLER is excluded; LEDGER- and WITNESS-STORAGE are excluded. *)
val cbl77_collect_decls :
  Cabol_common.Ast.data_entry Cabol_common.Ast.node list ->
  (string * Cabol_common.Ast.loc * Cabol_common.Ast.data_entry Cabol_common.Ast.node list) list ->
  cbl77_decl list

(** Residual name-binding context. Only [vars] remains: the source
    checks work from the program term and the [cbl77_decl] snapshot,
    not from a lowering context. *)
type context = { vars : (Cabol_common.Ast.identifier * Cps_ast.var) list }

val empty_context : context

(** Look up [id] in [ctx.vars] by exact spelling, falling back to
    [id] itself when nothing binds it. *)
val lookup_var : context -> Cabol_common.Ast.identifier -> Cps_ast.var
