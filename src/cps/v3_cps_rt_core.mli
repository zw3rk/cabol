(** Shared CPS V3 runtime combinator kernel (Wave 4d-1).

    Single canonical implementation of the runtime walkers both the
    legacy CABOL transformer ([Transform_v3_helpers], in this library)
    and the [Cardano_ir] backend lowering ([Cardano_ir_lower], in
    [cabol.backend]) need:

    - {!lookup_map}: first-match lookup in a Plutus [Map] pair list;
    - {!asset_qty_inner} / {!asset_qty}: two-level
      [Map<CurrencySymbol, Map<TokenName, Integer>>] quantity lookup
      (missing key = 0);
    - {!interval_fence} / {!shifted_value}: validity-interval bound
      closure adjustment (closed keeps the value, open shifts by 1);
    - {!fold_tree_walk} / {!fold_tree_loop}: a [fix]-bound list/tree
      fold loop skeleton.

    The kernel lives in [cabol.cps] because [cabol.backend] depends on
    [cabol.cps], not vice versa: the backend facade
    ([V3_cps_rt] in [cabol.backend]) re-exports this kernel with
    located-terminology builders, while the legacy transformer builds
    raw (unlocated) terms.  Everything caller-specific is supplied
    through the {!ops} record and explicit name thunks:

    - term construction ([prim_bind], [if_], [var], [app],
      [int_term], [dispatch], [fix_let]) — raw vs span-located,
      primop-continuation vs [Case] list dispatch;
    - fresh-name allocation [{fn,self,lst} etc.] as thunks, so each
      caller allocates in its historical order (legacy pre-allocates
      its whole bundle before building the walker; the backend
      allocates at the historical points).  Allocation order is
      observable: CPS names reach the pretty-printed UPLC goldens.

    Given the same {!ops} and names, every caller produces the same
    [Cps_ast] tree; given its own, each reproduces exactly the tree it
    produced before this extraction. *)

open Cps_ast

(** Term-construction policy supplied by the caller. *)
type ops = {
  prim_bind : primop -> term list -> var -> (var -> term) -> term;
      (** [prim_bind op args result body]:
          letcont-bind [op args] to [result], then [body result]. *)
  if_ : term -> term -> term -> term;
  var : var -> term;
      (** Ordinary variable term (located for the backend builder). *)
  var_raw : var -> term;
      (** Bare [TVar] (used for the [fix] self/function head, which
          both historical builders emitted unlocated). *)
  app : term -> term list -> term;
  int_term : int -> term;
  dispatch :
    lst:var ->
    empty:(unit -> term) ->
    step:(var -> var -> (term -> term) -> term) -> term;
      (** List dispatch: [empty ()] on the empty list, otherwise
          [step head tail recurse] where [recurse t] wraps the
          recursive-call term [t] with whatever tail binding the
          builder's dispatch style needs ([Case] lam params need
          none; primop dispatch binds [tailList] there). *)
  fix_let :
    self:var ->
    params:var list ->
    body:term ->
    fn:var ->
    rest:(var -> term) -> term;
      (** [TLet fn (fix (lambda self. lambda params. body)) (rest fn)]. *)
}

(** Fresh-name thunks for {!lookup_map}, called at the historical
    allocation points of the backend builder; the legacy builder
    returns its pre-allocated bundle, making call points irrelevant. *)
type lookup_names = {
  fn : unit -> var;
  selfv : unit -> var;
  lst : unit -> var;
  head_key : unit -> var;
  matched : unit -> var;
}

(** A pair-list lookup function over already-unmapped pairs:
    [lookup pairs key found_var on_found on_absent]. *)
type lookup_fn =
  var -> term -> (unit -> var) -> (var -> term) -> (unit -> term) -> term

(* [equal] compares an entry key to the captured search key and passes a
   Boolean variable to its continuation. The default uses equalsData.
   [split_pair entry key value body] may destructure a proven builtin
   pair once. It must bind both variables only within [body]. *)
val lookup_map :
  ?equal:(var -> (var -> term) -> term) ->
  ?split_pair:(var -> var -> var -> term -> term) ->
  ops ->
  lookup_names ->
  found_var:(unit -> var) ->
  pairs:var ->
  key:term ->
  (var -> term) ->
  (unit -> term) ->
  term
(** Single-pass first-match association lookup over a [Map] pair list:
    walk entries, compare [fstPair] with [key] via [equalsData], on a
    hit bind [sndPair] to [found_var ()] and run [on_found], on a miss
    recurse on the tail, on the empty list run [on_absent].  The walk
    is one [fix] loop let-bound and applied to [pairs]. *)

val asset_qty_inner :
  ops ->
  lookup:lookup_fn ->
  pairs:var ->
  name:term ->
  found_var:(unit -> var) ->
  amount:(unit -> var) ->
  yield:(var -> term) ->
  yield_zero:term ->
  term
(** Inner level of a Value quantity lookup: find [name] in an
    already-unmapped inner pair list, [unIData] the quantity and
    [yield] it; [yield_zero] on a miss. *)

val asset_qty :
  ops ->
  lookup:lookup_fn ->
  outer_pairs:var ->
  policy:term ->
  name:term ->
  bind_inner:(var -> (var -> term) -> term) ->
  inner_lookup:(var -> term) ->
  outer_found:(unit -> var) ->
  yield_zero:term ->
  term
(** Two-level Value quantity lookup over an already-unmapped outer
    pair list.  [bind_inner inner_data k] binds the inner pair list
    obtained from the matched outer value [inner_data] and calls
    [k pairs_var]; [inner_lookup pairs_var] is the inner term (see
    {!asset_qty_inner}).  Callers that historically built the inner
    walker before the outer one pre-build it and pass a constant
    [inner_lookup]; callers that bind the inner list inside the outer
    hit branch build it lazily.  [yield_zero] on either miss. *)

val shifted_value :
  ops ->
  shift:primop ->
  value:var ->
  shifted:(unit -> var) ->
  next:(var -> term) ->
  term
(** [prim_bind shift [value; 1] (shifted ()) next]: the open-bound
    adjustment ([PAdd] for a lower bound, [PSub] for an upper bound). *)

val interval_fence :
  ops ->
  shift:primop ->
  value:var ->
  is_closed:term ->
  shifted:(unit -> var) ->
  on_value:(var -> term) ->
  term
(** Validity fence adjustment: [if is_closed then on_value value else
    shifted_value (on_value shifted)] — a closed bound keeps its
    value, an open bound shifts by one toward the interval interior. *)

val fold_tree_walk :
  ops ->
  lst:var ->
  empty:(unit -> term) ->
  step:(var -> var -> (term -> term) -> term) ->
  term
(** The dispatch walk of a fold loop (see {!ops.dispatch}); the
    [fix] binder is supplied by {!fold_tree_loop}. *)

val fold_tree_loop :
  ops ->
  self:var ->
  params:var list ->
  walk:term ->
  fn:var ->
  rest:(var -> term) ->
  term
(** [fix_let] specialised to a fold/tree loop: let-bind
    [fix (lambda self. lambda params. walk)] as [fn], then [rest fn]. *)
