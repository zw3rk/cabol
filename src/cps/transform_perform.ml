(** PERFORM-statement CPS transforms.

    Extracted from {!Transform} so the main module stays under the
    1000-line guideline. Every function in this module takes a
    [transform_stmts] callback rather than calling into [Transform]
    directly — that's how we break the mutual recursion that used to
    pin all PERFORM logic to the [let rec ... and ...] group in
    [transform.ml].

    The callback signature is fixed by [transform_stmts_fn] below. *)

open Cabol_common.Ast
open Cps_ast
open Transform_context

module Utils = Transform_utils
module Error = Transform_error

let fresh_var = Utils.fresh_var
let fresh_cont = Utils.fresh_cont

(** Bind a primop result to a variable via a fresh identity
    continuation. Mirrors the helper of the same name in
    [transform.ml] / [transform_v3_helpers.ml]; replicated here so
    PERFORM transforms don't have to import transform.ml. *)
let bind_primop op args result_var body =
  let k = fresh_cont "perf" in
  TLetCont (k, [result_var], body, TPrimApp (op, args, k))
let mk_var = Utils.mk_var
let mk_value = Utils.mk_value

(* Lane 38 R6 R1: statement-list lowering. No per-statement boundary:
   lane-38 checks record during lowering and the final raise is at the
   end of [Transform.transform_program_unlocked]. *)
type transform_stmts_fn =
  context -> statement node list -> term

(* {1 Loop accumulator helpers}

   The fix combinator only threads its lambda parameters across
   iterations. Variables mutated in the loop body (ADD TO, SUBTRACT
   FROM, etc.) must be threaded as additional parameters, or their
   updates are lost between iterations. *)

let has_terminal_unit = Utils.has_terminal_unit
let replace_terminal_unit = Utils.replace_terminal_unit

(** Expand a PERFORM THRU range to paragraph names, mirroring
    [transform_perform_thru]'s index logic (including its
    case-sensitive comparison). Invalid ranges yield no sites here;
    the real transform raises on them as today. *)
let thru_range_names paragraph_names from_para to_para =
  let find_index name =
    let rec aux i = function
      | [] -> None
      | n :: _ when n = name -> Some i
      | _ :: rest -> aux (i + 1) rest
    in
    aux 0 paragraph_names
  in
  match (find_index from_para, find_index to_para) with
  | Some start_idx, Some end_idx when start_idx <= end_idx ->
      List.filteri (fun i _ -> i >= start_idx && i <= end_idx) paragraph_names
  | _ -> []

(** Count direct PERFORM sites per paragraph in a statement list
    (entry paragraph or error-handler bodies). Covers every statement
    form that can nest statements or PERFORMs. *)
let direct_sites_in_stmts paragraph_names stmts =
  let counts = Hashtbl.create 16 in
  let bump name =
    Hashtbl.replace counts name
      (1 + (match Hashtbl.find_opt counts name with Some n -> n | None -> 0))
  in
  let rec stmts_walk ss = List.iter stmt_walk ss
  and opt_walk = function Some ss -> stmts_walk ss | None -> ()
  and stmt_walk (s : statement node) =
    match s.node with
    | PerformStmt (PerformParagraph name) -> bump name
    | PerformStmt (PerformThru { from_para; to_para }) ->
        List.iter bump (thru_range_names paragraph_names from_para to_para)
    | PerformStmt
        (PerformVarying { body; _ } | PerformUntil { body; _ }
        | PerformVaryingMap { body; _ } | PerformTimes { body; _ }) ->
        stmts_walk body
    | PerformStmt (PerformTestAfter inner) -> (
        (* Lane 44 r7 (G1): sites inside the wrapper count exactly as
           in the wrapped loop (the parser only produces VARYING /
           UNTIL / MAP here; the rest is defensive). *)
        match inner with
        | PerformVarying { body; _ } | PerformUntil { body; _ }
        | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
            stmts_walk body
        | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> ())
    | IfStmt { then_stmts; else_stmts; _ } ->
        stmts_walk then_stmts;
        opt_walk else_stmts
    | EvaluateStmt { when_clauses; when_other; _ } ->
        List.iter (fun (_, ss) -> stmts_walk ss) when_clauses;
        opt_walk when_other
    | EvaluateMatchingStmt { arms; when_other; _ } ->
        List.iter (fun arm -> stmts_walk arm.arm_stmts) arms;
        opt_walk when_other
    | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
        stmts_walk at_end;
        List.iter (fun (_, ss) -> stmts_walk ss) when_clauses
    | SearchStmt (SearchAll { at_end; when_clause = (_, ss); _ }) ->
        stmts_walk at_end;
        stmts_walk ss
    | AddStmt { on_size_error; not_on_size_error; _ }
    | SubtractStmt { on_size_error; not_on_size_error; _ }
    | ComputeStmt { on_size_error; not_on_size_error; _ } ->
        opt_walk on_size_error;
        opt_walk not_on_size_error
    | _ -> ()
  in
  stmts_walk stmts;
  counts

(** Direct callees of a statement list: PERFORM targets and THRU
    expansions at any depth. Derived from [direct_sites_in_stmts] so
    nesting coverage matches the site counter by construction. *)
let direct_callees paragraph_names stmts =
  let tbl = direct_sites_in_stmts paragraph_names stmts in
  Hashtbl.fold (fun name _ acc -> name :: acc) tbl []

(** (PERFORM target, site span) for every paragraph PERFORM and THRU
    range member at any depth (lane 86 r23: locating cycle refusals).
    Mirrors [direct_sites_in_stmts] so coverage matches by
    construction. *)
let perform_site_locs paragraph_names stmts =
  let acc = ref [] in
  let rec stmts_walk ss = List.iter stmt_walk ss
  and opt_walk = function Some ss -> stmts_walk ss | None -> ()
  and stmt_walk (s : statement node) =
    match s.node with
    | PerformStmt (PerformParagraph name) ->
        acc := (name, s.loc) :: !acc
    | PerformStmt (PerformThru { from_para; to_para }) ->
        List.iter
          (fun m -> acc := (m, s.loc) :: !acc)
          (thru_range_names paragraph_names from_para to_para)
    | PerformStmt
        (PerformVarying { body; _ } | PerformUntil { body; _ }
        | PerformVaryingMap { body; _ } | PerformTimes { body; _ }) ->
        stmts_walk body
    | PerformStmt (PerformTestAfter inner) -> (
        match inner with
        | PerformVarying { body; _ } | PerformUntil { body; _ }
        | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
            stmts_walk body
        | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> ())
    | IfStmt { then_stmts; else_stmts; _ } ->
        stmts_walk then_stmts;
        opt_walk else_stmts
    | EvaluateStmt { when_clauses; when_other; _ } ->
        List.iter (fun (_, ss) -> stmts_walk ss) when_clauses;
        opt_walk when_other
    | EvaluateMatchingStmt { arms; when_other; _ } ->
        List.iter (fun arm -> stmts_walk arm.arm_stmts) arms;
        opt_walk when_other
    | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
        stmts_walk at_end;
        List.iter (fun (_, ss) -> stmts_walk ss) when_clauses
    | SearchStmt (SearchAll { at_end; when_clause = (_, ss); _ }) ->
        stmts_walk at_end;
        stmts_walk ss
    | AddStmt { on_size_error; not_on_size_error; _ }
    | SubtractStmt { on_size_error; not_on_size_error; _ }
    | ComputeStmt { on_size_error; not_on_size_error; _ } ->
        opt_walk on_size_error;
        opt_walk not_on_size_error
    | _ -> ()
  in
  stmts_walk stmts;
  List.rev !acc

(** All LINKAGE-declared names: every field at every level of every
    LINKAGE record plus the record binders. Used for parameter
    exclusion and LINKAGE classification throughout. *)
let linkage_declared_names ctx =
  let rec entry_names acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.Cabol_common.Ast.node with
        | Cabol_common.Ast.DataDescription desc ->
            entry_names (desc.name :: acc) desc.subordinates
        | Cabol_common.Ast.ConditionName cn -> cn.cn_name :: acc)
      acc entries
  in
  let fields =
    List.concat_map
      (fun (_, _, entries) -> entry_names [] entries)
      ctx.Transform_context.linkage_records
  in
  fields @ ctx.Transform_context.linkage_param_names

(** 88 condition-name spellings (mapped to their parent variable by
    the transform, so the spelling itself must never become a
    parameter). *)
let condition_spellings ctx =
  List.concat_map
    (fun (_, conds) -> List.map fst conds)
    ctx.Transform_context.condition_values

(** Extra loop accumulators for function paragraphs PERFORMed in the
    loop body (transitively — through pasted paragraphs as well as
    directly): every WS variable those paragraphs write must be
    threaded, or updates are lost between iterations and UNTIL
    conditions read stale values. Only function paragraphs contribute
    — pasted paragraphs splice inline, so their TLets already scope
    over the recursive call. Empty on the default path, where the
    accumulator list is exactly [collect_body_mutations] as today. *)
let function_writes_in_body ctx body =
  let funcs = ctx.Transform_context.paragraph_function_writes in
  if funcs = [] then []
  else
    let paragraph_names = ctx.Transform_context.paragraph_names in
    let direct = direct_callees paragraph_names body in
    (* Transitive closure through pasted paragraphs: a loop that
       PERFORMs a pasted paragraph which PERFORMs a function must
       still thread the function's writes. *)
    let callees_of name =
      match
        List.assoc_opt name ctx.Transform_context.paragraph_callees
      with
      | Some cs -> cs
      | None -> []
    in
    let seen = Hashtbl.create 16 in
    let rec close names =
      List.iter
        (fun n ->
          if not (Hashtbl.mem seen n) then begin
            Hashtbl.replace seen n ();
            close (callees_of n)
          end)
        names
    in
    close direct;
    let reached =
      Hashtbl.fold (fun n _ acc -> n :: acc) seen []
    in
    (* LINKAGE writes are invisible to reads (both forms resolve
       LINKAGE reads through field chains over the immutable
       context), so threading them as accumulators would only
       mistype post-loop reads: exclude them here. Kept after CBL-57
       (2026-10-24): validated programs can no longer write LINKAGE,
       but transform-direct unit tests still feed such programs
       (e.g. the linkage-accumulator CPS pins), so this stays their
       defined behaviour. *)
    let linkage = linkage_declared_names ctx in
    let is_linkage w =
      List.exists (fun u -> Transform_expr.same_ident u w) linkage
    in
    List.concat_map
      (fun n ->
        match List.assoc_opt n funcs with
        | Some w -> w
        | None -> [])
      reached
    |> List.filter (fun w -> not (is_linkage w))

(** Lane 86 r26 (review r22 B5a): pass-through state for a nested loop.

    [extra_carried ctx own] are the enclosing-loop carried names
    ([ctx.loop_carried]) the loop being lowered does not itself bind
    ([own]: its counter/key/value binders plus its body accumulators,
    compared case-insensitively like every accumulator set). The
    caller threads them as extra fix-combinator parameters —
    initialised from the enclosing scope, stepped to themselves,
    bound around the loop's rest — so a loop following another loop
    (in rest position) carries the earlier loop's state instead of
    dropping it at its application boundary. Names the loop itself
    binds need no carrying (it re-establishes them); case-insensitive
    dedup keeps one parameter per variable. Empty outside a loop's
    rest (the field starts empty and only rest lowerings extend it),
    so loop-free and body-only programs keep byte-identical UPLC. *)
let extra_carried ctx own =
  let bound v =
    List.exists
      (fun e -> String.uppercase_ascii e = String.uppercase_ascii v)
      own
  in
  let rec dedup seen = function
    | [] -> List.rev seen
    | v :: rest ->
        if bound v
           || List.exists
                (fun s ->
                  String.uppercase_ascii s = String.uppercase_ascii v)
                seen
        then dedup seen rest
        else dedup (v :: seen) rest
  in
  dedup [] ctx.loop_carried

(** Lane 86 r26 (review r22 B5a): extend the carried set with this
    loop's kernel parameters for its rest lowering. Order is
    outermost-first (the existing set) with the new names appended;
    case-insensitive dedup keeps the set minimal. *)
let extend_carried carried params =
  let rec loop seen acc = function
    | [] -> List.rev acc
    | v :: rest ->
        let u = String.uppercase_ascii v in
        if List.mem u seen then loop seen acc rest
        else loop (u :: seen) (v :: acc) rest
  in
  let seen0 =
    List.map String.uppercase_ascii carried
  in
  carried @ loop seen0 [] params
    |> List.sort_uniq String.compare

(* {1 Completion-point append (lane 41: loop-boundary write threading)}

   A loop body (or a pasted paragraph body, or a statement that
   follows a loop) must continue with [after] once it completes. The
   historical splicer ([Utils.replace_terminal_unit]) only sees
   [TValue VUnit] leaves reachable along continuation positions
   (TLet bodies, TLetCont bodies, TIf branches) — never loop exits:
   a loop application [TLet (loop, fix (... exit rest ...), call)]
   keeps its exit rest inside the fix-combinator lambda (an argument
   position), so [has_terminal_unit] is false for a body ending in a
   nested loop and the fallback [TLet]-wrap sequences [after] outside
   the loop's accumulator scope. Every write the nested loop made
   was then lost (stale accumulator parameters): nested loops gave 0,
   UNTIL loops over loop bodies never terminated, and pasted
   paragraphs ending in a loop lost even pre-loop writes.

   [append_after_loop_exits after term] sequences [after] at every
   completion point of [term]: plain [VUnit] leaves exactly as
   [replace_terminal_unit] does, plus loop-exit rests (the loop's OWN
   exits — the iteration path applying the loop's self binder is
   left alone). A [TIf] branch with no completion point that does
   not halt (a bare paragraph marker, a loop the dataflow gate keeps
   outside, a call) receives [after] via the historical [TLet]
   fallback, so every non-halting branch runs the rest exactly once
   (Y1 lane 41 r5, review N12). Bound positions (TLet/TLetCont
   values, primop and call arguments) are never entered. Returns
   [None] when [term] has no completion point (both branches halt,
   bare tail calls), in which case callers keep the historical
   [TLet] fallback.

   On loop-free terms whose every branch completes or halts this is
   exactly [replace_terminal_unit], so programs without
   marker/loop/call branch positions keep byte-identical UPLC:
   [Some t] iff [has_terminal_unit term], with [t] equal to the
   replaced term. *)

(** Source locations are transparent to codegen and budgets. *)
let rec strip_located_term = function
  | TLocated (_, t) -> strip_located_term t
  | t -> t

(** True iff [t] applies [TVar name] as a function head anywhere.
    Loop self binders are [fresh_var]-minted, so user source cannot
    spell them and no shadowing bookkeeping is needed. *)
let rec contains_self_app name t =
  match t with
  | TLocated (_, t) -> contains_self_app name t
  | TApp (TVar v, _) -> v = name
  | TApp (f, args) ->
      contains_self_app name f || List.exists (contains_self_app name) args
  | TLet (_, e, b) -> contains_self_app name e || contains_self_app name b
  | TLetCont (_, _, c, a) ->
      contains_self_app name c || contains_self_app name a
  | TIf (c, th, el) ->
      contains_self_app name c || contains_self_app name th
      || contains_self_app name el
  | TContApp (_, args) -> List.exists (contains_self_app name) args
  | TPrimApp (_, args, _) -> List.exists (contains_self_app name) args
  | TSelect (e, _) -> contains_self_app name e
  | THalt t -> contains_self_app name t
  | _ -> false

(** Lane 86 r2 (review r1 B3): true iff a [TIf] condition is a checked
    size-branch decision variable (minted by lane 86 as
    ["lane86ck..."], never by user source or other lowerings). Only
    such joins descend in [splice_kernel]; all no-clause two-self
    joins keep the pre-lane-86 [None] for byte-identity. *)
let lane86_marked_check = function
  | TVar v -> String.starts_with ~prefix:"lane86ck" v
  | _ -> false

(** Lane 86 r28 (review r26 B1b): the exact-arithmetic chain's own
    joins — the divisor sign normaliser ([exneg...]) and the
    exact-zero-divisor guard ([exzero...]), both minted only by
    [lane86_exact]. Like checked joins they complete on both arms and
    the historical splice copies the tail into each arm, turning an
    n-division chain quadratic. Recognised ONLY by
    [lane86_share_join_rest] (never by [splice_kernel]'s marked case
    above), so loop-kernel splicing keeps today's shape. *)
let lane86_marked_exact_guard = function
  | TVar v ->
      String.starts_with ~prefix:"exneg" v
      || String.starts_with ~prefix:"exzero" v
  | _ -> false

(** Lane 86 r32 (review r30 B4): the COMPUTE per-receiver overflow
    flag ([sizeovf...], minted at [transform.ml]'s checked-COMPUTE
    lowering; the nested-take spelling is already [lane86ck]). The
    outer size decision and the conditional-store guard read it, and
    the historical splice copies the following statements into both
    arms — one real copy per arm, so n consecutive checked COMPUTEs
    build 2^n nodes. Like the exact guards above, recognised ONLY by
    [lane86_share_join_rest] (never by [splice_kernel]'s marked
    case), so loop-kernel splicing and binder spellings keep today's
    shape; the join's own gates (no halt, no self, no exit) still
    decline where the splice is required. *)
let lane86_marked_sizeovf = function
  | TVar v -> String.starts_with ~prefix:"sizeovf" v
  | _ -> false

(** If [e] is a loop fixpoint application [(fix (lambda self. ...))],
    return the self binder name. Loops are the only producers of
    [fix] applications. Deliberately NOT matched through [TLocated]
    at head/binder positions (lane 42 r10, F1): no front end wraps
    [fix]/[lambda] values or self binders (CardaLog FC03 builds them
    with a raw local helper; only application nodes made by
    [Cps_builder] carry wrappers), and widening here could newly
    refuse other front ends' wrapped fix spines. See
    [tail_applies_var] for the occurring shape.
    Lane 42 r11, B1: the exemption is sound only when the fix
    application provably yields a deferred closure — the self-lambda's
    body (through [TLocated]) is itself a [lambda] application, the
    loop-kernel shape the transform (varying/until/map) and the front
    ends (e.g. FC03's nested parameter lambdas) produce. A self-lambda
    whose body halts immediately [(fix (lambda self. THalt ...))]
    runs that halt when the fix is evaluated, so it may halt and must
    be refused.
    Lane 42 r12, B1 residual (REVIEW-R5): the inner [lambda]
    application constructs a closure only for the two shapes codegen
    lowers to [Lambda] ([codegen_textual.ml]) — zero arguments (the
    marker itself, an identity closure) and exactly [[param; body]]
    with [param] a variable through [TLocated]. Any other arity, or a
    non-variable first argument, lowers to strict identity application,
    which evaluates its arguments when the fix is evaluated: an
    ordinary strict application, not a loop, and never eligible for
    the loop exemption. *)
let loop_self_of e =
  match strip_located_term e with
  | TApp (TValue (VBuiltin "fix"), [ selflam ]) -> (
      match strip_located_term selflam with
      | TApp (TValue (VBuiltin "lambda"), [ TVar self; body ]) -> (
          match strip_located_term body with
          | TApp (TValue (VBuiltin "lambda"), []) -> Some self
          | TApp (TValue (VBuiltin "lambda"), [ p; _ ]) -> (
              match strip_located_term p with
              | TVar _ -> Some self
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

(** True iff [tail] invokes the loop bound by [TLet (lv, fix, tail)]:
    a direct application, possibly under the loop-exit join
    [TLetCont] that lane 44 binds around the whole loop application
    (the invocation sits in the join's continuation body; the join
    argument is the exit code, never the invocation, so it is not
    scanned — scanning it would let a halting kernel hidden in the
    argument slip past the guard). A fix spine is a closure value,
    so recognising the invocation keeps the guard's loop-binding
    precision. Also possibly under the VARYING-IN-MAP variant's
    [PUnMapData] bind. The applied head is matched through
    [TLocated] (lane 42 r10, F1): [Cps_builder.app] wraps the head
    variable, so without this the guard misreads a genuine loop tail
    call as a non-loop binding and refuses a tree that satisfies the
    invariant. *)
let rec tail_applies_var lv t =
  match strip_located_term t with
  | TApp (f, _) -> (
      match strip_located_term f with TVar v -> v = lv | _ -> false)
  | TLetCont (_, _, cont_body, _) -> tail_applies_var lv cont_body
  | _ -> false

(** True iff [tail] applies a variable other than [lv] as its head,
    possibly under the loop-exit join [TLetCont] (mirroring
    [tail_applies_var]): the lane 42 r10/r11 negative control — a
    fix-spine binding whose tail invokes a different variable is
    sequencing after a may-halt term, not the loop invocation, and
    must still refuse even though the spine is a closure value
    (lane 86 r26 exemption in [assert_no_halt_erase]). *)
let rec tail_applies_other_var lv t =
  match strip_located_term t with
  | TApp (f, _) -> (
      match strip_located_term f with TVar v -> v <> lv | _ -> false)
  | TLetCont (_, _, cont_body, _) -> tail_applies_other_var lv cont_body
  | _ -> false

(** Lane 86 r18 (N2): the loop application at the tail of a [TLet]
    spine, if the spine ends in one: walks [TLet] bodies (through
    source locations) to the tail binding; returns the loop's [self]
    and fix spine when the tail binds a fix spine applied by its own
    bound variable. A paragraph body ending in an inline loop has
    exactly this shape ([TLet (loop_1, fix, (loop_1 ...))], possibly
    preceded by the body's straight-line bindings); the same shape
    nests inside a pasted THRU range. *)
let loop_spine_tail_fix e =
  (* The last [TLet] node of the spine: a spine that runs straight
     into a loop application ends in the loop's own binding
     ([TLet (loop_1, fix, (loop_1 ...))]); a spine ending anywhere
     else (a value, a call, a bare marker) is not loop-ending. *)
  let rec tail t =
    match strip_located_term t with
    | TLet (_, _, b) as node -> (
        match strip_located_term b with
        | TLet _ -> tail b
        | _ -> Some node)
    | _ -> None
  in
  match tail e with
  | Some (TLet (lv, fixapp, tailbody)) -> (
      match loop_self_of fixapp with
      | Some self when tail_applies_var lv tailbody -> Some (self, fixapp)
      | _ -> None)
  | _ -> None

(** Lane 86 r18 (N2): the outermost split of a [TLet] spine whose
    e-position ends in a loop application: walks the spine from the
    outside; returns the split node, its binder, the loop-ending
    e-position, the spine remainder, and the loop's [self] and fix
    spine. A pasted THRU range has exactly this shape
    ([TLet (igP, Pbody', Sstuff')] with [Pbody'] loop-ending): the
    loop sits in the middle of the spine, so the tail-only gate
    never sees it. *)
let loop_spine_prefix_split e =
  let rec find t =
    match strip_located_term t with
    | TLet (x1, e1, rest1) -> (
        match loop_spine_tail_fix e1 with
        | Some (self, fixapp) -> Some (t, x1, e1, rest1, self, fixapp)
        | None -> find rest1)
    | _ -> None
  in
  find e

let perform_marker_prefix = "__cabol_perform_"

let perform_marker name = TVar (perform_marker_prefix ^ name)

(** True iff [v] is a paragraph-call sentinel; returns the paragraph
    name when so. *)
let perform_marker_name (v : string) =
  let p = perform_marker_prefix in
  let pl = String.length p in
  if String.length v > pl && String.sub v 0 pl = p
  then Some (String.sub v pl (String.length v - pl))
  else None

module VarSet = Set.Make (String)
module VarMap = Map.Make (String)

(** Storage base name: sees through [_q_] qualification
    ([GROUP_q_LEAF] and [LEAF] name the same storage). *)
let base_var_name v =
  let sep = "_q_" in
  let slen = String.length sep in
  let n = String.length v in
  let rec last i acc =
    if i + slen > n then acc
    else if String.sub v i slen = sep then last (i + 1) (Some (i + slen))
    else last (i + 1) acc
  in
  match last 0 None with
  | None -> v
  | Some p -> String.sub v p (n - p)

(** Lambda-bound names anywhere in a term: the loop kernel's
    accumulator/counter parameters. MAP key/value iteration binders
    are TLet-bound, never lambda-bound, so they are excluded here:
    pushing a continuation that reads an iteration name into the loop
    would rebind its meaning to the in-flight entry. *)
let rec lambda_params t acc =
  match strip_located_term t with
  | TApp (TValue (VBuiltin "lambda"), [ TVar v; inner ]) ->
      lambda_params inner (VarSet.add v acc)
  | TApp (f, args) ->
      List.fold_left
        (fun a t -> lambda_params t a)
        (lambda_params f acc) args
  | TLet (_, e, b) ->
      lambda_params b (lambda_params e acc)
  | TLetCont (_, _, c, a) ->
      lambda_params a (lambda_params c acc)
  | TIf (c, th, el) ->
      lambda_params el (lambda_params th (lambda_params c acc))
  | TContApp (_, args) ->
      List.fold_left (fun a t -> lambda_params t a) acc args
  | TPrimApp (_, args, _) ->
      List.fold_left (fun a t -> lambda_params t a) acc args
  | TSelect (e, _) -> lambda_params e acc
  | THalt x -> lambda_params x acc
  | _ -> acc

(** Lane 86 r32 (review r30 B4): physical-identity memo for free-variable
    queries. Statement chaining queries free variables of the growing rest
    once per statement ([lane86_share_join_rest]'s join parameters,
    [share_after_at_top]'s sweep params), and resolution queries them per
    binder ([repair_joins], [uses_var]); each query walks the whole subterm
    while the queried rests nest physically (each new rest embeds the
    previous rest node unchanged), so the total is quadratic. Memoizing per
    physical node makes the total linear in distinct nodes: an inner rest
    hits the memo in O(1); only genuinely new nodes are visited, once each.
    Keys are weak ([Ephemeron]) so rebuilt/discarded intermediates do not
    leak — entries vanish with their nodes. Identity is physical ([==])
    with pointer-bits hashing: the [Obj.magic] reinterprets the pointer as
    an int for hashing only and the key is never dereferenced through it;
    dead keys can never match by Ephemeron semantics, and a reused address
    implies the old key is dead, so hits are always the same immutable
    term. Terms are never mutated in place, so a node's set never changes.
    Two tables because the traversals treat continuation binders
    differently ([free_vars] binds them, [body_free_vars] does not). *)
module PhysTerm = struct
  type t = term

  let equal = ( == )
  let hash t = Hashtbl.hash (Obj.magic t : int)
end

module TermMemo = Ephemeron.K1.Make (PhysTerm)

let free_memo_full : VarSet.t TermMemo.t = TermMemo.create 1024
let free_memo_body : VarSet.t TermMemo.t = TermMemo.create 1024

(** Absolute free variables ([free_vars] with an empty bound), memoized. *)
let rec abs_free_full t =
  match TermMemo.find free_memo_full t with
  | s -> s
  | exception Not_found ->
      let s =
        match t with
        | TLocated (_, t) -> abs_free_full t
        | TValue _ -> VarSet.empty
        | TVar v -> VarSet.singleton v
        | TLet (x, e, b) ->
            VarSet.union (abs_free_full e)
              (VarSet.remove x (abs_free_full b))
        | TLetCont (k, ps, c, a) ->
            let fc = abs_free_full c in
            let fc =
              List.fold_left (fun s p -> VarSet.remove p s) fc ps
            in
            let fc = VarSet.remove k fc in
            VarSet.union fc (VarSet.remove k (abs_free_full a))
        | TApp (TValue (VBuiltin "lambda"), [ TVar v; inner ]) ->
            VarSet.remove v (abs_free_full inner)
        | TApp (f, args) ->
            List.fold_left
              (fun s t -> VarSet.union s (abs_free_full t))
              (abs_free_full f) args
        | TContApp (k, args) ->
            List.fold_left
              (fun s t -> VarSet.union s (abs_free_full t))
              (VarSet.singleton k) args
        | TPrimApp (_, args, k) ->
            List.fold_left
              (fun s t -> VarSet.union s (abs_free_full t))
              (VarSet.singleton k) args
        | TIf (c, th, el) ->
            VarSet.union (abs_free_full c)
              (VarSet.union (abs_free_full th) (abs_free_full el))
        | TSelect (e, _) -> abs_free_full e
        | THalt x -> abs_free_full x
        | TConstr (_, fields) ->
            List.fold_left
              (fun s t -> VarSet.union s (abs_free_full t))
              VarSet.empty fields
        | TCase (s, branches) ->
            List.fold_left
              (fun s t -> VarSet.union s (abs_free_full t))
              (abs_free_full s) branches
        | TError _ -> VarSet.empty
      in
      TermMemo.add free_memo_full t s;
      s

(** Absolute free variables ([body_free_vars]: continuation binders in
    [TContApp]/[TPrimApp]/[TLetCont] position are not value variables),
    memoized. *)
let rec abs_free_body t =
  match TermMemo.find free_memo_body t with
  | s -> s
  | exception Not_found ->
      let s =
        match t with
        | TLocated (_, t) -> abs_free_body t
        | TValue _ -> VarSet.empty
        | TVar x -> VarSet.singleton x
        | TLet (x, e, b) ->
            VarSet.union (abs_free_body e)
              (VarSet.remove x (abs_free_body b))
        | TLetCont (_, ps, c, a) ->
            let fc = abs_free_body c in
            let fc =
              List.fold_left (fun s p -> VarSet.remove p s) fc ps
            in
            VarSet.union fc (abs_free_body a)
        | TApp (TValue (VBuiltin "lambda"), [ TVar p; b ]) ->
            VarSet.remove p (abs_free_body b)
        | TApp (f, args) ->
            List.fold_left
              (fun s t -> VarSet.union s (abs_free_body t))
              (abs_free_body f) args
        | TContApp (_, args) ->
            List.fold_left
              (fun s t -> VarSet.union s (abs_free_body t))
              VarSet.empty args
        | TPrimApp (_, args, _) ->
            List.fold_left
              (fun s t -> VarSet.union s (abs_free_body t))
              VarSet.empty args
        | TIf (c, th, el) ->
            VarSet.union (abs_free_body c)
              (VarSet.union (abs_free_body th) (abs_free_body el))
        | TSelect (e, _) -> abs_free_body e
        | THalt x -> abs_free_body x
        | TConstr (_, fields) ->
            List.fold_left
              (fun s t -> VarSet.union s (abs_free_body t))
              VarSet.empty fields
        | TCase (s, branches) ->
            List.fold_left
              (fun s t -> VarSet.union s (abs_free_body t))
              (abs_free_body s) branches
        | TError _ -> VarSet.empty
      in
      TermMemo.add free_memo_body t s;
      s

(** True free variables of a term (paragraph markers included: they
    are never bound). *)
let free_vars bound t =
  (* A bound name only filters the absolute set: binders are handled
     identically inside [abs_free_full], so diffing afterwards is
     exact. The common empty-bound call is the memo hit itself. *)
  if VarSet.is_empty bound then abs_free_full t
  else VarSet.diff (abs_free_full t) bound

(** True iff a term still calls an unresolved paragraph marker (whose
    body may read anything). *)
let rec contains_marker t =
  match t with
  | TLocated (_, t) -> contains_marker t
  | TVar v -> perform_marker_name v <> None
  | TValue _ -> false
  | TLet (_, e, b) -> contains_marker e || contains_marker b
  | TLetCont (_, _, c, a) -> contains_marker c || contains_marker a
  | TApp (f, args) ->
      contains_marker f || List.exists contains_marker args
  | TContApp (_, args) -> List.exists contains_marker args
  | TPrimApp (_, args, _) -> List.exists contains_marker args
  | TIf (c, th, el) ->
      contains_marker c || contains_marker th || contains_marker el
  | TSelect (e, _) -> contains_marker e
  | THalt x -> contains_marker x
  | TConstr (_, fields) -> List.exists contains_marker fields
  | TCase (s, branches) ->
      contains_marker s || List.exists contains_marker branches
  | TError _ -> false

(** TLet-bound names anywhere in a term (N3: a performed paragraph's
    own tail already spliced into the loop's exits binds its writes —
    e.g. [M] in [MOVE N TO M] — inside the fix spine, not as lambda
    parameters). Only [TLet] bindings count: [TLetCont] parameters are
    never added — user-named continuation parameters are iteration
    binders (MAP key/value, MATCHING, SEARCH), and pushing a
    continuation that reads such a name would rebind its meaning to
    the in-flight entry (the round-1 exclusion); freshly-minted
    continuation parameters can never collide with a
    separately-generated continuation's free variables anyway.
    Lambda binders stay covered by [lambda_params]. Loop-body writes
    are already kernel lambda parameters, so only a genuine
    exit-rest (paragraph-tail) [TLet] write can newly match. *)
let rec tlet_bound t acc =
  match strip_located_term t with
  | TLet (x, e, b) -> tlet_bound b (tlet_bound e (VarSet.add x acc))
  | TLetCont (_, _, c, a) -> tlet_bound a (tlet_bound c acc)
  | TApp (f, args) ->
      List.fold_left
        (fun s t -> tlet_bound t s)
        (tlet_bound f acc) args
  | TContApp (_, args) ->
      List.fold_left (fun s t -> tlet_bound t s) acc args
  | TPrimApp (_, args, _) ->
      List.fold_left (fun s t -> tlet_bound t s) acc args
  | TIf (c, th, el) -> tlet_bound el (tlet_bound th (tlet_bound c acc))
  | TSelect (e, _) -> tlet_bound e acc
  | THalt x -> tlet_bound x acc
  | _ -> acc

(** The exit rests of a loop fixpoint application [(fix (lambda
    self. NEXT))], mirroring [splice_loop_exits]/[splice_kernel]'s
    walk arm for arm (lambda binders, [TLet]/[TLetCont] bodies, [TIf]
    with exactly one self-applying branch — anything else stops the
    walk, exactly where the splice leaves the spine alone). A [TIf]
    with no self-applying branch contributes both branches as exits
    (control leaves the loop on both paths). A [TIf] with two
    self-applying branches is a join inside the body, not an exit:
    both arms recurse, so it contributes no exit — the splice leaves
    it alone too (lane 41 r9, review B4). A nested loop application
    in [TLet] position is entered with its own self, the way
    [append_after_loop_exits] enters it (lane 41 r9, review B5a): a
    nested halt terminates the outer kernel too, and a nested
    completion continues it, so both classify the outer loop. A nested
    exit that applies the outer [self] is a recursion-continuation,
    not an outer completion, and is skipped — otherwise a per-iteration
    nested loop would dilute an all-halting outer walk into a spurious
    mixed one (e03b must stay dropped while N4 must drop). Returns
    [None] when [fixapp] is not a [(fix ...)] application binding
    [self]. *)
let rec kernel_exits self t acc =
  match strip_located_term t with
  | TApp (TValue (VBuiltin "lambda"), [ TVar _; inner ]) ->
      kernel_exits self inner acc
  | TLet (_, e, body) ->
      let acc = kernel_exits self body acc in
      (match loop_self_of e with
       | Some inner_self -> (
           match strip_located_term e with
           | TApp (_, [ selflam ]) ->
               (* [loop_self_of] verified the [(fix ...)] shape, so the
                  single argument is the inner self-lambda, where the
                  inner exit walk starts. *)
               let inner_exits = kernel_exits inner_self selflam [] in
               List.fold_left
                 (fun a x ->
                   if contains_self_app self x then a else x :: a)
                 acc inner_exits
           | _ -> acc)
       | None -> acc)
  | TLetCont (_, _, cont_body, _) -> kernel_exits self cont_body acc
  | TIf (_, th, el) -> (
      let th_self = contains_self_app self th
      and el_self = contains_self_app self el in
      match (th_self, el_self) with
      | false, true -> kernel_exits self el (th :: acc)
      | true, false -> kernel_exits self th (el :: acc)
      | false, false -> th :: el :: acc
      | true, true ->
          (* Lane 41 r9, review B4: a two-self [TIf] is a join, not an
             exit — but either arm may still complete past its own
             recursion (a per-iteration nested computation before the
             tail call). Collecting the whole arms as exits dilutes an
             all-halting walk (e05 must drop); dropping both arms
             deletes a genuine completing path (order_listing's
             per-order validation). Descend into both arms and collect
             only the sub-exits the recursion does not dominate, the
             same treatment the one-self cases give the self arm. *)
          kernel_exits self th (kernel_exits self el acc))
  | _ -> acc

let loop_exit_rests self fixapp =
  match strip_located_term fixapp with
  | TApp (TValue (VBuiltin "fix"), [ selflam ]) -> (
      match strip_located_term selflam with
      | TApp (TValue (VBuiltin "lambda"), [ TVar self'; _ ])
        when self' = self ->
          Some (kernel_exits self selflam [])
      | _ -> None)
  | _ -> None

(** True iff [term] can never fall through to a completion point: every
    continuation path (TLet bodies, TLetCont bodies, TIf branches — the
    same positions [append_after_loop_exits] traverses) ends in a halt
    ([THalt]: GOBACK/ACCEPT) or a rejection ([TError]: REJECT).
    Anything else — a paragraph marker (whose pasted body may itself
    halt or complete), a call, a value — completes or transfers, so
    the rest of the statement list must still run after it. A loop
    application in tail position completes exactly when one of its
    exits completes, so it halts exactly when every exit halts (lane
    41 r7, review B2). Used by [append_after_loop_exits] to decide
    which continuation-less branches keep the historical bare shape
    (halts) and which receive the rest via the TLet fallback (Y1 lane
    41 r5, review N12). *)
let rec branch_halts term =
  match strip_located_term term with
  | THalt _ | TError _ -> true
  | TLet (x, e, body) ->
      branch_halts body
      ||
      (match loop_self_of e with
       | Some self when tail_applies_var x body ->
           loop_exits_halt_info self e = `All
       | _ -> false)
  | TLetCont (_, _, cont_body, _) -> branch_halts cont_body
  | TIf (_, th, el) -> branch_halts th && branch_halts el
  | _ -> false

(** True iff some continuation path of [term] ends in a halt ([THalt]:
    GOBACK/ACCEPT) — as opposed to a rejection ([TError]), which
    codegen compiles to a failing [Error] term. A [THalt] in a [TLet]
    value slot is erased by codegen ([THalt t] emits just [t]:
    "Halt just returns the value"), so the UPLC lambda-application
    for the [TLet] still runs the body. Callers that find no
    completion point must therefore drop the rest instead of wrapping
    when this holds (Y1 lane 41 r5: GOBACK-ending paragraphs and bare
    mid-list halts). A loop application in tail position whose every
    exit halts never completes, so the rest is dead on every path
    through it (lane 41 r7, review B2); a loop with a completing exit
    still completes, exactly like a call. *)
and reaches_thalt term =
  match strip_located_term term with
  | THalt _ -> true
  | TLet (x, e, body) ->
      reaches_thalt body
      ||
      (match loop_self_of e with
       | Some self when tail_applies_var x body ->
           loop_exits_halt_info self e = `All
       | _ -> false)
  | TLetCont (_, _, cont_body, _) -> reaches_thalt cont_body
  | TIf (_, th, el) -> reaches_thalt th || reaches_thalt el
  | _ -> false

(** How a loop application's exits halt: [`All] when every exit rest
    halts ([branch_halts], so rejections count — the rest is dead
    either way), [`Some] when at least one exit reaches a halt and at
    least one completes, [`None] when no exit halts or the exits
    cannot be established (not a loop spine, or an empty walk — a
    kernel whose top check does not recurse completes through its
    own rest, which the splice cannot thread, so the historical
    behavior stands there). The exits are classified with the
    loop-aware predicates above, so nested loops are handled by
    recursion. *)
and loop_exits_halt_info self fixapp =
  match loop_exit_rests self fixapp with
  | Some (_ :: _ as exits) ->
      if List.for_all branch_halts exits then `All
      else if List.exists reaches_thalt exits then `Some
      else `None
  | _ -> `None

(** Conservative halt reachability (lane 41 r9, H1 invariant): true if
    any [THalt] (GOBACK / ACCEPT / STOP-style halt) can execute when
    [term] runs. Descends through [TLet] bodies and right-hand sides
    (a halt there is strict: it executes, and codegen erases it in
    value position), [TLetCont] continuations and arguments, [TIf]
    arms (EVALUATE lowers to [TIf], so case arms are covered),
    selections, loop fixpoint spines (kernel lambdas, bodies, and
    exit rests at any nesting depth), and pasted paragraph bodies; an
    unresolved paragraph-call marker counts as halting (its body is
    unknown here — resolution sites recheck once it resolves).
    Descending stops only inside ordinary (non-kernel) lambdas: a
    closure value's body does not run at the binding point, and the
    pipeline produces no applied non-kernel lambdas. Applications,
    continuation applications, and primops take operands only
    (values: halts arise in statement positions, never inside
    operands). [TError] (REJECT) is not a halt: it compiles to a
    failing [Error] term that propagates past any sequenced rest, so
    it never erases. [branch_halts]/[reaches_thalt] answer the
    loop-aware "every/some path" questions for the precise drop
    paths; this predicate is the conservative backstop behind every
    fallback that sequences a rest after a term. A [fix]-headed
    application that is not a recognized loop spine ([loop_self_of])
    strictly applies its self-lambda at binding time, so it is
    conservatively may-halt (lane 42 r12, REVIEW-R5 residual:
    non-closure marker applications evaluate their arguments). *)
let rec may_halt_in in_kernel t =
  match t with
  | TLocated (_, t) -> may_halt_in in_kernel t
  | THalt _ -> true
  | TError _ | TValue _ -> false
  | TVar v -> perform_marker_name v <> None
  | TLet (_, e, b) -> may_halt_in in_kernel b || may_halt_in in_kernel e
  | TLetCont (_, _, c, a) ->
      may_halt_in in_kernel c || may_halt_in in_kernel a
  | TIf (c, th, el) ->
      may_halt_in in_kernel c || may_halt_in in_kernel th
      || may_halt_in in_kernel el
  | TSelect (e, _) -> may_halt_in in_kernel e
  | TApp (TValue (VBuiltin "fix"), [ selflam ]) as fixapp -> (
      (* Lane 42 r12, B1 residual (REVIEW-R5): only a recognized loop
         spine evaluates to a deferred closure without running anything.
         Any other [fix]-headed application strictly applies its
         self-lambda, evaluating a non-closure marker application at
         binding time — conservatively may-halt, so the guard refuses
         rather than exempting it as a loop. *)
      match loop_self_of fixapp with
      | Some _ -> may_halt_in true selflam
      | None -> true)
  | TApp (TValue (VBuiltin "fix"), _) -> true
  | TApp (TValue (VBuiltin "lambda"), [ TVar _; inner ]) ->
      in_kernel && may_halt_in true inner
  | TConstr _ | TCase _ -> false
  | TApp _ | TContApp _ | TPrimApp _ -> false

let may_halt t = may_halt_in false t

(** Wrap-safety for sequencing a rest after a halt (lane 41 r8 merge
    of lane 34): [TLet]-wrapping [s] with a rest preserves semantics
    (the rest never runs past a taken halt) AND the historical
    pre-lane-41 [TLet] shape that O3 totprec erasure needs — UNLESS
    [s] can deliver a bare halt as a value. Codegen erases [THalt] in
    value position ([THalt t] emits just [t]), so wrapping a
    value-position halt would run the rest past it (lane 41 r5 Y1:
    bare mid-list GOBACK/ACCEPT, or a statement tail of them). A halt
    under a branch ([TIf] arms) or inside a loop's fix spine
    propagates past any wrapped rest, so wrapping stays safe there —
    and preserves the historical shape (lane-34 gap cells: a dead
    faulting [IF] in value position is erased at O1+; bare it is
    kept). Rejections ([TError]) propagate through application, so
    wrapping stays safe there too. Implies [reaches_thalt]; strictly
    narrower (composite halts wrap). *)
let rec halt_needs_drop s =
  match strip_located_term s with
  | THalt _ -> true
  | TError _ -> false
  | TLet (x, e, body) ->
      halt_needs_drop body
      ||
      (match loop_self_of e with
       | Some self when tail_applies_var x body ->
           loop_exits_halt_info self e = `All
       | _ -> false)
  | TLetCont (_, _, cont_body, _) -> halt_needs_drop cont_body
  | _ -> false

(** Lane 41 r10, K1/K2 (REVIEW-R3 B7/B8): no TLet wrapper is ever kept
    after a term that may halt — codegen lowers [THalt t] to just [t], so
    any [TLet (x, e, b)] with [may_halt e] erases the halt, whatever [b]
    is (a unit [b] replaces the payload; a call [b] continues the loop).
    After such a term a rest is threaded through every completion point,
    dropped when the term halts on every path, or the PERFORM is refused.
    Never wrapped. The r9 payload-agreement rule ([halt_rest_keeps_wrap],
    structural [TVar] comparison across the paragraph scope plus
    [TError]-matches-anything) and the unit/bare-call wrap exemptions are
    deleted: the pasted body rebinds [N] by [TLet] shadowing, so
    structural equality is not value agreement. *)

(** Outermost kernel lambda parameters of a fix spine
    [(fix (lambda self. (lambda p. ...)))] in source order, self
    first: the iteration driver (numeric counter, map entry list)
    sits at position 1 when the loop threads one. *)
let rec kernel_params t =
  match strip_located_term t with
  | TApp (TValue (VBuiltin "fix"), [ selflam ]) -> kernel_params selflam
  | TApp (TValue (VBuiltin "lambda"), [ TVar p; inner ]) ->
      p :: kernel_params inner
  | _ -> []

(** Kernel parameters rebound directly around a recursive
    self-application ([TLet (p, _, self-app)]): the numeric loop's
    per-iteration counter increment. Used only to identify the
    loop-local iteration drivers of spines with no machinery
    registration (non-PERFORM fix builders); PERFORM lowerings
    register their counters exactly (see [Utils.mark_loop_machinery]),
    so the gate below consults the registration instead of guessing
    by term shape. *)
let rebound_drivers self params t =
  let rec walk acc t =
    match strip_located_term t with
    | TLet (x, e, b) ->
        let acc =
          match strip_located_term b with
          | TApp (f, _) -> (
              match strip_located_term f with
              | TVar s when s = self && List.mem x params -> (
                  match strip_located_term e with
                  | TLetCont _ -> VarSet.add x acc
                  | _ -> acc)
              | _ -> acc)
          | _ -> acc
        in
        walk (walk acc e) b
    | TLetCont (_, _, c, a) -> walk (walk acc c) a
    | TApp (f, args) ->
        List.fold_left walk (walk acc f) args
    | TContApp (_, args) -> List.fold_left walk acc args
    | TPrimApp (_, args, _) -> List.fold_left walk acc args
    | TIf (c, th, el) -> walk (walk (walk acc c) th) el
    | TSelect (e, _) -> walk acc e
    | THalt x -> walk acc x
    | _ -> acc
  in
  walk VarSet.empty t

(** Lane 86 r18 (N2): the registered machinery of a fix spine
    built by a PERFORM lowering: (counter, declared-store) pairs.
    [None] for spines from non-PERFORM fix builders (historical
    shape rule country) and for terms with no loop self. *)
let registered_machinery fixapp =
  match loop_self_of fixapp with
  | Some self -> Utils.loop_machinery_of self
  | None -> None

(** Lane 86 r18 (N2): the loop-local iteration drivers whose
    bindings are per-execution state, not a shared store: registered
    counters that do NOT denote a declared store. A pushed rest may
    observe such a driver's exit value only where execution carries
    it (see [has_unsafe_counter_read]); anywhere else the driver
    denotes the outer store or a later copy's fresh binding. A
    declared counter's exit value threads the store, so it never
    vetoes. *)
let undeclared_drivers fixapp =
  match registered_machinery fixapp with
  | Some vars ->
      List.filter_map
        (fun (v, declared) -> if declared then None else Some v)
        vars
  | None -> []

(** Exact alpha-equality (lane 42 W4, pairing fixed lane 42 R3):
    simultaneous traversal pairing bound value variables and bound
    continuation names positionally; free names must be identical;
    locations transparent. Guards the hash groups against collisions
    before any sharing. *)
let alpha_equal_terms_full t1 t2 =
  (* Positional binder lookup (lane 42 R3): [pairs] maps pattern
     binders to candidate binders, most recent (innermost) first. A
     name occurrence is identified by the index of its innermost
     binder: the first pair whose fst (pattern side) or snd
     (candidate side) spells the name. *)
  let pos_fst x pairs =
    let rec go i = function
      | [] -> None
      | (a, _) :: rest -> if a = x then Some i else go (i + 1) rest
    in
    go 0 pairs
  in
  let pos_snd y pairs =
    let rec go i = function
      | [] -> None
      | (_, b) :: rest -> if b = y then Some i else go (i + 1) rest
    in
    go 0 pairs
  in
  (* Bijective binder pairing (lane 42 R3): two occurrences are the
     same variable iff both sides are free (no innermost binder on
     either side) and spelled the same, or both bound at the same
     pair position. The one-directional test this replaces accepted
     a free pattern name against a same-spelled bound candidate
     name (and the [Some] branch never checked the candidate side
     was bound innermost), so a loop over the WS item I matched a
     loop binding I as its counter and the shared jump read the
     wrong value (review B1). Same rule governs value names
     ([pairs]) and continuation names ([pairs_c]). *)
  let same_at pairs x y =
    match (pos_fst x pairs, pos_snd y pairs) with
    | None, None -> x = y
    | Some i, Some j -> i = j
    | _ -> false
  in
  let rec eq pairs pairs_c t1 t2 =
    match (t1, t2) with
    | TLocated (_, t1), _ -> eq pairs pairs_c t1 t2
    | _, TLocated (_, t2) -> eq pairs pairs_c t1 t2
    | TValue v1, TValue v2 -> v1 = v2
    | TVar x, TVar y -> same_at pairs x y
    | TError e1, TError e2 -> e1 = e2
    | TLet (x, e, b), TLet (x', e', b') ->
        eq pairs pairs_c e e' && eq ((x, x') :: pairs) pairs_c b b'
    | TLetCont (k, ps, c, a), TLetCont (k', ps', c', a') -> (
        match
          (try
             List.fold_left2
               (fun acc p p' ->
                 match acc with None -> None | Some l -> Some ((p, p') :: l))
               (Some []) ps ps'
           with Invalid_argument _ -> None)
        with
        | None -> false
        | Some ppairs ->
            eq (ppairs @ pairs) ((k, k') :: pairs_c) c c'
            && eq pairs ((k, k') :: pairs_c) a a')
    | TApp (TValue (VBuiltin "lambda"), [ TVar v; inner ]), TApp
        ( TValue (VBuiltin "lambda"),
          [ TVar v'; inner' ] ) ->
        eq ((v, v') :: pairs) pairs_c inner inner'
    | TApp (f, args), TApp (f', args') -> (
        match
          List.fold_left2
            (fun acc a a' -> acc && eq pairs pairs_c a a')
            true args args'
        with
        | res -> res && eq pairs pairs_c f f'
        | exception Invalid_argument _ -> false)
    | TContApp (k, args), TContApp (k', args') ->
        same_at pairs_c k k'
        &&
        (try List.for_all2 (eq pairs pairs_c) args args'
         with Invalid_argument _ -> false)
    | TPrimApp (op, args, k), TPrimApp (op', args', k') ->
        op = op'
        && same_at pairs_c k k'
        &&
        (try List.for_all2 (eq pairs pairs_c) args args'
         with Invalid_argument _ -> false)
    | TIf (c, th, el), TIf (c', th', el') ->
        eq pairs pairs_c c c' && eq pairs pairs_c th th'
        && eq pairs pairs_c el el'
    | TSelect (e, f), TSelect (e', f') -> f = f' && eq pairs pairs_c e e'
    | THalt t, THalt t' -> eq pairs pairs_c t t'
    | _ -> false
  in
  eq [] [] t1 t2

(* Lane-42 R5 physical-identity shortcut: [t1] and [t2] are compared
   under the empty environment here, and identical traversal of the
   same object pairs every binder with itself, so [same_at] holds at
   every occurrence and the result is [true] — exactly what the full
   traversal below would compute, in O(1). In particular the sweep's
   [replace_occurrences] always re-tests a group's [sample1] against
   the body site it was scanned from (the same object); that hit now
   costs nothing. No decision changes: the returned boolean is the
   same, only faster. *)
let alpha_equal_terms t1 t2 =
  if t1 == t2 then true else alpha_equal_terms_full t1 t2

(** Lane 86 r18 (N2): true iff [term], walked in execution (preorder,
    branch-sensitive) order, reads a counter name (base-name match)
    unsafely for the gate loop [gate_fixapp]: either before any loop
    binding it (rule (a) — a pre-loop use in its own paragraph
    (c62), an earlier THRU-range paragraph (c17) or middle paragraph
    (c26), a later copy's pre-loop read, or a post-return read with
    no later copy (R18A-after/safter/thru-nows, R21-c51): the read
    denotes the outer store or nothing, not the loop's exit value)
    or covered only by a loop that is not a copy of the gate loop
    (rule (b) — R18A-twoloop-nows: MAIN's read follows loop2, so it
    looks covered, but loop2 is a different loop whose scope ends
    before MAIN; threading it into loop1's exits would rebind it).
    Reads covered by the gate loop's own later copies (m3,
    rt04..rt14, n201-n214, rk02/rk26: the second paste rebinds the
    name first) are safe and the push proceeds. Shadowing binders
    are honored: a read under an inner binder for the same name
    denotes that binding. A loop header marks its bound names before
    its kernel is walked, so takes performed from inside the loop
    body count as covered (they run under the loop's bindings). *)
let has_unsafe_counter_read gate_fixapp counters term =
  let is_counter v =
    List.exists (fun c -> base_var_name c = base_var_name v) counters
  in
  let cover_add cover v loop_term =
    (base_var_name v, loop_term)
    :: List.remove_assoc (base_var_name v) cover
  in
  let cover_union cover names loop_term =
    VarSet.fold (fun v c -> cover_add c v loop_term) names cover
  in
  let cover_inter c2 c3 =
    List.filter
      (fun (k, t) -> (
         match List.assoc_opt k c3 with
         | Some t' -> alpha_equal_terms t t'
         | None -> false))
      c2
  in
  let rec walk bound cover term =
    match strip_located_term term with
    | TValue _ | TError _ -> (false, cover)
    | TVar v -> (
        match
          ((not (VarSet.mem v bound)) && is_counter v,
           List.assoc_opt (base_var_name v) cover)
        with
        | false, _ -> (false, cover)
        | true, None -> (true, cover)
        | true, Some loop_term ->
            (not (alpha_equal_terms loop_term gate_fixapp), cover))
    | TLet (x, e, b) ->
        let v1, cover1 = walk bound cover e in
        if v1 then (true, cover1)
        else walk (VarSet.add x bound) cover1 b
    | TLetCont (k, ps, c, a) ->
        let v1, cover1 = walk bound cover a in
        if v1 then (true, cover1)
        else
          let bound' =
            List.fold_left
              (fun s p -> VarSet.add p s)
              (VarSet.add k bound) ps
          in
          walk bound' cover1 c
    | TApp (f, args) -> (
        match strip_located_term f with
        | TValue (VBuiltin "lambda") -> (
            match args with
            | TVar p :: [ body ] ->
                walk (VarSet.add p bound) cover body
            | _ ->
                let rec fold_args s = function
                  | [] -> (false, s)
                  | a :: rest -> (
                      match walk bound s a with
                      | true, s' -> (true, s')
                      | false, s' -> fold_args s' rest)
                in
                fold_args cover args)
        | TValue (VBuiltin "fix") -> (
            match args with
            | [ selflam ] -> (
                match loop_self_of term with
                | Some _ ->
                    let names =
                      tlet_bound term
                        (lambda_params term VarSet.empty)
                    in
                    let cover' = cover_union cover names term in
                    let bound' = VarSet.union bound names in
                    walk bound' cover' selflam
                | None ->
                    walk bound cover selflam)
            | _ -> (false, cover))
        | _ ->
            let v1, cover1 = walk bound cover f in
            if v1 then (true, cover1)
            else
              let rec fold_args s = function
                | [] -> (false, s)
                | a :: rest -> (
                    match walk bound s a with
                    | true, s' -> (true, s')
                    | false, s' -> fold_args s' rest)
              in
              fold_args cover1 args)
    | TContApp (_, args) | TPrimApp (_, args, _) ->
        let rec fold_args s = function
          | [] -> (false, s)
          | a :: rest -> (
              match walk bound s a with
              | true, s' -> (true, s')
              | false, s' -> fold_args s' rest)
        in
        fold_args cover args
    | TIf (c, th, el) ->
        let v1, cover1 = walk bound cover c in
        if v1 then (true, cover1)
        else
          let v2, cover2 = walk bound cover1 th in
          let v3, cover3 = walk bound cover1 el in
          (v2 || v3, cover_inter cover2 cover3)
    | TSelect (e, _) -> walk bound cover e
    | THalt x -> walk bound cover x
    | TConstr _ | TCase _ -> (false, cover)
    | TLocated _ -> (false, cover)
  in
  fst (walk VarSet.empty [] term)

(** Dataflow gate for entering a loop's fix spine: push [after] into
    the loop's exits only when it can observe the loop's accumulator
    state — an unresolved paragraph call, a free variable sharing
    a storage base name with one of the kernel's lambda parameters,
    or (N3) a free variable sharing a base name with a TLet binding
    inside the spine: a performed paragraph's own tail already
    spliced into the loop's exits (a loop anywhere inside the
    paragraph — first, middle, or last statement — followed by
    writes the caller continuation reads). A halt (GOBACK/ACCEPT) in
    any exit also forces the push (B2): halting exits keep no
    continuation, completing exits receive [after], and when all
    exits halt there is no completion for [after] at all. Otherwise
    the historical outside-scope sequencing is observably identical
    (same values on every path) and is kept, so programs whose values
    this lane does not repair keep byte-identical UPLC. A loop-free
    [after] that merely replaces unit terminals never reaches this
    gate. *)

(** CPS node count. [TLocated] is transparent so source maps do not
    move the budget; every other node counts 1 plus its children.
    (Moved up from the pasted-size section: the lane-42 statistics
    wrapper below needs it, and OCaml needs the definition first.) *)
let rec cps_node_count term =
  let sum counts = List.fold_left ( + ) 0 counts in
  match term with
  | TLocated (_, t) -> cps_node_count t
  | TValue _ | TVar _ | TError _ -> 1
  | TLet (_, e, b) -> 1 + cps_node_count e + cps_node_count b
  | TLetCont (_, _, c, a) -> 1 + cps_node_count c + cps_node_count a
  | TApp (f, args) -> 1 + cps_node_count f + sum (List.map cps_node_count args)
  | TContApp (_, args) -> 1 + sum (List.map cps_node_count args)
  | TPrimApp (_, args, _) -> 1 + sum (List.map cps_node_count args)
  | TIf (c, t, e) -> 1 + cps_node_count c + cps_node_count t + cps_node_count e
  | TSelect (e, _) -> 1 + cps_node_count e
  | TConstr (_, fields) ->
      1 + List.fold_left (fun acc f -> acc + cps_node_count f) 0 fields
  | TCase (s, branches) ->
      1 + cps_node_count s
      + List.fold_left (fun acc b -> acc + cps_node_count b) 0 branches
  | THalt t -> 1 + cps_node_count t

(* {1 Continuation-sharing statistics (lane 42 W1)}

   Default-off per-compile diagnostic ([CABOL_DEBUG_CONT_STATS=1]
   prints one [cont-stats push ...] line per top-level
   [append_after_loop_exits] call that splices a continuation). Each
   line reports the call site, how many completion points received a
   copy of the continuation ([copies]), how many loop terms had their
   exits threaded ([loops]), the CPS node count of one copy, and the
   source line of the pushed continuation. Output goes to stderr;
   normal builds (flag unset) are unaffected: the counters ride on
   the existing traversal and the tree is built identically. *)

let cont_stats_enabled () =
  Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_CONT_STATS" = Some "1"

(** Sweep phase timers (lane 42 R4 P1): accumulated [Sys.time] CPU
    seconds per [sweep_shared_continuations] invocation ([scan]:
    [scan_subtrees]; [groups]: group filter/sort; [trial]: each
    [try_groups] trial including its node counts; [share]:
    [share_after_at_top] within a trial; [replace]:
    [replace_occurrences] (structural prefilter plus exact test)
    within a share; [total]: the whole sweep).
    Reset at sweep entry, printed only under [CABOL_DEBUG_CONT_STATS=1].
    When the flag is unset the clock is never read and no line is
    printed, so the tree is built identically. *)
let sweep_t_scan = ref 0.0
let sweep_t_groups = ref 0.0
let sweep_t_trial = ref 0.0
let sweep_t_share = ref 0.0
let sweep_t_replace = ref 0.0
let sweep_t_total = ref 0.0
let sweep_n_trials = ref 0

let sweep_timeit r f =
  if not (cont_stats_enabled ()) then f ()
  else
    let t0 = Sys.time () in
    let y = f () in
    r := !r +. (Sys.time () -. t0);
    y

let sweep_timers_reset () =
  sweep_t_scan := 0.0;
  sweep_t_groups := 0.0;
  sweep_t_trial := 0.0;
  sweep_t_share := 0.0;
  sweep_t_replace := 0.0;
  sweep_t_total := 0.0;
  sweep_n_trials := 0

type push_count = {
  mutable copies : int;
  mutable loops : int;
  veto_scope : Cps_ast.term option ref;
  paste_writes : VarSet.t ref;
}
(** Per top-level push: [copies] counts [TValue VUnit] completion
    points where the continuation is spliced (one textual copy each);
    [loops] counts loop terms whose exits were threaded.
    [veto_scope] carries the nearest enclosing paste-level outer rest
    down the descent: inner loop gates vet against it (same-copy
    rests always observe their own loop's exit; only the outer rest
    can leak). [None] outside any paste: gates vet their own rest.
    [paste_writes] carries the value binders dominating the current
    descent point ([TLet] binders on the path, [TLetCont] parameters
    around their continuation body; restored on exit): the writes
    made on the paste path before the loop the gate guards. *)

(** First source line in preorder with a real filename, or 0 for
    fully synthesized terms (e.g. a loop's recursive call). Used for
    the lane-42 statistics attribution. *)
let rec cont_stats_line term =
  let rec find = function
    | [] -> 0
    | t :: rest -> ( match cont_stats_line t with 0 -> find rest | n -> n)
  in
  match term with
  | TLocated (loc, t) ->
      if loc.filename <> "" then loc.line_start else cont_stats_line t
  | TLet (_, a, b) -> find [ a; b ]
  | TLetCont (_, _, c, b) -> find [ c; b ]
  | TApp (f, args) -> find (f :: args)
  | TContApp (_, args) -> find args
  | TPrimApp (_, args, _) -> find args
  | TIf (c, t, e) -> find [ c; t; e ]
  | TSelect (r, _) -> cont_stats_line r
  | THalt t -> cont_stats_line t
  | TConstr (_, fields) -> find fields
  | TCase (s, branches) -> find (s :: branches)
  | TValue _ | TVar _ | TError _ -> 0

let inherited_scope count after =
  match !(count.veto_scope) with Some t -> t | None -> after

let loop_push_needed ?veto_scope ?(site = "") ?(paste = VarSet.empty) fixapp after =
  contains_marker after
  ||
  (* B2 (lane 41 r7): a halt (GOBACK/ACCEPT) in a loop application's
     exits is erased by codegen in value position, so sequencing
     [after] outside the loop would run it past the halt. Push
     [after] into the exits — halting exits keep no continuation,
     completing exits receive it — whenever any exit halts, even
     when [after] shares no accumulator names with the loop. *)
  (match loop_self_of fixapp with
   | Some self -> loop_exits_halt_info self fixapp <> `None
   | None -> false)
  ||
  let bound = lambda_params fixapp VarSet.empty in
  let bound = tlet_bound fixapp bound in
  (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_VETO" with
  | Some "1" ->
      Printf.eprintf "GATE site=%s registered=%b self=%b\n%!"
        site
        (registered_machinery fixapp <> None)
        (loop_self_of fixapp <> None)
  | _ -> ());
  (* Lane 86 r18 (N2): registered PERFORM spines thread every bound
     name (counter included — the splice below threads the rest
     only into loop exits, so a rest reading the counter observes
     its final value). Spines from non-PERFORM fix builders keep
     the historical driver exclusion. *)
  let bound =
    match registered_machinery fixapp with
    | Some _ -> bound
    | None -> (
        match loop_self_of fixapp with
        | Some self -> (
            match kernel_params fixapp with
            | _ :: _ as params ->
                VarSet.diff bound (rebound_drivers self params fixapp)
            | [] -> bound)
        | None -> bound)
  in
  (* Lane 86 r18 (N2): the numeric counter's exit value is observable
     loop-carried state, exactly like an accumulator's — COBOL exposes
     the counter's final value after the loop, and the single-paragraph
     lowering runs the loop's own rest inside the exit scope on every
     form. The lane-41 r8 exclusion dropped iteration drivers rebound
     around the recursive call from this gate on the theory that such
     a name denotes in-flight iteration state; but the splice below
     threads [after] only into the loop's EXITS (never the kernel), so
     a rest reading the counter observes its final value, not an
     in-flight one. Excluding it stranded the post-loop continuation
     outside the loop's scope: with PERFORM P THRU S performed twice
     and an inline loop in P, main's default route lost the loop's
     effects after the loop (rt04 gave 0 for 33, rt05 99 for 33).
     [self], accumulators, counter and [TLet]-spine bindings all
     justify the push. *)
  let free = free_vars VarSet.empty after in
  let shared_by base_ok =
    VarSet.exists
      (fun v ->
        VarSet.exists
          (fun b ->
            base_var_name b = base_var_name v && base_ok b)
          bound)
      free
  in
  let shared = shared_by (fun _ -> true) in
  (* Lane 86 r18 (N2) cover veto: a rest reading a loop-local
     counter unsafely for this loop ([has_unsafe_counter_read])
     denotes the outer store or nothing, not the exit value
     (c17/c26/c62 gave the outer 0 on main; the push rebinds the
     read and lane 69 refuses it; R18A-after/safter/thru-nows and
     R21-c51 read post-return with no covering copy). Reads covered
     by the loop's own later copies are safe. The veto applies only
     when the push is needed solely for counters: a rest the loop
     must thread for accumulator (or other non-counter) reasons
     pushes as on main, and counter reads ride along (R6-EXACT
     twins evaluate; on main the same accumulator pushes thread the
     rest while free counter reads refuse). [veto_scope] is the
     subterm the cover is checked on: prefix sites (loop in the
     pasted head) check the outer rest (the same-copy rest is
     always safe); everywhere else the pushed term itself. *)
  let scope = match veto_scope with Some t -> t | None -> after in
  let counters = undeclared_drivers fixapp in
  let counter_base v =
    List.exists (fun c -> base_var_name c = base_var_name v) counters
  in
  let shared_noncounter = shared_by (fun b -> not (counter_base b)) in
  (* Lane 86 r20 (B1+B4): writes made on the paste path before the
     loop — the enclosing spine's bindings above the loop application
     (the caller's [~paste] set), not only variables the loop itself
     binds. When the rest reads such a write, leaving the rest
     outside drops it (the paste is bound to an ignore binder), so
     the rest belongs in the loop's exits, where the spine bindings
     are in scope. A rest reading such a write through a non-counter
     name pushes unconditionally; a counter-only match goes through
     the same cover veto as a loop-bound counter read. *)
  let paste_shared =
    VarSet.exists
      (fun v ->
        VarSet.exists
          (fun b -> base_var_name b = base_var_name v)
          paste)
      free
  in
  let paste_shared_noncounter =
    VarSet.exists
      (fun v ->
        VarSet.exists
          (fun b ->
            base_var_name b = base_var_name v && not (counter_base b))
          paste)
      free
  in
  let veto_ok =
    lazy
      (shared_noncounter
      ||
      (* Cover veto: a rest reading a loop-local counter unsafely for
         this loop ([has_unsafe_counter_read]: uncovered, or covered
         only by a non-copy loop) denotes the outer store or nothing,
         not the exit value. Prefix/tail sites (the loop sits in the
         pasted head [e], so the same-copy rest is always safe) check
         the outer rest; everywhere else the pushed term itself. *)
      (match counters with
      | [] -> true
      | _ ->
          let unsafe = has_unsafe_counter_read fixapp counters scope in
          (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_VETO" with
          | Some "1" ->
              let buf = Buffer.create 257 in
              let fmt = Format.formatter_of_buffer buf in
              (try Cps_pp.pp_term fmt scope
               with _ -> Format.pp_print_string fmt "<pp-fail>");
              Format.pp_print_flush fmt ();
              let txt = Buffer.contents buf in
              let head =
                String.sub txt 0 (min 250 (String.length txt))
              in
              Printf.eprintf
                "VETO site=%s counters=[%s] unsafe=%b scope=%s\n%!" site
                (String.concat "," counters)
                unsafe head
          | _ -> ());
          not unsafe))
  in
  (shared && Lazy.force veto_ok)
  || paste_shared_noncounter
  || (paste_shared && Lazy.force veto_ok)

(** Lane 44: true iff [t] applies one of the listed loop-exit join
    continuations ([TContApp] head) anywhere — bound or not. EXIT
    PERFORM lowers to such an application reading the current
    kernel-state bindings, so a match means some path through [t]
    completes the loop at once with the current state. *)
let rec contains_exit_app exit_conts t =
  match strip_located_term t with
  | TContApp (k, args) ->
      List.mem k exit_conts
      || List.exists (contains_exit_app exit_conts) args
  | TValue _ | TVar _ | TError _ -> false
  | TLet (_, e, b) ->
      contains_exit_app exit_conts e || contains_exit_app exit_conts b
  | TLetCont (_, _, c, a) ->
      contains_exit_app exit_conts c || contains_exit_app exit_conts a
  | TApp (f, args) ->
      contains_exit_app exit_conts f
      || List.exists (contains_exit_app exit_conts) args
  | TPrimApp (_, args, _) ->
      List.exists (contains_exit_app exit_conts) args
  | TIf (c, th, el) ->
      contains_exit_app exit_conts c
      || contains_exit_app exit_conts th
      || contains_exit_app exit_conts el
  | TSelect (e, _) -> contains_exit_app exit_conts e
  | THalt x -> contains_exit_app exit_conts x
  | TConstr _ | TCase _ -> false
  | TLocated _ -> false (* unreachable: stripped above *)

(** Lane 44: true iff [t] is itself a listed loop-exit transfer (a
    bare EXIT PERFORM statement term, up to source locations). Such
    a term never falls through: it completes the loop, so a sequenced
    rest must be dropped, not appended. *)
let as_bare_exit_transfer exit_conts t =
  match strip_located_term t with
  | TContApp (k, _) -> List.mem k exit_conts
  | _ -> false

(** Lane 44: refuse a transfer that reaches an unthreadable position
    (a listed exit continuation applied where the completion-point
    splice cannot place it). Never silently sequence past it:
    wrapping would run the sequenced code after the loop's exit
    code. Unreachable for statement-lowered terms; fires loudly if
    an unhandled shape ever carries a transfer.
    Lane 44 r5 (F3/N6): the refusal carries the offending term's own
    source location (outermost [TLocated]), falling back to the
    statement currently being transformed — the same fallback the
    halt-erase refusal uses. *)
let refuse_exit_unthreadable ?(site = "?") term =
  (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_REFUSAL_SITE" with
   | Some "1" -> Printf.eprintf "REFUSAL-SITE %s\n%!" site
   | _ -> ());
  let loc =
    match term with
    | TLocated (loc, _) -> Some loc
    | _ -> !Utils.current_stmt_loc
  in
  Error.raise_located loc
    "cannot lower EXIT PERFORM here: the transfer reaches a \
     position the loop threading cannot enter; please restructure"

(** Splice [after] into the loop's own exit rests inside [fixapp]
    (known to bind [self]): rebuild the [(fix (lambda self. NEXT))]
    spine with NEXT's exits threaded, preserving every wrapper level
    (dropping the [fix] application would unbind the loop's self
    reference). Source locations rewrap exactly at every level.
    Lane 44 [?exit_conts]: the in-scope loop-exit join continuations.
    Exit joins sit outside fix spines, so the splice never descends
    into a join body; but rest code threaded through here may itself
    transfer to an enclosing loop's join — absorb those transfers
    instead of sequencing [after] past them. [count] is lane 42's
    splice statistics record. *)

(** Lane 86 r32 (review r30 B4 follow-up): true iff [after] is already
    a bare transfer to a shared join continuation (seen through
    locations). An enclosing [lane86_share_join_rest] built the tail
    once and threads its jump into the arms; joining again would share
    only the jump (no asymptotic gain — splicing a jump copies O(1)
    nodes) while the new join's parameters close over arm-scope values
    the historical splice would rebind per path. A self-applying arm
    (recursion through a cycle member) then resumes past its own
    stores: the shared body reads the stale outer values (r32 rr05:
    EVALUATE-wrapped checked COMPUTE with PERFORM in the NOT arm gave
    10140 instead of 30440). Declining keeps the historical splice,
    which stays correct. *)
let after_is_shared_jump t =
  let rec strip t =
    match t with
    | TLocated (_, t) -> strip t
    | TContApp _ -> true
    | _ -> false
  in
  strip t




let rec splice_loop_exits count ?(force_gate = false) ?(push = false)
    ?(exit_conts = []) ?(selfs = VarSet.empty) self after fixapp =
  match fixapp with
  | TLocated (loc, t) ->
      Option.map
        (fun t' -> TLocated (loc, t'))
        (splice_loop_exits count ~force_gate ~push ~exit_conts ~selfs self
           after t)
  | TApp (fix_head, [ selflam ]) -> (
      match
        rebuild_selflam count ~force_gate ~push ~exit_conts ~selfs self after
          selflam
      with
      | Some selflam' -> Some (TApp (fix_head, [ selflam' ]))
      | None -> None)
  | _ -> None

(** Rebuild the [(lambda self. NEXT)] level with NEXT's exits
    threaded. *)
and rebuild_selflam count ?(force_gate = false) ?(push = false)
    ?(exit_conts = []) ?(selfs = VarSet.empty) self after t =
  match t with
  | TLocated (loc, t) ->
      Option.map
        (fun t' -> TLocated (loc, t'))
        (rebuild_selflam count ~force_gate ~push ~exit_conts ~selfs self after
           t)
  | TApp (lam_head, [ TVar self'; next ]) when self' = self -> (
      match
        splice_kernel count ~force_gate ~push ~exit_conts ~selfs self after
          next
      with
      | Some next' -> Some (TApp (lam_head, [ TVar self; next' ]))
      | None -> None)
  | _ -> None

(** Thread the loop kernel: accumulator/counter/list lambdas and
    iteration binds are transparent; at each check [TIf] the branch
    that does not apply [self] is an exit rest (spliced via
    [append_after_loop_exits], which itself threads nested loops),
    and the search continues into the [self]-applying branch (an
    exit-flag wrapper hides the until check underneath; the until
    core's own rest lives in its non-self branch). A [TIf] with two
    self-applying branches is a join, not an exit: it is descended
    only when the loop's own push decision says the caller rest
    observes loop-carried state ([push]: the lane-86-marked checked
    joins of lane 86 r2 review r1 B3, plus any unmarked join the gate
    selected — otherwise the pre-lane-86 [None] stands, preserving
    no-clause byte-identity), because both arms recurse while exits
    hide underneath them exactly as in the marked case. A [TIf] with
    no self-applying branch completes the kernel invocation on both
    arms, so both arms are exits ([kernel_exits] classifies them that
    way too) and [after] is sequenced there exactly as
    [append_after_loop_exits] would.
    [selfs] holds every enclosing loop's self binder (this loop's own
    [self] included): a branch applying one of them recurses and is
    never force-wrapped (lane 86 r9: a pasted TEST AFTER kernel
    whose post-test sits inside a nested loop's exits). *)
and splice_kernel count ?(force_gate = false) ?(push = false)
    ?(exit_conts = []) ?(selfs = VarSet.empty) self after t =
  match t with
  | TLocated (loc, t) ->
      Option.map
        (fun t' -> TLocated (loc, t'))
        (splice_kernel count ~force_gate ~push ~exit_conts ~selfs self after t)
  | TApp (TValue (VBuiltin "lambda"), [ TVar v as leaf; inner ]) -> (
      match
        splice_kernel count ~force_gate ~push ~exit_conts ~selfs self after
          inner
      with
      | Some inner' ->
          let leaf' = TVar v in
          Utils.cbl84_carry_binder ~from:leaf ~to_:leaf';
          Some (TApp (TValue (VBuiltin "lambda"), [ leaf'; inner' ]))
      | None -> None)
  | (TLet (x, e, body) as old) -> (
      match
        splice_kernel count ~force_gate ~push ~exit_conts ~selfs self after
          body
      with
      | Some body' ->
          let t = TLet (x, e, body') in
          Utils.cbl84_carry_binder ~from:old ~to_:t;
          Some t
      | None -> (
          (* Lane 86 r9 (NEW-ITEM n2): the kernel tail applies a nested
             loop whose exits carry this kernel's own continuation (the
             lowering spliced the post-body there). Threading stops at
             the call, stranding the continuation, so the pasted rest
             falls outside every accumulator scope. Descend into the
             nested loop exactly like the [TLet] loop-application case
             below does (body first, the loop only when the tail has no
             completion point), so the outer continuation composes with
             the already-spliced one. The gate is the nested loop's own
             ([loop_push_needed]) or this loop's ([push]): either way
             [after] observes loop-carried state the fallback drops. *)
          match loop_self_of e with
          | Some inner_self when tail_applies_var x body ->
              let nested_push =
                push
                || loop_push_needed ~site:"nested"
                     ~veto_scope:(inherited_scope count after)
                     ~paste:(!(count.paste_writes))
                     e after
              in
              if nested_push then (
                let selfs' = VarSet.add inner_self selfs in
                match
                  splice_loop_exits count ~force_gate ~push:true ~exit_conts
                    ~selfs:selfs' inner_self after e
                with
                | Some e' ->
                    let t = TLet (x, e', body) in
                    Utils.cbl84_carry_binder ~from:old ~to_:t;
                    Some t
                | None -> None)
              else None
          | _ -> None))
  | (TLetCont (k, ps, cont_body, arg) as old) -> (
      (* Lane 44 r7 (G1 fix): a kernel-internal join (the CYCLE
         continue join) carries the next-iteration logic in
         [cont_body] and the kernel body — where the loop's exits
         live — in [arg]. The old rule gave up when [cont_body]
         held no exit (the BEFORE cycle path just steps and
         recurses), so a CYCLE loop pasted into a paragraph lost its
         caller rest (writes dropped). Try both sides and keep every
         side that threads; each loop exit still receives [after]
         exactly once (the two sides' exits are exclusive paths). *)
      let carry t =
        Utils.cbl84_carry_binder ~from:old ~to_:t;
        Some t
      in
      match
        ( splice_kernel count ~force_gate ~push ~exit_conts ~selfs self after
            cont_body,
          splice_kernel count ~force_gate ~push ~exit_conts ~selfs self after
            arg )
      with
      | None, None -> None
      | Some cont_body', None ->
          carry (TLetCont (k, ps, cont_body', arg))
      | None, Some arg' -> carry (TLetCont (k, ps, cont_body, arg'))
      | Some cont_body', Some arg' ->
          carry (TLetCont (k, ps, cont_body', arg')))

  | (TIf (c, th, el) as old) -> (
      let applies_known t =
        contains_self_app self t
        || VarSet.exists (fun s -> contains_self_app s t) selfs
      in
      let th_self = applies_known th and el_self = applies_known el in
      let splice_exit other other_is_then self_branch =
        let other_changed, other' =
          match
            append_tracked count ~force_gate ~push ~exit_conts ~selfs other
              after
          with
          | Some t -> (true, t)
          | None -> (false, other)
        in
        let self_changed, self_branch' =
          match
            splice_kernel count ~force_gate ~push ~exit_conts ~selfs self after
              self_branch
          with
          | Some t -> (true, t)
          | None -> (false, self_branch)
        in
        if other_changed || self_changed then
          let t =
            (if other_is_then then TIf (c, other', self_branch')
             else TIf (c, self_branch', other'))
          in
          Utils.cbl84_carry_binder ~from:old ~to_:t;
          Some t
        else None
      in
      match (th_self, el_self) with
      | false, true -> splice_exit th true el
      | true, false -> splice_exit el false th
      | true, true when lane86_marked_check c || push -> (
          (* Lane 86 r2 (review r1 B3): a two-self checked size branch
             still descends (commit 5ed2462e9's repair for nested
             checked loops: leaving it alone drops the outer
             continuation past a nested loop). Lane 86 r9 (NEW-ITEM):
             an unmarked two-self join descends under the same rule
             when the loop's own push decision selected it — both
             arms recurse while exits hide underneath them exactly
             as in the marked case (a TEST AFTER kernel whose body
             joins over the post-test checks). With [push] false the
             pre-lane-86 [None] stands, preserving no-clause
             byte-identity. *)
          match
            ( splice_kernel count ~force_gate ~push ~exit_conts ~selfs self
                after th,
              splice_kernel count ~force_gate ~push ~exit_conts ~selfs self
                after el )
          with
          | None, None -> None
          | th_opt, el_opt ->
              Some
                (TIf
                   ( c,
                     (match th_opt with Some t -> t | None -> th),
                     (match el_opt with Some t -> t | None -> el) )))
      | true, true ->
          (* Lane 86 r2 (review r1 B3): an unmarked two-self [TIf] is
             a join, not an exit — leave it alone (the pre-lane-86
             rule), preserving no-clause byte-identity. *)
          None
      | false, false ->
          (* Degenerate kernel exit (lane 41 r9, CBL67 N4): neither
             arm recurses — a one-shot loop whose recursion was
             dropped (all-halting body), or straight-line kernel
             code. Both arms complete the kernel invocation, so they
             are exits exactly as [kernel_exits] classifies them;
             sequence [after] there the way [append_after_loop_exits]
             would (halts keep no continuation, completions receive
             it). A two-self pair above stays a join. *)
          append_tracked count ~force_gate ~push ~exit_conts ~selfs t after)
  | _ -> None

(** Append [after] at every completion point of [term]. See the
    section header. [~force_gate] (lane 41 r9, H1 option (a)) bypasses
    the [loop_push_needed] dataflow gate at loop-application tails:
    when a halt may be erased, threading [after] into the exits is
    value-correct wherever the gate-keeping splice can place it, even
    when [after] shares no accumulator names with the loop. The plain
    call keeps the historical gate (byte-identical output where the
    gate was already right). [~push] is the enclosing loop's own push
    decision (gate-selected or forced): inside a splice, a branch
    applying a known loop self ([~selfs]) recurses and is left alone
    rather than force-wrapped, and a transfer-tailed branch under
    [push] absorbs (lane 86 r9 NEW-ITEM). Top-level callers leave both
    unset, so every historical path is byte-identical. *)
and append_tracked count ?(force_gate = false) ?(push = false)
    ?(exit_conts = []) ?(selfs = VarSet.empty) term after =
  match term with
  | TLocated (loc, t) ->
      Option.map
        (fun t' -> TLocated (loc, t'))
        (append_tracked count ~force_gate ~push ~exit_conts ~selfs t after)
  | TValue VUnit ->
      count.copies <- count.copies + 1;
      Some after
  | TContApp (k, _) when List.mem k exit_conts ->
      (* Lane 44: a loop-exit transfer (EXIT PERFORM) already runs the
         loop's exit code with the current accumulator state, so
         sequencing [after] here would run that code twice (and keep
         iterating past the exit). Absorb [after]: the transfer's
         value is the completion value. *)
      Some term
  | TLet (x, e, body) -> (
      let carry t =
        Utils.cbl84_carry_binder ~from:term ~to_:t;
        Some t
      in
      (* Lane 86 r18 (N2): a loop-ending [e] is a paste head (a pasted
         THRU range or a loop-ending paragraph body): its outer rest
         ([after]) is the vetting context for every gate below it —
         inner same-copy rests always observe their own loop's exit,
         only the outer rest can leak. Record it for the descent;
         restore on the way out (nested pastes override). *)
      let paste_shaped =
        loop_spine_tail_fix e <> None || loop_spine_prefix_split e <> None
      in
      let saved_veto = !(count.veto_scope) in
      if paste_shaped then count.veto_scope := Some after;
      Fun.protect
        ~finally:(fun () -> count.veto_scope := saved_veto)
        (fun () ->
        match
          ((* Lane 86 r20 (B1+B4): [x] is bound by [e], which runs
             before [body] — so [x] dominates any loop inside [body]
             and names a write made on the paste path before it.
             Record it while descending (restored after, so each
             gate sees exactly its dominators). *)
           let saved_paste = !(count.paste_writes) in
           count.paste_writes := VarSet.add x saved_paste;
           Fun.protect
             ~finally:(fun () -> count.paste_writes := saved_paste)
             (fun () ->
               append_tracked count ~force_gate ~push ~exit_conts
                 ~selfs body after))
        with
        | Some body' -> (
            (* Lane 86 r18 (N2): the descent above strands the exit
               state of a loop buried in [e] — the loop application
               returns unit, so [body]'s completion points observe the
               loop's pre-state. Two shapes: [e]'s spine has a
               loop-ending e-position in its middle (a pasted THRU range
               [TLet (igP, Pbody', Sstuff')] with [Pbody'] loop-ending —
               the tail-only gate never sees it), or [e] itself ends in
               a loop application whose caller rest observes the exit
               state. Either way the combined rest belongs in the
               loop's exits, exactly like the loop-application tail
               below threads it. Both binders must not occur free in
               the combined rest (sequence/ignore binders satisfy this;
               a caller rest reading a site binder keeps the descended
               tree), and the gate decides as ever. On any miss the
               descended tree stands. *)
            let tail_plain () = carry (TLet (x, e, body')) in
            let tail_push () =
              match loop_spine_tail_fix e with
              | Some (self, fixapp)
                when (not (VarSet.mem x (free_vars VarSet.empty body')))
                     && (force_gate
                        || loop_push_needed ~site:"tail" ~veto_scope:after
                             ~paste:(tlet_bound e VarSet.empty)
                             fixapp body') -> (
                  let selfs' = VarSet.add self selfs in
                  match
                    append_tracked count ~force_gate ~push:true ~exit_conts
                      ~selfs:selfs' e body'
                  with
                  | Some e' -> carry e'
                  | None -> tail_plain ())
              | _ -> tail_plain ()
            in
            match loop_spine_prefix_split e with
            | Some (node, x1, e1, rest1, self, fixapp) -> (
                match
                  append_tracked count ~force_gate ~push ~exit_conts ~selfs
                    rest1 body'
                with
                | Some combined
                  when (not (VarSet.mem x (free_vars VarSet.empty combined)))
                       && (not (VarSet.mem x1 (free_vars VarSet.empty combined)))
                       && (force_gate
                          || loop_push_needed ~site:"prefix" ~veto_scope:after
                               ~paste:(tlet_bound e1 VarSet.empty)
                               fixapp combined)
                       -> (
                    let selfs' = VarSet.add self selfs in
                    match
                      append_tracked count ~force_gate ~push:true ~exit_conts
                        ~selfs:selfs' e1 combined
                    with
                    | Some e1' ->
                        let slot = TLet (x1, e1', TValue VUnit) in
                        Utils.cbl84_carry_binder ~from:node ~to_:slot;
                        let rec replace t =
                          if t == node then slot
                          else
                            match t with
                            | TLocated (loc, t) -> TLocated (loc, replace t)
                            | TLet (y, a, b) -> TLet (y, replace a, replace b)
                            | _ -> t
                        in
                        carry (replace e)
                    | None -> tail_push ())
                | _ -> tail_push ())
            | None -> tail_push ())
        | None -> (
            (* The continuation is a tail call: [after] can only belong
               after the whole term when this [TLet] is itself a loop
               application whose exits carry it. Bound positions are
               never entered otherwise. The dataflow gate keeps the
               historical outside-scope shape when [after] cannot
               observe the loop's accumulator state. *)
            match loop_self_of e with
            | Some self when tail_applies_var x body ->
                if
                force_gate
                || loop_push_needed ~site:"looptail"
                     ~veto_scope:(inherited_scope count after)
                     ~paste:(!(count.paste_writes))
                     e after
              then (
                  let selfs' = VarSet.add self selfs in
                  match
                    splice_loop_exits count ~force_gate ~push:true ~exit_conts
                      ~selfs:selfs' self after e
                  with
                  | Some e' ->
                      count.loops <- count.loops + 1;
                      carry (TLet (x, e', body))
                  | None -> None)
                else None
            | _ -> None))
        )
  | TLetCont (k, ps, cont_body, arg) -> (
      match
        ((* Lane 86 r20 (B1+B4): the continuation parameters are bound
           by the argument's invocation, which runs before the
           continuation body — so they dominate any loop inside it.
           Record them while descending (restored after). The argument
           itself runs in the enclosing scope and sees no addition. *)
         let saved_paste = !(count.paste_writes) in
         count.paste_writes :=
           List.fold_left
             (fun s p -> VarSet.add p s)
             saved_paste ps;
         Fun.protect
           ~finally:(fun () -> count.paste_writes := saved_paste)
           (fun () ->
             append_tracked count ~force_gate ~push ~exit_conts ~selfs
               cont_body after))
      with
      | Some cont_body' ->
          let t = TLetCont (k, ps, cont_body', arg) in
          Utils.cbl84_carry_binder ~from:term ~to_:t;
          Some t
      | None -> None)
  | (TIf (c, th, el) as term) -> (
        (* Lane 86 r28 (review r26 B1): a lane-86-marked checked join
           sequences its tail once through a join continuation (see
           [lane86_share_join_rest]) instead of splicing a copy into
           both arms; anything else keeps the historical splice below. *)
        match
          lane86_share_join_rest count ~force_gate ~push ~exit_conts
            ~selfs term c th el after
        with
        | Some t -> Some t
        | None -> (
        (* Y1 (lane 41 r5, review N12): a branch with no completion point
           that does not halt — a bare paragraph marker (PERFORM p / THRU
           as an arm's only statement), a loop the dataflow gate keeps
           outside, a call — must still run [after] exactly once, so it
           receives it via the historical TLet fallback. A halting branch
           (GOBACK/REJECT/ACCEPT) keeps no continuation. Marker branches
           resolve through [substitute_paragraph_markers]' TLet-marker
           splice, which threads the rest past the pasted body (or keeps
           it dead past a GOBACK-ending paragraph). When both branches
           halt there is no completion point at all, so keep [None] and
           let the caller wrap the whole term.
           Lane 86 r9 (NEW-ITEM): inside a splice, a branch applying a
           known loop self ([selfs]: this loop's or an enclosing loop's
           recursion, e.g. a TEST AFTER post-test sitting in a nested
           loop's exits) is left alone — sequencing [after] past it
           would run the caller rest on every unwind with stale
           binders. A transfer-tailed branch under [push] (every path
           ends in a [TContApp], e.g. a body chain ending in an EXIT
           PERFORM CYCLE jump: it never falls through, and the codegen
           compiles jumps as returning calls, so the wrapped rest
           would run on unwind) absorbs instead of wrapping. *)
        let branch_applies_selfs t =
          VarSet.exists (fun s -> contains_self_app s t) selfs
        in
        (* A branch that can only complete through a transfer: every
           path ends in a [TContApp] (through [TLet] tails and joins —
           e.g. a loop-body [TLet] chain ending in an EXIT PERFORM
           CYCLE jump). It never falls through, so sequencing [after]
           past it only schedules the caller rest on the codegen's
           unwind with stale binders; absorbing drops that dead copy.
           Halts and errors are classified before this (kept), and
           calls return, so they still receive [after]. *)
        (* Lane 86 r11 (review r9 B1): a statement such as ADD lowers
           to a [TLetCont] whose argument is the primitive application to
           that very continuation ([+(K, 1) -> add_k] with [add_k]'s body
           holding the EXIT PERFORM CYCLE jump). The primapp unconditionally
           invokes its continuation, so the whole binding completes exactly
           where the continuation body completes — following only the
           argument misses the jump and the transfer-tailed branch is
           wrapped with a stale-binder rest. *)
        let rec arg_invokes_cont t k =
          match strip_located_term t with
          | TPrimApp (_, _, k') | TContApp (k', _) -> k' = k
          | TApp (f, _) -> (
              match strip_located_term f with TVar v -> v = k | _ -> false)
          | TLet (_, _, body) -> arg_invokes_cont body k
          | TLetCont (_, _, _, arg) -> arg_invokes_cont arg k
          | TIf (_, th, el) -> arg_invokes_cont th k && arg_invokes_cont el k
          | _ -> false
        in
        let rec ends_in_jump t =
          match strip_located_term t with
          | TContApp _ -> true
          | TLet (_, _, body) -> ends_in_jump body
          | TLetCont (k, _, cont_body, arg) ->
              ends_in_jump arg
              || (arg_invokes_cont arg k && ends_in_jump cont_body)
          | TIf (_, th, el) -> ends_in_jump th && ends_in_jump el
          | _ -> false
        in
        let force_opt branch =
          if branch_halts branch then Some branch
          else if contains_exit_app exit_conts branch then
            (* Lane 44: a listed exit transfer in a position the splice
               above could not thread (not a completion point) would
               evaluate the loop's exit code early if wrapped — refuse
               loudly instead of miscompiling. Unreachable for
               statement-lowered terms (transfers only occur in
               completion positions, which absorb above). *)
            refuse_exit_unthreadable ~site:"append-branch" branch
          else if branch_applies_selfs branch then None
          else if push && ends_in_jump branch then Some branch
          else Some (TLet (fresh_var "ignore", branch, after))
        in
        let finish opt branch =
          match opt with Some t -> Some t | None -> force_opt branch
        in
        match
          ( append_tracked count ~force_gate ~push ~exit_conts ~selfs th after,
            append_tracked count ~force_gate ~push ~exit_conts ~selfs el after )
        with
        | None, None when branch_halts th && branch_halts el -> None
        | None, None -> (
            match (force_opt th, force_opt el) with
            | Some th', Some el' ->
                let t = TIf (c, th', el') in
                Utils.cbl84_carry_binder ~from:term ~to_:t;
                Some t
            | _ -> None)
        | th_opt, el_opt ->
            (match (finish th_opt th, finish el_opt el) with
            | Some th', Some el' ->
                let t = TIf (c, th', el') in
                Utils.cbl84_carry_binder ~from:term ~to_:t;
                Some t
            | _ -> None)))
  | _ -> None

(** Lane 86 r28 (review r26 B1): join-continuation sequencing for a
    lane-86-marked checked join.

    A checked statement lowers to a two-completing-arm [TIf] (the
    [lane86ck] size branch) and the historical splice below copies the
    following statements into both arms by reference. The shared tail
    turns [n] consecutive checked statements into a tree of 2^n node
    visits that every whole-term traversal (substitution, the CBL-84
    flow walk, tag-table lookups, the optimizer) then pays. Sequencing
    the tail once through a join continuation instead keeps the tree
    linear: each arm ends in a jump to the continuation, which runs
    the tail a single time. Evaluation order and values are unchanged
    (the jump fires exactly where the inlined tail would have run).

    Applies only to lane-86-marked joins (checked size branches,
    exact-arithmetic guards and COMPUTE size flags) whose arms
    complete cleanly on every path (no halt, no loop-self application,
    no loop-exit transfer); anything else returns [None] and the
    caller keeps the historical splice, which stays correct.
    Loop-kernel pushes ([push]) also keep
    the historical splice: a join continuation reads as transfer-tailed
    to an enclosing push, which would absorb (drop) the outer tail the
    historical inlined shape runs. Byte impact is confined to programs
    with checked statements or ROUNDED divisions: unmarked joins (IF,
    loops) never take this path. *)
and lane86_share_join_rest count ?(force_gate = false) ?(push = false)
    ?(exit_conts = []) ?(selfs = VarSet.empty) term c th el after =
  let branch_applies_selfs branch =
    VarSet.exists (fun s -> contains_self_app s branch) selfs
  in
  if
    not
      (lane86_marked_check c || lane86_marked_exact_guard c
     || lane86_marked_sizeovf c)
  then None
  else if after_is_shared_jump after then None
  else if push then None
  else if branch_halts th || branch_halts el then None
  else if branch_applies_selfs th || branch_applies_selfs el then None
  else if
    contains_exit_app exit_conts th || contains_exit_app exit_conts el
  then None
  else
    (* The tail runs in the join body, outside every store the arms
       establish — at match time or spliced in later (loop-exit
       threading splices paragraph-marker tails at the arm leaves and
       [substitute_paragraph_markers] pastes the bodies there: their
       stores postdate the jump sites). Carry every tail-read name as
       a join parameter, passed path-sensitively at each jump: a
       jump's free variables are late-binding slots, so a later splice
       that binds one around the jump retargets the body's parameter
       to the new value — exactly the historical splice's textual
       order. Restricting to arm-bound names (the r28 first cut) drops
       later-pasted stores: the body reads the stale outer value
       (f6's S). A nullary join would have the same defect, so even a
       tail with no visible binder takes its readers as parameters.
       Over-passing is value-preserving: a name rebound by no later
       splice carries the same value it would read free. Loop selves
       and kernel counters ride along as ordinary values (same name,
       same binding); continuation names live in a separate namespace
       and never occur as free value variables, so they are never
       parameters. *)
    (* Lane 86 r32 (review r30 B4): memoized ([abs_free_body],
       arm-for-arm identical); the per-statement walk of the growing
       rest was the transform share of the B4 superlinearity. *)
    let params = VarSet.elements (abs_free_body after) in
    let k = fresh_cont "lane86join" in
    let jump = TContApp (k, List.map (fun v -> TVar v) params) in
    (* Value arms (a bare variable or literal, as in the sign
       normaliser) have no completion point to thread the jump
       through; the historical splice parks the tail behind them in a
       TLet, which is exactly this fallback with the jump in place of
       the inlined tail. Halts, self applications and exit transfers
       are excluded above, so the fallback only ever fires here. *)
    let finish branch = function
      | Some t -> t
      | None -> TLet (fresh_var "ignore", branch, jump)
    in
    match
      ( append_tracked count ~force_gate ~push ~exit_conts ~selfs th jump,
        append_tracked count ~force_gate ~push ~exit_conts ~selfs el jump )
    with
    | th_opt, el_opt -> (
        let th' = finish th th_opt and el' = finish el el_opt in
        let t = TIf (c, th', el') in
        Utils.cbl84_carry_binder ~from:term ~to_:t;
        Some (TLetCont (k, params, after, t)))

(** Refuse a halt-erasing fallback (lane 41 r9, H1 option (b)): the
    sequenced term may halt, the caller continues, and no completion
    point could be found to thread the rest through. Never silently
    wrap: wrapping would erase the halt in value position. Carries
    the paragraph name when the site knows it (marker arms); the
    location is the call site when the term carries one, else the
    statement currently being transformed, else unlocated (still a
    refusal, via the generic unsupported-pattern rendering). *)
let trace_drop site =
  match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_REFUSAL_SITE" with
  | Some "1" -> Printf.eprintf "DROP-SITE %s\n%!" site
  | _ -> ()

let refuse_halt_erase ?para ?(site = "?") locs =
  (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_REFUSAL_SITE" with
   | Some "1" -> Printf.eprintf "REFUSAL-SITE %s\n%!" site
   | _ -> ());
  let msg =
    match para with
    | Some p ->
        Printf.sprintf
          "cannot lower PERFORM of %s: it may halt and the caller \
           continues; please restructure"
          p
    | None ->
        "cannot lower PERFORM: it may halt and the caller continues; \
         please restructure"
  in
  let loc =
    match locs with [] -> !Utils.current_stmt_loc | loc :: _ -> Some loc
  in
  Error.raise_located loc msg

(** Generic CPS join-threading (lane 41 r9, H1 option (a)): sequence
    [rest] after every completion point of [s], sharing [rest] through
    a join continuation instead of duplicating it at each point.
    [TLetCont (k_join, [], rest, s')] runs [rest] exactly where [s]
    would have returned normally; [THalt]/[TError] positions are left
    alone (halts bypass the join, rejections propagate past it). The
    forced gate lets the splice thread through nested-loop exits even
    when the rest shares no accumulator names with them — the shape
    the historical gate keeps outside. Returns [None] when [s] has no
    completion point the splice can thread (a join inside a loop body,
    or exits the splice cannot enter); the caller then drops a
    provably dead rest or refuses. *)
let thread_rest_join ?(exit_conts = []) s rest =
  let k = fresh_cont "join" in
  (* Merge (lane 42 r6): this sits before the public [append_after_loop_exits]
     wrapper in file order, so it drives the tracked worker directly with a
     fresh statistics count (same tree as the wrapper builds). *)
  let count = { copies = 0; loops = 0; veto_scope = ref None; paste_writes = ref VarSet.empty } in
  match
    append_tracked count ~force_gate:true ~exit_conts s (TContApp (k, []))
  with
  | Some t -> Some (TLetCont (k, [], rest, t))
  | None -> None

(** Always-on H1 guard (lane 41 r10, K4; REVIEW-R3 N11): no [TLet]
    may sequence a rest after a term that may halt — codegen lowers
    [THalt t] to just [t] (codegen_textual.ml), so any [TLet (x, e, b)]
    with [may_halt e] erases the halt, whatever [b] is. There are no
    exemptions. A loop binding [TLet (lv, fix, app)] where [fix] is the
    fix spine ([loop_self_of]) and [app] invokes it ([tail_applies_var])
    is not sequencing: [fix] is a closure value whose kernel halts run
    only when [app] runs, so it is skipped here (precision, not an
    exemption — the r9 unit/bare-call/payload-agreement exemptions are
    deleted). Kernel closure bodies ([fix]/[lambda] builtins) run when
    invoked, so they are walked in tail position; all other operands
    are walked out of tail. Any violation raises the located H1 refusal
    (with the paragraph name when known), never silently erases. *)
let assert_no_halt_erase ?para term =
  let rec walk tail t =
    match t with
    | TLocated (_, inner) -> walk tail inner
    | TLet (x, e, b) ->
        let is_loop_binding =
          match loop_self_of e with
          | Some _ -> tail_applies_var x b
          | None -> false
        in
        (* Lane 86 r26 (review r22 B5b): binding a closure value
           sequences nothing — a lambda or a recognized loop spine
           (deferred closure, lane 42 r12) never halts at the binding
           point; the halt its body may contain runs only when the
           closure is invoked (the walk below still checks the body,
           in tail position for lambdas). Without this a shared call
           inside a pasted loop kernel — whose return continuation is
           a lambda reaching the program rest — falsely trips the
           guard. Plain variables stay checked (a surviving marker
           must still fire here); non-spine [fix] applications run at
           the binding point and stay checked. *)
        let is_value_binding =
          match strip_located_term e with
          | TValue _ -> true
          | TApp (f, _) -> (
              match strip_located_term f with
              | TValue (VBuiltin "lambda") -> true
              (* Wave 3f-4a: the fix-spine clause must not exempt a
                 tail applying a different variable (lane 42 r10/r11
                 negative control, test_located_cps case (b)); lambda-
                 headed continuation tails (lane 86 r26 shape) and the
                 genuine loop invocation stay exempt. *)
              | TValue (VBuiltin "fix") ->
                  loop_self_of e <> None && not (tail_applies_other_var x b)
              | _ -> false)
          | _ -> false
        in
        if may_halt e && not is_loop_binding && not is_value_binding then
          refuse_halt_erase ?para ~site:"final-guard" []
        else begin
          walk false e;
          walk tail b
        end
    | TLetCont (_, _, c, a) ->
        walk true c;
        walk tail a
    | TApp (TValue (VBuiltin "fix"), [ selflam ]) ->
        walk true selflam
    | TApp (TValue (VBuiltin "lambda"), [ TVar _; inner ]) ->
        walk true inner
    | TApp (f, args) ->
        walk false f;
        List.iter (walk false) args
    | TContApp (_, args) -> List.iter (walk false) args
    | TPrimApp (_, args, _) -> List.iter (walk false) args
    | TIf (c, th, el) ->
        walk false c;
        walk tail th;
        walk tail el
    | TSelect (e, _) -> walk false e
    | THalt inner ->
        if not tail then refuse_halt_erase ?para ~site:"final-guard" []
        else walk false inner
    | TConstr _ | TCase _ -> ()
    | TValue _ | TVar _ | TError _ -> ()
  in
  walk true term

(** Give a loop body ending in a bare paragraph call a completion
    point: [TLet (ignore, marker, VUnit)]. Without it the body has no
    terminal [VUnit], so [extend_body_with_recurse] falls back to
    sequencing the recursive call outside the body's bindings with
    the kernel's stale accumulator parameters (lane 41 r7, review B3:
    UNTIL nests never end, VARYING nests lose the body's writes).
    With it the marker splice threads the recursion inside the body's
    and the pasted paragraph's bindings. A body that is only the
    marker keeps its shape (the existing splice handles it
    identically, with no fresh-name churn). Returns [None] when the
    terminal is not a bare marker. Only continuation positions are
    descended ([TLet] bodies and [TLetCont] continuation bodies — the
    same positions [append_after_loop_exits] traverses; arithmetic
    statements chain through [TLetCont]): a marker in a branch
    position already receives the recursion through the [TIf]
    fallback. *)
let rec wrap_trailing_marker body_term =
  match strip_located_term body_term with
  | TVar v when perform_marker_name v <> None ->
      Some (TLet (fresh_var "ignore", body_term, mk_value VUnit))
  | (TLet (x, e, rest) as old) -> (
      match wrap_trailing_marker rest with
      | Some rest' ->
          let t = TLet (x, e, rest') in
          Utils.cbl84_carry_binder ~from:old ~to_:t;
          Some t
      | None -> None)
  | (TLetCont (k, ps, cont_body, arg) as old) -> (
      match wrap_trailing_marker cont_body with
      | Some cont_body' ->
          let t = TLetCont (k, ps, cont_body', arg) in
          Utils.cbl84_carry_binder ~from:old ~to_:t;
          Some t
      | None -> None)
  | _ -> None

(** Var-namespace free variables (lane 42 W4): like [free_vars] but
    continuation names in [TContApp]/[TPrimApp] position are NOT
    collected. A shared continuation keeps its outer continuation
    references bound to the enclosing scope; they must never become
    value parameters (which would mistarget the jump at codegen).
    Lane 86 r32 (review r30 B4): arm-for-arm identical to
    [body_free_vars], so memoized ([abs_free_body]); a bound only
    filters afterwards, exactly as in [free_vars]. *)
let free_cps_vars bound t =
  if VarSet.is_empty bound then abs_free_body t
  else VarSet.diff (abs_free_body t) bound
[@@warning "-32"]
(* Lane 86 r32: currently unused (share_after_at_top fuses the query
   with its veto walk); kept as shared utility. *)

(** Final-tree hash-cons groups (lane 42 W4). Push-time recording
    proved stale: pushed continuations are rewritten beyond
    recognition before the end of lowering (CU-213: every push with
    copies>=2 reaches the sweep with occ=0 AND alpha_occ=0 —
    paragraph substitution and chunk/function assembly rewrite pushed
    regions, so the recorded pre-rewrite term never matches the final
    tree, while the final copies match EACH OTHER). The sweep
    therefore groups what is ACTUALLY repeated in the final tree:
    one bottom-up pass hashes every subtree (bound value/continuation
    names by de Bruijn depth, free names by string, locations
    transparent), counts occurrences per hash, and retains two sample
    terms per group for an exact alpha-equality check before sharing
    (hash collisions must never merge different terms). O(size) per
    pass; passes repeat only after an actual share (each share
    strictly decreases CPS nodes, so the loop terminates). *)
type hash_group = {
  mutable count : int;
  mutable sample1 : term;
  mutable sample2 : term option;
}

let combine_hash h1 h2 = h1 * 65599 + h2

(** Bottom-up alpha-insensitive hash with occurrence recording. The
    [TApp (lambda, [var; inner])] shape binds [var] in [inner] (loop
    accumulator/counter lambdas), like [TLet]. NOTE (lane 42 R4): this
    hash is context-sensitive — a variable bound outside the visited
    subtree hashes by its enclosing depth — so textually identical
    copies at different nesting depths land in different groups (seen
    on CU-044: eight alpha-equal 5204-node groups). The sweep's groups
    are therefore only trial triggers; the replaced set is decided by
    the matcher over the whole body (see [replace_occurrences]), and
    occurrence counts keep their lane-42 R3 meaning (a [TLocated]
    wrapper and its inner term register as two occurrences, as before:
    deduping them flips the profit estimate and loses shares whose
    delta is genuinely negative, so the R3 choice is kept).

    Lane 86 r32 (review r30 B4): sequence-number environments. The old
    association lists re-incremented every entry per binder and scanned
    per variable — O(depth) each, O(n·d) on deep nests (13 s of the f10
    sweep). Each map stores the binder's sequence number; the current
    sequence rides alongside, so depth is [current - bound] with no
    per-binder rewalk: O(log U) per operation. Value and continuation
    namespaces keep separate sequences (binders in one never shifted
    the other's depths before, and still don't). Shadowing keeps the
    latest binding exactly as the cons-cell version did; every depth
    value produced is identical to the old walk's, so hashes, groups
    and shares are unchanged. *)
let scan_subtrees table body =
  let rec scan sv sc vm cm t =
    let h =
      match t with
      | TLocated (_, t) -> scan sv sc vm cm t
      | TValue v -> combine_hash 1 (Hashtbl.hash v)
      | TVar v -> (
          match VarMap.find_opt v vm with
          | Some b -> combine_hash 2 (sv - b)
          | None -> combine_hash 3 (Hashtbl.hash v))
      | TError e -> combine_hash 4 (Hashtbl.hash e)
      | TLet (x, e, b) ->
          let he = scan sv sc vm cm e in
          combine_hash he (scan (sv + 1) sc (VarMap.add x (sv + 1) vm) cm b)
      | TLetCont (k, ps, c, a) ->
          let sc1 = sc + 1 in
          let cm1 = VarMap.add k sc1 cm in
          let sv1, vm1 =
            List.fold_left
              (fun (s, m) p -> (s + 1, VarMap.add p (s + 1) m))
              (sv, vm) ps
          in
          combine_hash (scan sv1 sc1 vm1 cm1 c) (scan sv sc1 vm cm1 a)
      | TApp (TValue (VBuiltin "lambda"), [ TVar v; inner ]) ->
          combine_hash 11 (scan (sv + 1) sc (VarMap.add v (sv + 1) vm) cm inner)
      | TApp (f, args) ->
          List.fold_left
            (fun acc a -> combine_hash acc (scan sv sc vm cm a))
            (scan sv sc vm cm f)
            args
      | TContApp (k, args) ->
          let hk =
            match VarMap.find_opt k cm with
            | Some b -> combine_hash 5 (sc - b)
            | None -> combine_hash 6 (Hashtbl.hash k)
          in
          List.fold_left
            (fun acc a -> combine_hash acc (scan sv sc vm cm a))
            hk args
      | TPrimApp (op, args, k) ->
          let hk =
            match VarMap.find_opt k cm with
            | Some b -> combine_hash 7 (sc - b)
            | None -> combine_hash 8 (Hashtbl.hash k)
          in
          List.fold_left
            (fun acc a -> combine_hash acc (scan sv sc vm cm a))
            (combine_hash 9 (combine_hash (Hashtbl.hash op) hk))
            args
      | TIf (c, th, el) ->
          combine_hash
            (scan sv sc vm cm c)
            (combine_hash (scan sv sc vm cm th) (scan sv sc vm cm el))
      | TSelect (e, f) ->
          combine_hash (scan sv sc vm cm e) (Hashtbl.hash f)
      | TConstr (tag, fields) ->
          List.fold_left
            (fun acc f -> combine_hash acc (scan sv sc vm cm f))
            (combine_hash 12 tag) fields
      | TCase (s, branches) ->
          List.fold_left
            (fun acc b -> combine_hash acc (scan sv sc vm cm b))
            (scan sv sc vm cm s) branches
      | THalt t -> combine_hash 10 (scan sv sc vm cm t)
    in
    (match Hashtbl.find_opt table h with
    | Some g ->
        g.count <- g.count + 1;
        (match g.sample2 with None -> g.sample2 <- Some t | Some _ -> ())
    | None ->
        Hashtbl.add table h { count = 1; sample1 = t; sample2 = None });
    h
  in
  scan 0 0 VarMap.empty VarMap.empty body


(** Continuation names referenced but not bound within [t] (lane 42
    W4). A continuation hoisted to program top would leave such a
    reference unbound (or captured), so groups whose body references
    an outer continuation are conservatively skipped. *)
(* Lane 86 r32: kept for lane 42 (its only caller now uses the
   early-exit [has_outer_cont_ref] below, which mirrors this arm for
   arm). *)
let rec outer_cont_refs bound t =
  match t with
  | TLocated (_, t) -> outer_cont_refs bound t
  | TLet (_, e, b) ->
      VarSet.union (outer_cont_refs bound e) (outer_cont_refs bound b)
  | TLetCont (k, _, c, a) ->
      let bound' = VarSet.add k bound in
      VarSet.union (outer_cont_refs bound' c) (outer_cont_refs bound' a)
  | TApp (f, args) ->
      List.fold_left
        (fun s t -> VarSet.union s (outer_cont_refs bound t))
        (outer_cont_refs bound f) args
  | TContApp (k, args) ->
      let refs =
        List.fold_left
          (fun s t -> VarSet.union s (outer_cont_refs bound t))
          VarSet.empty args
      in
      if VarSet.mem k bound then refs else VarSet.add k refs
  | TPrimApp (_, args, k) ->
      let refs =
        List.fold_left
          (fun s t -> VarSet.union s (outer_cont_refs bound t))
          VarSet.empty args
      in
      if VarSet.mem k bound then refs else VarSet.add k refs
  | TIf (c, th, el) ->
      VarSet.union (outer_cont_refs bound c)
        (VarSet.union (outer_cont_refs bound th) (outer_cont_refs bound el))
  | TSelect (e, _) -> outer_cont_refs bound e
  | THalt t -> outer_cont_refs bound t
  | TConstr (_, fields) ->
      List.fold_left
        (fun s t -> VarSet.union s (outer_cont_refs bound t))
        VarSet.empty fields
  | TCase (s, branches) ->
      List.fold_left
        (fun s t -> VarSet.union s (outer_cont_refs bound t))
        (outer_cont_refs bound s) branches
  | TValue _ | TVar _ | TError _ -> VarSet.empty
[@@warning "-32"]

(** Minimum subtree size (CPS nodes) for a hash-cons share
    candidate (lane 42 W4, raised lane 42 R2 option B). CPS-node
    profit does not predict UPLC bytes: the O3 pipeline after the
    sweep (beta/float/factor/CSE) re-inlines or re-prices shared
    lambdas, so even giant CPS-profitable shares can net UPLC growth
    (CU-010: three 466-582-node shares net +151 flat bytes;
    auction_english: a 1235-node share nets +2). The floor therefore
    sits above every measured growing group: no program may grow
    versus lane 41 at any level (user decision 2026-11-02, option B).
    Giant groups above the floor still share (CU-044 keeps four
    multi-thousand-node shares). *)
let min_share_nodes = 2400

(** Maximum CPS nesting depth of a term (lane 42 W4): every
    constructor adds one level, locations are transparent. The
    sweep budgets shares against this (see [sweep_shared_continuations]). *)
let rec cps_max_depth t =
  match t with
  | TLocated (_, t) -> cps_max_depth t
  | TValue _ | TVar _ | TError _ -> 0
  | TLet (_, e, b) -> 1 + max (cps_max_depth e) (cps_max_depth b)
  | TLetCont (_, _, c, a) -> 1 + max (cps_max_depth c) (cps_max_depth a)
  | TApp (f, args) ->
      1
      + max
          (cps_max_depth f)
          (List.fold_left (fun m a -> max m (cps_max_depth a)) 0 args)
  | TContApp (_, args) ->
      1 + List.fold_left (fun m a -> max m (cps_max_depth a)) 0 args
  | TPrimApp (_, args, _) ->
      1 + List.fold_left (fun m a -> max m (cps_max_depth a)) 0 args
  | TIf (c, th, el) ->
      1 + max (cps_max_depth c) (max (cps_max_depth th) (cps_max_depth el))
  | TSelect (e, _) -> 1 + cps_max_depth e
  | TConstr (_, fields) ->
      1 + List.fold_left (fun acc f -> max acc (cps_max_depth f)) 0 fields
  | TCase (s, branches) ->
      1
      + max (cps_max_depth s)
          (List.fold_left (fun acc b -> max acc (cps_max_depth b)) 0 branches)
  | THalt t -> 1 + cps_max_depth t

(* Replace every alpha-equivalent occurrence of [pat] with [by]
    (lane 42 W4; pruned lane 42 R4): hash-cons groups are
    alpha-insensitive (bound names may differ per copy), so matching is
    exact alpha-equality, not structural identity. A replaced occurrence
    keeps its outermost source location on the call, so no occurrence
    loses its map entries to the shared body. Callers ensure [by]
    contains no [pat] (fresh continuation applications), so one pass
    terminates with all copies shared.

    Lane-42 R4 pruning: each node costs a cheap structural hash
    instead of an [alpha_equal_terms] traversal, and only
    structural-hash hits pay for the exact test, so a trial costs one
    cheap linear walk plus O(matches x pattern), not
    O(body x pattern). The structural hash covers exactly what
    alpha-equality implies — constructor tags, arities, literal and
    field values — and ignores everything it does not (binder and
    variable names, continuations, locations; notably NO
    [TApp]-lambda special case, so it stays coarser than the matcher's
    case analysis in every arm). Hence alpha-equal implies
    structural-hash-equal, pruning is sound (a skipped node cannot be a
    match), and every hit is decided by the exact test, so the replaced
    set — and therefore the output bytes — are exactly the lane-42 R3
    set. (Restricting candidates to [scan_subtrees]' context-sensitive
    hash group instead would be unsound here: copies at different
    nesting depths hash apart — CU-044 shows eight alpha-equal
    5204-node groups — while the matcher unites them, so that
    restriction loses shares with genuinely negative delta. The R3
    whole-body, matcher-driven reach is kept.) Unchanged subtrees are
    returned physically intact (no rebuilding), so no-match trials
    allocate nothing. *)
(** Structural hash ignoring names, binders and locations (lane 42
    R4): shared fixed-arity combiners below feed both the pattern hash
    and the fused walk, so the two can never disagree. Fixed arities
    combine directly (no intermediate lists); only variadic argument
    lists fold. *)
let c1 tag a = combine_hash tag a
let c2 tag a b = combine_hash tag (combine_hash a b)
let c3 tag a b c = combine_hash tag (combine_hash a (combine_hash b c))
let cn tag hs = List.fold_left combine_hash tag hs

let rec struct_hash_term t =
  match t with
  | TLocated (_, t) -> struct_hash_term t
  | TValue v -> c1 1 (Hashtbl.hash v)
  | TVar _ -> 2
  | TError e -> c1 3 (Hashtbl.hash e)
  | TLet (_, e, b) -> c2 4 (struct_hash_term e) (struct_hash_term b)
  | TLetCont (_, _, c, a) -> c2 5 (struct_hash_term c) (struct_hash_term a)
  | TApp (f, args) ->
      let fv_h = match f with TValue v -> Hashtbl.hash v | _ -> 0 in
      cn 6 (fv_h :: struct_hash_term f :: List.map struct_hash_term args)
  | TContApp (_, args) -> cn 7 (0 :: List.map struct_hash_term args)
  | TPrimApp (op, args, _) ->
      cn 8 (Hashtbl.hash op :: List.map struct_hash_term args)
  | TIf (c, th, el) ->
      c3 9 (struct_hash_term c) (struct_hash_term th) (struct_hash_term el)
  | TSelect (e, f) -> c2 10 (struct_hash_term e) (Hashtbl.hash f)
  | TConstr (tag, fields) ->
      cn 12 (tag :: List.map struct_hash_term fields)
  | TCase (s, branches) ->
      cn 13 (struct_hash_term s :: List.map struct_hash_term branches)
  | THalt t -> c1 11 (struct_hash_term t)

let replace_occurrences pat by term =
  let h_pat = struct_hash_term pat in
  (* Fused walk: one bottom-up pass computing the structural hash of
     every node (same combiner as [struct_hash_term], so pattern and
     candidate hashes agree by construction) and rebuilding only along
     changed paths. Nodes whose hash differs from [h_pat] cannot be
     alpha-equal (the hash covers every constructor, arity and literal
     the matcher can distinguish) and skip the exact test; hits are
     decided by [alpha_equal_terms], exactly as lane-42 R3. *)
  let rec go term =
    let h, term' =
      match term with
      | TLocated (loc, t) ->
          let h0, t0' = go t in
          (h0, if t0' == t then term else TLocated (loc, t0'))
      | TLet (x, e, b) ->
          let he, e' = go e in
          let hb, b' = go b in
          ( c2 4 he hb,
            if e' == e && b' == b then term else TLet (x, e', b') )
      | TLetCont (k, ps, c, a) ->
          let hc, c' = go c in
          let ha, a' = go a in
          ( c2 5 hc ha,
            if c' == c && a' == a then term else TLetCont (k, ps, c', a') )
      | TApp (f, fargs) ->
          let hf, f' = go f in
          let fv_h = match f with TValue v -> Hashtbl.hash v | _ -> 0 in
          let h, changed, rev' =
            List.fold_left
              (fun (hh, ch, acc) a ->
                let ha, a' = go a in
                (combine_hash hh ha, ch || a' != a, a' :: acc))
              (combine_hash (combine_hash 6 fv_h) hf, f' != f, [])
              fargs
          in
          ( h,
            if not changed then term else TApp (f', List.rev rev') )
      | TContApp (k, cargs) ->
          let h, changed, rev' =
            List.fold_left
              (fun (hh, ch, acc) a ->
                let ha, a' = go a in
                (combine_hash hh ha, ch || a' != a, a' :: acc))
              (combine_hash 7 0, false, [])
              cargs
          in
          ( h,
            if not changed then term else TContApp (k, List.rev rev') )
      | TPrimApp (op, pargs, k) ->
          let h, changed, rev' =
            List.fold_left
              (fun (hh, ch, acc) a ->
                let ha, a' = go a in
                (combine_hash hh ha, ch || a' != a, a' :: acc))
              (combine_hash 8 (Hashtbl.hash op), false, [])
              pargs
          in
          ( h,
            if not changed then term else TPrimApp (op, List.rev rev', k) )
      | TIf (c, th, el) ->
          let hc, c' = go c in
          let hth, th' = go th in
          let hel, el' = go el in
          ( c3 9 hc hth hel,
            if c' == c && th' == th && el' == el then term
            else TIf (c', th', el') )
      | TSelect (e, f) ->
          let he, e' = go e in
          (c2 10 he (Hashtbl.hash f), if e' == e then term else TSelect (e', f))
      | THalt t ->
          let ht, t' = go t in
          (c1 11 ht, if t' == t then term else THalt t')
      | TConstr (tag, fs) ->
          let h, changed, rev' =
            List.fold_left
              (fun (hh, ch, acc) a ->
                let ha, a' = go a in
                (combine_hash hh ha, ch || a' != a, a' :: acc))
              (combine_hash 12 tag, false, [])
              fs
          in
          ( h,
            if not changed then term else TConstr (tag, List.rev rev') )
      | TCase (s, bs) ->
          let hs, s' = go s in
          let h, changed, rev' =
            List.fold_left
              (fun (hh, ch, acc) a ->
                let ha, a' = go a in
                (combine_hash hh ha, ch || a' != a, a' :: acc))
              (combine_hash 13 hs, s' != s, [])
              bs
          in
          ( h,
            if not changed then term else TCase (s', List.rev rev') )
      | (TValue _ | TVar _ | TError _) as leaf ->
          (struct_hash_term leaf, leaf)
    in
    if h = h_pat && alpha_equal_terms pat term then (h, by) else (h, term')
  in
  snd (go term)

(** Lane 86 r32 (review r30 B4): boolean version of [outer_cont_refs]
    with the identical traversal and shadowing, but exiting on the first
    outer continuation reference. [share_after_at_top] only tests
    emptiness, so the full set construction (a VarSet union per node)
    is pure overhead on vetoed groups. *)
exception Outer_cont_ref

(** Share one repeated continuation at program top (lane 42 W4).
    Binds [after] once as [TLetCont] around [body] with [after]'s
    free variables as parameters and replaces every occurrence with
    a same-variables application. Value-identical: each use site
    passes the variables the inline copy read (lexical resolution at
    the same position gives the same bindings), so the shared body
    evaluates with the same values at the same points; no read or
    write moves. Continuations are lazy (a bound [TLetCont] body runs
    only when applied), so hoisting past strict code is effect-free.
    Returns [body] unchanged unless profitable:
    [(occ-1)*|after| - occ*(1+|params|) - 1 - 2*occ - 2 > 0]
    (the margin covers wrapper overhead even if codegen inlines). The
    binder name is load-bearing (lane 42 R2 option B): codegen emits
    once only continuations whose binder carries the ["shared"] fresh
    prefix, so only sweep-created shares (never natural multi-use
    continuations) take the emit-once path. *)

let share_after_at_top ?nodes body after occ =
  (* Lane 86 r32 (review r30 B4): single traversal for both the
     parameter set and the outer-reference veto (was: a memoized
     free-vars query plus a separate veto walk). Mirrors
     [abs_free_body] (term namespace) and [outer_cont_refs] (cont
     namespace) arm for arm, including the raw (non-view) lambda
     shape and the TLetCont binding scopes. *)
  let free = ref VarSet.empty in
  let vetoed =
    let rec walk tbound cbound t =
      match t with
      | TLocated (_, t) -> walk tbound cbound t
      | TValue _ -> ()
      | TVar x ->
          if not (VarSet.mem x tbound) then free := VarSet.add x !free
      | TLet (y, t1, t2) ->
          walk tbound cbound t1;
          walk (VarSet.add y tbound) cbound t2
      | TLetCont (k, ps, c, a) ->
          let cbound' = VarSet.add k cbound in
          let tbound' =
            List.fold_left (fun b p -> VarSet.add p b) tbound ps
          in
          walk tbound' cbound' c;
          walk tbound cbound' a
      | TApp (TValue (VBuiltin "lambda"), [ TVar p; b ]) ->
          walk (VarSet.add p tbound) cbound b
      | TApp (f, args) ->
          walk tbound cbound f;
          List.iter (walk tbound cbound) args
      | TContApp (k, args) ->
          List.iter (walk tbound cbound) args;
          if not (VarSet.mem k cbound) then raise Outer_cont_ref
      | TPrimApp (_, args, k) ->
          List.iter (walk tbound cbound) args;
          if not (VarSet.mem k cbound) then raise Outer_cont_ref
      | TIf (c, th, el) ->
          walk tbound cbound c;
          walk tbound cbound th;
          walk tbound cbound el
      | TSelect (record, _) -> walk tbound cbound record
      | THalt t -> walk tbound cbound t
      | TConstr (_, fields) -> List.iter (walk tbound cbound) fields
      | TCase (s, branches) ->
          walk tbound cbound s;
          List.iter (walk tbound cbound) branches
      | TError _ -> ()
    in
    match walk VarSet.empty VarSet.empty after with
    | () ->
        false
    | exception Outer_cont_ref ->
        true
  in
  let params = VarSet.elements !free in
  if vetoed then body
  else
    let size =
      match nodes with Some n -> n | None -> cps_node_count after
    in
    let profit =
      (occ - 1) * size
      - occ * (1 + List.length params)
      - 1 - (2 * occ) - 2
    in
    if profit <= 0 then body
    else
      let k = fresh_cont "shared" in
      let args = List.map (fun v -> TVar v) params in
      let body' =
        sweep_timeit sweep_t_replace (fun () ->
            replace_occurrences after (TContApp (k, args)) body)
      in
      (* Lane 86 r32 (review r30 B4): no replacement means the trial
         cannot pay (a single replacement nets 1+R>0 under the
         stored-pattern count; zero nets the bare wrapper). Return the
         input physically intact so the trial's R5 early-out fires
         (delta 0, no recounts) instead of measuring a dead wrapper.
         Success paths (body' != body) wrap exactly as before. *)
      if body' == body then body
      else
        let shared = TLetCont (k, params, after, body') in
        (match after with
        | TLocated (loc, _) -> TLocated (loc, shared)
        | _ -> shared)

(* Shares performed by the most recent [sweep_shared_continuations] call
   (lane 42 R7: the artifact gate reruns the pipeline without the sweep
   when this is positive). Always written, even with statistics off. *)
let sweep_last_shared = ref 0

let sweep_note_shared n = sweep_last_shared := n

(* Default-off sweep kill switch for bisection (lane 42 R7): with
   [CABOL_DEBUG_NO_SWEEP=1], [sweep_shared_continuations] returns its
   input unchanged (and records 0 shares). Read per call like the
   other [CABOL_DEBUG_*] knobs; normal builds are unaffected. *)
let sweep_disabled_by_env () =
  Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_NO_SWEEP" = Some "1"

let sweep_suppressed_by_flag = ref false

let sweep_is_suppressed () = !sweep_suppressed_by_flag || sweep_disabled_by_env ()

(** Continuation-sharing sweep (lane 42 W4): share profitable
    repeated subterms of the lowered tree. Runs at the CPS optimizer
    entry ([Optimize.optimize_at_level]), once all threading,
    substitution, functions and chunks are complete. Groups come from
    [scan_subtrees] (alpha-insensitive hash-cons: exact or
    alpha-equivalent repeats group together). Largest first so an
    outer share absorbs inner copies into its single body. The table
    is rebuilt after every share, so occurrence counts are always
    current; each share strictly decreases CPS nodes, so the loop
    terminates.

    [depth_cap] bounds the resulting CPS nesting depth (sub-O3
    levels only: without the O3 float, top-hoisted shares add ~2
    UPLC text levels each, and pluc refuses terms nested past 1024
    — CU-059 sits at 956 under L41, so even a handful of shares
    breaks its -O 1 flat encoding). Each share adds exactly one
    nesting level, so at most [depth_cap - depth_before] shares run
    (zero when the base tree is already at the cap: the program
    keeps lane-41 bytes, which flat-encode). [None] shares fully
    (O3: the optimizer compresses depth far below the limit). *)
let sweep_shared_continuations ?(depth_cap : int option = None)
    ?(min_nodes : int option = None) body =
  let floor =
    match min_nodes with None -> min_share_nodes | Some n -> n
  in
  let shared_count = ref 0 in
  let scanned = ref 0 in
  let budget =
    match depth_cap with
    | None -> max_int
    | Some cap -> max 0 (cap - cps_max_depth body)
  in
  let remaining = ref budget in
  let rec loop body =
    (* Lane 42 R4 N1a: with no depth budget left no share can run, so
       skip all scan/group/trial work and keep the tree as is. *)
    if !remaining = 0 then body
    else begin
    let table = Hashtbl.create 1024 in
    ignore
      (sweep_timeit sweep_t_scan (fun () -> scan_subtrees table body));
    let by_size_desc =
      sweep_timeit sweep_t_groups (fun () ->
          let groups =
            Hashtbl.fold
              (fun _ g acc -> if g.count >= 2 then g :: acc else acc)
              table []
          in
          let with_size =
            List.filter_map
              (fun g ->
                let nodes = cps_node_count g.sample1 in
                if nodes < floor then None else Some (nodes, g))
              groups
          in
          List.sort (fun (a, _) (b, _) -> compare b a) with_size)
    in
    match by_size_desc with
    | [] -> body
    | _ -> (
        let rec try_groups = function
          | [] -> body
          | (nodes, g) :: rest -> (
              match g.sample2 with
              | None -> try_groups rest
              | Some s2 ->
                  if not (alpha_equal_terms g.sample1 s2) then
                    try_groups rest
                  else
                    let occ = g.count in
                    incr sweep_n_trials;
                    let body', delta =
                      sweep_timeit sweep_t_trial (fun () ->
                          let body' =
                            sweep_timeit sweep_t_share (fun () ->
                                share_after_at_top ~nodes body g.sample1 occ)
                          in
                          (* Lane 42 R5: a trial that changes nothing
                             returns the input tree physically intact
                             (early-outs return [body]; a walk with no
                             match rebuilds nothing), so its node count
                             — and hence its delta — is exactly 0 with
                             no recount. Only a changed tree is
                             recounted. Same delta, same decision. *)
                          if body' == body then (body', 0)
                          else
                            let before = cps_node_count body in
                            let after_n = cps_node_count body' in
                            (body', after_n - before))
                    in
                    if delta < 0 && !remaining > 0 then begin
                      decr remaining;
                      incr shared_count;
                      (if cont_stats_enabled () then
                         Printf.eprintf
                           "cont-stats sweep occ=%d nodes=%d line=%d \
                            delta=%d\n\
                            %!"
                           occ nodes
                           (cont_stats_line g.sample1)
                           delta);
                      loop body'
                    end else try_groups rest)
        in
        incr scanned;
         try_groups by_size_desc)
    end
  in
  if sweep_is_suppressed () then (sweep_note_shared 0; body)
  else begin
  sweep_timers_reset ();
  let depth_before = if cont_stats_enabled () then cps_max_depth body else 0 in
  let result = sweep_timeit sweep_t_total (fun () -> loop body) in
  sweep_note_shared !shared_count;
  (if cont_stats_enabled () then (
     Printf.eprintf "cont-stats sweep scans=%d shared=%d depth_before=%d depth_after=%d\n%!"
       !scanned !shared_count depth_before (cps_max_depth result);
     Printf.eprintf
       "cont-stats sweep-time scan=%.3f groups=%.3f trials=%d trial=%.3f \
        share=%.3f replace=%.3f total=%.3f\n\
        %!"
       !sweep_t_scan !sweep_t_groups !sweep_n_trials !sweep_t_trial
       !sweep_t_share !sweep_t_replace !sweep_t_total));
  result
  end

(** Top-level entry: identical tree to the tracked traversal, plus
    one default-off statistics line per spliced continuation (lane
    42 W1). The [site] label names the push shape for the W2 table:
    [extend-recurse], [para-marker], [para-general], [stmt-join],
    [stmt-join-cached]. [~force_gate] bypasses the [loop_push_needed]
    dataflow gate (lane 41 r9, H1 option (a)). The hash-cons sweep at
    the CPS optimizer entry ([Optimize.optimize_at_level]) binds
    profitable repeated subterms of the final tree once as a shared
    continuation. *)
let append_after_loop_exits ?(site = "stmt-join") ?(force_gate = false)
    ?(exit_conts = []) term after =
  let count = { copies = 0; loops = 0; veto_scope = ref None; paste_writes = ref VarSet.empty } in
  let result = append_tracked count ~force_gate ~exit_conts term after in
  (if cont_stats_enabled () then
     match result with
     | Some _ ->
         Printf.eprintf
           "cont-stats push site=%s copies=%d loops=%d cps_nodes=%d line=%d \
            h=%s\n\
            %!"
           site count.copies count.loops (cps_node_count after)
           (cont_stats_line after)
           (Digest.to_hex (Digest.string (Marshal.to_string after [])))
     | None -> ());
  (* Lane 42 W4: the returned tree is lane-41-identical (no wrapping
     during traversal — that perturbed splice paths and regressed a
     lane-41 value). Sharing happens in the end-of-transform
     hash-cons sweep over the final tree. *)
  result

(** Lane 86 r2: sequence [s_term] with [rest_term] (the lane-41
    completion-point threading with the lane-44 exit-stack and the
    lane-41 r10 halt-join fallbacks, factored verbatim from the two
    statement-sequencing sites; only the diagnostic sites vary). *)
let sequence_stmt_rest ~append_site ~exit_site ~join_site exit_conts
    s_term rest_term =
  match
    append_after_loop_exits ~site:append_site
      ~exit_conts s_term rest_term
  with
  | Some t -> t
  | None
    when as_bare_exit_transfer exit_conts s_term ->
      (* Lane 44: a bare loop-exit transfer never falls through —
         keep it alone (drop the rest). *)
      s_term
  | None
    when contains_exit_app exit_conts s_term ->
      (* Lane 44: a transfer in an unthreadable position — refuse
         loudly rather than sequence past the exit. Unreachable for
         statement-lowered terms. *)
      refuse_exit_unthreadable ~site:exit_site s_term
  | None when halt_needs_drop s_term ->
      (* Y1 (lane 41 r5), narrowed lane 41 r8: [s] delivers a bare
         halt as a value. The rest must not run, and TLet-wrapping it
         would still run it (codegen erases [THalt] in value
         position), so drop it. *)
      s_term
  | None
    when may_halt s_term
         && not (contains_marker s_term) -> (
      (* Lane 41 r10, K1/K2 (REVIEW-R3 B7/B8): [s_term] may halt (no
         markers) while [rest_term] continues. Join-thread through
         every completion point, drop when [s_term] halts on every
         path, else refuse. Never wrapped. *)
      match
        thread_rest_join ~exit_conts s_term rest_term
      with
      | Some t -> t
      | None when branch_halts s_term -> s_term
      | None ->
          refuse_halt_erase ~site:join_site [])
  | None -> TLet (fresh_var "ignore", s_term, rest_term)

(** Lane 68 r2 B2: head variable of a chunk tail continuation
    ([return_app k results] is [TApp (k, results)]), if it is a
    variable application. *)


let tail_cont_head k =
  match strip_located_term k with
  | TApp (f, _) -> (
      match strip_located_term f with TVar v -> Some v | _ -> None)
  | _ -> None

(** True iff [term] already completes through the return
    continuation [v]: [v] occurs free anywhere in [term]. A nested
    tail loop threads the chunk tail into its exits during its own
    lowering (the single-tail fast path, or its own [thread_tail_kapp]
    call), and a nested non-final loop does the same past its rest —
    in both cases the application sits wherever the loop's exits are,
    including bound positions such as the fix spine the splice never
    descends into, so an outer threading would resume the caller twice
    (the second resumption reads stale bindings). At lowering time no
    other path can mention the name: branch arms lower without a tail
    continuation, markers are bare variables, and pasted bodies carry
    none — so any occurrence means every completing path already runs
    through [v]. The name is fresh per function body, so no source or
    body binding can shadow or utter it. *)
let completes_through v term = VarSet.mem v (free_vars VarSet.empty term)

(** Lane 68: sequence a function body's return continuation after the
    statements following an inline loop.

    A chunk lowering reaches the loop lowerings with both [rest_stmts]
    (the statements after the loop in the chunk) and [cps_rest] (the
    chunk's tail, usually the return application) exactly when the
    loop is a non-final statement of a shared-function body. The
    lowerings run [rest_stmts] inside the loop's accumulator scope
    (as the normal-completion exit), which sits in an argument
    position of the fix spine, so the chunk-level terminal-unit
    splice cannot see it and the return continuation would be
    dropped — the call evaluates to the body's value and the caller
    never resumes. Threading [k] after the lowered rest keeps every
    existing mechanism intact: a rest that already returns through
    [k] (a trailing loop threaded it) is left alone, and a rest that
    halts on every path keeps no continuation. Every other rest ends
    the paragraph and must run [k] after it, whatever its last
    statement is: a value path (as before), a paragraph call or
    PERFORM THRU (the marker lands in [TLet] value position, so the
    resolver uses [k] as its hole), a nested loop (spliced into its
    exits, or sequenced after its completion), an IF/EVALUATE arm
    ending in a call, or a SEARCH tail. *)
let thread_tail_kapp ~site ?(exit_conts = []) rest_term k =
  let already_returns =
    match tail_cont_head k with
    | Some v -> completes_through v rest_term
    | None -> false
  in
  if already_returns then rest_term
  else if branch_halts rest_term then rest_term
  else
    match append_after_loop_exits ~site ~exit_conts rest_term k with
    | Some t -> t
    | None -> Utils.CpsPatterns.sequence [ rest_term; k ]

(** Test-only override for the r26 B4 mutation check: with
    [CABOL_DEBUG_NO_SHARED_TAIL_THREAD=1] the shared-body tail
    threading below is skipped, restoring the pre-r26 shape where a
    loop exit in a conditional arm completes with unit. The
    structural check ([assert_shared_body_returns]) then fires. Never
    set in normal builds. *)
let shared_tail_chunk_no = ref 0

let shared_tail_thread_disabled () =
  Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_NO_SHARED_TAIL_THREAD" = Some "1"

(* Lane 86 r26 (review r22 B4): the first r26 attempt threaded the
   shared return continuation with the general loop appender, which
   double-applies it on arms that already apply it (see s29). The
   kapp-aware traversal below supersedes it. *)
(** Lane 86 r26 (review r22 B4): structural net for shared function
    bodies. No shared body may escape with a unit value: every
    completion path must apply the return continuation (or halt, or
    raise). A unit-escaping body would evaluate to [(con unit ())]
    at every call site — a release-blocking wrong value — so fail
    the compile with a located internal error naming the paragraph
    instead of emitting it.

    The check is kernel-aware ([has_terminal_unit] cannot see loop
    exits: a loop application sits in argument position of the fix
    spine). A unit inside a sound wrap — a loop application sequenced
    before the return continuation, whose completion value is
    discarded — is protected: it cannot become the body's value. *)
let shared_body_escapes_unit khead t =
  let completes t = completes_through khead t in
  let is_spine_head f =
    match strip_located_term f with
    | TValue (VBuiltin "fix") -> true
    | TValue (VBuiltin "lambda") -> true
    | _ -> false
  in
  let rec go protected t =
    match strip_located_term t with
    | TValue VUnit -> not protected
    | TLet (_x, e, body) ->
        go protected body || go (protected || completes body) e
    | TLetCont (_, _, c, a) -> go protected c || go protected a
    | TIf (_, th, el) -> go protected th || go protected el
    | TApp (f, args) when is_spine_head f ->
        List.exists (go protected) args
    | _ -> false
  in
  let rec path protected t =
    let here =
      match strip_located_term t with
      | TValue VUnit -> "VUnit"
      | TVar v -> "TVar(" ^ v ^ ")"
      | TLet (x, _, _) -> "TLet(" ^ x ^ ")"
      | TLetCont (k, _, _, _) -> "TLetCont(" ^ k ^ ")"
      | TIf _ -> "TIf"
      | TApp _ -> "TApp"
      | TContApp (k, _) -> "TContApp(" ^ k ^ ")"
      | TPrimApp _ -> "TPrimApp"
      | THalt _ -> "THalt"
      | TError _ -> "TError"
      | TSelect _ -> "TSelect"
      | _ -> "?"
    in
    match strip_located_term t with
    | TValue VUnit -> if protected then [] else [ here ]
    | TLet (_, e, body) -> (
        match path protected body with
        | [] -> (
            let p' = protected || completes body in
            match path p' e with [] -> [] | p -> here :: "e" :: p)
        | p -> here :: "body" :: p)
    | TLetCont (_, _, c, a) -> (
        match path protected c with
        | [] -> (
            match path protected a with [] -> [] | p -> here :: "a" :: p)
        | p -> here :: "c" :: p)
    | TIf (_, th, el) -> (
        match path protected th with
        | [] -> (
            match path protected el with [] -> [] | p -> here :: "el" :: p)
        | p -> here :: "th" :: p)
    | TApp (f, args) when is_spine_head f ->
        List.fold_left
          (fun acc a -> if acc = [] then path protected a else acc)
          [] args
    | _ -> []
  in
  (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_SHARED_TAIL" with
  | Some "1" ->
      Printf.eprintf "SHARED-TAIL escape-path=%s\n%!"
        (String.concat "/" (path false t))
  | _ -> ());
  go false t

(** Lane 86 r26 (review r22 B4): kapp-aware loop-exit threading for
    shared function bodies.

    The historical [replace_terminal_unit] splice cannot see loop
    exits (a loop application sits in argument position of the fix
    spine), so a paragraph performed from two sites whose loop sits
    in an IF/EVALUATE arm compiled to [(con unit ())] once the
    paragraph was shared. This traversal rewrites exactly the
    unit-valued loop-kernel exits to [k]: at a loop-application tail
    whose kernel can complete with unit, the dataflow gate decides —
    pushed into the exits when it selects them (state-precise: the
    continuation's arguments resolve through the accumulator
    shadowing), sequenced after the loop application when it does not
    (sound: with no shared names, and on the veto path with
    outer-denoting reads, the arguments resolve lexically to the
    current bindings — unless the loop halts, in which case it is
    left alone). Branches already completing through [k] (checked
    take arms whose lowering already applied the return continuation),
    halting branches, transfers and calls are never rewritten, so
    loop-free bodies and paragraphs whose arms already return keep
    byte-identical trees: the general loop appender is deliberately
    not used here because its completion-point wrapping would apply
    the return continuation twice on arms that already apply it. *)
let push_shared_tail ~site k t =
  let is_spine_head f =
    match strip_located_term f with
    | TValue (VBuiltin "fix") -> true
    | TValue (VBuiltin "lambda") -> true
    | _ -> false
  in
  (* [splice_kernel selfs] rewrites unit-valued kernel exits to [k];
     [true] iff any exit was rewritten. Only completion positions are
     rewritten: argument positions (primop/call operands, the bound
     term of a value-position [TLet]) are left alone. *)
  let rec splice_kernel selfs t =
    match strip_located_term t with
    | TLocated (loc, t) as outer ->
        let changed, t' = splice_kernel selfs t in
        ( changed,
          if changed then (
            let w = TLocated (loc, t') in
            Utils.cbl84_carry_binder ~from:outer ~to_:w;
            w)
          else t )
    | TValue VUnit -> (true, k)
    | TIf (c, th, el) ->
        let thc, th' = splice_kernel selfs th in
        let elc, el' = splice_kernel selfs el in
        if thc || elc then
          let t' = TIf (c, th', el') in
          Utils.cbl84_carry_binder ~from:t ~to_:t';
          (true, t')
        else (false, t)
    | TLet (x, e, body) -> (
        let bc, body' = splice_kernel selfs body in
        match loop_self_of e with
        | Some s ->
            let ec, e' = splice_kernel (s :: selfs) e in
            if bc || ec then
              let t' = TLet (x, e', body') in
              Utils.cbl84_carry_binder ~from:t ~to_:t';
              (true, t')
            else (false, t)
        | None ->
            if bc then
              let t' = TLet (x, e, body') in
              Utils.cbl84_carry_binder ~from:t ~to_:t';
              (true, t')
            else (false, t))
    | TLetCont (kc, ps, c, a) ->
        let cc, c' = splice_kernel selfs c in
        let ac, a' = splice_kernel selfs a in
        if cc || ac then
          let t' = TLetCont (kc, ps, c', a') in
          Utils.cbl84_carry_binder ~from:t ~to_:t';
          (true, t')
        else (false, t)
    | TApp (f, args) when is_spine_head f ->
        let changed = ref false in
        let args' =
          List.map
            (fun a ->
              let c, a' = splice_kernel selfs a in
              changed := !changed || c;
              a')
            args
        in
        if !changed then
          let t' = TApp (f, args') in
          Utils.cbl84_carry_binder ~from:t ~to_:t';
          (true, t')
        else (false, t)
    | _ -> (false, t)
  in
  (* [kernel_has_unit selfs e]: [e] is a loop fix spine whose kernel
     can complete with a unit value. Mirrors [splice_kernel]'s reach
     (completion positions only). *)
  let rec kernel_has_unit selfs t =
    match strip_located_term t with
    | TValue VUnit -> true
    | TIf (_, th, el) ->
        kernel_has_unit selfs th || kernel_has_unit selfs el
    | TLet (_x, e, body) -> (
        kernel_has_unit selfs body
        ||
        match loop_self_of e with
        | Some s -> kernel_has_unit (s :: selfs) e
        | None -> false)
    | TLetCont (_, _, c, a) ->
        kernel_has_unit selfs c || kernel_has_unit selfs a
    | TApp (f, args) when is_spine_head f ->
        List.exists (kernel_has_unit selfs) args
    | _ -> false
  in
  (* Thread [k] through the loop-application tail
     [TLet (x, e, body)]: splice it into unit-valued kernel exits when
     the gate selects them; sequence it after the loop when the gate
     does not (unless the loop halts — then leave it alone). *)
  let decide_loop paste node x e body =
    let has = kernel_has_unit [] e in
    let gate = has && loop_push_needed ~site ~veto_scope:k ~paste e k in
    let changed, e' = if gate then splice_kernel [] e else (false, e) in
    (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_SHARED_TAIL" with
    | Some "1" when has ->
        Printf.eprintf "SHARED-TAIL decide has=%b gate=%b changed=%b halts=%b\n%!"
          has gate changed (branch_halts node)
    | _ -> ());
    if not has then node
    else if gate then
      if changed then
        let t' = TLet (x, e', body) in
        Utils.cbl84_carry_binder ~from:node ~to_:t';
        t'
      else node
    else if branch_halts node then node
    else TLet (fresh_var "ignore", node, k)
  in
  (* Main traversal over completion positions, tracking the value
     binders dominating the descent for the gate's paste context. *)
  (* Lane 86 r26: every rebuild below carries the occurrence tags
     forward ([Utils.cbl84_carry_binder], the file-wide convention):
     the post-splice walk keys binder/occurrence/search/loop-exit
     identity by node, so a rebuilt spine without carried tags reads
     as tagless and changes lane-69 candidacy (review r22 followup:
     R17-B2 b0 refusals inverted their did-you-mean). The [TLocated]
     rewrap carries from the outer wrapper; inner rebuilds carry from
     the stripped node. The [decide_loop] wrap-after [TLet] is a
     genuinely new sequencing node and carries nothing. *)
  let rec go paste t =
    match t with
    | TLocated (loc, inner) -> (
        let inner' = go paste inner in
        if inner' == inner then t
        else
          let t' = TLocated (loc, inner') in
          Utils.cbl84_carry_binder ~from:t ~to_:t';
          t')
    | _ -> (
        match strip_located_term t with
        | TIf (c, th, el) as ts ->
            let th' = go paste th in
            let el' = go paste el in
            if th' == th && el' == el then t
            else
              let t' = TIf (c, th', el') in
              Utils.cbl84_carry_binder ~from:ts ~to_:t';
              t'
        | TLet (x, e, body) as ts -> (
            match loop_self_of e with
            | Some _self when tail_applies_var x body ->
                decide_loop paste ts x e body
            | _ ->
                let paste' = VarSet.add x paste in
                let body' = go paste' body in
                if body' == body then t
                else
                  let t' = TLet (x, e, body') in
                  Utils.cbl84_carry_binder ~from:ts ~to_:t';
                  t')
        | TLetCont (kc, ps, c, a) as ts ->
            let paste' =
              List.fold_left (fun s p -> VarSet.add p s) paste ps
            in
            let c' = go paste' c in
            let a' = go paste a in
            if c' == c && a' == a then t
            else
              let t' = TLetCont (kc, ps, c', a') in
              Utils.cbl84_carry_binder ~from:ts ~to_:t';
              t'
        | _ -> t)
  in
  go VarSet.empty t

let thread_shared_tail ~site body k =
  (* Lane 86 r26: the already-returns check runs on the unreplaced
     body — after [replace_terminal_unit] every replaced position
     mentions the continuation trivially. *)
  let already_returns =
    match tail_cont_head k with
    | Some v -> completes_through v body
    | None -> false
  in
  let body1 = Utils.replace_terminal_unit body k in
  (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_SHARED_TAIL" with
  | Some "1" ->
      Printf.eprintf "SHARED-TAIL site=%s units=%b already=%b disabled=%b\n%!"
        site (has_terminal_unit body1) already_returns
        (shared_tail_thread_disabled ())
  | _ -> ());
  (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_SHARED_TAIL_CHUNK" with
  | Some dir ->
      let n = !shared_tail_chunk_no in
      incr shared_tail_chunk_no;
      let oc =
        open_out_bin (Filename.concat dir (Printf.sprintf "chunk_%03d.cps" n))
      in
      output_string oc (Cps_pp.term_to_string body1);
      close_out oc
  | None -> ());
  if already_returns || shared_tail_thread_disabled () then body1
  else (
    let t = push_shared_tail ~site k body1 in
    (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_SHARED_TAIL" with
    | Some "1" -> (
        match tail_cont_head k with
        | Some v ->
            Printf.eprintf "SHARED-TAIL after-push escapes=%b\n%!"
              (shared_body_escapes_unit v t)
        | None -> ())
    | _ -> ());
    t)


let assert_shared_body_returns ~para ~khead site body =
  if shared_body_escapes_unit khead body then (
    (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_SHARED_TAIL" with
    | Some "1" ->
        let rec skel d t =
          if d <= 0 then "…"
          else
            match strip_located_term t with
            | TValue VUnit -> "VUnit"
            | TVar v -> "TVar(" ^ v ^ ")"
            | TLet (x, e, _b) -> "TLet(" ^ x ^ "," ^ skel (d - 1) e ^ ","
            | TLetCont (k, _, c, a) ->
                "TLetCont(" ^ k ^ "," ^ skel (d - 1) c ^ "," ^ skel (d - 1) a
                ^ ")"
            | TIf (_, th, el) ->
                "TIf(" ^ skel (d - 1) th ^ "," ^ skel (d - 1) el ^ ")"
            | TApp (f, _) -> "TApp(" ^ skel (d - 1) f ^ ",…)"
            | TContApp (k, _) -> "TContApp(" ^ k ^ ")"
            | TPrimApp _ -> "TPrimApp"
            | THalt _ -> "THalt"
            | TError _ -> "TError"
            | TSelect _ -> "TSelect"
            | _ -> "?"
        in
        Printf.eprintf "SHARED-TAIL escape para=%s skel=%s\n%!" para
          (skel 4 body)
    | _ -> ());
    Error.raise_located site
      (Printf.sprintf
         "error: [CBL-86] unsupported shape: shared function body for \
          paragraph %s can escape with unit () instead of applying \
          its return continuation; the loop-exit threading found no \
          completion point on that path, so the shared body cannot \
          return the loop state"
         para))

(** Extend a loop body with the recursive call by sequencing it after
    every completion point: plain terminals as before
    ([replace_terminal_unit]-identical on loop-free bodies), plus
    nested-loop exits inside accumulator scope (lane 41). Falls back
    to TLet wrapping if no completion point exists (e.g., body ends
    with a paragraph call with no body). A body delivering a bare halt
    as a value (e.g. a bare GOBACK) never recurses: TLet-wrapping it
    would still run the recursive call (codegen erases [THalt] in
    value position), so the body is kept alone (Y1 lane 41 r5,
    narrowed lane 41 r8 via [halt_needs_drop]: a composite halting
    body wraps instead, preserving the historical shape). *)
let extend_body_with_recurse ?(exit_conts = []) body_term recursive_call =
  let body_term =
    match strip_located_term body_term with
    | TVar v when perform_marker_name v <> None -> body_term
    | _ -> (
        match wrap_trailing_marker body_term with
        | Some t -> t
        | None -> body_term)
  in
  match
    append_after_loop_exits ~site:"extend-recurse" ~exit_conts body_term
      recursive_call
  with
  | Some t -> t
  | None when as_bare_exit_transfer exit_conts body_term ->
      (* Lane 44: a bare loop-exit transfer never falls through, so
         the recursive call must not run after it — keep the transfer
         alone. Its value is the loop's exit code with the current
         state. *)
      body_term
  | None when contains_exit_app exit_conts body_term ->
      (* Lane 44: a transfer in an unthreadable position (not a bare
         transfer and not spliceable) — refuse loudly rather than
         sequence past the exit. Unreachable for statement-lowered
         bodies. *)
      refuse_exit_unthreadable ~site:"extend-recurse" body_term
  | None when halt_needs_drop body_term ->
      trace_drop "extend-haltneed";
      body_term
  | None when contains_marker body_term || not (may_halt body_term) ->
      TLet (fresh_var "body_result", body_term, recursive_call)
  | None -> (
      (* Lane 41 r9, H1: the body may halt while the recursion must
         still run on completion. Join-thread the recursion through
         every completion point the forced splice can find; a body
         that never completes keeps no recursion (it is dead); anything
         else refuses loudly instead of erasing the halt. *)
      match thread_rest_join ~exit_conts body_term recursive_call with
      | Some t -> t
      | None when branch_halts body_term ->
          (* Lane 41 r10, K1 (REVIEW-R3 B7): an all-halting loop body is
             never sequenced with its recursion — the recursion is dead
             on every path, and TLet-wrapping it erases the halt
             (codegen lowers THalt to its payload, so the body returns
             a value and the recursive call runs). Drop it unconditionally
             and keep the self-less loop application in tail position;
             any caller rest is threaded into the loop exits via
             ~force_gate at the splice sites, never TLet-sequenced after
             the application. *)
          trace_drop "extend-drop-dead-rec";
          body_term
      | None ->
          (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_REFUSAL_SITE" with
           | Some "1" ->
               let s =
                 try Cps_pp.term_to_string body_term
                 with _ -> "<pp-failed>"
               in
               let n = min 4000 (String.length s) in
               Printf.eprintf "REFUSAL-BODY %s\n%!"
                 (String.sub s 0 n)
           | _ -> ());
          refuse_halt_erase ~site:"extend" [])

(** {2 Paragraph reference markers}

    [PerformParagraph] and [PerformThru] emit sentinel terms that
    [Transform.transform_procedure] later replaces with the actual
    paragraph bodies once every paragraph has been transformed. The
    two-stage encoding (emit-then-substitute) is what lets paragraphs
    reference each other in either direction — a paragraph N can
    [PERFORM] a paragraph M whether M comes earlier or later in the
    source.

    The marker is [TVar "__cabol_perform_<name>"]. The double-
    underscore prefix is not a valid COBOL identifier so it can't
    collide with user names. *)

(** Walk a CPS term and replace [perform_marker name] occurrences with
    the corresponding entry in [bodies].

    Crucial detail: when a marker appears as the RHS of a
    [TLet (ignore, TVar marker, rest)] (which is how [sequence] wraps
    it when a paragraph PERFORM appears in the middle of a statement
    list), naively substituting [body] into the RHS slot confines the
    paragraph's TLet shadowings (ADD / MOVE etc.) to the RHS — they
    don't scope over [rest]. So mutations made by the paragraph don't
    survive the call.

    The fix: when we substitute in that position, splice the body via
    [replace_terminal_unit] so its terminal [VUnit] becomes [rest].
    That puts the paragraph's TLet chain in the outer binding scope
    where it shadows over everything that follows — matching the
    inline-splice semantics the original (forward-only) transformation
    relied on.

    Returns [(term', changed)] — [changed] tracks whether at least
    one substitution actually happened, so the outer fixed-point loop
    can detect convergence without physical-equality on the rebuilt
    tree.

    Markers whose target isn't in [bodies] are left alone — the
    structural validator catches the resulting free variable as a
    compiler bug, which matches the legacy behaviour. *)
let substitute_paragraph_markers bodies term =
  let changed = ref false in
  let resolve_marker name =
    match List.assoc_opt name bodies with
    | Some body -> changed := true; Some body
    | None -> None
  in
  let is_ignore_binding x =
    String.length x >= 7 && String.sub x 0 7 = "ignore_"
  in
  (* A paragraph-call marker, seeing through the source-location
     wrappers [locate_marker] adds. A loop body consisting of a
     single paragraph call lowers (via [transform_stmt], not the
     rest-threading dispatcher) to a bare located marker with no
     terminal VUnit, so [extend_body_with_recurse] wraps it in a
     plain TLet; without location transparency that wrapper falls
     into the general arm below and the paragraph's rebindings stay
     confined to the RHS — the loop's recursive call then threads
     stale values (lane 40 Q1: VARYING+paragraph gave 0, UNTIL+single
     paragraph looped forever). The splice re-applies the marker's
     own location wrappers around the pasted body, exactly as the
     general arm's splice does for ignore-bound markers — call-site
     attribution (and published source maps) is unchanged; only the
     value scope is repaired. *)
  let rec marker_target = function
    | TVar v -> perform_marker_name v
    | TLocated (_, t) -> marker_target t
    | _ -> None
  in
  (* S1 (lane 40 r3, review B1): a THRU range lowers (via
     [transform_perform_thru] and [CpsPatterns.sequence]) to nested
     [TLet (ignore_, marker, rest)] ending in a bare marker. As a
     loop body's single statement that sequence goes through
     [transform_stmt] (not the rest-threading dispatcher), so it
     carries no terminal VUnit and [extend_body_with_recurse] wraps
     it in a plain TLet — exactly like the single-paragraph case
     above, except the RHS is a sequence rather than one marker
     (statement-located, so the sequence itself sits under a
     [TLocated]), so neither the direct-marker arm nor the general
     ignore-bound arm below fires, and the recursive call lands
     outside the range's rebindings (stale value, or a counter that
     never advances). Nested THRU ranges and paragraphs that
     themselves PERFORM a THRU range resolve through the same
     substitution once the outer sequence splices. *)
  let rec is_marker_seq = function
    | t when marker_target t <> None -> true
    | TLocated (_, t) -> is_marker_seq t
    | TLet (x, e, rest) when is_ignore_binding x && marker_target e <> None ->
        is_marker_seq rest
    | _ -> false
  in
  (* Location wrappers around a marker RHS, outermost-first. *)
  let rec marker_locs = function
    | TLocated (loc, t) -> loc :: marker_locs t
    | _ -> []
  in
  let rewrap locs t =
    List.fold_right (fun loc acc -> TLocated (loc, acc)) locs t
  in
  (* Lane 86 r23: paragraphs currently expanding on the [sub] stack.
     Re-entering the same paragraph marker means the PERFORM graph has
     a cycle through this position; expanding again would recurse
     forever inside one substitution call (the compile hang on
     recursive PERFORM). Cyclic paragraphs are routed to the shared
     recursive path before substitution, so reaching this point means
     an edge the cycle detector missed: refuse, located at the PERFORM
     site, naming the paragraph — never hang, never an unlocated
     refusal. DAG programs never re-enter a marker on one stack, so
     their output is unchanged. *)
  let expanding = ref [] in
  let rec sub t =
    match t with
    | TLocated (loc, term) -> TLocated (loc, sub term)
    | (TLet (x, e, rest) as t_old) when marker_target e <> None ->
        let name = Option.get (marker_target e) in
        (match resolve_marker name with
         | Some body ->
             if List.mem name !expanding then
               Error.raise_located
                 (match marker_locs e with
                  | loc :: _ -> Some loc
                  | [] -> !Utils.current_stmt_loc)
                 (Printf.sprintf
                    "PERFORM cycle through paragraph %s: recursive PERFORM \
                     is supported only through the shared call/return path; \
                     this cycle reaches the pasting substitution"
                    name);
             expanding := name :: !expanding;
             let body' = sub body in
             expanding := List.filter (( <> ) name) !expanding;
             let rest' = sub rest in
             (* Lane 41: sequence [rest'] after every completion point
                of the pasted body — plain terminals as before, plus
                loop exits inside accumulator scope (a paragraph ending
                in a loop kept its writes otherwise: the TLet fallback
                below sequences [rest'] outside the loop's scope). *)
             (match append_after_loop_exits ~site:"para-marker" body' rest' with
              | Some t
                when is_ignore_binding x
                     || not (VarSet.mem x (free_vars VarSet.empty rest'))
                     || may_halt body' ->
                  rewrap (marker_locs e) t
              | Some _ ->
                  (* Lane 86 r3 (review r2 F6): [x] is bound here and
                     read in [rest'] (an enclosing TEST AFTER loop exit
                     selecting on a pasted paragraph's arm flag, bound
                     by the custom single-PERFORM lowering) — threading
                     [rest'] into [body'] would unbind it (the
                     force-wrapped copies read it outside the flag's
                     scope). [body'] does not halt, so running [rest']
                     once after is equivalent; halting bodies keep the
                     historical threading below. *)
                  TLet (x, rewrap (marker_locs e) body', rest')
              | None when halt_needs_drop body' ->
                  (* Y1 (lane 41 r5), narrowed lane 41 r8: the pasted
                     body delivers a bare halt as a value — a
                     GOBACK/ACCEPT-ending paragraph (tail), or a loop
                     application whose every exit halts. The rest must
                     not run, and any TLet fallback would still run it
                     (codegen erases [THalt] in value position), so drop
                     [rest']. *)
                  rewrap (marker_locs e) body'
              | None
                when contains_marker body' || not (may_halt body') ->
                  (* DEF-B-01: the paragraph body ends in a term with no
                     terminal VUnit — a PERFORM VARYING/UNTIL loop
                     application (whose terminal is the TApp invocation,
                     transform_perform.ml), a paragraph transitively ending
                     in one, or a THalt — and no halt can execute in it
                     (or markers remain for the validator, or the rest is
                     a unit the caller cannot observe): [append_after_loop_exits]
                     returns [None], which keeps the TLet wrapper instead:
                     the body still runs to completion, then [rest'] runs.
                     (Mutations made inside the body's own statement list
                     do not scope over [rest'] in this fallback — the same
                     shadowing rule as [CpsPatterns.sequence] and the
                     non-terminal statement wrapper in transform.ml.)
                     S3 (lane 40 r3, review N1): re-apply the call-site
                     locations around the pasted body, exactly like the
                     terminal-unit branch above — otherwise the pasted
                     paragraph inherits the enclosing statement's
                     location and published source maps drift while the
                     UPLC is identical. *)
                  (let t =
                     TLet (x, rewrap (marker_locs e) body', rest')
                   in
                   Utils.cbl84_carry_binder ~from:t_old ~to_:t;
                   t)
              | None -> (
                  (* Lane 41 r10, K1/K2 (REVIEW-R3 B7/B8): [body'] may
                     halt (no markers) while [rest'] continues. Join-thread
                     the rest through every completion point the forced
                     splice can find (option (a)); drop a rest that is
                     dead on every path (the body halts on every path, so
                     the recursion/caller rest never runs); anything else
                     refuses loudly (option (b)) instead of erasing the
                     halt. Never wrapped: any TLet with may_halt erases
                     (codegen lowers THalt to its payload). *)
                  match thread_rest_join body' rest' with
                  | Some t ->
                      changed := true;
                      rewrap (marker_locs e) t
                  | None when branch_halts body' ->
                      changed := true;
                      rewrap (marker_locs e) body'
                  | None ->
                      refuse_halt_erase ~site:"marker" ~para:name
                        (marker_locs e)))
         | None ->
             let t = TLet (x, sub e, sub rest) in
             Utils.cbl84_carry_binder ~from:t_old ~to_:t;
             t)
    | (TLet (x, e, rest) as t_old)
      when (not (is_ignore_binding x)) && is_marker_seq e ->
        (* S1 (lane 40 r3, review B1): splice a THRU marker sequence
           exactly like the general ignore-bound splice below, so a
           loop body that is only [PERFORM p THRU q] threads the
           range's writes across iterations. This arm only sees the
           [extend_body_with_recurse] wrapper (a non-ignore binder
           around a marker sequence with no terminal VUnit):
           ignore-bound sequences keep the general arm's behaviour
           byte-identically (no location rewrap there, none here).
           Nested THRU ranges and paragraphs that themselves PERFORM
           a THRU range resolve through the same substitution once
           the outer sequence splices. *)
        let e' = sub e in
        let rest' = sub rest in
        (* Lane 41 merge: sequence [rest'] after every completion point
           of the pasted range via [append_after_loop_exits] — on
           loop-free ranges this coincides with [replace_terminal_unit],
           and where the range contains a loop its exits carry [rest']
           inside accumulator scope so the writes survive. Falls back
           to the S1 behaviour when no completion point exists. *)
        (match append_after_loop_exits e' rest' with
         | Some t ->
             changed := true;
             t
         | None when halt_needs_drop e' ->
             (* Y1 (lane 41 r5), narrowed lane 41 r8: the pasted range
                delivers a bare halt as a value — a THRU range reaching
                a GOBACK/ACCEPT-ending paragraph (tail), or an
                all-halt-exits loop. The rest must not run, and the
                TLet fallback would still run it (codegen erases
                [THalt] in value position), so drop [rest']. This arm
                only sees [extend_body_with_recurse]'s own
                continuation, never caller rest, so anything else
                falls through and the recursion is preserved. *)
             changed := true;
             e'
         | None -> (
             (* Lane 41 r10, K1/K2: same invariant as the marker arm.
                Never wrapped after a term that may halt; bare-call
                continuations that are dead on every path are dropped
                (x02c), otherwise threaded. *)
             if Utils.has_terminal_unit e' then (
               changed := true;
               Utils.replace_terminal_unit e' rest')
             else if contains_marker e' || not (may_halt e') then (
               let t = TLet (x, e', rest') in
               Utils.cbl84_carry_binder ~from:t_old ~to_:t;
               t)
             else
               match thread_rest_join e' rest' with
               | Some t ->
                   changed := true;
                   t
               | None when branch_halts e' ->
                   changed := true;
                   e'
               | None -> refuse_halt_erase ~site:"s1" (marker_locs e)))
    | TVar v ->
        (match perform_marker_name v with
         | Some name ->
             (match resolve_marker name with
              | Some body -> body
              | None -> t)
         | None -> t)
    | TValue _ -> t
    | (TLet (x, e, body) as t_old) ->
        let carry t =
          Utils.cbl84_carry_binder ~from:t_old ~to_:t;
          t
        in
        let e' = sub e in
        let body' = sub body in
        (* Lane 41: as above — sequence [body'] after every completion
           point of [e'], threading nested-loop exits (loop-free terms
           behave exactly as before). *)
        let is_extend_or_ignore =
          is_ignore_binding x
          || (String.length x >= 12 && String.sub x 0 12 = "body_result_")
        in
        if is_extend_or_ignore then
          match append_after_loop_exits ~site:"para-general" e' body' with
          | Some t ->
              changed := true;
              t
          | None when contains_marker e' || not (may_halt e') ->
              carry (TLet (x, e', body'))
          | None -> (
              (* Lane 41 r10, K1/K2 (REVIEW-R3 B7/B8): [e'] may halt
                 (no markers) while [body'] continues. Join-thread,
                 drop when [e'] halts on every path, else refuse.
                 Never wrapped. *)
              match thread_rest_join e' body' with
              | Some t ->
                  changed := true;
                  t
              | None when branch_halts e' ->
                  changed := true;
                  e'
              | None -> refuse_halt_erase ~site:"general" [])
        else (
          match loop_self_of e' with
          | Some _ when tail_applies_var x body' -> carry (TLet (x, e', body'))
          | _ when contains_marker e' || not (may_halt e') ->
              carry (TLet (x, e', body'))
          | _ -> (
              (* Lane 41 r10, K4: a non-ignore, non-loop binding (an
                 [extend_body_with_recurse] wrap whose markers resolved
                 to a halting body, e.g. SEARCH pasted into a MAP loop)
                 may halt while the continuation runs. Same invariant:
                 thread, drop, or refuse — never wrap. Loop bindings
                 (fix spine applied by their bound var) are values whose
                 kernel halts run only on invocation, so they stay. *)
              match thread_rest_join e' body' with
              | Some t ->
                  changed := true;
                  t
              | None when branch_halts e' ->
                  changed := true;
                  e'
              | None -> refuse_halt_erase ~site:"general-nonignore" []))
    | (TLetCont (k, params, cont_body, arg) as t_old) ->
        let t = TLetCont (k, params, sub cont_body, sub arg) in
        Utils.cbl84_carry_binder ~from:t_old ~to_:t;
        t
    | TApp (f, args) -> TApp (sub f, List.map sub args)
    | TContApp (k, args) -> TContApp (k, List.map sub args)
    | TPrimApp (op, args, k) -> TPrimApp (op, List.map sub args, k)
    | TIf (c, th, el) -> TIf (sub c, sub th, sub el)
    | TSelect (rec_, f) -> TSelect (sub rec_, f)
    | THalt x -> THalt (sub x)
    | TConstr (tag, fields) -> TConstr (tag, List.map sub fields)
    | TCase (s, branches) -> TCase (sub s, List.map sub branches)
    | TError _ -> t
  in
  let result = sub term in
  (result, !changed)

(** True iff [stmts] contains an EXIT PERFORM at any depth in this
    loop's body — but NOT inside a nested PERFORM (whose own
    transform handles its own exit flag). Used by
    [transform_perform_*] to decide whether to allocate the
    synthetic exit_flag accumulator and rewrite the until-cond.

    Lane 44 r3 (REVIEW B1): the scan is complete over every
    nested-statement field of the AST except nested [PerformStmt]:
    IF arms, EVALUATE WHEN/OTHER, EVALUATE MATCHING arms/OTHER,
    SEARCH AT END / WHEN arms, and ADD / SUBTRACT / COMPUTE
    ON SIZE ERROR / NOT ON SIZE ERROR arms. The [stmt] match is
    exhaustive over [statement] (no wildcard), so a new AST arm is a
    compile error here, not a silent miss. *)
let rec body_has_exit_perform stmts =
  List.exists stmt_has_exit_perform stmts

and opt_has_exit_perform = function
  | Some stmts -> body_has_exit_perform stmts
  | None -> false

and stmt_has_exit_perform (s : statement node) =
  match s.node with
  | ExitPerformStmt -> true
  | ExitPerformCycleStmt -> false
  | IfStmt { then_stmts; else_stmts; _ } ->
      body_has_exit_perform then_stmts
      || opt_has_exit_perform else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.exists (fun (_, stmts) -> body_has_exit_perform stmts)
        when_clauses
      || opt_has_exit_perform when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.exists
        (fun arm -> body_has_exit_perform arm.arm_stmts)
        arms
      || opt_has_exit_perform when_other
  | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
      body_has_exit_perform at_end
      || List.exists
           (fun (_, stmts) -> body_has_exit_perform stmts)
           when_clauses
  | SearchStmt (SearchAll { at_end; when_clause = (_, stmts); _ }) ->
      body_has_exit_perform at_end || body_has_exit_perform stmts
  | AddStmt { on_size_error; not_on_size_error; _ } ->
      opt_has_exit_perform on_size_error
      || opt_has_exit_perform not_on_size_error
  | SubtractStmt { on_size_error; not_on_size_error; _ } ->
      opt_has_exit_perform on_size_error
      || opt_has_exit_perform not_on_size_error
  | ComputeStmt { on_size_error; not_on_size_error; _ } ->
      opt_has_exit_perform on_size_error
      || opt_has_exit_perform not_on_size_error
  (* A nested inline PERFORM scopes its own EXIT PERFORM: its own
     transform installs (or refuses) its own join. Out-of-line
     paragraph PERFORMs name paragraphs, not bodies: nothing to
     scan. *)
  | PerformStmt _ -> false
  (* No nested statement lists in the remaining arms. *)
  | MoveStmt _ -> false
  | MoveDisclosureStmt _ -> false
  | MoveCorresponding _ -> false
  | InspectStmt _ -> false
  | InspectReplacingStmt _ -> false
  | ValidateStmt _ -> false
  | AssertStmt _ -> false
  | RejectStmt _ -> false
  | RejectTransactionStmt _ -> false
  | GobackStmt _ -> false
  | AcceptStmt -> false
  | DisplayStmt _ -> false
  | StringStmt _ -> false
  | UnstringStmt _ -> false
  | SetStmt _ -> false
  | CallStmt _ -> false
  | ExitCircuitStmt -> false
  | ContinueStmt -> false

(** True iff [stmts] contains an EXIT PERFORM CYCLE at any depth in
    this loop's body — but NOT inside a nested PERFORM (whose own
    transform handles its own continue join). Mirrors the EXIT
    PERFORM scan above (lane 44 r7, G1); likewise exhaustive, so a
    new AST arm is a compile error, not a silent miss. *)


let rec body_has_exit_cycle stmts =
  List.exists stmt_has_exit_cycle stmts

and opt_has_exit_cycle = function
  | Some stmts -> body_has_exit_cycle stmts
  | None -> false

and stmt_has_exit_cycle (s : statement node) =
  match s.node with
  | ExitPerformCycleStmt -> true
  | ExitPerformStmt -> false
  | IfStmt { then_stmts; else_stmts; _ } ->
      body_has_exit_cycle then_stmts
      || opt_has_exit_cycle else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.exists (fun (_, stmts) -> body_has_exit_cycle stmts)
        when_clauses
      || opt_has_exit_cycle when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.exists
        (fun arm -> body_has_exit_cycle arm.arm_stmts)
        arms
      || opt_has_exit_cycle when_other
  | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
      body_has_exit_cycle at_end
      || List.exists
           (fun (_, stmts) -> body_has_exit_cycle stmts)
           when_clauses
  | SearchStmt (SearchAll { at_end; when_clause = (_, stmts); _ }) ->
      body_has_exit_cycle at_end || body_has_exit_cycle stmts
  | AddStmt { on_size_error; not_on_size_error; _ } ->
      opt_has_exit_cycle on_size_error
      || opt_has_exit_cycle not_on_size_error
  | SubtractStmt { on_size_error; not_on_size_error; _ } ->
      opt_has_exit_cycle on_size_error
      || opt_has_exit_cycle not_on_size_error
  | ComputeStmt { on_size_error; not_on_size_error; _ } ->
      opt_has_exit_cycle on_size_error
      || opt_has_exit_cycle not_on_size_error
  (* A nested inline PERFORM scopes its own CYCLE, exactly as for
     EXIT PERFORM above. *)
  | PerformStmt _ -> false
  (* No nested statement lists in the remaining arms. *)
  | MoveStmt _ -> false
  | MoveDisclosureStmt _ -> false
  | MoveCorresponding _ -> false
  | InspectStmt _ -> false
  | InspectReplacingStmt _ -> false
  | ValidateStmt _ -> false
  | AssertStmt _ -> false
  | RejectStmt _ -> false
  | RejectTransactionStmt _ -> false
  | GobackStmt _ -> false
  | AcceptStmt -> false
  | DisplayStmt _ -> false
  | StringStmt _ -> false
  | UnstringStmt _ -> false
  | SetStmt _ -> false
  | CallStmt _ -> false
  | ExitCircuitStmt -> false
  | ContinueStmt -> false

(** Lane 86 r11 (review r9 B3): take-time sinkless-loop excess. The
    take's own sink counts one when it is a [LoopSink]; loops below
    count via [lane86_enclosing_loop_count]. The excess over
    [lane86_loop_depth] is the number of loops above the take's loop
    that pushed no arm sink (PERFORM TIMES): the enclosing splice
    cannot thread the take's flag scope through them, so a TEST
    AFTER consumer above such a loop reads the flag out of scope.
    Stored on each arm record at take time ([arm_gap_up]); the
    until-exit selection compares it against the consumer-side
    excess and refuses located when the path crosses a gap. *)
let lane86_gap_up ctx =
  let sink_all =
    match !(ctx.lane86_arm_sinks) with
    | LoopSink _ :: _ -> 1 + Transform_context.lane86_enclosing_loop_count ctx
    | ParaSink _ :: _ -> Transform_context.lane86_enclosing_loop_count ctx
    | [] -> 0
  in
  !(ctx.lane86_loop_depth) - sink_all

(** Lane 86 r3 (review r2 F6, rest-carrying inner): re-export one arm
    record past this loop's own sink to the enclosing sink (second
    from top). Used when this loop consumes a take for a non-empty
    rest ([lane86_loop_flag_exit] below): the local selection serves
    this loop's rest, but an enclosing TEST AFTER loop's rest needs
    the same split (its exit splices into this loop's completion
    points, under the arm flag bindings, so the bare flag selects in
    scope). No-op with fewer than two sinks (nothing enclosing can
    use it: keep the historical exit byte-identical). *)
let lane86_reexport_enclosing ctx record =
  (* A take nested two loops deep ([arm_nesting >= 2]) carries a real
     split the loop exits cannot propagate (the depth-3 tuple
     repack/unpack chain is not built; its BASE result is a fault, so
     a located refusal is acceptable). Takes with one enclosing loop
     (or none) forward to the enclosing sink as today; agreed splits
     and tokens forward unchanged. The nesting count is stored on the
     record at lowering time: the sink stack also holds paragraph
     sinks, so stack depth alone over-refuses single and doubly
     nested loops. *)
  if record.arm_nesting >= 2
     && record.arm_ovf_end != record.arm_fit_end
     && record.arm_ovf_end <> record.arm_fit_end
  then
    Error.raise_located !Utils.current_stmt_loc
      "error: [CBL-86] cannot lower a SIZE ERROR take nested \
       inside two loops (three-deep propagation of overflow/fit \
       states is not yet implemented)"
  else
    match !(ctx.lane86_arm_sinks) with
    | _ :: (LoopSink cell :: _) ->
        cell := record :: !cell;
        true
    | _ :: (ParaSink (_, cell) :: _) ->
        cell := record :: !cell;
        true
    | _ -> false

(** Lane 86 r2 (review r1 B2): loop cooperation for a single-statement
    loop body that is an ambiguous checked statement. The checked
    lowering binds a fresh arm flag in each arm ([true] on overflow,
    [false] on fit; see [Transform.lane86_flag_wrap]) when the loop
    installs one in [ctx.lane86_loop_flag] before lowering the body.
    The flag is an ordinary shadowed binding: the loop's until-exit,
    spliced into each arm by [extend_body_with_recurse], reads the
    arm's flag to select the post-loop rest lowered for that arm's
    state. Lower the loop's rest statements once per arm state
    ([lower_rest]); when both arms lower identically no selection is
    needed. Returns [Some] exit term or [None] (multi-statement body,
    no stash for this statement, a zero-divisor arm needing a
    three-way selection, or no flag installed: proceed as today). A
    stash taken for another statement is put back. *)
let lane86_loop_flag_exit ctx ~body ~lower_rest =
  match body with
  | [ s ] -> (
      match Transform_context.take_lane86_pending ctx s with
      | None -> None
      | Some p when p.pending_stmt != s ->
          ctx.lane86_pending_checked := Some p;
          None
      | Some p -> (
          match p.pending_ovf_tree with
          | Some _ ->
              (* Lane 86 r3 (review r2 F5): a per-receiver overflow
                 tree needs one rest per pattern; the single boolean
                 flag cannot select them: the standard single rest
                 serves (as today). *)
              None
          | None -> (
              match p.pending_div0 with
              | Some _ ->
                  (* A boolean flag cannot select three rests; the
                     standard single rest serves (as today). *)
                  None
              | None -> (
                  match !(ctx.lane86_loop_flag) with
                  | None -> None
                  | Some flag ->
                      (* Lane 86 r3 (review r2 F6, rest-carrying
                         inner): the local selection serves this
                         loop's rest; re-export the split past this
                         loop's own sink so an enclosing TEST AFTER
                         loop exit can select its rest per arm (see
                         [lane86_reexport_enclosing]). The enclosing
                         selection refines the ends with its own
                         entry. No-op when not nested. *)
                      ignore
                        (lane86_reexport_enclosing ctx
                           Transform_context.
                             {
                               arm_flag = flag;
                               arm_ovf_end = p.pending_ovf;
                               arm_fit_end = p.pending_fit;
                               arm_stmt = s;
                               arm_exports = [];
                               arm_nesting =
                                 lane86_enclosing_loop_count ctx;
                               arm_gap_up = lane86_gap_up ctx;
                             });
                      let ro = lower_rest p.pending_ovf
                      and rf = lower_rest p.pending_fit in
                      if ro = rf then Some ro
                      else Some (TIf (mk_var flag, ro, rf))))))
  | _ -> None

(** Lane 86 r3 (review r2 F6): push a fresh loop-body arm sink and
    save the shared flag/single/sink cells; returns the saved cells
    and the fresh records cell. Each loop lowering pushes one around
    its body lowering (nested loops save and restore), so takes
    firing inside the body record on the innermost sink. *)
let lane86_push_sink ctx =
  let saved =
    ( !(ctx.lane86_loop_flag),
      !(ctx.lane86_loop_single),
      !(ctx.lane86_arm_sinks),
      !(ctx.lane86_arm_complex),
      !(ctx.lane86_outer_esc),
      !(ctx.lane86_take_below),
      !(ctx.lane86_loop_depth) )
  in
  ctx.lane86_arm_complex := false;
  ctx.lane86_take_below := 0;
  ctx.lane86_loop_depth := !(ctx.lane86_loop_depth) + 1;
  let records = ref [] in
  ctx.lane86_arm_sinks := LoopSink records :: !(ctx.lane86_arm_sinks);
  (saved, records)

(** Lane 86 r3 (review r2 F6): pop the loop-body sink pushed by
    [lane86_push_sink], restoring the saved cells; returns the
    popped records (the enclosing sink is the new top, for
    re-export). *)
let lane86_pop_sink ctx (saved, records) =
  let saved_flag, saved_single, saved_sinks, saved_complex, saved_esc,
      saved_below, saved_depth =
    saved
  in
  ctx.lane86_loop_flag := saved_flag;
  ctx.lane86_loop_single := saved_single;
  ctx.lane86_arm_sinks := saved_sinks;
  ctx.lane86_arm_complex := saved_complex;
  ctx.lane86_outer_esc := saved_esc;
  ctx.lane86_take_below := max saved_below !(ctx.lane86_take_below);
  ctx.lane86_loop_depth := saved_depth;
  !records

(** Lane 86 r3 (review r2 F6): keep only records whose checked
    statement is a top-level statement of [body] (physical
    identity). Takes nested in handlers or IF/EVALUATE arms record
    too, but their flags do not dominate the loop exit, so the
    loop only selects on its own top-level records. *)
let lane86_top_records body records =
  List.filter
    (fun r -> List.exists (fun s -> s == r.arm_stmt) body)
    records

(** Lane 86 r3 (review r2 F6): re-export one arm record to the
    enclosing sink (the new top after this loop's pop), for an
    enclosing TEST AFTER loop exit (or paragraph table) to select
    on. Returns false with an empty enclosing stack (nothing can
    use it: keep the default exit). Refusal is by the record's
    stored [arm_nesting] (see [lane86_reexport_enclosing]): a real
    split (physically distinct overflow/fit ends) at two enclosing
    loops is refused with a located diagnostic — the tuple
    repack/unpack chain for depth-3 propagation is not built (its
    BASE result is a fault, so a refusal is acceptable). Agreed
    splits and tokens forward unchanged. *)
let lane86_reexport ctx record =
  (* As in [lane86_reexport_enclosing]: a real split at [arm_nesting
     >= 2] is refused; shallower takes forward to the new top sink
     (the enclosing context: the take's own sink was already popped,
     or — from [lane86_take_stranded_stash] — the take's own sink).
     See the nesting note there: stack depth alone over-refuses. *)
  if record.arm_nesting >= 2
     && record.arm_ovf_end != record.arm_fit_end
     && record.arm_ovf_end <> record.arm_fit_end
  then
    Error.raise_located !Utils.current_stmt_loc
      "error: [CBL-86] cannot lower a SIZE ERROR take nested \
       inside two loops (three-deep propagation of overflow/fit \
       states is not yet implemented)"
  else
    match !(ctx.lane86_arm_sinks) with
    | LoopSink cell :: _ ->
        cell := record :: !cell;
        true
    | ParaSink (_, cell) :: _ ->
        cell := record :: !cell;
        true
    | [] -> false

(** Lane 86 r3 (review r2 F6): build the loop-exit per-arm rest
    selection for one recorded split: lower the post-loop rest
    under each recorded end state ([lower_rest] refines Unknown
    entries with the loop entry exactly like the single-statement
    cooperation) and select by [flag]; a single shared lowering
    serves both arms when they agree. A token carries the same end
    state twice (physical identity): lower once and skip the
    selection entirely — the two lowerings would differ only by
    fresh-binder alpha-renaming, which structural equality cannot
    see, and the flag is dead on this path. *)
let lane86_select_rest flag ovf_end fit_end lower_rest =
  if ovf_end == fit_end then lower_rest ovf_end
  else
    let ro = lower_rest ovf_end and rf = lower_rest fit_end in
    if ro = rf then ro else TIf (mk_var flag, ro, rf)

(** Lane 86 r3 (review r2 F6): refine [Unknown] entries of a recorded
    arm-end (or body-end) state with the pre-loop representation —
    the same rationale as the single-statement cooperation's rest
    refinement: a name the taken arm does not write still holds its
    pre-loop value, so the export pack reads it as the loop found
    it; names the arm writes stay precise. Invalidation prepends
    [Unknown] without deleting history, so the newest non-[Unknown]
    entry for the name in the [entry] snapshot (taken before the
    body lowers, hence free of sibling-arm recordings that pollute
    the ends lists) is its pre-loop reaching fact. Valid unless an
    unrecorded-representation write, such as CALL RETURNING,
    intervened — documented in DEBT. Names with no fact anywhere
    stay [Unknown] (the export still declines on those). Physical
    sharing of the two ends is preserved so the agreed-split fast
    paths keep working. *)
let lane86_refine_ends_with_entry entry ends =
  let rec newest_precise k = function
    | [] -> None
    | (k', r') :: rest ->
        if k' = k then
          if r' <> Transform_context.Lane76_unknown then Some r'
          else newest_precise k rest
        else newest_precise k rest
  in
  List.map
    (fun (k, r) ->
      match r with
      | Transform_context.Lane76_unknown -> (
          match newest_precise k entry with
          | Some r' -> (k, r')
          | _ -> (k, r))
      | _ -> (k, r))
    ends

(** Lane 86 r3: install an arm-end state as the reaching-representation
    table, aliasing every fact under the spelling its reads resolve
    to. End maps are keyed by source spellings, but reads inside a
    loop-carried scope resolve through [lookup_var] to the loop
    parameter spelling and would miss — falling to [Unknown] and its
    optimistic wrap, which faults on Data-holding cells. Recording
    each fact under its resolved spelling too makes the installed
    state answer both. Aliases prepend (newest) and vanish with the
    caller's restore. *)
let lane86_install_ends_aliased ctx st =
  let saved = !(ctx.lane76_value_repr) in
  ctx.lane76_value_repr := st;
  List.iter
    (fun (k, r) ->
      let rk = lookup_var ctx k in
      if rk <> k then lane76_record_repr ctx rk r)
    st;
  saved

let lane86_refine_record_with_entry entry r =
  if r.Transform_context.arm_ovf_end == r.Transform_context.arm_fit_end
  then
    let e =
      lane86_refine_ends_with_entry entry
        r.Transform_context.arm_ovf_end
    in
    { r with
      Transform_context.arm_ovf_end = e;
      Transform_context.arm_fit_end = e;
    }
  else
    { r with
      Transform_context.arm_ovf_end =
        lane86_refine_ends_with_entry entry
          r.Transform_context.arm_ovf_end;
      Transform_context.arm_fit_end =
        lane86_refine_ends_with_entry entry
          r.Transform_context.arm_fit_end;
    }

(** Lane 86 r3 (review r2 F6): take a stranded singleton-body stash
    before the sink pop restores the flag cell. A single-statement
    loop body with an empty tail stands the statement-level take down
    ([transform.ml] sequencing) so the stash survives for the loop;
    but a loop with an empty rest never takes it via
    [lane86_loop_flag_exit], and the pop below restores the flag the
    body minted — stranding the stash flagless (an enclosing
    [lane86_loop_flag_exit] then drops it as a statement mismatch and
    the nested exit severs the arm values). With a capturing
    enclosing loop, record the take on this loop's sink now (arm ends
    refined with the pre-loop entry, like the rest cooperation) so
    the nested exit below exports it; the flag is consumed exactly
    like the statement-level take. Trees, divisors, multi-statement
    bodies, exits/cycles and uncaptured loops keep history. *)
let lane86_take_stranded_stash ctx ~body ~entry ~has_rest ~captured
    ~has_transfer =
  match body with
  | [ s ] when (not has_rest) && captured && not has_transfer -> (
      match Transform_context.take_lane86_pending ctx s with
      | Some p
        when p.Transform_context.pending_ovf_tree = None
             && p.Transform_context.pending_div0 = None -> (
          match !(ctx.lane86_loop_flag) with
          | Some flag ->
              let r =
                Transform_context.
                  {
                    arm_flag = flag;
                    arm_ovf_end =
                      lane86_refine_ends_with_entry entry
                        p.pending_ovf;
                    arm_fit_end =
                      lane86_refine_ends_with_entry entry
                        p.pending_fit;
                    arm_stmt = s;
                    arm_exports = [];
                    arm_nesting =
                      lane86_enclosing_loop_count ctx;
                    arm_gap_up = lane86_gap_up ctx;
                  }
              in
              ctx.lane86_loop_flag := None;
              ignore (lane86_reexport ctx r)
          | None ->
              ctx.lane86_pending_checked := Some p)
      | Some p -> ctx.lane86_pending_checked := Some p
      | None -> ())
  | _ -> ()

(** Lane 86 r3 (nested value export): pack one accumulator shadow to
    a Data variable per its recorded representation tag. [Unknown]
    is impossible (the export declines on it); the assertion is a
    backstop, never a program. *)
let lane86_pack_atom tag v d body =
  match tag with
  | Lane76_int -> bind_primop PIData [ mk_var v ] d body
  | Lane76_bytes -> bind_primop PBData [ mk_var v ] d body
  | Lane76_data -> TLet (d, mk_var v, body)
  | Lane76_unknown -> assert false

(** Lane 86 r3 (nested value export): build the export tuple
    [ConstrData 0 fields] for one nested-loop exit. [flag_lit] is
    [Some 1]/[Some 0] for a take-recorded exit (packs an [IData] flag
    head) and [None] for a takeless export. [tagged] pairs each
    exported accumulator, in tuple order, with its representation tag
    for this arm. Returns [None] when any tag is [Unknown] (the
    export declines; the caller keeps the historical exit). *)
let lane86_pack_arm flag_lit tagged =
  if List.exists (fun (_, t) -> t = Lane76_unknown) tagged then None
  else
    let rec pack ds k =
      match ds with
      | [] -> k []
      | (v, t) :: rest -> (
          match t with
          | Lane76_unknown -> assert false
          | _ ->
              let d = fresh_var "exd" in
              lane86_pack_atom t v d
                (pack rest (fun xs -> k (d :: xs))))
    in
    let tupled dvars =
      let nil_v = fresh_var "exnil" in
      let rec cons vs tailv k =
        match vs with
        | [] -> k tailv
        | d :: rest ->
            let c = fresh_var "exc" in
            bind_primop PMkCons [ mk_var d; mk_var tailv ] c
              (cons rest c k)
      in
      (* Consing head-first into an accumulating tail reverses the
         field order, so reverse first: the tuple must read
         [flag, shadow_1, ..., shadow_n] head-first to agree with
         the [lane86_consume_export] walk. *)
      bind_primop PMkNilData [ mk_value VUnit ] nil_v
        (cons (List.rev dvars) nil_v (fun lst ->
             let tup = fresh_var "expt" in
             bind_primop PConstrData [ mk_value (VInt 0); mk_var lst ]
               tup (mk_var tup)))
    in
    match flag_lit with
    | None -> Some (pack tagged tupled)
    | Some b ->
        let fd = fresh_var "exf" in
        Some
          (bind_primop PIData [ mk_value (VInt b) ] fd
             (pack tagged (fun dvars -> tupled (fd :: dvars))))

(** Lane 86 r3 (nested value export): decode one tuple field to a
    shadow rebind. [Unknown] keeps the optimistic wrap. *)
let lane86_decode_atom tag f v body =
  match tag with
  | Lane76_int -> bind_primop PUnIData [ mk_var f ] v body
  | Lane76_bytes -> bind_primop PUnBData [ mk_var f ] v body
  | Lane76_data | Lane76_unknown -> TLet (v, mk_var f, body)

(** Lane 86 r3 (nested value export): unpack an export tuple [esc],
    rebind the exported shadows, and lower the rest per arm.
    [flag] is [true] for a take export (the tuple head is the flag)
    and [false] for a takeless export (single end state, no
    selection). [exports] names the shadows in tuple order (after
    the flag). [lower_rest_in] lowers the rest under an end map. *)
let lane86_consume_export esc flag exports ovf_end fit_end lower_rest_in =
  let tag_of ends name =
    match List.assoc_opt (String.uppercase_ascii name) ends with
    | Some t -> t
    | None -> Lane76_unknown
  in
  let p = fresh_var "exp" in
  let fld = fresh_var "exl" in
  let total = List.length exports + (if flag then 1 else 0) in
  let rec walk lstv i n acc body =
    if i = n then body (List.rev acc)
    else
      let f = fresh_var "exf" in
      let t = fresh_var "ext" in
      bind_primop PHeadList [ mk_var lstv ] f
        (bind_primop PTailList [ mk_var lstv ] t
           (walk t (i + 1) n (f :: acc) body))
  in
  bind_primop PUnConstrData [ mk_var esc ] p
    (bind_primop PSndPair [ mk_var p ] fld
       (walk fld 0 total [] (fun raws ->
            match flag, raws with
            | true, fflag :: fshadows ->
                let fi = fresh_var "exi" in
                let fb = fresh_var "exb" in
                bind_primop PUnIData [ mk_var fflag ] fi
                  (bind_primop PEq [ mk_var fi; mk_value (VInt 1) ] fb
                     (let rebind ends rest =
                        List.fold_right2
                          (fun name fvar acc ->
                            lane86_decode_atom (tag_of ends name) fvar
                              name acc)
                          exports fshadows rest
                      in
                      if ovf_end == fit_end then
                        rebind ovf_end (lower_rest_in ovf_end)
                      else
                        let ro =
                          rebind ovf_end (lower_rest_in ovf_end)
                        and rf =
                          rebind fit_end (lower_rest_in fit_end)
                        in
                        if ro = rf then ro else TIf (mk_var fb, ro, rf)))
            | false, fshadows ->
                let single =
                  if ovf_end == fit_end then ovf_end else ovf_end
                in
                List.fold_right2
                  (fun name fvar acc ->
                    lane86_decode_atom (tag_of single name) fvar name
                      acc)
                  exports fshadows (lower_rest_in single)
            | _ -> assert false)))

(** Lane 86 r3 (nested value export): attempt the take-record export
    for a nested TEST AFTER exit with an empty rest. The tuple packs
    the flag plus this loop's accumulator shadows per the take's
    precise arm ends; the enclosing selection unpacks and rebinds
    them (inner bindings are out of scope outside, so a bare flag
    loses the fit write). Returns [None] when there is nothing to
    export or a tag is [Unknown]. *)
let lane86_take_export_tuple flag accumulators r =
  if accumulators = [] then None
  else
    let tags ends =
      List.map
        (fun n ->
          ( n,
            match List.assoc_opt (String.uppercase_ascii n) ends with
            | Some t -> t
            | None -> Lane76_unknown ))
        accumulators
    in
    match
      lane86_pack_arm (Some 1) (tags r.arm_ovf_end),
      lane86_pack_arm (Some 0) (tags r.arm_fit_end)
    with
    | Some po, Some pf -> Some (TIf (mk_var flag, po, pf))
    | _ -> None

(** Lane 86 r3 (nested value export): pack the given accumulator
    shadows per the given end states' tags, without a flag head.
    Returns [None] when any tag is [Unknown]. Shared by the
    repack-forward path below. *)
let lane86_pack_shadows accums ends =
  let tags =
    List.map
      (fun n ->
        ( n,
          match List.assoc_opt (String.uppercase_ascii n) ends with
          | Some t -> t
          | None -> Lane76_unknown ))
      accums
  in
  lane86_pack_arm None tags

(** Lane 86 r3 (nested value export): takeless export for a nested
    TEST AFTER exit with an empty rest. Re-exports the precise
    body-end state as a single end (no arms, no flag) with this
    loop's accumulator shadows; the enclosing selection lowers once
    and rebinds. Returns [None] when there is nothing to export or a
    tag is [Unknown]. *)
let lane86_body_end_export body_end accumulators stmt =
  if accumulators = [] then None
  else
    let tagged =
      List.map
        (fun n ->
          ( n,
            match List.assoc_opt (String.uppercase_ascii n) body_end with
            | Some t -> t
            | None -> Lane76_unknown ))
        accumulators
    in
    match lane86_pack_arm None tagged with
    | None -> None
    | Some tup ->
        Some
          ( {
              arm_flag = "";
              arm_ovf_end = body_end;
              arm_fit_end = body_end;
              arm_stmt = stmt;
              arm_exports = accumulators;
              (* Single-end records never refuse (the split guard
                 needs physically distinct ends), so the nesting
                 count is moot; 0 keeps them always forwarding. *)
              arm_nesting = 0;
              (* No flag read either: takeless exports rebind through
                 the pack, so the gap is moot too. *)
              arm_gap_up = 0;
            },
            tup )

(* Lane 86 r8 (review r6 B1/B2): lower a takeless nested exit.
   The re-pended divisor take skipped the strand record, so the
   plain body-end pack below would read [body_end] — one
   post-restore snapshot, stale for handler writes the restores
   rolled back — while the take's own arm ends prove an arm holds
   another representation ([mkCons] element mismatch at run
   time). When the zero and overflow ends agree precisely on every
   exported shadow, serve the zero arm with the overflow pack: the
   boolean take-export pack below is then sound on all three arms
   (the zero arm binds the flag through the wrapped divisor
   check), and no refusal is needed. Otherwise — or for a
   per-receiver tree, whose patterns the boolean flag cannot
   select — refuse located: one body-end pack cannot serve arms
   holding different representations (per-arm divisor exits are
   not yet implemented). An [Unknown] on either side declines the
   pack and the enclosing splice carries the values, as before;
   non-divisor takes always record when they disagree, so without
   a pending divisor/tree take this lowers exactly as before. *)
let lane86_takeless_nested_exit ctx body_end shadows stmt body_flag =
  let tag_of endmap shadow =
    match List.assoc_opt (String.uppercase_ascii shadow) endmap
    with
    | Some (Lane76_data as t)
    | Some (Lane76_int as t)
    | Some (Lane76_bytes as t) ->
        Some t
    | _ -> None
  in
  (* Lane 86 r8 (review r6 B2/N1): resolve an arm-end tag through the
     entry-refined body end. A name the arm does not write keeps its
     pre-loop value, so a tag missing (or [Unknown]) in the arm end
     is the body-end tag — the representation the arm actually holds
     for that name. This is the same rationale as
     [lane86_refine_ends_with_entry]; without it, untouched names
     (e.g. a receiver the ON body never stores) disagree spuriously
     and provably-narrow shapes refuse although BASE is correct. *)
  let res_tag ends shadow =
    match tag_of ends shadow with
    | Some t -> Some t
    | None -> tag_of body_end shadow
  in
  (* Resolve every shadow of [ends], preserving physical identity
     when nothing changes (the agreed-split fast paths below rely on
     it, and byte-identical output for agreeing programs depends on
     sharing the original maps). *)
  let res_ends ends =
    let pairs =
      List.filter_map
        (fun s ->
          match res_tag ends s with
          | Some t -> Some (String.uppercase_ascii s, t)
          | None -> None)
        shadows
    in
    if
      List.for_all
        (fun (k, t) ->
          match List.assoc_opt k ends with
          | Some t' -> t' = t
          | None -> false)
        pairs
    then ends
    else pairs @ ends
  in
  let fallback () =
    let mistagged shadow =
      match res_tag body_end shadow with
      | None -> false
      | Some packed ->
          let ends =
            match !(ctx.lane86_pending_checked) with
            | None -> []
            | Some p ->
                let ovf_fit = [ p.pending_ovf; p.pending_fit ] in
                let div0 =
                  match p.pending_div0 with
                  | None -> []
                  | Some d -> [ d ]
                in
                let tree =
                  match p.pending_ovf_tree with
                  | None -> []
                  | Some t -> List.map snd t.tree_leaf_ends
                in
                div0 @ ovf_fit @ tree
          in
          List.exists
            (fun e ->
              match res_tag e shadow with
              | Some t -> t <> packed
              | None -> false)
            ends
    in
    if List.exists mistagged shadows then
      Error.raise_located !Utils.current_stmt_loc
        "error: [CBL-86] cannot lower a nested TEST AFTER loop \
         exit whose live arms hold different representations of \
         one accumulator (Data or bytestring versus native): no \
         single pack serves every live arm"
    else lane86_body_end_export body_end shadows stmt
  in
  match !(ctx.lane86_pending_checked), body_flag with
  | Some p, Some flag -> (
      match p.pending_div0, p.pending_ovf_tree with
      | Some zero_end, None -> (
              (* The zero arm binds the flag true (like the overflow
                 arm), so the overflow pack serves the zero path
                 exactly when the resolved zero and overflow ends
                 agree; the fit pack serves the (flag-false) fit path.
                 Resolution through the body end is what makes
                 untouched names agree. *)
              let agree shadow =
                match
                  res_tag zero_end shadow, res_tag p.pending_ovf shadow
                with
                | Some z, Some o -> z = o
                | _ -> false
              in
              if not (List.for_all agree shadows) then fallback ()
              else
                let r =
                  {
                    arm_flag = flag;
                    arm_ovf_end = res_ends p.pending_ovf;
                    arm_fit_end = res_ends p.pending_fit;
                    arm_stmt = stmt;
                    arm_exports = [];
                    arm_nesting = 0;
                    (* Propagates only tuple-packed (see below); the
                       gap is live-equal to take time here, so a bare
                       escape would still refuse correctly. *)
                    arm_gap_up = lane86_gap_up ctx;
                  }
                in
                (match lane86_take_export_tuple flag shadows r with
                | Some tup -> Some ({ r with arm_exports = shadows }, tup)
                | None -> fallback ()))
      | _ -> fallback ())
  | _ -> fallback ()

(** Lane 86 r3 (review r2 F6): push a fresh paragraph arm sink
    and save the shared flag/single/sink cells; returns the saved
    cells and the fresh records cell. Each paragraph lowering
    pushes one, so takes firing inside record on it. *)
let lane86_para_sink_push ctx name =
  let saved =
    ( !(ctx.lane86_loop_flag),
      !(ctx.lane86_loop_single),
      !(ctx.lane86_arm_sinks),
      !(ctx.lane86_arm_complex),
      !(ctx.lane86_outer_esc) )
  in
  ctx.lane86_arm_complex := false;
  (* A paragraph boundary does not capture: nested exits inside keep
     the historical shape (their tuple would have no consumer). *)
  ctx.lane86_outer_esc := None;
  let records = ref [] in
  ctx.lane86_arm_sinks :=
    ParaSink (name, records) :: !(ctx.lane86_arm_sinks);
  (saved, records)

(** Lane 86 r3 (review r2 F6): pop the paragraph sink pushed by
    [lane86_para_sink_push], restoring the saved cells. Exactly one
    record whose statement is the paragraph's own top level is
    saved to the paragraph table (keyed by [name]); anything else
    is dropped. Re-exported nested-loop records carry a deep
    statement, so they never pollute the table. *)
let lane86_para_sink_pop ctx name stmts (saved, records) =
  let saved_flag, saved_single, saved_sinks, saved_complex, saved_esc =
    saved
  in
  let complex_here = !(ctx.lane86_arm_complex) in
  ctx.lane86_loop_flag := saved_flag;
  ctx.lane86_loop_single := saved_single;
  ctx.lane86_arm_sinks := saved_sinks;
  ctx.lane86_arm_complex := saved_complex;
  ctx.lane86_outer_esc := saved_esc;
  match lane86_top_records stmts !records with
  | [ r ] when not complex_here ->
      ctx.lane86_para_arms :=
        (name, r) :: List.remove_assoc name !(ctx.lane86_para_arms)
  | _ -> ()

(** Lane 86 r3 (nested value export): whether a loop body needs the
    custom exit-capture lowering. The capture (and its export tuple)
    only serves checked arithmetic carrying an ON/NOT SIZE ERROR
    clause: takeless nests keep the historical generic lowering,
    which is byte- and value-identical for no-clause programs (the
    wrap alone severs the nested value flow). Transitive through
    inline loops and handler/branch arms; paragraph PERFORMs are
    opaque (their takes record in their own sink). *)
let rec lane86_body_has_checked_clause_stmt (s : statement node) =
  match s.node with
  | AddStmt { on_size_error; not_on_size_error; _ }
  | SubtractStmt { on_size_error; not_on_size_error; _ }
  | ComputeStmt { on_size_error; not_on_size_error; _ } ->
      on_size_error <> None || not_on_size_error <> None
  | PerformStmt (PerformTestAfter inner) -> (
      match inner with
      | PerformVarying { body; _ } | PerformUntil { body; _ }
      | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
          lane86_body_has_checked_clause_list body
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> false)
  | PerformStmt
      (PerformUntil { body; _ } | PerformVarying { body; _ }
      | PerformVaryingMap { body; _ } | PerformTimes { body; _ }) ->
      lane86_body_has_checked_clause_list body
  | PerformStmt (PerformParagraph _ | PerformThru _) -> false
  | IfStmt { then_stmts; else_stmts; _ } ->
      lane86_body_has_checked_clause_list then_stmts
      || (match else_stmts with
         | None -> false
         | Some b -> lane86_body_has_checked_clause_list b)
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.exists
        (fun (_, stmts) -> lane86_body_has_checked_clause_list stmts)
        when_clauses
      || (match when_other with
         | None -> false
         | Some b -> lane86_body_has_checked_clause_list b)
  | _ -> false

and lane86_body_has_checked_clause_list stmts =
  List.exists lane86_body_has_checked_clause_stmt stmts

(** Lane 86 r3 (review r2 F6): syntactic shape of a loop body that
    needs a custom flag-escaping lowering instead of the generic
    statement list: a single inline TEST AFTER loop (its flag must
    be bound at the outer exit, so the outer binds the inner
    loop's flag-valued result) or a single paragraph PERFORM (the
    pasted paragraph's flag value is bound the same way; the
    paragraph table decides at selection time). Guards (no
    EXIT/CYCLE transfers, which absorb the rest) mirror the
    single-statement cooperation. *)
type lane86_custom_body =
  | CustomLoop
  | CustomPerform of string

let lane86_custom_body_shape body =
  match body with
  | [ s ]
    when not (body_has_exit_perform body)
         && not (body_has_exit_cycle body) -> (
      match s.node with
      | PerformStmt (PerformTestAfter _) ->
          (* A takeless nest keeps the generic lowering (value- and
             byte-identical for no-clause programs): the capture
             boundary alone would sever the nested value flow. *)
          if lane86_body_has_checked_clause_list body then Some CustomLoop
          else None
      | PerformStmt (PerformParagraph para) -> Some (CustomPerform para)
      | _ -> None)
  | _ -> None

(** Parent WS / LINKAGE name of an 88-level condition, same map as
    [Transform.transform_set_stmt]. [SET IS-OK TO TRUE] writes the
    parent flag, not the condition identifier. *)


let parent_of_condition condition_values id =
  let rec find = function
    | [] -> id
    | (var_name, conditions) :: rest ->
        if List.mem_assoc id conditions then var_name else find rest
  in
  find condition_values

(** Collect variables mutated in a statement list (AST level).
    Walks the body and returns unique variable names that are targets
    of ADD TO, SUBTRACT FROM, MOVE TO, COMPUTE, or SET (including
    SET <88> TO TRUE, which mutates the 88 parent). Writes made by
    paragraphs the body PERFORMs (PERFORM p, PERFORM p THRU q,
    nested) are collected transitively through [ctx]'s paragraph
    snapshot, by storage binding like every direct write form, so a
    loop threads exactly what its body writes. Without [ctx] the
    historical direct-only collection applies.

    Lane 44 r6 (review R3 B1/B2/B3): the program-wide bound-names
    pre-pass (transform.ml) reuses this walk to exempt every name
    the lowering binds as a flow-local from the undeclared-comparison
    refusal. Three exemption-only flags widen the collection to names
    the lowering binds but loop accumulators must NOT thread
    (loop-accumulator semantics: every lowering call site keeps the
    defaults, except Lane 86 r3 (review r2 F3), where every
    loop-accumulator collection passes [include_handler_bodies:true]
    so handler-body writes are loop-carried values):
    - [include_handler_bodies]: recurse into ADD/SUBTRACT/COMPUTE
      ON SIZE ERROR and NOT ON SIZE ERROR bodies (lane 86: both
      handlers lower and bind — the size branch sequences each after
      its own fit check, so either arm's writes must scope);
    - [include_arm_binders]: EVALUATE MATCHING arm binds (the arm
      [TLet] binds the raw name);
    - [include_search_indices]: every name the SEARCH lowering steps
      ([Transform_expr.search_stepped_indices], the same function the
      lowering uses: explicit VARYING, first INDEXED BY index and the
      implicit TABLE_IDX alias), wherever [ctx] is present so the
      table's entries are known; without [ctx] the historical
      spelling (VARYING or TABLE_IDX / TABLE_IDX) is kept, which is
      what the non-representation feeds (threading, refusal
      exemption) already consume;
    - [include_string_aux]: STRING WITH POINTER and UNSTRING
      WITH POINTER / TALLYING IN auxiliaries (the lowering rebinds
      them alongside the target, lane 76 records their native
      representations, so a performed paragraph observably writes
      them). Exemption-only like the three above: loop accumulators
      keep the defaults, so a name written solely by an auxiliary
      stays a free variable on MAIN too (BE-CPS-WF).
    - [include_redefines_bases]: the REDEFINES base of every
      collected alias spelling (the lowering splices alias writes
      into the base field, so the base is what the body binds).
      Representation-only: threading keeps the historical spelling,
      so loop accumulators and BASE semantics are unchanged.
    - [include_nested_loop_bodies]: descend into nested inline
      PERFORM bodies (default true: threading, the refusal
      exemption, paragraph invalidation and the loop-exit R set
      keep the recursive set). Lane 76 r11 (review r10 B1): the R
      set must descend — the lowering splices the outer
      continuation into nested loop exits, so a nested fix term is
      NOT a scope barrier for the outer exit.
    STRING/UNSTRING auxiliaries (WITH POINTER, TALLYING IN) are
    deliberately NOT collected: the lowering reads the current
    pointer/tally BEFORE rebinding it (transform_string_stmt's
    [p_term], finish_unstring's [tally_old]), so a name written
    solely by STRING/UNSTRING is a free variable on MAIN too
    (BE-CPS-WF, e.g. r3g string-pointer/unstring-tally) — exempting
    it would trade the located refusal for that same crash. A
    pre-initialized auxiliary (MOVE first) is already covered by the
    MOVE rule, the only MAIN-compilable shape.
    The [collect] match below is exhaustive over the statement type
    (lane-44 r3 A1 precedent): a new AST arm is a compile error, not
    a silent exemption miss. *)
(* Lane 40 (controller decision 2026-10-31: correctness over D1):
   the P1 CORR-leaf expansion below and the P2 paragraph expansion
   in [collect_named] apply to every program. A UPLC change in a
   program with unique names is allowed when it repairs a wrong
   value shown at value level: a singly-declared name written by a
   loop-called paragraph kept BASE3's cross-iteration staleness
   (silent 0 instead of the written value). *)
let collect_body_mutations ?(condition_values = []) ?set_parent ?ctx
    ?(include_map_binders = false) ?(include_handler_bodies = false)
    ?(include_arm_binders = false) ?(include_search_indices = false)
    ?(include_string_aux = false) ?(include_redefines_bases = false)
    ?(include_nested_loop_bodies = true)
    stmts =
  (* G3.3: loop accumulators thread the SET write's storage binding
     (via [Transform_expr.set_condition_write_name]), not the bare
     88-parent name — otherwise a SET on a multiply-declared parent
     inside PERFORM is lost. Paragraph/transitive callers keep the
     historical bare-parent threading. *)
  let set_parent =
    match set_parent with
    | Some f -> f
    | None -> parent_of_condition condition_values
  in
  let dest_var = function
    | OpIdentifier id -> Some id
    | _ -> None
  in
  (* Lane 44 r3 (A4/P2): an OCCURS element write rebinds the whole
     table ([ListUpdate] binds the base name to the updated list),
     so the write set carries the base table name. Only
     [OpArrayAccess] is collected: qualified array destinations
     refuse at lowering, and unsubscripted table writes keep their
     historical scalar collection. *)
  let array_base = function
    | OpArrayAccess (arr, _) -> Some arr
    | _ -> None
  in
  (* P2 (lane 40): paragraph statement snapshot and declaration-order
     names for THRU expansion; empty without [ctx]. The expansion
     applies whenever [ctx] is present (controller decision
     2026-10-31: correctness over D1). *)
  let expand_paragraphs = Option.is_some ctx in
  let para_stmts =
    match ctx with
    | None -> []
    | Some c -> c.Transform_context.paragraph_stmts
  in
  let para_names =
    match ctx with
    | None -> []
    | Some c -> c.Transform_context.paragraph_names
  in
  (* Cycle guard: paragraphs may PERFORM each other (the substitution
     fixed point rejects true cycles); collection must terminate. *)
  let visited = Hashtbl.create 16 in
  let rec collect acc (stmt : statement node) =
    match stmt.node with
    | AddStmt { dest; on_size_error; not_on_size_error; _ } -> (
        let acc =
          match dest_var dest with
          | Some v -> v :: acc
          | None -> (
              match array_base dest with
              | Some a -> a :: acc
              | None -> acc)
        in
        (* Lane 44 r6 (B1): the NOT ON SIZE ERROR handler is sequenced
           inline (wrap_size_error_handlers), so a MOVE (or any nested
           write) inside it binds exactly like a top-level write.
           Lane 86: the ON SIZE ERROR handler lowers too (the size
           branch runs it on overflow), so its writes bind and are
           collected as well. Exemption-only: accumulators keep the
           historical direct-dest threading. *)
        if include_handler_bodies then
          let acc =
            match on_size_error with
            | Some stmts -> List.fold_left collect acc stmts
            | None -> acc
          in
          (match not_on_size_error with
          | Some stmts -> List.fold_left collect acc stmts
          | None -> acc)
        else acc)
    | SubtractStmt { dest; on_size_error; not_on_size_error; _ } -> (
        let acc =
          match dest_var dest with
          | Some v -> v :: acc
          | None -> (
              match array_base dest with
              | Some a -> a :: acc
              | None -> acc)
        in
        (* Lane 44 r6 (B1): as for AddStmt above (both handlers bind
           since lane 86). *)
        if include_handler_bodies then
          let acc =
            match on_size_error with
            | Some stmts -> List.fold_left collect acc stmts
            | None -> acc
          in
          (match not_on_size_error with
          | Some stmts -> List.fold_left collect acc stmts
          | None -> acc)
        else acc)
    | ComputeStmt { dest; extra_dests; on_size_error; not_on_size_error; _ } ->
        let acc = dest :: extra_dests @ acc in
        (* Lane 44 r6 (B1): as for AddStmt above (both handlers bind
           since lane 86). *)
        if include_handler_bodies then
          let acc =
            match on_size_error with
            | Some stmts -> List.fold_left collect acc stmts
            | None -> acc
          in
          (match not_on_size_error with
          | Some stmts -> List.fold_left collect acc stmts
          | None -> acc)
        else acc
    | MoveStmt (src, dest) -> (
        match dest_var dest with
        | None -> (
            (* Lane 44 r3 (A4/P2): an OCCURS element destination
               rebinds the base table (see [array_base]). *)
            match array_base dest with
            | Some a -> a :: acc
            | None -> acc)
        | Some v -> (
            (* Lane 41 L3: a group-to-group MOVE with a byte-copy shape
               writes every receiving leaf (through
               [group_move_dest_bindings], mirroring the lowering) in
               addition to the destination group name. Without [ctx]
               (or a non-byte-copy shape) keep the historical group
               name, preserving diagnostic precedence. *)
            match ctx with
            | None -> v :: acc
            | Some c -> (
                let leaf_writes =
                  match src.node with
                  | OpIdentifier src_id -> (
                      match
                        Transform_expr.group_move_decide c src_id v
                      with
                      | Transform_expr.GmBytes shape ->
                          List.concat_map
                            (Transform_expr.group_move_dest_bindings c
                               shape.Transform_expr.gms_dst_top)
                            shape.Transform_expr.gms_dst
                      | _ -> [])
                  | _ -> []
                in
                v :: leaf_writes @ acc)))
    | IfStmt { then_stmts; else_stmts; _ } ->
        let acc = List.fold_left collect acc then_stmts in
        (match else_stmts with
         | Some stmts -> List.fold_left collect acc stmts
         | None -> acc)
    | PerformStmt (PerformVarying { varying; body; _ }) ->
        (* Lane 76 r11 (review r10 B1): the no-descent R-set reading
           is withdrawn — when descent is on, the nested loop's
           counter and body writes are collected like any other
           writes, because the lowering may splice the outer
           continuation into the nested exits. *)
        if not include_nested_loop_bodies then acc else (
        (* Lane 44 r3 (A4/P1): the inner loop's counter is written by
           the loop machinery, not by body statements — thread it so
           the counter's final value survives the inner loop
           (COBOL: the counter keeps its last value). A same-named
           outer counter still excludes it below (case-insensitive).
           MAP key/value binders are iteration rebinds, not
           counters: unchanged.
           Lane 44 r5 (F1): an UNDECLARED (implicit) counter keeps
           main's loop-local binding — the inner loop's own fix
           parameter initialised from FROM, in no outer accumulator
           set (post-loop reads are unbound on main too). Threading
           it would hand the outer fix an accumulator initialiser for
           an unbound name ([BE-CPS-WF] free binder), so only a
           declared data item is threaded. Without a resolution
           context (function-body paragraph analysis) keep the r3
           threading.
           Lane 44 r7 (N4/P5, KNOWN LIMIT): this threading reaches
           the outer fix only when the inner loop carries
           accumulator state — a write-free, exit-free inline inner
           loop lowers to a unit-valued let, so the inner counter
           never flows out and the enclosing body's writes are
           dropped with it (reg_CBL44 n4_writefree pins HEAD == MAIN
           == 4 where COBOL gives 44). Pre-existing lane-41-class
           gap, not a regression: threading the counter out of
           unit-valued loops (or splicing the rest as the VARYING
           outer does) is future work. *)
        let inner_acc =
          match ctx with
          | None -> [ varying ]
          | Some c -> (
              match Transform_expr.find_data_desc c varying with
              | None -> []
              | Some _ -> [ varying ])
        in
        List.fold_left collect (inner_acc @ acc) body)
    | PerformStmt (PerformTimes { body; _ }) ->
        (* Lane 44 r7 (G1): the TIMES counter is internal (fresh);
           only the body writes thread. The count operand is a read. *)
        if not include_nested_loop_bodies then acc
        else List.fold_left collect acc body
    | PerformStmt (PerformTestAfter inner) ->
        if not include_nested_loop_bodies then acc else (
        (* Lane 44 r7 (G1): the wrapper is transparent to the write
           set — the wrapped loop's own rule applies. *)
        match inner with
        | PerformVarying { varying; body; _ } ->
            let inner_acc =
              match ctx with
              | None -> [ varying ]
              | Some c -> (
                  match Transform_expr.find_data_desc c varying with
                  | None -> []
                  | Some _ -> [ varying ])
            in
            List.fold_left collect (inner_acc @ acc) body
        | PerformUntil { body; _ } | PerformVaryingMap { body; _ }
        | PerformTimes { body; _ } ->
            List.fold_left collect acc body
        | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> acc)
    | PerformStmt (PerformUntil { body; _ }) ->
        if not include_nested_loop_bodies then acc
        else List.fold_left collect acc body
    | PerformStmt (PerformVaryingMap { key_var; value_var; body; _ }) ->
        (* Lane 44 r5 (F2/Z2b): MAP key/value binders are iteration
           rebinds, not counters — never threaded as accumulators
           (default [false] keeps every lowering call site unchanged).
           For the program-wide bound-names use ([include_map_binders])
           they count as bound, so the undeclared-comparison refusal
           exempts them exactly as main/HEAD3 compile them (a MAP
           binder read inside a performed paragraph). *)
        if not include_nested_loop_bodies then acc
        else
          let acc =
            if include_map_binders then value_var :: key_var :: acc
            else acc
          in
          List.fold_left collect acc body
    | PerformStmt (PerformParagraph name) ->
        if expand_paragraphs then collect_named acc name else acc
    | PerformStmt (PerformThru { from_para; to_para }) ->
        if expand_paragraphs then
          List.fold_left collect_named acc
            (thru_range_names para_names from_para to_para)
        else acc
    | EvaluateStmt { when_clauses; when_other; _ } ->
        let acc =
          List.fold_left
            (fun acc (_, stmts) -> List.fold_left collect acc stmts)
            acc when_clauses
        in
        (match when_other with
         | Some stmts -> List.fold_left collect acc stmts
         | None -> acc)
    | EvaluateMatchingStmt { arms; when_other; _ } ->
        (* Lane 44 r6 (B2): the arm binds ([TLet] per arm in
           transform_evaluate_matching) bind the raw names even where
           the paragraph using them is defined. Exemption-only:
           binds are iteration rebinds, never accumulators. *)
        let acc =
          if include_arm_binders then
            List.concat_map (fun arm -> arm.arm_binds) arms @ acc
          else acc
        in
        let acc =
          List.fold_left
            (fun acc arm -> List.fold_left collect acc arm.arm_stmts)
            acc arms
        in
        (match when_other with
         | Some stmts -> List.fold_left collect acc stmts
         | None -> acc)
    | SetStmt (SetIndex (id, _)) -> id :: acc
    | SetStmt (SetCondition (id, _)) -> set_parent id :: acc
    | StringStmt { target; string_pointer; _ } ->
        (* Lane 76 r9 (review r8 B1): the lowering rebinds the target
           and the pointer ([TLet] per position-chain;
           transform.ml records Bytes/Int). Exemption-only, as
           above: loop accumulators keep the historical target-only
           threading. *)
        let acc = target :: acc in
        if include_string_aux then
          (match string_pointer with Some p -> p :: acc | None -> acc)
        else acc
    | UnstringStmt { targets; unstring_pointer; tallying; _ } ->
        (* Lane 76 r9 (review r8 B1): the lowering rebinds every
           target and, when present, the pointer and the tallying
           counter (transform.ml records Unknown/Int/Int).
           Exemption-only, as above. *)
        let acc = targets @ acc in
        let acc =
          if include_string_aux then
            (match unstring_pointer with
            | Some p -> p :: acc
            | None -> acc)
          else acc
        in
        if include_string_aux then
          (match tallying with Some t -> t :: acc | None -> acc)
        else acc
    | InspectStmt { tallying; _ } -> tallying :: acc
    | InspectReplacingStmt { target; _ } -> target :: acc
    | SearchStmt
        (SearchBasic { table_name; varying; at_end; when_clauses; _ }) ->
        (* Lane 76 r9 (review r8 B1): the write set is whatever the
           lowering steps — [Transform_expr.search_stepped_indices],
           the same function [transform_search_unrolled] uses — not a
           parallel spelling. Without [ctx] the table's entries are
           unknown, so the historical spelling stands (threading and
           the refusal exemption consume it unchanged).
           Exemption-only: indices are iteration rebinds, never
           accumulators. *)
        let acc =
          if include_search_indices then
            (match ctx with
            | Some c ->
                Transform_expr.search_stepped_indices c table_name
                  varying
            | None -> (
                match varying with
                | Some v -> [ v ]
                | None -> [ table_name ^ "_IDX" ]))
            @ acc
          else acc
        in
        let acc = List.fold_left collect acc at_end in
        List.fold_left
          (fun acc (_, stmts) -> List.fold_left collect acc stmts)
          acc when_clauses
    | SearchStmt (SearchAll { table_name; at_end; when_clause = (_, stmts); _ }) ->
        (* Lane 76 r9 (review r8 B1): as above for SEARCH ALL (the
           lowering calls [search_stepped_indices] with no VARYING). *)
        let acc =
          if include_search_indices then
            (match ctx with
            | Some c ->
                Transform_expr.search_stepped_indices c table_name None
            | None -> [ table_name ^ "_IDX" ])
            @ acc
          else acc
        in
        let acc = List.fold_left collect acc at_end in
        List.fold_left collect acc stmts
    | CallStmt { returning; _ } ->
        (* DEF-B-07: a CALL's RETURNING variable is rebound inside the
           loop body; without threading it, post-loop reads (and UNTIL
           conditions) saw the stale pre-loop binding. *)
        (match returning with Some r -> r :: acc | None -> acc)
    | MoveCorresponding (src_record, dest_record, _) -> (
        (* P1 (lane 40): thread exactly the storage bindings the body
           writes — the destination's matched leaves through
           [corr_storage_binding], the same helper the lowering uses —
           never the destination group name (whose binding the body
           never writes, so post-loop reads went stale). WS
           destinations only: a LINKAGE or unresolvable destination
           keeps the historical group name, preserving the lowering's
           own refusal/diagnostic precedence. Applies to every
           program (controller decision 2026-10-31: correctness
           over D1). *)
        match ctx with
        | None -> dest_record :: acc
        | Some c -> (
            match
              ( Transform_expr.corr_find_group c src_record,
                Transform_expr.corr_find_group c dest_record )
            with
            | Some src_g, Some (Transform_expr.Corr_ws (dst_top, dst_subs)) ->
                let pairs =
                  Transform_expr.corr_match_pairs
                    (Transform_expr.corr_leaf_paths
                       (Transform_expr.corr_group_subs src_g))
                    (Transform_expr.corr_leaf_paths dst_subs)
                in
                List.map
                  (fun ((_, _), (dest_name, _)) ->
                    Transform_expr.corr_storage_binding (Some dst_top)
                      dest_record dest_name)
                  pairs
                @ acc
            | _ -> dest_record :: acc))
    | MoveDisclosureStmt _ ->
        (* No binding: Cardano refuses MOVE WITH DISCLOSURE at
           lowering (transform.ml); Midnight is a separate target
           whose files this walk's consumer never surveys. *)
        acc
    | GobackStmt _ | AcceptStmt | DisplayStmt _ | ExitCircuitStmt
    | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt
    | ValidateStmt _ | AssertStmt _
    | RejectStmt _ | RejectTransactionStmt _ ->
        (* Lane 44 r6: exhaustive no-bind arm (r3 A1 precedent) — none
           of these binds a user spelling (GOBACK/ACCEPT/DISPLAY/
           EXIT/CONTINUE/VALIDATE/ASSERT/REJECT store nothing;
           transform_expr.ml documents the same enumeration). A new
           statement constructor fails to compile here until it is
           classified, so a future binder cannot silently miss the
           exemption. *)
        acc
  (* P2 (lane 40): collect one performed paragraph's writes,
     transitively through the paragraphs it PERFORMs, with the same
     storage-binding mapping as direct writes (SET parents via
     [set_parent], CORRESPONDING leaves via the arm above). Unknown
     paragraphs contribute nothing — the lowering raises its own
     diagnostic there. Reached only when [expand_paragraphs] holds
     ([ctx] present). *)
  and collect_named acc name =
    if Hashtbl.mem visited name then acc
    else begin
      Hashtbl.replace visited name ();
      match List.assoc_opt name para_stmts with
      | None -> acc
      | Some pstmts -> List.fold_left collect acc pstmts
    end
  in
  let writes = List.fold_left collect [] stmts in
  (* Lane 76 r10 (review r9 B1/REDEFINES exception): a write through
     a REDEFINES alias splices into the base field — MOVE, ADD,
     SUBTRACT and single-target COMPUTE bind the base
     ([Transform_expr.redefines_splice_write], the same function the
     lowering uses), never the alias spelling — so the R feed also
     carries the base. Representation only ([include_redefines_bases]
     defaults off): threading keeps the historical spelling, so loop
     accumulators and BASE semantics are unchanged. Without [ctx]
     there is no redefines table and the spelling stands. *)
  let writes =
    if include_redefines_bases then
      match ctx with
      | None -> writes
      | Some c ->
          List.concat_map
            (fun v ->
              match List.assoc_opt v c.Transform_context.redefines with
              | Some (base, _) -> [ v; base ]
              | None -> [ v ])
            writes
    else writes
  in
  List.sort_uniq String.compare writes

(** Lane 65 r2 (B4): every SEARCH-stepped name that stays readable
    after an inline loop — the INDEXED BY indices of searched tables
    plus entry-readable VARYING items (see
    [Transform_expr.search_varying_reads_as_integer]) — for loop
    accumulator threading, so they hold their last value after
    [END-PERFORM] as in COBOL. Coverage mirrors
    [direct_sites_in_stmts]: IF/EVALUATE (MATCHING) arms, SEARCH
    WHEN/AT END arms, every inline loop form (VARYING, UNTIL, TIMES,
    TestAfter, VARYING MAP), and ADD/SUBTRACT/COMPUTE NOT ON SIZE
    ERROR handlers. Performed paragraphs expand through [ctx]
    exactly like [collect_body_mutations], so a SEARCH in a
    performed paragraph threads too. Unreadable VARYING spellings
    (and the implicit [<table>_IDX] alias, which has no outer
    binding) keep their historical scope: the loop body still binds
    them, and an outer read behaves exactly as before. Loops without
    SEARCH return [], so their terms are byte-identical. *)
let collect_search_stepped_indices ctx stmts =
  let visited = Hashtbl.create 16 in
  let para_stmts = ctx.Transform_context.paragraph_stmts in
  let para_names = ctx.Transform_context.paragraph_names in
  let rec collect acc (stmt : Cabol_common.Ast.statement Cabol_common.Ast.node) =
    match stmt.node with
    | Cabol_common.Ast.SearchStmt
        (Cabol_common.Ast.SearchBasic
           { table_name; varying; at_end; when_clauses }) ->
        let acc = List.fold_left collect acc at_end in
        let acc =
          List.fold_left
            (fun acc (_, ss) -> List.fold_left collect acc ss)
            acc when_clauses
        in
        let acc =
          match Transform_expr.first_indexed_by_name ctx table_name with
          | Some idx -> idx :: acc
          | None -> acc
        in
        (match varying with
        | Some v
          when Transform_expr.search_varying_reads_as_integer ctx v ->
            v :: acc
        | _ -> acc)
    | Cabol_common.Ast.SearchStmt
        (Cabol_common.Ast.SearchAll { table_name; at_end; when_clause }) ->
        let _, ss = when_clause in
        let acc = List.fold_left collect (List.fold_left collect acc at_end) ss in
        (match Transform_expr.first_indexed_by_name ctx table_name with
        | Some idx -> idx :: acc
        | None -> acc)
    | Cabol_common.Ast.IfStmt { then_stmts; else_stmts; _ } ->
        let acc = List.fold_left collect acc then_stmts in
        (match else_stmts with
        | Some stmts -> List.fold_left collect acc stmts
        | None -> acc)
    | Cabol_common.Ast.EvaluateStmt { when_clauses; when_other; _ } ->
        let acc =
          List.fold_left
            (fun acc (_, ss) -> List.fold_left collect acc ss)
            acc when_clauses
        in
        (match when_other with
        | Some stmts -> List.fold_left collect acc stmts
        | None -> acc)
    | Cabol_common.Ast.EvaluateMatchingStmt { arms; when_other; _ } ->
        let acc =
          List.fold_left
            (fun acc arm ->
              List.fold_left collect acc arm.Cabol_common.Ast.arm_stmts)
            acc arms
        in
        (match when_other with
        | Some stmts -> List.fold_left collect acc stmts
        | None -> acc)
    | Cabol_common.Ast.PerformStmt
        (Cabol_common.Ast.PerformVarying { body; _ }
        | Cabol_common.Ast.PerformUntil { body; _ }
        | Cabol_common.Ast.PerformVaryingMap { body; _ }
        | Cabol_common.Ast.PerformTimes { body; _ }) ->
        List.fold_left collect acc body
    | Cabol_common.Ast.PerformStmt (Cabol_common.Ast.PerformTestAfter inner) -> (
        match inner with
        | Cabol_common.Ast.PerformVarying { body; _ }
        | Cabol_common.Ast.PerformUntil { body; _ }
        | Cabol_common.Ast.PerformVaryingMap { body; _ }
        | Cabol_common.Ast.PerformTimes { body; _ } ->
            List.fold_left collect acc body
        | Cabol_common.Ast.PerformTestAfter _
        | Cabol_common.Ast.PerformParagraph _
        | Cabol_common.Ast.PerformThru _ ->
            acc)
    | Cabol_common.Ast.PerformStmt (Cabol_common.Ast.PerformParagraph name) ->
        collect_named acc name
    | Cabol_common.Ast.PerformStmt
        (Cabol_common.Ast.PerformThru { from_para; to_para }) ->
        List.fold_left collect_named acc
          (thru_range_names para_names from_para to_para)
    | Cabol_common.Ast.AddStmt { on_size_error; not_on_size_error; _ }
    | Cabol_common.Ast.SubtractStmt { on_size_error; not_on_size_error; _ }
    | Cabol_common.Ast.ComputeStmt { on_size_error; not_on_size_error; _ } -> (
        (* Lane 86 r24 (review r22 B3): the ON SIZE ERROR body lowers
           too (the size branch runs it on overflow), so a SEARCH in
           it steps an index the enclosing loop must thread — exactly
           like the NOT body. *)
        let acc =
          match on_size_error with
          | Some stmts -> List.fold_left collect acc stmts
          | None -> acc
        in
        match not_on_size_error with
        | Some stmts -> List.fold_left collect acc stmts
        | None -> acc)
    | _ -> acc
  and collect_named acc name =
    if Hashtbl.mem visited name then acc
    else begin
      Hashtbl.replace visited name ();
      match List.assoc_opt name para_stmts with
      | None -> acc
      | Some pstmts -> List.fold_left collect acc pstmts
    end
  in
  List.sort_uniq String.compare (List.fold_left collect [] stmts)

(* {1 PERFORM transforms} *)

(** Transform PERFORM para1 THRU para2: execute all paragraphs in
    declaration order from [from_para] through [to_para] inclusive. *)
(* Wrap a paragraph marker in its PERFORM statement's source location
   when known, so call resolution (F9) attributes generated calls and
   continuations to the call site instead of the enclosing paragraph
   label. Transparent to codegen, budgets, substitution, and the
   resolver, which all see through [TLocated]. *)
let locate_marker site name =
  match site with
  | Some loc -> TLocated (loc, perform_marker name)
  | None -> perform_marker name

let transform_perform_thru ctx ?site from_para to_para =
  let names = ctx.paragraph_names in
  let find_index name =
    let rec aux i = function
      | [] -> None
      | n :: _ when n = name -> Some i
      | _ :: rest -> aux (i + 1) rest
    in
    aux 0 names
  in
  match (find_index from_para, find_index to_para) with
  | Some start_idx, Some end_idx when start_idx <= end_idx ->
      let range_names =
        List.filteri (fun i _ -> i >= start_idx && i <= end_idx) names
      in
      Utils.CpsPatterns.sequence (List.map (locate_marker site) range_names)
  | Some _, Some _ ->
      Error.raise (UnsupportedPattern
        (Printf.sprintf "PERFORM %s THRU %s: start paragraph must come before end paragraph"
           from_para to_para))
  | None, _ ->
      Error.raise (UnsupportedPattern
        (Printf.sprintf "PERFORM THRU: paragraph '%s' not found" from_para))
  | _, None ->
      Error.raise (UnsupportedPattern
        (Printf.sprintf "PERFORM THRU: paragraph '%s' not found" to_para))

(** Build the initial value passed to a fix-combinator accumulator
    lambda parameter (#160). When the accumulator name is a LINKAGE
    field, transform_identifier returns the Data field-access chain
    — but the lambda body uses the parameter as Integer (for
    ADD/SUB/COMPUTE) or ByteString (for MOVE/STRING/INSPECT) via
    the local_overrides redirect. UnIData / UnBData the initial
    value here so the lambda parameter's type matches what the
    body code expects. PIC type drives the unwrap choice; non-
    LINKAGE accumulators (WS variables) pass through unchanged. *)
let make_accumulator_init ctx acc =
  (* CBL-62: no check here — an accumulator always denotes a name the
     loop body writes, and every body-write site already classifies
     that name (checked by default), with the diagnostic located at
     the write. Checking the plumbing read as well would only preempt
     that located refusal with a statement-span one (the
     cbl62-perfbody pin keeps the destination operand location). *)
  (* CBL-77: the accumulator init is compiler plumbing, not a user
     reference — the body-write sites already check [acc] in their own
     (binder-aware) context, so a binder-shadowed accumulator (MATCHING
     arm binds, SEARCH/MAP binders, ...) must not refuse here in the
     pre-loop context where no binder is installed. *)
  let raw = fst (Transform_expr.transform_identifier ~skip_cbl77:true ctx acc) in
  let is_local = List.mem_assoc acc ctx.local_overrides in
  let is_linkage =
    not is_local
    && Field_resolver.find_field_hierarchical
         ctx.linkage_records ctx.linkage_param_names acc <> None
  in
  if not is_linkage then raw
  else
    let pic = Transform_expr.find_pic ctx acc in
    let is_bytestring =
      match pic with
      | Some p ->
          let has c = String.contains p c in
          has 'X' || has 'x' || has 'A' || has 'a'
      | None -> false
    in
    let unwrap_op = if is_bytestring then PUnBData else PUnIData in
    let unwrapped = fresh_var (acc ^ "_init_unwrap") in
    Transform_v3_helpers.bind_primop unwrap_op [raw] unwrapped (TVar unwrapped)

(** Build the optional loop-exit join for a loop (lane 44).
    Returns a (maybe-exit-entry, loop-wrapper-fn) pair:
    - When the body contains EXIT PERFORM, mints a fresh exit
      continuation [k_exit] taking the kernel-state parameters
      [exit_params] (in the order the loop lowering passes them —
      counter first for VARYING, then accumulators) and returns
      [Some (k_exit, exit_params)] plus a wrapper placing
      [TLetCont (k_exit, exit_params, on_exit, <loop>)] around the
      whole loop application (outside the fix spine, so outer
      threading reaches the exit code through the join binder via
      [append_after_loop_exits]'s [TLetCont] descent instead of
      descending the kernel). [on_exit] is the term to evaluate on
      early termination — the loop's rest, so accumulator parameters
      stay in scope for code after the loop; the until/empty exit
      routes through the join too, so the exit code exists exactly
      once.
      An EXIT PERFORM in the body lowers to
      [TContApp (k_exit, exit_params)] reading the current bindings,
      completing the loop at once with the current state: no later
      statement of the iteration runs. No flag accumulator is
      threaded; the per-iteration flag check is gone.
    - Otherwise returns no entry and the identity wrapper. *)
let prepare_exit_join ?(cbl84_binder_seqs = []) ~exit_params ~on_exit
    body =
  if body_has_exit_perform body then
    let k_exit = fresh_cont "exit" in
    let wrap_loop_body inner =
      let t = TLetCont (k_exit, exit_params, on_exit, inner) in
      (match cbl84_binder_seqs with
      | [] -> ()
      | seqs -> Utils.cbl84_tag_binder t seqs);
      t
    in
    (Some (k_exit, exit_params), wrap_loop_body)
  else
    (None, fun inner -> inner)

(** Lane 44 r3 (REVIEW B1): a loop that installs no exit join
    shadows the enclosing loop-exit stack instead of inheriting it
    for its body (the rest after a nested loop still inherits, so an
    EXIT PERFORM there binds the lexically enclosing loop). With
    the complete scanner above, an EXIT PERFORM in an inline body
    always installs a join, so shadowing is unreachable for inline
    bodies — it fires only for pasted paragraph bodies (which never
    see a caller's join), converting a silent wrong-loop binding
    into a loud refusal. *)
let shadow_without_join own_exits outer =
  match own_exits with [] -> [] | _ -> own_exits @ outer

(** Lane 44 r7 (G1): build the optional loop-continue join for a
    loop. When the body contains EXIT PERFORM CYCLE, mints a fresh
    continuation [k_cycle] taking the same kernel-state parameters
    as the exit join and returns [Some (k_cycle, cycle_params)]
    plus a wrapper placing [TLetCont (k_cycle, cycle_params,
    on_cycle, <kernel-body>)] around the kernel body, INSIDE the
    fixpoint lambdas. The join must enclose the kernel (the CYCLE
    transfers sit in the body) while [on_cycle] re-enters through
    the fixpoint self binder — so an EXIT PERFORM after a CYCLE
    still reaches the outer exit join, and the loop application
    keeps the exact lane-44 shape the halt-erase guard recognises.
    [on_cycle] is the loop's next-iteration logic — the same term
    appended after body completions — so CYCLE skips the rest of
    the iteration and continues with the next one (VARYING step,
    then the UNTIL test). An EXIT PERFORM CYCLE lowers to
    [TContApp (k_cycle, cycle_params)] carrying the current kernel
    state, which the join params shadow for [on_cycle]. Otherwise
    returns no entry and the identity wrapper. [on_cycle] rides a
    thunk (lane 44 r8 G4): building it mints fresh names for the
    step, so forcing it eagerly would advance the global name
    counter even when the body holds no CYCLE and the term is
    dropped — a numbering-only UPLC difference against programs
    that never mention CYCLE. The thunk runs only on the CYCLE
    path, before [k_cycle] is minted, so CYCLE loops keep their
    exact r7 numbering. *)
let prepare_cycle_join ?(cbl84_binder_seqs = []) ~cycle_params ~on_cycle
    body =
  if body_has_exit_cycle body then
    let on_cycle = on_cycle () in
    let k_cycle = fresh_cont "cycle" in
    let wrap_kernel_body inner =
      let t = TLetCont (k_cycle, cycle_params, on_cycle, inner) in
      (match cbl84_binder_seqs with
      | [] -> ()
      | seqs -> Utils.cbl84_tag_binder t seqs);
      t
    in
    (Some (k_cycle, cycle_params), wrap_kernel_body)
  else
    (None, fun inner -> inner)

(** Transform PERFORM VARYING: counter-based loop.
    Identifies variables mutated in the body (ADD TO, SUBTRACT FROM,
    etc.) and threads them as additional fix combinator parameters
    alongside the counter, so their updates survive across loop
    iterations.

    Post-loop persistence (#157): [rest_stmts] are the statements
    that follow the PERFORM in the enclosing statement list. They
    are transformed inside [body_ctx] (with the loop's local
    overrides in scope) and placed as the exit-join body (the
    until exit transfers through the same join) — so the lambda's
    accumulator parameters
    (which hold the loop's final mutated values) shadow the outer
    WS / LINKAGE bindings for any reference to those names in
    [rest_stmts]. Without this splicing, code after the PERFORM sees
    the initial WS / LINKAGE values regardless of what the loop did.

    When the body contains EXIT PERFORM (lane 44), the body lowers
    with a loop-exit join in scope: EXIT PERFORM transfers to the
    exit continuation at once with the current state, so no later
    statement of the iteration runs — COBOL semantics, including for
    code that places work after EXIT PERFORM. *)

(** Lane 76 r8 (rule 3): the representation a VARYING counter has
    inside the body — its FROM value, unless the body may write
    the counter (then the backedge carries a previous write, not
    FROM, and only [Lane76_unknown] is sound; review r7 B4). *)
let lane76_counter_body_repr ctx ~counter_var ~from_op ~mutated =
  if List.exists (Transform_expr.same_ident counter_var) mutated then
    Transform_context.Lane76_unknown
  else Transform_expr.lane76_reaching_repr ctx from_op

(** Lane 76 r8 (rule 3): the representation the loop leaves in its
    VARYING counter for the code after the loop — the join of FROM,
    the BY backedge step and every body write. The step preserves a
    native integer only when both FROM and BY prove native
    integers; any body write to the counter makes the backedge
    unproven. *)
let lane76_counter_exit_repr ctx ~counter_var ~from_op ~by_op ~mutated =
  if List.exists (Transform_expr.same_ident counter_var) mutated then
    Transform_context.Lane76_unknown
  else if
    Transform_expr.lane76_reaching_repr ctx from_op
    = Transform_context.Lane76_int
    && Transform_expr.lane76_reaching_repr ctx by_op
       = Transform_context.Lane76_int
  then Transform_context.Lane76_int
  else Transform_context.Lane76_unknown

(** Lane 76 r11 (review r10 B1): the FULL-DESCENT representation
    write set of an inline loop body — every name the body may bind
    at the exit, including nested inline loops (all forms), nested
    PERFORMed paragraphs (transitively) and their handlers, arm
    binders, STRING/UNSTRING auxiliaries, SEARCH indices and
    REDEFINES bases. The r10 no-descent claim (a nested loop lowers
    to a closed fix term whose internal bindings never scope over
    the outer exit) is false: the lowering splices the outer
    continuation into nested loop exits ([loop_push_needed],
    [extend_body_with_recurse]/[append_after_loop_exits],
    [append_tracked], [splice_kernel]), so a nested write reaches
    the outer TEST AFTER exit with a stale entry fact (BASE-success
    to HEAD fault, false CBL-85). Safety over precision: the exit
    invalidates this whole set (Unknown is main's behaviour), never
    trying to prove some nested term closed. Threading never uses
    this set: loop accumulators keep T, so BASE semantics are
    unchanged. *)
let collect_repr_exit_writes ctx body =
  let widened =
    collect_body_mutations
      ~condition_values:ctx.Transform_context.condition_values
      ~set_parent:(Transform_expr.set_condition_write_name ctx)
      ~ctx body
      ~include_map_binders:true ~include_handler_bodies:true
      ~include_arm_binders:true ~include_search_indices:true
      ~include_string_aux:true ~include_redefines_bases:true
      ~include_nested_loop_bodies:true
  in
  List.sort_uniq String.compare
    (widened @ function_writes_in_body ctx body
     @ collect_search_stepped_indices ctx body)

(* Lane 69 r13 (review r12 B1): definite-path provenance.
   A lowered IF test that decides from literals names the taken arm
   on every path. The literal environment tracks let/continuation-
   bound integer and boolean literals down the straight-line spine
   ([TLet] extends, shadowing lambda and continuation parameters
   kill — call-by-value binds the argument, never the outer
   literal). Only [PEq]/[PLt]/[PLte] over integer literals (and
   boolean literals) decide; anything else keeps both arms live
   (today's union). Never codegen: only side-table recording. *)
let cbl84_kill_lits = Utils.cbl84_kill_lits

let cbl84_eval_lit = Utils.cbl84_eval_lit

(** Lane 69 r13 (review r12 B1): literal-dead binder
    installations in a final (post-splice, possibly pasted) body.
    Deadness is per installation sequence, and an installation is
    dead only when EVERY occurrence carrying it lies on a
    literal-untaken path: duplicated copies share their sequence,
    and a copy nested in dead code must not silence a live copy
    (the walk falls back to a dead binder only when nothing live
    denotes, so an all-dead installation still reports rather than
    going silent). Straight-line literal threading identical to the
    body collector's. No other recording; cleared per compilation
    with the other tables. *)
let cbl84_collect_dead_binders body =
  let total = Hashtbl.create 32 in
  let dead = Hashtbl.create 8 in
  let bump tbl q =
    Hashtbl.replace tbl q (1 + (Hashtbl.find_opt tbl q |> Option.value ~default:0))
  in
  let note inst is_dead =
    match inst with
    | None -> ()
    | Some q ->
        bump total q;
        if is_dead then bump dead q else ()
  in
  let rec go lits live node =
    let s = strip_located_term node in
    let is_dead = not live in
    (match s with
    | TLet (x, e, rest) ->
        go lits live e;
        let lits' =
          match cbl84_eval_lit lits e with
          | Some v -> (x, v) :: cbl84_kill_lits [ x ] lits
          | None -> cbl84_kill_lits [ x ] lits
        in
        note
          (match List.assoc_opt x (Utils.cbl84_binder_tagged s) with
          | Some q -> Some q
          | None -> None)
          is_dead;
        go lits' live rest
    | TLetCont (_, params, cont_body, arg) ->
        let tags = Utils.cbl84_binder_tagged s in
        List.iter
          (fun p -> note (List.assoc_opt p tags) is_dead)
          params;
        let lits' =
          match params with
          | [ p ] -> (
              match cbl84_eval_lit lits arg with
              | Some v -> (p, v) :: cbl84_kill_lits [ p ] lits
              | None -> cbl84_kill_lits [ p ] lits)
          | _ -> cbl84_kill_lits params lits
        in
        go lits' live cont_body;
        go lits live arg
    | TApp (TValue (VBuiltin "lambda"), args) -> (
        (match List.rev args with
        | b :: rev_params ->
            List.iter
              (function
                | (TVar p as leaf) ->
                    note
                      (match
                         List.find_opt
                           (fun (n, _) -> Transform_expr.same_ident n p)
                           (Utils.cbl84_binder_tagged leaf)
                       with
                      | Some (_, q) -> Some q
                      | None -> None)
                      is_dead
                | _ -> ())
              rev_params;
            let lits' =
              cbl84_kill_lits
                (List.filter_map
                   (function TVar p -> Some p | _ -> None)
                   rev_params)
                lits
            in
            go lits' live b;
            List.iter
              (function TVar _ -> () | a -> go lits live a)
              rev_params
        | [] -> ()))
    | TApp (f, args) ->
        go lits live f;
        List.iter (go lits live) args
    | TContApp (_, args) -> List.iter (go lits live) args
    | TPrimApp (_, args, _) -> List.iter (go lits live) args
    | TIf (c, t, e) ->
        go lits live c;
        (match cbl84_eval_lit lits c with
        | Some (Utils.LBool true) ->
            Utils.cbl84_record_dead_arm s false;
            go lits live t;
            go lits false e
        | Some (Utils.LBool false) ->
            Utils.cbl84_record_dead_arm s true;
            go lits false t;
            go lits live e
        | _ ->
            go lits live t;
            go lits live e)
    | TSelect (e, _) -> go lits live e
    | THalt t -> go lits live t
    | TVar _ | TValue _ | TError _ -> ()
    | TConstr _ | TCase _ -> ()
    | TLocated _ -> ())
  in
  go [] true body;
  Hashtbl.iter
    (fun q d ->
      match Hashtbl.find_opt total q with
      | Some t when t > 0 && d = t -> Utils.cbl84_record_dead_binder q
      | _ -> ())
    dead

(** Lane 69 r13 (review r12 B1): the installations a loop body
    establishes for its mutated accumulators — the reaching write
    per name on the paths deemed live (literal-decidable IF arms
    pruned exactly like the return-point collection; nested
    test-before loops included as an approximation, documented).
    Reads plain-write [TLet] tags and sharing-rebinder lambda
    parameter tags for [names]. Diagnostic-only. *)
(* Lane 69 r15 (review r14 B1b): the canonical loop-body exit
   scan lives in [Utils] (shared with the post-splice walk); the
   alias below keeps this module's loop builders stable. *)
let cbl84_body_exit_installs = Utils.cbl84_body_exit_installs


(** Lane 76 r11 (review r10 B1): the invalidation set for EVERY loop
    exit (VARYING, UNTIL, TIMES, MAP; TEST BEFORE and TEST AFTER;
    explicit EXIT and CYCLE joins) — the union of the historical
    threading set T ([mutated]: defaults descent, function writes,
    SEARCH-stepped indices) and the FULL-DESCENT R set above. Either
    side alone is unsound: T omits the R channels, R-full without T
    would drop the threaded names. Over-invalidation falls back to
    main's behaviour, never to a new fault. *)
let lane76_loop_exit_writes ctx body mutated =
  List.sort_uniq String.compare
    (mutated @ collect_repr_exit_writes ctx body)

let transform_perform_varying (transform_stmts : transform_stmts_fn)
    ?(tail_stmts : transform_stmts_fn option)
    ?(test_after = false)
    ctx ~rest_stmts ?cps_rest varying from by until body =
  (* Lane 86 r34 (review r33 B1): the r33 [CBL-86] refusal of a TEST
     AFTER body that writes the loop counter through a checked
     arithmetic arm is lifted (scan removed with it) — main compiles
     these programs to the COBOL value (t06/t12 = 306), and the
     restored body-test-step order threads the counter reads through
     the arm exit pack. If a true soundness gap resurfaces,
     re-verify t01..t13 + y12. *)
  let rest_stmts_fn =
    match tail_stmts with Some f -> f | None -> transform_stmts
  in
  let loop_var = fresh_var "loop" in
  (* DEF-B-09: fix-combinator self-applications used the literal binder
     "self", capturable by an exact-case user variable of that name. *)
  let self_v = fresh_var "self" in
  (* CBL-57: the VARYING counter resolves through the WS table
     ([lookup_var] below): a WS item of that name is a WS write
     (allowed, including the WS/LINKAGE shadow the r1 review pinned);
     otherwise a LINKAGE-denoting counter is refused at the counter
     operand (write_spans order: [varying]). Unlike SEARCH indexes and
     MAP key/value accumulators — which always install flow-local
     bindings and are never refused — the counter binds the resolved
     variable, so the check calls the same resolution. *)
  (* Lane 69 r21 (controller correction): a case-only VARYING
     over a declared WS item is a reference and refuses here. *)
  Transform_expr.check_write_target ctx ~introduction:true ~varying_intro:true
    ~target:0 varying;
  (* Lane 69 r7: record the counter installation for the post-splice
     scope check (no CPS effect). The definition site is the counter
     operand span, exactly as the reference checks render it. Lane
     69 r9, rule 1: keep the installation's occurrence identity (the
     record sequence) to tag every binder node this lowering builds
     for the counter below (step, kernel parameter, exit/cycle
     joins); pasted bodies share those nodes and rebuilt spines
     carry the tag. *)
  let install_seq_opt =
    match !Utils.current_stmt_loc with
    | Some stmt_loc ->
        Some
          (Utils.cbl84_record_install ~occ:(Utils.occ_id_of ctx.occ_identities varying) varying
             (Transform_expr.write_operand_loc ctx ~target:0)
             stmt_loc)
    | None -> None
  in
  (* Lane 69 r13 (review r12 B2): the counter introduction for the
     enclosing paragraph (case-sensitive exact on both): a loop
     condition's reference binds to the loop's own counter
     introduction, never outward to the caller. The enclosing
     paragraph is the one whose statement list holds the PERFORM
     being lowered ([!current_stmt_loc] is that statement); pasted
     copies share the span, so they attribute to their origin
     paragraph. No term effect — diagnostic table only. *)
  (match (install_seq_opt, !Utils.current_stmt_loc) with
  | Some q, Some sloc -> (
      match
        List.find_opt
          (fun (_, stmts) ->
            List.exists
              (fun (st : statement node) -> st.loc = sloc)
              stmts)
          ctx.paragraph_stmts
      with
      | None -> ()
      | Some (para, _) ->
          Utils.cbl84_record_loop_counter_intro para varying q)
  | _ -> ());
  (* CBL-62 second: the VARYING counter is an unsubscripted table-element
     write when it names a table field (CBL-57 first if LINKAGE), at the
     counter operand. FROM/BY carry their own operand spans, so an
     unsubscripted table field there is located at the reference. *)
  Transform_expr.refuse_returned_kind ctx
    ~loc:(Transform_expr.write_operand_loc ctx ~target:0)
    varying
    (Transform_expr.binding_kind_of ctx varying);
  let counter_var = lookup_var ctx varying in
  (* Lane 68 r2 B1: origin of this spine's machinery — the step the
     lowering generates below rebinds exactly this counter. *)
  (* Lane 86 r18 (N2): whether the counter denotes a declared store
     shared across executions (a WS/LINKAGE/table item) rather than
     a loop-local implicit ([K_unknown] is the undeclared-counter
     kind). A declared counter's exit value threads the store, so a
     pushed rest always observes it; an undeclared one is fresh per
     execution (see the cover veto in [loop_push_needed]). *)
  let counter_declared =
    Transform_expr.binding_kind_of ctx varying <> K_unknown
  in
  Utils.mark_loop_machinery self_v [ (counter_var, counter_declared) ];
  let tag_counter t =
    match install_seq_opt with
    | Some q -> Utils.cbl84_tag_binder t [ (counter_var, q) ]
    | None -> ()
  in
  let from_term = Transform_expr.transform_operand ~loc:from.loc ctx from.node in
  let by_term = Transform_expr.transform_operand ~loc:by.loc ctx by.node in
  (* Lane 86 r33 (ADDENDUM 17(1)): the counter's working scale from
     its declaration (fraction slots and P tens; a Data usage, a
     missing picture, and undeclared or linkage counters keep the
     historical raw domain). FROM converts into it (truncate toward
     zero, absolute value into an unsigned counter — COBOL MOVE
     rules) and BY converts into it (truncate toward zero, steps
     keep their sign), so the stepped counter and the scale-aware
     UNTIL test observe the same values. Operands already at the
     counter scale bind verbatim, so integer loops lower
     byte-for-byte. *)
  let counter_slots, counter_tens, counter_unsigned =
    match Transform_expr.find_data_desc ctx counter_var with
    | None -> (0, 0, false)
    | Some d -> (
        match d.usage with
        | Some Data -> (0, 0, false)
        | _ -> (
            match d.picture with
            | None -> (0, 0, false)
            | Some pic ->
                let upper = String.uppercase_ascii pic in
                let is_numeric =
                  not
                    (String.contains upper 'X' || String.contains upper 'A')
                in
                let slots, tens =
                  match Transform_perf.pic_decimal_slots pic with
                  | None -> (0, 0)
                  | Some (s, t) -> (s, t)
                in
                ( slots,
                  tens,
                  is_numeric && not (String.contains upper 'S') )))
  in
  let from_scale = Transform_expr.lane86_operand_scale ctx from.node in
  let by_scale = Transform_expr.lane86_operand_scale ctx by.node in
  let from_nonneg =
    match from.node with
    | OpInteger n -> n >= 0
    | OpDecimal (v, _) -> v >= 0
    | OpIdentifier sid -> (
        match Transform_expr.find_data_desc ctx sid with
        | Some d -> (
            match d.picture with
            | Some pic ->
                not (String.contains (String.uppercase_ascii pic) 'S')
            | None -> false)
        | None -> false)
    | _ -> false
  in
  (* Hoist the FROM conversion out of the fix spine: the loop-entry
     application stays a bare [TApp] over trivial arguments (the
     shape the completion-point threading analyses). The conversion
     bind runs at most once per site, and only when the operand scale
     differs from the counter scale (or an unsigned counter needs the
     absolute value); a fully integer loop binds nothing new.
     Lane 86 r34 (review r33 B3): BY is NOT hoisted — COBOL re-reads
     the BY expression at every step, so the conversion runs inside
     the per-iteration step below (a field the body writes steps with
     its current value, not its entry value). *)
  let from_verbatim =
    from_scale = counter_slots && counter_tens = 0
    && ((not counter_unsigned) || from_nonneg)
  in
  let by_verbatim = by_scale = counter_slots && counter_tens = 0 in
  (* Fresh names mint only on a converting site, so integer loops
     lower byte-for-byte (names included). *)
  let from_wrap, from_init =
    if from_verbatim then ((fun t -> t), from_term)
    else
      let from_var = fresh_var "vryfrom" in
      let from_inner = fresh_var "vryfrom_v" in
      ( (fun t ->
          TLet
            ( from_var,
              Transform_expr.lane86_convert_scale ~abs:counter_unsigned
                from_term from_scale counter_slots counter_tens
                from_inner (fun v -> TVar v),
              t )),
        TVar from_var )
  in
  (* Lane 86 r34 (review r33 B3): no entry wrap for BY — the step
     below converts the freshly-read BY value every iteration. *)
  let by_wrap = (fun t -> t) in
  let by_step_per_iter k =
    if by_verbatim then k by_term
    else
      let by_inner = fresh_var "vryby_v" in
      Transform_expr.lane86_convert_scale ~abs:false by_term by_scale
        counter_slots counter_tens by_inner (fun v -> k (TVar v))
  in

  (* Lane 86 r3 (review r2 F3): handler-body writes are loop-carried
     values like any other write. *)
  let mutated =
    collect_body_mutations ~condition_values:ctx.condition_values
      ~set_parent:(Transform_expr.set_condition_write_name ctx)
      ~include_handler_bodies:true ~ctx body
  in
  (* DEBT-D9 hybrid: also thread what function paragraphs PERFORMed
     in the body write (transitively). Empty on the default path. *)
  let mutated =
    List.sort_uniq String.compare
      (mutated @ function_writes_in_body ctx body)
  in
  (* Lane 65 r2 (B4): also thread SEARCH-stepped INDEXED BY indices
     and VARYING items, so they hold their last value after the
     loop as in COBOL. *)
  let mutated =
    List.sort_uniq String.compare
      (mutated @ collect_search_stepped_indices ctx body)
  in
  (* DEF-B-10: COBOL names are case-insensitive; the lexer preserves
     case, so `PERFORM VARYING ws-i` must still exclude the `WS-I`
     accumulator by spelling-insensitive comparison. *)
  let same_name = String.uppercase_ascii in
  let accumulators =
    List.filter (fun v -> same_name v <> same_name counter_var) mutated in
  (* Lane 86 r26 (review r22 B5a): state the enclosing loops carry
     that this loop does not itself bind. The kernel threads every
     name in [kernel_accums] as a fix-combinator parameter (extra
     names pass through unchanged); records, takes and the lane-76
     write sets keep the body's own [accumulators]. *)
  let extra = extra_carried ctx (counter_var :: accumulators) in
  let kernel_accums = accumulators @ extra in
  (* Lane 76 r11 (review r10 B1): the exit/body-entry invalidation
     set for this loop — T union full-descent R (pure in ctx; safe
     to fix before the snapshots below). *)
  let lane76_exit_writes = lane76_loop_exit_writes ctx body mutated in

  (* Lane 69 r9 FIX-3: a counter introduction denoting a
     declaration only by case shadows it with a flow-local for the
     loop's scope (body, UNTIL, rest) — the loop already steps the
     exact source spelling ([counter_var] above), so the reads bind
     the counter instead of refusing against the declaration. Lane
     69 r21 (controller correction): this arm survives only for
     undeclared names — a VARYING over a DECLARED WS item refuses
     above, so the WS case never reaches the shadow. Exact and
     undeclared counters keep today's resolution. *)
  let counter_shadow =
    if Transform_expr.introduction_shadows_decl ctx varying then
      (* The shadowed counter holds the FROM value exactly like an
         undeclared counter (never the declared item), so it records
         [K_unknown] — the undeclared-counter kind — not the
         shadowed declaration's kind. *)
      [ (varying, (varying, Transform_context.K_unknown)) ]
    else []
  in
  let inner_overrides =
    counter_shadow
    @ List.map
      (fun acc ->
        (* The accumulator lambda holds its initializer's value, so it
           records the shadowed binding's kind in the installing
           (parent) context — exactly what peeling the layer would
           classify (R5 round-5 ONE DERIVATION). *)
        (acc, (acc, Transform_expr.binding_kind_of ctx acc)))
      kernel_accums
    @ ctx.local_overrides
  in
  (* Lane 44: the rest after a nested loop inherits the enclosing
     loop-exit stack (no reset), so an EXIT PERFORM there binds the
     lexically enclosing loop instead of refusing. *)
  let body_ctx_pre = {
    ctx with
    local_overrides = inner_overrides;
    (* Lane 69 r9 FIX-3: the shadowing counter is a genuine iteration
       binder (like MAP key/value): the loop's reads hold the
       counter's own value, never the declaration's. *)
    iteration_binders =
      (if counter_shadow <> [] then [ varying ] else [])
      @ ctx.iteration_binders;
    (* Lane 34 round 9: the counter binds as the fix-combinator
       parameter, shadowing any outer MAP binder of the same spelling
       (reads observe the counter, never the MAP TLet) — record the
       install so the MAP fact ends here. *)
    lane34_binder_stack =
      (counter_var, B_counter) :: ctx.lane34_binder_stack;
  } in
  (* Lane 86 r26 (review r22 B5a): the rest lowering runs under the
     carried set extended with this loop's kernel parameters, so a
     loop following this one threads this loop's state as
     pass-through parameters. The body lowering keeps
     [body_ctx_pre] (its completion already reaches the state
     through this loop's own recursion). *)
  let rest_ctx_pre =
    { body_ctx_pre with
      loop_carried = extend_carried ctx.loop_carried kernel_accums }
  in
  (* Lane 76 r7: install the loop parameters' reaching
     representations. Each accumulator binds its entry storage
     value (the lambda holds the initializer). Body writes
     overwrite these in program order; the rest/body maps below
     join explicitly. Inert until the r7 consumers read the cell.
     Lane 76 r8 (rule 3): the counter binds its FROM value only
     when the body cannot write it; a body-written counter is
     Unknown in the body (the backedge carries a previous write,
     review r7 B4). *)
  let lane76_entry = Transform_context.lane76_snapshot_repr ctx in
  Transform_context.lane76_record_repr ctx counter_var
    (lane76_counter_body_repr ctx ~counter_var ~from_op:from.node
       ~mutated:lane76_exit_writes);
  List.iter
    (fun acc ->
      Transform_context.lane76_record_repr ctx acc
        (Transform_context.lane76_lookup_repr ctx acc))
    accumulators;
  let lane76_body = Transform_context.lane76_snapshot_repr ctx in
  (* Transform rest_stmts in body_ctx so references to loop-mutated
     names resolve via the override to the lambda parameter. Empty
     list yields VUnit, matching the pre-#157 behaviour for PERFORMs
     that are the last statement of their enclosing list. *)
  (* Lane 76 r8 (rule 3): the rest after the loop observes the
     loop-exit state — the join of the entry state and the body's
     end state for every name the body may write (plain entry for
     untouched names, Unknown for body-written ones), with the
     counter holding the join of FROM, BY and every body write.
     Whatever the rest lowering records is the caller's state.
     Lane 76 r11 (review r10 B1): the exit — and the EXIT join that
     shares this rest — invalidates T union full-descent R at every
     form (VARYING, UNTIL, TIMES, MAP; TEST BEFORE and TEST AFTER):
     the lowering splices this continuation into nested loop exits,
     so nested writes reach it. The CYCLE join re-enters the body,
     so the body entry below invalidates the same union. An explicit
     EXIT PERFORM transfers here with no repr operation of its own.
     Threading ([mutated]/[accumulators]) is unchanged. *)
  Transform_context.lane76_restore_repr ctx lane76_entry;
  List.iter
    (Transform_context.lane76_invalidate_name_for_writes ctx)
    (lane76_exit_writes @ accumulators);
  Transform_context.lane76_record_repr ctx counter_var
    (lane76_counter_exit_repr ctx ~counter_var ~from_op:from.node
       ~by_op:by.node ~mutated:lane76_exit_writes);
  let rest_term =
    if rest_stmts = [] then
      match cps_rest with Some t -> t | None -> mk_value VUnit
    else
      (* R1: the rest lowers inline. Lane-38 checks record; a lowering
         error propagates (discarding the record) and the final raise
         is at the end of [Transform.transform_program_unlocked].
         Lane 86 r26: under the extended carried set, so a following
         loop threads this loop's state. *)
      rest_stmts_fn rest_ctx_pre rest_stmts
  in
  (* Lane 76 r8 (rule 3): the rest chain lowered above establishes
     the caller's post-loop facts; snapshot them now — no later
     restore may erase them (review r7 B3). Whatever order the
     lowering visits (rest before body here), no fact recorded
     while lowering the rest chain is erased by a later restore. *)
  let lane76_rest_end = Transform_context.lane76_snapshot_repr ctx in
  (* Lane 76 r7: the body observes the loop parameters with every
     body-written name unproven (a later iteration observes the
     previous iteration's write, not the entry value). The counter
     exemption is gone: a body-written counter is Unknown here too
     (rule 3, review r7 B4). Inert until the r7 consumers read the
     cell.
     Lane 76 r11 (review r10 B1): the CYCLE join re-enters the body,
     so this entry invalidates the exit union (T union full-descent
     R), not just T — a nested write spliced into the exits reaches
     the next iteration. *)
  Transform_context.lane76_restore_repr ctx lane76_body;
  List.iter
    (Transform_context.lane76_invalidate_name_for_writes ctx)
    lane76_exit_writes;
  (* Lane 68: a non-final loop of a shared-function body runs the
     chunk's tail continuation after its rest (see
     [thread_tail_kapp]). Pasted and entry lowerings pass
     [cps_rest=None], so their output is unchanged. *)
  let rest_term =
    match cps_rest with
    | Some k when rest_stmts <> [] ->
        thread_tail_kapp ~site:"loop-tail-rest"
          ~exit_conts:
            (List.map fst ctx.current_loop_exits
           @ List.map fst ctx.current_loop_cycles)
          rest_term k
    | _ -> rest_term
  in

  (* Lane 44: the exit join carries the counter plus every
     accumulator, in kernel-parameter order. Lane 69 r9: the join
     node carries the counter's installation identity.
     Lane 86 r26: plus the pass-through carried names, so pushed
     rests observe them. *)
  let (exit_entry_opt, wrap_with_exit_join) =
    prepare_exit_join
      ~cbl84_binder_seqs:
        (match install_seq_opt with
        | Some q -> [ (counter_var, q) ]
        | None -> [])
      ~exit_params:(counter_var :: kernel_accums)
      ~on_exit:rest_term body
  in
  let own_exits =
    match exit_entry_opt with Some entry -> [ entry ] | None -> []
  in
  (* Lane 44: the until exit transfers through the exit join too, so
     the exit code ([rest_term]) exists exactly once as the join
     body. The until check runs at iteration entry, so passing the
     kernel parameters carries the entry state.
     Lane 86 r3 (review r2 F6): a reference — the recorded
     selection below may replace it with a per-arm rest. *)
  let until_exit_ref =
    ref
      (match own_exits with
      | (k_exit, exit_params) :: _ ->
          TContApp (k_exit, List.map mk_var exit_params)
      | [] -> rest_term)
  in
  (* Conditions never lower transfers, so the UNTIL condition is
     built over [body_ctx_pre] (same overrides and binder stack
     the exit/cycle stacks do not affect) — [body_ctx] is not
     available yet (it needs the cycle join below). *)
  let until_cond =
    Transform_expr.transform_condition ~position:"PERFORM UNTIL"
      body_ctx_pre until
  in
  (* The next-iteration logic, appended after body completions and
     forming the continue-join body. [recurse] is the self
     application inside the kernel, or the whole-loop application
     ([loop_var]) in the continue join outside the fix spine.
     BEFORE: step then recurse. AFTER (lane 86 r34): test the
     pre-step counter, exit-or-step-and-recurse — the COBOL
     body-test-step order (GnuCOBOL §7.8.29.3; review r30 y12: 330),
     so an initially-true condition still runs the body once. The
     r33 shape stepped before testing (one body too few, and
     entry-crossing UNTILs diverged instead of terminating). This
     one site serves both normal completion and the CYCLE continue
     join. *)
  (* Lane 69 r13 (review r12 B1): the test-after exit arm runs
     after the loop — tag it with the body's reaching
     installations. The body is lowered after this closure is
     built (its cycle-join application runs before), so the pairs
     arrive through [loop_exits_slot]; the cycle's own exit arm
     stays untagged (built before the body). *)
  let loop_exits_slot = ref [] in
  let post_body recurse =
    let k_inc = fresh_cont "inc" in
    let inc_result = fresh_var "inc_result" in
    let step recurse =
      let t =
        by_step_per_iter (fun by_v ->
            TLet (counter_var,
              TLetCont (k_inc, [inc_result], TVar inc_result,
                TPrimApp (PAdd, [mk_var counter_var; by_v], k_inc)),
              recurse))
      in
      tag_counter t;
      t
    in
    if test_after then (
      (* Lane 86 r34 (review r33 B1): COBOL tests BEFORE stepping —
         body, test, step-if-false (GnuCOBOL Programmer's Guide
         §7.8.29.3, VARYING steps A–F) — so the exit observes the
         pre-step counter, an initially-true condition still runs the
         body once, and a condition the step would skip past still
         terminates. The r33 body-step-test order ran one body too
         few (review r30 y12: 230 where COBOL and main give 330) and
         diverged where COBOL terminates. *)
      let t = TIf (until_cond, !until_exit_ref, step recurse) in
      Utils.cbl84_record_loop_exit t !loop_exits_slot;
      t)
    else step recurse
  in
  (* Lane 44 r7 (G1): the continue join carries the same
     parameters and runs the next-iteration logic with the
     fixpoint self application (in scope: the join wraps the
     kernel body inside the lambdas). It sits inside the exit-join
     wrapper so an EXIT PERFORM in the continue path still reaches
     the exit join. Lane 69 r9: the join node carries the counter's
     installation identity. *)
  let (cycle_entry_opt, wrap_with_cycle_join) =
    prepare_cycle_join
      ~cbl84_binder_seqs:
        (match install_seq_opt with
        | Some q -> [ (counter_var, q) ]
        | None -> [])
      ~cycle_params:(counter_var :: kernel_accums)
      ~on_cycle:(fun () ->
        post_body
          (TApp (mk_var self_v,
             mk_var counter_var :: List.map mk_var kernel_accums)))
      body
  in
  let own_cycles =
    match cycle_entry_opt with Some entry -> [ entry ] | None -> []
  in
  let body_ctx =
    { body_ctx_pre with
      current_loop_exits =
        shadow_without_join own_exits body_ctx_pre.current_loop_exits;
      current_loop_cycles =
        shadow_without_join own_cycles body_ctx_pre.current_loop_cycles }
  in
  (* Both stacks thread into the completion-point splice as one
     list: CYCLE transfers absorb exactly like EXIT transfers (the
     transfer's value is the completion value). *)
  let body_exit_conts =
    List.map fst body_ctx.current_loop_exits
    @ List.map fst body_ctx.current_loop_cycles
  in

  let accumulator_inits =
    (* Lane 86 r26: pass-through inits read the enclosing scope's
       current value (same name, resolved before the shadowing
       lambdas are entered). *)
    List.map (make_accumulator_init ctx) kernel_accums
  in
  (* Lane 86 r3 (review r2 F6): arm-record sink for this body
     lowering (saves the shared flag/single/sink cells). *)
  let sink_saved = lane86_push_sink ctx in
  (* Lane 86 r3 (nested value export): capture the enclosing loop's
     exit-capture variable BEFORE this loop publishes its own below:
     a nested exit consults the capturer that was in force when this
     loop was entered, not this loop's own [esc_opt]. *)
  let lane86_enclosing_esc = !(ctx.lane86_outer_esc) in
  (* Lane 86 r3 (review r2 F6): a single nested TEST AFTER loop or a
     single paragraph PERFORM lowers customly so the flag value
     escapes to the exit (bound to [esc]); everything else lowers
     generically. *)
  let custom_shape =
    if test_after && cps_rest = None then lane86_custom_body_shape body
    else None
  in
  (* Lane 86 r3 (nested value export): publish this loop's
     exit-capture variable BEFORE the body lowers, so nested exits
     lowered inside see it (see [lane86_outer_esc]): [Some esc] for
     a custom body, [None] otherwise. Saved/restored by each sink
     push/pop. *)
  let esc_opt =
    match custom_shape with
    | None -> None
    | Some _ -> Some (fresh_var "armesc")
  in
  ctx.lane86_outer_esc := esc_opt;
  let body_term =
    match esc_opt with
    | None -> transform_stmts body_ctx body
    | Some esc ->
        TLet (esc, transform_stmts body_ctx body, mk_value VUnit)
  in
  (* Lane 86 r3 (nested value export): the precise body-end state,
     before the rest-end restore below. A takeless nested exit
     re-exports this (single end state); straight-line writes are
     precise here (takes record their own per-arm ends). Unknown
     entries are refined with the pre-loop representation (see
     [lane86_refine_ends_with_entry]) so the takeless pack reads
     names the body does not write as the loop found them. *)
  let lane86_body_end =
    lane86_refine_ends_with_entry lane76_entry
      (Transform_context.lane76_snapshot_repr ctx)
  in
  (* Lane 69 r13 (review r12 B1): the body's reaching installs
     for the post-loop scope (see [cbl84_record_loop_exit_var];
     the counter keeps today's resolution).
     Lane 69 r17 (review r15 B1): the accumulator list for the
     walk-time refresh (see [Utils.cbl84_refresh_times_loop]) — a
     dead-only body establishes nothing, so the walks carry the
     reaching pre-loop installation for the missing names. *)
  let loop_exits = cbl84_body_exit_installs accumulators body_term in
  loop_exits_slot := loop_exits;
  Utils.cbl84_record_loop_accumulators loop_var accumulators;
  Utils.cbl84_record_loop_exit_var loop_var loop_exits;
  (* Lane 76 r8 (rule 3): leave the rest chain's end state for
     the code after the loop (review r7 B3) — the join of the entry
     state and the body's end state for every name the body may
     write, with the counter holding the join of FROM, BY and every
     body write. Restoring the entry map here would erase facts the
     already-lowered rest chain established. *)
  Transform_context.lane76_restore_repr ctx lane76_rest_end;
  (* Lane 86 r3 (review r2 F6): the arm states start from the
     loop-body entry (see the UNTIL lowering): refine [Unknown]
     entries with the pre-loop representation for the per-arm rest
     lowerings below. *)
  let lower_rest_in st =
    let st = lane86_refine_ends_with_entry lane76_entry st in
    let saved_digits = !(ctx.string_digits_use) in
    let saved = lane86_install_ends_aliased body_ctx_pre st in
    ctx.string_digits_use := saved_digits;
    (* Lane 86 r26: under the extended carried set, like the main
       rest above. *)
    let r = rest_stmts_fn rest_ctx_pre rest_stmts in
    ctx.lane76_value_repr := saved;
    ctx.string_digits_use := saved_digits;
    r
  in
  (* Lane 86 r3 (review r2 F6): per-arm rest selection for a
     single-PERFORM body from the paragraph table. The take binds
     its recorded flag around the rest of the paragraph
     ([TLet (flag, lit, tail)], one literal per arm), and the
     until-exit is spliced at the pasted body's completion points —
     inside that scope — so the recorded flag (not [esc], which
     binds the paragraph's value) is read here. *)
  (match custom_shape with
   | Some (CustomPerform pname)
     when test_after && rest_stmts <> [] && cps_rest = None
          && own_exits = [] && own_cycles = [] -> (
       match List.assoc_opt pname !(ctx.lane86_para_arms) with
       | Some pr ->
           until_exit_ref :=
             lane86_select_rest pr.arm_flag pr.arm_ovf_end
               pr.arm_fit_end lower_rest_in
       | _ -> ())
   | _ -> ());
  (* Lane 86 r3 (review r2 F6): per-arm rest selection (or re-export
     for an empty rest) for one top-level recorded split. Zero or
     several records keep the default exit. *)
  lane86_take_stranded_stash ctx ~body ~entry:lane76_entry
    ~has_rest:(rest_stmts <> [])
    ~captured:(lane86_enclosing_esc <> None)
    ~has_transfer:(own_exits <> [] || own_cycles <> []);
  (* Lane 86 r8: capture the body-minted arm flag before the pop
     below restores the saved cell: the takeless two-way path needs
     the name the take's flag scopes bind. *)
  let body_flag = !(ctx.lane86_loop_flag) in
  let complex_here = !(ctx.lane86_arm_complex) in
  let all_records =
    List.map
      (lane86_refine_record_with_entry lane76_entry)
      (lane86_pop_sink ctx sink_saved)
  in
  let recs =
    match custom_shape with
    | Some CustomLoop -> all_records
    | _ -> lane86_top_records body all_records
  in
  (match recs with
   | [ r ]
     when test_after && cps_rest = None && own_exits = [] && own_cycles = []
          && not complex_here
     ->
       let flag =
         match esc_opt with Some esc -> esc | None -> r.arm_flag
       in
       if rest_stmts <> [] then
         if r.arm_exports <> [] then
           let t =
             lane86_consume_export flag (r.arm_flag <> "") r.arm_exports
               r.arm_ovf_end r.arm_fit_end lower_rest_in
           in
           until_exit_ref := t
         else
           until_exit_ref :=
             lane86_select_rest flag r.arm_ovf_end r.arm_fit_end
               lower_rest_in
       else if lane86_enclosing_esc <> None then
         match esc_opt, r.arm_exports with
         | Some esc, _ :: _ -> (
             (* Tuple-valued nested exit: unpack it, rebind its shadows,
                then select packs of the current shadows per arm (a bare
                flag read would test the tuple as a boolean). Pass the
                tuple through when the current pack declines. *)
             match
               ( lane86_pack_shadows accumulators r.arm_ovf_end,
                 lane86_pack_shadows accumulators r.arm_fit_end )
             with
             | Some po, Some pf ->
                 let r' = { r with arm_exports = accumulators } in
                 if lane86_reexport ctx r' then
                   let pack_here ends =
                     if ends == r.arm_ovf_end then po
                     else if ends == r.arm_fit_end then pf
                     else assert false
                   in
                   until_exit_ref :=
                     lane86_consume_export esc
                       (r.arm_flag <> "")
                       r.arm_exports r.arm_ovf_end r.arm_fit_end pack_here
             | _ ->
                 if lane86_reexport ctx r then
                   until_exit_ref := mk_var esc)
         | _ -> (
             match lane86_take_export_tuple flag accumulators r with
             | Some tup ->
                 let r' = { r with arm_exports = accumulators } in
                 if lane86_reexport ctx r' then until_exit_ref := tup
             | None -> (
                 match
                   lane86_body_end_export lane86_body_end accumulators
                     r.arm_stmt
                 with
                 | Some (r', tup) ->
                     if lane86_reexport ctx r' then until_exit_ref := tup
                 | None ->
                     (* Lane 86 r9 (review r8 B1): no capturing outer
                        loop, so no consumer exists for the bare arm
                        flag: emitting it as the exit drops the arm
                        values and the enclosing loop recurs with
                        stale accumulators (spin / lost writes). Keep
                        the default exit — the enclosing splice
                        threads the outer continuation through it
                        exactly like the take-last shape — and only
                        re-export the record for a higher loop. *)
                     ignore (lane86_reexport ctx r)))
       else (
         (* Lane 86 r9 (review r8 B1): see above — the bare flag has
            no consumer without a capturing outer loop. *)
         ignore (lane86_reexport ctx r))
   | _ -> ());
  (* A takeless nested TEST AFTER exit with a capturing outer loop
     exports its precise body-end state + shadows (no flag, no
     selection downstream of the rebind); otherwise the historical
     exit stands byte-identical. *)
  (match body with
   | s :: _
     when test_after && cps_rest = None && own_exits = [] && own_cycles = []
          && not complex_here && lane86_enclosing_esc <> None
          && all_records = [] -> (
       match lane86_takeless_nested_exit ctx lane86_body_end accumulators s
            body_flag with
       | Some (r', tup) ->
           if lane86_reexport ctx r' then until_exit_ref := tup
       | None -> ())
   | _ -> ());

  let recurse_self =
    TApp (mk_var self_v,
      mk_var counter_var :: List.map mk_var kernel_accums)
  in

  let body_with_recurse =
    extend_body_with_recurse ~exit_conts:body_exit_conts body_term
      (post_body recurse_self)
  in
  let core_body =
    if test_after then body_with_recurse
    else (
      let t = TIf (until_cond, !until_exit_ref, body_with_recurse) in
      Utils.cbl84_record_loop_exit t loop_exits;
      t)
  in

  (* Lane 44 r7 (G1): the continue join wraps the kernel body
     inside the lambdas (see [prepare_cycle_join]): the CYCLE
     transfers sit under it, and its next-iteration logic re-enters
     through the self binder. *)
  let cycled_body = wrap_with_cycle_join core_body in

  let wrapped_body = List.fold_right (fun acc inner ->
    TApp (mk_value (VBuiltin "lambda"), [mk_var acc; inner])
  ) kernel_accums cycled_body in

  (* Lane 44: bind the exit join around the whole loop application
     (outside the fix spine), so outer threading reaches the exit
     code through the join binder via [append_after_loop_exits]'s
     [TLetCont] descent instead of descending the kernel. The
     kernel's own exits transfer to the join with the current
     state. *)
  (* Lane 69 r13 (review r12 B1): the loop's reaching installs
     for the post-loop scope, keyed by loop variable name (see
     [cbl84_record_loop_exit_var]; the counter keeps today's
     resolution).
     Lane 69 r17 (review r15 B1): the accumulator list is recorded
     with the body's installs above; no second record is needed. *)
  Utils.cbl84_record_loop_exit_var loop_var loop_exits;
  let loop_app = TApp (mk_var loop_var, from_init :: accumulator_inits) in
  from_wrap
    (by_wrap
       (wrap_with_exit_join
          (TLet (loop_var,
            TApp (mk_value (VBuiltin "fix"), [
              TApp (mk_value (VBuiltin "lambda"), [
                mk_var self_v;
                TApp (mk_value (VBuiltin "lambda"), [
                  (let cv = mk_var counter_var in
                   tag_counter cv;
                   cv);
                  wrapped_body
                ])
              ])
            ]),
            loop_app))))

(** Transform PERFORM UNTIL: condition-based loop (no counter).
    Like PERFORM VARYING, threads mutated variables through the fix
    combinator so updates survive across iterations. When no variables
    are mutated, uses a unit parameter for the recursive call.
    EXIT PERFORM is threaded via the same exit-join mechanism
    (lane 44): the body lowers with the loop-exit continuation in
    scope.

    [rest_stmts] follow the same scheme as transform_perform_varying:
    transformed inside [body_ctx] so accumulator lambda parameters
    shadow outer WS / LINKAGE bindings for any reference in
    [rest_stmts]. (#157) *)
let transform_perform_until (transform_stmts : transform_stmts_fn)
    ?(tail_stmts : transform_stmts_fn option)
    ?(test_after = false)
    ctx ~rest_stmts ?cps_rest until body =
  let rest_stmts_fn =
    match tail_stmts with Some f -> f | None -> transform_stmts
  in
  let loop_var = fresh_var "loop" in
  (* DEF-B-09: freshen the fix-combinator self binder (see above). *)
  let self_v = fresh_var "self" in
  (* Lane 68 r2 B1: UNTIL generates no counter rebind of its own (the
     next-iteration logic is the bare self application, or a test
     around it), so every rebound kernel parameter in this spine is a
     body write and stays in the dataflow gate. *)
  Utils.mark_loop_machinery self_v [];

  (* Lane 86 r3 (review r2 F3): handler-body writes are loop-carried
     values like any other write. *)
  let mutated =
    collect_body_mutations ~condition_values:ctx.condition_values
      ~set_parent:(Transform_expr.set_condition_write_name ctx)
      ~include_handler_bodies:true ~ctx body
  in
  (* DEBT-D9 hybrid: also thread what function paragraphs PERFORMed
     in the body write (transitively). Empty on the default path. *)
  let mutated =
    List.sort_uniq String.compare
      (mutated @ function_writes_in_body ctx body)
  in
  (* Lane 65 r2 (B4): also thread SEARCH-stepped INDEXED BY indices
     and VARYING items, so they hold their last value after the
     loop as in COBOL. *)
  let mutated =
    List.sort_uniq String.compare
      (mutated @ collect_search_stepped_indices ctx body)
  in
  (* Lane 86 r26 (review r22 B5a): pass-through carried state (see
     the VARYING lowering); UNTIL has no counter, so the kernel is
     [mutated] plus extras. *)
  let extra = extra_carried ctx mutated in
  let kernel_accums = mutated @ extra in
  let inner_overrides =
    List.map
      (fun acc ->
        (* As above: the accumulator records the shadowed binding's
           kind in the installing (parent) context. *)
        (acc, (acc, Transform_expr.binding_kind_of ctx acc)))
      kernel_accums
    @ ctx.local_overrides
  in
  (* Lane 44: inherit the enclosing loop-exit stack (no reset);
     an EXIT PERFORM after a nested loop binds the lexically
     enclosing loop instead of refusing. *)
  let body_ctx_pre = {
    ctx with
    local_overrides = inner_overrides;
  } in
  (* Lane 86 r26: the rest lowering runs under the carried set
     extended with this loop's kernel parameters (see the VARYING
     lowering). *)
  let rest_ctx_pre =
    { body_ctx_pre with
      loop_carried = extend_carried ctx.loop_carried kernel_accums }
  in
  (* Lane 76 r7: install every accumulator's entry storage value
     (the lambda holds the initializer; UNTIL has no counter).
     Body writes overwrite straight-line; the rest/body maps below
     join explicitly. Inert until the r7 consumers read the cell. *)
  let lane76_entry = Transform_context.lane76_snapshot_repr ctx in
  List.iter
    (fun acc ->
      Transform_context.lane76_record_repr ctx acc
        (Transform_context.lane76_lookup_repr ctx acc))
    mutated;
  let lane76_body = Transform_context.lane76_snapshot_repr ctx in
  (* Lane 76 r8 (rule 3): the rest after the loop observes the
     loop-exit state — the entry map minus every body-written name
     (the loop leaves every written accumulator holding its last
     body value). Whatever the rest lowering records is the
     caller's state.
     Lane 76 r11 (review r10 B1): the exit — and the EXIT join that
     shares this rest — invalidates T union full-descent R (see the
     VARYING exit), at TEST BEFORE as well as TEST AFTER. UNTIL
     also invalidates its accumulators ([mutated]), as VARYING does:
     the loop leaves every written accumulator holding its last
     body value, and a nested write spliced into the exits reaches
     this continuation. Threading ([mutated]) is unchanged. *)
  let lane76_exit_writes = lane76_loop_exit_writes ctx body mutated in
  Transform_context.lane76_restore_repr ctx lane76_entry;
  List.iter
    (Transform_context.lane76_invalidate_name_for_writes ctx)
    (lane76_exit_writes @ mutated);
  (* DEBT-D9 hybrid: function-body tail loop exits (see above). *)
  let rest_term =
    if rest_stmts = [] then
      match cps_rest with Some t -> t | None -> mk_value VUnit
    else
      (* R1: the rest lowers inline. Lane-38 checks record; a lowering
         error propagates (discarding the record) and the final raise
         is at the end of [Transform.transform_program_unlocked].
         Lane 86 r26: under the extended carried set. *)
      rest_stmts_fn rest_ctx_pre rest_stmts
  in
  (* Lane 76 r8 (rule 3): the rest chain lowered above establishes
     the caller's post-loop facts; snapshot them now — no later
     restore may erase them (review r7 B3). *)
  let lane76_rest_end = Transform_context.lane76_snapshot_repr ctx in
  (* Lane 76 r7: the body observes the entry installs with every
     body-written name unproven (a later iteration observes the
     previous iteration's write). Inert until the r7 consumers read
     the cell.
     Lane 76 r11 (review r10 B1): the CYCLE join re-enters the body,
     so this entry invalidates the exit union (T union full-descent
     R), not just T. *)
  Transform_context.lane76_restore_repr ctx lane76_body;
  List.iter
    (Transform_context.lane76_invalidate_name_for_writes ctx)
    lane76_exit_writes;
  (* Lane 68: a non-final loop of a shared-function body runs the
     chunk's tail continuation after its rest (see
     [thread_tail_kapp]). Pasted and entry lowerings pass
     [cps_rest=None], so their output is unchanged. *)
  let rest_term =
    match cps_rest with
    | Some k when rest_stmts <> [] ->
        thread_tail_kapp ~site:"loop-tail-rest"
          ~exit_conts:
            (List.map fst ctx.current_loop_exits
           @ List.map fst ctx.current_loop_cycles)
          rest_term k
    | _ -> rest_term
  in

  (* Lane 44: the exit join carries every accumulator, in
     kernel-parameter order. Lane 86 r26: plus the pass-through
     carried names. *)
  let (exit_entry_opt, wrap_with_exit_join) =
    prepare_exit_join ~exit_params:kernel_accums ~on_exit:rest_term body
  in
  let own_exits =
    match exit_entry_opt with Some entry -> [ entry ] | None -> []
  in
  (* Conditions never lower transfers: build over [body_ctx_pre]
     (see the VARYING lowering). *)
  let until_cond =
    Transform_expr.transform_condition ~position:"PERFORM UNTIL"
      body_ctx_pre until
  in
  (* Lane 44: the until exit transfers through the exit join too (see
     the VARYING lowering): the exit code exists exactly once, and
     the until check runs at iteration entry. *)
  let until_exit_default =
    match own_exits with
    | (k_exit, exit_params) :: _ ->
        TContApp (k_exit, List.map mk_var exit_params)
    | [] -> rest_term
  in
  (* Lane 86 r2 (review r1 B2): the until exit is refined after the
     body lowers when the loop cooperates with an ambiguous checked
     single-statement body (a flag-selecting exit replacing the
     single rest). All uses below run after the body lowers, so they
     observe the refined exit. *)
  let until_exit_ref = ref until_exit_default in
  (* The next-iteration logic (no counter step here): BEFORE recurses
     at once; AFTER (lane 44 r7, G1) tests first, so the body runs
     before the first test. [recurse] is the self application inside
     the kernel, or the whole-loop application in the continue join.
     Lane 86 r2 takes the exit as a parameter ([post_body_for]) so
     loop cooperation can thread per-arm rests through it.
     Lane 69 r13 (review r12 B1): the test-after exit arm runs
     after the loop — tag it with the body's reaching
     installations (see [cbl84_record_loop_exit]; filled after
     [body_term]; the cycle's own exit arm stays untagged). *)
  let loop_exits_slot = ref [] in
  let post_body_for exit_arm recurse =
    if test_after then (
      let t = TIf (until_cond, exit_arm, recurse) in
      Utils.cbl84_record_loop_exit t !loop_exits_slot;
      t)
    else recurse
  in
  let post_body recurse = post_body_for !until_exit_ref recurse in
  (* Lane 44 r7 (G1): the continue join carries the same
     parameters and runs the next-iteration logic with the fixpoint
     self application (in scope: the join wraps the kernel body
     inside the lambdas), inside the exit-join wrapper. The
     accumulator-free loop still applies its unit argument. *)
  let cycle_recurse_args =
    match kernel_accums with
    | [] -> [ mk_value VUnit ]
    | _ -> List.map mk_var kernel_accums
  in
  let (cycle_entry_opt, wrap_with_cycle_join) =
    prepare_cycle_join
      ~cycle_params:kernel_accums
      ~on_cycle:(fun () ->
        post_body (TApp (mk_var self_v, cycle_recurse_args)))
      body
  in
  let own_cycles =
    match cycle_entry_opt with Some entry -> [ entry ] | None -> []
  in
  let body_ctx =
    { body_ctx_pre with
      current_loop_exits =
        shadow_without_join own_exits body_ctx_pre.current_loop_exits;
      current_loop_cycles =
        shadow_without_join own_cycles body_ctx_pre.current_loop_cycles }
  in
  let body_exit_conts =
    List.map fst body_ctx.current_loop_exits
    @ List.map fst body_ctx.current_loop_cycles
  in

  let accumulator_inits =
    (* Lane 86 r26: pass-through inits read the enclosing scope's
       current value (see the VARYING lowering). *)
    List.map (make_accumulator_init ctx) kernel_accums
  in
  (* Lane 86 r2 (review r1 B2/B3): a single-statement body may be an
     ambiguous checked statement. Mark it BEFORE the body lowers so
     checked lowering mints and binds the arm flag on demand ([true]
     on overflow, [false] on fit; see [Transform.lane86_flag_wrap]).
     No fresh variable is minted here, so no-clause bodies keep
     byte-identical output. Saved and restored around the body
     (nested loops in turn). *)
  (* Lane 86 r3 (review r2 F6): arm-record sink for this body
     lowering (saves the shared flag/single/sink cells). *)
  let sink_saved = lane86_push_sink ctx in
  (* Lane 86 r3 (nested value export): capture the enclosing loop's
     exit-capture variable BEFORE this loop publishes its own below:
     a nested exit consults the capturer that was in force when this
     loop was entered, not this loop's own [esc_opt]. *)
  let lane86_enclosing_esc = !(ctx.lane86_outer_esc) in
  (* Lane 86 r11 (review r9 B3): scope the single-statement mark to
     this loop's own body. Leaving an enclosing loop's mark in place
     makes a take last in a multi-statement body stand its stash down
     (the sequencing stand-down mistakes it for a single-statement
     take): nothing records, the enclosing custom loop exit then has
     no re-export to consume and silently keeps stale accumulators
     (triple-nest take-last shapes accept with wrong values). With
     the mark scoped, such a take stashes, assembles and records, and
     the depth-3 re-export guard refuses located instead. *)
  (match body with
   | [ _ ] -> ctx.lane86_loop_single := true
   | _ -> ctx.lane86_loop_single := false);
  (* Lane 86 r3 (review r2 F6): a single nested TEST AFTER loop or a
     single paragraph PERFORM lowers customly so the flag value
     escapes to the exit (bound to [esc]); everything else lowers
     generically. Custom shapes require TEST AFTER (a zero-trip
     loop leaves no arm to select) and no tail continuation. *)
  let custom_shape =
    if test_after && cps_rest = None then lane86_custom_body_shape body
    else None
  in
  (* Lane 86 r3 (nested value export): publish this loop's
     exit-capture variable BEFORE the body lowers, so nested exits
     lowered inside see it (see [lane86_outer_esc]): [Some esc] for
     a custom body, [None] otherwise. Saved/restored by each sink
     push/pop. *)
  let esc_opt =
    match custom_shape with
    | None -> None
    | Some _ -> Some (fresh_var "armesc")
  in
  ctx.lane86_outer_esc := esc_opt;
  let body_term =
    match esc_opt with
    | None -> transform_stmts body_ctx body
    | Some esc -> TLet (esc, transform_stmts body_ctx body, mk_value VUnit)
  in
  (* Lane 86 r3 (nested value export): the precise body-end state,
     before the rest-end restore below. A takeless nested exit
     re-exports this (single end state); straight-line writes are
     precise here (takes record their own per-arm ends). Unknown
     entries are refined with the pre-loop representation (see
     [lane86_refine_ends_with_entry]) so the takeless pack reads
     names the body does not write as the loop found them. *)
  let lane86_body_end =
    lane86_refine_ends_with_entry lane76_entry
      (Transform_context.lane76_snapshot_repr ctx)
  in
  (* Lane 69 r13 (review r12 B1): the body's reaching installs for
     the post-loop scope (see [cbl84_record_loop_exit_var]).
     Lane 69 r17 (review r15 B1): the mutated-name list for the
     walk-time refresh (see [Utils.cbl84_refresh_times_loop]) — a
     dead-only body establishes nothing, so the walks carry the
     reaching pre-loop installation for the missing names. *)
  let loop_exits = cbl84_body_exit_installs mutated body_term in
  loop_exits_slot := loop_exits;
  Utils.cbl84_record_loop_accumulators loop_var mutated;
  Utils.cbl84_record_loop_exit_var loop_var loop_exits;
  (* Lane 76 r8 (rule 3): leave the rest chain's end state for the
     code after the loop — the join of the entry state and the
     body's end state for every name the body may write.
     Restoring the entry map here would erase facts the
     already-lowered rest chain established (review r7 B3). *)
  Transform_context.lane76_restore_repr ctx lane76_rest_end;
  (* Lane 86 r2 (review r1 B2): the arm states start from the
     loop-body entry, where every body-written name is [Unknown]
     (a later iteration may have written it). A name the taken arm
     does not write still holds its pre-loop value when no earlier
     iteration wrote it with a different representation (the pinned
     table twin exits the first iteration; its fit arm never runs).
     Refine such [Unknown] entries with the pre-loop
     ([lane76_entry]) representation so the rest lowering reads
     them as the loop found them; names the arm writes stay
     precise, and names with no pre-loop fact stay [Unknown]
     (today's optimistic wrap, today's fault — not a regression).
     Shared by the single-statement cooperation and the F6
     recorded selection below. *)
  let lower_rest_in st =
    let st = lane86_refine_ends_with_entry lane76_entry st in
    let saved_digits = !(ctx.string_digits_use) in
    let saved = lane86_install_ends_aliased body_ctx_pre st in
    ctx.string_digits_use := saved_digits;
    (* Lane 86 r26: under the extended carried set. *)
    let r = rest_stmts_fn rest_ctx_pre rest_stmts in
    ctx.lane76_value_repr := saved;
    ctx.string_digits_use := saved_digits;
    r
  in
  (* Lane 86 r2 (review r1 B2): loop cooperation (TEST AFTER only —
     TEST BEFORE exits before the body, so no per-arm rest can serve
     its shared exit; likewise a tail-position loop or an empty tail
     has no state-sensitive rest to specialise, and an EXIT/CYCLE in
     the body needs the single shared exit). On cooperation the
     until exit selects the per-arm rest via the body's arm flag. *)
  (match body with
   | [ _ ]
     when test_after && rest_stmts <> [] && cps_rest = None
          && own_exits = [] && own_cycles = [] ->
       (match
          lane86_loop_flag_exit ctx ~body ~lower_rest:lower_rest_in
        with
        | None -> ()
        | Some exit_term -> until_exit_ref := exit_term)
   | _ -> ());
  (* Lane 86 r3 (review r2 F6): per-arm rest selection for a
     single-PERFORM body from the paragraph table. The take binds
     its recorded flag around the rest of the paragraph
     ([TLet (flag, lit, tail)], one literal per arm), and the
     until-exit is spliced at the pasted body's completion points —
     inside that scope — so the recorded flag (not [esc], which
     binds the paragraph's value) is read here. *)
  (match custom_shape with
   | Some (CustomPerform pname)
     when test_after && rest_stmts <> [] && cps_rest = None
          && own_exits = [] && own_cycles = [] -> (
       match List.assoc_opt pname !(ctx.lane86_para_arms) with
       | Some pr ->
           until_exit_ref :=
             lane86_select_rest pr.arm_flag pr.arm_ovf_end
               pr.arm_fit_end lower_rest_in
       | _ -> ())
   | _ -> ());
  (* Lane 86 r3 (review r2 F6): per-arm rest selection (or
     re-export for an empty rest) for one top-level recorded split
     — multi-statement bodies, or a single nested loop whose flag
     value is bound to [esc]. Zero or several records keep the
     default exit. The custom nested-loop path takes its single
     re-exported record unfiltered (the re-export carries the
     inner split's end states; the flag travels as this loop's
     value bound to [esc]); the generic path keeps only records
     whose statement is its own top level. *)
  lane86_take_stranded_stash ctx ~body ~entry:lane76_entry
    ~has_rest:(rest_stmts <> [])
    ~captured:(lane86_enclosing_esc <> None)
    ~has_transfer:(own_exits <> [] || own_cycles <> []);
  (* Lane 86 r8: capture the body-minted arm flag before the pop
     below restores the saved cell: the takeless two-way path needs
     the name the take's flag scopes bind. *)
  let body_flag = !(ctx.lane86_loop_flag) in
  let complex_here = !(ctx.lane86_arm_complex) in
  (* Lane 86 r11 (review r9 B3): read the deepest take below before
     the pop accumulates it upward (see [lane86_take_below]). *)
  let take_below_here = !(ctx.lane86_take_below) in
  let all_records =
    List.map
      (lane86_refine_record_with_entry lane76_entry)
      (lane86_pop_sink ctx sink_saved)
  in
  (* Lane 86 r11 (review r9 B3, t2_u1): a custom single-nested-loop
     splice threads only its accumulators through the nested exit —
     the nested loop's take-split tuple is computed and dropped, so
     the post-loop rest reads stale accumulators (a silent wrong
     value where BASE faults). No flagged record means no loop
     selected the split (a flagged record arrives exactly when the
     nested exit selected it, and the existing nesting/gap refusals
     then apply). Refuse located when a take lowered three-deep (or
     deeper) below such a splice with nothing selected. Double-nest
     custom splices (take at depth 2) keep the historical
     splice-through; TEST BEFORE, transfer, and paragraph bodies are
     untouched. *)
  (if
     test_after && cps_rest = None && own_exits = [] && own_cycles = []
     && custom_shape = Some CustomLoop
     && (not
           (List.exists
              (fun r -> r.arm_flag <> "")
              all_records))
     && take_below_here >= 3
   then
     Error.raise_located !Utils.current_stmt_loc
       "error: [CBL-86] cannot lower a SIZE ERROR take nested inside \
        two loops under a single-nested-loop exit (three-deep \
        propagation of overflow/fit states is not yet implemented)");
  (* Lane 86 r12 (review r11 B2): the same custom splice also drops a
     SELECTED take split: when the nested exit selected the split
     (every record carries a flag) but this exit has an empty rest
     and no capturing outer loop, the nested exit's take-split tuple
     is computed and dropped (bound to the exit-capture variable,
     then discarded for [VUnit]), so the post-loop rest would read
     stale accumulators — a silent wrong value (every effect lost)
     on every route, where BASE agrees. No consumer exists for the
     tuple (no rest to select, no capturer to unpack it), so refuse
     located instead of lowering the wrong value. Shapes with a rest
     (consumed by selection) or a capturer (unpacked downstream) are
     untouched, as are double nests (take below depth 3). *)
  (if
     test_after && cps_rest = None && own_exits = [] && own_cycles = []
     && custom_shape = Some CustomLoop
     && rest_stmts = []
     && lane86_enclosing_esc = None
     && take_below_here >= 3
     && all_records <> []
     && List.for_all
          (fun r ->
            r.arm_flag <> ""
            && not (List.exists (fun s -> s == r.arm_stmt) body))
          all_records
   then
     Error.raise_located !Utils.current_stmt_loc
       "error: [CBL-86] cannot lower a SIZE ERROR take nested inside \
        two loops under a single-nested-loop exit with an empty \
        uncaptured rest (three-deep propagation of overflow/fit \
        states is not yet implemented)");
  let recs =
    match custom_shape with
    | Some CustomLoop -> all_records
    | _ -> lane86_top_records body all_records
  in
  (* A record whose statement is not this loop's own top level was
     re-exported from a nested loop: it describes inner bindings.
     The generic path below selects on it bare (historical); the
     custom path unpacks the export tuple and rebinds (see the
     value-export note in [lane86_consume_export]). *)
  let has_deep =
    List.exists
      (fun r -> not (List.exists (fun s -> s == r.arm_stmt) body))
      all_records
  in
  (* Selection source: the single own/unfiltered record, or a lone
     re-export that filtering hid (multi-statement bodies). *)
  let sel =
    match recs with
    | [ r ] -> Some r
    | [] -> (
        match all_records with
        | [ t ] when has_deep -> Some t
        | _ -> None)
    | _ -> None
  in
  (match sel with
   | Some r
     when test_after && cps_rest = None && own_exits = [] && own_cycles = []
          && not complex_here
     ->
       (* Lane 86 r11 (review r9 B3): refuse a deep bare-flag record
          with a real split when a sinkless loop sits on the
          take-to-here path. [r.arm_gap_up] counts sinkless loops
          above the take's loop at take time; recompute the
          consumer-side excess the same way (the own sink is already
          popped, so it counts sinkless loops strictly above this
          loop). A strict excess means the take's flag scope was
          never threaded here — a non-sink-pushing loop such as
          PERFORM TIMES stands between — so selecting on the flag
          would read an unbound name (unlocated BE-CPS-WF). When the
          splice is intact the excesses agree and selection proceeds
          exactly as before (own-level selections always agree, so
          they never refuse). Agreed splits never read the flag (see
          [lane86_select_rest]) and tuple packs rebind through the
          export, so only a bare real split refuses; a bound capture
          variable ([esc_opt]) keeps the historical selection. *)
       let gap_here = lane86_gap_up ctx in
       if esc_opt = None && r.arm_exports = [] && r.arm_flag <> ""
          && r.arm_ovf_end != r.arm_fit_end
          && r.arm_ovf_end <> r.arm_fit_end
          && r.arm_gap_up > gap_here
       then
         Error.raise_located !Utils.current_stmt_loc
           "error: [CBL-86] cannot lower a SIZE ERROR take nested \
            inside two loops (three-deep propagation of overflow/fit \
            states is not yet implemented)";
       let flag =
         match esc_opt with Some esc -> esc | None -> r.arm_flag
       in
       if rest_stmts <> [] then (
         if r.arm_exports <> [] then
           let t =
             lane86_consume_export flag (r.arm_flag <> "") r.arm_exports
               r.arm_ovf_end r.arm_fit_end lower_rest_in
           in
           until_exit_ref := t
         else
           until_exit_ref :=
             lane86_select_rest flag r.arm_ovf_end r.arm_fit_end
               lower_rest_in;
         (* Precise records stay local, but propagate an agreed
            split upward (historical; consumes through the outer
            sink like the r2 design). *)
         if r.arm_ovf_end == r.arm_fit_end then
           match !(ctx.lane86_arm_sinks) with
           | _ :: _ -> ignore (lane86_reexport ctx r)
           | [] -> ())
       else if lane86_enclosing_esc <> None then
         (* Nested exit with a capturing outer loop: export precise
            ends + shadows as a tuple; the outer selection unpacks
            and rebinds them (inner bindings are out of scope
            outside, so a bare flag loses the fit write). *)
         match esc_opt, r.arm_exports with
         | Some esc, _ :: _ -> (
             (* Tuple-valued nested exit: unpack it, rebind its shadows,
                then select packs of the current shadows per arm (a bare
                flag read would test the tuple as a boolean). Pass the
                tuple through when the current pack declines. *)
             match
               ( lane86_pack_shadows mutated r.arm_ovf_end,
                 lane86_pack_shadows mutated r.arm_fit_end )
             with
             | Some po, Some pf ->
                 let r' = { r with arm_exports = mutated } in
                 if lane86_reexport ctx r' then
                   let pack_here ends =
                     if ends == r.arm_ovf_end then po
                     else if ends == r.arm_fit_end then pf
                     else assert false
                   in
                   until_exit_ref :=
                     lane86_consume_export esc
                       (r.arm_flag <> "")
                       r.arm_exports r.arm_ovf_end r.arm_fit_end pack_here
             | _ ->
                 if lane86_reexport ctx r then
                   until_exit_ref := mk_var esc)
         | _ -> (
             match lane86_take_export_tuple flag mutated r with
             | Some tup ->
                 let r' = { r with arm_exports = mutated } in
                 if lane86_reexport ctx r' then until_exit_ref := tup
             | None -> (
                 match
                   lane86_body_end_export lane86_body_end mutated
                     r.arm_stmt
                 with
                 | Some (r', tup) ->
                     if lane86_reexport ctx r' then until_exit_ref := tup
                 | None ->
                     (* Lane 86 r9 (review r8 B1): no capturing outer
                        loop, so no consumer exists for the bare arm
                        flag: emitting it as the exit drops the arm
                        values and the enclosing loop recurs with
                        stale accumulators (spin / lost writes). Keep
                        the default exit — the enclosing splice
                        threads the outer continuation through it
                        exactly like the take-last shape — and only
                        re-export the record for a higher loop. *)
                     ignore (lane86_reexport ctx r)))
       else (
         (* Lane 86 r9 (review r8 B1): see above — the bare flag has
            no consumer without a capturing outer loop. *)
         ignore (lane86_reexport ctx r))
   | _ -> ());
  (* A takeless nested TEST AFTER exit with a capturing outer loop
     exports its precise body-end state + shadows (no flag, no
     selection downstream of the rebind); otherwise the historical
     exit stands byte-identical. *)
  (match body with
   | s :: _
     when test_after && cps_rest = None && own_exits = [] && own_cycles = []
          && not complex_here && lane86_enclosing_esc <> None
          && all_records = [] -> (
       match lane86_takeless_nested_exit ctx lane86_body_end mutated s
            body_flag with
       | Some (r', tup) ->
           if lane86_reexport ctx r' then until_exit_ref := tup
       | None -> ())
   | _ -> ());

  (* Lane 44 r7 (G1): the continue join wraps the kernel body
     inside the lambdas (see [prepare_cycle_join]). *)
  let cycled core = wrap_with_cycle_join core in

  if kernel_accums = [] then begin
    let unit_var = fresh_var "u" in
    let recursive_call = TApp (mk_var self_v, [mk_value VUnit]) in
    (* Lane 86 r2 (review r1 B2): the until exit above already selects
       the per-arm rest on cooperation (see the refinement after the
       body lowers); the kernel assembles as today. *)
    let core_body =
      let body_with_recurse =
        extend_body_with_recurse ~exit_conts:body_exit_conts
          body_term (post_body recursive_call)
      in
      if test_after then body_with_recurse
      else TIf (until_cond, !until_exit_ref, body_with_recurse)
    in

    (* Lane 44: bind the exit join around the whole loop
       application (outside the fix spine) — see the VARYING
       lowering. *)
    wrap_with_exit_join
      (TLet (loop_var,
        TApp (mk_value (VBuiltin "fix"), [
          TApp (mk_value (VBuiltin "lambda"), [
            mk_var self_v;
            TApp (mk_value (VBuiltin "lambda"), [
              mk_var unit_var;
              cycled core_body
            ])
          ])
        ]),
        TApp (mk_var loop_var, [mk_value VUnit])))
  end else begin
    let recursive_call =
      TApp (mk_var self_v, List.map mk_var kernel_accums) in
    (* Lane 86 r2 (review r1 B2): the until exit above already selects
       the per-arm rest on cooperation (see the refinement after the
       body lowers); the kernel assembles as today. *)
    let core_body =
      let body_with_recurse =
        extend_body_with_recurse ~exit_conts:body_exit_conts
          body_term (post_body recursive_call)
      in
      if test_after then body_with_recurse
      else (
        let t = TIf (until_cond, !until_exit_ref, body_with_recurse) in
        Utils.cbl84_record_loop_exit t loop_exits;
        t)
    in

    let first_var = List.hd kernel_accums in
    let rest_vars = List.tl kernel_accums in
    let wrapped_body = List.fold_right (fun v inner ->
      TApp (mk_value (VBuiltin "lambda"), [mk_var v; inner])
    ) rest_vars (cycled core_body) in

    let loop_app = TApp (mk_var loop_var, accumulator_inits) in
    wrap_with_exit_join
      (TLet (loop_var,
        TApp (mk_value (VBuiltin "fix"), [
          TApp (mk_value (VBuiltin "lambda"), [
            mk_var self_v;
            TApp (mk_value (VBuiltin "lambda"), [
              mk_var first_var;
              wrapped_body
            ])
          ])
        ]),
        loop_app))
  end

(** [transform_perform_varying_map] — iterate the entries of a
    Plutus Map. The map name must be declared with MAP-OF;
    [ctx.map_fields] supplies the key/value types so the per-
    iteration bindings of [key_var] and [value_var] can be
    unwrapped at the right type (raw bytestring for BYTESTRING,
    raw int for INTEGER, raw Data otherwise — registered via
    [Utils.mark_data_bound] in the DATA case so subsequent
    references skip the re-lift).

    Loop-accumulator threading mirrors [transform_perform_varying]:
    mutated WS variables are detected via
    [collect_body_mutations], shadowed in [local_overrides], and
    threaded through the fix combinator as additional lambda
    parameters so updates persist across iterations. *)
let transform_perform_varying_map (transform_stmts : transform_stmts_fn)
    ?(tail_stmts : transform_stmts_fn option)
    ctx ~rest_stmts ?cps_rest ~key_var ~value_var ~map_name body =
  let rest_stmts_fn =
    match tail_stmts with Some f -> f | None -> transform_stmts
  in
  let map_decl =
    (* Lane 40 P3: the referenced declaration's MAP-OF types through
       the shared resolution (bare name: the historical table lookup,
       verbatim — a duplicate bare name still refuses at [map_term]
       below). *)
    match
      Transform_expr.map_decl_of_operand ctx
        (Cabol_common.Ast.OpIdentifier map_name)
    with
    | Some md -> md
    | None ->
        Error.raise (UnsupportedPattern
          (Printf.sprintf
            "PERFORM VARYING %s, %s IN %s — %s must be declared \
             MAP-OF KEY TO VALUE"
            key_var value_var map_name map_name))
  in
  (* Resolve the map identifier to its raw Data term BEFORE we
     install the local_overrides for key_var/value_var, otherwise
     a map_name colliding with a body-mutated accumulator would
     resolve to the lambda param. *)
  let map_term = fst (Transform_expr.transform_identifier ctx map_name) in

  (* Lane 86 r3 (review r2 F3): handler-body writes are loop-carried
     values like any other write. *)
  let mutated =
    collect_body_mutations ~condition_values:ctx.condition_values
      ~set_parent:(Transform_expr.set_condition_write_name ctx)
      ~include_handler_bodies:true ~ctx body
  in
  (* DEBT-D9 hybrid: also thread what function paragraphs PERFORMed
     in the body write (transitively). Empty on the default path. *)
  let mutated =
    List.sort_uniq String.compare
      (mutated @ function_writes_in_body ctx body)
  in
  (* Lane 65 r2 (B4): also thread SEARCH-stepped INDEXED BY indices
     and VARYING items, so they hold their last value after the
     loop as in COBOL (the key/value exclusion below still
     applies). *)
  let mutated =
    List.sort_uniq String.compare
      (mutated @ collect_search_stepped_indices ctx body)
  in
  let accumulators =
    List.filter
      (fun v ->
         let u = String.uppercase_ascii v in
         u <> String.uppercase_ascii key_var
         && u <> String.uppercase_ascii value_var)
      mutated in
  (* Lane 86 r26 (review r22 B5a): pass-through carried state (see
     the VARYING lowering); the MAP kernel binds key/value plus
     [kernel_accums]. *)
  let extra =
    extra_carried ctx (key_var :: value_var :: accumulators)
  in
  let kernel_accums = accumulators @ extra in
  let accumulator_entries =
    List.map
      (fun acc ->
        (* Loop accumulators record the shadowed binding's kind in
           the installing (parent) context, as above. *)
        (acc, (acc, Transform_expr.binding_kind_of ctx acc)))
      kernel_accums
  in
  let inner_overrides =
    (* Genuine iteration binders: the per-iteration TLets hold scalar
       key/value values (R5 round-5 ONE DERIVATION). *)
    (key_var, (key_var, K_element))
    :: (value_var, (value_var, K_element))
    :: accumulator_entries
    @ ctx.local_overrides
  in
  (* Lane 69 r7: record the key/value installations for the
     post-splice scope check (no CPS effect). Lane 69 r9, rule 1:
     keep the installation identities to tag the per-iteration
     binder nodes below. *)
  let key_seq_opt, value_seq_opt =
    match !Utils.current_stmt_loc with
    | Some stmt_loc ->
        ( Some
            (Utils.cbl84_record_install ~occ:(Utils.occ_id_of ctx.occ_identities key_var) key_var
               (Transform_expr.cbl84_map_binder_span ctx stmt_loc
                  key_var)
               stmt_loc),
          Some
            (Utils.cbl84_record_install ~occ:(Utils.occ_id_of ctx.occ_identities value_var) value_var
               (Transform_expr.cbl84_map_binder_span ctx stmt_loc
                  value_var)
               stmt_loc) )
    | None -> (None, None)
  in
  (* Lane 69 r20 (controller decision, rule 1): record the key/value
     binder introductions for the post-loop case-only refusal — the
     binder token span is the "declared at" the diagnostic names.
     No CPS effect. *)
  (match !Utils.current_stmt_loc with
  | Some stmt_loc -> (
      (match key_seq_opt with
      | Some q ->
          Utils.cbl84_record_map_binder_intro key_var q
            (Transform_expr.cbl84_map_binder_span ctx stmt_loc key_var)
      | None -> ());
      (match value_seq_opt with
      | Some q ->
          Utils.cbl84_record_map_binder_intro value_var q
            (Transform_expr.cbl84_map_binder_span ctx stmt_loc value_var)
      | None -> ()))
  | None -> ());
  let tag_key t =
    match key_seq_opt with
    | Some q -> Utils.cbl84_tag_binder t [ (key_var, q) ]
    | None -> ()
  in
  let tag_value t =
    match value_seq_opt with
    | Some q -> Utils.cbl84_tag_binder t [ (value_var, q) ]
    | None -> ()
  in
  (* Mark key_var / value_var as Data-bound when the declaration
     types them as DATA, so a downstream CALL "data-constr-tag"
     etc. on them skips the PIData re-lift. *)
  (match map_decl.key_type with
   | MapData -> Utils.mark_data_bound key_var
   | _ -> ());
  (match map_decl.value_type with
   | MapData -> Utils.mark_data_bound value_var
   | _ -> ());

  (* Lane 44: inherit the enclosing loop-exit stack (no reset);
     an EXIT PERFORM after a nested loop binds the lexically
     enclosing loop instead of refusing. *)
  let outer_exits = ctx.current_loop_exits in
  let outer_cycles = ctx.current_loop_cycles in
  let body_ctx_pre = {
    ctx with
    local_overrides = inner_overrides;
    (* CBL-57: key_var/value_var are genuine iteration binders (never
       refused); the accumulators in [inner_overrides] are not. *)
    iteration_binders =
      key_var :: value_var :: ctx.iteration_binders;
    (* Lane 34 round 9: record the MAP installs on the binder stack,
       innermost first — the exact mirror of [unwrap_op_for] below
       (BYTESTRING is unwrapped with PUnBData, INTEGER with PUnIData,
       DATA binds raw Data), so the shared classifier answers the
       bound kind without a name scan, and only while the innermost
       install is the MAP binder itself. *)
    lane34_binder_stack =
      (key_var, B_map map_decl.key_type)
      :: (value_var, B_map map_decl.value_type)
      :: ctx.lane34_binder_stack;
    current_loop_exits = outer_exits;
    current_loop_cycles = outer_cycles;
  } in
  (* Lane 76 r7: install the MAP loop parameters. Key/value bind
     the map's declared value kind every iteration (voided or
     re-bound names stay unproven); accumulators bind their entry
     storage value. Body writes overwrite straight-line; the
     rest/body maps below join explicitly. Inert until the r7
     consumers read the cell. *)
  let lane76_entry = Transform_context.lane76_snapshot_repr ctx in
  Transform_context.lane76_record_repr ctx key_var
    (Transform_expr.lane76_map_binder_repr body_ctx_pre key_var);
  Transform_context.lane76_record_repr ctx value_var
    (Transform_expr.lane76_map_binder_repr body_ctx_pre value_var);
  List.iter
    (fun acc ->
      Transform_context.lane76_record_repr ctx acc
        (Transform_context.lane76_lookup_repr ctx acc))
    accumulators;
  let lane76_body = Transform_context.lane76_snapshot_repr ctx in
  (* DEBT-D9 hybrid: function-body tail loop exits (see above). *)
  (* Lane 76 r8 (rule 3): the rest sits outside the per-iteration
     key/value TLets (outer binder scope): restore the entry map
     minus every body-written name and the loop-local key/value
     binders. Whatever the rest lowering records is the caller's
     state.
     Lane 76 r11 (review r10 B1): the r9 no-descent reading is
     withdrawn (nested-MAP repairs that kept an entry fact revert
     to BASE behaviour — listed in the r11 report): the exit
     invalidates T union full-descent R plus the loop-local
     key/value binders. MAP has no TEST AFTER shape (the dispatcher
     refuses it), and the EXIT join shares this rest. Threading is
     unchanged. *)
  Transform_context.lane76_restore_repr ctx lane76_entry;
  List.iter
    (Transform_context.lane76_invalidate_name_for_writes ctx)
    (key_var :: value_var :: lane76_loop_exit_writes ctx body mutated
     @ accumulators);
  let rest_term =
    if rest_stmts = [] then
      match cps_rest with Some t -> t | None -> mk_value VUnit
    else
      (* R1: the rest lowers inline (map variant). Lane 34 round 12
         (F1, review R6 B1): the rest is placed in the empty-list exit
         branch, outside the per-iteration key/value TLets, so lower it
         with the outer binder scope (accumulator overrides kept: the
         rest sits inside the accumulator lambdas for #157) — a WS
         homonym read after END-PERFORM classifies by the WS item. *)
      (* Lane 86 r26: the rest runs under the carried set extended
         with this loop's kernel parameters, and reads the carried
         names through the accumulator lambdas. *)
      let rest_ctx = {
        body_ctx_pre with
        local_overrides = accumulator_entries @ ctx.local_overrides;
        iteration_binders = ctx.iteration_binders;
        lane34_binder_stack = ctx.lane34_binder_stack;
        current_loop_exits = outer_exits;
        current_loop_cycles = outer_cycles;
        loop_carried = extend_carried ctx.loop_carried kernel_accums;
      } in
      rest_stmts_fn rest_ctx rest_stmts
  in
  (* Lane 76 r8 (rule 3): the rest chain lowered above establishes
     the caller's post-loop facts; snapshot them now — no later
     restore may erase them (review r7 B3). *)
  let lane76_rest_end = Transform_context.lane76_snapshot_repr ctx in
  (* Lane 76 r7: the body observes the iteration-fresh key/value
     binders with every other body-written name unproven (a later
     iteration observes the previous iteration's write). The
     key/value exemption stays: the per-iteration TLets rebind both
     names fresh outside the body, so a body write cannot leak into
     a later iteration's pre-write read. Inert until the r7
     consumers read the cell.
     Lane 76 r11 (review r10 B1): the union covers nested writes
     spliced into the exits (the key/value exemption above is the
     only carve-out). *)
  Transform_context.lane76_restore_repr ctx lane76_body;
  List.iter
    (fun v ->
      if Transform_expr.same_ident v key_var
         || Transform_expr.same_ident v value_var then ()
      else Transform_context.lane76_invalidate_name_for_writes ctx v)
    (lane76_loop_exit_writes ctx body mutated);
  (* Lane 68: a non-final loop of a shared-function body runs the
     chunk's tail continuation after its rest (see
     [thread_tail_kapp]). Pasted and entry lowerings pass
     [cps_rest=None], so their output is unchanged. *)
  let rest_term =
    match cps_rest with
    | Some k when rest_stmts <> [] ->
        thread_tail_kapp ~site:"loop-tail-rest"
          ~exit_conts:
            (List.map fst ctx.current_loop_exits
           @ List.map fst ctx.current_loop_cycles)
          rest_term k
    | _ -> rest_term
  in
  (* Lane 44: EXIT PERFORM in a MAP loop body completes the loop at
     once (the exit join carries every accumulator, in
     kernel-parameter order). The rest above keeps the outer stack:
     an EXIT PERFORM there binds the lexically enclosing loop. *)
  let (exit_entry_opt, wrap_with_exit_join) =
    (* Lane 86 r26: plus the pass-through carried names. *)
    prepare_exit_join ~exit_params:kernel_accums ~on_exit:rest_term
      body
  in
  (* Lane 44 r7 (G1): EXIT PERFORM CYCLE has no next-iteration
     logic without the loop application in scope — the MAP recursion
     needs the entry tail, which lives inside the kernel. Refuse
     loudly (the shadowing below would otherwise turn it into a
     confusing outer-loop bind or a bare refusal). *)
  (if body_has_exit_cycle body then
     Error.raise_located !Utils.current_stmt_loc
       "EXIT PERFORM CYCLE is not supported in PERFORM VARYING ... \
        IN ... (MAP) loops: restructure with IF or an UNTIL/VARYING \
        loop");
  let own_exits =
    match exit_entry_opt with Some entry -> [ entry ] | None -> []
  in
  let body_ctx =
    { body_ctx_pre with
      current_loop_exits =
        shadow_without_join own_exits body_ctx_pre.current_loop_exits;
      current_loop_cycles =
        shadow_without_join [] body_ctx_pre.current_loop_cycles }
  in
  let body_exit_conts =
    List.map fst body_ctx.current_loop_exits
    @ List.map fst body_ctx.current_loop_cycles
  in
  let accumulator_inits =
    (* Lane 86 r26: pass-through inits read the enclosing scope's
       current value (see the VARYING lowering). *)
    List.map (make_accumulator_init ctx) kernel_accums
  in
  (* Lane 86 r11 (review r9 B3): this loop pushes no arm sink, so
     count it in [lane86_loop_depth] around the body lowering for
     the take-time gap (see [lane86_gap_up]); the rest chain above
     observes the pre-loop depth. *)
  let saved_depth = !(ctx.lane86_loop_depth) in
  ctx.lane86_loop_depth := saved_depth + 1;
  let body_term = transform_stmts body_ctx body in
  ctx.lane86_loop_depth := saved_depth;
  (* Lane 76 r8 (rule 3): leave the rest chain's end state for
     the code after the loop (review r7 B3) — the join of the entry
     state and the body's end state for every name the body may
     write. Restoring the entry map here would erase facts the
     already-lowered rest chain established. *)
  Transform_context.lane76_restore_repr ctx lane76_rest_end;

  let loop_var = fresh_var "mloop"   in
  let lst_var  = fresh_var "mlst"    in
  let entries_var = fresh_var "mentries" in

  let unwrap_op_for = function
    | MapBytestring -> Some PUnBData
    | MapInteger -> Some PUnIData
    | MapData -> None
  in
  let bind_key raw_k body =
    let t =
      match unwrap_op_for map_decl.key_type with
      | None -> TLet (key_var, TVar raw_k, body)
      | Some op -> bind_primop op [TVar raw_k] key_var body
    in
    tag_key t;
    t
  in
  let bind_val raw_v body =
    let t =
      match unwrap_op_for map_decl.value_type with
      | None -> TLet (value_var, TVar raw_v, body)
      | Some op -> bind_primop op [TVar raw_v] value_var body
    in
    tag_value t;
    t
  in

  (* DEF-B-09: freshen the fix-combinator self binder. *)
  let self_v = fresh_var "self" in
  (* Lane 68 r2 B1: VARYING MAP generates no counter rebind of its
     own (the next-iteration logic is the bare self application with
     the advanced entry list), so every rebound kernel parameter in
     this spine is a body write and stays in the dataflow gate. *)
  Utils.mark_loop_machinery self_v [];
  let recursive_call =
    TApp (mk_var self_v,
      TVar "mtail" :: List.map mk_var kernel_accums)
  in
  let body_with_recurse =
    extend_body_with_recurse ~exit_conts:body_exit_conts body_term
      recursive_call
  in

  let head_var = fresh_var "mhead" in
  let raw_k    = fresh_var "mraw_k" in
  let raw_v    = fresh_var "mraw_v" in
  let is_empty = fresh_var "mempty" in
  let is_zero  = fresh_var "miszero" in

  (* Lane 44: the empty-map exit transfers through the exit join
     too (see the VARYING lowering): the exit code exists exactly
     once, and no iteration has run, so the accumulator parameters
     carry the entry state. *)
  let empty_exit =
    match own_exits with
    | (k_exit, exit_params) :: _ ->
        TContApp (k_exit, List.map mk_var exit_params)
    | [] -> rest_term
  in
  let iter_body =
    bind_primop PListLength [TVar lst_var] is_empty (
      TLet ("mzero", mk_value (VInt 0),
        bind_primop PEq [TVar is_empty; TVar "mzero"] is_zero (
          TIf (TVar is_zero,
            empty_exit,
            bind_primop PHeadList [TVar lst_var] head_var (
              bind_primop PFstPair [TVar head_var] raw_k (
                bind_primop PSndPair [TVar head_var] raw_v (
                  bind_key raw_k (
                    bind_val raw_v (
                      bind_primop PTailList [TVar lst_var] "mtail"
                        body_with_recurse)))))))))
  in
  let wrapped_body = List.fold_right (fun acc inner ->
    TApp (mk_value (VBuiltin "lambda"), [mk_var acc; inner])
  ) kernel_accums iter_body in

  let fix_term =
    TApp (mk_value (VBuiltin "fix"), [
      TApp (mk_value (VBuiltin "lambda"), [
        mk_var self_v;
        TApp (mk_value (VBuiltin "lambda"), [
          mk_var lst_var;
          wrapped_body
        ])
      ])
    ])
  in
  (* Lane 44: bind the exit join around the whole loop application
     (outside the fix spine) — see the VARYING lowering. *)
  wrap_with_exit_join
    (TLet (loop_var, fix_term,
      bind_primop PUnMapData [map_term] entries_var (
        TApp (mk_var loop_var, TVar entries_var :: accumulator_inits))))

(** Transform PERFORM TIMES: fixed-count loop (lane 44 r7, G1).
    Mirrors [transform_perform_varying] with an internal counter
    from 1 by 1 until counter > count. The counter is a fresh
    variable (no user-visible name); the count is a literal or WS
    numeric item, evaluated once at loop entry (bound outside the
    fix spine, so a body write to the count item cannot change the
    trip count — COBOL semantics). The original count operand is
    kind-checked before the alias is bound (lane 44 r9, review R5
    B3): a proven-nonnumeric or undeclared count is a located
    refusal. [n <= 0] runs zero times: the entry test
    1 > n already holds. EXIT PERFORM and EXIT PERFORM CYCLE use
    the same exit/continue-join machinery as VARYING. *)
let transform_perform_times (transform_stmts : transform_stmts_fn)
    ?(tail_stmts : transform_stmts_fn option)
    ctx ~rest_stmts ?cps_rest count body =
  let rest_stmts_fn =
    match tail_stmts with Some f -> f | None -> transform_stmts
  in
  let loop_var = fresh_var "loop" in
  (* DEF-B-09: freshen the fix-combinator self binder (see above). *)
  let self_v = fresh_var "self" in
  let counter_var = fresh_var "times" in
  (* Lane 68 r2 B1: origin of this spine's machinery — the step the
     lowering generates below rebinds exactly this counter. The body
     cannot utter this fresh name, so no body write can collide. *)
  (* Lane 86 r18 (N2): the TIMES counter is synthesized fresh, never
     a declared store. *)
  Utils.mark_loop_machinery self_v [ (counter_var, false) ];
  (* Lane 44 r9 (review R5 B3): check the ORIGINAL count operand
     before the alias is introduced. The synthesized UNTIL
     comparison below reads the fresh [times_n] alias, so it can
     no longer tell an alphanumeric (or undeclared) count from a
     number — an alnum count compiled and faulted in the backend,
     an undeclared one died as an unlocated BE-CPS-WF free
     variable. An undeclared count keeps the located
     undeclared-name refusal; a proven-nonnumeric one is refused
     at its own span. [`Data]/[`Unknown] keep today's behavior
     (LINKAGE-adjacent shapes and binder-less API contexts). *)
  Transform_expr.refuse_undeclared_compare_operand ctx count.loc
    { node = Cabol_common.Ast.AEOperand count.node; loc = count.loc };
  (match Transform_expr.operand_runtime_kind ctx count.node with
  | `Bytes | `Bool | `List | `Utxo ->
      Error.raise_located (Some count.loc)
        (Printf.sprintf
           "PERFORM TIMES count %s is not numeric: the count must be an integer literal or a numeric data item"
           (Cabol_common.Ast_pp.show_operand count.node))
  | `Int | `Data | `Unknown -> ());
  (* The count is evaluated once: bind it outside the loop. A
     literal is a constant; a WS item read stays stable even when
     the body writes the item. *)
  let count_term =
    Transform_expr.transform_operand ~loc:count.loc ctx count.node
  in
  let count_raw_var = fresh_var "times_n" in
  (* Lane 86 r33 (ADDENDUM 17(1)): a V-scaled count converts to the
     integer domain (truncate toward zero) before the bind, so the
     synthesized counter comparison observes the COBOL iteration
     count instead of the raw storage. Integer counts bind verbatim,
     so integer TIMES loops lower byte-for-byte. *)
  let count_scale = Transform_expr.lane86_operand_scale ctx count.node in
  let count_bind k =
    if count_scale = 0 then TLet (count_raw_var, count_term, k)
    else
      let cv = fresh_var "times_c" in
      TLet
        ( count_raw_var,
          Transform_expr.lane86_convert_scale ~abs:false count_term
            count_scale 0 0 cv (fun v -> TVar v),
          k )
  in
  (* A LINKAGE count item reads as Data (like any LINKAGE read);
     WS items and literals already read as integers. Detect the
     Data case exactly as the comparison lowerings do, so the
     bound count is always the unwrapped integer the UNTIL test
     compares. *)
  let count_is_data =
    Transform_expr.is_linkage_field_expr ctx
      { node = Cabol_common.Ast.AEOperand count.node; loc = count.loc }
  in
  let count_int_var =
    if count_is_data then fresh_var "times_n_int" else count_raw_var
  in
  let count_ae op =
    { node = Cabol_common.Ast.AEOperand op; loc = count.loc }
  in
  let counter_ae =
    count_ae (Cabol_common.Ast.OpIdentifier counter_var)
  in
  let count_bound_ae =
    count_ae (Cabol_common.Ast.OpIdentifier count_int_var)
  in

  (* Lane 86 r3 (review r2 F3): handler-body writes are loop-carried
     values like any other write. *)
  let mutated =
    collect_body_mutations ~condition_values:ctx.condition_values
      ~set_parent:(Transform_expr.set_condition_write_name ctx)
      ~include_handler_bodies:true ~ctx body
  in
  let mutated =
    List.sort_uniq String.compare
      (mutated @ function_writes_in_body ctx body)
  in
  (* Lane 65 r2 (B4): also thread SEARCH-stepped INDEXED BY indices
     and VARYING items, so they hold their last value after the
     loop as in COBOL. *)
  let mutated =
    List.sort_uniq String.compare
      (mutated @ collect_search_stepped_indices ctx body)
  in
  let same_name = String.uppercase_ascii in
  let accumulators =
    List.filter (fun v -> same_name v <> same_name counter_var) mutated in
  (* Lane 86 r26 (review r22 B5a): pass-through carried state (see
     the VARYING lowering). *)
  let extra = extra_carried ctx (counter_var :: accumulators) in
  let kernel_accums = accumulators @ extra in

  let inner_overrides =
    List.map
      (fun acc ->
        (acc, (acc, Transform_expr.binding_kind_of ctx acc)))
      kernel_accums
    @ ctx.local_overrides
  in
  let body_ctx_pre = {
    ctx with
    local_overrides = inner_overrides;
    lane34_binder_stack =
      (counter_var, B_counter) :: ctx.lane34_binder_stack;
    (* The count is TLet-bound outside the fix spine, so the
       synthesized UNTIL comparison reads a bound (not undeclared)
       name — extend the lowering-bound exemption the lane-44 r6
       pre-pass computes program-wide (F2). Fresh names cannot
       collide, so the scoped extension is precise. Both the raw
       read and the unwrapped integer are bound. *)
    program_bound_names =
      count_int_var :: count_raw_var :: counter_var
      :: ctx.program_bound_names;
  } in
  (* Lane 86 r26: the rest lowering runs under the carried set
     extended with this loop's kernel parameters (see the VARYING
     lowering). *)
  let rest_ctx_pre =
    { body_ctx_pre with
      loop_carried = extend_carried ctx.loop_carried kernel_accums }
  in
  (* Lane 76 r7: install every accumulator's entry storage value
     (the TIMES counter is a fresh variable no body can utter, so
     it needs no record). Body writes overwrite straight-line;
     the rest/body maps below join explicitly. Inert until the r7
     consumers read the cell. *)
  let lane76_entry = Transform_context.lane76_snapshot_repr ctx in
  List.iter
    (fun acc ->
      Transform_context.lane76_record_repr ctx acc
        (Transform_context.lane76_lookup_repr ctx acc))
    accumulators;
  let lane76_body = Transform_context.lane76_snapshot_repr ctx in
  (* Lane 76 r8 (rule 3): the rest after the loop observes the
     loop-exit state — the entry map minus every body-written name
     and accumulator. Whatever the rest lowering records is the
     caller's state.
     Lane 76 r11 (review r10 B1): the no-descent reading is
     withdrawn — the exit (and the EXIT join sharing this rest)
     invalidates T union full-descent R plus the accumulators, at
     every form. A nested write reaches this continuation through
     the spliced exits. Threading is unchanged. *)
  Transform_context.lane76_restore_repr ctx lane76_entry;
  List.iter
    (Transform_context.lane76_invalidate_name_for_writes ctx)
    (lane76_loop_exit_writes ctx body mutated @ accumulators);
  let rest_term =
    if rest_stmts = [] then
      match cps_rest with Some t -> t | None -> mk_value VUnit
    else
      (* Lane 86 r26: under the extended carried set. *)
      rest_stmts_fn rest_ctx_pre rest_stmts
  in
  (* Lane 76 r8 (rule 3): the rest chain lowered above establishes
     the caller's post-loop facts; snapshot them now — no later
     restore may erase them (review r7 B3). *)
  let lane76_rest_end = Transform_context.lane76_snapshot_repr ctx in
  (* Lane 76 r7: the body observes the entry installs with every
     body-written name unproven (a later iteration observes the
     previous iteration's write). Inert until the r7 consumers read
     the cell.
     Lane 76 r11 (review r10 B1): the CYCLE join re-enters the body,
     so this entry invalidates the exit union (T union full-descent
     R), not just T. *)
  Transform_context.lane76_restore_repr ctx lane76_body;
  List.iter
    (Transform_context.lane76_invalidate_name_for_writes ctx)
    (lane76_loop_exit_writes ctx body mutated);
  (* Lane 68: a non-final loop of a shared-function body runs the
     chunk's tail continuation after its rest (see
     [thread_tail_kapp]). Pasted and entry lowerings pass
     [cps_rest=None], so their output is unchanged. *)
  let rest_term =
    match cps_rest with
    | Some k when rest_stmts <> [] ->
        thread_tail_kapp ~site:"loop-tail-rest"
          ~exit_conts:
            (List.map fst ctx.current_loop_exits
           @ List.map fst ctx.current_loop_cycles)
          rest_term k
    | _ -> rest_term
  in

  let (exit_entry_opt, wrap_with_exit_join) =
    (* Lane 86 r26: plus the pass-through carried names. *)
    prepare_exit_join ~exit_params:(counter_var :: kernel_accums)
      ~on_exit:rest_term body
  in
  let own_exits =
    match exit_entry_opt with Some entry -> [ entry ] | None -> []
  in
  let until_exit =
    match own_exits with
    | (k_exit, exit_params) :: _ ->
        TContApp (k_exit, List.map mk_var exit_params)
    | [] -> rest_term
  in
  (* The counter runs while counter > count fails, i.e. the
     synthesized UNTIL [counter_var > count_var], compared with the
     same kind checking as a written comparison. Conditions never
     lower transfers: build over [body_ctx_pre]. *)
  let until_cond =
    Transform_expr.transform_condition ~position:"PERFORM TIMES"
      body_ctx_pre
      { node =
          Cabol_common.Ast.CondCompare
            (counter_ae, Cabol_common.Ast.GreaterThan, count_bound_ae);
        loc = count.loc }
  in
  let int_term n =
    Transform_expr.transform_operand ~loc:count.loc ctx
      (Cabol_common.Ast.OpInteger n)
  in
  let post_body recurse =
    let k_inc = fresh_cont "inc" in
    let inc_result = fresh_var "inc_result" in
    TLet (counter_var,
      TLetCont (k_inc, [inc_result], TVar inc_result,
        TPrimApp (PAdd, [mk_var counter_var; int_term 1], k_inc)),
      recurse)
  in
  let (cycle_entry_opt, wrap_with_cycle_join) =
    prepare_cycle_join
      ~cycle_params:(counter_var :: kernel_accums)
      ~on_cycle:(fun () ->
        post_body
          (TApp (mk_var self_v,
             mk_var counter_var :: List.map mk_var kernel_accums)))
      body
  in
  let own_cycles =
    match cycle_entry_opt with Some entry -> [ entry ] | None -> []
  in
  let body_ctx =
    { body_ctx_pre with
      current_loop_exits =
        shadow_without_join own_exits body_ctx_pre.current_loop_exits;
      current_loop_cycles =
        shadow_without_join own_cycles body_ctx_pre.current_loop_cycles }
  in
  let body_exit_conts =
    List.map fst body_ctx.current_loop_exits
    @ List.map fst body_ctx.current_loop_cycles
  in

  let accumulator_inits =
    (* Lane 86 r26: pass-through inits read the enclosing scope's
       current value (see the VARYING lowering). *)
    List.map (make_accumulator_init ctx) kernel_accums
  in
  (* Lane 86 r11 (review r9 B3): this loop pushes no arm sink, so
     count it in [lane86_loop_depth] around the body lowering for
     the take-time gap (see [lane86_gap_up]); the rest chain above
     observes the pre-loop depth. *)
  let saved_depth = !(ctx.lane86_loop_depth) in
  ctx.lane86_loop_depth := saved_depth + 1;
  let body_term = transform_stmts body_ctx body in
  ctx.lane86_loop_depth := saved_depth;
  (* Lane 86 r12 (review r11 B1): a take with a non-empty intra-body
     tail directly in this TIMES body records its arm split on the
     enclosing loop's sink (this loop pushes none), but the recorded
     flag's scope covers only that intra-body tail: an enclosing
     TEST AFTER exit either selects it out of scope (unlocated
     BE-CPS-WF) or refuses it located (r11 gap guard) on an ordinary
     double nest [PERFORM ... PERFORM n TIMES [take; trailing]] that
     BASE lowers to the COBOL value. The take's split is already
     fully resolved inside this body (each arm lowers the intra-body
     tail in place, and this fix threads the joined accumulator
     values outward), exactly like a TEST BEFORE inner loop — whose
     records never reach the outer exit — so drop this loop's own
     top-level real-split records from the now-top sink: the outer
     exit keeps its default (joined-state) lowering and gives the
     COBOL value on every route. Only a bare real split can poison
     an outer selection (agreed splits never select and never
     refuse; see [lane86_select_rest] and the exit guards), and only
     a top-level record of this body is this loop's own (deeper
     records were re-exported by nested exits for a higher consumer,
     and take-last shapes record nothing here — their stash leaks to
     the outer rest exactly as before). *)
  (match !(ctx.lane86_arm_sinks) with
  | LoopSink cell :: _ | ParaSink (_, cell) :: _ ->
      cell :=
        List.filter
          (fun r ->
            not
              (r.arm_ovf_end != r.arm_fit_end
              && r.arm_ovf_end <> r.arm_fit_end
              && List.exists (fun s -> s == r.arm_stmt) body))
          !cell
  | [] -> ());
  (* Lane 69 r15 (review r14 B1b): the TIMES builder never recorded
     reaching installations, so neither the post-splice walk nor the
     shared-body walk saw a post-loop installation — the pre-loop
     installation survived (a literal n >= 1 is a guaranteed body,
     like WITH TEST AFTER; a runtime n takes the deterministic
     textually-last choice like a test-before loop; a literal n < 1
     never runs, so the pre-loop state survives). Record the body's
     exit installs (shared with the UNTIL/VARYING builders) and the
     loop's class; the walks refresh the entries from the term as
     lowered (see [Utils.cbl84_refresh_times_loop]), which also
     covers bodies that are calls. *)
  let loop_exits =
    match count.node with
    | Cabol_common.Ast.OpInteger n when n < 1 -> []
    | _ -> cbl84_body_exit_installs accumulators body_term
  in
  let times_class =
    match count.node with
    | Cabol_common.Ast.OpInteger n when n >= 1 -> Utils.TimesLitGe1
    | Cabol_common.Ast.OpInteger _ -> Utils.TimesLitLt1
    | _ -> Utils.TimesRuntime
  in
  Utils.cbl84_record_times_loop loop_var accumulators times_class;
  Utils.cbl84_record_loop_exit_var loop_var loop_exits;
  (* Lane 76 r8 (rule 3): leave the rest chain's end state for the
     code after the loop — the join of the entry state and the
     body's end state for every name the body may write.
     Restoring the entry map here would erase facts the
     already-lowered rest chain established (review r7 B3). *)
  Transform_context.lane76_restore_repr ctx lane76_rest_end;

  let recurse_self =
    TApp (mk_var self_v,
      mk_var counter_var :: List.map mk_var kernel_accums)
  in
  let body_with_recurse =
    extend_body_with_recurse ~exit_conts:body_exit_conts body_term
      (post_body recurse_self)
  in
  let core_body = TIf (until_cond, until_exit, body_with_recurse) in
  Utils.cbl84_record_loop_exit core_body loop_exits;

  (* Lane 44 r7 (G1): the continue join wraps the kernel body
     inside the lambdas (see [prepare_cycle_join]). *)
  let cycled_body = wrap_with_cycle_join core_body in

  let wrapped_body = List.fold_right (fun acc inner ->
    TApp (mk_value (VBuiltin "lambda"), [mk_var acc; inner])
  ) kernel_accums cycled_body in

  let loop_term =
    wrap_with_exit_join
      (TLet (loop_var,
        TApp (mk_value (VBuiltin "fix"), [
          TApp (mk_value (VBuiltin "lambda"), [
            mk_var self_v;
            TApp (mk_value (VBuiltin "lambda"), [
              mk_var counter_var;
              wrapped_body
            ])
          ])
        ]),
        TApp (mk_var loop_var,
          int_term 1 :: accumulator_inits)))
  in
  count_bind
    (if count_is_data then
       Transform_expr.bind_primop PUnIData [ mk_var count_raw_var ]
         count_int_var loop_term
     else loop_term)

(** Lane 76 r8 (rule 2): a PERFORM of paragraphs applies the
    performed code's effect to the caller's state. Every name the
    performed paragraphs may write (transitively through nested
    PERFORMs, THRU ranges included) becomes [Lane76_unknown] here
    — single, THRU, nested, pasted or shared, TIMES/UNTIL/VARYING
    wrappers all lower through this path. The widened collection
    flags mirror the paragraph-entry guard: over-invalidation falls
    back to main's behaviour, never to a new fault. Inside a
    shared paragraph lowered once, the entry state stays the
    join-safe fallback (every program-wide write [Lane76_unknown]),
    which over-approximates the join over all its call sites. *)
let lane76_invalidate_perform_writes ctx ?site perform =
  let loc = match site with Some l -> l | None -> dummy_loc in
  let writes =
    collect_body_mutations
      ~condition_values:ctx.condition_values
      ~set_parent:(Transform_expr.set_condition_write_name ctx)
      ~ctx ~include_map_binders:true ~include_handler_bodies:true
      ~include_arm_binders:true ~include_search_indices:true
      ~include_string_aux:true ~include_redefines_bases:true
      [ { node = PerformStmt perform; loc } ]
  in
  List.iter (Transform_context.lane76_invalidate_name_for_writes ctx) writes

(** Top-level PERFORM dispatcher (no rest threading — used when the
    PERFORM is the only / final statement of its enclosing list). *)
let transform_perform_stmt (transform_stmts : transform_stmts_fn)
    ?site ctx = function
  | PerformParagraph para as perform ->
      lane76_invalidate_perform_writes ctx ?site perform;
      locate_marker site para
  | PerformThru { from_para; to_para } as perform ->
      lane76_invalidate_perform_writes ctx ?site perform;
      transform_perform_thru ctx ?site from_para to_para
  | PerformVarying { varying; from; by; until; body } ->
      transform_perform_varying transform_stmts ctx ~rest_stmts:[] varying from by until body
  | PerformUntil { until; body } ->
      transform_perform_until transform_stmts ctx ~rest_stmts:[] until body
  | PerformVaryingMap { key_var; value_var; map_name; body } ->
      transform_perform_varying_map transform_stmts ctx ~rest_stmts:[]
        ~key_var ~value_var ~map_name body
  | PerformTimes { count; body } ->
      transform_perform_times transform_stmts ctx ~rest_stmts:[] count body
  | PerformTestAfter inner -> (
      (* Lane 44 r7 (G1): WITH TEST AFTER unwraps to the same loop
         with the first test deferred. MAP has no UNTIL test to
         defer and TIMES has no test at all: refuse loudly (the
         parser only produces the VARYING/UNTIL shapes; the others
         are defensive). *)
      match inner with
      | PerformVarying { varying; from; by; until; body } ->
          transform_perform_varying transform_stmts ctx ~rest_stmts:[] ~test_after:true
            varying from by until body
      | PerformUntil { until; body } ->
          transform_perform_until transform_stmts ctx ~rest_stmts:[] ~test_after:true
            until body
      | PerformVaryingMap _ ->
          Error.raise (UnsupportedPattern
            "WITH TEST AFTER is not supported for PERFORM VARYING ... \
             IN ... (MAP) loops: the iteration has no UNTIL test to \
             defer; use WITH TEST BEFORE")
      | PerformTimes _ | PerformTestAfter _ | PerformParagraph _ | PerformThru _ ->
          Error.raise (UnsupportedPattern
            "WITH TEST AFTER wraps an inline PERFORM VARYING or \
             PERFORM UNTIL loop"))

(* {1 Pasted-size measurement (DEBT-D9 step 1)}

    Default-off diagnostic ([CABOL_DEBUG_PERFORM_SIZES=1] prints one
    line per paragraph to stderr). For every non-entry paragraph it
    reports:

    - [sites]: how many PERFORM sites reach it. The entry paragraph
      counts as one site; a site inside paragraph B counts
      [sites(B)] times, since B itself is pasted at each of its own
      sites. So [sites] is the number of copies of the paragraph in
      the fully pasted program.
    - [own_size]: CPS node count of its own body (markers count 1).
    - [pasted_size]: own body plus the pasted sizes of everything it
      PERFORMs, transitively — the number of CPS nodes this paragraph
      contributes to the final program when fully pasted.

    Pure arithmetic over the stage-1 bodies: it mints no fresh names
    and reorders nothing, so default output is unchanged. Runs before
    the substitution fixed point, so it also reports on programs
    whose expansion never finishes. Call graphs with PERFORM cycles
    do not converge; their numbers saturate and are flagged cyclic
    (the main pipeline still rejects them as today). *)

(** Count paragraph-marker occurrences in a stage-1 body. Counts in
    every position, matching [substitute_paragraph_markers] which
    resolves markers wherever they occur. *)
let marker_occurrences term =
  let counts = Hashtbl.create 16 in
  let bump name =
    Hashtbl.replace counts name
      (1 + (match Hashtbl.find_opt counts name with Some n -> n | None -> 0))
  in
  let rec walk t =
    match t with
    | TLocated (_, t) -> walk t
    | TVar v -> (
        match perform_marker_name v with
        | Some name -> bump name
        | None -> ())
    | TValue _ | TError _ -> ()
    | TLet (_, e, b) ->
        walk e;
        walk b
    | TLetCont (_, _, c, a) ->
        walk c;
        walk a
    | TApp (f, args) ->
        walk f;
        List.iter walk args
    | TContApp (_, args) -> List.iter walk args
    | TPrimApp (_, args, _) -> List.iter walk args
    | TIf (c, t, e) ->
        walk c;
        walk t;
        walk e
    | TSelect (e, _) -> walk e
    | TConstr (_, fields) -> List.iter walk fields
    | TCase (s, branches) -> walk s; List.iter walk branches
    | THalt t -> walk t
  in
  walk term;
  counts

(** Saturating arithmetic: expansions routinely exceed [max_int]
    terms, and the diagnostic must never raise. *)
let sat_cap = 1_000_000_000

let sat_add a b = min sat_cap (a + b)

let sat_mul a b = if a = 0 || b = 0 then 0 else min sat_cap (a * b)

type para_stat = { sites : int; own_size : int; pasted_size : int }

(** [paragraph_stats paragraph_names raw_bodies entry_stmts] computes
    per-paragraph [sites] and [pasted_size] over the stage-1 bodies.
    Returns the stats in paragraph order plus a [converged] flag
    (false when a PERFORM cycle kept the fixed point moving past its
    iteration cap — the pipeline still rejects such programs). *)
let paragraph_stats paragraph_names raw_bodies entry_stmts =
  let names = List.map fst raw_bodies in
  let n = List.length names in
  let occ_of name =
    match List.assoc_opt name raw_bodies with
    | Some body -> marker_occurrences body
    | None -> Hashtbl.create 0
  in
  (* Lane 86 r28 (review r26 B1c): the fixpoint below looks every
     paragraph up in every iteration (4n iterations over n names with
     two n-folds each). Association-list scans with string comparison
     made a 120-member cycle take 23 s; hash tables keep the same
     counts in well under a second. *)
  let occ_tables =
    let tbl = Hashtbl.create (max 16 n) in
    List.iter (fun name -> Hashtbl.replace tbl name (occ_of name)) names;
    tbl
  in
  let occ_in name target =
    match Hashtbl.find_opt occ_tables name with
    | None -> 0
    | Some t -> (
        match Hashtbl.find_opt t target with Some c -> c | None -> 0)
  in
  let entry_occs = direct_sites_in_stmts paragraph_names entry_stmts in
  let entry_occ target =
    match Hashtbl.find_opt entry_occs target with
    | Some c -> c
    | None -> 0
  in
  (* Loop-invariant: body sizes never change across fixpoint
     iterations — count each body once (the per-iteration recount
     cost as much as the scans it sat beside). *)
  let own_sizes =
    let tbl = Hashtbl.create (max 16 n) in
    List.iter
      (fun name ->
        let size =
          match List.assoc_opt name raw_bodies with
          | Some body -> cps_node_count body
          | None -> 0
        in
        Hashtbl.replace tbl name size)
      names;
    tbl
  in
  let own name =
    match Hashtbl.find_opt own_sizes name with Some s -> s | None -> 0
  in
  (* Fixed point over both equations at once. DAG call graphs converge
     to the exact counts; cycles keep growing and are cut off by the
     same iteration budget shape the substitution loop uses. *)
  let max_iters = max 4 (4 * n) in
  let sites = Hashtbl.create (max 16 n) in
  let pasted = Hashtbl.create (max 16 n) in
  List.iter
    (fun name ->
      Hashtbl.replace sites name 0;
      Hashtbl.replace pasted name (own name))
    names;
  let converged = ref true in
  let iter = ref 0 in
  let changed = ref true in
  while !changed && !iter < max_iters do
    changed := false;
    incr iter;
    List.iter
      (fun name ->
        let s =
          List.fold_left
            (fun acc caller ->
              sat_add acc
                (sat_mul
                   (Hashtbl.find sites caller)
                   (occ_in caller name)))
            (entry_occ name) names
        in
        if s <> Hashtbl.find sites name then begin
          Hashtbl.replace sites name s;
          changed := true
        end;
        let p =
          List.fold_left
            (fun acc callee ->
              sat_add acc
                (sat_mul (occ_in name callee) (Hashtbl.find pasted callee)))
            (own name) names
        in
        if p <> Hashtbl.find pasted name then begin
          Hashtbl.replace pasted name p;
          changed := true
        end)
      names
  done;
  if !changed then converged := false;
  let stats =
    List.map
      (fun name ->
        ( name,
          {
            sites = Hashtbl.find sites name;
            own_size = own name;
            pasted_size = Hashtbl.find pasted name;
          } ))
      names
  in
  (stats, !converged)

(** Print one stderr line per punted paragraph when
    [CABOL_DEBUG_PERFORM_PUNTS=1]. No output otherwise — successful
    compiles stay silent (user ruling 25), so the shipping-budget
    fallback to pasting never leaks a diagnostic. *)
let maybe_report_punts punts =
  match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_PERFORM_PUNTS" with
  | Some "1" -> (
      try
        List.iter
          (fun (name, reason) ->
            Printf.eprintf "cabol-perform-punt para=%s reason=%s\n%!" name
              reason)
          punts
      with _ -> ())
  | _ -> ()

(** Print one stderr line per paragraph when
    [CABOL_DEBUG_PERFORM_SIZES=1]. No output otherwise. *)
let maybe_report_paragraph_sizes ~paragraph_names ~raw_bodies ~entry_stmts =
  match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_PERFORM_SIZES" with
  | Some "1" -> (
      try
        let stats, converged =
          paragraph_stats paragraph_names raw_bodies entry_stmts
        in
        List.iter
          (fun (name, st) ->
            Printf.eprintf
              "cabol-perform-size para=%s sites=%d own=%d pasted=%d%s\n%!"
              name st.sites st.own_size st.pasted_size
              (if converged then "" else " cyclic"))
          stats
      with _ -> ())
  | _ -> ()

(** PERFORM dispatcher WITH rest threading (#157). [rest_stmts] are
    the statements that follow the PERFORM in the enclosing list.
    PerformVarying / PerformUntil splice [rest_stmts] inside their
    fix-combinator lambda so accumulator parameters shadow outer
    bindings. PerformParagraph / PerformThru fall back to the
    no-rest path — paragraph splicing already preserves mutations
    via [substitute_paragraph_markers]'s use of
    [replace_terminal_unit].

    [tail_stmts]/[cps_rest] carry a function body's tail continuation
    (its return application) through the rest: a loop that ends the
    rest exits through the caller continuation instead of VUnit, so a
    rejecting continuation still runs after a loop-ending function.
    Loop bodies keep [transform_stmts] (mid-function exits keep
    sequencing); only the rest is tail-transformed. *)
let transform_perform_stmt_with_rest (transform_stmts : transform_stmts_fn)
    ?(tail_stmts : transform_stmts_fn option) ?(cps_rest : term option)
    ?site ctx ~rest_stmts = function
  | (PerformParagraph para as perform) ->
      (* Mutations inside the paragraph splice through
         [replace_terminal_unit] when the marker is resolved. So
         sequencing the marker with the rest preserves persistence.
         Lane 76 r8 (rule 2): the performed code's effect applies to
         the caller's state before the rest lowers — every name it
         may write (transitively) is Unknown for the rest. *)
      lane76_invalidate_perform_writes ctx ?site perform;
      let rest_term =
        if rest_stmts = [] then mk_value VUnit
        else
          (* R1: the rest lowers inline (paragraph variant). *)
          (match tail_stmts with Some f -> f | None -> transform_stmts)
            ctx rest_stmts
      in
      Utils.CpsPatterns.sequence [locate_marker site para; rest_term]
  | (PerformThru { from_para; to_para } as perform) ->
      (* Lane 76 r8 (rule 2): as above, for the whole THRU range. *)
      lane76_invalidate_perform_writes ctx ?site perform;
      let thru_term = transform_perform_thru ctx ?site from_para to_para in
      let rest_term =
        if rest_stmts = [] then mk_value VUnit
        else
          (* R1: the rest lowers inline (thru variant). *)
          (match tail_stmts with Some f -> f | None -> transform_stmts)
            ctx rest_stmts
      in
      Utils.CpsPatterns.sequence [thru_term; rest_term]
  | PerformVarying { varying; from; by; until; body } ->
      transform_perform_varying transform_stmts ?tail_stmts ctx
        ~rest_stmts ?cps_rest varying from by until body
  | PerformUntil { until; body } ->
      transform_perform_until transform_stmts ?tail_stmts ctx ~rest_stmts
        ?cps_rest until body
  | PerformVaryingMap { key_var; value_var; map_name; body } ->
      transform_perform_varying_map transform_stmts ?tail_stmts ctx
        ~rest_stmts ?cps_rest ~key_var ~value_var ~map_name body
  | PerformTimes { count; body } ->
      transform_perform_times transform_stmts ?tail_stmts ctx
        ~rest_stmts ?cps_rest count body
  | PerformTestAfter inner -> (
      (* Lane 44 r7 (G1): see [transform_perform_stmt]. *)
      match inner with
      | PerformVarying { varying; from; by; until; body } ->
          transform_perform_varying transform_stmts ?tail_stmts ctx
            ~rest_stmts ?cps_rest ~test_after:true varying from by
            until body
      | PerformUntil { until; body } ->
          transform_perform_until transform_stmts ?tail_stmts ctx
            ~rest_stmts ?cps_rest ~test_after:true until body
      | PerformVaryingMap _ ->
          Error.raise (UnsupportedPattern
            "WITH TEST AFTER is not supported for PERFORM VARYING ... \
             IN ... (MAP) loops: the iteration has no UNTIL test to \
             defer; use WITH TEST BEFORE")
      | PerformTimes _ | PerformTestAfter _ | PerformParagraph _ | PerformThru _ ->
          Error.raise (UnsupportedPattern
            "WITH TEST AFTER wraps an inline PERFORM VARYING or \
             PERFORM UNTIL loop"))

(* {1 Shared-function hybrid (DEBT-D9 step 2)}

    A paragraph becomes ONE shared function iff it is reached from at
    least two PERFORM sites AND its fully pasted size exceeds
    [default_call_budget] CPS nodes. Every other paragraph is pasted
    exactly as today, through the same code path, so programs under
    the budget keep byte-identical UPLC.

    A function paragraph takes every WORKING-STORAGE variable it reads
    or writes (transitively) as value parameters — same-name lambda
    binders, so the proven loop-accumulator shadowing applies — and
    returns every variable it writes (transitively) through its return
    continuation, rebound at the call site to the same names. A
    closure never reads a WS variable from its definition site:
    references that would resolve to outer bindings are shadowed by
    the parameters.

    Test-only override [CABOL_DEBUG_PERFORM_CALL_BUDGET=<n>] replaces
    the budget (n=0: every paragraph reached from two or more sites
    becomes a function). Like [CABOL_DEBUG_UPLC_DISABLE]
    (src/uplc/optimize.ml) it is default-off and must not change
    default output. *)

(** Hybrid PERFORM budget in CPS nodes (measurement: lode/DEBT.md
    DEBT-D9; S=7000 sits 35% above the largest multi-site pasted
    paragraph of any program that compiles today (CU-044, 5185 nodes)
    and 26% below the smallest CU-229 paragraph that must be shared
    (FOLD-SPARSE-16, 9413 nodes)). *)
let default_call_budget = 7000

(** Maximum CPS nodes in one shared-function body. Sequential
    statements nest about one UPLC level each, and the fixed
    evaluator's parser refuses terms deeper than 1024 — a limit the
    pasted form also hits on long unfoldable sequences (a
    pre-existing backend property), but which function sharing must
    not introduce on sources the old form compiled (constant folding
    used to erase them; function parameters are opaque to the
    folder). Bodies above this size are split into sequential helper
    functions with the same parameters and results, so no single
    lambda exceeds the depth limit. 1500 nodes is roughly 250
    statements — about a quarter of the limit, leaving headroom for
    the preamble, call nesting, and denser-than-average statements. *)
let function_body_chunk_nodes = 1500

(** Maximum control nesting depth allowed inside one top-level
    statement of a shared-function candidate (F10). The fixed
    evaluator's parser refuses terms deeper than 1024; half of that
    leaves headroom for the function/call wrapping around the
    statement. A paragraph with deeper nesting in one statement stays
    pasted. *)
let single_statement_depth_limit = 512

(** Bulk and control depth of CABOL statements (F10). A function body
    splits only across top-level statements — one statement's chunk is
    emitted as-is — so [stmt_bulk] counts the leaf statements nested
    inside one statement and the deepest control nesting below it.
    PERFORM expansions are excluded from the leaf count: the repair
    fixpoint in [select_functions] promotes or punts those (a call
    shrinks them to site size). Coverage mirrors
    [direct_sites_in_stmts] so every statement form that can nest
    statements is counted. *)
let rec stmt_bulk (s : statement node) : int * int =
  let opt o =
    match o with Some ss -> stmts_bulk ss | None -> (0, 0)
  in
  let deeper (l, d) = (l + 1, d + 1) in
  let join a b =
    let la, da = a in
    let lb, db = b in
    (la + lb, max da db)
  in
  match s.node with
  | PerformStmt (PerformParagraph _ | PerformThru _) -> (1, 0)
  | PerformStmt
      (PerformVarying { body; _ } | PerformUntil { body; _ }
      | PerformVaryingMap { body; _ } | PerformTimes { body; _ }) ->
      deeper (stmts_bulk body)
  | PerformStmt (PerformTestAfter inner) -> (
      (* Lane 44 r7 (G1): bulk counts the wrapped loop's body. *)
      match inner with
      | PerformVarying { body; _ } | PerformUntil { body; _ }
      | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
          deeper (stmts_bulk body)
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> (1, 0))
  | IfStmt { then_stmts; else_stmts; _ } ->
      deeper (join (stmts_bulk then_stmts) (opt else_stmts))
  | EvaluateStmt { when_clauses; when_other; _ } ->
      deeper
        (List.fold_left
           (fun acc (_, ss) -> join acc (stmts_bulk ss))
           (opt when_other) when_clauses)
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      deeper
        (List.fold_left
           (fun acc arm -> join acc (stmts_bulk arm.arm_stmts))
           (opt when_other) arms)
  | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
      deeper
        (List.fold_left
           (fun acc (_, ss) -> join acc (stmts_bulk ss))
           (stmts_bulk at_end) when_clauses)
  | SearchStmt (SearchAll { at_end; when_clause = (_, ss); _ }) ->
      deeper (join (stmts_bulk at_end) (stmts_bulk ss))
  | AddStmt { on_size_error; not_on_size_error; _ }
  | SubtractStmt { on_size_error; not_on_size_error; _ }
  | ComputeStmt { on_size_error; not_on_size_error; _ } ->
      deeper (join (opt on_size_error) (opt not_on_size_error))
  | _ -> (1, 0)

and stmts_bulk ss =
  List.fold_left
    (fun acc s ->
      let l, d = stmt_bulk s in
      let la, da = acc in
      (la + l, max da d))
    (0, 0) ss

let call_budget () =
  match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_PERFORM_CALL_BUDGET" with
  | None -> default_call_budget
  | Some s -> (
      match int_of_string_opt (String.trim s) with
      | Some n when n >= 0 -> n
      | _ -> default_call_budget)

(** Transitive WORKING-STORAGE writes per paragraph: direct writes
    ([collect_body_mutations], which already maps SET 88 names to
    their parents) plus everything the paragraph's callees write.
    Iterated to a fixpoint; cycle members are lowered as one recursive
    function per SCC, so this map covers them like any other
    paragraph. *)
let transitive_writes paragraph_names para_stmts condition_values =
  let direct name =
    match List.assoc_opt name para_stmts with
    | Some stmts ->
        (* Lane 86: a shared paragraph function must return every name
           its body writes, including ON/NOT ON SIZE ERROR handler
           writes (which lower and bind since lane 86); otherwise the
           pasted path and the shared path disagree after PERFORM. *)
        collect_body_mutations ~condition_values ~include_handler_bodies:true
          stmts
    | None -> []
  in
  let names = List.map fst para_stmts in
  let callees name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> direct_callees paragraph_names stmts
    | None -> []
  in
  let writes = Hashtbl.create (max 16 (List.length names)) in
  List.iter (fun n -> Hashtbl.replace writes n (direct n)) names;
  let max_iters = max 4 (4 * List.length names) in
  let iter = ref 0 in
  let changed = ref true in
  while !changed && !iter < max_iters do
    changed := false;
    incr iter;
    List.iter
      (fun name ->
        let cur = Hashtbl.find writes name in
        let add =
          List.concat_map
            (fun c ->
              match Hashtbl.find_opt writes c with
              | Some w -> w
              | None -> [])
            (callees name)
        in
        let merged = List.sort_uniq String.compare (cur @ add) in
        if merged <> cur then begin
          Hashtbl.replace writes name merged;
          changed := true
        end)
      names
  done;
  writes

(** Lane 65 (ITEM A): transitive SEARCH stepped-index updates per
    paragraph — every spelling the lowering's unrolled position
    TLets bind, for SEARCH statements anywhere in the paragraph
    body (nested IF/EVALUATE/SEARCH arms included — lane 65 r2 B3:
    WHEN/AT END arms and PERFORM TIMES/TestAfter bodies too), plus
    everything callees update. Iterated to a fixpoint like
    [transitive_writes]; cycle members are lowered as one recursive
    function per SCC, so this map covers them like any other
    paragraph. A shared function returns these through
    its continuation alongside [results] writes, so post-call index
    reads match the pasted form (which splices the rest inside the
    position TLets). Unlike [transitive_writes] this never feeds
    loop-accumulator threading: indices are iteration rebinds, and
    every return-continuation site sits inside the position TLets
    (or reads the entry parameter), so the names are always bound
    at the return application. *)
let transitive_search_indices ~ctx paragraph_names para_stmts =
  let rec walk_ss acc = function
    | [] -> acc
    | (s : Cabol_common.Ast.statement Cabol_common.Ast.node) :: rest ->
        walk_ss (walk_stmt acc s) rest
  and walk_stmt acc s =
    match s.Cabol_common.Ast.node with
    | Cabol_common.Ast.SearchStmt
        (Cabol_common.Ast.SearchBasic
           { table_name; varying; at_end; when_clauses }) ->
        (* Lane 65 r2 (B3): a SEARCH nested in a WHEN/AT END arm
           steps its indices too — recurse into every arm body,
           mirroring [direct_sites_in_stmts]. *)
        let acc = walk_ss acc at_end in
        let acc =
          List.fold_left
            (fun a (_, ss) -> walk_ss a ss)
            acc when_clauses
        in
        Transform_expr.search_stepped_indices ctx table_name varying
        @ acc
    | Cabol_common.Ast.SearchStmt
        (Cabol_common.Ast.SearchAll { table_name; at_end; when_clause }) ->
        (* Lane 65 r2 (B3): as above for SEARCH ALL. *)
        let _, ss = when_clause in
        let acc = walk_ss (walk_ss acc at_end) ss in
        Transform_expr.search_stepped_indices ctx table_name None @ acc
    | Cabol_common.Ast.PerformStmt
        (Cabol_common.Ast.PerformVarying { body; _ }
        | Cabol_common.Ast.PerformUntil { body; _ }
        | Cabol_common.Ast.PerformVaryingMap { body; _ }
        | Cabol_common.Ast.PerformTimes { body; _ }) ->
        walk_ss acc body
    | Cabol_common.Ast.PerformStmt (Cabol_common.Ast.PerformTestAfter inner) -> (
        (* Lane 65 r2 (B3): the wrapper is transparent — mirror
           [direct_sites_in_stmts]. *)
        match inner with
        | Cabol_common.Ast.PerformVarying { body; _ }
        | Cabol_common.Ast.PerformUntil { body; _ }
        | Cabol_common.Ast.PerformVaryingMap { body; _ }
        | Cabol_common.Ast.PerformTimes { body; _ } ->
            walk_ss acc body
        | Cabol_common.Ast.PerformTestAfter _
        | Cabol_common.Ast.PerformParagraph _
        | Cabol_common.Ast.PerformThru _ ->
            acc)
    | Cabol_common.Ast.IfStmt { then_stmts; else_stmts; _ } ->
        let acc = walk_ss acc then_stmts in
        (match else_stmts with Some es -> walk_ss acc es | None -> acc)
    | Cabol_common.Ast.EvaluateStmt { when_clauses; when_other; _ } ->
        let acc =
          List.fold_left (fun a (_, ss) -> walk_ss a ss) acc when_clauses
        in
        (match when_other with Some ss -> walk_ss acc ss | None -> acc)
    | Cabol_common.Ast.EvaluateMatchingStmt { arms; when_other; _ } ->
        let acc =
          List.fold_left
            (fun a arm -> walk_ss a arm.Cabol_common.Ast.arm_stmts)
            acc arms
        in
        (match when_other with Some ss -> walk_ss acc ss | None -> acc)
    | Cabol_common.Ast.AddStmt { on_size_error; not_on_size_error; _ }
    | Cabol_common.Ast.SubtractStmt { on_size_error; not_on_size_error; _ }
    | Cabol_common.Ast.ComputeStmt { on_size_error; not_on_size_error; _ }
      ->
        let opt a = function Some ss -> walk_ss a ss | None -> a in
        opt (opt acc on_size_error) not_on_size_error
    | _ -> acc
  in
  let direct name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> walk_ss [] stmts
    | None -> []
  in
  let names = List.map fst para_stmts in
  let callees name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> direct_callees paragraph_names stmts
    | None -> []
  in
  let indices = Hashtbl.create (max 16 (List.length names)) in
  List.iter (fun n -> Hashtbl.replace indices n (direct n)) names;
  let max_iters = max 4 (4 * List.length names) in
  let iter = ref 0 in
  let changed = ref true in
  while !changed && !iter < max_iters do
    changed := false;
    incr iter;
    List.iter
      (fun name ->
        let cur = Hashtbl.find indices name in
        let add =
          List.concat_map
            (fun c ->
              match Hashtbl.find_opt indices c with
              | Some w -> w
              | None -> [])
            (callees name)
        in
        let merged = List.sort_uniq String.compare (cur @ add) in
        if merged <> cur then begin
          Hashtbl.replace indices name merged;
          changed := true
        end)
      names
  done;
  indices

(** Strongly connected components of the PERFORM call graph (Tarjan,
    exact paragraph-name spelling, matching [substitute_paragraph_markers]
    and [direct_callees]). Each SCC is sorted by name; the list is in
    reverse topological order (a component's callees come first).
    A non-trivial SCC (two or more members, or one member with a
    self edge) is a PERFORM cycle: its members are lowered through the
    shared call/return path with real recursion (one [fix] per SCC,
    WORKING-STORAGE threaded as state) instead of pasting, so the
    substitution fixed point never sees a cycle. Trivial SCCs behave
    exactly as today. *)
let scc_paragraphs paragraph_names para_stmts =
  let callees name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> direct_callees paragraph_names stmts
    | None -> []
  in
  let names = List.sort_uniq String.compare (List.map fst para_stmts) in
  let index = Hashtbl.create (max 16 (List.length names)) in
  let low = Hashtbl.create (max 16 (List.length names)) in
  let on_stack = Hashtbl.create (max 16 (List.length names)) in
  let stack = ref [] in
  let next = ref 0 in
  let sccs = ref [] in
  let rec strongconnect v =
    Hashtbl.replace index v !next;
    Hashtbl.replace low v !next;
    incr next;
    stack := v :: !stack;
    Hashtbl.replace on_stack v true;
    List.iter
      (fun w ->
        if not (Hashtbl.mem index w) then begin
          strongconnect w;
          Hashtbl.replace low v
            (min (Hashtbl.find low v) (Hashtbl.find low w))
        end
        else if Hashtbl.find on_stack w then
          Hashtbl.replace low v
            (min (Hashtbl.find low v) (Hashtbl.find index w)))
      (List.sort_uniq String.compare (callees v));
    if Hashtbl.find low v = Hashtbl.find index v then begin
      let comp = ref [] in
      let stop = ref false in
      while not !stop do
        match !stack with
        | [] -> stop := true
        | w :: rest ->
            stack := rest;
            Hashtbl.replace on_stack w false;
            comp := w :: !comp;
            if w = v then stop := true
      done;
      sccs := List.sort_uniq String.compare !comp :: !sccs
    end
  in
  List.iter
    (fun v -> if not (Hashtbl.mem index v) then strongconnect v)
    names;
  (* Tarjan emits sinks first; reverse for callers-first source order
     determinism (names already sorted, so this is stable). *)
  List.rev !sccs

(** True iff [name] is in a non-trivial SCC: a PERFORM cycle member.
    Multi-member components are always cycles; a singleton is a cycle
    member only with a self edge ([has_self_edge]). *)
let is_cycle_member sccs ~has_self_edge name =
  List.exists
    (fun comp ->
      List.mem name comp
      && (List.length comp > 1 || has_self_edge name))
    sccs

(** Lambda-aware free variables of a body ([TApp (VBuiltin "lambda",
    [TVar p; b])] binds [p], as do [TLet] and [TLetCont]). *)
let body_free_vars term =
  (* Lane 86 r32 (review r30 B4): memoized ([abs_free_body]); same set
     ([VarSet.t] is [Set.Make (String).t]). *)
  abs_free_body term

(** Sorted free-variable list (for the interface; sets do not cross
    it). *)
let body_free_vars_list term =
  let module S = Set.Make (String) in
  S.elements (body_free_vars term)

(** True iff [v] occurs free in [term] (binder-aware, as above). *)
let uses_var v term =
  let module S = Set.Make (String) in
  S.mem v (body_free_vars term)

(** Direct reads of a stage-1 body: free variables minus perform
    markers (not values) minus the excluded names (LINKAGE field-chain
    roots, REDEFINES spellings, 88 spellings — same exclusions as
    [function_params]). These are the paragraph's own reads; reads of
    its callees are invisible here (a marker carries none of them) and
    join through [transitive_reads]. *)
let direct_body_reads ~ctx raw_body =
  let module S = Set.Make (String) in
  let free = body_free_vars raw_body in
  let free = S.filter (fun v -> perform_marker_name v = None) free in
  let linkage = linkage_declared_names ctx in
  let conds = condition_spellings ctx in
  let redefs = List.map fst ctx.Transform_context.redefines in
  let mem_ident v vs =
    List.exists (fun u -> Transform_expr.same_ident u v) vs
  in
  let excluded v =
    mem_ident v linkage || mem_ident v conds || mem_ident v redefs
  in
  S.elements (S.filter (fun v -> not (excluded v)) free)

(** Transitive reads per paragraph: its own direct reads plus
    everything its callees read — through pasted callees (whose bodies
    splice inline) and selected callees (whose reads must arrive as
    call-site values) alike. Iterated to a fixpoint exactly like
    [transitive_writes]; cycle members are lowered as one recursive
    function per SCC, so this map covers them like any other
    paragraph. *)
let transitive_reads paragraph_names para_stmts raw_bodies ctx =
  let direct name =
    match List.assoc_opt name raw_bodies with
    | Some body -> direct_body_reads ~ctx body
    | None -> []
  in
  let names = List.map fst para_stmts in
  let callees name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> direct_callees paragraph_names stmts
    | None -> []
  in
  let reads = Hashtbl.create (max 16 (List.length names)) in
  List.iter (fun n -> Hashtbl.replace reads n (direct n)) names;
  let max_iters = max 4 (4 * List.length names) in
  let iter = ref 0 in
  let changed = ref true in
  while !changed && !iter < max_iters do
    changed := false;
    incr iter;
    List.iter
      (fun name ->
        let cur = Hashtbl.find reads name in
        let add =
          List.concat_map
            (fun c ->
              match Hashtbl.find_opt reads c with
              | Some r -> r
              | None -> [])
            (callees name)
        in
        let merged = List.sort_uniq String.compare (cur @ add) in
        if merged <> cur then begin
          Hashtbl.replace reads name merged;
          changed := true
        end)
      names
  done;
  reads

(** Every identifier mentioned anywhere in a statement list, with the
    subscripted positions split out: operands (either side),
    conditions, destinations, counters, keys, call arguments, and
    every other identifier position — a superset of true reads.
    PERFORM targets are paragraph names, not values, and are excluded
    structurally; locally-bound names (loop counters, arm binds,
    SEARCH indexes) are included — harmless, since inner binders
    still shadow parameters structurally. Used to compute transitive
    LINKAGE reads, where the CPS level only shows preamble-rooted
    field chains that name no leaf.

    Lane 62 (round 2): the array/table position of a subscripted
    access ([OpArrayAccess]'s array, [OpQualifiedArray]'s field) is
    NOT an ordinary mention — the read resolves through the enclosing
    table chain with an index and never needs a leaf binder — so it
    is collected in the second component only (indices still read
    their own names ordinarily; the qualifier stays an ordinary
    mention). A K_table leaf seen only in such positions stays out of
    the shared-function capture; everything else keeps a parameter
    exactly as before. *)
let mentioned_identifier_occurrences statements =
  let subscripted = ref [] in
  let rec operands acc = function
    | [] -> acc
    | op :: rest -> operands (one_op acc op) rest
  and one_op acc = function
    | OpIdentifier id -> id :: acc
    | OpQualified (f, r) -> f :: r :: acc
    | OpQualifiedMulti (f, rs) -> f :: rs @ acc
    | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ -> acc
    | OpArrayAccess (arr, idxs) ->
        subscripted := arr :: !subscripted;
        operands acc idxs
    | OpQualifiedArray (f, r, idxs) ->
        subscripted := f :: !subscripted;
        operands (r :: acc) idxs
    | OpFunctionCall (_, args) -> operands acc args
  and arith acc = function
    | AEOperand o -> one_op acc o
    | AEBinary (l, _, r) -> arith (arith acc l.node) r.node
    | AELengthOf id -> id :: acc
  and cond acc = function
    | CondCompare (l, _, r) -> arith (arith acc l.node) r.node
    | CondIdentifier (id, _) -> id :: acc
    | CondQualified (cn, f, r) -> cn :: f :: r :: acc
    | CondContains (a, b) -> a :: b :: acc
    | CondContainsOp (a, o) -> one_op (a :: acc) o
    | CondIn (o, a) -> one_op (a :: acc) o
    | CondNot c -> cond acc c.node
    | CondAnd (a, b) -> cond (cond acc a.node) b.node
    | CondOr (a, b) -> cond (cond acc a.node) b.node
    | CondTrue | CondFalse -> acc
  and voc acc = function
    | ValueCond o -> one_op acc o
    | Condition c -> cond acc c.node
    | RangeCond (a, b) -> one_op (one_op acc a) b
  and validate acc = function
    | ValidateSignature id -> id :: acc
    | ValidateSignatureThreshold t ->
        let acc = t.threshold_signers @ acc in
        let acc =
          match t.threshold_present_flags with
          | Some ids -> ids @ acc
          | None -> acc
        in
        one_op acc t.threshold_at_least
    | ValidateTimeAfter id -> id :: acc
    | ValidateTimeBefore id -> id :: acc
    | ValidateRangeEndAfter id -> id :: acc
  and assrt acc = function
    | AssertWithReason (a, _) -> assrt acc a
    | AssertOutputHasValue (_, id) -> id :: acc
    | AssertOutputAtScriptHash (_, id) -> id :: acc
    | AssertOutputDatumConstr (_, _, args) -> operands acc args
    | AssertOutputHasDatum (_, id) -> id :: acc
    | AssertOutputDatumFrom (_, id, repls) ->
        List.fold_left
          (fun a r -> one_op (r.replace_field :: a) r.replace_value)
          (id :: acc) repls
    | AssertOutputMatches (_, id) -> id :: acc
    | AssertMintedValue id -> id :: acc
    | AssertTxInputAtScriptHash id -> id :: acc
    | AssertContinuingOutput (_, id, clauses) ->
        List.fold_left continuing (id :: acc) clauses
  and continuing acc = function
    | ContinuingCount o -> one_op acc o
    | ContinuingDatumConstr (_, args) -> operands acc args
    | ContinuingDatumFrom (id, repls) ->
        List.fold_left
          (fun a r -> one_op (r.replace_field :: a) r.replace_value)
          (id :: acc) repls
    | ContinuingValue (a, b, c) -> one_op (one_op (one_op acc a) b) c
  and stmt acc s =
    match s.node with
    | IfStmt { condition; then_stmts; else_stmts } ->
        let acc = cond acc condition.node in
        let acc = stmts acc then_stmts in
        (match else_stmts with
        | Some ss -> stmts acc ss
        | None -> acc)
    | EvaluateStmt { expr; when_clauses; when_other } ->
        let acc =
          List.fold_left
            (fun a (v, ss) -> stmts (voc a v.node) ss)
            (expr :: acc) when_clauses
        in
        (match when_other with Some ss -> stmts acc ss | None -> acc)
    | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
        let acc =
          List.fold_left
            (fun a arm -> stmts (arm.arm_binds @ a) arm.arm_stmts)
            (scrutinee :: acc) arms
        in
        (match when_other with Some ss -> stmts acc ss | None -> acc)
    | PerformStmt (PerformParagraph _) -> acc
    | PerformStmt (PerformThru _) -> acc
    | PerformStmt (PerformVarying { varying; from; by; until; body }) ->
        stmts
          (cond (one_op (one_op (varying :: acc) from.node) by.node) until.node)
          body
    | PerformStmt (PerformUntil { until; body }) ->
        stmts (cond acc until.node) body
    | PerformStmt
        (PerformVaryingMap { key_var; value_var; map_name; body }) ->
        stmts (map_name :: key_var :: value_var :: acc) body
    | PerformStmt (PerformTimes { count; body }) ->
        (* Lane 44 r7 (G1): the count is a read like FROM/BY. *)
        stmts (one_op acc count.node) body
    | PerformStmt (PerformTestAfter inner) -> (
        (* Lane 44 r7 (G1): the wrapper is transparent. *)
        match inner with
        | PerformVarying { varying; from; by; until; body } ->
            stmts
              (cond (one_op (one_op (varying :: acc) from.node) by.node)
                 until.node)
              body
        | PerformUntil { until; body } -> stmts (cond acc until.node) body
        | PerformVaryingMap { key_var; value_var; map_name; body } ->
            stmts (map_name :: key_var :: value_var :: acc) body
        | PerformTimes { count; body } -> stmts (one_op acc count.node) body
        | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> acc)
    | MoveStmt (s, d) -> one_op (one_op acc s.node) d
    | MoveDisclosureStmt (s, d) -> one_op (one_op acc s.node) d
    | MoveCorresponding (src, dst, _) -> src :: dst :: acc
    | AddStmt { source; dest; on_size_error; not_on_size_error; _ } ->
        opt_stmts
          (opt_stmts (one_op (one_op acc source.node) dest) on_size_error)
          not_on_size_error
    | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
        opt_stmts
          (opt_stmts (one_op (one_op acc source.node) dest) on_size_error)
          not_on_size_error
    | ComputeStmt { dest; extra_dests; expr; on_size_error;
                    not_on_size_error; _ } ->
        opt_stmts
          (opt_stmts
             (arith (dest :: extra_dests @ acc) expr.node)
             on_size_error)
          not_on_size_error
    | InspectStmt { target; tallying; for_what } ->
        (match for_what with
        | InspectIdentifier id | InspectAnyAsset id | InspectAll id ->
            id :: target :: tallying :: acc)
    | InspectReplacingStmt { target; replacing = _; search; replacement } ->
        one_op (one_op (target :: acc) search) replacement
    | ValidateStmt v -> validate acc v
    | AssertStmt a -> assrt acc a
    | RejectStmt _ -> acc
    | RejectTransactionStmt _ -> acc
    | GobackStmt ret -> (match ret with Some o -> one_op acc o | None -> acc)
    | AcceptStmt -> acc
    | DisplayStmt o -> one_op acc o
    | StringStmt s ->
        let acc =
          List.fold_left
            (fun a (o, d) ->
              match d with
              | Some (DelimitedBy o2) -> one_op (one_op a o) o2
              | _ -> one_op a o)
            acc s.sources
        in
        let acc = s.target :: acc in
        (match s.string_pointer with Some p -> p :: acc | None -> acc)
    | UnstringStmt u ->
        let acc = one_op acc u.source in
        let acc = operands acc u.delimiters in
        let acc = u.targets @ acc in
        let acc =
          match u.unstring_pointer with Some p -> p :: acc | None -> acc
        in
        (match u.tallying with Some t -> t :: acc | None -> acc)
    | SetStmt (SetIndex (id, o)) -> one_op (id :: acc) o
    | SetStmt (SetCondition (id, _)) -> id :: acc
    | SearchStmt (SearchBasic { table_name; varying; at_end; when_clauses }) ->
        let acc =
          match varying with Some v -> v :: acc | None -> acc
        in
        List.fold_left
          (fun a (c, ss) -> stmts (cond a c.node) ss)
          (stmts (table_name :: acc) at_end)
          when_clauses
    | SearchStmt (SearchAll { table_name; at_end; when_clause }) ->
        let c, ss = when_clause in
        stmts (stmts (cond (table_name :: acc) c.node) ss) at_end
    | CallStmt c ->
        let acc =
          match c.call_target with
          | CallLiteral _ -> acc
          | CallIdentifier id -> id :: acc
        in
        let acc = operands acc c.using_params in
        (match c.returning with Some id -> id :: acc | None -> acc)
    | ExitCircuitStmt | ExitPerformStmt | ExitPerformCycleStmt
    | ContinueStmt ->
        acc
  and stmts acc = function
    | [] -> acc
    | s :: rest -> stmts (stmt acc s) rest
  and opt_stmts acc = function
    | Some ss -> stmts acc ss
    | None -> acc
  in
  ( List.sort_uniq String.compare (stmts [] statements),
    List.sort_uniq String.compare !subscripted )

(** Ordinary (non-subscripted-position) mentions; the historical
    single-list view over [mentioned_identifier_occurrences]. *)
let mentioned_identifiers statements =
  fst (mentioned_identifier_occurrences statements)

(** Names occurring as the array/table position of a subscripted
    access; the second view over [mentioned_identifier_occurrences]. *)
let mentioned_array_positions statements =
  snd (mentioned_identifier_occurrences statements)

(** Transitive mentions per paragraph (authored spellings): its own
    mentioned identifiers plus everything its callees mention,
    through pasted and selected callees alike. Iterated to a fixpoint
    exactly like [transitive_writes]. *)
let transitive_mentions paragraph_names para_stmts =
  let direct name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> mentioned_identifiers stmts
    | None -> []
  in
  let names = List.map fst para_stmts in
  let callees name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> direct_callees paragraph_names stmts
    | None -> []
  in
  let mentions = Hashtbl.create (max 16 (List.length names)) in
  List.iter (fun n -> Hashtbl.replace mentions n (direct n)) names;
  let max_iters = max 4 (4 * List.length names) in
  let iter = ref 0 in
  let changed = ref true in
  while !changed && !iter < max_iters do
    changed := false;
    incr iter;
    List.iter
      (fun name ->
        let cur = Hashtbl.find mentions name in
        let add =
          List.concat_map
            (fun c ->
              match Hashtbl.find_opt mentions c with
              | Some r -> r
              | None -> [])
            (callees name)
        in
        let merged = List.sort_uniq String.compare (cur @ add) in
        if merged <> cur then begin
          Hashtbl.replace mentions name merged;
          changed := true
        end)
      names
  done;
  mentions

(** Transitive subscripted positions per paragraph (authored
    spellings): its own array/table positions plus everything its
    callees subscript, through pasted and selected callees alike.
    Iterated to a fixpoint exactly like [transitive_mentions]. *)
let transitive_array_positions paragraph_names para_stmts =
  let direct name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> mentioned_array_positions stmts
    | None -> []
  in
  let names = List.map fst para_stmts in
  let callees name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> direct_callees paragraph_names stmts
    | None -> []
  in
  let positions = Hashtbl.create (max 16 (List.length names)) in
  List.iter (fun n -> Hashtbl.replace positions n (direct n)) names;
  let max_iters = max 4 (4 * List.length names) in
  let iter = ref 0 in
  let changed = ref true in
  while !changed && !iter < max_iters do
    changed := false;
    incr iter;
    List.iter
      (fun name ->
        let cur = Hashtbl.find positions name in
        let add =
          List.concat_map
            (fun c ->
              match Hashtbl.find_opt positions c with
              | Some r -> r
              | None -> [])
            (callees name)
        in
        let merged = List.sort_uniq String.compare (cur @ add) in
        if merged <> cur then begin
          Hashtbl.replace positions name merged;
          changed := true
        end)
      names
  done;
  positions

(** Direct VARYING-counter introductions of a statement list (lane 69
    r10): the [varying] spelling of every PERFORM VARYING, including
    under a TEST AFTER wrapper. The traversal mirrors
    [direct_sites_in_stmts] so nesting coverage matches by
    construction; ordinary writes, SEARCH indices, MAP binders and
    size-error handlers introduce no counter and are not collected. *)
let direct_counters_in_stmts stmts =
  let rec stmts_walk acc ss = List.fold_left stmt_walk acc ss
  and opt_walk acc = function Some ss -> stmts_walk acc ss | None -> acc
  and stmt_walk acc (s : statement node) =
    match s.node with
    | PerformStmt (PerformVarying { varying; body; _ }) ->
        stmts_walk (varying :: acc) body
    | PerformStmt
        (PerformUntil { body; _ } | PerformVaryingMap { body; _ }
        | PerformTimes { body; _ }) ->
        stmts_walk acc body
    | PerformStmt (PerformTestAfter inner) -> (
        match inner with
        | PerformVarying { varying; body; _ } ->
            stmts_walk (varying :: acc) body
        | PerformUntil { body; _ } | PerformVaryingMap { body; _ }
        | PerformTimes { body; _ } ->
            stmts_walk acc body
        | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> acc)
    | PerformStmt (PerformParagraph _ | PerformThru _) -> acc
    | IfStmt { then_stmts; else_stmts; _ } ->
        opt_walk (stmts_walk acc then_stmts) else_stmts
    | EvaluateStmt { when_clauses; when_other; _ } ->
        opt_walk
          (List.fold_left (fun a (_, ss) -> stmts_walk a ss) acc when_clauses)
          when_other
    | EvaluateMatchingStmt { arms; when_other; _ } ->
        opt_walk
          (List.fold_left
             (fun a arm -> stmts_walk a arm.arm_stmts)
             acc arms)
          when_other
    | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
        List.fold_left
          (fun a (_, ss) -> stmts_walk a ss)
          (stmts_walk acc at_end) when_clauses
    | SearchStmt (SearchAll { at_end; when_clause = (_, ss); _ }) ->
        stmts_walk (stmts_walk acc at_end) ss
    | AddStmt { on_size_error; not_on_size_error; _ }
    | SubtractStmt { on_size_error; not_on_size_error; _ }
    | ComputeStmt { on_size_error; not_on_size_error; _ } ->
        opt_walk (opt_walk acc on_size_error) not_on_size_error
    | _ -> acc
  in
  stmts_walk [] stmts

(** Transitive VARYING-counter introductions per paragraph: its own
    direct counters plus everything its callees introduce, through
    pasted and selected callees alike. A pasted callee's loop splices
    into the shared body and binds its counter there, so the counter
    is body-local either way. Iterated to a fixpoint exactly like
    [transitive_mentions]. *)
let transitive_counters paragraph_names para_stmts =
  let direct name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> direct_counters_in_stmts stmts
    | None -> []
  in
  let names = List.map fst para_stmts in
  let callees name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> direct_callees paragraph_names stmts
    | None -> []
  in
  let counters = Hashtbl.create (max 16 (List.length names)) in
  List.iter (fun n -> Hashtbl.replace counters n (direct n)) names;
  let max_iters = max 4 (4 * List.length names) in
  let iter = ref 0 in
  let changed = ref true in
  while !changed && !iter < max_iters do
    changed := false;
    incr iter;
    List.iter
      (fun name ->
        let cur = Hashtbl.find counters name in
        let add =
          List.concat_map
            (fun c ->
              match Hashtbl.find_opt counters c with
              | Some r -> r
              | None -> [])
            (callees name)
        in
        let merged = List.sort_uniq String.compare (cur @ add) in
        if merged <> cur then begin
          Hashtbl.replace counters name merged;
          changed := true
        end)
      names
  done;
  counters

(** Parameters of a function paragraph: every name its raw body reads
    free (these resolve to definition-site or outer bindings, so they
    must be shadowed by parameters bound to call-site values), every
    name it reads transitively through its callees (a marker carries
    none of its callee's reads, so the caller's parameters must supply
    them), plus every variable it writes transitively (written names
    are bound inside the body, so a pure free-variables pass would
    miss write-only names — yet the call must pass their current
    values and the continuation must return them).

    Excluded: perform markers (not values), LINKAGE names (field
    chains stay valid inside the function), REDEFINES spellings
    (computed by extraction over their base, which is a parameter),
    and 88 spellings (mapped to their parent). Locally-bound names —
    fresh temporaries, match binds, SEARCH indexes bound inside the
    paragraph — are not free in the raw body, so they never enter;
    names bound at a call site but outside the paragraph (a caller's
    SEARCH index) are free and correctly become parameters. *)
let function_params ~ctx ~trans_writes ~trans_reads ~body_counters ~raw_body =
  let module S = Set.Make (String) in
  let free = body_free_vars raw_body in
  let free =
    S.filter (fun v -> perform_marker_name v = None) free
  in
  let linkage = linkage_declared_names ctx in
  let conds = condition_spellings ctx in
  let redefs = List.map fst ctx.Transform_context.redefines in
  (* COBOL names are case-insensitive: exclude by spelling-insensitive
     match, so a lowercase LINKAGE mention cannot leak into the
     value-parameter set (its call-site TVar would be unbound). *)
  let mem_ident v vs =
    List.exists
      (fun u -> Transform_expr.same_ident u v)
      vs
  in
  let excluded v =
    mem_ident v linkage || mem_ident v conds || mem_ident v redefs
  in
  let from_free = S.filter (fun v -> not (excluded v)) free in
  let from_reads =
    List.filter (fun v -> not (excluded v)) trans_reads
  in
  (* Lane 69 r9 FIX-3: a shadowed VARYING counter is loop-local
     (FROM-initialized, never the declared item), so its threaded
     "write" is not caller state — passing it as a parameter would
     hand the call a free variable for a name nothing binds at the
     call site. Reads (transitive callee needs) still flow.
     Lane 69 r10: the same holds for an UNDECLARED counter
     introduced in the transitive body — the shared body's loop
     kernel FROM-initializes it, so the parameter value is never
     read, while the call-site argument is free whenever the caller
     binds nothing of that spelling ([BE-CPS-WF] on the shared
     route). A counter that exactly denotes a declaration keeps
     today's parameter (its threaded write is caller-visible
     state); pre-loop reads still flow through [from_free], and the
     post-loop value still returns through [results]. *)
  let undeclared_body_counter v =
    List.mem v body_counters
    &&
    (match Transform_expr.resolve_bare_decl ctx v with
    | Transform_expr.R_unknown -> true
    | _ -> false)
  in
  let from_writes =
    List.filter
      (fun v ->
        not (excluded v)
        && not (Transform_expr.introduction_shadows_decl ctx v)
        && not (undeclared_body_counter v))
      trans_writes
  in
  List.sort_uniq String.compare
    (S.elements from_free @ from_reads @ from_writes)

(** True iff the (stage-1, pasted-callees-unresolved) body can halt
    the program: [THalt] comes from GOBACK (with or without RETURNING),
    ACCEPT, or EXIT CIRCUIT. A halted paragraph must keep the pasted
    verdict, error kind, and returned value: the rest sequencer drops
    the caller's rest after a halt (a sequencing-position [THalt]
    stands — codegen erases it in value position, so wrapping it
    would still run the rest), while in tail position it becomes the
    program result. A halt inside a loop application's exits likewise
    keeps no continuation; only completing exits receive the rest (lane
    41 r7, review B2). A shared function cannot reproduce both through
    one return continuation (it would either bypass the caller's rest
    or drop a tail value), so these bodies stay pasted. [TError]
    (REJECT) needs no guard: it aborts the whole program identically
    pasted or shared. *)
let rec body_has_thalt term =
  match term with
  | TLocated (_, t) -> body_has_thalt t
  | THalt _ -> true
  | TValue _ | TVar _ | TError _ -> false
  | TLet (_, e, b) -> body_has_thalt e || body_has_thalt b
  | TLetCont (_, _, c, a) -> body_has_thalt c || body_has_thalt a
  | TApp (f, args) -> body_has_thalt f || List.exists body_has_thalt args
  | TContApp (_, args) -> List.exists body_has_thalt args
  | TPrimApp (_, args, _) -> List.exists body_has_thalt args
  | TIf (c, t, e) -> body_has_thalt c || body_has_thalt t || body_has_thalt e
  | TConstr (_, fields) -> List.exists body_has_thalt fields
  | TCase (s, branches) ->
      body_has_thalt s || List.exists body_has_thalt branches
  | TSelect (e, _) -> body_has_thalt e

(** A shared-function candidate that passed every guard. *)
type func_spec = {
  pname : string;  (** source paragraph name *)
  fname : string;  (** TLet-bound shared function name *)
  kname : string;  (** return-continuation binder *)
  params : string list;  (** value parameters (WS + LINKAGE names) *)
  overrides : string list;
  (** names getting identity overrides in the function context:
      every parameter except directly-written LINKAGE leaves, whose
      reads keep field chains exactly as pasted. *)
  linkage_params : string list;
  (** LINKAGE value parameters (authored spellings). *)
  linkage_unwrap : string list;
  (** subset of [linkage_params] arriving unwrapped (value-flavored);
      the rest pass raw chains (written-only). *)
  results : string list;  (** variables returned through [kname] *)
  stag : int option;
  (** Lane 86 r23: dispatch tag for PERFORM-cycle members sharing one
      recursive function (one [fix] per SCC). [None] is an ordinary
      shared function; [Some i] prepends the constant integer tag [i]
      to the call arguments (external calls target the shared [fname],
      internal calls reach it through the [TLet]-aliased self binder),
      selecting member [i]'s body in the tag dispatch. *)
}

(** One PERFORM cycle lowered as a single recursive function (lane 86
    r23): [gspecs] are the per-member specs sharing [gname]/[gkname],
    the union signature, and dispatch tags 0..n-1 ([stag]); the body is
    one [fix] over the tag dispatch with WORKING-STORAGE threaded as
    state. Members are sorted by paragraph name for determinism. *)
type scc_group = {
  gmembers : string list;
  gspecs : func_spec list;
  gname : string;
  gkname : string;
  gtag : string;
  gself : string;
}

(** Selection result: function specs in topological order (callees
    before callers) plus paste reasons for candidates that failed a
    guard. *)
type selection = {
  funcs : func_spec list;
  punts : (string * string) list;
  groups : scc_group list;
  rec_refusals : (string * string) list;
  scc_info : (string * string list) list;
}

(** Select function paragraphs: reached from at least two PERFORM
    sites AND fully pasted size above the budget, minus the guards
    below. Paragraphs that fail a guard are pasted exactly as today.
    Lane 86 r23: PERFORM-cycle members (non-trivial SCCs of the call
    graph) are always selected — pasting a cycle hangs the substitution
    (compile hang) or refuses unlocated — and lowered as one recursive
    function per cycle (shared call/return, WORKING-STORAGE threaded as
    state). A cycle member failing a guard cannot paste, so it is a
    located refusal ([rec_refusals]) naming the cycle instead of a punt.
    Guards: bodies that can halt — GOBACK (with or without RETURNING),
    ACCEPT, EXIT CIRCUIT — directly or through pasted transitive
    callees, whose pasted verdict, error kind, and returned value a
    single return continuation cannot reproduce; paragraphs whose
    largest single top-level statement alone exceeds the body-chunk
    budget (or nests past the parser-safe depth) and so cannot split;
    callers that directly write a LINKAGE leaf a selected transitive
    callee takes as an unwrapped value parameter (the caller's
    chain-typed rebinding would not match); mixed-case spellings of one
    WORKING-STORAGE variable in the parameter set (shadowing would
    split by spelling).

    LINKAGE reads and writes follow the decided contract: every
    scalar LINKAGE leaf read or written (transitively) is a value
    parameter. Read parameters arrive unwrapped (PIC-directed, as
    for loop accumulators) and shadow the paragraph's reads through
    identity overrides; the script context is immutable, so this
    matches the pasted field chains exactly. Directly-written leaves
    take no override — body-internal and post-call reads keep the
    field chains, so the established pasted verdict holds (LINKAGE
    writes are invisible to reads in both forms). Written leaves are
    still returned through the continuation and rebound at the call
    site, as decided — observably a no-op, structurally uniform. *)
let select_functions ~ctx ~para_stmts ~raw_bodies ~entry_stmts =
  let paragraph_names = ctx.Transform_context.paragraph_names in
  let budget = call_budget () in
  let stats, _ = paragraph_stats paragraph_names raw_bodies entry_stmts in
  let trans = transitive_writes paragraph_names para_stmts
      ctx.Transform_context.condition_values in
  let trans_writes_of name =
    match Hashtbl.find_opt trans name with Some w -> w | None -> []
  in
  let trans_r = transitive_reads paragraph_names para_stmts raw_bodies ctx in
  let trans_reads_of name =
    match Hashtbl.find_opt trans_r name with Some r -> r | None -> []
  in
  let trans_m = transitive_mentions paragraph_names para_stmts in
  let trans_mentions_of name =
    match Hashtbl.find_opt trans_m name with Some m -> m | None -> []
  in
  let trans_a = transitive_array_positions paragraph_names para_stmts in
  let trans_array_pos_of name =
    match Hashtbl.find_opt trans_a name with Some m -> m | None -> []
  in
  (* Lane 69 r10: transitive VARYING-counter introductions, for the
     shared-function parameter filter in [try_candidate]. *)
  let trans_c = transitive_counters paragraph_names para_stmts in
  let trans_counters_of name =
    match Hashtbl.find_opt trans_c name with Some r -> r | None -> []
  in
  (* Lane 65 (ITEM A): transitive SEARCH stepped-index updates, for
     the [results] threading below. *)
  let trans_i = transitive_search_indices ~ctx paragraph_names para_stmts in
  let trans_indices_of name =
    match Hashtbl.find_opt trans_i name with Some r -> r | None -> []
  in
  (* Lane 86 r23: PERFORM-cycle members are forced through the shared
     recursive path (pasting a cycle hangs or refuses unlocated). *)
  let sccs = scc_paragraphs paragraph_names para_stmts in
  let has_self_edge name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> List.mem name (direct_callees paragraph_names stmts)
    | None -> false
  in
  let is_rec name = is_cycle_member sccs ~has_self_edge name in
  let scc_info =
    List.filter_map
      (fun comp ->
        match comp with
        | [] -> None
        | [ single ] ->
            if has_self_edge single then Some [ (single, [ single ]) ]
            else None
        | _ :: _ as members ->
            Some (List.map (fun m -> (m, members)) members))
      sccs
    |> List.concat
  in
  let linkage = linkage_declared_names ctx in
  let mem_ident v vs =
    List.exists (fun u -> Transform_expr.same_ident u v) vs
  in
  let is_linkage m = mem_ident m linkage in
  let has_scalar_pic m =
    match Transform_expr.find_pic ctx m with Some _ -> true | None -> false
  in
  (* Lane 58 (K1): an OCCURS table is a table capture, never a scalar
     one — PIC-bearing or not. Unwrapping its whole Data list with
     unIData/unBData faults at the call site. Lane 62: the table name
     must still be a capture — the shared body reads it, so dropping
     it from the parameters leaves a free variable. Every PIC-bearing
     linkage read hence stays a parameter; only non-table reads take
     the PIC-directed unwrap, while K_table names pass raw chains
     exactly like the no-PIC twin already does. *)
  let is_linkage_scalar_read m = is_linkage m && has_scalar_pic m in
  let is_unwrapped_linkage_read m =
    is_linkage_scalar_read m
    && (match Transform_expr.binding_kind_of ctx m with
        | K_table _ -> false
        | K_element | K_unknown -> true)
  in
  let direct_linkage_writes_of name =
    match List.assoc_opt name para_stmts with
    | Some stmts ->
        List.filter is_linkage
          (collect_body_mutations
             ~condition_values:ctx.Transform_context.condition_values
             stmts)
    | None -> []
  in
  let punts = ref [] in
  let punt name reason = punts := (name, reason) :: !punts in
  let upper s = String.uppercase_ascii s in
  let rejected = Hashtbl.create 16 in
  let reject name reason =
    punt name reason;
    Hashtbl.replace rejected (upper name) ()
  in
  (* Lane 86 r23: a cycle member failing a guard cannot paste, so the
     name lands in [rec_refusals] (a located refusal upstream) instead
     of the punt list. The rejected mark is still set so the repair
     fixpoint never retries it. *)
  let rec_refusals = ref [] in
  let reject_rec name reason =
    rec_refusals := (name, reason) :: !rec_refusals;
    Hashtbl.replace rejected (upper name) ()
  in
  (* One paragraph's function candidacy: every guard except the
     call-count/budget thresholds (the initial selection applies those;
     chunk promotion below calls this directly). Each punt records the
     truthful reason and marks the name so promotion never retries it. *)
  (* Transitive halt closure (F5): a paragraph whose resolved body can
     reach THalt through pasted callees must stay pasted, even when its
     own raw body only carries markers. Halting paragraphs can never
     become functions (guard below), so the closure over source-level
     callees is exact and independent of selection. Names are matched
     case-insensitively: COBOL paragraph names are. *)
  let halt_direct = Hashtbl.create 16 in
  List.iter
    (fun (n, body) ->
      if body_has_thalt body then Hashtbl.replace halt_direct (upper n) ())
    raw_bodies;
  let halt_callees n =
    match
      List.find_opt
        (fun (p, _) -> upper p = upper n)
        para_stmts
    with
    | Some (_, stmts) -> direct_callees paragraph_names stmts
    | None -> []
  in
  let reaches_halt name =
    let seen = Hashtbl.create 16 in
    let rec go n =
      Hashtbl.mem halt_direct (upper n)
      || (not (Hashtbl.mem seen (upper n))
         && (Hashtbl.replace seen (upper n) ();
             List.exists go (halt_callees n)))
    in
    go name
  in
  (* F10 single-statement guard: the pro-rata own-size of the largest
     single top-level statement (own CPS nodes shared by leaf count),
     and the deepest control nesting inside one statement. A function
     body splits only across top-level statements, so a chunk that
     alone exceeds [function_body_chunk_nodes] — or nests past
     [single_statement_depth_limit] — would be emitted as-is,
     reintroducing backend nesting the fixed evaluator cannot parse
     on sources the pasted form compiled. Such paragraphs stay
     pasted; the repair fixpoint then cascades to their callers. *)
  let single_statement_punt name =
    match List.assoc_opt name para_stmts with
    | None -> None
    | Some stmts -> (
        match List.assoc_opt name stats with
        | None -> None
        | Some st ->
            let bulks = List.map stmt_bulk stmts in
            let total =
              List.fold_left (fun acc (l, _) -> acc + l) 0 bulks
            in
            if total = 0 then None
            else
              let max_depth =
                List.fold_left (fun acc (_, d) -> max acc d) 0 bulks
              in
              if max_depth > single_statement_depth_limit then
                Some
                  (Printf.sprintf
                     "one statement nests %d deep past the %d-deep \
                      parser-safe limit; pasted form preserved"
                     max_depth single_statement_depth_limit)
              else
                let max_est =
                  List.fold_left
                    (fun acc (l, _) -> max acc (st.own_size * l / total))
                    0 bulks
                in
                if max_est > function_body_chunk_nodes then
                  Some
                    (Printf.sprintf
                       "one statement holds ~%d nodes above the %d-node \
                        chunk budget and cannot split; pasted form \
                        preserved"
                       max_est function_body_chunk_nodes)
                else None)
  in
  let try_candidate ~is_rec name =
    (* Lane 86 r23: cycle members skip the old cycle rejection (they
       are forced through the recursive path); every other guard
       routes to [reject_rec] for them (a located refusal upstream —
       they cannot paste) and to [reject] otherwise. *)
    let fail reason =
      (if is_rec then reject_rec name reason else reject name reason);
      None
    in
    let single_punt = single_statement_punt name in
    match List.assoc_opt name raw_bodies with
    | None -> None
    | Some _ when single_punt <> None ->
        fail (Option.get single_punt)
    | Some raw_body when body_has_thalt raw_body ->
        fail "body can halt (GOBACK/ACCEPT); pasted verdict preserved"
    | Some _ when reaches_halt name ->
        fail
          "transitively reaches a halting body (GOBACK/ACCEPT); pasted \
           verdict preserved"
      | Some raw_body -> (
              let writes = trans_writes_of name in
              let mentions = trans_mentions_of name in
              let array_pos = trans_array_pos_of name in
              (* Lane 62 (round 2): a K_table leaf whose every mention
                 is a subscripted array/table position stays out of
                 the capture — the read resolves through the enclosing
                 table chain (MAIN/K1 behaviour) and a raw-chain
                 argument would fault strictly on every well-formed
                 datum. Tables (their own declaration carries the
                 OCCURS) and bare-mentioned leaves keep a parameter
                 exactly as before, as do multiply-bound names. *)
              let is_strict_subscripted_leaf m =
                is_linkage_scalar_read m
                && (not
                      (List.exists
                         (fun u -> Transform_expr.same_ident u m)
                         mentions))
                && List.exists
                     (fun u -> Transform_expr.same_ident u m)
                     array_pos
                && (match Transform_expr.binding_kind_of ctx m with
                    | K_table _ -> true
                    | K_element | K_unknown -> false)
                && not (Transform_expr.is_cbl62_exempt ctx m)
                && (match Transform_expr.find_data_desc ctx m with
                    | Some d -> (
                        match d.Cabol_common.Ast.occurs with
                        | Some (n, _) when n > 0 -> false
                        | _ -> not d.Cabol_common.Ast.occurs_dynamic)
                    | None -> false)
              in
              let link_mentions =
                List.filter
                  (fun m ->
                    is_linkage_scalar_read m
                    && not (is_strict_subscripted_leaf m))
                  (mentions
                   @ List.filter
                       (fun m -> not (is_strict_subscripted_leaf m))
                       array_pos)
              in
              let link_writes = List.filter is_linkage writes in
              let direct_link_writes = direct_linkage_writes_of name in
              let is_direct_write m =
                List.exists
                  (fun w -> Transform_expr.same_ident w m)
                  direct_link_writes
              in
              let linkage_params =
                List.sort_uniq String.compare
                  (link_mentions @ link_writes)
              in
              let linkage_unwrap =
                List.filter
                  (fun m ->
                    (not (is_direct_write m))
                    && is_unwrapped_linkage_read m)
                  link_mentions
              in
              let ws_params =
                function_params ~ctx ~trans_writes:writes
                  ~trans_reads:(trans_reads_of name)
                  ~body_counters:(trans_counters_of name) ~raw_body
              in
              let params =
                List.sort_uniq String.compare
                  (ws_params @ linkage_params)
              in
              (* Lane 69 r10 FIX-A (pv2_nested_case.shared b0): the
                 mixed-case guard below decides paste-vs-share on r9's
                 parameter set. The r10 undeclared-counter filter
                 above keeps the counter out of the shared
                 application's parameters (its threaded write is
                 never caller state), but dropping it from the guard
                 set as well un-trips the guard for bodies whose
                 caller mentions that spelling — the body then shares
                 with the counter paragraph-local and the outer exit
                 threads it unbound ([BE-CPS-WF]). The guard
                 therefore runs on the unfiltered set
                 ([~body_counters:[]] disables only the r10
                 exclusion; FIX-3 still applies), restoring exactly
                 r9's paste-vs-share decision; [params]/[overrides]
                 below stay filtered for the application itself. *)
              let ws_params_guard =
                function_params ~ctx ~trans_writes:writes
                  ~trans_reads:(trans_reads_of name)
                  ~body_counters:[] ~raw_body
              in
              let guard_params =
                List.sort_uniq String.compare
                  (ws_params_guard @ linkage_params)
              in
              let overrides =
                List.filter
                  (fun v -> not (is_linkage v && is_direct_write v))
                  params
              in
              let ws_uppers =
                List.map String.uppercase_ascii
                  (List.filter (fun v -> not (is_linkage v)) guard_params)
              in
              let ws_uniq = List.sort_uniq String.compare ws_uppers in
              if List.length ws_uniq <> List.length ws_uppers then
                fail "mixed-case spellings of one variable in parameters"
              else
                Some
                  {
                    pname = name;
                    (* Generated binders are minted below, once the
                       selection is final: minting here would advance
                       the fresh-name counter for paragraphs the
                       repair fixpoint later punts, renumbering
                       downstream binders of programs that end up
                       fully pasted. *)
                    fname = "";
                    kname = "";
                    stag = None;
                    params;
                    overrides;
                    linkage_params;
                    linkage_unwrap;
                    (* Lane 65 (ITEM A): SEARCH stepped indices that
                       the call already passes as parameters ride
                       the results alongside writes, so a shared
                       SEARCH leaves the index holding the found
                       (or occurs+1) position exactly like the
                       pasted form. The intersection is exact
                       (case-sensitive, like the binders): a
                       stepped spelling the call does not pass has
                       no binding at the return-continuation sites
                       outside the position TLets, so returning it
                       would unbind the term. Spellings outside the
                       intersection keep today's capture: passed
                       when read, otherwise paragraph-local. *)
                    results =
                      List.sort_uniq String.compare
                        (writes
                        @ List.filter
                            (fun v -> List.mem v params)
                            (trans_indices_of name));
                  })
  in
  let is_selected_name name specs =
    List.exists (fun (c : func_spec) -> c.pname = name) specs
  in
  let selected =
    ref
      (List.filter_map
         (fun (name, st) ->
           if is_rec name then None
           else if st.sites < 2 then None
           else if st.pasted_size <= budget then None
           else try_candidate ~is_rec:false name)
         stats)
  in
  (* Lane 86 r23: cycle members are forced through the shared recursive
     path regardless of site count or pasted size — pasting them hangs
     the substitution or refuses unlocated. Guard failures land in
     [rec_refusals] (a located refusal upstream). *)
  let () =
    List.iter
      (fun (name, _) ->
        if
          is_rec name
          && (not (is_selected_name name !selected))
          && not (Hashtbl.mem rejected (upper name))
        then
          match try_candidate ~is_rec:true name with
          | Some spec -> selected := spec :: !selected
          | None -> ())
      stats
  in
  let stat_of name = List.assoc_opt name stats in
  let pasted_of name =
    match stat_of name with Some st -> st.pasted_size | None -> 0
  in
  (* One PERFORM statement's pasted callee names: a single target, or
     a THRU range. Selected members shrink to calls; the rest paste.
     Mirrors [direct_sites_in_stmts] so nesting coverage matches the
     site counter by construction. *)
  let perform_positions stmts =
    let acc = ref [] in
    let rec walk ss = List.iter walk_stmt ss
    and walk_stmt (s : statement node) =
      match s.node with
      | PerformStmt (PerformParagraph name) -> acc := [ name ] :: !acc
      | PerformStmt (PerformThru { from_para; to_para }) ->
          acc := thru_range_names paragraph_names from_para to_para :: !acc
      | PerformStmt
          (PerformVarying { body; _ } | PerformUntil { body; _ }
          | PerformVaryingMap { body; _ }) ->
          walk body
      | IfStmt { then_stmts; else_stmts; _ } ->
          walk then_stmts;
          (match else_stmts with Some es -> walk es | None -> ())
      | EvaluateStmt { when_clauses; when_other; _ } ->
          List.iter (fun (_, ss) -> walk ss) when_clauses;
          (match when_other with Some ss -> walk ss | None -> ())
      | EvaluateMatchingStmt { arms; when_other; _ } ->
          List.iter (fun arm -> walk arm.arm_stmts) arms;
          (match when_other with Some ss -> walk ss | None -> ())
      | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
          walk at_end;
          List.iter (fun (_, ss) -> walk ss) when_clauses
      | SearchStmt (SearchAll { at_end; when_clause = (_, ss); _ }) ->
          walk at_end;
          walk ss
      | AddStmt { on_size_error; not_on_size_error; _ }
      | SubtractStmt { on_size_error; not_on_size_error; _ }
      | ComputeStmt { on_size_error; not_on_size_error; _ } ->
          let opt = function Some ss -> walk ss | None -> () in
          opt on_size_error;
          opt not_on_size_error
      | _ -> ()
    in
    walk stmts;
    List.rev !acc
  in
  let closes_all name =
    let seen = Hashtbl.create 16 in
    let rec go n =
      if not (Hashtbl.mem seen n) then begin
        Hashtbl.replace seen n ();
        (match List.assoc_opt n para_stmts with
        | Some stmts ->
            List.iter go (direct_callees paragraph_names stmts)
        | None -> ())
      end
    in
    go name;
    Hashtbl.remove seen name;
    Hashtbl.fold (fun n () acc -> n :: acc) seen []
  in
  (* Repair fixpoint (F10). One shared-function body is split into
     sequential chunks of at most [function_body_chunk_nodes] CPS
     nodes, but a single CABOL statement is never split: a PERFORM
     statement whose pasted expansion alone exceeds the chunk budget
     would reintroduce backend nesting the fixed evaluator cannot
     parse. Repair by sharing: promote such callees to functions
     (when eligible) so the statement becomes calls, or punt the
     caller back to the pasted form (which compiled before). A caller
     that directly writes a LINKAGE leaf a selected transitive callee
     takes as a value parameter likewise stays pasted. Promotions can
     require further promotions and punts cascade to callers, so
     iterate to a fixpoint; every name moves absent -> selected ->
     rejected at most once, so this terminates. With no selected
     function the loop is a no-op, so programs under the budget keep
     byte-identical output. *)
  let is_selected name =
    List.exists (fun (c : func_spec) -> c.pname = name) !selected
  in
  let find_selected uname =
    List.find_opt (fun (c : func_spec) -> upper c.pname = uname) !selected
  in
  let drop_selected name =
    selected :=
      List.filter (fun (c : func_spec) -> c.pname <> name) !selected
  in
  (* Lane 86 r23: punting a cycle member means a located refusal
     upstream (it cannot paste); ordinary specs punt as today. *)
  let punt_selected spec reason =
    if is_rec spec.pname then reject_rec spec.pname reason
    else reject spec.pname reason;
    drop_selected spec.pname
  in
  let progress = ref true in
  while !progress do
    progress := false;
    List.iter
      (fun spec ->
        if not (is_selected spec.pname) then ()
        else
          match List.assoc_opt spec.pname para_stmts with
          | None -> ()
          | Some stmts ->
              List.iter
                (fun members ->
                  let needed =
                    List.filter (fun m -> not (is_selected m)) members
                  in
                  if needed = [] then ()
                  else
                    let expansion =
                      List.fold_left
                        (fun acc m -> sat_add acc (pasted_of m))
                        0 needed
                    in
                    if expansion <= function_body_chunk_nodes then ()
                    else if
                      List.exists
                        (fun m -> Hashtbl.mem rejected (upper m))
                        needed
                    then (
                      punt_selected spec
                        (Printf.sprintf
                           "pastes %d nodes in one statement above the %d-node chunk budget for a paragraph that cannot become a function"
                           expansion function_body_chunk_nodes);
                      progress := true)
                    else
                      let specs =
                        List.filter_map
                          (fun m ->
                            match stat_of m with
                            | Some _st -> try_candidate ~is_rec:(is_rec m) m
                            | None -> None)
                          needed
                      in
                      if List.length specs = List.length needed then (
                        selected := specs @ !selected;
                        progress := true)
                      else (
                        punt_selected spec
                          (Printf.sprintf
                             "pastes %d nodes in one statement above the %d-node chunk budget for a paragraph that cannot become a function"
                             expansion function_body_chunk_nodes);
                        progress := true))
                (perform_positions stmts))
      (List.sort
         (fun (a : func_spec) (b : func_spec) ->
           String.compare a.pname b.pname)
         !selected);
    List.iter
      (fun spec ->
        if not (is_selected spec.pname) then ()
        else
          let callee_overrides =
            List.concat_map
              (fun g ->
                match find_selected (upper g) with
                | Some gs -> List.filter is_linkage gs.overrides
                | None -> [])
              (closes_all spec.pname)
          in
          let viol =
            List.filter
              (fun w ->
                List.exists
                  (fun o -> Transform_expr.same_ident o w)
                  callee_overrides)
              (direct_linkage_writes_of spec.pname)
          in
          match viol with
          | [] -> ()
          | w :: _ ->
              punt_selected spec
                (Printf.sprintf
                   "directly writes LINKAGE variable %s taken as a value parameter by a selected callee"
                   w);
              progress := true)
      (List.sort
         (fun (a : func_spec) (b : func_spec) ->
           String.compare a.pname b.pname)
         !selected)
  done;
  (* Topological order, callees before callers; names sorted for
     determinism. Cycles were punted above, so this terminates. *)
  let cand_names = List.map (fun (c : func_spec) -> c.pname) !selected in
  let callees_of name =
    match List.assoc_opt name para_stmts with
    | Some stmts ->
        List.filter
          (fun c -> List.mem c cand_names)
          (direct_callees paragraph_names stmts)
    | None -> []
  in
  let ordered = ref [] in
  let visited = Hashtbl.create 16 in
  let rec visit name =
    if not (Hashtbl.mem visited name) then begin
      Hashtbl.replace visited name ();
      List.iter visit
        (List.sort String.compare (callees_of name));
      ordered := name :: !ordered
    end
  in
  List.iter visit (List.sort String.compare cand_names);
  (* [ordered] is callers-before-callees (post-order cons); reverse
     so callees define first (outermost TLet). Generated binders are
     minted here, once, in deterministic order: nothing before this
     point mints, so a fully-punted program leaves the fresh-name
     counter exactly as the pasted pipeline does. *)
  let by_name n =
    let c = List.find (fun (c : func_spec) -> c.pname = n) !selected in
    (* Emitted names start with a double underscore. CABOL identifiers
       must start with a letter ([src/parser/lexer.mll]'s [identifier]
       rule), so no source binding — however spelled, in any case —
       can name these binders, and capture is impossible by
       construction. Leading underscores are legal UPLC text names
       ([pluc --parse-only] accepts them); the backend sanitizer
       preserves them. *)
    {
      c with
      fname = fresh_var ("__cabol_perf_fn_" ^ c.pname);
      kname = fresh_var "__cabol_perf_ret";
    }
  in
  let funcs = List.map by_name (List.rev !ordered) in
  (* Lane 86 r23: group the selected cycle members into their SCCs.
     Each group shares one function name/return continuation (minted
     here, deterministically after the per-spec binders above), the
     union signature, and dispatch tags 0..n-1 in member-name order.
     Members whose cycle dissolved (a mate was refused) keep a
     recursive shape with an untaken self edge: still sound, and only
     reachable on programs that previously hung or refused. *)
  let spec_of name =
    List.find_opt (fun (c : func_spec) -> c.pname = name) funcs
  in
  let groups =
    List.filter_map
      (fun comp ->
        let members =
          List.filter_map
            (fun m ->
              match spec_of m with
              | Some spec when is_rec m -> Some spec
              | _ -> None)
            comp
        in
        match members with
        | [] -> None
        | _ :: _ :: _ ->
            let gname = fresh_var "__cabol_perf_scc" in
            let gkname = fresh_var "__cabol_perf_ret" in
            let gtag = fresh_var "__cabol_scc_tag" in
            let gself = fresh_var "__cabol_scc_self" in
            let union sorted =
              List.sort_uniq String.compare (List.concat sorted)
            in
            let params =
              union (List.map (fun (s : func_spec) -> s.params) members)
            in
            let overrides =
              union (List.map (fun (s : func_spec) -> s.overrides) members)
            in
            let linkage_params =
              union
                (List.map (fun (s : func_spec) -> s.linkage_params) members)
            in
            let linkage_unwrap =
              union
                (List.map (fun (s : func_spec) -> s.linkage_unwrap) members)
            in
            let results =
              union (List.map (fun (s : func_spec) -> s.results) members)
            in
            let gspecs =
              List.mapi
                (fun i (s : func_spec) ->
                  {
                    s with
                    fname = gname;
                    kname = gkname;
                    params;
                    overrides;
                    linkage_params;
                    linkage_unwrap;
                    results;
                    stag = Some i;
                  })
                (List.sort
                   (fun (a : func_spec) (b : func_spec) ->
                     String.compare a.pname b.pname)
                   members)
            in
            Some
              {
                gmembers =
                  List.map (fun (s : func_spec) -> s.pname) gspecs;
                gspecs;
                gname;
                gkname;
                gtag;
                gself;
              }
        | [ _ ] ->
            (* A lone selected cycle member (self edge, or mates
               refused): keep the recursive shape — sound with an
               untaken self edge, and only reachable where pasting
               hung or refused before. *)
            let solo = List.hd members in
            let gname = fresh_var "__cabol_perf_scc" in
            let gkname = fresh_var "__cabol_perf_ret" in
            let gtag = fresh_var "__cabol_scc_tag" in
            let gself = fresh_var "__cabol_scc_self" in
            let gspec =
              { solo with fname = gname; kname = gkname; stag = Some 0 }
            in
            Some
              {
                gmembers = [ gspec.pname ];
                gspecs = [ gspec ];
                gname;
                gkname;
                gtag;
                gself;
              })
      sccs
  in
  (* Rewrite the flat spec list with the group specs (shared binders,
     union signature, tags) so callers and the emission loop see one
     consistent view. *)
  let gspec_of name =
    List.find_opt
      (fun (s : func_spec) -> s.pname = name)
      (List.concat_map (fun g -> g.gspecs) groups)
  in
  let funcs =
    List.map
      (fun (c : func_spec) ->
        match gspec_of c.pname with Some s -> s | None -> c)
      funcs
  in
  {
    funcs;
    punts = List.rev !punts;
    groups;
    rec_refusals = List.rev !rec_refusals;
    scc_info;
  }

(* {2 Call construction and resolution} *)

(** Lane 69 r11: collect a built shared-function body's own
    occurrence sets by traversing the built body term. Every set
    member is physically present in the body: SEARCH anchor tags on
    the body's own SEARCH tops, unbound-use/write occurrence tags on
    its leaves and plain-write binders, and — per result name — the
    installation sequences dominating the body's return points (the
    union over all return points when there are several, as a set).
    Nothing is selected by spelling or source containment; the
    transitive body (pasted callees spliced in) is included exactly
    as built, while nested shared calls' linkage is excluded (their
    copy sequences are call-owned, their argument sequences are
    callarg records, neither is a body occurrence). The binder scope
    mirrors the post-splice walk's scope exactly (case-sensitive
    shadowing, conduits transparent to the walk's deferred check),
    so the body-bound determination agrees with the walk's own
    anchor evaluation: a VARYING occurrence the body binds exactly
    needs no call-site copy, and a result's installation set names
    the installations the body actually returns. *)
let cbl84_collect_body_occs ~kname ~results body =
  let find_use q =
    List.find_opt (fun (_, _, _, qq) -> qq = q) !Utils.cbl84_unbound_uses
  in
  let find_write q =
    List.find_opt (fun (_, _, _, qq) -> qq = q) !Utils.cbl84_unbound_writes
  in
  let find_search q =
    List.find_opt
      (fun (_, _, _, qq, _) -> qq = q)
      !Utils.cbl84_search_refs
  in
  let uses = ref [] in
  let writes = ref [] in
  let searches = ref [] in
  let callees = ref [] in
  (* Lane 69 r13 (review r12 B2): per-use self-binding (unioned
     into the stored sets like [uses]): an exact real binder, or
     a conduit carrying the body's own installation (a loop
     counter's introduction, a nested result rebinder), at the
     occurrence. A use the body binds reads the body's value —
     no outer call-site copy is due for it. *)
  let uses_self_bound = ref [] in
  (* Lane 69 r12 (review r11 B2): per-record coverage of transitive
     SEARCH records at nested call anchors. [search_cover_total]
     counts the call-owned copy anchors carrying each original record
     sequence; [search_cover_bound] counts those whose incoming scope
     carries the body's own binding for the record's VARYING name (a
     real binder, or a conduit carrying a tagged installation). A
     record settled at every nested anchor carrying it is evaluated
     where its binder is live and must not propagate to this body's
     callers. *)
  let search_cover_total : (int, int) Hashtbl.t = Hashtbl.create 8 in
  let search_cover_bound : (int, int) Hashtbl.t = Hashtbl.create 8 in
  let bump_cover tbl q =
    Hashtbl.replace tbl q
      (1
      + (match Hashtbl.find_opt tbl q with
        | Some n -> n
        | None -> 0))
  in
  let result_sets : (string, int list) Hashtbl.t = Hashtbl.create 8 in
  List.iter (fun r -> Hashtbl.replace result_sets r []) results;
  let add_result r q =
    match Hashtbl.find_opt result_sets r with
    | None -> ()
    | Some qs ->
        if List.mem q qs then () else Hashtbl.replace result_sets r (q :: qs)
  in
  (* Lane 69 r13 (review r12 B1): execution-last reaching installs.
     The walk visits the body in execution order (values before
     rests, arguments before bodies), so the last visit that
     establishes a variable names the installation that reaches the
     body's return points — never a write a later visit overwrote.
     Keyed case-insensitively: same variable, any spelling. Gated
     on [live]: dead arms never execute. The return-point resolve
     consults this first and falls back to the lexical scope (for
     names the body never writes, e.g. threading parameters). *)
  let last_write : (string, int) Hashtbl.t = Hashtbl.create 16 in
  let note_write name inst =
    let key = String.uppercase_ascii name in
    match inst with
    | None ->
        (* An untagged binder establishes a value with no known
           installation: any older record no longer reaches, so drop
           it — the return point then falls back to the lexical
           scope (the old behaviour). *)
        Hashtbl.remove last_write key
    | Some q -> Hashtbl.replace last_write key q
  in
  (* Lane 69 r15 (review r14 B1a): what a call establishes — the
     callee's stored result installations, largest-wins per name
     (matching the final verdict's textually-last tie-break).
     Touches only [last_write], so visiting an argument through it
     cannot disturb use/write/search order. *)
  let note_call_installs f =
    match f with
    | TVar g -> (
        match Hashtbl.find_opt Utils.cbl84_func_body_occs g with
        | None -> ()
        | Some occs ->
            List.iter
              (fun (n, qs) ->
                match List.rev (List.sort compare qs) with
                | [] -> ()
                | q :: _ -> note_write n (Some q))
              occs.Utils.result_installs)
    | _ -> ()
  in
  (* Innermost tagged installation resolving [name]: transparent
     sharing conduits are looked past; a genuine unknown binder
     shadows (no installation). *)
  let rec resolve scope name =
    match scope with
    | [] -> None
    | (n, inst, real) :: rest ->
        if n <> name then resolve rest name
        else (
          match inst with
          | Some q -> Some q
          | None -> if real then None else resolve rest name)
  in
  (* Lane 69 r13 (review r12 B1): [live] is false inside a
     provably untaken IF arm (see the [TIf] case): return points
     there establish nothing — the arm never executes. Every other
     recording (uses, writes, searches, callees) still runs, so
     dead-arm checks and call-site planting are unchanged. *)
  let rec go scope lits live node =
    (* Location wrappers are transparent: the walk descends through
       them and reads every tag from the wrapped node. Bind the
       stripped node once so tag reads and matching agree. *)
    let s = strip_located_term node in
    (* Lane 69 r13 (review r12 B1): record loop-exit installations
       as execution-last reaching candidates (see [last_write]).
       Every loop form tags its exit TIf; dead arms never execute. *)
    (if live then
     match Utils.cbl84_loop_exit_of s with
     | [] -> ()
     | pairs -> List.iter (fun (n, q) -> note_write n (Some q)) pairs);
    (* The body's own SEARCH anchors, evaluated with the incoming
       scope exactly like the walk evaluates them (lane 69 r13 B1:
       the innermost case-insensitive match decides; a shadowed or
       overwritten outer exact never binds). *)
    let rec denoting_ci sc x =
      match sc with
      | [] -> None
      | ((n, i, real) as e) :: rest ->
          if not (Transform_expr.same_ident n x) then denoting_ci rest x
          else
            let dead =
              match i with
              | Some q -> Utils.cbl84_binder_is_dead q
              | None -> false
            in
            if dead then
              (match denoting_ci rest x with
              | None -> Some e
              | some -> some)
            else if real then Some e
            else
              (match i with
              | Some _ -> Some e
              | None -> (
                  match denoting_ci rest x with
                  | None -> Some e
                  | some -> some))
    in
    List.iter
      (fun q ->
        if Utils.cbl84_is_call_owned_search q then ()
        else if List.exists (fun (sq, _) -> sq = q) !searches then ()
        else
          match find_search q with
          | None -> ()
          | Some (v, _, _, _, _) ->
              let bound =
                match denoting_ci scope v with
                | Some (b, _, _) when b = v -> true
                | _ -> false
              in
              searches := (q, bound) :: !searches)
      (Utils.cbl84_search_anchor_tagged s);
    (* Lane 69 r12 (review r11 B2): coverage of transitive SEARCH
       records at nested call anchors. A call-owned copy anchor
       evaluates its record in the incoming scope — exactly like the
       post-splice walk evaluates it. When that scope binds the
       record's VARYING name through a real binder (a conduit only
       forwards the caller's value, so conduits never cover), the
       record is settled at this call and needs no outer call-site
       copy. Keyed by the record's own body occurrence back to its
       original sequence, counted per anchor carrying it. *)
    List.iter
      (fun q ->
        if not (Utils.cbl84_is_call_owned_search q) then ()
        else
          match find_search q with
          | None -> ()
          | Some (v, _, _, _, _) -> (
              match Utils.cbl84_searchref_orig_seq q with
              | None -> ()
              | Some orig ->
                  bump_cover search_cover_total orig;
                  (* Lane 69 r12: a scope entry settles the record
                     here when it carries the body's own binding —
                     a real binder, or a conduit carrying a tagged
                     installation (the loop counter's own
                     introduction, a result rebinder): the inner
                     evaluation then uses the body's value, never
                     the caller's. An untagged conduit purely
                     forwards the caller's value, so the outer
                     scope's binder stays live for it. *)
                  if
                    List.exists
                      (fun (n, inst, real) ->
                        Transform_expr.same_ident n v
                        && (real || inst <> None))
                      scope
                  then bump_cover search_cover_bound orig
                  else ()))
      (Utils.cbl84_search_anchor_tagged s);
    (* Body use/write occurrences (callarg sequences are nested-call
       linkage, never body occurrences). *)
    List.iter
      (fun q ->
        match find_use q with
        | Some (n, _, _, _) ->
            if not (List.mem q !uses) then uses := q :: !uses;
            (* Lane 69 r13 (review r12 B2): a loop counter's
               introduction does not self-bind the loop statement's
               own occurrence for the outer copy: the shared route
               evaluates it outside its introduction (the b0
               SHARED-CONDITION-OUTWARD asymmetry), so the planter
               call still plants its diagnostic copy. Any other
               exact installation (a real binder, a nested result
               rebinder) keeps today's self-bound resolution. *)
            let is_counter_intro inst =
              match inst with
              | None -> false
              | Some iq -> Utils.cbl84_is_loop_counter_intro iq
            in
            if
              List.exists
                (fun (n', inst, real) ->
                  n' = n
                  && (real
                     || (inst <> None && not (is_counter_intro inst))))
                scope
            then
              if not (List.mem q !uses_self_bound) then
                uses_self_bound := q :: !uses_self_bound
              else ()
            else ()
        | None -> (
            match find_write q with
            | Some _ ->
                if not (List.mem q !writes) then writes := q :: !writes
            | None -> ()))
      (Utils.cbl84_occ_tagged s);
    (* Return points: the return continuation applied to the results.
       Each result's installation is resolved through the dominating
       scope; several return points union into a set. *)
    (match s with
    | TApp (TVar k, args) when k = kname ->
        if not live then ()
        else
          (let rec pair rs vs =
            match (rs, vs) with
            | r :: rt, (TVar v) :: vt ->
                (* Lane 69 r13 (review r12 B1): the binding reported
                   is the installation that reaches the use on the
                   definite path — the execution-last visit that
                   established the variable (see [last_write]). The
                   lexical scope is only the fallback for names the
                   body never writes (e.g. threading parameters).
                   Where two installations genuinely may reach
                   (an undecidable branch, a test-before loop), the
                   recorded one is the textually last reaching write;
                   never a write overwritten on every path. *)
                (match Hashtbl.find_opt last_write
                         (String.uppercase_ascii v) with
                | Some q -> add_result r q
                | None ->
                    (match resolve scope v with
                    | None -> ()
                    | Some q -> add_result r q));
                pair rt vt
            | _ :: rt, _ :: vt -> pair rt vt
            | _, _ -> ()
          in
          pair results args)
    | _ -> ());
    match s with
    | TLet (x, e, rest) ->
        (* Lane 69 r13 (review r12 B1): a loop application runs its
           kernel before the rest continues, but the kernel's exit
           arm (carrying this body's return points) is visited
           before the body arm writes — so pre-establish the loop's
           post-state (see [last_write]) before descending into the
           value. Shape and table are the same rebuild-proof
           variable-keyed lookup the walk's [tail_loop_exits] uses
           (node-keyed exit records do not survive the exit-join
           wrapping); a plain TLet never matches (its rest does not
           invoke its own binder). Dead arms never execute. *)
        (if live then
         match strip_located_term rest with
         | TApp (f, _) -> (
             match strip_located_term f with
             | TVar lv when lv = x -> (
                 (* Lane 69 r15 (review r14 B1b): refresh the TIMES
                    loop's post-state from the term as lowered before
                    the exit arm is visited — the builder scans the
                    body before pasted callees are spliced in, so a
                    body that is (or ends in) a call records nothing
                    without this. No-ops for other loops. *)
                 Utils.cbl84_refresh_times_loop
                   (fun n ->
                     Hashtbl.find_opt last_write
                       (String.uppercase_ascii n))
                   e lv;
                 match Utils.cbl84_loop_exit_var_of lv with
                 | [] -> ()
                 | pairs ->
                     List.iter
                       (fun (n, q) -> note_write n (Some q))
                       pairs)
             | _ -> ())
         | _ -> ());
        (* Lane 69 r15 (review r14 B1a): a [build_call] site is a
           TLet whose value is the call-continuation lambda (holding
           this body's return point) and whose rest is the shared
           call — the call runs before the lambda body, but the
           walk visits the value first. Note the callee's installs
           before descending into the value (see [last_write]).
           Gated on the exact call-site shape (lambda value, direct
           shared call): an ordinary value runs before its rest, so
           its writes must keep overwriting the call's — the gate
           keeps that order. Dead arms never execute. *)
        (if live then
         match strip_located_term e with
         | TApp (TValue (VBuiltin "lambda"), _) -> (
             match strip_located_term rest with
             | TApp (f, _) -> note_call_installs f
             | _ -> ())
         | _ -> ());
        go scope lits live e;
        let lits' =
          match cbl84_eval_lit lits e with
          | Some v -> (x, v) :: cbl84_kill_lits [ x ] lits
          | None -> cbl84_kill_lits [ x ] lits
        in
        let inst =
          match List.assoc_opt x (Utils.cbl84_binder_tagged s) with
          | Some q -> Some q
          | None -> None
        in
        (* Lane 69 r13 (review r12 B1): this binder now establishes
           the variable for the rest of the body (see [last_write]);
           a later visit overwriting it replaces the record. Dead
           arms never execute. *)
        (if live then note_write x inst);
        (* Lane 69 r13 (review r12 B1): exactly like the walk — a
           loop at the value's tail establishes the post-loop
           reaching installations for the rest; the value's own
           binder stays newest on top. *)
        go
          (Utils.cbl84_push_installs ~keep:(x, inst, true) scope
             (Utils.cbl84_tail_loop_exits e))
          lits' live rest
    | TLetCont (_, params, cont_body, arg) ->
        let tags = Utils.cbl84_binder_tagged s in
        let tails = Utils.cbl84_tail_loop_exits arg in
        let params_only =
          List.map
            (fun p ->
              ( p,
                (match List.assoc_opt p tags with
                | Some q -> Some q
                | None -> (
                    match
                      List.find_opt
                        (fun (n, _) -> Transform_expr.same_ident n p)
                        tails
                    with
                    | Some (_, q) -> Some q
                    | None -> None)),
                true ))
            params
        in
        let lits' =
          match params with
          | [ p ] -> (
              match cbl84_eval_lit lits arg with
              | Some v -> (p, v) :: cbl84_kill_lits [ p ] lits
              | None -> cbl84_kill_lits [ p ] lits)
          | _ -> cbl84_kill_lits params lits
        in
        (* Lane 69 r13 (review r12 B1): exactly like the walk — a
           loop at the argument's tail establishes the post-loop
           reaching installations for the body (the argument runs
           first): parameters stay innermost, pushed pairs next.
           Lane 69 r15 (review r14 B1a): the walk claims execution
           order but visits the body (which holds the return point)
           before the argument (often the shared call), so the
           return-point resolve reads [last_write] before the
           call's installs are noted. Note what the argument
           establishes before descending into the body: the
           callee's installs when the argument is a shared call,
           and the argument-tail loop exits (the pairs the scope
           push also establishes — [last_write] is consulted
           first, so a stale caller write must not win over
           them). Later visits overwrite these, as in execution.
           The visit order itself is unchanged, preserving
           first-error order. Dead arms never execute. *)
        (if live then (
           (match strip_located_term arg with
           | TApp (f, _) -> note_call_installs f
           | _ -> ());
           List.iter (fun (n, q) -> note_write n (Some q)) tails));
        go
          (params_only @ Utils.cbl84_push_installs scope tails)
          lits' live cont_body;
        go scope lits live arg
    | TApp (TValue (VBuiltin "lambda"), args) -> (
        match List.rev args with
        | b :: rev_params ->
            let scope' =
              List.fold_left
                (fun sc arg ->
                  match arg with
                  | (TVar p as leaf) ->
                      let inst =
                        match
                          List.find_opt
                            (fun (n, _) ->
                              Transform_expr.same_ident n p)
                            (Utils.cbl84_binder_tagged leaf)
                        with
                        | Some (_, q) -> Some q
                        | None -> None
                      in
                      (p, inst, false) :: sc
                  | _ -> sc)
                scope rev_params
            in
            let lits' =
              cbl84_kill_lits
                (List.filter_map
                   (function TVar p -> Some p | _ -> None)
                   rev_params)
                lits
            in
            go scope' lits' live b;
            List.iter
              (function
                | TVar _ -> () | a -> go scope lits live a)
              rev_params
        | [] -> ())
    | TApp (f, args) ->
        (* A call to a nested shared function: its stored
           body-occurrence sets belong to this body transitively
           (the callee is built before its callers, so its sets are
           stored already). The call's own linkage stays excluded
           (call-owned copies, callarg arguments). *)
        (match f with
        | TVar g ->
            if Hashtbl.mem Utils.cbl84_func_body_occs g then (
              if not (List.mem g !callees) then callees := g :: !callees)
        | _ -> ());
        (* Lane 69 r13 (review r12 B1): a shared call establishes
           its results' reaching installations at this point in
           execution order (see [last_write]) — a later TLet or
           call overwrites them, and they overwrite earlier ones.
           The callee's stored result set can hold several installs
           (branchy bodies); take the largest, matching the final
           verdict's textually-last tie-break. Dead arms never
           execute. Lane 69 r15: shared with the TLetCont
           pre-note (see [note_call_installs]). *)
        (if live then note_call_installs f else ());
        go scope lits live f;
        List.iter (go scope lits live) args
    | TContApp (_, args) -> List.iter (go scope lits live) args
    | TPrimApp (_, args, _) -> List.iter (go scope lits live) args
    | TIf (c, t, e) ->
        go scope lits live c;
        (* Lane 69 r13 (review r12 B1): exactly like the walk — a
           loop-exit then-arm establishes the post-loop reaching
           installations for the exit code. *)
        let exits =
          match t with
          | TLocated (_, t') -> Utils.cbl84_loop_exit_of t'
          | _ -> Utils.cbl84_loop_exit_of t
        in
        let tscope = Utils.cbl84_push_installs scope exits in
        (match cbl84_eval_lit lits c with
        | Some (Utils.LBool true) ->
            go tscope lits live t;
            go scope lits false e
        | Some (Utils.LBool false) ->
            go scope lits false t;
            go scope lits live e
        | _ ->
            go tscope lits live t;
            go scope lits live e)
    | TSelect (e, _) -> go scope lits live e
    | THalt t -> go scope lits live t
    | TVar _ | TValue _ | TError _ -> ()
    | TConstr _ | TCase _ -> ()
    | TLocated _ -> ()
    (* [s] is already location-stripped; the arm is for exhaustiveness. *)
  in
  go [] [] true body;
  let result_installs =
    List.filter_map
      (fun r ->
        match Hashtbl.find_opt result_sets r with
        | None | Some [] -> None
        | Some qs -> Some (r, List.sort_uniq compare qs))
      results
  in
  (* Lane 69 r12 (review r11 B1): a result's installation set is the
     union over the body's OWN return points only — the resolved
     dominating installations. A nested callee's installs already
     flow through the return-point scope (the call's result rebinder
     carries them, killed by the body's later writes exactly like the
     pasted form); unioning the callee's stored set again resurrects
     installs the body overwrote, and the largest-first tag then names
     the stale one. *)
  (* Lane 69 r12 (review r11 B2): a transitive SEARCH record
     propagates to this body's callers only while its binder is not
     live here. A record settled at every nested anchor carrying it
     ([search_covered] above) evaluates where its binder is live, so
     an outer call-site copy — evaluated in a scope where the binder
     is not live — must not be planted for it. *)
  let search_covered q =
    match Hashtbl.find_opt search_cover_total q with
    | None -> false
    | Some total -> (
        total > 0
        &&
        match Hashtbl.find_opt search_cover_bound q with
        | Some n -> n >= total
        | None -> false)
  in
  let union_lists own get =
    List.sort_uniq compare
      (own
      @ List.concat_map
          (fun g ->
            match Hashtbl.find_opt Utils.cbl84_func_body_occs g with
            | Some o -> get o
            | None -> [])
          !callees)
  in
  let union_searches own =
    let extra =
      List.concat_map
        (fun g ->
          match Hashtbl.find_opt Utils.cbl84_func_body_occs g with
          | Some (o : Utils.cbl84_body_occs) ->
              List.map
                (fun (sq, b) -> (sq, b || search_covered sq))
                o.searches
          | None -> [])
        !callees
    in
    List.sort_uniq compare (own @ extra)
  in
  { Utils.searches = union_searches (List.rev !searches);
    uses = union_lists (List.rev !uses) (fun o -> o.uses);
    writes = union_lists (List.rev !writes) (fun o -> o.writes);
    result_installs;
    uses_self_bound =
      union_lists (List.rev !uses_self_bound) (fun o -> o.uses_self_bound)
  }

(** Nest single-param value lambdas: [lambda v1 (lambda v2 ... body)],
    the same encoding the fix-combinator loops use. *)
let nest_lambdas vars body =
  List.fold_right
    (fun v inner -> TApp (mk_value (VBuiltin "lambda"), [ mk_var v; inner ]))
    vars body

(** The return application: [k result1 ... resultN]. A zero-result
    function still takes its return continuation as a one-shot
    unit-parameter lambda (see [build_call]), so it is invoked with
    unit. *)
let return_app k results =
  match results with
  | [] -> TApp (mk_var k, [ mk_value VUnit ])
  | _ -> TApp (mk_var k, List.map mk_var results)

(** Build a call site for [spec] with continuation [rest]: [TLet (kc,
    \results.rest, f params kc)] — and [TLet (kc, \u.rest, f kc)] when
    the paragraph writes nothing. The outer TLet that held the marker
    is dropped as dead: the call never falls through to it (the
    function returns through [kc], aborts, or diverges — exactly the
    conditions under which the pasted body would not reach it
    either). [results] rebound to the same names shadows outer
    bindings for [rest], so statements after the PERFORM see the new
    values exactly as the pasted form does.

    The zero-result case sits under a fresh unit parameter (invoked
    with unit by [return_app]) so call-by-value never evaluates the
    caller's continuation before the paragraph runs. Without the
    delay, [nest_lambdas [] rest] is just [rest], and binding [kc]
    would run [rest] — and any error it raises — first, reordering
    errors against the paragraph body.

    Call arguments: WORKING-STORAGE parameters pass the current
    binding. LINKAGE parameters are extracted from the immutable
    script context at the call site — never through the caller's
    names, which may be unbound or chain-typed there. Value-flavored
    names arrive unwrapped (PIC-directed, as for loop accumulators);
    written-only names pass the raw chain (never consumed through a
    name, so no unwrap is needed or valid). *)
let build_call ~ctx ?site spec rest =
  (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_PERFORM_CALLS" with
  | Some "1" ->
      Printf.eprintf "PERFORM-CALL %s params=[%s]\n%!" spec.pname
        (String.concat ";" spec.params)
  | _ -> ());
  let kc = fresh_var "__cabol_perf_ret" in
  (* Lane 69 r11 (review r10 B3): the callee's body-occurrence sets,
     collected by traversing the built body term when the shared
     function was built ([cbl84_collect_body_occs]) — never selected
     by spelling or source containment. A call without a stored body
     (no shared body was built for this generated name) plants
     nothing; the walk then has no body-occurrence evidence at this
     site and records gaps instead of refusing. *)
  let body_occs =
    match Hashtbl.find_opt Utils.cbl84_func_body_occs spec.fname with
    | Some o -> o
    | None ->
        (match site with
        | Some loc ->
            Utils.cbl84_record_gap "func-body-occs-missing" loc spec.pname
        | None -> ());
        Utils.cbl84_empty_body_occs
  in
  (* Lane 69 r11 (review r10 B3): every result rebinder carries the
     installation sequences of the body installations it returns
     (all of them when there are several, as a set), assigned when
     the shared function was built — never recovered by spelling or
     containment. Pairs are tagged largest-first so the walk's
     first-match resolution names the latest installation. A result
     with no stored installation stays untagged (a coverage gap
     downstream, never a refusal). *)
  let rhs =
    match spec.results with
    | [] ->
        let unit = fresh_var "__cabol_perf_unit" in
        (match site with
        | Some loc -> Hashtbl.replace Utils.fresh_var_locs unit loc
        | None -> ());
        TApp (mk_value (VBuiltin "lambda"), [ mk_var unit; rest ])
    | _ ->
        List.fold_right
          (fun v inner ->
            let leaf = mk_var v in
            (match List.assoc_opt v body_occs.Utils.result_installs with
            | Some qs ->
                Utils.cbl84_tag_binder leaf
                  (List.map
                     (fun q -> (v, q))
                     (List.rev (List.sort compare qs)))
            | None -> ());
            TApp (mk_value (VBuiltin "lambda"), [ leaf; inner ]))
          spec.results rest
  in
  (* The call continuation belongs to the PERFORM site (not to
     wherever the resolver happens to run): tag it so source maps
     attribute the generated application and its continuation to the
     call instead of the enclosing paragraph label. *)
  (match site with
  | Some loc -> Hashtbl.replace Utils.fresh_var_locs kc loc
  | None -> ());
  let tag loc name =
    match loc with
    | Some l -> Hashtbl.replace Utils.fresh_var_locs name l
    | None -> ()
  in
  let linkage_chain p =
    match
      Field_resolver.find_field_hierarchical ctx.linkage_records
        ctx.linkage_param_names p
    with
    | Some result -> Transform_expr.field_access_from_result ctx result
    | None -> mk_var p
  in
  let is_linkage_param p =
    List.exists
      (fun u -> Transform_expr.same_ident u p)
      spec.linkage_params
  in
  let needs_unwrap p =
    List.exists
      (fun u -> Transform_expr.same_ident u p)
      spec.linkage_unwrap
  in
  let unwrap_arg p chain k =
    let pic = Transform_expr.find_pic ctx p in
    let is_bytestring =
      match pic with
      | Some s ->
          let has c = String.contains s c in
          has 'X' || has 'x' || has 'A' || has 'a'
      | None -> false
    in
    let primop = if is_bytestring then PUnBData else PUnIData in
    let kk = fresh_cont "__cabol_perf_uw" in
    let v = fresh_var "__cabol_perf_uw" in
    tag site kk;
    tag site v;
    TLetCont (kk, [ v ], k (mk_var v), TPrimApp (primop, [ chain ], kk))
  in
  (* Lane 69 r11 (review r10 B1/B3): anchor this call site for
     the post-splice check (no CPS effect). One call-site argument
     per body read (resp. write) occurrence in the stored
     body-occurrence sets — each carrying its body occurrence's
     identity; one call-site SEARCH copy per body SEARCH record the
     body does not bind itself. The sets were collected by
     traversing the built body term, never by spelling or source
     containment. Exact/bound names have no body emission and
     produce no argument. The walk evaluates the copies in the
     caller scope at this site, while the callee's own anchor keeps
     its check (skipped under the sharing conduit) for the inline
     and pasted routes. *)
  let record_cbl84_call_site () =
    match site with
    | None -> ([], [])
    | Some call_site ->
        let find_use q =
          List.find_opt
            (fun (_, _, _, qq) -> qq = q)
            !Utils.cbl84_unbound_uses
        in
        let find_write q =
          List.find_opt
            (fun (_, _, _, qq) -> qq = q)
            !Utils.cbl84_unbound_writes
        in
        let find_search q =
          List.find_opt
            (fun (_, _, _, qq, _) -> qq = q)
            !Utils.cbl84_search_refs
        in
        let arg_seqs = ref [] in
        let search_seqs = ref [] in
        (* Body reads: one argument per body occurrence. The
           argument carries the record's own name — the same name
           the body occurrence records, never matched by
           spelling. Lane 69 r13 (review r12 B2): no copy for a
           use the body binds itself at the occurrence (an exact
           real binder or a conduit carrying the body's own
           installation, e.g. a loop condition under its own
           counter): the occurrence reads the body's value, so an
           outer copy would resolve it outward past the binding.
           Other uses still copy outward: a transitively forwarded
           free name is an end-to-end provision check against the
           outer caller. *)
        List.iter
          (fun bq ->
            match find_use bq with
            | None -> ()
            | Some (n, o, st, _) ->
                if List.mem bq body_occs.Utils.uses_self_bound then ()
                else if not (is_linkage_param n) then
                  let aq =
                    Utils.cbl84_record_callarg n o st call_site
                      spec.pname bq
                  in
                  arg_seqs := (n, aq) :: !arg_seqs)
          body_occs.Utils.uses;
        (* Body writes: one result argument per body occurrence. *)
        List.iter
          (fun bq ->
            match find_write bq with
            | None -> ()
            | Some (n, o, st, _) ->
                let aq =
                  Utils.cbl84_record_callarg n o st call_site spec.pname
                    bq
                in
                arg_seqs := (n, aq) :: !arg_seqs)
          body_occs.Utils.writes;
        (* Body SEARCH references: one call-site copy per record the
           body does not bind itself (scope-resolved at function
           build). A body-bound VARYING — e.g. an inner counter
           stepping its own SEARCH — is settled exactly by the
           callee's own check and no caller verdict is due. The copy
           carries the body occurrence's identity under a fresh
           sequence — keyed by (body occurrence, call site), never
           merged with the body emission or a same-spelled copy.
           Generated plumbing (no occurrence) keeps the legacy
           record. *)
        List.iter
          (fun (sq, body_bound) ->
            if not body_bound then
              match find_search sq with
              | None -> ()
              | Some (v, op, _, _, bocc) -> (
                  let q =
                    match bocc with
                    | Some occ ->
                        Utils.cbl84_record_searchref_copy occ v op
                          call_site
                    | None -> Utils.cbl84_record_searchref v op call_site
                  in
                  Utils.cbl84_mark_call_owned_search q;
                  search_seqs := q :: !search_seqs))
          body_occs.Utils.searches;
        (!arg_seqs, !search_seqs)
  in
  let callarg_seqs, search_copy_seqs = record_cbl84_call_site () in
  let arg_seqs_for p =
    List.filter_map
      (fun (n, q) -> if n = p then Some q else None)
      callarg_seqs
  in
  let rec build_args params k =
    match params with
    | [] -> k []
    | p :: ps ->
        if not (is_linkage_param p) then begin
          let leaf = mk_var p in
          List.iter
            (fun q -> Utils.cbl84_tag_occ leaf q)
            (arg_seqs_for p);
          build_args ps (fun args -> k (leaf :: args))
        end
        else
          let chain = linkage_chain p in
          if needs_unwrap p then
            unwrap_arg p chain (fun v ->
                build_args ps (fun args -> k (v :: args)))
          else build_args ps (fun args -> k (chain :: args))
  in
  (* Lane 86 r23: cycle members prepend their constant dispatch tag
     (an integer literal — no binder, nothing to supply). *)
  let arg_terms_of args =
    match spec.stag with
    | None -> args
    | Some tag -> mk_value (VInt tag) :: args
  in
  build_args spec.params (fun arg_terms ->
      let arg_terms = arg_terms_of arg_terms in
      (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_PERFORM_CALLS" with
      | Some "1" ->
          let show_arg = function
            | TVar v -> "var:" ^ v
            | TValue _ -> "value"
            | TApp _ -> "app"
            | TPrimApp _ -> "primapp"
            | TLocated _ -> "located"
            | _ -> "other"
          in
          Printf.eprintf "PERFORM-CALL %s args=[%s]\n%!" spec.pname
            (String.concat ";" (List.map show_arg arg_terms))
      | _ -> ());
      (* Lane 69 r11 (review r10 B1): the call node carries the
         planted SEARCH copy sequences as anchor tags, so the
         post-splice walk evaluates exactly these records in the
         caller scope — selection by lowered identity, never by
         anchor-span matching. *)
      let call =
        TLet
          (kc, rhs, TApp (mk_var spec.fname, arg_terms @ [ mk_var kc ]))
      in
      List.iter (Utils.cbl84_tag_search_anchor call) search_copy_seqs;
      call)

(** Lane 86 r23: tag dispatch over one PERFORM cycle's member bodies.
    [tagged] is [(tag, body, loc)] in tag order (never empty); the
    result runs the body whose tag equals [tagvar]. Every branch ends
    in the shared return application, so the dispatch is pure
    sequencing of closed branches. Integer tags compare with [PEq]
    through the standard primop-continuation idiom; the last body is
    the final else (tags are constants, so it always matches). *)
let build_scc_dispatch ~tagvar tagged =
  let rec go = function
    | [] -> failwith "build_scc_dispatch: empty cycle"
    | [ (_, body, _) ] -> body
    | (tag, body, loc) :: rest ->
        let k = fresh_cont "scc_tag" in
        let t = fresh_var "__cabol_scc_cmp" in
        (match loc with
         | Some l ->
             Hashtbl.replace Utils.fresh_var_locs t l;
             Hashtbl.replace Utils.fresh_var_locs k l
         | None -> ());
        TLetCont
          ( k,
            [ t ],
            TIf (TVar t, body, go rest),
            TPrimApp (PEq, [ mk_var tagvar; mk_value (VInt tag) ], k) )
  in
  go tagged

(** True iff some loop in [stmts] (at any depth) has a function
    paragraph in its transitive callee set. Such paragraphs must be
    re-transformed with the function-write map so their loops thread
    function writes; all other pasted paragraphs keep their stage-1
    bodies byte-identical. *)
let paragraph_needs_retransform ~paragraph_names ~func_names ~para_callees
    stmts =
  let callees_of name =
    match List.assoc_opt name para_callees with
    | Some cs -> cs
    | None -> []
  in
  let rec closes seen names =
    List.exists
      (fun n ->
        List.mem n func_names
        || (not (List.mem n seen) && closes (n :: seen) (callees_of n)))
      names
  in
  let rec walk_loops ss =
    List.exists
      (fun (s : statement node) ->
        match s.node with
        | PerformStmt
            (PerformVarying { body; _ } | PerformUntil { body; _ }
            | PerformVaryingMap { body; _ }) ->
            closes [] (direct_callees paragraph_names body)
            || walk_loops body
        | IfStmt { then_stmts; else_stmts; _ } ->
            walk_loops then_stmts
            || (match else_stmts with
               | Some es -> walk_loops es
               | None -> false)
        | EvaluateStmt { when_clauses; when_other; _ } ->
            List.exists (fun (_, ss) -> walk_loops ss) when_clauses
            || (match when_other with
               | Some ss -> walk_loops ss
               | None -> false)
        | EvaluateMatchingStmt { arms; when_other; _ } ->
            List.exists (fun arm -> walk_loops arm.arm_stmts) arms
            || (match when_other with
               | Some ss -> walk_loops ss
               | None -> false)
        | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
            walk_loops at_end
            || List.exists (fun (_, ss) -> walk_loops ss) when_clauses
        | SearchStmt (SearchAll { at_end; when_clause = (_, ss); _ }) ->
            walk_loops at_end || walk_loops ss
        | AddStmt { on_size_error; not_on_size_error; _ }
        | SubtractStmt { on_size_error; not_on_size_error; _ }
        | ComputeStmt { on_size_error; not_on_size_error; _ } ->
            let opt = function
              | Some ss -> walk_loops ss
              | None -> false
            in
            opt on_size_error || opt not_on_size_error
        | _ -> false)
      ss
  in
  walk_loops stmts

(** A function entry for resolution: the spec plus its fully pasted
    expansion (raw body with pasted paragraphs spliced) used to
    splice per-site where a call cannot be built (bare markers in
    branch/arm positions, whose continuations cannot join). *)
type func_entry = {
  spec : func_spec;
  splice_body : term;
}

(** Physical subterm occurrence (lane 86 r26, review r22 B5b): true
    iff [needle] itself occurs anywhere inside [hay] (pointer equality
    at each node — resolution threads the hole/rest pointer through
    calls and splices by reference, never deep-copying it, so a
    threaded hole is physically present). Used by [res_tail]'s [TLet]
    sibling rule below: resolving the bound value with the sibling
    rest as its hole embeds that rest when a loop-kernel exit marker
    becomes a call (or a hole-carrying splice) — the sibling must
    then be dropped otherwise the rest runs twice. A hole-less
    resolution (paste, hole-ignoring splice) leaves no physical
    trace and the sibling is kept. *)
let rec term_contains_phys needle hay =
  needle == hay
  ||
  match hay with
  | TLocated (_, inner) -> term_contains_phys needle inner
  | TLet (_, e, b) ->
      term_contains_phys needle e || term_contains_phys needle b
  | TLetCont (_, _, c, a) ->
      term_contains_phys needle c || term_contains_phys needle a
  | TApp (f, args) ->
      term_contains_phys needle f
      || List.exists (term_contains_phys needle) args
  | TContApp (_, args) | TPrimApp (_, args, _) ->
      List.exists (term_contains_phys needle) args
  | TIf (c, th, el) ->
      term_contains_phys needle c
      || term_contains_phys needle th
      || term_contains_phys needle el
  | TSelect (e, _) -> term_contains_phys needle e
  | THalt t -> term_contains_phys needle t
  | TConstr (_, fields) -> List.exists (term_contains_phys needle) fields
  | TCase (s, branches) ->
      term_contains_phys needle s
      || List.exists (term_contains_phys needle) branches
  | TValue _ | TVar _ | TError _ -> false

(** Paragraph names of PERFORM markers occurring anywhere in a term
    (walk order, duplicates kept — callers deduplicate). Markers hide
    the performed paragraph's reads and writes from the syntactic free
    variables, so a join built over a tail holding markers (lane 86
    r37, review r36 B7) must expand them to see the names the pasted
    body or the shared call will read. *)
let rec markers_in_term acc t =
  match t with
  | TLocated (_, t) -> markers_in_term acc t
  | TVar v -> (
      match perform_marker_name v with
      | Some name -> name :: acc
      | None -> acc)
  | TLet (_, e, body) ->
      markers_in_term (markers_in_term acc e) body
  | TLetCont (_, _, c, a) ->
      markers_in_term (markers_in_term acc c) a
  | TApp (f, args) ->
      List.fold_left markers_in_term (markers_in_term acc f) args
  | TContApp (_, args) | TPrimApp (_, args, _) ->
      List.fold_left markers_in_term acc args
  | TIf (c, th, el) ->
      markers_in_term (markers_in_term (markers_in_term acc c) th) el
  | TSelect (e, _) -> markers_in_term acc e
  | THalt x -> markers_in_term acc x
  | TConstr (_, fields) -> List.fold_left markers_in_term acc fields
  | TCase (s, branches) ->
      List.fold_left markers_in_term (markers_in_term acc s) branches
  | TValue _ | TError _ -> acc

(** WORKING-STORAGE names the entry preamble TLet-binds around the
    procedure body: every DataDescription name at any level (bare),
    plus the outermost-qualified spelling of every subordinate. Mirrors
    [Transform_perf.build_var_init_list]'s naming exactly (bare binding
    for every entry, qualified binding alongside for subordinates with
    the outermost group kept through nesting), so the repair's bound
    set agrees with the binders the preamble will install. Condition
    names (88s) are never TLet-bound and are excluded, exactly like
    the preamble builder skips them. *)
let preamble_ws_bound_names ctx =
  let rec collect ?qualifier acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.Cabol_common.Ast.node with
        | Cabol_common.Ast.DataDescription desc ->
            let acc = desc.name :: acc in
            let acc =
              match qualifier with
              | Some q ->
                  Transform_perf.qualified_field_name q desc.name :: acc
              | None -> acc
            in
            let sub_qualifier =
              match qualifier with
              | Some q -> q
              | None -> desc.name
            in
            collect ~qualifier:sub_qualifier acc desc.subordinates
        | Cabol_common.Ast.ConditionName _ -> acc)
      acc entries
  in
  List.sort_uniq String.compare
    (collect [] ctx.Transform_context.working_storage_entries)

(** Lane 86 r34 (review r33 B2): repair lane-86 join continuations
    ([lane86join_k_*], built by [lane86_share_join_rest]) over a fully
    lowered body. Extracted from [resolve_function_markers] (which keeps
    calling it for shared-function bodies) so the main entry body — which
    never passes through marker resolution — gets the same repair: a join
    whose arm stores a loop-carried name the body reads must carry that
    name as a parameter, or the store goes dead and the loop keeps stale
    state (rational-intermediate COMPUTE and ROUNDED with division inside
    any loop form). Joins with no dropped marker and an empty [need] keep
    their term physically unchanged. *)
let repair_lane86_joins (funcs : func_entry list) ?(seed = [])
    ?(repair_bound = []) ?(marker_reads = None) ?(marker_writes = None)
    term =
  let find name =
    List.find_opt (fun e -> e.spec.pname = name) funcs
  in
(* Lane 86 r30: repair lane-86 join continuations ([lane86join_k_*],
   built by [lane86_share_join_rest]) before marker resolution. A
   paragraph marker is a static call sentinel resolved by name
   through the shared function table, never a value — but the r28
   join takes every free tail name as a parameter, so a marker free
   in the tail rides as a continuation argument, which the resolver
   walks hole-lessly ([res_nohole] on [TContApp] arguments): a
   cycle-member marker there hits the r23 pasted-splice refusal
   instead of becoming a call through the join body's hole
   (onsizeerror-recursive: cycle P -> P). Drop cycle-member markers
   from the parameters (and the corresponding jump arguments); the
   join body resolves them through its own hole exactly as the
   historical splice's inlined tail did. Non-cycle markers keep
   today's shape. Dropping a parameter alone would leave the body
   reading stale outer stores for names the arms establish after
   the join is built (the ON arm's pasted handler stores, the
   paragraph return's reads, all substituted later): extend the
   parameters with body-read names that are both bound in the
   enclosing scope (the seed and the binders above the join — the
   same binding a jump argument would read) and rebound by an arm
   (a name no arm rebinds carries the same value it would read
   free). Arm rebinds are [TLet] names plus the data binders that
   shadow them: a shared call (notably at call budget 0, where no
   handler body is pasted) binds the paragraph's writes through
   its return lambdas around the jump, and nested join parameters
   ride the same way; continuation names themselves are never
   values. (Lane 86 r32: the marker-carrying gate is gone; every
   lane-86 join is examined, but a join with no dropped marker and
   an empty [need] keeps its term physically unchanged, so only
   joins whose body can read a stale store change shape and every
   other join resolves byte-identically.) *)
let is_lane86_join k =
  let p = "lane86join_k" in
  String.length k >= String.length p
  && String.sub k 0 (String.length p) = p
in
let is_cycle_marker p =
  match perform_marker_name p with
  | Some name -> (
      match find name with
      | Some e -> e.spec.stag <> None
      | None -> false)
  | None -> false
in
let rec repair_joins bound t =
  match t with
  (* Lane 86 r32 (D9 f9): the binder here must not shadow [t] — the
     unchanged fast path has to return the whole located node, not
     its inner term. Returning the inner term silently dropped every
     source-location wrapper repair_joins traversed (notably the
     PERFORM-site wrappers on marker bounds), so shared calls
     resolved with no site and fell back to the entry point. *)
  | (TLocated (loc, inner) as whole) ->
      let inner' = repair_joins bound inner in
      if inner' == inner then whole else TLocated (loc, inner')
  | TLet (x, e, body) ->
      let e' = repair_joins bound e in
      let body' = repair_joins (VarSet.add x bound) body in
      if e' == e && body' == body then t
      else
        let t' = TLet (x, e', body') in
        Utils.cbl84_carry_binder ~from:t ~to_:t';
        t'
  | TLetCont (k, ps, c, a) ->
      let bound_a = VarSet.add k bound in
      let bound_c =
        List.fold_left (fun s p -> VarSet.add p s) bound_a ps
      in
      let c' = repair_joins bound_c c in
      let a' = repair_joins bound_a a in
      (* Lane 86 r32 (review r30 B1): repair every lane-86 join whose
         body may read a stale outer store, not only joins that
         carry a cycle-member marker as a parameter. A checked
         statement inside IF/EVALUATE (or with guarded arms) whose
         arm PERFORMs a cycle member loses the outer frame's state:
         the arm's shared call rebinds the paragraph writes through
         fresh return-lambda names around the jump, so a body-read
         name that is no jump parameter keeps its pre-call value
         while a parameterised sibling (C) threads correctly
         (rr02b: N = 0, D = 1 instead of N = 3, D = 4). The [need]
         computation below already restricts added parameters to
         body-read names that are both bound above the join and
         rebound by an arm (arm lets or any known callee's results,
         pasted or shared); a join with no such name keeps its term
         physically unchanged, so unaffected programs resolve
         byte-identically. *)
      if not (is_lane86_join k) then
        if c' == c && a' == a then t
        else
          let t' = TLetCont (k, ps, c', a') in
          Utils.cbl84_carry_binder ~from:t ~to_:t';
          t'
      else
        let kept = List.filter (fun p -> not (is_cycle_marker p)) ps in
        let rec arm_binders acc t =
          match t with
          | TLocated (_, t) -> arm_binders acc t
          | TLet (x, e, b) ->
              arm_binders (arm_binders (VarSet.add x acc) e) b
          | TLetCont (_, ps, c, a) ->
              let acc' =
                List.fold_left (fun s p -> VarSet.add p s) acc ps
              in
              arm_binders (arm_binders acc' c) a
          | TApp (TValue (VBuiltin "lambda"), [ TVar v; inner ]) ->
              arm_binders (VarSet.add v acc) inner
          | TApp (f, args) ->
              List.fold_left arm_binders (arm_binders acc f) args
          | TContApp (_, args) -> List.fold_left arm_binders acc args
          | TPrimApp (_, args, _) -> List.fold_left arm_binders acc args
          | TIf (c, th, el) ->
              arm_binders (arm_binders (arm_binders acc c) th) el
          | TSelect (e, _) -> arm_binders acc e
          | THalt x -> arm_binders acc x
          | TConstr (_, fields) -> List.fold_left arm_binders acc fields
          | TCase (s, branches) ->
              List.fold_left arm_binders (arm_binders acc s) branches
          | TValue _ | TVar _ | TError _ -> acc
        in
        (* Paragraphs called from an arm bind their results around
           the jump, whether pasted (their stores already sit in the
           arms as lets) or shared (their call is built later, at
           resolution — notably at call budget 0, where no handler
           body is pasted): collect the result names of every marked
           callee occurring in the arms. Lane 86 r37 (review r36 B7):
           on the entry route (no shared functions) the same stores
           arrive through the later paste, so markers without a shared
           entry fall back to the caller-supplied transitive writes
           ([marker_writes]) instead of contributing nothing. *)
        let arm_marker_writes name =
          match find name with
          | Some e -> e.spec.results
          | None -> (
              match marker_writes with
              | Some lookup -> (
                  match lookup name with Some ws -> ws | None -> [])
              | None -> [])
        in
        let rec arm_callee_results acc t =
          match t with
          | TLocated (_, t) -> arm_callee_results acc t
          | TVar v -> (
              match perform_marker_name v with
              | Some name ->
                  List.fold_left
                    (fun s p -> VarSet.add p s)
                    acc (arm_marker_writes name)
              | None -> acc)
          | TLet (_, e, b) ->
              arm_callee_results (arm_callee_results acc e) b
          | TLetCont (_, _, c, a) ->
              arm_callee_results (arm_callee_results acc c) a
          | TApp (f, args) ->
              List.fold_left arm_callee_results
                (arm_callee_results acc f)
                args
          | TContApp (_, args) ->
              List.fold_left arm_callee_results acc args
          | TPrimApp (_, args, _) ->
              List.fold_left arm_callee_results acc args
          | TIf (c, th, el) ->
              arm_callee_results
                (arm_callee_results (arm_callee_results acc c) th)
                el
          | TSelect (e, _) -> arm_callee_results acc e
          | THalt x -> arm_callee_results acc x
          | TConstr (_, fields) -> List.fold_left arm_callee_results acc fields
          | TCase (s, branches) ->
              List.fold_left arm_callee_results (arm_callee_results acc s) branches
          | TValue _ | TError _ -> acc
        in
        let arm_rebound =
          VarSet.union
            (arm_binders VarSet.empty a')
            (arm_callee_results VarSet.empty a')
        in
        let bound_here =
          List.fold_left (fun s p -> VarSet.add p s) bound kept
        in
        (* Lane 86 r37 (review r36 B7): a PERFORM marker in the join
           body hides the paragraph's reads (the receiver a checked
           arm stores, read only inside the pasted paragraph or the
           shared call). Expand every body marker to the names its
           resolution will read: the shared call's parameters when the
           callee has a shared entry, else the caller-supplied
           transitive reads ([marker_reads]) for the later paste. The
           expanded names join the body's read set, so a stored-then-
           performed receiver becomes a join parameter instead of
           reading the stale outer store. *)
        let body_marker_reads name =
          match find name with
          | Some e -> e.spec.params
          | None -> (
              match marker_reads with
              | Some lookup -> (
                  match lookup name with Some rs -> rs | None -> [])
              | None -> [])
        in
        let body_reads =
          List.fold_left
            (fun s name ->
              List.fold_left
                (fun s v -> VarSet.add v s)
                s (body_marker_reads name))
            (free_vars VarSet.empty c')
            (markers_in_term [] c')
        in
        let need =
          List.filter
            (fun v ->
              (not (List.mem v kept))
              && perform_marker_name v = None
              && VarSet.mem v bound_here
              && VarSet.mem v arm_rebound)
            (VarSet.elements body_reads)
        in
        let ps' = kept @ need in
        (* No marker dropped and nothing to add: the repair is a
           no-op, so keep the term physically unchanged (with the
           repaired children) to preserve byte-identity. *)
        let noop = need = [] && List.length kept = List.length ps in
        let rec fix_jumps t =
          match t with
          | TLocated (loc, inner) ->
              let inner' = fix_jumps inner in
              if inner' == inner then t else TLocated (loc, inner')
          | TContApp (k', args) when k' = k ->
              if List.length args <> List.length ps then t
              else
                let kept_args =
                  List.filter_map
                    (fun (p, a) ->
                      if is_cycle_marker p then None else Some a)
                    (List.combine ps args)
                in
                TContApp (k, kept_args @ List.map mk_var need)
          | TLet (x, e, body) ->
              let e' = fix_jumps e in
              let body' = fix_jumps body in
              if e' == e && body' == body then t
              else
                let t' = TLet (x, e', body') in
                Utils.cbl84_carry_binder ~from:t ~to_:t';
                t'
          | TLetCont (k', qs, c, a) ->
              let c' = fix_jumps c in
              let a' = fix_jumps a in
              if c' == c && a' == a then t
              else
                let t' = TLetCont (k', qs, c', a') in
                Utils.cbl84_carry_binder ~from:t ~to_:t';
                t'
          | TApp (f, args) ->
              let f' = fix_jumps f in
              let args' = List.map fix_jumps args in
              if f' == f && List.for_all2 ( == ) args args' then t
              else
                let t' = TApp (f', args') in
                Utils.cbl84_carry_binder ~from:t ~to_:t';
                t'
          | TPrimApp (op, args, k') ->
              let args' = List.map fix_jumps args in
              if List.for_all2 ( == ) args args' then t
              else TPrimApp (op, args', k')
          | TIf (c, th, el) ->
              let c' = fix_jumps c in
              let th' = fix_jumps th in
              let el' = fix_jumps el in
              if c' == c && th' == th && el' == el then t
              else
                let t' = TIf (c', th', el') in
                Utils.cbl84_carry_binder ~from:t ~to_:t';
                t'
          | TSelect (e, fld) ->
              let e' = fix_jumps e in
              if e' == e then t else TSelect (e', fld)
          | THalt x ->
              let x' = fix_jumps x in
              if x' == x then t else THalt x'
  | (TConstr _ | TCase _) as t -> t
          | (TValue _ | TVar _ | TError _ | TContApp _) as t -> t
        in
        if noop then
          if c' == c && a' == a then t
          else
            let t' = TLetCont (k, ps, c', a') in
            Utils.cbl84_carry_binder ~from:t ~to_:t';
            t'
        else
          let a'' = fix_jumps a' in
          let t' = TLetCont (k, ps', c', a'') in
          Utils.cbl84_carry_binder ~from:t ~to_:t';
          t'
  | TApp (f, args) -> (
      (* Lane 86 r34 (review r33 B2) + r35 (review r34 B6): the
         loop-kernel binders are lambda applications ([TApp (lambda,
         [param; body])]) under a [fix] spine. Tracking every
         enclosing lambda parameter in [bound] (r34) misses nothing
         but makes straight-line EVALUATE/IF joins over lambda-bound
         stores grow parameters (amm_demo, amm_stage2,
         marketplace_listing(_cip68) bloat). Track only the
         kernel-carried names: at a [fix] spine, add its
         [kernel_params] to [bound] for the whole subtree, so a
         lane-86 join inside any loop whose arm stores a loop-carried
         value the body reads (rational-intermediate COMPUTE and
         ROUNDED with division inside a loop arm) still grows the
         parameter and the store stays live. Ordinary lambdas keep
         the r33 shape (no binder added), so straight-line joins see
         exactly the r33 [bound] and stay byte-identical. Loops are
         the only producers of [fix] applications. *)
      match strip_located_term f with
      | TValue (VBuiltin "fix") ->
          let bound' =
            List.fold_left
              (fun s v -> VarSet.add v s)
              bound (kernel_params t)
          in
          let f' = repair_joins bound' f in
          let args' = List.map (repair_joins bound') args in
          if f' == f && List.for_all2 ( == ) args args' then t
          else
            let t' = TApp (f', args') in
            Utils.cbl84_carry_binder ~from:t ~to_:t';
            t'
      | _ ->
          let f' = repair_joins bound f in
          let args' = List.map (repair_joins bound) args in
          if f' == f && List.for_all2 ( == ) args args' then t
          else
            let t' = TApp (f', args') in
            Utils.cbl84_carry_binder ~from:t ~to_:t';
            t')
  | TContApp (k, args) ->
      let args' = List.map (repair_joins bound) args in
      if List.for_all2 ( == ) args args' then t
      else TContApp (k, args')
  | TPrimApp (op, args, k) ->
      let args' = List.map (repair_joins bound) args in
      if List.for_all2 ( == ) args args' then t
      else TPrimApp (op, args', k)
  | TIf (c, th, el) ->
      let c' = repair_joins bound c in
      let th' = repair_joins bound th in
      let el' = repair_joins bound el in
      if c' == c && th' == th && el' == el then t
      else
        let t' = TIf (c', th', el') in
        Utils.cbl84_carry_binder ~from:t ~to_:t';
        t'
  | TSelect (e, fld) ->
      let e' = repair_joins bound e in
      if e' == e then t else TSelect (e', fld)
  | THalt x ->
      let x' = repair_joins bound x in
      if x' == x then t else THalt x'
  | (TConstr _ | TCase _) as t -> t
  | (TValue _ | TVar _ | TError _) as t -> t
  in
  (* Lane 86 r37 (review r36 B7): [repair_bound] names count as
     bound above every join. The entry preamble TLet-binds declared
     WORKING-STORAGE names only after this repair runs, so without
     them a stored-then-performed receiver (bound above in the final
     term, but not by any binder this walk has crossed) could never
     join [need]. Names only matter when an arm also rebinds them and
     the body reads them, and every added jump argument sits under
     the arm's own binding — so an over-approximate entry stays
     value-preserving. *)
  let bound0 =
    List.fold_left
      (fun s v -> VarSet.add v s)
      VarSet.empty (seed @ repair_bound)
  in
  repair_joins bound0 term

(** Lane 86 r36 (review r35 B6): true iff the term contains a
    recognized loop spine ([loop_self_of]). The entry-body join
    repair only fixes loop-carried stores, so the entry call site
    skips loop-free bodies entirely: they keep their pre-r34 shape
    instead of growing a parameter on every straight-line
    EVALUATE/IF join whose arm rebinds a name the body reads
    (amm_demo 558 -> 800 flat bytes, amm_stage2 1167 -> 1434,
    marketplace_listing 1147 -> 1336, marketplace_listing_cip68
    909 -> 1528). *)
let rec entry_has_loop t =
  match loop_self_of t with
  | Some _ -> true
  | None -> (
      match strip_located_term t with
      | TLocated (_, inner) -> entry_has_loop inner
      | TApp (f, args) -> entry_has_loop f || List.exists entry_has_loop args
  | TLet (_, e, b) -> entry_has_loop e || entry_has_loop b
  | TLetCont (_, _, c, a) -> entry_has_loop c || entry_has_loop a
  | TContApp (_, args) -> List.exists entry_has_loop args
  | TPrimApp (_, args, _) -> List.exists entry_has_loop args
  | TIf (c, th, el) ->
      entry_has_loop c || entry_has_loop th || entry_has_loop el
  | TSelect (e, _) -> entry_has_loop e
  | THalt x -> entry_has_loop x
  | TConstr (_, fields) -> List.exists entry_has_loop fields
  | TCase (s, branches) ->
      entry_has_loop s || List.exists entry_has_loop branches
  | TValue _ | TVar _ | TError _ -> false)

(** Resolve markers targeting [funcs] to calls. Markers to pasted
    paragraphs must already be gone (Phase A); unknown markers are
    left alone (today's validator error). [seed] names the binders in
    scope above the walked term (a shared function body's own
    parameters and return continuation, bound by the wrapper the
    resolution runs under); the entry walk leaves it empty.

    [top_hole] is the continuation for markers in tail position of the
    top-level term: [VUnit] for the entry paragraph (program end —
    results discarded), the function's own return application for a
    function body. A marker in [TLet] RHS position — bare or wrapped
    in source locations — carries its explicit rest and becomes a
    call, as does a marker nested in a compound RHS (a THRU range's
    inner sequence, a loop-tail [TLet] wrapper): the nested rest
    threads outward, so every selected paragraph actually uses its
    shared function at these sites. Only a marker whose [TLet] value
    is used downstream keeps the per-site pasted splice (a call never
    returns, so there is nothing to bind), with today's exact splice
    semantics. *)

let resolve_function_markers ~ctx ~funcs ~top_hole ?(seed = [])
    ?(scc_info = []) ?(repair_bound = []) ?(marker_reads = None)
    ?(marker_writes = None) term =
  let find name =
    List.find_opt (fun e -> e.spec.pname = name) funcs
  in
  (* Lane 86 r23: a PERFORM-cycle member ([stag] set) reaching a
     pasted-splice fallback. Pasting a cycle member would reintroduce
     the cycle into the substitution (hang or unlocated refusal), so
     refuse here instead: located at the PERFORM site, naming the
     cycle. [scc_info] maps a member name to its full cycle. *)
  let refuse_scc_paste ?(missing = []) loc name =
    let cycle =
      match List.assoc_opt name scc_info with
      | Some members -> members
      | None -> [ name ]
    in
    let at =
      match loc with Some _ as l -> l | None -> !Utils.current_stmt_loc
    in
    let path =
      match cycle with
      | [] -> name
      | first :: _ -> String.concat " -> " (cycle @ [ first ])
    in
    let why =
      match missing with
      | [] -> "which needs no paste here"
      | ms ->
          Printf.sprintf
            "which needs parameter %s at this site, but no binding or \
             declaration reaches it"
            (String.concat ", " ms)
    in
    Error.raise_located at
      (Printf.sprintf
         "PERFORM cycle (%s) through paragraph %s cannot be pasted at \
          this PERFORM site: recursive PERFORM uses the shared \
          call/return path, %s"
         path name why)
  in
  let marker_func v =
    match perform_marker_name v with
    | Some name -> find name
    | None -> None
  in
  (* A marker through source-location wrappers: [Some (locs, name)]
     with the stripped locations outermost-first, or [None]. *)
  let rec marker_at t =
    match t with
    | TVar v -> (
        match perform_marker_name v with
        | Some name -> Some ([], name)
        | None -> None)
    | TLocated (loc, t) -> (
        match marker_at t with
        | Some (locs, name) -> Some (loc :: locs, name)
        | None -> None)
    | _ -> None
  in
  let rewrap locs t =
    List.fold_right (fun loc acc -> TLocated (loc, acc)) locs t
  in
  (* [hole_used t]: true iff resolving [t] with a hole embeds that hole
      in the result, so the hole executes exactly when [t] does. A bare
      selected marker becomes a call around the hole; a sequence tail
      carries the hole rightward; both conditional branches must carry
      it (either may run); halts and errors abandon the sibling
      anyway. Everything else is conservative: loops and continuations
      may run the hole zero or several times, and values drop it.

      When [hole_used e] holds, the [TLet] sibling below is not a
      fall-through — it would execute the already-embedded hole a
      second time, in the outer scope with stale bindings, and its
      value would win. The sibling is then dropped and the resolved
      [e] (which already evaluates the hole once, with fresh
      bindings) is the whole term. Otherwise the sibling is kept
      exactly as today. [hole_used] is resolution behaviour (which copy
      of the rest a resolved path runs), not the splice soundness
      check: the net below is structural ([splice_covers]). *)
  let rec hole_used t =
    match t with
    | TVar v -> (
        match perform_marker_name v with
        | Some name -> (
            match find name with Some _ -> true | None -> false)
        | None -> false)
    | TLocated (_, t) -> hole_used t
    | TLet (_, _, body) -> hole_used body
    | TLetCont (_, _, c, a) ->
        (* Lane 86 r11 (review r9 B2): the hole threads through both
           the continuation body and the argument ([res_tail]
           propagates it to both), so either side embedding it means
           the sibling below must be dropped. Without this a paste
           whose transfer sits in a primitive continuation (an ADD
           chain ending in a paragraph marker) keeps a stale copy of
           the caller rest after the threaded one (c7 at b0 gave 0
           for 22). *)
        hole_used c || hole_used a
    | TApp (f, args) -> hole_used f || List.exists hole_used args
    | TIf (_, th, el) -> hole_used th && hole_used el
    | THalt _ | TError _ -> true
    | _ -> false
  in
  (* Lane 86 r21 (review r19 B2): [has_transfer] is gone. A loop-exit
     transfer ([TContApp]) falls through to its join — the join body runs
     next (the loop continues, exits to the paragraph rest, or returns
     into the range) — so a paste containing one still needs the caller
     rest on every completion path. The structural check below
     ([splice_covers]) treats transfers as fall-throughs to their join
     body instead of exempting their pastes. *)
  let mem_ident u v = Transform_expr.same_ident u v in
  (* Lane 86 r17 (review r15 N1): every qualified-field binder the
     entry preamble installs. Mirrors [build_var_init_list]'s
     qualifier threading exactly (subordinates of every top-level
     entry qualify against the outermost name, kept through nesting;
     88 spellings never bind). *)
  let qualified_field_binders =
    let rec collect qualifier acc entries =
      List.fold_left
        (fun acc entry ->
          match entry.Cabol_common.Ast.node with
          | Cabol_common.Ast.DataDescription desc ->
              let acc =
                match qualifier with
                | Some q ->
                    Transform_perf.qualified_field_name q desc.name :: acc
                | None -> acc
              in
              let sub_qualifier =
                match qualifier with
                | Some q -> q
                | None -> desc.name
              in
              collect (Some sub_qualifier) acc desc.subordinates
          | Cabol_common.Ast.ConditionName _ -> acc)
        acc entries
    in
    collect None [] ctx.Transform_context.working_storage_entries
  in
  (* Lane 86 r9 (NEW-ITEM b0 crash): a call can only be built when the
     caller supplies every parameter. A parameter with no binding at
     the call site — an undeclared loop counter the paragraph rebinds
     before reading, invisible to every table — would otherwise emit
     a free variable (unlocated [BE-CPS-WF] crash, e.g. the VARYING
     counter of a shared paragraph no caller writes). Declared names
     (WORKING-STORAGE via [find_data_desc], LINKAGE, 88 spellings,
     REDEFINES spellings) are bound by the entry preamble, so they
     are always suppliable; anything else must be bound by an
     enclosing term binder on the walk to the site. When a parameter
     is unsuppliable the site keeps the pasted expansion (today's
     exact splice semantics) instead of building a call around a free
     variable. Programs that compile today bind every call argument,
     so no compiling call site changes shape. *)
  let suppliable bound p =
    VarSet.mem p bound
    || Transform_expr.find_data_desc ctx p <> None
    || List.exists (fun u -> mem_ident u p) (linkage_declared_names ctx)
    || List.exists (fun u -> mem_ident u p) (condition_spellings ctx)
    || List.exists
         (fun (r, _) -> mem_ident r p)
         ctx.Transform_context.redefines
    (* Lane 86 r16: a declared OCCURS ... INDEXED BY name is bound
       by the entry preamble (lane76 records Lane76_int for every
       declared index; the SEARCH lowering TLet's it per position),
       so it is suppliable even when the walk to the site binds it
       nowhere — main builds the call with it as an argument and
       the program evaluates to the COBOL value. An undeclared loop
       counter (r9's m1-postvary) is in no table and still keeps
       the pasted expansion. *)
    || List.exists
         (fun u -> mem_ident u p)
         ctx.Transform_context.data_index_names
    (* Lane 86 r17 (review r15 N1): a qualified WORKING-STORAGE read
       ([X OF G]) lowers to the synthetic preamble-bound name
       ([G_q_X]), which [build_var_init_list] emits for every
       subordinate under a top-level group (outermost qualifier kept
       through nesting), so it is suppliable on every route exactly
       like a declared name — the same declaration-side gap r16
       closed for INDEXED BY names, here for qualified table fields.
       A case-variant spelling never reaches this test: lane 69's
       did-you-mean fires in the lowering first (as for indexes). *)
    || List.exists
         (fun u -> mem_ident u p)
         qualified_field_binders
  in
  let params_suppliable bound (spec : func_spec) =
    List.for_all (suppliable bound) spec.params
  in
  (* Lane 86 r14b (controller ruling 2026-11-21, option A, lane 69
     wins): narrowed unreached-name keep. The blanket call-site
     refusal is gone: a read no caller binding or declaration
     reaches that the resolved paste leaves free is lane 69's
     located refusal (BE-CPS-WF at the read, or did-you-mean CBL-84
     at the operand). The keep fires only for a nested performed
     paragraph's unreached name the resolved paste BINDS anyway (a
     loop-counter or write binder the shared callee cannot see):
     without it the merged tree would compile the paste where the
     decided behavior is a located refusal. It emits lane 69's
     no-declaration wording at the read span. *)
  (* Lane 86 r11: paragraph markers occurring in [t] (walk order). *)
  let rec splice_markers acc t =
    match strip_located_term t with
    | TVar v -> (
        match perform_marker_name v with
        | Some n -> n :: acc
        | None -> acc)
    | TLet (_, e, body) -> splice_markers (splice_markers acc e) body
    | TLetCont (_, _, c, a) -> splice_markers (splice_markers acc c) a
    | TIf (c, th, el) -> splice_markers (splice_markers (splice_markers acc c) th) el
    | TApp (f_, args) ->
        List.fold_left splice_markers (splice_markers acc f_) args
    | TContApp (_, args) | TPrimApp (_, args, _) ->
        List.fold_left splice_markers acc args
    | _ -> acc
  in
  (* First located source read of [v] in paste walk order, if any. *)
  let rec first_located_read v t =
    match t with
    | TLocated (loc, TVar w)
      when w = v && perform_marker_name w = None ->
        Some loc
    | TLocated (_, t') -> first_located_read v t'
    | TVar _ -> None
    | TLet (_, e, body) -> (
        match first_located_read v e with
        | Some _ as found -> found
        | None -> first_located_read v body)
    | TLetCont (_, _, c, a) -> (
        match first_located_read v c with
        | Some _ as found -> found
        | None -> first_located_read v a)
    | TIf (c, th, el) -> (
        match first_located_read v c with
        | Some _ as found -> found
        | None -> (
            match first_located_read v th with
            | Some _ as found -> found
            | None -> first_located_read v el))
    | TApp (f, args) -> (
        match first_located_read v f with
        | Some _ as found -> found
        | None ->
            let rec scan = function
              | [] -> None
              | a :: rest -> (
                  match first_located_read v a with
                  | Some _ as found -> found
                  | None -> scan rest)
            in
            scan args)
    | TContApp (_, args) | TPrimApp (_, args, _) ->
        let rec scan = function
          | [] -> None
          | a :: rest -> (
              match first_located_read v a with
              | Some _ as found -> found
              | None -> scan rest)
        in
        scan args
    | _ -> None
  in
  (* Lane 86 r15 (controller ruling 2026-11-21, review r14 N1):
     narrowed keep. The blanket call-site refusal is gone: a read no
     caller binding or declaration reaches that the resolved paste
     leaves free is lane 69's located refusal (BE-CPS-WF at the read,
     or did-you-mean CBL-84 at the operand); the keep defers to it —
     unless the name is a parameter of the shared function being
     built, which the post-resolution wrapper binds (silencing the
     validator downstream). The keep fires only where, without it,
     the merged tree would produce a wrong value, a crash, or an
     unlocated error. The keep fires in two shapes. (1) A loop
     counter read outside its own loop statement that execution
     cannot carry the post-loop binding to (lane 69's recorded uses,
     plumbing excluded): a use preceding the loop in its own
     paragraph (lane-69 c17/c26/c62), or in a paragraph the loop
     paragraph performs (rk22/rv04 after the loop; the R15 shape
     r15b2, n3-*, rk05 from inside it) — never source order. A use
     is reached when the performs graph carries the exit binding to
     it from the loop statement onwards (Lane 86 r19, review r17 B1
     residue): statements after the loop in its paragraph, later
     paragraphs of a called THRU range containing the loop paragraph
     (x06c/x06d: the inner range's performer completes, so the outer
     range continues after it), paragraphs PERFORMed from MAIN or any
     performer after the range call (x20/x20b/x20c), and their
     callees — minus the loop paragraph's own callees. When reached,
     the merged tree gives the COBOL value and the keep stays silent.
     Loop-machinery reads (header, increment) sit inside the loop
     statement and do not count, nor do reads in the loop body
     (bound by the iteration), so pure loop shapes (k07, the q1
     TAV/TBV cells) stay silent. (2) A nested performed paragraph —
     performed by a single PERFORM from a performed paragraph (a
     subroutine re-entry under the caller's bindings: x08c/x08e) —
     that the paste binds and that writes and reads the name itself
     (the f6 undeclared-shared cell). Range membership is
     fall-through, not nesting, so a loop paragraph performed only
     by a THRU range from a performed paragraph (x06c/x06d) is not
     nested and the keep stays silent. A paste binder whose reads
     stay in entry-performed paragraphs means the paste itself
     threads the value to its own reads — the merged tree produces
     the COBOL value (the kp / c7_f / c7_g / m10 / q1-c7_i classes,
     40 b0 cells, plus k09 whose nested read is reached by the outer
     MOVE) — so the keep stays silent. The span is lane 69's
     recorded read span (R20-B3), so the keep and lane 69's own
     validator report the same span (m09 at 18:21).
     Compiler-minted names ([Utils.fresh_var_locs]) are machinery,
     never a user read. Returns the name with its span. *)
  let keep_bound_unreached bound f r =
    (* Shared-function binders are compiler-generated: never report
       them (same exclusion as the removed post-resolution check). *)
    let generated =
      List.map (fun e -> e.spec.fname) funcs
      @ List.map (fun e -> e.spec.kname) funcs
    in
    let free = body_free_vars_list r in
    let is_supplied v =
      suppliable bound v
      || VarSet.exists (fun u -> Transform_expr.same_ident u v) bound
    in
    let is_declared v =
      Transform_expr.find_data_desc ctx v <> None
      || List.exists
           (fun u -> Transform_expr.same_ident u v)
           (linkage_declared_names ctx)
      || List.exists
           (fun u -> Transform_expr.same_ident u v)
           (condition_spellings ctx)
      || List.exists
           (fun (r, _) -> Transform_expr.same_ident r v)
           ctx.Transform_context.redefines
    in
    let is_minted v = Hashtbl.mem Utils.fresh_var_locs v in
    let lane69_records v =
      match Utils.cbl84_recorded_read_span v with
      | Some _ -> true
      | None -> false
    in
    (* A case-differing binder anywhere denotes this reference for
       lane 69's did-you-mean (2026-11-12 decision rule 1): the keep
       defers to it. Flow installs record loop counters and implicit
       locals the declaration tables do not cover; plumbing installs
       never denote (lane 69 r11: coverage gap, not a candidate). *)
    let has_flow_case_variant v =
      List.exists
        (fun (n, _, _, q) ->
          n <> v
          && Transform_expr.same_ident n v
          && not (Utils.cbl84_is_plumbing_seq q))
        !Utils.cbl84_flow_installs
    in
    (* Occurring reads in paste walk order, first occurrence only
       (markers excluded: paragraph names are not data reads). *)
    let rec occurs acc t =
      let seen v = List.mem v acc || List.mem v generated in
      let add v = if seen v then acc else v :: acc in
      match t with
      | TLocated (_, t') -> occurs acc t'
      | TVar w when perform_marker_name w = None -> add w
      | TVar _ -> acc
      | TLet (_, e, body) -> occurs (occurs acc e) body
      | TLetCont (_, _, c, a) -> occurs (occurs acc c) a
      | TIf (c, th, el) -> occurs (occurs (occurs acc c) th) el
      | TApp (f, args) ->
          List.fold_left occurs (occurs acc f) args
      | TContApp (_, args) | TPrimApp (_, args, _) ->
          List.fold_left occurs acc args
      | _ -> acc
    in
    let names = List.rev (occurs [] r) in
    let params = f.spec.params in
    (* True iff a paste-internal binder ([TLet] name, join
       continuation or join parameter) dominates [v]'s first located
       read in paste walk order: the paste itself provides the name
       at its first read (a MOVE / COMPUTE write or loop-counter
       [TLet]). Mirrors
       [first_located_read]'s walk; binders in the read expression
       itself do not count (a [TLet] scopes over its body, join
       parameters over the join body, the continuation over both). *)
    let rec paste_binds_first_read v t bound =
      match t with
      | TLocated (_, t') -> paste_binds_first_read v t' bound
      | TVar w when w = v && perform_marker_name w = None -> bound
      | TVar _ -> false
      | TLet (_, e, body) ->
          paste_binds_first_read v e bound
          || paste_binds_first_read v body true
      | TLetCont (_, _, c, a) ->
          paste_binds_first_read v c true || paste_binds_first_read v a true
      | TIf (c, th, el) ->
          paste_binds_first_read v c bound
          || paste_binds_first_read v th bound
          || paste_binds_first_read v el bound
      | TApp (f_, args) ->
          paste_binds_first_read v f_ bound
          || List.exists (fun a -> paste_binds_first_read v a bound) args
      | TContApp (_, args) | TPrimApp (_, args, _) ->
          List.exists (fun a -> paste_binds_first_read v a bound) args
      | _ -> false
    in
    (* Lane 86 r15: a nested paragraph reads [v]. Direct PERFORM
       targets come from the source statements ([direct_callees]); a
       paragraph is nested when a performed paragraph performs it
       (the entry's direct callees are depth 1, never nested).
       Shared-function splice bodies carry their paragraphs' direct
       reads (paragraph markers excluded); dead paragraphs have no
       shared function, so their reads never count. Exact spelling:
       the keep's names are exact-spelled reads. *)
    let para_names = ctx.Transform_context.paragraph_names in
    let para_stmts = ctx.Transform_context.paragraph_stmts in
    let performs name =
      match List.assoc_opt name para_stmts with
      | None -> []
      | Some stmts -> direct_callees para_names stmts
    in
    let performed name =
      List.exists (fun q -> List.mem name (performs q)) para_names
    in
    (* Single-paragraph PERFORM targets of a paragraph, at any depth
       (Lane 86 r19): like [direct_callees] but ignoring THRU
       expansion. A range member executes by fall-through within the
       pasted range, not as a subroutine call, so range membership is
       not dynamic nesting: only a single PERFORM from a performed
       paragraph re-enters the callee under the caller's bindings
       (x08c/x08e), while a range-performed loop paragraph (x06c/x06d)
       threads linearly like main's shared route. *)
    let performs_single name =
      let counts = Hashtbl.create 16 in
      let bump n =
        Hashtbl.replace counts n
          (1 + (match Hashtbl.find_opt counts n with Some k -> k | None -> 0))
      in
      let rec stmts_walk ss = List.iter stmt_walk ss
      and opt_walk = function Some ss -> stmts_walk ss | None -> ()
      and stmt_walk (s : statement node) =
        match s.node with
        | PerformStmt (PerformParagraph n) -> bump n
        | PerformStmt (PerformThru _) -> ()
        | PerformStmt
            (PerformVarying { body; _ } | PerformUntil { body; _ }
            | PerformVaryingMap { body; _ } | PerformTimes { body; _ }) ->
            stmts_walk body
        | PerformStmt (PerformTestAfter inner) -> (
            match inner with
            | PerformVarying { body; _ } | PerformUntil { body; _ }
            | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
                stmts_walk body
            | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> ())
        | IfStmt { then_stmts; else_stmts; _ } ->
            stmts_walk then_stmts;
            opt_walk else_stmts
        | EvaluateStmt { when_clauses; when_other; _ } ->
            List.iter (fun (_, ss) -> stmts_walk ss) when_clauses;
            opt_walk when_other
        | EvaluateMatchingStmt { arms; when_other; _ } ->
            List.iter (fun arm -> stmts_walk arm.arm_stmts) arms;
            opt_walk when_other
        | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
            stmts_walk at_end;
            List.iter (fun (_, ss) -> stmts_walk ss) when_clauses
        | SearchStmt (SearchAll { at_end; when_clause = (_, ss); _ }) ->
            stmts_walk at_end;
            stmts_walk ss
        | AddStmt { on_size_error; not_on_size_error; _ }
        | SubtractStmt { on_size_error; not_on_size_error; _ }
        | ComputeStmt { on_size_error; not_on_size_error; _ } ->
            opt_walk on_size_error;
            opt_walk not_on_size_error
        | _ -> ()
      in
      (match List.assoc_opt name para_stmts with
       | None -> ()
       | Some stmts -> stmts_walk stmts);
      Hashtbl.fold (fun n _ acc -> n :: acc) counts []
    in
    let is_nested name =
      List.exists
        (fun m -> List.mem name (performs_single m) && performed m)
        para_names
    in
    (* Direct reads of [v] in a body, ignoring binders: a paragraph
       that writes [v] and reads it still reads it (a binder-aware
       free-variable walk would hide the read behind the write). *)
    let rec occurs_read t v =
      match t with
      | TLocated (_, t') -> occurs_read t' v
      | TVar w -> w = v && perform_marker_name w = None
      | TLet (_, e, body) -> occurs_read e v || occurs_read body v
      | TLetCont (_, _, c, a) -> occurs_read c v || occurs_read a v
      | TIf (c, th, el) ->
          occurs_read c v || occurs_read th v || occurs_read el v
      | TApp (f_, args) ->
          occurs_read f_ v || List.exists (fun a -> occurs_read a v) args
      | TContApp (_, args) | TPrimApp (_, args, _) ->
          List.exists (fun a -> occurs_read a v) args
      | _ -> false
    in
    let reads_name e v = occurs_read e.splice_body v in
    (* A [TLet] binder for [v] anywhere in the body: the paragraph
       writes [v] itself. *)
    let rec binds_name t v =
      match t with
      | TLocated (_, t') -> binds_name t' v
      | TLet (x, e, body) ->
          x = v || binds_name e v || binds_name body v
      | TLetCont (_, ps, c, a) ->
          List.mem v ps || binds_name c v || binds_name a v
      | TIf (c, th, el) ->
          binds_name c v || binds_name th v || binds_name el v
      | TApp (f_, args) ->
          binds_name f_ v || List.exists (fun a -> binds_name a v) args
      | TContApp (_, args) | TPrimApp (_, args, _) ->
          List.exists (fun a -> binds_name a v) args
      | _ -> false
    in
    (* Lane 69's recorded uses for [v] (exact spelling, plumbing
       excluded): installs give (operand, statement) spans, uses give
       (operand, statement) spans. Lane 86 r15: the loop-outside-use
       below matches the candidate's exact spelling only — a
       case-differing read belongs to its own candidate, which the
       case-variant prefilter already routes to lane 69's
       did-you-mean (c17/c26 non-X twins); counting it here would
       pre-empt that pin with a BE-CPS-WF on the wrong name. *)
    let table_spans tbl v =
      List.filter_map
        (fun (n, op, st, q) ->
          if n = v && not (Utils.cbl84_is_plumbing_seq q) then Some (op, st)
          else None)
        !tbl
    in
    (* Loop-counter introductions for [v]: the statement spans of its
       installs registered as loop-counter intros. *)
    let loop_stmts v =
      List.filter_map
        (fun (n, _op, st, q) ->
          if Transform_expr.same_ident n v
             && Utils.cbl84_is_loop_counter_intro q
          then Some st
          else None)
        !Utils.cbl84_flow_installs
    in
    (* Lane 86 r17 (review r15 B1): every statement span below a
       statement list, innermost included (mirrors
       [direct_sites_in_stmts]'s nesting coverage). *)
    let rec spans_below acc (s : statement node) =
      let acc = s.loc :: acc in
      match s.node with
      | PerformStmt p -> perf_spans_below acc p
      | IfStmt { then_stmts; else_stmts; _ } ->
          let acc = spans_list_below acc then_stmts in
          (match else_stmts with
           | Some ss -> spans_list_below acc ss
           | None -> acc)
      | EvaluateStmt { when_clauses; when_other; _ } ->
          let acc =
            List.fold_left
              (fun a (_, ss) -> spans_list_below a ss)
              acc when_clauses
          in
          (match when_other with
           | Some ss -> spans_list_below acc ss
           | None -> acc)
      | EvaluateMatchingStmt { arms; when_other; _ } ->
          let acc =
            List.fold_left
              (fun a arm -> spans_list_below a arm.arm_stmts)
              acc arms
          in
          (match when_other with
           | Some ss -> spans_list_below acc ss
           | None -> acc)
      | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
          let acc = spans_list_below acc at_end in
          List.fold_left
            (fun a (_, ss) -> spans_list_below a ss)
            acc when_clauses
      | SearchStmt (SearchAll { at_end; when_clause = (_, ss); _ }) ->
          spans_list_below (spans_list_below acc at_end) ss
      | AddStmt { on_size_error; not_on_size_error; _ }
      | SubtractStmt { on_size_error; not_on_size_error; _ }
      | ComputeStmt { on_size_error; not_on_size_error; _ } ->
          let acc =
            match on_size_error with
            | Some ss -> spans_list_below acc ss
            | None -> acc
          in
          (match not_on_size_error with
           | Some ss -> spans_list_below acc ss
           | None -> acc)
      | _ -> acc
    and spans_list_below acc stmts = List.fold_left spans_below acc stmts
    and perf_spans_below acc = function
      | PerformVarying { body; _ }
      | PerformUntil { body; _ }
      | PerformVaryingMap { body; _ }
      | PerformTimes { body; _ } ->
          spans_list_below acc body
      | PerformTestAfter inner -> perf_spans_below acc inner
      | PerformParagraph _ | PerformThru _ -> acc
    in
    (* Statement spans per paragraph (top level and nested), for the
       execution-order test. *)
    let para_span_table =
      List.map
        (fun (p, stmts) -> (p, spans_list_below [] stmts))
        para_stmts
    in
    let para_of_stmt (st : loc) =
      match
        List.find_opt (fun (_, spans) -> List.mem st spans) para_span_table
      with
      | Some (p, _) -> Some p
      | None -> None
    in
    (* THRU ranges called by one top-level statement, at any depth: a
       range nested in an IF arm or a loop body still executes when
       the statement does. Mirrors [direct_sites_in_stmts]' nesting
       coverage exactly. *)
    let rec thru_in_stmt acc (s : statement node) =
      match s.node with
      | PerformStmt (PerformThru { from_para; to_para }) ->
          (from_para, to_para) :: acc
      | PerformStmt
          (PerformVarying { body; _ } | PerformUntil { body; _ }
          | PerformVaryingMap { body; _ } | PerformTimes { body; _ }) ->
          thru_in_stmts acc body
      | PerformStmt (PerformTestAfter inner) -> (
          match inner with
          | PerformVarying { body; _ } | PerformUntil { body; _ }
          | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
              thru_in_stmts acc body
          | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> acc)
      | IfStmt { then_stmts; else_stmts; _ } ->
          let acc = thru_in_stmts acc then_stmts in
          (match else_stmts with
           | Some ss -> thru_in_stmts acc ss
           | None -> acc)
      | EvaluateStmt { when_clauses; when_other; _ } ->
          let acc =
            List.fold_left
              (fun a (_, ss) -> thru_in_stmts a ss)
              acc when_clauses
          in
          (match when_other with
           | Some ss -> thru_in_stmts acc ss
           | None -> acc)
      | EvaluateMatchingStmt { arms; when_other; _ } ->
          let acc =
            List.fold_left
              (fun a arm -> thru_in_stmts a arm.arm_stmts)
              acc arms
          in
          (match when_other with
           | Some ss -> thru_in_stmts acc ss
           | None -> acc)
      | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
          let acc = thru_in_stmts acc at_end in
          List.fold_left
            (fun a (_, ss) -> thru_in_stmts a ss)
            acc when_clauses
      | SearchStmt (SearchAll { at_end; when_clause = (_, ss); _ }) ->
          thru_in_stmts (thru_in_stmts acc at_end) ss
      | AddStmt { on_size_error; not_on_size_error; _ }
      | SubtractStmt { on_size_error; not_on_size_error; _ }
      | ComputeStmt { on_size_error; not_on_size_error; _ } ->
          let acc =
            (match on_size_error with
             | Some ss -> thru_in_stmts acc ss
             | None -> acc)
          in
          (match not_on_size_error with
           | Some ss -> thru_in_stmts acc ss
           | None -> acc)
      | _ -> acc
    and thru_in_stmts acc stmts = List.fold_left thru_in_stmt acc stmts
    in
    (* True iff [inner]'s span lies within [outer]'s (a statement in a
       loop body lies within the loop statement). *)
    let encloses (outer : loc) (inner : loc) =
      outer.line_start <= inner.line_start
      && inner.line_end <= outer.line_end
    in
    (* True iff [later] executes strictly after [earlier] in the same
       paragraph: a later line, or a later column on the same line. *)
    let after_span (later : loc) (earlier : loc) =
      later.line_start > earlier.line_end
      || (later.line_start = earlier.line_end
         && later.col_start > earlier.col_end)
    in
    (* Transitive closure over [performs] from [frontier]. *)
    let rec close_seen seen = function
      | [] -> seen
      | t :: rest ->
          if List.mem t seen then close_seen seen rest
          else close_seen (t :: seen) (rest @ performs t)
    in
    (* Paragraphs with a loop-paragraph execution: everything [lp]
       performs, closed transitively. A paragraph performed from the
       loop paragraph runs during the loop (the R15 take: r15b2, n3-*,
       rk05), before it, or after it (rk22/rv04) — none of those
       executions is reached by the post-loop binding in the spliced
       body. *)
    let from_lp_set lp = close_seen [] (performs lp) in
    (* Paragraphs the loop's exit binding reaches: reachability
       through the performs graph from the loop statement onwards
       (Lane 86 r19, review r17 B1 residue) — statements after the
       loop in its paragraph, later paragraphs of the same THRU
       range, paragraphs PERFORMed from MAIN or any performer after
       the range call, and their callees — minus the loop
       paragraph's own callees (a paragraph the loop paragraph
       performs runs under the loop paragraph, not under the exit
       binding: rk22/rv04 after the loop, the R15 take r15b2, n3-*,
       rk05 from inside it). Source order is never consulted: a
       reader paragraph textually before the loop paragraph is
       reached when execution carries the exit binding to it (x20,
       x06c). *)
    let reached_set lp ls =
      let stmts_of name =
        match List.assoc_opt name para_stmts with
        | Some ss -> ss
        | None -> []
      in
      (* Every THRU range called anywhere (any site, any depth):
         fall-through within a called range is execution order. *)
      let all_called_ranges =
        List.concat_map
          (fun q ->
            List.concat_map (fun st -> thru_in_stmt [] st) (stmts_of q))
          para_names
      in
      (* Members after [lp] in every called THRU range containing
         it: the range falls through to them after the loop. *)
      let range_later =
        List.concat_map
          (fun m ->
            List.concat_map
              (fun st ->
                List.concat_map
                  (fun (from_para, to_para) ->
                    let names =
                      thru_range_names para_names from_para to_para
                    in
                    let rec drop = function
                      | [] -> []
                      | n :: rest -> if n = lp then rest else drop rest
                    in
                    drop names)
                  (thru_in_stmt [] st))
              (stmts_of m))
          para_names
      in
      (* Top-level statements after the one containing the loop
         statement: they execute once the loop completes. *)
      let suffix_after_loop =
        let rec find = function
          | [] -> []
          | (st : statement node) :: rest ->
              if encloses st.loc ls then rest else find rest
        in
        find (stmts_of lp)
      in
      (* A top-level statement calls the loop's range when it
         performs [lp] itself or a THRU range containing [lp]. *)
      let calls_loop_range (st : statement node) =
        List.mem lp (direct_callees para_names [ st ])
        || List.exists
             (fun (from_para, to_para) ->
               List.mem lp
                 (thru_range_names para_names from_para to_para))
             (thru_in_stmt [] st)
      in
      (* Paragraphs PERFORMed from MAIN or any performer after the
         range call: for every top-level statement calling the
         loop's range, the callees of the statements after it in
         the same paragraph. *)
      let post_call =
        List.concat_map
          (fun m ->
            let rec scan acc = function
              | [] -> acc
              | (st : statement node) :: rest ->
                  let acc =
                    if calls_loop_range st then
                      direct_callees para_names rest @ acc
                    else acc
                  in
                  scan acc rest
            in
            scan [] (stmts_of m))
          para_names
      in
      (* One execution-order step from a reached set: callees of
         reached paragraphs; fall-through to the members after a
         reached member of a called range; and completion of a
         paragraph performing a range that contains a reached
         paragraph (its own enclosing called ranges continue after
         it). Iterated to a fixpoint below. *)
      let expand reached =
        let callees = List.concat_map performs reached in
        let fall_through =
          List.concat_map
            (fun m ->
              List.concat_map
                (fun st ->
                  List.concat_map
                    (fun (from_para, to_para) ->
                      let names =
                        thru_range_names para_names from_para to_para
                      in
                      let rec suffixes = function
                        | [] -> []
                        | n :: rest ->
                            ((if List.mem n reached then [ rest ] else [])
                             @ suffixes rest)
                      in
                      List.concat (suffixes names))
                    (thru_in_stmt [] st))
                (stmts_of m))
            para_names
        in
        let performers =
          List.filter
            (fun m ->
              List.exists
                (fun st ->
                  List.exists
                    (fun (from_para, to_para) ->
                      List.exists
                        (fun n -> List.mem n reached)
                        (thru_range_names para_names from_para to_para))
                    (thru_in_stmt [] st))
                (stmts_of m))
            para_names
        in
        let performer_done =
          List.concat_map
            (fun m ->
              List.concat_map
                (fun (from_para, to_para) ->
                  let names =
                    thru_range_names para_names from_para to_para
                  in
                  let rec suffixes = function
                    | [] -> []
                    | n :: rest ->
                        ((if n = m then [ rest ] else []) @ suffixes rest)
                  in
                  List.concat (suffixes names))
                all_called_ranges)
            performers
        in
        callees @ fall_through @ performer_done
      in
      let rec fix reached =
        let next =
          List.sort_uniq String.compare (reached @ expand reached)
        in
        if List.length next = List.length reached then reached
        else fix next
      in
      let seed =
        List.sort_uniq String.compare
          (range_later @ direct_callees para_names suffix_after_loop
         @ post_call)
      in
      let reached = fix seed in
      (* Members at-or-before the loop paragraph in a called THRU
         range containing it execute before the loop in that range
         execution (the c17/c26 lane-69 pins): the exit binding can
         never reach them through that range, so subtract them like
         the loop paragraph's own callees. *)
      let pre_loop =
        List.concat_map
          (fun (from_para, to_para) ->
            let names = thru_range_names para_names from_para to_para in
            let rec take = function
              | [] -> []
              | n :: rest ->
                  if n = lp then [ n ]
                  else (
                    match take rest with
                    | [] -> []
                    | t -> n :: t)
            in
            take names)
          all_called_ranges
      in
      List.filter
        (fun p ->
          (not (List.mem p (from_lp_set lp)))
          && not (List.mem p pre_loop))
        reached
    in
    (* A loop-counter read outside its own loop statement counts
       against the keep only when execution cannot carry the
       post-loop binding to it. Loop-machinery reads (the header, the
       increment) sit inside the loop statement and never count, nor
       do reads in the loop body (bound by the iteration). A use is
       reached when execution order carries the post-loop binding to
       it (Lane 86 r19): the same paragraph after the loop, a later
       paragraph of a called THRU range containing the loop paragraph,
       a paragraph PERFORMed from MAIN or any performer after the
       range call, or anything those reach through the performs
       graph. A use that precedes the loop in its own paragraph
       (lane-69 c17/c26/c62), or sits in a paragraph the loop
       paragraph performs (rk22/rv04 after the loop; the R15 take
       r15b2, n3-*, rk05 from inside it), is not reached: count.
       Source order is never consulted. Unknown statements stay
       conservative (count, as before). *)
    let use_reached_after (ls : loc) st =
      match (para_of_stmt ls, para_of_stmt st) with
      | Some lp, Some q ->
          if q = lp then after_span st ls
          else List.mem q (reached_set lp ls)
      | _ -> false
    in
    let loop_outside_use v =
      match loop_stmts v with
      | [] -> false
      | loops ->
          List.exists
            (fun (_op, st) ->
              (not (List.exists (fun ls -> ls = st) loops))
              && (not (List.exists (fun ls -> encloses ls st) loops))
              && not (List.exists (fun ls -> use_reached_after ls st) loops))
            (table_spans Utils.cbl84_unbound_uses v)
    in
    let has_nested_writer_reader v =
      List.exists
        (fun e ->
          is_nested e.spec.pname && reads_name e v && binds_name e.splice_body v)
        funcs
    in
    let rec pick = function
      | [] -> None
      | v :: rest ->
          let stage =
            if
              perform_marker_name v <> None
              || List.mem v generated
              || is_minted v || is_supplied v || is_declared v
              || has_flow_case_variant v
            then "prefilter"
            else if
              lane69_records v && List.mem v free && not (List.mem v params)
            then "defer"
            else if
              not
                (loop_outside_use v
                || (paste_binds_first_read v r false
                   && has_nested_writer_reader v))
            then "nonested"
            else "FIRE"
          in
          if stage <> "FIRE" then pick rest
          else (
            match Utils.cbl84_recorded_read_span v with
            | Some recloc -> Some (v, recloc)
            | None -> (
                match first_located_read v r with
                | Some loc -> Some (v, loc)
                | None -> pick rest))
    in
    pick names
  in
  (* Lane 86 r11 (review r9 B2): a paragraph marker sitting in a loop
     take branch of the pasted paragraph [f] that names a known shared
     function with results. The take arm resolves with no hole, so its
     paste ends in a unit/return stub and the take's writes never reach
     the caller rest (128 q1 c7 loop-context cells at b0 gave 0 for the
     COBOL value). Refuse located [CBL-84] instead of emitting the
     wrong value. *)
  let take_branch_unreached_callee f =
    let rec contains_self_app self t =
      match strip_located_term t with
      | TVar _ -> false
      | TApp (g, args) -> (
          match strip_located_term g with
          | TVar s when s = self -> true
          | _ ->
              contains_self_app self g
              || List.exists (contains_self_app self) args)
      | TLet (_, e, body) ->
          contains_self_app self e || contains_self_app self body
      | TLetCont (_, _, c, a) ->
          contains_self_app self c || contains_self_app self a
      | TIf (c, th, el) ->
          contains_self_app self c || contains_self_app self th
          || contains_self_app self el
      | TContApp (_, args) ->
          List.exists (contains_self_app self) args
      | TPrimApp (_, args, _) ->
          List.exists (contains_self_app self) args
      | _ -> false
    in
    let rec collect acc t =
      match strip_located_term t with
      | TLet (_, e, body) -> (
          match loop_self_of e with
          | Some self -> (
              let take_markers_here =
                take_markers_of_loop self e
              in
              collect (collect (take_markers_here @ acc) e) body)
          | None -> collect (collect acc e) body)
      | TLetCont (_, _, c, a) -> collect (collect acc c) a
      | TIf (c, th, el) -> collect (collect (collect acc c) th) el
      | TApp (g, args) -> List.fold_left collect (collect acc g) args
      | TContApp (_, args) | TPrimApp (_, args, _) ->
          List.fold_left collect acc args
      | _ -> acc
    and take_markers_of_loop self fixapp =
      let branches = ref [] in
      let rec walk t =
        match strip_located_term t with
        | TIf (c, th, el) ->
            let th_self = contains_self_app self th in
            let el_self = contains_self_app self el in
            if th_self <> el_self then
              branches :=
                (if th_self then el else th) :: !branches;
            walk c;
            walk th;
            walk el
        | TLet (_, e, body) ->
            walk e;
            walk body
        | TLetCont (_, _, c, a) ->
            walk c;
            walk a
        | TApp (g, args) ->
            walk g;
            List.iter walk args
        | TContApp (_, args) | TPrimApp (_, args, _) ->
            List.iter walk args
        | _ -> ()
      in
      walk fixapp;
      List.concat_map (fun b -> splice_markers [] b) (List.rev !branches)
    in
    let rec scan = function
      | [] -> None
      | n :: rest -> (
          match find n with
          | Some g when g.spec.results <> [] ->
              let v =
                match g.spec.results with
                | r :: _ -> r
                | [] -> n
              in
              Some (n, v)
          | _ -> scan rest)
    in
    scan (collect [] f.splice_body)
  in
  (* Lane 86 r14b (controller ruling 2026-11-21, option A, lane 69
     wins): the post-resolution unreached-names refusal is removed
     with the nested check above; lane 69's machinery refuses these
     reads located. *)
  (* Lane 86 r12 (controller ruling, merge with lane 69): lane 69
     owns the CBL-84 text. The only remaining shared-route
     [CBL-84] refusal is the loop-take guard below (a take-threading
     failure, not a name resolution); unreached-name refusals now
     come from lane 69's machinery with its own text. *)
  let lane86_refuse_cbl84_shared_route loc name reason =
    Error.raise_located loc
      (Printf.sprintf "error: [CBL-84] %s %s." name reason)
  in
  let is_lambda_head f =
    match strip_located_term f with
    | TValue (VBuiltin "lambda") -> true
    | _ -> false
  in
  (* Lane 86 r21 (review r19 B2): structural splice check.
     [splice_covers busy env fns lens repl carried t] is true iff every
     completion path through the pasted body [t] runs the caller-rest
     hole (or provably never falls through to it). [env] binds the
     [TLetCont] join continuations enclosing the current position to
     their bodies with the replacement/carried flags at the definition
     site, so a transfer ([TContApp]/[TPrimApp] to [k]) is covered
     exactly when [k]'s join body is covered — EXIT PERFORM / EXIT
     PERFORM CYCLE transfers fall through to the join and must carry
     the hole there. [fns] holds the self binders of enclosing [fix]
     loops: applying one re-enters the loop, so that path completes
     only via the loop's exits (checked where they occur textually).
     [lens] binds [let]-bound loop variables to their loop bodies: an
     application completes with the loop-exit value. [repl] mirrors
     [Utils.replace_terminal_unit]'s traversal: only
     continuation-reachable terminal units become the hole. [carried]
     mirrors [res_tail]'s hole threading: positions resolved hole-lessly
     (transfer/primitive arguments, halt/condition payloads, [TLet] RHS
     positions, which never embed the hole) cannot embed it. A
     [TLetCont] needs every path through both sides; halts and errors
     never fall through; anything else (values, unbound continuations,
     unselected markers) carries nothing. Nested selected markers
     count: resolving them embeds the hole on that path (their own
     splice is netted recursively during resolution). [busy] guards the
     join/loop chains: a transfer cycle that loops back without
     completing never falls through. *)
  let rec splice_covers busy env fns lens repl carried t =
    match strip_located_term t with
    | TValue VUnit -> repl
    | TVar v -> (
        match perform_marker_name v with
        | Some name ->
            carried && (match find name with Some _ -> true | None -> false)
        | None -> (
            match List.find_opt (fun (w, _) -> w = v) lens with
            | Some (_, body) ->
                (* A [let]-bound loop applied: it completes with its
                   loop-exit value, so it carries exactly what the loop
                   exits carry. A loop already on the current chain
                   re-enters without completing. *)
                if List.mem v busy then true
                else
                  splice_covers (v :: busy) env fns lens false carried body
            | None -> VarSet.mem v fns))
    | TLet (x, e, body) ->
        let lens' =
          match strip_located_term e with
          | TApp (f, [ lam ]) -> (
              match
                (strip_located_term f, strip_located_term lam)
              with
              | TValue (VBuiltin "fix"), TApp (g, [ varg; inner ])
                when is_lambda_head g -> (
                  match strip_located_term varg with
                  | TVar _ -> (x, inner) :: lens
                  | _ -> lens)
              | _ -> lens)
          | _ -> lens
        in
        splice_covers busy env fns lens false false e
        || splice_covers busy env fns lens' repl carried body
    | TLetCont (k, _, c, a) ->
        let env' = (k, (c, repl, carried)) :: env in
        splice_covers busy env' fns lens repl carried c
        && splice_covers busy env' fns lens false carried a
    | TIf (_, th, el) ->
        splice_covers busy env fns lens repl carried th
        && splice_covers busy env fns lens repl carried el
    | TApp (f, args) -> (
        match (strip_located_term f, args) with
        | TValue (VBuiltin "fix"), [ lam ] -> (
            match strip_located_term lam with
            | TApp (g, [ varg; inner ]) when is_lambda_head g -> (
                match strip_located_term varg with
                | TVar v ->
                    splice_covers busy env (VarSet.add v fns) lens false
                      carried inner
                | _ -> splice_covers busy env fns lens false carried lam)
            | _ -> splice_covers busy env fns lens false carried lam)
        | _ ->
            splice_covers busy env fns lens false carried f
            || List.exists (splice_covers busy env fns lens false carried)
                 args)
    | TContApp (k, _) -> covers_join busy env fns lens k
    | TPrimApp (_, _, k) -> covers_join busy env fns lens k
    | THalt _ | TError _ -> true
    | _ -> false
  and covers_join busy env fns lens k =
    match List.find_opt (fun (j, _) -> j = k) env with
    | None -> false
    | Some (_, (body, repl_def, carried_def)) ->
        (* A transfer runs the join body next; the body carries the hole
           exactly when it did at its definition site (resolution
           threads the hole into every join body independently of the
           jump sites). A join body already on the current transfer
           chain loops back without completing: an infinite transfer
           cycle never falls through, so it needs no hole. *)
        if List.mem k busy then true
        else splice_covers (k :: busy) env fns lens repl_def carried_def body
  in
  let rec res_tail bound t hole site =
    match t with
    | TLocated (loc, t) -> TLocated (loc, res_tail bound t hole (Some loc))
    | (TLet (x, e, body) as t_old) ->
        let carry t =
          Utils.cbl84_carry_binder ~from:t_old ~to_:t;
          t
        in
        let bound_body = VarSet.add x bound in
        let body' = res_tail bound_body body hole site in
        (match marker_at e with
        | Some (locs, name) -> (
            let call_site =
              match locs with loc :: _ -> Some loc | [] -> site
            in
            (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_SHARED_TAIL" with
            | Some "1" -> (
                match find name with
                | Some f
                  when not
                         (params_suppliable bound f.spec
                         && not (uses_var x body')) ->
                    Printf.eprintf
                      "SHARED-TAIL tlet-splice para=%s uses=%b missing=[%s]\n\
                       %!"
                      f.spec.pname (uses_var x body')
                      (String.concat ","
                         (List.filter
                            (fun p -> not (suppliable bound p))
                            f.spec.params))
                | _ -> ())
            | _ -> ());
            match find name with
            | Some f
              when (not (uses_var x body'))
                   && params_suppliable bound f.spec ->
                rewrap locs (build_call ~ctx ?site:call_site f.spec body')
            | Some f ->
                (* Lane 86 r23: a cycle member never pastes (its splice
                   body carries the cycle). Refuse located instead. *)
                (match f.spec.stag with
                 | Some _ ->
                     let missing =
                       List.filter
                         (fun p -> not (suppliable bound p))
                         f.spec.params
                     in
                     refuse_scc_paste ~missing call_site f.spec.pname
                 | None -> ());
                (* Lane 86 r11 (review r9 B2): the shared-route
                   fallback must never silently miscompile a loop
                   take (see below). Lane 86 r14b (controller ruling
                   2026-11-21, option A, lane 69 wins): the blanket
                   unreached-name refusal is gone — free survivors
                   are lane 69's located refusal (BE-CPS-WF at the
                   read, or did-you-mean CBL-84 at the operand).
                   The narrowed keep below refuses only names the
                   resolved paste binds anyway. *)
                (match take_branch_unreached_callee f with
                 | Some (gname, v) -> (
                     match call_site with
                     | None -> ()
                     | Some _ as loc ->
                         lane86_refuse_cbl84_shared_route loc v
                           (Printf.sprintf
                              "does not reach this shared-route loop \
                               take; the shared route cannot thread \
                               the take's writes (paragraph %s performs \
                               %s)"
                              f.spec.pname gname))
                 | None -> ());
                let s', _ =
                  substitute_paragraph_markers
                    [ (f.spec.pname, f.splice_body) ]
                    (TLet (x, e, body'))
                in
                let r = res_nohole site bound s' in
                (match keep_bound_unreached bound f r with
                 | None -> ()
                 | Some (v, loc) ->
                     Error.raise
                       (Error.StringRule
                          ( loc,
                            "BE-CPS-WF",
                            Printf.sprintf
                              "%s is read where no declaration or loop \
                               counter reaches it"
                              v )));
                r
            | None -> carry (TLet (x, res_nohole site bound e, body')))
        | None ->
            if uses_var x body' then
              match loop_self_of e with
              | Some _self when tail_applies_var x body' ->
                  (* Lane 86 r26 (review r22 B5b): a loop-start tail —
                     the closure bound here is independent of the
                     kernel exits (the tail application starts the
                     loop; the exits run during it). Resolving the
                     kernel hole-lessly strands exit markers as
                     pasted splices with raw unit terminals, dropping
                     the state the exits carry. Threading the node's
                     hole into the kernel lets exit markers receive
                     their rest (calls thread state through
                     parameters; splices thread the hole). Non-loop
                     closures keep the hole-less shape: their value
                     may genuinely escape through [body']. *)
                  carry (TLet (x, res_tail bound e hole site, body'))
              | _ -> carry (TLet (x, res_nohole site bound e, body'))
            else if hole_used e then res_tail bound e (Some body') site
            else
              let e' = res_tail bound e (Some body') site in
              if term_contains_phys body' e' then e'
              else carry (TLet (x, e', body')))
    | TVar v -> (
        match marker_func v with
        | Some f -> (
            match hole with
            | Some h when params_suppliable bound f.spec ->
                build_call ~ctx ?site f.spec h
            | Some h -> (
                (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_SHARED_TAIL" with
                | Some "1" ->
                    Printf.eprintf
                      "SHARED-TAIL splice-fallback para=%s missing=[%s] \
                       hole-istvar=%b\n\
                       %!"
                      f.spec.pname
                      (String.concat ","
                         (List.filter
                            (fun p -> not (suppliable bound p))
                            f.spec.params))
                      (match strip_located_term h with
                      | TVar _ -> true
                      | _ -> false)
                | _ -> ());
                (* Lane 86 r23: a cycle member never pastes (its splice
                   body carries the cycle). Refuse located instead. *)
                (match f.spec.stag with
                 | Some _ ->
                     let missing =
                       List.filter
                         (fun p -> not (suppliable bound p))
                         f.spec.params
                     in
                     refuse_scc_paste ~missing site f.spec.pname
                 | None -> ());
                (* Lane 86 r9: the caller binds no parameter (see
                   above) — splice the pasted expansion around the
                   hole instead of building a call with a free
                   variable. Lane 86 r11 (review r9 B2): the hole is
                   the caller rest, so it must run where the paste
                   completes. A paste ending in [VUnit] receives the
                   hole at every terminal unit; a paste ending in
                   its shared return application ([kname] applied to
                   the results, which never returns, so sequencing
                   the hole after it strands the caller rest with
                   stale binders — c7 at b0 gave 0 for 22) rebinds
                   the return continuation to the hole instead, so
                   the paste's tails invoke it with the computed
                   results exactly as a built call's return
                   continuation would. *)
                let s', _ =
                  substitute_paragraph_markers
                    [ (f.spec.pname, f.splice_body) ]
                    (TVar v)
                in
                let s1, no_hole =
                  if Utils.has_terminal_unit s' then
                    (Utils.replace_terminal_unit s' h, true)
                  else (s', false)
                in
                let rebinds =
                  List.mem f.spec.kname (body_free_vars_list s1)
                in
                let s2 =
                  if rebinds then
                    TLetCont (f.spec.kname, f.spec.results, h, s1)
                  else s1
                in
                (* Lane 86 r21 (structural net, review r19 B2): the hole is
                   the caller rest, so it must run where the paste
                   completes. The splice is exempt only if EVERY
                   completion path of the pasted body carries the hole
                   ([splice_covers]): a placed hole at every
                   continuation-reachable terminal unit, a rebound
                   shared return continuation, a nested marker on every
                   path (their own splices are netted recursively during
                   resolution), or a path that provably never falls
                   through (halt/error, or an infinite transfer cycle).
                   EXIT PERFORM / EXIT PERFORM CYCLE transfers fall
                   through to the join and never exempt by themselves;
                   a [TLetCont] needs every path through both sides.
                   Otherwise refuse with a located error at the read
                   that caused it instead of emitting the wrong value
                   (the r11 shape: a loop arm resolves with no hole; the
                   r19 existence tests let nine such pastes through as
                   unit stubs at budget 0). A unit hole (program end)
                   has nothing to run. Test-only override
                   [CABOL_DEBUG_STRUCT_NET=0] restores the r19 existence
                   tests for the mutation check. *)
                let legacy_net_ok () =
                  (* Test-only override for the r21 mutation check:
                     [CABOL_DEBUG_STRUCT_NET=0] restores the r19
                     existence tests ([no_hole]/[hole_used]/transfer
                     presence). Never set in normal builds. *)
                  match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_STRUCT_NET" with
                  | Some "0" ->
                      let rec has_transfer t =
                        match strip_located_term t with
                        | TContApp _ -> true
                        | TLet (_, e, body) ->
                            has_transfer e || has_transfer body
                        | TLetCont (_, _, c, a) ->
                            has_transfer c || has_transfer a
                        | TIf (c, th, el) ->
                            has_transfer c || has_transfer th
                            || has_transfer el
                        | TApp (f, args) ->
                            has_transfer f
                            || List.exists has_transfer args
                        | TPrimApp (_, args, _) ->
                            List.exists has_transfer args
                        | TSelect (e, _) -> has_transfer e
                        | THalt t -> has_transfer t
                        | _ -> false
                      in
                      no_hole || hole_used s1 || has_transfer s1
                  | _ -> false
                in
                (match strip_located_term h with
                 | TValue VUnit -> ()
                 | _ when rebinds -> ()
                 | _
                   when
                     splice_covers [] [] VarSet.empty [] true true s'
                     || legacy_net_ok () ->
                     ()
                 | _ ->
                     let unsupplied =
                       List.filter
                         (fun p -> not (suppliable bound p))
                         f.spec.params
                     in
                     let v0 =
                       match unsupplied with
                       | v :: _ -> v
                       | [] -> f.spec.pname
                     in
                     let loc =
                       match
                         List.find_map
                           (fun v -> first_located_read v s1)
                           unsupplied
                       with
                       | Some loc -> Some loc
                       | None -> (
                           match site with
                           | Some _ as loc -> loc
                           | None -> !Utils.current_stmt_loc)
                     in
                     Error.raise_located loc
                       (Printf.sprintf
                          "error: [CBL-84] %s is read in the \
                           shared-route splice of paragraph %s, whose \
                           body ends with no continuation for the rest \
                           of the program; the shared route cannot \
                           thread the caller rest past it."
                          v0 f.spec.pname));
                let r =
                  if no_hole then res_nohole site bound s2
                  else res_tail bound s2 (Some h) site
                in
                (match keep_bound_unreached bound f r with
                 | None -> ()
                 | Some (v, loc) ->
                     Error.raise
                       (Error.StringRule
                          ( loc,
                            "BE-CPS-WF",
                            Printf.sprintf
                              "%s is read where no declaration or loop \
                               counter reaches it"
                              v )));
                r)
            | None ->
                (* Lane 86 r23: a cycle member never pastes (its splice
                   body carries the cycle). Refuse located instead. *)
                (match f.spec.stag with
                 | Some _ ->
                     let missing =
                       List.filter
                         (fun p -> not (suppliable bound p))
                         f.spec.params
                     in
                     refuse_scc_paste ~missing site f.spec.pname
                 | None -> ());
                let s', _ =
                  substitute_paragraph_markers
                    [ (f.spec.pname, f.splice_body) ]
                    (TVar v)
                in
                res_nohole site bound s')
        | None -> t)
    | (TIf (c, th, el) as t_old) ->
        let t =
          TIf
            ( res_nohole site bound c,
              res_tail bound th hole site,
              res_tail bound el hole site )
        in
        Utils.cbl84_carry_binder ~from:t_old ~to_:t;
        t
    | (TLetCont (k, ps, c, a) as t_old) ->
        (* Join parameters scope over the join body only; the
           continuation name scopes over both (the argument invokes
           it). *)
        let bound_c =
          VarSet.add k
            (List.fold_left (fun s p -> VarSet.add p s) bound ps)
        in
        let bound_a = VarSet.add k bound in
        let t =
          TLetCont
            (k, ps, res_tail bound_c c hole site, res_tail bound_a a hole site)
        in
        Utils.cbl84_carry_binder ~from:t_old ~to_:t;
        t
    | (TApp (f, [ varg; inner ]) as t_old) when is_lambda_head f -> (
        match strip_located_term varg with
        | TVar v ->
            let t =
              TApp
                ( f,
                  [ varg; res_tail (VarSet.add v bound) inner hole site ] )
            in
            Utils.cbl84_carry_binder ~from:t_old ~to_:t;
            t
        | _ ->
            let t =
              TApp
                ( res_tail bound f hole site,
                  [ varg; res_tail bound inner hole site ] )
            in
            Utils.cbl84_carry_binder ~from:t_old ~to_:t;
            t)
    | (TApp (f, args) as t_old) ->
        let t =
          TApp
            ( res_tail bound f hole site,
              List.map (fun a -> res_tail bound a hole site) args )
        in
        Utils.cbl84_carry_binder ~from:t_old ~to_:t;
        t
    | TContApp (k, args) ->
        TContApp (k, List.map (res_nohole site bound) args)
    | TPrimApp (op, args, k) ->
        TPrimApp (op, List.map (res_nohole site bound) args, k)
    | TSelect (e, fld) -> TSelect (res_nohole site bound e, fld)
    | THalt t -> THalt (res_nohole site bound t)
    | (TConstr _ | TCase _) -> t
    | (TValue _ | TError _) -> t
  and res_nohole site bound t = res_tail bound t None site in
  let bound0 =
    List.fold_left (fun s v -> VarSet.add v s) VarSet.empty seed
  in
  (* Lane 86 r37 (review r36 B7): the join repair runs before
     marker resolution, so markers are still visible for expansion;
     [repair_bound]/[marker_reads]/[marker_writes] default to today's
     shape (seed only, shared entries only, arm results only). *)
  let term =
    repair_lane86_joins funcs ~seed ~repair_bound ~marker_reads
      ~marker_writes term
  in
  res_tail bound0 term top_hole None
