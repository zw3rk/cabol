(** Post-factor UPLC sharing (lane 43, option D).

    Runs last in the O3 pipeline, after
    {!Optimize.factor_repeated_subtrees}. It shares the repeated UPLC
    subterms the factoring CEK guard strands: loop-exit continuation
    subterms whose occurrence multiplicity the factoring flow analysis
    cannot bound ([None]), plus saving-positive fee-refused groups whose
    parameter spine shrinks under scope agreement.

    The cost model is literally shared: bit widths, fee prices and step
    costs come from {!Factor_model}. What differs from the factoring
    pass is only the multiplicity bound (ancestor-bounded, below) and
    the rewrite scope (at the occurrences' common ancestor, not the
    prelude top).

    Soundness argument. Sharing introduces exactly one new definition
    [f = (lam p1 ... (lam pn body))] as a *value* (a lambda; a closed
    body additionally takes a dummy unit parameter, exactly like the
    factoring pass) bound at the occurrences' common ancestor [A], plus
    one call per occurrence site with the occurrence's own free
    variables (variables are values: cannot fail or diverge). Hence:
    the shared body evaluates exactly where and as often as the copy
    it replaces ran — same value, same failure, same effect order
    (error/trace/failing builtins fire exactly when and as often as
    before); laziness is preserved because [Delay]- and
    [Lambda]-headed subterms are never candidates and the call always
    lands at the strict-headed occurrence site; hygiene holds because
    [f] and the parameters are globally fresh and scope agreement is
    verified by complete-name resolution (same-text/different-unique
    binders never conflate; shadowing between [A] and any occurrence
    refuses the group). In scope-agreed mode the body is shared
    verbatim (no parameters), which is sound only because that mode
    additionally requires every occurrence's ordered free-variable
    slot list to equal the first one's: with the same shape key, the
    occurrences are then the same term up to locations and
    alpha-equal binders, so one body computes every copy. Same
    free-name SET with different slot order ([E[a,b]] vs [E[b,a]])
    must share in params mode instead, which passes each occurrence's
    own slot variables positionally. Only [Lambda]/[Apply] nodes are
    introduced.

    Multiplicity bound (the only new analysis). Every occurrence must
    lie under one common strict ancestor [A] ([Case]/[Apply]/[Force]:
    each evaluates its strict children at most once per own
    evaluation, and at most one case branch runs), and [A]'s own
    evaluations are bounded structurally from the root. But the
    charged call count is NOT count x mult(A): each occurrence's FULL
    root-first path is walked, so loops, forwarded closures and
    forced delays on the ancestor-to-occurrence suffixes are charged
    (or refuse) per occurrence, and the group total is the sum of the
    per-occurrence path bounds. The walk rules: lets, branches,
    scrutinees and forces cost one per counted evaluation; a lambda
    entered anywhere but a beta-redex head, the program root, a pure
    straight-line nesting, or the dispatch-applied prefix of an
    exactly saturated case-branch spine is an escaping value of
    unknown application count and refuses (forwarded closures, bool
    branches, over-saturated branch tails, unknown saturation);
    entering a [Delay] body
    refuses (its forcing is unknown) except single-forced branch
    thunks; an argument-position lambda whose enclosing call head is
    the Z fixpoint combinator — inline (supplied as [~is_z]) or
    let-bound on the walked path (the same constructor recognition
    the factoring flow analysis uses) — counts the policy 33 contacts
    per level, nested levels multiplying (the R7 policy number of the
    factoring guard). The shared definition sits at [A], so its
    binding steps are charged mult(A) times. Like the factoring guard
    this is the project's typical-transaction policy, not a data-bound
    proof. Anything else refuses.

    Decision. A share is taken only when the model saving clears a
    128-bit noise margin (the flat model tracks measured sizes within
    ~1 %; this margin is unrelated to the factoring pass's removed
    48-bit margin) AND the fee rule holds: bytes*44 covers added
    steps (definition binding 3 per [A] evaluation plus 3k per call
    times the bounded total) at 6.9236 lovelace/step. The estimator
    plus margin is only a pre-filter: every applied take is then
    verified with the real flat encoder ([Flat_encode], bit-exact
    against the ledger decoder) and undone unless the full program
    bytes strictly shrink, so shipped shrinking is measured, not
    modeled; unmeasurable terms fail closed (the take is undone).
    The fee comparison is then re-run on the measured byte delta
    ([before_len - after_len]) against the same charged steps, and
    the take is undone when the measured saving does not cover them.
    Greedy largest-saving-first with recomputation after each take,
    like the factoring pass; vetoed takes are skipped in later
    rounds.

    Source maps: the call keeps the occurrence's outermost location on
    its head and each argument keeps its occurrence-site span; the
    shared body keeps the first occurrence's spans. No new node kinds,
    so the map stays valid V3. *)

open Uplc_ast

(** Structural view: [TLocated] is transparent everywhere below. *)
let rec view = function TLocated (_, t) -> view t | t -> t

(** Split one outer location wrapper, if present. *)
let strip_outer_loc = function TLocated (loc, t) -> (Some loc, t) | t -> (None, t)

(** Re-wrap a bare term in an outer location, if there was one. *)
let with_outer_loc outer bare =
  match outer with None -> bare | Some loc -> TLocated (loc, bare)

(** Complete-name set (structural comparison: de Bruijn by index, names
    by text then unique — the same order as the factoring key). *)
module NSet = Set.Make (struct
  type t = name

  let compare = Stdlib.compare
end)

(** Trivial leaves never pay back a shared definition. *)
let is_trivial term =
  match view term with Var _ | Constant _ | Builtin _ | Error -> true | _ -> false

(** Lazy-headed subterms are never candidates: abstracting a [Delay] or
    [Lambda] occurrence would move evaluation from lazy to strict. *)
let is_lazy_head term =
  match view term with Delay _ | Lambda _ -> true | _ -> false

(** Grouping key: alpha-insensitive shape with free-variable slots.
    Mirrors the factoring pass's parameterized key ([Optimize] keeps
    the original): bound variables canonicalize per root (one counter
    per call, so sibling scopes never collide); free de Bruijn indices
    stay literal (position-dependent: refused as parameters later);
    prelude names stay literal (visible at the shared definition site);
    every other free name becomes a first-appearance slot. Two roots
    share a key exactly when they have the same shape over the same
    free-variable structure. [TLocated] wrappers are absent from keys.
    Slot assignment order (function before argument, scrutinee before
    branches) matches the occurrence-slot reader below, so calls pass
    arguments positionally. *)
type skey =
  | SKBound of int
  | SKPrelude of name
  | SKSlot of int
  | SKFreeDb of int
  | SKConst of constant
  | SKBuiltin of default_fun
  | SKError
  | SKLambda of int * skey
  | SKApply of skey * skey
  | SKDelay of skey
  | SKForce of skey
  | SKCase of skey * skey list
  | SKConstr of int * skey list

let rec compare_skey a b =
  match (a, b) with
  | SKBound x, SKBound y -> Int.compare x y
  | SKBound _, _ -> -1 | _, SKBound _ -> 1
  | SKPrelude x, SKPrelude y -> Stdlib.compare x y
  | SKPrelude _, _ -> -1 | _, SKPrelude _ -> 1
  | SKSlot x, SKSlot y -> Int.compare x y
  | SKSlot _, _ -> -1 | _, SKSlot _ -> 1
  | SKFreeDb x, SKFreeDb y -> Int.compare x y
  | SKFreeDb _, _ -> -1 | _, SKFreeDb _ -> 1
  | SKConst x, SKConst y -> Stdlib.compare x y
  | SKConst _, _ -> -1 | _, SKConst _ -> 1
  | SKBuiltin x, SKBuiltin y -> Stdlib.compare x y
  | SKBuiltin _, _ -> -1 | _, SKBuiltin _ -> 1
  | SKError, SKError -> 0
  | SKError, _ -> -1 | _, SKError -> 1
  | SKLambda (i1, b1), SKLambda (i2, b2) ->
      let c = Int.compare i1 i2 in
      if c <> 0 then c else compare_skey b1 b2
  | SKLambda _, _ -> -1 | _, SKLambda _ -> 1
  | SKApply (f1, x1), SKApply (f2, x2) ->
      let c = compare_skey f1 f2 in
      if c <> 0 then c else compare_skey x1 x2
  | SKApply _, _ -> -1 | _, SKApply _ -> 1
  | SKDelay t1, SKDelay t2 -> compare_skey t1 t2
  | SKDelay _, _ -> -1 | _, SKDelay _ -> 1
  | SKForce t1, SKForce t2 -> compare_skey t1 t2
  | SKForce _, _ -> -1 | _, SKForce _ -> 1
  | SKCase (c1, bs1), SKCase (c2, bs2) ->
      let c = compare_skey c1 c2 in
      if c <> 0 then c
      else
        let rec lists a b =
          match (a, b) with
          | [], [] -> 0 | [], _ -> -1 | _, [] -> 1
          | x1 :: r1, x2 :: r2 ->
              let d = compare_skey x1 x2 in
              if d <> 0 then d else lists r1 r2
        in
        lists bs1 bs2
  | SKConstr (t1, fs1), SKConstr (t2, fs2) ->
      let c = Int.compare t1 t2 in
      if c <> 0 then c
      else
        let rec lists a b =
          match (a, b) with
          | [], [] -> 0 | [], _ -> -1 | _, [] -> 1
          | x1 :: r1, x2 :: r2 ->
              let d = compare_skey x1 x2 in
              if d <> 0 then d else lists r1 r2
        in
        lists fs1 fs2
  | SKConstr _, _ -> -1 | _, SKConstr _ -> 1

module GroupMap = Map.Make (struct
  type t = skey

  let compare = compare_skey
end)

(** Shape key plus free-variable slots of one occurrence, used only for
    the rewritten call sites (each occurrence keeps its own names, so
    its slots are read from the occurrence itself, not the group). *)
let shape_of prelude term =
  let counter = ref 0 in
  let slots = ref [] in
  let slot_of name =
    let rec index i = function
      | [] -> None
      | slot :: _ when slot = name -> Some i
      | _ :: rest -> index (i + 1) rest
    in
    match index 0 !slots with
    | Some i -> i
    | None ->
        slots := !slots @ [ name ];
        List.length !slots - 1
  in
  let rec go bound_env = function
    | TLocated (_, t) -> go bound_env t
    | Var (Name _ as name) -> (
        match List.assoc_opt name bound_env with
        | Some canonical -> SKBound canonical
        | None ->
            if NSet.mem name prelude then SKPrelude name else SKSlot (slot_of name))
    | Var (DeBruijn i) -> SKFreeDb i
    | Lambda ((Name _ as name), body) ->
        let canonical = !counter in
        incr counter;
        SKLambda (canonical, go ((name, canonical) :: bound_env) body)
    | Lambda (DeBruijn i, body) -> SKLambda (i, go bound_env body)
    | Apply (f, x) ->
        let f' = go bound_env f in
        let x' = go bound_env x in
        SKApply (f', x')
    | Delay t -> SKDelay (go bound_env t)
    | Force t -> SKForce (go bound_env t)
    | Case (scrutinee, branches) ->
        let scrutinee' = go bound_env scrutinee in
        let branches' = List.map (go bound_env) branches in
        SKCase (scrutinee', branches')
    | Constr (tag, fields) ->
        let fields' = List.map (go bound_env) fields in
        SKConstr (tag, fields')
    | Constant c -> SKConst c
    | Builtin b -> SKBuiltin b
    | Error -> SKError
  in
  let key = go [] term in
  (key, !slots)

(** Bottom-up census summary: the alpha-invariant key, first-appearance
    slots and counter-lambda count of one subterm in its own root frame.
    one node's own-root-frame result exactly as [shape_of] computes
    it per subterm (same key constructors and ordering, same slot
    order, same pre-order counter canonicals), but built from the
    children's summaries instead of rebuilt from scratch, turning the
    per-round census from quadratic into linear. *)
type summary = { key : skey; slots : name list; nlam : int }

(** Shift bound-variable canonicals by [bump], remap free slots through
    [remap] (a sibling's slots take the low indices), and optionally
    bind slot [bind] to [SKBound 0] (renumbering higher slots down).
    One traversal serves lambda-binding and application merging. De
    Bruijn indices and literals are untouched. *)
let rec adjust_key ~bump ~remap ~bind key =
  let adj k = adjust_key ~bump ~remap ~bind k in
  match key with
  | SKBound i -> SKBound (i + bump)
  | SKLambda (c, b) -> SKLambda (c + bump, adj b)
  | SKSlot i -> (
      match bind with
      | Some j when i = j -> SKBound 0
      | Some j when i > j -> SKSlot (i - 1)
      | _ -> (
          match remap with None -> SKSlot i | Some r -> SKSlot (r i)))
  | SKApply (f, x) -> SKApply (adj f, adj x)
  | SKDelay t -> SKDelay (adj t)
  | SKForce t -> SKForce (adj t)
  | SKCase (s, bs) -> SKCase (adj s, List.map adj bs)
  | SKConstr (tag, fs) -> SKConstr (tag, List.map adj fs)
  | (SKPrelude _ | SKFreeDb _ | SKConst _ | SKBuiltin _ | SKError) as a -> a

(** Merge a function's slots with its argument's: the function's slots
    keep their indices; new argument slots append in encounter order.
    Returns the merged list plus the argument-frame to merged-frame
    index map. *)
let merge_slots slots_f slots_x =
  let merged = ref slots_f in
  let find n =
    let rec go i = function
      | [] -> None
      | s :: _ when s = n -> Some i
      | _ :: r -> go (i + 1) r
    in
    go 0 !merged
  in
  let remap =
    List.map
      (fun n ->
        match find n with
        | Some j -> j
        | None ->
            merged := !merged @ [ n ];
            List.length !merged - 1)
      slots_x
  in
  let table = Array.of_list remap in
  (!merged, fun i -> table.(i))

(** Position of a name in a slot list (structural name identity, the
    same equality [shape_of] uses). *)
let index_of_name name slots =
  let rec go i = function
    | [] -> None
    | s :: _ when s = name -> Some i
    | _ :: r -> go (i + 1) r
  in
  go 0 slots

(** Combine helpers: one node's summary from its children's, in the
    node's own root frame. Shared by the census walk and the
    single-pass rewriter so both key identically. *)
let sum_var prelude name =
  if NSet.mem name prelude then { key = SKPrelude name; slots = []; nlam = 0 }
  else { key = SKSlot 0; slots = [ name ]; nlam = 0 }

let sum_db i = { key = SKFreeDb i; slots = []; nlam = 0 }

let sum_lambda name (sb : summary) =
  let bind = index_of_name name sb.slots in
  let key =
    SKLambda (0, adjust_key ~bump:1 ~remap:None ~bind sb.key)
  in
  let slots =
    match bind with
    | None -> sb.slots
    | Some j -> List.filteri (fun i _ -> i <> j) sb.slots
  in
  { key; slots; nlam = sb.nlam + 1 }

let sum_lambda_db i (sb : summary) =
  { key = SKLambda (i, sb.key); slots = sb.slots; nlam = sb.nlam }

let sum_apply (sf : summary) (sx : summary) =
  let merged, remap = merge_slots sf.slots sx.slots in
  let key =
    SKApply
      (sf.key, adjust_key ~bump:sf.nlam ~remap:(Some remap) ~bind:None sx.key)
  in
  { key; slots = merged; nlam = sf.nlam + sx.nlam }

let sum_delay (s : summary) = { key = SKDelay s.key; slots = s.slots; nlam = s.nlam }

let sum_force (s : summary) = { key = SKForce s.key; slots = s.slots; nlam = s.nlam }

let sum_case (ss : summary) sbs =
  let merged = ref ss.slots in
  let bump = ref ss.nlam in
  let keys =
    List.map
      (fun sb ->
        let merged', remap = merge_slots !merged sb.slots in
        merged := merged';
        let k = adjust_key ~bump:!bump ~remap:(Some remap) ~bind:None sb.key in
        bump := !bump + sb.nlam;
        k)
      sbs
  in
  { key = SKCase (ss.key, keys); slots = !merged; nlam = !bump }

let sum_constr tag sfs =
  let merged = ref [] in
  let bump = ref 0 in
  let keys =
    List.map
      (fun sb ->
        let merged', remap = merge_slots !merged sb.slots in
        merged := merged';
        let k = adjust_key ~bump:!bump ~remap:(Some remap) ~bind:None sb.key in
        bump := !bump + sb.nlam;
        k)
      sfs
  in
  { key = SKConstr (tag, keys); slots = !merged; nlam = !bump }

let sum_const c = { key = SKConst c; slots = []; nlam = 0 }

let sum_builtin b = { key = SKBuiltin b; slots = []; nlam = 0 }

let sum_error = { key = SKError; slots = []; nlam = 0 }

(** Child steps from the core root (function child, argument, lambda
    body, scrutinee, nth branch, force body). Location wrappers carry
    no step. Delay bodies carry no step either: any path that would
    descend into one refuses later, so no group is located through a
    delay. *)
type step = F | X | B | S | R of int | Bang | C of int

(** One repeated group: first occurrence, syntactic count, every
    occurrence as a root-first step path plus its term (physical
    references, never copied) plus its OWN free-variable slots in
    first-appearance order (slot order is positionally significant:
    [E[a,b]] and [E[b,a]] share a key and a free-name set but compute
    different values), the first occurrence's free-variable slots in
    first-appearance order, and its exact standalone flat width in
    bits. *)
type group = {
  first : term;
  count : int;
  occs : (step list * term * name list) list;
  slots : name list;
  bits : int;
}

(** Raw census entry: pre-order index, path, term and slots per
    recorded occurrence (post-order recording; the index restores
    pre-order first/occurrence order afterwards). *)
type raw_entry = {
  r_count : int;
  r_occs : (int * step list * term * name list) list;
}

(** All names occurring anywhere in a term (binders and variables,
    free or bound). Fresh shared names avoid every one. *)
let all_names term =
  let found = ref NSet.empty in
  let rec walk = function
    | TLocated (_, t) -> walk t
    | Lambda (name, body) ->
        found := NSet.add name !found;
        walk body
    | Apply (f, x) ->
        walk f;
        walk x
    | Delay t -> walk t
    | Force t -> walk t
    | Case (scrutinee, branches) ->
        walk scrutinee;
        List.iter walk branches
    | Constr (_, fields) -> List.iter walk fields
    | Var (Name _ as name) -> found := NSet.add name !found
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk term;
  !found

(** Free complete names of one occurrence plus whether it mentions a
    free de Bruijn index (position-dependent: never a parameter). *)
let free_of term =
  let free = ref NSet.empty in
  let has_db = ref false in
  let rec go bound = function
    | TLocated (_, t) -> go bound t
    | Var (Name _ as name) -> if not (List.mem name bound) then free := NSet.add name !free
    | Var (DeBruijn _) -> has_db := true
    | Lambda (name, body) -> go (name :: bound) body
    | Apply (f, x) ->
        go bound f;
        go bound x
    | Delay t -> go bound t
    | Force t -> go bound t
    | Case (scrutinee, branches) ->
        go bound scrutinee;
        List.iter (go bound) branches
    | Constr (_, fields) -> List.iter (go bound) fields
    | Constant _ | Builtin _ | Error -> ()
  in
  go [] term;
  (!free, !has_db)

(** Binders occurring anywhere in a term (complete names). *)
let binders_of term =
  let found = ref NSet.empty in
  let rec walk = function
    | TLocated (_, t) -> walk t
    | Lambda (name, body) ->
        found := NSet.add name !found;
        walk body
    | Apply (f, x) ->
        walk f;
        walk x
    | Delay t -> walk t
    | Force t -> walk t
    | Case (scrutinee, branches) ->
        walk scrutinee;
        List.iter walk branches
    | Constr (_, fields) -> List.iter walk fields
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk term;
  !found

(** A forced-builtin prelude definition: [(force (builtin b))],
    possibly doubly forced, looking through locations. Mirrors the
    factoring pass's shape (the prelude sits outermost by the time
    this pass runs). *)
let is_prelude_defn term =
  match strip_outer_loc term with
  | _, Force (Builtin _) -> true
  | _, Force t -> (match view t with Force (Builtin _) -> true | _ -> false)
  | _ -> false

(** Peel the outermost forced-builtin prelude lets, outermost first.
    The shared definitions go just inside them, where the prelude
    names stay in scope. *)
let split_prelude term =
  let rec go acc term =
    match strip_outer_loc term with
    | _, Apply (Lambda (name, body), defn) when is_prelude_defn defn -> go ((name, defn) :: acc) body
    | _ -> (List.rev acc, term)
  in
  go [] term

(** True when the core mentions any de Bruijn name. The shared
    definition shifts free de Bruijn indices at insertion, so the
    whole pass refuses then (the compile path never produces them:
    named terms only). *)
let rec core_has_debruijn = function
  | TLocated (_, t) -> core_has_debruijn t
  | Var (DeBruijn _) -> true
  | Lambda (DeBruijn _, _) -> true
  | Lambda (_, body) -> core_has_debruijn body
  | Apply (f, x) -> core_has_debruijn f || core_has_debruijn x
  | Delay t | Force t -> core_has_debruijn t
  | Case (scrutinee, branches) -> core_has_debruijn scrutinee || List.exists core_has_debruijn branches
  | Constr (_, fields) -> List.exists core_has_debruijn fields
  | Var _ | Constant _ | Builtin _ | Error -> false

(** Locate every repeated candidate: one bottom-up walk computing one
    grouping key per candidate subterm (non-trivial, strict-headed, at
    least 64 bits). Paths are root-first step lists. Keys and slots
    come from one linear bottom-up pass; exact standalone flat bits
    are measured once per occurrence of a repeated group only, so the
    census as a whole is linear instead of quadratic. Recording is
    post-order but each occurrence carries its pre-order index, and the
    surviving first/occurrence order is exactly the old pre-order one. *)
let locate_groups prelude core =
  (* E3: accumulate in a hash table (O(1) inserts); the final groups are
     still built into a [GroupMap] below, so iteration order and every
     record are unchanged. *)
  let table = Hashtbl.create 65536 in
  let pre = ref 0 in
  let record key slots term path idx =
    let entry =
      match Hashtbl.find_opt table key with
      | None -> { r_count = 1; r_occs = [ (idx, path, term, slots) ] }
      | Some g ->
          {
            r_count = g.r_count + 1;
            r_occs = (idx, path, term, slots) :: g.r_occs;
          }
    in
    Hashtbl.replace table key entry
  in
  let rec walk rev_path term : summary =
    let idx = !pre in
    incr pre;
    let s =
      match view term with
      | TLocated _ -> assert false (* unreachable: [view] strips *)
      | Var (Name _ as name) -> sum_var prelude name
      | Var (DeBruijn i) -> sum_db i
      | Lambda ((Name _ as name), body) ->
          let sb = walk (B :: rev_path) body in
          sum_lambda name sb
      | Lambda (DeBruijn i, body) ->
          let sb = walk (B :: rev_path) body in
          sum_lambda_db i sb
      | Apply (f, x) ->
          (* Sequenced with let-in (never nested calls): OCaml
             argument evaluation order is unspecified, and the
             pre-order index must match visit order exactly. *)
          let sf = walk (F :: rev_path) f in
          let sx = walk (X :: rev_path) x in
          sum_apply sf sx
      | Delay t -> sum_delay (walk (B :: rev_path) t)
      | Force t -> sum_force (walk (Bang :: rev_path) t)
      | Case (scrutinee, branches) ->
          let ss = walk (S :: rev_path) scrutinee in
          let sbs = List.mapi (fun i b -> walk (R i :: rev_path) b) branches in
          sum_case ss sbs
      | Constr (tag, fields) ->
          let sfs = List.mapi (fun i f -> walk (C i :: rev_path) f) fields in
          sum_constr tag sfs
      | Constant c -> sum_const c
      | Builtin b -> sum_builtin b
      | Error -> sum_error
    in
    (if (not (is_trivial term)) && (not (is_lazy_head term)) then
       record s.key s.slots term (List.rev rev_path) idx);
    s
  in
  let _ = walk [] core in
  (* Gate occurrences on exact standalone bits; the surviving first is
     the pre-order-first passing occurrence and the surviving order is
     reverse pre-order, exactly as the old per-subterm gate recorded.
     Per-occurrence slots survive (the agreed/params decision reads
     every occurrence's ordered slot list, not just the first's). *)
  Hashtbl.fold
    (fun key g acc ->
      if g.r_count < 2 then
        (* Singletons are never decided (all consumers require
           count >= 2); keep them structurally with unread bits. *)
        match g.r_occs with
        | [] -> acc (* unreachable: count >= 1 *)
        | (_, p, t, sl) :: _ ->
            GroupMap.add key
              { first = t; count = g.r_count; occs = [ (p, t, sl) ]; slots = sl; bits = -1 }
              acc
      else
        (* E3: the estimator is key-determined (bound-var cost is
           structural depth, free/prelude names cost a flat 12,
           locations are stripped), so every occurrence of one key
           estimates identically: measure the pre-order-first
           occurrence once instead of every occurrence. The group
           record built below is exactly the old one (same
           first/occs/slots/bits/count), so every decide is unchanged. *)
        let asc =
          List.sort (fun (a, _, _, _) (b, _, _, _) -> compare a b) g.r_occs
        in
        (match asc with
        | [] | [ _ ] -> acc (* unreachable: r_count >= 2 here *)
        | (_, _, t0, sl0) :: _ ->
            let b0 = Factor_model.factor_flat_bits t0 in
            if b0 < Factor_model.min_factor_bits then acc
            else
              let occs =
                List.map
                  (fun (_, p, t, sl) -> (p, t, sl))
                  (List.sort
                     (fun (a, _, _, _) (b, _, _, _) -> compare b a)
                     asc)
              in
              GroupMap.add key
                {
                  first = t0;
                  count = List.length asc;
                  occs;
                  slots = sl0;
                  bits = b0;
                }
                acc))
    table GroupMap.empty

(** Follow root-first steps from a term (location-transparent). Raises
    [Not_found] on a corrupt path. *)
let rec descend term steps =
  match steps with
  | [] -> term
  | s :: rest -> (
      match view term with
      | Apply (f, x) -> (
          match s with F -> descend f rest | X -> descend x rest | _ -> raise Not_found)
      | Lambda (_, b) -> (match s with B -> descend b rest | _ -> raise Not_found)
      | Delay t -> (match s with B -> descend t rest | _ -> raise Not_found)
      | Force t -> (match s with Bang -> descend t rest | _ -> raise Not_found)
      | Case (sc, bs) -> (
          match s with
          | S -> descend sc rest
          | R i -> (
              match List.nth_opt bs i with Some b -> descend b rest | None -> raise Not_found)
          | _ -> raise Not_found)
      | Constr (_, fs) -> (
          match s with
          | C i -> (
              match List.nth_opt fs i with Some f -> descend f rest | None -> raise Not_found)
          | _ -> raise Not_found)
      | TLocated _ -> raise Not_found (* unreachable: [view] strips *)
      | Var _ | Constant _ | Builtin _ | Error -> raise Not_found)

(** Longest common prefix of the occurrence paths: the steps from the
    core root to the nearest common ancestor. *)
let common_prefix paths =
  let rec two a b =
    match (a, b) with s1 :: r1, s2 :: r2 when s1 = s2 -> s1 :: two r1 r2 | _ -> []
  in
  match paths with [] -> [] | p :: rest -> List.fold_left two p rest

(** Binders collected along root-first steps (complete names). *)
let rec binders_along term steps acc =
  match steps with
  | [] -> acc
  | s :: rest -> (
      match view term with
      | Lambda (n, b) when s = B -> binders_along b rest (n :: acc)
      | Apply (f, x) -> (
          match s with F -> binders_along f rest acc | X -> binders_along x rest acc | _ -> raise Not_found)
      | Delay t when s = B -> binders_along t rest acc
      | Force t when s = Bang -> binders_along t rest acc
      | Case (sc, bs) -> (
          match s with
          | S -> binders_along sc rest acc
          | R i -> (
              match List.nth_opt bs i with Some b -> binders_along b rest acc | None -> raise Not_found)
          | _ -> raise Not_found)
      | Constr (_, fs) -> (
          match s with
          | C i -> (
              match List.nth_opt fs i with Some f -> binders_along f rest acc | None -> raise Not_found)
          | _ -> raise Not_found)
      | _ -> raise Not_found)

(** Default-off progress notes under the same flag as the factoring
    census ([CABOL_DEBUG_UPLC_SHARE_STATS=1]): one line per take (and,
    in round 0 only, one line per refused group). *)
let stats_enabled () = Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_UPLC_SHARE_STATS" = Some "1"

(** Last bound failure, for the default-off progress notes: how many
    steps were walked and what stopped the walk. Debug-only. *)
let bound_trace = ref ("", "")

(** Bound of one ancestor's evaluations per script run, walked
    structurally from the core root. The walk tracks [pure]: no
    strict-argument ([X]) step has been crossed since the last loop
    entry, so the current node's value is constructed at most once
    per counted evaluation. Lets, branches, scrutinees and forces
    cost one per counted evaluation and preserve [pure]; [X] clears
    it. Entering a lambda body ([B]) is allowed when the lambda is
    applied at most once per counted evaluation: the program entry
    ([None] previous), a beta-redex body ([F] previous), [pure]
    (a straight-line nesting of lambdas applied by the enclosing
    chain at most once per counted evaluation), or the
    dispatch-applied prefix of a case-branch spine ([rem],
    set at the [R] step): the dispatch applies an exactly saturated
    branch to all its constructor fields once per case evaluation,
    so the body runs once per counted evaluation whatever [pure]
    says (an [X] crossed before the case does not multiply the
    dispatch). A branch lambda past saturation — a bool scrutinee's
    branch (a value: 0 fields) or an over-saturated pair/constr
    tail — escapes to an unknown consumer and refuses, as does any
    lambda branch whose saturation the scrutinee kind cannot
    establish ([case_branch_fields]: unConstrData-headed/pair-constant,
    unListData-headed/list-constant (normal branch order only: the
    reversed list shape refuses — R4 B1) and bool/nullary templates;
    an unknown scrutinee kind never establishes saturation from its
    SHAPE, even when the branch arities look like a two-field
    dispatch — R3 B2 — except a variable scrutinee whose kind is
    provable from its binding ([resolve_pkind]: a fields-list or tail
    variable, or an unListData-bound beta argument, runs the same
    kind-shape match as an established scrutinee — R8 S2; a pair
    constant's fields resolve to the constant's actual component
    kinds, so a non-list second component refuses — R4 B2). A lambda
    in strict argument position
    ([X] into [Lambda]) refuses: the closure value is built once per
    counted evaluation but its body runs per downstream application,
    which the path cannot bound (forwarded closures — the lane-41
    loop-exit pile). Entering a delay body refuses (its forcing is
    unknown) except single-forced branch thunks: immediately under a
    [Force], or an argument of a builtin-headed spine (direct or via
    a prelude forced-builtin alias) directly under a [Force] —
    builtins receive thunk values without running them, so the
    selected branch runs at most once per counted evaluation (any
    other builtin behaviour on a thunk errors or ignores it, both
    covered); the single-entry permission is consumed immediately, so
    nested delays need their own proof. An argument-position lambda
    whose enclosing call head is the Z fixpoint combinator (the
    sanctioned loop form, inline or let-bound: [zenv] records every
    beta-redex binding on the walked path whose value is the Z shape
    or an alias of one, exactly the constructor recognition the
    factoring flow analysis uses) counts the policy 33 contacts per
    level, nested levels multiplying; entering the step body resets
    [pure] because the multiplied multiplicity now counts body
    evaluations, relative to which straight-line values are again
    once each. Anything else ([None]) refuses: the bound must be an
    upper bound. Like the factoring guard this is the project's
    typical-transaction policy (33 contacts per Z level), not a
    data-bound proof: a walk over more than 32 elements really does
    evaluate the body more often, and a take only ships when the fee
    rule below still holds at policy charging. *)

let bound_head = function
  | TLocated _ -> "loc"
  | Var _ -> "var"
  | Constant _ -> "const"
  | Builtin _ -> "builtin"
  | Error -> "error"
  | Lambda _ -> "lam"
  | Apply _ -> "app"
  | Delay _ -> "delay"
  | Force _ -> "force"
  | Case _ -> "case"
  | Constr _ -> "constr"

let step_name = function F -> "F" | X -> "X" | B -> "B" | S -> "S" | R i -> Printf.sprintf "R%d" i | Bang -> "!" | C i -> Printf.sprintf "C%d" i

(** True when [f] is a use of a let-bound Z constructor: a variable
    bound by a beta-redex on the walked path whose value is the Z
    shape or an alias of such a name. [zenv] maps each redex-bound
    name on the path to whether its value qualifies; well-scoped
    terms resolve every use through a binding on its own path, so no
    global single-binding assumption is needed. *)
let is_zbound_var zenv f =
  match view f with Var n -> (try List.assoc n zenv with Not_found -> false) | _ -> false

(** Leading-lambda spine arity (through locations): how many
    arguments the term takes before its body. *)
let rec spine_arity t =
  match view t with Lambda (_, b) -> 1 + spine_arity b | _ -> 0

(** Scrutinee kinds the walk resolves statically. *)
type case_kind = BoolK | PairK | ListK | NullaryK | UnknownK

(** Head of a case scrutinee through locations, force and
    application spines: a constant's kind, or the builtin at the
    head. Anything else (variables, lambdas, delays, nested cases,
    errors) is unknown. *)
let rec case_head t =
  match view t with
  | Constant (Bool _) -> BoolK
  | Constant (Pair _) -> PairK
  | Constant (List _) -> ListK
  | Constant (Integer _ | ByteString _ | String _ | Unit) -> NullaryK
  | Constant (Data _) -> UnknownK
  | Apply (f, _) -> case_head f
  | Force t -> case_head t
  | Builtin UnConstrData -> PairK
  | Builtin UnListData -> ListK
  | _ -> UnknownK

(** Sound kind environment (R8 S2): while [bound_mult] walks an
    occurrence path it records how each bound name got its value: a
    beta-redex argument ([KBeta]), or a dispatched field of an
    enclosing case ([KField]: the dispatch scrutinee term and the
    field index). A variable scrutinee's runtime kind is PROVABLE
    only through these bindings. *)
type kind_binding = KBeta of term | KField of term * int

(** Exact constructor a term provably evaluates to (when it
    evaluates): [PKPair] for an exactly-applied [unConstrData] spine
    (field [1] is the fields list); [PKPairConst (c0, c1)] for a pair
    constant with those components (each field has its component's
    own kind, never the unConstrData field-1-is-a-list fact — R4 B2);
    [PKList] for an exactly-applied [unListData] spine or a list
    constant (field [1], the tail, is a list); variables resolve
    through [kenv] (beta-redex arguments keep their argument's kind).
    Field [0] of an unConstrData pair (the tag) and everything else —
    partial or over-applied spines, forced or delayed terms, bool and
    data constants, bare builtins, unbound names — is [None] and
    refuses. Strictly narrower than [case_head]: over-applied spines
    that [case_head] still rates by head refuse here. Fuel-bound. *)
type pkind = PKPair | PKList | PKPairConst of constant * constant

(** Kind of one component of a pair constant: a list constant is a
    list, a nested pair constant keeps its own components; anything
    else (bool, integer, data, ...) refuses (R4 B2). *)
let const_field_pkind = function
  | List _ -> Some PKList
  | Pair (_, _, d0, d1) -> Some (PKPairConst (d0, d1))
  | _ -> None

let rec resolve_pkind kenv fuel t =
  if fuel <= 0 then None
  else
    match view t with
    | Apply (Builtin UnConstrData, _) -> Some PKPair
    | Apply (Builtin UnListData, _) -> Some PKList
    | Constant (Pair (_, _, c0, c1)) -> Some (PKPairConst (c0, c1))
    | Constant (List _) -> Some PKList
    | Var n -> (
        match List.assoc_opt n kenv with
        | Some (KBeta a) -> resolve_pkind kenv (fuel - 1) a
        | Some (KField (sc, i)) -> (
            match resolve_pkind kenv (fuel - 1) sc with
            | Some PKPair -> if i = 1 then Some PKList else None
            | Some (PKPairConst (c0, c1)) ->
                if i = 0 then const_field_pkind c0
                else if i = 1 then const_field_pkind c1
                else None
            | Some PKList -> if i = 1 then Some PKList else None
            | None -> None)
        | None -> None)
    | _ -> None

(** Leading-lambda binders of a branch with spine arity [k]. *)
let rec branch_binders k t =
  if k <= 0 then []
  else
    match view t with
    | Lambda (n, b) -> n :: branch_binders (k - 1) b
    | _ -> []

(** Dispatch arity of list-case branch [i] (R4 B1): branch 0 is the
    cons branch (the dispatch applies it to head and tail: 2 fields)
    and branch 1 is the nil branch (returned unapplied: 0 fields),
    whatever the branch arities sort to. Only the normal [2;0] shape
    takes: branch 0 saturates the cons dispatch, branch 1 takes with
    no binders. The reversed [0;2] shape refuses: the nil branch is
    returned unapplied, so its lambdas escape to an unknown consumer
    (unknown saturation). *)
let list_branch_fields m i ks =
  if m = 2 && List.sort compare ks = [ 0; 2 ] then
    match (i, List.nth_opt ks i) with
    | (0, Some 2) -> Some 2
    | (1, Some 0) -> Some 0
    | _ -> None
  else None

(** Expected dispatch arity of case branch [i] of [m] with lambda
    spine arity [k] (sibling arities [ks]): how many constructor
    fields the dispatch applies the branch to. [None] when the shape
    gives no sound entry. The templates mirror what the compiler
    emits, and only for ESTABLISHED scrutinee kinds: single-branch
    pair cases (unConstrData-headed spines, pair constants),
    two-branch list cases in the normal shape (branch 0 cons [2],
    branch 1 nil [0]: unListData-headed spines, list constants — the
    reversed shape refuses, R4 B1), and bool/nullary cases (0 fields:
    any lambda branch escapes to the case consumer). An UNKNOWN
    scrutinee kind never yields an entry from its SHAPE, even when
    the branch arities look like a two-field dispatch: a (1,[2]) case
    on an unknown scrutinee may instead return the branch without
    applying any fields (a Bool False scrutinee takes branch 0
    unapplied), so the lambdas escape to an unknown consumer and run
    an unbounded number of times downstream while the charge counted
    one dispatch (R3 B2). The ill-typed escaping shapes of the esc
    probes — bool branches of arity 1, pair/list tails of arity 3,
    (2,[1,1]) and (2,[1,3]) — never match a template and refuse. The
    sole exception (R8 S2) is a VARIABLE scrutinee whose kind is
    provable from its binding ([resolve_pkind]): it runs the SAME
    kind-shape match as an established scrutinee of that kind, so a
    provable list behaves exactly like an unListData-headed case, a
    provable unConstrData pair like an unConstrData-headed one, and a
    provable pair constant like a pair-constant case — except a pair
    constant's fields resolve to the constant's ACTUAL component kinds
    (a non-list second component refuses the list match, R4 B2).
    Non-variable unknown scrutinees (bool-valued applications,
    loop/prelude applications, case results) still refuse. *)
let case_branch_fields kenv scrut m i _k ks =
  match case_head scrut with
  | BoolK | NullaryK -> Some 0
  | PairK -> if m = 1 then Some 2 else None
  | ListK -> list_branch_fields m i ks
  | UnknownK -> (
      (* Only variable scrutinees resolve through [kenv] (R8 S2);
         every other unknown shape refuses, so the r3 B2 probes
         (unknown_small, unknown_bool) stay refused. *)
      match view scrut with
      | Var _ -> (
          match resolve_pkind kenv 64 scrut with
          | Some PKList -> list_branch_fields m i ks
          | Some PKPair -> if m = 1 then Some 2 else None
          | Some (PKPairConst _) -> if m = 1 then Some 2 else None
          | None -> None)
      | _ -> None)

let bound_mult ~is_z prelude_set core steps =
  let cap = 1_000_000_000_000 in
  let mul a b = if a = 0 || b = 0 then Some 0 else if a > cap / b then None else Some (a * b) in
  let fail walked s node why =
    if stats_enabled () then bound_trace := (string_of_int walked, why ^ " at " ^ step_name s ^ " into " ^ bound_head (view node));
    None
  in
  (* [pure] means no strict-argument step has been crossed since the
     last loop entry, so the current node's value is constructed at
     most once per counted evaluation and a lambda met here is applied
     by the enclosing straight-line chain (once per run at the program
     entry, once per counted evaluation in a beta redex). An argument
     position hands the value to an unknown callee: the flag clears and
     stays cleared (a beta-redex body is allowed instead by the
     previous-step rule: the redex body runs once per counted
     evaluation whatever the context). Entering a delay body refuses
     (forcing unknown). [zenv] records each beta-redex-bound name on
     the walked path with whether its bound value is the Z shape or an
     alias of one (see [is_zbound_var]). *)
  (* [rem] counts the remaining dispatch-applied lambdas of the
     innermost case-branch spine being descended (see [R] below):
     while positive, a [B] step enters a lambda the dispatch applies
     once per case evaluation, whatever [pure] says; at zero the
     normal nesting rule applies. Any non-[B] step leaves the spine
     and resets it; [R] sets it fresh. *)
  let rec go mult pure sfhead sfok rem prev node steps walked zenv kenv =
    match steps with
    | [] -> Some (mult, node)
    | s :: rest -> (
        match view node with
        | Apply (f, x) -> (
            match s with
            | F ->
                let zenv' =
                  match view f with
                  | Lambda (n, _) ->
                      let v =
                        if is_z x then true
                        else
                          match view x with
                          | Var m -> (try List.assoc m zenv with Not_found -> false)
                          | _ -> false
                      in
                      (n, v) :: zenv
                  | _ -> zenv
                in
                let kenv' =
                  match view f with
                  | Lambda (n, _) -> (n, KBeta x) :: kenv
                  | _ -> kenv
                in
                go mult pure sfhead false 0 (Some s) f rest (walked + 1) zenv' kenv'
            | X -> (
                match view x with
                | Lambda _ when is_z f || is_zbound_var zenv f -> (
                    match mul mult Factor_model.factor_loop_contacts with
                    | None -> fail walked s node "cap"
                    | Some m ->
                        (* Loop entry: the step lambda value is built once
                           per Z-site evaluation, so [pure] resets — the
                           multiplied multiplicity now counts body
                           evaluations, relative to which straight-line
                           values are again once each. Nested Z levels
                           multiply on their own entry. *)
                        go m true false false 0 (Some s) x rest (walked + 1) zenv kenv)
                | Lambda _ -> fail walked s node "escape-lam"
                | Delay _ ->
                    if sfhead then go mult pure false true 0 (Some s) x rest (walked + 1) zenv kenv
                    else fail walked s node "delay-arg"
                | _ -> go mult false false false 0 (Some s) x rest (walked + 1) zenv kenv)
            | _ -> fail walked s node "bad-app-step")
        | Lambda (_, b) -> (
            match s with
            | B ->
                let enter =
                  if rem > 0 then true
                  else
                    match prev with
                    | None | Some F -> true
                    | Some _ -> pure
                in
                if enter then go mult pure false false (max 0 (rem - 1)) (Some s) b rest (walked + 1) zenv kenv
                else (
                  (match node with
                  | Lambda (n, _) ->
                      if stats_enabled () then
                        Printf.eprintf "postshare nested-lam binder=%s\n%!" (Uplc_ast.string_of_name n)
                  | _ -> ());
                  fail walked s node "escape-body")
            | _ -> fail walked s node "bad-lam-step")
        | Case (sc, bs) -> (
            match s with
            | S -> go mult pure false false 0 (Some s) sc rest (walked + 1) zenv kenv
            | R i -> (
                match List.nth_opt bs i with
                | Some b -> (
                    match view b with
                    | Lambda _ ->
                        let k = spine_arity b in
                        let m = List.length bs in
                        let ks = List.map spine_arity bs in
                        (match case_branch_fields kenv sc m i k ks with
                        | Some n when k <= n ->
                            let kenv' =
                              List.fold_left
                                (fun e (j, nm) -> (nm, KField (sc, j)) :: e)
                                kenv
                                (List.mapi (fun j nm -> (j, nm)) (branch_binders k b))
                            in
                            go mult pure false false k (Some s) b rest (walked + 1) zenv kenv'
                        | Some _ -> fail walked s node "escape-body"
                        | None -> fail walked s node "case-saturation-unknown")
                    | _ -> go mult pure false false 0 (Some s) b rest (walked + 1) zenv kenv)
                | None -> fail walked s node "bad-branch")
            | _ -> fail walked s node "bad-case-step")
        | Constr (_, fs) -> (
            match s with
            | C i -> (
                match List.nth_opt fs i with
                | Some f -> (
                    match view f with
                    | Lambda _ -> fail walked s node "escape-lam-field"
                    | Delay _ -> fail walked s node "delay-field"
                    | _ -> go mult false false false 0 (Some s) f rest (walked + 1) zenv kenv)
                | None -> fail walked s node "bad-field")
            | _ -> fail walked s node "bad-constr-step")
        | Force t -> (
            match s with
            | Bang ->
                let head_ok =
                  let rec spine n =
                    match view n with
                    | Apply (g, _) -> spine g
                    | Builtin _ -> true
                    | Var n -> NSet.mem n prelude_set
                    | _ -> false
                  in
                  spine t
                in
                go mult pure head_ok false 0 (Some s) t rest (walked + 1) zenv kenv
            | _ -> fail walked s node "bad-force-step")
        | Delay t -> (
            match s with
            | B -> (
                match prev with
                | Some Bang -> go mult pure false false 0 (Some s) t rest (walked + 1) zenv kenv
                | _ ->
                    if sfok then go mult pure false false 0 (Some s) t rest (walked + 1) zenv kenv
                    else fail walked s node "in-delay")
            | _ -> fail walked s node "bad-delay-step")
        | TLocated _ -> fail walked s node "loc" (* unreachable: [view] strips *)
        | Var _ | Constant _ | Builtin _ | Error -> fail walked s node "leaf")
  in
  go 1 true false false 0 None core steps 0 [] []

(** Decision for one group: share mode and bounded total, or refusal.
    Mode [A0] shares scope-agreed occurrences (identical free-name
    resolution) with a dummy unit parameter; mode [P] passes the
    differing free variables as parameters, factoring-style. *)
type take_info = { mode_a : bool; saving : int; total : int; ancestor : step list; mult : int; steps : int }

type decision = Take of take_info | Refuse of string

(** Saving-noise margin in bits. The flat model tracks measured sizes
    within ~1 %; a take must clear this margin so model noise cannot
    flip a shrink into growth. (Unrelated to the factoring pass's
    removed 48-bit margin: that gate is gone from the code.) *)
let saving_noise_margin_bits = 128

(** Estimated flat-bits saving of sharing a group, without any term
    walks: [n] occurrences of [body_bits] with [k] call parameters.
    E3: the pre-checks in [decide_agreed]/[decide_param] use this to
    refuse below-margin groups before the ancestor/path/scope walks;
    [decide_fee] uses it for the identical number, so the two stay in
    sync by construction. *)
let saving_of n body_bits k =
  let call_bits = 12 + (16 * k) in
  let def_bits = 8 + (4 * k) + body_bits in
  (n * body_bits) - def_bits - (n * call_bits)

let rec decide_group ~is_z prelude prelude_set core _key g =
  if g.count < 2 then Refuse "single"
  else
    let frees = List.map (fun (_, t, _) -> free_of t) g.occs in
    if List.exists snd frees then Refuse "free-debruijn-index"
    else
      let sets = List.map fst frees in
      let first_set = List.hd sets in
      if not (List.for_all (NSet.equal first_set) sets) then
        (* Different free-variable resolution per site: full params. *)
        decide_param ~is_z prelude prelude_set core _key g first_set
      else
        (* Same free-name SET is not enough for the scope-agreed mode:
           [E[a,b]] and [E[b,a]] share a key and a set but compute
           different values (the B1 value change). Agree only when every
           occurrence's ordered slot list equals the first one's (same
           complete names in the same positions: with the same shape key
           the occurrences are then the same term up to locations and
           alpha-equal binders, so one body computes every copy);
           otherwise share in params mode, which passes each
           occurrence's own slot variables positionally. *)
        let slot_lists = List.map (fun (_, _, sl) -> sl) g.occs in
        if List.for_all (fun sl -> sl = g.slots) slot_lists then
          decide_agreed ~is_z prelude prelude_set core _key g first_set
        else decide_param ~is_z prelude prelude_set core _key g first_set

(** Common ancestor bound shared by both modes. *)
and ancestor_bound ~is_z prelude_set core g =
  let paths = List.map (fun (p, _, _) -> p) g.occs in
  let anc = common_prefix paths in
  match bound_mult ~is_z prelude_set core anc with
  | None -> (None, anc)
  | Some (m, node) -> (
      match (anc, view node) with
      | [], _ -> (Some (m, node), anc)
      | _, (Case _ | Apply _ | Force _) -> (Some (m, node), anc)
      | _ -> (None, anc))

(** Per-occurrence absolute evaluations per script run: walk every
    occurrence's FULL root-first path (the old code walked only the
    common prefix and charged [count x mult(A)], blind to loops,
    forwarded closures and forced delays on the ancestor-to-occurrence
    suffixes — the B2 fee rise). Each occurrence evaluates at most its
    own path bound often; the added call steps are the sum over
    occurrences. Any unbounded suffix step refuses the whole group. *)
and occurrence_total ~is_z prelude_set core g =
  let rec go acc = function
    | [] -> Some acc
    | (p, _, _) :: rest -> (
        match bound_mult ~is_z prelude_set core p with None -> None | Some (m, _) -> go (acc + m) rest)
  in
  go 0 g.occs

(** Scope-agreed mode: every occurrence resolves the same free names
    to binders dominating the ancestor, with no shadowing below it. *)
and decide_agreed ~is_z _prelude prelude_set core _key g free =
  (* E3: walk-free pre-check; [decide_fee] computes the identical number. *)
  if saving_of g.count g.bits 1 < saving_noise_margin_bits then Refuse "saving-below-margin"
  else
  let paths = List.map (fun (p, _, _) -> p) g.occs in
  let anc = common_prefix paths in
  match ancestor_bound ~is_z prelude_set core g with
  | None, _ -> Refuse "unbounded-ancestor"
  | Some (m, _), _ -> (
      match occurrence_total ~is_z prelude_set core g with
      | None -> Refuse "unbounded-path"
      | Some total ->
          let above = binders_along core anc [] in
          let in_scope name = List.mem name above || NSet.mem name prelude_set in
          if not (NSet.for_all in_scope free) then Refuse "free-escapes-ancestor"
          else
            let shadowed =
              List.exists
                (fun path ->
                  let seg = List.filteri (fun i _ -> i >= List.length anc) path in
                  match
                    (try Some (binders_along (descend core anc) seg []) with Not_found -> None)
                  with
                  | None -> true
                  | Some binders -> NSet.exists (fun n -> List.mem n binders) free)
                paths
            in
            if shadowed then Refuse "shadowed-below-ancestor"
            else decide_fee g free [] m total true anc)

(** Full-parameter mode: occurrences resolve free names differently;
    the differing variables become parameters, factoring-style. *)
and decide_param ~is_z _prelude prelude_set core _key g _first_set =
  (* E3: walk-free pre-check; [decide_fee] computes the identical number. *)
  let k = max 1 (List.length g.slots) in
  if saving_of g.count g.bits k < saving_noise_margin_bits then Refuse "saving-below-margin"
  else
  let paths = List.map (fun (p, _, _) -> p) g.occs in
  match ancestor_bound ~is_z prelude_set core g with
  | None, _ -> Refuse "unbounded-ancestor"
  | Some (m, _), anc -> (
      match occurrence_total ~is_z prelude_set core g with
      | None -> Refuse "unbounded-path"
      | Some total ->
          let params = g.slots in
          (* Always-lambda value-binding invariant: a params-mode
             definition with no parameters would be a STRICT binding
             ([f = body]), evaluating the shared body eagerly at the
             ancestor — including an originally unselected branch —
             instead of once per call site (R3 B3: moved_error ran the
             false branch; prelude_shadow flipped error to integer).
             Require at least one helper parameter. Unreachable on
             precondition-valid inputs (same key means same slot
             count, so empty first slots with differing free sets
             cannot arise), but the refusal keeps the constructor
             total if it ever does. *)
          if params = [] then Refuse "empty-params"
          else
          let binders = binders_of g.first in
          if List.exists (fun p -> NSet.mem p binders) params then Refuse "unhygienic-param"
          else
            let prelude_used = NSet.inter (NSet.of_list params) prelude_set in
            (* Slots never contain prelude names by construction; defensive. *)
            if not (NSet.is_empty prelude_used) then Refuse "prelude-param"
            else
              let shadowed_prelude =
                let free, _ = free_of g.first in
                let used_prelude = NSet.inter free prelude_set in
                List.exists
                  (fun path ->
                    let binders = try binders_along core path [] with Not_found -> [] in
                    NSet.exists (fun n -> List.mem n binders) used_prelude)
                paths
              in
              if shadowed_prelude then Refuse "shadowed-prelude"
              else decide_fee g (NSet.of_list params) params m total false anc)

(** Saving and fee gates shared by both modes. [body_bits] is the
    first occurrence's exact standalone width, measured once at
    census time. [mult] is the ancestor's own evaluations per run
    (the shared definition is bound there, so its binding steps are
    paid [mult] times); [total] is the summed per-occurrence path
    bound (each call site pays its own evaluations). The estimator
    fee comparison here is only a pre-filter: after the take is
    applied and its bytes measured, [share_core] re-runs the fee
    comparison on the measured byte delta ([before_len - after_len])
    against the same charged [steps], and undoes the take when the
    measured saving does not cover them (N3). *)
and decide_fee g _free params mult total mode_a anc =
  let n = g.count in
  let body_bits = g.bits in
  let k = max 1 (List.length params) in
  let saving = saving_of n body_bits k in
  if saving < saving_noise_margin_bits then Refuse "saving-below-margin"
  else
    let fee_saved = (float_of_int saving /. 8.0) *. Factor_model.factor_lovelace_per_byte in
    let steps =
      (mult * Factor_model.factor_defn_binding_steps k)
      + (Factor_model.factor_steps_per_call k * total)
    in
    let fee_added = float_of_int steps *. Factor_model.factor_lovelace_per_cek_step in
    if fee_saved >= fee_added then Take { mode_a; saving; total; ancestor = anc; mult; steps } else Refuse "fee"

(** Substitute globally-fresh variables for free names. The
    replacements never occur in the term, so no capture is possible
    and no avoidance is needed (contrast the general substitution,
    which must relocate uses). *)
let subst_fresh pairs term =
  let rec go bound = function
    | TLocated (loc, t) -> TLocated (loc, go bound t)
    | Var (Name _ as name) as v -> (
        match List.assoc_opt name pairs with Some r when not (List.mem name bound) -> r | _ -> v)
    | Var _ as v -> v
    | Lambda (name, body) -> Lambda (name, go (name :: bound) body)
    | Apply (f, x) -> Apply (go bound f, go bound x)
    | Delay t -> Delay (go bound t)
    | Force t -> Force (go bound t)
    | Case (s, bs) -> Case (go bound s, List.map (go bound) bs)
    | Constr (tag, fs) -> Constr (tag, List.map (go bound) fs)
    | Constant _ | Builtin _ | Error as c -> c
  in
  go [] term

(** First free-occurrence span of each parameter inside one matched
    occurrence, by complete name identity (a binder that is exactly
    the parameter shadows it; same-text/different-unique binders do
    not). Mirrors the factoring pass so argument spans keep their
    source-map entries. *)
let occurrence_var_locs params term =
  let table = ref [] in
  let rec go shadowed = function
    | TLocated (loc, Var p) when List.mem p params && not (List.mem p shadowed) ->
        if not (List.mem_assoc p !table) then table := (p, loc) :: !table
    | TLocated (_, inner) -> go shadowed inner
    | Var _ -> ()
    | Lambda (name, body) -> go (name :: shadowed) body
    | Apply (f, x) ->
        go shadowed f;
        go shadowed x
    | Delay t -> go shadowed t
    | Force t -> go shadowed t
    | Case (scrutinee, branches) ->
        go shadowed scrutinee;
        List.iter (go shadowed) branches
    | Constr (_, fields) -> List.iter (go shadowed) fields
    | Constant _ | Builtin _ | Error -> ()
  in
  go [] term;
  !table

(** Fresh name with [stem] occurring nowhere in [used]. [used] is the
    name set of the ORIGINAL term only (all_names over program +
    prelude, taken once at entry); names minted during the pass (the
    shared [f], its parameters, the agreed-mode dummy) are never added
    back, so hygiene relies on [fresh_name]'s global counter being
    monotonic within the compile: it never resets, so a name minted
    here can never collide with a name minted later (or earlier).
    True today; re-check if the counter ever becomes pass-local. *)
let fresh_avoiding used stem =
  let rec go () =
    let n = fresh_name stem in
    if NSet.mem n used then go () else n
  in
  go ()

(** One call of the shared definition at an occurrence site: the head
    keeps the occurrence's outermost location; each argument keeps
    its occurrence-site span (the dummy unit argument carries none).
    Arguments are positional by slot: each occurrence supplies its OWN
    variable for first's slot (same key means same slot count, but the
    names may differ across occurrences — divergent free variables are
    exactly what parameters are for). *)
let call_at f mode_a slots_first prelude_set occurrence =
  let outer_loc, _ = strip_outer_loc occurrence in
  let args =
    if mode_a then [ Constant Unit ]
    else
      let _, slots_occ = shape_of prelude_set occurrence in
      assert (List.length slots_occ = List.length slots_first);
      let var_locs = occurrence_var_locs slots_occ occurrence in
      List.map
        (fun p ->
          match List.assoc_opt p var_locs with
          | Some loc -> TLocated (loc, Var p)
          | None -> Var p)
        slots_occ
  in
  let applied = List.fold_left (fun acc arg -> Apply (acc, arg)) (Var f) args in
  with_outer_loc outer_loc applied

(** Replace every occurrence of [key] under [at] by a call of [f].
    Same-key occurrences cannot nest (a proper subterm has a different
    key), so every match is outermost. One bottom-up pass keys and
    rewrites together: a match therefore sees only original
    descendants, exactly as the old key-then-descend order. *)
let replace_under prelude_set key f mode_a slots_first at =
  let rec go term : summary * term =
    match term with
    | TLocated (loc, inner) ->
        (* Location wrappers are transparent to replacement exactly as
           they are to the census ([view] strips them; keys never
           contain locations). Matching again at the wrapper would
           rewrite one original occurrence twice: the inner walk
           already replaced the occurrence with a call, and the
           wrapper-level [call_at] would then read slots from the
           rewritten call — whose fresh helper is an extra free
           variable — tripping the slot-count assertion (R3 B1). Each
           original occurrence is therefore matched at most once, at
           the inner level; the wrapper is only restored. *)
        let si, inner' = go inner in
        (si, if inner' == inner then term else TLocated (loc, inner'))
    | _ ->
        let s, term' =
          match view term with
          | TLocated _ -> assert false (* unreachable: [view] strips *)
          | Var (Name _ as name) as v -> (sum_var prelude_set name, v)
          | Var (DeBruijn i) as v -> (sum_db i, v)
          | Lambda ((Name _ as name), body) ->
              let sb, body' = go body in
              ( sum_lambda name sb,
                if body' == body then term else Lambda (name, body') )
          | Lambda (DeBruijn i, body) ->
              let sb, body' = go body in
              ( sum_lambda_db i sb,
                if body' == body then term else Lambda (DeBruijn i, body') )
          | Apply (fn, x) ->
              let sf, fn' = go fn in
              let sx, x' = go x in
              ( sum_apply sf sx,
                if fn' == fn && x' == x then term else Apply (fn', x') )
          | Delay t ->
              let st, t' = go t in
              (sum_delay st, if t' == t then term else Delay t')
          | Force t ->
              let st, t' = go t in
              (sum_force st, if t' == t then term else Force t')
          | Case (scrutinee, branches) ->
              let ss, scrutinee' = go scrutinee in
              let sbs, branches' = List.split (List.map go branches) in
              ( sum_case ss sbs,
                if scrutinee' == scrutinee && List.for_all2 ( == ) branches' branches
                then term
                else Case (scrutinee', branches') )
          | Constr (tag, fields) ->
              let sfs, fields' = List.split (List.map go fields) in
              ( sum_constr tag sfs,
                if List.for_all2 ( == ) fields' fields then term
                else Constr (tag, fields') )
          | (Constant _ | Builtin _ | Error) as c ->
              ( (match c with
                | Constant k -> sum_const k
                | Builtin b -> sum_builtin b
                | Error -> sum_error
                | _ -> assert false),
                c )
        in
        if compare_skey s.key key = 0 then
          (s, call_at f mode_a slots_first prelude_set term')
        else (s, term')
  in
  snd (go at)

(** Splice [replacement] for the subtree at root-first [steps]. *)
let rec splice term steps replacement =
  match steps with
  | [] -> replacement
  | s :: rest -> (
      match view term with
      | Apply (f, x) -> (
          match s with
          | F -> Apply (splice f rest replacement, x)
          | X -> Apply (f, splice x rest replacement)
          | _ -> raise Not_found)
      | Lambda (n, b) -> (match s with B -> Lambda (n, splice b rest replacement) | _ -> raise Not_found)
      | Delay t -> (match s with B -> Delay (splice t rest replacement) | _ -> raise Not_found)
      | Force t -> (match s with Bang -> Force (splice t rest replacement) | _ -> raise Not_found)
      | Case (sc, bs) -> (
          match s with
          | S -> Case (splice sc rest replacement, bs)
          | R i ->
              let bs' = List.mapi (fun j b -> if j = i then splice b rest replacement else b) bs in
              Case (sc, bs')
          | _ -> raise Not_found)
      | Constr (tag, fs) -> (
          match s with
          | C i ->
              let fs' = List.mapi (fun j f -> if j = i then splice f rest replacement else f) fs in
              Constr (tag, fs')
          | _ -> raise Not_found)
      | TLocated (loc, inner) -> TLocated (loc, splice inner steps replacement)
      | Var _ | Constant _ | Builtin _ | Error -> raise Not_found)

(** Full program bytes through the real flat encoder ([Flat_encode]),
    used to verify every take: the prelude is constant across a take,
    but the comparison is on the real artifact. [None] fails closed
    (the caller undoes the take); compiler-produced terms always
    measure. *)
let measure_flat_bytes prelude core =
  let full = List.fold_left (fun acc (name, defn) -> Apply (Lambda (name, acc), defn)) core (List.rev prelude) in
  match Flat_encode.encode_term full with None -> None | Some b -> Some (Bytes.length b)


(** Greedy largest-saving-first sharing over one core, recomputing
    after each take (overlapping groups resolve without
    double-counting). Bounded defensively. Every take is verified
    with the real flat encoder and undone unless the full program
    bytes strictly shrink; undone keys are skipped in later rounds so
    a vetoed take is never re-picked. *)
let rec share_core ~is_z prelude prelude_set used core =
  let bound = ref 0 in
  let current = ref core in
  let cur_len = ref (measure_flat_bytes prelude core) in
  let skipped = ref [] in
  let continue = ref true in
  while !continue && !bound < 64 && !cur_len <> None do
    let table = locate_groups prelude_set !current in
    (if stats_enabled () && !bound = 0 then
       GroupMap.iter
         (fun key g ->
          if g.count >= 2 then begin
            let lcp_steps = common_prefix (List.map (fun (p, _, _) -> p) g.occs) in
            bound_trace := ("-", "-");
            let fate =
              match decide_group ~is_z prelude_set prelude_set !current key g with
              | Take t ->
                  let fsets =
                    String.concat " "
                      (List.map
                         (fun (_, occ, _) ->
                           let free, _ = free_of occ in
                           "{" ^ String.concat "," (List.map Uplc_ast.string_of_name (NSet.elements free)) ^ "}")
                         g.occs)
                  in
                  Printf.sprintf "TAKE saving=%d total=%d mult=%d mode=%s ancdepth=%d fsets=%s" t.saving t.total
                    t.mult
                    (if t.mode_a then "agreed" else "params")
                    (List.length t.ancestor)
                    fsets
              | Refuse r -> "REFUSE:" ^ r
            in
            let walked, how = !bound_trace in
            let ctx =
              let walked_n = (try int_of_string walked with _ -> 0) in
              let rec drop2 n xs = if n <= 0 then xs else match xs with [] -> [] | _ :: r -> drop2 (n - 1) r in
              let rec take2 n xs = if n <= 0 then [] else match xs with [] -> [] | x :: r -> x :: take2 (n - 1) r in
              let pre = take2 (max 0 (walked_n - 3)) lcp_steps in
              let win = take2 6 (drop2 (max 0 (walked_n - 3)) lcp_steps) in
              let rec heads node steps acc =
                match steps with
                | [] -> List.rev (bound_head (view node) :: acc)
                | s :: rest -> (
                    let h = bound_head (view node) in
                    match (try Some (descend node [ s ]) with _ -> None) with
                    | None -> List.rev (h :: acc)
                    | Some node' -> heads node' rest (h :: acc))
              in
              let node0 = try descend !current pre with _ -> !current in
              let spine =
                let rec spine_head node =
                  match view node with
                  | Apply (f, _) -> spine_head f
                  | TLocated _ -> "loc?"
                  | Var n -> Uplc_ast.string_of_name n
                  | Lambda (n, _) -> "lam:" ^ Uplc_ast.string_of_name n
                  | Builtin b -> Uplc_ast.string_of_builtin b
                  | Delay _ -> "delay"
                  | Force _ -> "force"
                  | Case _ -> "case"
                  | Constr _ -> "constr"
                  | Constant _ -> "const"
                  | Error -> "error"
                in
                try spine_head (descend !current (take2 (max 0 (walked_n - 1)) lcp_steps)) with _ -> "spine-fail"
              in
              String.concat ">" (heads node0 win []) ^ " spine=" ^ spine
            in
            let lcp_show =
              let render s = match s with F -> "F" | X -> "X" | B -> "B" | S -> "S" | R i -> Printf.sprintf "R%d" i | Bang -> "!" | C i -> Printf.sprintf "C%d" i in
              let walked_n = (try int_of_string walked with _ -> -1) in
              let w = if walked_n < 0 then 0 else walked_n in
              let rec drop n xs = if n <= 0 then xs else match xs with [] -> [] | _ :: r -> drop (n - 1) r in
              let rec take n xs = if n <= 0 then [] else match xs with [] -> [] | x :: r -> x :: take (n - 1) r in
              let seg = take 20 (drop (max 0 (w - 8)) lcp_steps) in
              (if w - 8 > 0 then "..." else "") ^ String.concat "" (List.map render seg) ^ "..."
            in
            Printf.eprintf "postshare round0 bits=%d count=%d %s walked=%s %s lcp=%s ctx=%s\n%!"
              g.bits
              g.count fate walked how lcp_show ctx
          end)
         table);
    let best = ref None in
    GroupMap.iter
      (fun key g ->
        if g.count >= 2 && not (List.mem key !skipped) then
          match decide_group ~is_z prelude_set prelude_set !current key g with
          | Take t -> (
              match !best with
              | None -> best := Some (key, g, t)
              | Some (_, _, prev) -> if t.saving > prev.saving then best := Some (key, g, t))
          | Refuse _ -> ())
      table;
    (match !best with
    | None -> continue := false
    | Some (key, g, t) ->
        if stats_enabled () then
          Printf.eprintf "postshare take round=%d bits=%d count=%d saving=%d total=%d mode=%s\n%!" !bound
            g.bits
            g.count t.saving t.total
            (if t.mode_a then "agreed" else "params");
        let candidate = apply_take_full prelude_set used !current key g t in
        let after_len = measure_flat_bytes prelude candidate in
        let before_len = match !cur_len with Some l -> l | None -> max_int in
        (match after_len with
        | Some l when l < before_len ->
            (* N3: confirm the fee comparison on the measured byte
               delta, not the estimator saving: a take whose measured
               saving does not cover its charged steps is undone. *)
            let fee_saved_m =
              float_of_int (before_len - l) *. Factor_model.factor_lovelace_per_byte
            in
            let fee_added_m = float_of_int t.steps *. Factor_model.factor_lovelace_per_cek_step in
            if fee_saved_m >= fee_added_m then (
              current := candidate;
              cur_len := Some l;
              if stats_enabled () then
                Printf.eprintf "postshare verify-shrinks round=%d bytes=%d->%d\n%!" !bound before_len l)
            else (
              skipped := key :: !skipped;
              if stats_enabled () then
                Printf.eprintf "postshare verify-fee-undo round=%d bytes=%d->%d steps=%d\n%!" !bound
                  before_len l t.steps)
        | _ ->
            skipped := key :: !skipped;
            if stats_enabled () then
              Printf.eprintf "postshare verify-undo round=%d bits=%d saving=%d\n%!" !bound g.bits t.saving);
        incr bound)
  done;
  !current

(** O3-only post-factor sharing over the core inside the forced-builtin
    prelude. O0/O1/O2 never call it. *)
and apply_take_full prelude_set used core key g t =
  let ancestor_node = descend core t.ancestor in
  let f = fresh_avoiding used "postshare" in
  let slots, params, body =
    if t.mode_a then
      let dummy = fresh_avoiding used "postshare_arg" in
      ([], [ dummy ], g.first)
    else
      let slots = g.slots in
      let names =
        List.map
          (fun v -> match v with Name (s, _) -> fresh_avoiding used s | DeBruijn _ as db -> db)
          slots
      in
      let pairs = List.combine slots names in
      (slots, names, subst_fresh (List.map (fun (t, p) -> (t, Var p)) pairs) g.first)
  in
  let defn = List.fold_right (fun p acc -> Lambda (p, acc)) params body in
  (* Calls pass the occurrence's own slot variables (mode A: the dummy
     unit); the definition binds the fresh parameters. *)
  let at' = replace_under prelude_set key f t.mode_a slots ancestor_node in
  let new_ancestor = Apply (Lambda (f, at'), defn) in
  splice core t.ancestor new_ancestor

(** Entry point: share repeated subterms the factoring pass strands,
    deciding on final flat bytes with ancestor-bounded multiplicity.
    Input precondition (enforced here, at the exported boundary): binders
    are globally unique — no complete name bound twice in the whole term,
    exactly what [Structural_validator] guarantees pre-opt in the pipeline
    ([DuplicateBinderUnique] is a [SevError]). The bottom-up keys and every
    scope check resolve binders by complete name, so a rebound complete name
    breaks their premises: an inner lambda rebinding a prelude name keeps the
    [SKPrelude] key while changing the meaning, differently scoped terms share
    one key, and with empty slot lists the take builds a strict
    parameter-less definition (R3 B3). Offending terms are returned unchanged;
    the pipeline never presents them (pre-opt validation rejects them before
    O3), so production behavior is unaffected. *)
let share_post_factor ~is_z term =
  let prelude, core = split_prelude term in
  if core_has_debruijn core then term
  else if Structural_validator.find_duplicate_binder_uniques term <> [] then term
  else
    let prelude_set = NSet.of_list (List.map fst prelude) in
    let used = all_names term in
    let core' = share_core ~is_z prelude prelude_set used core in
    if core' == core then term
    else List.fold_left (fun acc (name, defn) -> Apply (Lambda (name, acc), defn)) core' (List.rev prelude)
