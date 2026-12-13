(** Backend facade over [V3_cps_rt_core] — see [v3_cps_rt.mli]. *)

module C = Cabol_cps.Cps_ast
module B = Cps_builder
module Core = Cabol_cps.V3_cps_rt_core

type ops = Core.ops
type lookup_names = Core.lookup_names
type lookup_fn = Core.lookup_fn

let make_ops ~fresh ~span ~debug_labels ~lam_wrap ~fix_app =
  let prim_bind op args x next =
    let k = fresh "k" in
    B.letcont span k [ x ] (next x) (B.prim span op args k)
  in
  {
    Core.prim_bind;
    if_ = B.if_ span;
    var = B.var span;
    var_raw = (fun v -> C.TVar v);
    app = (fun f args -> C.TApp (f, args));
    int_term = B.int span;
    dispatch =
      (fun ~lst ~empty ~step ->
        if not debug_labels then
          let hd = fresh "hd" in
          let tl = fresh "tl" in
          B.case_ span (B.var span lst)
            [ lam_wrap [ hd; tl ] (step hd tl (fun t -> t)); empty () ]
        else
          prim_bind C.PNullList [ B.var span lst ] (fresh "isnil")
            (fun isnil ->
              B.if_ span (B.var span isnil) (empty ())
                (prim_bind C.PHeadList [ B.var span lst ] (fresh "hd")
                   (fun hd ->
                     prim_bind C.PTailList [ B.var span lst ] (fresh "tl")
                       (fun tl -> step hd tl (fun t -> t))))));
    fix_let =
      (fun ~self ~params ~body ~fn ~rest ->
        B.let_ span fn (fix_app self params body) (rest fn));
  }

let lookup_names ~fresh =
  {
    Core.fn = (fun () -> fresh "loop");
    selfv = (fun () -> fresh "self");
    lst = (fun () -> fresh "lxs");
    head_key = (fun () -> fresh "ky");
    matched = (fun () -> fresh "eq");
  }

let lookup_map ?equal ?split_pair ops ~names ~found_var ~pairs ~key on_found on_absent =
  Core.lookup_map ?equal ?split_pair ops names ~found_var ~pairs:pairs ~key:key on_found
    on_absent

let asset_qty_inner ops ~lookup ~pairs ~name ~found_var ~amount ~yield
    ~yield_zero =
  Core.asset_qty_inner ops ~lookup ~pairs ~name ~found_var ~amount ~yield
    ~yield_zero

let asset_qty ops ~lookup ~outer_pairs ~policy ~name ~bind_inner
    ~inner_lookup ~outer_found ~yield_zero =
  Core.asset_qty ops ~lookup ~outer_pairs ~policy ~name ~bind_inner
    ~inner_lookup ~outer_found ~yield_zero

let interval_fence ops ~shift ~value ~is_closed ~shifted ~on_value =
  Core.interval_fence ops ~shift ~value ~is_closed ~shifted ~on_value

let shifted_value ops ~shift ~value ~shifted ~next =
  Core.shifted_value ops ~shift ~value ~shifted ~next

let fold_tree_walk ops ~lst ~empty ~step =
  Core.fold_tree_walk ops ~lst ~empty ~step

let fold_tree_loop ops ~self ~params ~walk ~fn ~rest =
  Core.fold_tree_loop ops ~self ~params ~walk ~fn ~rest
