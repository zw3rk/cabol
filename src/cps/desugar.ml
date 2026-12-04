(** Desugaring stage (DEBT-D2).

    An explicit AST → AST normalization applied between semantic
    validation and the CPS transform. The pipeline previously had no
    desugaring stage — the CPS transform handled every lowering directly.
    This module establishes the stage so source-level sugar can be
    normalized before CPS, giving the transform a smaller, more uniform
    surface; further lowerings (SEARCH expansion, VALIDATE SIGNATURE
    loops, …) can migrate here incrementally.

    Current normalization — conditions to negation-normal form (NNF):
    [NOT] is pushed down to the atoms via De Morgan's laws and by
    negating comparison operators, and double negations / negated boolean
    literals are folded away. This is:
    - behavior-preserving — CABOL conditions are total booleans, so NNF
      yields the same truth value with the same short-circuit order;
    - loc-preserving — every rewritten condition node keeps the source
      location of the node it replaces, and leaf operands (whose
      [arith_expr] nodes carry the use-site locs the source map reads)
      are never touched — so source maps are unaffected.
    It also removes the boolean-negation overhead the CPS transform would
    otherwise emit for each [NOT]. *)

open Cabol_common.Ast

(** Complement of a comparison operator. The six operators form three
    exact complementary pairs, so negation is total and involutive. *)
let negate_comparison = function
  | Equal -> NotEqual
  | NotEqual -> Equal
  | LessThan -> NotLessThan
  | NotLessThan -> LessThan
  | GreaterThan -> NotGreaterThan
  | NotGreaterThan -> GreaterThan

(** Rewrite a condition into negation-normal form. *)
let rec desugar_condition (cond : condition node) : condition node =
  match cond.node with
  | CondAnd (l, r) ->
      { cond with node = CondAnd (desugar_condition l, desugar_condition r) }
  | CondOr (l, r) ->
      { cond with node = CondOr (desugar_condition l, desugar_condition r) }
  | CondNot inner ->
      (* The result replaces the whole [NOT inner] node, so it carries the
         outer node's location. *)
      { (desugar_negated inner) with loc = cond.loc }
  | _ -> cond

(** Desugar [NOT inner], pushing the negation inward toward the atoms. *)
and desugar_negated (inner : condition node) : condition node =
  let at node = { inner with node } in
  match inner.node with
  | CondNot c -> desugar_condition c (* NOT (NOT c) = c *)
  | CondTrue -> at CondFalse
  | CondFalse -> at CondTrue
  | CondCompare (l, op, r) -> at (CondCompare (l, negate_comparison op, r))
  | CondAnd (l, r) -> at (CondOr (desugar_negated l, desugar_negated r))
  | CondOr (l, r) -> at (CondAnd (desugar_negated l, desugar_negated r))
  | _ ->
      (* Atom we cannot push into (CondIdentifier, CondQualified,
         CondContains, CondContainsOp, CondIn): keep the [NOT], but
         desugar its operand for uniformity. *)
      at (CondNot (desugar_condition inner))

let desugar_value_or_condition (vc : value_or_condition node) =
  match vc.node with
  | Condition c -> { vc with node = Condition (desugar_condition c) }
  | ValueCond _ | RangeCond _ -> vc

(** Recurse through statements, rewriting every condition they carry.
    Non-nesting / non-condition statements pass through unchanged; this
    walker is best-effort normalization, so an unhandled nested form
    simply leaves its conditions for the CPS transform's [NOT] handling
    (still correct, just un-simplified).

    Physical-identity preservation (CBL-57 finding 5): the parser
    records written-operand locations keyed by the statement node it
    built, and the CPS transform looks them up by physical identity
    ([==]) so two COPY-expansions sharing one source location cannot
    collide. Rebuilding every nesting statement would break that key,
    so a statement whose desugared form is structurally equal to the
    original keeps the original node (hence its identity); only a
    statement desugaring actually changes is rebuilt. Either way the
    lowered meaning is identical. *)
let rec desugar_stmt_full ~spans ~transfer (s : statement node) : statement node =
  let at node =
    let rebuilt = { s with node } in
    if rebuilt = s then s
    else (
      (* CBL-57 finding R4-2: the parser keyed this statement's
         written-operand locations by the node it built, and the CPS
         transform looks that key up by physical identity — so a
         rebuilt node must carry its old node's entry over, or the
         lookup falls back to the structural location key two
         COPY-expansions can share. *)
      (match List.find_opt (fun (n, _) -> n == s) spans with
      | Some (_, locs) -> transfer := (rebuilt, locs) :: !transfer
      | None -> ());
      rebuilt)
  in
  match s.node with
  | IfStmt { condition; then_stmts; else_stmts } ->
      at
        (IfStmt
           {
             condition = desugar_condition condition;
             then_stmts = List.map (desugar_stmt_full ~spans ~transfer) then_stmts;
             else_stmts =
               Option.map (List.map (desugar_stmt_full ~spans ~transfer)) else_stmts;
           })
  | EvaluateStmt { expr; when_clauses; when_other } ->
      at
        (EvaluateStmt
           {
             expr;
             when_clauses =
               List.map
                 (fun (vc, stmts) ->
                   ( desugar_value_or_condition vc,
                     List.map (desugar_stmt_full ~spans ~transfer) stmts ))
                 when_clauses;
             when_other =
               Option.map (List.map (desugar_stmt_full ~spans ~transfer)) when_other;
           })
  | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
      at
        (EvaluateMatchingStmt
           {
             scrutinee;
             arms =
               List.map
                 (fun arm ->
                   {
                     arm with
                     arm_stmts =
                       List.map (desugar_stmt_full ~spans ~transfer) arm.arm_stmts;
                   })
                 arms;
             when_other =
               Option.map (List.map (desugar_stmt_full ~spans ~transfer)) when_other;
           })
  | PerformStmt p -> at (PerformStmt (desugar_perform_full ~spans ~transfer p))
  | _ -> s

and desugar_perform_full ~spans ~transfer = function
  | PerformVarying r ->
      PerformVarying
        {
          r with
          until = desugar_condition r.until;
          body = List.map (desugar_stmt_full ~spans ~transfer) r.body;
        }
  | PerformUntil { until; body } ->
      PerformUntil
        {
          until = desugar_condition until;
          body = List.map (desugar_stmt_full ~spans ~transfer) body;
        }
  | PerformVaryingMap r ->
      PerformVaryingMap
        { r with body = List.map (desugar_stmt_full ~spans ~transfer) r.body }
  | PerformTimes { count; body } ->
      (* Lane 44 r7 (G1): the count is a literal or WS numeric item
         (parser-restricted, like FROM/BY which desugar leaves
         alone); only the body desugars. *)
      PerformTimes
        { count; body = List.map (desugar_stmt_full ~spans ~transfer) body }
  | PerformTestAfter inner ->
      PerformTestAfter (desugar_perform_full ~spans ~transfer inner)
  | (PerformParagraph _ | PerformThru _) as p -> p

let desugar_stmt (s : statement node) : statement node =
  desugar_stmt_full ~spans:[] ~transfer:(ref []) s

let desugar_perform = desugar_perform_full ~spans:[] ~transfer:(ref [])

(** Desugar a whole program: normalize the conditions in every paragraph's
    statements. Divisions other than PROCEDURE are untouched.

    Span transfer (CBL-57 finding R4-2): every rebuilt statement keeps
    its parser-recorded write-span entry — the entry is re-keyed from
    the old node to the rebuilt one, so the CPS transform's
    physical-identity lookup resolves each expansion (including each
    COPY-expansion) to its own operand locations. *)
let desugar_program (prog : program) : program =
  let pd = prog.procedure.node in
  let spans = prog.write_span_stmts in
  let transfer : (statement node * loc list) list ref = ref [] in
  let ds = desugar_stmt_full ~spans ~transfer in
  let paragraphs =
    List.map
      (fun (p : paragraph node) ->
        {
          p with
          node =
            {
              p.node with
              sentences = List.map (List.map ds) p.node.sentences;
            };
        })
      pd.paragraphs
  in
  let entry_points =
    List.map
      (fun (e : entry_point node) ->
        {
          e with
          node =
            {
              e.node with
              entry_sentences =
                List.map (List.map ds) e.node.entry_sentences;
            };
        })
      pd.entry_points
  in
  let prog =
    {
      prog with
      procedure =
        { prog.procedure with node = { paragraphs; entry_points; procedure_using = pd.procedure_using } };
    }
  in
  match !transfer with
  | [] -> prog
  | moved -> { prog with write_span_stmts = moved @ prog.write_span_stmts }
