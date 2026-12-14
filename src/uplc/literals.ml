open Uplc_ast

let rec view = function TLocated (_, t) -> view t | t -> t

let map f = function
  | TLocated (loc,t) -> TLocated (loc, f t)
  | Lambda (n,t) -> Lambda (n, f t)
  | Delay t -> Delay (f t)
  | Force t -> Force (f t)
  | Apply (a,b) -> Apply (f a,f b)
  | Constr (i,xs) -> Constr (i,List.map f xs)
  | Case (s,arms) -> Case (f s,List.map f arms)
  | t -> t

(* The local budget prevents a short expression from turning into a large
   payload. Recheck the entire term: bytestring alignment can change the
   result at the actual offset and shift later constants. *)
let within_budget ~shrink before after =
  match Flat_encode.term_bits before, Flat_encode.term_bits after with
  | Some a, Some b when (if shrink then b / 8 < a / 8 else b <= a) -> after
  | _ -> before

(* Only evaluate exact literal applications. No trace, dynamic argument,
   arbitrary lambda, or partial failure can be discharged here. *)
let unary op x =
  match op, x with
  | LengthOfByteString, ByteString b -> Some (Integer (Z.of_int (Bytes.length b)))
  | UnIData, Data (I n) -> Some (Integer n)
  | UnBData, Data (B b) -> Some (ByteString b)
  | IData, Integer n -> Some (Data (I n))
  | BData, ByteString b -> Some (Data (B b))
  | _ -> None

let binary op x y =
  match op, x, y with
  | ConstrData, Integer tag, List (TyData, [])
    when Z.sign tag >= 0 && Z.fits_int tag -> Some (Data (Constr (tag, [])))
  | IndexByteString, ByteString b, Integer i
    when Z.sign i >= 0 && Z.lt i (Z.of_int (Bytes.length b)) ->
      Some (Integer (Z.of_int (Bytes.get_uint8 b (Z.to_int i))))
  | EqualsByteString, ByteString a, ByteString b -> Some (Bool (Bytes.equal a b))
  | LessThanByteString, ByteString a, ByteString b -> Some (Bool (Bytes.compare a b < 0))
  | LessThanEqualsByteString, ByteString a, ByteString b -> Some (Bool (Bytes.compare a b <= 0))
  | EqualsInteger, Integer a, Integer b -> Some (Bool (Z.equal a b))
  | LessThanInteger, Integer a, Integer b -> Some (Bool (Z.lt a b))
  | LessThanEqualsInteger, Integer a, Integer b -> Some (Bool (Z.leq a b))
  | AddInteger, Integer a, Integer b -> Some (Integer (Z.add a b))
  | SubtractInteger, Integer a, Integer b -> Some (Integer (Z.sub a b))
  | MultiplyInteger, Integer a, Integer b -> Some (Integer (Z.mul a b))
  | _ -> None

let fold term =
  let changed = ref false in
  let rec go t =
    let t = map go t in
    match t with
    | Apply (fn,arg) ->
        let result = match view fn, view arg with
          | Builtin op, Constant x -> unary op x
          | Apply (f,a), Constant y ->
              (match view f, view a with
               | Builtin op, Constant x -> binary op x y
               | _ -> None)
          | _ -> None
        in
        (match result with
         | None -> t
         | Some c ->
             let candidate = within_budget ~shrink:false t (Constant c) in
             if candidate == t then t else (
               changed := true;
               (* Preserve the operation's source span. Outer TLocated nodes
                  survive the traversal, including the enclosing expression. *)
               match fn with TLocated (loc,_) -> TLocated (loc,candidate) | _ -> candidate))
    | _ -> t
  in
  let result = go term in
  if !changed then within_budget ~shrink:false term result else term

module Payload = Map.Make (struct type t = constant let compare = compare end)

let share term =
  let counts = ref Payload.empty and used = Hashtbl.create 64 in
  let rec collect t =
    (match t with
     | Constant ((Integer _ | ByteString _ | String _ | Data _ | List _ | Pair _) as c) ->
         counts := Payload.update c (function None -> Some 1 | Some n -> Some (n+1)) !counts
     | Lambda (Name (_,id),_) | Var (Name (_,id)) -> Hashtbl.replace used id ()
     | _ -> ());
    map collect t
  in
  ignore (collect term);
  let rec fresh () =
    match fresh_name "literal" with
    | Name (_,id) when Hashtbl.mem used id -> fresh ()
    | n -> n
  in
  (* One lambda and one application add eight bits. A nearby reference
     costs twelve bits. Price the real payload, including the type and
     chunk headers. The whole-term check handles padding and far indices. *)
  let choose c n =
    if n < 2 then None else
    match Flat_encode.term_bits (Constant c) with
    | Some bits when bits > 18 && (n-1)*bits > 8 + n*12 -> Some (fresh ())
    | _ -> None
  in
  let bindings = Payload.filter_map choose !counts in
  if Payload.is_empty bindings then term else
  let rec replace = function
    | Constant c as t ->
        (match Payload.find_opt c bindings with Some x -> Var x | None -> t)
    | t -> map replace t
  in
  let result = Payload.fold (fun c x body -> Apply (Lambda (x,body),Constant c))
      bindings (replace term) in
  within_budget ~shrink:true term result
