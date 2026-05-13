(** Utility functions for CPS transformation *)

open Cabol_common.Ast
open Cps_ast

(** Generate fresh variable names *)
val fresh_var : string -> var
val fresh_cont : string -> cont
val reset_var_counter : unit -> unit

(** Create basic CPS terms *)
val mk_var : var -> term
val mk_value : value -> term

(** True iff [term] reaches a [TValue VUnit] leaf along some continuation
    path. Walks only continuation positions — never argument positions. *)
val has_terminal_unit : term -> bool

(** Replace every [TValue VUnit] leaf reachable along continuation paths
    with [replacement]. Mirrors {!has_terminal_unit}'s traversal so loop
    accumulator threading and the [sequence] combinator agree on the
    notion of "terminal VUnit". *)
val replace_terminal_unit : term -> term -> term

(** Field resolution utilities *)
module FieldResolver : sig
  type field_info = {
    record_name : string;
    field_name : string;
    param_name : string;
  }

  val find_field_in_linkage :
    (string * (identifier * int) list) list ->
    string list ->
    string list ->
    field_info option

  val build_field_access : string -> string list -> term
end

(** List operation utilities *)
module ListOps : sig
  val mapi : (int -> 'a -> 'b) -> 'a list -> 'b list
  
  val fold_until :
    ('acc -> 'a -> [`Continue of 'acc | `Stop of 'b]) ->
    'acc -> 'a list -> 'acc * 'b option

  val find_map : ('a -> 'b option) -> 'a list -> 'b option
end

(** Condition name utilities *)
module ConditionNames : sig
  val collect_from_entries :
    string -> (string * (string * string) list) list -> 
    data_entry node list -> (string * (string * string) list) list

  val lookup_value :
    (string * (string * string) list) list ->
    string -> string -> string option
end

(** Common CPS patterns *)
module CpsPatterns : sig
  val binary_op_assign : primop -> term -> term -> identifier -> string -> term
  val unary_op : primop -> term -> string -> term
  val sequence : term list -> term
  val build_if_chain :
    ('a -> term) -> ('b -> term) -> ('a * 'b) list -> term -> term
end

(** List update utilities.

    Update operations are continuation-style: each takes a [dest_name]
    to bind the rebuilt list to and a [body] term to run afterwards. *)
module ListUpdate : sig
  val update_at_index :
    term -> int -> term -> identifier -> term -> term
  (** [update_at_index list_term n new_value dest body] produces a CPS
      term that constructs [list_term] with element at static index [n]
      replaced by [new_value], binds the result to [dest], and runs
      [body] in the resulting scope. *)

  val update_at_dynamic_index :
    term -> term -> term -> identifier -> term -> term
  (** Dynamic-index variant. Currently emits a [TError] at runtime — a
      proper implementation needs a recursive [fix] traversal. *)
end