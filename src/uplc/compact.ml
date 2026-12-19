(** Final PV11 shaping. Run after factoring, which still needs to see
    the explicit fixpoint and the nested prelude to price loop contacts. *)
open Uplc_ast

let rec view = function TLocated (_, t) -> view t | t -> t

let rec under t f =
  match t with
  | TLocated (l, t) -> TLocated (l, under t f)
  | t -> f t

let lambda t body =
  under t (function Lambda (n, _) -> Lambda (n, body) | _ -> assert false)

let map_children f = function
  | TLocated (l, t) -> TLocated (l, f t)
  | Lambda (n, t) -> Lambda (n, f t)
  | Apply (a, b) -> Apply (f a, f b)
  | Force t -> Force (f t)
  | Delay t -> Delay (f t)
  | Case (s, bs) -> Case (f s, List.map f bs)
  | Constr (i, xs) -> Constr (i, List.map f xs)
  | (Error | Constant _ | Builtin _ | Var _) as t -> t

module Names = Set.Make (struct type t = name let compare = compare end)

let unique_binders t =
  let seen = Hashtbl.create 128 in
  let rec count bound = function
    | Lambda (x, b) ->
        Hashtbl.replace seen x (not (Hashtbl.mem seen x));
        count (Names.add x bound) b
    | TLocated (_, b) | Force b | Delay b -> count bound b
    | Apply (f, a) -> count bound f; count bound a
    | Case (s, bs) -> count bound s; List.iter (count bound) bs
    | Constr (_, xs) -> List.iter (count bound) xs
    | Var x when not (Names.mem x bound) -> Hashtbl.replace seen x false
    | Var _ | Error | Builtin _ | Constant _ -> ()
  in
  count Names.empty t;
  fun n -> Hashtbl.find_opt seen n = Some true

(* Z (fun self x -> body) becomes (fun g -> g g) (fun self x ->
   body[self self / self]). The second lambda is essential: self self
   must create a closure without evaluating any part of the loop body. *)
let direct ~is_z ~uses ~subst t =
  let self_apply () =
    let g = fresh_name "rec" in
    Lambda (g, Apply (Var g, Var g))
  in
  let step t = match view t with
    | Lambda (_, b) -> (match view b with Lambda _ -> true | _ -> false)
    | _ -> false
  in
  (* Account for every use of the shared binding, including any
     forwarding calls that have an independently checked helper. *)
  let all_steps ?(forward = fun _ -> false) z b =
    let n = ref 0 in
    let rec walk = function
      | Lambda (x, _) when x = z -> ()
      | Apply (f, a) when view f = Var z && step a -> incr n; walk a
      | Apply (f, a) when view a = Var z && forward (view f) -> incr n; walk f
      | Apply (f, a) -> walk f; walk a
      | Lambda (_, x) | Force x | Delay x | TLocated (_, x) -> walk x
      | Case (s, bs) -> walk s; List.iter walk bs
      | Constr (_, xs) -> List.iter walk xs
      | Var _ | Error | Constant _ | Builtin _ -> ()
    in
    walk b;
    !n > 0 && !n = uses z b
  in
  (* Factoring may pass Z as the first argument of a shared helper.
     Change both binders together only if the helper never escapes,
     every caller supplies this Z, and the helper uses its parameter
     exclusively on guarded steps. Unique binders rule out shadowing
     across the two scopes. No definition moves across a strict let. *)
  let unique = lazy (unique_binders t) in
  let rec forwarded helpers term =
    match view term with
    | Apply (f, arg) ->
        (match view f, view arg with
         | Lambda (z, b), _ when is_z arg ->
             let calls = Hashtbl.create 4 in
             let forward = function
               | Var h when List.mem_assoc h helpers ->
                   let n = Option.value ~default:0 (Hashtbl.find_opt calls h) in
                   Hashtbl.replace calls h (n + 1); true
               | _ -> false
             in
             if helpers = [] || not (all_steps ~forward z b)
                || Hashtbl.length calls = 0 then Names.empty
             else
               let unique = Lazy.force unique in
               let prove h n acc =
                 let p, body, scope = List.assoc h helpers in
                 if unique h && unique p && uses h scope = n && all_steps p body
                 then Option.map (Names.add p) acc else None
               in
               if not (unique z) then Names.empty else
               Hashtbl.fold prove calls (Some (Names.singleton z))
               |> Option.value ~default:Names.empty
         | Lambda (h, b), Lambda (p, body) ->
             forwarded ((h, (p, body, b)) :: helpers) b
         | Lambda (_, b), _ -> forwarded helpers b
         | _ -> Names.empty)
    | _ -> Names.empty
  in
  let proven = forwarded [] t in
  let rec go zs = function
    | Lambda (x, b) ->
        let inner = if Names.mem x proven then Names.add x zs else Names.remove x zs in
        Lambda (x, go inner b)
    | Apply (f, arg) as app ->
        let shared = match view f with Var x -> Names.mem x zs | _ -> false in
        (match view f, view arg with
         | _, Lambda (self, b) when (shared || is_z f) && step arg ->
             let loop = subst self (Apply (Var self, Var self)) b in
             Apply ((if shared then f else under f (fun _ -> self_apply ())),
                    lambda arg (go (Names.remove self zs) loop))
         | Lambda (z, b), _ when is_z arg && (Names.mem z proven || all_steps z b) ->
             Apply (lambda f (go (Names.add z zs) b), under arg (fun _ -> self_apply ()))
         | _ -> map_children (go zs) app)
    | t -> map_children (go zs) t
  in go Names.empty t

(* One integer constant and an unsaturated binary builtin form a closed
   value. Move only these values to the prelude. In particular the
   other operand stays under its original guards, evaluated exactly once. *)
let share_integer_sections term =
  let module Sections = Map.Make (struct type t = default_fun * Z.t let compare = compare end) in
  let counts = ref Sections.empty in
  (* External callers may have built the input with a separate supply. *)
  let reserved = Hashtbl.create 64 in
  let rec walk record = function
    | (Lambda (Name (_,i),_) | Var (Name (_,i))) as t ->
        Hashtbl.replace reserved i ();
        map_children (walk record) t
    | Apply (f, r) as t ->
        let default () = map_children (walk record) t in
        (match view f with
         | Apply (op, l) ->
             (match view op, view l, view r with
              | Builtin ((EqualsInteger | AddInteger) as b), _, Constant (Integer n) ->
                  record (b,n) default (fun x -> Apply (under f (fun _ -> Var x), walk record l))
              | Builtin ((EqualsInteger | AddInteger) as b), Constant (Integer n), _ ->
                  record (b,n) default (fun x -> Apply (under f (fun _ -> Var x), walk record r))
              | _ -> default ())
         | _ -> default ())
    | t -> map_children (walk record) t
  in
  let count key default _ =
    counts := Sections.update key (function None -> Some 1 | Some n -> Some (n+1)) !counts;
    default ()
  in
  ignore (walk count term);
  let rec fresh () =
    match fresh_name "integer_section" with
    | Name (_,i) when Hashtbl.mem reserved i -> fresh ()
    | x -> x
  in
  (* Amortize the strict initializer across at least four sites. *)
  let helpers = Sections.filter_map (fun _ uses ->
    if uses >= 4 then Some (fresh ()) else None) !counts in
  if Sections.is_empty helpers then term else
    let replace key default use =
      match Sections.find_opt key helpers with Some x -> use x | None -> default ()
    in
    Sections.fold (fun (b,n) x body ->
      Apply (Lambda (x,body), Apply (Builtin b, Constant (Integer n))))
      helpers (walk replace term)

(* Only group closed definitions. In particular no initializer can refer
   to another binder in the group. Constr evaluates fields left to right. *)
let prelude ?(closed_lambda = fun _ -> false) ?(uplcrane_mode = false) term =
  let term = share_integer_sections term in
  (* Partial builtin applications introduced by CSE frequently sit
     between forced builtins and closed helpers. Keep the original
     left-to-right initializer order and stop at the first dependency. *)
  (* Never pack a binding containing an uplcrane Ffi* builtin: packing
     hoists initializers into a strict Constr evaluation, reordering
     observable memory effects. Under uplcrane targets, also never pack
     Z/SelfPass loop bindings (uplcrane needs the direct-style loop
     shape to recognize FuncKind::Loop). *)
  let contains_ffi t = Uplc_ast.term_contains_ffi t in
  let is_z_shape t =
    (* Z combinator / self-pass shape: a lambda whose body applies its
       own binder (possibly under another lambda). Conservative
       syntactic check used only in uplcrane mode. *)
    let rec apps_self name = function
      | Apply (Var n, _) -> n = name
      | Apply (f, x) -> apps_self name f || apps_self name x
      | Lambda (_, body) -> apps_self name body
      | _ -> false
    in
    match view t with
    | Lambda (name, body) -> apps_self name body
    | _ -> false
  in
  let rec closed t =
    if contains_ffi t then false
    else if uplcrane_mode && is_z_shape t then false
    else
      match view t with
      | Force t -> closed t
      | Builtin _ | Constant _ -> true
      | Lambda _ -> closed_lambda t
      | Apply (f, a) ->
          (match view a with Constant _ -> closed f | _ -> false)
      | _ -> false
  in
  let rec collect rev t = match view t with
    | Apply (fn, v) when closed v ->
        (match view fn with
         | Lambda (_, b) -> collect ((t, fn, v) :: rev) b
         | _ -> finish rev t)
    | _ -> finish rev t
  and finish rev body =
    if List.length rev < 4 then term else
    let branch = List.fold_left (fun acc (app, fn, _) ->
        under app (fun _ -> lambda fn acc)) body rev in
    Case (Constr (0, List.rev_map (fun (_, _, v) -> v) rev), [branch])
  in collect [] term

module Env = Map.Make (struct type t = name let compare = compare end)

(* Reuse a projection only on a path dominated by its successful match.
   In particular, a two-arm Case on an arbitrary UPLC value does NOT
   establish a list: the value could be a Bool or an SOP. *)
type fact =
  | Fields of name * name
  | Tag of int option
  | Width of Z.t
  | At_most of Z.t
  | Spine
  | Empty_after of int list
  | Unpacked of default_fun * name
  | Cons of name * name
  | Nil
  | Alias of name

let binary fn =
  match view fn with
  | Lambda (x, f) ->
      (match view f with
       | Lambda (y, b) -> Some (x, y, b, fun b -> lambda fn (lambda f b))
       | _ -> None)
  | _ -> None

(* Recognize the exact sequence of list operations in an arity check.
   A strict tail (represented by -1) and dropList 1 differ on [], so
   neither may discharge the other's failure. *)
let tail_path s =
  let rec loop acc t = match view t with
    | Var x when acc <> [] -> Some (x, acc)
    | Apply (op, xs) ->
        (match view op with
         | Force f when view f = Builtin TailList -> loop (-1 :: acc) xs
         | Apply (f, n) ->
             (match view f, view n with
              | Force drop, Constant (Integer i) when view drop = Builtin DropList
                    && Z.sign i >= 0 && Z.fits_int i ->
                  loop (Z.to_int i :: acc) xs
              | _ -> None)
         | _ -> None)
    | _ -> None
  in loop [] s

(* An exact record guard can immediately precede the very same
   destructuring. On a known list, n single-arm cons matches followed
   by a nil check reject both shorter and longer spines. Only look
   through the matches themselves, never through other computations.
   A dropList by itself is not a strict tail. But dropping n cells
   followed by a strict tail requires at least n+1, and checking nil
   after that tail requires exactly n+1. Consume the actual matches
   without ever expanding a potentially large integer literal. *)
let rec matches_arity xs path body =
  match path, view body with
  | [], Case (s, [err; _]) -> view s = Var xs && view err = Error
  | -1 :: rest, Case (s, [fn]) when view s = Var xs ->
      (match binary fn with
       | Some (_, tl, b, _) -> matches_arity tl rest b
       | None -> false)
  | n :: (-1 :: _ as rest), _ when n >= 0 ->
      let rec skip n xs body =
        if n = 0 then matches_arity xs rest body else
        match view body with
        | Case (s, [fn]) when view s = Var xs ->
            (match binary fn with
             | Some (_, tl, b, _) -> skip (n - 1) tl b
             | None -> false)
        | _ -> false
      in skip n xs body
  | _ -> false

(* A strict variant guard returns unit on exactly one path through the
   field spine. If the continuation immediately dispatches on the same
   integer tag, put each arm at that success leaf. No payload decoder
   moves in front of the arity check. Only follow known list matches:
   other Case scrutinees may implicitly apply a different number of
   arguments. Unique binders prevent capture under the cons lambdas. *)
let fuse_tag_guard unique env fn arg =
  let exception Skip in
  let rec used x = function
    | Var y -> x = y
    | TLocated (_, t) | Lambda (_, t) | Force t | Delay t -> used x t
    | Apply (a, b) -> used x a || used x b
    | Case (s, bs) -> used x s || List.exists (used x) bs
    | Constr (_, xs) -> List.exists (used x) xs
    | Error | Constant _ | Builtin _ -> false
  in
  let rec insert xs guard arm =
    under guard (function
      | Case (s, [cons; nil]) when view s = Var xs ->
          (match view cons, view nil with
           | Error, Constant Unit -> Case (s, [cons; under nil (fun _ -> arm)])
           | _, Error ->
               (match binary cons with
                | Some (h, t, check, rebuild) when unique h && unique t ->
                    Case (s, [rebuild (insert t check arm); nil])
                | _ -> raise Skip)
           | _ -> raise Skip)
      | _ -> raise Skip)
  in
  let combine guard arm =
    match view guard with
    | Error -> guard
    | Case (s, _) ->
        (match view s with
         | Var v when Env.find_opt v env = Some Spine -> insert v guard arm
         | _ -> raise Skip)
    | _ -> raise Skip
  in
  match view fn, view arg with
  | Lambda (x, body), Case (tag, checks) ->
      (match view tag, view body with
       | Var v, Case (other, arms)
         when Env.find_opt v env = Some (Tag None) && view other = Var v
              && List.length checks = List.length arms && not (used x body) ->
           (try Some (under arg (fun _ -> under fn (fun _ -> under body (fun _ ->
               Case (tag, List.map2 combine checks arms)))))
            with Skip -> None)
       | _ -> None)
  | _ -> None

(* The two projections of the same decoded pair can bind their results
   directly. The first still decodes the datum before the body runs. *)
let projection op t =
  match view t with
  | Apply (f, a) ->
      (match view f, view a with
       | Force g, Apply (un, d) when view un = Builtin UnConstrData ->
           (match view g, view d with
            | Force b, Var x when view b = Builtin op -> Some (x,a)
            | _ -> None)
       | _ -> None)
  | _ -> None

let projections term =
  let unique = unique_binders term in
  let remember x fact env = if unique x then Env.add x fact env else env in
  let resolve env x = match Env.find_opt x env with
    | Some (Alias y) -> y
    | _ -> x
  in
  let rec go env = function
    | Var x -> Var (resolve env x)
    | Case (s, bs) -> select env (go env s) bs
    | Apply (f, a) ->
        let a = go env a in
        (match view f, view a with
         | Builtin MkNilData, Constant Unit ->
             under f (fun _ -> under a (fun _ -> Constant (List (TyData, []))))
         | Lambda _, Case _ ->
             let f = go env f in
             (match fuse_tag_guard unique env f a with
              | None -> Apply (f, a)
              | Some fused -> go env fused)
         | Lambda (x, b), Var y when unique x && unique y && x <> y ->
             under f (fun _ -> go (remember x (Alias y) env) b)
         | Lambda (fs, b), Apply _ when unique fs &&
             Option.is_some (projection SndPair a) ->
             (match projection SndPair a, view b with
              | Some (x, pair), Apply (g, tag) when unique x ->
                  (match view g, projection FstPair tag with
                   | Lambda (v, rest), Some (y, _) when x = y && unique v ->
                       let arm = lambda g (lambda f rest) in
                       select env (under a (fun _ -> pair)) [under b (fun _ -> arm)]
                   | _ -> Apply (go env f, a))
              | _ -> Apply (go env f, a))
         | Lambda (x, b), Apply (op, d) when unique x ->
             (match view op, view d with
              | Builtin ((UnBData | UnIData | UnListData | UnMapData | UnConstrData) as fn), Var y ->
                  let body = go (remember y (Unpacked (fn, x)) env) b in
                  Apply (lambda f body, a)
              | _ -> Apply (go env f, a))
         | Builtin op, Var y ->
             (match Env.find_opt y env with
              | Some (Unpacked (fn, x)) when op = fn -> under f (fun _ -> Var x)
              | _ when op = BData && unique y ->
                  (* The strict unBData binding still runs. Reuse its
                     original Data cell, even under a length guard or
                     inside a signer search. Width facts use the bytes
                     binder, so consult the dominating Data facts. *)
                  let original = Env.fold (fun d fact found ->
                    match fact with
                    | Unpacked (UnBData, x) when x = y -> Some d
                    | _ -> found) env None in
                  (match original with
                   | Some d -> under f (fun _ -> under a (fun _ -> Var d))
                   | None -> Apply (f, a))
              | _ -> Apply (f, a))
         | Force op, Apply (un, d) when view un = Builtin UnConstrData ->
             (* The dominating pair match evaluated this very decoder.
                Keep the consumer (including any explicit tag error)
                in its original branch. *)
             (match view op, view d with
              | Force b, Var x ->
                  (match view b, Env.find_opt x env with
                   | Builtin FstPair, Some (Fields (tag, _)) -> under f (fun _ -> Var tag)
                   | Builtin SndPair, Some (Fields (_, fs)) -> under f (fun _ -> Var fs)
                   | _ -> Apply (go env f, a))
              | _ -> Apply (go env f, a))
         | Apply (op, n), Var xs when view n = Constant (Integer Z.one) ->
             (match view op, Env.find_opt xs env with
              | Force b, Some (Cons (_, t)) when view b = Builtin DropList ->
                  under f (fun _ -> Var t)
              | _ -> Apply (go env f, a))
         | Force op, Var xs ->
             (match view op, Env.find_opt xs env with
              | Builtin HeadList, Some (Cons (h, _)) -> Var h
              | Builtin TailList, Some (Cons (_, t)) -> Var t
              | _ -> Apply (go env f, a))
         | _ -> Apply (go env f, a))
    | t -> map_children (go env) t
  and select env s bs =
    let default () = Case (s, List.map (go env) bs) in
    match view s, bs with
    | Apply (op, d), [fn] when view op = Builtin UnConstrData ->
        (match binary fn with
         | Some (tag, fs, b, rebuild) when unique tag && unique fs ->
             let key = match view d with Var x when unique x -> Some x | _ -> None in
             (match Option.bind key (fun x -> Env.find_opt x env) with
              | Some (Fields (t, f)) ->
                  go (env |> remember tag (Alias t) |> remember fs (Alias f)) b
              | _ ->
                  let inner = env |> remember tag (Tag None) |> remember fs Spine in
                  let inner = match key with
                    | Some x -> remember x (Fields (tag, fs)) inner
                    | None -> inner in
                  Case (s, [rebuild (go inner b)]))
         | _ -> default ())
    | Apply _, [err; ok] when view err = Error && Option.is_some (tail_path s) ->
        (match tail_path s with
         | Some (v, path) ->
             (match Env.find_opt v env with
              | Some (Empty_after prior) when path = prior -> go env ok
              | Some Spine ->
                  let body = go (remember v (Empty_after path) env) ok in
                  if matches_arity v path body then body
                  else Case (s, [err; body])
              | _ -> default ())
         | None -> default ())
    | Apply (cmp, c), [no; yes] ->
        (* A successful equality establishes the exact tag. Keep the
           initial comparison and its explicit failure arm. Integer Case
           would fault on negative or out-of-range tags, bypassing the
           caller's chosen error term. *)
        (match view cmp, view c with
         | Apply (lt, n), Apply (len, bs)
           when view lt = Builtin LessThanInteger && view len = Builtin LengthOfByteString ->
             (match view n, view bs with
              | Constant (Integer i), Var v when unique v ->
                  (match Env.find_opt v env with
                   | Some (At_most k) when Z.leq k i -> go env no
                   | Some (Width k) -> go env (if Z.leq k i then no else yes)
                   | _ -> Case (s, [go (remember v (At_most i) env) no; go env yes]))
              | _ -> default ())
         | Apply (eq, x), Constant (Integer i)
           when view eq = Builtin EqualsInteger && Z.sign i >= 0 && Z.fits_int i ->
             (match view x with
              | Apply (len, bs) when view len = Builtin LengthOfByteString ->
                  (* Equality on the true arm proves both the byte type
                     and its exact length. The other arm establishes
                     neither width nor a replacement for the guard. *)
                  (match view bs with
                   | Var v when unique v ->
                       (match Env.find_opt v env with
                        | Some (Width n) -> go env (if Z.equal i n then yes else no)
                        | _ -> Case (s, [go env no; go (remember v (Width i) env) yes]))
                   | _ -> default ())
              | Var v when Option.is_some (Env.find_opt v env) ->
                  let n = Z.to_int i in
                  (match Env.find_opt v env with
                   | Some (Tag (Some k)) -> go env (if n = k then yes else no)
                   | Some (Tag None) ->
                       let yes = go (remember v (Tag (Some n)) env) yes in
                       Case (s, [go env no; yes])
                   | _ -> default ())
              | _ -> default ())
         | _ -> default ())
    | Var v, _ ->
        (match Env.find_opt v env, bs with
         | Some (Tag (Some i)), _ ->
             (match List.nth_opt bs i with Some b -> go env b | None -> Error)
         | Some (Tag None), _ ->
             Case (s, List.mapi (fun i b -> go (remember v (Tag (Some i)) env) b) bs)
         | Some Nil, [_; nil] -> go env nil
         | Some Nil, [_] -> Error
         | Some ((Spine | Empty_after _ | Cons _) as fact), (fn :: ([] | [_] as rest)) ->
             (match binary fn with
              | Some (h, t, b, rebuild) when unique h && unique t ->
                  (match fact with
                   | Cons (a, z) ->
                       go (env |> remember h (Alias a) |> remember t (Alias z)) b
                   | _ ->
                       let cons = env |> remember v (Cons (h, t)) |> remember t Spine in
                       let nil = List.map (go (remember v Nil env)) rest in
                       Case (s, rebuild (go cons b) :: nil))
              | None when view fn = Error ->
                  Case (s, fn :: List.map (go (remember v Nil env)) rest)
              | _ -> default ())
         | _ -> default ())
    | _ -> default ()
  in go Env.empty term

(* A single-argument join that receives exactly the result of a decision
   tree can consume that result once. Only peel strict let bodies and
   zero-argument branches. In particular, an unknown Case may apply its
   selected arm to constructor fields, so it must not be crossed. *)
let return_join ~uses ~boolean ~self node =
  let exception Escape in
  match node with
  | Apply (fn, kfn) ->
      (match view fn, view kfn with
       | Lambda (k, calls), Lambda (v,b)
         when (match view b with
           | Apply (f,_) -> (match view f with Apply (r,_) -> view r = Var self | _ -> false)
           | _ -> false) ->
           let count = ref 0 in
           let rec peel t =
             under t (function
               | Apply (op, x) when view op = Var k -> incr count; x
               | Case (c, arms) when boolean c -> Case (c, List.map peel arms)
               | Apply (op, x) ->
                   (match view op with
                    | Lambda (v,b) when v <> k -> Apply (lambda op (peel b), x)
                    | _ -> raise Escape)
               | Error -> Error
               | _ -> raise Escape)
           in
           (try
              let arg = peel calls in
              if !count >= 2 && uses k calls = !count then
                (* The guarded step has two lambdas. Applying self to
                   an already bound tail only builds the second closure.
                   A computed tail must stay after the argument. *)
                let arg = under fn (fun _ -> arg) in
                (match view b with
                 | Apply (f, a) when view a = Var v && uses v f = 0 ->
                     (match view f with
                      | Apply (_, tl) when (match view tl with Var _ -> true | _ -> false) ->
                          under kfn (fun _ -> under b (fun _ -> Apply (f,arg)))
                      | _ -> Apply (kfn, arg))
                 | _ -> Apply (kfn, arg))
              else node
            with Escape -> node)
       | _ -> node)
  | _ -> node

(* A two-argument fold whose seed is Boolean can use Case on the
   accumulator if every back edge passes a Boolean. Account for CPS join
   parameters too, but only when ALL their uses are direct applications.
   A partial application or an escaping self invalidates the proof. *)
let bool_folds ~is_z ~is_bool ~uses ~spine ~is_if term =
  let unique = unique_binders term in
  let each f = function
    | Lambda (_, b) | TLocated (_, b) | Force b | Delay b -> f b
    | Apply (a, b) -> f a; f b
    | Case (s, bs) -> f s; List.iter f bs
    | Constr (_, xs) -> List.iter f xs
    | Error | Var _ | Builtin _ | Constant _ -> ()
  in
  let closed self acc body =
    let known facts t = match view t with
      | Var v -> Names.mem v facts
      | _ -> is_bool t
    in
    let all_bool facts k calls =
      let count = ref 0 in
      let rec walk t =
        (match t with
         | Apply (f, a) when view f = Var k && known facts a -> incr count
         | _ -> ());
        each walk t
      in walk calls; !count > 0 && !count = uses k calls
    in
    let count = ref 0 in
    let rec walk facts t = match t with
      | Apply (f, a) ->
          (match view f, view a with
           | Apply (op, _), _ when view op = Var self && known facts a ->
               incr count; each (walk facts) t
           | Lambda (k, calls), Lambda (v, _) when unique k && unique v
               && all_bool facts k calls ->
               walk facts f; walk (Names.add v facts) a
           | _ -> each (walk facts) t)
      | _ -> each (walk facts) t
    in
    walk (Names.singleton acc) body;
    !count > 0 && !count = uses self body
  in
  let rec rewrite self acc node =
    let mapped = match node with
    | Force app as t ->
        (match spine app with
         | op, [test; yes; no] when is_if op && view test = Var acc ->
             (match view yes, view no with
              | Delay a, Delay b ->
                  Case (test, [under no (fun _ -> rewrite self acc b);
                               under yes (fun _ -> rewrite self acc a)])
              | _ -> map_children (rewrite self acc) t)
         | _ -> map_children (rewrite self acc) t)
    | t -> map_children (rewrite self acc) t
    in
    return_join ~uses ~self ~boolean:(fun c -> view c = Var acc || is_bool c) mapped
  in
  let rec go zs t =
    let zs = match t with
      | Apply (f, z) when is_z z ->
          (match view f with Lambda (v, _) when unique v -> Names.add v zs | _ -> zs)
      | _ -> zs
    in
    let t = map_children (go zs) t in
    match t with
    | Apply (arg1, seed) when (match view seed with Constant (Bool _) -> true | _ -> false) ->
        (match view arg1 with
         | Apply (fix, xs) ->
             (match view fix with
              | Apply (z, step) when is_z z ||
                  (match view z with Var v -> Names.mem v zs | _ -> false) ->
                  (match binary step with
                   | Some (self, _, fn, rebuild) when unique self ->
                       (match view fn with
                        | Lambda (acc, b) when unique acc && closed self acc b ->
                            let step = rebuild (lambda fn (rewrite self acc b)) in
                            let fix = under fix (fun _ -> Apply (z, step)) in
                            Apply (under arg1 (fun _ -> Apply (fix, xs)), seed)
                        | _ -> t)
                   | _ -> t)
              | _ -> t)
         | _ -> t)
    | _ -> t
  in go Names.empty term

(* A continuation often exists just to immediately branch on a search
   result. Push that branch to its calls when every argument is proven
   boolean. Never duplicate a nontrivial arm or accept a non-Bool via
   polymorphic Case. Any escaping use keeps the original continuation. *)
let joins ~spine ~is_if ~is_bool ~free term =
  let unique = unique_binders term in
  let exception Escape in
  let branch v body =
    match view body with
    | Force app ->
        (match spine app with
         | op, [test; yes; no] when is_if op && view test = Var v ->
             let arm t =
               match view t with
               | Delay b when List.for_all (fun x -> x <> v && unique x) (free b) ->
                   let used = ref false in
                   (fun () ->
                      (match view b with
                       | Error | Var _ | Constant (Bool _ | Unit) -> ()
                       | _ -> if !used then raise Escape else used := true);
                      under t (fun _ -> b))
               | _ -> raise Escape
             in
             arm yes, arm no
         | _ -> raise Escape)
    | _ -> raise Escape
  in
  let rec visit t =
    let t = map_children visit t in
    match t with
    | Apply (f, a) ->
        (match view f, view a with
         | Lambda (k, calls), Lambda (v, b) when unique k ->
             (try
                let yes, no = branch v b in
                let rec replace = function
                  | Apply (op, x) when view op = Var k ->
                      (match view x with
                       | Constant (Bool true) -> yes ()
                       | Constant (Bool false) -> no ()
                       | _ when is_bool x ->
                           Case (replace x, [no (); yes ()])
                       | _ -> raise Escape)
                  | Var n when n = k -> raise Escape
                  | node -> map_children replace node
                in under f (fun _ -> replace calls)
              with Escape -> t)
         | _ -> t)
    | _ -> t
  in visit term

(* A Boolean decoder passed through a local function loses its static
   type at the call. Recover it only at exact saturation. A continuation
   parameter is Boolean only when every use is a direct Boolean call. *)
let booleans ~uses ~spine ~is_if ~is_bool term =
  let unique = unique_binders term in
  let rec arity n t = match view t with
    | Lambda (_, b) -> arity (n+1) b
    | _ -> n,t
  in
  let known facts t =
    match spine t with
    | f, args ->
        match view f with
        | Var v -> Env.find_opt v facts = Some (List.length args)
        | _ -> is_bool t
  in
  let all_calls facts k calls =
    let exception Escape in
    let rec visit = function
      | Apply (op, a) when view op = Var k && known facts a -> visit a
      | Var n when n = k -> raise Escape
      | Lambda (_, b) | TLocated (_, b) | Force b | Delay b -> visit b
      | Apply (f, x) -> visit f; visit x
      | Case (s, arms) -> visit s; List.iter visit arms
      | Constr (_, xs) -> List.iter visit xs
      | _ -> ()
    in
    try visit calls; true with Escape -> false
  in
  (* A call common to both arms can take the selected argument.
     Only cross a proven Boolean case: other cases may apply a selected
     branch to fields. Neither argument is computed on the other arm. *)
  let select facts test no yes =
    let choose a b =
      match view a, view b with
      | Constant (Bool false), Constant (Bool true) -> test
      | _ -> Case (test,[a;b])
    in
    if not (known facts test) then Case (test,[no;yes]) else
      match view no, view yes with
      | Apply (f,x), Apply (g,y) ->
          (match view f, view g with
           | Var a, Var b when a = b && unique a ->
               Apply (f, choose (under no (fun _ -> x)) (under yes (fun _ -> y)))
           | _ -> choose no yes)
      | _ -> choose no yes
  in
  let rec go facts = function
    | Apply (f,a) when (match view f with Lambda (k,_) -> unique k | _ -> false) ->
        (match view f with
         | Lambda (k, calls) ->
             let inside = match view a with
               | Lambda (p,_) when unique p && all_calls facts k calls ->
                   Env.add p 0 facts
               | _ -> facts
             in
             let a = go inside a in
             let n, body = arity 0 a in
             let scope =
               if known inside body then Env.add k n facts else facts in
             let calls = go scope calls in
             (match view a, view calls with
              | Lambda _, Apply (op,x) when view op = Var k && uses k x = 0 ->
                  under f (fun _ -> under calls (fun _ -> Apply (a,x)))
              | _ -> Apply (lambda f calls,a))
         | _ -> assert false)
    | Case (test,[no;yes]) ->
        select facts (go facts test) (go facts no) (go facts yes)
    | Force app as t ->
        (match spine app with
         | op, [test;yes;no] when is_if op && known facts test ->
             (match view yes, view no with
              | Delay y, Delay n -> select facts (go facts test)
                  (under no (fun _ -> go facts n)) (under yes (fun _ -> go facts y))
              | _ -> map_children (go facts) t)
         | _ -> map_children (go facts) t)
    | t -> map_children (go facts) t
  in go Env.empty term

(* Partial applications are values only up to (and excluding) saturation.
   Lift exactly one variable operand of a binary builtin. Its declaring
   lambda dominates every use, so e.g. a policy comparison can share its
   invariant prefix across iterations. Never float a projection or decode.
   Only swap operands for symmetric operations, and only across a value. *)
let sections term =
  let module Key = Map.Make (struct type t = name * default_fun let compare = compare end) in
  let unique = unique_binders term in
  let reserved = Hashtbl.create 128 in
  let operand env = function
    | Var (Name _ as x) when unique x -> Option.map (fun d -> x,d) (Env.find_opt x env)
    | _ -> None
  in
  let choose env op left right =
    let selected x arg = Some ((x,op),arg) in
    match op, operand env (view left), operand env (view right) with
    | (AddInteger | MultiplyInteger | EqualsInteger | EqualsByteString
       | EqualsString | EqualsData), l, Some (x,dx) ->
        (match l with Some (y,dy) when dy <= dx -> selected y right
         | _ -> selected x left)
    | (AddInteger | MultiplyInteger | EqualsInteger | EqualsByteString
       | EqualsString | EqualsData | LessThanInteger | LessThanEqualsInteger
       | SubtractInteger | LessThanByteString | LessThanEqualsByteString),
      Some (x,_), _ -> selected x right
    | _ -> None
  in
  let traverse occurrence bind =
    let rec walk depth env t =
      let go = walk depth env in
      match t with
      | Lambda ((Name (_,id) as x), body) ->
          Hashtbl.replace reserved id ();
          let body = walk (depth+1) (Env.add x depth env) body in
          Lambda (x,bind x body)
      | Var (Name (_,id)) -> Hashtbl.replace reserved id (); t
      | Apply (f,b) ->
          let descend () = map_children go t in
          (match view f with
           | Apply (op,a) ->
               (match view op with
                | Builtin fn ->
                    (match choose env fn a b with
                     | Some (key,arg) ->
                         occurrence key descend (fun v -> Apply (under f (fun _ -> Var v),go arg))
                     | None -> descend ())
                | _ -> descend ())
           | _ -> descend ())
      | _ -> map_children go t
    in walk 0 Env.empty term
  in
  let counts = ref Key.empty in
  let count key descend _ =
    counts := Key.update key (function None -> Some 1 | Some n -> Some (n+1)) !counts;
    descend ()
  in
  ignore (traverse count (fun _ t -> t));
  let rec fresh () =
    match fresh_name "section" with
    | Name (_,i) when Hashtbl.mem reserved i -> fresh ()
    | x -> x
  in
  (* A near use saves 15 bits. The binder and initializer need 35. *)
  let defs = ref Env.empty in
  let helpers = Key.filter_map (fun (x,op) n ->
    if n < 3 then None else
    let h = fresh () in
    let prior = Option.value ~default:[] (Env.find_opt x !defs) in
    defs := Env.add x ((h,op)::prior) !defs;
    Some h) !counts in
  if Key.is_empty helpers then term else
  let replace key descend use =
    match Key.find_opt key helpers with Some h -> use h | None -> descend ()
  in
  let bind x body =
    match Env.find_opt x !defs with
    | None -> body
    | Some ds -> List.fold_left (fun b (h,op) ->
        Apply (Lambda (h,b), Apply (Builtin op,Var x))) body ds
  in
  let result = traverse replace bind in
  match Flat_encode.term_bits term, Flat_encode.term_bits result with
  | Some a, Some b when b / 8 < a / 8 -> result
  | _ -> term
