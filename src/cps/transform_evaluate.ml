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
  if String.uppercase_ascii expr = "FALSE" then
    (* Lane 44 r7 (N3/P7): EVALUATE FALSE would test the negation
       of each WHEN condition — the lowering only implements the
       TRUE polarity (a bare condition arm would silently run with
       TRUE semantics, the pre-fix wrong acceptance). Refuse the
       whole construct, located at the EVALUATE statement, until
       negation is lowered. *)
    Error.raise_located !Utils.current_stmt_loc
      "EVALUATE FALSE is not supported: test each negated condition \
       under EVALUATE TRUE instead"
  else if expr = "TRUE" then
    (* Lane 76 r7: WHEN OTHER and every WHEN arm run in the entry
       state (first match wins, so no arm observes another's
       writes); the code after the EVALUATE observes the join of
       all arm-end states. Conditions lower between the arms in
       source order, as before. Inert until the r7 consumers read
       the cell.
       Lane 76 r8 (rule N1): with an explicit WHEN OTHER the arms
       are exhaustive, so the entry state is not joined in. *)
    let lane76_entry = Transform_context.lane76_snapshot_repr ctx in
    let default = match when_other with
      | Some stmts -> transform_stmts ctx stmts
      | None -> mk_value VUnit
    in
    let lane76_snaps = ref [Transform_context.lane76_snapshot_repr ctx] in
    Transform_context.lane76_restore_repr ctx lane76_entry;
    let extract_cond vc = match vc.node with
      | Condition cond -> cond
      | ValueCond _ -> Error.raise InvalidEvaluateTrueValue
      | RangeCond _ -> Error.raise InvalidEvaluateTrueValue
    in
    let rec build_chain = function
      | [] -> default
      | (vc, stmts) :: rest ->
          let cond_term =
            Transform_expr.transform_condition ~position:"EVALUATE WHEN" ctx
              (extract_cond vc)
          in
          let arm_term = transform_stmts ctx stmts in
          lane76_snaps :=
            Transform_context.lane76_snapshot_repr ctx :: !lane76_snaps;
          Transform_context.lane76_restore_repr ctx lane76_entry;
          TIf (cond_term, arm_term, build_chain rest)
    in
    let chain = build_chain when_clauses in
    (match List.rev !lane76_snaps with
     | [] -> ()
     | lane76_first :: lane76_rest_snaps ->
         Transform_context.lane76_restore_repr ctx lane76_first;
         List.iter
           (fun s ->
             let cur = Transform_context.lane76_snapshot_repr ctx in
             Transform_context.lane76_join_branches ctx lane76_entry cur s)
           lane76_rest_snaps);
    chain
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
    (* Lane 44 r3 (B4): the declared 88-level condition-names of
       the program, for the WHEN-condition-name refusal below. *)
    let declared_condition_names =
      List.concat_map
        (fun (_, conds) -> List.map fst conds)
        ctx.condition_values
    in
    let is_declared_condition name =
      name <> "OMITTED"
      && List.exists
           (fun d ->
             String.uppercase_ascii d = String.uppercase_ascii name)
           declared_condition_names
    in
    (* First declared condition-name referenced by a WHEN condition
       (through NOT/AND/OR and qualified spellings), if any. Data
       references (CondContains/CondIn/comparisons) are not
       condition-names. *)
    let rec condition_name_mentioned (cond : condition node) =
      match cond.node with
      | CondIdentifier (name, _) | CondQualified (name, _, _) ->
          if is_declared_condition name then Some name else None
      | CondNot c -> condition_name_mentioned c
      | CondAnd (a, b) | CondOr (a, b) -> (
          match condition_name_mentioned a with
          | Some _ as found -> found
          | None -> condition_name_mentioned b)
      | _ -> None
    in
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
      | Condition cond -> (
          match condition_name_mentioned cond with
          | Some name ->
              Error.raise_located (Some loc)
                (Printf.sprintf
                   "EVALUATE %s WHEN %s: %s is a condition-name \
                    (88-level); condition-names are tested only under \
                    EVALUATE TRUE — use EVALUATE TRUE, or compare the \
                    subject against a literal or data item" expr name
                   name)
          | None -> (
              match cond.node with
              | CondIdentifier (name, "")
                when not (is_declared_condition name) ->
                  (* Lane 44 r3 (B4): a WHEN bare data item compares
                     subject = value (literals and qualified items
                     already take the ValueCond path, with CBL-62/
                     CBL-67 kind checking). Undeclared names flow
                     into the comparison, whose own located
                     undeclared-identifier refusal (lane 44 r5:
                     [Transform_expr.
                       refuse_undeclared_compare_operand]) keeps the
                     historical UndefinedCondition wording instead
                     of a free CPS binder. *)
                  compare loc Equal (Cabol_common.Ast.OpIdentifier name)
              | _ -> cond))
      | RangeCond (low, high) ->
          { node = CondAnd (compare (bound_loc low) NotLessThan low,
                            compare (bound_loc high) NotGreaterThan high);
            loc }
    in
    (* Lane 76 r7: WHEN OTHER and every WHEN arm run in the entry
       state (first match wins); the code after the EVALUATE
       observes the join of all arm-end states. Clause conditions
       lower between the arms in source order, as before. Inert
       until the r7 consumers read the cell.
       Lane 76 r8 (rule N1): with an explicit WHEN OTHER the arms
       are exhaustive, so the entry state is not joined in. *)
    let lane76_entry = Transform_context.lane76_snapshot_repr ctx in
    let default =
      match when_other with
      | Some stmts -> transform_stmts ctx stmts
      | None -> mk_value VUnit
    in
    let lane76_snaps = ref [Transform_context.lane76_snapshot_repr ctx] in
    Transform_context.lane76_restore_repr ctx lane76_entry;
    let rec build_chain = function
      | [] -> default
      | (value_or_cond, stmts) :: rest ->
          let cond_term =
            Transform_expr.transform_condition ~position:"EVALUATE WHEN" ctx
              (clause_condition value_or_cond)
          in
          let arm_term = transform_stmts ctx stmts in
          lane76_snaps :=
            Transform_context.lane76_snapshot_repr ctx :: !lane76_snaps;
          Transform_context.lane76_restore_repr ctx lane76_entry;
          TIf (cond_term, arm_term, build_chain rest)
    in
    let chain = build_chain when_clauses in
    (match List.rev !lane76_snaps with
     | [] -> ()
     | lane76_first :: lane76_rest_snaps ->
         Transform_context.lane76_restore_repr ctx lane76_first;
         List.iter
           (fun s ->
             let cur = Transform_context.lane76_snapshot_repr ctx in
             Transform_context.lane76_join_branches ctx lane76_entry cur s)
           lane76_rest_snaps);
    chain
