(** Shared CPS V3 runtime combinator kernel — see [v3_cps_rt_core.mli]. *)

open Cps_ast

(* Types are defined here and re-declared in the .mli (the .ml cannot
   refer to .mli-only types). *)
type ops = {
  prim_bind : primop -> term list -> var -> (var -> term) -> term;
  if_ : term -> term -> term -> term;
  var : var -> term;
  var_raw : var -> term;
  app : term -> term list -> term;
  int_term : int -> term;
  dispatch :
    lst:var ->
    empty:(unit -> term) ->
    step:(var -> var -> (term -> term) -> term) -> term;
  fix_let :
    self:var ->
    params:var list ->
    body:term ->
    fn:var ->
    rest:(var -> term) -> term;
}

type lookup_names = {
  fn : unit -> var;
  selfv : unit -> var;
  lst : unit -> var;
  head_key : unit -> var;
  matched : unit -> var;
}

type lookup_fn =
  var -> term -> (unit -> var) -> (var -> term) -> (unit -> term) -> term

let lookup_map ?equal ?split_pair ops (names : lookup_names) ~found_var ~pairs:pairs_var
    ~key:key_term on_found on_absent =
  let equal = match equal with
    | Some f -> f
    | None -> fun hk k ->
        ops.prim_bind PEqualsData [ops.var hk; key_term] (names.matched ()) k
  in
  let selfv = names.selfv () in
  let lstv = names.lst () in
  let walk =
    ops.dispatch ~lst:lstv ~empty:on_absent
      ~step:(fun hd tl recurse ->
        let key = names.head_key () in
        let test hk hit =
          equal hk (fun eq ->
            ops.if_ (ops.var eq) (hit ())
              (recurse (ops.app (ops.var_raw selfv) [ops.var tl])))
        in
        match split_pair with
        | Some split ->
            let v = found_var () in
            split hd key v (test key (fun () -> on_found v))
        | None ->
            ops.prim_bind PFstPair [ops.var hd] key (fun hk ->
              test hk (fun () -> ops.prim_bind PSndPair [ops.var hd]
                (found_var ()) on_found)))
  in
  let fnv = names.fn () in
  ops.fix_let ~self:selfv ~params:[ lstv ] ~body:walk ~fn:fnv
    ~rest:(fun f -> ops.app (ops.var_raw f) [ ops.var pairs_var ])

let asset_qty_inner ops ~lookup ~pairs ~name ~found_var ~amount ~yield
    ~yield_zero =
  lookup pairs name found_var
    (fun qty_data ->
      ops.prim_bind PUnIData [ ops.var qty_data ] (amount ()) (fun amt ->
        yield amt))
    (fun () -> yield_zero)

let asset_qty (_ops : ops) ~lookup ~outer_pairs ~policy ~name:_name ~bind_inner
    ~inner_lookup ~outer_found ~yield_zero =
  lookup outer_pairs policy outer_found
    (fun inner_data -> bind_inner inner_data inner_lookup)
    (fun () -> yield_zero)

let shifted_value ops ~shift ~value ~shifted ~next =
  ops.prim_bind shift [ ops.var value; ops.int_term 1 ] (shifted ()) next

let interval_fence ops ~shift ~value ~is_closed ~shifted ~on_value =
  ops.if_ is_closed (on_value value)
    (shifted_value ops ~shift ~value ~shifted ~next:(fun sv -> on_value sv))

let fold_tree_walk ops ~lst ~empty ~step = ops.dispatch ~lst ~empty ~step

let fold_tree_loop ops ~self ~params ~walk ~fn ~rest =
  ops.fix_let ~self ~params ~body:walk ~fn ~rest
