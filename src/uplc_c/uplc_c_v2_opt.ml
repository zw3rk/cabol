(* Pre-lowering C AST optimizations for the uplcrane-v2 backend.

   Three semantics-preserving passes over [Uplc_c_v2_ast.program], run
   before pctx construction so frame layout sees the final bodies:

   1. Small-helper inlining.  Direct calls to eligible (small,
      non-recursive, structured) functions are statement-lifted into the
      caller: arguments and the callee body become fresh temporaries in
      front of the containing statement, early returns become a
      done-flag plus result slot, and statements after a possible
      return are guarded.  Calls under short-circuit operators, in
      ternary branches, or in loop conditions/steps are left as calls.
      Lifting follows the backend's own evaluation order, so the only
      reordering is between subexpressions C leaves unsequenced.

   2. Byte-loop idioms.  Canonical fill/copy loops over 1-byte elements
      become [__v2_memset]/[__v2_memcpy] calls (the backend maps those
      to the MemSet/MemCopy builtins), under purity and no-use-after
      conditions that make the one-shot evaluation equivalent.

   3. Dead-function elimination.  Definitions unreachable from the
      guest exports (direct calls, address-taken names, global
      initializers) are dropped from the function table.

   The pass is total by construction (every transform falls back to
   the original subtree when a precondition is not met); the backend
   additionally falls back to the unoptimized program on any
   unexpected exception. *)
open Uplc_c_v2_ast

(* G5: weak definitions are stored under [name ^ "#weak"] by the
   parser; all opt tables key on the plain (stripped) name. *)
let strip_weak_name n =
  let suf = "#weak" in
  let l = String.length suf and ln = String.length n in
  if ln > l && String.sub n (ln - l) l = suf then String.sub n 0 (ln - l)
  else n

(** Inlining node budget for small helpers. [UPLCC_V2_INLINE_BUDGET]
    overrides it (0 disables inlining) for A/B measurements. *)
let inline_budget =
  match Sys.getenv_opt "UPLCC_V2_INLINE_BUDGET" with
  | Some s -> (try max 0 (int_of_string s) with _ -> 80)
  | None -> 80


type ctx = {
  used_names : (string, unit) Hashtbl.t;
  typedefs : (string, ty) Hashtbl.t;
  globals : (string, unit) Hashtbl.t;
  enums : (string, unit) Hashtbl.t;
  funcs : (string, fn_def) Hashtbl.t;
  cyclic : (string, bool) Hashtbl.t;
  eligible : (string, bool) Hashtbl.t;
  mut_fresh : int ref;
  mut_did : int ref;
}

let fresh_name ctx base =
  let rec go () =
    incr ctx.mut_fresh;
    let n = "__v2o" ^ string_of_int !(ctx.mut_fresh) ^ "_" ^ base in
    if Hashtbl.mem ctx.used_names n then go ()
    else begin
      Hashtbl.replace ctx.used_names n ();
      n
    end
  in
  go ()

let fresh_did ctx =
  incr ctx.mut_did;
  !(ctx.mut_did)

let mk_expr at node = { node; at }
let mk_stmt at stmt = { stmt; at }
let name_expr at n = mk_expr at (Name n)
let int_expr at i = mk_expr at (IntLit (Z.of_int i, Dec, No_suffix))

let rec count_expr e =
  let sub = count_expr in
  1
  + (match e.node with
     | Member (a, _) | Arrow (a, _) | Unary (_, a) | Cast (_, a)
     | SizeofExpr a | IncDec (a, _, _) ->
         sub a
     | Index (a, b) | Binary (_, a, b) | Assign (_, a, b) | Comma (a, b) ->
         sub a + sub b
     | Ternary (a, b, c) -> sub a + sub b + sub c
     | Call (c, args) -> sub c + List.fold_left (fun s a -> s + sub a) 0 args
     | InitList items ->
         List.fold_left (fun s (_, v) -> s + sub v) 0 items
     | CompoundLit (_, _, items) ->
         List.fold_left (fun s (_, v) -> s + sub v) 0 items
     | _ -> 0)

let rec count_stmt s =
  let ss = count_stmt in
  1
  + (match s.stmt with
     | Block bs -> List.fold_left (fun n x -> n + ss x) 0 bs
     | Decl d -> (match d.dinit with Some e -> count_expr e | None -> 0)
     | ExprStmt (Some e) | Return (Some e) -> count_expr e
     | If (c, a, b) ->
         count_expr c + ss a + (match b with Some b -> ss b | None -> 0)
     | While (c, b) -> count_expr c + ss b
     | DoWhile (b, c) -> ss b + count_expr c
     | For (i, c, st, b) ->
         (match i with Some x -> ss x | None -> 0)
         + (match c with Some e -> count_expr e | None -> 0)
         + (match st with Some e -> count_expr e | None -> 0)
         + ss b
     | Switch (v, cases) ->
         count_expr v
         + List.fold_left
             (fun n (l, bs) ->
               n
               + (match l with Some e -> count_expr e | None -> 0)
               + List.fold_left (fun m x -> m + ss x) 0 bs)
             0 cases
     | Label (_, inner) -> ss inner
     | _ -> 0)

let rec contains_goto_label s =
  match s.stmt with
  | Goto _ | Label _ -> true
  | Block bs -> List.exists contains_goto_label bs
  | If (_, a, b) ->
      contains_goto_label a || (match b with Some b -> contains_goto_label b | None -> false)
  | While (_, b) | DoWhile (b, _) -> contains_goto_label b
  | For (i, _, _, b) ->
      (match i with Some x -> contains_goto_label x | None -> false)
      || contains_goto_label b
  | Switch (_, cases) ->
      List.exists (fun (_, bs) -> List.exists contains_goto_label bs) cases
  | _ -> false

let rec contains_for_step s =
  match s.stmt with
  | For (_, _, Some _, _) -> true
  | Block bs -> List.exists contains_for_step bs
  | If (_, a, b) ->
      contains_for_step a || (match b with Some b -> contains_for_step b | None -> false)
  | While (_, b) | DoWhile (b, _) -> contains_for_step b
  | For (Some i, _, _, b) -> contains_for_step i || contains_for_step b
  | For (None, _, _, b) -> contains_for_step b
  | Switch (_, cases) ->
      List.exists (fun (_, bs) -> List.exists contains_for_step bs) cases
  | Label (_, inner) -> contains_for_step inner
  | _ -> false

let rec contains_loop_switch s =
  match s.stmt with
  | While _ | DoWhile _ | For _ | Switch _ -> true
  | Block bs -> List.exists contains_loop_switch bs
  | If (_, a, b) ->
      contains_loop_switch a
      || (match b with Some b -> contains_loop_switch b | None -> false)
  | Label (_, inner) -> contains_loop_switch inner
  | _ -> false

let rec stmt_may_return s =
  match s.stmt with
  | Return _ -> true
  | Block bs -> List.exists stmt_may_return bs
  | If (_, a, b) ->
      stmt_may_return a || (match b with Some b -> stmt_may_return b | None -> false)
  | While (_, b) | DoWhile (b, _) -> stmt_may_return b
  | For (i, _, _, b) ->
      (match i with Some x -> stmt_may_return x | None -> false) || stmt_may_return b
  | Switch (_, cases) -> List.exists (fun (_, bs) -> List.exists stmt_may_return bs) cases
  | Label (_, inner) -> stmt_may_return inner
  | _ -> false

let walk_decls_local f s =
  let rec go s =
    match s.stmt with
    | Block bs -> List.iter go bs
    | Decl d -> f d
    | If (_, a, b) -> go a; Option.iter go b
    | While (_, b) | DoWhile (b, _) -> go b
    | For (i, _, _, b) -> Option.iter go i; go b
    | Switch (_, cases) -> List.iter (fun (_, bs) -> List.iter go bs) cases
    | Label (_, inner) -> go inner
    | _ -> ()
  in
  go s

let rec resolve_local ctx ty =
  match ty with
  | Named tag ->
      (match Hashtbl.find_opt ctx.typedefs tag with
       | Some t -> resolve_local ctx t
       | None -> ty)
  | t -> t

let is_array_ty ctx ty =
  match resolve_local ctx ty with Array _ -> true | _ -> false

let is_int8_elem_ty ctx ty =
  match resolve_local ctx ty with
  | Ptr (Int { bits = 8; _ }) -> true
  | Array (Int { bits = 8; _ }, _) -> true
  | _ -> false

(* ---------- inlining eligibility ---------- *)

let fn_eligible ctx (fn : fn_def) =
  match Hashtbl.find_opt ctx.cyclic fn.fname with
  | Some true -> false
  | _ ->
      (match fn.fbody with
       | None -> false
       | Some body ->
           let has_static = ref false in
           walk_decls_local
             (fun d -> if d.dis_static then has_static := true)
             body;
           not !has_static
           (* Descent 3.2: never inline a variadic callee — the
              hidden [__va_ptr] argument is packed at backend call
              sites, and a 1-vararg call would otherwise alias it. *)
           && not (match List.rev fn.fparams with
                   | ("__va_ptr", _) :: _ -> true
                   | _ -> false)
           && not (contains_goto_label body)
           && not (contains_for_step body)
           && not (contains_loop_switch body)
           && not (is_array_ty ctx fn.fret)
           && List.for_all
                (fun (n, t) -> n <> "" && not (is_array_ty ctx t))
                fn.fparams
           && count_stmt body <= inline_budget)

let eligible ctx name =
  match Hashtbl.find_opt ctx.eligible name with
  | Some b -> b
  | None ->
      let b =
        match Hashtbl.find_opt ctx.funcs name with
        | Some fn -> fn_eligible ctx fn
        | None -> false
      in
      Hashtbl.replace ctx.eligible name b;
      b

(* ---------- callee body transform (rename + return/guard) ---------- *)

type inline_env = { done_name : string; result_name : string }

let guard_cond env at =
  mk_expr at (Binary ("==", name_expr at env.done_name, int_expr at 0))

let rec rename_expr (env : (string * string) list) (e : expr) : expr =
  let at = e.at in
  let r = rename_expr env in
  match e.node with
  | Name n ->
      (match List.assoc_opt n env with
       | Some n' -> { e with node = Name n' }
       | None -> e)
  | Member (a, f) -> mk_expr at (Member (r a, f))
  | Arrow (a, f) -> mk_expr at (Arrow (r a, f))
  | Index (a, b) -> mk_expr at (Index (r a, r b))
  | Call (c, args) -> mk_expr at (Call (r c, List.map r args))
  | Unary (op, a) -> mk_expr at (Unary (op, r a))
  | Binary (op, a, b) -> mk_expr at (Binary (op, r a, r b))
  | Ternary (a, b, c) -> mk_expr at (Ternary (r a, r b, r c))
  | Cast (t, a) -> mk_expr at (Cast (t, r a))
  | Assign (op, a, b) -> mk_expr at (Assign (op, r a, r b))
  | IncDec (a, d, pp) -> mk_expr at (IncDec (r a, d, pp))
  | SizeofExpr a -> mk_expr at (SizeofExpr (r a))
  | InitList items ->
      mk_expr at (InitList (List.map (fun (nm, v) -> (nm, r v)) items))
  | CompoundLit (id, t, items) ->
      mk_expr at (CompoundLit (id, t, List.map (fun (nm, v) -> (nm, r v)) items))
  | Comma (a, b) -> mk_expr at (Comma (r a, r b))
  | IntLit _ | FloatLit _ | StringLit _ | SizeofTy _ -> e

let assign_stmt at lhs rhs =
  mk_stmt at (ExprStmt (Some (mk_expr at (Assign ("=", lhs, rhs)))))

let rec xform_list ctx ienv env ss =
  (* [pair_map] preserves the bare/guarded Decl pairing created by an
     earlier inlining round: both halves (same original [did]) must be
     renamed to the same fresh name/id, or references would bind to
     the init-free copy. *)
  let rec go env guarding pair_map acc = function
    | [] -> (List.rev acc, env)
    | s :: rest ->
        let (s', env', pair_map) = xform_stmt ctx ienv pair_map env s in
        (* A guarded Decl must still hoist an init-free copy into the
           list scope (later statements reference the name); the real
           initializer runs only under the guard.  Both decls share
           [did], hence one frame slot. *)
        let s''s =
          match s'.stmt with
          | Decl info when guarding ->
              let bare = mk_stmt s'.at (Decl { info with dinit = None }) in
              let guarded =
                mk_stmt s'.at (If (guard_cond ienv s'.at, s', None))
              in
              [ bare; guarded ]
          | _ ->
              if guarding then
                [ mk_stmt s.at (If (guard_cond ienv s.at, s', None)) ]
              else [ s' ]
        in
        let guarding' = guarding || stmt_may_return s in
        go env' guarding' pair_map (List.rev_append s''s acc) rest
  in
  go env false [] [] ss

and xform_stmt ctx ienv pair_map env (s : stmt) =
  let at = s.at in
  match s.stmt with
  | Block bs ->
      let (bs', _) = xform_list ctx ienv env bs in
      (mk_stmt at (Block bs'), env, pair_map)
  | Decl info
    when Option.is_none info.dinit
         && (match resolve_local ctx info.dty with Fn _ -> true | _ -> false) ->
      (* In-body function declaration: declares no variable.  Renaming
         it (or entering it in [env]) would shadow the function for
         later calls; pass it through untouched for the backend to
         drop. *)
      (s, env, pair_map)
  | Decl info when info.dis_extern ->
      (* A block-scope extern binds the file-scope global of the same
         name; renaming it would sever that binding. *)
      let env' = (info.dname, info.dname) :: env in
      (s, env', pair_map)
  | Decl info ->
      let (fresh, fresh_did, pair_map) =
        match List.assoc_opt info.did pair_map with
        | Some (f, d) -> (f, d, pair_map)
        | None ->
            let f = fresh_name ctx info.dname in
            let d = fresh_did ctx in
            (f, d, (info.did, (f, d)) :: pair_map)
      in
      let env' = (info.dname, fresh) :: env in
      let dinit =
        match info.dinit with
        | Some e -> Some (rename_expr env' e)
        | None -> None
      in
      ( mk_stmt at
          (Decl { info with dname = fresh; did = fresh_did; dinit }),
        env',
        pair_map )
  | ExprStmt (Some e) ->
      (mk_stmt at (ExprStmt (Some (rename_expr env e))), env, pair_map)
  | ExprStmt None -> (s, env, pair_map)
  | If (c, a, b) ->
      let (a', _, pair_map) = xform_stmt ctx ienv pair_map env a in
      let (b', pair_map) =
        match b with
        | Some b ->
            let (b', _, pm) = xform_stmt ctx ienv pair_map env b in
            (Some b', pm)
        | None -> (None, pair_map)
      in
      (mk_stmt at (If (rename_expr env c, a', b')), env, pair_map)
  | While (c, b) ->
      let (b', _, pair_map) = xform_stmt ctx ienv pair_map env b in
      let cond =
        mk_expr at (Binary ("&&", guard_cond ienv at, rename_expr env c))
      in
      (mk_stmt at (While (cond, b')), env, pair_map)
  | DoWhile (b, c) ->
      let (b', _, pair_map) = xform_stmt ctx ienv pair_map env b in
      let cond =
        mk_expr at (Binary ("&&", guard_cond ienv at, rename_expr env c))
      in
      (mk_stmt at (DoWhile (b', cond)), env, pair_map)
  | For (init, cond, step, b) ->
      (* step is None by eligibility *)
      let (init', env1, pair_map) =
        match init with
        | Some is ->
            let (is', e1, pm) = xform_stmt ctx ienv pair_map env is in
            (Some is', e1, pm)
        | None -> (None, env, pair_map)
      in
      let (b', _, pair_map) = xform_stmt ctx ienv pair_map env1 b in
      let cond' =
        match cond with
        | Some c ->
            Some
              (mk_expr at
                 (Binary ("&&", guard_cond ienv at, rename_expr env1 c)))
        | None -> None
      in
      (mk_stmt at (For (init', cond', step, b')), env, pair_map)
  | Switch (v, cases) ->
      let first_mr =
        let rec find i = function
          | [] -> None
          | (_, bs) :: _ when List.exists stmt_may_return bs -> Some i
          | _ :: tl -> find (i + 1) tl
        in
        find 0 cases
      in
      let (_, cases_rev) =
        List.fold_left
          (fun (env_acc, acc) (i, (label, bs)) ->
            let (bs', env1) = xform_list ctx ienv env_acc bs in
            let bs'' =
              match first_mr with
              | Some fm when i > fm && bs' <> [] ->
                  (* hoist init-free copies of top-level decls so later
                     cases can still reference their names *)
                  let bare =
                    List.filter_map
                      (fun (ds : stmt) ->
                        match ds.stmt with
                        | Decl info ->
                            Some (mk_stmt ds.at (Decl { info with dinit = None }))
                        | _ -> None)
                      bs'
                  in
                  bare
                  @ [ mk_stmt at
                        (If (guard_cond ienv at, mk_stmt at (Block bs'), None)) ]
              | _ -> bs'
            in
            let label' =
              match label with Some e -> Some (rename_expr env_acc e) | None -> None
            in
            (env1, (label', bs'') :: acc))
          (env, [])
          (List.mapi (fun i c -> (i, c)) cases)
      in
      (mk_stmt at (Switch (rename_expr env v, List.rev cases_rev)), env, pair_map)
  | Return (Some e) ->
      let stmts =
        [ assign_stmt at (name_expr at ienv.result_name) (rename_expr env e);
          assign_stmt at (name_expr at ienv.done_name) (int_expr at 1) ]
      in
      (mk_stmt at (Block stmts), env, pair_map)
  | Return None ->
      (mk_stmt at
         (Block [ assign_stmt at (name_expr at ienv.done_name) (int_expr at 1) ]),
       env, pair_map)
  | Break | Continue -> (s, env, pair_map)
  | Goto _ | Label _ -> (s, env, pair_map)

let inline_body ctx fname args at =
  let fn = Hashtbl.find ctx.funcs fname in
  let param_names = List.map (fun (pn, _) -> fresh_name ctx pn) fn.fparams in
  let result_name = fresh_name ctx "__ret" in
  let done_name = fresh_name ctx "__done" in
  let ienv = { done_name; result_name } in
  let env0 = List.combine (List.map fst fn.fparams) param_names in
  let param_decls =
    List.map2
      (fun (_, pty) (pn, arg) ->
        mk_stmt at
          (Decl
             { dty = pty; dname = pn; did = fresh_did ctx;
               dinit = Some arg; dis_static = false; dis_const = false;
               dis_extern = false; dat = at }))
      fn.fparams (List.combine param_names args)
  in
  let fret_ty =
    match fn.fret with Void -> int_ty 32 true | t -> t
  in
  let result_decl =
    mk_stmt at
      (Decl
         { dty = fret_ty; dname = result_name; did = fresh_did ctx;
           dinit = None; dis_static = false; dis_const = false;
           dis_extern = false; dat = at })
  in
  let done_decl =
    mk_stmt at
      (Decl
         { dty = int_ty 32 true; dname = done_name; did = fresh_did ctx;
           dinit = Some (int_expr at 0); dis_static = false;
           dis_const = false; dis_extern = false; dat = at })
  in
  let body = Option.get fn.fbody in
  let (body', _, _) = xform_stmt ctx ienv [] env0 body in
  (param_decls @ [ result_decl; done_decl; body' ], result_name)

(* ---------- caller-side lifting transform ---------- *)

type lift_ctx = {
  lctx : ctx;
  cur_fn : string;
}

let shadowed (names : string list) n = List.mem n names

let rec lift_expr (lc : lift_ctx) (names : string list) (e : expr) :
    stmt list * expr =
  let at = e.at in
  let l = lift_expr lc names in
  let fold_args args =
    List.fold_left
      (fun (pre, acc) a ->
        let (pre', a') = l a in
        (pre @ pre', a' :: acc))
      ([], []) args
    |> fun (pre, rev) -> (pre, List.rev rev)
  in
  match e.node with
  | Call (callee, args) ->
      (match callee.node with
       | Name fname
         when not (shadowed names fname)
              && fname <> lc.cur_fn
              && eligible lc.lctx fname ->
           (let fn = Hashtbl.find lc.lctx.funcs fname in
            if List.length args <> List.length fn.fparams then
              let (pre_c, callee') = l callee in
              let (pre_a, args') = fold_args args in
              (pre_c @ pre_a, mk_expr at (Call (callee', args')))
            else begin
              let (pre_a, args') = fold_args args in
              let (body_stmts, result_name) =
                inline_body lc.lctx fname args' at
              in
              (pre_a @ body_stmts, name_expr at result_name)
            end)
       | _ ->
           let (pre_c, callee') = l callee in
           let (pre_a, args') = fold_args args in
           (pre_c @ pre_a, mk_expr at (Call (callee', args'))))
  | Binary (("&&" | "||") as op, a, b) ->
      let (pre, a') = l a in
      (pre, mk_expr at (Binary (op, a', b)))
  | Ternary (c, a, b) ->
      let (pre, c') = l c in
      (pre, mk_expr at (Ternary (c', a, b)))
  | Binary (op, a, b) ->
      let (pre_a, a') = l a in
      let (pre_b, b') = l b in
      (pre_a @ pre_b, mk_expr at (Binary (op, a', b')))
  | Assign (op, lhs, rhs) ->
      let (pre_l, lhs') = lift_addr_exprs lc names lhs in
      let (pre_r, rhs') = l rhs in
      (pre_l @ pre_r, mk_expr at (Assign (op, lhs', rhs')))
  | IncDec (target, d, pp) ->
      let (pre, target') = lift_addr_exprs lc names target in
      (pre, mk_expr at (IncDec (target', d, pp)))
  | Index (a, b) ->
      let (pre_a, a') = l a in
      let (pre_b, b') = l b in
      (pre_a @ pre_b, mk_expr at (Index (a', b')))
  | Member (a, f) ->
      let (pre, a') = l a in
      (pre, mk_expr at (Member (a', f)))
  | Arrow (a, f) ->
      let (pre, a') = l a in
      (pre, mk_expr at (Arrow (a', f)))
  | Unary (op, a) ->
      let (pre, a') = l a in
      (pre, mk_expr at (Unary (op, a')))
  | Cast (t, a) ->
      let (pre, a') = l a in
      (pre, mk_expr at (Cast (t, a')))
  | Comma (a, b) ->
      let (pre_a, a') = l a in
      let (pre_b, b') = l b in
      (pre_a @ pre_b, mk_expr at (Comma (a', b')))
  | InitList items ->
      let (pre, rev) =
        List.fold_left
          (fun (pre, acc) (nm, v) ->
            let (pre', v') = l v in
            (pre @ pre', (nm, v') :: acc))
          ([], []) items
      in
      (pre, mk_expr at (InitList (List.rev rev)))
  | CompoundLit (id, t, items) ->
      let (pre, rev) =
        List.fold_left
          (fun (pre, acc) (nm, v) ->
            let (pre', v') = l v in
            (pre @ pre', (nm, v') :: acc))
          ([], []) items
      in
      (pre, mk_expr at (CompoundLit (id, t, List.rev rev)))
  | SizeofExpr _ | IntLit _ | FloatLit _ | StringLit _ | Name _ | SizeofTy _ ->
      ([], e)

and lift_addr_exprs lc names (e : expr) : stmt list * expr =
  let at = e.at in
  let l = lift_expr lc names in
  match e.node with
  | Member (a, f) ->
      let (pre, a') = l a in
      (pre, mk_expr at (Member (a', f)))
  | Arrow (a, f) ->
      let (pre, a') = l a in
      (pre, mk_expr at (Arrow (a', f)))
  | Index (a, b) ->
      let (pre_a, a') = l a in
      let (pre_b, b') = l b in
      (pre_a @ pre_b, mk_expr at (Index (a', b')))
  | Unary ("*", a) ->
      let (pre, a') = l a in
      (pre, mk_expr at (Unary ("*", a')))
  | Cast (t, a) ->
      let (pre, a') = lift_addr_exprs lc names a in
      (pre, mk_expr at (Cast (t, a')))
  | _ -> ([], e)

let wrap_pre pre s =
  match pre with
  | [] -> s
  | _ -> mk_stmt s.at (Block (pre @ [ s ]))

let rec lift_list lc names ss =
  let rec go names acc = function
    | [] -> (List.rev acc, names)
    | s :: rest ->
        let (pre, s', names') = lift_stmt lc names s in
        go names' (List.rev_append (pre @ [ s' ]) acc) rest
  in
  go names [] ss

and lift_stmt lc names (s : stmt) : stmt list * stmt * string list =
  let at = s.at in
  match s.stmt with
  | Block bs ->
      let (bs', _) = lift_list lc names bs in
      ([], mk_stmt at (Block bs'), names)
  | Decl info ->
      let is_fn_decl =
        Option.is_none info.dinit
        && (match resolve_local lc.lctx info.dty with Fn _ -> true | _ -> false)
      in
      let names' =
        if is_fn_decl || List.mem info.dname names then names
        else info.dname :: names
      in
      (match info.dinit with
       | Some e ->
           let (pre, e') = lift_expr lc names' e in
           (pre, mk_stmt at (Decl { info with dinit = Some e' }), names')
       | None -> ([], s, names'))
  | ExprStmt (Some e) ->
      let (pre, e') = lift_expr lc names e in
      (pre, mk_stmt at (ExprStmt (Some e')), names)
  | ExprStmt None -> ([], s, names)
  | If (c, a, b) ->
      let (pre_c, c') = lift_expr lc names c in
      let (pre_a, a', _) = lift_stmt lc names a in
      let b' =
        match b with
        | Some b ->
            let (pre_b, b', _) = lift_stmt lc names b in
            Some (wrap_pre pre_b b')
        | None -> None
      in
      (pre_c, mk_stmt at (If (c', wrap_pre pre_a a', b')), names)
  | While (c, b) ->
      let (pre_b, b', _) = lift_stmt lc names b in
      ([], mk_stmt at (While (c, wrap_pre pre_b b')), names)
  | DoWhile (b, c) ->
      let (pre_b, b', _) = lift_stmt lc names b in
      ([], mk_stmt at (DoWhile (wrap_pre pre_b b', c)), names)
  | For (init, cond, step, b) ->
      let (pre_i, init', names1) =
        match init with
        | Some is ->
            let (pre, is', n1) = lift_stmt lc names is in
            (pre, Some is', n1)
        | None -> ([], None, names)
      in
      let (pre_b, b', _) = lift_stmt lc names1 b in
      (pre_i, mk_stmt at (For (init', cond, step, wrap_pre pre_b b')), names)
  | Switch (v, cases) ->
      let (pre_v, v') = lift_expr lc names v in
      let (_, cases_rev) =
        List.fold_left
          (fun (names_acc, acc) (label, bs) ->
            let (bs', names1) = lift_list lc names_acc bs in
            (names1, (label, bs') :: acc))
          (names, []) cases
      in
      (pre_v, mk_stmt at (Switch (v', List.rev cases_rev)), names)
  | Return (Some e) ->
      let (pre, e') = lift_expr lc names e in
      (pre, mk_stmt at (Return (Some e')), names)
  | Return None | Break | Continue | Goto _ -> ([], s, names)
  | Label (name, inner) ->
      let (pre, inner', _) = lift_stmt lc names inner in
      ([], mk_stmt at (Label (name, wrap_pre pre inner')), names)

(* ---------- byte-loop idioms ---------- *)

let rec walk_expr_all f (e : expr) =
  f e;
  match e.node with
  | Member (a, _) | Arrow (a, _) | Unary (_, a) | Cast (_, a)
  | SizeofExpr a | IncDec (a, _, _) ->
      walk_expr_all f a
  | Index (a, b) | Binary (_, a, b) | Assign (_, a, b) | Comma (a, b) ->
      walk_expr_all f a; walk_expr_all f b
  | Ternary (a, b, c) ->
      walk_expr_all f a; walk_expr_all f b; walk_expr_all f c
  | Call (c, args) -> walk_expr_all f c; List.iter (walk_expr_all f) args
  | InitList items -> List.iter (fun (_, v) -> walk_expr_all f v) items
  | CompoundLit (_, _, items) ->
      List.iter (fun (_, v) -> walk_expr_all f v) items
  | _ -> ()

let walk_stmt_all_exprs f (s : stmt) =
  let fe = function Some e -> walk_expr_all f e | None -> () in
  let rec go s =
    match s.stmt with
    | Block bs -> List.iter go bs
    | Decl d -> fe d.dinit
    | ExprStmt e -> fe e
    | If (c, a, b) -> walk_expr_all f c; go a; Option.iter go b
    | While (c, b) -> walk_expr_all f c; go b
    | DoWhile (b, c) -> go b; walk_expr_all f c
    | For (i, c, st, b) ->
        Option.iter go i; fe c; fe st; go b
    | Switch (v, cases) ->
        walk_expr_all f v;
        List.iter
          (fun (l, bs) -> Option.iter (walk_expr_all f) l; List.iter go bs)
          cases
    | Return e -> fe e
    | Label (_, inner) -> go inner
    | _ -> ()
  in
  go s

let mentions_name name e =
  let found = ref false in
  walk_expr_all (fun x -> if x.node = Name name then found := true) e;
  !found

let name_counts_in_stmt s =
  let tbl : (string, int) Hashtbl.t = Hashtbl.create 16 in
  walk_stmt_all_exprs
    (fun e ->
      match e.node with
      | Name n -> Hashtbl.replace tbl n (1 + (match Hashtbl.find_opt tbl n with Some c -> c | None -> 0))
      | _ -> ())
    s;
  tbl

let addr_taken_names body =
  let tbl : (string, unit) Hashtbl.t = Hashtbl.create 16 in
  let rec roots e =
    match e.node with
    | Name n -> Hashtbl.replace tbl n ()
    | Member (a, _) | Arrow (a, _) | Index (a, _) ->
        roots a
    | Unary ("*", a) -> roots a
    | Cast (_, a) -> roots a
    | _ -> ()
  in
  walk_stmt_all_exprs
    (fun e ->
      match e.node with Unary ("&", inner) -> roots inner | _ -> ())
    body;
  tbl

(* Expressions whose once-evaluation equals per-iteration evaluation:
   literals and locals that are never address-taken, combined purely. *)
let rec pure_simple ctx (env_names : string list) (taken : (string, unit) Hashtbl.t) (e : expr) =
  match e.node with
  | IntLit _ | SizeofTy _ | SizeofExpr _ -> true
  | Name n ->
      (List.mem n env_names && not (Hashtbl.mem taken n))
      || Hashtbl.mem ctx.enums n
  | Cast (_, a) -> pure_simple ctx env_names taken a
  | Unary (("-" | "+" | "~" | "!"), a) -> pure_simple ctx env_names taken a
  | Binary (_, a, b) ->
      pure_simple ctx env_names taken a && pure_simple ctx env_names taken b
  | Ternary (a, b, c) ->
      pure_simple ctx env_names taken a
      && pure_simple ctx env_names taken b
      && pure_simple ctx env_names taken c
  | _ -> false

type idiom_info = {
  addr_taken : (string, unit) Hashtbl.t;
  total_counts : (string, int) Hashtbl.t;
}

let lookup_ty env n = List.assoc_opt n env


let single_stmt = function
  | [ { stmt = Block [ s ]; _ } ] -> Some s
  | [ s ] -> Some s
  | _ -> None

let is_inc_i step i =
  match step.node with
  | IncDec (target, 1, _) -> target.node = Name i
  | Assign ("+=", target, { node = IntLit (z, _, _); _ }) ->
      target.node = Name i && Z.equal z Z.one
  | Assign ("=", target, rhs) ->
      target.node = Name i
      && (match rhs.node with
          | Binary ("+", { node = Name j; _ }, { node = IntLit (z, _, _); _ })
          | Binary ("+", { node = IntLit (z, _, _); _ }, { node = Name j; _ }) ->
              j = i && Z.equal z Z.one
          | _ -> false)
  | _ -> false

let idiom_call at fname args =
  mk_stmt at (ExprStmt (Some (mk_expr at (Call (name_expr at fname, args)))))

let match_for_idiom ctx info env_names env_tys (s : stmt) : stmt option =
  match s.stmt with
  | For (Some init, Some cond, Some step, body)
    when (match init.stmt with Decl _ -> true | _ -> false) ->
      (match init.stmt with
       | Decl di ->
           let i = di.dname in
           let zero =
             match di.dinit with
             | Some { node = IntLit (z, _, _); _ } -> Z.equal z Z.zero
             | _ -> false
           in
           if not zero || not (is_inc_i step i) then None
           else
             (match cond.node with
              | Binary ("<", { node = Name j; _ }, n_expr) when j = i ->
                  (match single_stmt (match body.stmt with Block bs -> bs | _ -> [ body ]) with
                   | Some bs ->
                       (match bs.stmt with
                        | ExprStmt
                            (Some
                               { node =
                                   Assign
                                     ( "=",
                                       { node = Index ({ node = Name p; _ } as pexpr, { node = Name i2; _ }); _ },
                                       rhs );
                                 _ }) when i2 = i -> begin
                            match lookup_ty env_tys p with
                            | Some pty when is_int8_elem_ty ctx pty ->
                                (match rhs.node with
                                 | Index ({ node = Name src; _ }, { node = Name i3; _ })
                                   when i3 = i ->
                                     (match lookup_ty env_tys src with
                                      | Some sty when is_int8_elem_ty ctx sty
                                                    && pure_simple ctx env_names info.addr_taken n_expr
                                                    && not (mentions_name i n_expr) ->
                                          Some
                                            (idiom_call s.at "__v2_memcpy"
                                               [ pexpr;
                                                 name_expr s.at src;
                                                 n_expr ])
                                      | _ -> None)
                                 | _ ->
                                     if pure_simple ctx env_names info.addr_taken rhs
                                        && not (mentions_name i rhs)
                                        && pure_simple ctx env_names info.addr_taken n_expr
                                        && not (mentions_name i n_expr)
                                     then
                                       Some
                                         (idiom_call s.at "__v2_memset"
                                            [ pexpr; rhs; n_expr ])
                                     else None)
                            | _ -> None
                          end
                        | _ -> None)
                   | None -> None)
              | _ -> None)
       | _ -> None)
  | _ -> None

let match_while_idiom ctx info env_names env_tys (s : stmt) : stmt option =
  match s.stmt with
  | While (cond, body) ->
      (match cond.node with
       | IncDec ({ node = Name n; _ }, -1, true) ->
           (match single_stmt (match body.stmt with Block bs -> bs | _ -> [ body ]) with
            | Some bs ->
                (match bs.stmt with
                 | ExprStmt
                     (Some
                        { node =
                            Assign
                              ( "=",
                                { node =
                                    Unary
                                      ( "*",
                                        { node = IncDec ({ node = Name dd; _ }, 1, true); _ } );
                                  _ },
                                rhs );
                          _ }) ->
                     let counts_ok name =
                       let in_loop =
                         match Hashtbl.find_opt (name_counts_in_stmt s) name with
                         | Some c -> c
                         | None -> 0
                       in
                       let total =
                         match Hashtbl.find_opt info.total_counts name with
                         | Some c -> c
                         | None -> 0
                       in
                       in_loop = total && total > 0
                     in
                     let n_unsigned =
                       match lookup_ty env_tys n with
                       | Some ty ->
                           (match resolve_local ctx ty with
                            | Int { signed = false; _ } -> true
                            | _ -> false)
                       | None -> false
                     in
                     if dd = n || not (counts_ok dd) || not (counts_ok n)
                            || not n_unsigned
                     then begin
                       None
                     end
                     else begin
                       let dd_expr = name_expr s.at dd in
                       match rhs.node with
                       | Unary ("*", { node = IncDec ({ node = Name ss; _ }, 1, true); _ })
                         when ss <> dd && ss <> n && counts_ok ss ->
                           (match lookup_ty env_tys dd, lookup_ty env_tys ss with
                            | Some dty, Some sty
                              when is_int8_elem_ty ctx dty
                                   && is_int8_elem_ty ctx sty ->
                                Some
                                  (idiom_call s.at "__v2_memcpy"
                                     [ dd_expr; name_expr s.at ss; name_expr s.at n ])
                            | _ -> None)
                       | _ ->
                           if pure_simple ctx env_names info.addr_taken rhs
                              && not (mentions_name dd rhs)
                              && not (mentions_name n rhs)
                           then
                             (match lookup_ty env_tys dd with
                              | Some dty when is_int8_elem_ty ctx dty ->
                                  Some
                                    (idiom_call s.at "__v2_memset"
                                       [ dd_expr; rhs; name_expr s.at n ])
                              | _ -> None)
                           else None
                     end
                 | _ -> None)
            | None -> None)
       | _ -> None)
  | _ -> None

let rec idiom_list ctx info env_names env_tys ss =
  match ss with
  | [] -> ([], env_names, env_tys)
  | s :: rest ->
      let (s', env_names', env_tys') = idiom_stmt ctx info env_names env_tys s in
      let (rest', env_names'', env_tys'') =
        idiom_list ctx info env_names' env_tys' rest
      in
      (s' :: rest', env_names'', env_tys'')

and idiom_stmt ctx info env_names env_tys (s : stmt) =
  let at = s.at in
  match (match_for_idiom ctx info env_names env_tys s) with
  | Some r -> (r, env_names, env_tys)
  | None ->
      (match match_while_idiom ctx info env_names env_tys s with
       | Some r -> (r, env_names, env_tys)
       | None ->
           (match s.stmt with
            | Block bs ->
                let (bs', _, _) = idiom_list ctx info env_names env_tys bs in
                (mk_stmt at (Block bs'), env_names, env_tys)
            | Decl di ->
                (s,
                 (if List.mem di.dname env_names then env_names
                  else di.dname :: env_names),
                 (di.dname, di.dty) :: env_tys)
            | If (c, a, b) ->
                let (a', _, _) = idiom_stmt ctx info env_names env_tys a in
                let b' =
                  match b with
                  | Some b -> let (b', _, _) = idiom_stmt ctx info env_names env_tys b in Some b'
                  | None -> None
                in
                (mk_stmt at (If (c, a', b')), env_names, env_tys)
            | While (c, b) ->
                let (b', _, _) = idiom_stmt ctx info env_names env_tys b in
                (mk_stmt at (While (c, b')), env_names, env_tys)
            | DoWhile (b, c) ->
                let (b', _, _) = idiom_stmt ctx info env_names env_tys b in
                (mk_stmt at (DoWhile (b', c)), env_names, env_tys)
            | For (init, cond, step, b) ->
                let (init', env_n1, env_t1) =
                  match init with
                  | Some is -> idiom_stmt ctx info env_names env_tys is
                  | None -> (s, env_names, env_tys)
                in
                let init' = if init = None then None else Some init' in
                let (b', _, _) = idiom_stmt ctx info env_n1 env_t1 b in
                (mk_stmt at (For (init', cond, step, b')), env_names, env_tys)
            | Switch (v, cases) ->
                let (_, rev) =
                  List.fold_left
                    (fun (et, acc) (label, bs) ->
                      let (bs', en, et') =
                        idiom_list ctx info (fst et) (snd et) bs
                      in
                      ((en, et'), (label, bs') :: acc))
                    ((env_names, env_tys), []) cases
                in
                (mk_stmt at (Switch (v, List.rev rev)), env_names, env_tys)
            | Label (name, inner) ->
                let (inner', _, _) = idiom_stmt ctx info env_names env_tys inner in
                (mk_stmt at (Label (name, inner')), env_names, env_tys)
            | _ -> (s, env_names, env_tys)))

(* ---------- dead-function elimination ---------- *)

let export_fn_names =
  [ "doom_guest_init"; "doom_guest_tick"; "doom_guest_fb_ptr";
    "doom_guest_gametic"; "doom_guest_key_down"; "doom_guest_key_up";
    "doom_guest_sound_ptr"; "doom_guest_init_net"; "doom_guest_net_tick";
    "main" ]

let collect_references fnames (e : expr) (used : (string, unit) Hashtbl.t) =
  let rec go e =
    match e.node with
    | Name n ->
        if Hashtbl.mem fnames n then Hashtbl.replace used n ()
    | Call ({ node = Name f; _ }, args) ->
        if Hashtbl.mem fnames f then Hashtbl.replace used f ();
        List.iter go args
    | Call (c, args) -> go c; List.iter go args
    | Member (a, _) | Arrow (a, _) | Unary (_, a) | Cast (_, a)
    | SizeofExpr a | IncDec (a, _, _) ->
        go a
    | Index (a, b) | Binary (_, a, b) | Assign (_, a, b) | Comma (a, b) ->
        go a; go b
    | Ternary (a, b, c) -> go a; go b; go c
    | InitList items -> List.iter (fun (_, v) -> go v) items
    | CompoundLit (_, _, items) -> List.iter (fun (_, v) -> go v) items
    | _ -> ()
  in
  go e

let dead_fn_elimination (prog : program) (final_funcs : (string, fn_def) Hashtbl.t) =
  let fnames : (string, unit) Hashtbl.t = Hashtbl.create 64 in
  List.iter
    (fun d ->
      match d with
      | FunctionDecl f when Option.is_some f.fbody ->
          Hashtbl.replace fnames (strip_weak_name f.fname) ()
      | _ -> ())
    prog.declarations;
  let kept : (string, unit) Hashtbl.t = Hashtbl.create 64 in
  List.iter
    (fun n -> if Hashtbl.mem fnames n then Hashtbl.replace kept n ())
    export_fn_names;
  List.iter
    (fun d ->
      match d with
      | FunctionDecl f when f.fexport_loop ->
          Hashtbl.replace kept (strip_weak_name f.fname) ()
      | GlobalDecl g ->
          (match g.ginit with
           | Some e ->
               let used : (string, unit) Hashtbl.t = Hashtbl.create 16 in
               collect_references fnames e used;
               Hashtbl.iter (fun n () -> Hashtbl.replace kept n ()) used
           | None -> ())
      | _ -> ())
    prog.declarations;
  let changed = ref true in
  while !changed do
    changed := false;
    Hashtbl.iter
      (fun n () ->
        match Hashtbl.find_opt final_funcs n with
        | Some fn ->
            (match fn.fbody with
             | Some body ->
                 let used : (string, unit) Hashtbl.t = Hashtbl.create 16 in
                 walk_stmt_all_exprs
                   (fun e -> collect_references fnames e used) body;
                 Hashtbl.iter
                   (fun m () ->
                     if not (Hashtbl.mem kept m) then begin
                       Hashtbl.replace kept m ();
                       changed := true
                     end)
                   used
             | None -> ())
        | None -> ())
      kept
  done;
  { prog with
    declarations =
      List.filter
        (fun d ->
          match d with
          | FunctionDecl f when Option.is_some f.fbody ->
              Hashtbl.mem kept (strip_weak_name f.fname)
          | _ -> true)
        prog.declarations }

(* ---------- driver ---------- *)

let direct_callees_of_body body =
  let acc = ref [] in
  walk_stmt_all_exprs
    (fun e ->
      match e.node with
      | Call ({ node = Name f; _ }, _) -> acc := f :: !acc
      | _ -> ())
    body;
  !acc

let optimize_program (prog : program) : program =
  let used_names : (string, unit) Hashtbl.t = Hashtbl.create 256 in
  let typedefs : (string, ty) Hashtbl.t = Hashtbl.create 64 in
  let globals : (string, unit) Hashtbl.t = Hashtbl.create 64 in
  let enums : (string, unit) Hashtbl.t = Hashtbl.create 64 in
  let funcs : (string, fn_def) Hashtbl.t = Hashtbl.create 128 in
  let max_did = ref 0 in
  List.iter
    (function
      | TypedefDecl (n, t, _) -> Hashtbl.replace typedefs n t
      | EnumDecl (_, members, _) ->
          List.iter (fun (n, _) -> Hashtbl.replace enums n ()) members
      | GlobalDecl g -> Hashtbl.replace globals g.gname ()
      | FunctionDecl f ->
          if Option.is_some f.fbody then
            Hashtbl.replace funcs (strip_weak_name f.fname) f)
    prog.declarations;
  List.iter
    (fun (_, members) -> List.iter (fun (n, _) -> Hashtbl.replace enums n ()) members)
    prog.enums;
  let note_name n = Hashtbl.replace used_names n () in
  List.iter
    (fun d ->
      match d with
      | FunctionDecl f ->
          note_name f.fname;
          List.iter (fun (n, _) -> note_name n) f.fparams;
          (match f.fbody with
           | Some body ->
               walk_decls_local
                 (fun di ->
                   note_name di.dname;
                   max_did := max !max_did di.did)
                 body;
               walk_stmt_all_exprs
                 (fun e -> match e.node with Name n -> note_name n | _ -> ())
                 body
           | None -> ())
      | GlobalDecl g ->
          note_name g.gname;
          (match g.ginit with
           | Some e ->
               walk_expr_all
                 (fun x -> match x.node with Name n -> note_name n | _ -> ())
                 e
           | None -> ())
      | _ -> ())
    prog.declarations;
  let ctx =
    { used_names; typedefs; globals; enums; funcs;
      cyclic = Hashtbl.create 128; eligible = Hashtbl.create 128;
      mut_fresh = ref 1000000; mut_did = ref !max_did }
  in
  (* call graph + cyclic set on the original bodies *)
  let edges : (string, string list) Hashtbl.t = Hashtbl.create 128 in
  Hashtbl.iter
    (fun name fn ->
      match fn.fbody with
      | Some body -> Hashtbl.replace edges name (direct_callees_of_body body)
      | None -> Hashtbl.replace edges name [])
    funcs;
  Hashtbl.iter
    (fun name _ ->
      let seen : (string, unit) Hashtbl.t = Hashtbl.create 64 in
      let rec dfs n =
        if Hashtbl.mem seen n then ()
        else begin
          Hashtbl.replace seen n ();
          List.iter dfs (match Hashtbl.find_opt edges n with Some l -> l | None -> [])
        end
      in
      List.iter dfs (match Hashtbl.find_opt edges name with Some l -> l | None -> []);
      Hashtbl.replace ctx.cyclic name (Hashtbl.mem seen name))
    funcs;
  (* post-order: callees before callers *)
  let order = ref [] in
  let visited : (string, unit) Hashtbl.t = Hashtbl.create 128 in
  let onstack : (string, unit) Hashtbl.t = Hashtbl.create 128 in
  let rec visit name =
    if Hashtbl.mem visited name || Hashtbl.mem onstack name then ()
    else begin
      Hashtbl.replace onstack name ();
      if Hashtbl.mem funcs name then
        List.iter visit (match Hashtbl.find_opt edges name with Some l -> l | None -> []);
      Hashtbl.remove onstack name;
      Hashtbl.replace visited name ();
      order := name :: !order
    end
  in
  Hashtbl.iter (fun name _ -> visit name) funcs;
  let post_order = List.rev !order in
  (* byte-loop idioms on original bodies (before inlining, so lifted copies stay cheap) *)
  Hashtbl.iter
    (fun name fn ->
      match fn.fbody with
      | Some body ->
          let info =
            { addr_taken = addr_taken_names body;
              total_counts = name_counts_in_stmt body }
          in
          let env_names = List.map fst fn.fparams in
          let env_tys = fn.fparams in
          let (body', _, _) = idiom_stmt ctx info env_names env_tys body in
          Hashtbl.replace funcs name { fn with fbody = Some body' }
      | _ -> ())
    funcs;
  List.iter
    (fun name ->
      match Hashtbl.find_opt funcs name with
      | Some fn ->
          (match fn.fbody with
           | Some body ->
               let lc = { lctx = ctx; cur_fn = name } in
               let names0 = List.map fst fn.fparams in
               let (pre, body', _) = lift_stmt lc names0 body in
               let body'' =
                 match pre with [] -> body' | _ -> mk_stmt body.at (Block (pre @ [ body' ]))
               in
               Hashtbl.replace funcs name { fn with fbody = Some body'' };
               Hashtbl.remove ctx.eligible name
           | None -> ())
      | None -> ())
    post_order;
  let prog' =
    { prog with
      declarations =
        List.map
          (function
            | FunctionDecl f when Option.is_some f.fbody ->
                (match Hashtbl.find_opt funcs (strip_weak_name f.fname) with
                 | Some f' -> FunctionDecl f'
                 | None -> FunctionDecl f)
            | d -> d)
          prog.declarations }
  in
  dead_fn_elimination prog' funcs
