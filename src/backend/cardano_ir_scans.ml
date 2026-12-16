(** Evidence for moving a mint predicate from a token to its policy.
    Work on validated IR. In particular, a sibling fold is *not* a map
    lookup with first-match semantics: duplicate policies still contribute. *)
open Cardano_ir

let mint_policy ~mentions s =
  let acc = s.fold_acc and elem = s.fold_elem and index = s.fold_index in
  let local x = x = elem || x = acc || x = index in
  let entry = function
    | EUnop (DecodeData (TRecord {constr_tag = 0; fields = [(_, t); _; _]; _}),
              EVar (x,_), _) -> x = elem && is_bytes_like t
    | _ -> false
  in
  (* Only an unconditional leading comparison may move. In particular, a
     let that decodes a token or quantity before the comparison must stay
     strict on foreign policies too. *)
  let comparison aliases names fld0vars = function
    | EBinop (Eq, a, b, _) ->
        let key = function
          | EProject (EVar (x,_), 0, _) -> List.mem_assoc x aliases
          | EProject (r, 0, _) -> entry r
          | EVar (x, _) -> List.mem x fld0vars
          | _ -> false
        in
        let invariant = function
          | EVar (x,_) -> not (local x || List.mem x names)
          | EBytes _ | EUnop (DecodeData (THash28 | TBytes), EScriptSubject _, _) -> true
          | _ -> false
        in
        (key a && invariant b) || (key b && invariant a)
    | _ -> false
  in
  let eligible guard body pred =
    if mentions index body || Option.fold ~none:false ~some:(mentions index) pred
    then None else Some (guard, {s with fold_pred = pred; fold_body = body})
  in
  (* A structured loop may unpack its native scalar state before the
     branch, then rebuild the very same state on a miss. Restrict this
     identity to constructors throughout, never a record read from Data. *)
  let rec constructed = function
    | EMakeRecord (TRecord {fields; _}, _, _) ->
        List.for_all (function _, (TInt | TBool | TBytes) -> true | _ -> false) fields
    | ELet (_,_,_,e,_) -> constructed e
    | EIf (_,a,b,_) -> constructed a && constructed b
    | _ -> false
  in
  let native = constructed s.fold_acc_init && constructed s.fold_body in
  let rec branch aliases fld0 fields names wrap = function
    | ELet (x,_,EVar (i,_),body,_) when i = index && not (mentions x body) ->
        branch aliases fld0 fields names wrap body
    | ELet (x,_,(EProject (r,0,_) as p),
            EIf (EBinop (Eq,EVar (key,_),target,at),yes,EVar (a,_),_),_)
      when entry r && key = x && a = acc && not (local x)
           && not (mentions x yes || mentions x target) ->
        branch aliases fld0 fields names wrap
          (EIf (EBinop (Eq,p,target,at),yes,EVar (a,at),at))
    | ELet (x,t,v,body,at) when not (local x || List.mem x names) ->
        let bind e = ELet (x,t,v,e,at) in
        let next = fun e -> wrap (bind e) in
        if entry v then branch ((x,bind)::aliases) fld0 fields (x::names) next body
        else (match v with
          | EProject (r, i, _) when entry r ->
              (* A field let off the decoded entry. Only the field-0
                 bind may join the reconstructed guard (it is the
                 policy comparison itself); a token/quantity let
                 before the comparison stays strict (see above). *)
              if i = 0 then branch aliases ((x, bind) :: fld0) fields (x::names) next body
              else None
          | EProject (EVar (a,_),i,_) when native && a = acc ->
              branch aliases fld0 ((x,i)::fields) (x::names) next body
          | _ -> None)
    | EIf (guard, yes, no, _) when comparison aliases names (List.map fst fld0) guard ->
        let identity = match no with
          | EVar (a,_) -> a = acc
          | EMakeRecord (_,xs,_) when native ->
              List.mapi (fun i -> function
                | EVar (x,_) -> List.assoc_opt x fields = Some i
                | _ -> false) xs |> List.for_all Fun.id
          | _ -> false
        in
        if not identity then None else
        let guard = List.fold_left (fun e (_,bind) -> bind e) guard fld0 in
        let guard = List.fold_left (fun e (_,bind) -> bind e) guard aliases in
        eligible guard (wrap yes) None
    | _ -> None
  in
  if s.fold_coll <> TxMintFlattened || acc = elem || acc = index || elem = index
  then None else match s.fold_pred with
    | Some (EBinop (And, guard, rest, _)) when comparison [] [] [] guard ->
        eligible guard s.fold_body (Some rest)
    | Some guard when comparison [] [] [] guard -> eligible guard s.fold_body None
    | None -> branch [] [] [] [] Fun.id s.fold_body
    | _ -> None

(* A count of the entries under one policy already demands the first
   matching token map. Cache that map, using an empty map on a miss:
   both count and quantity are zero then. Do not read the token or its
   quantity until the original use. Only reuse immutable, identical keys
   on the same let spine, stopping at any shadowing binder. *)
let reuse_policy ~mentions ~fresh = function
  | ELet (n, TInt,
          EMatchVariant ((EMapLookup (ETxMintData _, key, _) as lookup),
            [{arm_tag = 0; binders = [(tokens, (TMap _ as ty))];
              arm_body = EListLen (EMapKeys (EVar (x,_),m),l)};
             {arm_tag = 1; binders = []; arm_body = EInt (z,_)}], at),
          body, sp) when x = tokens && Z.equal z Z.zero ->
      let same = function
        | EVar (a,_) -> (match key with EVar (b,_) -> a = b | _ -> false)
        | EBytes (a,_) -> (match key with EBytes (b,_) -> Bytes.equal a b | _ -> false)
        | EUnop ((UnBData | DecodeData (TBytes | THash28) as op), EScriptSubject _, _) ->
            (match key with EUnop (op', EScriptSubject _, _) -> op = op' | _ -> false)
        | _ -> false
      in
      let cache = fresh () in
      let clear v = v <> cache && not (mentions v key) in
      let rec rewrite = function
        | EMintQty (p,t,loc) when same p ->
            Some (EMatchVariant (EMapLookup (EVar (cache,loc),t,loc),
              [{arm_tag = 0; binders = [(tokens,TInt)]; arm_body = EVar (tokens,loc)};
               {arm_tag = 1; binders = []; arm_body = EInt (Z.zero,loc)}],loc))
        | ELet (v,t,rhs,rest,loc) ->
            let a = match rhs with EMintQty _ -> rewrite rhs | _ -> None in
            let b = if clear v then rewrite rest else None in
            if Option.is_none a && Option.is_none b then None
            else Some (ELet (v,t,Option.value a ~default:rhs,Option.value b ~default:rest,loc))
        | _ -> None
      in
      if not (clear n) || mentions cache body then None else
      Option.map (fun rest ->
        let empty = EUnop (MapData, EListNil (TTuple [TOpaqueData; TOpaqueData],at),at) in
        let value = EMatchVariant (lookup,
          [{arm_tag = 0; binders = [(tokens,ty)]; arm_body = EVar (tokens,at)};
           {arm_tag = 1; binders = []; arm_body = EUnop (DecodeData ty,empty,at)}],at) in
        let count = EListLen (EMapKeys (EVar (cache,m),m),l) in
        ELet (cache, ty, value, ELet (n,TInt,count,rest,sp), at)) (rewrite body)
  | _ -> None

(* Only the existential fold. A different accumulator, an observable
   index, or a per-row key must continue to use the ordinary fold. *)
let signer_target ~mentions s =
  let local x = x = s.fold_acc || x = s.fold_elem || x = s.fold_index in
  let invariant r =
    not (mentions s.fold_acc r || mentions s.fold_elem r
         || mentions s.fold_index r)
  in
  let test name target =
    if name <> s.fold_elem then None else
    match target with
    | EBytes _ -> Some target
    | EVar (x,_) when not (local x) -> Some target
    | EProject (r,_,_) when invariant r -> Some target
    | _ -> None
  in
  let eq_target = function
    | EVar (x,_), t when x = s.fold_elem -> test x t
    | t, EVar (x,_) -> test x t
    | _ -> None
  in
  let is_acc = function EVar (a,_) -> a = s.fold_acc | _ -> false in
  let is_eq = function
    | EBinop (Eq, left, right, _) -> Some (left, right)
    | _ -> None in
  match s.fold_coll, s.fold_acc_init, s.fold_pred, s.fold_body with
  | TxSignatories, EBool (false,_), None, EBinop (Or, a, b, _)
    when s.fold_acc <> s.fold_elem && s.fold_acc <> s.fold_index
         && s.fold_elem <> s.fold_index ->
      if is_acc a then Option.bind (is_eq b) eq_target
      else if is_acc b then Option.bind (is_eq a) eq_target
      else None
  | _ -> None

