[@@@warning "-26-27-32-39"]
(* uplC++ lowering: Uplc_cxx_ast.program -> generated C99 text ->
   Uplc_c_v2_ast.program (via Uplc_c_v2_parse) ->
   Uplc_c_v2_backend.compile_program.
   Classes become C structs (base subobject first, hidden __vptr for
   polymorphic classes), methods become free functions taking an
   explicit T* __this, references become pointers, RAII destruction is
   emitted on every scope-exit edge. *)
open Uplc_cxx_ast
module D = Cabol_backend.Diagnostic

exception Lower_error of D.t

let timing_enabled = Sys.getenv_opt "UPLCXX_TIMING" <> None
let timing_log msg =
  if timing_enabled then begin
    Printf.eprintf "[uplcxx-timing] %s\n%!" msg
  end

let fail code at message =
  raise (Lower_error (D.error ~code ~message ~primary:at ~origin:D.Lowering ~language_id:"uplcxx" ()))

(* ---------- resolved types ---------- *)

type rty =
  | RVoid | RBool | RInt of int * bool | RFloat of int
  | RPtr of rty | RArray of rty * int
  | RStruct of string | RUnion of string
  | REnum of string * rty
  | RFn of rty * rty list
  | RNullptr

type ctarg = CTy of rty | CInt of Z.t
type subst = (string * ctarg) list

let rec rty_to_string = function
  | RVoid -> "void" | RBool -> "bool"
  | RInt (b, s) -> (if s then "i" else "u") ^ string_of_int b
  | RFloat b -> "f" ^ string_of_int b
  | RPtr t -> rty_to_string t ^ "*"
  | RArray (t, n) -> rty_to_string t ^ "[" ^ string_of_int n ^ "]"
  | RStruct m -> m | RUnion m -> m
  | REnum (m, _) -> m
  | RFn (r, ps) -> rty_to_string r ^ "(" ^ String.concat "," (List.map rty_to_string ps) ^ ")"
  | RNullptr -> "nullptr"

(* ---------- name mangling ---------- *)

let sanitize s =
  let b = Buffer.create (String.length s) in
  String.iter (fun c ->
    if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c = '_' then Buffer.add_char b c
    else Buffer.add_char b '_') s;
  Buffer.contents b

let operator_suffix = function
  | "operator+" -> "__op_add" | "operator-" -> "__op_sub"
  | "operator*" -> "__op_mul" | "operator/" -> "__op_div"
  | "operator%" -> "__op_mod" | "operator==" -> "__op_eq"
  | "operator!=" -> "__op_ne" | "operator<" -> "__op_lt"
  | "operator<=" -> "__op_le" | "operator>" -> "__op_gt"
  | "operator>=" -> "__op_ge" | "operator&&" -> "__op_and"
  | "operator||" -> "__op_or" | "operator&" -> "__op_bitand"
  | "operator|" -> "__op_bitor" | "operator^" -> "__op_bitxor"
  | "operator~" -> "__op_not" | "operator!" -> "__op_lognot"
  | "operator[]" -> "__op_index" | "operator()" -> "__op_call"
  | "operator->" -> "__op_arrow" | "operator++" -> "__op_inc"
  | "operator--" -> "__op_dec" | "operator<<=" -> "__op_shlassign"
  | "operator>>=" -> "__op_shrassign" | "operator<< " -> "__op_shl"
  | "operator<<" -> "__op_shl" | "operator>>" -> "__op_shr"
  | "operator+=" -> "__op_addassign" | "operator-=" -> "__op_subassign"
  | "operator*=" -> "__op_mulassign" | "operator/=" -> "__op_divassign"
  | "operator%=" -> "__op_modassign" | "operator&=" -> "__op_andassign"
  | "operator|=" -> "__op_orassign" | "operator^=" -> "__op_xorassign"
  | "operator=" -> "__op_assign" | "operator->*" -> "__op_ptr"
  | "operator.*" -> "__op_derefmem" | "operator," -> "__op_comma"
  | "operator<=>" -> "__op_cmp"
  | "operator new" -> "__op_new" | "operator delete" -> "__op_delete"
  | "operator new[]" -> "__op_newarr" | "operator delete[]" -> "__op_deletearr"
  | other -> sanitize other

let seg_mangle_ctarg = function
  | CTy t -> rty_to_string t |> sanitize
  | CInt z -> "n" ^ (if Z.sign z < 0 then "m" ^ Z.to_string (Z.abs z) else Z.to_string z)

let seg_mangle (name, args) =
  let base =
    if String.starts_with ~prefix:"operator" name then operator_suffix name
    else if String.starts_with ~prefix:"~" name then "dtor_" ^ sanitize (String.sub name 1 (String.length name - 1))
    else sanitize name in
  match args with
  | [] -> base
  | _ -> base ^ "__" ^ String.concat "_" (List.map seg_mangle_ctarg args)

let qname_mangle (q : (string * ctarg list) list) =
  String.concat "__" (List.map seg_mangle q)

let params_mangle (ps : rty list) =
  match ps with [] -> "void" | _ -> String.concat "_" (List.map (fun t -> sanitize (rty_to_string t)) ps)

(* ---------- registries ---------- *)

type cfield_c = {
  cf_name : string; cf_ty : rty; cf_is_ref : bool; cf_init : expr option;
  cf_static : bool; cf_access : [ `Public | `Private | `Protected ]; cf_at : loc;
  cf_rt : rty; (* resolved (same as cf_ty after resolution) *)
  cf_bw : int option; (* bitfield width *)
}

type cmethod_c = {
  cm_fd : funcdef;
  cm_mangled : string;
  cm_ret : rty;
  cm_params : (string option * rty * bool * expr option) list; (* name, ty, is_ref, default *)
  cm_key : string;
  cm_is_ctor : bool;
  cm_is_dtor : bool;
  cm_synthesized : bool;
}

type class_c = {
  cl_mangled : string;
  cl_short : string;
  cl_fields : cfield_c list; (* own non-static fields, decl order *)
  cl_static_fields : cfield_c list;
  cl_bases : (string * rty * [ `Public | `Private | `Protected ]) list; (* mangled, struct ty, access *)
  cl_methods : cmethod_c list;
  cl_polymorphic : bool;
  cl_vtable : string list; (* cm_keys in slot order *)
  cl_is_union : bool;
  cl_cd : classdef;
  cl_subst : subst;
}

type global_c = {
  g_qname : qname;
  g_mangled : string;
  g_ty : rty;
  g_decl : decl;
  g_tu : int;
  g_is_static_member_of : string option;
}

type cval =
  | CVInt of Z.t
  | CVFloat of float
  | CVBool of bool
  | CVObj of string * (string, cval) Hashtbl.t
  | CVStr of string

type state = {
  classes : (string, class_c) Hashtbl.t;
  class_srcs : (string, classdef * subst * string) Hashtbl.t; (* mangled -> src *)
  class_by_qual : (string, string) Hashtbl.t; (* qual key w/o tp args -> mangled (non-template) *)
  tmpl_classes : (string, tparam list * classdef) Hashtbl.t;
  enums : (string, enumdef * (string * Z.t) list) Hashtbl.t;
  seen_enums : (string, enumdef) Hashtbl.t; (* mangled -> def, never scoped out (C typedef emission) *)
  enum_values : (string, Z.t * string) Hashtbl.t; (* enumerator -> value, enum mangled *)
  typedefs : (string, ty) Hashtbl.t;
  typedef_active : string list ref; (* typedef/enum keys being resolved (cycle guard) *)
  free_fns : (string, funcdef list) Hashtbl.t; (* qual string -> decls *)
  globals : global_c list ref;
  global_by_name : (string, global_c) Hashtbl.t;
  static_defs : (string, global_c) Hashtbl.t; (* mangled static var -> def *)
  using_ns : string list ref;
  using_decls : string list ref;
  static_asserts : (expr * string option * loc * subst) list ref;
  mutable lambda_ctr : int;
  mutable helper_ctr : int;
  helpers : (string, string) Hashtbl.t; (* key -> name, body thunk text lazy *)
  helper_defs : (string, unit -> string) Hashtbl.t;
  resolved_tmpl_fns : (string, funcdef list) Hashtbl.t;
  oline_methods : (string, funcdef list) Hashtbl.t;
  const_cache : (string, cval) Hashtbl.t;
  lambda_cache : (string, string) Hashtbl.t;
  lambda_captures : (string, (string * bool * expr option * rty) list) Hashtbl.t;
  local_statics : (string * rty * decl) list ref;
  globals_by_short_tu : (string, global_c) Hashtbl.t;
  mutable cur_tu : int;
  mutable lambda_fnptr : (string, string) Hashtbl.t;
  const_active : (string, unit) Hashtbl.t;
  globals_by_key : (string, global_c) Hashtbl.t;
  tmpl_fns : (tparam list * funcdef) list ref;
  spec_fns : (string, (string list * funcdef) list) Hashtbl.t; (* base name -> (explicit arg spellings, def) *)
  diagnostics : D.t list ref;
  exports : string list;
  mutable init_done_name : string;
  construct_active : (string, unit) Hashtbl.t; (* (target,arg-tys) being materialized; cycle guard *)
  mutable const_class_hint : string option; (* class being built; resolves in-class const members in array bounds *)
}

let new_state exports =
  { classes = Hashtbl.create 64; class_srcs = Hashtbl.create 64;
    class_by_qual = Hashtbl.create 64; tmpl_classes = Hashtbl.create 32;
    enums = Hashtbl.create 32; seen_enums = Hashtbl.create 32; enum_values = Hashtbl.create 32;
    typedefs = Hashtbl.create 32; typedef_active = ref []; free_fns = Hashtbl.create 64;
    globals = ref []; global_by_name = Hashtbl.create 64;
    static_defs = Hashtbl.create 32;
    using_ns = ref []; using_decls = ref []; static_asserts = ref [];
    lambda_ctr = 0; helper_ctr = 0;
    helpers = Hashtbl.create 32; helper_defs = Hashtbl.create 32;
    resolved_tmpl_fns = Hashtbl.create 32; tmpl_fns = ref []; spec_fns = Hashtbl.create 16;
    oline_methods = Hashtbl.create 32; globals_by_key = Hashtbl.create 64;
    const_cache = Hashtbl.create 32; const_active = Hashtbl.create 16;
    lambda_cache = Hashtbl.create 32; lambda_fnptr = Hashtbl.create 16;
    lambda_captures = Hashtbl.create 32; local_statics = ref [];
    globals_by_short_tu = Hashtbl.create 64; cur_tu = 0;
    diagnostics = ref []; exports; init_done_name = "__uplcxx_globals_done";
    construct_active = Hashtbl.create 16; const_class_hint = None }

let dummy_loc : loc = { D.filename = "<subst>"; line_start = 1; line_end = 1; col_start = 1; col_end = 1 }

let rec rty_to_ty = function
  | RVoid -> TyVoid | RBool -> TyBool | RInt (b, s) -> TyInt (b, s)
  | RFloat b -> TyFloat b | RPtr t -> TyPtr (rty_to_ty t)
  | RArray (t, n) -> TyArray (rty_to_ty t, Some { e = EInt (Z.of_int n, ""); at = dummy_loc })
  | RStruct m -> TyNamed [ (m, []) ] | RUnion m -> TyNamed [ (m, []) ]
  | REnum (m, _) -> TyNamed [ (m, []) ]
  | RFn (r, ps) -> TyFn (rty_to_ty r, List.map (fun t -> (None, rty_to_ty t)) ps)
  | RNullptr -> TyNullptr

let ctarg_to_ty = function
  | CTy t -> rty_to_ty t
  | CInt z -> TyInt (32, true)

let ctarg_to_targ : ctarg -> targ = function
  | CTy t -> ATy (rty_to_ty t)
  | CInt z -> AInt { e = EInt (z, ""); at = dummy_loc }

let rec subst_ty (sub : subst) (ty : ty) : ty =
  match ty with
  | TyTParam n ->
      (match List.assoc_opt n sub with
       | Some ct -> ctarg_to_ty ct
       | None -> ty)
  | TyNamed q -> TyNamed (List.map (fun (n, args) -> (n, List.map (subst_targ sub) args)) q)
  | TyPtr t -> TyPtr (subst_ty sub t)
  | TyRef t -> TyRef (subst_ty sub t)
  | TyArray (t, c) -> TyArray (subst_ty sub t, (match c with Some e -> Some (subst_expr sub e) | None -> None))
  | TyFn (r, ps) -> TyFn (subst_ty sub r, List.map (fun (n, t) -> (n, subst_ty sub t)) ps)
  | TyConst t -> TyConst (subst_ty sub t)
  | t -> t

and subst_targ sub = function
  | ATy t -> ATy (subst_ty sub t)
  | AInt e -> AInt (subst_expr sub e)
  | AName n -> (match List.assoc_opt n sub with Some ct -> ctarg_to_targ ct | None -> AName n)

and subst_expr sub e =
  let go e = subst_expr sub e in
  let e' =
    match e.e with
    | EName n -> (match List.assoc_opt n sub with Some (CInt z) -> EInt (z, "") | _ -> e.e)
    | EField (a, f, ar) -> EField (go a, f, ar)
    | EIndex (a, b) -> EIndex (go a, go b)
    | ECall (f, args) -> ECall (go f, List.map go args)
    | EUnary (op, a) -> EUnary (op, go a)
    | EBinary (op, a, b) -> EBinary (op, go a, go b)
    | ETernary (a, b, c) -> ETernary (go a, go b, go c)
    | ECast (k, t, a) -> ECast (k, subst_ty sub t, go a)
    | ECppCast (k, t, a) -> ECppCast (k, subst_ty sub t, go a)
    | EAssign (op, a, b) -> EAssign (op, go a, go b)
    | EIncDec (a, d, pp) -> EIncDec (go a, d, pp)
    | ESizeofTy t -> ESizeofTy (subst_ty sub t)
    | ESizeof a -> ESizeof (go a)
    | EAlignofTy t -> EAlignofTy (subst_ty sub t)
    | EOffsetof (t, f) -> EOffsetof (subst_ty sub t, f)
    | EInitList xs -> EInitList (List.map go xs)
    | EConstruct (t, xs) -> EConstruct (subst_ty sub t, List.map go xs)
    | EComma xs -> EComma (List.map go xs)
    | ENew nw -> ENew { nw with nw_ty = subst_ty sub nw.nw_ty;
                                nw_count = (match nw.nw_count with Some x -> Some (go x) | None -> None);
                                nw_args = (match nw.nw_args with Some xs -> Some (List.map go xs) | None -> None);
                                nw_placement = (match nw.nw_placement with Some x -> Some (go x) | None -> None) }
    | EDelete (a, arr) -> EDelete (go a, arr)
    | ELambda lam -> ELambda { lam with lam_body = subst_stmt sub lam.lam_body;
                                         lam_params = List.map (fun (n, t, d) -> (n, subst_ty sub t, (match d with Some x -> Some (go x) | None -> None))) lam.lam_params;
                                         lam_ret = (match lam.lam_ret with Some t -> Some (subst_ty sub t) | None -> None);
                                         lam_captures = List.map (fun (n, r, i) -> (n, r, (match i with Some x -> Some (go x) | None -> None))) lam.lam_captures }
    | EQual q -> EQual (List.map (fun (n, args) -> (n, List.map (subst_targ sub) args)) q)
    | EScopeField (a, q) -> EScopeField (go a, List.map (fun (n, args) -> (n, List.map (subst_targ sub) args)) q)
    | other -> other in
  { e with e = e' }

and subst_stmt sub st =
  let go s = subst_stmt sub s in
  let ge e = subst_expr sub e in
  let opt f = function None -> None | Some x -> Some (f x) in
  let s' =
    match st.s with
    | SBlock ss -> SBlock (List.map go ss)
    | SDecl ds -> SDecl (List.map (fun d -> { d with dty = subst_ty sub d.dty; dinit = subst_dinit sub d.dinit }) ds)
    | SExpr e -> SExpr (opt ge e)
    | SIf (c, a, b) -> SIf (ge c, go a, opt go b)
    | SIfConstexpr (c, a, b) -> SIfConstexpr (ge c, go a, opt go b)
    | SWhile (c, b) -> SWhile (ge c, go b)
    | SDoWhile (b, c) -> SDoWhile (go b, ge c)
    | SFor (i, c, stp, b) -> SFor (opt go i, opt ge c, opt ge stp, go b)
    | SForRange (d, r, b) -> SForRange ({ d with dty = subst_ty sub d.dty; dinit = subst_dinit sub d.dinit }, ge r, go b)
    | SSwitch (v, arms) -> SSwitch (ge v, List.map (fun (l, ss) -> (opt ge l, List.map go ss)) arms)
    | SReturn e -> SReturn (opt ge e)
    | SLabel (n, inner) -> SLabel (n, go inner)
    | SStaticAssert (e, m) -> SStaticAssert (ge e, m)
    | STypedef pairs -> STypedef (List.map (fun (n, t) -> (n, subst_ty sub t)) pairs)
    | SEnumDecl (ed, ds) ->
        SEnumDecl ({ ed with eitems = List.map (fun (n, eo, a) -> (n, (match eo with Some e -> Some (ge e) | None -> None), a)) ed.eitems;
                             eunder = (match ed.eunder with Some t -> Some (subst_ty sub t) | None -> None) },
                   List.map (fun d -> { d with dty = subst_ty sub d.dty; dinit = subst_dinit sub d.dinit }) ds)
    | other -> other in
  { st with s = s' }

and subst_dinit sub = function
  | NoInit -> NoInit
  | InitExpr e -> InitExpr (subst_expr sub e)
  | InitListE xs -> InitListE (List.map (subst_expr sub) xs)
  | InitCtor xs -> InitCtor (List.map (subst_expr sub) xs)
  | InitStr s -> InitStr s

let subst_funcdef sub (fd : funcdef) : funcdef =
  { fd with
    fret = (match fd.fret with Some t -> Some (subst_ty sub t) | None -> None);
    fparams = List.map (fun p -> { p with pty = subst_ty sub p.pty; pdefault = (match p.pdefault with Some e -> Some (subst_expr sub e) | None -> None) }) fd.fparams;
    fbody = (match fd.fbody with Some b -> Some (subst_stmt sub b) | None -> None);
    finit = List.map (fun it -> { it with iargs = List.map (subst_expr sub) it.iargs }) fd.finit }

let seq_head_opt s = match Seq.uncons s with None -> None | Some (x, _) -> Some x

let sub_list list start len =
  let rec drop n = function
    | [] -> []
    | _ :: xs when n > 0 -> drop (n - 1) xs
    | xs -> xs in
  let rec take n = function
    | [] -> [] | _ :: _ when n <= 0 -> []
    | x :: xs -> x :: take (n - 1) xs in
  take len (drop start list)

let eval_const_int_fwd : (state -> (string * Z.t) list -> expr -> Z.t option) ref =
  ref (fun _ _ _ -> None)

(* ---------- type resolution ---------- *)

(* Cycle guard for typedef/using/enum-underlying resolution: no cyclic
   or self-referential alias chain may ever spin the compiler. *)
let resolve_guarded (st : state) (key : string) (at : loc) (f : unit -> rty) : rty =
  if List.mem key !(st.typedef_active) then
    fail "UPLCXX-E4004" at ("cyclic typedef involving '" ^ key ^ "'")
  else begin
    st.typedef_active := key :: !(st.typedef_active);
    let r =
      try f ()
      with exn ->
        st.typedef_active := List.filter ((<>) key) !(st.typedef_active);
        raise exn in
    st.typedef_active := List.filter ((<>) key) !(st.typedef_active);
    r
  end

(* True when [ty] is exactly the bare named type [alias_last]: inserting
   such an alias (typedef enum E {...} E; / typedef struct S {...} S; /
   using T = T;) would make name resolution chase itself forever.  The
   underlying tag (enum/class) is looked up directly instead. *)
let is_self_named_ty (alias_last : string) (ty : ty) : bool =
  let rec strip = function TyConst t -> strip t | t -> t in
  match strip ty with
  | TyNamed [ (n, []) ] -> n = alias_last
  | _ -> false

let register_typedef_entry (st : state) (key : string) (ty : ty) : unit =
  let last =
    match String.split_on_char ':' key |> List.filter ((<>) "") with
    | [] -> key
    | ls -> List.nth ls (List.length ls - 1) in
  if not (is_self_named_ty last ty) then begin
    Hashtbl.replace st.typedefs key ty;
    Hashtbl.replace st.typedefs last ty
  end

let rec resolve_ty (st : state) (sub : subst) (at : loc) (ty : ty) : rty =
  match ty with
  | TyTParam n ->
      (match List.assoc_opt n sub with
       | Some (CTy t) -> t
       | Some (CInt _) -> fail "UPLCXX-E4001" at ("template parameter " ^ n ^ " is not a type")
       | None -> fail "UPLCXX-E4001" at ("unresolved template type parameter " ^ n))
  | TyVoid -> RVoid
  | TyBool -> RBool
  | TyInt (b, s) -> RInt (b, s)
  | TyFloat b -> RFloat b
  | TyNullptr -> RNullptr
  | TyAuto -> fail "UPLCXX-E4002" at "cannot deduce 'auto' type here"
  | TyConst t -> resolve_ty st sub at t
  | TyPtr t -> RPtr (resolve_ty st sub at t)
  | TyRef t -> RPtr (resolve_ty st sub at t)
  | TyArray (t, cnt) ->
      let rt = resolve_ty st sub at t in
      let n =
        match cnt with
        | Some e ->
            let e = subst_expr sub e in
            (match !eval_const_int_fwd st [] e with
             | Some z -> if Z.fits_int z then Z.to_int z else fail "UPLCXX-E4003" at "array size out of range"
             | None -> fail "UPLCXX-E4003" at "array size is not a constant expression")
        | None -> fail "UPLCXX-E4003" at "incomplete array type" in
      RArray (rt, n)
  | TyFn (r, ps) ->
      RFn (resolve_ty st sub at r,
           List.filter_map (fun (n, t) -> if n = Some "..." then None else Some (resolve_param_ty st sub at t)) ps)
  | TyNamed q -> resolve_qname_ty st sub at q

(* Function-parameter array decay: an array parameter in a parameter
   list is adjusted to a pointer to its element type (a
   multi-dimensional array to a pointer to its row type), in
   declarations and definitions alike.  Reference parameters do not
   decay. *)
and resolve_param_ty st sub at ty =
  let rec strip_const = function TyConst t -> strip_const t | t -> t in
  match strip_const ty with
  | TyArray (t, _) -> RPtr (resolve_ty st sub at t)
  | t -> resolve_ty st sub at t

and resolve_qname_ty st sub at q =
  (* dependent nested type: [Owner<args>::Nested[::Deeper]] *)
  let nested_owner_result =
    match q with
    | (first, fargs) :: rest when fargs <> [] && rest <> [] ->
        let owner_rt = instantiate_template_class st sub at [ (first, []) ] (List.map (resolve_targ st sub at) fargs) in
        let owner_m =
          match owner_rt with RStruct m -> m | RUnion m -> m | _ -> fail "UPLCXX-E4004" at ("unknown type '" ^ String.concat "::" (List.map fst q) ^ "'") in
        let rec walk cur plain_sofar trunc_q = function
          | [] -> if is_union_mangled st cur then RUnion cur else RStruct cur
          | (nm, nargs) :: tl ->
              let plain = plain_sofar ^ "::" ^ nm in
              if nargs <> [] then begin
                let tq = trunc_q @ [ (nm, []) ] in
                let rt = instantiate_template_class st sub at tq (List.map (resolve_targ st sub at) nargs) in
                (match tl with
                 | [] -> rt
                 | _ ->
                     let cm = match rt with RStruct m -> m | RUnion m -> m | _ -> fail "UPLCXX-E4004" at ("unknown type '" ^ plain ^ "'") in
                     walk cm plain tq tl)
              end else begin
                let candidate = cur ^ "__" ^ sanitize nm in
                if Hashtbl.mem st.class_srcs candidate then walk candidate plain (trunc_q @ [ (nm, []) ]) tl
                else (match Hashtbl.find_opt st.typedefs plain with
                  | Some ty ->
                      let rt = resolve_guarded st ("td:" ^ plain) at (fun () -> resolve_ty st sub at ty) in
                      (match tl with
                       | [] -> rt
                       | _ ->
                           let cm = match rt with RStruct m -> m | RUnion m -> m | _ -> fail "UPLCXX-E4004" at ("unknown type '" ^ plain ^ "'") in
                           walk cm plain (trunc_q @ [ (nm, []) ]) tl)
                  | None ->
                      (match Hashtbl.find_opt st.class_by_qual plain with
                       | Some m -> walk m plain (trunc_q @ [ (nm, []) ]) tl
                       | None ->
                           (match find_nested_in_ancestry st sub at cur nm with
                            | Some m -> walk m plain (trunc_q @ [ (nm, []) ]) tl
                            | None -> fail "UPLCXX-E4004" at ("unknown type '" ^ plain ^ "'"))))
              end in
        Some (walk owner_m first [ (first, []) ] rest)
    | _ -> None in
  match nested_owner_result with
  | Some r -> r
  | None ->
  (* template-argument-bearing last segment? *)
  let (segs, last_args) =
    match List.rev q with
    | [] -> ([], [])
    | (ln, la) :: rev_pre -> (List.rev rev_pre @ [ (ln, []) ], la) in
  ignore segs;
  (match last_args with
   | [] -> resolve_named_plain st sub at q
   | _raw_args ->
       let owner_q = sub_list q 0 (List.length q - 1) in
       let tname = fst (List.hd (List.rev q)) in
       let full_q = owner_q @ [ (tname, []) ] in
       let ctargs = List.map (resolve_targ st sub at) _raw_args in
       instantiate_template_class st sub at full_q ctargs)

and resolve_targ st sub at = function
  | ATy t -> CTy (resolve_ty st sub at (subst_ty sub t))
  | AInt e ->
      let e = subst_expr sub e in
      (match !eval_const_int_fwd st [] e with
       | Some z -> CInt z
       | None ->
           (* a type default spelled as a bare name ([class U = T],
              [class Alloc = Wrap<T>]) is parsed as an integer
              expression; recover the type from the substitution or
              by name *)
           (match e.e with
            | EName n ->
                (match List.assoc_opt n sub with
                 | Some ct -> ct
                 | None ->
                     (try CTy (resolve_named_plain st sub at [ (n, []) ])
                      with Lower_error _ ->
                        fail "UPLCXX-E4010" at "template argument is not a constant expression"))
            | _ -> fail "UPLCXX-E4010" at "template argument is not a constant expression"))
  | AName n ->
      (match List.assoc_opt n sub with
       | Some ct -> ct
       | None -> CTy (resolve_named_plain st sub at [ (n, []) ]))

and resolve_named_plain st sub at q =
  let names = List.map fst q in
  let joined = String.concat "::" names in
  let mangled_plain = String.concat "__" names in
  let std_builtin =
    match joined with
    | "std::size_t" | "size_t" -> Some (RInt (32, false))
    | "std::nullptr_t" | "nullptr_t" -> Some RNullptr
    | "std::int8_t" | "int8_t" -> Some (RInt (8, true))
    | "std::uint8_t" | "uint8_t" -> Some (RInt (8, false))
    | "std::int16_t" | "int16_t" -> Some (RInt (16, true))
    | "std::uint16_t" | "uint16_t" -> Some (RInt (16, false))
    | "std::int32_t" | "int32_t" -> Some (RInt (32, true))
    | "std::uint32_t" | "uint32_t" -> Some (RInt (32, false))
    | "std::int64_t" | "int64_t" -> Some (RInt (64, true))
    | "std::uint64_t" | "uint64_t" -> Some (RInt (64, false))
    | "std::intptr_t" -> Some (RInt (32, true))
    | "std::uintptr_t" -> Some (RInt (32, false))
    | "std::ptrdiff_t" -> Some (RInt (32, true))
    | "__builtin_va_list" | "va_list" -> Some (RPtr RVoid)
    | _ -> None in
  match std_builtin with
  | Some r -> r
  | None ->
      (match q with
       | [ (m, []) ] when Hashtbl.mem st.class_srcs m || Hashtbl.mem st.classes m ->
           if is_union_mangled st m then RUnion m else RStruct m
       | _ ->
           (match Hashtbl.find_opt st.class_by_qual joined with
            | Some m -> if is_union_mangled st m then RUnion m else RStruct m
            | None ->
                let inline_ns_lookup =
                  let without_one_segment k =
                    let parts = String.split_on_char ':' k |> List.filter ((<>) "") in
                    List.init (List.length parts) (fun i ->
                      String.concat "::" (List.filteri (fun j _ -> j <> i) parts)) in
                  Hashtbl.to_seq st.class_by_qual |> Seq.filter_map (fun (k, m) ->
                    if List.mem joined (without_one_segment k) || String.ends_with ~suffix:("::" ^ joined) k then Some m else None) |> seq_head_opt in
                (match inline_ns_lookup with
                 | Some m -> if is_union_mangled st m then RUnion m else RStruct m
                 | None ->
                     if Hashtbl.mem st.classes mangled_plain || Hashtbl.mem st.class_srcs mangled_plain then
                       if is_union_mangled st mangled_plain then RUnion mangled_plain else RStruct mangled_plain
                     else
                  (match (match q with [ (n, []) ] -> List.assoc_opt n sub | _ -> None) with
                   | Some (CTy tt) -> tt
                   | _ ->
                       (match Hashtbl.find_opt st.typedefs joined with
                        | Some ty -> resolve_guarded st ("td:" ^ joined) at (fun () -> resolve_ty st sub at ty)
                        | None ->
                            (match Hashtbl.find_opt st.typedefs (last_segment q) with
                             | Some ty -> resolve_guarded st ("td:" ^ last_segment q) at (fun () -> resolve_ty st sub at ty)
                             | None ->
                                 let enum_of key =
                                   match Hashtbl.find_opt st.enums key with
                                   | Some (ed, _) ->
                                       let under =
                                         (match ed.eunder with
                                          | Some tt -> resolve_guarded st ("enum:" ^ key) at (fun () -> resolve_ty st sub at (subst_ty sub tt))
                                          | None -> RInt (32, true)) in
                                       Some (REnum (enum_mangled ed, under))
                                   | None -> None in
                                 (match enum_of joined with
                                  | Some r -> r
                                  | None ->
                                      (match enum_of (last_segment q) with
                                       | Some r -> r
                                       | None ->
                                           (* injected-class-name: a bare
                                              template class name inside its
                                              own template denotes the current
                                              instantiation *)
                                           let tmpl =
                                             match Hashtbl.find_opt st.tmpl_classes joined with
                                             | Some v -> Some v
                                             | None -> Hashtbl.find_opt st.tmpl_classes (last_segment q) in
                                           (match tmpl with
                                            | Some (tps, _) ->
                                                let ctargs =
                                                  let bound = ref ([] : subst) in
                                                  List.map (fun tp ->
                                                    let ct =
                                                      match List.assoc_opt tp.tpname (!bound @ sub) with
                                                      | Some ct -> ct
                                                      | None ->
                                                          (match tp.tpdefault with
                                                           | Some d -> resolve_targ st (!bound @ sub) at d
                                                           | None -> fail "UPLCXX-E4004" at ("unknown type '" ^ joined ^ "'")) in
                                                    bound := (tp.tpname, ct) :: !bound;
                                                    ct) tps in
                                                instantiate_template_class st sub at q ctargs
                                            | None ->
                                                (* bare nested type name inside an
                                                   instantiated class template:
                                                   [NodeElement] for [Idx<T>::NodeElement]
                                                   under the current substitution *)
                                                let target = last_segment q in
                                                let found = ref None in
                                                Hashtbl.iter (fun _qk (tps, cd) ->
                                                  if !found = None
                                                     && List.exists (fun td -> match td with TClass ncd -> ncd.cname = target | _ -> false) cd.cnested then begin
                                                    let get_ctargs =
                                                      let bound = ref ([] : subst) in
                                                      let rec go acc = function
                                                        | [] -> Some (List.rev acc)
                                                        | tp :: rest ->
                                                            let env = !bound @ sub in
                                                            (match List.assoc_opt tp.tpname env with
                                                             | Some ct ->
                                                                 bound := (tp.tpname, ct) :: !bound;
                                                                 go (ct :: acc) rest
                                                             | None ->
                                                                 (match tp.tpdefault with
                                                                  | Some d ->
                                                                      (try
                                                                         let ct = resolve_targ st env at d in
                                                                         bound := (tp.tpname, ct) :: !bound;
                                                                         go (ct :: acc) rest
                                                                       with Lower_error _ -> None)
                                                                  | None -> None)) in
                                                      go [] tps in
                                                    (match get_ctargs with
                                                     | Some ctargs ->
                                                         let _ = instantiate_template_class st sub at cd.cqual ctargs in
                                                         let segs = List.map (fun n -> (n, [])) (List.map fst cd.cqual) in
                                                         let last_seg = (fst (List.hd (List.rev segs)), ctargs) in
                                                         let om = qname_mangle (sub_list segs 0 (List.length segs - 1) @ [ last_seg ]) in
                                                         let cand = om ^ "__" ^ sanitize target in
                                                         if Hashtbl.mem st.class_srcs cand then found := Some cand
                                                     | _ -> ())
                                                  end) st.tmpl_classes;
                                                (match !found with
                                                 | Some m -> if is_union_mangled st m then RUnion m else RStruct m
                                                 | None ->
                                                     (* inherited nested type:
                                                        [Mid::Nested] for a type
                                                        declared in a base of
                                                        [Mid] *)
                                                     let inherited =
                                                       if List.length q < 2 then None else
                                                       let owner_q = sub_list q 0 (List.length q - 1) in
                                                       (try
                                                          (match resolve_ty st sub at (TyNamed owner_q) with
                                                           | RStruct om | RUnion om ->
                                                               find_nested_in_ancestry st sub at om (last_segment q)
                                                           | _ -> None)
                                                        with Lower_error _ -> None) in
                                                     (match inherited with
                                                      | Some m -> if is_union_mangled st m then RUnion m else RStruct m
                                                      | None -> fail "UPLCXX-E4004" at ("unknown type '" ^ joined ^ "'"))))))))))))

(* [Owner::Nested] where [Nested] is declared in a base of [Owner]:
   breadth-first search of the owner's ancestry (via [class_srcs]
   bases) for a nested class mangled [<ancestor>__<Nested>]. *)
and find_nested_in_ancestry st sub at owner_mangled nm =
  let rec bfs seen = function
    | [] -> None
    | m :: rest ->
        if List.mem m seen then bfs seen rest else begin
          let cand = m ^ "__" ^ sanitize nm in
          if Hashtbl.mem st.class_srcs cand then Some cand else
          let bases =
            match Hashtbl.find_opt st.class_srcs m with
            | Some (cd, _, _) ->
                List.filter_map (fun (b : base_spec) ->
                  try
                    (match resolve_ty st sub at (subst_ty sub (TyNamed b.bname)) with
                     | RStruct bm | RUnion bm -> Some bm
                     | _ -> None)
                  with Lower_error _ -> None) cd.cbases
            | None -> [] in
          bfs (m :: seen) (rest @ bases)
        end in
  bfs [] [ owner_mangled ]

and is_union_mangled st m =
  match Hashtbl.find_opt st.class_srcs m with
  | Some (cd, _, _) -> cd.cname = "__union__" || cd_is_union cd
  | None ->
      (match Hashtbl.find_opt st.classes m with
       | Some c -> c.cl_is_union
       | None -> false)

and cd_is_union cd = cd.c_is_union

and enum_mangled (ed : enumdef) =
  let base = match ed.equal with [] -> [ (ed.ename, []) ] | q -> q in
  qname_mangle (List.map (fun (n, _) -> (n, [])) base) ^ "__enum"

and instantiate_template_class st sub at full_q ctargs =
  (* guard: a template whose default argument denotes itself must fail,
     not instantiate forever *)
  let guard_key =
    "tmpl:" ^ String.concat "::" (List.map fst full_q) ^ "<"
    ^ String.concat "," (List.map (function CTy t -> rty_to_string t | CInt z -> "n" ^ Z.to_string z) ctargs) ^ ">" in
  resolve_guarded st guard_key at (fun () -> instantiate_template_class_inner st sub at full_q ctargs)

and instantiate_template_class_inner st sub at full_q ctargs =
  let key = String.concat "::" (List.map fst full_q) in
  let (tparams, cd) =
    match Hashtbl.find_opt st.tmpl_classes key with
    | Some v -> v
    | None ->
        let found =
          Hashtbl.to_seq st.tmpl_classes |> Seq.filter_map (fun (k, v) ->
            if String.ends_with ~suffix:("::" ^ k) key || k = last_segment full_q then Some v else None) |> seq_head_opt in
        (match found with
         | Some v -> v
         | None -> fail "UPLCXX-E4005" at ("unknown class template '" ^ key ^ "'")) in
  if List.length ctargs > List.length tparams then
    fail "UPLCXX-E4006" at ("too many template arguments for " ^ key);
  (* default arguments are evaluated in the environment of the
     already-bound earlier parameters ([int DEFAULT = FIRST],
     [typename U = T], [typename Alloc = MyAlloc<T>]) *)
  let full_ctargs =
    let bound = ref ([] : subst) in
    List.mapi (fun i tp ->
      let ct =
        if i < List.length ctargs then List.nth ctargs i
        else match tp.tpdefault with
          | Some d -> resolve_targ st (!bound @ sub) at d
          | None -> fail "UPLCXX-E4006" at ("missing template argument for " ^ key) in
      bound := (tp.tpname, ct) :: !bound;
      ct) tparams in
  let subst = List.map2 (fun tp ct -> (tp.tpname, ct)) tparams full_ctargs in
  let mangled =
    let segs = List.map (fun n -> (n, [])) (List.map fst full_q) in
    let last = (fst (List.hd (List.rev segs)), full_ctargs) in
    let init = sub_list segs 0 (List.length segs - 1) in
    qname_mangle (init @ [ last ]) in
  if not (Hashtbl.mem st.class_srcs mangled) then
    Hashtbl.replace st.class_srcs mangled (cd, subst, mangled);
  (* register nested types of this instantiation so dependent names
     such as [Idx<T>::NodeElement] (and bare [NodeElement] inside the
     class) resolve to the nested type of the right instantiation *)
  let rec register_nested owner_mangled owner_qual sub nested =
    List.iter (fun td ->
      match td with
      | TClass ncd ->
          let nm = owner_mangled ^ "__" ^ sanitize ncd.cname in
          if not (Hashtbl.mem st.class_srcs nm) then
            Hashtbl.replace st.class_srcs nm (ncd, sub, nm);
          Hashtbl.replace st.class_by_qual (owner_qual ^ "::" ^ ncd.cname) nm;
          register_nested nm (owner_qual ^ "::" ^ ncd.cname) sub ncd.cnested
      | TTemplateClass (ntps, ncd) ->
          Hashtbl.replace st.tmpl_classes (owner_qual ^ "::" ^ ncd.cname) (ntps, ncd)
      | TTypedef (q, ty, _) ->
          let sty = subst_ty sub ty in
          register_typedef_entry st (owner_qual ^ "::" ^ last_segment q) sty
      | TUsingAlias (q, ty) ->
          let sty = subst_ty sub ty in
          register_typedef_entry st (owner_qual ^ "::" ^ last_segment q) sty
      | TEnum ed ->
          let computed =
            let env = ref ([] : (string * Z.t) list) in
            let running = ref (Z.neg Z.one) in
            List.map (fun (n, eopt, _at) ->
              let v =
                match eopt with
                | Some e -> (match !eval_const_int_fwd st !env (subst_expr sub e) with
                             | Some z -> z
                             | None -> Z.add !running Z.one)
                | None -> Z.add !running Z.one in
              running := v;
              env := (n, v) :: !env;
              (n, v)) ed.eitems in
          Hashtbl.replace st.seen_enums (enum_mangled ed) ed;
          Hashtbl.replace st.enums (owner_qual ^ "::" ^ ed.ename) (ed, computed);
          List.iter (fun (n, z) ->
            Hashtbl.replace st.enum_values n (z, enum_mangled ed)) computed
      | _ -> ()) nested in
  register_nested mangled key subst cd.cnested;
  if cd_is_union cd then RUnion mangled else RStruct mangled


(* ---------- registration ---------- *)

let qual_key (q : qname) = String.concat "::" (List.map fst q)

let classdef_full (cd : classdef) : bool =
  cd.cfields <> [] || cd.cmethods <> [] || cd.cbases <> [] || cd.cnested <> []

(* Multi-TU registry merge: a later forward declaration
   ([class PipeClass;]) must never overwrite the full definition
   registered from an earlier TU — doing so loses the class's
   methods/fields and breaks later instantiation lowering (e.g. a
   virtual [Save] calling [file.Put(...)] fails with [E4071]). *)
let register_class_src st (cd : classdef) sub mangled =
  let existing = Hashtbl.find_opt st.class_srcs mangled in
  let keep_existing =
    match existing with
    | Some (old, _, _) -> classdef_full old && not (classdef_full cd)
    | None -> false in
  if not keep_existing then
    Hashtbl.replace st.class_srcs mangled (cd, sub, mangled);
  Hashtbl.replace st.class_by_qual (qual_key cd.cqual) mangled

let register_tmpl_class st key (tps, cd) =
  let keep_existing =
    match Hashtbl.find_opt st.tmpl_classes key with
    | Some (_, old) -> classdef_full old && not (classdef_full cd)
    | None -> false in
  if not keep_existing then
    Hashtbl.replace st.tmpl_classes key (tps, cd)

let rec register_tdecl st = function
  | TClass cd ->
      let mangled = qname_mangle (List.map (fun (n, _) -> (n, [])) cd.cqual) in
      register_class_src st cd [] mangled;
      List.iter (register_nested_decl st mangled (qual_key cd.cqual)) cd.cnested
  | TTemplateClass (tps, cd) ->
      register_tmpl_class st (qual_key cd.cqual) (tps, cd);
      register_tmpl_class st cd.cname (tps, cd)
  | TFunc fd ->
      (match fd.fclass with
       | Some _ -> () (* attached at class build via out-of-line table below *)
       | None ->
           let key =
             match fd.fqual with
             | Some q -> qual_key q
             | None -> qualify_free_name st fd in
           let lst = match Hashtbl.find_opt st.free_fns key with Some l -> l | None -> [] in
           Hashtbl.replace st.free_fns key (lst @ [ fd ]));
      (match fd.fclass with
       | Some owner ->
           let otbl = Hashtbl.find_opt st.class_srcs (sanitize owner) in
           ignore otbl;
           (* stash into a side table keyed by owner qual string *)
           let lst = match Hashtbl.find_opt st.oline_methods owner with Some l -> l | None -> [] in
           Hashtbl.replace st.oline_methods owner (lst @ [ fd ])
       | None -> ());
      (* explicit specialization: fname like [weight_of<bool>] *)
      (match String.index_opt fd.fname '<' with
       | Some lt when String.ends_with ~suffix:">" fd.fname && fd.fclass = None ->
           let base = String.sub fd.fname 0 lt in
           let inner = String.sub fd.fname (lt + 1) (String.length fd.fname - lt - 2) in
           let argsig =
             if inner = "" then [] else List.map String.trim (String.split_on_char ',' inner) in
           let lst = match Hashtbl.find_opt st.spec_fns base with Some l -> l | None -> [] in
           Hashtbl.replace st.spec_fns base ((argsig, fd) :: lst)
       | _ -> ())
  | TTemplateFunc (tps, fd) ->
      st.tmpl_fns := (tps, fd) :: !(st.tmpl_fns);
      (* out-of-line member definitions of class templates attach to the
         class like non-template out-of-line definitions *)
      (match fd.fclass with
       | Some owner ->
           let lst = match Hashtbl.find_opt st.oline_methods owner with Some l -> l | None -> [] in
           if not (List.exists (fun x -> x.fname = fd.fname && x.fparams = fd.fparams) lst) then
             Hashtbl.replace st.oline_methods owner (lst @ [ fd ])
       | None -> ())
  | TVar (q, d) ->
      register_global st q d
  | TTypedef (q, ty, _) ->
      register_typedef_entry st (qual_key q) ty
  | TEnum ed ->
      register_enum st ed
  | TUsingNamespace q -> st.using_ns := qual_string q :: !(st.using_ns)
  | TUsingDecl q -> st.using_decls := qual_string q :: !(st.using_decls)
  | TUsingAlias (q, ty) ->
      register_typedef_entry st (qual_key q) ty
  | TStaticAssert (e, m, at) -> st.static_asserts := (e, m, at, []) :: !(st.static_asserts)
  | TEmpty -> ()

(* Nested declarations of a non-template class: nested classes/types are
   registered under owner-qualified names ([Owner::Nested],
   mangled [Owner__Nested]) with a bare-name fallback, so qualified
   nested types resolve in every type position. *)
and register_nested_decl st owner_mangled owner_qual = function
  | TClass ncd ->
      let nm = owner_mangled ^ "__" ^ sanitize ncd.cname in
      (match Hashtbl.find_opt st.class_srcs nm with
       | Some (old, _, _) when classdef_full old && not (classdef_full ncd) -> ()
       | _ -> Hashtbl.replace st.class_srcs nm (ncd, [], nm));
      Hashtbl.replace st.class_by_qual (owner_qual ^ "::" ^ ncd.cname) nm;
      Hashtbl.replace st.class_by_qual ncd.cname nm;
      (* parser-assigned qualified name (namespaces, anonymous
         nested types) as an additional alias *)
      Hashtbl.replace st.class_by_qual (qual_key ncd.cqual) nm;
      List.iter (register_nested_decl st nm (owner_qual ^ "::" ^ ncd.cname)) ncd.cnested
  | TTemplateClass (tps, ncd) ->
      register_tmpl_class st (owner_qual ^ "::" ^ ncd.cname) (tps, ncd);
      register_tmpl_class st ncd.cname (tps, ncd)
  | TTypedef (q, ty, _) ->
      register_typedef_entry st (owner_qual ^ "::" ^ last_segment q) ty
  | TUsingAlias (q, ty) ->
      register_typedef_entry st (owner_qual ^ "::" ^ last_segment q) ty
  | TEnum ed ->
      register_tdecl st (TEnum ed);
      (match Hashtbl.find_opt st.enums ed.ename with
       | Some v -> Hashtbl.replace st.enums (owner_qual ^ "::" ^ ed.ename) v
       | None -> ())
  | other ->
      register_tdecl st other

and qualify_free_name _st fd =
  match fd.fqual with Some q -> qual_key q | None -> fd.fname

and register_enum st ed =
  let computed = compute_enum_values st ed in
  Hashtbl.replace st.seen_enums (enum_mangled ed) ed;
  Hashtbl.replace st.enums (qual_key ed.equal) (ed, computed);
  Hashtbl.replace st.enums ed.ename (ed, computed);
  List.iter (fun (n, z) ->
    Hashtbl.replace st.enum_values n (z, enum_mangled ed)) computed

and compute_enum_values st ed =
  let env = ref ([] : (string * Z.t) list) in
  let running = ref (Z.neg Z.one) in
  List.map (fun (n, eopt, _at) ->
    let v =
      match eopt with
      | Some e ->
          (match !eval_const_int_fwd st !env e with
           | Some z -> z
           | None -> Z.add !running Z.one)
      | None -> Z.add !running Z.one in
    running := v;
    env := (n, v) :: !env;
    (n, v)) ed.eitems

and register_global st q d =
  let key = qual_key q in
  let g = { g_qname = q; g_mangled = qname_mangle (List.map (fun (n, _) -> (n, [])) q);
            g_ty = RVoid; g_decl = d; g_tu = 0; g_is_static_member_of = None } in
  st.globals := g :: !(st.globals);
  Hashtbl.replace st.global_by_name (last_segment q) g;
  Hashtbl.replace st.globals_by_key key g

(* ---------- class building ---------- *)

let rec get_class (st : state) (mangled : string) : class_c =
  match Hashtbl.find_opt st.classes mangled with
  | Some c -> c
  | None ->
      let (cd, sub, _mg) =
        match Hashtbl.find_opt st.class_srcs mangled with
        | Some v -> v
        | None -> fail "UPLCXX-E4011" dummy_loc ("internal: unknown class " ^ mangled) in
      (* placeholder to break recursion on self-referential fields *)
      let placeholder =
        { cl_mangled = mangled; cl_short = cd.cname; cl_fields = [];
          cl_static_fields = []; cl_bases = []; cl_methods = [];
          cl_polymorphic = false; cl_vtable = []; cl_is_union = cd.c_is_union;
          cl_cd = cd; cl_subst = sub } in
      Hashtbl.replace st.classes mangled placeholder;
      let prev_hint = st.const_class_hint in
      st.const_class_hint <- Some mangled;
      let c =
        (try build_class st mangled cd sub
         with exn -> st.const_class_hint <- prev_hint; raise exn) in
      st.const_class_hint <- prev_hint;
      Hashtbl.replace st.classes mangled c;
      c

and build_class st mangled cd sub =
  (* bases *)
  let bases =
    List.map (fun (b : base_spec) ->
      let bt = resolve_ty st sub cd.cat (subst_ty sub (TyNamed b.bname)) in
      let bm =
        match bt with RStruct m -> m | RUnion m -> m | _ -> fail "UPLCXX-E4012" cd.cat "base class must be a class type" in
      let bc = get_class st bm in
      ignore bc;
      (bm, bt, b.baccess)) cd.cbases in
  let own_fields_raw = List.filter (fun (f : field) -> not f.fld_static) cd.cfields in
  let static_fields_raw = List.filter (fun (f : field) -> f.fld_static) cd.cfields in
  let conv_field (f : field) : cfield_c =
    (* an incomplete [static T x[];] declaration is a forward declaration:
       placeholder bound [1], corrected from the out-of-line definition
       (or in-class initializer) at emission *)
    let fld_ty =
      if f.fld_static then
        (let rec complete = function
           | TyArray (t, None) -> TyArray (complete t, Some { e = EInt (Z.one, ""); at = f.fld_at })
           | TyConst t -> TyConst (complete t)
           | t -> t in
         complete f.fld_ty)
      else
        (* trailing flexible array member ([int32_t Offsets[];]):
           zero elements of storage *)
        (let rec complete_flex = function
           | TyArray (t, None) -> TyArray (complete_flex t, Some { e = EInt (Z.zero, ""); at = f.fld_at })
           | TyConst t -> TyConst (complete_flex t)
           | t -> t in
         complete_flex f.fld_ty) in
    let rt = resolve_ty st sub f.fld_at (subst_ty sub fld_ty) in
    { cf_name = f.fld_name; cf_ty = rt; cf_is_ref = (match f.fld_ty with TyRef _ | TyConst (TyRef _) -> true | _ -> false);
      cf_init = (match f.fld_init with Some e -> Some (subst_expr sub e) | None -> None);
      cf_static = f.fld_static; cf_access = f.fld_access; cf_at = f.fld_at; cf_rt = rt;
      cf_bw = f.fld_bw } in
  let fields = List.map conv_field own_fields_raw in
  let static_fields = List.map conv_field static_fields_raw in
  (* methods: in-class + out-of-line attached *)
  let oline =
    let owner_qual = qual_key cd.cqual in
    let by_qual = match Hashtbl.find_opt st.oline_methods owner_qual with Some l -> l | None -> [] in
    let by_short = match Hashtbl.find_opt st.oline_methods cd.cname with Some l -> l | None -> [] in
    let by_mangled = match Hashtbl.find_opt st.oline_methods mangled with Some l -> l | None -> [] in
    let by_mangled_qual =
      match Hashtbl.find_opt st.oline_methods (String.concat "::" (String.split_on_char '_' mangled)) with Some l -> l | None -> [] in
    by_qual @ by_short @ by_mangled @ by_mangled_qual in
  let all_fds =
    (* in-class methods of template classes carry class tparams implicitly
       via [sub]; out-of-line methods for template instantiations also
       get [sub] applied *)
    (cd.cmethods @ oline) |> List.map (subst_funcdef sub) in
  let methods = List.map (method_c_of st mangled sub) all_fds in
  let has_user_ctor = List.exists (fun m -> m.cm_is_ctor && not m.cm_synthesized) methods in
  let has_user_dtor = List.exists (fun m -> m.cm_is_dtor && not m.cm_synthesized) methods in
  let methods =
    methods
    @ (if has_user_ctor then [] else [ synth_ctor st mangled cd sub ])
    @ (if has_user_dtor then [] else [ synth_dtor st mangled cd sub ]) in
  let polymorphic =
    List.exists (fun m -> m.cm_fd.fflags.fl_virtual || m.cm_fd.fflags.fl_pure) methods
    || List.exists (fun (bm, _, _) -> (get_class st bm).cl_polymorphic) bases in
  let vtable = compute_vtable st mangled bases methods polymorphic in
  (* mark virtual overrides: a method whose key matches a base slot is virtual *)
  let methods =
    List.map (fun m ->
      if polymorphic && List.mem m.cm_key vtable then
        (if m.cm_fd.fflags.fl_virtual then m else { m with cm_fd = { m.cm_fd with fflags = { m.cm_fd.fflags with fl_virtual = true } } })
      else m) methods in
  { cl_mangled = mangled; cl_short = cd.cname; cl_fields = fields;
    cl_static_fields = static_fields; cl_bases = bases; cl_methods = methods;
    cl_polymorphic = polymorphic; cl_vtable = vtable;
    cl_is_union = cd.c_is_union; cl_cd = cd; cl_subst = sub }

and method_c_of st mangled sub (fd : funcdef) : cmethod_c =
  let is_ctor = fd.fret = None && not (String.starts_with ~prefix:"~" fd.fname) in
  let is_dtor = String.starts_with ~prefix:"~" fd.fname in
  let params =
    List.filter (fun p -> p.pname <> Some "...") fd.fparams
    |> List.map (fun p ->
         let is_ref = (match p.pty with TyRef _ -> true | TyConst (TyRef _) -> true | _ -> false) in
         let pty' = subst_ty sub p.pty in
         let rt = if is_ref then resolve_ty st sub p.pat pty' else resolve_param_ty st sub p.pat pty' in
         (p.pname, rt, is_ref, p.pdefault)) in
  let ret =
    if is_ctor || is_dtor then RVoid
    else resolve_ty st sub fd.fat (subst_ty sub (Option.value fd.fret ~default:TyVoid)) in
  let param_rtys = List.map (fun (_, t, _, _) -> t) params in
  let variadic = List.exists (fun p -> p.pname = Some "...") fd.fparams in
  let key = fd.fname ^ "(" ^ params_mangle param_rtys ^ (if variadic then ",..." else "") ^ ")" in
  let mname =
    if is_ctor then mangled ^ "__ctor__" ^ params_mangle param_rtys
    else if is_dtor then mangled ^ "__dtor"
    else mangled ^ "__" ^ operator_suffix_or_name fd.fname ^ "__" ^ params_mangle param_rtys ^ (if variadic then "__va" else "") in
  { cm_fd = fd; cm_mangled = mname; cm_ret = ret; cm_params = params;
    cm_key = key; cm_is_ctor = is_ctor; cm_is_dtor = is_dtor; cm_synthesized = false }

and operator_suffix_or_name n =
  if String.starts_with ~prefix:"operator" n then operator_suffix n else sanitize n

and synth_ctor _st mangled cd _sub =
  let fd = { fname = cd.cname; fclass = Some mangled; fqual = None; fret = None;
             fparams = []; fbody = None; finit = []; fflags = default_flags ();
             fat = cd.cat; ftu = cd.ctu; ftparams = []; faccess = `Public } in
  { (method_c_of _st mangled _sub fd) with cm_synthesized = true }

and synth_dtor _st mangled cd _sub =
  let fd = { fname = "~" ^ cd.cname; fclass = Some mangled; fqual = None; fret = None;
             fparams = []; fbody = None; finit = []; fflags = default_flags ();
             fat = cd.cat; ftu = cd.ctu; ftparams = []; faccess = `Public } in
  { (method_c_of _st mangled _sub fd) with cm_synthesized = true }

and compute_vtable st _mangled bases methods polymorphic =
  if not polymorphic then [] else begin
    let rec base_slots = function
      | [] -> []
      | (bm, _, _) :: _ ->
          let bc = get_class st bm in
          if bc.cl_polymorphic then bc.cl_vtable else [] in
    let slots = ref (base_slots bases) in
    let replace_dtor key =
      let rec go acc = function
        | [] -> List.rev acc @ [ key ]
        | s :: rest -> if String.starts_with ~prefix:"~" s then List.rev acc @ key :: rest else go (s :: acc) rest in
      slots := go [] !slots in
    List.iter (fun m ->
      let has_dtor_slot = List.exists (fun k -> String.starts_with ~prefix:"~" k) !slots in
      if m.cm_is_dtor && (m.cm_fd.fflags.fl_virtual || has_dtor_slot) then replace_dtor m.cm_key
      else if m.cm_fd.fflags.fl_virtual || m.cm_fd.fflags.fl_pure || m.cm_fd.fflags.fl_override then begin
        if List.mem m.cm_key !slots then ()
        else slots := !slots @ [ m.cm_key ]
      end) methods;
    !slots
  end

(* field lookup incl. bases (first match) *)
let rec find_field (st : state) (mangled : string) (name : string) : (cfield_c * string * int) option =
  (* returns field, owning class mangled, base index (-1 own, >=0 base idx) *)
  let c = get_class st mangled in
  match List.find_opt (fun f -> f.cf_name = name) c.cl_fields with
  | Some f -> Some (f, mangled, -1)
  | None ->
      let rec go idx = function
        | [] -> None
        | (bm, _, _) :: rest ->
            (match find_field st bm name with
             | Some (f, owner, _) -> Some (f, owner, idx)
             | None -> go (idx + 1) rest) in
      go 0 c.cl_bases

let rec find_method (st : state) (mangled : string) (name : string) : (cmethod_c * string) list =
  let c = get_class st mangled in
  let own = List.filter (fun m -> m.cm_fd.fname = name && not m.cm_is_ctor && not m.cm_is_dtor) c.cl_methods |> List.map (fun m -> (m, mangled)) in
  let from_bases =
    List.concat_map (fun (bm, _, _) -> find_method st bm name) c.cl_bases in
  own @ from_bases

let find_ctor (st : state) (mangled : string) : cmethod_c list =
  let c = get_class st mangled in
  List.filter (fun m -> m.cm_is_ctor) c.cl_methods

let dtor_slot_index (st : state) (mangled : string) : int option =
  let c = get_class st mangled in
  let idx = ref (-1) and found = ref None in
  List.iteri (fun i k -> if String.starts_with ~prefix:"~" k then found := Some i; incr idx) c.cl_vtable;
  ignore idx;
  !found

let find_dtor (st : state) (mangled : string) : cmethod_c option =
  let c = get_class st mangled in
  List.find_opt (fun m -> m.cm_is_dtor) c.cl_methods

(* Conversion operators are declared as [operator <type-id>]; their stored
   fname is "operator" followed by a type spelling (alphanumeric), unlike
   symbolic operators and operator new/delete. *)
let is_conversion_op_name n =
  String.starts_with ~prefix:"operator" n
  && not (List.mem n [ "operator new"; "operator new[]"; "operator delete"; "operator delete[]" ])
  && String.length n > 8
  && (let c = n.[8] in (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_')

let is_arith_or_ptr_rty = function
  | RInt _ | RBool | RFloat _ | REnum _ | RPtr _ | RNullptr -> true
  | _ -> false

let find_conversion_op (st : state) (am : string) (target : rty) : cmethod_c option =
  let convs =
    let rec go seen = function
      | [] -> []
      | m :: rest ->
          if List.mem m.cm_mangled seen then go seen rest
          else if is_conversion_op_name m.cm_fd.fname && m.cm_params = [] then m :: go (m.cm_mangled :: seen) rest
          else go seen rest in
    let c = get_class st am in
    go [] (c.cl_methods @ List.concat_map (fun (bm, _, _) -> (get_class st bm).cl_methods) c.cl_bases) in
  (match List.find_opt (fun m -> m.cm_ret = target) convs with
   | Some m -> Some m
   | None ->
       (* integral/pointer conversion chain: convert, then C-cast *)
       if is_arith_or_ptr_rty target then
         List.find_opt (fun m -> is_arith_or_ptr_rty m.cm_ret) convs
       else None)

let is_class_rty = function RStruct _ | RUnion _ -> true | _ -> false
let class_of_rty = function RStruct m -> Some m | RUnion m -> Some m | _ -> None
let pointee_class = function RPtr t -> class_of_rty t | t -> class_of_rty t

let rec all_fields st mangled =
  (* flattened (field, owner, base_idx) in layout order: bases first then own.
     NOT used for storage layout (C struct embeds bases), only for init/destroy order walks. *)
  let c = get_class st mangled in
  let base_fields =
    List.concat_map (fun (bm, _, _) -> all_fields st bm) c.cl_bases in
  base_fields @ List.map (fun f -> (f, mangled)) c.cl_fields

(* layout: mirror backend (ILP32, pack 8, align = min(size,4) capped by pack) *)
let rec rty_size_align st = function
  | RVoid -> (0, 1)
  | RBool -> (1, 1)
  | RInt (b, _) -> let s = (b + 7) / 8 in (s, min s 4)
  | RFloat b -> let s = b / 8 in (s, min s 4)
  | RPtr _ -> (4, 4)
  | RFn _ -> (4, 4)
  | RNullptr -> (4, 4)
  | RArray (t, n) -> let (s, a) = rty_size_align st t in (s * n, a)
  | REnum (_, u) -> rty_size_align st u
  | RStruct m -> struct_layout st m |> (fun (_, sz, al) -> (sz, al))
  | RUnion m -> struct_layout st m |> (fun (_, sz, al) -> (sz, al))

and struct_layout st mangled =
  let c = get_class st mangled in
  let pack = 8 in
  let align_up x a = if a <= 1 then x else ((x + a - 1) / a) * a in
  let offset = ref 0 and max_al = ref 1 in
  let place sz al =
    let eff = min al pack in
    max_al := max !max_al eff;
    offset := align_up !offset eff;
    let at = !offset in
    offset := at + sz;
    at in
  ignore place;
  let offsets = Hashtbl.create 32 in
  let base_off = ref 0 in
  if c.cl_is_union then begin
    List.iter (fun f ->
      let (sz, al) = rty_size_align st f.cf_ty in
      max_al := max !max_al (min al pack);
      Hashtbl.replace offsets f.cf_name 0;
      offset := max !offset sz) c.cl_fields;
    (offsets, align_up !offset (min !max_al pack), min !max_al pack)
  end else begin
    (* own vptr precedes bases unless the primary base already carries one *)
    if c.cl_polymorphic
       && (match c.cl_bases with
           | [] -> true
           | (bm, _, _) :: _ -> not (get_class st bm).cl_polymorphic)
    then begin ignore (place 4 4) end;
    List.iteri (fun idx (bm, bt, _) ->
      let (sz, al) = rty_size_align st bt in
      let at = place sz al in
      if idx = 0 then base_off := at;
      (* inherited field offsets = base offset + inner offset *)
      let (inner, _, _) = struct_layout st bm in
      Hashtbl.iter (fun n o -> Hashtbl.replace offsets n (at + o)) inner) c.cl_bases;
    List.iter (fun f ->
      let (sz, al) = rty_size_align st f.cf_ty in
      let at = place sz al in
      Hashtbl.replace offsets f.cf_name at) c.cl_fields;
    (offsets, align_up !offset (min !max_al pack), min !max_al pack)
  end

(* Source-level object layout for [sizeof]/[alignof]: the host LP64 C++
   model (8-byte pointers, tail-padding reuse for base subobjects), which
   is the ABI the differential tests measure against.  Storage in the
   generated ILP32 C keeps its own layout (see [struct_layout]); LP64
   sizes are >= storage sizes, so allocations sized by [sizeof] are safe
   and runtime values match a host [clang++] run bit-for-bit. *)
let rec lp64_class_layout (st : state) (cm : string) : int * int * int =
  (* (non-virtual size, alignment, full size) *)
  let align_up x a = if a <= 1 then x else ((x + a - 1) / a) * a in
  let c = get_class st cm in
  if c.cl_is_union then begin
    let (sz, al) =
      List.fold_left (fun (msz, mal) f ->
        let (s, a) = lp64_size_align st f.cf_ty in
        (max msz s, max mal a)) (1, 1) c.cl_fields in
    let dsize = align_up sz al in
    (dsize, al, dsize)
  end else begin
    let offset = ref 0 and max_al = ref 1 in
    let place sz al =
      offset := align_up !offset al;
      max_al := max !max_al al;
      offset := !offset + sz in
    let needs_vptr =
      c.cl_polymorphic
      && (match c.cl_bases with
          | [] -> true
          | (bm, _, _) :: _ -> not (get_class st bm).cl_polymorphic) in
    if needs_vptr then place 8 8;
    List.iter (fun (bm, _, _) ->
      let (nv_b, al_b, _) = lp64_class_layout st bm in
      place nv_b al_b) c.cl_bases;
    let bf_ty : rty option ref = ref None in
    let bf_left = ref 0 in
    List.iter (fun f ->
      match f.cf_bw with
      | Some w ->
          let (usz, ual) = lp64_size_align st f.cf_ty in
          (match !bf_ty with
           | Some t when t = f.cf_ty && w <= !bf_left -> bf_left := !bf_left - w
           | _ ->
               place usz ual;
               bf_ty := Some f.cf_ty;
               bf_left := usz * 8 - w)
      | None ->
          bf_ty := None; bf_left := 0;
          let (sz, al) = lp64_size_align st f.cf_ty in
          place sz al) c.cl_fields;
    let nv = if !offset = 0 then 1 else !offset in
    (nv, !max_al, align_up nv !max_al)
  end

and lp64_size_align (st : state) (rt : rty) : int * int =
  match rt with
  | RVoid -> (1, 1)
  | RBool -> (1, 1)
  | RInt (b, _) -> let s = (b + 7) / 8 in (s, if s >= 8 then 8 else s)
  | RFloat 32 -> (4, 4)
  | RFloat _ -> (8, 8)
  | RPtr _ | RFn _ | RNullptr -> (8, 8)
  | RArray (t, n) -> let (s, a) = lp64_size_align st t in (s * n, a)
  | REnum (_, u) -> lp64_size_align st u
  | RStruct m | RUnion m ->
      let (_, al, dsize) = lp64_class_layout st m in
      (dsize, al)

let lp64_size_of (st : state) (rt : rty) : int = fst (lp64_size_align st rt)
let lp64_align_of (st : state) (rt : rty) : int = snd (lp64_size_align st rt)

(* ---------- constexpr evaluator ---------- *)

exception Const_fail
exception Const_return of cval
exception Const_break
exception Const_continue

let const_steps = ref 0
let const_depth = ref 0

let trunc_to_bits z bits signed =
  let modulus = Z.shift_left Z.one bits in
  let r = Z.rem z modulus in
  if signed && Z.compare r (Z.shift_left Z.one (bits - 1)) >= 0 then Z.sub r modulus else r

let rec zero_val_for (st : state) (rt : rty) : cval =
  match rt with
  | RBool -> CVBool false
  | RInt _ | RPtr _ | RNullptr | RFn _ -> CVInt Z.zero
  | RFloat _ -> CVFloat 0.0
  | REnum _ -> CVInt Z.zero
  | RArray (t, n) ->
      let tbl = Hashtbl.create 4 in
      for i = 0 to n - 1 do Hashtbl.replace tbl (string_of_int i) (zero_val_for st t) done;
      CVObj ("__array", tbl)
  | RStruct m | RUnion m ->
      if !const_depth > 64 then CVObj (m, Hashtbl.create 4) else begin
        incr const_depth;
        let c = get_class st m in
        let tbl = Hashtbl.create 16 in
        List.iter (fun f ->
          let v =
            match f.cf_init with
            | Some e ->
                (try eval_const st (ref []) None e with Const_fail -> zero_val_for st f.cf_ty)
            | None -> zero_val_for st f.cf_ty in
          Hashtbl.replace tbl f.cf_name v) c.cl_fields;
        decr const_depth;
        CVObj (m, tbl)
      end
  | RVoid -> CVInt Z.zero

and eval_const (st : state) (env : (string * cval) list ref) (this_obj : cval option) (e : expr) : cval =
  incr const_steps;
  if !const_steps > 2000000 then raise Const_fail;
  match e.e with
  | EInt (z, _) -> CVInt z
  | EBoolLit b -> CVBool b
  | ECharLit v -> CVInt (Z.of_int v)
  | EFloat raw -> (try CVFloat (float_of_string raw) with _ -> raise Const_fail)
  | EStr s -> CVStr s
  | EThis -> (match this_obj with Some o -> o | None -> raise Const_fail)
  | EName name ->
      (match List.assoc_opt name !env with
       | Some v -> v
       | None ->
           (match this_obj with
            | Some (CVObj (cm, tbl)) ->
                (match Hashtbl.find_opt tbl name with
                 | Some v -> v
                 | None ->
                     (match find_field st cm name with
                      | Some _ -> raise Const_fail
                      | None -> eval_const_name_global st name))
            | _ ->
                (* in-class const integral member used as an array bound
                   (e.g. [int P[(int)ROUNDS + 2]]) while its own class is
                   being built: resolve via the class under construction *)
                let hint_val =
                  (match st.const_class_hint with
                   | None -> None
                   | Some cm ->
                       (match Hashtbl.find_opt st.class_srcs cm with
                        | None -> None
                        | Some (cd, sub, _) ->
                            (match List.find_opt (fun f -> f.fld_name = name && f.fld_const) cd.cfields with
                             | Some f ->
                                 (match f.fld_init with
                                  | Some e ->
                                      let key = "hint:" ^ cm ^ ":" ^ name in
                                      if Hashtbl.mem st.const_active key then None
                                      else begin
                                        Hashtbl.replace st.const_active key ();
                                        (try
                                           let v = eval_const st env None (subst_expr sub e) in
                                           Hashtbl.remove st.const_active key;
                                           Some v
                                         with Const_fail ->
                                           Hashtbl.remove st.const_active key;
                                           None)
                                      end
                                  | None -> None)
                             | None -> None))) in
                (match hint_val with
                 | Some v -> v
                 | None -> eval_const_name_global st name)))
  | EQual q -> eval_const_qual st env this_obj q
  | EField (base, fname, _arrow) ->
      let bv = eval_const st env this_obj base in
      (match bv with
       | CVObj (cm, tbl) ->
           (match Hashtbl.find_opt tbl fname with
            | Some v -> v
            | None ->
                (match obj_base_field st tbl cm fname with
                 | Some v -> v
                 | None -> raise Const_fail))
       | _ -> raise Const_fail)
  | EIndex (base, idx) ->
      let bv = eval_const st env this_obj base in
      let iv = eval_const st env this_obj idx in
      (match bv, iv with
       | CVObj (cm, _), CVInt z ->
           (match List.find_opt (fun m -> m.cm_fd.fname = "operator[]") (get_class st cm).cl_methods with
            | Some m -> call_const_method st m bv [ iv ]
            | None ->
                (match bv with
                 | CVObj (_, tbl) ->
                     (match Hashtbl.find_opt tbl (Z.to_string z) with Some v -> v | None -> raise Const_fail)
                 | _ -> raise Const_fail))
       | _ -> raise Const_fail)
  | ECall (callee, args) -> eval_const_call st env this_obj callee args
  | EConstruct (ty, args) ->
      let rt = resolve_ty st [] e.at ty in
      (match rt with
       | RStruct m | RUnion m ->
           let argvals = List.map (eval_const st env this_obj) args in
           construct_const_obj st m argvals
       | RInt (b, sg) ->
           (match args with [ a ] ->
             (match eval_const st env this_obj a with CVInt z -> CVInt (trunc_to_bits z b sg) | CVBool bb -> CVInt (Z.of_int (if bb then 1 else 0)) | _ -> raise Const_fail)
            | _ -> raise Const_fail)
       | RBool ->
           (match args with [ a ] -> CVBool (truthy (eval_const st env this_obj a)) | _ -> raise Const_fail)
       | RFloat _ ->
           (match args with [ a ] ->
             (match eval_const st env this_obj a with CVFloat f -> CVFloat f | CVInt z -> CVFloat (float_of_string (Z.to_string z)) | _ -> raise Const_fail)
            | _ -> raise Const_fail)
       | RPtr _ | REnum _ | RArray _ -> (match args with [ a ] -> eval_const st env this_obj a | _ -> raise Const_fail)
       | _ -> raise Const_fail)
  | EUnary (op, a) ->
      let av = eval_const st env this_obj a in
      (match op, av with
       | "-", CVInt z -> CVInt (Z.neg z)
       | "-", CVObj _ -> const_operator_call st av "operator-" []
       | "+", v -> v
       | "!", v -> CVBool (not (truthy v))
       | "~", CVInt z -> CVInt (Z.lognot z)
       | "nullptr", _ -> CVInt Z.zero
       | "*", CVObj _ -> const_operator_call st av "operator*" []
       | "&", _ -> raise Const_fail
       | _, _ -> raise Const_fail)
  | EBinary (op, a, b) ->
      let av = eval_const st env this_obj a in
      (match op with
       | "&&" -> if not (truthy av) then CVBool false else CVBool (truthy (eval_const st env this_obj b))
       | "||" -> if truthy av then CVBool true else CVBool (truthy (eval_const st env this_obj b))
       | _ ->
           let bv = eval_const st env this_obj b in
           const_binary st op av bv)
  | ETernary (c, a, b) ->
      if truthy (eval_const st env this_obj c) then eval_const st env this_obj a else eval_const st env this_obj b
  | ECast (_, ty, a) | ECppCast (_, ty, a) ->
      let av = eval_const st env this_obj a in
      (match resolve_ty st [] e.at ty with
       | RInt (bits, sg) ->
           (match av with
            | CVInt z -> CVInt (trunc_to_bits z bits sg)
            | CVBool bb -> CVInt (Z.of_int (if bb then 1 else 0))
            | CVFloat f -> CVInt (trunc_to_bits (Z.of_float f) bits sg)
            | CVObj _ -> av
            | CVStr _ -> raise Const_fail)
       | RBool -> CVBool (truthy av)
       | RFloat _ ->
           (match av with CVInt z -> CVFloat (float_of_string (Z.to_string z)) | CVFloat _ -> av | _ -> raise Const_fail)
       | _ -> av)
  | ESizeofTy ty ->
      let rt = resolve_ty st [] e.at ty in
      CVInt (Z.of_int (lp64_size_of st rt))
  | EAlignofTy ty ->
      let rt = resolve_ty st [] e.at ty in
      CVInt (Z.of_int (lp64_align_of st rt))
  | ESizeof a ->
      (match a.e with
       | EStr s -> CVInt (Z.of_int (String.length s + 1))
       | _ -> raise Const_fail)
  | EAssign (op, lhs, rhs) ->
      let rv = eval_const st env this_obj rhs in
      const_assign st env this_obj op lhs rv
  | EIncDec (a, delta, postfix) ->
      let old = eval_const st env this_obj a in
      let nv = (match old with CVInt z -> CVInt (Z.add z (Z.of_int delta)) | _ -> raise Const_fail) in
      ignore (const_assign st env this_obj "=" a nv);
      if postfix then old else nv
  | EComma xs ->
      (match List.rev xs with
       | [] -> raise Const_fail
       | last :: rev_rest ->
           List.iter (fun x -> ignore (eval_const st env this_obj x)) (List.rev rev_rest);
           eval_const st env this_obj last)
  | EInitList _ -> raise Const_fail
  | _ -> raise Const_fail

and truthy = function CVInt z -> not (Z.equal z Z.zero) | CVBool b -> b | CVFloat f -> f <> 0.0 | CVObj _ -> true | CVStr _ -> true

and obj_base_field st tbl cm fname =
  let c = get_class st cm in
  let rec go = function
    | [] -> None
    | (bm, _, _) :: rest ->
        (match c.cl_bases with _ -> ());
        (match Hashtbl.find_opt tbl ("__base_" ^ bm) with
         | Some (CVObj (_, btbl)) ->
             (match Hashtbl.find_opt btbl fname with
              | Some v -> Some v
              | None -> (match obj_base_field st btbl bm fname with Some v -> Some v | None -> go rest))
         | _ -> go rest) in
  ignore c;
  go c.cl_bases

and eval_const_name_global st name =
  (match Hashtbl.find_opt st.enum_values name with
   | Some (z, _) -> CVInt z
   | None ->
       let cache_key = "g:" ^ name in
       (match Hashtbl.find_opt st.const_cache cache_key with
        | Some v -> v
        | None ->
            if Hashtbl.mem st.const_active cache_key then raise Const_fail else begin
              Hashtbl.replace st.const_active cache_key ();
              let result =
                (try
                   (match Hashtbl.find_opt st.global_by_name name with
                    | Some g ->
                        (match g.g_decl.dinit with
                         | InitExpr e -> eval_const st (ref []) None e
                         | InitListE xs -> CVObj ("__array", Hashtbl.of_seq (List.to_seq (List.mapi (fun i x -> (string_of_int i, eval_const st (ref []) None x)) xs)))
                         | InitCtor xs -> eval_const st (ref []) None { e = EConstruct (g.g_decl.dty, xs); at = g.g_decl.dat }
                         | NoInit -> raise Const_fail
                         | InitStr s -> CVStr s)
                    | None -> raise Const_fail)
                 with Const_fail -> Hashtbl.remove st.const_active cache_key; raise Const_fail) in
              Hashtbl.remove st.const_active cache_key;
              Hashtbl.replace st.const_cache cache_key result;
              result
            end))

and eval_const_qual st env this_obj q =
  let names = List.map fst q in
  let joined = String.concat "::" names in
  (match Hashtbl.find_opt st.enum_values (last_segment q) with
   | Some (z, em) ->
       let enum_ok =
         match List.rev names with
         | _ :: rev_pre ->
             let scope = String.concat "::" (List.rev rev_pre) in
             scope = "" || String.ends_with ~suffix:scope em || sanitize scope = String.sub em 0 (String.length scope)
         | [] -> true in
       if enum_ok then CVInt z else eval_const_name_global st (last_segment q)
   | None ->
       (* Class::static_field *)
       let owner = sub_list names 0 (List.length names - 1) in
       let fname = last_segment q in
       let mangled = String.concat "__" owner in
       ignore (env, this_obj, joined);
       eval_const_static_field st mangled fname)

and eval_const_static_field st mangled fname =
  let key = "s:" ^ mangled ^ "::" ^ fname in
  (match Hashtbl.find_opt st.const_cache key with
   | Some v -> v
   | None ->
       if Hashtbl.mem st.const_active key then raise Const_fail else begin
         Hashtbl.replace st.const_active key ();
         let c = get_class st mangled in
         let result =
           (try
              match List.find_opt (fun f -> f.cf_name = fname) c.cl_static_fields with
              | Some f ->
                  (match f.cf_init with
                   | Some e -> eval_const st (ref []) None e
                   | None ->
                       (match Hashtbl.find_opt st.static_defs (mangled ^ "__static__" ^ sanitize fname) with
                        | Some g -> (match g.g_decl.dinit with InitExpr e -> eval_const st (ref []) None e | _ -> zero_val_for st f.cf_ty)
                        | None -> zero_val_for st f.cf_ty))
              | None -> raise Const_fail
            with Const_fail -> Hashtbl.remove st.const_active key; raise Const_fail) in
         Hashtbl.remove st.const_active key;
         Hashtbl.replace st.const_cache key result;
         result
       end)

and const_operator_call st objv name args =
  match objv with
  | CVObj (cm, _) ->
      (match List.find_opt (fun m -> m.cm_fd.fname = name && List.length m.cm_params = List.length args) (get_class st cm).cl_methods with
       | Some m -> call_const_method st m objv args
       | None -> raise Const_fail)
  | _ -> raise Const_fail

and const_binary st op av bv =
  match av, bv with
  | CVObj _, _ ->
      let name = "operator" ^ op in
      const_operator_call st av name [ bv ]
  | _, CVObj _ ->
      (* arithmetic with object on right: try free operator (unsupported) *)
      raise Const_fail
  | CVInt a, CVInt b ->
      (match op with
       | "+" -> CVInt (Z.add a b) | "-" -> CVInt (Z.sub a b)
       | "*" -> CVInt (Z.mul a b)
       | "/" -> if Z.equal b Z.zero then raise Const_fail else CVInt (Z.div a b)
       | "%" -> if Z.equal b Z.zero then raise Const_fail else CVInt (Z.rem a b)
       | "&" -> CVInt (Z.logand a b) | "|" -> CVInt (Z.logor a b) | "^" -> CVInt (Z.logxor a b)
       | "<<" -> if Z.fits_int b && Z.to_int b >= 0 && Z.to_int b < 4096 then CVInt (Z.shift_left a (Z.to_int b)) else raise Const_fail
       | ">>" -> if Z.fits_int b && Z.to_int b >= 0 && Z.to_int b < 4096 then CVInt (Z.shift_right a (Z.to_int b)) else raise Const_fail
       | "==" -> CVBool (Z.equal a b) | "!=" -> CVBool (not (Z.equal a b))
       | "<" -> CVBool (Z.compare a b < 0) | "<=" -> CVBool (Z.compare a b <= 0)
       | ">" -> CVBool (Z.compare a b > 0) | ">=" -> CVBool (Z.compare a b >= 0)
       | _ -> raise Const_fail)
  | CVBool a, CVBool b ->
      (match op with
       | "==" -> CVBool (a = b) | "!=" -> CVBool (a <> b)
       | "&" | "&&" -> CVBool (a && b) | "|" | "||" -> CVBool (a || b)
       | _ -> const_binary st op (CVInt (Z.of_int (if a then 1 else 0))) (CVInt (Z.of_int (if b then 1 else 0))))
  | CVFloat a, CVFloat b ->
      (match op with
       | "+" -> CVFloat (a +. b) | "-" -> CVFloat (a -. b) | "*" -> CVFloat (a *. b)
       | "/" -> CVFloat (a /. b)
       | "==" -> CVBool (a = b) | "!=" -> CVBool (a <> b)
       | "<" -> CVBool (a < b) | "<=" -> CVBool (a <= b) | ">" -> CVBool (a > b) | ">=" -> CVBool (a >= b)
       | _ -> raise Const_fail)
  | CVInt a, CVFloat b -> const_binary st op (CVFloat (float_of_string (Z.to_string a))) (CVFloat b)
  | CVFloat a, CVInt b -> const_binary st op (CVFloat a) (CVFloat (float_of_string (Z.to_string b)))
  | _ -> raise Const_fail

and const_assign st env this_obj op lhs rv =
  ignore st;
  let base_op = if op = "=" then "=" else String.sub op 0 (String.length op - 1) in
  let rv =
    if op = "=" then rv else begin
      let lv = eval_const st env this_obj lhs in
      const_binary st base_op lv rv
    end in
  (match lhs.e with
   | EName n ->
       if List.mem_assoc n !env then begin
         env := (n, rv) :: List.remove_assoc n !env; rv
       end else
       (match this_obj with
        | Some (CVObj (_, tbl)) when Hashtbl.mem tbl n ->
            Hashtbl.replace tbl n rv; rv
        | _ -> raise Const_fail)
   | EField (base, fname, _) ->
       (match eval_const st env this_obj base with
        | CVObj (_, tbl) -> Hashtbl.replace tbl fname rv; rv
        | _ -> raise Const_fail)
   | _ -> raise Const_fail)

and eval_const_call st env this_obj callee args =
  let argvals = List.map (eval_const st env this_obj) args in
  match callee.e with
  | EField (base, fname, _) ->
      let bv = eval_const st env this_obj base in
      (match bv with
       | CVObj (cm, _) ->
           (match List.find_opt (fun m -> m.cm_fd.fname = fname) (find_method st cm fname |> List.map fst) with
            | Some m -> call_const_method st m bv argvals
            | None -> raise Const_fail)
       | _ -> raise Const_fail)
  | EName fname ->
      (match fname, argvals with
       | ("__builtin_bswap16" | "__builtin_bswap32" | "__builtin_bswap64"), [ CVInt z ] ->
           let bits = if fname = "__builtin_bswap16" then 16 else if fname = "__builtin_bswap64" then 64 else 32 in
           let mask = Z.sub (Z.shift_left Z.one bits) Z.one in
           let v = Z.logand z mask in
           let rec rev i acc =
             if i >= bits / 8 then acc
             else rev (i + 1) (Z.logor acc (Z.shift_left (Z.logand (Z.shift_right v (8 * i)) (Z.of_int 0xff)) (bits - 8 - 8 * i))) in
           CVInt (rev 0 Z.zero)
       | _ ->
      (match this_obj with
       | Some (CVObj (cm, _)) ->
           (match List.find_opt (fun m -> m.cm_fd.fname = fname) (find_method st cm fname |> List.map fst) with
            | Some m ->
                if m.cm_fd.fflags.fl_static then call_const_method st m (CVInt Z.zero) argvals
                else call_const_method st m (Option.get this_obj) argvals
            | None -> call_const_free st fname argvals)
       | _ -> call_const_free st fname argvals))
  | EQual q ->
      let fname = last_segment q in
      let owner_names = sub_list (List.map fst q) 0 (List.length (List.map fst q) - 1) in
      let cm = String.concat "__" owner_names in
      if owner_names <> [] && (Hashtbl.mem st.classes cm || Hashtbl.mem st.class_srcs cm) then begin
        let c = get_class st cm in
        (match List.find_opt (fun m -> m.cm_fd.fname = fname) c.cl_methods with
         | Some m -> call_const_method st m (CVInt Z.zero) argvals
         | None -> raise Const_fail)
      end else call_const_free st (joined_of_qname q) argvals
  | _ -> raise Const_fail

and joined_of_qname q = String.concat "::" (List.map fst q)

and call_const_free st fname argvals =
  (match Hashtbl.find_opt st.free_fns fname with
   | None ->
       let found =
         Hashtbl.to_seq st.free_fns |> Seq.filter_map (fun (k, v) ->
           if String.ends_with ~suffix:("::" ^ fname) k || k = fname then Some v else None) |> seq_head_opt in
       (match found with
        | Some _ -> call_const_free_from st fname argvals (Option.get found)
        | None -> raise Const_fail)
   | Some fds -> call_const_free_from st fname argvals fds)

and call_const_free_from st _fname argvals fds =
  let def = List.find_opt (fun fd -> fd.fbody <> None) fds in
  match def with
  | None -> raise Const_fail
  | Some fd ->
      let env = ref [] in
      List.iter2 (fun p v ->
        match p.pname with Some n -> env := (n, v) :: !env | None -> ()) fd.fparams argvals;
      (try exec_const_stmts st env None (match fd.fbody with Some b -> [ b ] | None -> []); CVInt Z.zero
       with Const_return v -> v)

and call_const_method st m thisv argvals =
  incr const_depth;
  if !const_depth > 512 then (decr const_depth; raise Const_fail);
  let fd = m.cm_fd in
  let env = ref [] in
  List.iteri (fun i p ->
    if i < List.length argvals then
      match p.pname with Some n -> env := (n, List.nth argvals i) :: !env | None -> ()) fd.fparams;
  let result =
    try
      (match fd.fbody with
       | Some b -> exec_const_stmts st env (Some thisv) [ b ]; CVInt Z.zero
       | None -> raise Const_fail)
    with Const_return v -> v in
  decr const_depth;
  result

and construct_const_obj st mangled argvals =
  incr const_depth;
  if !const_depth > 512 then (decr const_depth; raise Const_fail);
  let c = get_class st mangled in
  let tbl = Hashtbl.create 16 in
  let obj = CVObj (mangled, tbl) in
  (* default member values first *)
  List.iter (fun f ->
    let v =
      match f.cf_init with
      | Some e -> (try eval_const st (ref []) (Some obj) e with Const_fail -> zero_val_for st f.cf_ty)
      | None -> zero_val_for st f.cf_ty in
    Hashtbl.replace tbl f.cf_name v) c.cl_fields;
  (* bases default *)
  List.iter (fun (bm, _, _) ->
    Hashtbl.replace tbl ("__base_" ^ bm) (construct_const_obj st bm [])) c.cl_bases;
  (* choose ctor by arity (best effort) *)
  let ctors = find_ctor st mangled in
  let chosen =
    List.find_opt (fun m -> List.length m.cm_params = List.length argvals) ctors in
  (match chosen with
   | Some m ->
       let fd = m.cm_fd in
       let env = ref [] in
       List.iteri (fun i p ->
         match p.pname with Some n -> env := (n, List.nth argvals i) :: !env | None -> ()) fd.fparams;
       (* member initializer list *)
       List.iter (fun (item : init_item) ->
         let item_vals = List.map (eval_const st env (Some obj)) item.iargs in
         if List.mem item.iname (List.map (fun (bm, _, _) -> bm) c.cl_bases) || Option.is_some (List.find_opt (fun (bm, _, _) -> bm = item.iname) c.cl_bases) then begin
           let bm = item.iname in
           Hashtbl.replace tbl ("__base_" ^ bm) (construct_const_obj st bm item_vals)
         end else if Hashtbl.mem tbl item.iname then begin
           let fv = (match List.find_opt (fun f -> f.cf_name = item.iname) c.cl_fields with Some f -> f.cf_ty | None -> RInt (32, true)) in
           let v =
             (match fv with
              | RStruct fm | RUnion fm when not item.ias_expr && (List.length item_vals <> 1 || not (obj_is st (List.hd item_vals) fm)) ->
                  construct_const_obj st fm item_vals
              | _ ->
                  (match item_vals with
                   | [ single ] ->
                       (match fv with
                        | RStruct fm | RUnion fm when obj_is st single fm -> single
                        | RStruct fm | RUnion fm -> construct_const_obj st fm [ single ]
                        | _ -> single)
                   | [] -> zero_val_for st fv
                   | _ -> construct_const_obj st mangled item_vals)) in
           if Hashtbl.mem tbl item.iname then Hashtbl.replace tbl item.iname v
         end else begin
           (* base by short name *)
           (match List.find_opt (fun (bm, _, _) -> (get_class st bm).cl_short = item.iname) c.cl_bases with
            | Some (bm, _, _) -> Hashtbl.replace tbl ("__base_" ^ bm) (construct_const_obj st bm item_vals)
            | None -> ())
         end) fd.finit;
       (try
          (match fd.fbody with Some b -> exec_const_stmts st env (Some obj) [ b ] | None -> ())
        with Const_return _ -> ());
       (match fd.fbody with Some _ -> () | None -> ());
       decr const_depth;
       obj
   | None ->
       (* aggregate const construction: no user-declared constructor, so
          positional arguments initialize fields in declaration order
          (defaults/zero already in place for omitted trailing fields) *)
       (if not (List.exists (fun m -> not m.cm_synthesized) ctors) then
          List.iteri (fun i v ->
            if i < List.length c.cl_fields then begin
              let f = List.nth c.cl_fields i in
              let v =
                match f.cf_ty, v with
                | (RStruct fm | RUnion fm), _ when not (obj_is st v fm) ->
                    construct_const_obj st fm [ v ]
                | _ -> v in
              Hashtbl.replace tbl f.cf_name v
            end) argvals);
       decr const_depth;
       obj)

and obj_is _st v m = (match v with CVObj (cm, _) -> cm = m | _ -> false)

and exec_const_stmts st env this_obj stmts =
  List.iter (exec_const_stmt st env this_obj) stmts

and exec_const_stmt st env this_obj stmt =
  incr const_steps;
  if !const_steps > 2000000 then raise Const_fail;
  match stmt.s with
  | SBlock ss ->
      let saved_enums = Hashtbl.to_seq st.enums |> List.of_seq in
      let saved_enum_values = Hashtbl.to_seq st.enum_values |> List.of_seq in
      exec_const_stmts st env this_obj ss;
      Hashtbl.clear st.enums;
      List.iter (fun (k, v) -> Hashtbl.replace st.enums k v) saved_enums;
      Hashtbl.clear st.enum_values;
      List.iter (fun (k, v) -> Hashtbl.replace st.enum_values k v) saved_enum_values
  | SEnumDecl (ed, ds) ->
      register_enum st ed;
      (match ds with [] -> () | _ -> exec_const_stmt st env this_obj { stmt with s = SDecl ds })
  | SDecl ds ->
      List.iter (fun d ->
        let v =
          match d.dinit with
          | NoInit ->
              let rt = (try resolve_ty st [] d.dat d.dty with _ -> RInt (32, true)) in
              zero_val_for st rt
          | InitExpr e -> eval_const st env this_obj e
          | InitCtor xs ->
              let rt = resolve_ty st [] d.dat d.dty in
              (match rt with
               | RStruct m | RUnion m -> construct_const_obj st m (List.map (eval_const st env this_obj) xs)
               | _ -> (match xs with [ x ] -> eval_const st env this_obj x | _ -> raise Const_fail))
          | InitListE xs ->
              let dty =
                match d.dty with
                | TyArray (el, None) -> TyArray (el, Some { e = EInt (Z.of_int (List.length xs), ""); at = d.dat })
                | t -> t in
              let rt = resolve_ty st [] d.dat dty in
              (match rt with
               | RStruct m | RUnion m ->
                   let obj = construct_const_obj st m [] in
                   (match obj with
                    | CVObj (_, tbl) ->
                        let c = get_class st m in
                        List.iteri (fun i x ->
                          if i < List.length c.cl_fields then
                            Hashtbl.replace tbl (List.nth c.cl_fields i).cf_name (eval_const st env this_obj x)) xs;
                        obj
                    | _ -> obj)
               | RArray _ -> CVObj ("__array", Hashtbl.of_seq (List.to_seq (List.mapi (fun i x -> (string_of_int i, eval_const st env this_obj x)) xs)))
               | _ -> (match xs with [ x ] -> eval_const st env this_obj x | _ -> raise Const_fail))
          | InitStr s -> CVStr s in
        env := (d.dname, v) :: !env) ds
  | SExpr e -> (match e with Some ex -> ignore (eval_const st env this_obj ex) | None -> ())
  | SIf (c, a, b) ->
      if truthy (eval_const st env this_obj c) then exec_const_stmt st env this_obj a
      else (match b with Some eb -> exec_const_stmt st env this_obj eb | None -> ())
  | SIfConstexpr (c, a, b) ->
      if truthy (eval_const st env this_obj c) then exec_const_stmt st env this_obj a
      else (match b with Some eb -> exec_const_stmt st env this_obj eb | None -> ())
  | SWhile (c, body) ->
      let rec loop () =
        if truthy (eval_const st env this_obj c) then begin
          (try exec_const_stmt st env this_obj body with Const_continue -> ());
          loop ()
        end in
      (try loop () with Const_break -> ())
  | SDoWhile (body, c) ->
      let rec loop () =
        (try exec_const_stmt st env this_obj body with Const_continue -> ());
        if truthy (eval_const st env this_obj c) then loop () in
      (try loop () with Const_break -> ())
  | SFor (init, cond, step, body) ->
      (match init with Some i -> exec_const_stmt st env this_obj i | None -> ());
      let rec loop () =
        let cont =
          match cond with
          | Some c -> truthy (eval_const st env this_obj c)
          | None -> true in
        if cont then begin
          (try exec_const_stmt st env this_obj body with Const_continue -> ());
          (match step with Some s -> ignore (eval_const st env this_obj s) | None -> ());
          loop ()
        end in
      (try loop () with Const_break -> ())
  | SReturn e ->
      raise (Const_return (match e with Some ex -> eval_const st env this_obj ex | None -> CVInt Z.zero))
  | SBreak -> raise Const_break
  | SContinue -> raise Const_continue
  | SStaticAssert _ -> ()
  | STypedef pairs ->
      List.iter (fun (n, ty) -> register_typedef_entry st n ty) pairs
  | SEmpty -> ()
  | SGoto _ -> raise Const_fail
  | SLabel (_, inner) -> exec_const_stmt st env this_obj inner
  | SSwitch _ -> raise Const_fail
  | SForRange _ -> raise Const_fail

let eval_const_int (st : state) (env : (string * Z.t) list) (e : expr) : Z.t option =
  const_steps := 0;
  const_depth := 0;
  let cenv = List.map (fun (n, z) -> (n, CVInt z)) env in
  try
    (match eval_const st (ref cenv) None e with
     | CVInt z -> Some z
     | CVBool b -> Some (Z.of_int (if b then 1 else 0))
     | _ -> None)
  with Const_fail -> None | _ -> None

let () = eval_const_int_fwd := eval_const_int

let eval_const_try (st : state) (e : expr) : cval option =
  const_steps := 0; const_depth := 0;
  try Some (eval_const st (ref []) None e) with Const_fail -> None | _ -> None

(* ---------- lowering context ---------- *)

exception Type_fail

type varinfo = { vi_name : string; vi_ty : rty; vi_is_ref : bool; vi_is_array : bool }

type ctx = {
  st : state;
  locals : (string * varinfo) list ref;
  raii : (string * string * int option * int) list ref; (* addr text, class mangled, array count, block depth *)
  scopes : int list ref;
  loop_marks : int list ref;
  break_marks : int list ref;
  block_depth : int ref;
  cur_class : string option;
  cur_subst : subst;
  ret_ty : rty;
  ret_is_ref : bool;
  pre : string list ref;
  post : string list ref;
  tmp_ctr : int ref;
  tu : int;
  label_depths : (string, int) Hashtbl.t;
  decl_depths : (string, int) Hashtbl.t;
  this_override : (string * rty) option;
  fn_key : string; (* mangled enclosing function; keys local statics *)
  friend_of : string option; (* qual_string of class granting friendship to this fn *)
}

let fresh_tmp ctx prefix =
  incr ctx.tmp_ctr;
  prefix ^ string_of_int !(ctx.tmp_ctr)

let emit_pre ctx s = ctx.pre := !(ctx.pre) @ [ s ]
let flush_pre ctx =
  let ps = !(ctx.pre) in
  ctx.pre := [];
  ps
let emit_post ctx s = ctx.post := !(ctx.post) @ [ s ]

let list_sub_list list start len =
  let rec drop n = function
    | [] -> []
    | _ :: xs when n > 0 -> drop (n - 1) xs
    | xs -> xs in
  let rec take n = function
    | [] -> [] | _ :: _ when n <= 0 -> []
    | x :: xs -> x :: take (n - 1) xs in
  take len (drop start list)

let lookup_local ctx name =
  match List.find_opt (fun (n, _) -> n = name) !(ctx.locals) with
  | Some (_, v) -> Some v
  | None -> None

let push_local ctx name v = ctx.locals := (name, v) :: !(ctx.locals)

type name_res =
  | NLocal of varinfo
  | NField of cfield_c * string * int
  | NStaticField of cfield_c * string
  | NGlobal of global_c
  | NEnumConst of Z.t * string * rty
  | NFunction of string

let enum_rty_of_mangled st em =
  let found = ref (RInt (32, true)) in
  Hashtbl.iter (fun _ (ed, _) ->
    if enum_mangled ed = em then
      found := REnum (em, match ed.eunder with Some t -> (try resolve_ty st [] dummy_loc t with _ -> RInt (32, true)) | None -> RInt (32, true))) st.enums;
  !found

let static_mangled class_mangled fname = class_mangled ^ "__static__" ^ sanitize fname

(* Resolve the owning class of a qualified name [Owner::member] to its
   mangled class name, honoring namespaces and template arguments. *)
let qual_owner_mangled (st : state) (sub : subst) (at : loc) (q : qname) : string option =
  let owner_q = sub_list q 0 (max 0 (List.length q - 1)) in
  if owner_q = [] then None
  else (try
          (match resolve_ty st sub at (TyNamed owner_q) with
           | RStruct m | RUnion m -> Some m | _ -> None)
        with Lower_error _ -> None)

(* Qualified data-member lookup [Owner::member] / [Base::member]:
   resolves the owner class, then finds the field through the owner's
   full inheritance chain (returning field, declaring owner, qualifier
   owner).  Covers non-static fields and statics declared in bases. *)
let qual_member_field (st : state) (sub : subst) (at : loc) (q : qname)
    : (cfield_c * string * string) option =
  if List.length q < 2 then None else
  match qual_owner_mangled st sub at q with
  | None -> None
  | Some om ->
      let member = last_segment q in
      (match find_field st om member with
       | Some (f, fowner, _) -> Some (f, fowner, om)
       | None ->
           let rec find_static cm =
             let c = get_class st cm in
             match List.find_opt (fun f -> f.cf_name = member) c.cl_static_fields with
             | Some f -> Some (f, cm)
             | None ->
                 let rec go = function
                   | [] -> None
                   | (bm, _, _) :: rest ->
                       (match find_static bm with Some r -> Some r | None -> go rest) in
                 go c.cl_bases in
           (match find_static om with
            | Some (f, fowner) -> Some (f, fowner, om)
            | None -> None))

let qual_static_field (st : state) (sub : subst) (at : loc) (q : qname)
    : (string * cfield_c) option =
  match qual_owner_mangled st sub at q with
  | None -> None
  | Some om ->
      let fname = last_segment q in
      (match List.find_opt (fun f -> f.cf_name = fname) (get_class st om).cl_static_fields with
       | Some f -> Some (om, f)
       | None -> None)

let rec resolve_name (ctx : ctx) (name : string) : name_res option =
  let st = ctx.st in
  match lookup_local ctx name with
  | Some v -> Some (NLocal v)
  | None ->
      let from_class cm =
        match find_field st cm name with
        | Some (f, owner, bidx) -> Some (NField (f, owner, bidx))
        | None ->
            let rec static_in cm' =
              let c = get_class st cm' in
              match List.find_opt (fun f -> f.cf_name = name) c.cl_static_fields with
              | Some f -> Some (NStaticField (f, cm'))
              | None ->
                  let rec go = function
                    | [] -> None
                    | (bm, _, _) :: rest -> (match static_in bm with Some r -> Some r | None -> go rest) in
                  go c.cl_bases in
            static_in cm in
      let class_res = match ctx.cur_class with Some cm -> from_class cm | None -> None in
      (match class_res with
       | Some r -> Some r
       | None ->
           (match Hashtbl.find_opt st.globals_by_short_tu (string_of_int ctx.tu ^ ":" ^ name) with
            | Some g -> Some (NGlobal g)
            | None ->
           (match Hashtbl.find_opt st.global_by_name name with
            | Some g when g.g_is_static_member_of = None -> Some (NGlobal g)
            | _ ->
                (match Hashtbl.find_opt st.enum_values name with
                 | Some (z, em) -> Some (NEnumConst (z, em, enum_rty_of_mangled st em))
                 | None ->
                     if Hashtbl.mem st.free_fns name || List.exists (fun (_, fd) -> fd.fname = name) !(st.tmpl_fns) then Some (NFunction name)
                     else None))))

let global_ty (st : state) (g : global_c) : rty =
  if g.g_ty <> RVoid then g.g_ty else begin
    let d = g.g_decl in
    (* deduced array sizes from initializers (namespace-scope [T A[] = {...}]) *)
    let ty =
      match d.dty, d.dinit with
      | TyArray (el, None), InitListE xs ->
          TyArray (el, Some { e = EInt (Z.of_int (List.length xs), ""); at = d.dat })
      | TyArray (el, None), InitCtor xs ->
          TyArray (el, Some { e = EInt (Z.of_int (List.length xs), ""); at = d.dat })
      | TyArray (el, None), InitExpr e ->
          (match e.e with
           | EStr s -> TyArray (el, Some { e = EInt (Z.of_int (String.length s + 1), ""); at = d.dat })
           | EInitList xs -> TyArray (el, Some { e = EInt (Z.of_int (List.length xs), ""); at = d.dat })
           | _ -> d.dty)
      | _ -> d.dty in
    (* incomplete [extern T x[];] with no definition in the TU set is a
       forward declaration: placeholder bound [1] (storage emitted once;
       a definition elsewhere in the set dedupes to its deduced bound) *)
    let rec complete = function
      | TyArray (t, None) -> TyArray (t, Some { e = EInt (Z.one, ""); at = d.dat })
      | TyConst t -> TyConst (complete t)
      | t -> t in
    resolve_ty st [] d.dat (complete ty)
  end

let is_base_of (st : state) (derived : string) (base : string) : bool =
  if derived = base then true else
  let rec go cm visited =
    if List.mem cm visited then false else
    let c = get_class st cm in
    List.exists (fun (bm, _, _) -> bm = base || go bm (visited @ [ cm ])) c.cl_bases in
  go derived []

(* [expr.Base::member] qualified member access: resolve the named
   base subobject of [cm] denoted by the qualifier path [owner_q]
   (all segments before the member).  Tries type resolution first,
   then walks the base ancestry matching short/qualified names. *)
let find_named_base (st : state) (sub : subst) (at : loc) (cm : string) (owner_q : qname) : string option =
  let plain = String.concat "::" (List.map fst owner_q) in
  let last = last_segment owner_q in
  let by_type =
    if owner_q = [] then Some cm
    else
      (try
         (match resolve_ty st sub at (TyNamed owner_q) with
          | RStruct m -> Some m | RUnion m -> Some m | _ -> None)
       with Lower_error _ -> None) in
  match by_type with
  | Some m when m = cm || is_base_of st cm m -> Some m
  | _ ->
      let rec ancestry seen m =
        if List.mem m seen then [] else
        let c = get_class st m in
        m :: List.concat_map (fun (bm, _, _) -> ancestry (m :: seen) bm) c.cl_bases in
      let candidates = ancestry [] cm in
      let matches m =
        let c = get_class st m in
        m = String.concat "__" (List.map fst owner_q)
        || qual_key c.cl_cd.cqual = plain
        || c.cl_short = last && (List.length owner_q <= 1 || String.ends_with ~suffix:plain (qual_key c.cl_cd.cqual) || String.ends_with ~suffix:("::" ^ plain) (qual_key c.cl_cd.cqual))
        || String.ends_with ~suffix:("::" ^ plain) (qual_key c.cl_cd.cqual) in
      List.find_opt matches candidates

let scopefield_owner (st : state) (sub : subst) (at : loc) (cm : string) (q : qname) : string =
  let owner_q = sub_list q 0 (List.length q - 1) in
  match find_named_base st sub at cm owner_q with
  | Some m -> m
  | None -> fail "UPLCXX-E4057" at ("no base subobject '" ^ String.concat "::" (List.map fst owner_q) ^ "' for qualified member access")


let class_needs_own_vptr (st : state) (cm : string) : bool =
  let c = get_class st cm in
  c.cl_polymorphic
  && (match c.cl_bases with
      | [] -> true
      | (bm, _, _) :: _ -> not (get_class st bm).cl_polymorphic)

let base_offset (st : state) (derived : string) (base : string) : int =
  (* byte offset of the named base subobject within [derived] (MI-aware) *)
  let align_up x a = if a <= 1 then x else ((x + a - 1) / a) * a in
  let rec search cm target =
    if cm = target then Some 0 else
    let cc = get_class st cm in
    let start_off = if class_needs_own_vptr st cm then 4 else 0 in
    let rec go off = function
      | [] -> None
      | (bm, bt, _) :: rest ->
          let (sz, al) = rty_size_align st bt in
          let at = align_up off (min al 8) in
          if bm = target then Some at
          else (match search bm target with
                | Some inner -> Some (at + inner)
                | None -> go (at + sz) rest) in
    go start_off cc.cl_bases in
  Option.value (search derived base) ~default:0

(* C type text *)
let rec ctype_of (st : state) (rt : rty) : string =
  match rt with
  | RVoid -> "void"
  | RBool -> "_Bool"
  | RInt (8, true) -> "int8_t" | RInt (8, false) -> "uint8_t"
  | RInt (16, true) -> "int16_t" | RInt (16, false) -> "uint16_t"
  | RInt (32, true) -> "int32_t" | RInt (32, false) -> "uint32_t"
  | RInt (64, true) -> "int64_t" | RInt (64, false) -> "uint64_t"
  | RInt (b, s) -> if b < 32 then (if s then "int32_t" else "uint32_t") else "int64_t"
  | RFloat 32 -> "float" | RFloat _ -> "double"
  | RPtr t -> ctype_of st t ^ "*"
  | RArray (t, _) -> ctype_of st t
  | RStruct m -> "struct " ^ m
  | RUnion m -> "union " ^ m
  | REnum (m, _) -> m
  | RFn (r, ps) -> ctype_of st r ^ "(*)" ^ "(" ^ String.concat "," (List.map (ctype_of st) ps) ^ ")"
  | RNullptr -> "void*"

let rec ctype_decl_of (st : state) (rt : rty) (name : string) : string =
  match rt with
  | RArray (t, n) -> ctype_decl_of st t (name ^ "[" ^ string_of_int n ^ "]")
  | RFn (r, ps) ->
      ctype_of st r ^ " (*" ^ name ^ ")(" ^ String.concat "," (List.map (ctype_of st) ps) ^ ")"
  | RPtr (RFn (r, ps)) ->
      ctype_of st r ^ " (*" ^ name ^ ")(" ^ String.concat "," (List.map (ctype_of st) ps) ^ ")"
  | _ -> ctype_of st rt ^ " " ^ name

(* Cast pointer text [txt] (of class [src_m]) to a [dst_rty] pointer to
   class [dst_m], adjusting by the subobject offset in either direction. *)
let adjust_cast_text (st : state) (dst_rty : rty) (src_m : string) (dst_m : string)
    (txt : string) : string =
  let plain = "(" ^ ctype_of st dst_rty ^ ")(" ^ txt ^ ")" in
  if src_m = dst_m then plain
  else if is_base_of st src_m dst_m then
    let off = base_offset st src_m dst_m in
    if off = 0 then plain
    else "((" ^ ctype_of st dst_rty ^ ")((char*)(" ^ txt ^ ") + " ^ string_of_int off ^ "))"
  else if is_base_of st dst_m src_m then
    let off = base_offset st dst_m src_m in
    if off = 0 then plain
    else "((" ^ ctype_of st dst_rty ^ ")((char*)(" ^ txt ^ ") - " ^ string_of_int off ^ "))"
  else plain

let strip_ref_ty (ty : ty) : ty * bool =
  match ty with
  | TyRef t -> (t, true)
  | TyConst (TyRef t) -> (t, true)
  | TyConst t -> (match t with TyRef u -> (u, true) | _ -> (TyConst t, false))
  | _ -> (ty, false)

(* ---------- function candidates ---------- *)

type construct_mode =
  | Direct of expr list
  | BraceInit of expr list
  | CopyFrom of expr
  | DefaultCtor

type fn_cand = {
  fc_mangled : string;
  fc_ret : rty;
  fc_ret_is_ref : bool;
  fc_params : (string option * rty * bool * expr option) list;
  fc_fd : funcdef;
  fc_owner : string option;
  fc_key : string;
  fc_builtin : bool;
  fc_variadic : bool;
}

let fd_is_variadic (fd : funcdef) : bool =
  List.exists (fun p -> p.pname = Some "...") fd.fparams

let cand_of_method (m : cmethod_c) (owner : string) : fn_cand =
  let (_, ret_is_ref) = strip_ref_ty (Option.value m.cm_fd.fret ~default:TyVoid) in
  { fc_mangled = m.cm_mangled; fc_ret = m.cm_ret; fc_ret_is_ref = ret_is_ref && not m.cm_is_ctor && not m.cm_is_dtor;
    fc_params = m.cm_params; fc_fd = m.cm_fd; fc_owner = Some owner;
    fc_key = m.cm_key; fc_builtin = false; fc_variadic = fd_is_variadic m.cm_fd }

let free_mangled (st : state) (fd : funcdef) (param_rtys : rty list) : string =
  ignore st;
  if fd.fflags.fl_static then
    "__tu" ^ string_of_int fd.ftu ^ "__"
    ^ (match fd.fqual with
       (* template-instantiation key stamped by [instantiate_template_fn] *)
       | Some [ (n, []) ] when String.contains n '<' -> sanitize n
       | _ -> sanitize fd.fname)
    ^ "__" ^ params_mangle param_rtys
  else if fd.fflags.fl_c_linkage then fd.fname
  else if fd.fname = "main" && (match fd.fqual with None -> true | Some [ ("main", _) ] -> true | _ -> false) then "__uplcxx_user_main"
  else begin
    let qual =
      match fd.fqual with
      | Some q -> qname_mangle (List.map (fun (n, _) -> (n, [])) q)
      | None -> sanitize fd.fname in
    qual ^ "__" ^ params_mangle param_rtys
  end

let cand_of_free (st : state) (fd : funcdef) : fn_cand =
  let params =
    List.filter (fun p -> p.pname <> Some "...") fd.fparams
    |> List.map (fun p ->
         let (pty, is_ref) = strip_ref_ty p.pty in
         let rt = if is_ref then resolve_ty st [] p.pat pty else resolve_param_ty st [] p.pat pty in
         (* ref params represented as pointers to pointee *)
         let rt = if is_ref then RPtr rt else rt in
         (p.pname, rt, is_ref, p.pdefault)) in
  let (ret_ty, ret_is_ref) =
    match fd.fret with
    | None -> (RVoid, false)
    | Some t ->
        let (t, is_ref) = strip_ref_ty t in
        let rt = resolve_ty st [] fd.fat t in
        ((if is_ref then RPtr rt else rt), is_ref) in
  let param_rtys = List.map (fun (_, t, _, _) -> t) params in
  let variadic = fd_is_variadic fd in
  let mangled0 = free_mangled st fd param_rtys in
  let mangled = if variadic && not fd.fflags.fl_c_linkage then mangled0 ^ "__va" else mangled0 in
  { fc_mangled = mangled; fc_ret = ret_ty; fc_ret_is_ref = ret_is_ref;
    fc_params = params; fc_fd = fd; fc_owner = None;
    fc_key = fd.fname ^ "(" ^ params_mangle param_rtys ^ (if variadic then ",..." else "") ^ ")";
    fc_builtin = false; fc_variadic = variadic }

let builtin_c_funcs =
  [ ("malloc", "void*", [ RVoid ]); ("free", "void", [ RPtr RVoid ]);
    ("calloc", "void*", [ RVoid ]); ("realloc", "void*", [ RVoid ]);
    ("memcpy", "void*", [ RVoid ]); ("memmove", "void*", [ RVoid ]);
    ("memset", "void*", [ RVoid ]); ("memcmp", "int", [ RVoid ]);
    ("strlen", "size_t", [ RVoid ]); ("strcmp", "int", [ RVoid ]);
    ("strncmp", "int", [ RVoid ]); ("strcpy", "char*", [ RVoid ]);
    ("strncpy", "char*", [ RVoid ]); ("strchr", "char*", [ RVoid ]);
    ("abs", "int", [ RVoid ]); ("labs", "long", [ RVoid ]); ("llabs", "long", [ RVoid ]);
    ("abort", "void", [ RVoid ]);
    (* declared-only CRT/Watcom string helpers implemented in the
       generated-C prelude; a user definition in the TU set wins *)
    ("stricmp", "int", [ RVoid ]); ("_stricmp", "int", [ RVoid ]);
    ("strcasecmp", "int", [ RVoid ]);
    ("strncasecmp", "int", [ RVoid ]); ("_strnicmp", "int", [ RVoid ]);
    ("strdup", "char*", [ RVoid ]) ]

let is_builtin_c name = List.exists (fun (n, _, _) -> n = name) builtin_c_funcs

(* ---------- overload scoring ---------- *)

(* Converting-constructor scoring recurses over (arg -> param) pairs;
   mutual ctor conversions between classes (A(B), B(A)) otherwise loop
   forever. [visited] cuts cycles (a repeated pair scores 100, i.e. no
   viable conversion through that path) and [cache] memoizes across the
   candidates of one overload pick. *)
let score_key (arg : rty) (param : rty) (is_ref : bool) : string =
  rty_to_string arg ^ "!" ^ (if is_ref then "r" else "v") ^ "->" ^ rty_to_string param

let rec score_arg_go (cache : (string, int) Hashtbl.t) (visited : string list)
    (ctx : ctx) (arg : rty) (param : rty) (is_ref : bool) : int =
  let key = score_key arg param is_ref in
  match Hashtbl.find_opt cache key with
  | Some s -> s
  | None ->
    if List.mem key visited then 100 else begin
      let result = score_arg_compute cache (key :: visited) ctx arg param is_ref in
      Hashtbl.replace cache key result;
      result
    end

and score_arg_compute (cache : (string, int) Hashtbl.t) (visited : string list)
    (ctx : ctx) (arg : rty) (param : rty) (is_ref : bool) : int =
  let st = ctx.st in
  let eff_arg = if is_ref then RPtr arg else arg in
  if eff_arg = param then 0
  else
    match eff_arg, param with
    | RPtr at, RPtr pt ->
        (match class_of_rty at, class_of_rty pt with
         | Some ac, Some pc -> if is_base_of st ac pc then 1 else 100
         | None, Some pc ->
             (* reference-to-class parameter from a non-class argument:
                viable only via a converting constructor of [pc] *)
             score_arg_go cache visited ctx at (RStruct pc) false
         | _, _ -> if at = pt then 0 else 2)
    | RStruct am, RStruct pm -> if is_base_of st am pm then 1 else 100
    | RStruct am, RUnion pm -> if is_base_of st am pm then 1 else 100
    | RUnion am, RUnion pm -> if is_base_of st am pm then 1 else 100
    | RNullptr, RPtr _ -> 1
    | RInt _, RInt _ -> 1
    | RInt _, RFloat _ -> 2
    | RFloat _, RInt _ -> 2
    | RFloat _, RFloat _ -> 1
    | RBool, RInt _ -> 2
    | RInt _, RBool -> 2
    | REnum _, RInt _ -> 2
    | RInt _, REnum _ -> 2
    | REnum _, REnum _ -> 1
    | _, RPtr (RStruct pm) ->
        (match class_of_rty arg with
         | Some am ->
             if is_base_of st am pm then 1
             else if find_conversion_op st am param <> None then 3
             else 100
         | None -> 100)
    | RPtr (RStruct am), RStruct pm -> if is_base_of st am pm then 1 else 100
    | RArray (el, _), RPtr pt -> if el = pt then 1 else 100
    | RStruct am, RPtr (RFn _) -> if List.exists (fun m -> m.cm_fd.fname = "operator()") (get_class st am).cl_methods then 0 else 100
    | RStruct am, RFn _ -> if List.exists (fun m -> m.cm_fd.fname = "operator()") (get_class st am).cl_methods then 0 else 100
    | _, RVoid -> 100
    | RStruct am0, _ ->
        (* converting constructor of depth 1, or conversion operator *)
        (match param with
         | RStruct pm ->
             let ctors = find_ctor st pm in
             if List.exists (fun m ->
               match m.cm_params with
               | [ (_, pt, _, _) ] -> score_arg_go cache visited ctx arg pt false < 100
               | _ -> false) ctors then 3 else 100
         | _ ->
             if find_conversion_op st am0 param <> None then 3 else 100)
    | RUnion am0, _ ->
        if find_conversion_op st am0 param <> None then 3 else 100
    | _, RStruct pm ->
        let ctors = find_ctor st pm in
        if List.exists (fun m ->
          match m.cm_params with
          | [ (_, pt, _, _) ] -> score_arg_go cache visited ctx arg pt false < 100
          | _ -> false) ctors then 3 else 100
    | _ -> 100

let score_arg (ctx : ctx) (arg : rty) (param : rty) (is_ref : bool) : int =
  score_arg_go (Hashtbl.create 32) [] ctx arg param is_ref

let cand_required fc = List.length (List.filter (fun (_, _, _, d) -> d = None) fc.fc_params)
let cand_total fc = List.length fc.fc_params

let pick_overload (ctx : ctx) (at : loc) (cands : fn_cand list) (arg_tys : rty list) (what : string) : fn_cand option =
  ignore at; ignore what;
  let zip_short a b =
    let rec go acc = function
      | [], _ | _, [] -> List.rev acc
      | x :: xs, y :: ys -> go ((x, y) :: acc) (xs, ys) in
    go [] (a, b) in
  let viable =
    List.filter (fun fc ->
      let n = List.length arg_tys in
      n >= cand_required fc && (fc.fc_variadic || n <= cand_total fc)) cands in
  let score_cache = Hashtbl.create 128 in
  let scored =
    List.map (fun fc ->
      let total =
        List.fold_left (fun acc (aty, (_, pt, is_ref, _)) ->
          let s = score_arg_go score_cache [] ctx aty pt is_ref in
          if s >= 100 then 1000 else acc + s) 0 (zip_short arg_tys fc.fc_params) in
      (total, fc)) viable in
  let scored = List.filter (fun (s, _) -> s < 1000) scored in
  match scored with
  | [] -> None
  | _ ->
      let best = List.fold_left (fun acc (s, fc) -> if s < fst acc then (s, fc) else acc) (List.hd scored) scored in
      Some (snd best)

let typeof_fwd : (ctx -> expr -> rty) ref = ref (fun _ _ -> raise Type_fail)
let ensure_lambda_fwd : (ctx -> lambda_info -> loc -> string * funcdef * (string * bool * expr option * rty) list) ref =
  ref (fun _ _ _ -> raise Type_fail)
let lower_new_fwd : (ctx -> new_info -> loc -> string) ref = ref (fun _ _ _ -> raise Type_fail)
let lower_delete_fwd : (ctx -> expr -> bool -> unit) ref = ref (fun _ _ _ -> raise Type_fail)
let materialize_lambda_fwd : (ctx -> lambda_info -> loc -> string) ref = ref (fun _ _ _ -> raise Type_fail)
let lambda_fnptr_fwd : (ctx -> lambda_info -> loc -> string) ref = ref (fun _ _ _ -> raise Type_fail)

(* ---------- template function instantiation ---------- *)

let rec unify_pattern (ctx : ctx) (pat : ty) (arg : rty) (acc : (string * ctarg) list) : (string * ctarg) list =
  match pat with
  | TyTParam n -> (n, CTy arg) :: acc
  | TyPtr p ->
      (match arg with
       | RPtr a -> unify_pattern ctx p a acc
       | RArray (el, _) -> unify_pattern ctx p el acc
       | _ -> acc)
  | TyRef p -> unify_pattern ctx p arg acc
  | TyConst p -> unify_pattern ctx p arg acc
  | TyNamed q ->
      (match arg with
       | RStruct m | RUnion m ->
           let last_args =
             match List.rev q with [] -> [] | (_, a) :: _ -> a in
           (match Hashtbl.find_opt ctx.st.class_srcs m with
            | Some (_, csub, _) ->
                List.fold_left2 (fun acc t ctv ->
                  (match t with
                   | AName n -> (n, ctv) :: acc
                   | ATy (TyTParam n) -> (n, ctv) :: acc
                   | _ -> acc)) acc last_args (List.map snd csub)
            | None -> acc)
       | _ -> acc)
  | TyArray (p, _) ->
      (match arg with
       | RArray (a, _) -> unify_pattern ctx p a acc
       | RPtr a -> unify_pattern ctx p a acc (* parameter decay *)
       | _ -> acc)
  | _ -> acc

let resolve_targ_at (ctx : ctx) (at : loc) (t : targ) : ctarg =
  resolve_targ ctx.st ctx.cur_subst at t

let instantiate_template_fn (ctx : ctx) (at : loc) (tps : tparam list) (fd : funcdef)
    (explicit : ctarg list option) (args : expr list) : funcdef =
  let st = ctx.st in
  let arg_tys = List.map (fun a -> (try !typeof_fwd ctx a with Type_fail -> RInt (32, true))) args in
  let deduced = ref ([] : (string * ctarg) list) in
  (match explicit with
   | Some cts ->
       List.iter2 (fun tp ct -> deduced := (tp.tpname, ct) :: !deduced) tps cts
   | None -> ());
  List.iteri (fun i p ->
    if i < List.length arg_tys then
      deduced := unify_pattern ctx p.pty (List.nth arg_tys i) !deduced) fd.fparams;
  let subst : subst =
    let bound = ref ([] : subst) in
    List.map (fun tp ->
      let ct =
        match List.assoc_opt tp.tpname (!bound @ !deduced) with
        | Some ct -> ct
        | None ->
            (match tp.tpdefault with
             | Some d -> resolve_targ st (!bound @ !deduced @ ctx.cur_subst) at d
             | None -> fail "UPLCXX-E4020" at ("cannot deduce template argument '" ^ tp.tpname ^ "' for " ^ fd.fname)) in
      bound := (tp.tpname, ct) :: !bound;
      (tp.tpname, ct)) tps in
  let key =
    fd.fname ^ "<" ^ String.concat "," (List.map (fun (_, ct) -> seg_mangle_ctarg ct) subst) ^ ">" in
  (* stamp the instantiation key into [fqual] so [free_mangled]
     distinguishes instantiations whose signatures coincide (e.g.
     statics and [sizeof(T)] bodies must not collapse) *)
  let fd' = { (subst_funcdef subst fd) with fqual = Some [ (key, []) ] } in
  let lst = match Hashtbl.find_opt st.resolved_tmpl_fns key with Some l -> l | None -> [] in
  if List.exists (fun x -> x.fname = fd'.fname && x.fparams = fd'.fparams && x.fqual = fd'.fqual) lst then fd' else begin
    Hashtbl.replace st.resolved_tmpl_fns key (lst @ [ fd' ]);
    let qkey =
      match fd.fqual with Some q -> qual_key q | None -> fd.fname in
    let fl = match Hashtbl.find_opt st.free_fns qkey with Some l -> l | None -> [] in
    if not (List.exists (fun x -> x.fname = fd'.fname && x.fparams = fd'.fparams && x.fqual = fd'.fqual) fl) then
      Hashtbl.replace st.free_fns qkey (fl @ [ fd' ]);
    fd'
  end

let spelling_to_rty (st : state) (sp : string) : rty option =
  let rec go sp =
    if String.ends_with ~suffix:"*" sp && String.length sp > 1 then
      (match go (String.sub sp 0 (String.length sp - 1)) with
       | Some t -> Some (RPtr t) | None -> None)
    else
      match sp with
      | "bool" -> Some RBool
      | "void" -> Some RVoid
      | "int8" -> Some (RInt (8, true)) | "int8u" -> Some (RInt (8, false))
      | "int16" -> Some (RInt (16, true)) | "int16u" -> Some (RInt (16, false))
      | "int32" -> Some (RInt (32, true)) | "int32u" -> Some (RInt (32, false))
      | "int64" -> Some (RInt (64, true)) | "int64u" -> Some (RInt (64, false))
      | "float32" | "float" -> Some (RFloat 32) | "float64" | "double" -> Some (RFloat 64)
      | "conv" | "auto" | "?" -> None
      | _ ->
          let q : qname = List.map (fun n -> (n, [])) (String.split_on_char ':' sp) in
          (try Some (resolve_named_plain st [] dummy_loc q) with Lower_error _ -> None) in
  go sp

let find_spec_fn (ctx : ctx) (fname : string) (arg_tys : rty list) : funcdef option =
  let st = ctx.st in
  match Hashtbl.find_opt st.spec_fns fname with
  | None -> None
  | Some specs ->
      List.find_map (fun (argsig, fd) ->
        match List.map (spelling_to_rty st) argsig with
        | args when List.for_all (fun o -> o <> None) args ->
            let arg_rtys = List.map Option.get args in
            let c = cand_of_free st fd in
            let param_rtys =
              List.map (fun (_, pt, is_ref) -> if is_ref then (match pt with RPtr t -> t | t -> t) else pt)
                (List.map (fun (n, t, r, _) -> (n, t, r)) c.fc_params) in
            if List.length param_rtys = List.length arg_tys
               && List.for_all2 (fun p a -> p = a) param_rtys arg_tys
               && List.length arg_rtys = List.length param_rtys then Some fd
            else None
        | _ -> None) specs

let find_spec_fn_explicit (ctx : ctx) (fname : string) (cts : ctarg list) : funcdef option =
  let st = ctx.st in
  match Hashtbl.find_opt st.spec_fns fname with
  | None -> None
  | Some specs ->
      let want : rty list option =
        if List.for_all (function CTy _ -> true | CInt _ -> false) cts
        then Some (List.map (function CTy t -> t | CInt _ -> RVoid) cts) else None in
      (match want with
       | None -> None
       | Some want_rtys ->
           List.find_map (fun (argsig, fd) ->
             match List.map (spelling_to_rty st) argsig with
             | args when List.for_all (fun o -> o <> None) args ->
                 if List.map Option.get args = want_rtys then Some fd else None
             | _ -> None) specs)

(* ---------- call resolution ---------- *)

type call_target =
  | TCall of fn_cand * expr option * bool (* cand, this-object expr if member, is_virtual_candidate *)
  | TBuiltinCall of string

let builtin_ret name =
  match name with
  | "__builtin_bswap16" -> RInt (16, false)
  | "__builtin_bswap32" -> RInt (32, false)
  | "__builtin_bswap64" -> RInt (64, false)
  | _ ->
  match List.find_opt (fun (n, _, _) -> n = name) builtin_c_funcs with
  | Some (_, r, _) ->
      (match r with
       | "void*" -> RPtr RVoid | "void" -> RVoid | "char*" -> RPtr (RInt (8, false))
       | "size_t" -> RInt (32, false) | "long" -> RInt (32, true) | _ -> RInt (32, true))
  | None -> RInt (32, true)

let free_cands_for (ctx : ctx) (name : string) : fn_cand list =
  let st = ctx.st in
  let exact = match Hashtbl.find_opt st.free_fns name with Some l -> l | None -> [] in
  let by_suffix =
    Hashtbl.to_seq st.free_fns |> Seq.filter_map (fun (k, v) ->
      if String.ends_with ~suffix:("::" ^ name) k then Some v else None) |> List.of_seq |> List.concat in
  let seen = Hashtbl.create 16 in
  List.filter_map (fun fd ->
    if fd.fflags.fl_static && fd.ftu <> ctx.tu && fd.ftu >= 0 then None else
    let cand = (try cand_of_free st fd with Lower_error _ -> raise Type_fail) in
    if Hashtbl.mem seen cand.fc_mangled then None else (Hashtbl.replace seen cand.fc_mangled (); Some cand))
    (exact @ by_suffix)

let resolve_call (ctx : ctx) (at : loc) (callee : expr) (args : expr list) : call_target =
  let st = ctx.st in
  let arg_tys = List.map (fun a -> !typeof_fwd ctx a) args in
  let pick cands what =
    match pick_overload ctx at cands arg_tys what with
    | Some c -> c
    | None -> fail "UPLCXX-E4021" at ("no viable overload for '" ^ what ^ "'") in
  let callee_last_name =
    match callee.e with
    | EName n -> Some n
    | EQual q -> Some (last_segment q)
    | _ -> None in
  let builtin_first =
    match callee_last_name with
    | Some n when is_builtin_c n ->
        let has_def =
          (match Hashtbl.find_opt st.free_fns n with
           | Some fds -> List.exists (fun fd -> fd.fbody <> None) fds
           | None -> false) ||
          Hashtbl.to_seq st.free_fns |> Seq.exists (fun (_, fds) -> List.exists (fun fd -> fd.fname = n && fd.fbody <> None) fds) in
        not has_def
    | _ -> false in
  let va_builtin =
    match callee.e with
    | EName ("__builtin_va_start" | "__builtin_va_end" | "__builtin_va_arg"
             | "__builtin_bswap16" | "__builtin_bswap32" | "__builtin_bswap64" as n) -> Some n
    | _ -> None in
  (match va_builtin with
   | Some n -> TBuiltinCall n
   | None ->
  if builtin_first then TBuiltinCall (Option.get callee_last_name)
  else
  match callee.e with
  | EField (obj, mname, arrow) ->
      let oty = !typeof_fwd ctx obj in
      let cm =
        match pointee_class oty with
        | Some cm -> cm
        | None -> fail "UPLCXX-E4022" at ("member call on non-class type") in
      let direct_cands = find_method st cm mname |> List.map (fun (m, owner) -> cand_of_method m owner) in
      if arrow && direct_cands = [] then begin
        (* p->m() where p forwards through operator-> *)
        match List.find_opt (fun m -> m.cm_fd.fname = "operator->") (get_class st cm).cl_methods with
        | Some om ->
            let oc = cand_of_method om cm in
            (match oc.fc_ret with
             | RPtr pt ->
                 (match class_of_rty pt with
                  | Some pm ->
                      let synth_this : expr =
                        { e = ECall ({ e = EField (obj, "operator->", true); at }, []); at } in
                      let cands2 = find_method st pm mname |> List.map (fun (m, o) -> cand_of_method m o) in
                      (match cands2 with
                       | _ :: _ -> TCall (pick cands2 mname, Some synth_this, true)
                       | [] -> fail "UPLCXX-E4023" at ("no method '" ^ mname ^ "' in class " ^ cm))
                  | None -> fail "UPLCXX-E4023" at "operator-> does not return a class pointer")
             | _ -> fail "UPLCXX-E4023" at "operator-> must return a pointer")
        | None -> fail "UPLCXX-E4023" at ("no method '" ^ mname ^ "' in class " ^ cm)
      end else
      (match direct_cands with
       | [] ->
           (match find_field st cm mname with
            | Some (f, _, _) when is_class_rty f.cf_ty ->
                fail "UPLCXX-E4023" at ("no method '" ^ mname ^ "' in class " ^ cm)
            | _ -> fail "UPLCXX-E4023" at ("no method '" ^ mname ^ "' in class " ^ cm))
       | _ ->
           let c = pick direct_cands mname in
           TCall (c, Some obj, true))
  | EName fname ->
      if is_builtin_c fname && not (Hashtbl.mem st.free_fns fname) then TBuiltinCall fname
      else begin
        let method_cands =
          match ctx.cur_class with
          | Some cm -> find_method st cm fname |> List.map (fun (m, owner) -> cand_of_method m owner)
          | None -> [] in
        let cands = method_cands @ free_cands_for ctx fname in
        (* template functions: explicit specializations win, then an
           exact existing instantiation, then primary instantiation;
           a merely viable earlier instantiation must not shadow these *)
        let tmpl_opt =
          if method_cands = [] then List.find_opt (fun (_, fd) -> fd.fname = fname) !(st.tmpl_fns)
          else None in
        (match tmpl_opt with
         | Some (tps, fd) ->
             (match find_spec_fn ctx fname arg_tys with
              | Some spfd -> TCall (cand_of_free st spfd, None, false)
              | None ->
                  let exact =
                    List.find_opt (fun c ->
                      c.fc_owner = None
                      && List.length c.fc_params = List.length arg_tys
                      && List.for_all2 (fun aty (_, pt, is_ref, _) -> score_arg ctx aty pt is_ref = 0)
                           arg_tys c.fc_params) cands in
                  (match exact with
                   | Some c -> TCall (c, None, false)
                   | None ->
                       let fd' = instantiate_template_fn ctx at tps fd None args in
                       TCall (cand_of_free st fd', None, false)))
         | None ->
             (match cands with
              | _ :: _ ->
                  let c = pick cands fname in
                  if c.fc_owner <> None && c.fc_fd.fflags.fl_static then TCall (c, None, false)
                  else if c.fc_owner <> None then TCall (c, Some { e = EThis; at }, true)
                  else TCall (c, None, false)
              | [] ->
                  (match lookup_local ctx fname with
                   | Some _ | None ->
                       if is_builtin_c fname then TBuiltinCall fname
                       else fail "UPLCXX-E4024" at ("unknown function '" ^ fname ^ "'"))))
      end
  | EQual q ->
      let names = List.map fst q in
      let fname = last_segment q in
      let cands = free_cands_for ctx (String.concat "::" names) @ free_cands_for ctx fname in
      let owner_names = sub_list names 0 (List.length names - 1) in
      let owner_mangled = String.concat "__" owner_names in
      let owner_q = sub_list q 0 (List.length q - 1) in
      let owner_resolved =
        if owner_q = [] then None
        else (try
                (match resolve_ty st ctx.cur_subst at (TyNamed owner_q) with
                 | RStruct m -> Some m | RUnion m -> Some m | _ -> None)
              with Lower_error _ -> None) in
      let class_exists =
        owner_resolved <> None
        || Hashtbl.mem st.classes owner_mangled || Hashtbl.mem st.class_srcs owner_mangled in
      if class_exists then begin
        let om = Option.value owner_resolved ~default:owner_mangled in
        let _c = get_class st om in
        (* qualified-id lookup walks the named class's full inheritance
           chain ([Mid::grandparent_method()]); [this] is adjusted to
           the declaring subobject by [object_ptr] via the candidate
           owner, and virtual dispatch is suppressed *)
        let mcands = find_method st om fname |> List.map (fun (m, o) -> cand_of_method m o) in
        (match mcands with
         | _ :: _ ->
             let cand0 = pick mcands fname in
             let cand = { cand0 with fc_fd = { cand0.fc_fd with fflags = { cand0.fc_fd.fflags with fl_virtual = false } } } in
             if cand.fc_fd.fflags.fl_static then TCall (cand, None, false)
             else if ctx.cur_class <> None && is_base_of st (Option.get ctx.cur_class) om then
               TCall ({ cand with fc_mangled = cand.fc_mangled }, Some { e = EThis; at }, false)
             else fail "UPLCXX-E4025" at ("non-static method '" ^ fname ^ "' called without an object")
         | [] ->
             (match cands with
              | _ :: _ -> TCall (pick cands fname, None, false)
              | [] -> fail "UPLCXX-E4026" at ("unknown qualified name '" ^ String.concat "::" names ^ "'")))
      end else begin
        (* explicit template args on last segment? *)
        let last_args = match List.rev q with [] -> [] | (_, a) :: _ -> a in
        let tmpl = List.find_opt (fun (_, fd) -> fd.fname = fname) !(st.tmpl_fns) in
        (* explicit template arguments select the instantiation even
           when an earlier instantiation is already registered *)
        (match tmpl, last_args with
         | Some (tps, fd), _ :: _ ->
             let explicit = Some (List.map (resolve_targ_at ctx at) last_args) in
             (match find_spec_fn_explicit ctx fname (Option.get explicit) with
              | Some spfd -> TCall (cand_of_free st spfd, None, false)
              | None ->
                  let fd' = instantiate_template_fn ctx at tps fd explicit args in
                  TCall (cand_of_free st fd', None, false))
         | _ ->
             (match cands with
              | _ :: _ -> TCall (pick cands fname, None, false)
              | [] ->
                  (match tmpl with
                   | Some (tps, fd) ->
                       let fd' = instantiate_template_fn ctx at tps fd None args in
                       TCall (cand_of_free st fd', None, false)
                   | None ->
                       if List.length names = 1 && is_builtin_c fname then TBuiltinCall fname
                       else if List.length names = 2 && List.hd names = "std" && is_builtin_c fname then TBuiltinCall fname
                       else fail "UPLCXX-E4026" at ("unknown function '" ^ String.concat "::" names ^ "'"))))
      end
  | EScopeField (obj, q) ->
      (* qualified member call: [obj.Base::method(args)] / [ptr->Base::m()]
         dispatches directly to the named base's method (no virtual
         dispatch through the dynamic type) *)
      let oty = !typeof_fwd ctx obj in
      let cm =
        match pointee_class oty with
        | Some cm -> cm
        | None -> fail "UPLCXX-E4022" at "qualified member call on non-class type" in
      let owner = scopefield_owner st ctx.cur_subst at cm q in
      let mname = last_segment q in
      let cands = find_method st owner mname |> List.map (fun (m, o) -> cand_of_method m o) in
      (match cands with
       | [] -> fail "UPLCXX-E4023" at ("no method '" ^ mname ^ "' in class " ^ owner)
       | _ ->
           let c0 = pick cands mname in
           let c = { c0 with fc_fd = { c0.fc_fd with fflags = { c0.fc_fd.fflags with fl_virtual = false } } } in
           if c.fc_fd.fflags.fl_static then TCall (c, None, false)
           else TCall (c, Some obj, false))
  | _ ->
      (* fn-pointer / lambda-object call: typeof decides at lowering *)
  fail "UPLCXX-E4027" at "unsupported call target")

(* ---------- typeof ---------- *)

let rec typeof (ctx : ctx) (e : expr) : rty =
  (try typeof_go ctx e with Type_fail -> fail "UPLCXX-E4030" e.at "cannot deduce expression type"
   | Lower_error _ -> fail "UPLCXX-E4030" e.at "cannot deduce expression type")

and typeof_go (ctx : ctx) (e : expr) : rty =
  let st = ctx.st in
  match e.e with
  | EInt (_, raw) ->
      if String.length raw > 2 && List.mem (raw.[String.length raw - 1]) [ 'u'; 'U'; 'l'; 'L' ] then
        (if String.contains raw 'l' || String.contains raw 'L' then RInt (64, true) else RInt (32, false))
      else RInt (32, true)
  | EFloat _ -> RFloat 64
  | EStr _ -> RPtr (RInt (8, false))
  | ECharLit _ -> RInt (32, true)
  | EBoolLit _ -> RBool
  | EThis ->
      (match ctx.this_override with
       | Some (_, ty) -> ty
       | None -> (match ctx.cur_class with Some cm -> RPtr (RStruct cm) | None -> raise Type_fail))
  | EName name ->
      (match resolve_name ctx name with
       | Some (NLocal v) -> v.vi_ty
       | Some (NField (f, _, _)) -> if f.cf_is_ref then (match f.cf_ty with RPtr t -> t | t -> t) else f.cf_ty
       | Some (NStaticField (f, _)) -> f.cf_ty
       | Some (NGlobal g) -> global_ty st g
       | Some (NEnumConst (_, _, rt)) -> rt
       | Some (NFunction fname) ->
           let cands = free_cands_for ctx fname in
           (match cands with
            | c :: _ -> RFn (c.fc_ret, List.map (fun (_, t, _, _) -> t) c.fc_params)
            | [] -> raise Type_fail)
       | None -> raise Type_fail)
  | EQual q ->
      let names = List.map fst q in
      let joined = String.concat "::" names in
      (match Hashtbl.find_opt st.enum_values (last_segment q) with
       | Some (_, em) -> enum_rty_of_mangled st em
       | None ->
           (match qual_static_field st ctx.cur_subst e.at q with
            | Some (_, f) -> f.cf_ty
            | None ->
                (match Hashtbl.find_opt st.globals_by_key joined with
                 | Some g -> global_ty st g
                 | None ->
                     (match qual_member_field st ctx.cur_subst e.at q with
                      | Some (f, _, _) ->
                          if f.cf_is_ref then (match f.cf_ty with RPtr t -> t | t -> t) else f.cf_ty
                      | None ->
                          let cands = free_cands_for ctx joined @ free_cands_for ctx (last_segment q) in
                          (match cands with
                           | c :: _ -> RFn (c.fc_ret, List.map (fun (_, t, _, _) -> t) c.fc_params)
                           | [] -> raise Type_fail)))))
  | EField (base, fname, arrow) ->
      let bt = typeof_go ctx base in
      let cm =
        if arrow then (match pointee_class bt with Some m -> Some m | None -> None)
        else (match bt with RPtr _ -> pointee_class bt | _ -> class_of_rty bt) in
      (match cm with
       | Some cm ->
           (match find_field st cm fname with
            | Some (f, _, _) -> if f.cf_is_ref then (match f.cf_ty with RPtr t -> t | t -> t) else f.cf_ty
            | None ->
                (* operator-> forwarding *)
                if arrow then
                  (match List.find_opt (fun m -> m.cm_fd.fname = "operator->") (get_class st cm).cl_methods with
                   | Some m ->
                       (match m.cm_ret with
                        | RPtr pt ->
                            (match class_of_rty pt with
                             | Some pm -> (match find_field st pm fname with Some (f, _, _) -> f.cf_ty | None -> raise Type_fail)
                             | None -> raise Type_fail)
                        | _ -> raise Type_fail)
                   | None -> raise Type_fail)
                else raise Type_fail)
       | None ->
           (* base is a pointer value *)
           (match bt with
            | RPtr pt ->
                (match class_of_rty pt with
                 | Some pm -> (match find_field st pm fname with Some (f, _, _) -> f.cf_ty | None -> raise Type_fail)
                 | None -> raise Type_fail)
            | _ -> raise Type_fail))
  | EIndex (base, idx) ->
      let bt = typeof_go ctx base in
      (match bt with
       | RArray (el, _) -> el
       | RPtr el -> el
       | RStruct cm | RUnion cm ->
           (match List.find_opt (fun m -> m.cm_fd.fname = "operator[]") (find_method st cm "operator[]" |> List.map fst) with
            | Some m ->
                let c = cand_of_method m cm in
                if c.fc_ret_is_ref then (match c.fc_ret with RPtr t -> t | t -> t) else c.fc_ret
            | None ->
                (match List.find_opt (fun m -> m.cm_fd.fname = "operator[]") (get_class st cm).cl_methods with
                 | Some m -> let c = cand_of_method m cm in if c.fc_ret_is_ref then (match c.fc_ret with RPtr t -> t | t -> t) else c.fc_ret
                 | None -> raise Type_fail))
       | _ -> ignore idx; raise Type_fail)
  | ECall (callee, args) ->
      (match callee.e, args with
       | EName "__builtin_va_arg", [ _; { e = ECast (_, ty, _); _ } ] ->
           let (ty', _) = strip_ref_ty ty in
           resolve_ty st ctx.cur_subst e.at ty'
       | EName ("__builtin_va_start" | "__builtin_va_end"), _ -> RVoid
       | _ ->
      (try
         (match resolve_call ctx e.at callee args with
          | TBuiltinCall name -> builtin_ret name
          | TCall (c, _, _) -> if c.fc_ret_is_ref then (match c.fc_ret with RPtr t -> t | t -> t) else c.fc_ret)
       with Lower_error _ ->
         (match callee.e with
          | EQual q -> resolve_ty st ctx.cur_subst e.at (TyNamed q)
          | _ -> raise Type_fail)))
  | EConstruct (ty, _) ->
      let (ty', _) = strip_ref_ty ty in
      resolve_ty st ctx.cur_subst e.at ty'
  | ENew nw ->
      let (ty', _) = strip_ref_ty nw.nw_ty in
      RPtr (resolve_ty st ctx.cur_subst e.at ty')
  | EDelete _ -> RInt (32, true)
  | ELambda lam ->
      let (mangled, _, _) = !ensure_lambda_fwd ctx lam e.at in
      RStruct mangled
  | EUnary (op, a) ->
      (match op with
       | "*" ->
           let at' = typeof_go ctx a in
           (match at' with
            | RPtr t -> t
            | RStruct cm ->
                (match List.find_opt (fun m -> m.cm_fd.fname = "operator*") (get_class st cm).cl_methods with
                 | Some m -> let c = cand_of_method m cm in if c.fc_ret_is_ref then (match c.fc_ret with RPtr t -> t | t -> t) else c.fc_ret
                 | None -> raise Type_fail)
            | _ -> raise Type_fail)
       | "&" -> RPtr (typeof_go ctx a)
       | "!" -> RBool
       | "nullptr" -> RNullptr
       | "-" | "+" | "~" ->
           let at' = typeof_go ctx a in
           (match class_of_rty at' with
            | Some cm ->
                let opname = "operator" ^ op in
                (match List.find_opt (fun m -> m.cm_fd.fname = opname) (get_class st cm).cl_methods with
                 | Some m -> let c = cand_of_method m cm in if c.fc_ret_is_ref then (match c.fc_ret with RPtr t -> t | t -> t) else c.fc_ret
                 | None -> raise Type_fail)
            | None -> promote_int at')
       | _ -> raise Type_fail)
  | EBinary (op, a, b) ->
      let at' = typeof_go ctx a and bt' = typeof_go ctx b in
      if op = "&&" || op = "||" || op = "==" || op = "!=" || op = "<" || op = "<=" || op = ">" || op = ">=" then begin
        match class_of_rty at' with
        | Some _ ->
            let name = "operator" ^ op in
            (match free_or_member_operator ctx at' name bt' with
             | Some rt -> rt
             | None -> RBool)
        | None -> RBool
      end else if is_class_rty at' || is_class_rty bt' then begin
        let name = "operator" ^ op in
        (match free_or_member_operator ctx at' name bt' with
         | Some rt -> rt
         | None -> raise Type_fail)
      end else common_arith at' bt'
  | ETernary (_, a, b) ->
      let at' = typeof_go ctx a and bt' = typeof_go ctx b in
      if at' = bt' then at' else common_arith at' bt'
  | EAssign (_, lhs, _) -> typeof_go ctx lhs
  | EIncDec (a, _, _) -> typeof_go ctx a
  | ECast (_, ty, _) | ECppCast (_, ty, _) ->
      let (ty', _) = strip_ref_ty ty in
      resolve_ty st ctx.cur_subst e.at ty'
  | ESizeofTy _ | ESizeof _ | EAlignofTy _ | EOffsetof _ -> RInt (32, false)
  | EInitList _ -> raise Type_fail
  | EComma xs ->
      (match List.rev xs with [] -> raise Type_fail | last :: _ -> typeof_go ctx last)
  | EScopeField (base, q) ->
      let bt = typeof_go ctx base in
      (match pointee_class bt with
       | None -> raise Type_fail
       | Some cm ->
           let owner = scopefield_owner st ctx.cur_subst e.at cm q in
           let member = last_segment q in
           (match find_field st owner member with
            | Some (f, _, _) -> if f.cf_static then f.cf_ty else if f.cf_is_ref then (match f.cf_ty with RPtr t -> t | t -> t) else f.cf_ty
            | None ->
                (match find_method st owner member with
                 | (m, o) :: _ ->
                     let c = cand_of_method m o in
                     RFn (c.fc_ret, List.map (fun (_, t, _, _) -> t) c.fc_params)
                 | [] -> raise Type_fail)))

and promote_int = function
  | RBool -> RInt (32, true)
  | RInt (b, _) when b < 32 -> RInt (32, true)
  | REnum _ -> RInt (32, true)
  | t -> t

and common_arith a b =
  match a, b with
  | RFloat _, _ -> RFloat 64
  | _, RFloat _ -> RFloat 64
  | RPtr t, _ -> RPtr t
  | _, RPtr t -> RPtr t
  | RArray (t, _), _ -> RPtr t
  | _, RArray (t, _) -> RPtr t
  | RInt (64, _), RInt (64, _) -> if a = RInt (64, false) || b = RInt (64, false) then RInt (64, false) else RInt (64, true)
  | RInt (64, s), _ -> RInt (64, s)
  | _, RInt (64, s) -> RInt (64, s)
  | _ -> RInt (32, true)

and free_or_member_operator (ctx : ctx) (aty : rty) (name : string) (bty : rty) : rty option =
  let st = ctx.st in
  let ret_of c = if c.fc_ret_is_ref then (match c.fc_ret with RPtr t -> t | t -> t) else c.fc_ret in
  let free_ret () =
    let cands = free_cands_for ctx name in
    (match pick_overload ctx dummy_loc cands [ aty; bty ] name with
     | Some c -> Some (ret_of c)
     | None -> None) in
  match class_of_rty aty with
  | Some cm ->
      let pairs = find_method st cm name in
      let cands = List.map (fun (m, owner) -> cand_of_method m owner) pairs in
      (match pick_overload ctx dummy_loc cands [ bty ] name with
       | Some c -> Some (ret_of c)
       | None ->
           (match free_ret () with
            | Some r -> Some r
            | None ->
                (match pairs with
                 | (m, _) :: _ -> Some (ret_of (cand_of_method m cm))
                 | [] -> None)))
  | None ->
      (match free_ret () with
       | Some r -> Some r
       | None ->
           (match class_of_rty bty with
            | Some cm ->
                let pairs = find_method st cm name in
                let cands = List.map (fun (m, owner) -> cand_of_method m owner) pairs in
                (match pick_overload ctx dummy_loc cands [ aty ] name with
                 | Some c -> Some (ret_of c)
                 | None ->
                     (match pairs with
                      | (m, _) :: _ -> Some (ret_of (cand_of_method m cm))
                      | [] -> None))
            | None -> None))

let () = typeof_fwd := typeof

(* ---------- expression lowering ---------- *)

let full_ctype (st : state) (rt : rty) : string =
  let rec go rt =
    match rt with
    | RArray (t, n) -> go t ^ "[" ^ string_of_int n ^ "]"
    | RPtr (RFn (r, ps)) -> ctype_of st r ^ "(*)" ^ "(" ^ String.concat "," (List.map (ctype_of st) ps) ^ ")"
    | RFn (r, ps) -> ctype_of st r ^ "(*)" ^ "(" ^ String.concat "," (List.map (ctype_of st) ps) ^ ")"
    | _ -> ctype_of st rt in
  go rt

let rec base_path (st : state) (from_m : string) (to_m : string) : string list =
  if from_m = to_m then [] else
  let c = get_class st from_m in
  let rec go idx = function
    | [] -> []
    | (bm, _, _) :: rest ->
        if bm = to_m || is_base_of st bm to_m then
          ("__base" ^ string_of_int idx) :: base_path st bm to_m
        else go (idx + 1) rest in
  go 0 c.cl_bases

let vptr_owner_path (st : state) (cm : string) : string list =
  let rec go cm =
    let c = get_class st cm in
    let has_poly_base =
      match c.cl_bases with (bm, _, _) :: _ -> (get_class st bm).cl_polymorphic | [] -> false in
    if c.cl_polymorphic && not has_poly_base then []
    else (match c.cl_bases with (bm, _, _) :: _ -> "__base0" :: go bm | [] -> []) in
  go cm

let vptr_text_of_ptr (st : state) (ptr_txt : string) (cm : string) : string =
  let path = vptr_owner_path st cm in
  ptr_txt ^ "->" ^ String.concat "." (path @ [ "__vptr" ])

let field_access_text (st : state) (from_m : string) (owner : string) (fname : string) : string =
  let path = base_path st from_m owner in
  String.concat "" (List.map (fun b -> "." ^ b) path) ^ "." ^ fname

(* On-demand synthesized copy-constructor thunk for classes with neither
   a user copy/move constructor nor a default constructor (the
   [CopyFrom] fallback otherwise needs default-construct-then-assign).
   Memberwise: bases and class members use their own copy constructor
   when one exists, else their synthesized thunk, else byte assignment. *)
let rec synth_copy_helper (st : state) (cm : string) : string =
  let name = cm ^ "__copyctor_synth" in
  if Hashtbl.mem st.helper_defs name then name
  else begin
    Hashtbl.replace st.helper_defs name (fun () -> "");
    let copy_cand_mangled (target : string) : string option =
      List.find_opt (fun m ->
        match m.cm_params with
        | [ (_, RPtr (RStruct pm), _, _) ] -> pm = target || is_base_of st target pm
        | [ (_, RStruct pm, _, _) ] -> pm = target
        | _ -> false) (find_ctor st target)
      |> Option.map (fun m -> m.cm_mangled) in
    let c = get_class st cm in
    let parts = ref [] in
    List.iteri (fun i (bm, bt, _) ->
      let off = string_of_int (base_offset st cm bm) in
      (match copy_cand_mangled bm with
       | Some mang ->
           parts := !parts @ [ mang ^ "(((" ^ ctype_of st bt ^ "*)((char*)__this + " ^ off
                              ^ "), ((" ^ ctype_of st bt ^ "*)((char*)other + " ^ off ^ "))); " ]
       | None ->
           let helper = synth_copy_helper st bm in
           parts := !parts @ [ helper ^ "(((" ^ ctype_of st bt ^ "*)((char*)__this + " ^ off
                              ^ "), ((" ^ ctype_of st bt ^ "*)((char*)other + " ^ off ^ "))); " ];
           ignore i)) c.cl_bases;
    List.iter (fun f ->
      if f.cf_static || f.cf_name = "" then ()
      else
        (match class_of_rty f.cf_ty with
         | Some fm ->
             (match copy_cand_mangled fm with
              | Some mang ->
                  parts := !parts @ [ mang ^ "(&(__this->" ^ f.cf_name ^ "), &(other->" ^ f.cf_name ^ ")); " ]
              | None ->
                  let helper = synth_copy_helper st fm in
                  parts := !parts @ [ helper ^ "(&(__this->" ^ f.cf_name ^ "), &(other->" ^ f.cf_name ^ ")); " ])
         | None ->
             parts := !parts @ [ "__this->" ^ f.cf_name ^ " = other->" ^ f.cf_name ^ "; " ])) c.cl_fields;
    let body = String.concat "" !parts in
    Hashtbl.replace st.helper_defs name (fun () ->
      "static void " ^ name ^ "(struct " ^ cm ^ "* __this, struct " ^ cm ^ "* other) { " ^ body ^ "}");
    name
  end

let rec expr_val (ctx : ctx) (e : expr) : string =
  let st = ctx.st in
  match e.e with
  | EInt (z, raw) ->
      ignore z;
      if raw = "" then Z.to_string z else raw
  | EFloat raw -> raw
  | EStr s -> "\"" ^ s ^ "\""
  | ECharLit v -> string_of_int v
  | EBoolLit b -> if b then "1" else "0"
  | EThis ->
      (match ctx.this_override with
       | Some (txt, _) -> txt
       | None -> "__this")
  | EName name ->
      (match resolve_name ctx name with
       | Some (NLocal v) ->
           if v.vi_is_array then v.vi_name
           else if v.vi_is_ref then "(*" ^ v.vi_name ^ ")"
           else v.vi_name
       | Some (NField (f, owner, _)) ->
           check_access ctx e.at owner f.cf_access f.cf_name;
           let from_m = Option.value ctx.cur_class ~default:owner in
           let this_txt =
             match ctx.this_override with
             | Some (txt, _) -> txt
             | None -> "__this" in
           let access = "(" ^ this_txt ^ "->" ^ String.concat "" (List.map (fun b -> b ^ ".") (base_path st from_m owner)) ^ f.cf_name ^ ")" in
           if f.cf_is_ref then "(*" ^ access ^ ")" else access
       | Some (NStaticField (_, owner)) -> static_mangled owner name
       | Some (NGlobal g) -> g.g_mangled
       | Some (NEnumConst (z, _, _)) -> Z.to_string z
       | Some (NFunction fname) ->
           let cands = free_cands_for ctx fname in
           (match cands with c :: _ -> c.fc_mangled | [] -> fail "UPLCXX-E4040" e.at ("unknown function '" ^ fname ^ "'"))
       | None ->
           fail "UPLCXX-E4040" e.at ("unknown name '" ^ name ^ "'"))
  | EQual q ->
      let names = List.map fst q in
      let joined = String.concat "::" names in
      (match Hashtbl.find_opt st.enum_values (last_segment q) with
       | Some (z, _) -> Z.to_string z
       | None ->
           (match qual_static_field st ctx.cur_subst e.at q with
            | Some (om, _) -> static_mangled om (last_segment q)
            | None ->
                (match Hashtbl.find_opt st.globals_by_key joined with
                 | Some g ->
                     (match qual_owner_mangled st ctx.cur_subst e.at q with
                      | Some om when Hashtbl.mem st.static_defs (static_mangled om (last_segment q)) ->
                          static_mangled om (last_segment q)
                      | _ -> g.g_mangled)
                 | None ->
                     (match qual_member_field st ctx.cur_subst e.at q with
                      | Some (f, fowner, _) ->
                          if f.cf_static then static_mangled fowner (last_segment q)
                          else begin
                            check_access ctx e.at fowner f.cf_access f.cf_name;
                            let from_m = Option.value ctx.cur_class ~default:fowner in
                            let this_txt =
                              match ctx.this_override with Some (txt, _) -> txt | None -> "__this" in
                            let access = "(" ^ this_txt ^ "->" ^ String.concat "" (List.map (fun b -> b ^ ".") (base_path st from_m fowner)) ^ f.cf_name ^ ")" in
                            if f.cf_is_ref then "(*" ^ access ^ ")" else access
                          end
                      | None ->
                          let cands = free_cands_for ctx joined @ free_cands_for ctx (last_segment q) in
                          (match cands with c :: _ -> c.fc_mangled | [] -> fail "UPLCXX-E4041" e.at ("unknown qualified name '" ^ joined ^ "'"))))))
  | ECall _ -> lower_call ctx e
  | EIncDec _ -> lower_incdec ctx e
  | EField _ | EScopeField _ | EIndex _ | EUnary ("*", _) ->
      (match bitfield_field_of ctx e with
       | Some _ ->
           (match direct_lvalue_text ctx e with
            | Some t -> t
            | None ->
                let addr, _ty = expr_addr ctx e in
                "(*(" ^ addr ^ "))")
       | None ->
           let addr, _ty = expr_addr ctx e in
           "(*(" ^ addr ^ "))")
  | EUnary (op, a) ->
      (match op with
       | "&" -> fst (expr_addr ctx a)
       | "!" -> "(!(" ^ truthy_text ctx a ^ "))"
       | "nullptr" -> "0"
       | "-" | "+" | "~" ->
           let at' = !typeof_fwd ctx a in
           (match class_of_rty at' with
            | Some cm ->
                let opname = "operator" ^ op in
                (match List.find_opt (fun m -> m.cm_fd.fname = opname && List.length m.cm_params = 0) (find_method st cm opname |> List.map fst) with
                 | Some m ->
                     let c = cand_of_method m cm in
                     lower_call_text ctx e.at c (Some a) []
                 | None -> fail "UPLCXX-E4042" e.at ("no unary " ^ op ^ " for class " ^ cm))
            | None -> "(" ^ op ^ "(" ^ expr_val ctx a ^ "))")
       | "*" -> "(*(" ^ expr_val ctx a ^ "))"
       | _ -> fail "UPLCXX-E4043" e.at ("unsupported unary operator " ^ op))
  | EBinary (op, a, b) -> lower_binary ctx e op a b
  | ETernary (c, a, b) ->
      let at' = (try !typeof_fwd ctx a with _ -> RInt (32, true)) in
      if is_class_rty at' then begin
        let tmp = materialize ctx e in
        tmp
      end else begin
        let ct = truthy_text ctx c and at = expr_val ctx a and bt = expr_val ctx b in
        "((" ^ ct ^ ") ? (" ^ at ^ ") : (" ^ bt ^ "))"
      end
  | EAssign (op, lhs, rhs) -> lower_assign ctx e.at op lhs rhs
  | ECast (kind, ty, a) -> lower_cast ctx kind ty a e.at
  | ECppCast (kind, ty, a) -> lower_cast ctx kind ty a e.at
  | ESizeofTy ty ->
      let rt = resolve_ty st ctx.cur_subst e.at (fst (strip_ref_ty ty)) in
      "(" ^ string_of_int (lp64_size_of st rt) ^ ")"
  | ESizeof a ->
      (match a.e with
       | EStr s -> "(" ^ string_of_int (String.length s + 1) ^ ")"
       | _ ->
           let rt = !typeof_fwd ctx a in
           "(" ^ string_of_int (lp64_size_of st rt) ^ ")")
  | EAlignofTy ty ->
      let rt = resolve_ty st ctx.cur_subst e.at (fst (strip_ref_ty ty)) in
      "(" ^ string_of_int (lp64_align_of st rt) ^ ")"
  | EOffsetof (ty, fname) ->
      let rt = resolve_ty st ctx.cur_subst e.at ty in
      (match rt with
       | RStruct m | RUnion m ->
           let (offsets, _, _) = struct_layout st m in
           (match Hashtbl.find_opt offsets fname with
            | Some o -> "(" ^ string_of_int o ^ ")"
            | None -> fail "UPLCXX-E4044" e.at ("no field '" ^ fname ^ "' for offsetof"))
       | _ -> fail "UPLCXX-E4044" e.at "offsetof requires a class type")
  | EConstruct (ty, args) ->
      let tmp, _ = materialize_construct ctx e.at ty args in
      tmp
  | ENew nw -> !lower_new_fwd ctx nw e.at
  | EDelete (a, arr) ->
      !lower_delete_fwd ctx a arr;
      "0"
  | ELambda lam ->
      let tmp = !materialize_lambda_fwd ctx lam e.at in
      tmp
  | EInitList items ->
      (* only meaningful in decl/aggregate contexts; materialise scalars *)
      (match items with
       | [ single ] -> expr_val ctx single
       | _ -> fail "UPLCXX-E4045" e.at "brace initializer in unsupported context")
  | EComma xs ->
      let parts = List.map (expr_val ctx) xs in
      "(" ^ String.concat ", " parts ^ ")"

and expr_addr (ctx : ctx) (e : expr) : string * rty =
  let st = ctx.st in
  match e.e with
  | EName name ->
      (match resolve_name ctx name with
       | Some (NLocal v) ->
           if v.vi_is_ref then (v.vi_name, v.vi_ty)
           else if v.vi_is_array then ("(&" ^ v.vi_name ^ "[0])", v.vi_ty)
           else ("(&" ^ v.vi_name ^ ")", v.vi_ty)
       | Some (NField (f, owner, _)) ->
           let from_m = Option.value ctx.cur_class ~default:owner in
           let this_txt =
             match ctx.this_override with Some (txt, _) -> txt | None -> "__this" in
           let path = base_path st from_m owner in
           let access = String.concat "" (List.map (fun b -> b ^ ".") path) ^ f.cf_name in
           if f.cf_is_ref then
             ("(" ^ this_txt ^ "->" ^ access ^ ")", (match f.cf_ty with RPtr t -> t | t -> t))
           else if path = [] then ("(&(" ^ this_txt ^ "->" ^ access ^ "))", f.cf_ty)
           else ("(&((" ^ this_txt ^ "->" ^ String.concat "" (List.map (fun b -> b ^ ".") (sub_list path 0 (List.length path - 1))) ^ (List.nth path (List.length path - 1)) ^ "." ^ f.cf_name ^ ")))", f.cf_ty)
       | Some (NStaticField (_, owner)) -> ("(&" ^ static_mangled owner name ^ ")", (match resolve_name ctx name with Some (NStaticField (f, _)) -> f.cf_ty | _ -> RInt (32, true)))
       | Some (NGlobal g) ->
           let gt = global_ty st g in
           (match gt with
            | RArray _ -> ("(&" ^ g.g_mangled ^ "[0])", gt)
            | _ -> ("(&" ^ g.g_mangled ^ ")", gt))
       | _ -> fail "UPLCXX-E4050" e.at ("'" ^ name ^ "' is not an lvalue"))
  | EField (base, fname, arrow) ->
      let bt = !typeof_fwd ctx base in
      let do_arrow ptr_txt cm =
        (match find_field st cm fname with
         | Some (f, owner, _) ->
             check_access ctx e.at owner f.cf_access fname;
             let path = base_path st cm owner in
             let access = String.concat "" (List.map (fun b -> b ^ ".") path) ^ f.cf_name in
             if f.cf_is_ref then ("(" ^ ptr_txt ^ "->" ^ access ^ ")", (match f.cf_ty with RPtr t -> t | t -> t))
             else ("(&(" ^ ptr_txt ^ "->" ^ access ^ "))", f.cf_ty)
         | None -> fail "UPLCXX-E4051" e.at ("no field '" ^ fname ^ "'"))
      in
      if arrow || (match bt with RPtr _ -> true | _ -> false) then begin
        (* operator-> on the pointee class? *)
        let ptr_txt =
          match pointee_class bt with
          | Some cm ->
              (match List.find_opt (fun m -> m.cm_fd.fname = "operator->") (get_class st cm).cl_methods with
               | Some m ->
                   let c = cand_of_method m cm in
                   lower_call_text ctx e.at c (Some base) []
               | None -> expr_val ctx base)
          | None -> expr_val ctx base in
        let pt = (match pointee_class bt with Some _ -> !typeof_fwd ctx base | None -> bt) in
        let cm_used =
          match pointee_class bt with
          | Some cm ->
              (match List.find_opt (fun m -> m.cm_fd.fname = "operator->") (get_class st cm).cl_methods with
               | Some m ->
                   (match m.cm_ret with RPtr t -> (match class_of_rty t with Some pm -> pm | None -> cm) | _ -> cm)
               | None -> cm)
          | None -> "" in
        ignore pt;
        if cm_used = "" then fail "UPLCXX-E4052" e.at "arrow on non-class type" else do_arrow ptr_txt cm_used
      end else begin
        let (baddr, _) = expr_addr ctx base in
        let cm = match class_of_rty bt with Some m -> m | None -> fail "UPLCXX-E4053" e.at "field access on non-class value" in
        (match find_field st cm fname with
         | Some (f, owner, _) ->
             check_access ctx e.at owner f.cf_access fname;
             let path = base_path st cm owner in
             let access = String.concat "" (List.map (fun b -> b ^ ".") path) ^ f.cf_name in
             if f.cf_is_ref then ("((*(" ^ baddr ^ "))." ^ access ^ ")", (match f.cf_ty with RPtr t -> t | t -> t))
             else ("(&((*(" ^ baddr ^ "))." ^ access ^ "))", f.cf_ty)
         | None -> fail "UPLCXX-E4051" e.at ("no field '" ^ fname ^ "'"))
      end
  | EScopeField (base, q) ->
      let bt = !typeof_fwd ctx base in
      let cm =
        match pointee_class bt with
        | Some m -> m
        | None -> fail "UPLCXX-E4053" e.at "scoped field access on non-class value" in
      let owner = scopefield_owner st ctx.cur_subst e.at cm q in
      let member = last_segment q in
      (match find_field st owner member with
       | None -> fail "UPLCXX-E4051" e.at ("no field '" ^ member ^ "' in named base")
       | Some (f, fowner, _) ->
           check_access ctx e.at fowner f.cf_access member;
           if f.cf_static then (("(&" ^ static_mangled fowner member ^ ")"), f.cf_ty)
           else begin
             let path = base_path st owner fowner in
             let access = String.concat "" (List.map (fun b -> b ^ ".") path) ^ f.cf_name in
             let is_ptr_base = (match bt with RPtr _ -> true | _ -> false) in
             let ptr_txt =
               if is_ptr_base then adjust_cast_text st (RPtr (RStruct owner)) cm owner (expr_val ctx base)
               else adjust_cast_text st (RPtr (RStruct owner)) cm owner (fst (expr_addr ctx base)) in
             if f.cf_is_ref then
               ("((" ^ ptr_txt ^ ")->" ^ access ^ ")", (match f.cf_ty with RPtr t -> t | t -> t))
             else
               ("(&((" ^ ptr_txt ^ ")->" ^ access ^ "))", f.cf_ty)
           end)
  | EIndex (base, idx) ->
      let bt = !typeof_fwd ctx base in
      (match bt with
       | RStruct cm | RUnion cm ->
           (match List.find_opt (fun m -> m.cm_fd.fname = "operator[]" ) (find_method st cm "operator[]" |> List.map fst) with
            | Some m ->
                let c = cand_of_method m cm in
                let call = lower_call_text ctx e.at c (Some base) [ idx ] in
                if c.fc_ret_is_ref then (call, (match c.fc_ret with RPtr t -> t | t -> t))
                else begin
                  (* value-returning operator[]: materialise *)
                  let tmp = fresh_tmp ctx "__tmp" in
                  let rt = c.fc_ret in
                  emit_pre ctx (ctype_decl_of st rt tmp ^ " = " ^ call ^ ";");
                  if is_class_rty rt then emit_post ctx (destroy_text st rt ("(&" ^ tmp ^ ")") None);
                  ("(&" ^ tmp ^ ")", rt)
                end
            | None -> fail "UPLCXX-E4054" e.at "subscript on class without operator[]")
       | RArray (el, _) ->
           let iv = expr_val ctx idx in
           (match el with
            | RFn _ | RPtr (RFn _) ->
                (* the backend C parser rejects casts to function-pointer
                   types here; the decayed array name already denotes
                   a pointer to the first element *)
                let bv = expr_val ctx base in
                ("((" ^ bv ^ ") + (" ^ iv ^ "))", el)
            | RArray _ ->
                (* nested arrays: [ctype_of (RPtr (RArray _))] loses the
                   row bound, so scale by the row size in bytes *)
                let (baddr, _) = expr_addr ctx base in
                ("((char*)(" ^ baddr ^ ") + (" ^ iv ^ ") * " ^ string_of_int (lp64_size_of st el) ^ ")", el)
            | _ ->
                let (baddr, _) = expr_addr ctx base in
                ("((" ^ ctype_of st (RPtr el) ^ ")(" ^ baddr ^ ") + (" ^ iv ^ "))", el))
       | RPtr el ->
           let bv = expr_val ctx base in
           let iv = expr_val ctx idx in
           (match el with
            | RArray _ ->
                ("((char*)(" ^ bv ^ ") + (" ^ iv ^ ") * " ^ string_of_int (lp64_size_of st el) ^ ")", el)
            | _ -> ("((" ^ bv ^ ") + (" ^ iv ^ "))", el))
       | _ -> fail "UPLCXX-E4054" e.at "subscript on non-indexable type")
  | EUnary ("*", a) ->
      let at' = !typeof_fwd ctx a in
      (match class_of_rty at' with
       | Some cm ->
           (match List.find_opt (fun m -> m.cm_fd.fname = "operator*") (get_class st cm).cl_methods with
            | Some m ->
                let c = cand_of_method m cm in
                let call = lower_call_text ctx e.at c (Some a) [] in
                if c.fc_ret_is_ref then (call, (match c.fc_ret with RPtr t -> t | t -> t)) else (fail "UPLCXX-E4055" e.at "operator* must return a reference for *obj as lvalue")
            | None -> fail "UPLCXX-E4055" e.at "no operator*")
       | None ->
           let pv = expr_val ctx a in
           (match at' with RPtr t -> (pv, t) | RArray (t, _) -> (pv, t) | _ -> fail "UPLCXX-E4055" e.at "dereference of non-pointer"))
  | ECall (callee, args) ->
      (match (try Some (resolve_call ctx e.at callee args) with Lower_error _ -> None) with
       | Some (TCall (c, _, _)) when c.fc_ret_is_ref ->
           (lower_call_text ctx e.at c (call_this_expr ctx callee) args, (match c.fc_ret with RPtr t -> t | t -> t))
       | Some _ -> fail "UPLCXX-E4056" e.at "address of temporary"
       | None ->
           (match callee.e with
            | EQual q ->
                (try
                   let rtq = resolve_ty st ctx.cur_subst e.at (TyNamed q) in
                   (match rtq with
                    | RStruct _ | RUnion _ ->
                        let (tmp, _) = materialize_construct ctx e.at (TyNamed q) args in
                        ("(&" ^ tmp ^ ")", rtq)
                    | _ -> fail "UPLCXX-E4056" e.at "address of temporary")
                 with Lower_error _ -> fail "UPLCXX-E4056" e.at "address of temporary")
            | _ -> fail "UPLCXX-E4056" e.at "address of temporary"))
  | EConstruct _ ->
      let tmp = expr_val ctx e in
      let rt = !typeof_fwd ctx e in
      ("(&" ^ tmp ^ ")", rt)
  | ELambda _ ->
      let tmp = expr_val ctx e in
      let rt = !typeof_fwd ctx e in
      ("(&" ^ tmp ^ ")", rt)
  | ETernary _ ->
      let tmp = materialize ctx e in
      let rt = !typeof_fwd ctx e in
      ("(&" ^ tmp ^ ")", rt)
  | EQual q ->
      (match qual_static_field st ctx.cur_subst e.at q with
       | Some (om, f) -> ("(&" ^ static_mangled om f.cf_name ^ ")", f.cf_ty)
       | None ->
           (match Hashtbl.find_opt st.globals_by_key (String.concat "::" (List.map fst q)) with
            | Some g ->
                let gt = global_ty st g in
                (match qual_owner_mangled st ctx.cur_subst e.at q with
                 | Some om when Hashtbl.mem st.static_defs (static_mangled om (last_segment q)) ->
                     ("(&" ^ static_mangled om (last_segment q) ^ ")", gt)
                 | _ ->
                     (match gt with
                      | RArray _ -> ("(&" ^ g.g_mangled ^ "[0])", gt)
                      | _ -> ("(&" ^ g.g_mangled ^ ")", gt)))
            | None ->
                (match qual_member_field st ctx.cur_subst e.at q with
                 | Some (f, fowner, _) ->
                     check_access ctx e.at fowner f.cf_access f.cf_name;
                     if f.cf_static then (("(&" ^ static_mangled fowner f.cf_name ^ ")"), f.cf_ty)
                     else begin
                       let from_m = Option.value ctx.cur_class ~default:fowner in
                       let this_txt =
                         match ctx.this_override with Some (txt, _) -> txt | None -> "__this" in
                       let access = "(" ^ this_txt ^ "->" ^ String.concat "" (List.map (fun b -> b ^ ".") (base_path st from_m fowner)) ^ f.cf_name ^ ")" in
                       if f.cf_is_ref then (access, (match f.cf_ty with RPtr t -> t | t -> t))
                       else (("(&" ^ access ^ ")"), f.cf_ty)
                     end
                 | None -> fail "UPLCXX-E4050" e.at ("'" ^ String.concat "::" (List.map fst q) ^ "' is not an lvalue"))))
  | _ ->
      let tmp = materialize ctx e in
      let rt = (try !typeof_fwd ctx e with _ -> RInt (32, true)) in
      ("(&" ^ tmp ^ ")", rt)

and direct_lvalue_text (ctx : ctx) (e : expr) : string option =
  (* C lvalue text for a field/variable chain, without taking any address
     (required for bitfields, whose address cannot be taken) *)
  let st = ctx.st in
  match e.e with
  | EName name ->
      (match resolve_name ctx name with
       | Some (NLocal v) ->
           Some (if v.vi_is_ref then "(*" ^ v.vi_name ^ ")" else v.vi_name)
       | Some (NField (f, owner, _)) ->
           check_access ctx e.at owner f.cf_access f.cf_name;
           let from_m = Option.value ctx.cur_class ~default:owner in
           let this_txt =
             match ctx.this_override with Some (txt, _) -> txt | None -> "__this" in
           Some ("(" ^ this_txt ^ "->"
                 ^ String.concat "" (List.map (fun b -> b ^ ".") (base_path st from_m owner))
                 ^ f.cf_name ^ ")")
       | Some (NStaticField (_, owner)) -> Some (static_mangled owner name)
       | Some (NGlobal g) -> Some g.g_mangled
       | _ -> None)
  | EField (base, fname, arrow) ->
      let bt = (try !typeof_fwd ctx base with _ -> RVoid) in
      let cm =
        if arrow then pointee_class bt
        else (match bt with RPtr _ -> pointee_class bt | _ -> class_of_rty bt) in
      (match cm with
       | None -> None
       | Some cm ->
           (match find_field st cm fname with
            | None -> None
            | Some (f, owner, _) ->
                check_access ctx e.at owner f.cf_access fname;
                let path = base_path st cm owner in
                let access =
                  String.concat "" (List.map (fun b -> b ^ ".") path) ^ f.cf_name in
                if arrow || (match base.e with EThis -> true | _ -> false) then
                  (match direct_lvalue_text ctx base with
                   | Some bt_txt -> Some ("(" ^ bt_txt ^ "->" ^ access ^ ")")
                   | None -> None)
                else
                  (match direct_lvalue_text ctx base with
                   | Some bt_txt -> Some ("(" ^ bt_txt ^ "." ^ access ^ ")")
                   | None -> None)))
  | EIndex (base, idx) ->
      let bt = (try !typeof_fwd ctx base with _ -> RVoid) in
      (match bt with
       | RArray _ ->
           (match direct_lvalue_text ctx base with
            | Some bt_txt -> Some ("(" ^ bt_txt ^ "[" ^ expr_val ctx idx ^ "])")
            | None -> None)
       | RPtr _ ->
           Some ("((" ^ expr_val ctx base ^ ")[" ^ expr_val ctx idx ^ "])")
       | _ -> None)
  | EUnary ("*", a) -> Some ("(*(" ^ expr_val ctx a ^ "))")
  | EThis -> Some "__this"
  | EQual q ->
      (match qual_member_field st ctx.cur_subst e.at q with
       | Some (f, fowner, _) when not f.cf_static ->
           check_access ctx e.at fowner f.cf_access f.cf_name;
           let from_m = Option.value ctx.cur_class ~default:fowner in
           let this_txt =
             match ctx.this_override with Some (txt, _) -> txt | None -> "__this" in
           Some ("(" ^ this_txt ^ "->"
                 ^ String.concat "" (List.map (fun b -> b ^ ".") (base_path st from_m fowner))
                 ^ f.cf_name ^ ")")
       | _ -> None)
  | _ -> None

and bitfield_field_of (ctx : ctx) (e : expr) : cfield_c option =
  let st = ctx.st in
  match e.e with
  | EScopeField (base, q) ->
      let bt = (try !typeof_fwd ctx base with _ -> RVoid) in
      (match pointee_class bt with
       | Some cm ->
           let owner = (try scopefield_owner st ctx.cur_subst e.at cm q with Lower_error _ -> cm) in
           (match find_field st owner (last_segment q) with
            | Some (f, _, _) when f.cf_bw <> None -> Some f
            | _ -> None)
       | None -> None)
  | EField (base, fname, arrow) ->
      let bt = (try !typeof_fwd ctx base with _ -> RVoid) in
      let cm =
        if arrow then pointee_class bt
        else (match bt with RPtr _ -> pointee_class bt | _ -> class_of_rty bt) in
      (match cm with
       | Some cm ->
           (match find_field st cm fname with
            | Some (f, _, _) when f.cf_bw <> None -> Some f
            | _ -> None)
       | None -> None)
  | EName name ->
      (match resolve_name ctx name with
       | Some (NField (f, _, _)) when f.cf_bw <> None -> Some f
       | _ -> None)
  | _ -> None

and call_this_expr _ctx callee =
  match callee.e with
  | EField (obj, _, _) -> Some obj
  | EScopeField (obj, _) -> Some obj
  | EName _ -> Some { e = EThis; at = callee.at }
  | EQual _ -> Some { e = EThis; at = callee.at }
  | _ -> None

and is_simple_lvalue e =
  match e.e with EName _ | EField _ | EScopeField _ | EIndex _ | EUnary ("*", _) -> true | _ -> false

and materialize (ctx : ctx) (e : expr) : string =
  let st = ctx.st in
  (match e.e with
   | ETernary (c, a, b) ->
       (* Materialize per-branch: routing the whole ternary through
          [assign_value_to]/[expr_val] recurses into [materialize]
          forever for class-typed ternaries. *)
       let rt = !typeof_fwd ctx e in
       (match rt with
        | RArray _ -> expr_val ctx e
        | _ ->
            let tmp = fresh_tmp ctx "__tmp" in
            emit_pre ctx (ctype_decl_of st rt tmp ^ ";");
            let ct = truthy_text ctx c in
            let atxt = assign_value_to ctx ("(&" ^ tmp ^ ")") rt a in
            let pre_a = flush_pre ctx in
            let btxt = assign_value_to ctx ("(&" ^ tmp ^ ")") rt b in
            let pre_b = flush_pre ctx in
            List.iter (emit_pre ctx) pre_a;
            List.iter (emit_pre ctx) pre_b;
            emit_pre ctx ("if(" ^ ct ^ ") { " ^ atxt ^ " } else { " ^ btxt ^ " }");
            if is_class_rty rt then emit_post ctx (destroy_text st rt ("(&" ^ tmp ^ ")") None);
            tmp)
   | _ ->
       if is_simple_lvalue e then begin
    let rt = !typeof_fwd ctx e in
    match rt with
    | RArray _ -> expr_val ctx e
    | _ ->
        let tmp = fresh_tmp ctx "__tmp" in
        emit_pre ctx (ctype_decl_of st rt tmp ^ ";");
        (if is_class_rty rt && not (is_ref_returning ctx e) then
           emit_pre ctx (assign_value_to ctx ("(&" ^ tmp ^ ")") rt e)
         else
           emit_pre ctx (tmp ^ " = " ^ expr_val ctx e ^ ";"));
        if is_class_rty rt && not (is_ref_returning ctx e) then emit_post ctx (destroy_text st rt ("(&" ^ tmp ^ ")") None);
        tmp
  end else begin
    let rt = !typeof_fwd ctx e in
    match rt with
    | RArray _ -> expr_val ctx e
    | _ ->
        let tmp = fresh_tmp ctx "__tmp" in
        emit_pre ctx (ctype_decl_of st rt tmp ^ ";");
        (if is_class_rty rt then
           emit_pre ctx (assign_value_to ctx ("(&" ^ tmp ^ ")") rt e)
         else
           emit_pre ctx (tmp ^ " = " ^ expr_val ctx e ^ ";"));
        if is_class_rty rt then emit_post ctx (destroy_text st rt ("(&" ^ tmp ^ ")") None);
        tmp
       end)

and is_ref_returning (ctx : ctx) (e : expr) : bool =
  match e.e with
  | ECall (callee, args) ->
      (try (match resolve_call ctx e.at callee args with TCall (c, _, _) -> c.fc_ret_is_ref | TBuiltinCall _ -> false)
       with _ -> false)
  | EIndex (base, _) ->
      (match (try !typeof_fwd ctx base with _ -> RVoid) with
       | RStruct cm | RUnion cm ->
           (match List.find_opt (fun m -> m.cm_fd.fname = "operator[]") (find_method ctx.st cm "operator[]" |> List.map fst) with
            | Some m -> (cand_of_method m cm).fc_ret_is_ref
            | None -> false)
       | _ -> false)
  | _ -> false

and assign_value_to (ctx : ctx) (addr : string) (rt : rty) (e : expr) : string =
  (* statement text assigning e's value into *addr (already-declared temp) *)
  match e.e with
  | ETernary _ ->
      let tmp = materialize ctx e in
      "(*(" ^ addr ^ ")) = (" ^ tmp ^ ");"
  | ELambda lam ->
      let tmp = !materialize_lambda_fwd ctx lam e.at in
      emit_post ctx (destroy_text ctx.st rt ("(&" ^ tmp ^ ")") None);
      "(*(" ^ addr ^ ")) = (" ^ tmp ^ ");"
  | _ ->
      (match class_of_rty rt with
       | Some cm ->
           if is_simple_lvalue e || is_ref_returning ctx e then
             construct_into_text ctx addr cm (CopyFrom e)
           else
             "(*(" ^ addr ^ ")) = (" ^ expr_val ctx e ^ ");"
       | None -> "(*(" ^ addr ^ ")) = (" ^ expr_val ctx e ^ ");")

and destroy_text (st : state) (rt : rty) (addr : string) (count : int option) : string =
  match class_of_rty rt with
  | None -> ""
  | Some cm ->
      let dtor = find_dtor st cm in
      (match dtor with
       | None -> ""
       | Some _ ->
           (match count with
            | None -> cm ^ "__dtor((" ^ ctype_of st rt ^ "*)(" ^ addr ^ "));"
            | Some n ->
                "{ int32_t __di; for(__di = " ^ string_of_int (n - 1) ^ "; __di >= 0; --__di) " ^ cm ^ "__dtor(((" ^ addr ^ ") + __di)); }"))

(* ---------- calls, operators, assignment ---------- *)

and object_ptr (ctx : ctx) (obj : expr) (owner : string) : string =
  let st = ctx.st in
  let bt = !typeof_fwd ctx obj in
  let cast_to_owner src_m txt =
    adjust_cast_text st (RPtr (RStruct owner)) src_m owner txt in
  match bt with
  | RPtr pt ->
      let v = expr_val ctx obj in
      (match class_of_rty pt with
       | Some pm when pm = owner -> v
       | Some pm -> cast_to_owner pm v
       | None -> cast_to_owner owner v)
  | RStruct cm | RUnion cm ->
      (* rvalue this-object (e.g. [make().method()]): materialize it *)
      (try cast_to_owner cm (fst (expr_addr ctx obj))
       with Lower_error _ ->
         let tmp = materialize ctx obj in
         cast_to_owner cm ("(&" ^ tmp ^ ")"))
  | RArray (el, _) ->
      let v = expr_val ctx obj in
      (match class_of_rty el with
       | Some pm -> cast_to_owner pm v
       | None -> cast_to_owner owner v)
  | _ -> fail "UPLCXX-E4060" obj.at "method call on non-class object"

and convert_arg (ctx : ctx) (param_ty : rty) (is_ref : bool) (e : expr) : string =
  let st = ctx.st in
  if is_ref then begin
    (* param_ty is RPtr pointee *)
    match param_ty with
    | RPtr pointee ->
        let aty = (try !typeof_fwd ctx e with _ -> pointee) in
        if aty = pointee then begin
          if is_simple_lvalue e || is_ref_returning ctx e then fst (expr_addr ctx e)
          else begin
            let tmp = materialize ctx e in
            "(&" ^ tmp ^ ")"
          end
        end else
          (match class_of_rty aty, class_of_rty pointee with
           | Some am, Some pm when is_base_of st am pm ->
               let (addr, _) = expr_addr ctx e in
               let off = base_offset st am pm in
               if off = 0 then "(" ^ ctype_of st param_ty ^ ")(" ^ addr ^ ")"
               else "((" ^ ctype_of st param_ty ^ ")((char*)(" ^ addr ^ ") + " ^ string_of_int off ^ "))"
           | _, Some pm ->
               (* converting construction into a temporary bound to the ref *)
               let (tmp, _) = materialize_construct ctx e.at (TyNamed [ (pm, []) ]) [ e ] in
               "(&" ^ tmp ^ ")"
           | _ ->
               let (addr, _) = expr_addr ctx e in
               "(" ^ ctype_of st param_ty ^ ")(" ^ addr ^ ")")
    | _ -> fst (expr_addr ctx e)
  end else begin
    (match e.e with
     | ELambda lam ->
         (match param_ty with
          | RPtr (RFn _) | RFn _ -> !lambda_fnptr_fwd ctx lam e.at
          | _ -> expr_val ctx e)
     | _ ->
         let aty = (try !typeof_fwd ctx e with _ -> RInt (32, true)) in
         match param_ty, aty with
    | RStruct pm, RInt _ ->
        (* converting constructor *)
        let tmp = (match materialize_construct ctx e.at (TyNamed [ (pm, []) ]) [ e ] with (t, _) -> t) in
        tmp
    | RStruct pm, RStruct am when am <> pm ->
        if is_base_of st am pm then begin
          let (addr, _) = expr_addr ctx e in
          "(*" ^ adjust_cast_text st (RPtr (RStruct pm)) am pm addr ^ ")"
        end else
          (match materialize_construct ctx e.at (TyNamed [ (pm, []) ]) [ e ] with (t, _) -> t)
    | RPtr (RStruct pm), RStruct am ->
        let (addr, _) = expr_addr ctx e in
        adjust_cast_text st param_ty am pm addr
    | RPtr (RStruct pm), RPtr (RStruct am) when am <> pm ->
        adjust_cast_text st param_ty am pm (expr_val ctx e)
    | _, (RStruct am | RUnion am) ->
        (* conversion operator to a non-class parameter *)
        (match find_conversion_op st am param_ty with
         | Some m ->
             let c = cand_of_method m am in
             let call0 = lower_call_text ctx e.at c (Some e) [] in
             let call = if c.fc_ret_is_ref then "(*(" ^ call0 ^ "))" else call0 in
             if m.cm_ret = param_ty then call
             else "(" ^ ctype_of st param_ty ^ ")(" ^ call ^ ")"
         | None -> expr_val ctx e)
    | _, _ -> expr_val ctx e)
  end

and check_access (ctx : ctx) (at : loc) (owner : string) (access : [ `Public | `Private | `Protected ]) (what : string) : unit =
  let st = ctx.st in
  (* friend class: the enclosing class of the current method is named
     in [owner]'s [friend class X;] declarations *)
  let friend_class () =
    match ctx.cur_class with
    | None -> false
    | Some cm ->
        if cm = owner then false else
        (try
           let oc = get_class st owner in
           let cur = get_class st cm in
           List.exists (fun fq ->
             qual_key fq = qual_key cur.cl_cd.cqual
             || sanitize (qual_string fq) = cm
             || (List.length fq = 1 && fst (List.hd fq) = cur.cl_short)) oc.cl_cd.cfriends
         with _ -> false) in
  (* friend function: this free function was declared [friend] in owner *)
  let friend_fn () =
    match ctx.friend_of with
    | None -> false
    | Some fq ->
        (try
           let oc = get_class st owner in
           qual_string oc.cl_cd.cqual = fq || sanitize fq = owner
         with _ -> false) in
  match access with
  | `Public -> ()
  | `Private ->
      if ctx.cur_class <> Some owner && not (friend_class ()) && not (friend_fn ()) then begin
        if timing_enabled then
          Printf.eprintf "[uplcxx-timing] access denied: cur=%s owner=%s friends=%s friend_of=%s\n%!"
            (Option.value ~default:"<none>" ctx.cur_class) owner
            (try String.concat "," (List.map qual_string (get_class st owner).cl_cd.cfriends) with _ -> "?")
            (Option.value ~default:"<none>" ctx.friend_of);
        fail "UPLCXX-E4300" at ("private member '" ^ what ^ "' accessed from outside class " ^ owner)
      end
  | `Protected ->
      (match ctx.cur_class with
       | Some cm when cm = owner || is_base_of ctx.st cm owner -> ()
       | _ when friend_class () || friend_fn () -> ()
       | _ -> fail "UPLCXX-E4301" at ("protected member '" ^ what ^ "' accessed outside derived class of " ^ owner))

and lower_call_text (ctx : ctx) (at : loc) (c : fn_cand) (this_expr : expr option) (args : expr list) : string =
  let st = ctx.st in
  if c.fc_fd.fflags.fl_deleted then
    fail "UPLCXX-E4061" at ("call to deleted function '" ^ c.fc_mangled ^ "'");
  let total = List.length c.fc_params in
  let given = List.length args in
  if given > total && not c.fc_variadic then fail "UPLCXX-E4062" at "too many arguments in call";
  let named_given = min given total in
  let full_args : expr list =
    (List.filteri (fun i _ -> i < named_given) args)
    @ List.map (fun (_, _, _, d) ->
      match d with Some e -> e | None -> fail "UPLCXX-E4062" at "missing argument with no default") (list_sub_list c.fc_params named_given total) in
  let extra_args = List.filteri (fun i _ -> i >= total) args in
  let arg_texts =
    (List.map2 (fun e (_, pt, is_ref, _) -> convert_arg ctx pt is_ref e) full_args c.fc_params)
    @ List.map (expr_val ctx) extra_args in
  match c.fc_owner with
  | None -> c.fc_mangled ^ "(" ^ String.concat ", " arg_texts ^ ")"
  | Some owner ->
      check_access ctx at owner c.fc_fd.faccess c.fc_fd.fname;
      if c.fc_fd.fflags.fl_static then
        c.fc_mangled ^ "(" ^ String.concat ", " arg_texts ^ ")"
      else begin
        let obj =
          match this_expr with
          | Some o -> o
          | None -> fail "UPLCXX-E4063" at "member call without object" in
        let optr = object_ptr ctx obj owner in
        let all_args = optr :: arg_texts in
        (* dispatch through the declaring owner's vtable layout; the
           dynamic class's primary/secondary vtable for that owner is
           stored in the owner subobject's vptr slot *)
        let slot_in_owner =
          let oc = get_class st owner in
          let rec find i = function
            | [] -> None
            | k :: rest -> if k = c.fc_key then Some i else find (i + 1) rest in
          find 0 oc.cl_vtable in
        let is_virtual = c.fc_fd.fflags.fl_virtual && slot_in_owner <> None in
        if is_virtual then begin
          let slot = Option.get slot_in_owner in
          "(((" ^ vptr_text_of_ptr st ("(" ^ optr ^ ")") owner ^ ")[" ^ string_of_int slot ^ "])("
          ^ String.concat ", " all_args ^ "))"
        end else
          c.fc_mangled ^ "(" ^ String.concat ", " all_args ^ ")"
      end

and lower_call (ctx : ctx) (e : expr) : string =
  let st = ctx.st in
  match e.e with
  | ECall (callee, args) ->
      (* explicit destructor call p->~T() *)
      (match callee.e with
       | EField (obj, fname, _) when String.starts_with ~prefix:"~" fname ->
           let bt = !typeof_fwd ctx obj in
           let cm = match pointee_class bt with Some m -> m | None -> fail "UPLCXX-E4070" e.at "explicit destructor on non-class" in
           let _ = cm in
           let dtor = find_dtor st cm in
           (match dtor with
            | Some d -> args |> ignore; d.cm_mangled ^ "(" ^ object_ptr ctx obj cm ^ ")"
            | None -> fail "UPLCXX-E4070" e.at "no destructor")
       | _ ->
           (try
              let target = resolve_call ctx e.at callee args in
              (match target with
               | TBuiltinCall name ->
                   if String.starts_with ~prefix:"__builtin_bswap" name then begin
                     (* exact unsigned byte swap at 16/32/64 bits: cast
                        to the unsigned width first (truncation/masking),
                        then OR the reversed bytes *)
                     let bits =
                       match name with
                       | "__builtin_bswap16" -> 16
                       | "__builtin_bswap64" -> 64
                       | _ -> 32 in
                     let ut = "uint" ^ string_of_int bits ^ "_t" in
                     (match args with
                      | [ a ] ->
                          let av = materialize ctx a in
                          let x = "((" ^ ut ^ ")(" ^ av ^ "))" in
                          let byte i =
                            let sh = string_of_int (8 * i) in
                            let dsh = string_of_int (bits - 8 - 8 * i) in
                            "(((" ^ x ^ " >> " ^ sh ^ ") & 0xffu) << " ^ dsh ^ ")" in
                          let rec bytes i acc =
                            if i >= bits / 8 then acc else bytes (i + 1) (acc ^ " | " ^ byte i) in
                          (match bits / 8 with
                           | 0 -> "0"
                           | 1 -> "((" ^ ut ^ ")(" ^ byte 0 ^ "))"
                           | _ -> "((" ^ ut ^ ")(" ^ byte 0 ^ bytes 1 "" ^ "))")
                      | _ -> fail "UPLCXX-E4071" e.at (name ^ " requires exactly one argument"))
                   end else if name = "__builtin_va_arg" then begin
                     (match args with
                      | [ ap; { e = ECast (_, ty, _); _ } ] ->
                          let (ty', _) = strip_ref_ty ty in
                          let rt = resolve_ty st ctx.cur_subst e.at ty' in
                          "__builtin_va_arg(" ^ expr_val ctx ap ^ ", " ^ ctype_of st rt ^ ")"
                      | [ ap; other ] ->
                          "__builtin_va_arg(" ^ expr_val ctx ap ^ ", " ^ expr_val ctx other ^ ")"
                      | _ -> fail "UPLCXX-E4071" e.at "__builtin_va_arg requires (ap, type)")
                   end else begin
                     let arg_texts = List.map (expr_val ctx) args in
                     let emit_name =
                       match name with
                       | "stricmp" | "_stricmp" | "strcasecmp" -> "__uplcxx_stricmp"
                       | "strncasecmp" | "_strnicmp" -> "__uplcxx_strncasecmp"
                       | "strdup" -> "__uplcxx_strdup"
                       | _ -> name in
                     emit_name ^ "(" ^ String.concat ", " arg_texts ^ ")"
                   end
               | TCall (c, this_expr, virt_flag) ->
                   let _ = virt_flag in
                   let call = lower_call_text ctx e.at c this_expr args in
                   if c.fc_ret_is_ref then "(*(" ^ call ^ "))" else call)
            with Lower_error _ ->
              (* qualified class name as functional cast: physics::Vec() *)
              let qual_tmp =
                match callee.e with
                | EQual q ->
                    (try
                       (match resolve_ty st ctx.cur_subst e.at (TyNamed q) with
                        | RStruct _ | RUnion _ ->
                            let (tmp, _) = materialize_construct ctx e.at (TyNamed q) args in
                            Some tmp
                        | _ -> None)
                     with Lower_error _ -> None)
                | _ -> None in
              (match qual_tmp with
               | Some tmp -> tmp
               | None ->
              (* fn-pointer or closure-object call *)
              let ct = (try !typeof_fwd ctx callee with _ -> RVoid) in
              (match ct with
               | RStruct cm | RUnion cm ->
                   (match List.find_opt (fun m -> m.cm_fd.fname = "operator()") (find_method st cm "operator()" |> List.map fst) with
                    | Some m ->
                        let c = cand_of_method m cm in
                        let call = lower_call_text ctx e.at c (Some callee) args in
                        if c.fc_ret_is_ref then "(*(" ^ call ^ "))" else call
                    | None -> fail "UPLCXX-E4071" e.at "call target is not callable")
               | RFn _ | RPtr _ ->
                   let fv = expr_val ctx callee in
                   let arg_texts = List.map (expr_val ctx) args in
                   "(" ^ fv ^ ")(" ^ String.concat ", " arg_texts ^ ")"
               | _ -> fail "UPLCXX-E4071" e.at "unsupported call target"))))
  | _ -> fail "UPLCXX-E4072" e.at "not a call"

and lower_incdec (ctx : ctx) (e : expr) : string =
  match e.e with
  | EIncDec (a, delta, postfix) ->
      let at' = (try !typeof_fwd ctx a with _ -> RInt (32, true)) in
      (match class_of_rty at' with
       | Some cm ->
           let opname = if delta > 0 then "operator++" else "operator--" in
           (match List.find_opt (fun m -> m.cm_fd.fname = opname) (find_method ctx.st cm opname |> List.map fst) with
            | Some m ->
                let c = cand_of_method m cm in
                let old_tmp =
                  if postfix then Some (materialize ctx a) else None in
                let _ = old_tmp in
                if postfix then begin
                  let snap = materialize ctx a in
                  (* materialize copies value; then apply op on original *)
                  let extra_args =
                    if List.length c.fc_params >= 1 then [ { e = EInt (Z.zero, "0"); at = e.at } ] else [] in
                  let call = lower_call_text ctx e.at c (Some a) extra_args in
                  ignore call;
                  (* snapshot var holds old value as struct copy: return it.
                     Note the operator call was emitted only as text above;
                     materialise the call as a statement via pre. *)
                  emit_pre ctx (call ^ ";");
                  snap
                end else begin
                  let extra_args =
                    if List.length c.fc_params >= 1 then [ { e = EInt (Z.zero, "0"); at = e.at } ] else [] in
                  let call = lower_call_text ctx e.at c (Some a) extra_args in
                  if c.fc_ret_is_ref then "(*(" ^ call ^ "))" else call
                end
            | None -> fail "UPLCXX-E4080" e.at "no operator++/operator-- for class")
       | None ->
           let v = expr_val ctx a in
           let op = if delta > 0 then "++" else "--" in
           if postfix then "((" ^ v ^ ")" ^ op ^ ")" else "(" ^ op ^ "(" ^ v ^ "))")
  | _ -> fail "UPLCXX-E4080" e.at "not ++/--"

and lower_binary (ctx : ctx) (e : expr) (op : string) (a : expr) (b : expr) : string =
  let st = ctx.st in
  let at' = (try !typeof_fwd ctx a with _ -> RInt (32, true)) in
  let bt' = (try !typeof_fwd ctx b with _ -> RInt (32, true)) in
  let opname = "operator" ^ op in
  let try_member obj other =
    match class_of_rty (!typeof_fwd ctx obj) with
    | Some cm ->
        let pairs = find_method st cm opname in
        let cands = List.map (fun (m, owner) -> cand_of_method m owner) pairs in
        (match pick_overload ctx e.at cands [ !typeof_fwd ctx other ] opname with
         | Some c ->
             (try
                let call = lower_call_text ctx e.at c (Some obj) [ other ] in
                Some (if c.fc_ret_is_ref then "(*(" ^ call ^ "))" else call)
              with Lower_error _ -> None)
         | None -> None)
    | None -> None in
  let try_free x y =
    let cands = free_cands_for ctx opname in
    match pick_overload ctx e.at cands [ !typeof_fwd ctx x; !typeof_fwd ctx y ] opname with
    | Some c ->
        let call = lower_call_text ctx e.at c None [ x; y ] in
        if c.fc_ret_is_ref then "(*(" ^ call ^ "))" else call
    | None -> fail "UPLCXX-E4090" e.at ("no operator " ^ op ^ " found") in
  let try_conv obj other =
    match class_of_rty (!typeof_fwd ctx obj) with
    | Some cm ->
        let ot = !typeof_fwd ctx other in
        (match find_conversion_op st cm ot with
         | Some m ->
             let c = cand_of_method m cm in
             let call0 = lower_call_text ctx e.at c (Some obj) [] in
             let call = if c.fc_ret_is_ref then "(*(" ^ call0 ^ "))" else call0 in
             if m.cm_ret = ot then Some call
             else Some ("(" ^ ctype_of st ot ^ ")(" ^ call ^ ")")
         | None -> None)
    | None -> None in
  (* &&/|| with class operands and no user-defined operator: convert
     each operand to bool (short-circuit preserved by the C text) *)
  let logical_no_user_op =
    (op = "&&" || op = "||")
    && (is_class_rty at' || is_class_rty bt')
    && (match class_of_rty at' with Some cm -> find_method st cm opname = [] | None -> true)
    && free_cands_for ctx opname = [] in
  if logical_no_user_op then
    "((" ^ truthy_text ctx a ^ ") " ^ op ^ " (" ^ truthy_text ctx b ^ "))"
  else if is_class_rty at' then
    (match try_member a b with
     | Some t -> t
     | None ->
         (try try_free a b
          with Lower_error _ ->
            (match try_conv a b with
             | Some cv -> "((" ^ cv ^ ") " ^ op ^ " (" ^ expr_val ctx b ^ "))"
             | None -> fail "UPLCXX-E4090" e.at ("no operator " ^ op ^ " found"))))
  else if is_class_rty bt' then
    (try try_free a b
     with Lower_error _ ->
       (match try_member b a with
        | Some t -> t
        | None ->
            (match try_conv b a with
             | Some cv -> "((" ^ expr_val ctx a ^ ") " ^ op ^ " (" ^ cv ^ "))"
             | None -> fail "UPLCXX-E4090" e.at ("no operator " ^ op ^ " found"))))
  else begin
    let av = expr_val ctx a and bv = expr_val ctx b in
    "((" ^ av ^ ") " ^ op ^ " (" ^ bv ^ "))"
  end

and truthy_text (ctx : ctx) (e : expr) : string =
  (* condition context: class operands convert via operator bool (or any
     conversion to an arithmetic/pointer type) before testing *)
  let st = ctx.st in
  match (try class_of_rty (!typeof_fwd ctx e) with _ -> None) with
  | Some cm ->
      (match find_conversion_op st cm RBool with
       | Some m ->
           let c = cand_of_method m cm in
           let call0 = lower_call_text ctx e.at c (Some e) [] in
           if c.fc_ret_is_ref then "(*(" ^ call0 ^ "))" else call0
       | None -> expr_val ctx e)
  | None -> expr_val ctx e

and lower_assign (ctx : ctx) (at : loc) (op : string) (lhs : expr) (rhs : expr) : string =
  let st = ctx.st in
  let lt = (try !typeof_fwd ctx lhs with _ -> RInt (32, true)) in
  (* bitfield targets cannot be addressed: assign through the lvalue text *)
  (match bitfield_field_of ctx lhs with
   | Some f ->
       (match direct_lvalue_text ctx lhs with
        | Some lv ->
            let rv = convert_arg ctx f.cf_ty false rhs in
            if op = "=" then "((" ^ lv ^ ") = (" ^ rv ^ "))"
            else "((" ^ lv ^ ") " ^ op ^ " (" ^ rv ^ "))"
        | None -> fail "UPLCXX-E4092" at "cannot assign to this bitfield")
   | None ->
       (match class_of_rty lt with
  | Some cm ->
      let opname = if op = "=" then "operator=" else "operator" ^ op in
      let pairs = find_method st cm opname in
      let cands = List.map (fun (m, owner) -> cand_of_method m owner) pairs in
      (match pick_overload ctx at cands [ (try !typeof_fwd ctx rhs with _ -> RInt (32, true)) ] opname with
       | Some c ->
           if c.fc_fd.fflags.fl_deleted then fail "UPLCXX-E4091" at "assignment to deleted operator="
           else begin
             let call = lower_call_text ctx at c (Some lhs) [ rhs ] in
             if c.fc_ret_is_ref then "(*(" ^ call ^ "))" else call
           end
       | None ->
           if op = "=" then begin
             let (addr, _) = expr_addr ctx lhs in
             "((*(" ^ addr ^ ")) = (" ^ expr_val ctx rhs ^ "))"
           end else if op = "+=" || op = "-=" then begin
             let base_op = String.sub op 0 1 in
             let sum = lower_binary ctx { e = EBinary (base_op, lhs, rhs); at } base_op lhs rhs in
             let (addr, _) = expr_addr ctx lhs in
             "((*(" ^ addr ^ ")) = (" ^ sum ^ "))"
           end else fail "UPLCXX-E4091" at ("no " ^ opname ^ " for class " ^ cm))
  | None ->
      let (addr, _) = expr_addr ctx lhs in
      let rv = if op = "=" then convert_arg ctx lt false rhs else expr_val ctx rhs in
      if op = "=" then "((*(" ^ addr ^ ")) = (" ^ rv ^ "))"
      else "((*(" ^ addr ^ ")) " ^ op ^ " (" ^ rv ^ "))"))

and lower_cast (ctx : ctx) (kind : string) (ty : ty) (a : expr) (at : loc) : string =
  let st = ctx.st in
  ignore kind;
  let (ty', _) = strip_ref_ty ty in
  let target = resolve_ty st ctx.cur_subst at ty' in
  let source = (try !typeof_fwd ctx a with _ -> RInt (32, true)) in
  match target with
  | RStruct pm | RUnion pm ->
      (match class_of_rty source with
       | Some am when is_base_of st am pm || is_base_of st pm am ->
           let tmp, _ = materialize_construct ctx at (TyNamed [ (pm, []) ]) [ a ] in
           tmp
       | _ ->
           let tmp, _ = materialize_construct ctx at (TyNamed [ (pm, []) ]) [ a ] in
           tmp)
  | RPtr (RStruct pm) ->
      (match pointee_class source with
       | Some am ->
           let txt =
             if (match source with RPtr _ -> true | _ -> false) then expr_val ctx a
             else fst (expr_addr ctx a) in
           adjust_cast_text st target am pm txt
       | None -> "(" ^ ctype_of st target ^ ")(" ^ expr_val ctx a ^ ")")
  | RPtr _ ->
      "(" ^ ctype_of st target ^ ")(" ^ expr_val ctx a ^ ")"
  | RVoid -> "(void)(" ^ expr_val ctx a ^ ")"
  | _ ->
      (match class_of_rty source with
       | Some am ->
           (* conversion operator (exact, or convertible then cast) *)
           (match find_conversion_op st am target with
            | Some m ->
                let c = cand_of_method m am in
                let call0 = lower_call_text ctx at c (Some a) [] in
                let call = if c.fc_ret_is_ref then "(*(" ^ call0 ^ "))" else call0 in
                if m.cm_ret = target then call
                else "(" ^ ctype_of st target ^ ")(" ^ call ^ ")"
            | None -> fail "UPLCXX-E4095" at "cast from class type to arithmetic without conversion operator")
       | None -> "(" ^ ctype_of st target ^ ")(" ^ expr_val ctx a ^ ")")

(* ---------- construction ---------- *)

and materialize_construct (ctx : ctx) (at : loc) (ty : ty) (args : expr list) : string * rty =
  let st = ctx.st in
  let (ty', _) = strip_ref_ty ty in
  let rt = resolve_ty st ctx.cur_subst at ty' in
  (* Cycle guard: mutual converting constructors (A(B), B(A)) must
     fail crisply instead of recursing through convert_arg forever. *)
  let guard_key =
    rty_to_string rt ^ "(" ^ String.concat "," (List.map (fun a ->
      rty_to_string (try !typeof_fwd ctx a with _ -> RInt (32, true))) args) ^ ")" in
  if args <> [] && Hashtbl.mem st.construct_active guard_key then
    fail "UPLCXX-E4096" at ("cyclic converting constructor for " ^ rty_to_string rt)
  else begin
    if args <> [] then Hashtbl.replace st.construct_active guard_key ();
    (try
       materialize_construct_body ctx at rt args
     with exn ->
       Hashtbl.remove st.construct_active guard_key;
       raise exn)
  end

and materialize_construct_body (ctx : ctx) (at : loc) (rt : rty) (args : expr list) : string * rty =
  let st = ctx.st in
  let guard_key =
    rty_to_string rt ^ "(" ^ String.concat "," (List.map (fun a ->
      rty_to_string (try !typeof_fwd ctx a with _ -> RInt (32, true))) args) ^ ")" in
  Fun.protect ~finally:(fun () -> Hashtbl.remove st.construct_active guard_key)
    (fun () ->
  (match rt with
   | RStruct cm | RUnion cm ->
       let tmp = fresh_tmp ctx "__tmp" in
       emit_pre ctx (ctype_decl_of st rt tmp ^ ";");
       emit_pre ctx (construct_into_text ctx ("(&" ^ tmp ^ ")") cm (Direct args));
       emit_post ctx (destroy_text st rt ("(&" ^ tmp ^ ")") None);
       (tmp, rt)
   | RArray (el, _) ->
       let tmp = fresh_tmp ctx "__tmp" in
       emit_pre ctx (ctype_decl_of st rt tmp ^ ";");
       List.iteri (fun i a ->
         emit_pre ctx (tmp ^ "[" ^ string_of_int i ^ "] = " ^ expr_val ctx a ^ ";")) args;
       ignore el;
       (tmp, rt)
   | _ ->
       let tmp = fresh_tmp ctx "__tmp" in
       emit_pre ctx (ctype_decl_of st rt tmp ^ ";");
       (match args with
        | [] -> emit_pre ctx (tmp ^ " = 0;")
        | [ a ] -> emit_pre ctx (tmp ^ " = " ^ expr_val ctx a ^ ";")
        | _ -> emit_pre ctx (tmp ^ " = " ^ expr_val ctx (List.hd args) ^ ";"));
       (tmp, rt)))

and construct_into_text (ctx : ctx) (addr : string) (cm : string) (mode : construct_mode) : string =
  let st = ctx.st in
  let c = get_class st cm in
  ignore c;
  match mode with
  | DefaultCtor ->
      let ctors = find_ctor st cm in
      let cand =
        match List.find_opt (fun m -> List.length m.cm_params = 0) ctors with
        | Some m -> Some (cand_of_method m cm)
        | None ->
            let with_defaults = List.filter (fun m -> List.for_all (fun (_, _, _, d) -> d <> None) m.cm_params) ctors in
            (match with_defaults with m :: _ -> Some (cand_of_method m cm) | [] -> None) in
      (match cand with
       | Some cd ->
           if cd.fc_fd.fflags.fl_deleted then fail "UPLCXX-E4100" dummy_loc ("default constructor of " ^ cm ^ " is deleted")
           else cd.fc_mangled ^ "((" ^ ctype_of st (RStruct cm) ^ "*)(" ^ addr ^ "));"
       | None ->
           if List.exists (fun m -> not m.cm_synthesized) ctors then
             fail "UPLCXX-E4100" dummy_loc ("no default constructor for " ^ cm)
           else "{ /* no default ctor: zero */ }")
  | Direct args ->
      let ctors = find_ctor st cm in
      let cands = List.map (fun m -> cand_of_method m cm) ctors in
      let arg_tys = List.map (fun a -> (try !typeof_fwd ctx a with _ -> RInt (32, true))) args in
      (match pick_overload ctx dummy_loc cands arg_tys ("ctor of " ^ cm) with
       | Some cd ->
           check_access ctx dummy_loc cm cd.fc_fd.faccess cm;
           if cd.fc_fd.fflags.fl_deleted then fail "UPLCXX-E4101" dummy_loc ("constructor of " ^ cm ^ " is deleted")
           else begin
             let arg_texts_full =
               let total = List.length cd.fc_params in
               let given = List.length args in
               let full = args @ List.map (fun (_, _, _, d) ->
                 match d with Some e -> e | None -> fail "UPLCXX-E4101" dummy_loc "missing constructor argument") (list_sub_list cd.fc_params given total) in
               List.map2 (fun e (_, pt, is_ref, _) -> convert_arg ctx pt is_ref e) full cd.fc_params in
             cd.fc_mangled ^ "((" ^ ctype_of st (RStruct cm) ^ "*)(" ^ addr ^ ")" ^ (match arg_texts_full with [] -> "" | _ -> ", " ^ String.concat ", " arg_texts_full) ^ ");"
           end
       | None ->
           let has_user_ctor = List.exists (fun m -> not m.cm_synthesized) ctors in
           if not has_user_ctor then
             (* C++17 aggregate: no user-declared constructor, so
                [T{e1, ...}] / [T(e1, ...)] list-initializes the fields
                positionally instead of calling a constructor *)
             (match args with
              | [ single ]
                when (let t = try !typeof_fwd ctx single with _ -> RVoid in t = RStruct cm || t = RUnion cm) ->
                  construct_into_text ctx addr cm (CopyFrom single)
              | _ -> construct_into_text ctx addr cm (BraceInit args))
           else
             (match args with
              | [ single ] when is_class_rty (try !typeof_fwd ctx single with _ -> RVoid) ->
                  construct_into_text ctx addr cm (CopyFrom single)
              | [] -> construct_into_text ctx addr cm DefaultCtor
              | _ -> fail "UPLCXX-E4101" dummy_loc ("no matching constructor for " ^ cm)))
  | CopyFrom src ->
      let ctors = find_ctor st cm in
      let copy_cands =
        List.filter (fun m ->
          match m.cm_params with
          | [ (_, RPtr (RStruct pm), _, _) ] -> pm = cm || is_base_of st cm pm
          | [ (_, RStruct pm, _, _) ] -> pm = cm
          | _ -> false) ctors in
      (match copy_cands with
       | m :: _ ->
           let cd = cand_of_method m cm in
           if cd.fc_fd.fflags.fl_deleted then fail "UPLCXX-E4102" dummy_loc ("copy constructor of " ^ cm ^ " is deleted")
           else begin
             let src_addr =
               if is_simple_lvalue src || is_ref_returning ctx src then fst (expr_addr ctx src)
               else begin
                 let tmp = materialize ctx src in
                 "(&" ^ tmp ^ ")"
               end in
             cd.fc_mangled ^ "((" ^ ctype_of st (RStruct cm) ^ "*)(" ^ addr ^ "), (" ^ src_addr ^ "));"
           end
       | [] ->
           (* no user copy/move ctor: synthesized memberwise copy thunk
              (works for classes without a default constructor too) *)
           let src_addr =
             if is_simple_lvalue src || is_ref_returning ctx src then fst (expr_addr ctx src)
             else begin
               let tmp = materialize ctx src in
               "(&" ^ tmp ^ ")"
             end in
           let helper = synth_copy_helper st cm in
           helper ^ "((struct " ^ cm ^ "*)(" ^ addr ^ "), (" ^ src_addr ^ "));")
  | BraceInit items ->
      let ctors = find_ctor st cm in
      let cands = List.map (fun m -> cand_of_method m cm) ctors in
      let arg_tys = List.map (fun a -> (try !typeof_fwd ctx a with _ -> RInt (32, true))) items in
      (match pick_overload ctx dummy_loc cands arg_tys ("brace-init of " ^ cm) with
       | Some cd when not (List.exists (fun m -> m.cm_synthesized) ctors) ->
           ignore cd;
           construct_into_text ctx addr cm (Direct items)
       | _ when List.exists (fun m -> not m.cm_synthesized) ctors ->
           (* user-declared constructors exist but none matches: a class
              with user constructors is not an aggregate in C++17 *)
           fail "UPLCXX-E4101" dummy_loc ("no matching constructor for " ^ cm)
       | _ ->
           (* aggregate: zero, then positional field init; omitted
              trailing fields take their default member initializer
              (or stay zero) *)
           let parts = ref [ "memset((" ^ addr ^ "), 0, sizeof(" ^ ctype_of st (RStruct cm) ^ "));" ] in
           let init_field f item =
             let faddr = "((" ^ ctype_of st (RStruct cm) ^ "*)(" ^ addr ^ "))->" ^ f.cf_name in
             (match class_of_rty f.cf_ty with
              | Some fm ->
                  let mode : construct_mode =
                    match item.e with
                    | EInitList sub -> BraceInit sub
                    | EConstruct (_, a) -> Direct a
                    | _ -> CopyFrom item in
                  parts := !parts @ [ construct_into_text ctx ("(&(" ^ faddr ^ "))") fm mode ]
              | None ->
                  parts := !parts @ [ "((" ^ faddr ^ ") = (" ^ expr_val ctx item ^ "));" ]) in
           List.iteri (fun i f ->
             if i < List.length items then init_field f (List.nth items i)
             else (match f.cf_init with
                   | Some e -> init_field f e
                   | None -> ())) c.cl_fields;
           "{ " ^ String.concat " " !parts ^ " }")

(* ---------- new / delete ---------- *)

(* Class-specific allocation functions, found through the class scope
   (including bases), preferring sized delete over unsized. *)
let class_op_cands (st : state) (cm : string) (name : string) : cmethod_c list =
  let seen = Hashtbl.create 8 in
  List.filter (fun m ->
    if Hashtbl.mem seen m.cm_mangled then false
    else (Hashtbl.replace seen m.cm_mangled (); true))
    (List.map fst (find_method st cm name))

let class_op_new_for (st : state) (cm : string) (want_params : int) : cmethod_c option =
  List.find_opt (fun m -> List.length m.cm_params = want_params)
    (class_op_cands st cm "operator new")

let class_op_delete_for (st : state) (cm : string) (array : bool) : cmethod_c option =
  let name = if array then "operator delete[]" else "operator delete" in
  let cands = class_op_cands st cm name in
  (match List.find_opt (fun m -> List.length m.cm_params = 2) cands with
   | Some m -> Some m
   | None -> List.find_opt (fun m -> List.length m.cm_params = 1) cands)

let dealloc_text_for (st : state) (cm : string) (array : bool) (ptr_txt : string)
    (size_txt : string) : string =
  match class_op_delete_for st cm array with
  | Some m when List.length m.cm_params = 2 ->
      m.cm_mangled ^ "((void*)(" ^ ptr_txt ^ "), " ^ size_txt ^ ")"
  | Some m -> m.cm_mangled ^ "((void*)(" ^ ptr_txt ^ "))"
  | None -> "free((void*)(" ^ ptr_txt ^ "))"

let is_nothrow_place (e : expr) : bool =
  match e.e with
  | EQual q -> String.concat "::" (List.map fst q) = "std::nothrow"
  | EName n -> n = "nothrow"
  | _ -> false

let rec lower_new (ctx : ctx) (nw : new_info) (at : loc) : string =
  let st = ctx.st in
  let elem_ty_ast =
    match nw.nw_ty with
    | TyArray (t, _) -> t
    | t -> t in
  let (elem_ast, _) = strip_ref_ty elem_ty_ast in
  let elem_rt = resolve_ty st ctx.cur_subst at elem_ast in
  let placement =
    match nw.nw_placement with
    | Some p when not (is_nothrow_place p) -> Some p
    | _ -> None in
  match nw.nw_count with
  | Some cnt ->
      (match placement with
       | Some pl ->
           (* placement array new: default-construct each element at
              buf + i * sizeof(T) for i in 0..n-1 and return the buffer
              pointer cast to T-star *)
           let nvar = fresh_tmp ctx "__uplcxx_n" in
           let pvar = fresh_tmp ctx "__uplcxx_placearr" in
           emit_pre ctx ("uint32_t " ^ nvar ^ " = " ^ expr_val ctx cnt ^ ";");
           let pv = expr_val ctx pl in
           let pv =
             (match class_of_rty elem_rt with
              | Some cm ->
                  (match class_op_new_for st cm 2 with
                   | Some m -> m.cm_mangled ^ "(((" ^ nvar ^ ") * " ^ string_of_int (lp64_size_of st elem_rt) ^ "), " ^ pv ^ ")"
                   | None -> pv)
              | None -> pv) in
           emit_pre ctx (ctype_decl_of st (RPtr elem_rt) pvar ^ " = (" ^ ctype_of st (RPtr elem_rt) ^ ")(" ^ pv ^ ");");
           (match class_of_rty elem_rt with
            | Some cm ->
                (match nw.nw_args with
                 | Some (_ :: _) -> fail "UPLCXX-E4111" at "placement array new with constructor arguments is unsupported"
                 | _ ->
                     let ivar = fresh_tmp ctx "__uplcxx_i" in
                     emit_pre ctx ("{ uint32_t " ^ ivar ^ "; for(" ^ ivar ^ " = 0; " ^ ivar ^ " < " ^ nvar ^ "; ++" ^ ivar ^ ") " ^ construct_into_text ctx ("(" ^ pvar ^ " + " ^ ivar ^ ")") cm DefaultCtor ^ " }");
                     pvar)
            | None ->
                (match nw.nw_args with
                 | Some [] ->
                     let ivar = fresh_tmp ctx "__uplcxx_i" in
                     emit_pre ctx ("{ uint32_t " ^ ivar ^ "; for(" ^ ivar ^ " = 0; " ^ ivar ^ " < " ^ nvar ^ "; ++" ^ ivar ^ ") " ^ pvar ^ "[" ^ ivar ^ "] = 0; }")
                 | _ -> ());
                pvar)
       | None ->
           let nvar = fresh_tmp ctx "__uplcxx_n" in
           let rawvar = fresh_tmp ctx "__uplcxx_raw" in
           let pvar = fresh_tmp ctx "__uplcxx_arr" in
           emit_pre ctx ("uint32_t " ^ nvar ^ " = " ^ expr_val ctx cnt ^ ";");
           emit_pre ctx ("char* " ^ rawvar ^ " = (char*)malloc(sizeof(uint32_t) + (" ^ nvar ^ ") * sizeof(" ^ ctype_of st elem_rt ^ "));");
           emit_pre ctx ("*((uint32_t*)" ^ rawvar ^ ") = " ^ nvar ^ ";");
           emit_pre ctx (ctype_decl_of st (RPtr elem_rt) pvar ^ " = (" ^ ctype_of st (RPtr elem_rt) ^ ")(" ^ rawvar ^ " + sizeof(uint32_t));");
           (match class_of_rty elem_rt with
            | Some cm ->
                let ctor_args = match nw.nw_args with Some a -> a | None -> [] in
                if ctor_args <> [] then fail "UPLCXX-E4111" at "array new with constructor arguments is unsupported";
                let ivar = fresh_tmp ctx "__uplcxx_i" in
                emit_pre ctx ("{ uint32_t " ^ ivar ^ "; for(" ^ ivar ^ " = 0; " ^ ivar ^ " < " ^ nvar ^ "; ++" ^ ivar ^ ") " ^ construct_into_text ctx ("(" ^ pvar ^ " + " ^ ivar ^ ")") cm DefaultCtor ^ " }");
                pvar
            | None ->
                pvar))
  | None ->
      (match placement with
       | Some pl ->
           let pvar = fresh_tmp ctx "__uplcxx_place" in
           let pv = expr_val ctx pl in
           (* class placement operator new(size, ptr) when present *)
           let pv =
             (match class_of_rty elem_rt with
              | Some cm ->
                  (match class_op_new_for st cm 2 with
                   | Some m -> m.cm_mangled ^ "(" ^ string_of_int (lp64_size_of st elem_rt) ^ ", " ^ pv ^ ")"
                   | None -> pv)
              | None -> pv) in
           emit_pre ctx (ctype_decl_of st (RPtr elem_rt) pvar ^ " = (" ^ ctype_of st (RPtr elem_rt) ^ ")(" ^ pv ^ ");");
           (match class_of_rty elem_rt with
            | Some cm ->
                let mode =
                  match nw.nw_args with
                  | None -> DefaultCtor
                  | Some a when nw.nw_brace -> BraceInit a
                  | Some a -> Direct a in
                emit_pre ctx (construct_into_text ctx pvar cm mode);
                pvar
            | None ->
                (match nw.nw_args with
                 | Some [ a ] -> emit_pre ctx ("(*" ^ pvar ^ ") = (" ^ expr_val ctx a ^ ");")
                 | Some _ -> ()
                 | None -> ());
                pvar)
       | None ->
           (match class_of_rty elem_rt with
            | Some cm ->
                let mode : construct_mode option =
                  match nw.nw_args with
                  | None -> None (* default-init: malloc + default ctor if exists *)
                  | Some a when a = [] && not nw.nw_brace -> None
                  | Some a when nw.nw_brace -> Some (BraceInit a)
                  | Some a -> Some (Direct a) in
                let value_init =
                  match nw.nw_args with Some a -> a = [] && not nw.nw_brace | None -> false in
                (match mode with
                 | _ when value_init ->
                     let ctors = find_ctor st cm in
                     if List.exists (fun m -> List.length m.cm_params = 0 && not m.cm_synthesized) ctors then
                       new_helper_call ctx cm DefaultCtor [] at
                     else if List.exists (fun m -> m.cm_synthesized) ctors then
                       new_helper_call ctx cm DefaultCtor [] at
                     else begin
                       let pvar = fresh_tmp ctx "__uplcxx_new" in
                       emit_pre ctx (ctype_decl_of st (RPtr elem_rt) pvar ^ " = (" ^ ctype_of st (RPtr elem_rt) ^ ")calloc(1, sizeof(" ^ ctype_of st elem_rt ^ "));");
                       pvar
                     end
                 | Some mode ->
                     (match mode with
                      | BraceInit _ when not (List.exists (fun m -> not m.cm_synthesized) (find_ctor st cm)) ->
                          (* aggregate new T{...}: allocate + positional
                             field initialization (no constructor to call) *)
                          let pvar = fresh_tmp ctx "__uplcxx_new" in
                          emit_pre ctx (ctype_decl_of st (RPtr elem_rt) pvar ^ " = (" ^ ctype_of st (RPtr elem_rt) ^ ")malloc(sizeof(" ^ ctype_of st elem_rt ^ "));");
                          emit_pre ctx (construct_into_text ctx pvar cm mode);
                          pvar
                      | _ ->
                          new_helper_call ctx cm mode (match nw.nw_args with Some a -> a | None -> []) at)
                 | None ->
                     (* new T without parens: default-initialize *)
                     new_helper_call ctx cm DefaultCtor [] at)
            | None ->
                let pvar = fresh_tmp ctx "__uplcxx_new" in
                let value_init = (match nw.nw_args with Some [] -> true | _ -> false) in
                if value_init then
                  emit_pre ctx (ctype_decl_of st (RPtr elem_rt) pvar ^ " = (" ^ ctype_of st (RPtr elem_rt) ^ ")calloc(1, sizeof(" ^ ctype_of st elem_rt ^ "));")
                else
                  emit_pre ctx (ctype_decl_of st (RPtr elem_rt) pvar ^ " = (" ^ ctype_of st (RPtr elem_rt) ^ ")malloc(sizeof(" ^ ctype_of st elem_rt ^ "));");
                (match nw.nw_args with
                 | Some [ a ] -> emit_pre ctx ("(*" ^ pvar ^ ") = (" ^ expr_val ctx a ^ ");")
                 | Some a when nw.nw_brace && a <> [] -> ()
                 | _ -> ());
                pvar))

and new_helper_call (ctx : ctx) (cm : string) (mode : construct_mode) (_args : expr list) (at : loc) : string =
  let st = ctx.st in
  (* resolve ctor for mode to build helper signature *)
  let ctors = find_ctor st cm in
  let chosen =
    match mode with
    | DefaultCtor ->
        (match List.find_opt (fun m -> List.length m.cm_params = 0) ctors with
         | Some m -> m
         | None -> fail "UPLCXX-E4112" at ("no default constructor for new " ^ cm))
    | Direct args ->
        let cands = List.map (fun m -> cand_of_method m cm) ctors in
        let arg_tys = List.map (fun a -> (try !typeof_fwd ctx a with _ -> RInt (32, true))) args in
        (match pick_overload ctx at cands arg_tys "new" with
         | Some cd -> (match List.find_opt (fun m -> m.cm_mangled = cd.fc_mangled) ctors with Some m -> m | None -> fail "UPLCXX-E4112" at "internal new ctor")
         | None -> fail "UPLCXX-E4112" at ("no matching constructor for new " ^ cm))
    | BraceInit args ->
        let cdummy = Direct args in
        ignore cdummy;
        (match List.find_opt (fun m -> List.length m.cm_params = List.length args) ctors with
         | Some m -> m
         | None -> fail "UPLCXX-E4112" at ("no matching constructor for new " ^ cm))
    | CopyFrom _ -> fail "UPLCXX-E4112" at "bad new mode" in
  let key = "new:" ^ chosen.cm_mangled in
  let helper_name =
    match Hashtbl.find_opt st.helpers key with
    | Some n -> n
    | None ->
        let n = "__uplcxx_new_" ^ sanitize cm ^ "_" ^ string_of_int (Hashtbl.length st.helpers) in
        Hashtbl.replace st.helpers key n;
        let alloc_op = class_op_new_for st cm 1 in
        Hashtbl.replace st.helper_defs n (fun () ->
          let param_decls =
            List.mapi (fun i (_, pt, _, _) -> ctype_decl_of st pt ("__a" ^ string_of_int i)) chosen.cm_params in
            let arg_names = List.mapi (fun i _ -> "__a" ^ string_of_int i) chosen.cm_params in
            let ctor_call =
              chosen.cm_mangled ^ "(__p" ^ (match arg_names with [] -> "" | _ -> ", " ^ String.concat ", " arg_names) ^ ")" in
            let alloc_size =
              max (lp64_size_of st (RStruct cm)) (fst (rty_size_align st (RStruct cm))) in
            let alloc_call =
              (match alloc_op with
               | Some m -> m.cm_mangled ^ "(" ^ string_of_int alloc_size ^ ")"
               | None -> "malloc(" ^ string_of_int alloc_size ^ ")") in
            ctype_of st (RStruct cm) ^ "* " ^ n ^ "(" ^ (match param_decls with [] -> "void" | _ -> String.concat ", " param_decls) ^ ") { " ^ ctype_of st (RStruct cm) ^ "* __p = (" ^ ctype_of st (RStruct cm) ^ "*)(" ^ alloc_call ^ "); " ^ ctor_call ^ "; return __p; }");
        n in
  (* call site: convert given args to chosen ctor params *)
  let given =
    match mode with
    | Direct a -> a
    | BraceInit a -> a
    | _ -> [] in
  let full =
    given @ List.map (fun (_, _, _, d) ->
      match d with Some e -> e | None -> fail "UPLCXX-E4113" at "missing new argument") (list_sub_list chosen.cm_params (List.length given) (List.length chosen.cm_params - List.length given)) in
  let arg_texts = List.map2 (fun e (_, pt, is_ref, _) -> convert_arg ctx pt is_ref e) full chosen.cm_params in
  helper_name ^ "(" ^ String.concat ", " arg_texts ^ ")"

and lower_delete (ctx : ctx) (a : expr) (is_array : bool) : unit =
  let st = ctx.st in
  let aty = !typeof_fwd ctx a in
  let elem_rt =
    match aty with
    | RPtr t -> t
    | RArray (t, _) -> t
    | t -> t in
  let pvar = fresh_tmp ctx "__uplcxx_del" in
  let pv = expr_val ctx a in
  emit_pre ctx (ctype_decl_of st (RPtr elem_rt) pvar ^ " = (" ^ ctype_of st (RPtr elem_rt) ^ ")(" ^ pv ^ ");");
  if is_array then begin
    let dealloc =
      (match class_of_rty elem_rt with
       | Some cm -> dealloc_text_for st cm true "__raw" ("sizeof(uint32_t) + __n * sizeof(" ^ ctype_of st elem_rt ^ ")")
       | None -> "free((void*)(__raw))") in
    emit_pre ctx ("if(" ^ pvar ^ ") { uint32_t __n = *((uint32_t*)((char*)" ^ pvar ^ " - sizeof(uint32_t))); char* __raw = (char*)" ^ pvar ^ " - sizeof(uint32_t); " ^
      (match class_of_rty elem_rt with
       | Some cm ->
           "{ int32_t __di; for(__di = (int32_t)__n - 1; __di >= 0; --__di) " ^ cm ^ "__dtor((" ^ pvar ^ ") + __di); }"
       | None -> "") ^
      " " ^ dealloc ^ "; }")
  end else begin
    (* polymorphic delete goes through the deleting-destructor vtable
       slot (dynamic dtor + dynamic-class deallocation); otherwise the
       static class's destructor and deallocation function apply *)
    let body =
      match class_of_rty elem_rt with
      | Some cm ->
          let c = get_class st cm in
          (match (if c.cl_polymorphic then dtor_slot_index st cm else None) with
           | Some slot ->
               "((" ^ vptr_text_of_ptr st pvar cm ^ ")[" ^ string_of_int slot ^ "])(" ^ pvar ^ ");"
           | None ->
               let dtor_call =
                 if find_dtor st cm <> None then cm ^ "__dtor(" ^ pvar ^ ");" else "" in
               let dealloc =
                 dealloc_text_for st cm false pvar (string_of_int (lp64_size_of st elem_rt)) in
               dtor_call ^ " " ^ dealloc ^ ";")
      | None -> "free((void*)(" ^ pvar ^ "));" in
    emit_pre ctx ("if(" ^ pvar ^ ") { " ^ body ^ " }")
  end

(* ---------- lambdas ---------- *)

let lambda_loc_key (at : loc) =
  at.filename ^ ":" ^ string_of_int at.line_start ^ ":" ^ string_of_int at.col_start

let rec ensure_lambda_class (ctx : ctx) (lam : lambda_info) (at : loc) : string * funcdef * (string * bool * expr option * rty) list =
  let st = ctx.st in
  let key = lambda_loc_key at in
  match Hashtbl.find_opt st.lambda_cache key with
  | Some mangled ->
      let (_, _, fd) =
        match Hashtbl.find_opt st.class_srcs mangled with
        | Some (cd, _, _) ->
            let fd = match cd.cmethods with f :: _ -> f | [] -> fail "UPLCXX-E4120" at "internal lambda" in
            (mangled, (), fd)
        | None -> fail "UPLCXX-E4120" at "internal lambda cache miss" in
      (mangled, fd, [])
  | None ->
      st.lambda_ctr <- st.lambda_ctr + 1;
      let mangled = "__lambda" ^ string_of_int st.lambda_ctr in
      (* resolve captures *)
      let explicit = lam.lam_captures in
      let has_default = lam.lam_default_ref <> None in
      let captures : (string * bool * expr option * rty) list ref = ref [] in
      let add_capture name by_ref init =
        if List.exists (fun (n, _, _, _) -> n = name) !captures then () else begin
          let rt =
            match init with
            | Some ie -> (try !typeof_fwd ctx ie with _ -> RInt (32, true))
            | None ->
                (match resolve_name ctx name with
                 | Some (NLocal v) -> v.vi_ty
                 | Some (NField (f, _, _)) -> f.cf_ty
                 | Some (NStaticField (f, _)) -> f.cf_ty
                 | Some (NGlobal g) -> global_ty st g
                 | _ -> fail "UPLCXX-E4121" at ("lambda capture '" ^ name ^ "' is not a variable"))
          in
          let field_rt = if by_ref then RPtr rt else rt in
          captures := (name, by_ref, init, field_rt) :: !captures
        end in
      List.iter (fun (n, r, init) -> if n <> "" then add_capture n r init) explicit;
      if has_default then begin
        let by_ref_default = Option.get lam.lam_default_ref in
        List.iter (fun (n, v) ->
          if not (String.starts_with ~prefix:"__" n) && not (List.exists (fun (cn, _, _, _) -> cn = n) !captures) then
            captures := (n, by_ref_default, None, (if by_ref_default then RPtr v.vi_ty else v.vi_ty)) :: !captures) !(ctx.locals)
      end;
      let captures = List.rev !captures in
      (* return type deduction *)
      let fparams : param list =
        List.map (fun (n, t, d) -> { pname = n; pty = t; pdefault = d; pat = at }) lam.lam_params in
      let ret_ty : ty =
        match lam.lam_ret with
        | Some t -> t
        | None ->
            let sub_ctx = { ctx with cur_class = Some mangled; locals = ref (List.filter_map (fun p ->
              match p.pname with
              | Some n -> (try Some (n, { vi_name = n; vi_ty = resolve_param_ty st [] at p.pty; vi_is_ref = (match p.pty with TyRef _ -> true | _ -> false); vi_is_array = false }) with _ -> None)
              | None -> None) fparams) } in
            let rec find_return (s : stmt) : expr option =
              match s.s with
              | SReturn (Some e) -> Some e
              | SReturn None -> None
              | SBlock ss -> (match List.find_map find_return ss with Some r -> Some r | None -> None)
              | SIf (_, a, b) -> (match find_return a with Some r -> Some r | None -> (match b with Some bb -> find_return bb | None -> None))
              | SIfConstexpr (_, a, b) -> (match find_return a with Some r -> Some r | None -> (match b with Some bb -> find_return bb | None -> None))
              | SWhile (_, b) -> find_return b
              | _ -> None in
            (match find_return lam.lam_body with
             | Some re -> rty_to_ty (try typeof sub_ctx re with _ -> RInt (32, true))
             | None -> TyVoid) in
      let fd : funcdef =
        { fname = "operator()"; fclass = Some mangled; fqual = None;
          fret = Some ret_ty; fparams = fparams; fbody = Some lam.lam_body;
          finit = []; fflags = { (default_flags ()) with fl_const_method = not lam.lam_mutable };
          fat = at; ftu = ctx.tu; ftparams = []; faccess = `Public } in
      let fields : field list =
        List.map (fun (name, by_ref, _init, rt) ->
          let fname = if name = "this" then "__capture_this" else name in
          let fld_ty =
            if by_ref then TyRef (rty_to_ty (match rt with RPtr t -> t | t -> t))
            else rty_to_ty rt in
          { fld_name = fname; fld_ty; fld_init = None;
            fld_static = false; fld_access = `Public; fld_at = at; fld_const = false;
            fld_bw = None }) captures in
      let cd : classdef =
        { cname = mangled; cqual = [ (mangled, []) ]; cfields = fields;
          cmethods = [ fd ]; cbases = []; cnested = []; cfriends = []; c_is_struct = true;
          c_is_union = false; ctu = ctx.tu; cat = at } in
      Hashtbl.replace st.class_srcs mangled (cd, [], mangled);
      Hashtbl.replace st.lambda_cache key mangled;
      Hashtbl.replace st.lambda_captures mangled captures;
      (mangled, fd, captures)

and materialize_lambda (ctx : ctx) (lam : lambda_info) (at : loc) : string =
  let st = ctx.st in
  let (mangled, _fd, captures) = ensure_lambda_class ctx lam at in
  let captures =
    if captures = [] then
      (match Hashtbl.find_opt st.lambda_captures mangled with Some c -> c | None -> [])
    else captures in
  let tmp = fresh_tmp ctx "__lambda_obj" in
  emit_pre ctx (ctype_decl_of st (RStruct mangled) tmp ^ ";");
  List.iter (fun (name, by_ref, init, rt) ->
    let fname = if name = "this" then "__capture_this" else name in
    let faddr = "(&(" ^ tmp ^ ")." ^ fname ^ ")" in
    if name = "this" then begin
      let this_txt = (match ctx.this_override with Some (t, _) -> t | None -> "__this") in
      emit_pre ctx ("(" ^ tmp ^ ")." ^ fname ^ " = (" ^ this_txt ^ ");");
      ignore rt
    end else if by_ref then begin
      let (addr, _) =
        match init with
        | Some ie -> expr_addr ctx ie
        | None -> expr_addr ctx { e = EName name; at } in
      emit_pre ctx ("(" ^ tmp ^ ")." ^ fname ^ " = (" ^ addr ^ ");")
    end else begin
      match init with
      | Some ie ->
          emit_pre ctx (assign_value_to ctx faddr rt ie)
      | None ->
          emit_pre ctx (assign_value_to ctx faddr rt { e = EName name; at })
    end) captures;
  tmp

and lambda_as_fnptr (ctx : ctx) (lam : lambda_info) (at : loc) : string =
  let st = ctx.st in
  let key = lambda_loc_key at in
  match Hashtbl.find_opt st.lambda_fnptr key with
  | Some n -> n
  | None ->
      let (_, fd, _) = ensure_lambda_class ctx lam at in
      let fn_name = "__lambda_fn" ^ string_of_int (Hashtbl.length st.lambda_fnptr + 1) in
      if List.exists (fun (n, _) -> n = fn_name) (Hashtbl.to_seq st.lambda_fnptr |> List.of_seq) then
        fn_name
      else begin
        let call_fd =
          { fd with fname = fn_name; fclass = None; fqual = Some [ (fn_name, []) ];
                    fflags = { fd.fflags with fl_c_linkage = true } } in
        let lst = match Hashtbl.find_opt st.free_fns fn_name with Some l -> l | None -> [] in
        Hashtbl.replace st.free_fns fn_name (lst @ [ call_fd ]);
        Hashtbl.replace st.lambda_fnptr key fn_name;
        fn_name
      end

let lower_decl_fwd : (ctx -> decl list -> string list) ref = ref (fun _ _ -> [])

let () = ensure_lambda_fwd := ensure_lambda_class
let () = lower_new_fwd := lower_new
let () = lower_delete_fwd := lower_delete
let () = materialize_lambda_fwd := materialize_lambda
let () = lambda_fnptr_fwd := lambda_as_fnptr

(* ---------- statement lowering ---------- *)

let post_since (ctx : ctx) (mark : int) : string list =
  let all = !(ctx.post) in
  let tail = list_sub_list all mark (List.length all - mark) in
  ctx.post := list_sub_list all 0 mark;
  tail

let post_mark ctx = List.length !(ctx.post)

let enter_scope (ctx : ctx) =
  ctx.scopes := List.length !(ctx.raii) :: !(ctx.scopes);
  incr ctx.block_depth

let destroy_entries (st : state) (entries : (string * string * int option * int) list) : string list =
  List.rev entries
  |> List.filter_map (fun (addr, cm, count, _) ->
       let rt = match count with Some n -> RArray (RStruct cm, n) | None -> RStruct cm in
       let txt = destroy_text st rt addr count in
       if txt = "" then None else Some txt)

let exit_scope_destroy (ctx : ctx) : string list =
  match !(ctx.scopes) with
  | [] -> []
  | mark :: rest ->
      ctx.scopes := rest;
      let entries = list_sub_list !(ctx.raii) mark (List.length !(ctx.raii) - mark) in
      ctx.raii := list_sub_list !(ctx.raii) 0 mark;
      decr ctx.block_depth;
      destroy_entries ctx.st entries

let destroys_above (ctx : ctx) (mark : int) : string list =
  let entries = list_sub_list !(ctx.raii) mark (List.length !(ctx.raii) - mark) in
  destroy_entries ctx.st entries

let destroys_all (ctx : ctx) : string list = destroys_above ctx 0

let rec lower_stmt (ctx : ctx) (stmt : stmt) : string list =
  match stmt.s with
  | SBlock stmts ->
      let saved_locals = !(ctx.locals) in
      let saved_typedefs = Hashtbl.to_seq ctx.st.typedefs |> List.of_seq in
      let saved_enums = Hashtbl.to_seq ctx.st.enums |> List.of_seq in
      let saved_enum_values = Hashtbl.to_seq ctx.st.enum_values |> List.of_seq in
      enter_scope ctx;
      let lines = List.concat_map (lower_stmt ctx) stmts in
      let destroys = exit_scope_destroy ctx in
      ctx.locals := saved_locals;
      Hashtbl.clear ctx.st.typedefs;
      List.iter (fun (k, v) -> Hashtbl.replace ctx.st.typedefs k v) saved_typedefs;
      Hashtbl.clear ctx.st.enums;
      List.iter (fun (k, v) -> Hashtbl.replace ctx.st.enums k v) saved_enums;
      Hashtbl.clear ctx.st.enum_values;
      List.iter (fun (k, v) -> Hashtbl.replace ctx.st.enum_values k v) saved_enum_values;
      lines @ destroys
  | SEnumDecl (ed, ds) ->
      register_enum ctx.st ed;
      (match ds with [] -> [] | _ -> !lower_decl_fwd ctx ds)
  | STypedef pairs ->
      List.iter (fun (n, ty) ->
        let sty = subst_ty ctx.cur_subst ty in
        register_typedef_entry ctx.st n sty) pairs;
      []
  | SEmpty -> []
  | SExpr None -> []
  | SExpr (Some e) ->
      (match e.e with
       | EDelete (a, arr) ->
           let mark = post_mark ctx in
           ignore (post_since ctx mark);
           ctx.pre := [];
           lower_delete ctx a arr;
           let pre = flush_pre ctx in
           pre @ post_since ctx mark
       | _ ->
           let mark = post_mark ctx in
           let txt = expr_val ctx e in
           let pre = flush_pre ctx in
           pre @ [ txt ^ ";" ] @ post_since ctx mark)
  | SDecl ds -> !lower_decl_fwd ctx ds
  | SIf (cond, then_s, else_s) ->
      let mark = post_mark ctx in
      let ct = truthy_text ctx cond in
      let pre = flush_pre ctx in
      let then_lines = lower_scoped ctx then_s in
      let else_lines = match else_s with Some es -> [ "} else {" ] @ lower_scoped ctx es | None -> [] in
      let post = post_since ctx mark in
      pre @ [ "if(" ^ ct ^ ") {" ] @ then_lines @ (if else_s = None then [ "}" ] else else_lines @ [ "}" ]) @ post
  | SIfConstexpr (cond, then_s, else_s) ->
      (* C++17: evaluate at lowering/monomorphization time (cond sees the
         current template substitution); lower only the taken branch so
         the discarded branch is never lowered or checked.  If the
         condition is not a constant expression here, fall back to a
         runtime if over both branches. *)
      let cond' = subst_expr ctx.cur_subst cond in
      (match eval_const_try ctx.st cond' with
       | Some v ->
           if truthy v then lower_scoped ctx then_s
           else (match else_s with Some es -> lower_scoped ctx es | None -> [])
       | None ->
           let mark = post_mark ctx in
           let ct = truthy_text ctx cond in
           let pre = flush_pre ctx in
           let then_lines = lower_scoped ctx then_s in
           let else_lines = match else_s with Some es -> [ "} else {" ] @ lower_scoped ctx es | None -> [] in
           let post = post_since ctx mark in
           pre @ [ "if(" ^ ct ^ ") {" ] @ then_lines @ (if else_s = None then [ "}" ] else else_lines @ [ "}" ]) @ post)
  | SWhile (cond, body) ->
      let mark = post_mark ctx in
      let saved_locals = !(ctx.locals) in
      ctx.loop_marks := List.length !(ctx.raii) :: !(ctx.loop_marks);
      ctx.break_marks := List.length !(ctx.raii) :: !(ctx.break_marks);
      let ct = truthy_text ctx cond in
      let pre = flush_pre ctx in
      let body_lines = lower_scoped ctx body in
      ctx.loop_marks := (match !(ctx.loop_marks) with _ :: r -> r | [] -> []);
      ctx.break_marks := (match !(ctx.break_marks) with _ :: r -> r | [] -> []);
      ctx.locals := saved_locals;
      let post = post_since ctx mark in
      pre @ [ "while(" ^ ct ^ ") {" ] @ body_lines @ [ "}" ] @ post
  | SDoWhile (body, cond) ->
      let mark = post_mark ctx in
      let saved_locals = !(ctx.locals) in
      ctx.loop_marks := List.length !(ctx.raii) :: !(ctx.loop_marks);
      ctx.break_marks := List.length !(ctx.raii) :: !(ctx.break_marks);
      let body_lines = lower_scoped ctx body in
      let ct = truthy_text ctx cond in
      let pre = flush_pre ctx in
      ctx.loop_marks := (match !(ctx.loop_marks) with _ :: r -> r | [] -> []);
      ctx.break_marks := (match !(ctx.break_marks) with _ :: r -> r | [] -> []);
      ctx.locals := saved_locals;
      let post = post_since ctx mark in
      pre @ [ "do {" ] @ body_lines @ [ "} while(" ^ ct ^ ");" ] @ post
  | SFor (init, cond, step, body) ->
      let mark = post_mark ctx in
      let saved_locals = !(ctx.locals) in
      enter_scope ctx;
      let init_lines = match init with Some i -> lower_stmt ctx i | None -> [] in
      ctx.loop_marks := List.length !(ctx.raii) :: !(ctx.loop_marks);
      ctx.break_marks := List.length !(ctx.raii) :: !(ctx.break_marks);
      let cond_txt = match cond with Some c -> truthy_text ctx c | None -> "1" in
      let step_txt = match step with Some s -> expr_val ctx s | None -> "" in
      let pre = flush_pre ctx in
      let body_lines = lower_scoped ctx body in
      ctx.loop_marks := (match !(ctx.loop_marks) with _ :: r -> r | [] -> []);
      ctx.break_marks := (match !(ctx.break_marks) with _ :: r -> r | [] -> []);
      let post = post_since ctx mark in
      let destroys = exit_scope_destroy ctx in
      ctx.locals := saved_locals;
      init_lines @ pre @ [ "for(; " ^ cond_txt ^ "; " ^ step_txt ^ ") {" ] @ body_lines @ [ "}" ] @ post @ destroys
  | SForRange (d, range_e, body) -> lower_for_range ctx d range_e body stmt.sat
  | SSwitch (v, arms) ->
      let mark = post_mark ctx in
      let saved_locals = !(ctx.locals) in
      ctx.break_marks := List.length !(ctx.raii) :: !(ctx.break_marks);
      let vt = expr_val ctx v in
      let pre = flush_pre ctx in
      let arm_lines =
        List.concat_map (fun (label, stmts) ->
          let is_default =
            match label with
            | Some le -> (match le.e with EUnary ("__default__", _) -> true | _ -> false)
            | None -> false in
          let label_lines =
            if is_default then [ "default:" ]
            else match label with
              | None -> []
              | Some le -> [ "case " ^ expr_val ctx le ^ ":" ] in
          let saved2 = !(ctx.locals) in
          let body_lines = lower_scoped ctx (mk_stmt stmt.sat (SBlock stmts)) in
          ctx.locals := saved2;
          label_lines @ body_lines) arms in
      ctx.break_marks := (match !(ctx.break_marks) with _ :: r -> r | [] -> []);
      ctx.locals := saved_locals;
      let post = post_since ctx mark in
      pre @ [ "switch(" ^ vt ^ ") {" ] @ arm_lines @ [ "}" ] @ post
  | SBreak ->
      (match !(ctx.break_marks) with
       | mark :: _ -> destroys_above ctx mark @ [ "break;" ]
       | [] -> fail "UPLCXX-E4130" stmt.sat "break outside loop or switch")
  | SContinue ->
      (match !(ctx.loop_marks) with
       | mark :: _ -> destroys_above ctx mark @ [ "continue;" ]
       | [] -> fail "UPLCXX-E4131" stmt.sat "continue outside loop")
  | SReturn eopt -> lower_return ctx eopt stmt.sat
  | SGoto name ->
      let depth =
        match Hashtbl.find_opt ctx.label_depths name with
        | Some d -> d
        | None -> 0 in
      let entries =
        List.filter (fun (_, _, _, d) -> d > depth) !(ctx.raii) in
      destroy_entries ctx.st entries @ [ "goto " ^ name ^ ";" ]
  | SLabel (name, inner) ->
      Hashtbl.replace ctx.label_depths name !(ctx.block_depth);
      [ name ^ ":" ] @ lower_stmt ctx inner
  | SStaticAssert (e, msg) ->
      let e' = subst_expr ctx.cur_subst e in
      (match eval_const_try ctx.st e' with
       | Some (CVInt z) when Z.equal z Z.zero ->
           fail "UPLCXX-E4132" e.at ("static_assert failed" ^ (match msg with Some m -> ": " ^ m | None -> ""))
       | Some (CVBool false) ->
           fail "UPLCXX-E4132" e.at ("static_assert failed" ^ (match msg with Some m -> ": " ^ m | None -> ""))
       | _ -> ());
      []

and lower_scoped (ctx : ctx) (stmt : stmt) : string list =
  match stmt.s with
  | SBlock _ -> lower_stmt ctx stmt
  | _ ->
      let saved_locals = !(ctx.locals) in
      enter_scope ctx;
      let lines = lower_stmt ctx stmt in
      let destroys = exit_scope_destroy ctx in
      ctx.locals := saved_locals;
      lines @ destroys

and lower_return (ctx : ctx) (eopt : expr option) (at : loc) : string list =
  let mark = post_mark ctx in
  match ctx.ret_ty with
  | RVoid ->
      (match eopt with
       | Some e ->
           let _v = expr_val ctx e in
           let pre = flush_pre ctx in
           let post = post_since ctx mark in
           pre @ post @ destroys_all ctx @ [ "return;" ]
       | None -> destroys_all ctx @ [ "return;" ])
  | rt ->
      (match eopt with
       | None ->
           (match rt with
            | RStruct _ | RUnion _ ->
                let tmp = fresh_tmp ctx "__retval" in
                [ ctype_decl_of ctx.st rt tmp ^ " = (*(" ^ ctype_of ctx.st rt ^ "*)0);" ] @ destroys_all ctx @ [ "return " ^ tmp ^ ";" ]
            | _ -> destroys_all ctx @ [ "return 0;" ])
       | Some e ->
           if ctx.ret_is_ref then begin
             let (addr, _) = expr_addr ctx e in
             let pre = flush_pre ctx in
             ignore (post_since ctx mark);
             pre @ destroys_all ctx @ [ "return (" ^ addr ^ ");" ]
           end else if is_class_rty rt then begin
             let tmp = fresh_tmp ctx "__retval" in
             emit_pre ctx (ctype_decl_of ctx.st rt tmp ^ ";");
             (match e.e with
              | EInitList items ->
                  emit_pre ctx (construct_into_text ctx ("(&" ^ tmp ^ ")") (Option.get (class_of_rty rt)) (BraceInit items))
              | _ ->
                  emit_pre ctx (construct_into_text ctx ("(&" ^ tmp ^ ")") (Option.get (class_of_rty rt)) (CopyFrom e)));
             let pre = flush_pre ctx in
             let post = post_since ctx mark in
             pre @ post @ destroys_all ctx @ [ "return " ^ tmp ^ ";" ]
           end else begin
             let tmp = fresh_tmp ctx "__retval" in
             emit_pre ctx (ctype_decl_of ctx.st rt tmp ^ " = (" ^ convert_arg ctx rt false e ^ ");");
             let pre = flush_pre ctx in
             let post = post_since ctx mark in
             pre @ post @ destroys_all ctx @ [ "return " ^ tmp ^ ";" ]
           end)

and lower_for_range (ctx : ctx) (d : decl) (range_e : expr) (body : stmt) (at : loc) : string list =
  let st = ctx.st in
  let saved_locals = !(ctx.locals) in
  let mark = post_mark ctx in
  let range_ty = !typeof_fwd ctx range_e in
  let (elem_rt, begin_txt, end_txt) =
    match range_ty with
    | RArray (el, n) ->
        let bv = expr_val ctx range_e in
        let base = "(&(" ^ bv ^ "[0]))" in
        (el, base, "((" ^ base ^ ") + " ^ string_of_int n ^ ")")
    | RStruct cm | RUnion cm ->
        let pick name =
          let cands = find_method st cm name |> List.map (fun (m, o) -> cand_of_method m o) in
          match List.find_opt (fun c -> List.length c.fc_params = 0) cands with
          | Some c -> Some c
          | None -> None in
        (match pick "begin", pick "end" with
         | Some bc, Some ec ->
             let bt = lower_call_text ctx at bc (Some range_e) [] in
             let et = lower_call_text ctx at ec (Some range_e) [] in
             let el =
               match bc.fc_ret with RPtr t -> t | t -> fail "UPLCXX-E4140" at "range-for begin() must return a pointer" in
             (el, bt, et)
         | _ -> fail "UPLCXX-E4140" at "range-for container has no begin()/end()")
    | RPtr el ->
        let bv = expr_val ctx range_e in
        (el, bv, "((" ^ bv ^ ") + 0)")
    | _ -> fail "UPLCXX-E4140" at "range-for over unsupported type" in
  ignore at;
  let bvar = fresh_tmp ctx "__rf_begin" in
  let evar = fresh_tmp ctx "__rf_end" in
  let pvar = fresh_tmp ctx "__rf_p" in
  let pre_lines =
    [ ctype_decl_of st (RPtr elem_rt) bvar ^ " = (" ^ begin_txt ^ ");";
      ctype_decl_of st (RPtr elem_rt) evar ^ " = (" ^ end_txt ^ ");";
      ctype_decl_of st (RPtr elem_rt) pvar ^ ";" ] in
  push_local ctx pvar { vi_name = pvar; vi_ty = RPtr elem_rt; vi_is_ref = false; vi_is_array = false };
  let range_decl =
    { d with dinit = InitExpr { e = EUnary ("*", { e = EName pvar; at = d.dat }); at = d.dat } } in
  let inner =
    mk_stmt at (SBlock [ mk_stmt at (SDecl [ range_decl ]); body ]) in
  let body_lines = lower_scoped ctx inner in
  ctx.locals := saved_locals;
  let post = post_since ctx mark in
  pre_lines @ [ "for(" ^ pvar ^ " = " ^ bvar ^ "; " ^ pvar ^ " != " ^ evar ^ "; ++" ^ pvar ^ ") {" ] @ body_lines @ [ "}" ] @ post

let rec decode_c_string_bytes (s : string) : int list =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc else
    let c = s.[i] in
    if c <> '\\' then go (i + 1) (Char.code c :: acc)
    else if i + 1 >= n then go (i + 1) (92 :: acc)
    else
      match s.[i + 1] with
      | 'n' -> go (i + 2) (10 :: acc)
      | 't' -> go (i + 2) (9 :: acc)
      | 'r' -> go (i + 2) (13 :: acc)
      | 'a' -> go (i + 2) (7 :: acc)
      | 'b' -> go (i + 2) (8 :: acc)
      | 'f' -> go (i + 2) (12 :: acc)
      | 'v' -> go (i + 2) (11 :: acc)
      | '\\' -> go (i + 2) (92 :: acc)
      | '"' -> go (i + 2) (34 :: acc)
      |_d when (s.[i + 1] >= '0' && s.[i + 1] <= '7') ->
          let v = ref 0 and j = ref i in
          let k = ref 0 in
          while !k < 3 && !j + 1 < n && s.[!j + 1] >= '0' && s.[!j + 1] <= '7' do
            incr j; v := !v * 8 + (Char.code s.[!j] - 48); incr k
          done;
          ignore v;
          go (i + 1 + !k) ((Char.code _d - 48) :: acc)
      | 'x' ->
          let v = ref 0 and j = ref (i + 2) in
          let hexv ch = if ch >= '0' && ch <= '9' then Char.code ch - 48 else if ch >= 'a' && ch <= 'f' then Char.code ch - 87 else if ch >= 'A' && ch <= 'F' then Char.code ch - 55 else -1 in
          while !j < n && hexv s.[!j] >= 0 do v := !v * 16 + hexv s.[!j]; incr j done;
          go !j (!v :: acc)
      | other -> go (i + 2) (Char.code other :: acc) in
  go 0 []

(* ---------- declaration lowering ---------- *)

and lower_decl_stmt (ctx : ctx) (ds : decl list) : string list =
  List.concat_map (lower_one_decl ctx) ds

and lower_one_decl_inner (ctx : ctx) (d : decl) : string list =
  let st = ctx.st in
  if d.dstatic then lower_static_local ctx d
  else begin
    (* register constexpr/const scalar locals for const-eval lookups *)
    if d.dconstexpr || d.dconst then begin
      (match d.dinit with
       | InitExpr e ->
           (match eval_const_try st e with
            | Some v -> Hashtbl.replace st.const_cache ("g:" ^ d.dname) v
            | None -> ())
       | _ -> ())
    end;
    let (base_ty, is_ref) = strip_ref_ty d.dty in
    if is_ref then begin
      let pointee_ast = base_ty in
      let pointee_rt =
        match pointee_ast with
        | TyAuto ->
            (match d.dinit with
             | InitExpr e -> !typeof_fwd ctx e
             | InitListE [ e ] -> !typeof_fwd ctx e
             | _ -> fail "UPLCXX-E4150" d.dat "cannot deduce auto& type")
        | t -> resolve_ty st ctx.cur_subst d.dat t in
      let ptr_rt = RPtr pointee_rt in
      let addr_txt =
        match d.dinit with
        | InitExpr e -> fst (expr_addr ctx e)
        | InitListE [ e ] -> fst (expr_addr ctx e)
        | _ -> fail "UPLCXX-E4151" d.dat "reference declaration requires an initializer" in
      let pre = flush_pre ctx in
      push_local ctx d.dname { vi_name = d.dname; vi_ty = pointee_rt; vi_is_ref = true; vi_is_array = false };
      pre @ [ ctype_decl_of st ptr_rt d.dname ^ " = (" ^ addr_txt ^ ");" ]
    end else begin
      (* incomplete array sizes from initializers *)
      let base_ty =
        match base_ty, d.dinit with
        | TyArray (el, None), InitExpr e ->
            (match e.e with
             | EStr s -> TyArray (el, Some { e = EInt (Z.of_int (String.length s + 1), ""); at = d.dat })
             | _ -> base_ty)
        | TyArray (el, None), InitListE xs ->
            TyArray (el, Some { e = EInt (Z.of_int (List.length xs), ""); at = d.dat })
        | _ -> base_ty in
      let rt =
        match base_ty with
        | TyAuto ->
            (match d.dinit with
             | InitExpr e -> !typeof_fwd ctx e
             | InitCtor args ->
                 (match args with
                  | [ a ] -> !typeof_fwd ctx a
                  | _ -> fail "UPLCXX-E4152" d.dat "cannot deduce auto type")
             | _ -> fail "UPLCXX-E4152" d.dat "cannot deduce auto type")
        | t -> resolve_ty st ctx.cur_subst d.dat t in
      match rt with
      | RStruct cm | RUnion cm ->
          let decl_line = ctype_decl_of st rt d.dname ^ "; " in
          push_local ctx d.dname { vi_name = d.dname; vi_ty = rt; vi_is_ref = false; vi_is_array = false };
          let mode : construct_mode =
            match d.dinit with
            | NoInit -> DefaultCtor
            | InitExpr e ->
                (match e.e with
                 | EConstruct (_, args) -> Direct args
                 | EInitList items -> BraceInit items
                 | ELambda _ -> CopyFrom e
                 | _ -> CopyFrom e)
            | InitCtor args -> Direct args
            | InitListE items -> BraceInit items
            | InitStr s ->
                ignore s;
                DefaultCtor in
          let _ = decl_line in
          let construct_txt = construct_into_text ctx ("(&" ^ d.dname ^ ")") cm mode in
          let pre = flush_pre ctx in
          ctx.raii := !(ctx.raii) @ [ ("(&" ^ d.dname ^ ")", cm, None, !(ctx.block_depth)) ];
          pre @ [ ctype_decl_of st rt d.dname ^ ";" ] @ (if String.starts_with ~prefix:"{ /*" construct_txt then [] else [ construct_txt ])
      | RArray (el, n) ->
          let is_class = is_class_rty el in
          push_local ctx d.dname { vi_name = d.dname; vi_ty = rt; vi_is_ref = false; vi_is_array = true };
          let lines = ref [ ctype_decl_of st rt d.dname ^ ";" ] in
          (match d.dinit with
           | InitListE items ->
               (* Nested aggregate init: flatten the brace tree into
                  leaf initializers in row-major order (braced rows and
                  flat lists both supported), assign to successive
                  leaves, and zero-fill / value-initialize the rest
                  per C++ aggregate rules. *)
               let rec leaf_count (ert : rty) : int =
                 match ert with
                 | RArray (el2, n2) -> n2 * leaf_count el2
                 | _ -> 1 in
               let rec take_one (ert : rty) (stream : expr list) : (rty * expr option) list * expr list =
                 match stream with
                 | [] -> ([], [])
                 | item :: rest ->
                     (match item.e, ert with
                      | EInitList sub, RArray _ ->
                          (fst (take_n ert sub), rest)
                      | _, RArray _ ->
                          take_n ert stream
                      | _, _ -> ([(ert, Some item)], rest))
               and take_n (ert : rty) (stream : expr list) : (rty * expr option) list * expr list =
                 match ert with
                 | RArray (el, n) ->
                     let rec go k acc s =
                       if k >= n then (acc, s)
                       else
                         (match take_one el s with
                          | ([], s') -> (acc, s')
                          | (ls, s') ->
                              (* pad a partially-initialized braced row
                                 to its declared width before the next row *)
                              let pad = leaf_count el - List.length ls in
                              let ls = if pad > 0 then ls @ List.init pad (fun _ -> (el, None)) else ls in
                              go (k + 1) (acc @ ls) s') in
                     go 0 [] stream
                 | _ ->
                     (match stream with
                      | item :: _ -> ([(ert, Some item)], []) | [] -> ([], [])) in
               let rec leaf_addrs (ert : rty) (addr : string) : (rty * string) list =
                 match ert with
                 | RArray (el2, n2) ->
                     List.concat (List.init n2 (fun i ->
                       leaf_addrs el2 (addr ^ "[" ^ string_of_int i ^ "]")))
                 | _ -> [(ert, addr)] in
               let leaves = fst (take_n rt items) in
               let addrs = leaf_addrs rt d.dname in
               List.iteri (fun i (lrt, addr) ->
                 let item_opt = if i < List.length leaves then snd (List.nth leaves i) else None in
                 ignore lrt;
                 (match class_of_rty (fst (List.nth addrs i)) with
                  | Some cm ->
                      let mode =
                        match item_opt with
                        | Some item ->
                            (match item.e with
                             | EInitList sub -> BraceInit sub
                             | EConstruct (_, a) -> Direct a
                             | _ -> CopyFrom item)
                        | None -> BraceInit [] in
                      let txt = construct_into_text ctx ("(&" ^ addr ^ ")") cm mode in
                      let pre = flush_pre ctx in
                      lines := !lines @ pre @ [ txt ]
                  | None ->
                      (match item_opt with
                       | Some item ->
                           lines := !lines @ [ addr ^ " = " ^ convert_arg ctx (fst (List.nth addrs i)) false item ^ ";" ]
                       | None ->
                           lines := !lines @ [ addr ^ " = 0;" ]))) addrs;
               let pre = flush_pre ctx in
               lines := !lines @ pre
           | InitExpr e ->
               (match e.e with
                | EStr s ->
                    let bytes = decode_c_string_bytes s in
                    List.iteri (fun i b ->
                      if i < n then
                        lines := !lines @ [ d.dname ^ "[" ^ string_of_int i ^ "] = " ^ string_of_int b ^ ";" ]) bytes;
                    if n > List.length bytes then
                      lines := !lines @ [ d.dname ^ "[" ^ string_of_int (List.length bytes) ^ "] = 0;" ]
                | _ ->
                    lines := !lines @ [ d.dname ^ " = " ^ expr_val ctx e ^ ";" ])
           | InitCtor _ -> ()
           | NoInit ->
               if is_class then begin
                 let cm = Option.get (class_of_rty el) in
                 let ivar = fresh_tmp ctx "__elemi" in
                 let txt = construct_into_text ctx ("(&" ^ d.dname ^ "[" ^ ivar ^ "])") cm DefaultCtor in
                 let pre = flush_pre ctx in
                 lines := !lines @ pre @ [ "{ int32_t " ^ ivar ^ "; for(" ^ ivar ^ " = 0; " ^ ivar ^ " < " ^ string_of_int n ^ "; ++" ^ ivar ^ ") " ^ txt ^ " }" ]
               end
           | InitStr _ -> ());
          (match class_of_rty el with
           | Some cm ->
               ctx.raii := !(ctx.raii) @ [ ("(&" ^ d.dname ^ "[0])", cm, Some n, !(ctx.block_depth)) ]
           | None -> ());
          !lines
      | RFn (ret, ps) ->
          let ptr_rt = RPtr rt in
          push_local ctx d.dname { vi_name = d.dname; vi_ty = ptr_rt; vi_is_ref = false; vi_is_array = false };
          let init_txt =
            match d.dinit with
            | InitExpr e ->
                (match e.e with
                 | ELambda lam -> " = " ^ !lambda_fnptr_fwd ctx lam e.at
                 | _ -> " = (" ^ expr_val ctx e ^ ")")
            | InitListE [ e ] ->
                (match e.e with
                 | ELambda lam -> " = " ^ !lambda_fnptr_fwd ctx lam e.at
                 | _ -> " = (" ^ expr_val ctx e ^ ")")
            | _ -> "" in
          let pre = flush_pre ctx in
          pre @ [ ctype_decl_of st ptr_rt d.dname ^ init_txt ^ ";" ]
      | RPtr (RFn _) as ptr_rt ->
          push_local ctx d.dname { vi_name = d.dname; vi_ty = rt; vi_is_ref = false; vi_is_array = false };
          let init_txt =
            match d.dinit with
            | InitExpr e ->
                (match e.e with
                 | ELambda lam -> " = " ^ !lambda_fnptr_fwd ctx lam e.at
                 | _ -> " = (" ^ expr_val ctx e ^ ")")
            | InitListE [ e ] ->
                (match e.e with
                 | ELambda lam -> " = " ^ !lambda_fnptr_fwd ctx lam e.at
                 | _ -> " = (" ^ expr_val ctx e ^ ")")
            | _ -> "" in
          let pre = flush_pre ctx in
          pre @ [ ctype_decl_of st ptr_rt d.dname ^ init_txt ^ ";" ]
      | _ ->
          push_local ctx d.dname { vi_name = d.dname; vi_ty = rt; vi_is_ref = false; vi_is_array = false };
          let init_txt =
            match d.dinit with
            | NoInit -> ""
            | InitExpr e ->
                (match e.e with
                 | ELambda _ -> fail "UPLCXX-E4154" d.dat "lambda assigned to non-function type"
                 | _ -> " = (" ^ convert_arg ctx rt false e ^ ")")
            | InitCtor args ->
                (match args with [ a ] -> " = (" ^ convert_arg ctx rt false a ^ ")" | [] -> " = 0" | _ -> fail "UPLCXX-E4155" d.dat "direct-initialization of scalar with multiple arguments")
            | InitListE [] -> " = 0"
            | InitListE [ e ] -> " = (" ^ convert_arg ctx rt false e ^ ")"
            | InitListE _ -> fail "UPLCXX-E4155" d.dat "scalar brace initialization with multiple values"
            | InitStr s -> " = " ^ string_of_int (if s = "" then 0 else Char.code s.[0]) in
          let pre = flush_pre ctx in
          pre @ [ ctype_decl_of st rt d.dname ^ init_txt ^ ";" ]
    end
  end


and lower_one_decl (ctx : ctx) (d : decl) : string list =
  (* temporaries materialized by the initializer (converting constructions
     in arguments, materialized rvalues) must be destroyed at the end of
     this declaration, not by an enclosing statement *)
  if d.dstatic then lower_one_decl_inner ctx d
  else begin
    let mark = post_mark ctx in
    let lines = lower_one_decl_inner ctx d in
    lines @ post_since ctx mark
  end

and lower_static_local (ctx : ctx) (d : decl) : string list =
  let st = ctx.st in
  let (base_ty0, is_ref) = strip_ref_ty d.dty in
  (* incomplete array sizes from initializers, as in
     [lower_one_decl_inner] (deduced-size local statics) *)
  let base_ty =
    match base_ty0, d.dinit with
    | TyArray (el, None), InitExpr e ->
        (match e.e with
         | EStr s -> TyArray (el, Some { e = EInt (Z.of_int (String.length s + 1), ""); at = d.dat })
         | EInitList xs -> TyArray (el, Some { e = EInt (Z.of_int (List.length xs), ""); at = d.dat })
         | _ -> base_ty0)
    | TyArray (el, None), InitListE xs ->
        TyArray (el, Some { e = EInt (Z.of_int (List.length xs), ""); at = d.dat })
    | TyArray (el, None), InitCtor xs ->
        TyArray (el, Some { e = EInt (Z.of_int (List.length xs), ""); at = d.dat })
    | _ -> base_ty0 in
  let pointee_rt =
    match base_ty with
    | TyAuto ->
        (match d.dinit with
         | InitExpr e -> !typeof_fwd ctx e
         | InitListE [ e ] -> !typeof_fwd ctx e
         | InitCtor [ a ] -> !typeof_fwd ctx a
         | _ -> fail "UPLCXX-E4160" d.dat "cannot deduce static auto type")
    | t -> resolve_ty st ctx.cur_subst d.dat t in
  (* a reference local static is stored as a pointer to the referent *)
  let rt = if is_ref then RPtr pointee_rt else pointee_rt in
  (* each template instantiation (and each overload) has its own
     local static: key the mangled name by the enclosing function *)
  let subst_suffix =
    match ctx.cur_subst with
    | [] -> ""
    | sub -> "__" ^ String.concat "_" (List.map (fun (n, ct) -> sanitize n ^ "_" ^ seg_mangle_ctarg ct) sub) in
  let fn_suffix =
    if ctx.fn_key = "" then "" else "__" ^ sanitize ctx.fn_key in
  let mangled =
    "__uplcxx_lstatic_" ^ sanitize d.dname ^ "_" ^ string_of_int d.dat.line_start ^ "_" ^ string_of_int d.dat.col_start ^ "_" ^ string_of_int ctx.tu ^ fn_suffix ^ subst_suffix in
  (if not (List.exists (fun (n, _, _) -> n = mangled) !(st.local_statics)) then
     st.local_statics := !(st.local_statics) @ [ (mangled, rt, d) ]);
  push_local ctx d.dname { vi_name = mangled; vi_ty = pointee_rt; vi_is_ref = is_ref; vi_is_array = (match pointee_rt with RArray _ -> true | _ -> false) };
  let guard = mangled ^ "_guard" in
  let rec elem_init_lines (addr : string) (el : rty) (item : expr) : string list =
    match el with
    | RArray _ -> array_init_lines addr el (InitExpr item)
    | _ ->
        (match class_of_rty el with
         | Some cm ->
             let mode : construct_mode =
               match item.e with EInitList sub -> BraceInit sub | _ -> CopyFrom item in
             let txt = construct_into_text ctx ("(&" ^ addr ^ ")") cm mode in
             let pre = flush_pre ctx in
             pre @ [ txt ]
         | None ->
             let txt = addr ^ " = " ^ convert_arg ctx el false item ^ ";" in
             let pre = flush_pre ctx in
             pre @ [ txt ])
  and array_init_lines (addr : string) (art : rty) (dinit : dinit) : string list =
    match art with
    | RArray (el, n) ->
        let from_items items =
          List.concat_map (fun (i, item) -> elem_init_lines (addr ^ "[" ^ string_of_int i ^ "]") el item)
            (List.mapi (fun i x -> (i, x)) items) in
        let from_string s =
          let bytes = decode_c_string_bytes s in
          let lines =
            List.concat_map (fun (i, b) ->
              if i < n then [ addr ^ "[" ^ string_of_int i ^ "] = " ^ string_of_int b ^ ";" ] else [])
              (List.mapi (fun i x -> (i, x)) bytes) in
          if n > List.length bytes then lines @ [ addr ^ "[" ^ string_of_int (List.length bytes) ^ "] = 0;" ]
          else lines in
        (match dinit with
         | InitListE items -> from_items items
         | InitCtor items -> from_items items
         | InitExpr e ->
             (match e.e with
              | EInitList items -> from_items items
              | EStr s -> from_string s
              | _ -> [])
         | InitStr s -> from_string s
         | NoInit ->
             (match class_of_rty el with
              | Some cm ->
                  let ivar = fresh_tmp ctx "__elemi" in
                  let txt = construct_into_text ctx ("(&" ^ addr ^ "[" ^ ivar ^ "])") cm DefaultCtor in
                  let pre = flush_pre ctx in
                  pre @ [ "{ int32_t " ^ ivar ^ "; for(" ^ ivar ^ " = 0; " ^ ivar ^ " < " ^ string_of_int n ^ "; ++" ^ ivar ^ ") " ^ txt ^ " }" ]
              | None -> []))
    | _ -> [] in
  let init_body : string list =
    if is_ref then begin
      let txt =
        match d.dinit with
        | InitExpr e -> let (a, _) = expr_addr ctx e in mangled ^ " = (" ^ a ^ ");"
        | InitListE [ e ] -> let (a, _) = expr_addr ctx e in mangled ^ " = (" ^ a ^ ");"
        | InitCtor [ e ] -> let (a, _) = expr_addr ctx e in mangled ^ " = (" ^ a ^ ");"
        | _ -> "" in
      let pre = flush_pre ctx in
      pre @ [ txt ]
    end else
      (match pointee_rt with
       | RStruct cm | RUnion cm ->
           let mode : construct_mode =
             match d.dinit with
             | NoInit -> DefaultCtor
             | InitExpr e -> (match e.e with EConstruct (_, args) -> Direct args | EInitList items -> BraceInit items | _ -> CopyFrom e)
             | InitCtor args -> Direct args
             | InitListE items -> BraceInit items
             | InitStr _ -> DefaultCtor in
           let txt = construct_into_text ctx ("(&" ^ mangled ^ ")") cm mode in
           let pre = flush_pre ctx in
           pre @ [ txt ]
       | RArray _ ->
           array_init_lines mangled pointee_rt d.dinit
       | _ ->
           let init_txt =
             match d.dinit with
             | NoInit -> ""
             | InitExpr e ->
                 (match e.e with
                  | ELambda lam -> mangled ^ " = " ^ !lambda_fnptr_fwd ctx lam e.at ^ ";"
                  | _ -> mangled ^ " = (" ^ convert_arg ctx pointee_rt false e ^ ");")
             | InitCtor [] -> mangled ^ " = 0;"
             | InitCtor [ a ] -> mangled ^ " = (" ^ convert_arg ctx pointee_rt false a ^ ");"
             | InitCtor _ -> fail "UPLCXX-E4161" d.dat "direct-initialization of scalar with multiple arguments"
             | InitListE [] -> mangled ^ " = 0;"
             | InitListE [ e ] ->
                 (match e.e with
                  | ELambda lam -> mangled ^ " = " ^ !lambda_fnptr_fwd ctx lam e.at ^ ";"
                  | _ -> mangled ^ " = (" ^ convert_arg ctx pointee_rt false e ^ ");")
             | InitListE _ -> fail "UPLCXX-E4161" d.dat "scalar brace initialization with multiple values"
             | InitStr s -> mangled ^ " = " ^ string_of_int (if s = "" then 0 else Char.code s.[0]) ^ ";" in
           let pre = flush_pre ctx in
           pre @ [ init_txt ]) in
  (match init_body with
   | [] -> [ "if(!" ^ guard ^ ") { " ^ guard ^ " = 1; }" ]
   | lines -> [ "if(!" ^ guard ^ ") { " ^ guard ^ " = 1;" ] @ lines @ [ "}" ])

let () = lower_decl_fwd := lower_decl_stmt

(* ---------- function lowering ---------- *)

let prescan_labels (stmt : stmt) (tbl : (string, int) Hashtbl.t) =
  let rec go depth s =
    match s.s with
    | SBlock ss -> List.iter (go (depth + 1)) ss
    | SLabel (n, inner) -> Hashtbl.replace tbl n depth; go depth inner
    | SIf (_, a, b) -> go depth a; (match b with Some bb -> go depth bb | None -> ())
    | SIfConstexpr (_, a, b) -> go depth a; (match b with Some bb -> go depth bb | None -> ())
    | SWhile (_, b) -> go (depth + 1) b
    | SDoWhile (b, _) -> go (depth + 1) b
    | SFor (i, _, _, b) ->
        (match i with Some ii -> go depth ii | None -> ());
        go (depth + 1) b
    | SForRange (_, _, b) -> go (depth + 1) b
    | SSwitch (_, arms) -> List.iter (fun (_, ss) -> List.iter (go (depth + 1)) ss) arms
    | _ -> () in
  go 0 stmt

let make_ctx (st : state) ~(tu : int) ~(cur_class : string option) ~(ret_ty : rty) ~(ret_is_ref : bool) ~(subst : subst) ~(fn_key : string) =
  { st; locals = ref []; raii = ref []; scopes = ref []; loop_marks = ref [];
    break_marks = ref []; block_depth = ref 0; cur_class; cur_subst = subst;
    ret_ty; ret_is_ref; pre = ref []; post = ref []; tmp_ctr = ref 0; tu;
    label_depths = Hashtbl.create 16; decl_depths = Hashtbl.create 16;
    this_override = None; fn_key; friend_of = None }

let param_varinfos (st : state) (params : (string option * rty * bool * expr option) list) (at : loc) : (string * varinfo) list =
  List.mapi (fun i (pn, rt, is_ref, _) ->
    let name =
      match pn with
      | Some n when n <> "" && n <> "..." -> sanitize n
      | _ -> "__p" ^ string_of_int i in
    ignore at;
    let vi =
      if is_ref then
        { vi_name = name; vi_ty = (match rt with RPtr t -> t | t -> t); vi_is_ref = true; vi_is_array = false }
      else
        { vi_name = name; vi_ty = rt; vi_is_ref = false; vi_is_array = (match rt with RArray _ -> true | _ -> false) } in
    (name, vi)) params

let sig_params_text (st : state) (params : (string option * rty * bool * expr option) list) (varinfos : (string * varinfo) list) : string =
  let texts =
    List.mapi (fun i (_, rt, _, _) ->
      let (pname, _) = List.nth varinfos i in
      ctype_decl_of st rt pname) params in
  match texts with [] -> "void" | _ -> String.concat ", " texts

let lower_function_body (ctx : ctx) (fd : funcdef) : string list =
  (match fd.fbody with
   | Some body ->
       prescan_labels body ctx.label_depths;
       enter_scope ctx;
       let lines = lower_stmt ctx body in
       let destroys = exit_scope_destroy ctx in
       let post = flush_pre ctx @ !(ctx.post) in
       lines @ destroys @ post
   | None -> [])

(* ---------- method / free function lowering ---------- *)

let method_signature (st : state) (m : cmethod_c) (owner : string) : string * (string * varinfo) list =
  let varinfos = param_varinfos st m.cm_params m.cm_fd.fat in
  let param_texts =
    let base = sig_params_text st m.cm_params varinfos in
    let base = if fd_is_variadic m.cm_fd then (if base = "void" then "..." else base ^ ", ...") else base in
    if m.cm_fd.fflags.fl_static then base
    else begin
      let this_decl = "struct " ^ owner ^ "* __this" in
      if base = "void" then this_decl else this_decl ^ ", " ^ base
    end in
  let ret_txt = if m.cm_is_ctor || m.cm_is_dtor then "void" else ctype_of st m.cm_ret in
  (ret_txt ^ " " ^ m.cm_mangled ^ "(" ^ param_texts ^ ")", varinfos)

let free_signature (st : state) (c : fn_cand) : string * (string * varinfo) list =
  let varinfos = param_varinfos st c.fc_params c.fc_fd.fat in
  let ret_txt = ctype_of st c.fc_ret in
  let params_txt =
    let base = sig_params_text st c.fc_params varinfos in
    if c.fc_variadic then (if base = "void" then "..." else base ^ ", ...") else base in
  (ret_txt ^ " " ^ c.fc_mangled ^ "(" ^ params_txt ^ ")", varinfos)

let default_return_lines (st : state) (rt : rty) : string list =
  match rt with
  | RVoid -> [ "return;" ]
  | RStruct cm | RUnion cm ->
      [ "struct " ^ cm ^ " __z; memset(&__z, 0, sizeof(__z)); return __z;" ]
  | _ -> [ "return 0;" ]

let lower_ctor_init_lines (ctx : ctx) (fd : funcdef) (owner : string) ~(synthesized : bool) : string list =
  let st = ctx.st in
  let c = get_class st owner in
  let lines = ref [] in
  let emit_step txt =
    let pre = flush_pre ctx in
    let post = post_since ctx (List.length !(ctx.post) - List.length !(ctx.post)) in
    ignore post;
    lines := !lines @ pre @ [ txt ] in
  (* vptr first (before bases? C++ sets vptr after base init; set here and
     again after bases for polymorphic classes) *)
  (match c.cl_bases with
   | [] -> ()
   | _ -> ());
  (* A declared-only (or synthesized) constructor is emitted for every
     class in the TU set even when never called; requiring a default
     constructor for its bases/members then fails spuriously
     ([E4100]).  For such constructors a missing default constructor
     zero-fills the subobject instead.  A defined constructor with an
     explicit initializer never takes this path. *)
  let default_construct_or_zero addr cm =
    if fd.fbody <> None && not synthesized then
      construct_into_text ctx addr cm DefaultCtor
    else
      (try construct_into_text ctx addr cm DefaultCtor
       with Lower_error d ->
         if d.D.code = "UPLCXX-E4100" then
           "memset((" ^ addr ^ "), 0, sizeof(struct " ^ cm ^ "));"
         else raise (Lower_error d)) in
  (* bases in declaration order *)
  List.iteri (fun idx (bm, _, _) ->
    let base_addr = "(&(__this->__base" ^ string_of_int idx ^ "))" in
    let item = List.find_opt (fun (it : init_item) ->
      it.iname = bm || (get_class st bm).cl_short = it.iname
      || String.ends_with ~suffix:("__" ^ it.iname) bm
      || String.ends_with ~suffix:("::" ^ it.iname) bm) fd.finit in
    let txt =
      match item with
      | Some it ->
          if it.ias_expr then
            (match it.iargs with [ e ] -> construct_into_text ctx base_addr bm (CopyFrom e) | _ -> construct_into_text ctx base_addr bm DefaultCtor)
          else if it.ibrace then construct_into_text ctx base_addr bm (BraceInit it.iargs)
          else construct_into_text ctx base_addr bm (Direct it.iargs)
      | None -> default_construct_or_zero base_addr bm in
    emit_step txt) c.cl_bases;
  (if c.cl_polymorphic then
     emit_step (vptr_text_of_ptr st "__this" owner ^ " = (void**)" ^ owner ^ "__vtable;"));
  (* secondary-base vptrs point at this class's secondary vtables *)
  (if c.cl_polymorphic then
     List.iteri (fun i (bm, _, _) ->
       let is_primary =
         i = 0
         && (match c.cl_bases with
             | (b0, _, _) :: _ -> (get_class st b0).cl_polymorphic
             | [] -> false) in
       if is_primary || not (get_class st bm).cl_polymorphic then ()
       else begin
         let prefix =
           "__this->__base" ^ string_of_int i
           ^ (match vptr_owner_path st bm with
              | [] -> ""
              | ps -> "." ^ String.concat "." ps) in
         emit_step (prefix ^ ".__vptr = (void**)" ^ owner ^ "__vtable2_" ^ bm ^ ";")
       end) c.cl_bases);
  (* fields in declaration order *)
  List.iter (fun f ->
    if f.cf_static then () else begin
      let faddr = "(&(__this->" ^ f.cf_name ^ "))" in
      let item = List.find_opt (fun (it : init_item) -> it.iname = f.cf_name) fd.finit in
      match class_of_rty f.cf_ty with
      | Some fm ->
          let txt =
            match item with
            | Some it ->
                if it.ias_expr then
                  (match it.iargs with [ e ] -> construct_into_text ctx faddr fm (CopyFrom e) | _ -> construct_into_text ctx faddr fm DefaultCtor)
                else if it.ibrace then construct_into_text ctx faddr fm (BraceInit it.iargs)
                else construct_into_text ctx faddr fm (Direct it.iargs)
            | None ->
                (match f.cf_init with
                 | Some e ->
                     (match e.e with
                      | EInitList items -> construct_into_text ctx faddr fm (BraceInit items)
                      | _ -> construct_into_text ctx faddr fm (CopyFrom e))
                 | None -> default_construct_or_zero faddr fm) in
          emit_step txt
      | None ->
          (match item with
           | Some it ->
               let vtxt =
                 if it.ias_expr then
                   (match it.iargs with [ e ] -> expr_val ctx e | _ -> "0")
                 else
                   (match it.iargs with [ e ] -> expr_val ctx e | [] -> "0" | e :: _ -> expr_val ctx e) in
               emit_step ("(__this->" ^ f.cf_name ^ ") = (" ^ vtxt ^ ");")
           | None ->
               (match f.cf_init with
                | Some e ->
                    let vtxt =
                      match e.e with
                      | EInitList [ single ] -> expr_val ctx single
                      | EInitList [] -> "0"
                      | _ -> expr_val ctx e in
                    emit_step ("(__this->" ^ f.cf_name ^ ") = (" ^ vtxt ^ ");")
                | None ->
                    if synthesized && not f.cf_is_ref then
                      emit_step ("memset(&(__this->" ^ f.cf_name ^ "), 0, sizeof(" ^ ctype_of st f.cf_ty ^ "));")))
    end) c.cl_fields;
  !lines

let ctx_locals_init ctx varinfos =
  ctx.locals := List.rev varinfos

let lower_method (st : state) (owner : string) (m : cmethod_c) : string =
  let (sig_text, varinfos) = method_signature st m owner in
  let ctx =
    let c0 = make_ctx st ~tu:m.cm_fd.ftu ~cur_class:(Some owner) ~ret_ty:m.cm_ret
      ~ret_is_ref:(cand_of_method m owner).fc_ret_is_ref ~subst:(get_class st owner).cl_subst
      ~fn_key:m.cm_mangled in
    ctx_locals_init c0 varinfos;
    c0 in
  let body_lines =
    if m.cm_fd.fflags.fl_deleted then
      [ "return;" ]
    else if m.cm_is_ctor then begin
      let init_lines = lower_ctor_init_lines ctx m.cm_fd owner ~synthesized:m.cm_synthesized in
      let user_lines =
        if m.cm_fd.fflags.fl_defaulted then [] else lower_function_body ctx m.cm_fd in
      init_lines @ user_lines
    end else if m.cm_is_dtor then begin
      let c = get_class st owner in
      let vptr_lines =
        if c.cl_polymorphic then [ vptr_text_of_ptr st "__this" owner ^ " = (void**)" ^ owner ^ "__vtable;" ] else [] in
      let user_lines =
        if m.cm_fd.fflags.fl_defaulted || m.cm_synthesized then [] else lower_function_body ctx m.cm_fd in
      let member_lines =
        List.rev c.cl_fields |> List.concat_map (fun f ->
          if f.cf_static then [] else
          match f.cf_ty with
          | RArray (el, n) ->
              (match class_of_rty el with
               | Some fm -> [ "{ int32_t __di; for(__di = " ^ string_of_int (n - 1) ^ "; __di >= 0; --__di) " ^ fm ^ "__dtor((__this->" ^ f.cf_name ^ ") + __di); }" ]
               | None -> [])
          | _ ->
              (match class_of_rty f.cf_ty with
               | Some fm -> [ fm ^ "__dtor(&(__this->" ^ f.cf_name ^ "));" ]
               | None -> [])) in
      let base_lines =
        List.rev c.cl_bases |> List.mapi (fun ri (bm, _, _) ->
          let idx = List.length c.cl_bases - 1 - ri in
          bm ^ "__dtor(&(__this->__base" ^ string_of_int idx ^ "));") in
      vptr_lines @ user_lines @ member_lines @ base_lines
    end else begin
      if m.cm_fd.fbody = None then default_return_lines st m.cm_ret
      else lower_function_body ctx m.cm_fd
    end in
  sig_text ^ " {\n" ^ String.concat "\n" body_lines ^ (if body_lines = [] then "" else "\n") ^ "}"


let lower_free_function (st : state) (fd : funcdef) (cand : fn_cand) : string =
  let (sig_text, varinfos) = free_signature st cand in
  let ctx =
    let c0 = make_ctx st ~tu:fd.ftu ~cur_class:None ~ret_ty:cand.fc_ret
      ~ret_is_ref:cand.fc_ret_is_ref ~subst:[] ~fn_key:cand.fc_mangled in
    let c0 = { c0 with friend_of = cand.fc_fd.fflags.fl_friend_of } in
    ctx_locals_init c0 varinfos;
    c0 in
  let body_lines =
    if fd.fflags.fl_deleted then [ "return;" ]
    else if fd.fbody = None then default_return_lines st cand.fc_ret
    else lower_function_body ctx fd in
  let body_lines =
    if fd.fname = "doom_guest_init" && fd.fflags.fl_c_linkage then
      "__uplcxx_init_globals();" :: body_lines
    else body_lines in
  sig_text ^ " {\n" ^ String.concat "\n" body_lines ^ (if body_lines = [] then "" else "\n") ^ "}"

(* ---------- globals ---------- *)

let finalize_static_member_globals (st : state) =
  let remaining = ref [] in
  List.iter (fun g ->
    let segs = List.map fst g.g_qname in
    let is_static_member =
      match List.rev segs with
      | _ :: rev_prefix ->
          let prefix = List.rev rev_prefix in
          let cm = String.concat "__" prefix in
          if prefix <> [] && (Hashtbl.mem st.class_srcs cm) then begin
            let c = get_class st cm in
            List.exists (fun f -> f.cf_name = last_segment g.g_qname) c.cl_static_fields
          end else false
      | [] -> false in
    if is_static_member then begin
      let cm = String.concat "__" (sub_list segs 0 (List.length segs - 1)) in
      let key = static_mangled cm (last_segment g.g_qname) in
      Hashtbl.replace st.static_defs key g
    end else
      remaining := g :: !remaining) !(st.globals);
  st.globals := List.rev !remaining

let dedupe_globals (st : state) =
  let seen = Hashtbl.create 64 in
  let out = ref [] in
  List.iter (fun g ->
    let key = g.g_mangled in
    match Hashtbl.find_opt seen key with
    | Some prev ->
        (* prefer the definition with an initializer *)
        if prev.g_decl.dinit = NoInit && g.g_decl.dinit <> NoInit then begin
          out := g :: List.filter (fun x -> x.g_mangled <> key) !out;
          Hashtbl.replace seen key g
        end
    | None ->
        Hashtbl.replace seen key g;
        out := g :: !out) !(st.globals);
  st.globals := List.rev !out

let global_c_type_decl (st : state) (g : global_c) (rt : rty) (init_txt : string) : string =
  let prefix = if g.g_decl.dstatic then "static " else "" in
  prefix ^ ctype_decl_of st rt g.g_mangled ^ init_txt ^ ";"

let const_global_init_text (st : state) (ctx : ctx) (g : global_c) (rt : rty) : string option =
  match g.g_decl.dinit with
  | InitExpr e ->
      (match eval_const_try st e with
       | Some (CVInt z) ->
           (match rt with
            | RArray _ -> None
            | _ -> Some (" = " ^ Z.to_string z))
       | Some (CVBool b) -> Some (" = " ^ (if b then "1" else "0"))
       | Some (CVFloat f) ->
           Some (" = " ^ Printf.sprintf "%g" f)
       | _ ->
           (* lowered const-ish expression (sizeof, enum names become literals) *)
           (try
              let txt = expr_val ctx e in
              ignore txt;
              None
            with _ -> None))
  | _ -> None

let rec has_class_elem = function
  | RStruct _ | RUnion _ -> true
  | RArray (t, _) -> has_class_elem t
  | _ -> false

(* C brace-initializer text for an array type, recursing into nested
   row initializers; class elements become [0] (runtime-constructed). *)
let rec brace_text (ctx : ctx) (rt : rty) (items : expr list) : string =
  match rt with
  | RArray (el, _) ->
      "{" ^ String.concat ", " (List.map (fun item ->
        match el, item.e with
        | RArray _, EInitList sub -> brace_text ctx el sub
        | (RStruct _ | RUnion _), _ -> "0"
        | _, EInitList [ single ] -> (try expr_val ctx single with _ -> "0")
        | _ -> (try expr_val ctx item with _ -> "0")) items) ^ "}"
  | _ ->
      "{" ^ String.concat ", " (List.map (fun item -> try expr_val ctx item with _ -> "0") items) ^ "}"

let rec array_runtime_inits (ctx : ctx) (addr : string) (rt : rty) (items : expr list) : string list =
  match rt with
  | RArray (el, _) ->
      List.concat_map (fun (i, item) ->
        let a = addr ^ "[" ^ string_of_int i ^ "]" in
        match el with
        | RArray _ ->
            (match item.e with
             | EInitList sub -> array_runtime_inits ctx a el sub
             | _ -> array_runtime_inits ctx a el [])
        | _ ->
            (match class_of_rty el with
             | Some cm ->
                 let mode : construct_mode =
                   match item.e with EInitList sub -> BraceInit sub | _ -> CopyFrom item in
                 let txt = construct_into_text ctx ("(&" ^ a ^ ")") cm mode in
                 let pre = flush_pre ctx in
                 pre @ [ txt ]
             | None -> [])) (List.mapi (fun i x -> (i, x)) items)
  | _ -> []

let emit_global_decl (st : state) (ctx : ctx) (g : global_c) : string * string list =
  let rt = global_ty st g in
  let is_class = is_class_rty rt in
  let const_lines =
    if is_class then None else const_global_init_text st ctx g rt in
  match const_lines with
  | Some init_txt ->
      (global_c_type_decl st g rt init_txt, [])
  | None ->
      let decl_line =
        match rt with
        | RArray _ ->
            (match g.g_decl.dinit with
             | InitListE items ->
                 if has_class_elem rt then global_c_type_decl st g rt ""
                 else global_c_type_decl st g rt (" = " ^ brace_text ctx rt items)
             | _ -> global_c_type_decl st g rt "")
        | _ -> global_c_type_decl st g rt "" in
      (* runtime init lines *)
      let init_lines =
        match rt with
        | RStruct cm | RUnion cm ->
            let mode : construct_mode =
              match g.g_decl.dinit with
              | NoInit -> DefaultCtor
              | InitExpr e ->
                  (match e.e with
                   | EConstruct (_, args) -> Direct args
                   | EInitList items -> BraceInit items
                   | _ -> CopyFrom e)
              | InitCtor args -> Direct args
              | InitListE items -> BraceInit items
              | InitStr _ -> DefaultCtor in
            let txt = construct_into_text ctx ("(&" ^ g.g_mangled ^ ")") cm mode in
            let pre = flush_pre ctx in
            pre @ [ txt ]
        | RArray _ ->
            (match g.g_decl.dinit with
             | InitListE items -> array_runtime_inits ctx g.g_mangled rt items
             | _ -> [])
        | _ ->
            (match g.g_decl.dinit with
             | InitExpr e -> [ g.g_mangled ^ " = (" ^ expr_val ctx e ^ ");" ]
             | InitCtor [ a ] -> [ g.g_mangled ^ " = (" ^ expr_val ctx a ^ ");" ]
             | InitListE [ e ] -> [ g.g_mangled ^ " = (" ^ expr_val ctx e ^ ");" ]
             | _ -> []) in
      (decl_line, init_lines)

let emit_static_member_globals (st : state) (ctx : ctx) : string list * string list =
  let decls = ref [] and inits = ref [] in
  Hashtbl.iter (fun mangled _ ->
    let c = get_class st mangled in
    List.iter (fun f ->
      if f.cf_static then begin
        let sm = static_mangled mangled f.cf_name in
        let oline = Hashtbl.find_opt st.static_defs sm in
        (* effective array bound: deduced from the out-of-line definition
           (or in-class initializer) when the declaration was incomplete *)
        let eff_ty =
          match f.cf_ty with
          | RArray (el, _n) ->
              let count =
                let from_items = function
                  | InitListE xs -> Some (List.length xs)
                  | InitCtor xs -> Some (List.length xs)
                  | InitExpr e -> (match e.e with EInitList xs -> Some (List.length xs) | EStr s -> Some (String.length s + 1) | _ -> None)
                  | InitStr s -> Some (String.length s + 1)
                  | NoInit -> None in
                (match oline with
                 | Some g -> from_items g.g_decl.dinit
                 | None -> (match f.cf_init with Some e -> from_items (InitExpr e) | None -> None)) in
              (match count with Some n when n > 0 -> RArray (el, n) | _ -> f.cf_ty)
          | t -> t in
        let init_expr : expr option =
          match oline with
          | Some g ->
              (match g.g_decl.dinit with InitExpr e -> Some e | InitCtor args -> Some { e = EConstruct (g.g_decl.dty, args); at = g.g_decl.dat } | _ -> f.cf_init)
          | None -> f.cf_init in
        let const_txt =
          match init_expr with
          | Some e ->
              (match class_of_rty eff_ty with
               | Some _ -> None
               | None ->
                   (match eval_const_try st e with
                    | Some (CVInt z) -> Some (Z.to_string z)
                    | Some (CVBool b) -> Some (if b then "1" else "0")
                    | _ -> None))
          | None -> None in
        let emit_scalar_path () =
        (match const_txt with
         | Some t -> decls := !decls @ [ "static " ^ ctype_decl_of st eff_ty sm ^ " = " ^ t ^ ";" ]
         | None ->
             decls := !decls @ [ "static " ^ ctype_decl_of st eff_ty sm ^ ";" ];
             (match class_of_rty eff_ty with
              | Some cm ->
                  let mode =
                    match init_expr with
                    | Some e -> (match e.e with EConstruct (_, args) -> Direct args | EInitList items -> BraceInit items | _ -> CopyFrom e)
                    | None -> DefaultCtor in
                  let txt = construct_into_text ctx ("(&" ^ sm ^ ")") cm mode in
                  let pre = flush_pre ctx in
                  inits := !inits @ pre @ [ txt ]
              | None ->
                  (match init_expr with
                   | Some e -> inits := !inits @ [ sm ^ " = (" ^ expr_val ctx e ^ ");" ]
                   | None -> ()))) in
        (* static member arrays: brace-initialize from the out-of-line
           definition (or in-class initializer) *)
        let array_items : expr list option =
          match eff_ty with
          | RArray _ ->
              (match oline with
               | Some g ->
                   (match g.g_decl.dinit with
                    | InitListE items -> Some items
                    | InitCtor items -> Some items
                    | _ -> None)
               | None ->
                   (match f.cf_init with
                    | Some e -> (match e.e with EInitList items -> Some items | _ -> None)
                    | None -> None))
          | _ -> None in
        (match array_items with
         | Some items ->
             if has_class_elem eff_ty then begin
               decls := !decls @ [ "static " ^ ctype_decl_of st eff_ty sm ^ ";" ];
               inits := !inits @ array_runtime_inits ctx sm eff_ty items
             end else
               decls := !decls @ [ "static " ^ ctype_decl_of st eff_ty sm ^ " = " ^ brace_text ctx eff_ty items ^ ";" ]
         | None -> emit_scalar_path ())
      end) c.cl_static_fields) st.classes;
  (!decls, !inits)

(* ---------- assembly ---------- *)

let c_prelude =
  "typedef signed char int8_t;\n"
  ^ "typedef unsigned char uint8_t;\n"
  ^ "typedef short int16_t;\n"
  ^ "typedef unsigned short uint16_t;\n"
  ^ "typedef int int32_t;\n"
  ^ "typedef unsigned int uint32_t;\n"
  ^ "typedef long long int64_t;\n"
  ^ "typedef unsigned long long uint64_t;\n"
  ^ "typedef int32_t intptr_t;\n"
  ^ "typedef uint32_t uintptr_t;\n"
  ^ "typedef uint32_t size_t;\n"
  ^ "typedef int32_t ssize_t;\n"
  ^ "typedef int32_t ptrdiff_t;\n"
  ^ "void* malloc(uint32_t);\n"
  ^ "void free(void*);\n"
  ^ "void* calloc(uint32_t, uint32_t);\n"
  ^ "void* realloc(void*, uint32_t);\n"
  ^ "void* memcpy(void*, void*, uint32_t);\n"
  ^ "void* memmove(void*, void*, uint32_t);\n"
  ^ "void* memset(void*, int32_t, uint32_t);\n"
  ^ "int32_t memcmp(void*, void*, uint32_t);\n"
  ^ "uint32_t strlen(char*);\n"
  ^ "int32_t strcmp(char*, char*);\n"
  ^ "int32_t strncmp(char*, char*, uint32_t);\n"
  ^ "char* strcpy(char*, char*);\n"
  ^ "char* strncpy(char*, char*, uint32_t);\n"
  ^ "char* strchr(char*, int32_t);\n"
  ^ "int32_t abs(int32_t);\n"
  ^ "int64_t labs(int64_t);\n"
  ^ "int64_t llabs(int64_t);\n"
  ^ "void abort(void);\n"
  ^ "static int32_t __uplcxx_stricmp(const char* a, const char* b) { uint32_t i = 0; for (;;) { int32_t x = (unsigned char)a[i]; int32_t y = (unsigned char)b[i]; if (x >= 65 && x <= 90) x += 32; if (y >= 65 && y <= 90) y += 32; if (x != y) return x - y; if (x == 0) return 0; i++; } }\n"
  ^ "static int32_t __uplcxx_strncasecmp(const char* a, const char* b, uint32_t n) { uint32_t i = 0; while (i < n) { int32_t x = (unsigned char)a[i]; int32_t y = (unsigned char)b[i]; if (x >= 65 && x <= 90) x += 32; if (y >= 65 && y <= 90) y += 32; if (x != y) return x - y; if (x == 0) return 0; i++; } return 0; }\n"
  ^ "static char* __uplcxx_strdup(const char* s) { uint32_t n = strlen((char*)s) + 1; char* p = (char*)malloc(n); if (p) { uint32_t i = 0; while (i < n) { p[i] = s[i]; i++; } } return p; }\n"
  ^ "extern int32_t __uplcxx_init_done_flag;\n"
  ^ "void __uplcxx_init_globals(void);\n"

let prelude_cpp =
  "extern \"C\" void __uplcxx_init_globals();\n"
  ^ "namespace std {\n"
  ^ "template <typename T> T min(const T& a, const T& b) { return b < a ? a : b; }\n"
  ^ "template <typename T> T max(const T& a, const T& b) { return a < b ? b : a; }\n"
  ^ "template <typename T> T clamp(const T& v, const T& lo, const T& hi) { return v < lo ? lo : (hi < v ? hi : v); }\n"
  ^ "template <typename T> void swap(T& a, T& b) { T t = a; a = b; b = t; }\n"
  ^ "template <typename T> T move(T& x) { return x; }\n"
  ^ "struct nothrow_t { int32_t __dummy; };\n"
  ^ "extern const nothrow_t nothrow;\n"
  ^ "}\n"
  ^ "const std::nothrow_t std::nothrow = {0};\n"
  ^ "namespace uplcxx {\n"
  ^ "inline void run_constructors() { __uplcxx_init_globals(); }\n"
  ^ "inline void heap_reset() {}\n"
  ^ "}\n"
  ^ "extern \"C\" {\n"
  ^ "void* uplcxx_malloc(unsigned int n) { return malloc(n); }\n"
  ^ "void uplcxx_free(void* p) { free(p); }\n"
  ^ "void uplcxx_heap_reset() {}\n"
  ^ "void uplcxx_run_ctors() { __uplcxx_init_globals(); }\n"
  ^ "}\n"

let find_slot_method (st : state) (mangled : string) (key : string) : cmethod_c option =
  let rec go cm =
    let c = get_class st cm in
    match List.find_opt (fun m -> m.cm_key = key) c.cl_methods with
    | Some m -> Some m
    | None ->
        let rec gb = function
          | [] -> None
          | (bm, _, _) :: rest -> (match go bm with Some r -> Some r | None -> gb rest) in
        gb c.cl_bases in
  go mangled

let rec collect_class_deps (rt : rty) : string list =
  match rt with
  | RStruct m -> [ m ]
  | RUnion m -> [ m ]
  | RArray (t, _) -> collect_class_deps t
  | RPtr _ -> []
  | _ -> []

let lower_program_to_c (prog : program) (exports : string list) : (string, D.t) result =
  let st = new_state exports in
  try
    (* TU-indexed registration (prelude first with tu = -1) *)
    let register_tu tu (t : tu) =
      st.cur_tu <- tu;
      List.iter (fun d ->
        (match d with
         | TVar (q, decl) ->
             let g = { g_qname = q; g_mangled = (if decl.dstatic then "__tu" ^ string_of_int tu ^ "__" ^ sanitize (last_segment q) else qname_mangle (List.map (fun (n, _) -> (n, [])) q));
                       g_ty = RVoid; g_decl = decl; g_tu = tu; g_is_static_member_of = None } in
             st.globals := g :: !(st.globals);
             Hashtbl.replace st.global_by_name (last_segment q) g;
             Hashtbl.replace st.globals_by_key (qual_key q) g;
             if decl.dstatic then Hashtbl.replace st.globals_by_short_tu (string_of_int tu ^ ":" ^ last_segment q) g
         | _ -> register_tdecl st d)) t.tu_decls in
    (match Uplc_cxx_parse.parse ~tu:(-1) ~filename:"<uplcxx-prelude>" ~include_dirs:[] ~cpp:false prelude_cpp with
     | Ok pre -> List.iter (register_tu (-1)) pre.tus
     | Error d -> raise (Lower_error d));
    List.iteri (fun i t -> register_tu i t) prog.tus;
    timing_log (Printf.sprintf "registered: classes=%d tmpl=%d free_keys=%d globals=%d"
      (Hashtbl.length st.class_srcs) (Hashtbl.length st.tmpl_classes)
      (Hashtbl.length st.free_fns) (List.length !(st.globals)));
    dedupe_globals st;
    finalize_static_member_globals st;
    (* static_asserts from all TUs (with empty subst; template ones checked at instantiation sites) *)
    List.iter (fun (e, msg, at, sub) ->
      let e' = subst_expr sub e in
      match eval_const_try st e' with
      | Some (CVInt z) when Z.equal z Z.zero ->
          fail "UPLCXX-E4200" at ("static_assert failed" ^ (match msg with Some m -> ": " ^ m | None -> ""))
      | Some (CVBool false) ->
          fail "UPLCXX-E4200" at ("static_assert failed" ^ (match msg with Some m -> ": " ^ m | None -> ""))
      | _ -> ()) !(st.static_asserts);
    (* worklist lowering *)
    let lowered_classes = Hashtbl.create 64 in
    let lowered_fns = Hashtbl.create 64 in
    let method_bodies = ref [] in
    let free_bodies = ref [] in
    let init_lines_ref = ref None in
    let rec collect_free_fds () : funcdef list =
      Hashtbl.fold (fun _ l acc -> acc @ l) st.free_fns [] in
    let pick_free_def (fds : funcdef list) : funcdef option =
      match List.find_opt (fun fd -> fd.fbody <> None) fds with
      | Some fd -> Some fd
      | None -> (match fds with fd :: _ -> Some fd | [] -> None) in
    let all_free_defs () : funcdef list =
      let by_mangled = Hashtbl.create 64 in
      List.iter (fun fd ->
        let cand = (try cand_of_free st fd with Lower_error _ -> raise Type_fail) in
        let prev = Hashtbl.find_opt by_mangled cand.fc_mangled in
        (match prev with
         | Some pf when pf.fbody <> None -> ()
         | _ -> Hashtbl.replace by_mangled cand.fc_mangled fd)) (collect_free_fds ());
      Hashtbl.fold (fun _ fd acc -> fd :: acc) by_mangled [] in
    let worklist_round = ref 0 in
    let rec worklist () =
      incr worklist_round;
      let progress = ref false in
      (* init globals once (its lowering may instantiate templates) *)
      (match !init_lines_ref with
       | Some _ -> ()
       | None ->
           let ctx = make_ctx st ~tu:0 ~cur_class:None ~ret_ty:RVoid ~ret_is_ref:false ~subst:[] ~fn_key:"" in
           let all_inits = ref [] in
           List.iter (fun g ->
             let (_, inits) = emit_global_decl st ctx g in
             all_inits := !all_inits @ inits) (List.rev !(st.globals));
           let (_, sinits) = emit_static_member_globals st ctx in
           all_inits := !all_inits @ sinits;
           List.iter (fun (mangled, rt, decl) ->
             (* local statics are zero-initialized globals; init happens at guard site *)
             ignore (mangled, rt, decl)) !(st.local_statics);
           init_lines_ref := Some !all_inits;
           timing_log "worklist: globals init done";
           progress := true);
      (* classes snapshot *)
      let class_keys = Hashtbl.fold (fun k _ acc -> k :: acc) st.class_srcs [] in
      List.iter (fun mangled ->
        if not (Hashtbl.mem lowered_classes mangled) then begin
          Hashtbl.replace lowered_classes mangled ();
          if timing_enabled then timing_log ("worklist: class " ^ mangled);
          progress := true;
          let c = get_class st mangled in
          let seen = Hashtbl.create 32 in
          List.iter (fun m ->
            if Hashtbl.mem seen m.cm_mangled then () else begin
              Hashtbl.replace seen m.cm_mangled ();
              if timing_enabled then timing_log ("worklist: method " ^ mangled ^ "::" ^ m.cm_mangled);
              (match List.find_opt (fun x -> x.cm_mangled = m.cm_mangled && x.cm_fd.fbody <> None) c.cl_methods with
               | Some def ->
                   if def.cm_mangled <> m.cm_mangled then ()
                   else begin
                     let txt = lower_method st mangled def in
                     method_bodies := !method_bodies @ [ txt ]
                   end
               | None ->
                   let txt = lower_method st mangled m in
                   method_bodies := !method_bodies @ [ txt ])
            end) c.cl_methods
        end) class_keys;
      timing_log (Printf.sprintf "worklist: classes done (%d lowered)" (Hashtbl.length lowered_classes));
      (* free functions snapshot *)
      let free_defs = all_free_defs () in
      timing_log (Printf.sprintf "worklist: free defs computed (%d)" (List.length free_defs));
      List.iter (fun fd ->
        let cand = cand_of_free st fd in
        if Hashtbl.mem lowered_fns cand.fc_mangled then () else begin
          Hashtbl.replace lowered_fns cand.fc_mangled ();
          progress := true;
          if cand.fc_mangled = "__uplcxx_init_globals" then ()
          else if is_builtin_c cand.fc_mangled && fd.fbody = None then ()
          else if fd.fbody = None && List.exists (fun x -> x.fname = fd.fname && x.fbody <> None) (collect_free_fds ()) then ()
          else begin
            let txt = lower_free_function st fd cand in
            free_bodies := !free_bodies @ [ txt ]
          end
        end) free_defs;
      timing_log (Printf.sprintf "worklist round %d progress=%b classes=%d/%d fns=%d/%d methods=%d free=%d helpers=%d"
        !worklist_round !progress
        (Hashtbl.length lowered_classes) (Hashtbl.length st.class_srcs)
        (Hashtbl.length lowered_fns) (Hashtbl.length st.free_fns)
        (List.length !method_bodies) (List.length !free_bodies)
        (Hashtbl.length st.helper_defs));
      if !progress then worklist () in
    worklist ();
    timing_log "worklist done";
    (* ---- emit ---- *)
    let out = Buffer.create 65536 in
    let emit s = Buffer.add_string out s; Buffer.add_char out '\n' in
    emit c_prelude;
    (* enum typedefs *)
    (* every enum ever registered (including block-scope enums since
       scoped out of [st.enums]) needs its C typedef *)
    Hashtbl.iter (fun m ed ->
      let under = match ed.eunder with Some t -> ctype_of st (resolve_ty st [] ed.eat t) | None -> "int32_t" in
      emit ("typedef " ^ under ^ " " ^ m ^ ";")) st.seen_enums;
    (* forward declarations *)
    let all_class_mangled =
      Hashtbl.fold (fun k _ acc -> k :: acc) st.classes [] in
    List.iter (fun m ->
      let c = get_class st m in
      emit ((if c.cl_is_union then "union " else "struct ") ^ m ^ ";")) all_class_mangled;
    (* struct definitions in dependency order *)
    let struct_emitted = Hashtbl.create 64 in
    let rec emit_struct m =
      if Hashtbl.mem struct_emitted m then () else begin
        Hashtbl.replace struct_emitted m ();
        let c = get_class st m in
        List.iter (fun (bm, _, _) -> emit_struct bm) c.cl_bases;
        List.iter (fun f ->
          let deps = collect_class_deps f.cf_ty in
          List.iter emit_struct deps) c.cl_fields;
        let kw = if c.cl_is_union then "union" else "struct" in
        emit (kw ^ " " ^ m ^ " {");
        let field_text f =
          let bw_txt = match f.cf_bw with Some w when w > 0 -> " : " ^ string_of_int w | _ -> "" in
          "  " ^ ctype_decl_of st f.cf_ty f.cf_name ^ bw_txt ^ ";" in
        if c.cl_is_union then begin
          if c.cl_fields = [] then emit "int32_t __dummy;";
          List.iter (fun f -> emit (field_text f)) c.cl_fields
        end else begin
          let has_poly_base =
            match c.cl_bases with (bm, _, _) :: _ -> (get_class st bm).cl_polymorphic | [] -> false in
          if c.cl_polymorphic && not has_poly_base then emit "  void** __vptr;";
          List.iteri (fun i (bm, bt, _) ->
            emit ("  " ^ ctype_decl_of st bt ("__base" ^ string_of_int i) ^ ";")) c.cl_bases;
          List.iter (fun f -> emit (field_text f)) c.cl_fields;
          if c.cl_fields = [] && c.cl_bases = [] && not (c.cl_polymorphic && not has_poly_base) then
            emit "  int32_t __dummy;"
        end;
        emit "};"
      end in
    List.iter emit_struct all_class_mangled;
    (* vtables: deleting destructors, primary tables, and secondary
       tables (for non-primary polymorphic bases) whose thunks adjust
       [this] by the subobject offset before calling the override *)
    List.iter (fun m ->
      let c = get_class st m in
      if c.cl_polymorphic && find_dtor st m <> None then begin
        let dealloc = dealloc_text_for st m false "__this" (string_of_int (lp64_size_of st (RStruct m))) in
        emit ("static void " ^ m ^ "__dtor_del(struct " ^ m ^ "* __this) { " ^ m ^ "__dtor(__this); " ^ dealloc ^ "; }")
      end) all_class_mangled;
    List.iter (fun m ->
      let c = get_class st m in
      if c.cl_polymorphic then begin
        let slots =
          List.map (fun key ->
            if String.starts_with ~prefix:"~" key && find_dtor st m <> None then m ^ "__dtor_del"
            else
              (match find_slot_method st m key with
               | Some meth ->
                   if meth.cm_fd.fflags.fl_pure && meth.cm_fd.fbody = None then "__v2_pure_virtual"
                   else meth.cm_mangled
               | None -> "__v2_pure_virtual")) c.cl_vtable in
        let entries = String.concat ", " (List.map (fun s -> "(void*)" ^ s) slots) in
        emit ("static void* " ^ m ^ "__vtable[" ^ string_of_int (max 1 (List.length slots)) ^ "] = {" ^ (if slots = [] then "(void*)0" else entries) ^ "};");
        let primary_idx =
          match c.cl_bases with
          | (bm, _, _) :: _ when (get_class st bm).cl_polymorphic -> Some 0
          | _ -> None in
        List.iteri (fun i (bm, _, _) ->
          if Some i = primary_idx then ()
          else if not (get_class st bm).cl_polymorphic then ()
          else begin
            let bc = get_class st bm in
            let off = base_offset st m bm in
            let entries =
              List.map (fun key ->
                let thunk_name = m ^ "__thunk_" ^ bm ^ "_" ^ sanitize key in
                let (target_mangled, ret_rt, params) =
                  if String.starts_with ~prefix:"~" key then
                    (match find_dtor st m with
                     | Some _ -> (m ^ "__dtor_del", RVoid, [])
                     | None -> ("__v2_pure_virtual", RVoid, []))
                  else
                    (match find_slot_method st m key with
                     | Some meth when not (meth.cm_fd.fflags.fl_pure && meth.cm_fd.fbody = None) ->
                         (meth.cm_mangled, meth.cm_ret, meth.cm_params)
                     | _ -> ("__v2_pure_virtual", RVoid, [])) in
                if target_mangled = "__v2_pure_virtual" then "__v2_pure_virtual"
                else begin
                  let param_decls =
                    List.mapi (fun j (_, pt, _, _) -> ctype_decl_of st pt ("__a" ^ string_of_int j)) params in
                  let arg_names = List.mapi (fun j _ -> "__a" ^ string_of_int j) params in
                  let adj_this =
                    if off = 0 then "((struct " ^ m ^ "*)__this)"
                    else "((struct " ^ m ^ "*)((char*)__this - " ^ string_of_int off ^ "))" in
                  let call =
                    target_mangled ^ "(" ^ adj_this
                    ^ (match arg_names with [] -> "" | _ -> ", " ^ String.concat ", " arg_names) ^ ")" in
                  let body = if ret_rt = RVoid then call ^ "; }" else "return " ^ call ^ "; }" in
                  emit ("static " ^ ctype_of st ret_rt ^ " " ^ thunk_name
                        ^ "(struct " ^ bm ^ "* __this"
                        ^ (match param_decls with [] -> "" | _ -> ", " ^ String.concat ", " param_decls)
                        ^ ") { " ^ body);
                  thunk_name
                end) bc.cl_vtable in
            let entries_txt = String.concat ", " (List.map (fun s -> "(void*)" ^ s) entries) in
            emit ("static void* " ^ m ^ "__vtable2_" ^ bm ^ "[" ^ string_of_int (max 1 (List.length entries))
                  ^ "] = {" ^ (if entries = [] then "(void*)0" else entries_txt) ^ "};")
          end) c.cl_bases
      end) all_class_mangled;
    emit "static int32_t __v2_pure_virtual(void* a, void* b, void* c, void* d, void* e, void* f, void* g, void* h) { (void)a; (void)b; (void)c; (void)d; (void)e; (void)f; (void)g; (void)h; return 0; }";
    (* globals *)
    let init_ctx = make_ctx st ~tu:0 ~cur_class:None ~ret_ty:RVoid ~ret_is_ref:false ~subst:[] ~fn_key:"" in
    List.iter (fun g ->
      let (decl_line, _) = emit_global_decl st init_ctx g in
      emit decl_line) (List.rev !(st.globals));
    let (static_decls, _) = emit_static_member_globals st init_ctx in
    List.iter emit static_decls;
    List.iter (fun (mangled, rt, _) ->
      emit ("static " ^ ctype_decl_of st rt mangled ^ ";");
      emit ("static int32_t " ^ mangled ^ "_guard;")) !(st.local_statics);
    (* prototypes *)
    let proto_seen = Hashtbl.create 128 in
    let emit_proto proto_sig =
      if Hashtbl.mem proto_seen proto_sig then () else begin
        Hashtbl.replace proto_seen proto_sig ();
        emit (proto_sig ^ ";")
      end in
    List.iter (fun m ->
      let c = get_class st m in
      let seen2 = Hashtbl.create 32 in
      List.iter (fun meth ->
        if Hashtbl.mem seen2 meth.cm_mangled then () else begin
          Hashtbl.replace seen2 meth.cm_mangled ();
          let preferred =
            match List.find_opt (fun x -> x.cm_mangled = meth.cm_mangled && x.cm_fd.fbody <> None) c.cl_methods with
            | Some d -> d
            | None -> meth in
          let (sig_text, _) = method_signature st preferred m in
          emit_proto sig_text
        end) c.cl_methods) all_class_mangled;
    List.iter (fun fd ->
      let cand = cand_of_free st fd in
      let (sig_text, _) = free_signature st cand in
      emit_proto sig_text) (all_free_defs ());
    (* helpers *)
    Hashtbl.iter (fun name thunk -> emit (thunk ())) st.helper_defs;
    ignore (Hashtbl.length st.helper_defs);
    (* init globals function *)
    emit ("int32_t __uplcxx_init_done_flag;");
    emit "void __uplcxx_init_globals(void) {";
    emit "if(__uplcxx_init_done_flag) return;";
    emit "__uplcxx_init_done_flag = 1;";
    List.iter emit (Option.value !init_lines_ref ~default:[]);
    emit "}";
    (* bodies *)
    List.iter emit !method_bodies;
    List.iter emit !free_bodies;
    (* entry shim *)
    let has_main =
      List.exists (fun fd -> fd.fname = "main") (all_free_defs ()) in
    let doom_abi =
      List.for_all (fun n -> List.exists (fun fd -> fd.fname = n && fd.fflags.fl_c_linkage) (all_free_defs ()))
        [ "doom_guest_init"; "doom_guest_tick"; "doom_guest_fb_ptr" ] in
    (if has_main then begin
       let main_fd = List.find (fun fd -> fd.fname = "main") (all_free_defs ()) in
       let dummies =
         List.map (fun p ->
           let rt = resolve_param_ty st [] p.pat (fst (strip_ref_ty p.pty)) in
           "(" ^ ctype_of st rt ^ ")0") main_fd.fparams in
       emit ("int main(void) { __uplcxx_init_globals(); return __uplcxx_user_main(" ^ String.concat ", " dummies ^ "); }")
     end else if doom_abi then ()
     else if exports <> [] || List.exists (fun fd -> fd.fname = "test_run") (all_free_defs ()) then begin
       let exp = match exports with e :: _ -> e | [] -> "test_run" in
       (match List.find_opt (fun fd -> fd.fname = exp) (all_free_defs ()) with
        | Some fd ->
            let cand = cand_of_free st fd in
            let dummies =
              List.map (fun (_, rt, _, _) -> "(" ^ ctype_of st rt ^ ")0") cand.fc_params in
            let call = cand.fc_mangled ^ "(" ^ String.concat ", " dummies ^ ")" in
            (match cand.fc_ret with
             | RVoid -> emit ("int main(void) { __uplcxx_init_globals(); " ^ call ^ "; return 0; }")
             | _ -> emit ("int main(void) { __uplcxx_init_globals(); return (int32_t)(" ^ call ^ "); }"))
        | None -> fail "UPLCXX-E4210" dummy_loc ("export '" ^ exp ^ "' not found"))
     end else
       fail "UPLCXX-E4211" dummy_loc "no main function and no doom_guest_* exports in program");
    Ok (Buffer.contents out)
  with
  | Lower_error d -> Error d
  | Type_fail -> Error (D.error ~code:"UPLCXX-E4999" ~message:"internal type deduction failure" ~origin:D.Lowering ~language_id:"uplcxx" ())

