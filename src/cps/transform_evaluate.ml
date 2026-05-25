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
                | OpLiteral s ->
                    (* EVALUATE <id> WHEN "STR" compares against
                       a bytestring field (PIC X). Emit VByteString
                       so the constant type matches what the
                       scrutinee field carries, mirroring the
                       CondIdentifier 88-level VALUE fix. *)
                    PValue (VByteString (Bytes.of_string s))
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
    (* When the scrutinee is a LINKAGE field, transform_identifier
       returns the Data field-access chain — but the PValue
       patterns produced above are native (VInt / VByteString /
       VBool) and the TCase codegen compares with native primops
       (EqualsInteger / EqualsByteString). Unwrap the scrutinee
       with PUnIData / PUnBData based on its PIC so the native
       equality applies. Non-LINKAGE scrutinees (WS variables)
       are already native and pass through unchanged. *)
    let scrutinee_is_linkage =
      Field_resolver.find_field_hierarchical
        ctx.linkage_records ctx.linkage_param_names expr <> None
    in
    let final_scrutinee =
      if not scrutinee_is_linkage then expr_term
      else
        let pic = Transform_expr.find_pic ctx expr in
        let is_bs =
          match pic with
          | Some p ->
              let has c = String.contains p c in
              has 'X' || has 'x' || has 'A' || has 'a'
          | None -> false
        in
        let primop = if is_bs then PUnBData else PUnIData in
        let unwrap_var = fresh_var "eval_unwrap" in
        let k = fresh_cont "eval_uw" in
        TLetCont (k, [unwrap_var], TVar unwrap_var,
          TPrimApp (primop, [expr_term], k))
    in
    TCase (final_scrutinee, cases, default)
