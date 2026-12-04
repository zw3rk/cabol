(** PASC-4 host bounded collections (fixture / reference model).

    Length-capped integer lists using [Cabol_kernel.Bounds] static bounds.
    Host map/filter/fold only — no CPS list decode yet. Threshold-treasury
    helpers produce residual-friendly scalars ([n_signers], sums). *)

module B = Cabol_kernel.Bounds

type t = {
  bound : B.static_bound;
  items : int list;
}

let make ~(name : string) ~(max_len : int) (items : int list) :
    (t, string) result =
  let bound = B.declare ~name ~max_len in
  match B.check_len bound (List.length items) with
  | Error r -> Error (Cabol_kernel.Rejection.to_string r)
  | Ok () -> Ok { bound; items }

let length (c : t) : int = List.length c.items
let items (c : t) : int list = c.items
let max_len (c : t) : int = c.bound.max_len
let bound_name (c : t) : string = c.bound.name

let map (f : int -> int) (c : t) : (t, string) result =
  make ~name:c.bound.name ~max_len:c.bound.max_len (List.map f c.items)

let filter (pred : int -> bool) (c : t) : (t, string) result =
  make ~name:c.bound.name ~max_len:c.bound.max_len (List.filter pred c.items)

let fold (f : int -> int -> int) (init : int) (c : t) : int =
  List.fold_left f init c.items

let sum (c : t) : int = fold ( + ) 0 c

(** Count of items with [x >= threshold] (multi-sig / treasury votes). *)
let count_geq ~(threshold : int) (c : t) : int =
  List.fold_left
    (fun acc x -> if x >= threshold then acc + 1 else acc)
    0 c.items

(** Treasury-style host decision: enough signers above min weight. *)
let threshold_met ~(min_weight : int) ~(need : int) (c : t) : bool =
  count_geq ~threshold:min_weight c >= need

(** Residual program: bind [n_signers = length] then require
    [need <= n_signers] (C02-shaped, no list in CPS). *)
let to_threshold_program ?(name = "PasCard-threshold-treasury")
    ~(need : int) (c : t) : Ast.program =
  let present = length c in
  {
    name;
    params = [ "ctx" ];
    body =
      Ast.Let
        ( "n_signers",
          Ast.Int present,
          Ast.Seq
            ( Ast.Require
                ( Ast.Le (Ast.Int need, Ast.Var "n_signers"),
                  "threshold-treasury: not enough signers" ),
              Ast.Accept ) );
    purpose = Some Cabol_kernel.Script_context.Spending;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

(** Bound for residual bulk-sum lists (unbounded UPLC fold still open). *)
let max_sum_residual_n = 8

(** Honest residual status for list-walk folds (PASC-4 W5).

    BE-009 reduces [nullList]/[headList]/[tailList]/[mkCons] on
    [Constant (List …)] UPLC (see [test/backend] S3). PasCard lower still
    cannot emit those because:

    1. CPS [value] has no list constant constructor ([VInt]/[VBool]/… only).
    2. Building [List Data] via [PMkNilData]/[PIData]/[PMkCons] requires
       BE-009 support for [mkNilData]/[iData]/[unIData] (not residual).
    3. Substrate codegen would need a list-constant emit path for FE lower.

    Unblock: CPS list constant **or** FE lower that builds fixed lists via
    BE-009 [mkNilData]/[iData]/[unIData] primops. Until then
    [to_sum_threshold_program] is the best residual bulk reduction
    (fixed-N [PAdd] unroll). *)
let list_fold_unblock_note =
  "PASC-4: residual HeadList/NullList/MkCons fold blocked — FE lower has no \
   CPS list constant yet (BE-009 reduces mkNilData/iData/unIData, but the \
   surface does not lower [PERFORM VARYING] to build a fixed list). Ship \
   fixed-N PAdd unroll via Bound_coll.to_sum_threshold_program (and the \
   list-walk residual to_list_walk_sum_cps which BE-009 now reduces)."

(** W13 / PASC-4: cost-formula note for the residual list-walk fold
    ([to_list_walk_sum_cps]) and the fixed-N [PAdd] sum
    ([to_sum_threshold_program]).

    The residual bulk reductions are unrolled to a fixed length
    [N ≤ max_sum_residual_n]: [to_sum_threshold_program] lowers to a chain of
    N−1 residual [PAdd]s, and [to_list_walk_sum_cps] walks an N-element list
    with N [HeadList]/[TailList]/[UnIData]/[PAdd] steps after building it with
    N [IData]/[MkCons] steps. The on-chain cost therefore scales **linearly**
    in N (one primop step per list element) — these are bounded, not recursive,
    so there is no iteration-count surprise: the budget is fixed at compile
    time by the declared [max_len].

    Era / costing honesty: when [pluc] is on PATH, [Pascard.pluc_costs] can
    measure the applied validator's cpu/mem exunits for a given N
    (wired into [cost_report_json] as [{cpu; mem; unit:"pluc-exunits"}]).
    Those numbers are [pluc]'s costing model, **not** a wired Cardano ledger
    era budget — the residual is labelled [uncosted-ledger-era] until a real
    era cost model is wired through. The linear-in-N scaling holds regardless
    of the costing backend: doubling N roughly doubles the residual step
    count. *)
let list_walk_cost_formula_note =
  "PASC-4: residual bulk reductions (to_sum_threshold_program / \
   to_list_walk_sum_cps) are fixed-N unrolls — cost scales linearly in N \
   (one primop step per list element, N <= max_sum_residual_n). pluc \
   measures cpu/mem exunits when on PATH; uncosted-ledger-era until a real \
   Cardano era cost model is wired."

(** W14 / PASC-4: full bar statement for dossier bounded collections.

    The full bar for dossier bounded collections is the **fixed-N unroll**
    ([to_sum_threshold_program] / [to_list_walk_sum_cps]): the collection
    length is bound at compile time by the declared [max_len], so the
    residual is a fixed sequence of primops (cost linear in N, no iteration-
    count surprise). BE-009 reduces [PNullList] (proven by
    [Pascard.residual_nulllist_termination_cps]), so a residual can branch
    on list-emptiness on-chain; but a **recursive/nullList-driven unbounded
    fold** — where the loop runs until [PNullList] true and the iteration
    count depends on the runtime list length — is **out of bar**: UPLC has no
    recursion, the FE does not lower surface [PERFORM VARYING] to a fixed-N
    residual loop, and the dossier contracts only need bounded collections.
    This note is the explicit bar; the fixed-N unroll is the shipped
    implementation that satisfies it. *)
let bounded_collections_full_bar_note =
  "PASC-4 full bar for dossier bounded collections: fixed-N unroll \
   (to_sum_threshold_program / to_list_walk_sum_cps) is the full bar — \
   collection length is compile-time bound by max_len, residual is a fixed \
   primop sequence, cost linear in N, no iteration-count surprise. BE-009 \
   reduces PNullList (see residual_nulllist_termination_cps), so a residual \
   branches on list-emptiness on-chain; but a recursive/nullList-driven \
   UNBOUNDED fold (loop until PNullList true, runtime-dependent iteration \
   count) is OUT OF BAR: UPLC has no recursion, the FE does not lower \
   surface PERFORM VARYING to a fixed-N residual loop, and dossier \
   contracts need only bounded collections. Fixed-N unroll is the shipped \
   implementation that satisfies the bar."

(** Fixed-length residual sum + threshold (PASC-4 on-chain-style fold).

    Host supplies a bounded int list (N ≤ [max_sum_residual_n]). The body
    is a chain of [Let]s that lower to residual [PAdd] (identity-cont),
    then [Require (Le threshold sum)] → residual [PLte] under [TIf].

    Stronger than [to_threshold_program]: that helper injects a host-folded
    scalar only; this keeps the multi-step integer reduction in CPS/UPLC.
    Empty list sums to 0 (no [PAdd]); singleton skips [PAdd] and residual-
    compares. Accepts iff [threshold ≤ sum items].

    Residual shape (intentional): unrolled [PAdd] chain, **not**
    [PHeadList]/[PNullList]/[PMkCons] list walk — see
    [list_fold_unblock_note]. *)
let to_sum_threshold_program ?(name = "PasCard-sum-threshold")
    ?(reject_message = "sum-threshold: below threshold") ~(threshold : int)
    (c : t) : Ast.program =
  let items = c.items in
  let n = List.length items in
  if n > max_sum_residual_n then
    invalid_arg
      (Printf.sprintf
         "Bound_coll.to_sum_threshold_program: N=%d exceeds bound %d" n
         max_sum_residual_n);
  (* Left-associated residual sum: s0 = a0; s_{i+1} = s_i + a_{i+1}.
     Intermediate Vars force residual [PAdd] (Int+Int would host-fold). *)
  let rec add_chain (prev : string) (rest : int list) (i : int) : Ast.stmt =
    match rest with
    | [] ->
        Ast.Seq
          ( Ast.Require
              ( Ast.Le (Ast.Int threshold, Ast.Var prev),
                reject_message ),
            Ast.Accept )
    | x :: xs ->
        let next = Printf.sprintf "s%d" i in
        Ast.Let
          ( next,
            Ast.Add (Ast.Var prev, Ast.Int x),
            add_chain next xs (i + 1) )
  in
  let body =
    match items with
    | [] ->
        Ast.Let
          ( "sum",
            Ast.Int 0,
            Ast.Seq
              ( Ast.Require
                  ( Ast.Le (Ast.Int threshold, Ast.Var "sum"),
                    reject_message ),
                Ast.Accept ) )
    | a0 :: rest ->
        Ast.Let ("s0", Ast.Int a0, add_chain "s0" rest 1)
  in
  {
    name;
    params = [ "ctx" ];
    body;
    purpose = Some Cabol_kernel.Script_context.Spending;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

(** PASC-4: residual list walk via [PMkNilData]/[PIData]/[PMkCons]/
    [PNullList]/[PHeadList]/[PTailList]/[PUnIData]/[PAdd]/[PLte].

    Builds a fixed [List Data] of [IData] integers in CPS (no host-fold sum),
    then folds with head/tail/nullList. Requires BE-009 residual for those
    builtins (S3). N ≤ [max_sum_residual_n]. *)
let to_list_walk_sum_cps ?(name = "PasCard-list-walk-sum")
    ?(reject_message = "list-walk: below threshold") ~(threshold : int)
    (c : t) : Cabol_cps.Cps_ast.program =
  let open Cabol_backend in
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  let items = c.items in
  let n = List.length items in
  if n > max_sum_residual_n then
    invalid_arg
      (Printf.sprintf
         "Bound_coll.to_list_walk_sum_cps: N=%d exceeds bound %d" n
         max_sum_residual_n);
  (* Unrolled build+walk (no recursive letcont — codegen forbids free rec k).
     Build list with mkNilData/iData/mkCons; walk with headList/tailList/unIData. *)
  let thr_check (acc_var : string) : Cps_ast.term =
    let k_lte = "k_lte" in
    Cps_builder.letcont sp k_lte [ "ok" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "ok")
         (Cps_builder.halt sp (Cps_builder.unit sp))
         (Cps_builder.error sp reject_message))
      (Cps_builder.prim sp Cps_ast.PLte
         [ Cps_builder.int sp threshold; Cps_builder.var sp acc_var ]
         k_lte)
  in
  (* After list [lst] is built, unroll N head/tail/unI/add steps. *)
  let rec walk (lst_var : string) (acc_var : string) (remain : int) :
      Cps_ast.term =
    if remain = 0 then thr_check acc_var
    else
      let k_head = Printf.sprintf "k_h_%d" remain in
      let k_tail = Printf.sprintf "k_t_%d" remain in
      let k_uni = Printf.sprintf "k_u_%d" remain in
      let k_add = Printf.sprintf "k_a_%d" remain in
      let hd = Printf.sprintf "hd_%d" remain in
      let tl = Printf.sprintf "tl_%d" remain in
      let i = Printf.sprintf "i_%d" remain in
      let acc2 = Printf.sprintf "acc_%d" remain in
      Cps_builder.letcont sp k_head [ hd ]
        (Cps_builder.letcont sp k_tail [ tl ]
           (Cps_builder.letcont sp k_uni [ i ]
              (Cps_builder.letcont sp k_add [ acc2 ]
                 (walk tl acc2 (remain - 1))
                 (Cps_builder.prim sp Cps_ast.PAdd
                    [ Cps_builder.var sp acc_var; Cps_builder.var sp i ]
                    k_add))
              (Cps_builder.prim sp Cps_ast.PUnIData
                 [ Cps_builder.var sp hd ] k_uni))
           (Cps_builder.prim sp Cps_ast.PTailList
              [ Cps_builder.var sp lst_var ] k_tail))
        (Cps_builder.prim sp Cps_ast.PHeadList
           [ Cps_builder.var sp lst_var ] k_head)
  in
  let rec build_list (xs : int list) (i : int) (k_done : string -> Cps_ast.term)
      : Cps_ast.term =
    match xs with
    | [] ->
        let k_nil = Printf.sprintf "k_nil_%d" i in
        Cps_builder.letcont sp k_nil [ "nil" ] (k_done "nil")
          (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k_nil)
    | x :: rest ->
        let k_idata = Printf.sprintf "k_idata_%d" i in
        let k_cons = Printf.sprintf "k_cons_%d" i in
        let d = Printf.sprintf "d%d" i in
        build_list rest (i + 1) (fun tail_var ->
            Cps_builder.letcont sp k_idata [ d ]
              (Cps_builder.letcont sp k_cons [ "l" ] (k_done "l")
                 (Cps_builder.prim sp Cps_ast.PMkCons
                    [ Cps_builder.var sp d; Cps_builder.var sp tail_var ]
                    k_cons))
              (Cps_builder.prim sp Cps_ast.PIData [ Cps_builder.int sp x ]
                 k_idata))
  in
  let body =
    match items with
    | [] ->
        Cps_builder.let_ sp "acc0" (Cps_builder.int sp 0) (thr_check "acc0")
    | _ ->
        build_list items 0 (fun list_var ->
            Cps_builder.let_ sp "acc0" (Cps_builder.int sp 0)
              (walk list_var "acc0" n))
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let compile_list_walk_sum_with ?requested_optimization ?config ?(name = "PasCard-list-walk-sum")
    ~threshold (c : t) : Cabol_backend.Compile.compile_outcome =
  let config =
    Option.value config
      ~default:
        (let c = Cabol_backend.Backend_config.default () in
         {
           c with
           language_id = "pascard";
           language_version = "0.1.0-rc1";
           (* DEF-012: hand residual has no source_map_locs — no empty skeleton. *)
           emit_source_map = false;
         })
  in
  let program = to_list_walk_sum_cps ~name ~threshold c in
  let input : Cabol_backend.Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = Cabol_backend.Backend_input.No_fields;
      language_id = "pascard";
      language_version = "0.1.0-rc1";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None;
    }
  in
  Cabol_backend.Compile.compile_from_cps ?requested_optimization config input

(** PASC-4 recursive rung — Tier-12 X6 / P1: Z-combinator list fold (NOT N≤8).

    Unlike [to_list_walk_sum_cps] / [to_sum_threshold_program], this residual
    does {e not} unroll the fold to a fixed N: the walk is a recursive
    Z-combinator loop ([VBuiltin "fix"] + [PNullList]/[PHeadList]/[PTailList]/
    [PUnIData]/[PAdd]) that runs until the list is empty. The compiled UPLC is
    therefore O(1) in list length (the loop body is a fixed block); only the
    CEK step count scales O(N). This is the residual shape substrate X6 ships
    ([Cabol_backend.Residual_list_rec]), here adapted into PasCard so the
    compiled residual is stamped [language_id = "pascard"].

    The list is still built as a fixed constructor chain (O(N) compile size for
    the {e constant} argument list — it is closed into the program); the {e fold}
    is the unbounded recursive walk. Accepts iff [threshold ≤ sum items]. No
    [max_sum_residual_n] guard: that bound is for the unrolled rungs only.

    This is the residual path; the FE still does not lower surface [PERFORM
    VARYING] to it (see {!bounded_collections_full_bar_note}). It is the
    recursive fold residual for X6 — a documented cap, not full surface
    recursion. *)
let compile_list_walk_sum ?config ?name ~threshold __p1 =
  compile_list_walk_sum_with ?config ?name ~threshold __p1

let to_recursive_sum_cps ?(name = "PasCard-recursive-sum")
    ?(reject_message = "recursive-sum: below threshold") ~(threshold : int)
    (c : t) : Cabol_cps.Cps_ast.program =
  let open Cabol_backend in
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  let items = c.items in
  (* Build the constant list argument as a fixed constructor chain
     ([PMkNilData]/[PIData]/[PMkCons]). O(N) compile size for the list
     constant; the fold below is O(1) UPLC. *)
  let rec build_list (k : string) (i : int) (xs : int list) : Cps_ast.term =
    match xs with
    | [] ->
        Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k
    | n :: rest ->
        let k_tail = Printf.sprintf "k_tl_%d" i in
        let k_idata = Printf.sprintf "k_hd_%d" i in
        let k_cons = Printf.sprintf "k_cs_%d" i in
        Cps_builder.letcont sp k_tail [ "tail" ]
          (Cps_builder.letcont sp k_idata [ "hd_data" ]
             (Cps_builder.letcont sp k_cons [ "cell" ]
                (Cps_builder.cont_app sp k [ Cps_builder.var sp "cell" ])
                (Cps_builder.prim sp Cps_ast.PMkCons
                   [ Cps_builder.var sp "hd_data"; Cps_builder.var sp "tail" ]
                   k_cons))
             (Cps_builder.prim sp Cps_ast.PIData
                [ Cps_builder.int sp n ] k_idata))
          (build_list k_tail (i + 1) rest)
  in
  (* Recursive walk body: (self, xs, acc) →
     if nullList xs then (threshold ≤ acc ? halt unit : error)
     else self (tail xs) (acc + unIData (head xs)).
     The self-application is the recursive Z-combinator step. *)
  let walk_body : Cps_ast.term =
    Cps_builder.letcont sp "k_null" [ "is_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "is_nil")
         (* nil: accept iff threshold ≤ acc *)
         (Cps_builder.letcont sp "k_ge" [ "ok" ]
            (Cps_builder.if_ sp (Cps_builder.var sp "ok")
               (Cps_builder.halt sp (Cps_builder.unit sp))
               (Cps_builder.error sp reject_message))
            (Cps_builder.prim sp Cps_ast.PLte
               [ Cps_builder.int sp threshold; Cps_builder.var sp "acc" ]
               "k_ge"))
         (* cons: acc' = acc + unIData (head xs); self tail acc' *)
         (Cps_builder.letcont sp "k_hd" [ "hd" ]
            (Cps_builder.letcont sp "k_uni" [ "n" ]
               (Cps_builder.letcont sp "k_tl" [ "tl" ]
                  (Cps_builder.letcont sp "k_add" [ "acc2" ]
                     (Cps_ast.TApp
                        ( Cps_ast.TVar "self",
                          [
                            Cps_builder.var sp "tl";
                            Cps_builder.var sp "acc2";
                          ] ))
                     (Cps_builder.prim sp Cps_ast.PAdd
                        [
                          Cps_builder.var sp "acc";
                          Cps_builder.var sp "n";
                        ]
                        "k_add"))
                  (Cps_builder.prim sp Cps_ast.PTailList
                     [ Cps_builder.var sp "xs" ] "k_tl"))
               (Cps_builder.prim sp Cps_ast.PUnIData
                  [ Cps_builder.var sp "hd" ] "k_uni"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "xs" ] "k_hd")))
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "xs" ] "k_null")
  in
  (* fix (λself. λxs. λacc. walk_body) lst 0 *)
  let fix_term : Cps_ast.term =
    Cps_ast.TApp
      ( Cps_ast.TValue (Cps_ast.VBuiltin "fix"),
        [
          Cps_ast.TApp
            ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
              [
                Cps_ast.TVar "self";
                Cps_ast.TApp
                  ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                    [
                      Cps_ast.TVar "xs";
                      Cps_ast.TApp
                        ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                          [ Cps_ast.TVar "acc"; walk_body ] );
                    ] );
              ] );
        ] )
  in
  let body =
    Cps_builder.letcont sp "k_list" [ "lst" ]
      (Cps_ast.TLet
         ( "loop",
           fix_term,
           Cps_ast.TApp
             ( Cps_ast.TVar "loop",
               [ Cps_builder.var sp "lst"; Cps_builder.int sp 0 ] ) ))
      (build_list "k_list" 0 items)
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

(** Compile the recursive Z-combinator sum residual ([to_recursive_sum_cps]),
    stamped [language_id = "pascard"]. No N≤8 guard — the fold is recursive,
    not unrolled (Tier-12 X6 / P1). *)
let compile_recursive_sum_with ?requested_optimization ?config ?(name = "PasCard-recursive-sum")
    ?reject_message ~threshold (c : t) : Cabol_backend.Compile.compile_outcome
    =
  let config =
    Option.value config
      ~default:
        (let c = Cabol_backend.Backend_config.default () in
         {
           c with
           language_id = "pascard";
           language_version = "0.1.0-rc1";
           (* DEF-012: hand residual (locs=None) — no empty source_map_v3. *)
           emit_source_map = false;
         })
  in
  let program =
    to_recursive_sum_cps ~name ?reject_message ~threshold c
  in
  let input : Cabol_backend.Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = Cabol_backend.Backend_input.No_fields;
      language_id = "pascard";
      language_version = "0.1.0-rc1";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None;
    }
  in
  Cabol_backend.Compile.compile_from_cps ?requested_optimization config input
let compile_recursive_sum ?config ?name ?reject_message ~threshold __p1 =
  compile_recursive_sum_with ?config ?name ?reject_message ~threshold __p1

