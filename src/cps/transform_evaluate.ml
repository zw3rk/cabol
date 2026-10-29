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
            Transform_expr.transform_condition ~position:"EVALUATE WHEN" ctx
              (extract_cond vc),
            transform_stmts ctx stmts,
            build_chain rest
          )
    in
    build_chain when_clauses
  else
    (* EVALUATE <expr> WHEN <value | low THRU high | condition> ...
       Desugared into a fall-through if-chain. Each WHEN selection
       object becomes a `<expr> <cmp> <object>` condition handed to
       [transform_condition], which already performs the full type
       dispatch (integer vs bytestring vs TxOutRef equality, LINKAGE
       Data unwrapping, and the Bool-literal short-circuit) and reuses
       it for range bounds via CondAnd.

       This replaces the earlier TCase encoding. That encoding had two
       defects: an identifier selection object compiled to an
       unconditional PVar match (it was never compared against the
       subject), and every PWildcard-guarded clause (Condition /
       RangeCond) was terminal — once reached it always "matched", so
       only the first such clause was ever honoured and the remaining
       WHEN clauses (and WHEN OTHER) were dead. The if-chain makes
       every clause fall through to the next on no-match. *)
    let ae loc op = { node = AEOperand op; loc } in
    let subject = OpIdentifier expr in
    (* The subject is one element value: classify it here, at its own
       recorded span, before the chain below lowers it. The synthetic
       test node still borrows the WHEN value/range span (the [ae]
       below), so emitted term locations stay byte-for-byte (the
       sourcemap goldens pin those); only the refusal moves, from the
       first WHEN value to the offending subject reference, as the
       operand-location rule requires. Check-only: no term is built,
       so a clean subject lowers exactly as before. *)
    Transform_expr.refuse_operand_element ctx
      ?loc:(Transform_expr.resolve_id_loc ctx expr)
      subject;
    let compare loc cmp value_op =
      { node = CondCompare (ae loc subject, cmp, ae loc value_op); loc }
    in
    (* Turn a WHEN selection object into the condition under which the
       clause body runs. A literal/identifier value compares for
       equality; a range desugars to `subject >= low AND
       subject <= high`; an explicit condition passes through. *)
    let clause_condition (value_or_cond : value_or_condition node) =
      (* Operands inside a selection object have no separate AST spans.
         Retain the authored WHEN value/range span on its synthetic tests,
         except that each range bound keeps its own recorded operand span
         (the parser hooks the operand rule): a CBL-62 refusal for the
         high bound must point at the bound, not at the range start. *)
      let loc = value_or_cond.loc in
      let bound_loc bound =
        match Transform_expr.resolve_operand_loc ctx bound with
        | Some l -> l
        | None -> loc
      in
      match value_or_cond.node with
      | ValueCond op -> compare loc Equal op
      | Condition cond -> cond
      | RangeCond (low, high) ->
          { node = CondAnd (compare (bound_loc low) NotLessThan low,
                            compare (bound_loc high) NotGreaterThan high);
            loc }
    in
    let default =
      match when_other with
      | Some stmts -> transform_stmts ctx stmts
      | None -> mk_value VUnit
    in
    let rec build_chain = function
      | [] -> default
      | (value_or_cond, stmts) :: rest ->
          TIf (
            Transform_expr.transform_condition ~position:"EVALUATE WHEN" ctx
              (clause_condition value_or_cond),
            transform_stmts ctx stmts,
            build_chain rest
          )
    in
    build_chain when_clauses
