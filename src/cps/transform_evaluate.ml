(** EVALUATE / WHEN CPS transform.

    Extracted from {!Transform}. Takes a [transform_stmts] callback
    so the function can stay outside the main module's mutual
    recursion group. *)

open Cabol_common.Ast
open Cps_ast
open Transform_context

module Utils = Transform_utils
module Error = Transform_error

let fresh_var = Utils.fresh_var
let fresh_cont = Utils.fresh_cont
let mk_var = Utils.mk_var
let mk_value = Utils.mk_value

type transform_stmts_fn = context -> statement node list -> term

(** Transform EVALUATE / WHEN.

    Two shapes:
    - [EVALUATE TRUE WHEN <cond> ...]    — desugared into an
      if/else chain. Non-Condition WHEN entries are rejected.
    - [EVALUATE <expr> WHEN <value/range> ...] — a TCase whose
      patterns are derived from each WHEN clause. RangeCond
      clauses compile to nested PLte checks; the subject is
      UnIData-unwrapped first when it resolves to a LINKAGE
      integer field. *)
let transform_evaluate (transform_stmts : transform_stmts_fn)
    ctx expr when_clauses when_other =
  if expr = "TRUE" then
    let default = match when_other with
      | Some stmts -> transform_stmts ctx stmts
      | None -> mk_value VUnit
    in
    let extract_cond vc = match vc.node with
      | Condition cond -> cond
      | ValueCond _ -> Error.raise InvalidEvaluateTrueValue
      | RangeCond _ -> Error.raise InvalidEvaluateTrueValue
    in
    let rec build_chain = function
      | [] -> default
      | (vc, stmts) :: rest ->
          TIf (
            Transform_expr.transform_condition ctx (extract_cond vc),
            transform_stmts ctx stmts,
            build_chain rest
          )
    in
    build_chain when_clauses
  else
    (* Resolve expr through transform_identifier so LINKAGE subordinate
       fields (e.g. SCORE OF TEST-DATUM) produce proper TSelect chains
       instead of unbound bare TVar references. *)
    let expr_term = Transform_expr.transform_identifier ctx expr in
    let cases =
      List.map
        (fun (value_or_cond, stmts) ->
          match value_or_cond.node with
          | ValueCond op ->
              let pattern =
                match op with
                | OpIdentifier id -> PVar (fresh_var id)
                | OpLiteral s -> PValue (VString s)
                | OpInteger n -> PValue (VInt n)
                | OpBool b -> PValue (VBool b)
                | OpArrayAccess _ ->
                    Error.raise (UnsupportedPattern "Array access")
                | OpQualified _ ->
                    Error.raise (UnsupportedPattern "Qualified references")
                | OpQualifiedMulti _ ->
                    Error.raise (UnsupportedPattern "Multi-level qualified references")
                | OpQualifiedArray _ ->
                    Error.raise (UnsupportedPattern "Qualified array access")
                | OpFunctionCall _ ->
                    Error.raise (UnsupportedPattern "Function calls")
              in
              (pattern, transform_stmts ctx stmts)
          | Condition cond ->
              ( PWildcard,
                TIf
                  ( Transform_expr.transform_condition ctx cond,
                    transform_stmts ctx stmts,
                    mk_value VUnit ) )
          | RangeCond (low, high) ->
              let low_term = Transform_expr.transform_operand ctx low in
              let high_term = Transform_expr.transform_operand ctx high in
              let low_var = fresh_var "range_lo" in
              let high_var = fresh_var "range_hi" in
              let ge_var = fresh_var "ge_lo" in
              let le_var = fresh_var "le_hi" in
              let k_ge = fresh_cont "range_ge" in
              let k_le = fresh_cont "range_le" in
              (* Check if EVALUATE subject is a LINKAGE field needing UnIData.
                 LINKAGE fields are Data values; PLte requires native integers. *)
              let expr_needs_unwrap =
                Field_resolver.find_field_hierarchical
                  ctx.linkage_records ctx.linkage_param_names expr <> None
              in
              let subj_var = fresh_var "eval_subj" in
              ( PWildcard,
                TLet (subj_var, expr_term,
                  Transform_expr.maybe_unwrap_int expr_needs_unwrap subj_var
                    (fun subj_ref ->
                      TLet (low_var, low_term,
                        TLet (high_var, high_term,
                          TLetCont (k_ge, [ge_var],
                            TLetCont (k_le, [le_var],
                              TIf (TVar ge_var,
                                TIf (TVar le_var,
                                  transform_stmts ctx stmts,
                                  mk_value VUnit),
                                mk_value VUnit),
                              TPrimApp (PLte, [TVar subj_ref; TVar high_var], k_le)),
                            TPrimApp (PLte, [TVar low_var; TVar subj_ref], k_ge)))))) ))
        when_clauses
    in
    let default = Option.map (transform_stmts ctx) when_other in
    TCase (expr_term, cases, default)
