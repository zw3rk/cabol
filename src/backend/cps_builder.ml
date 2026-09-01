(** Span-aware CPS constructors (BE-005).

    Under [No_fields] there is deliberately no [TSelect] constructor —
    see [cps_builder.mli]. Phase A keeps these established constructors
    explicitly unlocated; Phase B will switch them to [TLocated] only in the
    coordinated frontend integration window. *)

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

(* Phase A deliberately accepts and discards spans. The [_] keeps the
   compatibility contract visible until the coordinated Phase B flip. *)
let[@inline] ignore_span (_span : span) = ()

let unit span =
  ignore_span span;
  Cps_ast.TValue Cps_ast.VUnit

let int span n =
  ignore_span span;
  Cps_ast.TValue (Cps_ast.VInt n)

let integer span z =
  ignore_span span;
  Cps_ast.TValue (Cps_ast.VInteger z)

let bool span b =
  ignore_span span;
  Cps_ast.TValue (Cps_ast.VBool b)

let string span s =
  ignore_span span;
  Cps_ast.TValue (Cps_ast.VString s)

let var span x =
  ignore_span span;
  Cps_ast.TVar x

let value span v =
  ignore_span span;
  Cps_ast.TValue v

let halt span t =
  ignore_span span;
  Cps_ast.THalt t

let error span msg =
  ignore_span span;
  Cps_ast.TError msg

let let_ span x e body =
  ignore_span span;
  Cps_ast.TLet (x, e, body)

let letcont span k params body rest =
  ignore_span span;
  Cps_ast.TLetCont (k, params, body, rest)

let app span fn args =
  ignore_span span;
  Cps_ast.TApp (fn, args)

let cont_app span k args =
  ignore_span span;
  Cps_ast.TContApp (k, args)

let if_ span c a b =
  ignore_span span;
  Cps_ast.TIf (c, a, b)

let prim span op args k =
  ignore_span span;
  Cps_ast.TPrimApp (op, args, k)

let program ?(var_encodings = []) ~name ~params ~body () : Cps_ast.program =
  { name; params; body; var_encodings }

let c00_accept ?(name = "C00-ACCEPT") () : Cps_ast.program =
  let sp = synthetic_span ~filename:name () in
  program ~name ~params:[ "ctx" ] ~body:(halt sp (unit sp)) ()

let c00_reject ?(name = "C00-REJECT") ?(message = "c00-reject") () :
    Cps_ast.program =
  let sp = synthetic_span ~filename:name () in
  program ~name ~params:[ "ctx" ] ~body:(error sp message) ()
