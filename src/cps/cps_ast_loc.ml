(** CPS AST with source location annotations *)

open Cabol_common

(** Annotated type that carries source location *)
type 'a with_loc = {
  node: 'a;
  source: Source_map.source_info option;
}

(** Create a located node *)
let mk_loc ?source node = { node; source }

(** Create source info from AST location *)
let source_info_of_loc ?(name=None) ?(context=None) loc =
  let open Source_map in
  {
    loc = {
      file = loc.Ast.filename;
      start_line = loc.Ast.line_start;
      start_col = loc.Ast.col_start;
      end_line = loc.Ast.line_end;
      end_col = loc.Ast.col_end;
    };
    original_name = name;
    context = context;
  }

(** CPS term with location *)
type term = term_desc with_loc
and term_desc = Cps_ast.term

(** Transform a CPS term to add location info *)
let rec add_locs_to_term ?source term =
  let open Cps_ast in
  match term with
  | TValue v -> mk_loc ?source term
  | TVar v -> mk_loc ?source term
  | TLet (x, t1, t2) -> mk_loc ?source term
  | TLetCont (k, params, body, rest) -> mk_loc ?source term
  | TApp (f, args) -> mk_loc ?source term
  | TContApp (k, args) -> mk_loc ?source term
  | TPrimApp (op, args, k) -> mk_loc ?source term
  | TIf (cond, then_t, else_t) -> mk_loc ?source term
  | TRecord fields -> mk_loc ?source term
  | TSelect (t, field) -> mk_loc ?source term
  | TCase (scrutinee, cases, default) -> mk_loc ?source term
  | THalt e -> mk_loc ?source term
  | TError msg -> mk_loc ?source term

(** Strip locations from a term *)
let rec strip_locs term =
  let open Cps_ast in
  match term.node with
  | TVar v -> TVar v
  | TLet (x, t1, t2) -> TLet (x, strip_locs t1, strip_locs t2)
  | TLetCont (k, params, body, rest) ->
      TLetCont (k, params, strip_locs body, strip_locs rest)
  | TApp (f, args) -> TApp (strip_locs f, List.map strip_locs args)
  | TContApp (k, args) -> TContApp (k, List.map strip_locs args)
  | TPrimApp (op, args, k) -> TPrimApp (op, List.map strip_locs args, k)
  | TIf (cond, then_t, else_t) ->
      TIf (strip_locs cond, strip_locs then_t, strip_locs else_t)
  | TRecord fields ->
      TRecord (List.map (fun (l, t) -> (l, strip_locs t)) fields)
  | TSelect (t, field) -> TSelect (strip_locs t, field)
  | TCase (scrutinee, cases, default) ->
      let cases' = List.map (fun (p, t) -> (p, strip_locs t)) cases in
      let default' = Option.map strip_locs default in
      TCase (strip_locs scrutinee, cases', default')