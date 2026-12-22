(** Effect-only calls and strict guard placement on validated Cardano IR. *)
open Cardano_ir

module Names = Set.Make (String)

(* An IR variable denotes an already evaluated value. Never infer that a
   projection or a decoder is pure from its declared result type: nested
   wire fields are only checked on use. Validation restricts the primitive
   operators below to native integer, bytes and boolean operands. Keep
   projections and decoding in place, as well as record/variant construction
   (which may encode fields), calls, traces and partial arithmetic. *)
let rec is_effect_free = function
  | EUnit _ | EInt _ | EBytes _ | EBool _ | EVar _ -> true
  | EBinop ((Add | Sub | Mul | Lt | Lte | Gt | Gte), a, b, _) ->
      is_effect_free a && is_effect_free b
  | EUnop ((Not | Neg | ByteLength), x, _) -> is_effect_free x
  | _ -> false

let guard = function
  | ERequire _
  | EIf (_, EReject _, EUnit _, _)
  | EIf (_, EUnit _, EReject _, _) -> true
  | _ -> false

(* A short-circuit guard has no successful bypass. Move a strict pure
   binding to the successful side, once, without crossing a binder that
   could change the meaning of the initializer. *)
let bind mentions x ty rhs rest at =
  let let_ body = ELet (x, ty, rhs, body, at) in
  let rec sink = function
    | ELet (y, TUnit, check, body, sp)
      when guard check && x <> y && not (mentions y rhs || mentions x check) ->
        ELet (y, TUnit, check, sink body, sp)
    | EIf (cond, yes, no, sp) as branch when not (mentions x cond) ->
        (match mentions x yes, mentions x no with
         | true, false -> EIf (cond, let_ yes, no, sp)
         | false, true -> EIf (cond, yes, let_ no, sp)
         | _ -> let_ branch)
    | body -> let_ body
  in
  match rhs with
  | EUnit _ | EBool _ | EInt _ | EBytes _ | EVar _ -> let_ rest
  | _ when is_effect_free rhs -> sink rest
  | _ -> let_ rest

(* A helper is eligible if all its normal returns can be replaced by
   unit and every caller discards the result. A tail call couples the
   two signatures: if either result is demanded, keep both. All opaque
   subexpressions, including call arguments, count as value uses. *)
let effect_only mentions prog =
  let keep = ref Names.empty in
  let edges = Hashtbl.create 16 in
  let rec demand f =
    if not (Names.mem f !keep) then (
      keep := Names.add f !keep;
      List.iter demand (Hashtbl.find_all edges f))
  in
  let couple f g =
    Hashtbl.add edges f g;
    Hashtbl.add edges g f;
    if Names.mem f !keep then demand g;
    if Names.mem g !keep then demand f
  in
  let values e = List.iter demand (calls_in_expr e) in
  let rec scan owner = function
    | ELet (x, _, (ECall (_, args, _) as call), body, _) ->
        if mentions x body then values call else List.iter values args;
        scan owner body
    | ELet (_, _, rhs, body, _) -> scan None rhs; scan owner body
    | EIf (c, t, f, _) -> values c; scan owner t; scan owner f
    | EMatchVariant (s, arms, _) ->
        values s; List.iter (fun a -> scan owner a.arm_body) arms
    | EDispatch (arms, _) ->
        List.iter (fun a -> scan owner a.dispatch_body) arms
    | EMatchList (s, _) ->
        values s.ml_list; scan owner s.ml_nil; scan owner s.ml_cons
    | ECall (g, args, _) ->
        List.iter values args;
        (match owner with None -> demand g | Some f -> couple f g)
    | EReject _ -> ()
    | e ->
        values e;
        if not (is_effect_free e) then Option.iter demand owner
  in
  scan None prog.body;
  List.iter (fun fn ->
    (* A composite return can entail an implicit SOP-to-Data conversion
       at a join. Never discard that conversion based on a variable use. *)
    (match fn.fn_return with
     | TUnit | TBool | TInt | TPosixTime | TBytes | THash28 | THash32
     | TAssetName -> ()
     | _ -> demand fn.fn_name);
    scan (Some fn.fn_name) fn.fn_body) prog.fns;
  fun f -> not (Names.mem f !keep)

let specialize ~mentions prog =
  let void = effect_only mentions prog in
  (* Eliminate the final unit adapter around an entire choice of void
     calls too. Only these paths guarantee a unit on every success. *)
  let rec unit_result = function
    | ECall (f, _, _) -> void f
    | EUnit _ | ERequire _ | EReject (TUnit, _, _) -> true
    | ELet (_, _, _, body, _) -> unit_result body
    | EIf (_, yes, no, _) -> unit_result yes && unit_result no
    | EMatchVariant (_, arms, _) -> List.for_all (fun a -> unit_result a.arm_body) arms
    | EDispatch (arms, _) -> List.for_all (fun a -> unit_result a.dispatch_body) arms
    | EMatchList (s, _) -> unit_result s.ml_nil && unit_result s.ml_cons
    | _ -> false
  in
  let rec go discard = function
    | ELet (x, ty, rhs, body, at) ->
        let body = go discard body in
        let rhs = go false rhs in
        (match rhs, body with
         | _, EUnit _ when unit_result rhs -> rhs
         | ECall (f, _, _), _ when void f -> ELet (x, TUnit, rhs, body, at)
         | _ -> bind mentions x ty rhs body at)
    | EIf (c, t, f, at) -> EIf (c, go discard t, go discard f, at)
    | EMatchVariant (s, arms, at) ->
        let arm a = { a with arm_body = go discard a.arm_body } in
        EMatchVariant (s, List.map arm arms, at)
    | EDispatch (arms, at) ->
        let arm a = { a with dispatch_body = go discard a.dispatch_body } in
        EDispatch (List.map arm arms, at)
    | EMatchList (s, at) ->
        EMatchList ({ s with ml_nil = go discard s.ml_nil;
                             ml_cons = go discard s.ml_cons }, at)
    | EReject (_, msg, at) when discard -> EReject (TUnit, msg, at)
    | e when discard && is_effect_free e -> EUnit (span_of_expr e)
    | e -> e
  in
  let helper f =
    let discard = void f.fn_name in
    { f with fn_return = (if discard then TUnit else f.fn_return);
             fn_body = go discard f.fn_body }
  in
  let body = go false prog.body in
  { prog with body; fns = List.map helper prog.fns }, unit_result body

(** Tail-position [ERequire] pushdown.

    Frontends that lower a validator to one Boolean expression wrapped
    in a single root [ERequire] force the CPS lowering to materialize
    that Boolean through continuation joins (every [And]/[Or]/[If]
    branch returns a [Bool] to a shared join). Pushing the require to
    the leaves turns each branch into a unit term that either traps
    ([EReject]) or falls through, eliminating the Boolean join
    entirely. The rewrite preserves exact evaluation order — [EIf]
    evaluates its condition once, then exactly one branch — and the
    [TUnit] result type, so source maps, [validate] and the effect
    specialization above all see an ordinary well-typed program. No
    new binder is introduced: sequencing is an [EIf] whose branches
    are unit terms. *)
let pushdown_requires prog =
  let reject sp = EReject (TUnit, "cir: require failed", sp) in
  let rec req sp e =
    match e with
    | EBool (true, _) -> EUnit sp
    | EBool (false, _) -> reject sp
    | EBinop (And, a, b, _) -> EIf (go a, req sp b, reject sp, sp)
    | EBinop (Or, a, b, _) -> EIf (go a, EUnit sp, req sp b, sp)
    | EUnop (Not, a, _) -> EIf (go a, reject sp, EUnit sp, sp)
    | EIf (c, t, f, csp) -> EIf (go c, req sp t, req sp f, csp)
    | ELet (x, ty, rhs, body, lsp) -> ELet (x, ty, go rhs, req sp body, lsp)
    | EMatchVariant (s, arms, msp) ->
        EMatchVariant
          ( go s
          , List.map (fun a -> { a with arm_body = req sp a.arm_body }) arms
          , msp )
    | EMatchList (s, msp) ->
        EMatchList
          ( { s with ml_list = go s.ml_list
                   ; ml_nil = req sp s.ml_nil
                   ; ml_cons = req sp s.ml_cons }
          , msp )
    | EDispatch (arms, dsp) ->
        EDispatch
          ( List.map
              (fun a -> { a with dispatch_body = req sp a.dispatch_body })
              arms
          , dsp )
    | other -> ERequire (go other, sp)
  and go e =
    match e with
    | ERequire (c, sp) -> req sp c
    | EInt _ | EBytes _ | EBool _ | EUnit _ | EVar _ | EOwnTxOutRef _
    | EOwnScriptHash _ | EDatum _ | ERedeemer _ | EScriptContext _
    | EScriptInfo _ | EScriptSubject _ | EScriptInfoArg _ | ETxFee _
    | ETxId _ | ETxCerts _ | ETxVotes _ | ETxProposals _ | ETxMintData _
    | ETxInputs _ | ETxRefInputs _ | ETxOutputs _ | ETxWithdrawals _
    | ETxSignatories _ | ETxRedeemers _ | ETxDatums _ | EListNil _
    | EValidTime _ | EEndpoint _ | EReject _ ->
        e
    | ELet (x, ty, rhs, body, sp) -> ELet (x, ty, go rhs, go body, sp)
    | ECall (f, args, sp) -> ECall (f, List.map go args, sp)
    | EUnop (op, a, sp) -> EUnop (op, go a, sp)
    | EBinop (op, a, b, sp) -> EBinop (op, go a, go b, sp)
    | ETernop (op, a, b, c, sp) -> ETernop (op, go a, go b, go c, sp)
    | EIf (c, t, f, sp) -> EIf (go c, go t, go f, sp)
    | EDispatch (arms, sp) ->
        EDispatch
          ( List.map
              (fun a -> { a with dispatch_body = go a.dispatch_body })
              arms
          , sp )
    | EMakeRecord (ty, fs, sp) -> EMakeRecord (ty, List.map go fs, sp)
    | EProject (a, i, sp) -> EProject (go a, i, sp)
    | EMakeVariant (ty, tag, fs, sp) -> EMakeVariant (ty, tag, List.map go fs, sp)
    | EMatchVariant (s, arms, sp) ->
        EMatchVariant
          ( go s
          , List.map (fun a -> { a with arm_body = go a.arm_body }) arms
          , sp )
    | ETxInProj (InTxOut p, a, sp) -> ETxInProj (InTxOut (proj p), go a, sp)
    | ETxInProj (p, a, sp) -> ETxInProj (p, go a, sp)
    | ETxDatumLookup (a, sp) -> ETxDatumLookup (go a, sp)
    | ETxRedeemerLookup (a, sp) -> ETxRedeemerLookup (go a, sp)
    | EListCons (a, b, sp) -> EListCons (go a, go b, sp)
    | EListRev (a, sp) -> EListRev (go a, sp)
    | EListAt (a, b, sp) -> EListAt (go a, go b, sp)
    | EMapAt (a, b, sp) -> EMapAt (go a, go b, sp)
    | EMatchList (s, sp) ->
        EMatchList
          ( { s with ml_list = go s.ml_list
                   ; ml_nil = go s.ml_nil
                   ; ml_cons = go s.ml_cons }
          , sp )
    | EFoldTree (s, sp) ->
        EFoldTree
          ( { s with
              ft_root = go s.ft_root
            ; ft_arms =
                List.map (fun a -> { a with ta_body = go a.ta_body }) s.ft_arms
            }
          , sp )
    | EMapKeys (a, sp) -> EMapKeys (go a, sp)
    | EMapEntries (a, sp) -> EMapEntries (go a, sp)
    | EWithdrawOf (a, sp) -> EWithdrawOf (go a, sp)
    | EMintQty (a, b, sp) -> EMintQty (go a, go b, sp)
    | EListLen (a, sp) -> EListLen (go a, sp)
    | EDataKind (a, sp) -> EDataKind (go a, sp)
    | EListMem (a, b, sp) -> EListMem (go a, go b, sp)
    | EFence (f, a, sp) -> EFence (f, go a, sp)
    | ETxOutProj (p, a, sp) -> ETxOutProj (proj p, go a, sp)
    | EFold (s, sp) ->
        EFold
          ( { s with
              fold_coll = coll s.fold_coll
            ; fold_acc_init = go s.fold_acc_init
            ; fold_pred = Option.map go s.fold_pred
            ; fold_body = go s.fold_body
            }
          , sp )
    | EFindUnique (s, sp) ->
        EFindUnique
          ( { s with
              find_coll = coll s.find_coll
            ; find_pred = go s.find_pred
            ; find_body = go s.find_body
            }
          , sp )
    | EMapLookup (a, b, sp) -> EMapLookup (go a, go b, sp)
    | EForRange (s, sp) ->
        EForRange
          ( { s with
              for_lo = go s.for_lo
            ; for_hi = go s.for_hi
            ; for_acc_init = go s.for_acc_init
            ; for_stop = Option.map go s.for_stop
            ; for_body = go s.for_body
            }
          , sp )
    | EMapFold (s, sp) ->
        EMapFold
          ( { s with
              map_fold_map = go s.map_fold_map
            ; map_fold_acc_init = go s.map_fold_acc_init
            ; map_fold_body = go s.map_fold_body
            }
          , sp )
    | EValueQty (a, b, c, sp) -> EValueQty (go a, go b, go c, sp)
    | EValueLovelace (a, sp) -> EValueLovelace (go a, sp)
    | EHalt (a, sp) -> EHalt (go a, sp)
  and proj p =
    match p with
    | OutPaysPkh x -> OutPaysPkh (go x)
    | OutPaysScript x -> OutPaysScript (go x)
    | OutAsset { policy; token } -> OutAsset { policy = go policy; token = go token }
    | OutPaymentPkh | OutScriptHash | OutAddressData | OutLovelace
    | OutInlineDatum | OutHasInlineDatum | OutDatumHash | OutValueData ->
        p
  and coll = function UserList e -> UserList (go e) | c -> c
  in
  { prog with
    body = go prog.body
  ; fns = List.map (fun f -> { f with fn_body = go f.fn_body }) prog.fns
  }
