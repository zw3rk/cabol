(** CardaLog surface AST: Edinburgh / ISO Prolog terms, Horn clauses and the
    goal forms the compiler admits.

    Every node carries a [Diagnostic.loc] that survives into the
    [Cardano_ir] spans (and so into Source Map v3). *)

type loc = Cabol_backend.Diagnostic.loc

type term = { t : term_node; tloc : loc }

and term_node =
  | Atom of string
  | Var of string  (** Includes [_] and [_Name] (singleton / anonymous). *)
  | Int of Z.t
  | Str of string
  | Cmp of string * term list  (** Compound; arithmetic operators too. *)
  | List of term list
  | Cons of term * term
      (** [[H|T]] list cons cell; [ [a, b|T] ] is [Cons(a, Cons(b, T))]. *)

type cmp = Ge | Le | Gt | Lt | Num_eq | Num_ne | BGe | BLe | BGt | BLt

type agg = Sum_all | Count_all

type goal = { g : goal_node; gloc : loc }

and goal_node =
  | Call of string * term list  (** [p(T1, ..., Tn)] or a bare atom [p]. *)
  | Unify of term * term  (** [A = B], structural unification. *)
  | Is of term * term  (** [X is Expr]. *)
  | Compare of cmp * term * term  (** [>=], [=<], [>], [<], [=:=], [=\=]. *)
  | Not of goal list  (** [\+ Goal] (stratified negation). *)
  | Or of goal list * goal list  (** [A ; B]. *)
  | Aggregate of agg * term * goal list * term
      (** [sum_all(Val, Goal, Total)] / [count_all(Idx, Goal, Count)]. *)
  | True

type clause = { head : term; body : goal list; cloc : loc }

type directive = { dname : string; dargs : term list; dloc : loc }

type statement = Directive of directive | Clause of clause

type program = { source_path : string; statements : statement list }

let mk_term tloc t = { t; tloc }
let mk_goal gloc g = { g; gloc }

(** Predicate indicator [name/arity] of a clause head. *)
let head_indicator (t : term) =
  match t.t with
  | Atom a -> Some (a, 0)
  | Cmp (a, args) -> Some (a, List.length args)
  | _ -> None

(** Free variable names of a term, in first-occurrence order. *)
let rec term_vars acc (t : term) =
  match t.t with
  | Var v -> if List.mem v acc then acc else acc @ [ v ]
  | Cons (h, t) -> term_vars (term_vars acc h) t
  | Cmp (_, args) | List args -> List.fold_left term_vars acc args
  | Atom _ | Int _ | Str _ -> acc

let rec goal_vars acc (g : goal) =
  match g.g with
  | Call (_, args) -> List.fold_left term_vars acc args
  | Unify (a, b) | Is (a, b) | Compare (_, a, b) ->
      term_vars (term_vars acc a) b
  | Not gs -> List.fold_left goal_vars acc gs
  | Or (a, b) -> List.fold_left goal_vars (List.fold_left goal_vars acc a) b
  | Aggregate (_, v, gs, r) ->
      term_vars (List.fold_left goal_vars (term_vars acc v) gs) r
  | True -> acc
