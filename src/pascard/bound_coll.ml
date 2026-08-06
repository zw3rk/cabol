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

    Unblock: CPS list constant **or** BE-009 [mkNilData]/[iData]/[unIData]
    + FE lower that builds fixed lists. Until then [to_sum_threshold_program]
    is the best residual bulk reduction (fixed-N [PAdd] unroll). *)
let list_fold_unblock_note =
  "PASC-4: residual HeadList/NullList/MkCons fold blocked — CPS has no \
   list constant; BE-009 lacks mkNilData/iData/unIData. Ship fixed-N PAdd \
   unroll via Bound_coll.to_sum_threshold_program."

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
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }
