(* PasCard lowering — declarations, SSA statements, program assembly.

   Emits [Cabol_backend.Cardano_ir.program]; the single lowering path to
   UPLC is [Cardano_ir_lower.compile] (see [Pascard]).

   Statements lower in continuation style: [lower_stmts env ss k] builds
   the IR expression of [ss] followed by [k]. Pascal's mutable locals become
   SSA [ELet]s; control flow joins them:

   - [if]/[case] with no [accept] inside join the variables the branches
     assign through one [ELet] of the branch value (a single variable, or an
     anonymous record for several), so the code after the statement is
     emitted once;
   - a branch containing [accept] (early success) is lowered "inline":
     the rest of the program continues inside each fall-through branch;
   - [for X in <ledger collection> do ...] becomes [EFold]: an [if] guard
     that does not read the accumulated variables fuses into the fold
     filter, and the variables assigned in the body form the accumulator
     (UTXO multiplicity is preserved: every element is visited). *)

open Pascard_ast
module C = Pascard_check
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic
module SC = Cabol_kernel.Script_context
module SMap = C.SMap

(* ------------------------------------------------------------------ *)
(* Syntax queries                                                      *)
(* ------------------------------------------------------------------ *)

let rec lhs_root (e : expr) : ident =
  match e with
  | E_name id -> id
  | E_field (e', _, _) -> lhs_root e'
  | _ -> C.fail (span_of_expr e) "the left side of ':=' must be a variable or a field of one"

let rec assigned_stmt (s : stmt) : string list =
  match s with
  | S_assign (lhs, _, _) -> [ key (lhs_root lhs).text ]
  | S_block (ss, _) -> List.concat_map assigned_stmt ss
  | S_if (_, t, e, _) ->
      assigned_stmt t @ (match e with Some e -> assigned_stmt e | None -> [])
  | S_case (_, arms, def, _) ->
      List.concat_map (fun (a : case_arm) -> List.concat_map assigned_stmt a.body) arms
      @ (match def with
        | Some ss -> List.concat_map assigned_stmt ss
        | None -> [])
  | S_for (v, _, body, _) ->
      List.filter (fun n -> n <> key v.text) (assigned_stmt body)
  | S_for_range (v, _, _, body, _) ->
      List.filter (fun n -> n <> key v.text) (assigned_stmt body)
  | S_empty | S_call _ | S_require _ | S_accept _ | S_reject _ -> []

let dedup xs =
  List.fold_left (fun acc x -> if List.mem x acc then acc else acc @ [ x ]) [] xs

let rec has_accept (s : stmt) : bool =
  match s with
  | S_accept _ -> true
  | S_block (ss, _) -> List.exists has_accept ss
  | S_if (_, t, e, _) ->
      has_accept t || (match e with Some e -> has_accept e | None -> false)
  | S_case (_, arms, def, _) ->
      List.exists (fun (a : case_arm) -> List.exists has_accept a.body) arms
      || (match def with Some ss -> List.exists has_accept ss | None -> false)
  | S_for (_, _, body, _) -> has_accept body
  | S_for_range (_, _, _, body, _) -> has_accept body
  | _ -> false

let rec names_of_expr (e : expr) : string list =
  match e with
  | E_int _ | E_str _ -> []
  | E_name id -> [ key id.text ]
  | E_field (e', _, _) -> names_of_expr e'
  | E_call (c, args, _) -> names_of_expr c @ List.concat_map names_of_expr args
  | E_cast (e', _, _) | E_unop (_, e', _) -> names_of_expr e'
  | E_binop (_, a, b, _) -> names_of_expr a @ names_of_expr b
  | E_foldcase (root, _, arms, _) ->
      names_of_expr root
      @ List.concat_map (fun a -> names_of_expr a.fa_body) arms
  | E_lambda _ -> []

(* ------------------------------------------------------------------ *)
(* Environment helpers                                                 *)
(* ------------------------------------------------------------------ *)

type mode = {
  ty : IR.ty;  (** type of the expression being built *)
  allow_accept : bool;
}

let value_of_sty (s : C.sty) (e : IR.expr) : C.v =
  match s with
  | C.S_ir t -> C.Ir (e, t)
  | C.S_out -> C.Out e
  | C.S_val -> C.Val e
  | C.S_pseudo p -> C.Pseudo p
  | C.S_fn _ -> C.fail dummy_span "a callback value has no IR expression form"

let reserved_prefixes = [ "cir_"; "cirjoin_" ]

let check_name (id : ident) =
  let k = key id.text in
  if
    List.exists
      (fun p -> String.length k >= String.length p && String.sub k 0 (String.length p) = p)
      reserved_prefixes
  then
    C.fail_code "PASC-E2402" id.at
      (Printf.sprintf "'%s' is reserved for compiler-internal names" id.text)

let lookup (env : C.env) (id : ident) : C.binding =
  match SMap.find_opt (key id.text) env with
  | Some b -> b
  | None ->
      C.fail_name id.at (Printf.sprintf "unknown variable '%s'" id.text)

let wrap_lets lets body =
  List.fold_right
    (fun (n, t, e, at) acc -> IR.ELet (n, t, e, acc, C.sp at))
    lets body

(** Variables in [mods] that are still unassigned get a placeholder so the
    join is total. Returns the extended environment and the lets to wrap
    around the statement. *)
let ensure_assigned ctx (env : C.env) (mods : string list) at =
  List.fold_left
    (fun (env, lets) k ->
      let b = SMap.find k env in
      match b.C.cur with
      | Some _ -> (env, lets)
      | None -> (
          match C.default_value at b.C.sty with
          | None ->
              C.fail at
                (Printf.sprintf
                   "variable '%s' needs an initial assignment before it is \\
                    updated conditionally or in a loop"
                   k)
          | Some v ->
              let e, t = C.to_ir at v in
              let n = C.fresh ctx k in
              ( SMap.add k { b with C.cur = Some (value_of_sty b.C.sty (IR.EVar (n, C.sp at))) } env,
                lets @ [ (n, t, e, at) ] )))
    (env, []) mods

let check_mods env mods at =
  List.iter
    (fun k ->
      match SMap.find_opt k env with
      | None -> C.fail_name at (Printf.sprintf "unknown variable '%s'" k)
      | Some b ->
          if not b.C.assignable then
            C.fail at (Printf.sprintf "'%s' is a constant and cannot be assigned" k);
          if C.is_pseudo_sty b.C.sty then
            C.fail at
              (Printf.sprintf
                 "'%s' holds a compile-time value (a script cast or ledger \\
                  view); assign it unconditionally, outside any if/case/for"
                 k))
    mods

(** Join type and the value builder for the modified variables. *)
let join_shape env mods at =
  let tys =
    List.map
      (fun k ->
        let b = SMap.find k env in
        (k, C.ir_of_sty at b.C.sty))
      mods
  in
  match tys with
  | [] -> (IR.TUnit, fun _ -> IR.EUnit (C.sp at))
  | [ (k, t) ] ->
      ( t,
        fun env' ->
          match (SMap.find k env').C.cur with
          | Some v -> fst (C.to_ir at v)
          | None -> C.fail at "internal: unassigned join variable" )
  | _ ->
      let rt = C.rec_ty "Join" tys in
      ( rt,
        fun env' ->
          IR.EMakeRecord
            ( rt,
              List.map
                (fun (k, _) ->
                  match (SMap.find k env').C.cur with
                  | Some v -> fst (C.to_ir at v)
                  | None -> C.fail at "internal: unassigned join variable")
                tys,
              C.sp at ) )

(** [let j = joined in cont env''] with the modified variables rebound. *)
let rebind ctx env mods at jty (joined : IR.expr) (cont : C.env -> IR.expr) :
    IR.expr =
  match mods with
  | [] -> IR.ELet (C.fresh ctx "stmt", IR.TUnit, joined, cont env, C.sp at)
  | [ k ] ->
      let j = C.fresh ctx k in
      let b = SMap.find k env in
      let env' =
        SMap.add k
          { b with C.cur = Some (value_of_sty b.C.sty (IR.EVar (j, C.sp at))) }
          env
      in
      IR.ELet (j, jty, joined, cont env', C.sp at)
  | _ ->
      let j = C.fresh ctx "join" in
      let env', lets =
        List.fold_left
          (fun (env', lets) (i, k) ->
            let b = SMap.find k env in
            let t = C.ir_of_sty at b.C.sty in
            let n = C.fresh ctx k in
            ( SMap.add k
                { b with C.cur = Some (value_of_sty b.C.sty (IR.EVar (n, C.sp at))) }
                env',
              lets
              @ [ (n, t, IR.EProject (IR.EVar (j, C.sp at), i, C.sp at), at) ] ))
          (env, [])
          (List.mapi (fun i k -> (i, k)) mods)
      in
      IR.ELet (j, jty, joined, wrap_lets lets (cont env'), C.sp at)

(* ------------------------------------------------------------------ *)
(* Statements                                                          *)
(* ------------------------------------------------------------------ *)

(** Rebuild a record with a nested field replaced. *)
let rec update_path at (cur : IR.expr) (ty : IR.ty) (path : ident list)
    (newv : C.v) ctx : IR.expr =
  match (path, ty) with
  | [], _ -> fst (C.to_ir at (C.coerce ctx at newv (C.S_ir ty)))
  | f :: rest, IR.TRecord r -> (
      match C.find_field_index r.fields f.text with
      | None -> C.fail f.at (Printf.sprintf "%s has no field '%s'" r.name f.text)
      | Some (i, _) ->
          let fields =
            List.mapi
              (fun j (_, ft) ->
                let proj = IR.EProject (cur, j, C.sp at) in
                if j = i then update_path at proj ft rest newv ctx else proj)
              r.fields
          in
          IR.EMakeRecord (ty, fields, C.sp at))
  | f :: _, _ ->
      C.fail f.at (Printf.sprintf "%s is not a record: cannot assign field '%s'" (C.ty_name ty) f.text)

let rec field_path (e : expr) : ident list =
  match e with
  | E_name _ -> []
  | E_field (e', f, _) -> field_path e' @ [ f ]
  | _ -> []

let rec lower_stmts ctx (m : mode) (env : C.env) (ss : stmt list)
    (k : C.env -> IR.expr) : IR.expr =
  match ss with
  | [] -> k env
  | s :: rest -> lower_stmt ctx m env s (fun env' -> lower_stmts ctx m env' rest k)

and lower_stmt ctx (m : mode) env (s : stmt) (cont : C.env -> IR.expr) :
    IR.expr =
  match s with
  | S_empty -> cont env
  | S_block (ss, _) -> lower_stmts ctx m env ss cont
  | S_accept at ->
      if not m.allow_accept then
        C.fail at "'accept' is only allowed in the program body, outside loops and routines"
      else if m.ty <> IR.TUnit then C.fail at "internal: accept outside a unit context"
      else IR.EUnit (C.sp at)
  | S_reject (msg, at) ->
      IR.EReject (m.ty, Option.value msg ~default:"pascard: reject", C.sp at)
  | S_require (e, at) ->
      let c = C.expr_of_bool ctx (span_of_expr e) (C.elab ctx env e) in
      IR.ELet
        ( C.fresh ctx "chk",
          IR.TUnit,
          IR.ERequire (c, C.sp at),
          cont env,
          C.sp at )
  | S_call (e, at) -> (
      match C.elab ctx env e with
      | C.Ir (call, IR.TUnit) ->
          IR.ELet (C.fresh ctx "call", IR.TUnit, call, cont env, C.sp at)
      | C.Ir (call, t) ->
          IR.ELet (C.fresh ctx "ignored", t, call, cont env, C.sp at)
      | _ -> C.fail at "this statement has no effect")
  | S_assign (lhs, rhs, at) -> lower_assign ctx env lhs rhs at cont
  | S_if (c, t, e, at) ->
      let cond = C.expr_of_bool ctx (span_of_expr c) (C.elab ctx env c) in
      let branches =
        [ t ] @ (match e with Some e -> [ e ] | None -> [])
      in
      if m.allow_accept && List.exists has_accept branches then
        IR.EIf
          ( cond,
            lower_stmt ctx m env t cont,
            (match e with
            | Some e -> lower_stmt ctx m env e cont
            | None -> cont env),
            C.sp at )
      else
        joined ctx m env (List.concat_map assigned_stmt branches) at cont
          (fun leaf jm ->
            IR.EIf
              ( cond,
                lower_stmt ctx jm env t leaf,
                (match e with
                | Some e -> lower_stmt ctx jm env e leaf
                | None -> leaf env),
                C.sp at ))
  | S_case (scrut, arms, def, at) -> lower_case ctx m env scrut arms def at cont
  | S_for (v, coll, body, at) -> lower_for ctx env v coll body at cont
  | S_for_range (v, lo, hi, body, at) ->
      lower_for_range ctx env v lo hi body at cont

(** Join mode: [build leaf jm] builds the control-flow expression whose
    branches end in [leaf] and are lowered in mode [jm]. *)
and joined ctx (m : mode) env (mods : string list) at cont
    (build : (C.env -> IR.expr) -> mode -> IR.expr) : IR.expr =
  ignore m;
  let mods = dedup mods in
  check_mods env mods at;
  let env0, lets = ensure_assigned ctx env mods at in
  let jty, leaf = join_shape env0 mods at in
  let jm = { ty = jty; allow_accept = false } in
  wrap_lets lets (rebind ctx env0 mods at jty (build leaf jm) cont)

and lower_assign ctx env lhs rhs at cont =
  let root = lhs_root lhs in
  let b = lookup env root in
  if not b.C.assignable then
    C.fail root.at (Printf.sprintf "'%s' is a constant and cannot be assigned" root.text);
  let path = field_path lhs in
  let value = C.elab ctx env rhs in
  if path = [] then (
    let v = C.coerce ctx (span_of_expr rhs) value b.C.sty in
    match b.C.sty with
    | C.S_pseudo _ ->
        cont (SMap.add (key root.text) { b with C.cur = Some v } env)
    | _ ->
        let e, t = C.to_ir at v in
        let n = C.fresh ctx root.text in
        let env' =
          SMap.add (key root.text)
            { b with C.cur = Some (value_of_sty b.C.sty (IR.EVar (n, C.sp at))) }
            env
        in
        IR.ELet (n, t, e, cont env', C.sp at))
  else
    match (b.C.cur, b.C.sty) with
    | Some cur, C.S_ir (IR.TRecord _ as rt) ->
        let cur_e, _ = C.to_ir at cur in
        let e = update_path at cur_e rt path value ctx in
        let n = C.fresh ctx root.text in
        let env' =
          SMap.add (key root.text)
            { b with C.cur = Some (C.Ir (IR.EVar (n, C.sp at), rt)) }
            env
        in
        IR.ELet (n, rt, e, cont env', C.sp at)
    | None, _ ->
        C.fail_name root.at
          (Printf.sprintf "'%s' is updated before it is assigned" root.text)
    | _ -> C.fail root.at (Printf.sprintf "'%s' is not a record variable" root.text)

(* -------------------------------- case ------------------------------- *)

and lower_case ctx (m : mode) env scrut arms def at cont : IR.expr =
  let sv = C.elab ctx env scrut in
  let body_stmts =
    List.concat_map (fun (a : case_arm) -> a.body) arms
    @ (match def with Some ss -> ss | None -> [])
  in
  let inline = m.allow_accept && List.exists has_accept body_stmts in
  (* One arm body in the mode of the surrounding construct. *)
  let finish ?(binders = []) body : (C.env -> IR.expr) -> mode -> IR.expr =
   fun leaf jm ->
    let env' =
      List.fold_left
        (fun env (id, name, t) ->
          SMap.add (key id.text)
            { C.sty = C.S_ir t; cur = Some (C.Ir (IR.EVar (name, C.sp id.at), t)); assignable = false }
            env)
        env binders
    in
    lower_stmts ctx jm env' body leaf
  in
  let mk_match scrut_e (specs : (int * (ident * string * IR.ty) list * stmt list) list)
      leaf jm : IR.expr =
    IR.EMatchVariant
      ( scrut_e,
        List.map
          (fun (tag, binders, body) ->
            {
              IR.arm_tag = tag;
              binders = List.map (fun (_, n, t) -> (n, t)) binders;
              arm_body = (finish ~binders body) leaf jm;
            })
          specs,
        C.sp at )
  in
  let run (build : (C.env -> IR.expr) -> mode -> IR.expr) : IR.expr =
    if inline then build cont m
    else
      joined ctx m env (List.concat_map assigned_stmt body_stmts) at cont build
  in
  (* Resolve each variant arm to a case arm (by name, tag or default). *)
  let resolve_variant (varms : IR.variant_arm list) ~by_tag =
    let used = ref [] in
    let specs =
      List.map
        (fun (va : IR.variant_arm) ->
          let hit =
            List.find_opt
              (fun (a : case_arm) ->
                match a.pat with
                | P_ctor (id, _) -> (not by_tag) && key id.text = key va.arm_name
                | P_constr (n, _, _) -> n = va.arm_tag
                | P_int _ -> false)
              arms
          in
          match hit with
          | Some a ->
              used := a :: !used;
              let names =
                match a.pat with
                | P_ctor (_, ids) -> ids
                | P_constr (_, fs, _) -> List.map (fun f -> f.f_name) fs
                | P_int _ -> []
              in
              if List.length names <> List.length va.arm_fields then
                C.fail a.arm_at
                  (Printf.sprintf "'%s' has %d field(s), the pattern binds %d"
                     va.arm_name (List.length va.arm_fields) (List.length names));
              let binders =
                List.map2
                  (fun id (_, t) -> (id, C.fresh ctx id.text, t))
                  names va.arm_fields
              in
              (va.arm_tag, binders, a.body)
          | None -> (
              match def with
              | Some ss ->
                  ( va.arm_tag,
                    List.map
                      (fun (n, t) ->
                        ({ text = "_" ^ n; at }, C.fresh ctx "unused", t))
                      va.arm_fields,
                    ss )
              | None ->
                  C.fail at
                    (Printf.sprintf
                       "case does not cover '%s' (add an arm or an else branch)"
                       va.arm_name)))
        varms
    in
    List.iter
      (fun (a : case_arm) ->
        if not (List.memq a !used) then
          C.fail a.arm_at "this case arm matches no constructor of the scrutinee")
      arms;
    specs
  in
  match sv with
  | C.Pseudo C.ScriptInfo -> (
      (* Multi-purpose dispatch over the six ScriptInfo tags. Each arm
         names a purpose ([Spending], [Minting], ...); the arm body is
         lowered with that purpose in scope, so purpose-scoped
         expressions ([Spend.Datum], [OwnScriptHash], [Mnt.Policy],
         [Cert.Certificate], ...) check per arm. The program purpose
         stays [None]; unmatched tags fail closed. *)
      (match ctx.C.purpose with
      | Some _ ->
          C.fail at
            "multi-purpose 'case Ctx.ScriptInfo' needs no prior purpose cast: \
             remove the 'as TSpendingScript' (or other) cast before the dispatch"
      | None -> ());
      (match def with
      | Some _ ->
          C.fail at
            "multi-purpose dispatch has no else branch: unmatched purposes \
             fail closed"
      | None -> ());
      if arms = [] then C.fail at "multi-purpose dispatch needs at least one purpose arm";
      let purpose_of (id : ident) =
        match key id.text with
        | "spending" -> SC.Spending
        | "minting" -> SC.Minting
        | "rewarding" -> SC.Rewarding
        | "certifying" -> SC.Certifying
        | "voting" -> SC.Voting
        | "proposing" -> SC.Proposing
        | _ ->
            C.fail id.at
              (Printf.sprintf
                 "unknown purpose '%s': use Spending, Minting, Rewarding, \
                  Certifying, Voting or Proposing"
                 id.text)
      in
      let parsed =
        List.map
          (fun (a : case_arm) ->
            match a.pat with
            | P_ctor (id, []) -> (purpose_of id, a.body, a.arm_at, id.text)
            | P_ctor (id, _ :: _) ->
                C.fail a.arm_at
                  (Printf.sprintf
                     "purpose arm '%s' binds no fields: write '%s:' with a body"
                     id.text id.text)
            | P_constr _ ->
                C.fail a.arm_at
                  "multi-purpose dispatch uses purpose names (Spending, \
                   Minting, ...), not 'constr N'"
            | P_int _ ->
                C.fail a.arm_at
                  "multi-purpose dispatch uses purpose names (Spending, \
                   Minting, ...), not integers")
          arms
      in
      let seen = ref [] in
      List.iter
        (fun (p, _, at, name) ->
          if List.mem p !seen then
            C.fail at
              (Printf.sprintf "purpose '%s' appears twice in the dispatch" name);
          seen := p :: !seen)
        parsed;
      run (fun leaf jm ->
          let saved = ctx.C.purpose in
          let arms_ir =
            List.map
              (fun (p, body, _, _) ->
                ctx.C.purpose <- Some p;
                let b = (finish body) leaf jm in
                ctx.C.purpose <- saved;
                { IR.dispatch_purpose = p; dispatch_body = b })
              parsed
          in
          ctx.C.purpose <- saved;
          IR.EDispatch (arms_ir, C.sp at)))
  | C.Ir (e, (IR.TVariant { arms = varms; _ })) ->
      let by_tag =
        List.exists (fun (a : case_arm) -> match a.pat with P_constr _ -> true | _ -> false) arms
      in
      let specs = resolve_variant varms ~by_tag in
      run (mk_match e specs)
  | C.Ir (e, IR.TOption { some_tag; none_tag; elem }) ->
      let varms =
        [
          { IR.arm_tag = some_tag; arm_name = "Some"; arm_fields = [ ("value", elem) ] };
          { IR.arm_tag = none_tag; arm_name = "None"; arm_fields = [] };
        ]
      in
      let specs = resolve_variant varms ~by_tag:false in
      run (mk_match e specs)
  | C.Redeemer | C.Ir (_, IR.TOpaqueData) -> (
      let decode vty =
        match sv with
        | C.Redeemer -> IR.ERedeemer (vty, C.sp at)
        | C.Ir (e, _) -> IR.EUnop (IR.DecodeData vty, e, C.sp at)
        | _ -> C.fail at "internal: dispatch scrutinee"
      in
      let all_int =
        arms <> [] && List.for_all (fun (a : case_arm) -> match a.pat with P_int _ -> true | _ -> false) arms
      in
      if all_int then
        let scrut_e =
          match sv with
          | C.Redeemer -> IR.ERedeemer (IR.TInt, C.sp at)
          | C.Ir (e, _) -> IR.EUnop (IR.DecodeData IR.TInt, e, C.sp at)
          | _ -> C.fail at "internal"
        in
        lower_int_case ctx m env scrut_e IR.TInt arms def at inline run
      else if
        arms <> []
        && List.for_all (fun (a : case_arm) -> match a.pat with P_constr _ -> true | _ -> false) arms
      then (
        (* Constructor dispatch on raw Data: the arms declare the shape. *)
        let varms =
          List.map
            (fun (a : case_arm) ->
              match a.pat with
              | P_constr (n, fs, _) ->
                  {
                    IR.arm_tag = n;
                    arm_name = Printf.sprintf "constr%d" n;
                    arm_fields =
                      List.map
                        (fun f -> (f.f_name.text, C.data_ty ctx f.f_ty))
                        fs;
                  }
              | _ -> C.fail at "internal")
            arms
        in
        let tags = List.map (fun (a : IR.variant_arm) -> a.arm_tag) varms in
        if List.length (dedup (List.map string_of_int tags)) <> List.length tags then
          C.fail at "two case arms use the same constructor tag";
        let vty = IR.TVariant { name = "Dispatch"; arms = varms } in
        let specs = resolve_variant varms ~by_tag:true in
        run (mk_match (decode vty) specs))
      else
        C.fail at
          "cast the scrutinee first ('as T'), or use 'constr N' / integer arms \\
           to dispatch on raw Data")
  | C.Ir (e, IR.TInt) ->
      lower_int_case ctx m env e IR.TInt arms def at inline run
  | C.Ir (e, IR.TPosixTime) ->
      lower_int_case ctx m env e IR.TPosixTime arms def at inline run
  | C.Ir (e, IR.TList elem) ->
      (* List case: [Nil] / [Cons(head, tail)] arms -> [IR.EMatchList]. *)
      let find_named nm =
        List.find_opt
          (fun (a : case_arm) ->
            match a.pat with P_ctor (id, _) -> key id.text = nm | _ -> false)
          arms
      in
      let nil_arm = find_named "nil" and cons_arm = find_named "cons" in
      List.iter
        (fun (a : case_arm) ->
          if not (List.memq a (List.filter_map Fun.id [ nil_arm; cons_arm ])) then
            C.fail a.arm_at
              "a list case uses 'Nil:' and 'Cons(head, tail):' arms")
        arms;
      let nil_body =
        match nil_arm with
        | Some a -> (
            match a.pat with
            | P_ctor (_, []) -> a.body
            | _ -> C.fail a.arm_at "'Nil' binds no fields")
        | None -> (
            match def with
            | Some ss -> ss
            | None -> C.fail at "list case does not cover 'Nil' (add an arm or an else branch)")
      in
      let dummy_id txt = { text = txt; at }
      in
      let cons_binders, cons_body =
        match cons_arm with
        | Some a -> (
            match a.pat with
            | P_ctor (_, [ h; t ]) ->
                ( [ (h, C.fresh ctx h.text, elem); (t, C.fresh ctx t.text, IR.TList elem) ],
                  a.body )
            | _ -> C.fail a.arm_at "'Cons' binds exactly two fields: Cons(head, tail)")
        | None -> (
            match def with
            | Some ss ->
                ( [ (dummy_id "_head", C.fresh ctx "unused", elem);
                      (dummy_id "_tail", C.fresh ctx "unused", IR.TList elem) ],
                  ss )
            | None -> C.fail at "list case does not cover 'Cons' (add an arm or an else branch)")
      in
      let head_v = (match cons_binders with (_, n, _) :: _ -> n | [] -> failwith "cons") in
      let tail_v = (match List.nth cons_binders 1 with (_, n, _) -> n) in
      run (fun leaf jm ->
          IR.EMatchList
            ( {
                IR.ml_list = e;
                ml_nil = (finish nil_body) leaf jm;
                ml_head = head_v;
                ml_tail = tail_v;
                ml_cons = (finish ~binders:cons_binders cons_body) leaf jm;
              },
              C.sp at ))
  | _ -> C.fail at (Printf.sprintf "cannot dispatch on %s" (C.v_name sv))

and lower_int_case ctx _m env scrut_e sty arms def at inline run =
  ignore inline;
  (* R2 PasCard: duplicate integer case labels were silently
     accepted (first arm shadowed the rest in the if-chain). Reject
     duplicates with a located diagnostic. Siblings already covered:
     raw-Data constr-tag duplicates and purpose duplicates fail in
     [lower_case]; variant/enum duplicate arms fail as unused arms
     in [resolve_variant]. *)
  let seen = ref [] in
  List.iter
    (fun (a : case_arm) ->
      match a.pat with
      | P_int (z, _) ->
          if List.exists (Z.equal z) !seen then
            C.fail a.arm_at
              (Printf.sprintf "duplicate case label %s" (Z.to_string z));
          seen := z :: !seen
      | _ -> ())
    arms;
  let n = C.fresh ctx "scrut" in
  let sv = IR.EVar (n, C.sp at) in
  let build leaf jm =
    let default () =
      match def with
      | Some ss -> lower_stmts ctx jm env ss leaf
      | None -> IR.EReject (jm.ty, "pascard: no case arm matches", C.sp at)
    in
    List.fold_right
      (fun (a : case_arm) rest ->
        match a.pat with
        | P_int (z, pat_at) ->
            IR.EIf
              ( IR.EBinop (IR.Eq, sv, IR.EInt (z, C.sp pat_at), C.sp pat_at),
                lower_stmts ctx jm env a.body leaf,
                rest,
                C.sp a.arm_at )
        | _ -> C.fail a.arm_at "mixed integer and constructor case arms")
      arms (default ())
  in
  (* Bind at the scrutinee's own type: a [PosixTime] scrutinee bound
     as [TInt] fails the backend let check ([CIR-E-TYPE]). Integer
     literals compare freely against int-like scrutinees. *)
  IR.ELet (n, sty, scrut_e, run build, C.sp at)

(* -------------------------------- for -------------------------------- *)

and lower_for ctx env (v : ident) coll body at cont : IR.expr =
  let loopb = lookup env v in
  let collv = C.elab ctx env coll in
  let coll_ir, elem =
    match collv with
    | C.Coll (c, el) -> (c, el)
    | C.Ir (l, IR.TList t) -> (IR.UserList l, C.Raw t)
    | C.Ir (m, IR.TMap { key; value }) ->
        (IR.UserList m, C.Raw (IR.TTuple [ key; value ]))
    | C.Ir (l, IR.TOpaqueData) -> (IR.UserList l, C.Raw IR.TOpaqueData)
    | _ ->
        C.fail (span_of_expr coll)
          "a 'for' loop needs a ledger collection (Tx.Outputs, Tx.Signatories, ...) or a list"
  in
  let mods = dedup (assigned_stmt body) in
  if List.mem (key v.text) mods then
    C.fail v.at "the loop variable cannot be assigned inside the loop";
  check_mods env mods at;
  let env0, lets = ensure_assigned ctx env mods at in
  let jty, leaf = join_shape env0 mods at in
  let acc = C.fresh ctx "acc"
  and el = C.fresh ctx "el"
  and ix = C.fresh ctx "ix" in
  (* Bind the loop variable. *)
  let elem_v, elem_ty =
    let ev = IR.EVar (el, C.sp v.at) in
    match elem with
    | C.Out_elem -> (C.Out ev, IR.TOpaqueData)
    | C.Raw t -> (C.Ir (ev, t), t)
    | C.Mint_elem ->
        ( C.Ir
            (IR.EUnop (IR.DecodeData C.mint_entry_ty, ev, C.sp v.at), C.mint_entry_ty),
          IR.TOpaqueData )
  in
  ignore elem_ty;
  let loop_v =
    match (loopb.C.sty, elem_v) with
    | C.S_ir (IR.TTuple []), C.Ir (_, IR.TTuple _) -> elem_v
    | _ -> C.coerce ctx v.at elem_v loopb.C.sty
  in
  let loop_env =
    SMap.add (key v.text) { loopb with C.cur = Some loop_v } env0
  in
  (* Accumulator variables inside the body. *)
  let acc_env, acc_lets =
    match mods with
    | [] -> (loop_env, [])
    | [ k ] ->
        let b = SMap.find k loop_env in
        ( SMap.add k
            { b with C.cur = Some (value_of_sty b.C.sty (IR.EVar (acc, C.sp at))) }
            loop_env,
          [] )
    | _ ->
        List.fold_left
          (fun (env', lets) (i, k) ->
            let b = SMap.find k loop_env in
            let t = C.ir_of_sty at b.C.sty in
            let n = C.fresh ctx k in
            ( SMap.add k
                { b with C.cur = Some (value_of_sty b.C.sty (IR.EVar (n, C.sp at))) }
                env',
              lets
              @ [ (n, t, IR.EProject (IR.EVar (acc, C.sp at), i, C.sp at), at) ] ))
          (loop_env, [])
          (List.mapi (fun i k -> (i, k)) mods)
  in
  (* Fuse a leading [if] guard into the fold filter. *)
  let rec unwrap = function
    | S_block ([ s ], _) -> unwrap s
    | s -> s
  in
  let pred, body_s =
    match unwrap body with
    | S_if (c, t, None, _)
      when not
             (List.exists
                (fun n -> List.mem n mods)
                (names_of_expr c)) ->
        let p = C.expr_of_bool ctx (span_of_expr c) (C.elab ctx loop_env c) in
        (Some p, t)
    | s -> (None, s)
  in
  let jm = { ty = jty; allow_accept = false } in
  let body_e =
    wrap_lets acc_lets (lower_stmt ctx jm acc_env body_s leaf)
  in
  let init =
    match mods with
    | [] -> IR.EUnit (C.sp at)
    | _ -> leaf env0
  in
  let fold =
    IR.EFold
      ( {
          fold_coll = coll_ir;
          fold_acc_ty = jty;
          fold_acc_init = init;
          fold_acc = acc;
          fold_elem = el;
          fold_index = ix;
          fold_pred = pred;
          fold_body = body_e;
        },
        C.sp at )
  in
  wrap_lets lets (rebind ctx env0 mods at jty fold cont)

(* ---------------------------- range-for ---------------------------- *)

(** [for i := lo to hi do body]: bounded index loop, INCLUSIVE of both
    bounds (Wirthian Pascal: [lo .. hi], [hi - lo + 1] iterations when
    [lo <= hi], none when [lo > hi]). The index [i] is read-only; the
    variables assigned in [body] form the accumulator. Lowers to
    [IR.EForRange] (half-open [lo, hi)) with static bound
    [IR.max_for_range_bound] (an empty range yields the initial
    accumulator; a wider range fails closed at run time), shifting the
    upper bound by one to give the inclusive range. *)
and lower_for_range ctx env (v : ident) lo hi body at cont : IR.expr =
  let loopb = lookup env v in
  (match loopb.C.sty with
  | C.S_ir t when IR.is_int_like t -> ()
  | _ ->
      C.fail v.at
        "the index of 'for ... := ... to ... do' must be an Integer variable");
  let intlike e =
    match C.elab ctx env e with
    | C.Ir (x, t) when IR.is_int_like t -> x
    | _ -> C.fail (span_of_expr e) "a 'for ... := ... to ... do' bound must be Integer"
  in
  let lov = intlike lo and hiv = intlike hi in
  let mods = dedup (assigned_stmt body) in
  if List.mem (key v.text) mods then
    C.fail v.at "the loop variable cannot be assigned inside the loop";
  check_mods env mods at;
  let env0, lets = ensure_assigned ctx env mods at in
  let jty, leaf = join_shape env0 mods at in
  let acc = C.fresh ctx "acc" and ix = C.fresh ctx "ix" in
  let loop_env =
    SMap.add (key v.text)
      { loopb with C.cur = Some (C.Ir (IR.EVar (ix, C.sp v.at), IR.TInt)) }
      env0
  in
  let acc_env, acc_lets =
    match mods with
    | [] -> (loop_env, [])
    | [ k ] ->
        let b = SMap.find k loop_env in
        ( SMap.add k
            { b with C.cur = Some (value_of_sty b.C.sty (IR.EVar (acc, C.sp at))) }
            loop_env,
          [] )
    | _ ->
        List.fold_left
          (fun (env', lets) (i, k) ->
            let b = SMap.find k loop_env in
            let t = C.ir_of_sty at b.C.sty in
            let n = C.fresh ctx k in
            ( SMap.add k
                { b with C.cur = Some (value_of_sty b.C.sty (IR.EVar (n, C.sp at))) }
                env',
              lets
              @ [ (n, t, IR.EProject (IR.EVar (acc, C.sp at), i, C.sp at), at) ] ))
          (loop_env, [])
          (List.mapi (fun i k -> (i, k)) mods)
  in
  let jm = { ty = jty; allow_accept = false } in
  let body_e =
    wrap_lets acc_lets (lower_stmt ctx jm acc_env body leaf)
  in
  let init =
    match mods with
    | [] -> IR.EUnit (C.sp at)
    | _ -> leaf env0
  in
  let rng =
    IR.EForRange
      ( {
          for_lo = lov;
          (* Inclusive upper bound: [EForRange] iterates [lo, hi), so
             shift [hi] by one. UPLC integers are unbounded, so
             [hi + 1] cannot overflow. *)
          for_hi = IR.EBinop (IR.Add, hiv, IR.EInt (Z.one, C.sp at), C.sp at);
          for_bound = IR.max_for_range_bound;
          for_acc_ty = jty;
          for_acc_init = init;
          for_acc = acc;
          for_index = ix;
          for_stop = None; for_body = body_e;
        },
        C.sp at )
  in
  wrap_lets lets (rebind ctx env0 mods at jty rng cont)

(* ------------------------------------------------------------------ *)
(* Declarations                                                        *)
(* ------------------------------------------------------------------ *)

let define_type ctx (td : type_decl) =
  check_name td.t_name;
  let k = key td.t_name.text in
  (match SMap.find_opt k ctx.C.types with
  | Some _ when not (List.mem_assoc k C.builtin_types) ->
      C.fail_name td.t_name.at (Printf.sprintf "type '%s' is declared twice" td.t_name.text)
  | _ -> ());
  let fields fs =
    let rec go seen = function
      | [] -> []
      | f :: rest ->
          check_name f.f_name;
          if List.mem (key f.f_name.text) seen then
            C.fail_name f.f_name.at
              (Printf.sprintf "field '%s' is declared twice" f.f_name.text);
          (f.f_name.text, C.data_ty ctx f.f_ty) :: go (key f.f_name.text :: seen) rest
    in
    go [] fs
  in
  match td.t_def with
  | D_alias t -> ctx.C.types <- SMap.add k (C.Ty (C.resolve_ty ctx t)) ctx.C.types
  | D_record { tag; fields = fs } ->
      let t =
        IR.TRecord
          {
            name = td.t_name.text;
            constr_tag = Option.value tag ~default:0;
            arity = IR.Exact_arity;
            fields = fields fs;
          }
      in
      ctx.C.types <- SMap.add k (C.Ty (C.S_ir t)) ctx.C.types
  | D_variant arms ->
      let tags = ref [] in
      let varms =
        List.mapi
          (fun i (a : arm_decl) ->
            check_name a.a_name;
            let tag = Option.value a.a_tag ~default:i in
            if List.mem tag !tags then
              C.fail_name a.a_name.at
                (Printf.sprintf "constructor tag %d is used twice in '%s'" tag td.t_name.text);
            tags := tag :: !tags;
            { IR.arm_tag = tag; arm_name = a.a_name.text; arm_fields = fields a.a_fields })
          arms
      in
      let t = IR.TVariant { name = td.t_name.text; arms = varms } in
      List.iter2
        (fun (a : arm_decl) (va : IR.variant_arm) ->
          let ak = key a.a_name.text in
          if SMap.mem ak ctx.C.ctors || SMap.mem ak ctx.C.types then
            C.fail_name a.a_name.at
              (Printf.sprintf "'%s' is already declared" a.a_name.text);
          ctx.C.ctors <- SMap.add ak (t, va) ctx.C.ctors)
        arms varms;
      ctx.C.types <- SMap.add k (C.Ty (C.S_ir t)) ctx.C.types

(** Global scope: constants and script parameters. *)
let define_const ctx (env : C.env) (cd : const_decl) : C.env =
  check_name cd.c_name;
  let v = C.elab ctx env cd.c_val in
  let sty =
    match cd.c_ty with
    | Some t ->
        let s = C.resolve_ty ctx t in
        ignore (C.coerce ctx (span_of_expr cd.c_val) v s);
        s
    | None -> (
        match v with
        | C.Ir (_, t) -> C.S_ir t
        | _ -> C.fail cd.c_name.at "a constant must be a plain value")
  in
  SMap.add (key cd.c_name.text)
    { C.sty; cur = Some v; assignable = false }
    env

let lower_routine_body ctx (env : C.env) (r : routine) ~ir_name
    ~(params : (ident * C.sty) list) ~(ret : C.sty option)
    ~(fn_bindings : (string * C.fn_ref) list) : IR.fn_decl =
  let k = key r.r_name.text in
  let saved_fn = ctx.C.current_fn in
  ctx.C.current_fn <- Some r.r_name.text;
  let ir_params, env =
    List.fold_left
      (fun (ps, env) (id, s) ->
        match s with
        | C.S_pseudo p ->
            (ps, SMap.add (key id.text) { C.sty = s; cur = Some (C.Pseudo p); assignable = false } env)
        | C.S_fn _ ->
            let fr =
              match List.assoc_opt (key id.text) fn_bindings with
              | Some fr -> fr
              | None ->
                  C.fail id.at
                    "internal: a callback parameter reached lowering \
                     without a concrete callback (specialisation bug)"
            in
            ( ps,
              SMap.add (key id.text)
                { C.sty = s; cur = Some (C.Fn_ref fr); assignable = false }
                env )
        | _ ->
            let n = C.fresh ctx id.text in
            let t = C.ir_of_sty id.at s in
            ( ps @ [ (n, t) ],
              SMap.add (key id.text)
                { C.sty = s; cur = Some (value_of_sty s (IR.EVar (n, C.sp id.at))); assignable = true }
                env ))
      ([], env) params
  in
  let env =
    List.fold_left
      (fun env (vd : var_decl) ->
        check_name vd.v_name;
        let key_ = key vd.v_name.text in
        if SMap.mem key_ env then
          C.fail_name vd.v_name.at
            (Printf.sprintf "'%s' is declared twice" vd.v_name.text);
        SMap.add key_
          { C.sty = C.resolve_ty ctx vd.v_ty; cur = None; assignable = true }
          env)
      env r.r_vars
  in
  let ret_ty =
    match ret with Some s -> C.ir_of_sty r.r_name.at s | None -> IR.TUnit
  in
  let env =
    match ret with
    | Some s -> SMap.add k { C.sty = s; cur = None; assignable = true } env
    | None -> env
  in
  let m = { ty = ret_ty; allow_accept = false } in
  let body =
    lower_stmts ctx m env r.r_body (fun env' ->
        match ret with
        | None -> IR.EUnit (C.sp r.r_at)
        | Some s -> (
            match (SMap.find k env').C.cur with
            | Some v -> fst (C.to_ir r.r_at (C.coerce ctx r.r_at v s))
            | None ->
                C.fail r.r_name.at
                  (Printf.sprintf "function '%s' never assigns its result" r.r_name.text)))
  in
  ctx.C.current_fn <- saved_fn;
  {
    IR.fn_name = ir_name;
    fn_params = ir_params;
    fn_return = ret_ty;
    fn_body = body;
    fn_span = C.sp r.r_at;
  }

let define_routine ctx (env : C.env) (r : routine) : IR.fn_decl option =
  check_name r.r_name;
  let k = key r.r_name.text in
  if SMap.mem k ctx.C.fns then
    C.fail_name r.r_name.at (Printf.sprintf "routine '%s' is declared twice" r.r_name.text);
  let params =
    List.map
      (fun p ->
        check_name p.p_name;
        (p.p_name, C.resolve_ty ctx p.p_ty))
      r.r_params
  in
  let ret = Option.map (C.resolve_ty ctx) r.r_ret in
  (match ret with
  | Some (C.S_pseudo _) -> C.fail r.r_name.at "a function cannot return a compile-time value"
  | Some (C.S_fn _) -> C.fail r.r_name.at "a function cannot return a callback"
  | _ -> ());
  let fsig =
    {
      C.fs_name = r.r_name.text;
      fs_params = List.map (fun (id, s) -> (id.text, s)) params;
      fs_ret = ret;
    }
  in
  (* Visible during its own body only so a self call reports recursion. *)
  ctx.C.fns <- SMap.add k fsig ctx.C.fns;
  if List.exists (fun (_, s) -> match s with C.S_fn _ -> true | _ -> false) params then (
    (* Higher-order helper: no first-order body is emitted. Every call
       site clones it via [specialize] with a concrete callback. *)
    ctx.C.ho_fns <- SMap.add k { C.ho_routine = r; ho_env = env; ho_sig = fsig } ctx.C.ho_fns;
    None)
  else
    Some
      (lower_routine_body ctx env r ~ir_name:r.r_name.text ~params ~ret
         ~fn_bindings:[])

(** Clone a higher-order helper as a fresh first-order [H__spec_<n>]
    with callback parameters substituted by the concrete routines
    passed at this call site. Identical clones are shared. *)
let specialize ctx ho_key (assigns : (string * C.fn_ref) list) at : string =
  let cache_key =
    ho_key ^ "|"
    ^ String.concat "," (List.map (fun (n, fr) -> n ^ "=" ^ fr.C.fr_name) assigns)
  in
  match SMap.find_opt cache_key ctx.C.spec_cache with
  | Some n -> n
  | None -> (
      (* Backstop for the checker's cycle refusal: a helper that is
         already being specialised by an ancestor clone can never
         finish lowering (the cache is populated only afterwards).
         Refuse at the call site instead of diverging. *)
      if C.spec_in_progress ctx ho_key then
        C.unsupported at
          (Printf.sprintf
             "cyclic higher-order specialisation: '%s' is already being \
              specialised (%s); PasCard routines must have an acyclic \
              specialisation graph"
             ho_key
             (String.concat " -> " (C.spec_chain ctx @ [ ho_key ])));
      match SMap.find_opt ho_key ctx.C.ho_fns with
      | None -> C.fail dummy_span "internal: unknown higher-order helper"
      | Some ho ->
          let spec_name =
            C.fresh ctx (Printf.sprintf "%s__spec" ho.C.ho_routine.r_name.text)
          in
          let params =
            List.map2 (fun p (_, s) -> (p.p_name, s)) ho.C.ho_routine.r_params
              ho.C.ho_sig.fs_params
          in
          let bindings =
            List.map (fun (n, fr) -> (key n, fr)) assigns
          in
          (* Mark in progress before lowering the body: nested calls
             back to this helper (with any callback) are cycles. On
             failure the whole compile aborts, so no pop is needed. *)
          ctx.C.spec_active <- cache_key :: ctx.C.spec_active;
          let decl =
            lower_routine_body ctx ho.C.ho_env ho.C.ho_routine
              ~ir_name:spec_name ~params ~ret:ho.C.ho_sig.fs_ret
              ~fn_bindings:bindings
          in
          ctx.C.spec_active <-
            List.filter (fun ck -> ck <> cache_key) ctx.C.spec_active;
          ctx.C.spec_fns <- ctx.C.spec_fns @ [ decl ];
          ctx.C.spec_cache <- SMap.add cache_key spec_name ctx.C.spec_cache;
          spec_name)

(** Materialise an anonymous [function ... end] as a fresh named
    routine. Capture is limited to compile-time values (pseudos, the
    raw redeemer/datum), declared-but-unassigned variables and script
    parameters: mutable locals of the enclosing routine are not
    captured (the IR is first-order; pass values as parameters). *)
let materialize_lambda ctx (env : C.env) (l : lambda) : C.fn_ref =
  let name_text = C.fresh ctx "lambda" in
  let syn : ident = { text = name_text; at = l.la_at } in
  let result_id : ident = { text = "Result"; at = l.la_at } in
  let params : param_decl list =
    List.map (fun (n, ty) -> { p_name = n; p_ty = ty }) l.la_params
  in
  let vars : var_decl list =
    List.map (fun (n, ty) -> { v_name = n; v_ty = ty }) l.la_vars
    @ [ { v_name = result_id; v_ty = l.la_ret } ]
  in
  let routine =
    {
      r_name = syn;
      r_params = params;
      r_ret = Some l.la_ret;
      r_vars = vars;
      r_body =
        l.la_body
        @ [ S_assign (E_name syn, E_name result_id, l.la_at) ];
      r_at = l.la_at;
    }
  in
  let env' =
    SMap.filter
      (fun k b ->
        match b.C.cur with
        | None -> true
        | Some (C.Pseudo _ | C.Redeemer | C.Datum) -> true
        | Some (C.Ir (IR.EVar (n, _), _)) -> key n = k
        | Some (C.Ir ((IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _), _)) ->
            true
        | _ -> false)
      env
  in
  match define_routine ctx env' routine with
  | Some decl ->
      ctx.C.spec_fns <- ctx.C.spec_fns @ [ decl ];
      let fsig = SMap.find (key name_text) ctx.C.fns in
      { C.fr_name = decl.IR.fn_name; fr_params = fsig.fs_params; fr_ret = fsig.fs_ret }
  | None ->
      C.fail l.la_at
        "an anonymous function cannot take a callback parameter \
         (declare a named helper instead)"

(* ------------------------------------------------------------------ *)
(* Units                                                               *)
(* ------------------------------------------------------------------ *)

let embedded_units = [ ("vestingdatumv1", Pascard_units.vesting_datum_v1) ]

let load_unit ~dir (id : ident) : (unit_, D.t) result =
  let k = key id.text in
  let text =
    match List.assoc_opt k embedded_units with
    | Some t -> Some t
    | None -> (
        match dir with
        | None -> None
        | Some d -> (
            let path = Filename.concat d (id.text ^ ".pasunit") in
            try Some (In_channel.with_open_bin path In_channel.input_all)
            with Sys_error _ -> None))
  in
  match text with
  | None ->
      Error
        (D.error ~code:"PASC-EP-E011"
           ~message:(Printf.sprintf "unknown unit '%s' (no %s.pasunit found)" id.text id.text)
           ~primary:(to_loc id.at) ~origin:D.Resolver ~language_id:C.language_id ())
  | Some t -> (
      match Pascard_parse.parse ~filename:(id.text ^ ".pasunit") t with
      | Ok (Unit u) -> Ok u
      | Ok (Program _) ->
          Error
            (D.error ~code:"PASC-EP-E002" ~message:"a unit file must start with 'unit'"
               ~primary:(to_loc id.at) ~origin:D.Parser ~language_id:C.language_id ())
      | Error d -> Error d)

(* ------------------------------------------------------------------ *)
(* Program                                                             *)
(* ------------------------------------------------------------------ *)

let process_decls ctx (env : C.env) (decls : decl list) : C.env * IR.fn_decl list =
  List.fold_left
    (fun (env, fns) d ->
      match d with
      | D_type td -> define_type ctx td; (env, fns)
      | D_const cd -> (define_const ctx env cd, fns)
      | D_routine r -> (
          match define_routine ctx env r with
          | Some f -> (env, fns @ [ f ])
          | None -> (env, fns))
      | D_var _ | D_params _ -> (env, fns))
    (env, []) decls

(** Lower a parsed compilation to a [Cardano_ir.program]. *)
let lower_program ~filename ?(check_policy = IR.Strict_lengths)
    (comp : compilation) : (IR.program, D.t) result =
  let dir =
    if Sys.file_exists filename then Some (Filename.dirname filename) else None
  in
  try
    match comp with
    | Unit _ ->
        C.fail dummy_span "a unit is a library: compile a 'program'"
    | Program p ->
        if not p.plutus then
          C.fail p.name.at
            "PasCard targets Plutus V3: declare it with 'plutus v3;'";
        let ctx = C.create ~file:filename in
        ctx.C.on_ho_call <- Some specialize;
        ctx.C.on_lambda <- Some materialize_lambda;
        (* Units first. *)
        let env, unit_fns =
          List.fold_left
            (fun (env, fns) (u : ident) ->
              if key u.text = "plutusv3" then (env, fns)
              else
                match load_unit ~dir u with
                | Error d -> raise (C.Fail d)
                | Ok un ->
                    ctx.C.units <- key u.text :: ctx.C.units;
                    let env, fs = process_decls ctx env un.u_decls in
                    (env, fns @ fs))
            (SMap.empty, []) p.uses
        in
        (* Script parameters are global: hoist them before anything else. *)
        let all_params =
          List.concat_map (function D_params ps -> ps | _ -> []) p.decls
        in
        let seen = ref [] in
        let ctx_param = ref None and script_params = ref [] in
        let env =
          List.fold_left
            (fun env (pd : param_decl) ->
              check_name pd.p_name;
              let k = key pd.p_name.text in
              if List.mem k !seen then
                C.fail_name pd.p_name.at
                  (Printf.sprintf "parameter '%s' is declared twice" pd.p_name.text);
              seen := k :: !seen;
              match C.resolve_ty ctx pd.p_ty with
              | C.S_pseudo C.Ctx ->
                  if !ctx_param <> None then
                    C.fail pd.p_name.at "the script context is declared twice";
                  ctx_param := Some pd.p_name;
                  SMap.add k
                    { C.sty = C.S_pseudo C.Ctx; cur = Some (C.Pseudo C.Ctx); assignable = false }
                    env
              | C.S_ir t as s ->
                  script_params := !script_params @ [ (pd.p_name.text, t) ];
                  SMap.add k
                    {
                      C.sty = s;
                      cur = Some (C.Ir (IR.EVar (pd.p_name.text, C.sp pd.p_name.at), t));
                      assignable = false;
                    }
                    env
              | _ ->
                  C.fail pd.p_name.at
                    "a script parameter must be a Plutus Data type (PaymentKeyHash, Integer, Bytes, ...)")
            env all_params
        in
        let env, fns = process_decls ctx env p.decls in
        (* Program-level variables. *)
        let env =
          List.fold_left
            (fun env d ->
              match d with
              | D_var vd ->
                  check_name vd.v_name;
                  let k = key vd.v_name.text in
                  if SMap.mem k env then
                    C.fail_name vd.v_name.at
                      (Printf.sprintf "'%s' is declared twice" vd.v_name.text);
                  SMap.add k
                    { C.sty = C.resolve_ty ctx vd.v_ty; cur = None; assignable = true }
                    env
              | _ -> env)
            env p.decls
        in
        let m = { ty = IR.TUnit; allow_accept = true } in
        let body =
          lower_stmts ctx m env p.body (fun _ -> IR.EUnit (C.sp p.at))
        in
        Ok
          {
            IR.prog_name = p.name.text; language_id = Some "pascard";
            purpose = ctx.C.purpose;
            script_params = !script_params;
            check_policy;
            source_path = filename;
            fns = unit_fns @ fns @ ctx.C.spec_fns;
            body;
          }
  with C.Fail d -> Error d
