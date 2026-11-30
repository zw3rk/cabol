(* EP-F1 M2 — the checker's typed program: clauses with resolved types,
   modes, and determinism, for the lowering to CPS.

   The entry head pattern resolves every declared constructor to its
   on-chain index; an undeclared (constructor, arity) stays [P_unresolved]
   and the lowerer refuses it. Goals carry the signature they checked
   under. *)

type pattern =
  | P_ignore
  | P_var of {
      name : string;
      (* [None] under the inference fallback, whose types pin by use and
         are unknown while the pattern builds; [Some] on every declared
         path. The lowerer refuses unresolved patterns before reading it. *)
      typ : Locked_core.ltyp option;
      span : Syntax.span;
    }
  | P_constr of {
      ctor : string;
      index : int;
      type_head : string;
      fields : pattern list;
      span : Syntax.span;
    }
  | P_int of {
      value : Z.t;
      span : Syntax.span;
    }
  | P_string of {
      value : string;
      span : Syntax.span;
    }
  | P_atom of {
      value : string;
      span : Syntax.span;
    }
  | P_pkh of {
      value : string;
      span : Syntax.span;
    }
  | P_unresolved of {
      ctor : string;
      fields : pattern list;
      span : Syntax.span;
    }

type call_arg =
  | A_var of string
  | A_int of Z.t
  | A_string of string
  | A_atom of string
  | A_pkh of string

(* Lane 94 r18 (ADDENDUM 11): one recorded variable occurrence in a
   counted/negated goal. [current] is the name in the goal as it
   stands (renamed by each call-site inline); [source] is the surface
   name at check time, which the diagnostic reports; [span] is the
   source span of the surface occurrence. *)
type var_span = {
  current : string;
  source : string;
  span : Syntax.span;
}

type call_kind =
  | K_imported of Locked_core.signature
  | K_declared of Locked_core.signature
  | K_defined
  (* R4-P1 (CLG-28, lane 91 r9): a call to a declared deployment fact
     (`:- param(name/1).`). The payload is the position-1 declared value
     type from `:- argument(name/1, 1, TYPE, MODE).`, if any; [None]
     lowers the parameter as opaque Data. The parser's unary law keeps
     every param call single-argument. *)
  | K_param of Locked_core.ltyp option

type goal =
  | G_call of {
      name : string;
      arity : int;
      args : call_arg list;
      kind : call_kind;
      span : Syntax.span;
    }
  | G_compare of {
      left : call_arg;
      op : [ `Ge | `Gt | `Le ];
      right : call_arg;
      span : Syntax.span;
    }
  (* G6 (lane 91): `Left = Right` over one nominal type (bytes,
     integers), or Data-carried bytes tested against a bytes side. *)
  | G_equal of {
      left : call_arg;
      right : call_arg;
      span : Syntax.span;
    }
  | G_aggregate of {
      aggregate : string;
      inner : goal;
      value : call_arg option;
      result : string;
      span : Syntax.span;
      (* Lane 94 r18 (ADDENDUM 11): the source span of each named
         variable occurring in the counted goal (in argument order,
         first occurrence wins; the sum value selector appended after
         the inner arguments). The lowerer reports the variable
         occurrence itself, so the checker records it here;
         [rewrite_goal] renames the keys alongside the goal. *)
      var_spans : var_span list;
    }
  | G_not of {
      inner : goal;
      span : Syntax.span;
      (* Lane 94 r18 (ADDENDUM 11): as above, for the negated goal. *)
      var_spans : var_span list;
    }

type clause = {
  head_name : string;
  head_arity : int;
  head : pattern list;
  body : goal list;
  purpose : Locked_schema.purpose option;
  span : Syntax.span;
}

type program = {
  module_name : string;
  entry : string * int;
  entry_clauses : clause list;
  helpers : ((string * int) * clause list) list;
  (* EP-F1 M3: checked library clauses (one group per relation), inlined
     at imported-relation call sites. User helpers never merge here. *)
  libraries : ((string * int) * clause list) list;
  (* G7 (lane 91): program-level `:- primitive` wirings ((name, arity),
     builtin name), sorted for determinism. The lowerer resolves them
     through Locked_primitive and lowers wired calls via the builtin. *)
  user_primitives : ((string * int) * string) list;
  bounds : (string * int) list;
  imports : string list;
  missing_imports : (string * Syntax.span) list;
  (* `:- unchecked(class).` directives, in source order. The first
     directive for a class is the warning location. *)
  unchecked : (Cabol_common.Check_policy.klass * Syntax.span) list;
  (* R4-P1 (CLG-28, lane 91 r9): declared deployment facts
     (`:- param(name/1).`), in declaration order with their directive
     spans. The lowerer binds one leading script-parameter binder per
     entry, in this order. *)
  params : (string * Syntax.span) list;
  (* Lane 91 r12 (N1): the declared deployment facts with their
     resolved position-1 `:- argument(name/1, 1, TYPE, MODE).` value
     types, in the same declaration order ([None] when the source
     declares no argument type). The type gate reads this list, so
     every declared parameter is checked whether or not a clause
     calls it. *)
  param_types : (string * Locked_core.ltyp option) list;
}
