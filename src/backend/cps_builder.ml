(** Span-aware CPS constructors (BE-005).

    Under [No_fields] there is deliberately no [TSelect] constructor —
    see [cps_builder.mli]. Each constructor retains its exact source span
    in a semantically transparent [TLocated] wrapper. *)

open Cabol_cps

type span = Diagnostic.loc

let synthetic_span ?(filename = "<cps-builder>") () : span =
  {
    filename;
    line_start = 1;
    line_end = 1;
    col_start = 0;
    col_end = 0;
  }

let located (span : span) term =
  let loc : Cabol_common.Ast.loc =
    { filename = span.filename; line_start = span.line_start;
      line_end = span.line_end; col_start = span.col_start;
      col_end = span.col_end }
  in
  Cps_ast.TLocated (loc, term)

let unit span =
  located span (Cps_ast.TValue Cps_ast.VUnit)

let int span n =
  located span (Cps_ast.TValue (Cps_ast.VInt n))

let integer span z =
  located span (Cps_ast.TValue (Cps_ast.VInteger z))

let bool span b =
  located span (Cps_ast.TValue (Cps_ast.VBool b))

let string span s =
  located span (Cps_ast.TValue (Cps_ast.VString s))

let var span x =
  located span (Cps_ast.TVar x)

let value span v =
  located span (Cps_ast.TValue v)

let halt span t =
  located span (Cps_ast.THalt t)

let error span msg =
  located span (Cps_ast.TError msg)

let let_ span x e body =
  located span (Cps_ast.TLet (x, e, body))

let letcont span k params body rest =
  located span (Cps_ast.TLetCont (k, params, body, rest))

let app span fn args =
  located span (Cps_ast.TApp (fn, args))

let cont_app span k args =
  located span (Cps_ast.TContApp (k, args))

let if_ span c a b =
  located span (Cps_ast.TIf (c, a, b))

let prim span op args k =
  located span (Cps_ast.TPrimApp (op, args, k))

let constr span tag fields =
  located span (Cps_ast.TConstr (tag, fields))

let case_ span scrutinee branches =
  located span (Cps_ast.TCase (scrutinee, branches))

let program ?(var_encodings = []) ~name ~params ~body () : Cps_ast.program =
  { name; params; body; var_encodings }

let c00_accept ?(name = "C00-ACCEPT") () : Cps_ast.program =
  let sp = synthetic_span ~filename:name () in
  program ~name ~params:[ "ctx" ] ~body:(halt sp (unit sp)) ()

let c00_reject ?(name = "C00-REJECT") ?(message = "c00-reject") () :
    Cps_ast.program =
  let sp = synthetic_span ~filename:name () in
  program ~name ~params:[ "ctx" ] ~body:(error sp message) ()
