(** Backend facade over the shared CPS V3 runtime kernel
    ([Cabol_cps.V3_cps_rt_core], Wave 4d-1).

    Re-exports the {!V3_cps_rt_core.ops}-parameterized combinators
    ([lookup_map], [asset_qty_inner], [asset_qty], [interval_fence],
    [shifted_value], [fold_tree_walk], [fold_tree_loop]) and adds the
    [Cardano_ir_lower]-level builders: {!make_ops} instantiates the
    kernel [{ops}] with located [Cps_builder] terms, a
    [bind_prim]-identical primop binder, [Case] list dispatch in
    optimized mode (primop chain under [debug_labels]), and raw
    [lambda]/[fix] scaffolding supplied by the caller.  [Cardano_ir]
    lowering (and future [cabol_cir] callers) go through here so the
    walker shapes exist exactly once, in [V3_cps_rt_core]. *)

open Cabol_cps

(** Re-exported kernel types. *)
type ops = Cabol_cps.V3_cps_rt_core.ops

type lookup_names = Cabol_cps.V3_cps_rt_core.lookup_names

type lookup_fn = Cabol_cps.V3_cps_rt_core.lookup_fn

(** Instantiate kernel [{ops}] for the located backend builder.
    [fresh] is the caller's SSA freshener ([cir_<base>_<n>]);
    [debug_labels] selects the primop dispatch chain (with
    discriminating labels) over the optimized [Case] dispatch;
    [lam_wrap]/[fix_app] are the caller's raw lambda/[fix]
    scaffolding. *)
val make_ops :
  fresh:(string -> Cps_ast.var) ->
  span:Cps_builder.span ->
  debug_labels:bool ->
  lam_wrap:(Cps_ast.var list -> Cps_ast.term -> Cps_ast.term) ->
  fix_app:(Cps_ast.var -> Cps_ast.var list -> Cps_ast.term -> Cps_ast.term) ->
  ops

(** Backend lookup name thunks: allocated at the kernel's call
    points, reproducing the historical allocation order
    ([self], [lxs], [hd]/[tl] in dispatch, [ky], [eq], [vl], [loop]). *)
val lookup_names : fresh:(string -> Cps_ast.var) -> lookup_names

(** First-match pair-list lookup; see
    [V3_cps_rt_core.lookup_map].  [pairs] is an already-unmapped pair
    list variable; [key] is a [Data] term. *)
(* [equal] compares an entry key to the captured search key and passes a
   Boolean variable to its continuation. The default uses equalsData.
   [split_pair entry key value body] may destructure a proven builtin
   pair once. It must bind both variables only within [body]. *)
val lookup_map :
  ?equal:(Cps_ast.var -> (Cps_ast.var -> Cps_ast.term) -> Cps_ast.term) ->
  ?split_pair:(Cps_ast.var -> Cps_ast.var -> Cps_ast.var -> Cps_ast.term -> Cps_ast.term) ->
  ops ->
  names:lookup_names ->
  found_var:(unit -> Cps_ast.var) ->
  pairs:Cps_ast.var ->
  key:Cps_ast.term ->
  (Cps_ast.var -> Cps_ast.term) ->
  (unit -> Cps_ast.term) ->
  Cps_ast.term

(** Inner Value quantity lookup over an already-unmapped inner pair
    list; see [V3_cps_rt_core.asset_qty_inner]. *)
val asset_qty_inner :
  ops ->
  lookup:lookup_fn ->
  pairs:Cps_ast.var ->
  name:Cps_ast.term ->
  found_var:(unit -> Cps_ast.var) ->
  amount:(unit -> Cps_ast.var) ->
  yield:(Cps_ast.var -> Cps_ast.term) ->
  yield_zero:Cps_ast.term ->
  Cps_ast.term

(** Two-level Value quantity lookup; see
    [V3_cps_rt_core.asset_qty]. *)
val asset_qty :
  ops ->
  lookup:lookup_fn ->
  outer_pairs:Cps_ast.var ->
  policy:Cps_ast.term ->
  name:Cps_ast.term ->
  bind_inner:(Cps_ast.var -> (Cps_ast.var -> Cps_ast.term) -> Cps_ast.term) ->
  inner_lookup:(Cps_ast.var -> Cps_ast.term) ->
  outer_found:(unit -> Cps_ast.var) ->
  yield_zero:Cps_ast.term ->
  Cps_ast.term

(** Validity fence adjustment; see [V3_cps_rt_core.interval_fence]. *)
val interval_fence :
  ops ->
  shift:Cps_ast.primop ->
  value:Cps_ast.var ->
  is_closed:Cps_ast.term ->
  shifted:(unit -> Cps_ast.var) ->
  on_value:(Cps_ast.var -> Cps_ast.term) ->
  Cps_ast.term

(** Open-bound shift; see [V3_cps_rt_core.shifted_value]. *)
val shifted_value :
  ops ->
  shift:Cps_ast.primop ->
  value:Cps_ast.var ->
  shifted:(unit -> Cps_ast.var) ->
  next:(Cps_ast.var -> Cps_ast.term) ->
  Cps_ast.term

(** Fold dispatch walk; see [V3_cps_rt_core.fold_tree_walk]. *)
val fold_tree_walk :
  ops ->
  lst:Cps_ast.var ->
  empty:(unit -> Cps_ast.term) ->
  step:(Cps_ast.var -> Cps_ast.var -> (Cps_ast.term -> Cps_ast.term) -> Cps_ast.term) ->
  Cps_ast.term

(** [fix] fold loop binder; see [V3_cps_rt_core.fold_tree_loop]. *)
val fold_tree_loop :
  ops ->
  self:Cps_ast.var ->
  params:Cps_ast.var list ->
  walk:Cps_ast.term ->
  fn:Cps_ast.var ->
  rest:(Cps_ast.var -> Cps_ast.term) ->
  Cps_ast.term
