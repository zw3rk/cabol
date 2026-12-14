(** Final CBV application packing on closed, uniquely named UPLC.
    [Case] evaluates its scrutinee before its branch. The original head
    therefore has to be an inert value, and no intermediate application
    may enter a function body or saturate a builtin. *)

open Uplc_ast
module Names = Set.Make (struct type t = name let compare = compare end)
module Env = Map.Make (struct type t = name let compare = compare end)

let rec view = function TLocated (_, t) -> view t | t -> t
let rec at origin t = match origin with
  | TLocated (l, u) -> TLocated (l, at u t)
  | _ -> t

let children f = function
  | TLocated (l, t) -> TLocated (l, f t)
  | Lambda (x, b) -> Lambda (x, f b)
  | Apply (a, b) -> Apply (f a, f b)
  | Delay b -> Delay (f b)
  | Force b -> Force (f b)
  | Constr (tag, xs) -> Constr (tag, List.map f xs)
  | Case (s, bs) -> Case (f s, List.map f bs)
  | (Var _ | Error | Constant _ | Builtin _) as t -> t

let rec iter f t =
  f t;
  match t with
  | TLocated (_, b) | Force b | Delay b | Lambda (_, b) -> iter f b
  | Apply (a, b) -> iter f a; iter f b
  | Case (s, bs) -> iter f s; List.iter (iter f) bs
  | Constr (_, xs) -> List.iter (iter f) xs
  | Var _ | Error | Builtin _ | Constant _ -> ()

(* The validator admits the historical seven-argument chooseData
   emission. CEK saturates at six, so the seventh must never move. *)
let arity env t =
  let rec builtin n t = match view t with
    | Force f -> builtin (n+1) f
    | Builtin b when n = Codegen_textual.builtin_force_count b ->
        if b = ChooseData then 6 else Validator.builtin_arity b
    | _ -> 0
  in
  let rec lams n t = match view t with
    | Lambda (_, b) -> lams (n+1) b
    | _ -> n
  in
  match view t with
  | Lambda _ -> lams 0 t
  | Var x -> Option.value ~default:0 (Env.find_opt x env)
  | _ -> builtin 0 t

(* Keep complete application spines together, including their locations.
   Only direct beta bindings and a known tag-zero tuple can tell us the
   arity of a parameter. A lambda supplied by the caller is opaque. *)
let calls threshold steps term =
  let rec spine args t = match view t with
    | Apply (f, a) -> spine ((t, a) :: args) f
    | _ -> t, args
  in
  let rec go env t =
    let rec bind args env fn = match args, view fn with
      | a :: rest, Lambda (x, b) ->
          let env' = Env.add x (arity env a) env in
          at fn (Lambda (x, bind rest env' b))
      | _ -> go env fn
    in
    match t with
    | Apply _ ->
        let head, apps = spine [] t in
        let args = List.map (fun (_, a) -> go env a) apps in
        let k = List.length args in
        let head' = bind args env head in
        if k >= threshold && k = arity env head then (
          steps := !steps + k - 2;
          let fields = List.map2 (fun (app, _) a -> at app a) apps args in
          Case (Constr (0, fields), [head']))
        else List.fold_left2 (fun f (app, _) a -> at app (Apply (f, a))) head' apps args
    | Case (s, [fn]) ->
        let s = go env s in
        (match view s with
         | Constr (0, args) when List.length args = arity env fn ->
             Case (s, [bind args env fn])
         | _ -> Case (s, [go env fn]))
    | Lambda (x, b) -> Lambda (x, go (Env.remove x env) b)
    | _ -> children (go env) t
  in go Env.empty term

type slot = { x : name; field : term; wrap : term -> term }

let lambda fn x field =
  { x; field; wrap = fun b -> at fn (Lambda (x, b)) }

let tuple t =
  let rec unzip acc fields fn = match fields, view fn with
    | a :: rest, Lambda (x, b) -> unzip (lambda fn x a :: acc) rest b
    | [], Lambda _ -> None
    | [], _ -> Some (List.rev acc, fn)
    | _ -> None
  in
  match view t with
  | Case (s, [fn]) ->
      (match view s with
       | Constr (0, (_ :: _ as fields)) -> unzip [] fields fn
       | _ -> None)
  | _ -> None

let emit slots body =
  let fn = List.fold_right (fun p b -> p.wrap b) slots body in
  Case (Constr (0, List.map (fun p -> p.field) slots), [fn])

(* Flatten a consecutive run of exact tuple destructurings and independent
   single lets. No initializer can use any binder of an earlier group.
   Fields remain left-to-right, including potential failures and traces. *)
let coalesce threshold steps term =
  let group t = match view t with
    | Apply (fn, a) ->
        (match view fn with
         | Lambda (x, b) when (match view b with Lambda _ -> false | _ -> true) ->
             Some ([lambda fn x (at t a)], b, 1)
         | _ -> None)
    | Case (s, _) ->
        (match tuple t with
         | Some (p :: ps, b) ->
             Some ({p with field = at t (at s p.field)} :: ps, b, 2)
         | _ -> None)
    | _ -> None
  in
  let dependent bound p =
    let check = function Var x when Names.mem x bound -> raise Exit | _ -> () in
    try iter check p.field; false with Exit -> true
  in
  let rec go t =
    match group t with
    | None -> children go t
    | Some (slots, body, cost) ->
        let rec collect bound rev n groups cost packed t =
          match group t with
          | Some (more, rest, c) when not (List.exists (dependent bound) more) ->
              let names = List.fold_left (fun s p -> Names.add p.x s) bound more in
              collect names (List.rev_append more rev) (n + List.length more)
                (groups + 1) (cost + c) (packed || c = 2) rest
          | _ -> rev, n, groups, cost, packed, t
        in
        let bound = List.fold_left (fun s p -> Names.add p.x s) Names.empty slots in
        let rev, n, groups, cost, packed, rest =
          collect bound (List.rev slots) (List.length slots) 1 cost (cost = 2) body
        in
        if groups < 2 || (n < threshold && not packed) then children go t
        else (
          steps := !steps + cost - 2;
          emit (List.rev_map (fun p -> {p with field = go p.field}) rev) (go rest))
  in go term

(* Re-collect the actual binding depths after coalescing. Formerly
   nested initializers now run outside all the merged lambdas. *)
let scopes term ~bind ~use =
  let rec go depth = function
    | Lambda (x, b) -> bind (depth+1) x b; go (depth+1) b
    | Var x -> use depth x
    | TLocated (_, b) | Delay b | Force b -> go depth b
    | Apply (f, a) -> go depth f; go depth a
    | Case (s, bs) -> go depth s; List.iter (go depth) bs
    | Constr (_, fs) -> List.iter (go depth) fs
    | Error | Builtin _ | Constant _ -> ()
  in go 0 term

let inert t =
  let rec safe t = match view t with
    | Var _ | Delay _ | Lambda _ | Builtin _ | Constant _ -> true
    | Force _ -> arity Env.empty t > 0
    | Apply (f, a) -> arity Env.empty f > 1 && safe a
    | _ -> false
  in safe t

(* At occurrence depth d a binder at depth i costs a second Flat
   byte iff d-i+1 >= 128. Score each swap by the number of occurrences
   crossing the boundary, weighting uses at their actual lexical depth.
   Only swap inert slots, carrying each lambda together with its field. *)
let layout term =
  let uses = Hashtbl.create 128 in
  let depths x = Option.value ~default:[] (Hashtbl.find_opt uses x) in
  let has_far = ref false in
  let binders = Hashtbl.create 128 in
  let bind d x _ = Hashtbl.add binders x d in
  let use d x =
    if d >= 128 then (
      if d - Hashtbl.find binders x >= 127 then has_far := true;
      Hashtbl.replace uses x (d :: depths x))
  in
  scopes term ~bind ~use;
  if not !has_far then term else
  let reorder base slots =
    let a = Array.of_list slots in
    let weight p i j =
      List.fold_left (fun n d ->
        let boundary = d - base - 128 in
        if i <= boundary && boundary < j then n+1 else n) 0 (depths p.x)
    in
    let last = Array.length a - 1 in
    (* Earlier positions cannot have a one-byte reference even at
       the immediate body. They can still trade with the last 127. *)
    for j = last downto max 1 (last-126) do
      if inert a.(j).field then (
        let best = ref j and gain = ref 0 in
        for i = 0 to j-1 do
          if inert a.(i).field then (
            let n = weight a.(i) i j - weight a.(j) i j in
            if n > !gain then (best := i; gain := n))
        done;
        let p = a.(j) in
        a.(j) <- a.(!best);
        a.(!best) <- p)
    done;
    Array.to_list a
  in
  let rec go t = match tuple t, view t with
    | Some ((p :: _ as slots), body), Case (s, _) ->
        let slots = reorder (Hashtbl.find binders p.x - 1) slots in
        let slots = List.map (fun p -> {p with field = go p.field}) slots in
        let fn = List.fold_right (fun p acc -> p.wrap acc) slots (go body) in
        at t (Case (at s (Constr (0, List.map (fun p -> p.field) slots)), [fn]))
    | _ -> children go t
  in go term

(* Group repeated distant occurrences in lexical bands. A band reserves
   room for 32 fresh aliases before its 96 levels of local references.
   The alias reads an already bound value and never forces a thunk.
   Keep lambda chains intact so exact arity survives the last step. *)
let aliases steps term =
  let depths = Hashtbl.create 128 and requests = Hashtbl.create 16 in
  let stack = Hashtbl.create 128 in
  let bind d x body =
    Hashtbl.add depths x d;
    Hashtbl.replace stack d (x, match view body with Lambda _ -> false | _ -> true)
  in
  let use d x =
    let at = Hashtbl.find depths x in
    if d - at >= 127 then (
      let rec anchor i =
        if i <= d then
          let owner, last = Hashtbl.find stack i in
          if not last then anchor (i+1) else
          let counts = Option.value ~default:Env.empty (Hashtbl.find_opt requests owner) in
          let n = Option.value ~default:0 (Env.find_opt x counts) in
          Hashtbl.replace requests owner (Env.add x (n+1) counts)
      in
      anchor (128 + ((d - 128) / 96) * 96))
  in
  scopes term ~bind ~use;
  if Hashtbl.length requests = 0 then term else
  let taken = Hashtbl.create 128 in
  Hashtbl.iter (fun x _ -> match x with
    | Name (_, i) -> Hashtbl.replace taken i ()
    | _ -> assert false) depths;
  let rec fresh () =
    match fresh_name "near" with
    | Name (_, i) when Hashtbl.mem taken i -> fresh ()
    | x -> x
  in
  let rec go env t = match t with
    | Var x -> (match Env.find_opt x env with Some y -> Var y | None -> t)
    | Lambda (x, b) when Hashtbl.mem requests x ->
        let ranked = Env.bindings (Hashtbl.find requests x)
          |> List.filter (fun (_, n) -> n >= 4)
          |> List.stable_sort (fun (_, a) (_, b) -> compare b a)
          |> List.take 32
        in
        let pairs = List.map (fun (v, _) -> v, fresh ()) ranked in
        let inner = List.fold_left (fun e (v, w) -> Env.add v w e) env pairs in
        let b = go inner b in
        let k = List.length pairs in
        let b =
          if k < 3 then (
            steps := !steps - 3*k;
            List.fold_right (fun (v, w) body -> Apply (Lambda (w, body), Var v)) pairs b)
          else (
            steps := !steps - (2*k+2);
            emit (List.map (fun (v, w) -> lambda (Var w) w (Var v)) pairs) b)
        in Lambda (x, b)
    | _ -> children (go env) t
  in go Env.empty term

(* Saturated k-argument packing saves k-2 CEK steps but occupies 19+k
   Flat bits instead of 4k, before alignment. Compare complete encodings
   so the final pad, data alignment and every shifted index count. *)
let run ~fits term =
  match Flat_encode.term_bits term with
  | None -> term
  | Some _ when Validator.validate_binder_uniques term <> [] -> term
  | Some bits ->
      let best = ref term and saving = ref 0. in
      let consider steps candidate =
        match Flat_encode.term_bits candidate with
        | Some n when n / 8 <= bits / 8 && fits candidate ->
            let value =
              float (bits/8 - n/8) *. Factor_model.factor_lovelace_per_byte
              +. float steps *. Factor_model.factor_lovelace_per_cek_step
            in
            if value > !saving then (saving := value; best := candidate)
        | _ -> ()
      in
      List.iter (fun threshold ->
        let steps = ref 0 in
        let shaped = term |> calls threshold steps |> coalesce threshold steps |> layout in
        consider !steps shaped;
        let local = aliases steps shaped in
        if local != shaped then consider !steps local)
        [7; 5; 3];
      !best
