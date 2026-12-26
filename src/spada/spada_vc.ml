(** SPADA VC generator + pure-OCaml prover. See [spada_vc.mli]. *)
open Spada_ast
open Spada_prelude
module Ck = Spada_check
module D = Cabol_backend.Diagnostic

let lower = Spada_ast.lower

type klass =
  | Range | Div0 | Pow | Discriminant | Static_Pred | Dynamic_Pred
  | Type_Invariant | Pre | Post | CC_Disjoint | CC_Complete
  | Loop_Inv | Ingress

let string_of_klass = function
  | Range -> "Range" | Div0 -> "Div0" | Pow -> "Pow" | Discriminant -> "Discriminant"
  | Static_Pred -> "Static_Pred" | Dynamic_Pred -> "Dynamic_Pred"
  | Type_Invariant -> "Type_Invariant" | Pre -> "Pre" | Post -> "Post"
  | CC_Disjoint -> "CC-Disjoint" | CC_Complete -> "CC-Complete"
  | Loop_Inv -> "Loop_Inv" | Ingress -> "Ingress"

type status = Proved | Unproved | Refuted
let string_of_status = function Proved -> "PROVED" | Unproved -> "UNPROVED" | Refuted -> "REFUTED"

type vc = {
  vc_id : int; vc_klass : klass; vc_sub : string; vc_span : span;
  vc_key : string; vc_status : status; vc_unreachable : bool;
  vc_mentions_ghost : bool; vc_budget_exceeded : bool;
  vc_counterexample : (string * Z.t) list option;
  (* Wave P1: printed goal formula, attached to REFUTED/UNPROVED diagnostics. *)
  vc_goal : string;
  (* (key, goal, hypotheses) fingerprint used only for dedup. *)
  vc_dedup_key : string;
}

type mode = Erase_proven | Audit | Strict
let mode_of_string = function
  | "erase-proven" -> Ok Erase_proven
  | "audit" -> Ok Audit
  | "strict" | "spark-gold" -> Ok Strict
  | other -> Error ("unknown --proof mode " ^ other ^ " (expected erase-proven|audit|strict)")
let string_of_mode = function Erase_proven -> "erase-proven" | Audit -> "audit" | Strict -> "strict"
let effective_mode ~checked_all m = if checked_all then Audit else m

type report = { vcs : vc list; diags : D.t list }

(* ---------- exact Ada/UPLC integer arithmetic ---------- *)

let trunc_div a b =
  (* Z.div on non-negative operands; sign restored => trunc toward zero *)
  let q = Z.div (Z.abs a) (Z.abs b) in
  if (Z.compare a Z.zero < 0) <> (Z.compare b Z.zero < 0) then Z.neg q else q

let floor_div_pos a b =
  (* b > 0 *)
  if Z.compare a Z.zero >= 0 then Z.div a b
  else Z.neg (Z.div (Z.sub (Z.neg a) Z.one) b)

let ada_quot a b =
  if Z.equal b Z.zero then None else Some (trunc_div a b)

let ada_rem a b =
  if Z.equal b Z.zero then None
  else Some (Z.sub a (Z.mul (trunc_div a b) b))

let ada_mod_ a b =
  if Z.equal b Z.zero then None
  else
    let r_trunc = Z.sub a (Z.mul (trunc_div a (Z.abs b)) (Z.abs b)) in
    let r0 = if Z.compare r_trunc Z.zero < 0 then Z.add r_trunc (Z.abs b) else r_trunc in
    if Z.compare b Z.zero >= 0 || Z.equal r0 Z.zero then Some r0
    else Some (Z.sub r0 (Z.abs b))

let eval_binary_int op a b =
  match op with
  | "+" -> Some (Z.add a b) | "-" -> Some (Z.sub a b)
  | "*" -> Some (Z.mul a b) | "/" -> ada_quot a b
  | "rem" -> ada_rem a b | "mod" -> ada_mod_ a b
  | _ -> None

(* ---------- canonical keys (alpha-equivalent congruence) ---------- *)

let key_of_expr e =
  let bound = Hashtbl.create 8 in
  let counter = ref 0 in
  let rec go depth e =
    match e.e_node with
    | E_int z -> "i:" ^ Z.to_string z
    | E_str s -> "s:" ^ s
    | E_hex s -> "h:" ^ lower s
    | E_name n ->
        let ln = lower n in
        (match Hashtbl.find_opt bound ln with Some v -> "b:" ^ v | None -> "n:" ^ ln)
    | E_field (b, f, _) -> "f(" ^ go depth b ^ "." ^ lower f ^ ")"
    | E_apply (p, args) ->
        "a(" ^ go depth p ^ "|" ^ String.concat "," (List.map (fun a -> go depth a.arg_expr) args) ^ ")"
    | E_qualified_agg { q_ty; q_args } ->
        "q(" ^ lower q_ty.tn_name ^ "|" ^ String.concat "," (List.map (fun a -> go depth a.arg_expr) q_args) ^ ")"
    | E_aggregate args -> "g(" ^ String.concat "," (List.map (fun a -> go depth a.arg_expr) args) ^ ")"
    | E_unary (op, x) -> "u(" ^ op ^ " " ^ go depth x ^ ")"
    | E_binary (op, l, r) -> "b(" ^ op ^ " " ^ go depth l ^ " " ^ go depth r ^ ")"
    | E_if_expr (bs, els) ->
        "if(" ^ String.concat "," (List.map (fun (c, v) -> go depth c ^ "=>" ^ go depth v) bs) ^ "|" ^ go depth els ^ ")"
    | E_case_expr { ce_scrut; ce_arms } ->
        "c(" ^ go depth ce_scrut ^ "|" ^ String.concat "," (List.map (fun (_, v, _) -> go depth v) ce_arms) ^ ")"
    | E_quant q ->
        incr counter;
        let bv = "q" ^ string_of_int depth ^ "_" ^ string_of_int !counter in
        let ln = lower q.q_var in
        let saved = Hashtbl.find_opt bound ln in
        Hashtbl.replace bound ln bv;
        let range_k =
          match q.q_range with
          | Some (lo, hi) -> "r:" ^ go depth lo ^ ".." ^ go depth hi
          | None -> (match q.q_coll with Some c -> "c:" ^ go depth c | None -> "u")
        in
        let body_k = go (depth + 1) q.q_body in
        (match saved with Some v -> Hashtbl.replace bound ln v | None -> Hashtbl.remove bound ln);
        "quant(" ^ (if q.q_all then "all " else "some ") ^ range_k ^ "=>" ^ body_k ^ ")"
    | E_membership { m_expr; m_neg; m_choices } ->
        "m(" ^ go depth m_expr ^ (if m_neg then " notin " else " in ")
        ^ String.concat "," (List.map (function
              | M_range (a, b) -> go depth a ^ ".." ^ go depth b
              | M_expr c -> go depth c) m_choices) ^ ")"
    | E_attr { at_base; at_attr; _ } -> "at(" ^ go depth at_base ^ "'" ^ lower at_attr ^ ")"
  in
  go 0 e

let range_key ty e = "range:" ^ ty ^ ":" ^ key_of_expr e
let div0_key sp e = "div0:" ^ string_of_int sp.D.line_start ^ ":" ^ string_of_int sp.D.col_start ^ ":" ^ key_of_expr e
let pow_key sp e = "pow:" ^ string_of_int sp.D.line_start ^ ":" ^ string_of_int sp.D.col_start ^ ":" ^ key_of_expr e
let discrim_key base (f, arm) = "discrim:" ^ key_of_expr base ^ ":" ^ f ^ ":" ^ arm
let pred_key k ty e = "pred:" ^ string_of_klass k ^ ":" ^ ty ^ ":" ^ key_of_expr e
let ingress_key p path = "ingress:" ^ p ^ ":" ^ path
let pre_key sub caller = "pre:" ^ sub ^ "@" ^ caller
let post_key sub sp = "post:" ^ sub ^ ":" ^ string_of_int sp.D.line_start ^ ":" ^ string_of_int sp.D.col_start
let cc_key sub which = "cc:" ^ which ^ ":" ^ sub
let loop_inv_key sp = "loopinv:" ^ string_of_int sp.D.line_start ^ ":" ^ string_of_int sp.D.col_start

(* ---------- concrete Zarith evaluation (witness verifier) ---------- *)

let atom_key e = "atom:" ^ key_of_expr e

let rec eval_int_Z env e =
  match e.e_node with
  | E_int z -> Some z
  | E_name n ->
      let ln = lower n in
      (match List.assoc_opt ln env with
       | Some v -> Some v
       | None -> List.assoc_opt (atom_key e) env)
  | E_field _ | E_apply _ | E_attr _ | E_aggregate _ | E_qualified_agg _ ->
      List.assoc_opt (atom_key e) env
  | E_unary (op, x) ->
      (match eval_int_Z env x with
       | None -> None
       | Some v ->
           (match op with
            | "-" -> Some (Z.neg v) | "+" -> Some v
            | "abs" -> Some (Z.abs v) | "not" -> Some (if Z.equal v Z.zero then Z.one else Z.zero)
            | _ -> None))
  | E_binary (op, l, r) ->
      if op = "&" then List.assoc_opt (atom_key e) env
      else
        (match eval_int_Z env l, eval_int_Z env r with
         | None, _ | _, None -> None
         | Some a, Some b -> eval_binary_int op a b)
  | E_if_expr (bs, els) ->
      let rec go = function
        | [] -> eval_int_Z env els
        | (c, v) :: rest ->
            (match eval_bool_Z env c with
             | Some true -> eval_int_Z env v
             | Some false -> go rest
             | None -> None)
      in
      go bs
  | E_case_expr { ce_scrut; ce_arms } ->
      (match eval_int_Z env ce_scrut with
       | None -> List.assoc_opt (atom_key e) env
       | Some sv ->
           let rec find = function
             | [] -> eval_int_Z env ce_scrut |> fun _ -> List.assoc_opt (atom_key e) env
             | (chs, v, _) :: rest ->
                 if List.exists (choice_holds_int env sv) chs then eval_int_Z env v else find rest
           in
           find ce_arms)
  | _ -> List.assoc_opt (atom_key e) env

and choice_holds_int env sv = function
  | M_range (lo, hi) ->
      (match eval_int_Z env lo, eval_int_Z env hi with
       | Some a, Some b -> Z.compare sv a >= 0 && Z.compare sv b <= 0
       | _ -> false)
  | M_expr c -> (match eval_int_Z env c with Some v -> Z.equal v sv | None -> false)

and eval_bool_Z env e : bool option =
  match e.e_node with
  | E_name n ->
      let ln = lower n in
      if ln = "true" then Some true
      else if ln = "false" then Some false
      else (match List.assoc_opt ln env with Some v -> Some (not (Z.equal v Z.zero)) | None -> List.assoc_opt (atom_key e) env |> Option.map (fun v -> not (Z.equal v Z.zero)))
  | E_unary ("not", x) -> Option.map not (eval_bool_Z env x)
  | E_binary (op, l, r) ->
      (match op with
       | "and then" ->
           (match eval_bool_Z env l with
            | Some false -> Some false
            | Some true -> eval_bool_Z env r
            | None -> None)
       | "or else" ->
           (match eval_bool_Z env l with
            | Some true -> Some true
            | Some false -> eval_bool_Z env r
            | None -> None)
       | "and" | "or" ->
           (match eval_bool_Z env l, eval_bool_Z env r with
            | Some a, Some b -> Some (if op = "and" then a && b else a || b)
            | _ -> None)
       | "xor" ->
           (match eval_bool_Z env l, eval_bool_Z env r with
            | Some a, Some b -> Some (a <> b) | _ -> None)
       | "<" | "<=" | ">" | ">=" | "=" | "/=" ->
           (match eval_int_Z env l, eval_int_Z env r with
            | Some a, Some b ->
                Some (match op with
                  | "<" -> Z.compare a b < 0 | "<=" -> Z.compare a b <= 0
                  | ">" -> Z.compare a b > 0 | ">=" -> Z.compare a b >= 0
                  | "=" -> Z.equal a b | _ -> not (Z.equal a b))
            | _ ->
                (* enum/bool equality by canonical atom keys *)
                if op = "=" || op = "/=" then
                  match eval_bool_Z env l, eval_bool_Z env r with
                  | Some a, Some b -> Some (if op = "=" then a = b else a <> b)
                  | _ ->
                      let lk = key_of_expr l and rk = key_of_expr r in
                      (* enum literals: same name => equal; else compare atom values *)
                      (match (match l.e_node with E_name n -> Some (lower n) | _ -> None),
                             (match r.e_node with E_name n -> Some (lower n) | _ -> None) with
                       | Some ln, Some rn -> Some (if op = "=" then ln = rn else ln <> rn)
                       | _ ->
                           (match List.assoc_opt (atom_key l) env, List.assoc_opt (atom_key r) env with
                            | Some a, Some b -> Some (if op = "=" then Z.equal a b else not (Z.equal a b))
                            | _ -> ignore (lk, rk); None))
                else None)
       | _ -> List.assoc_opt (atom_key e) env |> Option.map (fun v -> not (Z.equal v Z.zero)))
  | E_membership { m_expr; m_neg; m_choices } ->
      (match eval_int_Z env m_expr with
       | None ->
           (match m_expr.e_node with
            | E_name _ ->
                let ln = (match m_expr.e_node with E_name n -> lower n | _ -> "") in
                let inside = List.exists (function
                  | M_expr c -> (match c.e_node with E_name cn -> lower cn = ln | _ -> false)
                  | M_range _ -> false) m_choices in
                Some (inside <> m_neg)
            | _ -> None)
       | Some v ->
           let inside = List.exists (choice_holds_int env v) m_choices in
           Some (inside <> m_neg))
  | E_if_expr (bs, els) ->
      let rec go = function
        | [] -> eval_bool_Z env els
        | (c, v) :: rest ->
            (match eval_bool_Z env c with Some true -> eval_bool_Z env v | Some false -> go rest | None -> None)
      in
      go bs
  | E_quant q ->
      if List.length env = 0 then None
      else
        (match q.q_range with
         | Some (lo, hi) ->
             (match eval_int_Z env lo, eval_int_Z env hi with
              | Some a, Some b ->
                  let width = Z.to_int (Z.sub b a) in
                  if width > 10000 || width < -10000 then None
                  else
                    let rec loop i acc =
                      if i > width then Some acc
                      else
                        let i_v = Z.add a (Z.of_int i) in
                        let env' = (lower q.q_var, i_v) :: env in
                        match eval_bool_Z env' q.q_body with
                        | None -> acc_or_none acc None
                        | Some bv ->
                            let acc' = if q.q_all then acc && bv else acc || bv in
                            if q.q_all && not bv then Some false
                            else if (not q.q_all) && bv then Some true
                            else loop (i + 1) acc'
                    and acc_or_none _ x = x in
                    loop 0 (if q.q_all then true else false)
              | _ -> None)
         | None -> List.assoc_opt (atom_key e) env |> Option.map (fun v -> not (Z.equal v Z.zero)))
  | E_attr { at_base; at_attr; _ } ->
      let la = lower at_attr in
      if la = "valid" then Some true
      else List.assoc_opt (atom_key e) env |> Option.map (fun v -> not (Z.equal v Z.zero)) |> fun r -> if r = None then (ignore at_base; r) else r
  | E_case_expr _ ->
      (match eval_int_Z env e with Some v -> Some (not (Z.equal v Z.zero)) | None -> None)
  | _ ->
      (match eval_int_Z env e with
       | Some v -> Some (not (Z.equal v Z.zero))
       | None -> List.assoc_opt (atom_key e) env |> Option.map (fun v -> not (Z.equal v Z.zero)))

type interval = Z.t option * Z.t option

(* ---------- Engine 1: exact intervals ---------- *)

let full_interval : interval = (None, None)
let point_interval z : interval = (Some z, Some z)

let hull (al, ah) (bl, bh) : interval =
  let lo = match al, bl with Some x, Some y -> Some (Z.min x y) | _ -> None in
  let hi = match ah, bh with Some x, Some y -> Some (Z.max x y) | _ -> None in
  (lo, hi)

let iv_add (al, ah) (bl, bh) =
  ((match al, bl with Some x, Some y -> Some (Z.add x y) | _ -> None),
   (match ah, bh with Some x, Some y -> Some (Z.add x y) | _ -> None))

let iv_neg (al, ah) = ((match ah with Some x -> Some (Z.neg x) | None -> None),
                       (match al with Some x -> Some (Z.neg x) | None -> None))

let iv_sub a b = iv_add a (iv_neg b)

let iv_mul (al, ah) (bl, bh) =
  match al, ah, bl, bh with
  | Some a, Some b, Some c, Some d ->
      let xs = [ Z.mul a c; Z.mul a d; Z.mul b c; Z.mul b d ] in
      (Some (List.fold_left Z.min (List.hd xs) xs), Some (List.fold_left Z.max (List.hd xs) xs))
  | _ ->
      let zero_in (l, h) = (match l with Some x -> Z.compare x Z.zero > 0 | None -> false) = false
                           && (match h with Some x -> Z.compare x Z.zero < 0 | None -> false) = false in
      ignore (zero_in (al, ah), zero_in (bl, bh));
      ((match (al, bl) with
        | Some a, Some c when Z.compare a Z.zero < 0 && Z.compare c Z.zero < 0 -> None
        | _ -> None), None)

let iv_div_nonzero (al, ah) (bl, bh) op =
  match al, ah, bl, bh with
  | Some a, Some b, Some c, Some d ->
      let f =
        match op with
        | "/" -> (fun x y -> ada_quot x y)
        | "rem" -> (fun x y -> ada_rem x y)
        | _ -> (fun x y -> ada_mod_ x y)
      in
      let xs = List.filter_map (fun x -> f x c) [ a; b ] @ List.filter_map (fun x -> f x d) [ a; b ] in
      (match xs with
       | [] -> full_interval
       | x :: _ ->
           (Some (List.fold_left Z.min x xs), Some (List.fold_left Z.max x xs)))
  | _ -> full_interval

let iv_rem_mod (al, ah) (bl, bh) op =
  match bl, bh with
  | Some b, Some d when Z.compare b Z.zero >= 0 || Z.compare d Z.zero <= 0 ->
      let m = Z.max (Z.abs b) (Z.abs d) in
      if Z.equal m Z.zero then full_interval else
      let dm1 = Z.sub m Z.one in
      if op = "mod" then
        if Z.compare b Z.zero >= 0 then (Some Z.zero, Some dm1)
        else (Some (Z.neg dm1), Some Z.zero)
      else
        (* rem: sign of dividend.  Only bound the result when the
           dividend sign is proven; an unknown-sign dividend (straddling
           or unbounded on either side) yields the full interval, never
           a clamped [0,0] (R1-4c). *)
        if (match al with Some a -> Z.compare a Z.zero >= 0 | None -> false)
        then (Some Z.zero, Some dm1)
        else if (match ah with Some a -> Z.compare a Z.zero <= 0 | None -> false)
        then (Some (Z.neg dm1), Some Z.zero)
        else full_interval
  | _ -> full_interval

(* [T'First]/[T'Last]/[T'Min]/[T'Max] bound for a type-name or
   variable base: enum tags for enumerations, declared index bounds
   for arrays, scalar bounds otherwise (R2 P1-4).  [var_tys] maps
   lower-cased variable names to their type names when known. *)
let attr_bound_value ck var_tys base la =
  let is_first = la = "first" || la = "min" in
  match base.e_node, ck with
  | E_name n, Some t ->
      let ln = lower n in
      let ty =
        if Ck.find_type t ln <> None then ln
        else Option.value (List.assoc_opt ln var_tys) ~default:ln
      in
      (match Ck.find_type t ty with
       | Some i when i.ti_kind = Enum ->
           (match i.ti_enum_lits with
            | [] -> None
            | lits ->
                let tags = List.map (fun (_, _, tg) -> Z.of_int tg) lits in
                Some (if la = "first" then List.hd tags
                      else if la = "last" then List.nth tags (List.length tags - 1)
                      else if is_first then List.fold_left Z.min (List.hd tags) tags
                      else List.fold_left Z.max (List.hd tags) tags))
       | Some i when i.ti_kind = Array_ty ->
           if is_first then i.ti_index_lo else i.ti_index_hi
       | Some i -> if is_first then i.ti_lo else i.ti_hi
       | None -> None)
  | _ -> None

let rec interval_of_rec ~ck ~intervals depth e : interval =
  if depth > 64 then full_interval
  else
    match e.e_node with
    | E_int z -> point_interval z
    | E_name n ->
        let ln = lower n in
        (match List.assoc_opt ln intervals with
         | Some iv -> iv
         | None ->
             (match ck with
              | Some t ->
                  (match Ck.find_type t ln with
                   | Some i -> (i.ti_lo, i.ti_hi)
                   | None ->
                       (* enum literal / Boolean *)
                       if ln = "true" then point_interval Z.one
                       else if ln = "false" then point_interval Z.zero
                       else full_interval)
              | None -> full_interval))
    | E_unary (op, x) ->
        let ix = interval_of_rec ~ck ~intervals (depth + 1) x in
        (match op with
         | "-" -> iv_neg ix
         | "+" -> ix
         | "abs" ->
             let (l, h) = ix in
             (match l, h with
              | Some a, Some _b when Z.compare a Z.zero >= 0 -> (l, h)
              | Some a, Some b when Z.compare b Z.zero <= 0 -> (Some (Z.neg b), Some (Z.neg a))
              | Some a, Some b ->
                  (Some Z.zero, Some (Z.max (Z.abs a) (Z.abs b)))
              | _ -> (Some Z.zero, None))
         | _ -> full_interval)
    | E_binary (op, l, r) ->
        let il = interval_of_rec ~ck ~intervals (depth + 1) l
        and ir = interval_of_rec ~ck ~intervals (depth + 1) r in
        (match op with
         | "+" -> iv_add il ir
         | "-" -> iv_sub il ir
         | "*" -> iv_mul il ir
         | "/" ->
             let zero_in (lo, hi) =
               (match lo with Some x -> Z.compare x Z.zero <= 0 | None -> true)
               && (match hi with Some x -> Z.compare x Z.zero >= 0 | None -> true)
             in
             if zero_in ir then full_interval else iv_div_nonzero il ir op
         | "rem" | "mod" -> iv_rem_mod il ir op
         | _ -> full_interval)
    | E_attr { at_base; at_attr; _ } ->
        let la = lower at_attr in
        if la = "first" || la = "min" || la = "last" || la = "max" then
          (match attr_bound_value ck [] at_base la with
           | Some z -> point_interval z
           | None -> full_interval)
        else full_interval
    | E_apply (prefix, args) ->
        (* type conversion is the identity on Z *)
        (match prefix.e_node, args with
         | E_name n, [ a ] when is_int_type_name ~ck n -> interval_of_rec ~ck ~intervals (depth + 1) a.arg_expr
         | _ ->
             (match List.assoc_opt (key_of_expr e) intervals with Some iv -> iv | None -> full_interval))
    | E_if_expr (bs, els) ->
        List.fold_left hull (interval_of_rec ~ck ~intervals (depth + 1) els)
          (List.map (fun (_, v) -> interval_of_rec ~ck ~intervals (depth + 1) v) bs)
    | _ -> full_interval

and is_int_type_name ~ck n =
  match ck with
  | None -> true
  | Some t ->
      (match Ck.find_type t (lower n) with
       | Some i -> i.ti_wire = Cabol_backend.Cardano_ir.TInt || i.ti_wire = Cabol_backend.Cardano_ir.TPosixTime
       | None -> false)

let interval_of ?ck ~intervals e = interval_of_rec ~ck ~intervals 0 e

(* ---------- Engine 2: budgeted real-shadow FM-LIA ---------- *)

let max_vars = 40
let max_constraints = 200
let max_cases = 256

type lin = (string * Z.t) list * Z.t (* coeffs, constant: sum + const *)
type constr = (string * Z.t) list * Z.t (* sum coeffs <= rhs *)

let lin_const z : lin = ([], z)
let lin_var v : lin = ([ (v, Z.one) ], Z.zero)

let norm_coeffs cs =
  let h = Hashtbl.create 16 in
  List.iter (fun (v, c) ->
    if not (Z.equal c Z.zero) then begin
      let old = match Hashtbl.find_opt h v with Some x -> x | None -> Z.zero in
      let nw = Z.add old c in
      if Z.equal nw Z.zero then Hashtbl.remove h v else Hashtbl.replace h v nw
    end) cs;
  let xs = Hashtbl.fold (fun k v acc -> (k, v) :: acc) h [] in
  List.sort (fun (a, _) (b, _) -> String.compare a b) xs

let lin_add (a, ac) (b, bc) : lin = (norm_coeffs (a @ b), Z.add ac bc)
let lin_neg (a, ac) : lin = (List.map (fun (v, c) -> (v, Z.neg c)) a, Z.neg ac)
let lin_sub a b = lin_add a (lin_neg b)
let lin_scale (a, ac) k : lin =
  if Z.equal k Z.zero then lin_const Z.zero
  else (norm_coeffs (List.map (fun (v, c) -> (v, Z.mul c k)) a), Z.mul ac k)

(* rows: sum <= rhs ; strict integer tightening and GCD division *)
let tighten_row (cs, rhs) : constr =
  let cs = norm_coeffs cs in
  if cs = [] then (cs, rhs)
  else
    let g = List.fold_left (fun acc (_, c) -> Z.gcd acc (Z.abs c)) Z.zero cs in
    if Z.compare g Z.one > 0 then
      (List.map (fun (v, c) -> (v, Z.div c g)) cs, floor_div_pos rhs g)
    else (cs, rhs)

let mk_le (l : lin) (r : lin) : constr =
  let (cs, c) = lin_sub l r in
  tighten_row (cs, Z.neg c)

let mk_lt_int (l : lin) (r : lin) : constr =
  (* strict integer: l < r  <=>  l <= r - 1 *)
  let (cs, c) = lin_sub l r in
  tighten_row (cs, Z.sub (Z.neg c) Z.one)

let mk_eq (l : lin) (r : lin) : constr list = [ mk_le l r; mk_le r l ]
let mk_ge (l : lin) (r : lin) : constr = mk_le r l

let vars_of_constrs css =
  let s = ref [] in
  List.iter (fun (cs, _) -> List.iter (fun (v, _) -> if not (List.mem v !s) then s := v :: !s) cs) css;
  !s

(* Fourier-Motzkin over Z rows (exact integer scaling; the rational
   shadow is sound for PROVED since UNSAT over Q implies UNSAT over Z,
   and integer row combination preserves that). Returns [Some true]
   UNSAT, [Some false] satisfiable, or [None] on budget overflow. *)
let fm_unsat (input : constr list) : bool option =
  let input = List.map tighten_row input in
  if List.length (vars_of_constrs input) > max_vars then None
  else if List.length input > max_constraints then None
  else
    let constant_unsat rows =
      List.exists (fun (cs, rhs) -> cs = [] && Z.compare rhs Z.zero < 0) rows
    in
    let rec eliminate rows vars =
      if constant_unsat rows then Some true
      else
        match vars with
        | [] -> Some (constant_unsat rows)
        | _ ->
            if List.length rows > max_constraints * 4 then None
            else
              let best = ref None in
              List.iter (fun v ->
                let pos = List.filter (fun (cs, _) -> match List.assoc_opt v cs with Some c -> Z.compare c Z.zero > 0 | None -> false) rows in
                let neg = List.filter (fun (cs, _) -> match List.assoc_opt v cs with Some c -> Z.compare c Z.zero < 0 | None -> false) rows in
                let score = List.length pos * List.length neg in
                match !best with
                | None -> best := Some (v, score, pos, neg)
                | Some (_, bs, _, _) when score < bs -> best := Some (v, score, pos, neg)
                | _ -> ()) vars;
              (match !best with
               | None -> Some (constant_unsat rows)
               | Some (v, _, pos, neg) ->
                   let rest = List.filter (fun (cs, _) -> not (List.mem_assoc v cs)) rows in
                   let combine (pcs, prhs) (ncs, nrhs) : constr =
                     let pc = List.assoc v pcs and nc = List.assoc v ncs in
                     let scale_p = Z.abs nc and scale_n = pc in
                     let merged =
                       let h = Hashtbl.create 16 in
                       let add (name, c) sc =
                         if name <> v then begin
                           let old = match Hashtbl.find_opt h name with Some x -> x | None -> Z.zero in
                           let nw = Z.add old (Z.mul c sc) in
                           if Z.equal nw Z.zero then Hashtbl.remove h name else Hashtbl.replace h name nw
                         end in
                       List.iter (fun (name, c) -> add (name, c) scale_p) pcs;
                       List.iter (fun (name, c) -> add (name, c) scale_n) ncs;
                       Hashtbl.fold (fun k x acc -> (k, x) :: acc) h []
                     in
                     let rhs = Z.add (Z.mul prhs scale_p) (Z.mul nrhs scale_n) in
                     tighten_row (merged, rhs)
                   in
                   let new_rows =
                     List.concat_map (fun p' -> List.map (fun n -> combine p' n) neg) pos
                   in
                   if List.length new_rows > max_constraints * 4 then None
                   else eliminate (rest @ new_rows) (List.filter (fun x -> x <> v) vars))
    in
    let vars = vars_of_constrs input in
    eliminate input vars

let fm_cases_unsat (cases : constr list list) : bool option =
  (* UNSAT iff every case is UNSAT; None if any case exceeds budget *)
  let rec go = function
    | [] -> Some true
    | css :: rest ->
        (match fm_unsat css with
         | None -> None
         | Some true -> go rest
         | Some false -> Some false)
  in
  go cases

(* ---------- linearisation ---------- *)

type tctx = {
  ck : Ck.t option;
  intervals : (string * interval) list;
  subst : (string * expr) list;
  var_tys : (string * string) list;
  fresh : int ref;
  atom_vars : (string, string) Hashtbl.t;
  defs : constr list ref;
  budget : bool ref;
}

let fresh_var ctx prefix =
  incr ctx.fresh;
  prefix ^ "#" ^ string_of_int !(ctx.fresh)

let add_defs ctx cs = ctx.defs := cs @ !(ctx.defs)

let var_interval ctx v =
  match List.assoc_opt v ctx.intervals with
  | Some iv -> iv
  | None ->
      (match ctx.ck with
       | Some t ->
           (match Ck.find_type t v with Some i -> (i.ti_lo, i.ti_hi) | None -> full_interval)
       | None -> full_interval)

let interval_of_lin (ctx : tctx) ((cs, c0) : lin) : interval =
  let lo = ref (Some c0) and hi = ref (Some c0) in
  let ok = ref true in
  List.iter (fun (v, coef) ->
    let (vl, vh) = var_interval ctx v in
    match vl, vh with
    | Some a, Some b ->
        let x1 = Z.mul coef a and x2 = Z.mul coef b in
        let mn = Z.min x1 x2 and mx = Z.max x1 x2 in
        lo := (match !lo with Some x -> Some (Z.add x mn) | None -> None);
        hi := (match !hi with Some x -> Some (Z.add x mx) | None -> None)
    | _ -> ok := false) cs;
  if !ok then (!lo, !hi) else full_interval

let atom_var ctx key =
  match Hashtbl.find_opt ctx.atom_vars key with
  | Some v -> v
  | None ->
      let v = fresh_var ctx "atom" in
      Hashtbl.replace ctx.atom_vars key v;
      v

let enum_tag ctx ln =
  (* Type-aware resolution (R2 P1-7): a literal belonging to several
     enumerations resolves only when every candidate assigns it the
     same tag; otherwise it stays an atom (conservative). *)
  match ctx.ck with
  | None -> None
  | Some t ->
      let found = ref [] in
      Hashtbl.iter (fun _ (i : Spada_prelude.type_info) ->
        List.iter (fun (ll, _, tag) -> if ll = ln then found := tag :: !found) i.ti_enum_lits) t.Ck.ck_types;
      (match !found with
       | [] -> None
       | tg :: rest ->
           if List.for_all (fun t2 -> t2 = tg) rest then Some (Z.of_int tg) else None)

let field_path_key e =
  let rec go = function
    | { e_node = E_name n; _ } -> lower n
    | { e_node = E_field (b, f, _); _ } -> go b ^ "." ^ lower f
    | other -> key_of_expr other
  in
  go e

let rec lin_of_expr ctx depth e : lin =
  if depth > 48 then lin_var (atom_var ctx (key_of_expr e))
  else
    match e.e_node with
    | E_int z -> lin_const z
    | E_str _ | E_hex _ -> lin_var (atom_var ctx (key_of_expr e))
    | E_name n ->
        let ln = lower n in
        if ln = "true" then lin_const Z.one
        else if ln = "false" then lin_const Z.zero
        else
          (match List.assoc_opt ln ctx.subst with
           | Some sub when not (expr_is_name sub ln) -> lin_of_expr ctx (depth + 1) sub
           | _ ->
               (match enum_tag ctx ln with
                | Some tag -> lin_const tag
                | None -> lin_var ln))
    | E_field _ ->
        let key = key_of_expr e in
        let existed = Hashtbl.mem ctx.atom_vars key in
        let v = atom_var ctx key in
        (if not existed then
           match List.assoc_opt (field_path_key e) ctx.intervals with
           | Some iv -> add_interval_bounds ctx v iv
           | None -> ());
        lin_var v
    | E_attr { at_base; at_attr; _ } ->
        let la = lower at_attr in
        if (la = "first" || la = "min" || la = "last" || la = "max") && ctx.ck <> None then
          (match attr_bound_value ctx.ck ctx.var_tys at_base la with
           | Some z -> lin_const z
           | None -> lin_var (atom_var ctx (key_of_expr e)))
        else lin_var (atom_var ctx (key_of_expr e))
    | E_unary (op, x) ->
        let lx = lin_of_expr ctx (depth + 1) x in
        (match op with
         | "-" -> lin_neg lx
         | "+" -> lx
         | "abs" ->
             let a = fresh_var ctx "abs" in
             add_defs ctx (mk_eq (lin_var a) lx |> fun _ -> [ mk_ge (lin_var a) lx; mk_ge (lin_var a) (lin_neg lx); mk_ge (lin_var a) (lin_const Z.zero) ]);
             lin_var a
         | "not" -> (* boolean negation as 1 - x for 0/1 atoms *)
             lin_sub (lin_const Z.one) lx
         | _ -> lin_var (atom_var ctx (key_of_expr e)))
    | E_binary (op, l, r) ->
        (match op with
         | "+" -> lin_add (lin_of_expr ctx (depth + 1) l) (lin_of_expr ctx (depth + 1) r)
         | "-" -> lin_sub (lin_of_expr ctx (depth + 1) l) (lin_of_expr ctx (depth + 1) r)
         | "*" -> mul_lin ctx depth l r
         | "/" | "rem" | "mod" -> div_lin ctx depth op l r e
         | _ -> lin_var (atom_var ctx (key_of_expr e)))
    | E_apply (prefix, args) ->
        (match prefix.e_node, args with
         | E_name n, [ a ] ->
             let ln = lower n in
             let is_conv =
               match ctx.ck with
               | Some t -> (match Ck.find_type t ln with Some _ -> true | None -> false)
               | None -> List.exists (fun (_, ty) -> ty = ln) ctx.var_tys
             in
             if is_conv then lin_of_expr ctx (depth + 1) a.arg_expr
             else if ln = "hex" then lin_var (atom_var ctx (key_of_expr e))
             else
               (match ghost_expand_lin ctx depth e with
                | Some lx -> lx
                | None -> lin_var (atom_var ctx (key_of_expr e)))
         | _ -> lin_var (atom_var ctx (key_of_expr e)))
    | E_if_expr (bs, els) ->
        let v = atom_var ctx (key_of_expr e) in
        let ivs = interval_of_rec ~ck:ctx.ck ~intervals:ctx.intervals 0 e in
        add_interval_bounds ctx v ivs;
        ignore (bs, els);
        lin_var v
    | _ -> lin_var (atom_var ctx (key_of_expr e))

and expr_is_name e n =
  match e.e_node with E_name m -> lower m = n | _ -> false

and add_interval_bounds ctx v (lo, hi) =
  let cs = ref [] in
  (match lo with Some z -> cs := mk_ge (lin_var v) (lin_const z) :: !cs | None -> ());
  (match hi with Some z -> cs := mk_le (lin_var v) (lin_const z) :: !cs | None -> ());
  add_defs ctx !cs

and ghost_expand_lin ctx depth e =
  (* Inline a Ghost function's single return expression (congruence
     summary). [None] when not an expandable ghost call. *)
  match ctx.ck, e.e_node with
  | Some t, E_apply ({ e_node = E_name n; _ }, args) ->
      (match Hashtbl.find_opt t.Ck.ck_subs (lower n) with
       | Some si when si.Ck.si_ghost ->
           (match si.Ck.si_body with
            | Some body ->
                let rets = collect_returns body.sp_body in
                (match rets with
                 | [ rex ] ->
                     let subst =
                       let pos = ref 0 in
                       List.concat_map (fun a ->
                         let target =
                           match a.arg_name with
                           | Some nm -> Some (lower nm)
                           | None ->
                               (match List.nth_opt si.Ck.si_params !pos with
                                | Some (pn, _, _) -> incr pos; Some (lower pn)
                                | None -> None)
                         in
                         match target with Some tl -> [ (tl, a.arg_expr) ] | None -> []) args
                       @ ctx.subst
                     in
                     Some (lin_of_expr { ctx with subst } (depth + 1) rex)
                 | _ -> None)
            | None -> None)
       | _ -> None)
  | _ -> None

and collect_returns = function
  | None -> []
  | Some stmts ->
      let rec go_stmts ss = List.concat_map go_stmt ss
      and go_stmt s =
        match s.s_node with
        | S_return (Some e) -> [ e ]
        | S_return None -> []
        | S_if { branches; else_body } ->
            List.concat_map (fun (_, b) -> go_stmts b) branches
            @ (match else_body with Some b -> go_stmts b | None -> [])
        | S_case { arms; _ } -> List.concat_map (fun a -> go_stmts a.ca_body) arms
        | S_for_range { body; _ } | S_for_of { body; _ } -> go_stmts body
        | _ -> []
      in
      go_stmts stmts

and mul_lin ctx depth le re =
  let la = lin_of_expr ctx (depth + 1) le and lb = lin_of_expr ctx (depth + 1) re in
  let (ca, c0) = la and (cb, d0) = lb in
  if ca = [] then lin_add (lin_scale lb c0) (lin_const Z.zero)
  else if cb = [] then lin_scale la d0
  else
    (* expand (c0 + Σ ai xi)(d0 + Σ bj yj); cross terms via McCormick *)
    let base = lin_add (lin_scale lb c0) (lin_scale la d0) in
    let base = lin_sub base (lin_const (Z.mul c0 d0)) in
    List.fold_left (fun acc (x, ai) ->
      List.fold_left (fun acc (y, bj) ->
        let t = product_atom ctx x y in
        lin_add acc (lin_scale (lin_var t) (Z.mul ai bj))) acc cb) base ca

and product_atom ctx x y =
  let key = "mul:" ^ x ^ "*" ^ y in
  match Hashtbl.find_opt ctx.atom_vars key with
  | Some v -> v
  | None ->
      let v = fresh_var ctx "mul" in
      Hashtbl.replace ctx.atom_vars key v;
      let (lx, ux) = var_interval ctx x and (ly, uy) = var_interval ctx y in
      let t = lin_var v and xv = lin_var x and yv = lin_var y in
      let cons = ref [] in
      let add c = cons := c :: !cons in
      (* t = x*y, x in [lx,ux], y in [ly,uy] *)
      (match lx, ly with
       | Some a, Some b ->
           (* t >= ly*x + lx*y - lx*ly *)
           add (mk_ge t (lin_sub (lin_add (lin_scale xv b) (lin_scale yv a)) (lin_const (Z.mul a b))))
       | _ -> ());
      (match ux, uy with
       | Some a, Some b ->
           (* t >= uy*x + ux*y - ux*uy *)
           add (mk_ge t (lin_sub (lin_add (lin_scale xv b) (lin_scale yv a)) (lin_const (Z.mul a b))))
       | _ -> ());
      (match ux, ly with
       | Some a, Some b ->
           (* t <= uy*x + lx*y - lx*uy  (needs lx and uy) *)
           ignore (a, b);
           (match lx, uy with
            | Some lxa, Some uyb ->
                add (mk_le t (lin_sub (lin_add (lin_scale xv uyb) (lin_scale yv lxa)) (lin_const (Z.mul lxa uyb))))
            | _ -> ())
       | _ -> ());
      (match ux, ly with
       | Some a, Some b ->
           (* t <= ly*x + ux*y - ux*ly *)
           add (mk_le t (lin_sub (lin_add (lin_scale xv b) (lin_scale yv a)) (lin_const (Z.mul a b))))
       | _ -> ());
      add_defs ctx !cons;
      v

and div_lin ctx depth op le re whole_e =
  let ln = lin_of_expr ctx (depth + 1) le and ld = lin_of_expr ctx (depth + 1) re in
  match ld with
  | [], c when not (Z.equal c Z.zero) ->
      let key = "div:" ^ op ^ ":" ^ key_of_expr whole_e in
      (match Hashtbl.find_opt ctx.atom_vars key with
       | Some v -> if op = "rem" then lin_var v else if op = "mod" then lin_var v else lin_var v
       | None ->
           let q = fresh_var ctx "q" and r = fresh_var ctx "r" in
           Hashtbl.replace ctx.atom_vars key (match op with "rem" -> r | "mod" -> r | _ -> q);
           let abs_c = Z.abs c in
           let dm1 = Z.sub abs_c Z.one in
           let (nlo, nhi) = interval_of_rec ~ck:ctx.ck ~intervals:ctx.intervals 0 le in
           let (llo, lhi) = interval_of_lin ctx ln in
           let nonneg =
             (match nlo with Some z -> Z.compare z Z.zero >= 0 | None -> false)
             || (match llo with Some z -> Z.compare z Z.zero >= 0 | None -> false)
           in
           let nonpos =
             (match nhi with Some z -> Z.compare z Z.zero <= 0 | None -> false)
             || (match lhi with Some z -> Z.compare z Z.zero <= 0 | None -> false)
           in
           let (rlo, rhi) =
             if op = "mod" then
               if Z.compare c Z.zero >= 0 then (Z.zero, dm1) else (Z.neg dm1, Z.zero)
             else if nonneg then (Z.zero, dm1)
             else if nonpos then (Z.neg dm1, Z.zero)
             else (Z.neg dm1, dm1)
           in
           let eq =
             if op = "mod" then mk_eq ln (lin_add (lin_scale (lin_var q) c) (lin_var r))
             else mk_eq ln (lin_add (lin_scale (lin_var q) c) (lin_var r))
           in
           add_defs ctx (eq @ [ mk_ge (lin_var r) (lin_const rlo); mk_le (lin_var r) (lin_const rhi) ]);
           (match op with "rem" | "mod" -> lin_var r | _ -> lin_var q))
  | _ ->
      let v = atom_var ctx (key_of_expr whole_e) in
      let iv = interval_of_rec ~ck:ctx.ck ~intervals:ctx.intervals 0 whole_e in
      add_interval_bounds ctx v iv;
      lin_var v

let subst_expr subst e =
  let rec go e =
    let node =
      match e.e_node with
      | E_name n ->
          (match List.assoc_opt (lower n) subst with Some s -> s.e_node | None -> e.e_node)
      | E_field (b, f, sp) -> E_field (go b, f, sp)
      | E_apply (p, args) -> E_apply (go p, List.map (fun a -> { a with arg_expr = go a.arg_expr }) args)
      | E_unary (op, x) -> E_unary (op, go x)
      | E_binary (op, a, b) -> E_binary (op, go a, go b)
      | E_if_expr (bs, els) -> E_if_expr (List.map (fun (c, v) -> (go c, go v)) bs, go els)
      | E_quant q -> E_quant { q with q_body = go q.q_body }
      | E_membership { m_expr; m_neg; m_choices } ->
          E_membership { m_expr = go m_expr; m_neg;
                         m_choices = List.map (function M_range (a, b) -> M_range (go a, go b) | M_expr c -> M_expr (go c)) m_choices }
      | E_attr a -> E_attr { a with at_base = go a.at_base }
      | E_qualified_agg { q_ty; q_args } ->
          E_qualified_agg { q_ty; q_args = List.map (fun a -> { a with arg_expr = go a.arg_expr }) q_args }
      | E_aggregate args -> E_aggregate (List.map (fun a -> { a with arg_expr = go a.arg_expr }) args)
      | other -> other
    in
    { e with e_node = node }
  in
  go e


let cases_cross ctx a b =
  if List.length a * List.length b > max_cases then begin
    ctx.budget := true;
    [ [] ]
  end else
    List.concat_map (fun x -> List.map (fun y -> x @ y) b) a


let ghost_expand_expr ctx e =
  match ctx.ck, e.e_node with
  | Some t, E_apply ({ e_node = E_name n; _ }, args) ->
      (match Hashtbl.find_opt t.Ck.ck_subs (lower n) with
       | Some si when si.Ck.si_ghost ->
           (match si.Ck.si_body with
            | Some body ->
                (match collect_returns body.sp_body with
                 | [ rex ] ->
                     let subst =
                       let pos = ref 0 in
                       List.concat_map (fun a ->
                         let target =
                           match a.arg_name with
                           | Some nm -> Some (lower nm)
                           | None ->
                               (match List.nth_opt si.Ck.si_params !pos with
                                | Some (pn, _, _) -> incr pos; Some (lower pn)
                                | None -> None)
                         in
                         match target with Some tl -> [ (tl, a.arg_expr) ] | None -> []) args
                     in
                     Some (subst_expr subst rex)
                 | _ -> None)
            | None -> None)
       | _ -> None)
  | _ -> None

let rec bool_cases ctx e polarity =
  let rec go depth e pol =
    if depth > 48 then [ [] ]
    else
      match e.e_node with
      | E_name n ->
          let ln = lower n in
          if ln = "true" then [ if pol then [] else [ mk_le (lin_const Z.one) (lin_const Z.zero) ] ]
          else if ln = "false" then [ if pol then [ mk_le (lin_const Z.one) (lin_const Z.zero) ] else [] ]
          else [ bool_atom_constraints ctx (lin_var ln) pol ]
      | E_unary ("not", x) -> go (depth + 1) x (not pol)
      | E_binary (op, l, r) ->
          (match op with
           | "and" | "and then" ->
               if pol then cases_cross ctx (go (depth + 1) l true) (go (depth + 1) r true)
               else go (depth + 1) l false @ go (depth + 1) r false
           | "or" | "or else" ->
               if pol then go (depth + 1) l true @ go (depth + 1) r true
               else cases_cross ctx (go (depth + 1) l false) (go (depth + 1) r false)
           | "xor" ->
               if pol then
                 cases_cross ctx (go (depth + 1) l true) (go (depth + 1) r false)
                 @ cases_cross ctx (go (depth + 1) l false) (go (depth + 1) r true)
               else
                 cases_cross ctx (go (depth + 1) l true) (go (depth + 1) r true)
                 @ cases_cross ctx (go (depth + 1) l false) (go (depth + 1) r false)
           | "<" | "<=" | ">" | ">=" | "=" | "/=" ->
               cmp_cases ctx depth op l r pol
           | _ -> [ bool_atom_constraints ctx (lin_of_expr ctx depth e) pol ])
      | E_if_expr (bs, els) ->
          let chain = function
            | [] -> go (depth + 1) els pol
            | (c, v) :: rest ->
                cases_cross ctx (go (depth + 1) c true) (go (depth + 1) v pol)
                @ cases_cross ctx (go (depth + 1) c false) (go (depth + 1) (mk_if rest els) pol)
          in
          chain bs
      | E_membership { m_expr; m_neg; m_choices } ->
          let one_choice ch =
            match ch with
            | M_expr c -> cmp_cases ctx depth "=" m_expr c true
            | M_range (lo, hi) ->
                cases_cross ctx
                  (cmp_cases ctx depth "<=" lo m_expr true)
                  (cmp_cases ctx depth "<=" m_expr hi true)
          in
          let inside_true = List.concat_map one_choice m_choices in
          if m_neg <> pol then (inside_true |> fun cs -> if cs = [] then [ [] ] else cs)
          else
            (* negation of membership: all choices false *)
            List.fold_left (fun acc ch ->
              cases_cross ctx acc (List.concat_map (fun cs -> cs) [ neg_cases ctx depth m_expr ch ])) [ [] ] m_choices
      | E_quant _ -> [ bool_atom_constraints ctx (lin_var (atom_var ctx (key_of_expr e))) pol ]
      | E_case_expr { ce_scrut; ce_arms } ->
          let arm_cases (chs, v, _) =
            cases_cross ctx
              (choice_cases ctx depth ce_scrut chs)
              (go (depth + 1) v pol)
          in
          let cs = List.concat_map arm_cases ce_arms in
          if cs = [] then [ [] ] else cs
      | E_apply _ ->
          (match ghost_expand_expr ctx e with
           | Some rex -> go (depth + 1) rex pol
           | None -> [ bool_atom_constraints ctx (lin_of_expr ctx depth e) pol ])
      | E_attr _ | E_field _ ->
          [ bool_atom_constraints ctx (lin_of_expr ctx depth e) pol ]
      | _ -> [ bool_atom_constraints ctx (lin_of_expr ctx depth e) pol ]
  in
  go 0 e polarity

and mk_if bs els =
  match bs with
  | [] -> els
  | _ -> { els with e_node = E_if_expr (bs, els) }

and bool_atom_constraints _ctx v pol : constr list =
  let one = lin_const Z.one and zero = lin_const Z.zero in
  if pol then mk_eq v one else mk_eq v zero

and choice_cases ctx depth scrut chs =
  let one = function
    | M_expr c -> cmp_cases ctx depth "=" scrut c true
    | M_range (lo, hi) ->
        cases_cross ctx (cmp_cases ctx depth "<=" lo scrut true) (cmp_cases ctx depth "<=" scrut hi true)
  in
  let cs = List.concat_map one chs in
  if cs = [] then [ [] ] else cs

and neg_cases ctx depth m_expr = function
  | M_expr c -> cmp_cases ctx depth "=" m_expr c false
  | M_range (lo, hi) ->
      cmp_cases ctx depth "<=" lo m_expr false @ cmp_cases ctx depth "<=" m_expr hi false

and cmp_cases ctx depth op l r pol =
  let ll = lin_of_expr ctx depth l and rr = lin_of_expr ctx depth r in
  let le = mk_le ll rr and lt = mk_lt_int ll rr and ge = mk_ge ll rr and gt = mk_lt_int rr ll in
  let eq = mk_eq ll rr in
  (match op, pol with
   | "<", true -> [ [ lt ] ] | "<", false -> [ [ ge ] ]
   | "<=", true -> [ [ le ] ] | "<=", false -> [ [ gt ] ]
   | ">", true -> [ [ gt ] ] | ">", false -> [ [ le ] ]
   | ">=", true -> [ [ ge ] ] | ">=", false -> [ [ lt ] ]
   | "=", true -> [ eq ]
   | "/=", false -> [ eq ]
   | "=", false | "/=", true -> [ [ lt ]; [ gt ] ]
   | _, _ -> [ [] ])

(* ---------- witness search (verified by eval_Z) ---------- *)

let collect_expr_atoms exprs =
  let keys = ref [] in
  let consts = ref [] in
  let rec go e =
    (match e.e_node with
     | E_int z -> if not (List.mem z !consts) then consts := z :: !consts
     | E_field _ | E_apply _ | E_attr _ | E_quant _ ->
         let k = atom_key e in
         if not (List.mem k !keys) then keys := k :: !keys
     | _ -> ());
    match e.e_node with
    | E_field (b, _, _) -> go b
    | E_apply (p, args) -> go p; List.iter (fun a -> go a.arg_expr) args
    | E_qualified_agg { q_args; _ } | E_aggregate q_args -> List.iter (fun a -> go a.arg_expr) q_args
    | E_unary (_, x) -> go x
    | E_binary (_, a, b) -> go a; go b
    | E_if_expr (bs, els) -> List.iter (fun (c, v) -> go c; go v) bs; go els
    | E_case_expr { ce_scrut; ce_arms } -> go ce_scrut; List.iter (fun (_, v, _) -> go v) ce_arms
    | E_quant q ->
        (match q.q_range with Some (a, b) -> go a; go b | None -> ());
        (match q.q_coll with Some c -> go c | None -> ());
        go q.q_body
    | E_membership { m_expr; m_choices; _ } ->
        go m_expr;
        List.iter (function M_range (a, b) -> go a; go b | M_expr c -> go c) m_choices
    | E_attr { at_base; _ } -> go at_base
    | _ -> ()
  in
  List.iter go exprs;
  (!keys, !consts)

let collect_var_names exprs =
  let s = ref [] in
  let rec go e =
    (match e.e_node with E_name n -> let ln = lower n in if not (List.mem ln !s) && ln <> "true" && ln <> "false" then s := ln :: !s | _ -> ());
    match e.e_node with
    | E_binary (_, a, b) -> go a; go b
    | E_unary (_, x) -> go x
    | E_field (b, _, _) -> go b
    | E_apply (p, args) -> go p; List.iter (fun a -> go a.arg_expr) args
    | E_if_expr (bs, els) -> List.iter (fun (c, v) -> go c; go v) bs; go els
    | E_membership { m_expr; m_choices; _ } -> go m_expr; List.iter (function M_range (a, b) -> go a; go b | M_expr c -> go c) m_choices
    | E_quant q -> go q.q_body
    | E_attr { at_base; _ } -> go at_base
    | E_case_expr { ce_scrut; ce_arms } -> go ce_scrut; List.iter (fun (_, v, _) -> go v) ce_arms
    | E_qualified_agg { q_args; _ } | E_aggregate q_args -> List.iter (fun a -> go a.arg_expr) q_args
    | _ -> ()
  in
  List.iter go exprs;
  !s

let find_witness ~intervals ~hyps ~goal =
  let (atom_keys, consts) = collect_expr_atoms (hyps @ [ goal ]) in
  let var_names = collect_var_names (hyps @ [ goal ]) in
  let keys = var_names @ atom_keys in
  let base_vals = [ Z.of_int (-1); Z.zero; Z.one; Z.of_int 2 ] @ consts
    @ List.concat_map (fun c -> [ Z.sub c Z.one; Z.add c Z.one ]) consts in
  let vals_for k =
    let iv = List.assoc_opt k intervals in
    let extra =
      match iv with
      | Some (Some lo, Some hi) -> [ lo; hi; Z.sub lo Z.one; Z.add hi Z.one ]
      | Some (Some lo, None) -> [ lo; Z.sub lo Z.one; Z.add lo Z.one ]
      | Some (None, Some hi) -> [ hi; Z.sub hi Z.one; Z.add hi Z.one; Z.zero ]
      | _ -> []
    in
    let all = base_vals @ extra in
    (* dedup, keep order *)
    List.fold_left (fun acc v -> if List.exists (Z.equal v) acc then acc else acc @ [ v ]) [] all
  in
  let budget = ref 60000 in
  let rec search ks env =
    if !budget <= 0 then None
    else
      match ks with
      | [] ->
          budget := !budget - 1;
          let hyps_ok = List.for_all (fun h -> eval_bool_Z env h = Some true) hyps in
          (* The witness must also respect the interval assumptions
             the prover used (interval defs are hypotheses too):
             a candidate outside a variable's interval is not a
             counterexample under those assumptions. *)
          let ivs_ok =
            List.for_all (fun (k, v) ->
              match List.assoc_opt k intervals with
              | None -> true
              | Some (lo, hi) ->
                  (match lo with Some z -> Z.compare v z >= 0 | None -> true)
                  && (match hi with Some z -> Z.compare v z <= 0 | None -> true))
              env
          in
          if ivs_ok && hyps_ok && eval_bool_Z env goal = Some false
          then Some env else None
      | k :: rest ->
          let rec try_vals = function
            | [] -> None
            | v :: vs ->
                (match search rest ((k, v) :: env) with
                 | Some _ as r -> r
                 | None -> try_vals vs)
          in
          try_vals (vals_for k)
  in
  search keys []

(* ---------- prove_formula ---------- *)

let refine_intervals intervals hyps =
  let table = Hashtbl.create 16 in
  List.iter (fun (k, v) -> Hashtbl.replace table k v) intervals;
  let upd k f =
    let (lo, hi) = match Hashtbl.find_opt table k with Some iv -> iv | None -> (None, None) in
    Hashtbl.replace table k (f lo hi)
  in
  let upd_lo ln z =
    upd ln (fun lo hi ->
      (match lo with Some x -> (Some (Z.max x z), hi) | None -> (Some z, hi)))
  in
  let upd_hi ln z =
    upd ln (fun lo hi ->
      (match hi with Some x -> (lo, Some (Z.min x z)) | None -> (lo, Some z)))
  in
  (* [n op z] and [z op n] refine opposite bounds; strict comparisons
     shift the constant by one.  The previous version ignored [op]
     and always set lo for [n op z] / hi for [z op n], inverting
     e.g. [x <= 5] into lo=5 and corrupting every downstream proof. *)
  let consider_const op l r =
    match l.e_node, r.e_node with
    | E_name n, E_int z ->
        let ln = lower n in
        (match op with
         | "<=" -> upd_hi ln z
         | "<" -> upd_hi ln (Z.sub z Z.one)
         | ">=" -> upd_lo ln z
         | ">" -> upd_lo ln (Z.add z Z.one)
         | _ -> ())
    | E_int z, E_name n ->
        let ln = lower n in
        (match op with
         | "<=" -> upd_lo ln z
         | "<" -> upd_lo ln (Z.add z Z.one)
         | ">=" -> upd_hi ln z
         | ">" -> upd_hi ln (Z.sub z Z.one)
         | _ -> ())
    | _ -> ()
  in
  let rec conjuncts e =
    match e.e_node with
    | E_binary (("and then" | "and"), a, b) -> conjuncts a @ conjuncts b
    | _ -> [ e ]
  in
  List.iter (fun h ->
    List.iter (fun c ->
      match c.e_node with
      | E_binary (op, l, r) when List.mem op [ "<="; ">="; "<"; ">" ] ->
          consider_const op l r
      | _ -> ()) (conjuncts h)) hyps;
  Hashtbl.fold (fun k v acc -> (k, v) :: acc) table []

let rec const_int_of_expr e =
  match e.e_node with
  | E_int z -> Some z
  | E_unary ("-", { e_node = E_int z; _ }) -> Some (Z.neg z)
  | E_unary ("+", x) -> const_int_of_expr x
  | _ -> None

let mk_int_expr z sp = { e_node = E_int z; e_span = sp }
let mk_name_expr n sp = { e_node = E_name n; e_span = sp }
let mk_binary_expr op l r =
  { e_node = E_binary (op, l, r); e_span = l.e_span }

let unroll_small_quantifiers budget hyps goal =
  let rec go e =
    match e.e_node with
    | E_quant q ->
        (match q.q_range with
         | Some (lo, hi) ->
             (match const_int_of_expr lo, const_int_of_expr hi with
              | Some a, Some b ->
                  let width = Z.to_int (Z.sub b a) + 1 in
                  if width >= 1 && width <= 32 && !budget >= width then begin
                    budget := !budget - width;
                    let combine acc i =
                        let v = Z.add a (Z.of_int i) in
                        let body = subst_expr [ (lower q.q_var, mk_int_expr v e.e_span) ] q.q_body in
                        if q.q_all then mk_binary_expr "and then" acc body else mk_binary_expr "or else" acc body in
                      let init = mk_name_expr (if q.q_all then "True" else "False") e.e_span in
                      let folded = List.fold_left combine init ((let rec rng i acc = if i >= width then List.rev acc else rng (i+1) (i::acc) in rng 0 [])) in
                      (* strip trivial init via and-then semantics is handled by prover *)
                      go folded
                  end else { e with e_node = E_quant { q with q_body = go q.q_body } }
              | _ -> { e with e_node = E_quant { q with q_body = go q.q_body } })
         | None -> { e with e_node = E_quant { q with q_body = go q.q_body } })
    | E_binary (op, l, r) -> { e with e_node = E_binary (op, go l, go r) }
    | E_unary (op, x) -> { e with e_node = E_unary (op, go x) }
    | E_if_expr (bs, els) -> { e with e_node = E_if_expr (List.map (fun (c, v) -> (go c, go v)) bs, go els) }
    | E_field (b, f, sp) -> { e with e_node = E_field (go b, f, sp) }
    | E_apply (p, args) -> { e with e_node = E_apply (go p, List.map (fun a -> { a with arg_expr = go a.arg_expr }) args) }
    | E_attr a -> { e with e_node = E_attr { a with at_base = go a.at_base } }
    | other -> { e with e_node = other }
  in
  (List.map go hyps, go goal)


let interval_var_defs intervals =
  List.concat_map (fun (v, (lo, hi)) ->
    if String.contains v '.' || String.contains v '#' then []
    else
      (match lo with Some z -> [ mk_le (lin_const z) (lin_var v) ] | None -> [])
      @ (match hi with Some z -> [ mk_le (lin_var v) (lin_const z) ] | None -> []))
    intervals

let rec prove_formula_impl ?ck ?subst ~intervals ~hyps ~goal depth =
  let subst = Option.value subst ~default:[] in
  (* symbolic static-range quantifier goal first *)
  let symbolic_done =
    if depth > 2 then None
    else
      match goal.e_node with
      | E_quant { q_all = true; q_var; q_range = Some (lo, hi); q_body; _ } ->
          (match const_int_of_expr lo, const_int_of_expr hi with
           | Some a, Some b ->
               let extra =
                 [ mk_binary_expr "<=" (mk_int_expr a lo.e_span) (mk_name_expr q_var lo.e_span);
                   mk_binary_expr "<=" (mk_name_expr q_var lo.e_span) (mk_int_expr b lo.e_span) ]
               in
               let ivs = (lower q_var, (Some a, Some b)) :: intervals in
               let (st, _, _, _) = prove_formula_impl ?ck ?subst:(Some subst) ~intervals:ivs ~hyps:(hyps @ extra) ~goal:q_body (depth + 1) in
               if st = Proved then Some true else None
           | _ -> None)
      | E_quant { q_all = false; q_var; q_range = Some (lo, hi); q_body; _ } ->
          ignore (q_var, lo, hi, q_body);
          None
      | _ -> None
  in
  if symbolic_done = Some true then (Proved, false, None, false)
  else
    let budget = ref 256 in
    let (hyps, goal) = unroll_small_quantifiers budget hyps goal in
    let intervals = refine_intervals intervals hyps in
    let ctx =
      { ck; intervals; subst; var_tys = [];
        fresh = ref 0; atom_vars = Hashtbl.create 32; defs = ref []; budget = ref false }
    in
    (* collect linearisation definitions for all arithmetic subterms *)
    let rec collect e =
      ignore (lin_of_expr ctx 0 e);
      match e.e_node with
      | E_binary (_, l, r) -> collect l; collect r
      | E_unary (_, x) -> collect x
      | E_field (b, _, _) -> collect b
      | E_apply (p, args) -> collect p; List.iter (fun a -> collect a.arg_expr) args
      | E_if_expr (bs, els) -> List.iter (fun (c, v) -> collect c; collect v) bs; collect els
      | E_quant q -> collect q.q_body
      | E_membership { m_expr; m_choices; _ } ->
          collect m_expr; List.iter (function M_range (a, b) -> collect a; collect b | M_expr c -> collect c) m_choices
      | E_attr { at_base; _ } -> collect at_base
      | E_case_expr { ce_scrut; ce_arms } -> collect ce_scrut; List.iter (fun (_, v, _) -> collect v) ce_arms
      | E_qualified_agg { q_args; _ } | E_aggregate q_args -> List.iter (fun a -> collect a.arg_expr) q_args
      | _ -> ()
    in
    List.iter collect (hyps @ [ goal ]);
    let hyps_cases =
      List.fold_left (fun acc h -> cases_cross ctx acc (bool_cases ctx h true)) [ [] ] hyps
    in
    let defs = interval_var_defs intervals @ !(ctx.defs) in
    let with_defs css = List.map (fun cs -> cs @ defs) css in
    let goal_false = bool_cases ctx goal false in
    let all_cases = cases_cross ctx hyps_cases goal_false in
    let proved_r = fm_cases_unsat (with_defs all_cases) in
    let hyps_r = fm_cases_unsat (with_defs hyps_cases) in
    let budget_exceeded = !(ctx.budget) || proved_r = None in
    if proved_r = Some true then
      (Proved, hyps_r = Some true, None, budget_exceeded)
    else if proved_r = None then
      (Unproved, false, None, true)
    else
      let goal_true = bool_cases ctx goal true in
      let both_cases = cases_cross ctx hyps_cases goal_true in
      let refuted_r = fm_cases_unsat (with_defs both_cases) in
      if refuted_r = Some true && hyps_r <> Some true then
        (match find_witness ~intervals ~hyps ~goal with
         | Some wit -> (Refuted, false, Some wit, budget_exceeded)
         | None -> (Unproved, false, None, budget_exceeded))
      else
        let hint =
          match find_witness ~intervals ~hyps ~goal with
          | Some wit -> Some wit
          | None -> None
        in
        (Unproved, false, hint, budget_exceeded)

let[@warning "-16"] prove_formula ?ck ?subst ~intervals ~hyps ~goal =
  prove_formula_impl ?ck ?subst ~intervals ~hyps ~goal 0

let prove_formula_with_tys ck subst ~var_tys ~intervals ~hyps ~goal =
  (* internal variant carrying var types for boolean detection *)
  let budget = ref 256 in
  let (hyps, goal) = unroll_small_quantifiers budget hyps goal in
  let intervals = refine_intervals intervals hyps in
  let ctx =
    { ck; intervals; subst; var_tys;
      fresh = ref 0; atom_vars = Hashtbl.create 32; defs = ref []; budget = ref false }
  in
  let rec collect e =
    ignore (lin_of_expr ctx 0 e);
    match e.e_node with
    | E_binary (_, l, r) -> collect l; collect r
    | E_unary (_, x) -> collect x
    | E_field (b, _, _) -> collect b
    | E_apply (p, args) -> collect p; List.iter (fun a -> collect a.arg_expr) args
    | E_if_expr (bs, els) -> List.iter (fun (c, v) -> collect c; collect v) bs; collect els
    | E_quant q -> collect q.q_body
    | E_membership { m_expr; m_choices; _ } ->
        collect m_expr; List.iter (function M_range (a, b) -> collect a; collect b | M_expr c -> collect c) m_choices
    | E_attr { at_base; _ } -> collect at_base
    | E_case_expr { ce_scrut; ce_arms } -> collect ce_scrut; List.iter (fun (_, v, _) -> collect v) ce_arms
    | E_qualified_agg { q_args; _ } | E_aggregate q_args -> List.iter (fun a -> collect a.arg_expr) q_args
    | _ -> ()
  in
  List.iter collect (hyps @ [ goal ]);
  let hyps_cases =
    List.fold_left (fun acc h -> cases_cross ctx acc (bool_cases ctx h true)) [ [] ] hyps
  in
  let defs = interval_var_defs intervals @ !(ctx.defs) in
  let with_defs css = List.map (fun cs -> cs @ defs) css in
  let all_cases = cases_cross ctx hyps_cases (bool_cases ctx goal false) in
  let proved_r = fm_cases_unsat (with_defs all_cases) in
  let hyps_r = fm_cases_unsat (with_defs hyps_cases) in
  let budget_exceeded = !(ctx.budget) || proved_r = None in
  if proved_r = Some true then (Proved, hyps_r = Some true, None, budget_exceeded)
  else if proved_r = None then (Unproved, false, None, true)
  else
    let both_cases = cases_cross ctx hyps_cases (bool_cases ctx goal true) in
    let refuted_r = fm_cases_unsat (with_defs both_cases) in
    if refuted_r = Some true && hyps_r <> Some true then
      (match find_witness ~intervals ~hyps ~goal with
       | Some wit -> (Refuted, false, Some wit, budget_exceeded)
       | None -> (Unproved, false, None, budget_exceeded))
    else
      (Unproved, false, find_witness ~intervals ~hyps ~goal, budget_exceeded)

(* ---------- VC generation ---------- *)

let mentions_ghost ck e =
  let rec go e =
    let here =
      match e.e_node with
      | E_apply ({ e_node = E_name n; _ }, _) ->
          (match Hashtbl.find_opt ck.Ck.ck_subs (lower n) with
           | Some si when si.Ck.si_ghost ->
               (* expandable ghost calls (single return) are emittable
                  via expansion, so they do not trigger the hard error *)
               (match si.Ck.si_body with
                | Some b ->
                    (match collect_returns b.sp_body with
                     | [ _ ] -> false
                     | _ -> true)
                | None -> true)
           | _ -> false)
      | _ -> false
    in
    here ||
    (match e.e_node with
     | E_binary (_, a, b) -> go a || go b
     | E_unary (_, x) -> go x
     | E_field (b, _, _) -> go b
     | E_apply (p, args) -> go p || List.exists (fun a -> go a.arg_expr) args
     | E_if_expr (bs, els) -> List.exists (fun (c, v) -> go c || go v) bs || go els
     | E_case_expr { ce_scrut; ce_arms } -> go ce_scrut || List.exists (fun (_, v, _) -> go v) ce_arms
     | E_quant q -> go q.q_body
     | E_membership { m_expr; m_choices; _ } ->
         go m_expr || List.exists (function M_range (a, b) -> go a || go b | M_expr c -> go c) m_choices
     | E_attr { at_base; _ } -> go at_base
     | E_qualified_agg { q_args; _ } | E_aggregate q_args -> List.exists (fun a -> go a.arg_expr) q_args
     | _ -> false)
  in
  go e

let replace_old e =
  let rec go e =
    match e.e_node with
    | E_attr { at_base; at_attr; _ } when lower at_attr = "old" ->
        go at_base
    | E_binary (op, a, b) -> { e with e_node = E_binary (op, go a, go b) }
    | E_unary (op, x) -> { e with e_node = E_unary (op, go x) }
    | E_field (b, f, sp) -> { e with e_node = E_field (go b, f, sp) }
    | E_apply (p, args) -> { e with e_node = E_apply (go p, List.map (fun a -> { a with arg_expr = go a.arg_expr }) args) }
    | E_if_expr (bs, els) -> { e with e_node = E_if_expr (List.map (fun (c, v) -> (go c, go v)) bs, go els) }
    | E_attr a -> { e with e_node = E_attr { a with at_base = go a.at_base } }
    | E_quant q -> { e with e_node = E_quant { q with q_body = go q.q_body } }
    | E_membership { m_expr; m_neg; m_choices } ->
        { e with e_node = E_membership { m_expr = go m_expr; m_neg;
          m_choices = List.map (function M_range (a, b) -> M_range (go a, go b) | M_expr c -> M_expr (go c)) m_choices } }
    | E_qualified_agg { q_ty; q_args } ->
        { e with e_node = E_qualified_agg { q_ty; q_args = List.map (fun a -> { a with arg_expr = go a.arg_expr }) q_args } }
    | E_aggregate args -> { e with e_node = E_aggregate (List.map (fun a -> { a with arg_expr = go a.arg_expr }) args) }
    | E_case_expr { ce_scrut; ce_arms } ->
        { e with e_node = E_case_expr { ce_scrut = go ce_scrut;
          ce_arms = List.map (fun (chs, v, sp) -> (chs, go v, sp)) ce_arms } }
    | other -> { e with e_node = other }
  in
  go e

let replace_result sub_lower result_e e =
  let rec go e =
    match e.e_node with
    | E_attr { at_base; at_attr; _ } when lower at_attr = "result" ->
        (match at_base.e_node with
         | E_name n when lower n = sub_lower -> result_e
         | _ -> e)
    | E_binary (op, a, b) -> { e with e_node = E_binary (op, go a, go b) }
    | E_unary (op, x) -> { e with e_node = E_unary (op, go x) }
    | E_field (b, f, sp) -> { e with e_node = E_field (go b, f, sp) }
    | E_apply (p, args) -> { e with e_node = E_apply (go p, List.map (fun a -> { a with arg_expr = go a.arg_expr }) args) }
    | E_if_expr (bs, els) -> { e with e_node = E_if_expr (List.map (fun (c, v) -> (go c, go v)) bs, go els) }
    | E_attr a -> { e with e_node = E_attr { a with at_base = go a.at_base } }
    | E_quant q -> { e with e_node = E_quant { q with q_body = go q.q_body } }
    | E_membership { m_expr; m_neg; m_choices } ->
        { e with e_node = E_membership { m_expr = go m_expr; m_neg;
          m_choices = List.map (function M_range (a, b) -> M_range (go a, go b) | M_expr c -> M_expr (go c)) m_choices } }
    | E_qualified_agg { q_ty; q_args } ->
        { e with e_node = E_qualified_agg { q_ty; q_args = List.map (fun a -> { a with arg_expr = go a.arg_expr }) q_args } }
    | E_aggregate args -> { e with e_node = E_aggregate (List.map (fun a -> { a with arg_expr = go a.arg_expr }) args) }
    | E_case_expr { ce_scrut; ce_arms } ->
        { e with e_node = E_case_expr { ce_scrut = go ce_scrut;
          ce_arms = List.map (fun (chs, v, sp) -> (chs, go v, sp)) ce_arms } }
    | other -> { e with e_node = other }
  in
  go e

type gen = {
  ck : Ck.t;
  all_vcs : vc list ref;
  next_id : int ref;
  pred_aspects : (string, (klass * expr) list) Hashtbl.t;
}

type gstate = {
  tys : (string, string) Hashtbl.t;
  intervals : (string * interval) list ref;
  subst : (string * expr) list ref;
  posts : expr list ref;
  (* R1-4 state machine: roots reassigned (or havoced) on the current
     path.  Hypotheses mentioning a killed root speak about a stale
     value and are dropped in [add_vc] — but only while the kill is
     *pending* (since the last statement boundary consumed it into
     the threaded hypothesis list, R1-A7).  [kills] is the cumulative
     per-path record used by branch/loop joins; [kills_pending] is
     the path-scoped record [add_vc] filters by. *)
  kills : string list ref;
  kills_pending : string list ref;
  cur_sub : string;
  cur_si : Ck.sub_info;
  unroll_budget : int ref;
}

(* Free root names of [e] (quantifier-bound names included — an
   over-approximation is safe for kill filtering). *)
let expr_free_roots e =
  let acc = ref [] in
  let rec go e =
    (match e.e_node with
     | E_name n ->
         let ln = lower n in
         if not (List.mem ln !acc) && ln <> "true" && ln <> "false"
         then acc := ln :: !acc
     | _ -> ());
    match e.e_node with
    | E_binary (_, a, b) -> go a; go b
    | E_unary (_, x) -> go x
    | E_field (b, _, _) -> go b
    | E_apply (p, args) -> go p; List.iter (fun a -> go a.arg_expr) args
    | E_if_expr (bs, els) -> List.iter (fun (c, v) -> go c; go v) bs; go els
    | E_case_expr { ce_scrut; ce_arms } -> go ce_scrut; List.iter (fun (_, v, _) -> go v) ce_arms
    | E_quant q ->
        (match q.q_range with Some (a, b) -> go a; go b | None -> ());
        (match q.q_coll with Some c -> go c | None -> ());
        go q.q_body
    | E_membership { m_expr; m_choices; _ } ->
        go m_expr;
        List.iter (function M_range (a, b) -> go a; go b | M_expr c -> go c) m_choices
    | E_attr { at_base; _ } -> go at_base
    | E_qualified_agg { q_args; _ } | E_aggregate q_args ->
        List.iter (fun a -> go a.arg_expr) q_args
    | _ -> ()
  in
  go e;
  !acc

let filter_hyp_roots roots hyps =
  List.filter (fun h ->
    let fr = expr_free_roots h in
    not (List.exists (fun r -> List.mem r fr) roots)) hyps

let has_prefix s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

(* Clear every derived field-path interval [<root>.*] (R1-A4): a
   whole-record write/havoc invalidates all narrowed [v.<field>]
   intervals rooted at [v], including nested paths. *)
let clear_field_intervals st root =
  let prefix = root ^ "." in
  st.intervals :=
    List.filter (fun (k, _) -> not (has_prefix k prefix)) !(st.intervals)

let drop_root_paths st root =
  let prefix = root ^ "." in
  st.subst :=
    List.filter (fun (k, _) -> k <> root && not (has_prefix k prefix))
      !(st.subst)

(* Kill [root]: drop every substitution binding that mentions it
   (the store is not SSA — a stored RHS re-reads the new value),
   drop postconditions mentioning it, clear derived field-path
   intervals rooted at it (R1-A4), and record the kill.  The kill
   is path-scoped: [consume_kills] filters the hypotheses flowing
   forward at the next statement boundary and then clears the
   record, so guards learned *after* the kill stay usable
   (R1-A7) instead of being dropped by a monotone safety net. *)
let kill_root st root =
  st.subst :=
    List.filter (fun (k, v) ->
      k <> root && not (has_prefix k (root ^ "."))
      && not (List.mem root (expr_free_roots v))) !(st.subst);
  st.posts := filter_hyp_roots [ root ] !(st.posts);
  clear_field_intervals st root;
  if not (List.mem root !(st.kills)) then st.kills := root :: !(st.kills);
  if not (List.mem root !(st.kills_pending))
  then st.kills_pending := root :: !(st.kills_pending)

(* Filter [hyps] by every kill recorded since the last boundary
   and clear the kill record (path-scoped invalidation, R1-A7):
   hypotheses created after a kill speak about the new value and
   must not be dropped by an older kill of the same root. *)
let consume_kills st hyps =
  let filtered = filter_hyp_roots !(st.kills_pending) hyps in
  st.kills_pending := [];
  filtered

(* Install a fresh lexical binder [root] (loop/quantifier/local):
   remove the outer substitution (plain and field-path entries),
   derived field intervals and path hypotheses for [root] so no
   outer fact about a same-named variable can be captured by the
   binder (R1-A3).  The caller installs the binder's own type and
   interval and restores the outer binding on exit (snapshots). *)
let drop_binder st root =
  drop_root_paths st root;
  st.posts := filter_hyp_roots [ root ] !(st.posts);
  clear_field_intervals st root;
  st.intervals := List.remove_assoc root !(st.intervals)

(* After a loop binder body, restore the *outer* binding for
   [root] captured in [pre] (type, plain+field intervals,
   substitutions), undoing the binder install/removal (R1-A3). *)
let restore_binder_outer st pre root =
  let prefix = root ^ "." in
  let (pre_ivs, pre_subst, _, pre_tys, _, _) = pre in
  (match Hashtbl.find_opt pre_tys root with
   | Some ty -> Hashtbl.replace st.tys root ty
   | None -> Hashtbl.remove st.tys root);
  st.intervals :=
    List.filter (fun (k, _) -> k <> root && not (has_prefix k prefix))
      !(st.intervals);
  st.intervals :=
    List.filter_map (fun (k, v) ->
      if k = root || has_prefix k prefix then Some ((k, v)) else None)
      pre_ivs
    @ !(st.intervals);
  st.subst :=
    List.filter (fun (k, _) -> k <> root && not (has_prefix k prefix))
      !(st.subst);
  st.subst :=
    List.filter (fun (k, _) -> k = root || has_prefix k prefix) pre_subst
    @ !(st.subst)

(* Store a substitution only when the RHS does not mention the target
   itself (a self-referential RHS would re-read the new value). *)
(* Root name of an assignment/call actual, if any. *)
let rec root_name_of_expr e =
  match e.e_node with
  | E_name n -> Some (lower n)
  | E_field (b, _, _) -> root_name_of_expr b
  | _ -> None

let store_subst_safe st k e =
  if List.mem k (expr_free_roots e) then ()
  else st.subst := (k, e) :: List.remove_assoc k !(st.subst)

let snapshot st =
  let tys = Hashtbl.copy st.tys in
  (!(st.intervals), !(st.subst), !(st.posts), tys, !(st.kills),
   !(st.kills_pending))

let restore st (ivs, sb, ps, tys, kl, pend) =
  st.intervals := ivs;
  st.subst := sb;
  st.posts := ps;
  st.kills := kl;
  st.kills_pending := pend;
  Hashtbl.clear st.tys;
  Hashtbl.iter (fun k v -> Hashtbl.add st.tys k v) tys

let set_interval st k iv =
  st.intervals := (k, iv) :: List.remove_assoc k !(st.intervals)

let type_interval ck ty_lower =
  match Ck.find_type ck ty_lower with Some i -> (i.ti_lo, i.ti_hi) | None -> (None, None)

let field_intervals_for ck prefix ty_lower =
  match Ck.find_type ck ty_lower with
  | None -> []
  | Some _i ->
      let rec go prefix ty =
        match Ck.find_type ck ty with
        | None -> []
        | Some ti ->
            if ti.ti_kind = Record then
              List.concat_map (fun f ->
                let p = prefix ^ "." ^ f.fi_lower in
                (p, type_interval ck f.fi_ty_lower) :: go p f.fi_ty_lower) ti.ti_fields
            else if ti.ti_kind = Discriminated then
              List.concat_map (fun a ->
                List.concat_map (fun f ->
                  let p = prefix ^ "." ^ f.fi_lower in
                  (p, type_interval ck f.fi_ty_lower) :: go p f.fi_ty_lower) a.ai_fields) ti.ti_arms
            else []
      in
      go prefix ty_lower

(* After a whole-record write to [root] (kill already done, so
   stale [root.*] intervals are gone), install sound derived field
   intervals for the *new* value (R1-A4): per-field intervals from
   an aggregate literal, copied field intervals from a record
   variable, otherwise the declared field type intervals (the
   write itself was boundary-checked, so declared ranges hold for
   the new value whenever its runtime checks are emitted/proved). *)
let install_write_field_intervals gen st root ty value =
  let rec go prefix ty value =
    let fields_of ty =
      match Ck.find_type gen.ck ty with
      | Some i when i.ti_kind = Record -> Some i.ti_fields
      | _ -> None
    in
    (match value.e_node with
     | E_qualified_agg { q_args; _ } ->
         (match fields_of ty with
          | Some fields ->
              List.iteri (fun idx a ->
                let f =
                  match a.arg_name with
                  | Some nm -> List.find_opt (fun ff -> ff.fi_lower = lower nm) fields
                  | None -> List.nth_opt fields idx
                in
                (match f with
                 | Some f ->
                     let p = prefix ^ "." ^ f.fi_lower in
                     set_interval st p
                       (interval_of ~ck:gen.ck ~intervals:!(st.intervals)
                          a.arg_expr);
                     go p f.fi_ty_lower a.arg_expr
                 | None -> ())) q_args
          | None ->
              List.iter (fun a ->
                match a.arg_name with
                | Some nm ->
                    set_interval st (prefix ^ "." ^ lower nm)
                      (interval_of ~ck:gen.ck ~intervals:!(st.intervals)
                         a.arg_expr)
                | None -> ()) q_args)
     | E_name n ->
         let src = lower n in
         if prefix = src then
           List.iter (fun (k, v) -> set_interval st k v)
             (field_intervals_for gen.ck prefix ty)
         else
           let spref = src ^ "." in
           List.iter (fun (k, v) ->
             if has_prefix k spref then
               set_interval st (prefix ^ String.sub k (String.length src)
                                  (String.length k - String.length src)) v)
             !(st.intervals)
     | _ ->
         List.iter (fun (k, v) -> set_interval st k v)
           (field_intervals_for gen.ck prefix ty))
  in
  go root ty value

let rec type_of_expr gen st e : string =
  let ck = gen.ck in
  match e.e_node with
  | E_int _ -> "integer"
  | E_str _ | E_hex _ -> "byte_array"
  | E_name n ->
      let ln = lower n in
      (match Hashtbl.find_opt st.tys ln with
       | Some ty -> ty
       | None ->
           (match Hashtbl.find_opt ck.Ck.ck_consts ln with
            | Some ty -> ty
            | None ->
                if ln = "true" || ln = "false" then "boolean"
                else if is_atom ln && not (List.exists (fun (a, _, _) -> a = ln) ledger_atoms) then
                  (match atom_type_lower ln with Some t -> t | None -> "unknown")
                else if List.exists (fun (a, _, _) -> a = ln) ledger_atoms then
                  (match atom_type_lower ln with Some t -> "list_of_" ^ t | None -> "unknown")
                else
                  let found = ref None in
                  Hashtbl.iter (fun tl (i : Spada_prelude.type_info) ->
                    if List.exists (fun (ll, _, _) -> ll = ln) i.ti_enum_lits then found := Some tl) ck.Ck.ck_types;
                  (match !found with Some tl -> tl | None -> "unknown")))
  | E_field (b, fname, _) ->
      let bty = type_of_expr gen st b in
      let fl = lower fname in
      (match Ck.find_type ck bty with
       | Some i when i.ti_kind = Record ->
           (match List.find_opt (fun f -> f.fi_lower = fl) i.ti_fields with
            | Some f -> f.fi_ty_lower | None -> "unknown")
       | Some i when i.ti_kind = Discriminated ->
           (match i.ti_disc with
            | Some (dn, dty) when dn = fl -> dty
            | _ ->
                let all = List.concat (i.ti_common :: List.map (fun a -> a.ai_fields) i.ti_arms) in
                (match List.find_opt (fun f -> f.fi_lower = fl) all with
                 | Some f -> f.fi_ty_lower | None -> "unknown"))
       | _ ->
           (match bty with
            | "tx_out" ->
                (match fl with "payment_pkh" -> "pub_key_hash" | "script_hash" -> "script_hash" | "lovelace" -> "lovelace" | _ -> "unknown")
            | "tx_in" -> (match fl with "out" -> "tx_out" | _ -> "opaque_data")
            | "validity_range" -> "posix_time"
            | "mint_entry" ->
                (match fl with "policy" -> "policy_id" | "token" -> "asset_name" | "quantity" -> "integer" | _ -> "unknown")
            | _ -> "unknown"))
  | E_unary (op, x) -> if op = "not" then "boolean" else type_of_expr gen st x
  | E_binary (op, l, r) ->
      (match op with
       | "and" | "or" | "xor" | "and then" | "or else" | "<" | "<=" | ">" | ">=" | "=" | "/=" -> "boolean"
       | "&" -> "byte_array"
       | "+" | "-" -> let lt = type_of_expr gen st l in if lt = "integer" then type_of_expr gen st r else lt
       | _ -> let lt = type_of_expr gen st l in if lt = "integer" then type_of_expr gen st r else lt)
  | E_membership _ | E_quant _ -> "boolean"
  | E_if_expr (_, els) -> type_of_expr gen st els
  | E_case_expr { ce_arms; _ } ->
      (match ce_arms with (_, v, _) :: _ -> type_of_expr gen st v | [] -> "unknown")
  | E_apply (prefix, args) -> type_apply gen st prefix args
  | E_qualified_agg { q_ty; _ } -> lower q_ty.tn_name
  | E_aggregate args ->
      (match args with a :: _ -> type_of_expr gen st a.arg_expr | [] -> "unknown")
  | E_attr { at_base; at_attr; _ } ->
      let la = lower at_attr in
      if la = "old" then type_of_expr gen st at_base
      else if la = "result" then Option.value st.cur_si.Ck.si_return ~default:"unknown"
      else if la = "first" || la = "last" || la = "min" || la = "max" then
        (match at_base.e_node with E_name n -> lower n | _ -> type_of_expr gen st at_base)
      else if la = "valid" then "boolean"
      else if la = "length" then "integer"
      else "unknown"

and type_apply gen st prefix args =
  let ck = gen.ck in
  match prefix.e_node with
  | E_name n ->
      let ln = lower n in
      if ln = "hex" then "byte_array"
      else if Ck.find_type ck ln <> None then ln
      else
        (match Hashtbl.find_opt ck.Ck.ck_subs ln with
         | Some si -> Option.value si.Ck.si_return ~default:"unknown"
         | None ->
             (match find_builtin ln with
              | Some b -> b.b_return
              | None ->
                  let pty =
                    (match Hashtbl.find_opt st.tys ln with
                     | Some t -> t
                     | None -> type_of_expr gen st prefix)
                  in
                  elem_type_of ck pty))
  | _ ->
      let pty = type_of_expr gen st prefix in
      ignore args;
      elem_type_of ck pty

and elem_type_of ck pty =
  if String.length pty >= 8 && String.sub pty 0 8 = "list_of_" then String.sub pty 8 (String.length pty - 8)
  else
    (match Ck.find_type ck pty with
     | Some i when i.ti_kind = Array_ty -> Option.value i.ti_elem_lower ~default:"unknown"
     | _ -> if pty = "byte_array" then "integer" else "unknown")

let add_vc gen ~klass ~sub ~span ~key ~hyps ~goal ~st ~ghost =
  let goal_str = Spada_pp.pp_expr 0 goal in
  (* R1-4a safety net, path-scoped (R1-A7): hypotheses mentioning
     a root killed *since the last statement boundary* speak about
     a stale value and are dropped; kills already consumed into
     the threaded hypotheses no longer filter (guards learned
     after reassignment stay usable). *)
  let hyps = filter_hyp_roots !(st.kills_pending) hyps in
  (* Deduplicate only VCs with identical (key, goal, hypotheses,
     program point, interval/substitution state).  The same check
     site reached under different path conditions (e.g. one guarded
     branch, one unguarded) must keep a VC per distinct state:
     deduping on the key alone let a proved path suppress an
     unproved path's VC, and erasure then dropped the runtime check
     on the unproved path (R1-4f). *)
  let hyps_str =
    String.concat "\x00" (List.map (fun h -> key_of_expr h) hyps)
  in
  let iv_fp =
    let items =
      List.map (fun (k, (lo, hi)) ->
        k ^ "=" ^ (match lo with Some z -> Z.to_string z | None -> "-inf")
        ^ ".." ^ (match hi with Some z -> Z.to_string z | None -> "+inf"))
        !(st.intervals)
    in
    String.concat "," (List.sort String.compare items)
  in
  let subst_fp =
    let items =
      List.map (fun (k, v) -> k ^ "->" ^ key_of_expr v) !(st.subst)
    in
    String.concat "," (List.sort String.compare items)
  in
  let dedup_key =
    key ^ "\x00" ^ goal_str ^ "\x00" ^ hyps_str ^ "\x00" ^ sub
    ^ "\x00" ^ string_of_int span.D.line_start ^ ":" ^ string_of_int span.D.col_start
    ^ "\x00" ^ iv_fp ^ "\x00" ^ subst_fp
  in
  match List.find_opt
          (fun (v : vc) ->
            v.vc_key = key && v.vc_goal = goal_str
            && v.vc_dedup_key = dedup_key)
          !(gen.all_vcs) with
  | Some existing -> existing
  | None ->
      let ivs = !(st.intervals) in
      let tys = Hashtbl.fold (fun k v acc -> (k, v) :: acc) st.tys [] in
      let (status, unreachable, wit, budget) =
        prove_formula_with_tys (Some gen.ck) !(st.subst) ~var_tys:tys ~intervals:ivs ~hyps ~goal
      in
      incr gen.next_id;
      let vc =
        { vc_id = !(gen.next_id); vc_klass = klass; vc_sub = sub; vc_span = span;
          vc_key = key; vc_status = status; vc_unreachable = unreachable;
          vc_mentions_ghost = ghost; vc_budget_exceeded = budget;
          vc_counterexample = wit; vc_goal = goal_str;
          vc_dedup_key = dedup_key }
      in
      gen.all_vcs := vc :: !(gen.all_vcs);
      vc

let mk_range_goal gen ty_lower e =
  match Ck.find_type gen.ck ty_lower with
  | None -> None
  | Some i ->
      let parts = ref [] in
      (match i.ti_lo with
       | Some lo -> parts := mk_binary_expr ">=" e (mk_int_expr lo e.e_span) :: !parts
       | None -> ());
      (match i.ti_hi with
       | Some hi -> parts := mk_binary_expr "<=" e (mk_int_expr hi e.e_span) :: !parts
       | None -> ());
      (match !parts with
       | [] -> None
       | p :: rest ->
           Some (List.fold_left (fun acc x -> mk_binary_expr "and then" acc x) p rest))

let free_names e =
  let bound = ref [] in
  let acc = ref [] in
  let rec go e =
    (match e.e_node with
     | E_name n -> let ln = lower n in if not (List.mem ln !bound) && not (List.mem ln !acc) then acc := ln :: !acc
     | _ -> ());
    match e.e_node with
    | E_binary (_, a, b) -> go a; go b
    | E_unary (_, x) -> go x
    | E_field (b, _, _) -> go b
    | E_apply (p, args) -> go p; List.iter (fun a -> go a.arg_expr) args
    | E_if_expr (bs, els) -> List.iter (fun (c, v) -> go c; go v) bs; go els
    | E_quant q ->
        bound := lower q.q_var :: !bound;
        go q.q_body;
        bound := List.tl !bound
    | E_membership { m_expr; m_choices; _ } ->
        go m_expr; List.iter (function M_range (a, b) -> go a; go b | M_expr c -> go c) m_choices
    | E_attr { at_base; _ } -> go at_base
    | E_qualified_agg { q_args; _ } | E_aggregate q_args -> List.iter (fun a -> go a.arg_expr) q_args
    | E_case_expr { ce_scrut; ce_arms } -> go ce_scrut; List.iter (fun (_, v, _) -> go v) ce_arms
    | _ -> ()
  in
  go e;
  List.rev !acc

let boundary_vcs gen st ~hyps ~sub ~ty_lower ~value ~span ~ghost ~do_range =
  if do_range then
    (match mk_range_goal gen ty_lower value with
     | Some goal ->
         ignore (add_vc gen ~klass:Range ~sub ~span ~key:(range_key ty_lower value)
                   ~hyps ~goal ~st ~ghost)
     | None -> ());
  (* predicate aspects on this type and its base chain *)
  let rec chain ty =
    match Ck.find_type gen.ck ty with
    | None -> []
    | Some i ->
        ty :: (match i.ti_base_lower with Some b when b <> ty -> chain b | _ -> [])
  in
  List.iter (fun ty ->
    match Hashtbl.find_opt gen.pred_aspects ty with
    | None -> ()
    | Some preds ->
        List.iter (fun (klass, pexpr) ->
          let binder =
            List.find_opt (fun n ->
              not (Hashtbl.mem st.tys n)
              && not (Hashtbl.mem gen.ck.Ck.ck_subs n)
              && (match List.assoc_opt n [ ("integer", ()); ("natural", ()) ] with Some _ -> false | None -> true)
              && Option.is_none (find_builtin n)
              && (match Ck.find_type gen.ck n with Some _ -> false | None -> true)
              && not (Hashtbl.mem gen.ck.Ck.ck_consts n)) (free_names pexpr)
          in
          (match binder with
           | Some b ->
               let goal = subst_expr [ (b, value) ] pexpr in
               ignore (add_vc gen ~klass ~sub ~span ~key:(pred_key klass ty_lower value)
                         ~hyps ~goal ~st ~ghost:(ghost || mentions_ghost gen.ck goal))
           | None -> ())) preds) (chain ty_lower)

let mk_field_expr base fname sp =
  { e_node = E_field (base, fname, sp); e_span = sp }

let rec ingress_vcs_for_type gen st ~sub ~param_lower ~ty_lower ~base_expr ~path ~hyps ~seen =
  if seen > 16 then ()
  else
    match Ck.find_type gen.ck ty_lower with
    | None -> ()
    | Some i ->
        let ghost = false in
        (* hash length *)
        (match hash_len ty_lower with
         | Some want ->
             let goal =
               mk_binary_expr "=" { e_node = E_attr { at_base = base_expr; at_attr = "Length"; at_span = base_expr.e_span }; e_span = base_expr.e_span }
                 (mk_int_expr (Z.of_int want) base_expr.e_span)
             in
             ignore (add_vc gen ~klass:Ingress ~sub ~span:base_expr.e_span
                       ~key:(ingress_key param_lower (path ^ ":length")) ~hyps ~goal ~st ~ghost)
         | None -> ());
        (match i.ti_kind with
         | Scalar ->
             (match mk_range_goal gen ty_lower base_expr with
              | Some goal ->
                  ignore (add_vc gen ~klass:Ingress ~sub ~span:base_expr.e_span
                            ~key:(ingress_key param_lower (path ^ ":range")) ~hyps ~goal ~st ~ghost)
              | None -> ());
             (* predicates at ingress *)
             boundary_vcs gen st ~hyps ~sub ~ty_lower ~value:base_expr ~span:base_expr.e_span ~ghost ~do_range:false
         | Record ->
             List.iter (fun f ->
               let fe = mk_field_expr base_expr f.fi_name base_expr.e_span in
               ingress_vcs_for_type gen st ~sub ~param_lower ~ty_lower:f.fi_ty_lower ~base_expr:fe
                 ~path:(path ^ "." ^ f.fi_lower) ~hyps ~seen:(seen + 1)) i.ti_fields
         | Discriminated ->
             let (dn, _) = match i.ti_disc with Some x -> x | None -> ("kind", "") in
             (* discriminant-tag validity (R1-A5): the tag must be
                one of the arm tags *)
             (match i.ti_arms with
              | [] -> ()
              | arms ->
                  let tags = List.map (fun a -> a.ai_tag) arms in
                  let lo = List.fold_left min (List.hd tags) tags in
                  let hi = List.fold_left max (List.hd tags) tags in
                  let dexp = mk_field_expr base_expr dn base_expr.e_span in
                  let goal =
                    mk_binary_expr "and then"
                      (mk_binary_expr ">=" dexp (mk_int_expr (Z.of_int lo) base_expr.e_span))
                      (mk_binary_expr "<=" dexp (mk_int_expr (Z.of_int hi) base_expr.e_span))
                  in
                  ignore (add_vc gen ~klass:Ingress ~sub ~span:base_expr.e_span
                            ~key:(ingress_key param_lower (path ^ ":tag")) ~hyps ~goal ~st ~ghost));
             List.iter (fun f ->
               let fe = mk_field_expr base_expr f.fi_name base_expr.e_span in
               ingress_vcs_for_type gen st ~sub ~param_lower ~ty_lower:f.fi_ty_lower ~base_expr:fe
                 ~path:(path ^ "." ^ f.fi_lower) ~hyps ~seen:(seen + 1)) i.ti_common;
             List.iter (fun arm ->
               let guard =
                 mk_binary_expr "="
                   (mk_field_expr base_expr dn base_expr.e_span)
                   (mk_name_expr arm.ai_name base_expr.e_span)
               in
               List.iter (fun f ->
                 (* only arm-specific fields (not common) *)
                 if not (List.exists (fun cf -> cf.fi_lower = f.fi_lower) i.ti_common) then begin
                   let fe = mk_field_expr base_expr f.fi_name base_expr.e_span in
                   ingress_vcs_for_type gen st ~sub ~param_lower ~ty_lower:f.fi_ty_lower ~base_expr:fe
                     ~path:(path ^ "." ^ f.fi_lower ^ "@" ^ arm.ai_lower) ~hyps:(guard :: hyps) ~seen:(seen + 1)
                 end) arm.ai_fields) i.ti_arms
         | Array_ty ->
             (* Constrained-array ingress length (R2 P1-13): a
                fully-bounded index range fixes the exact length. *)
             (match i.ti_index_lo, i.ti_index_hi with
              | Some lo, Some hi ->
                  let want = Z.add (Z.sub hi lo) Z.one in
                  let goal =
                    mk_binary_expr "="
                      { e_node = E_attr { at_base = base_expr; at_attr = "Length"; at_span = base_expr.e_span }; e_span = base_expr.e_span }
                      (mk_int_expr want base_expr.e_span)
                  in
                  ignore (add_vc gen ~klass:Ingress ~sub ~span:base_expr.e_span
                            ~key:(ingress_key param_lower (path ^ ":length")) ~hyps ~goal ~st ~ghost)
              | _ -> ());
             (* per-element ingress (R1-A5): recurse on a synthetic
                element under [<path>:elem] so lowering element
                checks share these keys *)
             (match i.ti_elem_lower with
              | Some ety ->
                  ingress_vcs_for_type gen st ~sub ~param_lower ~ty_lower:ety
                    ~base_expr:(mk_name_expr "$elem" base_expr.e_span)
                    ~path:(path ^ ":elem") ~hyps ~seen:(seen + 1)
              | None -> ())
         | Enum ->
             (* enum tag validity (R1-A5) *)
             (match i.ti_enum_lits with
              | [] -> ()
              | lits ->
                  let tags = List.map (fun (_, _, tg) -> tg) lits in
                  let lo = List.fold_left min (List.hd tags) tags in
                  let hi = List.fold_left max (List.hd tags) tags in
                  let goal =
                    mk_binary_expr "and then"
                      (mk_binary_expr ">=" base_expr (mk_int_expr (Z.of_int lo) base_expr.e_span))
                      (mk_binary_expr "<=" base_expr (mk_int_expr (Z.of_int hi) base_expr.e_span))
                  in
                  ignore (add_vc gen ~klass:Ingress ~sub ~span:base_expr.e_span
                            ~key:(ingress_key param_lower (path ^ ":tag")) ~hyps ~goal ~st ~ghost)))

let map_actuals si_params args =
  let pos = ref 0 in
  let filled = ref [] in
  List.iter (fun a ->
    let target =
      match a.arg_name with
      | Some nm -> Some (lower nm)
      | None ->
          (match List.nth_opt si_params !pos with
           | Some (pn, _, _) -> incr pos; Some (lower pn)
           | None -> None)
    in
    match target with Some tl -> filled := (tl, a) :: !filled | None -> ()) args;
  List.rev !filled

let not_expr e = { e with e_node = E_unary ("not", e) }

let choice_holds_expr scrut choices =
  let one = function
    | M_expr c -> mk_binary_expr "=" scrut c
    | M_range (lo, hi) ->
        mk_binary_expr "and then" (mk_binary_expr "<=" lo scrut) (mk_binary_expr "<=" scrut hi)
  in
  match List.map one choices with
  | [] -> mk_name_expr "False" scrut.e_span
  | p :: rest -> List.fold_left (fun acc x -> mk_binary_expr "or else" acc x) p rest

let eff_hyps st hyps = hyps @ !(st.posts)

let rec walk_expr gen st e hyps =
  let eff = eff_hyps st hyps in
  let ghost_here = st.cur_si.Ck.si_ghost || mentions_ghost gen.ck e in
  match e.e_node with
  | E_binary (op, l, r) ->
      if op = "/" || op = "rem" || op = "mod" then begin
        walk_expr gen st l hyps;
        walk_expr gen st r hyps;
        let goal = mk_binary_expr "/=" r (mk_int_expr Z.one r.e_span) in
        (* divisor != 0 expressed as r - 1 /= 0 is wrong; use r /= 0 directly *)
        let goal = { goal with e_node = E_binary ("/=", r, mk_int_expr Z.zero r.e_span) } in
        ignore (add_vc gen ~klass:Div0 ~sub:st.cur_sub ~span:e.e_span
                  ~key:(div0_key e.e_span r) ~hyps:eff ~goal ~st ~ghost:ghost_here)
      end
      else if op = "**" then begin
        walk_expr gen st l hyps;
        walk_expr gen st r hyps;
        (* Integer exponentiation requires exponent >= 0; a negative
           exponent is a runtime trap, never silently 1. *)
        let goal = mk_binary_expr ">=" r (mk_int_expr Z.zero r.e_span) in
        ignore (add_vc gen ~klass:Pow ~sub:st.cur_sub ~span:e.e_span
                  ~key:(pow_key e.e_span r) ~hyps:eff ~goal ~st
                  ~ghost:ghost_here)
      end
      else if op = "and then" then begin
        walk_expr gen st l hyps;
        walk_expr gen st r (eff_hyps st hyps @ [ l ])
      end else if op = "or else" then begin
        walk_expr gen st l hyps;
        walk_expr gen st r (eff_hyps st hyps @ [ not_expr l ])
      end else begin
        walk_expr gen st l hyps;
        walk_expr gen st r hyps
      end
  | E_unary (_, x) -> walk_expr gen st x hyps
  | E_field (b, f, _fsp) ->
      walk_expr gen st b hyps;
      let bty = type_of_expr gen st b in
      (match Ck.find_type gen.ck bty with
       | Some i when i.ti_kind = Discriminated ->
           let fl = lower f in
           (match i.ti_disc with
            | Some (dn, _dty) when dn = fl -> ()
            | _ ->
                if List.exists (fun ff -> ff.fi_lower = fl) i.ti_common then ()
                else
                  (match List.find_opt (fun a -> List.exists (fun ff -> ff.fi_lower = fl) a.ai_fields) i.ti_arms with
                   | Some arm ->
                       let (dn, _) = match i.ti_disc with Some x -> x | None -> ("kind", "") in
                       let goal =
                         mk_binary_expr "="
                           { e_node = E_field (b, dn, e.e_span); e_span = e.e_span }
                           (mk_name_expr arm.ai_name e.e_span)
                       in
                       ignore (add_vc gen ~klass:Discriminant ~sub:st.cur_sub ~span:e.e_span
                                 ~key:(discrim_key b (fl, arm.ai_lower)) ~hyps:eff ~goal ~st ~ghost:ghost_here)
                   | None -> ()))
       | _ -> ())
  | E_attr { at_base; _ } -> walk_expr gen st at_base hyps
  | E_if_expr (bs, els) ->
      let negs = ref [] in
      List.iter (fun (c, v) ->
        walk_expr gen st c hyps;
        walk_expr gen st v (eff_hyps st hyps @ !negs @ [ c ]);
        negs := !negs @ [ not_expr c ]) bs;
      walk_expr gen st els (eff_hyps st hyps @ !negs)
  | E_case_expr { ce_scrut; ce_arms } ->
      walk_expr gen st ce_scrut hyps;
      let prev = ref [] in
      List.iter (fun (chs, v, _) ->
        let guard = choice_holds_expr ce_scrut chs in
        walk_expr gen st v (eff_hyps st hyps @ [ guard ]);
        prev := !prev @ [ guard ]) ce_arms;
      ignore prev
  | E_membership { m_expr; m_choices; _ } ->
      walk_expr gen st m_expr hyps;
      List.iter (function
        | M_range (a, b) -> walk_expr gen st a hyps; walk_expr gen st b hyps
        | M_expr c -> walk_expr gen st c hyps) m_choices
  | E_quant q ->
      (match q.q_range with
       | Some (lo, hi) ->
           walk_expr gen st lo hyps;
           walk_expr gen st hi hyps;
           let snap = snapshot st in
           drop_binder st (lower q.q_var);
           Hashtbl.replace st.tys (lower q.q_var) "integer";
           let iv = hull (interval_of ~ck:gen.ck ~intervals:!(st.intervals) lo)
                          (interval_of ~ck:gen.ck ~intervals:!(st.intervals) hi) in
           set_interval st (lower q.q_var) iv;
           (* symbolic range assumption for well-formedness of the body *)
           let rhyp =
             mk_binary_expr "and then" (mk_binary_expr "<=" lo (mk_name_expr q.q_var lo.e_span))
               (mk_binary_expr "<=" (mk_name_expr q.q_var lo.e_span) hi)
           in
           walk_expr gen st q.q_body
             (filter_hyp_roots [ lower q.q_var ] (eff_hyps st hyps) @ [ rhyp ]);
           restore st snap
       | None ->
           (match q.q_coll with Some c -> walk_expr gen st c hyps | None -> ());
           let snap = snapshot st in
           let ety =
             match q.q_coll with
             | Some ({ e_node = E_name n; _ }) when List.exists (fun (a, _, _) -> a = lower n) ledger_atoms ->
                 (match atom_type_lower (lower n) with Some t -> t | None -> "unknown")
             | Some c -> elem_type_of gen.ck (type_of_expr gen st c)
             | None -> "unknown"
           in
           drop_binder st (lower q.q_var);
           Hashtbl.replace st.tys (lower q.q_var) ety;
           set_interval st (lower q.q_var) (type_interval gen.ck ety);
           List.iter (fun (k, v) -> set_interval st k v)
             (field_intervals_for gen.ck (lower q.q_var) ety);
           walk_expr gen st q.q_body
             (filter_hyp_roots [ lower q.q_var ] (eff_hyps st hyps));
           restore st snap)
  | E_apply (prefix, args) -> walk_apply gen st prefix args e hyps eff ghost_here
  | E_qualified_agg { q_ty; q_args } ->
      let ty_lower = lower q_ty.tn_name in
      (match Ck.find_type gen.ck ty_lower with
       | Some i when i.ti_kind = Record ->
           List.iteri (fun idx a ->
             walk_expr gen st a.arg_expr hyps;
             let f =
               match a.arg_name with
               | Some nm -> List.find_opt (fun ff -> ff.fi_lower = lower nm) i.ti_fields
               | None -> List.nth_opt i.ti_fields idx
             in
             (match f with
              | Some f ->
                  boundary_vcs gen st ~hyps:eff ~sub:st.cur_sub ~ty_lower:f.fi_ty_lower
                    ~value:a.arg_expr ~span:a.arg_span ~ghost:ghost_here ~do_range:true
              | None -> ())) q_args
       | Some i when i.ti_kind = Discriminated ->
           let dn = match i.ti_disc with Some (d, _) -> d | None -> "" in
           let disc_arg = List.find_opt (fun a -> (match a.arg_name with Some nm -> lower nm = dn | None -> false)) q_args in
           let arm =
             match disc_arg with
             | Some da ->
                 (match da.arg_expr.e_node with
                  | E_name lit -> List.find_opt (fun arm -> arm.ai_lower = lower lit) i.ti_arms
                  | _ -> None)
             | None -> None
           in
           List.iter (fun a ->
             walk_expr gen st a.arg_expr hyps;
             (match a.arg_name, arm with
              | Some nm, Some arm ->
                  (match List.find_opt (fun ff -> ff.fi_lower = lower nm) arm.ai_fields with
                   | Some f ->
                       boundary_vcs gen st ~hyps:eff ~sub:st.cur_sub ~ty_lower:f.fi_ty_lower
                         ~value:a.arg_expr ~span:a.arg_span ~ghost:ghost_here ~do_range:true
                   | None -> ())
              | _ -> ())) q_args
       | _ -> List.iter (fun a -> walk_expr gen st a.arg_expr hyps) q_args)
  | E_aggregate args -> List.iter (fun a -> walk_expr gen st a.arg_expr hyps) args
  | _ -> ()

and walk_apply gen st prefix args whole hyps eff ghost_here =
  match prefix.e_node with
  | E_name n ->
      let ln = lower n in
      if ln = "hex" then List.iter (fun a -> walk_expr gen st a.arg_expr hyps) args
      else if (match Ck.find_type gen.ck ln with Some _ -> true | None -> false) then (
        (* (1) explicit conversion *)
        List.iter (fun a -> walk_expr gen st a.arg_expr hyps) args;
        (match args with
         | [ a ] ->
             boundary_vcs gen st ~hyps:eff ~sub:st.cur_sub ~ty_lower:ln ~value:a.arg_expr
               ~span:whole.e_span ~ghost:ghost_here ~do_range:true;
             (* Opaque-decode ingress (R1-A5): composite conversions
                generate per-field/tag/element ingress VCs keyed by
                the argument expression, matching the deep checks
                the lowering emits on [DecodeData]; with empty
                hypotheses over attacker-controlled data these stay
                UNPROVED, so the checks are emitted even in
                [Erase_proven]. *)
             (match Ck.find_type gen.ck ln with
              | Some i when List.mem i.ti_kind
                              [ Record; Discriminated; Enum; Array_ty ] ->
                  ingress_vcs_for_type gen st ~sub:st.cur_sub
                    ~param_lower:(key_of_expr a.arg_expr) ~ty_lower:ln
                    ~base_expr:a.arg_expr
                    ~path:(key_of_expr a.arg_expr) ~hyps:[] ~seen:0
              | _ -> ())
         | _ -> ()))
      else if Hashtbl.mem gen.ck.Ck.ck_subs ln || Option.is_some (find_builtin ln) then (
        (* (2) subprogram call *)
        List.iter (fun a -> walk_expr gen st a.arg_expr hyps) args;
        let (params, ghost_fn) =
          match Hashtbl.find_opt gen.ck.Ck.ck_subs ln with
          | Some si -> (Some si, si.Ck.si_ghost)
          | None -> (None, false)
        in
        (match params with
         | Some si ->
             let mapped = map_actuals si.Ck.si_params args in
             List.iter (fun (pl, a) ->
               let pty =
                 match List.find_opt (fun (pn, _, _) -> lower pn = pl) si.Ck.si_params with
                 | Some (_, t, m) -> Some (t, m) | None -> None
               in
               match pty with
               | Some (pty, mode) when mode <> Out ->
                   boundary_vcs gen st ~hyps:(eff_hyps st hyps) ~sub:st.cur_sub ~ty_lower:pty
                     ~value:a.arg_expr ~span:a.arg_span
                     ~ghost:(ghost_here || ghost_fn) ~do_range:true
               | _ -> ()) mapped;
             List.iter (fun (pn, pty, mode) ->
               let pl = lower pn in
               if mode <> Out
                  && not (List.exists (fun (mpl, _) -> mpl = pl) mapped) then
                 (match Ck.param_default gen.ck ln pl with
                  | Some d ->
                      boundary_vcs gen st ~hyps:(eff_hyps st hyps) ~sub:st.cur_sub
                        ~ty_lower:pty ~value:d ~span:whole.e_span
                        ~ghost:(ghost_here || ghost_fn) ~do_range:true
                  | None -> ())) si.Ck.si_params;
             (* callee Pre VC *)
             (match Ck.aspect_expr si.Ck.si_aspects "pre" with
              | Some (A_expr pre) ->
                  let subst =
                    List.map (fun (pl, a) -> (pl, a.arg_expr)) mapped
                    @ List.filter_map (fun (pn, _, _) ->
                        let pl = lower pn in
                        if List.exists (fun (mpl, _) -> mpl = pl) mapped then None
                        else (match Ck.param_default gen.ck ln pl with
                              | Some d -> Some (pl, d)
                              | None -> None)) si.Ck.si_params
                  in
                  let goal = subst_expr subst (replace_old pre) in
                  ignore (add_vc gen ~klass:Pre ~sub:st.cur_sub ~span:whole.e_span
                            ~key:(pre_key ln st.cur_sub) ~hyps:(eff_hyps st hyps) ~goal ~st
                            ~ghost:(ghost_here || ghost_fn || mentions_ghost gen.ck goal))
              | _ -> ());
             (* Out/in-out actuals are modified by the call: kill
                their roots before the callee Post is installed as a
                hypothesis about the post-call values (R1-4a). *)
             List.iter (fun (pl, a) ->
               let pty =
                 match List.find_opt (fun (pn, _, _) -> lower pn = pl) si.Ck.si_params with
                 | Some (_, t, m) -> Some (t, m) | None -> None
               in
               match pty with
               | Some (pty, (Out | InOut)) ->
                   (match root_name_of_expr a.arg_expr with
                    | Some rn ->
                        kill_root st rn;
                        set_interval st rn (type_interval gen.ck pty)
                    | None -> ())
               | _ -> ()) mapped;
             (* callee Post becomes a path hypothesis *)
             (match Ck.aspect_expr si.Ck.si_aspects "post" with
              | Some (A_expr post) ->
                  let subst = List.map (fun (pl, a) -> (pl, a.arg_expr)) mapped in
                  let post' = replace_result ln whole (replace_old post) in
                  let post'' = subst_expr subst post' in
                  st.posts := !(st.posts) @ [ post'' ]
              | _ -> ())
         | None -> ()))
      else (
        (* (3) indexing *)
        List.iter (fun a -> walk_expr gen st a.arg_expr hyps) args;
        let pty = type_of_expr gen st prefix in
        let index_ty =
          match Ck.find_type gen.ck pty with
          | Some i when i.ti_kind = Array_ty -> i.ti_base_lower
          | _ -> None
        in
        (match index_ty, args with
         | Some ity, a :: _ ->
             boundary_vcs gen st ~hyps:eff ~sub:st.cur_sub ~ty_lower:ity ~value:a.arg_expr
               ~span:a.arg_span ~ghost:ghost_here ~do_range:true;
             (* declared array index bounds (array (T range lo..hi))
                are checked in addition to the index type's own range *)
             (match Ck.find_type gen.ck pty with
              | Some i when i.ti_kind = Array_ty
                            && (i.ti_index_lo <> None || i.ti_index_hi <> None) ->
                  let parts = ref [] in
                  (match i.ti_index_lo with
                   | Some lo ->
                       parts :=
                         mk_binary_expr ">=" a.arg_expr
                           (mk_int_expr lo a.arg_expr.e_span) :: !parts
                   | None -> ());
                  (match i.ti_index_hi with
                   | Some hi ->
                       parts :=
                         mk_binary_expr "<=" a.arg_expr
                           (mk_int_expr hi a.arg_expr.e_span) :: !parts
                   | None -> ());
                  (match !parts with
                   | [] -> ()
                   | p :: rest ->
                       let goal =
                         List.fold_left
                           (fun acc x -> mk_binary_expr "and then" acc x)
                           p rest
                       in
                       ignore
                         (add_vc gen ~klass:Range ~sub:st.cur_sub
                            ~span:a.arg_span
                            ~key:(range_key ity a.arg_expr)
                            ~hyps:eff ~goal ~st ~ghost:ghost_here))
              | _ -> ())
         | _ -> ()))
  | _ ->
      walk_expr gen st prefix hyps;
      List.iter (fun a -> walk_expr gen st a.arg_expr hyps) args

let merge_states st pre snaps =
  (* intervals: hull of all; subst: entries identical in every snap *)
  let all_tables = pre :: snaps in
  let keys = List.fold_left (fun acc (ivs, _, _, _, _, _) -> List.fold_left (fun a (k, _) -> if List.mem_assoc k a then a else (k, ()) :: a) acc ivs) [] all_tables in
  let new_ivs =
    List.filter_map (fun k ->
      let ivs = List.filter_map (fun (ivs, _, _, _, _, _) -> List.assoc_opt k ivs) all_tables in
      (* A key missing on any incoming path was cleared/havoced
         there (R1-A4): widen to the full line instead of hulling
         only the paths that kept a narrow interval. *)
      if List.length ivs < List.length all_tables then
        Some (k, full_interval)
      else
        (match ivs with
         | [] -> None
         | iv :: rest -> Some (k, List.fold_left hull iv rest))) (List.map fst keys)
  in
  let subst_keys =
    List.fold_left (fun acc (_, sb, _, _, _, _) -> List.fold_left (fun a (k, v) -> if List.exists (fun (kk, vv) -> kk = k && key_of_expr vv = key_of_expr v) a then a else (k, v) :: a) [] sb |> fun _ -> acc) [] all_tables
  in
  ignore subst_keys;
  let common_subst =
    match all_tables with
    | (_, sb0, _, _, _, _) :: _ ->
        List.filter (fun (k, v) ->
          List.for_all (fun (_, sb, _, _, _, _) ->
            match List.assoc_opt k sb with Some v2 -> key_of_expr v2 = key_of_expr v | None -> false) all_tables) sb0
    | [] -> []
  in
  (* kills: union over every incoming path (a root killed on any
     path stays killed after the join).  Pending kills after the
     join are those killed on some path since [pre] plus [pre]'s
     own pending set, so the next boundary filters the hypotheses
     that flowed around the join (R1-A7 path-scoped invalidation). *)
  let pre_kills = match pre with (_, _, _, _, kl, _) -> kl in
  let pre_pending = match pre with (_, _, _, _, _, pend) -> pend in
  let merged_kills =
    List.fold_left (fun acc (_, _, _, _, kl, _) ->
      List.fold_left (fun a k -> if List.mem k a then a else k :: a) acc kl) [] all_tables
  in
  let merged_pending =
    List.fold_left (fun a k -> if List.mem k a then a else k :: a)
      pre_pending
      (List.filter (fun k -> not (List.mem k pre_kills)) merged_kills)
  in
  st.intervals := new_ivs;
  st.subst := common_subst;
  st.kills := merged_kills;
  st.kills_pending := merged_pending

let rec definitely_returns stmts =
  match stmts with
  | [] -> false
  | [ s ] ->
      (match s.s_node with
       | S_return _ -> true
       | S_if { branches; else_body } ->
           (match else_body with
            | Some b ->
                List.for_all (fun (_, bb) -> definitely_returns bb) branches
                && definitely_returns b
            | None -> false)
       | S_case { arms; _ } ->
           arms <> [] && List.for_all (fun a -> definitely_returns a.ca_body) arms
       | _ -> false)
  | _ :: rest -> definitely_returns rest

(* Roots modified by a statement list, including out/in-out actuals
   of calls appearing in statements or nested expressions.  Used to
   havoc loop-modified state before walking a loop body once: the
   single walk must over-approximate every iteration, not just the
   first from the pre-loop state. *)
let vc_modified_roots gen stmts =
  let rec root_of e =
    match e.e_node with
    | E_name n -> [ lower n ]
    | E_field (b, _, _) -> root_of b
    | _ -> []
  and expr_out_roots e =
    let from_apply callee args =
      (match callee.e_node with
       | E_name n ->
           (match Hashtbl.find_opt gen.ck.Ck.ck_subs (lower n) with
            | Some si ->
                List.concat_map
                  (fun (pl, a) ->
                    match
                      List.find_opt (fun (pn, _, _) -> lower pn = pl)
                        si.Ck.si_params
                    with
                    | Some (_, _, (Out | InOut)) -> root_of a.arg_expr
                    | _ -> [])
                  (map_actuals si.Ck.si_params args)
            | None -> [])
       | _ -> [])
    in
    match e.e_node with
    | E_binary (_, a, b) -> expr_out_roots a @ expr_out_roots b
    | E_unary (_, x) -> expr_out_roots x
    | E_field (b, _, _) -> expr_out_roots b
    | E_apply (p, args) ->
        from_apply p args @ expr_out_roots p
        @ List.concat_map (fun a -> expr_out_roots a.arg_expr) args
    | E_if_expr (bs, els) ->
        List.concat_map (fun (c, v) -> expr_out_roots c @ expr_out_roots v) bs
        @ expr_out_roots els
    | E_quant q -> expr_out_roots q.q_body
    | E_membership { m_expr; m_choices; _ } ->
        expr_out_roots m_expr
        @ List.concat_map
            (function
              | M_range (a, b) -> expr_out_roots a @ expr_out_roots b
              | M_expr c -> expr_out_roots c)
            m_choices
    | E_attr { at_base; _ } -> expr_out_roots at_base
    | E_case_expr { ce_scrut; ce_arms } ->
        expr_out_roots ce_scrut
        @ List.concat_map (fun (_, v, _) -> expr_out_roots v) ce_arms
    | E_qualified_agg { q_args; _ } | E_aggregate q_args ->
        List.concat_map (fun a -> expr_out_roots a.arg_expr) q_args
    | _ -> []
  and go_stmts ss = List.concat_map go_stmt ss
  and go_stmt s =
    match s.s_node with
    | S_assign { target; value } -> root_of target @ expr_out_roots value
    | S_call e -> expr_out_roots e
    | S_return (Some e) -> expr_out_roots e
    | S_if { branches; else_body } ->
        List.concat_map (fun (c, b) -> expr_out_roots c @ go_stmts b) branches
        @ (match else_body with Some b -> go_stmts b | None -> [])
    | S_case { arms; _ } ->
        List.concat_map (fun a -> go_stmts a.ca_body) arms
    | S_for_range { body; _ } | S_for_of { body; _ } -> go_stmts body
    | _ -> []
  in
  let all = go_stmts stmts in
  List.fold_left (fun acc x -> if List.mem x acc then acc else acc @ [ x ]) [] all

let havoc_modified gen st names =
  List.iter
    (fun m ->
      let ty =
        match Hashtbl.find_opt st.tys m with Some t -> t | None -> "unknown"
      in
      (* R1-4d: outer facts about a havoced root are stale for the
         body walk — kill the root (subst, posts, field intervals,
         recorded kills) *before* installing the havoced type
         intervals for the new values (R1-A4). *)
      kill_root st m;
      set_interval st m (type_interval gen.ck ty);
      List.iter (fun (k, v) -> set_interval st k v)
        (field_intervals_for gen.ck m ty))
    names


let loop_invariant_exprs body =
  List.concat_map
    (fun s ->
      match s.s_node with
      | S_pragma (name, args, _) when lower name = "loop_invariant" -> args
      | _ -> [])
    body

let case_lit_expr n sp =
  (* Numeric case choices lowered as integer literals, not names
     (R2 P1-2). *)
  (match (try Some (Z.of_string n) with _ -> None) with
   | Some z -> mk_int_expr z sp
   | None -> mk_name_expr n sp)

let rec walk_stmts gen st hyps stmts =
  List.fold_left (fun h s -> walk_stmt gen st h s) hyps stmts


and walk_stmt gen st hyps s =
  let eff () = eff_hyps st hyps in
  let ghost_here = st.cur_si.Ck.si_ghost in
  match s.s_node with
  | S_null -> hyps
  | S_return None ->
      (match Ck.aspect_expr st.cur_si.Ck.si_aspects "post" with
       | Some (A_expr post) ->
           let result_e =
             match st.cur_si.Ck.si_kind with
             | `Function -> mk_name_expr "Result" s.s_span
             | `Procedure -> mk_name_expr "True" s.s_span
           in
           check_post gen st hyps post result_e s s
       | _ -> ());
      hyps
  | S_return (Some e) ->
      let kills_before = !(st.kills) in
      walk_expr gen st e hyps;
      (let delta =
         List.filter (fun k -> not (List.mem k kills_before)) !(st.kills) in
       let hyps' = filter_hyp_roots delta hyps in
       let eff = eff_hyps st hyps' in
       (match st.cur_si.Ck.si_return with
        | Some rty when rty <> "boolean" || true ->
            boundary_vcs gen st ~hyps:eff ~sub:st.cur_sub ~ty_lower:(Option.value st.cur_si.Ck.si_return ~default:"")
              ~value:e ~span:e.e_span ~ghost:ghost_here ~do_range:true
        | _ -> ());
       (match Ck.aspect_expr st.cur_si.Ck.si_aspects "post" with
        | Some (A_expr post) -> check_post gen st hyps' post e s s
        | _ -> ()));
      hyps
  | S_assign { target; value } ->
      walk_expr gen st value hyps;
      let eff = eff () in
      (match target.e_node with
       | E_name n ->
           let ln = lower n in
           let ty = match Hashtbl.find_opt st.tys ln with Some t -> t | None -> "unknown" in
           boundary_vcs gen st ~hyps:eff ~sub:st.cur_sub ~ty_lower:ty ~value ~span:s.s_span ~ghost:ghost_here ~do_range:true;
           let iv = interval_of ~ck:gen.ck ~intervals:!(st.intervals) value in
           kill_root st ln;
           set_interval st ln iv;
           install_write_field_intervals gen st ln ty value;
           store_subst_safe st ln value;
           consume_kills st hyps
       | E_field _ ->
           let rec root_of = function
             | { e_node = E_name bn; _ } -> Some (lower bn)
             | { e_node = E_field (b, _, _); _ } -> root_of b
             | _ -> None
           in
           (match root_of target with
            | Some rn ->
                let fty = type_of_expr gen st target in
                boundary_vcs gen st ~hyps:eff ~sub:st.cur_sub ~ty_lower:fty
                  ~value ~span:s.s_span ~ghost:ghost_here ~do_range:true;
                let iv = interval_of ~ck:gen.ck ~intervals:!(st.intervals) value in
                (* Kill the root (clearing derived field intervals)
                   *before* installing the new field value (R1-A4). *)
                kill_root st rn;
                set_interval st (field_path_key target) iv
            | None ->
                walk_expr gen st target hyps);
           consume_kills st hyps
       | _ ->
           walk_expr gen st target hyps;
           consume_kills st hyps)
  | S_if { branches; else_body } ->
      let pre = snapshot st in
      let snaps = ref [] in
      let negs = ref [] in
      List.iter (fun (c, body) ->
        walk_expr gen st c hyps;
        let branch_hyps = eff () @ !negs @ [ c ] in
        let before = snapshot st in
        ignore (walk_stmts gen st branch_hyps body);
        snaps := snapshot st :: !snaps;
        restore st before;
        negs := !negs @ [ not_expr c ]) branches;
      (match else_body with
       | Some body ->
           let before = snapshot st in
           ignore (walk_stmts gen st (eff () @ !negs) body);
           snaps := snapshot st :: !snaps;
           restore st before
       | None -> snaps := snapshot st :: !snaps);
      merge_states st pre !snaps;
      restore_tys st pre;
      if List.for_all (fun (_, b) -> definitely_returns b) branches then begin
        match else_body with
        | Some _ when definitely_returns (Option.value else_body ~default:[]) ->
            st.posts := !(st.posts) @ [ mk_name_expr "False" s.s_span ]
        | Some _ -> ()
        | None ->
            let conds = List.map (fun (c, _) -> c) branches in
            st.posts := !(st.posts) @ List.map not_expr conds
      end;
      consume_kills st hyps
  | S_case { scrut; arms } ->
      walk_expr gen st scrut hyps;
      let pre = snapshot st in
      let snaps = ref [] in
      let prev_guards = ref [] in
      List.iter (fun a ->
        let guard =
          if List.exists (function C_others _ -> true | _ -> false) a.ca_choices then
            List.fold_left (fun acc g -> mk_binary_expr "and then" acc (not_expr g)) (mk_name_expr "True" scrut.e_span) !prev_guards
          else
            let one = function
              | C_lit (n, nsp) -> mk_binary_expr "=" scrut (case_lit_expr n nsp)
              | C_range (lo, hi) ->
                  mk_binary_expr "and then" (mk_binary_expr "<=" lo scrut) (mk_binary_expr "<=" scrut hi)
              | C_others _ -> mk_name_expr "True" scrut.e_span
            in
            (match List.map one a.ca_choices with
             | [] -> mk_name_expr "False" scrut.e_span
             | p :: rest -> List.fold_left (fun acc x -> mk_binary_expr "or else" acc x) p rest)
        in
        let before = snapshot st in
        ignore (walk_stmts gen st (eff () @ [ guard ]) a.ca_body);
        snaps := snapshot st :: !snaps;
        restore st before;
        prev_guards := !prev_guards @ [ guard ]) arms;
      merge_states st pre !snaps;
      restore_tys st pre;
      if arms <> [] && List.for_all (fun a -> definitely_returns a.ca_body) arms then begin
        if List.exists (fun a -> List.exists (function C_others _ -> true | _ -> false) a.ca_choices) arms then
          st.posts := !(st.posts) @ [ mk_name_expr "False" scrut.e_span ]
        else
          st.posts := !(st.posts) @ [ not_expr (choice_holds_expr scrut (List.concat_map (fun a ->
            match a.ca_choices with
            | C_lit (n, nsp) :: _ -> [ M_expr (case_lit_expr n nsp) ]
            | C_range (lo, hi) :: _ -> [ M_range (lo, hi) ]
            | _ -> []) arms)) ]
      end;
      consume_kills st hyps
  | S_for_range { var; lo; hi; body; _ } ->
      walk_expr gen st lo hyps;
      walk_expr gen st hi hyps;
      let pre = snapshot st in
      drop_binder st (lower var);
      let vty =
        let lt = type_of_expr gen st lo in if lt = "unknown" then "integer" else lt
      in
      Hashtbl.replace st.tys (lower var) vty;
      let iv = hull (interval_of ~ck:gen.ck ~intervals:!(st.intervals) lo)
                    (interval_of ~ck:gen.ck ~intervals:!(st.intervals) hi) in
      set_interval st (lower var) iv;
      let loop_eff = filter_hyp_roots [ lower var ] (eff ()) in
      check_loop_invariants gen st loop_eff body;
      let modified =
        List.filter (fun m -> m <> lower var) (vc_modified_roots gen body)
      in
      havoc_modified gen st modified;
      let invs = loop_invariant_exprs body in
      let pre_body_subst = !(st.subst) in
      let pre_body_intervals = !(st.intervals) in
      (* havoc kills are consumed by the explicit filter below;
         invariants speak about body values and must stay usable *)
      st.kills_pending := [];
      ignore (walk_stmts gen st
                (filter_hyp_roots (modified @ [ lower var ]) loop_eff @ invs)
                body);
      check_loop_preservation gen st loop_eff body (lower var)
        pre_body_subst pre_body_intervals;
      let post = snapshot st in
      restore st pre;
      merge_states st pre [ post ];
      restore_binder_outer st pre (lower var);
      consume_kills st (filter_hyp_roots (modified @ [ lower var ]) hyps)
  | S_for_of { var; coll; body; _ } ->
      walk_expr gen st coll hyps;
      let pre = snapshot st in
      let ety =
        match coll.e_node with
        | E_name n when List.exists (fun (a, _, _) -> a = lower n) ledger_atoms ->
            (match atom_type_lower (lower n) with Some t -> t | None -> "unknown")
        | _ -> elem_type_of gen.ck (type_of_expr gen st coll)
      in
      drop_binder st (lower var);
      Hashtbl.replace st.tys (lower var) ety;
      set_interval st (lower var) (type_interval gen.ck ety);
      List.iter (fun (k, v) -> set_interval st k v) (field_intervals_for gen.ck (lower var) ety);
      let loop_eff = filter_hyp_roots [ lower var ] (eff ()) in
      check_loop_invariants gen st loop_eff body;
      let modified =
        List.filter (fun m -> m <> lower var) (vc_modified_roots gen body)
      in
      havoc_modified gen st modified;
      let invs = loop_invariant_exprs body in
      let pre_body_subst = !(st.subst) in
      let pre_body_intervals = !(st.intervals) in
      st.kills_pending := [];
      ignore (walk_stmts gen st
                (filter_hyp_roots (modified @ [ lower var ]) loop_eff @ invs)
                body);
      check_loop_preservation gen st loop_eff body (lower var)
        pre_body_subst pre_body_intervals;
      let post = snapshot st in
      restore st pre;
      merge_states st pre [ post ];
      restore_binder_outer st pre (lower var);
      consume_kills st (filter_hyp_roots (modified @ [ lower var ]) hyps)
  | S_call e ->
      walk_expr gen st e hyps;
      (match e.e_node with
       | E_apply ({ e_node = E_name n; _ }, args) ->
           (match Hashtbl.find_opt gen.ck.Ck.ck_subs (lower n) with
            | Some si ->
                List.iter (fun (pl, a) ->
                  let mode =
                    match List.find_opt (fun (pn, _, _) -> lower pn = pl) si.Ck.si_params with
                    | Some (_, t, m) -> Some (t, m) | None -> None
                  in
                  match mode with
                  | Some (pty, (Out | InOut)) ->
                      (* [walk_apply] already killed the actual
                         roots *before* installing the callee Post
                         (R1-A7): do not kill again here, or the
                         fresh postcondition would be dropped and
                         its field intervals cleared (R1-A4).  Only
                         (re)install the havoced type intervals. *)
                      (match a.arg_expr.e_node with
                       | E_name rn ->
                           let rln = lower rn in
                           (* field-path intervals stay cleared
                              (full) after an out-call havoc (R1-A4):
                              only the root interval is reset *)
                           set_interval st rln (type_interval gen.ck pty)
                       | E_field _ ->
                           set_interval st (field_path_key a.arg_expr) (type_interval gen.ck pty)
                       | _ -> ())
                  | _ -> ()) (map_actuals si.Ck.si_params args)
            | None -> ())
       | _ -> ());
      consume_kills st hyps
  | S_pragma (name, args, _nsp) ->
      if lower name <> "loop_invariant" then
        List.iter (fun a -> walk_expr gen st a hyps) args;
      hyps

and restore_tys st (_ivs, _sb, _ps, tys, _kl, _pend) =
  Hashtbl.clear st.tys;
  Hashtbl.iter (fun k v -> Hashtbl.add st.tys k v) tys

and check_post gen st hyps post result_e stmt _span =
  let eff = eff_hyps st hyps in
  (* 'Old refers to pre-state: param names map to themselves *)
  let saved_subst = !(st.subst) in
  let param_subst =
    List.map (fun (pn, _, _) -> (lower pn, mk_name_expr pn stmt.s_span)) st.cur_si.Ck.si_params
  in
  let others = List.filter (fun (k, _) -> not (List.exists (fun (pn, _, _) -> lower pn = k) st.cur_si.Ck.si_params)) saved_subst in
  st.subst := param_subst @ others;
  let goal = replace_result st.cur_sub result_e (replace_old post) in
  ignore (add_vc gen ~klass:Post ~sub:st.cur_sub ~span:stmt.s_span
            ~key:(post_key st.cur_sub stmt.s_span) ~hyps:eff ~goal ~st
            ~ghost:(st.cur_si.Ck.si_ghost || mentions_ghost gen.ck goal));
  st.subst := saved_subst

and check_loop_invariants gen st hyps body =
  List.iter (fun s ->
    match s.s_node with
    | S_pragma (name, args, _) when lower name = "loop_invariant" ->
        List.iter (fun a ->
          walk_expr gen st a hyps;
          ignore (add_vc gen ~klass:Loop_Inv ~sub:st.cur_sub ~span:s.s_span
                    ~key:(loop_inv_key s.s_span) ~hyps ~goal:a ~st
                    ~ghost:(st.cur_si.Ck.si_ghost || mentions_ghost gen.ck a))) args
    | _ -> ()) body

(* Preservation VC, generated after the body walk: the invariant is
   the goal in post-body state, while the hypotheses (outer facts
   plus the invariant itself) speak about pre-body values.  Rename
   loop-modified variables in the hypotheses to [<var>$pre] and use
   the pre-body substitution snapshot (renamed likewise) so the
   prover never conflates pre- and post-iteration values inside the
   non-SSA substitution store (R1-4e). *)
and check_loop_preservation gen st hyps body loop_var_lower pre_subst
    pre_intervals =
  let modified =
    List.filter (fun m -> m <> loop_var_lower) (vc_modified_roots gen body)
    @ [ loop_var_lower ]
  in
  let sp = st.cur_si.Ck.si_spec_span in
  let pre_name m = mk_name_expr (m ^ "$pre") sp in
  let rename_map = List.map (fun m -> (m, pre_name m)) modified in
  let rename e = subst_expr rename_map e in
  let rename_key k =
    let root = match String.index_opt k '.' with
      | Some i -> String.sub k 0 i | None -> k in
    if List.mem root modified
    then root ^ "$pre" ^ String.sub k (String.length root)
           (String.length k - String.length root)
    else k
  in
  (* Symbolic post-body replay (R1-A7.3): starting from the
     pre-body state — modified roots renamed to [<m>$pre] identity,
     other roots carrying their renamed pre-body substitution —
     fold the body assignments so each modified root maps to its
     post-body expression over $pre values.  Branches fork paths
     (capped); calls/field writes/nested loops invalidate the
     affected roots.  No outer (pre-loop) binding of a modified or
     binder-shadowed name can leak in: [pre_subst] was captured
     after binder drop + havoc (R1-A3). *)
  let base_env =
    List.map (fun m -> (m, pre_name m)) modified
    @ List.filter_map (fun (k, v) ->
        let root = match String.index_opt k '.' with
          | Some i -> String.sub k 0 i | None -> k in
        if List.mem root modified then None
        else Some (k, rename v)) pre_subst
  in
  let invalidate env roots =
    List.filter (fun (k, _) ->
      let root = match String.index_opt k '.' with
        | Some i -> String.sub k 0 i | None -> k in
      not (List.exists (fun r -> r = root || r = k) roots)) env
    @ List.map (fun r -> (r, pre_name r))
        (List.filter (fun r -> List.mem r modified) roots)
  in
  let rec replay paths stmts =
    List.fold_left replay_stmt paths stmts
  and replay_stmt paths s =
    match s.s_node with
    | S_assign { target; value } ->
        (match target.e_node with
         | E_name n ->
             let ln = lower n in
             List.map (fun (env, extra) ->
               let env' =
                 List.filter (fun (k, _) -> k <> ln
                                            && not (has_prefix k (ln ^ "."))) env in
               ((ln, subst_expr env value) :: env', extra)) paths
         | E_field _ ->
             (match root_name_of_expr target with
              | Some rn -> List.map (fun (env, extra) -> (invalidate env [ rn ], extra)) paths
              | None -> paths)
         | _ -> paths)
    | S_if { branches; else_body } ->
        List.concat_map (fun (env, extra) ->
          let rec go env extra negs = function
            | [] ->
                (match else_body with
                 | Some b ->
                     replay [(env, extra @ negs)] b
                 | None -> [(env, extra @ negs)])
            | (c, b) :: rest ->
                let cond = subst_expr env c in
                let then_paths = replay [(env, extra @ negs @ [ cond ])] b in
                then_paths @ go env extra (negs @ [ not_expr cond ]) rest
          in
          go env extra [] branches) paths
        |> cap_paths base_env modified
    | S_case { arms; _ } ->
        let roots = List.concat_map (fun a -> vc_modified_roots gen a.ca_body) arms in
        List.map (fun (env, extra) -> (invalidate env roots, extra)) paths
    | S_for_range { body = b; _ } | S_for_of { body = b; _ } ->
        let roots = vc_modified_roots gen b in
        List.map (fun (env, extra) -> (invalidate env roots, extra)) paths
    | S_call e ->
        let roots =
          match e.e_node with
          | E_apply ({ e_node = E_name n; _ }, args) ->
              (match Hashtbl.find_opt gen.ck.Ck.ck_subs (lower n) with
               | Some si ->
                   List.filter_map (fun (pl, a) ->
                     match List.find_opt (fun (pn, _, _) -> lower pn = pl) si.Ck.si_params with
                     | Some (_, _, (Out | InOut)) -> root_name_of_expr a.arg_expr
                     | _ -> None) (map_actuals si.Ck.si_params args)
               | None -> [])
          | _ -> []
        in
        List.map (fun (env, extra) -> (invalidate env roots, extra)) paths
    | _ -> paths
  and cap_paths base_env _modified paths =
    if List.length paths > 32 then
      [(base_env, [])]
    else paths
  in
  let paths = replay [(base_env, [])] body in
  let renamed_hyps = List.map rename hyps in
  let inv_hyps = List.map rename (loop_invariant_exprs body) in
  let renamed_intervals =
    List.map (fun (k, v) -> (rename_key k, v)) pre_intervals in
  let saved_subst = !(st.subst) in
  let saved_intervals = !(st.intervals) in
  List.iter (fun (env, extra) ->
    st.subst := env;
    st.intervals := renamed_intervals;
    List.iter (fun s ->
      match s.s_node with
      | S_pragma (name, args, _) when lower name = "loop_invariant" ->
          List.iter (fun a ->
            ignore (add_vc gen ~klass:Loop_Inv ~sub:st.cur_sub ~span:s.s_span
                      ~key:(loop_inv_key s.s_span)
                      ~hyps:(renamed_hyps @ inv_hyps @ extra)
                      ~goal:a ~st
                      ~ghost:(st.cur_si.Ck.si_ghost || mentions_ghost gen.ck a))) args
      | _ -> ()) body) paths;
  st.subst := saved_subst;
  st.intervals := saved_intervals

(* ---------- subprogram-level generation ---------- *)

let validator_params si =
  (* (datum_param_opt, redeemer_param_opt) by arity/purpose shape *)
  match si.Ck.si_params with
  | [ (dn, _, _); (rn, _, _) ] -> (Some dn, Some rn)
  | [ (rn, _, _) ] -> (None, Some rn)
  | (dn, _, _) :: (rn, _, _) :: _ -> (Some dn, Some rn)
  | [] -> (None, None)

let split_cc_entry formula =
  match formula.e_node with
  | E_binary (("and then" | "and"), g, c) -> (g, c)
  | _ -> (mk_name_expr "True" formula.e_span, formula)

let process_sub gen si =
  let sub_lower = si.Ck.si_lower in
  let is_entry = List.length (Ck.aspect_list "validator_entry" si.Ck.si_aspects) > 0 in
  let tys = Hashtbl.create 16 in
  let st =
    { tys; intervals = ref []; subst = ref []; posts = ref []; kills = ref []; kills_pending = ref [];
      cur_sub = sub_lower; cur_si = si; unroll_budget = ref 256 }
  in
  List.iter (fun (pn, pty, m) ->
    let pl = lower pn in
    Hashtbl.replace tys pl pty;
    ignore m;
    set_interval st pl (type_interval gen.ck pty);
    List.iter (fun (k, v) -> set_interval st k v) (field_intervals_for gen.ck pl pty)) si.Ck.si_params;
  (* package-level vars/consts are visible *)
  Hashtbl.iter (fun k v -> if not (Hashtbl.mem tys k) then Hashtbl.replace tys k v) gen.ck.Ck.ck_consts;
  let ghost_sub = si.Ck.si_ghost in
  (* ingress VCs for validator Datum/Redeemer (attacker-controlled:
     prove with empty intervals so range checks stay UNPROVED) *)
  (if is_entry then begin
     let saved_ivs = !(st.intervals) in
     st.intervals := [];
     let (datum, redeemer) = validator_params si in
     let do_param = function
       | None -> ()
       | Some pn ->
           let pl = lower pn in
           let pty = match Hashtbl.find_opt tys pl with Some t -> t | None -> "unknown" in
           let base = mk_name_expr pn si.Ck.si_spec_span in
           ingress_vcs_for_type gen st ~sub:sub_lower ~param_lower:pl ~ty_lower:pty
             ~base_expr:base ~path:pl ~hyps:[] ~seen:0
     in
     do_param datum;
     do_param redeemer;
     st.intervals := saved_ivs
   end);
  (* Pre: well-formedness + entry VC *)
  let pre_expr =
    match Ck.aspect_expr si.Ck.si_aspects "pre" with Some (A_expr e) -> Some e | _ -> None
  in
  (match pre_expr with
   | Some pre ->
       ignore is_entry;
       walk_expr gen st pre [];
       let goal = replace_old pre in
       ignore (add_vc gen ~klass:Pre ~sub:sub_lower ~span:pre.e_span
                 ~key:(pre_key sub_lower "entry") ~hyps:[] ~goal ~st
                 ~ghost:(ghost_sub || mentions_ghost gen.ck goal))
   | None -> ());
  let body_hyps = match pre_expr with Some pre -> [ replace_old pre ] | None -> [] in
  (* Post well-formedness *)
  (match Ck.aspect_expr si.Ck.si_aspects "post" with
   | Some (A_expr post) ->
       let saved = !(st.subst) in
       st.subst := [];
       walk_expr gen st post body_hyps;
       st.subst := saved
   | _ -> ());
  (* Contract_Cases *)
  (match Ck.aspect_expr si.Ck.si_aspects "contract_cases" with
   | Some (A_named entries) ->
       let parsed =
         List.map (fun (name, v, esp) ->
           match v with
           | A_expr e ->
               let (g, c) = split_cc_entry e in
               (lower name, replace_old g, replace_old c, esp)
           | _ -> (lower name, mk_name_expr "True" esp, mk_name_expr "True" esp, esp)) entries
       in
       let real = List.filter (fun (n, _, _, _) -> n <> "others") parsed in
       let has_others = List.exists (fun (n, _, _, _) -> n = "others") parsed in
       (* well-formedness of guards/consequences *)
       List.iter (fun (_, g, c, _) ->
         walk_expr gen st g body_hyps;
         walk_expr gen st c (body_hyps @ [ g ])) parsed;
       (* disjointness over real guards *)
       let rec pairs i = function
         | [] -> ()
         | (_, gi, _, _) :: rest ->
             List.iteri (fun j (_, gj, _, esp) ->
               (* every tail element pairs with the head; the old [j >= i]
                  guard dropped outer-index>0 pairs (R2 P1-11) *)
                 let goal = not_expr (mk_binary_expr "and then" gi gj) in
                 ignore (add_vc gen ~klass:CC_Disjoint ~sub:sub_lower ~span:esp
                           ~key:(cc_key sub_lower ("disjoint" ^ string_of_int i ^ "_" ^ string_of_int (i + j + 1)))
                           ~hyps:body_hyps ~goal ~st
                           ~ghost:(ghost_sub || mentions_ghost gen.ck goal))) rest;
             pairs (i + 1) rest
       in
       pairs 0 real;
       (* completeness *)
       let esp0 = si.Ck.si_spec_span in
       if has_others then begin
         incr gen.next_id;
         gen.all_vcs :=
           { vc_id = !(gen.next_id); vc_klass = CC_Complete; vc_sub = sub_lower;
             vc_span = esp0; vc_key = cc_key sub_lower "complete";
             vc_status = Proved; vc_unreachable = false;
             vc_mentions_ghost = ghost_sub; vc_budget_exceeded = false;
             vc_counterexample = None; vc_goal = "(contract cases cover every input)";
             vc_dedup_key = cc_key sub_lower "complete" ^ "\x00synthetic" } :: !(gen.all_vcs)
       end else if real <> [] then begin
         let goal =
           match List.map (fun (_, g, _, _) -> g) real with
           | [] -> mk_name_expr "False" esp0
           | g :: rest -> List.fold_left (fun acc x -> mk_binary_expr "or else" acc x) g rest
         in
         ignore (add_vc gen ~klass:CC_Complete ~sub:sub_lower ~span:esp0
                   ~key:(cc_key sub_lower "complete") ~hyps:body_hyps ~goal ~st
                   ~ghost:(ghost_sub || mentions_ghost gen.ck goal))
       end
   | _ -> ());
  (* body *)
  (match si.Ck.si_body with
   | None -> ()
   | Some body ->
       (* local declarations *)
       List.iter (fun d ->
         match d with
         | Var_decl { v_names; v_ty; v_init; _ } ->
             let ty = lower v_ty.tn_name in
             List.iter (fun n ->
               let ln = lower n in
               drop_binder st ln;
               Hashtbl.replace tys ln ty;
               set_interval st ln (type_interval gen.ck ty);
               List.iter (fun (k, v) -> set_interval st k v) (field_intervals_for gen.ck ln ty)) v_names;
             (match v_init with
              | Some init ->
                  walk_expr gen st init body_hyps;
                  List.iter (fun n ->
                    boundary_vcs gen st ~hyps:(eff_hyps st body_hyps) ~sub:sub_lower ~ty_lower:ty
                      ~value:init ~span:init.e_span ~ghost:ghost_sub ~do_range:true;
                    let iv = interval_of ~ck:gen.ck ~intervals:!(st.intervals) init in
                    kill_root st (lower n);
                    set_interval st (lower n) iv;
                    install_write_field_intervals gen st (lower n) ty init;
                    store_subst_safe st (lower n) init) v_names
              | None -> ())
         | Const_decl { c_names; c_ty; c_init; _ } ->
             walk_expr gen st c_init body_hyps;
             let ty =
               match c_ty with
               | Some tn -> lower tn.tn_name
               | None -> type_of_expr gen st c_init
             in
             List.iter (fun n -> Hashtbl.replace tys (lower n) ty) c_names
         | _ -> ()) body.sp_decls;
       (* declaration kills served their purpose (subst/posts) at
          kill time; clear the pending record so guards learned in
          the body about these locals stay usable (R1-A7) *)
       st.kills_pending := [];
       (match body.sp_body with
        | Some stmts ->
            ignore (walk_stmts gen st body_hyps stmts);
            (* Fallthrough exit: helper subprograms return a default
               result when the body falls off the end, so the
               postcondition must be checked on that path too (the
               entry validator rejects on fallthrough instead).
               The span is the spec span, matching the lowering
               fallthrough [post_key]. *)
            if not is_entry && not (definitely_returns stmts) then
              (match Ck.aspect_expr si.Ck.si_aspects "post" with
               | Some (A_expr post) ->
                   let synth =
                     { s_node = S_null; s_span = si.Ck.si_spec_span }
                   in
                   let result_e =
                     match si.Ck.si_kind with
                     | `Function ->
                         mk_name_expr "Result" si.Ck.si_spec_span
                     | `Procedure ->
                         mk_name_expr "True" si.Ck.si_spec_span
                   in
                   check_post gen st body_hyps post result_e synth synth
               | _ -> ())
        | None -> ()))

let collect_pred_aspects ck =
  let tbl = Hashtbl.create 16 in
  let add ty_lower klass e =
    let cur = match Hashtbl.find_opt tbl ty_lower with Some x -> x | None -> [] in
    Hashtbl.replace tbl ty_lower (cur @ [ (klass, e) ])
  in
  let scan_aspects ty_lower aspects =
    List.iter (fun (a : aspect) ->
      let ln = a.asp_name_lower in
      let klass =
        if ln = "static_predicate" || ln = "static_precondition" then Some Static_Pred
        else if ln = "dynamic_predicate" || ln = "dynamic_precondition" then Some Dynamic_Pred
        else if ln = "type_invariant" || ln = "invariant" then Some Type_Invariant
        else None
      in
      match klass, a.asp_value with
      | Some k, A_expr e -> add ty_lower k e
      | _ -> ()) aspects
  in
  List.iter (fun d ->
    match d with
    | Type_decl { t_name; t_aspects; _ } -> scan_aspects (lower t_name) t_aspects
    | Subtype_decl { s_name; s_aspects; _ } -> scan_aspects (lower s_name) s_aspects
    | _ -> ()) (ck.Ck.ck_pkg.pkg_spec @ ck.Ck.ck_pkg.pkg_body_decls);
  tbl

let generate_and_prove ck =
  let gen =
    { ck; all_vcs = ref []; next_id = ref 0; pred_aspects = collect_pred_aspects ck }
  in
  (* package-level initialisers: well-formedness only *)
  let pkg_st =
    let tys = Hashtbl.create 8 in
    Hashtbl.iter (fun k v -> Hashtbl.add tys k v) ck.Ck.ck_consts;
    { tys; intervals = ref []; subst = ref []; posts = ref []; kills = ref []; kills_pending = ref [];
      cur_sub = "<package>";
      cur_si =
        { Ck.si_name = "<package>"; Ck.si_lower = "<package>"; Ck.si_kind = `Procedure;
          Ck.si_params = []; Ck.si_return = None; Ck.si_ghost = false;
          Ck.si_aspects = []; Ck.si_spec = None; Ck.si_body = None;
          Ck.si_spec_span = ck.Ck.ck_pkg.pkg_span };
      unroll_budget = ref 256 }
  in
  List.iter (fun d ->
    match d with
    | Const_decl { c_init; _ } -> walk_expr gen pkg_st c_init []
    | Var_decl { v_init = Some e; _ } -> walk_expr gen pkg_st e []
    | _ -> ()) (ck.Ck.ck_pkg.pkg_spec @ ck.Ck.ck_pkg.pkg_body_decls);
  let subs = Hashtbl.fold (fun _ si acc -> si :: acc) ck.Ck.ck_subs [] in
  let subs = List.sort (fun a b -> String.compare a.Ck.si_lower b.Ck.si_lower) subs in
  List.iter (process_sub gen) subs;
  let vcs = List.rev !(gen.all_vcs) in
  let diags = ref [] in
  List.iter (fun v ->
    if v.vc_unreachable then
      diags :=
        D.warning ~code:"SPADA-W-UNREACHABLE"
          ~message:(Printf.sprintf "unreachable branch: %s VC for %s is vacuously proved"
                      (string_of_klass v.vc_klass) v.vc_sub)
          ~primary:v.vc_span ~origin:D.Typing ~language_id:"spada" () :: !diags;
    if v.vc_status = Refuted then
      diags :=
        D.error ~code:"SPADA-E-VC-REFUTED"
          ~message:(Printf.sprintf "%s VC for %s is always failing (refuted with a verified witness): goal %s%s"
                      (string_of_klass v.vc_klass) v.vc_sub v.vc_goal
                      (match v.vc_counterexample with
                       | Some wit -> "; counterexample witness: "
                                     ^ String.concat ", "
                                         (List.map (fun (k, z) -> k ^ "=" ^ Z.to_string z) wit)
                       | None -> ""))
          ~primary:v.vc_span ~origin:D.Typing ~language_id:"spada" () :: !diags;
    if v.vc_status = Unproved && v.vc_mentions_ghost then
      diags :=
        D.error ~code:"SPADA-E-GHOST-UNPROVED"
          ~message:(Printf.sprintf "%s VC for %s mentions a Ghost function and is UNPROVED; Ghost checks cannot be emitted at runtime"
                      (string_of_klass v.vc_klass) v.vc_sub)
          ~primary:v.vc_span ~origin:D.Typing ~language_id:"spada" () :: !diags) vcs;
  { vcs; diags = List.rev !diags }

let mode_diags mode report =
  match mode with
  | Strict ->
      List.filter_map (fun v ->
        if v.vc_status = Unproved && not v.vc_mentions_ghost then
          Some (D.error ~code:"SPADA-E-VC-UNPROVED"
                  ~message:(Printf.sprintf "%s VC for %s is UNPROVED under --proof=strict: goal %s%s"
                              (string_of_klass v.vc_klass) v.vc_sub v.vc_goal
                              (match v.vc_counterexample with
                               | Some wit -> "; counterexample witness: "
                                             ^ String.concat ", "
                                                 (List.map (fun (k, z) -> k ^ "=" ^ Z.to_string z) wit)
                               | None -> ""))
                  ~primary:v.vc_span ~origin:D.Typing ~language_id:"spada" ())
        else None) report.vcs
  | Erase_proven | Audit -> []

let find_vc report key =
  List.find_opt (fun v -> v.vc_key = key) report.vcs

(* A VC only counts as proved for erasure when it is genuinely
   proved on a live path within budget: a vacuous proof from
   contradictory hypotheses ([vc_unreachable]) or a budget-exceeded
   proof must never erase a runtime check (R1-A2). *)
let vc_really_proved v =
  v.vc_status = Proved && not v.vc_unreachable && not v.vc_budget_exceeded

let status_of_key report key =
  (* Worst status wins across every VC sharing [key]: a site is only
     as proved as its least-proved path.  (Taking the first match let
     a proved path erase checks for unproved paths at the same site.) *)
  let matching =
    List.filter (fun v -> v.vc_key = key) report.vcs
  in
  if matching = [] then Unproved
  else if List.exists (fun v -> v.vc_status = Refuted) matching then Refuted
  else if List.for_all vc_really_proved matching then Proved
  else Unproved

let emit_check mode report key =
  match mode with
  | Audit -> true
  | Strict -> true
  | Erase_proven ->
      (* Erase only when at least one VC exists for [key] and every
         VC for [key] is really proved (non-vacuous, in-budget). *)
      let matching =
        List.filter (fun v -> v.vc_key = key) report.vcs
      in
      not (matching <> [] && List.for_all vc_really_proved matching)

let json_escape s =
  let b = Buffer.create 16 in
  String.iter (fun c ->
    match c with
    | '"' -> Buffer.add_string b "\\\""
    | '\\' -> Buffer.add_string b "\\\\"
    | '\n' -> Buffer.add_string b "\\n"
    | c when Char.code c < 32 -> Buffer.add_string b (Printf.sprintf "\\u%04x" (Char.code c))
    | c -> Buffer.add_char b c) s;
  Buffer.contents b

let report_text report =
  let lines =
    List.map (fun v ->
      Printf.sprintf "[%s] %s %s @%d:%d%s" (string_of_status v.vc_status)
        (string_of_klass v.vc_klass) v.vc_sub v.vc_span.D.line_start v.vc_span.D.col_start
        (match v.vc_counterexample with
         | Some wit ->
             " witness: " ^ String.concat ", "
               (List.map (fun (k, z) -> k ^ "=" ^ Z.to_string z) wit)
         | None -> "")) report.vcs
  in
  let proved = List.length (List.filter (fun v -> v.vc_status = Proved) report.vcs) in
  let unproved = List.length (List.filter (fun v -> v.vc_status = Unproved) report.vcs) in
  let refuted = List.length (List.filter (fun v -> v.vc_status = Refuted) report.vcs) in
  String.concat "\n"
    (lines @ [ Printf.sprintf "total=%d proved=%d unproved=%d refuted=%d"
                 (List.length report.vcs) proved unproved refuted ])

let report_json report =
  let vc_json v =
    let wit =
      match v.vc_counterexample with
      | None -> "null"
      | Some wit ->
          "[" ^ String.concat "," (List.map (fun (k, z) ->
            Printf.sprintf "{\"var\":\"%s\",\"value\":\"%s\"}" (json_escape k) (Z.to_string z)) wit) ^ "]"
    in
    Printf.sprintf
      "{\"id\":%d,\"class\":\"%s\",\"subprogram\":\"%s\",\"key\":\"%s\",\"status\":\"%s\",\"unreachable\":%b,\"ghost\":%b,\"budget_exceeded\":%b,\"counterexample\":%s,\"line\":%d,\"col\":%d}"
      v.vc_id (string_of_klass v.vc_klass) (json_escape v.vc_sub) (json_escape v.vc_key)
      (string_of_status v.vc_status) v.vc_unreachable v.vc_mentions_ghost
      v.vc_budget_exceeded wit v.vc_span.D.line_start v.vc_span.D.col_start
  in
  "{\"proof_vcs\":[" ^ String.concat "," (List.map vc_json report.vcs) ^ "]}"
