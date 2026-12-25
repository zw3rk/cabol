(** SPADA flow analyzer (SPARK RM 6.1/6.4): executable-only
    [Global]/[Depends] read/write sets, forward control-dependence
    ([pc_deps]) across [if]/[case]/[for] and early [return], definite
    assignment, dead-store detection, and complete [in]/[out]/[in out]
    anti-aliasing. Contract expressions and [Ghost] code never
    contribute reads. *)
open Spada_ast
open Spada_prelude
module D = Cabol_backend.Diagnostic
module Ck = Spada_check

module SSet = Set.Make (String)

let set_of_list = List.fold_left (fun s x -> SSet.add x s) SSet.empty
let inter a b = SSet.inter a b

type fctx = {
  ck : Ck.t;
  mutable diags : D.t list;
  reads_memo : (string, SSet.t) Hashtbl.t;
  result_memo : (string, SSet.t) Hashtbl.t;
  analyze_memo : (string, SSet.t * (string * SSet.t) list) Hashtbl.t;
}

let diag f code msg sp =
  f.diags <-
    D.error ~code ~message:msg ~primary:sp ~origin:D.Typing ~language_id:"spada" ()
    :: f.diags

let is_atom_lower ln = is_atom ln

let param_lowers si = List.map (fun (pn, _, _) -> lower pn) si.Ck.si_params

let param_mode si ln =
  match List.find_opt (fun (pn, _, _) -> lower pn = ln) si.Ck.si_params with
  | Some (_, _, m) -> Some m
  | None -> None

let local_names si =
  match si.Ck.si_body with
  | None -> []
  | Some b ->
      List.concat_map
        (fun d ->
          match d with
          | Var_decl { v_names; _ } -> List.map lower v_names
          | Const_decl { c_names; _ } -> List.map lower c_names
          | _ -> [])
        b.sp_decls

(* ---------- syntactic read collection (executable only) ---------- *)

let rec reads_of_expr f visiting e atom_acc param_acc local_acc si =
  match e.e_node with
  | E_name n ->
      let ln = lower n in
      if is_atom_lower ln then SSet.add ln atom_acc
      else if List.mem ln (param_lowers si) then (
        param_acc := SSet.add ln !param_acc;
        atom_acc)
      else if List.mem ln (local_names si) then (
        local_acc := SSet.add ln !local_acc;
        atom_acc)
      else atom_acc
  | E_field (b, _, _) -> reads_of_expr f visiting b atom_acc param_acc local_acc si
  | E_apply (prefix, args) ->
      let atom_acc =
        match prefix.e_node with
        | E_name n ->
            let ln = lower n in
            (match find_builtin ln with
             | Some b ->
                 List.fold_left (fun a r -> SSet.add r a) atom_acc b.b_reads
             | None ->
                 (match Hashtbl.find_opt f.ck.Ck.ck_subs ln with
                  | Some hsi ->
                      let hr = reads_all_atoms f hsi visiting in
                      SSet.union atom_acc hr
                  | None -> atom_acc))
        | _ -> atom_acc
      in
      List.fold_left
        (fun a arg -> reads_of_expr f visiting arg.arg_expr a param_acc local_acc si)
        atom_acc args
  | E_unary (_, x) -> reads_of_expr f visiting x atom_acc param_acc local_acc si
  | E_binary (_, l, r) ->
      let a = reads_of_expr f visiting l atom_acc param_acc local_acc si in
      reads_of_expr f visiting r a param_acc local_acc si
  | E_if_expr (bs, els) ->
      let a =
        List.fold_left
          (fun a (c, v) ->
            let a = reads_of_expr f visiting c a param_acc local_acc si in
            reads_of_expr f visiting v a param_acc local_acc si)
          atom_acc bs
      in
      reads_of_expr f visiting els a param_acc local_acc si
  | E_case_expr { ce_scrut; ce_arms } ->
      let a = reads_of_expr f visiting ce_scrut atom_acc param_acc local_acc si in
      List.fold_left
        (fun a (_, v, _) -> reads_of_expr f visiting v a param_acc local_acc si)
        a ce_arms
  | E_quant q ->
      let a =
        match q.q_range with
        | Some (lo, hi) ->
            let a = reads_of_expr f visiting lo atom_acc param_acc local_acc si in
            reads_of_expr f visiting hi a param_acc local_acc si
        | None ->
            (match q.q_coll with
             | Some c -> reads_of_expr f visiting c atom_acc param_acc local_acc si
             | None -> atom_acc)
      in
      reads_of_expr f visiting q.q_body a param_acc local_acc si
  | E_membership { m_expr; m_choices; _ } ->
      let a = reads_of_expr f visiting m_expr atom_acc param_acc local_acc si in
      List.fold_left
        (fun a ch ->
          match ch with
          | M_expr ce -> reads_of_expr f visiting ce a param_acc local_acc si
          | M_range (lo, hi) ->
              let a = reads_of_expr f visiting lo a param_acc local_acc si in
              reads_of_expr f visiting hi a param_acc local_acc si)
        a m_choices
  | E_attr { at_base; _ } -> reads_of_expr f visiting at_base atom_acc param_acc local_acc si
  | E_qualified_agg { q_args; _ } | E_aggregate q_args ->
      List.fold_left
        (fun a arg -> reads_of_expr f visiting arg.arg_expr a param_acc local_acc si)
        atom_acc q_args
  | _ -> atom_acc

and reads_of_stmts f si stmts visiting =
  let atoms = ref SSet.empty and params = ref SSet.empty and locals = ref SSet.empty in
  let walk_expr e = reads_of_expr f visiting e !atoms params locals si |> fun a -> atoms := a in
  let rec walk = function
    | [] -> ()
    | s :: rest ->
        (match s.s_node with
         | S_assign { target; value } -> walk_expr target; walk_expr value
         | S_return (Some e) -> walk_expr e
         | S_return None -> ()
         | S_if { branches; else_body } ->
             List.iter (fun (c, b) -> walk_expr c; walk b) branches;
             (match else_body with Some b -> walk b | None -> ())
         | S_case { scrut; arms } ->
             walk_expr scrut;
             List.iter (fun a -> walk a.ca_body) arms
         | S_for_range { lo; hi; body; _ } -> walk_expr lo; walk_expr hi; walk body
         | S_for_of { coll; body; _ } -> walk_expr coll; walk body
         | S_call e -> walk_expr e
         | S_pragma _ -> ()
         | S_null -> ());
        walk rest
  in
  walk stmts;
  (!atoms, !params, !locals)

and reads_all_atoms f si visiting =
  let ln = si.Ck.si_lower in
  match Hashtbl.find_opt f.reads_memo ln with
  | Some s -> s
  | None ->
      if List.mem ln visiting then SSet.empty
      else
        match si.Ck.si_body with
        | None -> SSet.empty
        | Some b ->
            (match b.sp_body with
             | None -> SSet.empty
             | Some stmts ->
                 let atoms, _, _ = reads_of_stmts f si stmts (ln :: visiting) in
                 Hashtbl.replace f.reads_memo ln atoms;
                 atoms)

(* ---------- forward pc_deps analysis ---------- *)

type fw_state = {
  mutable x_deps : (string, SSet.t) Hashtbl.t;
  mutable result_deps : SSet.t;
}

let copy_deps h =
  let n = Hashtbl.create 16 in
  Hashtbl.iter (fun k v -> Hashtbl.add n k v) h;
  n

let merge_deps dst src =
  Hashtbl.iter
    (fun k v ->
      let old = match Hashtbl.find_opt dst k with Some s -> s | None -> SSet.empty in
      Hashtbl.replace dst k (SSet.union old v))
    src

let result_deps_ref :
    (fctx -> Ck.sub_info -> string list -> SSet.t) ref =
  ref (fun _ _ _ -> SSet.empty)

let rec deps_of_expr f si st overlay e : SSet.t =
  let overlay_deps ln =
    match List.assoc_opt ln overlay with Some s -> Some s | None -> None
  in
  let rec go e =
    match e.e_node with
    | E_name n ->
        let ln = lower n in
        (match overlay_deps ln with
         | Some s -> s
         | None ->
             if is_atom_lower ln then SSet.singleton ln
             else if List.mem ln (param_lowers si) then SSet.singleton ln
             else if List.mem ln (local_names si) then
               (match Hashtbl.find_opt st.x_deps ln with Some s -> s | None -> SSet.empty)
             else SSet.empty)
    | E_field (b, _, _) -> go b
    | E_attr { at_base; _ } -> go at_base
    | E_unary (_, x) -> go x
    | E_binary (_, l, r) -> SSet.union (go l) (go r)
    | E_apply (prefix, args) ->
        let base =
          match prefix.e_node with
          | E_name n ->
              let ln = lower n in
              (match find_builtin ln with
               | Some b -> set_of_list b.b_reads
               | None ->
                   (match Hashtbl.find_opt f.ck.Ck.ck_subs ln with
                    | Some hsi ->
                        let hres = !result_deps_ref f hsi [] in
                        let actual_deps =
                          actual_map si hsi args (fun a -> go a.arg_expr) overlay st
                        in
                        SSet.fold
                          (fun inp acc ->
                            if List.mem inp (param_lowers hsi) then
                              (match List.assoc_opt inp actual_deps with
                               | Some ds -> SSet.union acc ds
                               | None -> acc)
                            else SSet.add inp acc)
                          hres SSet.empty
                    | None -> deps_of_prefix f si st overlay prefix))
          | _ -> go prefix
        in
        List.fold_left (fun a arg -> SSet.union a (go arg.arg_expr)) base args
    | E_if_expr (bs, els) ->
        List.fold_left
          (fun a (c, v) -> SSet.union (SSet.union a (go c)) (go v))
          (go els) bs
    | E_case_expr { ce_scrut; ce_arms } ->
        List.fold_left (fun a (_, v, _) -> SSet.union a (go v)) (go ce_scrut) ce_arms
    | E_quant q ->
        let coll_deps =
          match q.q_range with
          | Some (lo, hi) -> SSet.union (go lo) (go hi)
          | None -> (match q.q_coll with Some c -> go c | None -> SSet.empty)
        in
        let body_deps = go_overlay (overlay @ [ (lower q.q_var, coll_deps) ]) q.q_body in
        SSet.union coll_deps body_deps
    | E_membership { m_expr; m_choices; _ } ->
        List.fold_left
          (fun a ch ->
            match ch with
            | M_expr ce -> SSet.union a (go ce)
            | M_range (lo, hi) -> SSet.union (SSet.union a (go lo)) (go hi))
          (go m_expr) m_choices
    | E_qualified_agg { q_args; _ } | E_aggregate q_args ->
        List.fold_left (fun a arg -> SSet.union a (go arg.arg_expr)) SSet.empty q_args
    | _ -> SSet.empty
  and go_overlay ov e = deps_of_expr f si st ov e
  in
  go e

and deps_of_prefix f si st overlay prefix =
  match prefix.e_node with
  | E_name n ->
      let ln = lower n in
      if is_atom_lower ln then SSet.singleton ln
      else if List.mem ln (param_lowers si) then SSet.singleton ln
      else if List.mem ln (local_names si) then
        (match Hashtbl.find_opt st.x_deps ln with Some s -> s | None -> SSet.empty)
      else SSet.empty
  | E_field (b, _, _) -> deps_of_expr f si st overlay b
  | _ -> deps_of_expr f si st overlay prefix

and actual_map _si hsi args arg_deps _overlay _st =
  let mapping = Hashtbl.create 8 in
  let pos = ref 0 in
  List.iter
    (fun a ->
      let target =
        match a.arg_name with
        | Some nm -> Some (lower nm)
        | None ->
            (match List.nth_opt hsi.Ck.si_params !pos with
             | Some (pn, _, _) -> incr pos; Some (lower pn)
             | None -> None)
      in
      match target with
      | Some tl -> Hashtbl.replace mapping tl (arg_deps a)
      | None -> ())
    args;
  Hashtbl.fold (fun k v acc -> (k, v) :: acc) mapping []

let rec def_returns_stmts = function
  | [] -> false
  | s :: rest -> def_returns_stmt s || def_returns_stmts rest

and def_returns_stmt s =
  match s.s_node with
  | S_return _ -> true
  | S_if { branches; else_body } ->
      (match else_body with
       | Some eb ->
           List.for_all (fun (_, b) -> def_returns_stmts b) branches
           && def_returns_stmts eb
       | None -> false)
  | S_case { arms; _ } ->
      arms <> [] && List.for_all (fun a -> def_returns_stmts a.ca_body) arms
  | _ -> false

let rec may_return_stmt s =
  match s.s_node with
  | S_return _ -> true
  | S_if { branches; else_body } ->
      List.exists (fun (_, b) -> List.exists may_return_stmt b) branches
      || (match else_body with Some b -> List.exists may_return_stmt b | None -> false)
  | S_case { arms; _ } -> List.exists (fun a -> List.exists may_return_stmt a.ca_body) arms
  | S_for_range { body; _ } | S_for_of { body; _ } -> List.exists may_return_stmt body
  | _ -> false

type fw_result = {
  fw_pc_after : SSet.t;
  fw_may_return : bool;
}

let rec fw_stmts f si st pc stmts =
  List.fold_left
    (fun cur s ->
      let r = fw_stmt f si st cur s in
      r.fw_pc_after)
    pc stmts

and fw_stmt f si st pc s =
  match s.s_node with
  | S_null | S_pragma _ -> { fw_pc_after = pc; fw_may_return = false }
  | S_return None ->
      st.result_deps <- SSet.union st.result_deps pc;
      { fw_pc_after = pc; fw_may_return = true }
  | S_return (Some e) ->
      st.result_deps <- SSet.union st.result_deps (SSet.union pc (deps_of_expr f si st [] e));
      { fw_pc_after = pc; fw_may_return = true }
  | S_assign { target; value } ->
      let root =
        match target.e_node with
        | E_name n -> Some (lower n)
        | E_field ({ e_node = E_name n; _ }, _, _) -> Some (lower n)
        | _ -> None
      in
      (match root with
       | Some r ->
           let dv = SSet.union pc (deps_of_expr f si st [] value) in
           let old =
             match Hashtbl.find_opt st.x_deps r with Some x -> x | None -> SSet.empty
           in
           Hashtbl.replace st.x_deps r (SSet.union old dv)
       | None -> ());
      { fw_pc_after = pc; fw_may_return = false }
  | S_if { branches; else_body } ->
      let incoming = copy_deps st.x_deps in
      let merged = copy_deps incoming in
      let cond_deps_all = ref pc in
      let branch_pc = ref pc in
      let may_ret = ref false in
      List.iter
        (fun (c, body) ->
          let cd = deps_of_expr f si st [] c in
          branch_pc := SSet.union !branch_pc cd;
          cond_deps_all := SSet.union !cond_deps_all cd;
          let saved = copy_deps st.x_deps in
          Hashtbl.clear st.x_deps;
          Hashtbl.iter (fun k v -> Hashtbl.add st.x_deps k v) incoming;
          let _ = fw_stmts f si st !branch_pc body in
          if List.exists may_return_stmt body then may_ret := true;
          merge_deps merged st.x_deps;
          Hashtbl.clear st.x_deps;
          Hashtbl.iter (fun k v -> Hashtbl.add st.x_deps k v) saved)
        branches;
      (match else_body with
       | Some eb ->
           let saved = copy_deps st.x_deps in
           Hashtbl.clear st.x_deps;
           Hashtbl.iter (fun k v -> Hashtbl.add st.x_deps k v) incoming;
           let _ = fw_stmts f si st !branch_pc eb in
           if List.exists may_return_stmt eb then may_ret := true;
           merge_deps merged st.x_deps;
           Hashtbl.clear st.x_deps;
           Hashtbl.iter (fun k v -> Hashtbl.add st.x_deps k v) saved
       | None -> merge_deps merged incoming);
      Hashtbl.clear st.x_deps;
      Hashtbl.iter (fun k v -> Hashtbl.add st.x_deps k v) merged;
      { fw_pc_after = (if !may_ret then !cond_deps_all else pc);
        fw_may_return = !may_ret }
  | S_case { scrut; arms } ->
      let incoming = copy_deps st.x_deps in
      let merged = copy_deps incoming in
      let sd = deps_of_expr f si st [] scrut in
      let arm_pc = SSet.union pc sd in
      let may_ret = ref false in
      List.iter
        (fun a ->
          let saved = copy_deps st.x_deps in
          Hashtbl.clear st.x_deps;
          Hashtbl.iter (fun k v -> Hashtbl.add st.x_deps k v) incoming;
          let _ = fw_stmts f si st arm_pc a.ca_body in
          if List.exists may_return_stmt a.ca_body then may_ret := true;
          merge_deps merged st.x_deps;
          Hashtbl.clear st.x_deps;
          Hashtbl.iter (fun k v -> Hashtbl.add st.x_deps k v) saved)
        arms;
      Hashtbl.clear st.x_deps;
      Hashtbl.iter (fun k v -> Hashtbl.add st.x_deps k v) merged;
      { fw_pc_after = (if !may_ret then arm_pc else pc); fw_may_return = !may_ret }
  | S_for_range { lo; hi; body; _ } ->
      let ld =
        SSet.union (deps_of_expr f si st [] lo) (deps_of_expr f si st [] hi)
      in
      let _ = fw_stmts f si st (SSet.union pc ld) body in
      { fw_pc_after = pc;
        fw_may_return = List.exists may_return_stmt body }
  | S_for_of { coll; body; _ } ->
      let cd = deps_of_expr f si st [] coll in
      let _ = fw_stmts f si st (SSet.union pc cd) body in
      { fw_pc_after = pc;
        fw_may_return = List.exists may_return_stmt body }
  | S_call e ->
      let dv = deps_of_expr f si st [] e in
      (* out/in-out actual roots gain the call's dependencies *)
      (match e.e_node with
       | E_apply (prefix, args) ->
           (match prefix.e_node with
            | E_name n ->
                (match Hashtbl.find_opt f.ck.Ck.ck_subs (lower n) with
                 | Some hsi ->
                     let pos = ref 0 in
                     List.iter
                       (fun arg ->
                         let mode =
                           match arg.arg_name with
                           | Some nm -> param_mode hsi (lower nm)
                           | None ->
                               (match List.nth_opt hsi.Ck.si_params !pos with
                                | Some (_, _, m) -> incr pos; Some m
                                | None -> None)
                         in
                         if mode = Some Out || mode = Some InOut then
                           (match arg.arg_expr.e_node with
                            | E_name rn ->
                                let rln = lower rn in
                                let old =
                                  match Hashtbl.find_opt st.x_deps rln with
                                  | Some x -> x
                                  | None -> SSet.empty
                                in
                                Hashtbl.replace st.x_deps rln (SSet.union old dv)
                            | E_field ({ e_node = E_name rn; _ }, _, _) ->
                                let rln = lower rn in
                                let old =
                                  match Hashtbl.find_opt st.x_deps rln with
                                  | Some x -> x
                                  | None -> SSet.empty
                                in
                                Hashtbl.replace st.x_deps rln (SSet.union old dv)
                            | _ -> ()))
                       args
                 | None -> ())
            | _ -> ())
       | _ -> ());
      { fw_pc_after = pc; fw_may_return = false }

and analyze_sub f si visiting =
  let ln = si.Ck.si_lower in
  match Hashtbl.find_opt f.analyze_memo ln with
  | Some r -> r
  | None ->
      let empty = (SSet.empty, []) in
      if List.mem ln visiting then empty
      else
        match si.Ck.si_body with
        | None -> empty
        | Some b ->
            (match b.sp_body with
             | None -> empty
             | Some stmts ->
                 let st = { x_deps = Hashtbl.create 16; result_deps = SSet.empty } in
                 List.iter
                   (fun (pn, _, m) ->
                     let pln = lower pn in
                     if m = In || m = InOut then
                       Hashtbl.replace st.x_deps pln (SSet.singleton pln))
                   si.Ck.si_params;
                 List.iter
                   (fun d ->
                     match d with
                     | Var_decl { v_names; v_init = Some e0; _ } ->
                         let dv = deps_of_expr f si st [] e0 in
                         List.iter
                           (fun n -> Hashtbl.replace st.x_deps (lower n) dv) v_names
                     | _ -> ())
                   b.sp_decls;
                 let _ = fw_stmts f si st SSet.empty stmts in
                 let out_map =
                   List.fold_left
                     (fun acc (pn, _, m) ->
                       if m = Out || m = InOut then
                         let pln = lower pn in
                         let cur =
                           match Hashtbl.find_opt st.x_deps pln with
                           | Some s -> s
                           | None -> SSet.empty
                         in
                         (pln, cur) :: acc
                       else acc)
                     [] si.Ck.si_params
                 in
                 let out_union =
                   List.fold_left (fun a (_, s) -> SSet.union a s) SSet.empty out_map
                 in
                 let result = (SSet.union st.result_deps out_union, out_map) in
                 Hashtbl.replace f.analyze_memo ln result;
                 result)

and result_deps_of f si visiting =
  fst (analyze_sub f si visiting)

let () = result_deps_ref := result_deps_of

(* ---------- liveness (dead-store detection) ---------- *)

let vars_read_of f si e =
  let atoms = ref SSet.empty and params = ref SSet.empty and locals = ref SSet.empty in
  ignore (reads_of_expr f [] e !atoms params locals si);
  SSet.union !params !locals

let rec live_stmts f si used live stmts =
  List.fold_left (fun l s -> live_stmt f si used l s) live (List.rev stmts)

and live_stmt f si used live s =
  match s.s_node with
  | S_null | S_pragma _ -> live
  | S_return None -> live
  | S_return (Some e) ->
      let vs = vars_read_of f si e in
      SSet.iter (fun v -> Hashtbl.replace used v ()) vs;
      SSet.union live vs
  | S_assign { target; value } ->
      let root =
        match target.e_node with
        | E_name n -> lower n
        | E_field ({ e_node = E_name n; _ }, _, _) -> lower n
        | _ -> ""
      in
      if SSet.mem root live then (
        let vs = vars_read_of f si value in
        SSet.iter (fun v -> Hashtbl.replace used v ()) vs;
        SSet.union (SSet.remove root live) vs)
      else live
  | S_if { branches; else_body } ->
      let acc = ref live in
      List.iter
        (fun (c, b) ->
          let bl = live_stmts f si used !acc b in
          let vs = vars_read_of f si c in
          SSet.iter (fun v -> Hashtbl.replace used v ()) vs;
          acc := SSet.union bl vs)
        branches;
      (match else_body with
       | Some eb ->
           let bl = live_stmts f si used !acc eb in
           acc := SSet.union !acc bl
       | None -> ());
      !acc
  | S_case { scrut; arms } ->
      let acc = ref live in
      List.iter
        (fun a ->
          let bl = live_stmts f si used !acc a.ca_body in
          acc := SSet.union !acc bl)
        arms;
      let vs = vars_read_of f si scrut in
      SSet.iter (fun v -> Hashtbl.replace used v ()) vs;
      SSet.union !acc vs
  | S_for_range { lo; hi; body; _ } ->
      let l1 = live_stmts f si used live body in
      let l2 = live_stmts f si used (SSet.union live l1) body in
      let vs = SSet.union (vars_read_of f si lo) (vars_read_of f si hi) in
      SSet.union l2 vs
  | S_for_of { coll; body; _ } ->
      let l1 = live_stmts f si used live body in
      let l2 = live_stmts f si used (SSet.union live l1) body in
      SSet.union l2 (vars_read_of f si coll)
  | S_call e ->
      let vs = vars_read_of f si e in
      SSet.union live vs

(* ---------- definite assignment ---------- *)

let check_definite f si stmts =
  let locals_init =
    match si.Ck.si_body with
    | None -> []
    | Some b ->
        List.concat_map
          (fun d ->
            match d with
            | Var_decl { v_names; v_init = Some _; _ } -> List.map lower v_names
            | Const_decl { c_names; _ } -> List.map lower c_names
            | _ -> [])
          b.sp_decls
  in
  let initial =
    set_of_list
      (List.concat_map
         (fun (pn, _, m) ->
           if m = In || m = InOut then [ lower pn ] else [])
         si.Ck.si_params
       @ locals_init)
  in
  let pname_set = set_of_list (param_lowers si) in
  let lname_set = set_of_list (local_names si) in
  let reported = Hashtbl.create 8 in
  (* (mode, actual) pairs for a call expression, when the callee is
     a known subprogram; [None] modes for unresolvable calls. *)
  let call_actual_modes prefix args =
    match prefix.e_node with
    | E_name n ->
        (match Hashtbl.find_opt f.ck.Ck.ck_subs (lower n) with
         | Some hsi ->
             let pos = ref 0 in
             List.map (fun a ->
               let mode =
                 match a.arg_name with
                 | Some nm -> param_mode hsi (lower nm)
                 | None ->
                     (match List.nth_opt hsi.Ck.si_params !pos with
                      | Some (_, _, m) -> incr pos; Some m
                      | None -> None)
               in
               (mode, a.arg_expr)) args
         | None -> List.map (fun a -> (None, a.arg_expr)) args)
    | _ -> List.map (fun a -> (None, a.arg_expr)) args
  in
  let rec out_roots_of_expr e =
    let here =
      match e.e_node with
      | E_apply (prefix, args) ->
          List.filter_map (fun (mode, ae) ->
            if mode = Some Out || mode = Some InOut then
              (match ae.e_node with
               | E_name rn -> Some (lower rn)
               | E_field ({ e_node = E_name rn; _ }, _, _) -> Some (lower rn)
               | _ -> None)
            else None) (call_actual_modes prefix args)
      | _ -> []
    in
    let below =
      match e.e_node with
      | E_field (b, _, _) -> out_roots_of_expr b
      | E_attr { at_base; _ } -> out_roots_of_expr at_base
      | E_unary (_, x) -> out_roots_of_expr x
      | E_binary (_, l, r) -> out_roots_of_expr l @ out_roots_of_expr r
      | E_apply (p, args) ->
          out_roots_of_expr p @ List.concat_map (fun a -> out_roots_of_expr a.arg_expr) args
      | E_if_expr (bs, els) ->
          List.concat_map (fun (c, v) -> out_roots_of_expr c @ out_roots_of_expr v) bs
          @ out_roots_of_expr els
      | E_case_expr { ce_scrut; ce_arms } ->
          out_roots_of_expr ce_scrut
          @ List.concat_map (fun (_, v, _) -> out_roots_of_expr v) ce_arms
      | E_quant q ->
          (match q.q_range with
           | Some (lo, hi) -> out_roots_of_expr lo @ out_roots_of_expr hi
           | None -> (match q.q_coll with Some c -> out_roots_of_expr c | None -> []))
          @ out_roots_of_expr q.q_body
      | E_membership { m_expr; m_choices; _ } ->
          out_roots_of_expr m_expr
          @ List.concat_map (function
              | M_expr ce -> out_roots_of_expr ce
              | M_range (lo, hi) -> out_roots_of_expr lo @ out_roots_of_expr hi) m_choices
      | E_qualified_agg { q_args; _ } | E_aggregate q_args ->
          List.concat_map (fun a -> out_roots_of_expr a.arg_expr) q_args
      | _ -> []
    in
    here @ below
  in
  let rec use_expr assigned e =
    match e.e_node with
    | E_name n ->
        let ln = lower n in
        if (SSet.mem ln pname_set || SSet.mem ln lname_set)
           && not (SSet.mem ln assigned)
           && not (Hashtbl.mem reported ln)
        then (
          Hashtbl.add reported ln ();
          diag f "SPADA-E-FLOW-UNINIT"
            (Printf.sprintf "%s may be used before definite assignment" n) e.e_span)
    | E_field (b, _, _) -> use_expr assigned b
    | E_attr { at_base; _ } -> use_expr assigned at_base
    | E_unary (_, x) -> use_expr assigned x
    | E_binary (_, l, r) -> use_expr assigned l; use_expr assigned r
    | E_apply (prefix, args) ->
        (match prefix.e_node with E_name _ -> () | _ -> use_expr assigned prefix);
        (* Out actuals are definitions, not uses (R2 P1-10). *)
        List.iter (fun (mode, ae) ->
          if mode = Some Out then () else use_expr assigned ae)
          (call_actual_modes prefix args)
    | E_if_expr (bs, els) ->
        List.iter (fun (c, v) -> use_expr assigned c; use_expr assigned v) bs;
        use_expr assigned els
    | E_case_expr { ce_scrut; ce_arms } ->
        use_expr assigned ce_scrut;
        List.iter (fun (_, v, _) -> use_expr assigned v) ce_arms
    | E_quant q ->
        (match q.q_coll with Some c -> use_expr assigned c | None -> ());
        (match q.q_range with Some (lo, hi) -> use_expr assigned lo; use_expr assigned hi | None -> ());
        use_expr (SSet.add (lower q.q_var) assigned) q.q_body
    | E_membership { m_expr; m_choices; _ } ->
        use_expr assigned m_expr;
        List.iter
          (function
            | M_expr ce -> use_expr assigned ce
            | M_range (lo, hi) -> use_expr assigned lo; use_expr assigned hi)
          m_choices
    | E_qualified_agg { q_args; _ } | E_aggregate q_args ->
        List.iter (fun a -> use_expr assigned a.arg_expr) q_args
    | _ -> ()
  in
  let rec walk_stmts assigned stmts =
    List.fold_left walk_stmt assigned stmts
  and intersect_all sets =
    match sets with
    | [] -> SSet.empty
    | s :: rest -> List.fold_left SSet.inter s rest
  and walk_stmt assigned s =
    match s.s_node with
    | S_null | S_pragma _ -> assigned
    | S_return None -> assigned
    | S_return (Some e) -> use_expr assigned e; assigned
    | S_assign { target; value } ->
        use_expr assigned value;
        let assigned =
          List.fold_left (fun acc r -> SSet.add r acc) assigned
            (out_roots_of_expr value)
        in
        (match target.e_node with
         | E_name n -> SSet.add (lower n) assigned
         | E_field _ -> use_expr assigned (match target.e_node with E_field (b, _, _) -> b | _ -> target); assigned
         | _ -> assigned)
    | S_if { branches; else_body } ->
        List.iter (fun (c, _) -> use_expr assigned c) branches;
        let outs =
          List.map (fun (_, b) -> walk_stmts assigned b) branches
        in
        let outs, has_else =
          match else_body with
          | Some eb -> (walk_stmts assigned eb :: outs, true)
          | None -> (assigned :: outs, false)
        in
        ignore has_else;
        intersect_all outs
    | S_case { scrut; arms } ->
        use_expr assigned scrut;
        let outs = List.map (fun a -> walk_stmts assigned a.ca_body) arms in
        let has_others =
          List.exists
            (fun a -> List.exists (function C_others _ -> true | _ -> false) a.ca_choices)
            arms
        in
        intersect_all (if has_others then outs else assigned :: outs)
    | S_for_range { var; lo; hi; body; _ } ->
        use_expr assigned lo;
        use_expr assigned hi;
        let _ = walk_stmts (SSet.add (lower var) assigned) body in
        assigned
    | S_for_of { var; coll; body; _ } ->
        use_expr assigned coll;
        let _ = walk_stmts (SSet.add (lower var) assigned) body in
        assigned
    | S_call e ->
        use_expr assigned e;
        List.fold_left (fun acc r -> SSet.add r acc) assigned
          (out_roots_of_expr e)
  in
  let locals_now_from_stmts = walk_stmts initial stmts in
  ignore locals_now_from_stmts

(* ---------- anti-aliasing ---------- *)

let rec actual_path e =
  match e.e_node with
  | E_name n -> Some [ lower n ]
  | E_field (b, fname, _) ->
      (match actual_path b with Some p -> Some (p @ [ lower fname ]) | None -> None)
  | E_apply _ -> None
  | _ -> None

let rec path_is_indexed e =
  match e.e_node with E_apply _ -> true | E_field (b, _, _) -> path_is_indexed b | _ -> false

let is_prefix a b =
  let rec go a b =
    match a, b with
    | [], _ -> true
    | x :: xs, y :: ys -> x = y && go xs ys
    | _ -> false
  in
  go a b

let alias_walk f _si stmts =
  let check_expr_call e =
    match e.e_node with
    | E_apply (prefix, args) ->
        (match prefix.e_node with
         | E_name n ->
             let ln = lower n in
             (match Hashtbl.find_opt f.ck.Ck.ck_subs ln with
              | Some hsi ->
                  let pos = ref 0 in
                  let mapped =
                    List.map
                      (fun a ->
                        let mode =
                          match a.arg_name with
                          | Some nm ->
                              (match List.find_opt (fun (pn, _, _) -> lower pn = lower nm) hsi.Ck.si_params with
                               | Some (_, _, m) -> Some m
                               | None -> None)
                          | None ->
                              (match List.nth_opt hsi.Ck.si_params !pos with
                               | Some (_, _, m) -> incr pos; Some m
                               | None -> None)
                        in
                        (mode, a.arg_expr))
                      args
                  in
                  List.iter
                    (fun (mode, actual) ->
                      if (mode = Some Out || mode = Some InOut) && path_is_indexed actual then
                        diag f "SPADA-E-ALIAS-INDEX"
                          "indexed elements are refused as out/in out actuals" actual.e_span)
                    mapped;
                  List.iteri
                    (fun i (m1, a1) ->
                      List.iteri
                        (fun j (m2, a2) ->
                          if i < j && (m1 = Some Out || m1 = Some InOut || m2 = Some Out || m2 = Some InOut) then
                            (match actual_path a1, actual_path a2 with
                             | Some p1, Some p2 when is_prefix p1 p2 || is_prefix p2 p1 ->
                                 diag f "SPADA-E-ALIAS"
                                   "out/in out actual overlaps another actual (SPARK RM 6.4.2 anti-aliasing)"
                                   a2.e_span
                             | _ -> ()))
                        mapped)
                    mapped
             | None -> ())
         | _ -> ())
    | _ -> ()
  in
  let rec walk_expr e =
    check_expr_call e;
    match e.e_node with
    | E_field (b, _, _) -> walk_expr b
    | E_apply (p, args) ->
        walk_expr p;
        List.iter (fun a -> walk_expr a.arg_expr) args
    | E_unary (_, x) -> walk_expr x
    | E_binary (_, l, r) -> walk_expr l; walk_expr r
    | E_if_expr (bs, els) ->
        List.iter (fun (c, v) -> walk_expr c; walk_expr v) bs; walk_expr els
    | E_case_expr { ce_scrut; ce_arms } ->
        walk_expr ce_scrut; List.iter (fun (_, v, _) -> walk_expr v) ce_arms
    | E_quant q ->
        (match q.q_range with
         | Some (lo, hi) -> walk_expr lo; walk_expr hi
         | None -> (match q.q_coll with Some c -> walk_expr c | None -> ()));
        walk_expr q.q_body
    | E_membership { m_expr; m_choices; _ } ->
        walk_expr m_expr;
        List.iter
          (function
            | M_expr ce -> walk_expr ce
            | M_range (lo, hi) -> walk_expr lo; walk_expr hi)
          m_choices
    | E_qualified_agg { q_args; _ } | E_aggregate q_args ->
        List.iter (fun a -> walk_expr a.arg_expr) q_args
    | E_attr { at_base; _ } -> walk_expr at_base
    | _ -> ()
  in
  let rec walk = function
    | [] -> ()
    | s :: rest ->
        (match s.s_node with
         | S_assign { target; value } -> walk_expr target; walk_expr value
         | S_return (Some e) -> walk_expr e
         | S_return None -> ()
         | S_if { branches; else_body } ->
             List.iter (fun (c, b) -> walk_expr c; walk b) branches;
             (match else_body with Some b -> walk b | None -> ())
         | S_case { scrut; arms } ->
             walk_expr scrut; List.iter (fun a -> walk a.ca_body) arms
         | S_for_range { lo; hi; body; _ } -> walk_expr lo; walk_expr hi; walk body
         | S_for_of { coll; body; _ } -> walk_expr coll; walk body
         | S_call e -> walk_expr e
         | S_pragma _ -> ()
         | S_null -> ());
        walk rest
  in
  walk stmts

(* ---------- Global / Depends checks ---------- *)

let names_of_value = function
  | A_list es ->
      List.filter_map (fun e -> match e.e_node with E_name n -> Some (lower n) | _ -> None) es
  | A_expr e -> (match e.e_node with E_name n -> [ lower n ] | _ -> [])
  | _ -> []

let set_diff_str a b =
  let d = SSet.diff a b in
  if SSet.is_empty d then "" else " {" ^ String.concat ", " (SSet.elements d) ^ "}"

let check_sub f si =
  if si.Ck.si_ghost then ()
  else
    match si.Ck.si_body with
    | None -> ()
    | Some body ->
        (match body.sp_body with
         | None -> ()
         | Some stmts ->
             check_definite f si stmts;
             alias_walk f si stmts;
             let (reads_atoms, reads_params, _reads_locals) =
               reads_of_stmts f si stmts []
             in
             let influencing = result_deps_of f si [] in
             (* dead stores *)
             let used = Hashtbl.create 16 in
             let live0 =
               set_of_list
                 (List.concat_map
                    (fun (pn, _, m) -> if m = Out || m = InOut then [ lower pn ] else [])
                    si.Ck.si_params)
             in
             ignore (live_stmts f si used live0 stmts);
             let rec collect_assigns acc = function
               | [] -> acc
               | s :: rest ->
                   let acc =
                     match s.s_node with
                     | S_assign { target; value } ->
                         let root =
                           match target.e_node with
                           | E_name n -> lower n
                           | E_field ({ e_node = E_name n; _ }, _, _) -> lower n
                           | _ -> ""
                         in
                         (root, value, s.s_span) :: acc
                     | _ -> acc
                   in
                   let nested =
                     match s.s_node with
                     | S_if { branches; else_body } ->
                         List.concat_map (fun (_, b) -> b) branches
                         @ (match else_body with Some b -> b | None -> [])
                     | S_case { arms; _ } -> List.concat_map (fun a -> a.ca_body) arms
                     | S_for_range { body; _ } | S_for_of { body; _ } -> body
                     | _ -> []
                   in
                   collect_assigns acc (nested @ rest)
             in
             List.iter
               (fun (root, value, sp) ->
                 if root <> "" && List.mem root (local_names si)
                    && not (Hashtbl.mem used root)
                 then (
                   let atoms0 = ref SSet.empty and p0 = ref SSet.empty and l0 = ref SSet.empty in
                   ignore (reads_of_expr f [] value !atoms0 p0 l0 si);
                   let _, _, _ = (!atoms0, !p0, !l0) in
                   if not (SSet.is_empty !atoms0) then
                     diag f "SPADA-E-FLOW-DEPENDS"
                       (Printf.sprintf
                          "dead store to %s reads ledger state that never influences the result" root)
                       sp))
               (collect_assigns [] stmts);
             (* Global *)
             let global_aspect = Ck.aspect_expr si.Ck.si_aspects "global" in
             let depends_aspect = Ck.aspect_expr si.Ck.si_aspects "depends" in
             (match global_aspect with
              | Some (A_named cats) ->
                  let input_set = ref SSet.empty in
                  List.iter
                    (fun (cat, v, esp) ->
                      let lc = lower cat in
                      let names = names_of_value v in
                      if lc = "input" then
                        input_set := SSet.union !input_set (set_of_list names)
                      else if names <> [] then
                        diag f "SPADA-E-FLOW-GLOBAL"
                          "ledger atoms are read-only; Global Output/In_Out must be empty" esp)
                    cats;
                  let effective_reads =
                    if SSet.mem "own_script_hash" reads_atoms then
                      SSet.add "tx_inputs" reads_atoms
                    else reads_atoms
                  in
                  let effective_global =
                    if SSet.mem "own_script_hash" effective_reads
                       && not (SSet.mem "own_script_hash" !input_set)
                    then !input_set
                    else !input_set
                  in
                  if not (SSet.equal effective_global effective_reads) then
                    diag f "SPADA-E-FLOW-GLOBAL"
                      (Printf.sprintf
                         "Global Input does not match executable ledger reads: unlisted reads%s, listed but unread%s"
                         (set_diff_str effective_reads effective_global)
                         (set_diff_str effective_global effective_reads))
                      si.Ck.si_spec_span
              | Some _ ->
                  diag f "SPADA-E-FLOW-GLOBAL" "Global needs named categories" si.Ck.si_spec_span
              | None -> ());
             (* Depends *)
             (match depends_aspect with
              | Some (A_named entries) ->
                  let claimed_result = ref None in
                  let null_params = ref [] in
                  let param_entries = Hashtbl.create 8 in
                  List.iter
                    (fun (k, v, _) ->
                      let lk = lower k in
                      let names = names_of_value v in
                      if lk = "null" then null_params := names @ !null_params
                      else if lk = "result" || (String.length lk > 7 && String.sub lk (String.length lk - 7) 7 = "'result") then
                        claimed_result := Some (set_of_list names)
                      else Hashtbl.replace param_entries lk (set_of_list names))
                    entries;
                  let mentioned =
                    List.fold_left
                      (fun acc pn ->
                        if SSet.mem pn (match !claimed_result with Some s -> s | None -> SSet.empty)
                           || List.mem pn !null_params || Hashtbl.mem param_entries pn
                        then SSet.add pn acc
                        else acc)
                      SSet.empty (param_lowers si)
                  in
                  List.iter
                    (fun pn ->
                      if not (SSet.mem pn mentioned) then
                        diag f "SPADA-E-FLOW-DEPENDS"
                          (Printf.sprintf "parameter %s is not mentioned in Depends" pn)
                          si.Ck.si_spec_span)
                    (param_lowers si);
                  List.iter
                    (fun pn ->
                      if List.mem pn !null_params then (
                        if SSet.mem pn reads_params || SSet.mem pn influencing then
                          diag f "SPADA-E-FLOW-DEPENDS"
                            (Printf.sprintf "parameter %s is declared null but is read" pn)
                            si.Ck.si_spec_span))
                    (param_lowers si);
                  (* Result equality: influencing minus params with own entries *)
                  let own_entry_params =
                    Hashtbl.fold (fun k _ acc -> SSet.add k acc) param_entries SSet.empty
                  in
                  let expected_result = SSet.diff influencing own_entry_params in
                  (match !claimed_result with
                   | Some claimed ->
                       if not (SSet.equal claimed expected_result) then
                         diag f "SPADA-E-FLOW-DEPENDS"
                           (Printf.sprintf
                              "Depends result does not match influencing inputs: claimed but dead%s, influencing but unclaimed%s"
                              (set_diff_str claimed expected_result)
                              (set_diff_str expected_result claimed))
                           si.Ck.si_spec_span
                   | None ->
                       if si.Ck.si_kind = `Function && not (SSet.is_empty expected_result) then
                         diag f "SPADA-E-FLOW-DEPENDS"
                           "Depends has no Result entry for influencing inputs" si.Ck.si_spec_span);
                  (* per-param entries for out/in out *)
                  Hashtbl.iter
                    (fun pln claimed ->
                      let _, out_map = analyze_sub f si [] in
                      let expected =
                        match List.assoc_opt pln out_map with
                        | Some sset -> sset
                        | None -> SSet.empty
                      in
                      if not (SSet.equal claimed expected) then
                        diag f "SPADA-E-FLOW-DEPENDS"
                          (Printf.sprintf
                             "Depends entry for %s does not match influencing inputs: claimed but dead%s, influencing but unclaimed%s"
                             pln
                             (set_diff_str claimed expected)
                             (set_diff_str expected claimed))
                          si.Ck.si_spec_span)
                    param_entries
              | Some _ ->
                  diag f "SPADA-E-FLOW-DEPENDS" "Depends needs named entries" si.Ck.si_spec_span
              | None -> ()))

let check_flow ck =
  let f =
    { ck; diags = []; reads_memo = Hashtbl.create 16; result_memo = Hashtbl.create 16;
      analyze_memo = Hashtbl.create 16 }
  in
  Hashtbl.iter (fun _ si -> check_sub f si) ck.Ck.ck_subs;
  List.rev f.diags

let check_source ~path source =
  let ds, ck_opt = Ck.check_source ~path source in
  match ck_opt with
  | None -> ds
  | Some ck -> ds @ check_flow ck
