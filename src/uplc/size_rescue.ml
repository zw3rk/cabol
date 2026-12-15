(** A last resort for programs above the Flat limit. Ordinary factoring
    requires a fee win even in loops. Here a script cannot fit at all.
    Share code, never the result of a computation. In particular, a closed
    expression is delayed and forced at each occurrence, not evaluated
    when its definition is installed. This can cost extra execution units
    on repeated paths, so leave fitting scripts physically unchanged. *)
open Uplc_ast

type head =
  | Captured of name | V | Lam | App | Dly | Frc | Err | Con of constant | Op of default_fun
  | Tag of int | Match

(* An edge records how the child's free variables are supplied by the
   parent, in order of first occurrence. -1 means the lambda's binder.
   Thus the key distinguishes x x from x y and x y from y x under a
   binder. Hashes only index the table, equality compares whole keys. *)
type shape = {
  id : int;
  bits : int;
  mutable uses : int;
  mutable helper : name option;
  representative : occurrence;
}
and occurrence = {
  term : term;
  children : (shape * occurrence) list;
  slots : name list;
}

let rec bare = function TLocated (_, t) -> bare t | t -> t
let rec located original replacement =
  match original with
  | TLocated (loc, inner) -> TLocated (loc, located inner replacement)
  | _ -> replacement

(* Children are interned before their parents. A shape holds one example
   for emitting a helper, but every occurrence keeps its own argument
   names and source locations. The size estimates rank opportunities,
   never decide whether the resulting script is actually smaller. *)
let graph captured term =
  let table = Hashtbl.create 1024 in
  let order = ref [] in
  let rec visit term =
    let node = bare term in
    let head, self, children = match node with
      | Var x when List.mem x captured -> Captured x, 12, []
      | Var _ -> V, 12, []
      | Lambda (_, b) -> Lam, 4, [visit b]
      | Delay b -> Dly, 4, [visit b]
      | Force b -> Frc, 4, [visit b]
      | Apply (a,b) ->
          (* Fix the intern order independently of OCaml argument order.
             The emitted children stay in function, argument order. *)
          let arg = visit b in
          App, 4, [visit a; arg]
      | Case (s,bs) -> Match, 5 + List.length bs, List.map visit (s::bs)
      | Constr (i,fs) -> Tag i, 13 + List.length fs, List.map visit fs
      | Constant c -> Con c, Factor_model.factor_flat_bits term, []
      | Builtin b -> Op b, 11, []
      | Error -> Err, 4, []
      | TLocated _ -> assert false
    in
    let slots = ref (match head,node with V,Var x -> [x] | _ -> []) in
    let index x =
      match node with
      | Lambda (y,_) when x = y -> -1
      | _ ->
          match List.find_index ((=) x) !slots with
          | Some i -> i
          | None -> let i = List.length !slots in slots := !slots @ [x]; i
    in
    let key = head, List.map (fun (s,o) -> s.id, List.map index o.slots) children in
    let occ = {term; children; slots = !slots} in
    match Hashtbl.find_opt table key with
    | Some s -> s,occ
    | None ->
        let bits = List.fold_left (fun n (s,_) -> n + s.bits) self children in
        let s = {id = Hashtbl.length table; bits; uses = 0; helper = None;
                 representative = occ} in
        Hashtbl.add table key s;
        order := s :: !order;
        s,occ
  in
  let root, _ = visit term in
  root, !order

let value t =
  match bare t with Lambda _ | Delay _ | Constant _ | Builtin _ -> true | _ -> false

(* Preserve the occurrence's variable provenance on each actual argument
   even though the shared body comes from a different occurrence. *)
let arguments lookup o =
  let sites = Hashtbl.create 8 in
  let rec visit t =
    match bare t.term with
    | Var x -> if not (Hashtbl.mem sites x) then Hashtbl.add sites x t.term
    | _ -> List.iter (fun (_,c) -> visit c) t.children
  in
  if o.slots <> [] then visit o;
  List.map (fun x -> located (Hashtbl.find sites x) (Var (lookup x))) o.slots

let outline ~fresh ~price captured term =
  let root, shapes = graph captured term in
  let helpers = ref [] in
  (* Parents precede children, so count only copies that will survive
     the factoring of larger enclosing expressions. *)
  root.uses <- 1;
  List.iter (fun s ->
    let o = s.representative in
    let n = List.length o.slots in
    let call = 12 + 16*n + (if n = 0 && not (value o.term) then 4 else 0) in
    let saving = (s.uses-1)*s.bits - 8 - 4*n - s.uses*call in
    let copies =
      (* Ignore small wins. A helper costs an extra call at each use and
         a deeper de Bruijn index can add a byte per reference. *)
      let cost = 1 + s.uses * (if n = 0 && value o.term then 0 else max 1 n) in
      if s.uses >= 2 && saving > max 256 (price * cost) then (
        let f = fresh "outlined" in
        s.helper <- Some f;
        helpers := (f,o) :: !helpers;
        1)
      else s.uses
    in
    List.iter (fun (c,_) -> c.uses <- c.uses + copies) o.children
  ) shapes;
  let lookup env n = match List.assoc_opt n env with Some x -> x | None -> n in
  let rec emit env (s,o) =
    match s.helper with
    | None -> body env o
    | Some f ->
        let app = match o.slots with
          | [] when not (value o.term) -> Force (Var f)
          | _ -> List.fold_left (fun f arg -> Apply (f, arg)) (Var f)
                   (arguments (lookup env) o)
        in located o.term app
  and body env o =
    let children = List.map (emit env) o.children in
    located o.term (match bare o.term, children with
      | Var n, [] -> Var (lookup env n)
      | Lambda (x,_), [b] -> Lambda (x,b)
      | Delay _, [b] -> Delay b
      | Force _, [b] -> Force b
      | Apply _, [a;b] -> Apply (a,b)
      | Case _, s::bs -> Case (s,bs)
      | Constr (i,_), fs -> Constr (i,fs)
      | (Constant _ | Builtin _ | Error) as t, [] -> t
      | _ -> assert false)
  in
  let bind (f,o) rest =
    let env = List.map (fun x -> x, fresh "slot") o.slots in
    let b = body env o in
    let rhs = match env with
      | [] when not (value b) -> Delay b
      | _ -> List.fold_right (fun (_,x) b -> Lambda (x,b)) env b
    in Apply (Lambda (f,rest),rhs)
  in
  List.fold_right bind !helpers (body [] root.representative)

let size term = Option.map Bytes.length (Flat_encode.encode_program (1,1,0) term)

(* Outlining at the root can turn the entire prelude and transaction
   context into parameters. Choose the deepest subtree still covering
   most of the program. There is at most one child above half the total
   width. All enclosing lambdas are in scope for every helper here. *)
let local ~fresh ~fraction ~price root =
  let min_bits = root.bits * fraction / 100 in
  let rec go captured o =
    let child = List.find_opt (fun (s,_) -> s.bits >= min_bits) o.children in
    match child with
    | None -> outline ~fresh ~price captured o.term
    | Some (_,c) ->
        let captured = match bare o.term with Lambda (n,_) -> n::captured | _ -> captured in
        let b = go captured c in
        let subst x = if x == c.term then b else x in
        located o.term (match bare o.term with
        | Lambda (x,t) -> Lambda (x,subst t)
        | Delay t -> Delay (subst t)
        | Force t -> Force (subst t)
        | Apply (a,t) -> Apply (subst a,subst t)
        | Case (s,bs) -> Case (subst s,List.map subst bs)
        | Constr (i,fs) -> Constr (i,List.map subst fs)
        | _ -> assert false)
  in go [] root.representative

(* The public optimizer can receive named terms created independently
   of the current fresh-name supply. Reserve their binder IDs as well. *)
let fresh_for root =
  let used = Hashtbl.create 256 in
  let rec reserve o =
    (match bare o.term with
     | Lambda (Name (_,id),_) -> Hashtbl.replace used id ()
     | _ -> ());
    List.iter (fun (_,child) -> reserve child) o.children
  in
  reserve root.representative;
  let rec fresh stem =
    match fresh_name stem with
    | Name (_,id) when Hashtbl.mem used id -> fresh stem
    | n -> n
  in fresh

let limit = 16 * 1024

let shrink ~fits ?(threshold = limit) term =
  match size term with
  | Some n when n >= threshold && Structural_validator.find_duplicate_binder_uniques term = [] ->
      let root, _ = graph [] term in
      let fresh = fresh_for root in
      let attempt (best,bytes) (fraction,price) =
        if bytes < threshold then best,bytes else
        let t = local ~fresh ~fraction ~price root in
        let m = size t in
        if Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_CONT_STATS" = Some "1" then
          Printf.eprintf "rescue scope=%d price=%d before=%d after=%d depth=%b\n%!"
            fraction price n (Option.value ~default:(-1) m) (fits t);
        match m with
        | Some m when m < bytes && fits t -> t,m
        | _ -> best,bytes
      in
      (* Price is the minimum estimated bits saved per added binding or
         argument at the surviving call sites. This is a static ranking,
         not a bound on execution inside loops. Relax the price only
         until the program fits. A subtree covering 94% of estimated
         bits worked best in the large-script profile. If necessary,
         try two deeper scopes to capture more variables locally. *)
      let trials = List.map (fun p -> 94, p) [4096; 1024; 256; 128; 64; 32; 16; 8; 0] in
      fst (List.fold_left attempt (term,n) (trials @ [90,0;85,0]))
  | _ -> term
