(* Direct C99 -> UPLC backend for uplcrane-v2 (see .mli).
   Memory-resident locals: every C variable lives in a shadow-stack frame
   slot or in the ILP32 image, so loops only carry the frame base through
   their Z-combinator back-edge (FuncKind::Loop arity 1 structured,
   arity 2 in goto/pc mode) and arbitrary break/continue/return/goto are
   generation-time continuations plus tagged loop exits. *)
open Uplc_c_v2_ast
module U = Cabol_uplc.Uplc_ast
module D = Cabol_backend.Diagnostic

exception V2Error of D.t

let fail at message =
  raise (V2Error (D.error ~code:"UPLCC-V2-E4001" ~message ~primary:at
                    ~origin:D.Backend ~language_id:"uplc_c_v2" ()))

let image_base = 0x1000
let heap_ptr_addr = 0xFF0
let stack_top = 0xF00000
let linear_mem_size = 32 * 1024 * 1024

let fresh_counter = ref 0
let fresh prefix =
  incr fresh_counter;
  let n = !fresh_counter in
  U.Name (prefix ^ string_of_int n, n)

let align_up x a = if a <= 1 then x else ((x + a - 1) / a) * a

(* ---------- program context ---------- *)

type global_info = {
  gi_name : string;
  gi_ty : ty;
  gi_addr : int;
  gi_init : expr option;
  gi_const : bool;
  gi_bss : bool;
}

type func_info = {
  fi_def : fn_def;
  fi_index : int;
  fi_frame_size : int;
  fi_param_offsets : int list;
  fi_decl_offsets : (int, int) Hashtbl.t; (* decl id -> frame offset *)
  fi_decl_tys : (int, ty) Hashtbl.t; (* decl id -> resolved type *)
  fi_compound_offsets : (int, int) Hashtbl.t; (* compound id -> frame offset *)
  fi_compound_tys : (int, ty) Hashtbl.t; (* compound id -> resolved type *)
  fi_pc_offset : int option; (* goto/pc-mode program-counter slot *)
}

type pctx = {
  prog : program;
  structs : (string, struct_def) Hashtbl.t;
  enum_consts : (string, Z.t) Hashtbl.t;
  funcs : func_info array;
  fidx : (string, int) Hashtbl.t;
  func_ret : (string, ty) Hashtbl.t;
  globals : global_info list;
  gmap : (string, global_info) Hashtbl.t;
  externs : (string, unit) Hashtbl.t;
  statics : (int * int, int) Hashtbl.t; (* (fn idx, decl id) -> addr *)
  compound_temps : (int, int * ty) Hashtbl.t; (* file-scope compound id -> (addr, ty) *)
  strings : (string, int) Hashtbl.t;
  image : bytes;
  heap_start : int;
  max_frame : int;
  max_args : int;
  export_fns : int list;
  doom_abi : bool; (* doom_guest_* exports present: host Constr0 ABI *)
  stack_top : int;
}

let fail_unreach msg = fail { filename = "<uplcrane-v2>"; line_start = 1; line_end = 1; col_start = 0; col_end = 0 } msg

(* ---------- type layout (ILP32, packed-aware) ---------- *)

(* Bitfield field-name encodings (parser -> layout):
   declaration names: "<orig>$bf<width>" (named) or "$bfpad<width>"
   (unnamed padding / zero-width); layout names: "$BFL<width>.<bitpos>.<orig>".
   The declared integer type travels in the entry's [ty] unchanged. *)
let bf_decl_parse name : (string option * int) option =
  let n = String.length name in
  let digits_from i =
    if i >= n then None
    else
      let j = ref i in
      while !j < n && name.[!j] >= '0' && name.[!j] <= '9' do incr j done;
      if !j <> n || !j = i then None
      else Some (int_of_string (String.sub name i (!j - i)))
  in
  if String.starts_with ~prefix:"$bfpad" name then
    Option.map (fun w -> (None, w)) (digits_from 6)
  else begin
    let rec find i =
      if i + 3 > n then None
      else if String.sub name i 3 = "$bf" then
        (match digits_from (i + 3) with
         | Some w -> Some (Some (String.sub name 0 i), w)
         | None -> find (i + 1))
      else find (i + 1)
    in
    if String.starts_with ~prefix:"$BFL" name then None else find 0
  end

let bf_layout_parse name : (int * int * string) option =
  if not (String.starts_with ~prefix:"$BFL" name) then None
  else begin
    let rest = String.sub name 4 (String.length name - 4) in
    match String.split_on_char '.' rest with
    | [ w; b; orig ] ->
        (match int_of_string_opt w, int_of_string_opt b with
         | Some w, Some b -> Some (w, b, orig)
         | _ -> None)
    | _ -> None
  end

let bf_is_padding_layout name =
  match bf_layout_parse name with Some (_, _, "") -> true | _ -> false

let bf_layout_name width bitpos orig =
  "$BFL" ^ string_of_int width ^ "." ^ string_of_int bitpos ^ "." ^ orig

let field_entry_name_match n field =
  match bf_layout_parse n with
  | Some (_, _, orig) -> orig = field
  | None -> n = field

(* Array length implied by an initializer item list: positional count,
   raised past any "#<index>" array designator. *)
let init_list_len (items : (string option * expr) list) : int =
  let len = ref 0 and idx = ref 0 in
  List.iter
    (fun (d, _) ->
      (match d with
       | Some f when String.starts_with ~prefix:"#" f ->
           (match int_of_string_opt (String.sub f 1 (String.length f - 1)) with
            | Some n -> idx := n
            | None -> ())
       | _ -> ());
      incr idx;
      len := max !len !idx)
    items;
  !len



let rec flatten_fields ctx fields pack =
  (* Returns [(name, ty, offset)] with anonymous aggregates spliced in.
     Bitfields (parser-encoded in the field name) are allocated SysV/ILP32
     style: consecutive bitfields of one declared type pack into a storage
     unit of that type's size; a bitfield that does not fit, a type change,
     a non-bitfield member, or a zero-width field starts a new unit.
     Zero-width aligns the next allocation to the declared type boundary. *)
  let offset = ref 0 and max_align = ref 1 in
  let order = ref [] in
  let unit_ty : ty option ref = ref None in
  let unit_start = ref 0 and unit_used = ref 0 and unit_cap = ref 0 in
  let close_unit () = unit_ty := None in
  let add_field name fty =
    close_unit ();
    (* Descent 3.8: a trailing flexible array member [T data[]]
       contributes size 0 at the aligned end of the fixed fields. *)
    (match fty with
     | Array (el, len) when len < 0 ->
         let _sz, al = size_align ctx el in
         let eff = min al pack in
         let off = align_up !offset eff in
         order := (name, fty, off) :: !order;
         max_align := max !max_align al;
         offset := off
     | _ ->
         let sz, al = size_align ctx fty in
         let eff = min al pack in
         let off = align_up !offset eff in
         order := (name, fty, off) :: !order;
         max_align := max !max_align al;
         offset := off + sz)
  in
  let add_bitfield orig width fty =
    let sz, al = size_align ctx fty in
    let eff = min al pack in
    max_align := max !max_align al;
    if width = 0 then begin
      close_unit ();
      offset := align_up !offset eff;
      order := (bf_layout_name 0 0 "", fty, !offset) :: !order
    end else begin
      let cap = sz * 8 in
      let same_unit =
        (match !unit_ty with Some t -> t = fty | None -> false)
        && !unit_used + width <= !unit_cap
      in
      if not same_unit then begin
        close_unit ();
        let start = align_up !offset eff in
        unit_ty := Some fty;
        unit_start := start;
        unit_cap := cap;
        unit_used := 0;
        offset := start + sz
      end;
      let bitpos = !unit_used in
      unit_used := !unit_used + width;
      let orig_name = match orig with Some n -> n | None -> "" in
      order := (bf_layout_name width bitpos orig_name, fty, !unit_start) :: !order
    end
  in
  List.iter
    (fun (name, fty) ->
      match bf_decl_parse name with
      | Some (orig, w) -> add_bitfield orig w fty
      | None ->
          if name = "" then begin
            close_unit ();
            match struct_layout_of ctx fty with
            | Some (inner, _, _) ->
                (* anonymous member: fields at current offset, no padding of
                   the member itself beyond field alignment *)
                List.iter (fun (n, t, o) ->
                  let sz, al = size_align ctx t in
                  ignore sz;
                  let eff = min al pack in
                  let off = align_up (!offset + o) eff in
                  (* keep relative offsets for packed inner structs *)
                  let off = if pack <= 1 then !offset + o else off in
                  order := (n, t, off) :: !order;
                  max_align := max !max_align al;
                  offset := max !offset (off + (size_align ctx t |> fst))) inner
            | None -> add_field name fty
          end else add_field name fty)
    fields;
  (List.rev !order, !offset, !max_align)

and struct_layout_of ctx ty =
  let layout_fields fields pack =
    let flat, end_off, max_al = flatten_fields ctx fields pack in
    let eff = min max_al pack in
    (flat, align_up end_off eff, eff)
  in
  match ty with
  | Struct (_, fields, pack) -> Some (layout_fields fields pack)
  | Union (_, fields, pack) ->
      let flat =
        List.map
          (fun (n, t) ->
            match bf_decl_parse n with
            | Some (orig, w) ->
                (bf_layout_name w 0 (match orig with Some o -> o | None -> ""), t, 0)
            | None -> (n, t, 0))
          fields
      in
      let max_sz =
        List.fold_left
          (fun m (_, t) ->
            max m
              (match t with
               | Array (_, len) when len < 0 -> 0 (* flexible member *)
               | _ -> size_align ctx t |> fst))
          0 fields
      in
      let max_al =
        List.fold_left (fun m (_, t) -> max m (size_align ctx t |> snd)) 1 fields
      in
      Some (flat, align_up max_sz (min max_al pack), min max_al pack)
  | Named tag ->
      (match Hashtbl.find_opt ctx.structs tag with
       | None -> None (* enum tag: no aggregate layout *)
       | Some d ->
           let ty' =
             if d.skind = `Struct then Struct (tag, d.sfields, d.spack)
             else Union (tag, d.sfields, d.spack)
           in
           struct_layout_of ctx ty')
  | _ -> None

and size_align ctx ty =
  match ty with
  | Void -> (0, 1)
  | Int { bits; _ } -> let b = (bits + 7) / 8 in (b, min b 4)
  | FloatTy bits -> let b = bits / 8 in (b, min b 4)
  | Ptr _ -> (4, 4)
  | Fn _ -> (4, 4)
  | Array (el, len) ->
      if len < 0 then fail_unreach "incomplete array type has no size";
      let sz, al = size_align ctx el in
      (sz * len, al)
  | (Struct _ | Union _) ->
      (match struct_layout_of ctx ty with
       | Some (_, total, al) -> (total, al)
       | None -> fail_unreach "bad aggregate type")
  | Named _ ->
      (match struct_layout_of ctx ty with
       | Some (_, total, al) -> (total, al)
       | None -> (4, 4)) (* enum tag *)

let resolve ctx ty =
  match ty with
  | Named tag ->
      (match Hashtbl.find_opt ctx.structs tag with
       | Some d ->
           if d.skind = `Struct then Struct (tag, d.sfields, d.spack)
           else Union (tag, d.sfields, d.spack)
       | None -> i32_ty) (* enum tag *)
  | t -> t

let ty_size ctx ty = size_align ctx ty |> fst

(* ---------- C99 6.7.9 brace-elided aggregate initializers ---------- *)
(* An initializer list for an aggregate may omit the braces around
   subaggregates: flat scalar elements fill successive subobjects in
   declaration order, while a braced element initializes exactly one
   subobject and unbraced elements after it resume with the following
   subobject.  [expand_init_list] rewrites such a list into the fully
   braced form the image/frame writers already consume, preserving
   designators (a designated element resumes flat filling inside the
   designated subobject) and leaving partially filled subobjects to
   the writers' zero-initialization. *)

let rec is_braced_init (e : expr) : bool =
  match e.node with
  | InitList _ | CompoundLit _ -> true
  | Cast (_, inner) -> is_braced_init inner
  | _ -> false

let rec braced_items (e : expr) : (string option * expr) list =
  match e.node with
  | InitList items -> items
  | CompoundLit (_, _, items) -> items
  | Cast (_, inner) -> braced_items inner
  | _ -> fail e.at "initializer element is not brace-enclosed"

let is_aggregate_ty ctx ty =
  match resolve ctx ty with Array _ | Struct _ | Union _ -> true | _ -> false

let init_fields_of ctx ty_r at =
  match struct_layout_of ctx ty_r with
  | Some (fields, _, _) ->
      List.filter (fun (n, _, _) -> not (bf_is_padding_layout n)) fields
  | None -> fail at "bad aggregate type in initializer"

let rec expand_init_list (ctx : pctx) (ty : ty)
    (items : (string option * expr) list) : (string option * expr) list =
  match resolve ctx ty with
  | Array (el, alen) ->
      let idx = ref 0 and acc = ref [] in
      let rec go = function
        | [] -> List.rev !acc
        | (d, (v : expr)) :: tl ->
            let start =
              match d with
              | Some f when String.starts_with ~prefix:"#" f ->
                  (match int_of_string_opt (String.sub f 1 (String.length f - 1)) with
                   | Some n -> idx := n; n
                   | None -> fail v.at "malformed array designator")
              | Some _ -> fail v.at "field designator in an array initializer"
              | None -> !idx
            in
            if alen >= 0 && (start < 0 || start >= alen) then
              fail v.at "array initializer index out of bounds";
            if is_braced_init v then begin
              acc := (d, expand_braced ctx el v) :: !acc; idx := start + 1; go tl
            end else if is_aggregate_ty ctx el then begin
              let sub, rest = consume_subobj ctx el ((None, v) :: tl) in
              acc := (d, sub) :: !acc; idx := start + 1; go rest
            end else begin
              acc := (d, v) :: !acc; idx := start + 1; go tl
            end
      in go items
  | Struct _ as ty_r ->
      let at0 =
        match items with (_, (v : expr)) :: _ -> v.at | [] -> fail_unreach "bad struct"
      in
      let fields = init_fields_of ctx ty_r at0 in
      let idx = ref 0 and acc = ref [] in
      let rec go = function
        | [] -> List.rev !acc
        | (d, (v : expr)) :: tl ->
            let fi =
              match d with
              | Some fname ->
                  (match List.find_opt
                           (fun (_, (n, _, _)) -> field_entry_name_match n fname)
                           (List.mapi (fun i x -> (i, x)) fields) with
                   | Some (i, _) -> i
                   | None -> fail v.at ("no field " ^ fname))
              | None ->
                  if !idx >= List.length fields then
                    fail v.at "too many struct initializers";
                  !idx
            in
            let (_, fty, _) = List.nth fields fi in
            if is_braced_init v then begin
              acc := (d, expand_braced ctx fty v) :: !acc; idx := fi + 1; go tl
            end else if is_aggregate_ty ctx fty then begin
              let sub, rest = consume_subobj ctx fty ((None, v) :: tl) in
              acc := (d, sub) :: !acc; idx := fi + 1; go rest
            end else begin
              acc := (d, v) :: !acc; idx := fi + 1; go tl
            end
      in go items
  | Union _ as ty_r ->
      (match items with
       | (d, v) :: tl when is_braced_init v ->
           let fields = init_fields_of ctx ty_r v.at in
           let fty =
             match d with
             | Some fname ->
                 (match List.find_opt (fun (n, _, _) -> field_entry_name_match n fname) fields with
                  | Some (_, t, _) -> t
                  | None -> fail v.at ("no field " ^ fname))
             | None ->
                 (match List.nth_opt fields 0 with
                  | Some (_, t, _) -> t
                  | None -> fail v.at "empty union")
           in
           (d, expand_braced ctx fty v) :: tl
       | _ -> items)
  | _ -> items

and expand_braced ctx ty e =
  { e with node = InitList (expand_init_list ctx ty (braced_items e)) }

and consume_subobj ctx ty stream =
  match resolve ctx ty with
  | Int _ | Ptr _ | FloatTy _ | Void ->
      (match stream with
       | (_, v) :: tl -> (v, tl)
       | [] -> fail_unreach "brace-elided initializer ran out of elements")
  | Array (el, alen) ->
      (match stream with
       | (_, ({ node = StringLit _; _ } as v)) :: tl
         when (match resolve ctx el with Int { bits = 8; _ } -> true | _ -> false) ->
           (v, tl)
       | _ ->
           let at0 =
             match stream with
             | (_, v) :: _ -> v.at
             | [] -> fail_unreach "empty brace-elided initializer"
           in
           let rec go idx acc rest =
             let done_here = ({ node = InitList (List.rev acc); at = at0 }, rest) in
             if alen >= 0 && idx >= alen then done_here
             else
               match rest with
               | [] -> done_here
               | (Some _, _) :: _ -> done_here
               | (_, v) :: tl when is_braced_init v ->
                   go (idx + 1) ((None, expand_braced ctx el v) :: acc) tl
               | _ ->
                   if is_aggregate_ty ctx el then begin
                     let sub, rest' = consume_subobj ctx el rest in
                     go (idx + 1) ((None, sub) :: acc) rest'
                   end else
                     (match rest with
                      | (_, v) :: tl -> go (idx + 1) ((None, v) :: acc) tl
                      | [] -> done_here)
           in
           go 0 [] stream)
  | Struct _ as ty_r ->
      let at0 =
        match stream with
        | (_, v) :: _ -> v.at
        | [] -> fail_unreach "empty brace-elided initializer"
      in
      let fields = init_fields_of ctx ty_r at0 in
      let rec go idx acc rest =
        let done_here = ({ node = InitList (List.rev acc); at = at0 }, rest) in
        if idx >= List.length fields then done_here
        else
          match rest with
          | [] -> done_here
          | (Some _, _) :: _ -> done_here
          | (_, v) :: tl when is_braced_init v ->
              let (_, fty, _) = List.nth fields idx in
              go (idx + 1) ((None, expand_braced ctx fty v) :: acc) tl
          | _ ->
              let (_, fty, _) = List.nth fields idx in
              if is_aggregate_ty ctx fty then begin
                let sub, rest' = consume_subobj ctx fty rest in
                go (idx + 1) ((None, sub) :: acc) rest'
              end else
                (match rest with
                 | (_, v) :: tl -> go (idx + 1) ((None, v) :: acc) tl
                 | [] -> done_here)
      in
      go 0 [] stream
  | Union _ as ty_r ->
      (match stream with
       | (_, v) :: tl ->
           if is_braced_init v then begin
             let fields = init_fields_of ctx ty_r v.at in
             let fty =
               match List.nth_opt fields 0 with
               | Some (_, t, _) -> t
               | None -> fail v.at "empty union"
             in
             (expand_braced ctx fty v, tl)
           end else (v, tl)
       | [] -> fail_unreach "brace-elided initializer ran out of elements")
  | Named _ | Fn _ -> fail_unreach "brace-elided initializer for non-object type"

(* Length of an incomplete array type from its (possibly flat)
   initializer: expand first, then count top-level elements. *)
let init_list_len_for ctx ty items =
  match resolve ctx ty with
  | Array (el, -1) -> init_list_len (expand_init_list ctx (Array (el, -1)) items)
  | _ -> init_list_len items

let int_bits_signed = function
  | Int { bits; signed; _ } -> Some (bits, signed)
  | _ -> None

let promote ctx ty =
  match resolve ctx ty with
  | Int { is_bool = true; _ } -> i32_ty
  | Int { bits; _ } when bits < 32 -> i32_ty
  | t -> t

let common_int_ty ctx a b =
  let a = promote ctx a and b = promote ctx b in
  match (int_bits_signed a, int_bits_signed b) with
  | (Some (64, _), Some (64, _)) ->
      if (match a with Int { signed = false; _ } -> true | _ -> false)
         || (match b with Int { signed = false; _ } -> true | _ -> false)
      then u64_ty else i64_ty
  | (Some (64, s), _) -> if s then i64_ty else u64_ty
  | (_, Some (64, s)) -> if s then i64_ty else u64_ty
  | _ ->
      if (match a, b with
          | Int { bits = 32; signed = false; _ }, _ -> true
          | _, Int { bits = 32; signed = false; _ } -> true
          | _ -> false)
      then u32_ty else i32_ty

(* C99 6.4.4.1 literal typing (ILP32 target: int/long = 32-bit,
   long long = 64-bit): first type in the suffix/base candidate list
   that fits the (non-negative) literal value. *)
let lit_ty (z, base, suffix) : ty =
  let fits_i32 = Z.compare z (Z.of_int 2147483647) <= 0 in
  let fits_u32 = Z.compare z (Z.of_string "4294967295") <= 0 in
  let fits_i64 = Z.compare z (Z.of_string "9223372036854775807") <= 0 in
  let first = function
    | [] -> u64_ty (* oversized literal: value truncates at use *)
    | (t, _) :: _ -> t
  in
  let pick cands = first (List.filter (fun (_, ok) -> ok) cands) in
  match suffix with
  | U_suffix -> pick [ (u32_ty, fits_u32); (u64_ty, true) ]
  | UL_suffix -> pick [ (u32_ty, fits_u32); (u64_ty, true) ]
  | ULL_suffix -> u64_ty
  | L_suffix ->
      (match base with
       | Dec -> if fits_i32 then i32_ty else i64_ty
       | _ -> pick [ (i32_ty, fits_i32); (u32_ty, fits_u32); (i64_ty, fits_i64); (u64_ty, true) ])
  | LL_suffix ->
      (match base with
       | Dec -> i64_ty
       | _ -> pick [ (i64_ty, fits_i64); (u64_ty, true) ])
  | No_suffix ->
      (match base with
       | Dec -> if fits_i32 then i32_ty else i64_ty
       | _ -> pick [ (i32_ty, fits_i32); (u32_ty, fits_u32); (i64_ty, fits_i64); (u64_ty, true) ])

(* ---------- AST walkers ---------- *)

let rec walk_expr f e =
  f e;
  match e.node with
  | Member (a, _) | Arrow (a, _) | Unary (_, a) | Cast (_, a) | SizeofExpr a ->
      walk_expr f a
  | Index (a, b) | Binary (_, a, b) | Assign (_, a, b) | Comma (a, b) ->
      walk_expr f a; walk_expr f b
  | Ternary (a, b, c) -> walk_expr f a; walk_expr f b; walk_expr f c
  | Call (callee, args) -> walk_expr f callee; List.iter (walk_expr f) args
  | IncDec (a, _, _) -> walk_expr f a
  | InitList items -> List.iter (fun (_, v) -> walk_expr f v) items
  | CompoundLit (_, _, items) -> List.iter (fun (_, v) -> walk_expr f v) items
  | _ -> ()

let rec walk_stmt_exprs f (s : stmt) =
  let fe e = (match e with Some e -> walk_expr f e | None -> ()) in
  match s.stmt with
  | Block ss -> List.iter (walk_stmt_exprs f) ss
  | Decl d -> fe d.dinit
  | ExprStmt e -> fe e
  | If (c, a, b) -> walk_expr f c; walk_stmt_exprs f a; Option.iter (walk_stmt_exprs f) b
  | While (c, b) -> walk_expr f c; walk_stmt_exprs f b
  | DoWhile (b, c) -> walk_stmt_exprs f b; walk_expr f c
  | For (i, c, st, b) ->
      Option.iter (walk_stmt_exprs f) i; fe c; fe st; walk_stmt_exprs f b
  | Switch (v, cases) ->
      walk_expr f v;
      List.iter (fun (l, ss) -> Option.iter (walk_expr f) l; List.iter (walk_stmt_exprs f) ss) cases
  | Return e -> fe e
  | Label (_, inner) -> walk_stmt_exprs f inner
  | _ -> ()

let rec walk_all_decls f (s : stmt) =
  match s.stmt with
  | Block ss -> List.iter (walk_all_decls f) ss
  | Decl d -> f d
  | If (_, a, b) -> walk_all_decls f a; Option.iter (walk_all_decls f) b
  | While (_, b) | DoWhile (b, _) -> walk_all_decls f b
  | For (i, _, _, b) -> Option.iter (walk_all_decls f) i; walk_all_decls f b
  | Switch (_, cases) -> List.iter (fun (_, ss) -> List.iter (walk_all_decls f) ss) cases
  | Label (_, inner) -> walk_all_decls f inner
  | _ -> ()

let contains_goto_or_label (s : stmt) =
  let found = ref false in
  let rec go (s : stmt) =
    match s.stmt with
    | Goto _ | Label _ -> found := true
    | Block ss -> List.iter go ss
    | If (_, a, b) -> go a; Option.iter go b
    | While (_, b) | DoWhile (b, _) -> go b
    | For (i, _, _, b) -> Option.iter go i; go b
    | Switch (_, cases) -> List.iter (fun (_, ss) -> List.iter go ss) cases
    | _ -> ()
  in go s; !found

(* ---------- constant evaluation (initializers, case labels, sizes) ---------- *)

let f64_bits_z f = Z.of_int64 (Int64.bits_of_float f)
let f32_bits_z f = Z.of_int32 (Int32.bits_of_float f)
let f32_bits_u32_z f =
  let z = f32_bits_z f in
  if Z.sign z < 0 then Z.add z (Z.of_string "4294967296") else z

let trunc_z_to_ty z ty =
  match ty with
  | Int { bits; signed; is_bool } ->
      if is_bool then (if Z.equal z Z.zero then Z.zero else Z.one)
      else if bits >= 64 then begin
        let m = Z.of_string "18446744073709551616" in
        let hz = Z.of_string "9223372036854775808" in
        let v = Z.erem z m in
        if Z.compare v hz >= 0 then Z.sub v m else v
      end else begin
        let v = Z.erem z (Z.shift_left Z.one bits) in
        let v = if Z.sign v < 0 then Z.add v (Z.shift_left Z.one bits) else v in
        if signed && Z.compare v (Z.shift_left Z.one (bits - 1)) >= 0
        then Z.sub v (Z.shift_left Z.one bits) else v
      end
  | Ptr _ ->
      let v = Z.erem z (Z.shift_left Z.one 32) in
      if Z.sign v < 0 then Z.add v (Z.shift_left Z.one 32) else v
  | _ -> z

let string_addr ctx s =
  match Hashtbl.find_opt ctx.strings s with
  | Some a -> a
  | None -> fail_unreach ("string literal not allocated: " ^ s)

let rec const_addr ctx e =
  match e.node with
  | Name n ->
      (match Hashtbl.find_opt ctx.gmap n with
       | Some g -> Z.of_int g.gi_addr
       | None ->
           (match Hashtbl.find_opt ctx.fidx n with
            | Some i -> Z.of_int i
            | None -> fail e.at ("constant address of unknown name " ^ n)))
  | StringLit s -> Z.of_int (string_addr ctx s)
  | Member (base, field) ->
      let bty = resolve ctx (const_infer_ty ctx base) in
      let off =
        match struct_layout_of ctx bty with
        | Some (fields, _, _) ->
            (match List.find_opt (fun (n, _, _) -> field_entry_name_match n field) fields with
             | Some (n, _, o) ->
                 (match bf_layout_parse n with
                  | Some _ ->
                      fail e.at "cannot take the address of a bitfield"
                  | None -> o)
             | None -> fail e.at ("no field " ^ field))
        | None -> fail e.at "constant member of non-aggregate"
      in
      Z.add (const_addr ctx base) (Z.of_int off)
  | CompoundLit (id, _, _) ->
      (match Hashtbl.find_opt ctx.compound_temps id with
       | Some (addr, _) -> Z.of_int addr
       | None -> fail e.at "file-scope compound literal was not allocated")
  | Index (base, idx) ->
      let base_ty = const_infer_ty ctx base in
      let elem = match resolve ctx base_ty with Array (el, _) -> el | Ptr el -> el | _ -> fail e.at "constant index base" in
      let elem_ty = elem in
      let sz = ctx_size ctx elem_ty in
      Z.add (const_addr ctx base) (Z.mul (const_eval ctx idx) (Z.of_int sz))
  | Arrow (base, field) ->
      (* G3: offsetof-by-null-base folds to the field offset
         (base constant-evaluates to 0). *)
      let bty = resolve ctx (const_infer_ty ctx base) in
      let pointee =
        match bty with Ptr t -> t | _ -> fail e.at "constant arrow of non-pointer"
      in
      let off =
        match struct_layout_of ctx pointee with
        | Some (fields, _, _) ->
            (match List.find_opt (fun (n, _, _) -> field_entry_name_match n field) fields with
             | Some (n, _, o) ->
                 (match bf_layout_parse n with
                  | Some _ -> fail e.at "cannot take the address of a bitfield"
                  | None -> o)
             | None -> fail e.at ("no field " ^ field))
        | None -> fail e.at "constant arrow of non-aggregate"
      in
      Z.add (const_eval ctx base) (Z.of_int off)
  | Unary ("&", inner) -> const_addr ctx inner
  | Cast (_, inner) -> const_addr ctx inner
  | _ -> fail e.at "not a constant address"

and ctx_size ctx ty = ty_size ctx ty

and const_infer_ty ctx e =
  match e.node with
  | Name n ->
      (match Hashtbl.find_opt ctx.gmap n with
       | Some g -> g.gi_ty
       | None ->
           (match Hashtbl.find_opt ctx.func_ret n with
            | Some r ->
                let idx = Hashtbl.find ctx.fidx n in
                Ptr (Fn (r, ctx.funcs.(idx).fi_def.fparams))
            | None ->
                if Hashtbl.mem ctx.enum_consts n then i32_ty
                else fail e.at ("cannot infer type of " ^ n)))
  | StringLit _ -> Ptr (int_ty 8 false)
  | IntLit (z, base, suffix) -> lit_ty (z, base, suffix)
  | Cast (t, _) -> t
  | SizeofTy _ | SizeofExpr _ -> u32_ty
  | Unary ("!", _) -> i32_ty
  | Binary (op, a, b) ->
      if List.mem op [ "=="; "!="; "<"; "<="; ">"; ">="; "&&"; "||" ] then i32_ty
      else begin
        let ta = resolve ctx (const_infer_ty ctx a) and tb = resolve ctx (const_infer_ty ctx b) in
        match ta, tb with
        | FloatTy _, _ | _, FloatTy _ -> FloatTy 64
        | Ptr _, Ptr _ -> i64_ty
        | Ptr _, _ -> ta
        | _, Ptr _ -> tb
        | _ -> common_int_ty ctx ta tb
      end
  | Ternary (_, a, b) ->
      let ta = resolve ctx (const_infer_ty ctx a) and tb = resolve ctx (const_infer_ty ctx b) in
      (match ta, tb with
       | (Ptr _) as t, _ -> t
       | _, ((Ptr _) as t) -> t
       | FloatTy _, _ | _, FloatTy _ -> FloatTy 64
       | _ -> common_int_ty ctx ta tb)
  | Comma (_, b) -> const_infer_ty ctx b
  | Assign (_, lhs, _) -> const_infer_ty ctx lhs
  | IncDec (a, _, _) -> const_infer_ty ctx a
  | Unary ("&", inner) ->
      (* R1-B4: a function designator already has type [Ptr (Fn ..)]
         (see the [Name] arm); taking its address must not add a
         second pointer level.  Arrays decay to [Ptr elem] instead. *)
      (match resolve ctx (const_infer_ty ctx inner) with
       | (Ptr (Fn _)) as t -> t
       | Array (el, _) -> Ptr el
       | t -> Ptr t)
  | Unary ("*", p) ->
      (match resolve ctx (const_infer_ty ctx p) with
       | Ptr t -> t
       | Array (el, _) -> el (* G2: decay inside dereference *)
       | _ -> fail p.at "dereference of non-pointer")
  | Unary (_, a) -> promote ctx (const_infer_ty ctx a)
  | Index (b, _) ->
      (match resolve ctx (const_infer_ty ctx b) with
       | Array (el, _) -> el
       | Ptr el -> el
       | _ -> fail e.at "index of non-array")
  | CompoundLit (_, t, items) ->
      (match resolve ctx t with
       | Array (el, -1) -> Array (el, init_list_len_for ctx t items)
       | t' -> t')
  | Member (b, field) ->
      let bt = resolve ctx (const_infer_ty ctx b) in
      field_ty_of ctx bt field e.at
  | Arrow (b, field) ->
      (match resolve ctx (const_infer_ty ctx b) with
       | Ptr t -> field_ty_of ctx (resolve ctx t) field e.at
       | _ -> fail e.at "arrow of non-pointer")
  | Call (callee, args) ->
      (* Descent 3.1/3.2: [__builtin_va_arg] carries its result type
         in a [Cast (T, 0)] marker argument built by the parser. *)
      (match callee.node, args with
       | Name "__builtin_va_arg", [ _; { node = Cast (t, _); _ } ] -> t
       | Name "__builtin_va_start", _ -> Void
       | Name "__builtin_va_end", _ -> Void
       | _ -> i32_ty)
  | _ -> i32_ty

and field_ty_of ctx agg field at =
  match struct_layout_of ctx agg with
  | Some (fields, _, _) ->
      (match List.find_opt (fun (n, _, _) -> field_entry_name_match n field) fields with
       | Some (_, t, _) -> t
       | None -> fail at ("no field " ^ field))
  | None -> fail at "field access on non-aggregate"

and const_float_opt ctx e : float option =
  match e.node with
  | FloatLit f -> Some f
  | Cast (t, a) ->
      (match resolve ctx t with
       | FloatTy _ ->
           (match const_float_opt ctx a with
            | Some f -> Some f
            | None ->
                (try Some (Z.to_float (const_eval ctx a)) with V2Error _ -> None))
       | _ -> const_float_opt ctx a)
  | Unary ("-", a) -> Option.map (fun f -> -.f) (const_float_opt ctx a)
  | Unary ("+", a) -> const_float_opt ctx a
  | Binary (op, a, b) ->
      let fa = const_float_opt ctx a and fb = const_float_opt ctx b in
      if fa = None && fb = None then None
      else begin
        let va =
          match fa with
          | Some f -> Some f
          | None -> (try Some (Z.to_float (const_eval ctx a)) with V2Error _ -> None)
        in
        let vb =
          match fb with
          | Some f -> Some f
          | None -> (try Some (Z.to_float (const_eval ctx b)) with V2Error _ -> None)
        in
        match va, vb with
        | Some x, Some y ->
            Some
              (match op with
               | "+" -> x +. y | "-" -> x -. y | "*" -> x *. y | "/" -> x /. y
               | "==" -> if x = y then 1.0 else 0.0
               | "!=" -> if x <> y then 1.0 else 0.0
               | "<" -> if x < y then 1.0 else 0.0
               | "<=" -> if x <= y then 1.0 else 0.0
               | ">" -> if x > y then 1.0 else 0.0
               | ">=" -> if x >= y then 1.0 else 0.0
               | _ -> 0.0)
        | _ -> None
      end
  | Ternary (c, a, b) ->
      (try
         if Z.equal (const_eval ctx c) Z.zero then const_float_opt ctx b
         else const_float_opt ctx a
       with V2Error _ -> None)
  | _ -> None

and has_float_syntax (e : expr) : bool =
  match e.node with
  | FloatLit _ -> true
  | Cast (FloatTy _, _) -> true
  | Cast (_, a) | Unary (_, a) | SizeofExpr a | Member (a, _) | Arrow (a, _) ->
      has_float_syntax a
  | Binary (_, a, b) | Index (a, b) | Assign (_, a, b) | Comma (a, b) ->
      has_float_syntax a || has_float_syntax b
  | Ternary (a, b, c) -> has_float_syntax a || has_float_syntax b || has_float_syntax c
  | CompoundLit (_, _, items) -> List.exists (fun (_, v) -> has_float_syntax v) items
  | Call _ | InitList _ -> false
  | _ -> false

and const_array_item ctx (e : expr) ty items i =
  (* R1-B7: repeated designators are last-wins (C99 6.7.9), matching
     the sequential writes of the global image and runtime stores.
     Flat (brace-elided) lists are expanded against [ty] first. *)
  let items =
    match resolve ctx ty with
    | Array _ -> expand_init_list ctx ty items
    | _ -> items
  in
  let result = ref Z.zero in
  let rec go idx = function
    | [] -> ()
    | (d, v) :: tl ->
        let idx =
          match d with
          | Some f when String.starts_with ~prefix:"#" f ->
              (match int_of_string_opt (String.sub f 1 (String.length f - 1)) with
               | Some n -> n
               | None -> idx)
          | Some _ -> fail e.at "field designator in an array initializer"
          | None -> idx
        in
        if idx = i then result := const_eval ctx v;
        go (idx + 1) tl
  in go 0 items; !result

and bf_const_mask width signed z =
  let m = Z.shift_left Z.one width in
  let v = Z.erem z m in
  let v = if Z.sign v < 0 then Z.add v m else v in
  if signed && width > 0 && Z.compare v (Z.shift_left Z.one (width - 1)) >= 0
  then Z.sub v m else v

and const_struct_item ctx (e : expr) ty items field =
  let fields =
    match struct_layout_of ctx (resolve ctx ty) with
    | Some (fs, _, _) -> List.filter (fun (n, _, _) -> not (bf_is_padding_layout n)) fs
    | None -> fail e.at "constant member of non-aggregate"
  in
  (* Flat (brace-elided) lists are expanded against [ty] first, so
     positional slots in [find] below are subobjects, not scalars. *)
  let items = expand_init_list ctx ty items in
  let pos_of name =
    let rec go i = function
      | [] -> -1
      | (n, _, _) :: _ when field_entry_name_match n name -> i
      | _ :: tl -> go (i + 1) tl
    in go 0 fields
  in
  let target = pos_of field in
  (* R1-B7: repeated designators are last-wins. *)
  let result = ref Z.zero in
  let rec find pos = function
    | [] -> ()
    | (Some fn, v) :: tl ->
        if fn = field then result := const_eval ctx v;
        let p = pos_of fn in
        find (if p >= 0 then p + 1 else pos) tl
    | (None, v) :: tl ->
        if pos = target then result := const_eval ctx v;
        find (pos + 1) tl
  in
  find 0 items;
  let z = !result in
  match List.find_opt (fun (n, _, _) -> field_entry_name_match n field) fields with
  | Some (n, t, _) ->
      (match bf_layout_parse n with
       | Some (w, _, _) ->
           let signed =
             match resolve ctx t with Int { signed; _ } -> signed | _ -> false
           in
           bf_const_mask w signed z
       | None -> z)
  | None -> z

(* Canonical value in [ty] matching the [canon] convention inside the
   typed binary fold below: unsigned 64-bit widens to its positive
   mathematical value, everything else goes through [trunc_z_to_ty]. *)
and canon_of_ty ty z =
  match ty with
  | Int { bits = 64; signed = false; _ } ->
      let m = Z.of_string "18446744073709551616" in
      let r = Z.erem z m in
      if Z.sign r < 0 then Z.add r m else r
  | _ -> trunc_z_to_ty z ty

and const_eval ctx e =
  match e.node with
  | IntLit (z, _, _) -> z
  | FloatLit f -> f64_bits_z f
  | StringLit s -> Z.of_int (string_addr ctx s)
  | Name n ->
      (match Hashtbl.find_opt ctx.enum_consts n with
       | Some z -> z
       | None ->
           (match Hashtbl.find_opt ctx.fidx n with
            | Some i -> Z.of_int i
            | None ->
                (match Hashtbl.find_opt ctx.gmap n with
                 | Some g ->
                     (match g.gi_ty with
                      | Array _ | Struct _ | Union _ | Named _ -> Z.of_int g.gi_addr
                      | _ ->
                          (match g.gi_init with
                           | Some init -> trunc_z_to_ty (const_eval ctx init) g.gi_ty
                           | None -> Z.zero))
                 | None -> fail e.at ("unknown constant name " ^ n))))
  | Unary ("-", a) ->
      (match const_float_opt ctx e with
       | Some f when has_float_syntax e -> f64_bits_z f
       | _ ->
           (* R1-B3: negate in the promoted operand type, so [-1u]
              folds to [4294967295] (u32), not mathematical [-1]. *)
           let v = const_eval ctx a in
           (try
              let pt = promote ctx (const_infer_ty ctx a) in
              match resolve ctx pt with
              | Int _ | Ptr _ -> canon_of_ty pt (Z.neg v)
              | _ -> Z.neg v
            with V2Error _ -> Z.neg v))
  | Unary ("+", a) ->
      (match const_float_opt ctx e with
       | Some f when has_float_syntax e -> f64_bits_z f
       | _ ->
           let v = const_eval ctx a in
           (try
              let pt = promote ctx (const_infer_ty ctx a) in
              match resolve ctx pt with
              | Int _ | Ptr _ -> canon_of_ty pt v
              | _ -> v
            with V2Error _ -> v))
  | Unary ("~", a) ->
      let v = const_eval ctx a in
      (try
         let pt = promote ctx (const_infer_ty ctx a) in
         match resolve ctx pt with
         | Int _ | Ptr _ -> canon_of_ty pt (Z.lognot v)
         | _ -> Z.lognot v
       with V2Error _ -> Z.lognot v)
  | Unary ("!", a) -> if Z.equal (const_eval ctx a) Z.zero then Z.one else Z.zero
  | Unary ("&", a) ->
      (match a.node with
       | Name n when Hashtbl.mem ctx.fidx n -> Z.of_int (Hashtbl.find ctx.fidx n)
       | _ -> const_addr ctx a)
  | Unary ("*", a) -> const_eval ctx a
  | Binary (op, a, b) ->
      (match const_float_opt ctx e with
       | Some f when has_float_syntax e
                   && List.mem op [ "+"; "-"; "*"; "/"; "=="; "!="; "<"; "<="; ">"; ">=" ] ->
           f64_bits_z f
       | _ ->
      (* Typed folding (C99 6.3.1.8): convert both operands to the
         common integer type before operating, so mixed signed/
         unsigned constants fold as C99 specifies ((4294967295u == -1)
         is 1, (-1 < 1u) is 0).  Shifts convert only the left operand
         (to its promoted type); the count is used raw, bounded so a
         hostile literal cannot force an unbounded Z.shift. *)
      let x0 = const_eval ctx a and y0 = const_eval ctx b in
      (* Canonical value in [ct] for comparison/arithmetic here.
         [trunc_z_to_ty] maps 64-bit values to the *signed* i64
         pattern even for unsigned types (the runtime operand
         representation); comparisons in this fold must instead see
         the unsigned mathematical value. *)
      let canon ct v =
        match ct with
        | Int { bits = 64; signed = false; _ } ->
            let m = Z.of_string "18446744073709551616" in
            let r = Z.erem v m in
            if Z.sign r < 0 then Z.add r m else r
        | _ -> trunc_z_to_ty v ct
      in
      let typed =
        (try
           let at = resolve ctx (const_infer_ty ctx a)
           and bt = resolve ctx (const_infer_ty ctx b) in
           (match at, bt with
            | Int _, Int _ ->
                if List.mem op [ "<<"; ">>" ] then
                  let lt = promote ctx at in
                  Some (canon lt x0, y0, lt)
                else if List.mem op [ "&&"; "||" ] then None
                else
                  let ct = common_int_ty ctx at bt in
                  Some (canon ct x0, canon ct y0, ct)
            | _ -> None)
         with V2Error _ -> None)
      in
      let fold_op x y ct =
        let trunc v ct = canon ct v in
        (match op with
         | "+" -> trunc (Z.add x y) ct | "-" -> trunc (Z.sub x y) ct
         | "*" -> trunc (Z.mul x y) ct
         | "/" ->
             if Z.equal y Z.zero then fail e.at "constant division by zero"
             else begin
               let q = Z.div (Z.abs x) (Z.abs y) in
               trunc (if (Z.sign x < 0) <> (Z.sign y < 0) then Z.neg q else q) ct
             end
         | "%" ->
             if Z.equal y Z.zero then fail e.at "constant division by zero"
             else begin
               let q = Z.div (Z.abs x) (Z.abs y) in
               let q = if (Z.sign x < 0) <> (Z.sign y < 0) then Z.neg q else q in
               trunc (Z.sub x (Z.mul q y)) ct
             end
         | "<<" ->
             if Z.sign y < 0 || Z.compare y (Z.of_int 4096) > 0 then
               fail e.at "constant shift count out of range"
             else trunc (Z.shift_left x (Z.to_int y)) ct
         | ">>" ->
             if Z.sign y < 0 || Z.compare y (Z.of_int 4096) > 0 then
               fail e.at "constant shift count out of range"
             else trunc (Z.shift_right x (Z.to_int y)) ct
         | "|" -> trunc (Z.logor x y) ct | "&" -> trunc (Z.logand x y) ct
         | "^" -> trunc (Z.logxor x y) ct
         | "==" -> if Z.equal x y then Z.one else Z.zero
         | "!=" -> if Z.equal x y then Z.zero else Z.one
         | "<" -> if Z.compare x y < 0 then Z.one else Z.zero
         | "<=" -> if Z.compare x y <= 0 then Z.one else Z.zero
         | ">" -> if Z.compare x y > 0 then Z.one else Z.zero
         | ">=" -> if Z.compare x y >= 0 then Z.one else Z.zero
         | _ -> fail e.at ("unsupported constant operator " ^ op))
      in
      (match typed with
       | Some (x, y, ct) -> fold_op x y ct
       | None ->
           (match op with
            | "+" -> Z.add x0 y0 | "-" -> Z.sub x0 y0 | "*" -> Z.mul x0 y0
            | "/" ->
                if Z.equal y0 Z.zero then fail e.at "constant division by zero"
                else begin
                  let q = Z.div (Z.abs x0) (Z.abs y0) in
                  if (Z.sign x0 < 0) <> (Z.sign y0 < 0) then Z.neg q else q
                end
            | "%" ->
                if Z.equal y0 Z.zero then fail e.at "constant division by zero"
                else begin
                  let q = Z.div (Z.abs x0) (Z.abs y0) in
                  let q = if (Z.sign x0 < 0) <> (Z.sign y0 < 0) then Z.neg q else q in
                  Z.sub x0 (Z.mul q y0)
                end
            | "<<" ->
                if Z.sign y0 < 0 || Z.compare y0 (Z.of_int 4096) > 0 then
                  fail e.at "constant shift count out of range"
                else Z.shift_left x0 (Z.to_int y0)
            | ">>" ->
                if Z.sign y0 < 0 || Z.compare y0 (Z.of_int 4096) > 0 then
                  fail e.at "constant shift count out of range"
                else Z.shift_right x0 (Z.to_int y0)
            | "|" -> Z.logor x0 y0 | "&" -> Z.logand x0 y0 | "^" -> Z.logxor x0 y0
            | "==" -> if Z.equal x0 y0 then Z.one else Z.zero
            | "!=" -> if Z.equal x0 y0 then Z.zero else Z.one
            | "<" -> if Z.compare x0 y0 < 0 then Z.one else Z.zero
            | "<=" -> if Z.compare x0 y0 <= 0 then Z.one else Z.zero
            | ">" -> if Z.compare x0 y0 > 0 then Z.one else Z.zero
            | ">=" -> if Z.compare x0 y0 >= 0 then Z.one else Z.zero
            | "&&" -> if Z.equal x0 Z.zero || Z.equal y0 Z.zero then Z.zero else Z.one
            | "||" -> if Z.equal x0 Z.zero && Z.equal y0 Z.zero then Z.zero else Z.one
            | _ -> fail e.at ("unsupported constant operator " ^ op))))
  | Cast (t, a) ->
      let rt = resolve ctx t in
      (match rt with
       | FloatTy 64 ->
           f64_bits_z
             (match const_float_opt ctx e with
              | Some f -> f
              | None -> Z.to_float (const_eval ctx a))
       | FloatTy 32 ->
           (* G6: canonical f32 bits are unsigned u32 math. *)
           f32_bits_u32_z
             (match const_float_opt ctx e with
              | Some f -> f
              | None -> Z.to_float (const_eval ctx a))
       | _ ->
           (match const_float_opt ctx a with
            | Some f when has_float_syntax a ->
                trunc_z_to_ty (Z.of_int64 (Int64.of_float f)) rt
            | _ -> trunc_z_to_ty (const_eval ctx a) rt))
  | SizeofTy t -> Z.of_int (ty_size ctx t)
  | SizeofExpr a -> Z.of_int (ty_size ctx (const_infer_ty ctx a))
  | Ternary (c, a, b) ->
      (match const_float_opt ctx e with
       | Some f when has_float_syntax e -> f64_bits_z f
       | _ ->
           (* R1-B3: convert the chosen arm to the conditional common
              type (C99 6.5.15), so [1 ? -1 : 1u] folds as u32. *)
           let v =
             if Z.equal (const_eval ctx c) Z.zero then const_eval ctx b
             else const_eval ctx a
           in
           (try
              let ta = resolve ctx (const_infer_ty ctx a)
              and tb = resolve ctx (const_infer_ty ctx b) in
              let ct =
                match ta, tb with
                | (Ptr _) as t, _ -> t
                | _, ((Ptr _) as t) -> t
                | FloatTy _, _ | _, FloatTy _ -> FloatTy 64
                | _ -> common_int_ty ctx ta tb
              in
              (match ct with Int _ | Ptr _ -> canon_of_ty ct v | _ -> v)
            with V2Error _ -> v))
  | Index (base, idx) ->
      let el_ty = const_infer_ty ctx e in
      (match resolve ctx el_ty with
       | Ptr _ | Array _ | Struct _ | Union _ -> const_addr ctx e
       | _ ->
           (* scalar element of a global initializer list / string *)
           let i = Z.to_int (const_eval ctx idx) in
           (match base.node with
            | StringLit s ->
                if i >= 0 && i < String.length s then Z.of_int (Char.code s.[i])
                else Z.zero
            | CompoundLit (_, _, items) ->
                const_array_item ctx e (const_infer_ty ctx base) items i
            | Name n ->
                (match Hashtbl.find_opt ctx.gmap n with
                 | Some g ->
                     (match g.gi_init with
                      | Some init ->
                          (match init.node with
                           | InitList items ->
                               const_array_item ctx e (const_infer_ty ctx base) items i
                           | CompoundLit (_, _, items) ->
                               const_array_item ctx e (const_infer_ty ctx base) items i
                           | StringLit s ->
                               if i >= 0 && i < String.length s then
                                 Z.of_int (Char.code s.[i])
                               else Z.zero
                           | _ -> Z.zero)
                      | None -> Z.zero)
                 | None -> fail e.at ("constant index of unknown " ^ n))
            | _ -> fail e.at "not a constant expression"))
  | Member (base, field) ->
      let fty = const_infer_ty ctx e in
      (match resolve ctx fty with
       | Ptr _ | Array _ | Struct _ | Union _ -> const_addr ctx e
       | _ ->
           (match base.node with
            | CompoundLit (_, t, items) ->
                const_struct_item ctx e t items field
            | Name n ->
                (match Hashtbl.find_opt ctx.gmap n with
                 | Some g ->
                     (match g.gi_init with
                      | Some init ->
                          (match init.node with
                           | InitList items ->
                               const_struct_item ctx e
                                 (const_infer_ty ctx base) items field
                           | CompoundLit (_, _, items) ->
                               const_struct_item ctx e
                                 (const_infer_ty ctx base) items field
                           | _ -> Z.zero)
                      | None -> Z.zero)
                 | None -> fail e.at ("constant member of unknown " ^ n))
            | _ -> fail e.at "not a constant expression"))
  | CompoundLit (_, _, [ (_, v) ]) -> const_eval ctx v
  | CompoundLit (_, _, _) ->
      fail e.at "aggregate compound literal is not a scalar constant"
  | InitList [ (_, v) ] -> const_eval ctx v
  | _ -> fail e.at "not a constant expression"

(* ---------- UPLC term helpers ---------- *)

let cint z = U.Constant (U.Integer z)
let cint_i i = cint (Z.of_int i)
let capp b args = List.fold_left (fun f a -> U.Apply (f, a)) (U.Builtin b) args
let czero = cint_i 0
let cone = cint_i 1
let cunit = U.Constant U.Unit

let ite c t e =
  U.Force
    (U.Apply
       (U.Apply
          (U.Apply (U.Force (U.Builtin U.IfThenElse), c), U.Delay t),
        U.Delay e))

let letv name value body = U.Apply (U.Lambda (name, body), value)
let var name = U.Var name

(* Bind [t] to a fresh variable, then build the body from the variable.
   Guarantees single evaluation of effectful/duplicated subterms. *)
let bind t f =
  let n = fresh "b" in letv n t (f (var n))

let seq a b = bind a (fun _ -> b)
let is_zero_bool t = capp U.EqualsInteger [ t; czero ]

let add_int a b = capp U.AddInteger [ a; b ]
let sub_int a b = capp U.SubtractInteger [ a; b ]
let mul_int a b = capp U.MultiplyInteger [ a; b ]
let lt_int a b = capp U.LessThanInteger [ a; b ]

let z2_31 = Z.of_string "2147483648"
let z2_32 = Z.of_string "4294967296"
let z2_63 = Z.of_string "9223372036854775808"
let z2_64 = Z.of_string "18446744073709551616"

(* GAP-08: uplcrane's I32* and MemStore* builtins convert operands
   with [as_i64_fast] BEFORE truncating to the target width, and
   reject any BigInt outside [i64::MIN, i64::MAX] ("integer out of
   i64 range").  The only canonical representation that can exceed
   that range is unsigned 64-bit math ([0, 2^64)]: [MemLoadU64] /
   [to_u64_math] results and u64 arithmetic on runtime values such
   as [(uint64_t)-1].  Every <=32-bit canonical form (signed i32
   pattern, unsigned u32 math, loads, literals) fits i64, so the
   fast native [wrap32]/[to_u32] below are safe on canonical inputs.
   Canonicalization sites whose SOURCE type is [uint64_t] must use
   the mathematical variants ([wrap32_math]/[to_u32_math], built on
   euclidean [ModInteger], exact for BigInts of any magnitude)
   instead; [convert] and the pointer-arithmetic arms dispatch on
   the static source type for exactly this reason.  A guarded
   runtime range check was measured to take PureDOOM from ~60 FPS
   to ~12 FPS (2^63 bounds are heap constants that defeat every JIT
   fixnum fast path), so safety lives at the type-directed
   canonicalization points, not in per-operation guards. *)
let wrap32 t = capp U.I32Add [ t; czero ]

let to_u32 t =
  bind t (fun v ->
    bind (wrap32 v) (fun s ->
      ite (lt_int s czero) (add_int s (cint z2_32)) s))

let wrap64 t =
  (* ((v + 2^63) mod 2^64) - 2^63: two's-complement wrap of the
     mathematical integer [v] into signed i64 range. *)
  bind t (fun v ->
    bind (capp U.ModInteger [ add_int v (cint z2_63); cint z2_64 ]) (fun y ->
      sub_int y (cint z2_63)))

let to_u64_math t =
  bind t (fun v ->
    ite (lt_int v czero) (add_int v (cint z2_64)) v)

let wrap32_math t =
  (* ((v + 2^31) mod 2^32) - 2^31 for arbitrary BigInt [v]. *)
  bind t (fun v ->
    sub_int
      (capp U.ModInteger [ add_int v (cint z2_31); cint z2_32 ])
      (cint z2_31))

let to_u32_math t =
  bind t (fun v -> capp U.ModInteger [ v; cint z2_32 ])

let is_u64_ty pctx ty =
  match resolve pctx ty with
  | Int { bits = 64; signed = false; _ } -> true
  | _ -> false

(* ---------- generation context ---------- *)

type slot = { slot_off : int option; slot_addr : int option; slot_ty : ty }

type gctx = {
  pctx : pctx;
  fb : U.name;
  table : U.name;
  fret : ty;
  cur_fn : int;
  env : (string * slot) list;
  break_h : (unit -> U.term) option;
  continue_h : (unit -> U.term) option;
  return_h : U.term -> U.term;
}

let lookup_env ctx name =
  List.find_opt (fun (n, _) -> n = name) ctx.env |> Option.map snd

let local_addr_term fb off =
  if off = 0 then var fb else add_int (var fb) (cint_i off)

let slot_addr_term ctx (slot : slot) =
  match slot.slot_off, slot.slot_addr with
  | Some off, _ -> local_addr_term ctx.fb off
  | _, Some a -> cint_i a
  | None, None -> fail_unreach "slot without address"

(* An in-body function declaration with no initializer declares no
   variable (the parser drops these; this is defence in depth for
   decls synthesised after parsing).  It must never enter [env] as a
   slot: calls would dispatch indirectly through uninitialised frame
   contents instead of resolving to the named function. *)
let is_fn_decl_noinit ctx (info : decl_info) : bool =
  Option.is_none info.dinit
  && (match resolve ctx.pctx info.dty with Fn _ -> true | _ -> false)

let decl_slot ctx (info : decl_info) : slot =
  if is_fn_decl_noinit ctx info then
    fail info.dat "function declaration has no variable slot"
  else if info.dis_extern then begin
    (* Block-scope extern: resolve to the file-scope global definition
       in this TU, never to a frame slot. *)
    match Hashtbl.find_opt ctx.pctx.gmap info.dname with
    | Some g ->
        { slot_off = None; slot_addr = Some g.gi_addr; slot_ty = g.gi_ty }
    | None -> fail info.dat ("extern variable " ^ info.dname ^ " has no definition in this TU")
  end else if info.dis_static then begin
    match Hashtbl.find_opt ctx.pctx.statics (ctx.cur_fn, info.did) with
    | Some a ->
        let ty =
          let mangled = ctx.pctx.funcs.(ctx.cur_fn).fi_def.fname ^ "#" ^ info.dname in
          match Hashtbl.find_opt ctx.pctx.gmap mangled with
          | Some g -> g.gi_ty
          | None -> info.dty
        in
        { slot_off = None; slot_addr = Some a; slot_ty = ty }
    | None -> fail info.dat "static local was not allocated"
  end else begin
    let fi = ctx.pctx.funcs.(ctx.cur_fn) in
    match Hashtbl.find_opt fi.fi_decl_offsets info.did with
    | Some off ->
        let ty =
          match Hashtbl.find_opt fi.fi_decl_tys info.did with
          | Some t -> t
          | None -> info.dty
        in
        { slot_off = Some off; slot_addr = None; slot_ty = ty }
    | None -> fail info.dat "local declaration was not allocated a frame slot"
  end

let resolved_ty ctx ty = resolve ctx.pctx ty
(* C99: [->] decays its operand; an array base acts as pointer to its
   element type (e.g. [buttonlist->field] for an array of structs). *)
let arrow_pointee ctx ty at =
  match resolved_ty ctx ty with
  | Ptr t -> t
  | Array (el, _) -> el
  | _ -> fail at "arrow on non-pointer"
let ty_align ctx ty = size_align ctx ty |> snd


(* Z combinator in the exact shape uplcrane recognizes (Z1):
   half = \x.\v. f (\_ -> x x v) form from ir.rs is_z_half. *)
let z_comb () =
  let f = fresh "zf" in
  let mk_half () =
    let x = fresh "zx" in
    let v = fresh "zv" in
    U.Lambda
      ( x,
        U.Apply
          ( var f,
            U.Lambda (v, U.Apply (U.Apply (var x, var x), var v)) ) )
  in
  U.Lambda (f, U.Apply (mk_half (), mk_half ()))

let pow2_term _ctx nterm =
  (* nterm: canonical small nonnegative integer term (already bound by caller
     when reused); returns 2^n as integer. *)
  let recn = fresh "powrec" and accn = fresh "powacc" and in_ = fresh "pown" in
  let body =
    ite (is_zero_bool (var in_)) (var accn)
      (U.Apply
         (U.Apply (var recn, mul_int (var accn) (cint_i 2)), sub_int (var in_) cone))
  in
  U.Apply
    (U.Apply (U.Apply (z_comb (), U.Lambda (recn, U.Lambda (accn, U.Lambda (in_, body)))), cone),
     capp U.ModInteger [ nterm; cint_i 64 ])

(* ---------- floating point (raw-bits integers, F32/F64 builtins) ---------- *)

let f64_one_bits = f64_bits_z 1.0
let f32_one_bits = f32_bits_z 1.0

let case2 t f =
  let a = fresh "c2a" and b = fresh "c2b" in
  U.Case (t, [ U.Lambda (a, U.Lambda (b, f (var a) (var b))) ])

let z2_52 = Z.of_string "4503599627370496"
let z2_53 = Z.of_string "9007199254740992"

(* Mathematical integer [x] (signed for signed sources, unsigned math
   otherwise) -> signed i64 pattern holding IEEE-754 double bits.
   Exact for |x| < 2^53; larger magnitudes round toward zero by
   repeated halving. *)
let int_to_f64_bits xt =
  bind xt (fun xv ->
    bind (ite (lt_int xv czero) (sub_int czero xv) xv) (fun mag ->
      ite (is_zero_bool mag) czero
        (let recn = fresh "i2fr" and un = fresh "i2fu" and en = fresh "i2fe" in
         let call_rec u e = U.Apply (U.Apply (var recn, u), e) in
         let body =
           ite (lt_int cone (var un))
             (call_rec (capp U.DivideInteger [ var un; cint_i 2 ])
                (add_int (var en) cone))
             (U.Constr (0, [ var un; var en ]))
         in
         let loop2 =
           U.Apply
             (U.Apply
                (U.Apply (z_comb (), U.Lambda (recn, U.Lambda (un, U.Lambda (en, body)))), mag),
              czero)
         in
         case2 loop2 (fun _us e ->
           (* e = floor(log2(mag)); expfield = e+1023.  Kept mantissa is
              rounded to nearest-even at 53 bits. *)
           let e52 = sub_int (cint_i 52) e in
           let exact_mant =
             mul_int mag (pow2_term () e52)
           in
           let shift = sub_int e (cint_i 52) in
           let make_bits kept ev =
             let expf = add_int ev (cint_i 1075) in
             (* expfield<<52 + (kept-2^52), expfield=e+1023: combine as
                (e+1075)*2^52 + kept - 2^52 = (e+1074)*2^52 + kept... *)
             let _ = expf in
             let bits_math =
               add_int
                 (mul_int (add_int ev (cint_i 1023)) (cint z2_52))
                 (sub_int kept (cint z2_52))
             in
             bind bits_math (fun bm ->
               let with_sign =
                 ite (lt_int xv czero) (add_int bm (cint z2_63)) bm
               in
               ite (lt_int with_sign (cint z2_63)) with_sign
                 (sub_int with_sign (cint z2_64)))
           in
           bind shift (fun sh ->
             bind exact_mant (fun em ->
               ite (lt_int sh cone)
                 (make_bits em e)
                 (let p2s = pow2_term () sh in
                  bind p2s (fun ps ->
                    bind (capp U.DivideInteger [ mag; ps ]) (fun kept ->
                      bind (capp U.ModInteger [ mag; ps ]) (fun dropped ->
                        bind (pow2_term () (sub_int sh cone)) (fun half ->
                          let round_up =
                            ite (lt_int (half) dropped) cone
                              (ite (capp U.EqualsInteger [ dropped; half ])
                                 (capp U.ModInteger [ kept; cint_i 2 ])
                                 czero)
                          in
                          bind round_up (fun ru ->
                            bind (add_int kept ru) (fun kept2 ->
                              ite (capp U.EqualsInteger [ kept2; cint z2_53 ])
                                (make_bits
                                   (capp U.DivideInteger [ kept2; cint_i 2 ])
                                   (add_int e cone))
                                (make_bits kept2 e))))))))))))))

(* Signed i64 pattern of double bits -> mathematical integer, truncated
   toward zero. Inf/NaN exponent yields 0 (C overflow is UB there). *)
let f64_bits_to_int_math bt =
  bind bt (fun bv ->
    bind (to_u64_math bv) (fun um ->
      let expf = capp U.ModInteger [ capp U.DivideInteger [ um; cint z2_52 ]; cint_i 2048 ] in
      let frac = capp U.ModInteger [ um; cint z2_52 ] in
      let mant = add_int frac (cint z2_52) in
      let e = sub_int expf (cint_i 1023) in
      bind e (fun ev ->
        bind mant (fun mv ->
          let mag =
            (* mant in [2^52, 2^53): result = mant * 2^(e-52) truncated.
               Shifts are kept within pow2_term's mod-64 range; wider
               shifts saturate to 0 (down) or a large sentinel (up). *)
            ite (capp U.EqualsInteger [ expf; cint_i 2047 ]) czero
              (ite (lt_int ev (cint_i (-52))) czero
                 (ite (lt_int ev (cint_i (-11)))
                    (ite (lt_int ev czero) czero
                       (capp U.DivideInteger
                          [ mv; pow2_term () (sub_int (cint_i 52) ev) ]))
                    (ite (lt_int ev czero)
                       (capp U.DivideInteger
                          [ mv; pow2_term () (sub_int (cint_i 52) ev) ])
                       (ite (lt_int ev (cint_i 52))
                          (capp U.DivideInteger
                             [ mv; pow2_term () (sub_int (cint_i 52) ev) ])
                          (ite (lt_int ev (cint_i 64))
                             (mul_int mv (pow2_term () (sub_int ev (cint_i 52))))
                             (mul_int mv (pow2_term () (cint_i 63))))))))
          in
          bind mag (fun mg ->
            ite (lt_int um (cint z2_63)) mg (sub_int czero mg))))))

let f32_bits_to_f64_bits bt =
  bind bt (fun bv ->
    bind (to_u32 bv) (fun um ->
      let sign = capp U.DivideInteger [ um; cint (Z.of_string "2147483648") ] in
      let expf = capp U.ModInteger
          [ capp U.DivideInteger [ um; cint_i 8388608 ]; cint_i 256 ] in
      let frac = capp U.ModInteger [ um; cint_i 8388608 ] in
      bind sign (fun sv ->
        bind expf (fun ev ->
          bind frac (fun fv ->
            let normal =
              let exp64 = add_int (sub_int ev (cint_i 127)) (cint_i 1023) in
              add_int (mul_int exp64 (cint z2_52)) (mul_int fv (cint_i 536870912))
            in
            let widened =
              ite (capp U.EqualsInteger [ ev; cint_i 255 ])
                (add_int (mul_int (cint_i 2047) (cint z2_52))
                   (mul_int fv (cint_i 536870912)))
                (ite (is_zero_bool ev)
                  (ite (is_zero_bool fv) czero
                     (bind (int_to_f64_bits fv) (fun ib ->
                        sub_int (to_u64_math ib) (mul_int (cint_i 149) (cint z2_52)))))
                  normal)
            in
            bind widened (fun wm ->
              let with_sign = add_int wm (mul_int sv (cint z2_63)) in
              ite (lt_int with_sign (cint z2_63)) with_sign
                (sub_int with_sign (cint z2_64))))))))

let f64_bits_to_f32_bits bt =
  bind bt (fun bv ->
    bind (to_u64_math bv) (fun um ->
      let sign = capp U.DivideInteger [ um; cint z2_63 ] in
      let expf = capp U.ModInteger [ capp U.DivideInteger [ um; cint z2_52 ]; cint_i 2048 ] in
      let frac = capp U.ModInteger [ um; cint z2_52 ] in
      let e = sub_int expf (cint_i 1023) in
      bind sign (fun sv ->
        bind e (fun ev ->
          bind frac (fun fv ->
            let sign32 = mul_int sv (cint_i 2147483648) in
            let shifted = capp U.DivideInteger [ fv; cint_i 536870912 ] in
            let dropped = capp U.ModInteger [ fv; cint_i 536870912 ] in
            let mant_r =
              bind shifted (fun sh ->
                bind dropped (fun dr ->
                  let up =
                    ite (lt_int (cint_i 268435456) dr) cone
                      (ite (capp U.EqualsInteger [ dr; cint_i 268435456 ])
                         (capp U.ModInteger [ sh; cint_i 2 ])
                         czero)
                  in
                  add_int sh up))
            in
            bind mant_r (fun mr ->
              let exp32 = add_int ev (cint_i 127) in
              let carry =
                ite (lt_int mr (cint_i 8388608))
                  (add_int (mul_int exp32 (cint_i 8388608)) mr)
                  (mul_int (add_int exp32 cone) (cint_i 8388608))
              in
              let bits32 =
                ite (capp U.EqualsInteger [ expf; cint_i 2047 ])
                  (ite (is_zero_bool (capp U.ModInteger [ um; cint z2_52 ]))
                     (add_int (cint_i 2139095040) (mul_int sv (cint_i 2147483648)))
                     (add_int (cint_i 2143289344) (mul_int sv (cint_i 2147483648))))
                  (ite (lt_int ev (cint_i (-126))) sign32
                     (ite (lt_int (cint_i 127) ev)
                        (add_int (cint_i 2139095040) sign32)
                        (add_int sign32 carry)))
              in
              bind bits32 (fun b32 -> b32)))))))

(* ---------- float classification on raw bits (pure integer) ---------- *)

let f32_is_nan t =
  bind (to_u32 t) (fun u ->
    bind (capp U.ModInteger
            [ capp U.DivideInteger [ u; cint_i 8388608 ]; cint_i 256 ]) (fun e ->
      bind (capp U.ModInteger [ u; cint_i 8388608 ]) (fun fr ->
        ite (capp U.EqualsInteger [ e; cint_i 255 ])
          (ite (is_zero_bool fr) czero cone) czero)))

let f64_is_nan t =
  bind (to_u64_math t) (fun u ->
    bind (capp U.ModInteger
            [ capp U.DivideInteger [ u; cint z2_52 ]; cint_i 2048 ]) (fun e ->
      bind (capp U.ModInteger [ u; cint z2_52 ]) (fun fr ->
        ite (capp U.EqualsInteger [ e; cint_i 2047 ])
          (ite (is_zero_bool fr) czero cone) czero)))

let f_is_nan bits t = if bits = 32 then f32_is_nan t else f64_is_nan t

let f_is_inf bits t =
  let mant, _, expmax =
    if bits = 32 then (23, 127, 255) else (52, 1023, 2047)
  in
  let expmod = if bits = 32 then 256 else 2048 in
  let two_mant = Z.shift_left Z.one mant in
  let u = if bits = 32 then to_u32 t else to_u64_math t in
  bind u (fun uu ->
    bind (capp U.ModInteger
            [ capp U.DivideInteger [ uu; cint two_mant ]; cint_i expmod ])
      (fun e ->
        bind (capp U.ModInteger [ uu; cint two_mant ]) (fun fr ->
          ite (capp U.EqualsInteger [ e; cint_i expmax ])
            (ite (is_zero_bool fr) cone czero) czero)))

let f_sign_bit bits t =
  if bits = 32 then
    bind (to_u32 t) (fun u -> capp U.DivideInteger [ u; cint_i 2147483648 ])
  else
    bind (to_u64_math t) (fun u -> capp U.DivideInteger [ u; cint z2_63 ])

let f32_sign_flip t =
  (* G6: the result must stay in unsigned u32 math (the F32 builtin
     operand contract).  The previous signed-pattern wrap produced
     negative integers (e.g. [-512]) that every downstream
     [F32Add/F32Sub/...] rejected as out of u32 range. *)
  bind (to_u32 t) (fun u ->
    ite (lt_int (cint_i 2147483647) u)
      (sub_int u (cint_i 2147483648))
      (add_int u (cint_i 2147483648)))

let f64_sign_flip t =
  bind (to_u64_math t) (fun u ->
    bind (ite (lt_int (cint (Z.sub z2_63 Z.one)) u)
            (sub_int u (cint z2_63))
            (add_int u (cint z2_63))) (fun r ->
      ite (lt_int (cint (Z.sub z2_63 Z.one)) r)
        (sub_int r (cint z2_64)) r))

let f_sign_flip bits t = if bits = 32 then f32_sign_flip t else f64_sign_flip t

let f32_clear_sign t =
  bind (to_u32 t) (fun u ->
    ite (lt_int (cint_i 2147483647) u) (sub_int u (cint_i 2147483648)) u)

let f64_clear_sign t =
  bind (to_u64_math t) (fun u ->
    ite (lt_int (cint (Z.sub z2_63 Z.one)) u) (sub_int u (cint z2_63)) u)

let f_clear_sign bits t =
  if bits = 32 then f32_clear_sign t else f64_clear_sign t

(* 1 iff the float bits value is +/-0.0 (negative zero is falsey). *)
let float_falsey bits t =
  if bits = 32 then
    bind (to_u32 t) (fun u ->
      is_zero_bool (capp U.ModInteger [ u; cint_i 2147483648 ]))
  else
    bind (to_u64_math t) (fun u ->
      is_zero_bool (capp U.ModInteger [ u; cint z2_63 ]))

let cond_falsey_term ctx v ty =
  match resolved_ty ctx ty with
  | FloatTy b -> float_falsey b v
  | _ -> is_zero_bool v

let float_common_ty pctx a b =
  match resolve pctx a, resolve pctx b with
  | FloatTy 64, _ | _, FloatTy 64 -> FloatTy 64
  | FloatTy 32, _ | _, FloatTy 32 -> FloatTy 32
  | _ -> FloatTy 64

(* Convert a value term (canonical for [from]) to the canonical form of
   integer/pointer type [to]. Aggregates/floats are handled by callers. *)
let rec convert ctx t from to_ty =
  ignore ctx;
  let from = resolve ctx.pctx from and to_ty = resolve ctx.pctx to_ty in
  (* Identity conversions: canonical terms stay canonical.  Bool is
     excluded: loads can produce bytes > 1, and normalization to 0/1
     on bool conversion is observable. *)
  if from = to_ty
     && (match from with Int { is_bool = true; _ } -> false | _ -> true)
  then
    (* G6: a FloatTy-32 identity must still canonicalize to unsigned
       u32 math — a signed-pattern producer (sign flip, int cast
       chain) must not leak a negative integer downstream. *)
    (match from with FloatTy 32 -> to_u32 t | _ -> t)
  else if (match to_ty with Int { is_bool = true; _ } -> true | _ -> false)
     && (match from with FloatTy _ -> true | _ -> false)
  then
    (match from with
     | FloatTy b ->
         ite (float_falsey b t) czero cone
     | _ -> t)
  else
  match to_ty with
  | Ptr _ ->
      (match from with
       | Ptr _ -> t
       | Int { bits = 64; signed = false; _ } -> to_u32_math t
       | _ -> to_u32 t)
  | _ ->
  (* Float sources: widen/narrow between float widths, or truncate to a
     mathematical integer that the integer arms below then wrap. *)
  let t, from =
    match from, to_ty with
    | FloatTy 64, FloatTy _ -> (t, from)
    | FloatTy 64, _ -> (f64_bits_to_int_math t, i64_ty)
    | FloatTy 32, FloatTy 32 -> (t, from)
    | FloatTy 32, FloatTy 64 -> (f32_bits_to_f64_bits t, FloatTy 64)
    | FloatTy 32, _ -> (f64_bits_to_int_math (f32_bits_to_f64_bits t), i64_ty)
    | _, _ -> (t, from)
  in
  match to_ty with
  | FloatTy 64 ->
      (match from with
       | FloatTy 64 -> t
       | FloatTy 32 -> f32_bits_to_f64_bits t
       | _ -> int_to_f64_bits t)
  | FloatTy 32 ->
      (match from with
       | FloatTy 32 -> t
       | FloatTy 64 -> f64_bits_to_f32_bits t
       | _ -> f64_bits_to_f32_bits (int_to_f64_bits t))
  | Int { bits = 64; signed = true; _ } ->
      (match from with
       | Int { bits = 32; signed = false; _ } -> to_u32 t
       | Int { bits = 64; signed = false; _ } -> wrap64 t
       | _ -> t)
  | Int { bits = 64; signed = false; _ } -> to_u64_math (convert ctx t from i64_ty)
  | Int { is_bool = true; _ } ->
      bind t (fun v -> ite (is_zero_bool v) czero cone)
  | Int { bits; signed; _ } ->
      (* GAP-08: only a [uint64_t] source can carry a BigInt outside
         i64 range into these arms; route it through mathematical
         wrapping.  All other sources are canonical i64-fitting
         values and keep the fast native paths. *)
      let from_u64 =
        match from with Int { bits = 64; signed = false; _ } -> true | _ -> false
      in
      if bits >= 32 then
        (if signed then (if from_u64 then wrap32_math t else wrap32 t)
         else (if from_u64 then to_u32_math t else to_u32 t))
      else if signed then
        bind (if from_u64 then wrap32_math t else wrap32 t) (fun v ->
          capp U.I32Sar [ capp U.I32Shl [ v; cint_i (32 - bits) ]; cint_i (32 - bits) ])
      else if from_u64 then
        capp U.ModInteger [ t; cint (Z.shift_left Z.one bits) ]
      else capp U.I32And [ t; cint_i ((1 lsl bits) - 1) ]
  | Ptr _ -> to_u32 t
  | FloatTy _ -> t (* bits value passthrough; arithmetic rejects *)
  | _ -> t

(* ---------- math helpers (sqrt/floor/ceil/sincos/atan2) ---------- *)

let fpow2 k = Z.shift_left Z.one k


let bt_int b = ite b cone czero
let bt_eqz a = bind a (fun x -> ite (is_zero_bool x) cone czero)
let bt_eqc a z = bt_int (capp U.EqualsInteger [ a; cint z ])
let bt_and a b =
  bind a (fun x -> bind b (fun y ->
    ite (is_zero_bool x) czero (ite (is_zero_bool y) czero cone)))
let bt_or a b =
  bind a (fun x -> bind b (fun y -> ite (is_zero_bool x) y cone))
let bt_not a = bind a (fun x -> ite (is_zero_bool x) cone czero)
let bt_ne_zero a = bind a (fun x -> ite (is_zero_bool x) czero cone)
let bt_lt_int a b = bt_int (lt_int a b)
let bt_ge_int a b = bt_int (capp U.LessThanEqualsInteger [ b; a ])
let ite_int c aTop aBot = bind c (fun cv -> ite (is_zero_bool cv) aBot aTop)

let loop1_term a0 body =
  let recn = fresh "l1r" and xn = fresh "l1x" in
  let call a = U.Apply (var recn, a) in
  let body_t = body xn call in
  U.Apply (U.Apply (z_comb (), U.Lambda (recn, U.Lambda (xn, body_t))), a0)

let loop2_term a0 b0 body =
  let recn = fresh "l2r" and an = fresh "l2a" and bn = fresh "l2b" in
  let call a b = U.Apply (U.Apply (var recn, a), b) in
  let body_t = body an bn call in
  U.Apply
    (U.Apply
       (U.Apply (z_comb (), U.Lambda (recn, U.Lambda (an, U.Lambda (bn, body_t)))),
        a0),
     b0)

let loop3_term a0 b0 c0 body =
  let recn = fresh "l3r" and an = fresh "l3a" and bn = fresh "l3b" and cn = fresh "l3c" in
  let call a b c = U.Apply (U.Apply (U.Apply (var recn, a), b), c) in
  let body_t = body an bn cn call in
  U.Apply
    (U.Apply
       (U.Apply
          (U.Apply
             (z_comb (),
              U.Lambda (recn, U.Lambda (an, U.Lambda (bn, U.Lambda (cn, body_t))))),
           a0),
        b0),
     c0)

let isqrt_term n =
  bind n (fun nv ->
    loop1_term nv (fun xn call ->
      bind (capp U.DivideInteger [ nv; var xn ]) (fun qq ->
        bind (capp U.DivideInteger [ add_int (var xn) qq; cint_i 2 ]) (fun yv ->
          ite (lt_int yv (var xn)) (call yv) (var xn)))))

let bits_math_to_pattern bits m =
  (* f32 values are carried as unsigned u32 math (the uplcrane F32
     builtin operand contract); f64 values as signed i64 patterns. *)
  bind m (fun mm ->
    if bits = 32 then mm
    else
      ite (lt_int (cint (Z.sub z2_63 Z.one)) mm)
        (sub_int mm (cint z2_64)) mm)

let float_decode bits t k =
  bind t (fun tv ->
    let u = if bits = 32 then to_u32 tv else to_u64_math tv in
    let sbit, ediv, emod, fmod =
      if bits = 32 then
        (Z.of_int 2147483648, Z.of_int 8388608, Z.of_int 256, Z.of_int 8388608)
      else (z2_63, z2_52, Z.of_int 2048, z2_52)
    in
    bind u (fun uu ->
      bind (capp U.DivideInteger [ uu; cint sbit ]) (fun sg ->
        bind (capp U.ModInteger
                [ capp U.DivideInteger [ uu; cint ediv ]; cint emod ]) (fun ef ->
          bind (capp U.ModInteger [ uu; cint fmod ]) (fun fr ->
            k sg ef fr uu)))))

let float_params bits =
  if bits = 32 then (23, 127, 255)
  else (52, 1023, 2047)

let canonical_nan_term bits =
  let mant, _, expmax = float_params bits in
  bits_math_to_pattern bits
    (cint (Z.add (Z.mul (Z.of_int expmax) (fpow2 mant)) (fpow2 (mant - 1))))

let float_sqrt_term bits t =
  let mant, bias, expmax = float_params bits in
  let p = mant + 1 in
  let two_mant = fpow2 mant in
  let g = p + 2 in
  let finish_from_me m e =
    let big_e = sub_int e (cint_i mant) in
    bind big_e (fun ee0 ->
      bind (capp U.ModInteger [ ee0; cint_i 2 ]) (fun em ->
        bind (bt_ne_zero em) (fun odd ->
          bind (ite (is_zero_bool odd) m (mul_int m (cint_i 2))) (fun mm ->
            bind (ite (is_zero_bool odd) ee0 (sub_int ee0 cone)) (fun ee ->
              bind (mul_int mm (cint (fpow2 (2 * g)))) (fun sc ->
                bind (isqrt_term sc) (fun q ->
                  bind (bt_ne_zero (sub_int sc (mul_int q q))) (fun sticky0 ->
                    let e2init = sub_int (capp U.DivideInteger [ ee; cint_i 2 ]) (cint_i g) in
                    bind e2init (fun e20 ->
                      let norm =
                        loop3_term q e20 sticky0 (fun qn en sn call ->
                          let too_big =
                            lt_int (cint (Z.sub (fpow2 (p + g)) Z.one)) (var qn)
                          in
                          let too_small = lt_int (var qn) (cint (fpow2 (p - 1 + g))) in
                          ite too_big
                            (call (capp U.DivideInteger [ var qn; cint_i 2 ])
                               (add_int (var en) cone)
                               (bt_or (var sn)
                                  (bt_ne_zero
                                     (capp U.ModInteger [ var qn; cint_i 2 ]))))
                            (ite too_small
                               (call (mul_int (var qn) (cint_i 2)) (sub_int (var en) cone) (var sn))
                               (U.Constr (0, [ var qn; U.Constr (0, [ var en; var sn ]) ]))))
                      in
                      case2 norm (fun qv ev ->
                        case2 ev (fun e2v stv ->
                          bind (capp U.DivideInteger [ qv; cint (fpow2 g) ]) (fun kept ->
                            bind (capp U.ModInteger [ qv; cint (fpow2 g) ]) (fun dropped ->
                              let half = fpow2 (g - 1) in
                              let round_up =
                                bt_or
                                  (bt_int (lt_int (cint half) dropped))
                                  (bt_and
                                     (bt_eqc dropped half)
                                     (bt_or stv
                                        (bt_ne_zero
                                           (capp U.ModInteger [ kept; cint_i 2 ]))))
                              in
                              bind round_up (fun ru ->
                                bind (add_int kept ru) (fun kept2 ->
                                  let final_bits kc ec =
                                    bind kc (fun k2 ->
                                      bind ec (fun e2 ->
                                        let expfield =
                                          add_int e2 (cint_i (g + p - 1 + bias))
                                        in
                                        bits_math_to_pattern bits
                                          (add_int
                                             (mul_int expfield (cint two_mant))
                                             (sub_int k2 (cint two_mant)))))
                                  in
                                  ite (capp U.EqualsInteger
                                         [ kept2; cint (fpow2 p) ])
                                    (final_bits
                                       (capp U.DivideInteger [ kept2; cint_i 2 ])
                                       (add_int e2v cone))
                                    (final_bits kept2 e2v))))))))))))))))
  in
  float_decode bits t (fun sg ef fr _uu ->
    let signbit = if bits = 32 then Z.of_int 2147483648 else z2_63 in
    let zero_math = mul_int sg (cint signbit) in
    let nan_math =
      bits_math_to_pattern bits
        (add_int (mul_int sg (cint signbit))
           (cint (Z.add (Z.mul (Z.of_int expmax) two_mant) (fpow2 (mant - 1)))))
    in
    let inf_math =
      bits_math_to_pattern bits (cint (Z.mul (Z.of_int expmax) two_mant))
    in
    let is_zero_b = bt_and (bt_eqz ef) (bt_eqz fr) in
    let is_max_b = bt_eqc ef (Z.of_int expmax) in
    let is_nan_b = bt_and is_max_b (bt_not (bt_eqz fr)) in
    let is_inf_b = bt_and is_max_b (bt_eqz fr) in
    let normal_path =
      bind ef (fun ev ->
        bind fr (fun fv ->
          ite (is_zero_bool ev)
            (case2
               (loop2_term fv (cint_i (1 - bias)) (fun mn en call ->
                  ite (lt_int (var mn) (cint two_mant))
                    (call (mul_int (var mn) (cint_i 2)) (sub_int (var en) cone))
                    (U.Constr (0, [ var mn; var en ]))))
               (fun mv ev2 -> finish_from_me mv ev2))
            (finish_from_me (add_int fv (cint two_mant))
               (sub_int ev (cint_i bias)))))
    in
    let neg_b = bt_ne_zero sg in
    ite_int is_nan_b nan_math
      (ite_int is_inf_b
         (ite_int neg_b nan_math inf_math)
         (ite_int is_zero_b
            (bits_math_to_pattern bits zero_math)
            (ite_int neg_b nan_math normal_path))))

let float_floor_ceil_term bits t is_ceil =
  let mant, bias, expmax = float_params bits in
  let p = mant + 1 in
  let two_mant = fpow2 mant in
  let signbit = if bits = 32 then Z.of_int 2147483648 else z2_63 in
  float_decode bits t (fun sg ef fr uu ->
    let e = sub_int ef (cint_i bias) in
    let const_bits f =
      if bits = 32 then cint (f32_bits_u32_z f) else cint (f64_bits_z f)
    in
    let untouched = bits_math_to_pattern bits uu in
    let neg_zero_bits =
      if bits = 32 then cint_i 2147483648
      else cint (Z.of_int64 Int64.min_int)
    in
    let small_result =
      ite_int (bt_eqz sg)
        (if is_ceil then const_bits 1.0 else const_bits 0.0)
        (if is_ceil then neg_zero_bits else const_bits (-1.0))
    in
    let main_path =
      bind (sub_int (cint_i mant) e) (fun sh ->
        bind (pow2_term () sh) (fun pw ->
          bind (add_int fr (cint two_mant)) (fun mm ->
            bind (capp U.DivideInteger [ mm; pw ]) (fun truncm ->
              bind (capp U.ModInteger [ mm; pw ]) (fun dropped ->
                let bump =
                  bt_and (bt_ne_zero dropped)
                    (if is_ceil then bt_not sg else sg)
                in
                bind bump (fun bp ->
                  bind (add_int truncm bp) (fun adj ->
                    bind (pow2_term () sh) (fun pw2 ->
                      bind (mul_int adj pw2) (fun mprime ->
                        let encode mc ec =
                          bind mc (fun m2 ->
                            bind ec (fun e2 ->
                              let expfield = add_int e2 (cint_i bias) in
                              bits_math_to_pattern bits
                                (add_int
                                   (add_int
                                      (mul_int sg (cint signbit))
                                      (mul_int expfield (cint two_mant)))
                                   (sub_int m2 (cint two_mant)))))
                        in
                        ite (lt_int (cint (Z.sub (fpow2 p) Z.one)) mprime)
                          (encode (capp U.DivideInteger [ mprime; cint_i 2 ])
                             (add_int e cone))
                          (encode mprime e))))))))))
    in
    ite_int (bt_eqc ef (Z.of_int expmax)) untouched
      (ite_int (bt_and (bt_eqz ef) (bt_eqz fr)) untouched
         (ite_int (bt_lt_int e czero) small_result
            (ite_int (bt_ge_int e (cint_i mant)) untouched main_path))))

let fconst_term bits f =
  if bits = 32 then cint (f32_bits_u32_z f) else cint (f64_bits_z f)

let fop_term bits op a b =
  (* G6: mask every f32 operand to unsigned u32 math at the builtin
     boundary so no signed-pattern value can ever reach an F32
     builtin, whatever path produced it (loads, casts, sign flips,
     parameters, phis-by-memory). *)
  let a = if bits = 32 then to_u32 a else a
  and b = if bits = 32 then to_u32 b else b in
  let bname =
    match bits, op with
    | 32, "+" -> U.F32Add | 32, "-" -> U.F32Sub
    | 32, "*" -> U.F32Mul | 32, "/" -> U.F32Div
    | _, "+" -> U.F64Add | _, "-" -> U.F64Sub
    | _, "*" -> U.F64Mul | _ -> U.F64Div
  in
  capp bname [ a; b ]

let f_lt_term bits a b =
  let a = if bits = 32 then to_u32 a else a
  and b = if bits = 32 then to_u32 b else b in
  capp (if bits = 32 then U.F32Lt else U.F64Lt) [ a; b ]

let fact_float n =
  let rec go k acc = if k > n then acc else go (k + 1) (acc *. float_of_int k) in
  go 2 1.0

let sin_poly_term bits r =
  let n = if bits = 32 then 4 else 6 in
  bind r (fun rv ->
    bind (fop_term bits "*" rv rv) (fun r2 ->
      let coeff k =
        let c = 1.0 /. fact_float (2 * k + 1) in
        if k mod 2 = 0 then c else -.c
      in
      let acc = ref (fconst_term bits (coeff n)) in
      for k = n - 1 downto 0 do
        acc := fop_term bits "+" (fconst_term bits (coeff k))
          (fop_term bits "*" r2 !acc)
      done;
      fop_term bits "*" rv !acc))

let cos_poly_term bits r =
  let n = if bits = 32 then 4 else 6 in
  bind r (fun rv ->
    bind (fop_term bits "*" rv rv) (fun r2 ->
      let coeff k =
        let c = 1.0 /. fact_float (2 * k) in
        if k mod 2 = 0 then c else -.c
      in
      let acc = ref (fconst_term bits (coeff n)) in
      for k = n - 1 downto 0 do
        acc := fop_term bits "+" (fconst_term bits (coeff k))
          (fop_term bits "*" r2 !acc)
      done;
      !acc))

let float_sincos_term ctx bits t want_cos =
  let _, _, expmax = float_params bits in
  float_decode bits t (fun _sg ef _fr _uu ->
    bind (bt_eqc ef (Z.of_int expmax)) (fun sp ->
      ite (is_zero_bool sp)
        (bind t (fun tv ->
           let t1 = fop_term bits "*" tv (fconst_term bits (2.0 /. Float.pi)) in
           bind t1 (fun t1v ->
             bind (f_lt_term bits t1v (fconst_term bits 0.0)) (fun negl ->
               let adj =
                 ite negl (fconst_term bits (-0.5)) (fconst_term bits 0.5)
               in
               bind (fop_term bits "+" t1v adj) (fun tv2 ->
                 bind (convert ctx tv2 (FloatTy bits) i64_ty) (fun kv ->
                   bind (convert ctx kv i64_ty (FloatTy bits)) (fun kf ->
                     bind (fop_term bits "*" kf
                             (fconst_term bits (Float.pi /. 2.0))) (fun kh ->
                       bind (fop_term bits "-" tv kh) (fun rv ->
                         bind (capp U.ModInteger [ kv; cint_i 4 ]) (fun qm ->
                           let quad =
                             ite (lt_int qm czero) (add_int qm (cint_i 4)) qm
                           in
                           bind quad (fun qd ->
                             let pr = sin_poly_term bits rv in
                             let qr = cos_poly_term bits rv in
                             let c0, c1, c2, c3 =
                               if want_cos then
                                 (qr, f_sign_flip bits pr, f_sign_flip bits qr, pr)
                               else
                                 (pr, qr, f_sign_flip bits pr, f_sign_flip bits qr)
                             in
                             ite (capp U.EqualsInteger [ qd; cint_i 0 ]) c0
                               (ite (capp U.EqualsInteger [ qd; cint_i 1 ]) c1
                                  (ite (capp U.EqualsInteger [ qd; cint_i 2 ])
                                     c2 c3)))))))))))))
        (canonical_nan_term bits)))

let atan_poly_term bits t =
  let n = if bits = 32 then 4 else 7 in
  bind t (fun tv ->
    bind (fop_term bits "*" tv tv) (fun t2 ->
      let coeff k =
        let c = 1.0 /. float_of_int (2 * k + 1) in
        if k mod 2 = 0 then c else -.c
      in
      let acc = ref (fconst_term bits (coeff n)) in
      for k = n - 1 downto 0 do
        acc := fop_term bits "+" (fconst_term bits (coeff k))
          (fop_term bits "*" t2 !acc)
      done;
      fop_term bits "*" tv !acc))

let float_atan2_term ctx bits yt xt =
  ignore ctx;
  bind yt (fun yv ->
    bind xt (fun xv ->
      float_decode bits yv (fun sgy efy fry _ ->
        float_decode bits xv (fun sgx efx frx _ ->
          let _, _, expmax = float_params bits in
          let pi_c = fconst_term bits Float.pi in
          let half_pi = fconst_term bits (Float.pi /. 2.0) in
          let quarter_pi = fconst_term bits (Float.pi /. 4.0) in
          let three_pi4 = fconst_term bits (3.0 *. Float.pi /. 4.0) in
          let signed_by sgn c =
            bind (bt_ne_zero sgn) (fun sn ->
              ite (is_zero_bool sn) c (f_sign_flip bits c))
          in
          let yzero = bt_and (bt_eqz efy) (bt_eqz fry) in
          let xzero = bt_and (bt_eqz efx) (bt_eqz frx) in
          let ynan =
            bt_and (bt_eqc efy (Z.of_int expmax)) (bt_not (bt_eqz fry))
          in
          let xnan =
            bt_and (bt_eqc efx (Z.of_int expmax)) (bt_not (bt_eqz frx))
          in
          let yinf = bt_and (bt_eqc efy (Z.of_int expmax)) (bt_eqz fry) in
          let xinf = bt_and (bt_eqc efx (Z.of_int expmax)) (bt_eqz frx) in
          let general =
            let z = fop_term bits "/" yv xv in
            bind z (fun zv ->
              let az = f_clear_sign bits zv in
              bind az (fun azv ->
                bind (f_lt_term bits (fconst_term bits 1.0) azv) (fun big ->
                  let red =
                    ite big (fop_term bits "/" (fconst_term bits 1.0) azv) azv
                  in
                  bind red (fun redv ->
                    let halve u =
                      let one_plus =
                        fop_term bits "+" (fconst_term bits 1.0)
                          (fop_term bits "*" u u)
                      in
                      bind one_plus (fun op1 ->
                        bind (float_sqrt_term bits op1) (fun sq ->
                          fop_term bits "/" u
                            (fop_term bits "+" (fconst_term bits 1.0) sq)))
                    in
                    bind (halve redv) (fun h1 ->
                      bind (halve h1) (fun h2 ->
                        bind (fop_term bits "*" (fconst_term bits 4.0)
                                (atan_poly_term bits h2)) (fun small ->
                          let atan_abs =
                            ite big
                              (fop_term bits "-" half_pi small)
                              small
                          in
                          bind atan_abs (fun aav ->
                            let a_sign =
                              bt_or
                                (bt_and (bt_ne_zero sgy) (bt_not (bt_ne_zero sgx)))
                                (bt_and (bt_not (bt_ne_zero sgy)) (bt_ne_zero sgx))
                            in
                            bind a_sign (fun asn ->
                              let aval =
                                ite (is_zero_bool asn) aav
                                  (f_sign_flip bits aav)
                              in
                              bind aval (fun av2 ->
                                ite_int (bt_eqz sgx) av2
                                  (ite_int (bt_eqz sgy)
                                     (fop_term bits "+" av2 pi_c)
                                     (fop_term bits "-" av2 pi_c))))))))))))
          in
          ite_int (bt_or ynan xnan) (canonical_nan_term bits)
            (ite_int yinf
               (ite_int xinf
                  (signed_by sgy
                     (ite_int
                        (bt_or
                           (bt_and (bt_eqz sgy) (bt_eqz sgx))
                           (bt_and (bt_ne_zero sgy) (bt_ne_zero sgx)))
                        quarter_pi three_pi4))
                  (signed_by sgy half_pi))
               (ite_int xinf (signed_by sgy (fconst_term bits 0.0))
                  (ite_int yzero
                     (ite_int (bt_ne_zero sgx)
                        (signed_by sgy pi_c)
                        (signed_by sgy (fconst_term bits 0.0)))
                     (ite_int xzero (signed_by sgy half_pi) general))))))))

let store_builtin_for_size sz =
  if sz <= 1 then U.MemStore8 else if sz <= 2 then U.MemStore16
  else if sz <= 4 then U.MemStore32 else U.MemStore64

let load_term ctx addr ty =
  let ty = resolve ctx.pctx ty in
  match ty with
  | Int { bits; signed; is_bool } ->
      if is_bool then capp U.MemLoadU8 [ addr ]
      else if bits <= 8 then capp (if signed then U.MemLoadI8 else U.MemLoadU8) [ addr ]
      else if bits <= 16 then capp (if signed then U.MemLoadI16 else U.MemLoadU16) [ addr ]
      else if bits <= 32 then capp (if signed then U.MemLoadI32 else U.MemLoadU32) [ addr ]
      else if signed then capp U.MemLoadI64 [ addr ]
      else to_u64_math (capp U.MemLoadI64 [ addr ])
  | Ptr _ -> capp U.MemLoadU32 [ addr ]
  | FloatTy 32 -> capp U.MemLoadU32 [ addr ]
  | FloatTy _ -> capp U.MemLoadI64 [ addr ]
  | _ -> fail_unreach "load of non-scalar"

let store_term ctx addr ty value =
  let sz = ty_size ctx.pctx ty in
  (* [MemStore64] rejects u64-math values above the i64 range;
     wrap to the signed pattern (identical stored bytes).  Callers
     pass [convert]-canonicalized values for the slot type, so a
     <=32-bit slot always receives an i64-fitting value (GAP-08:
     a [uint64_t] source narrows through [convert]'s mathematical
     arms before it reaches this store). *)
  let value =
    match resolve ctx.pctx ty with
    | Int { bits = 64; signed = false; _ } -> wrap64 value
    | FloatTy 64 -> value
    | _ -> value
  in
  capp (store_builtin_for_size sz) [ addr; value ]

(* ---------- bitfield runtime terms ---------- *)

let bf_signed_of_ty ctx ty =
  match resolve ctx.pctx ty with
  | Int { signed; _ } -> signed
  | _ -> true

(* Raw storage-unit load as unsigned mathematical integer. *)
let bf_unit_load ctx addr fty =
  match ty_size ctx.pctx fty with
  | 1 -> capp U.MemLoadU8 [ addr ]
  | 2 -> capp U.MemLoadU16 [ addr ]
  | 4 -> capp U.MemLoadU32 [ addr ]
  | _ -> to_u64_math (capp U.MemLoadI64 [ addr ])

let bf_unit_store ctx addr fty v =
  let sz = ty_size ctx.pctx fty in
  let v = if sz >= 8 then wrap64 v else v in
  capp (store_builtin_for_size sz) [ addr; v ]

let bf_pow2 k = Z.shift_left Z.one k

(* Extract field bits from a bound unsigned unit-math value term. *)
let bf_extract_math width bitpos signed unit_math =
  bind unit_math (fun u ->
    let shifted =
      if bitpos = 0 then u
      else capp U.DivideInteger [ u; cint (bf_pow2 bitpos) ]
    in
    let masked = capp U.ModInteger [ shifted; cint (bf_pow2 width) ] in
    if signed && width > 0 then
      bind masked (fun m ->
        ite (lt_int (cint (Z.sub (bf_pow2 (width - 1)) Z.one)) m)
          (sub_int m (cint (bf_pow2 width))) m)
    else masked)

(* Value (already converted to the declared type) -> field value math:
   mask to width, then sign-extend for signed bitfields. *)
let bf_value_field_math width signed value_math =
  bind (to_u64_math value_math) (fun u ->
    let masked = capp U.ModInteger [ u; cint (bf_pow2 width) ] in
    if signed && width > 0 then
      bind masked (fun m ->
        ite (lt_int (cint (Z.sub (bf_pow2 (width - 1)) Z.one)) m)
          (sub_int m (cint (bf_pow2 width))) m)
    else masked)

(* Insert [value_math] (declared-type math) into [unit_math] at bitpos,
   preserving adjacent bits. Both inputs get bound exactly once. *)
let bf_insert_math width bitpos unit_math value_math =
  bind unit_math (fun u ->
    bind (to_u64_math value_math) (fun v ->
      let low =
        if bitpos = 0 then czero
        else capp U.ModInteger [ u; cint (bf_pow2 bitpos) ]
      in
      let field_bits =
        mul_int (capp U.ModInteger [ v; cint (bf_pow2 width) ])
          (cint (bf_pow2 bitpos))
      in
      let high =
        mul_int
          (capp U.DivideInteger [ u; cint (bf_pow2 (bitpos + width)) ])
          (cint (bf_pow2 (bitpos + width)))
      in
      add_int (add_int low field_bits) high))

(* Read-modify-write one bitfield; yields the converted stored value. *)
let bf_rmw_store ctx unit_addr fty width bitpos value value_ty =
  bind unit_addr (fun ua ->
    bind value (fun vv ->
      let converted = convert ctx vv value_ty fty in
      bind converted (fun cv ->
        bind (bf_unit_load ctx ua fty) (fun u ->
          bind (bf_insert_math width bitpos u cv) (fun nv ->
            seq (bf_unit_store ctx ua fty nv) cv)))))

(* Read one bitfield from a unit address term; yields declared-type math. *)
let bf_read ctx unit_addr fty width bitpos =
  let signed = bf_signed_of_ty ctx fty in
  bind unit_addr (fun ua ->
    bf_extract_math width bitpos signed (bf_unit_load ctx ua fty))

(* Compound-literal address generation (defined after initializer
   stores below; indirection like [call_gen_impl]). *)
let compound_addr_impl :
    (gctx -> int -> ty -> (string option * expr) list -> Loc.t -> U.term * ty) ref =
  ref (fun _ _ _ _ at -> fail at "internal error: compound generator not initialized")

(* Legacy [Cast (ty, InitList)] compound spelling (constructed ASTs):
   occurrence id derived from the source location so frame allocation
   and generation agree without a parser-assigned id. *)
let legacy_compound_id (at : Loc.t) : int =
  let h = ref 0 in
  String.iter (fun c -> h := (!h * 131 + Char.code c) land 0x3fffffff) at.D.filename;
  100000000 + (!h * 1000003 + at.D.line_start * 9176 + at.D.col_start) land 0x3fffffff



let field_layout_ex ctx ty field at =
  match struct_layout_of ctx.pctx (resolved_ty ctx ty) with
  | Some (fields, _, _) ->
      (match List.find_opt (fun (n, _, _) -> field_entry_name_match n field) fields with
       | Some (n, t, off) -> (n, t, off)
       | None -> fail at ("no field " ^ field))
  | None -> fail at "field access on a non-aggregate value"

let field_layout ctx ty field at =
  let _, t, off = field_layout_ex ctx ty field at in
  (t, off)

let compound_resolved_ty ctx ty items =
  match resolve ctx.pctx ty with
  | Array (el, -1) -> Array (el, init_list_len_for ctx.pctx ty items)
  | t -> t

(* ---------- type inference (for sizeof / lvalue disambiguation) ---------- *)

let rec infer_ty ctx e =
  match e.node with
  | IntLit (z, base, suffix) -> lit_ty (z, base, suffix)
  | FloatLit _ -> FloatTy 64
  | StringLit _ -> Ptr (int_ty 8 false)
  | Name n ->
      (match lookup_env ctx n with
       | Some slot -> slot.slot_ty
       | None ->
           (match Hashtbl.find_opt ctx.pctx.fidx n with
            | Some idx ->
                let fn = ctx.pctx.funcs.(idx).fi_def in
                Ptr (Fn (fn.fret, fn.fparams))
            | None ->
                (match Hashtbl.find_opt ctx.pctx.enum_consts n with
                 | Some _ -> i32_ty
                 | None -> fail e.at ("unknown variable " ^ n))))
  | Member (b, f) -> fst (field_layout ctx (infer_ty ctx b) f e.at)
  | Arrow (b, f) ->
      fst (field_layout ctx (arrow_pointee ctx (infer_ty ctx b) e.at) f e.at)
  | Index (b, _) ->
      (match resolved_ty ctx (infer_ty ctx b) with
       | Array (el, _) -> el
       | Ptr el -> el
       | _ -> fail e.at "indexing a non-array value")
  | Call (callee, args) ->
      (match callee.node, args with
       | Name "__builtin_va_arg", [ _; { node = Cast (t, _); _ } ] -> t
       | Name "__builtin_va_start", _ -> Void
       | Name "__builtin_va_end", _ -> Void
       | _ ->
           (match resolved_ty ctx (infer_ty ctx callee) with
            | Ptr (Fn (ret, _)) -> ret
            | Fn (ret, _) -> ret
            | _ -> i32_ty))
  | Unary ("*", p) ->
      (match resolved_ty ctx (infer_ty ctx p) with
       | Ptr t -> t
       | Array (el, _) -> el (* G2: decay inside dereference *)
       | _ -> fail e.at "dereference of non-pointer")
  | Unary ("&", a) ->
      (* R1-B4: [&f] keeps the single [Ptr (Fn ..)] level. *)
      (match resolved_ty ctx (infer_ty ctx a) with
       | (Ptr (Fn _)) as t -> t
       | Array (el, _) -> Ptr el
       | t -> Ptr t)
  | Unary ("!", _) -> i32_ty
  | Unary ("~", a) -> promote ctx.pctx (infer_ty ctx a)
  | Unary (_, a) -> promote ctx.pctx (infer_ty ctx a)
  | Binary (op, a, b) ->
      if List.mem op [ "=="; "!="; "<"; "<="; ">"; ">="; "&&"; "||" ] then i32_ty
      else begin
        let ta = resolved_ty ctx (infer_ty ctx a) and tb = resolved_ty ctx (infer_ty ctx b) in
        match ta, tb with
        | FloatTy _, _ | _, FloatTy _ -> float_common_ty ctx.pctx ta tb
        | Ptr _, Ptr _ when op = "-" -> i64_ty
        | Ptr _, _ -> ta
        | _, Ptr _ -> tb
        | _ -> common_int_ty ctx.pctx ta tb
      end
  | Ternary (_, a, b) ->
      let ta = infer_ty ctx a and tb = infer_ty ctx b in
      (match resolved_ty ctx ta, resolved_ty ctx tb with
       | (Ptr _) as t, _ -> t
       | _, ((Ptr _) as t) -> t
       | FloatTy _, _ | _, FloatTy _ -> float_common_ty ctx.pctx ta tb
       | _ -> common_int_ty ctx.pctx ta tb)
  | Cast (t, _) -> t
  | Assign (_, lhs, _) -> infer_ty ctx lhs
  | IncDec (a, _, _) -> infer_ty ctx a
  | SizeofTy _ | SizeofExpr _ -> u32_ty
  | Comma (_, b) -> infer_ty ctx b
  | CompoundLit (_, t, items) -> compound_resolved_ty ctx t items
  | InitList _ -> fail e.at "initializer list has no standalone type"

(* ---------- lvalue / expression generation ---------- *)

let decay_or_load ctx addr ty =
  match resolved_ty ctx ty with
  | Array (el, _) -> (addr, Ptr el)
  | Struct _ | Union _ -> (addr, resolved_ty ctx ty)
  | Fn _ -> (addr, ty)
  | t -> (load_term ctx addr t, t)

(* call_gen is mutually recursive with gen_expr but sits after the
   function-table helpers; indirection through this reference keeps one
   pass without moving the dispatch machinery. *)
let call_gen_impl : (gctx -> expr -> expr list -> Loc.t -> U.term * ty) ref =
  ref (fun _ _ _ at -> fail at "internal error: call generator not initialized")

(* Constant folding for literal-only integer expressions.  Division,
   remainder and shifts are excluded: their backend semantics (traps,
   count masking) differ from mathematical const_eval on overflow /
   oversized counts.  Float syntax is excluded likewise. *)
(* [const_eval] resolves names through enums/globals only, ignoring
   locals and mutability; folding is therefore restricted to
   expressions whose names are all enum constants. *)
(** Label-count threshold for Case dispatch of switches.
    [UPLCC_V2_SWITCH_CASE_MIN] overrides it for A/B measurements. *)
let switch_case_min =
  match Sys.getenv_opt "UPLCC_V2_SWITCH_CASE_MIN" with
  | Some s -> (try max 4 (int_of_string s) with _ -> 16)
  | None -> 16

let fold_names_ok ctx e =
  (* A name folds only when it denotes the enum constant [const_eval]
     would resolve: an in-scope local/parameter, a global, or a
     function with the same name shadows the enum member in C, and
     [const_eval] would still return the enum value. *)
  let shadowed n =
    List.exists (fun (nm, _) -> String.equal nm n) ctx.env
    || Hashtbl.mem ctx.pctx.gmap n
    || Hashtbl.mem ctx.pctx.fidx n
  in
  let ok = ref true in
  walk_expr
    (fun x ->
      match x.node with
      | Name n when not (Hashtbl.mem ctx.pctx.enum_consts n) || shadowed n ->
          ok := false
      | _ -> ())
    e;
  !ok

let try_const_fold_int ctx e =
  if has_float_syntax e || not (fold_names_ok ctx e) then None
  else
    (try
       let rty = resolve ctx.pctx (infer_ty ctx e) in
       match rty with
       | Int _ ->
           let z = trunc_z_to_ty (const_eval ctx.pctx e) rty in
           Some (cint z, rty)
       | _ -> None
     with V2Error _ -> None)

let foldable_binary_op op =
  List.mem op [ "+"; "-"; "*"; "&"; "|"; "^"; "=="; "!="; "<"; "<="; ">"; ">="; "&&"; "||" ]


let rec gen_addr ctx e : U.term * ty =
  match e.node with
  | Name n ->
      (match lookup_env ctx n with
       | Some slot -> (slot_addr_term ctx slot, slot.slot_ty)
       | None ->
           (match Hashtbl.find_opt ctx.pctx.fidx n with
            | Some idx ->
                let fn = ctx.pctx.funcs.(idx).fi_def in
                (cint_i idx, Ptr (Fn (fn.fret, fn.fparams)))
            | None -> fail e.at ("unknown variable " ^ n)))
  | Member (base, field) ->
      let baddr, bty = gen_addr ctx base in
      let (lname, fty, off) = field_layout_ex ctx bty field e.at in
      (match bf_layout_parse lname with
       | Some _ ->
           fail e.at ("cannot take the address of bitfield '" ^ field ^ "'")
       | None ->
           (bind baddr (fun av -> if off = 0 then av else add_int av (cint_i off)), fty))
  | Arrow (base, field) ->
      let bval, bty = gen_expr ctx base in
      let pointee = arrow_pointee ctx bty e.at in
      let (lname, fty, off) = field_layout_ex ctx pointee field e.at in
      (match bf_layout_parse lname with
       | Some _ ->
           fail e.at ("cannot take the address of bitfield '" ^ field ^ "'")
       | None ->
           (bind bval (fun av -> if off = 0 then av else add_int av (cint_i off)), fty))
  | CompoundLit (id, ty, items) -> !compound_addr_impl ctx id ty items e.at
  | Index (base, idx) ->
      let bty = infer_ty ctx base in
      (match resolved_ty ctx bty with
       | Array (el, _) ->
           let baddr, _ = gen_addr ctx base in
           let ival, _it = gen_expr ctx idx in
           let esz = ty_size ctx.pctx el in
           (bind baddr (fun av ->
              bind ival (fun iv ->
                add_int av (if esz = 1 then iv else mul_int iv (cint_i esz)))),
            el)
       | Ptr el ->
           let bval, _ = gen_expr ctx base in
           let ival, _it = gen_expr ctx idx in
           let esz = ty_size ctx.pctx el in
           (bind bval (fun av ->
              bind ival (fun iv ->
                add_int av (if esz = 1 then iv else mul_int iv (cint_i esz)))),
            Ptr el |> fun _ -> el)
       | _ ->
           (match base.node with
            | StringLit s ->
                let ival, _ = gen_expr ctx idx in
                let a = string_addr ctx.pctx s in
                (bind ival (fun iv -> add_int (cint_i a) iv), int_ty 8 true)
            | _ -> fail e.at "indexing a non-array, non-pointer value"))
  | Unary ("*", p) ->
      let pval, pty = gen_expr ctx p in
      let pointee =
        match resolved_ty ctx pty with Ptr t -> t | _ -> fail e.at "dereference of non-pointer"
      in
      (pval, pointee)
  | Cast (t, inner) ->
      let t = resolved_ty ctx t in
      (match t with
       | Ptr el ->
           (match inner.node with
            | Name _ | Member _ | Arrow _ | Index _ | Unary ("*", _) ->
                gen_addr ctx inner |> fun (a, _) -> (a, el)
            | _ ->
                let v, _ = gen_expr ctx inner in (v, el))
       | _ -> fail e.at "cast of an lvalue to a non-pointer type")
  | _ -> fail e.at "not an lvalue"

and gen_expr ctx e : U.term * ty =
  match e.node with
  | IntLit (z, base, suffix) -> (cint z, lit_ty (z, base, suffix))
  | FloatLit f -> (cint (f64_bits_z f), FloatTy 64)
  | StringLit s -> (cint_i (string_addr ctx.pctx s), Ptr (int_ty 8 false))
  | Name n ->
      (match lookup_env ctx n with
       | Some slot -> decay_or_load ctx (slot_addr_term ctx slot) slot.slot_ty
       | None ->
           (match Hashtbl.find_opt ctx.pctx.fidx n with
            | Some idx ->
                let fn = ctx.pctx.funcs.(idx).fi_def in
                (cint_i idx, Ptr (Fn (fn.fret, fn.fparams)))
            | None ->
                (match Hashtbl.find_opt ctx.pctx.enum_consts n with
                 | Some z -> (cint z, i32_ty)
                 | None -> fail e.at ("unknown variable " ^ n))))
  | Member (base, field) ->
      let bty = infer_ty ctx base in
      let (lname, fty, off) = field_layout_ex ctx bty field e.at in
      (* R1-B4: a struct value produced by a call/ternary is an
         address term, not an lvalue in any frame slot; field access
         loads from that address directly. *)
      let temp_addr =
        match base.node with
        | Call _ | Ternary _ -> Some (fst (gen_expr ctx base))
        | _ -> None
      in
      (match bf_layout_parse lname with
       | Some (w, bp, _) ->
           let baddr =
             match temp_addr with
             | Some v -> v
             | None -> fst (gen_addr ctx base)
           in
           let unit_addr =
             bind baddr (fun av -> if off = 0 then av else add_int av (cint_i off))
           in
           (bf_read ctx unit_addr fty w bp, fty)
       | None ->
           (match temp_addr with
            | Some bv ->
                let addr =
                  bind bv (fun av -> if off = 0 then av else add_int av (cint_i off))
                in
                decay_or_load ctx addr fty
            | None ->
                let addr, ty = gen_addr ctx e in decay_or_load ctx addr ty))
  | Arrow (base, field) ->
      let pointee = arrow_pointee ctx (infer_ty ctx base) e.at in
      let (lname, fty, off) = field_layout_ex ctx pointee field e.at in
      (match bf_layout_parse lname with
       | Some (w, bp, _) ->
           let bval, _ = gen_expr ctx base in
           let unit_addr =
             bind bval (fun av -> if off = 0 then av else add_int av (cint_i off))
           in
           (bf_read ctx unit_addr fty w bp, fty)
       | None ->
           let addr, ty = gen_addr ctx e in decay_or_load ctx addr ty)
  | Index _ ->
      let addr, ty = gen_addr ctx e in decay_or_load ctx addr ty
  | CompoundLit (id, ty, items) ->
      let addr, ty_r = !compound_addr_impl ctx id ty items e.at in
      decay_or_load ctx addr ty_r
  | Unary ("&", inner) ->
      let addr, ty = gen_addr ctx inner in
      (* R1-B4: [&f] keeps the single [Ptr (Fn ..)] level. *)
      let rty =
        match resolved_ty ctx ty with
        | (Ptr (Fn _)) as t -> t
        | Array (el, _) -> Ptr el
        | t -> Ptr t
      in
      (addr, rty)
  | Unary ("*", _) ->
      let addr, ty = gen_addr ctx e in decay_or_load ctx addr ty
  | Unary (op, a) ->
      (match (if List.mem op [ "-"; "~"; "!"; "+" ]
              then try_const_fold_int ctx e else None) with
       | Some r -> r
       | None ->
      let av, at = gen_expr ctx a in
      (match resolved_ty ctx at with
       | FloatTy bits when op = "-" || op = "+" || op = "!" ->
           let ct = FloatTy bits in
           (match op with
            | "-" -> (f_sign_flip bits av, ct)
            | "+" -> (convert ctx av at ct, ct)
            | _ ->
                (ite (float_falsey bits av) cone czero, i32_ty))
       | _ ->
      (match op with
       | "!" -> (bind av (fun v -> ite (is_zero_bool v) cone czero), i32_ty)
       | "+" ->
           (* R1-B3 sweep: unary [+] promotes (does not force i32). *)
           let ct = promote ctx.pctx at in
           (match resolved_ty ctx ct with
            | Ptr _ -> (av, ct)
            | _ -> (convert ctx av at ct, ct))
       | "-" ->
           let ct = promote ctx.pctx at in
           (bind av (fun v ->
              match ct with
              | Int { bits = 64; signed = false; _ } ->
                  to_u64_math (sub_int czero (convert ctx v at i64_ty))
              | Int { bits = 64; _ } -> wrap64 (sub_int czero v)
              | Int { bits = 32; signed = false; _ } -> to_u32 (capp U.I32Sub [ czero; wrap32 v ])
              | _ -> capp U.I32Sub [ czero; wrap32 v ]),
            ct)
       | "~" ->
           let ct = promote ctx.pctx at in
           (bind av (fun v ->
              match ct with
              | Int { bits = 64; signed = false; _ } ->
                  to_u64_math (sub_int (sub_int czero (convert ctx v at u64_ty)) cone)
              | Int { bits = 64; _ } -> wrap64 (sub_int (sub_int czero v) cone)
              | Int { bits = 32; signed = false; _ } -> to_u32 (capp U.I32Xor [ wrap32 v; cone_neg1 ])
              | _ -> capp U.I32Xor [ wrap32 v; cone_neg1 ]),
            ct)
       | _ -> fail e.at ("unsupported unary operator " ^ op))))
  | IncDec (target, delta, is_post) -> incdec_gen ctx target delta is_post e.at
  | Binary (op, a, b) ->
      if foldable_binary_op op then
        (match try_const_fold_int ctx e with
         | Some r -> r
         | None -> binop_gen ctx op a b e.at)
      else binop_gen ctx op a b e.at
  | Assign (op, lhs, rhs) -> assign_gen ctx op lhs rhs e.at
  | Ternary (c, a, b) ->
      (match (if has_float_syntax c || not (fold_names_ok ctx c) then None
              else (try Some (const_eval ctx.pctx c) with V2Error _ -> None)) with
       | Some z ->
           let chosen = if Z.equal z Z.zero then b else a in
           let at = infer_ty ctx a and bt = infer_ty ctx b in
           let common =
             match resolved_ty ctx at, resolved_ty ctx bt with
             | (Ptr _) as t, _ -> t
             | _, ((Ptr _) as t) -> t
             | FloatTy _, _ | _, FloatTy _ -> float_common_ty ctx.pctx at bt
             | _ -> common_int_ty ctx.pctx at bt
           in
           let vv, vt = gen_expr ctx chosen in
           (convert ctx vv vt common, common)
       | None ->
      let cv, ct = gen_expr ctx c in
      let av, at = gen_expr ctx a in
      let bv, bt = gen_expr ctx b in
      let common =
        match resolved_ty ctx at, resolved_ty ctx bt with
        | (Ptr _) as t, _ -> t
        | _, ((Ptr _) as t) -> t
        | FloatTy _, _ | _, FloatTy _ -> float_common_ty ctx.pctx at bt
        | _ -> common_int_ty ctx.pctx at bt
      in
      let av' = convert ctx av at common and bv' = convert ctx bv bt common in
      (bind cv (fun v -> ite (cond_falsey_term ctx v ct) bv' av'), common))
  | Cast (t, inner) ->
      let t = resolved_ty ctx t in
      (match inner.node with
       | InitList items ->
           let addr, ty_r =
             !compound_addr_impl ctx (legacy_compound_id e.at) t items e.at
           in
           decay_or_load ctx addr ty_r
       | _ ->
      (match t with
       | Struct _ | Union _ ->
           let addr, _ = (try gen_addr ctx inner with V2Error _ -> fail e.at "aggregate cast requires an lvalue") in
           (addr, t)
       | Array _ -> fail e.at "cast to array type"
       | _ ->
           let v, from = gen_expr ctx inner in
           (convert ctx v from t, t)))
  | SizeofTy t -> (cint_i (ty_size ctx.pctx t), u32_ty)
  | SizeofExpr a -> (cint_i (ty_size ctx.pctx (infer_ty ctx a)), u32_ty)
  | Call (callee, args) -> !call_gen_impl ctx callee args e.at
  | Comma (a, b) ->
      let av, _ = gen_expr ctx a in let bv, bt = gen_expr ctx b in (seq av bv, bt)
  | InitList _ -> fail e.at "initializer list in expression position"

and cone_neg1 = cint_i (-1)

and incdec_gen ctx target delta is_post at =
  let bf_target =
    match target.node with
    | Member (base, field) ->
        let bty = infer_ty ctx base in
        let (lname, fty, off) = field_layout_ex ctx bty field at in
        (match bf_layout_parse lname with
         | Some (w, bp, _) ->
             Some (fty, w, bp, off, fst (gen_addr ctx base))
         | None -> None)
    | Arrow (base, field) ->
        let pointee = arrow_pointee ctx (infer_ty ctx base) at in
        let (lname, fty, off) = field_layout_ex ctx pointee field at in
        (match bf_layout_parse lname with
         | Some (w, bp, _) -> Some (fty, w, bp, off, fst (gen_expr ctx base))
         | None -> None)
    | _ -> None
  in
  (match bf_target with
   | Some (fty, w, bp, off, base_addr) ->
       let signed = bf_signed_of_ty ctx fty in
       let unit_addr =
         bind base_addr (fun av -> if off = 0 then av else add_int av (cint_i off))
       in
       let body =
         bind unit_addr (fun ua ->
           bind (bf_read ctx ua fty w bp) (fun ov ->
             bind (add_int ov (cint_i delta)) (fun nm ->
               bind (convert ctx nm i64_ty fty) (fun cv ->
                 bind (bf_value_field_math w signed cv) (fun fv ->
                   bind (bf_unit_load ctx ua fty) (fun u ->
                     bind (bf_insert_math w bp u cv) (fun nv ->
                       seq (bf_unit_store ctx ua fty nv)
                         (if is_post then ov else fv))))))))
       in
       (body, fty)
   | None ->
  let addr, ty = gen_addr ctx target in
  let ty_r = resolved_ty ctx ty in
  let body =
    bind addr (fun av ->
      let old = load_term ctx av ty_r in
      bind old (fun ov ->
        let delta_term =
          match ty_r with
          | Ptr el -> cint_i (delta * ty_size ctx.pctx el)
          | _ -> cint_i delta
        in
        let new_raw =
          match ty_r with
          | Ptr _ -> add_int ov delta_term
          | FloatTy 64 ->
              capp (if delta >= 0 then U.F64Add else U.F64Sub)
                [ ov; cint f64_one_bits ]
          | FloatTy _ ->
              (* G6: [ov] is a [MemLoadU32] here and the constant is
                 u32 math; mask anyway at the builtin boundary. *)
              capp (if delta >= 0 then U.F32Add else U.F32Sub)
                [ to_u32 ov; cint f32_one_bits ]
          | _ -> add_int (convert ctx ov ty_r i64_ty) delta_term
        in
        let new_val =
          match ty_r with
          | FloatTy _ -> new_raw
          | _ -> convert ctx new_raw i64_ty ty_r
        in
        bind new_val (fun nv ->
          seq (store_term ctx av ty_r nv) (if is_post then ov else nv))))
  in
  (body, ty_r))

(* Bitfield-target analysis shared by assign/incdec (above) is inline;
   assign_gen intercepts bitfield lvalues before gen_addr so the RMW
   never clobbers adjacent fields. *)

(* Binary operation on already-generated operand values. *)
and binop_values ctx op (av, aty) (bv, bty) at =
  let aty_r = resolved_ty ctx aty and bty_r = resolved_ty ctx bty in
  let fail_op msg = fail at msg in
  (* floating-point arithmetic/comparisons on raw-bits integers *)
  let float_result =
    match aty_r, bty_r with
    | FloatTy _, _ | _, FloatTy _ ->
        let ct = float_common_ty ctx.pctx aty_r bty_r in
        let bits =
          match ct with FloatTy b -> b | _ -> fail_op "bad float type"
        in
        let av' = convert ctx av aty_r ct and bv' = convert ctx bv bty_r ct in
        let is_cmp = List.mem op [ "=="; "!="; "<"; "<="; ">"; ">=" ] in
        let body =
          (* G6: normalize both operands to u32 math once, here, so
             every direct [F32*] capp below (arith and [lt_b]) sees a
             canonical operand regardless of the producing path. *)
          bind av' (fun va0 ->
            bind bv' (fun vb0 ->
              let va = if bits = 32 then to_u32 va0 else va0 in
              let vb = if bits = 32 then to_u32 vb0 else vb0 in
              let add_b, sub_b, mul_b, div_b, lt_b =
                if bits = 64 then (U.F64Add, U.F64Sub, U.F64Mul, U.F64Div, U.F64Lt)
                else (U.F32Add, U.F32Sub, U.F32Mul, U.F32Div, U.F32Lt)
              in
              let lt_xy = capp lt_b [ va; vb ] and lt_yx = capp lt_b [ vb; va ] in
              let any_nan =
                bind (f_is_nan bits va) (fun na ->
                  bind (f_is_nan bits vb) (fun nb ->
                    ite (is_zero_bool na) nb cone))
              in
              let arith_raw =
                match op with
                | "+" -> Some (capp add_b [ va; vb ])
                | "-" -> Some (capp sub_b [ va; vb ])
                | "*" -> Some (capp mul_b [ va; vb ])
                | "/" -> Some (capp div_b [ va; vb ])
                | _ -> None
              in
              (match arith_raw with
               | Some raw ->
                   (* IEEE invalid-operation correction: some engines map
                      0/0, inf/inf, 0*inf, inf-inf to infinity instead of
                      NaN; enforce NaN with pure integer classification. *)
                   let invalid =
                     let za = bt_int (float_falsey bits va)
                     and zb = bt_int (float_falsey bits vb) in
                     let ia = f_is_inf bits va and ib = f_is_inf bits vb in
                     let sa = f_sign_bit bits va and sb = f_sign_bit bits vb in
                     match op with
                     | "+" ->
                         bt_and ia
                           (bt_and ib
                              (bt_or
                                 (bt_and (bt_ne_zero sa) (bt_eqz sb))
                                 (bt_and (bt_eqz sa) (bt_ne_zero sb))))
                     | "-" ->
                         bt_and ia
                           (bt_and ib
                              (bt_or
                                 (bt_and (bt_ne_zero sa) (bt_ne_zero sb))
                                 (bt_and (bt_eqz sa) (bt_eqz sb))))
                     | "*" ->
                         bt_or (bt_and za ib) (bt_and zb ia)
                     | "/" ->
                         bt_or (bt_and za zb) (bt_and ia ib)
                     | _ -> czero
                   in
                   bind invalid (fun iv ->
                     ite (is_zero_bool iv) raw (canonical_nan_term bits))
               | None ->
              (match op with
               | "<" -> ite lt_xy cone czero
               | "<=" ->
                   bind any_nan (fun an ->
                     ite (is_zero_bool an) (ite lt_yx czero cone) czero)
               | ">" -> ite lt_yx cone czero
               | ">=" ->
                   bind any_nan (fun an ->
                     ite (is_zero_bool an) (ite lt_xy czero cone) czero)
               | "==" ->
                   bind any_nan (fun an ->
                     ite (is_zero_bool an)
                       (ite lt_xy czero (ite lt_yx czero cone)) czero)
               | "!=" ->
                   bind any_nan (fun an ->
                     ite (is_zero_bool an)
                       (ite lt_xy cone (ite lt_yx cone czero)) cone)
               | _ -> fail_op ("unsupported floating-point operator " ^ op)))))
        in
        Some (body, if is_cmp then i32_ty else ct)
    | _ -> None
  in
  (* pointer arithmetic / comparisons *)
  let ptr_result =
    match aty_r, bty_r, op with
    | Ptr el, Ptr _, "-" ->
        let esz = ty_size ctx.pctx el in
        Some (bind av (fun va ->
          bind bv (fun vb ->
            capp U.DivideInteger [ sub_int va vb; cint_i esz ])), i64_ty)
    | Ptr el, _, ("+" | "-") ->
        let esz = ty_size ctx.pctx el in
        Some (bind av (fun va ->
          bind bv (fun vb ->
            (* GAP-08: a [uint64_t] index can arrive as u64 math
               >= 2^63; canonicalize it mathematically before scaling.
               Other index types are canonical and unchanged. *)
            let scaled =
              match bty_r with
              | Int { bits = 64; signed = false; _ } ->
                  mul_int (to_u32_math vb) (cint_i esz)
              | _ -> if esz = 1 then vb else mul_int vb (cint_i esz)
            in
            to_u32 ((if op = "+" then add_int else sub_int) va scaled))), aty_r)
    | _, Ptr el, "+" ->
        let esz = ty_size ctx.pctx el in
        Some (bind bv (fun vb ->
          bind av (fun va ->
            let scaled =
              match aty_r with
              | Int { bits = 64; signed = false; _ } ->
                  mul_int (to_u32_math va) (cint_i esz)
              | _ -> if esz = 1 then va else mul_int va (cint_i esz)
            in
            to_u32 (add_int vb scaled))), bty_r)
    | Ptr _, _, ("<" | "<=" | ">" | ">=" | "==" | "!=") ->
        let bv32 =
          match bty_r with
          | Int { bits = 64; signed = false; _ } -> to_u32_math bv
          | _ -> to_u32 bv
        in
        Some (compare_values ctx op (to_u32 av, u32_ty) (bv32, u32_ty) at, i32_ty)
    | _, Ptr _, ("<" | "<=" | ">" | ">=" | "==" | "!=") ->
        let av32 =
          match aty_r with
          | Int { bits = 64; signed = false; _ } -> to_u32_math av
          | _ -> to_u32 av
        in
        Some (compare_values ctx op (av32, u32_ty) (to_u32 bv, u32_ty) at, i32_ty)
    | Ptr _, _, _ -> fail_op ("unsupported pointer operator " ^ op)
    | _, Ptr _, _ -> fail_op ("unsupported pointer operator " ^ op)
    | _ -> None
  in
  match float_result with
  | Some r -> r
  | None ->
  match ptr_result with
  | Some r -> r
  | None ->
      let ct = common_int_ty ctx.pctx aty_r bty_r in
      (match ct with
       | Int { bits = 64; signed = false; _ } ->
           binop64 ctx op (av, aty) (bv, bty) false at
       | Int { bits = 64; _ } -> binop64 ctx op (av, aty) (bv, bty) true at
       | Int { bits = 32; signed = false; _ } ->
           binop32u ctx op (av, aty) (bv, bty) at
       | _ -> binop32s ctx op (av, aty) (bv, bty) at)

and compare_values _ctx op (av, _aty) (bv, _bty) at =
  let bool_term b = ite b cone czero in
  match op with
  | "==" -> bool_term (capp U.EqualsInteger [ av; bv ])
  | "!=" -> ite (capp U.EqualsInteger [ av; bv ]) czero cone
  | "<" -> bool_term (lt_int av bv)
  | "<=" -> bool_term (capp U.LessThanEqualsInteger [ av; bv ])
  | ">" -> bool_term (lt_int bv av)
  | ">=" -> bool_term (capp U.LessThanEqualsInteger [ bv; av ])
  | _ -> fail at ("unsupported comparison " ^ op)

and binop32s ctx op (av, _aty) (bv, _bty) at =
  (* Every I32* builtin truncates its operands mod 2^32 (uplcrane
     casts `as i32` before operating), so the wrap32 input
     canonicalisation is redundant for the ALU result regardless of
     whether the producer emitted a canonical value. Comparisons go
     through EqualsInteger/LessThanInteger on the mathematical
     integer, so they MUST keep wrap32: some producers typed i32
     (hex literals >= 2^31, unary -, ~, ...) can emit un-canonical
     values whose signed-i32 wrap is observable there.
     GAP-08: operands reaching this dispatch are canonical <=32-bit
     values (loads, literals, and [convert] results; a [uint64_t]
     source narrows through the mathematical arms in [convert], and
     a u64 common type dispatches to [binop64] instead), so every
     operand already fits i64 range and no out-of-range BigInt can
     reach an I32* builtin here. *)
  let is_cmp = List.mem op [ "=="; "!="; "<"; "<="; ">"; ">=" ] in
  let body =
    bind av (fun va ->
      bind bv (fun vb ->
        let a = if is_cmp then wrap32 va else va
        and b = if is_cmp then wrap32 vb else vb in
        if is_cmp then
          compare_values ctx op (a, i32_ty) (b, i32_ty) at
        else
          (match op with
           | "+" -> capp U.I32Add [ a; b ]
           | "-" -> capp U.I32Sub [ a; b ]
           | "*" -> capp U.I32Mul [ a; b ]
           | "/" -> capp U.I32DivS [ a; b ]
           | "%" -> capp U.I32RemS [ a; b ]
           | "&" -> capp U.I32And [ a; b ]
           | "|" -> capp U.I32Or [ a; b ]
           | "^" -> capp U.I32Xor [ a; b ]
           | "<<" -> capp U.I32Shl [ a; b ]
           | ">>" -> capp U.I32Sar [ a; b ]
           | _ -> fail at ("unsupported operator " ^ op))))
  in
  (body, i32_ty)

and binop32u ctx op (av, _aty) (bv, _bty) at =
  (* As in binop32s: I32* builtins truncate operands mod 2^32
     (and DivU/RemU/ShrU reinterpret as u32), so to_u32 on the inputs
     is redundant for ALU ops; comparisons must keep to_u32.
     GAP-08: as in [binop32s], operands here are canonical <=32-bit
     values fitting i64 range by construction. *)
  let is_cmp = List.mem op [ "=="; "!="; "<"; "<="; ">"; ">=" ] in
  let body =
    bind av (fun va ->
      bind bv (fun vb ->
        let a = if is_cmp then to_u32 va else va
        and b = if is_cmp then to_u32 vb else vb in
        if is_cmp then
          compare_values ctx op (a, u32_ty) (b, u32_ty) at
        else begin
          let r =
            match op with
            | "+" -> capp U.I32Add [ a; b ]
            | "-" -> capp U.I32Sub [ a; b ]
            | "*" -> capp U.I32Mul [ a; b ]
            | "/" -> capp U.I32DivU [ a; b ]
            | "%" -> capp U.I32RemU [ a; b ]
            | "&" -> capp U.I32And [ a; b ]
            | "|" -> capp U.I32Or [ a; b ]
            | "^" -> capp U.I32Xor [ a; b ]
            | "<<" -> capp U.I32Shl [ a; b ]
            | ">>" -> capp U.I32ShrU [ a; b ]
            | _ -> fail at ("unsupported operator " ^ op)
          in
          to_u32 r
        end))
  in
  (body, u32_ty)

and binop64 ctx op (av, aty) (bv, bty) signed at =
  let canon_a =
    if signed then convert ctx av aty i64_ty else to_u64_math (convert ctx av aty i64_ty)
  in
  let canon_b =
    if signed then convert ctx bv bty i64_ty else to_u64_math (convert ctx bv bty i64_ty)
  in
  let rt = if signed then i64_ty else u64_ty in
  let body =
    bind canon_a (fun va ->
      bind canon_b (fun vb ->
        if List.mem op [ "=="; "!="; "<"; "<="; ">"; ">=" ] then
          compare_values ctx op (va, rt) (vb, rt) at
        else begin
          let finish t =
            if signed then wrap64 t else capp U.ModInteger [ t; cint z2_64 ]
          in
          match op with
          | "+" -> finish (add_int va vb)
          | "-" -> finish (sub_int va vb)
          | "*" -> finish (mul_int va vb)
          | "/" -> if signed then trunc_div64 va vb else capp U.DivideInteger [ va; vb ]
          | "%" -> if signed then trunc_rem64 va vb else capp U.ModInteger [ va; vb ]
          | "<<" ->
              let amt = capp U.ModInteger [ vb; cint_i 64 ] in
              finish (mul_int va (pow2_term ctx amt))
          | ">>" ->
              let amt = capp U.ModInteger [ vb; cint_i 64 ] in
              capp U.DivideInteger [ va; pow2_term ctx amt ]
          | "&" | "|" | "^" -> bitwise64 ctx op va vb signed
          | _ -> fail at ("unsupported operator " ^ op)
        end))
  in
  (body, rt)

and trunc_div64 a b =
  bind a (fun va ->
    bind b (fun vb ->
      bind (capp U.DivideInteger [ va; vb ]) (fun q ->
        bind (capp U.RemainderInteger [ va; vb ]) (fun r ->
          (* floor->trunc adjustment when signs differ and r <> 0;
             LessThanInteger yields Bool, so nest ite instead of
             EqualsInteger over Bools. *)
          let adjust =
            ite (is_zero_bool r) q
              (ite (lt_int va czero)
                 (ite (lt_int czero vb) (add_int q cone) q)
                 (ite (lt_int vb czero) (add_int q cone) q))
          in adjust))))

and trunc_rem64 a b =
  bind a (fun va ->
    bind b (fun vb ->
      bind (trunc_div64 va vb) (fun q -> sub_int va (mul_int q vb))))

and bitwise64 _ctx op va vb signed =
  let two32 = cint (Z.of_string "4294967296") in
  let hi_of v = capp U.DivideInteger [ v; two32 ] in
  let lo_of v = capp U.ModInteger [ v; two32 ] in
  (* va/vb are u64 maths when unsigned, i64 patterns when signed: normalize
     both to u64 maths for the halves computation. *)
  let ua = if signed then to_u64_math va else va in
  let ub = if signed then to_u64_math vb else vb in
  bind ua (fun a ->
    bind ub (fun b ->
      let combine h1 l1 h2 l2 =
        let opb =
          match op with
          | "&" -> U.I32And | "|" -> U.I32Or | _ -> U.I32Xor
        in
        let rh = to_u32 (capp opb [ h1; h2 ]) in
        let rl = to_u32 (capp opb [ l1; l2 ]) in
        add_int (mul_int rh two32) rl
      in
      let ru = combine (hi_of a) (lo_of a) (hi_of b) (lo_of b) in
      if signed then wrap64 ru else ru))

and binop_gen (ctx : gctx) op (a : expr) (b : expr) at =
  (* fixedMul16 fold: (int32)(((int64)a * (int64)b) >> 16) *)
  let fixed_fold =
    let is64 t =
      match resolved_ty ctx t with Int { bits = 64; _ } -> true | _ -> false
    in
    match op, a.node, b.node with
    | ">>",
      Binary ("*", { node = Cast (t1, x); _ }, { node = Cast (t2, y); _ }),
      IntLit (z, _, _)
      when Z.equal z (Z.of_int 16) && is64 t1 && is64 t2 ->
        let xv, xty = gen_expr ctx x in
        let yv, yty = gen_expr ctx y in
        (* GAP-08: only a [uint64_t] inner operand can arrive outside
           i64 range; canonical operands keep the baseline raw pass
           (FixedMul16 truncates to i32 in uplcrane). *)
        let wrap_fold t ty =
          if is_u64_ty ctx.pctx ty then wrap32_math t else t
        in
        Some (bind xv (fun vx -> bind yv (fun vy -> capp U.FixedMul16 [ wrap_fold vx xty; wrap_fold vy yty ])), i32_ty)
    | _ -> None
  in
  match fixed_fold with
  | Some r -> r
  | None ->
      if op = "&&" then begin
        let av, aty = gen_expr ctx a in
        bind av (fun va ->
          ite (cond_falsey_term ctx va aty) czero
            (let bv, bty = gen_expr ctx b in
             bind bv (fun vb -> ite (cond_falsey_term ctx vb bty) czero cone)))
        |> fun t -> (t, i32_ty)
      end else if op = "||" then begin
        let av, aty = gen_expr ctx a in
        bind av (fun va ->
          ite (cond_falsey_term ctx va aty)
            (let bv, bty = gen_expr ctx b in
             bind bv (fun vb -> ite (cond_falsey_term ctx vb bty) czero cone))
            cone)
        |> fun t -> (t, i32_ty)
      end else begin
        let av, aty = gen_expr ctx a in
        let bv, bty = gen_expr ctx b in
        binop_values ctx op (av, aty) (bv, bty) at
      end

and assign_gen ctx op lhs rhs at =
  let bf_target =
    match lhs.node with
    | Member (base, field) ->
        let bty = infer_ty ctx base in
        let (lname, fty, off) = field_layout_ex ctx bty field at in
        (match bf_layout_parse lname with
         | Some (w, bp, _) -> Some (fty, w, bp, off, fst (gen_addr ctx base))
         | None -> None)
    | Arrow (base, field) ->
        let pointee = arrow_pointee ctx (infer_ty ctx base) at in
        let (lname, fty, off) = field_layout_ex ctx pointee field at in
        (match bf_layout_parse lname with
         | Some (w, bp, _) -> Some (fty, w, bp, off, fst (gen_expr ctx base))
         | None -> None)
    | _ -> None
  in
  (match bf_target with
   | Some (fty, w, bp, off, base_addr) ->
       let unit_addr =
         bind base_addr (fun av -> if off = 0 then av else add_int av (cint_i off))
       in
       let body =
         bind unit_addr (fun ua ->
           match op with
           | "=" ->
               let rv, rt = gen_expr ctx rhs in
               bf_rmw_store ctx ua fty w bp rv rt
           | _ ->
               let base_op = String.sub op 0 (String.length op - 1) in
               bind (bf_read ctx ua fty w bp) (fun ov ->
                 let rv, rt = gen_expr ctx rhs in
                 let res, rt2 = binop_values ctx base_op (ov, fty) (rv, rt) at in
                 bf_rmw_store ctx ua fty w bp res rt2))
       in
       (body, fty)
   | None ->
       let addr, lty = gen_addr ctx lhs in
       let lty_r = resolved_ty ctx lty in
       (match lty_r with
        | Struct _ | Union _ ->
            if op <> "=" then fail at "compound assignment to an aggregate"
        | _ -> ());
       let body =
         bind addr (fun av ->
           match op with
           | "=" ->
               (match lty_r with
                | Struct _ | Union _ ->
                    let rv, _rt = gen_expr ctx rhs in
                    bind rv (fun rvv ->
                      seq (capp U.MemCopy [ av; rvv; cint_i (ty_size ctx.pctx lty_r) ]) rvv)
                | _ ->
                    let rv, rt = gen_expr ctx rhs in
                    bind rv (fun rvv ->
                      let converted = convert ctx rvv rt lty_r in
                      bind converted (fun cv -> seq (store_term ctx av lty_r cv) cv)))
           | _ ->
               let base_op = String.sub op 0 (String.length op - 1) in
               let old = load_term ctx av lty_r in
               bind old (fun ov ->
                 let rv, rt = gen_expr ctx rhs in
                 let res, rt2 = binop_values ctx base_op (ov, lty_r) (rv, rt) at in
                 bind res (fun rvv ->
                   let converted = convert ctx rvv rt2 lty_r in
                   bind converted (fun cv -> seq (store_term ctx av lty_r cv) cv))))
       in
       (body, lty_r))

(* ---------- function table dispatch ---------- *)

(* 4-ary function table: one arity-4 Case projection per level
   (depth log4 #funcs) instead of a binary tree of pair projections
   (depth log2 #funcs, one pair_case helper call per level on every
   direct call).  Ranges must be powers of 4 (see [table_span]); the
   table is padded with dummy closures to a perfect 4-ary tree. *)
(* Default 4 (the documented design above): an 8-ary table node is a
   Constr 0 with 8 lambda fields, indistinguishable in shape from the
   8-slot doom-host entry Constr 0, which confused entry-shape
   inspection.  The env override remains for A/B measurements. *)
let table_arity =
  match Sys.getenv_opt "UPLCC_V2_TABLE_ARITY" with
  | Some s -> (
      try
        let n = int_of_string s in
        if n >= 2 && n <= 16 && n land (n - 1) = 0 then n else 4
      with _ -> 4)
  | None -> 4

let table_span n =
  let rec go p = if p >= n then p else go (p * table_arity) in
  go 1

let table_pick4 t k =
  let names = List.init table_arity (fun _ -> fresh "tpa") in
  let pick = var (List.nth names k) in
  let branch =
    List.fold_right (fun nm acc -> U.Lambda (nm, acc)) names pick
  in
  U.Case (t, [ branch ])

let rec dispatch_const ctx table_term lo hi idx args =
  ignore ctx;
  if hi - lo <= 1 then List.fold_left (fun f a -> U.Apply (f, a)) table_term args
  else begin
    let q = (hi - lo) / table_arity in
    let child = (idx - lo) / q in
    dispatch_const ctx (table_pick4 table_term child)
      (lo + (child * q)) (lo + ((child + 1) * q)) idx args
  end

let dispatch_dyn ctx table_term lo hi idx_var args =
  if hi - lo <= 1 then List.fold_left (fun f a -> U.Apply (f, a)) table_term args
  else begin
    (* Clamp the dynamic index to the real function range first: the
       comparison walk this replaced landed out-of-range indices on
       the nearest real leaf, while the arithmetic walk would
       otherwise overshoot into the padding dummies (UPLC Error). *)
    let nreal = Array.length ctx.pctx.funcs in
    let idxc = fresh "ddidx" in
    let iv =
      ite (lt_int idx_var czero) czero
        (ite (lt_int idx_var (cint_i nreal)) idx_var (cint_i (nreal - 1)))
    in
    let idx_var = var idxc in
    (* One loop term per call site walks the balanced table by index
       range. The previous shape embedded a full ite tree over all
       leaves at every indirect call site: O(#funcs) term size per
       site (the dominant blowup on function-pointer-heavy code). *)
    let recn = fresh "ddrec" and sub = fresh "ddsub" in
    let lov = fresh "ddlo" and hiv = fresh "ddhi" in
    (* 4-ary walk matching [dispatch_const]'s table shape. *)
    let qt =
      capp U.DivideInteger [ sub_int (var hiv) (var lov); cint_i table_arity ]
    in
    let leaf = List.fold_left (fun f a -> U.Apply (f, a)) (var sub) args in
    let call_rec sub' lo' hi' =
      U.Apply (U.Apply (U.Apply (var recn, sub'), lo'), hi')
    in
    let body =
      ite (lt_int (sub_int (var hiv) (var lov)) (cint_i 2)) leaf
        (bind qt (fun qv ->
           bind
             (capp U.DivideInteger
                [ sub_int idx_var (var lov); qv ])
             (fun childv ->
                let sub' =
                  let rec sel k =
                    if k >= table_arity - 1 then table_pick4 (var sub) k
                    else
                      ite (capp U.EqualsInteger [ childv; cint_i k ])
                        (table_pick4 (var sub) k)
                        (sel (k + 1))
                  in
                  sel 0
                in
                let lo' = add_int (var lov) (mul_int childv qv) in
                let hi' = add_int lo' qv in
                call_rec sub' lo' hi')))
    in
    let loop_term =
      U.Apply
        (U.Apply
           (U.Apply
              (U.Apply (z_comb (), U.Lambda (recn, U.Lambda (sub, U.Lambda (lov, U.Lambda (hiv, body))))),
               table_term),
            cint_i lo),
         cint_i hi)
    in
    letv idxc iv loop_term
  end

let extract_result t =
  let r = fresh "ret" and s = fresh "rsp" in
  U.Case (t, [ U.Lambda (r, U.Lambda (s, var r)) ])

let pad_args ctx args =
  let n = ctx.pctx.max_args in
  let rec go acc = if List.length acc >= n then List.rev acc else go (czero :: acc) in
  go (List.rev args)

(* Descent 3.2 varargs packing: variadic arguments occupy ILP32
   4-byte-aligned slots of [max(4, sizeof(T))] bytes in a contiguous
   buffer; its address is passed as the hidden [__va_ptr] parameter
   (the parser appends that marker parameter to every [...] Fn). *)
let is_variadic_params (params : (string * ty) list) =
  match List.rev params with
  | ("__va_ptr", _) :: _ -> true
  | _ -> false

let va_slot_ty ctx vt =
  match resolved_ty ctx vt with
  | Struct _ | Union _ | Array _ -> Ptr (int_ty 8 false)
  (* C default argument promotions for variadic arguments: [float]
     promotes to [double] and sub-[int] integer types promote to
     [int] (all values of narrower unsigned types fit). *)
  | FloatTy 32 -> FloatTy 64
  | Int { bits; is_bool; _ } -> if bits < 32 || is_bool then i32_ty else vt
  | _ -> vt

let va_pack_layout ctx var_bound =
  let off = ref 0 in
  List.map
    (fun (vn, vt, _ae) ->
      let sty = va_slot_ty ctx vt in
      off := align_up !off 4;
      let o = !off in
      let slot = max 4 (ty_size ctx.pctx sty) in
      off := o + slot;
      (o, sty, vn, vt))
    var_bound

let va_pack_total ctx var_bound =
  match va_pack_layout ctx var_bound with
  | [] -> 4
  | slots ->
      let (o, sty, _, _) = List.nth slots (List.length slots - 1) in
      max 4 (o + max 4 (ty_size ctx.pctx sty))

let va_pack_term ctx buf_term var_bound =
  List.fold_left
    (fun acc (o, sty, vn, vt) ->
      (* Store the default-promoted value (see [va_slot_ty]): the
         slot type is the promoted type, so convert the argument
         when promotion changed it.  Aggregate slots store the
         argument address unchanged. *)
      let value =
        match resolved_ty ctx sty, resolved_ty ctx vt with
        | FloatTy 64, FloatTy 32 -> convert ctx (var vn) vt sty
        | Int { bits = 32; _ }, Int { bits; is_bool; _ }
          when bits < 32 || is_bool ->
            convert ctx (var vn) vt sty
        | _ -> var vn
      in
      seq acc (store_term ctx (add_int buf_term (cint_i o)) sty (wrap64 value)))
    cunit
    (va_pack_layout ctx var_bound)

(* GAP-09: convert each named bound argument to its declared
   parameter type before dispatch.  Without this, non-inlined calls
   passed the argument's own representation through: a [float]
   argument to a [double] parameter arrived as raw f32 bits in an
   8-byte slot (a denormal near zero, so libm [sin(f)] returned 0
   and [cos(f)] returned 1), an [int] to [double] likewise, and a
   [double] to [float] stored the low half of the f64 pattern.
   Inlined calls masked the bug because the synthesized parameter
   declarations run the initializer through [convert]. *)
let convert_named_args ctx bound ptys k =
  let rec go bound ptys acc k =
    match bound, ptys with
    | [], _ -> k (List.rev acc)
    | _, [] ->
        k (List.rev_append acc (List.map (fun (vn, _, _) -> var vn) bound))
    | (vn, vt, _) :: rest, pt :: ptys ->
        (match resolved_ty ctx pt with
         | Struct _ | Union _ | Array _ -> go rest ptys (var vn :: acc) k
         | pt_r ->
             if resolve ctx.pctx vt = pt_r
                && (match pt_r with FloatTy 32 -> false | _ -> true)
             then go rest ptys (var vn :: acc) k
             else
               bind (convert ctx (var vn) vt pt_r) (fun cv ->
                 go rest ptys (cv :: acc) k))
  in
  go bound ptys [] k

let rec call_gen ctx callee args at =
  let pctx = ctx.pctx in
  let nfuncs = Array.length pctx.funcs in
  (* Evaluate argument expressions left-to-right, binding each to a var,
     then run [body] with the bound vars. *)
  let rec bind_args arg_exprs acc k =
    match arg_exprs with
    | [] -> k (List.rev acc)
    | e :: rest ->
        let v, t = gen_expr ctx e in
        let vn = fresh "arg" in
        letv vn v (bind_args rest ((vn, t, e) :: acc) k)
  in
  let direct_call idx _params param_tys_opt frame_size_opt =
    bind_args args [] (fun bound ->
      let fn = pctx.funcs.(idx).fi_def in
      let variadic = is_variadic_params fn.fparams in
      let named_count =
        if variadic then List.length fn.fparams - 1 else List.length bound
      in
      let rec split_at k l =
        if k <= 0 then ([], l)
        else match l with
          | [] -> ([], [])
          | x :: tl -> let (a, b) = split_at (k - 1) tl in (x :: a, b)
      in
      let named_bound, var_bound = split_at named_count bound in
      let fb_callee =
        match frame_size_opt with
        | Some sz -> sub_int (var ctx.fb) (cint_i sz)
        | None ->
            let sz = pctx.funcs.(idx).fi_frame_size in sub_int (var ctx.fb) (cint_i sz)
      in
      let dispatch_with va_terms =
        convert_named_args ctx named_bound (List.map snd fn.fparams)
          (fun named_vars ->
        let arg_vars = named_vars @ va_terms in
        bind fb_callee (fun fbc ->
          (* struct-argument byte copies into the callee frame *)
          let copy_term =
            match param_tys_opt with
            | None -> cunit
            | Some ptys ->
                let offsets = pctx.funcs.(idx).fi_param_offsets in
                let pairs =
                  filter_map2
                    (fun (vn, vt, _ae) (off, pty) ->
                      match resolved_ty ctx pty, resolved_ty ctx vt with
                      | (Struct _ | Union _), (Struct _ | Union _) ->
                          Some (capp U.MemCopy
                                  [ add_int fbc (cint_i off); var vn;
                                    cint_i (ty_size ctx.pctx pty) ])
                      | _ -> None)
                    bound (List.combine offsets ptys)
                in
                List.fold_left (fun acc c -> seq acc c) cunit pairs
          in
          let all_args = var ctx.table :: fbc :: pad_args ctx arg_vars in
          let fterm =
            dispatch_const ctx (var ctx.table) 0 (table_span nfuncs) idx all_args
          in
          seq copy_term (extract_result fterm)))
      in
      if variadic then begin
        let total = va_pack_total ctx var_bound in
        bind (malloc_of_bound ctx (cint_i total)) (fun buf ->
          seq (va_pack_term ctx buf var_bound) (dispatch_with [ buf ]))
      end else dispatch_with [])
  in
  match callee.node with
  | Name fname when lookup_env ctx fname = None && Hashtbl.mem pctx.fidx fname ->
      let idx = Hashtbl.find pctx.fidx fname in
      let fn = pctx.funcs.(idx).fi_def in
      let t = direct_call idx fn.fparams (Some (List.map snd fn.fparams)) None in
      ignore at;
      (t, fn.fret)
  | Name fname when lookup_env ctx fname = None ->
      builtin_call_gen ctx fname args at
  | _ ->
      let fv, fty = gen_expr ctx callee in
      let ret_ty, param_tys, param_names =
        match resolved_ty ctx fty with
        | Ptr (Fn (ret, ps)) -> (ret, List.map snd ps, List.map fst ps)
        | Fn (ret, ps) -> (ret, List.map snd ps, List.map fst ps)
        | _ -> (i32_ty, [], [])
      in
      let variadic =
        match List.rev param_names with "__va_ptr" :: _ -> true | _ -> false
      in
      let body =
        bind fv (fun iv ->
          bind_args args [] (fun bound ->
            let named_count =
              if variadic then List.length param_tys - 1 else List.length bound
            in
            let rec split_at k l =
              if k <= 0 then ([], l)
              else match l with
                | [] -> ([], [])
                | x :: tl -> let (a, b) = split_at (k - 1) tl in (x :: a, b)
            in
            let named_bound, var_bound = split_at named_count bound in
            let dispatch_with va_terms =
            convert_named_args ctx named_bound param_tys (fun named_vars ->
            let arg_vars = named_vars @ va_terms in
            let fb_callee = sub_int (var ctx.fb) (cint_i pctx.max_frame) in
            bind fb_callee (fun fbc ->
              (* Twin of direct_call's struct-argument MemCopy: param
                 offsets are a pure function of the parameter type
                 list (build_pctx lays them out sequentially from 0),
                 so the callee's declared Fn type determines them
                 even though the target is only known at runtime. *)
              let offsets =
                let off = ref 0 in
                List.map
                  (fun pty ->
                    let sz, al = size_align pctx pty in
                    off := align_up !off al;
                    let o = !off in
                    off := o + sz;
                    o)
                  param_tys
              in
              let pairs =
                filter_map2
                  (fun (vn, vt, _ae) (off, pty) ->
                    match resolved_ty ctx pty, resolved_ty ctx vt with
                    | (Struct _ | Union _), (Struct _ | Union _) ->
                        Some (capp U.MemCopy
                                [ add_int fbc (cint_i off); var vn;
                                  cint_i (ty_size pctx pty) ])
                    | _ -> None)
                  bound (List.combine offsets param_tys)
              in
              let copy_term = List.fold_left (fun acc c -> seq acc c) cunit pairs in
              let all_args = var ctx.table :: fbc :: pad_args ctx arg_vars in
              let fterm = dispatch_dyn ctx (var ctx.table) 0 (table_span nfuncs) iv all_args in
              seq copy_term (extract_result fterm)))
            in
            if variadic then begin
              let total = va_pack_total ctx var_bound in
              bind (malloc_of_bound ctx (cint_i total)) (fun buf ->
                seq (va_pack_term ctx buf var_bound) (dispatch_with [ buf ]))
            end else dispatch_with []))
      in
      (body, ret_ty)

and align8_term t =
  bind t (fun v ->
    bind (add_int v (cint_i 7)) (fun s -> sub_int s (capp U.ModInteger [ s; cint_i 8 ])))

and malloc_of_bound _ctx nv =
  bind nv (fun n ->
    bind (capp U.MemLoadI32 [ cint_i heap_ptr_addr ]) (fun old ->
      bind (align8_term n) (fun an ->
        bind (add_int old an) (fun nxt ->
          seq (capp U.MemStore32 [ cint_i heap_ptr_addr; wrap64 nxt ]) old))))

and zloop2_body recn a b body = U.Lambda (recn, U.Lambda (a, U.Lambda (b, body)))

and popcount32_gen _ctx vterm =
  bind (wrap32 vterm) (fun vv ->
    let recn = fresh "pcrec" and acc = fresh "pcacc" and i = fresh "pci" in
    let bit = capp U.I32And [ capp U.I32ShrU [ vv; var i ]; cone ] in
    let body =
      ite (capp U.EqualsInteger [ var i; cint_i 32 ]) (var acc)
        (U.Apply
           (U.Apply (var recn, add_int (var acc) bit), add_int (var i) cone))
    in
    U.Apply (U.Apply (z_comb (), zloop2_body recn acc i body), czero) |> fun t ->
    U.Apply (t, czero))

and clz32_gen _ctx vterm =
  bind (wrap32 vterm) (fun vv ->
    let recn = fresh "clrec" and i = fresh "cli" in
    let bit = capp U.I32And [ capp U.I32ShrU [ vv; var i ]; cone ] in
    let body =
      ite (lt_int (var i) czero) (cint_i 32)
        (ite (is_zero_bool bit)
           (U.Apply (var recn, sub_int (var i) cone))
           (sub_int (cint_i 31) (var i)))
    in
    U.Apply (z_comb (), U.Lambda (recn, U.Lambda (i, body))) |> fun t ->
    U.Apply (t, cint_i 31))

and ctz32_gen _ctx vterm =
  bind (wrap32 vterm) (fun vv ->
    let recn = fresh "ctrec" and i = fresh "cti" in
    let bit = capp U.I32And [ capp U.I32ShrU [ vv; var i ]; cone ] in
    let body =
      ite (capp U.EqualsInteger [ var i; cint_i 32 ]) (cint_i 32)
        (ite (is_zero_bool bit)
           (U.Apply (var recn, add_int (var i) cone)) (var i))
    in
    U.Apply (z_comb (), U.Lambda (recn, U.Lambda (i, body))) |> fun t ->
    U.Apply (t, czero))

and builtin_call_gen ctx fname args at =
  (* [__v2_memcpy] etc. are the optimizer's builtin-internal spellings. *)
  let fname =
    if String.starts_with ~prefix:"__v2_" fname
    then String.sub fname 5 (String.length fname - 5)
    else fname
  in
  let need n =
    if List.length args < n then fail at ("too few arguments to " ^ fname)
  in
  let gen_arg i () =
    need (i + 1);
    gen_expr ctx (List.nth args i)
  in
  match fname with
  | "__builtin_fixed_mul16" ->
      need 2;
      let av, _ = gen_arg 0 () in
      let bv, _ = gen_arg 1 () in
      (bind av (fun va -> bind bv (fun vb -> capp U.FixedMul16 [ wrap32_math va; wrap32_math vb ])), i32_ty)
  | "__builtin_fixed_div16" ->
      need 2;
      let av, _ = gen_arg 0 () in
      let bv, _ = gen_arg 1 () in
      (bind av (fun va -> bind bv (fun vb -> capp U.FixedDiv16 [ wrap32_math va; wrap32_math vb ])), i32_ty)
  | "__builtin_expect" ->
      need 1; gen_arg 0 ()
  | "__builtin_popcount" | "__builtin_popcountl" | "__builtin_popcountu" ->
      need 1;
      let av, aty = gen_arg 0 () in
      (popcount32_gen ctx (if is_u64_ty ctx.pctx aty then wrap32_math av else av), i32_ty)
  | "__builtin_popcountll" | "__builtin_popcountull" ->
      need 1;
      let av, aty = gen_arg 0 () in
      let um = to_u64_math (convert ctx av aty i64_ty) in
      (bind um (fun u ->
         bind (capp U.DivideInteger [ u; cint (Z.of_string "4294967296") ]) (fun hi ->
           bind (capp U.ModInteger [ u; cint (Z.of_string "4294967296") ]) (fun lo ->
             add_int (popcount32_gen ctx hi) (popcount32_gen ctx lo)))),
       i32_ty)
  | "__builtin_clz" | "__builtin_clzl" | "__builtin_clzu" ->
      need 1;
      let av, aty = gen_arg 0 () in
      (clz32_gen ctx (if is_u64_ty ctx.pctx aty then wrap32_math av else av), i32_ty)
  | "__builtin_ctz" | "__builtin_ctzl" | "__builtin_ctzu" ->
      need 1;
      let av, aty = gen_arg 0 () in
      (ctz32_gen ctx (if is_u64_ty ctx.pctx aty then wrap32_math av else av), i32_ty)
  | "__builtin_clzll" | "__builtin_clzull" ->
      need 1;
      let av, aty = gen_arg 0 () in
      let um = to_u64_math (convert ctx av aty i64_ty) in
      (bind um (fun u ->
         bind (capp U.DivideInteger [ u; cint (Z.of_string "4294967296") ]) (fun hi ->
           ite (is_zero_bool hi)
             (add_int (cint_i 32) (clz32_gen ctx u))
             (clz32_gen ctx hi))), i32_ty)
  | "__builtin_ctzll" | "__builtin_ctzull" ->
      need 1;
      let av, aty = gen_arg 0 () in
      let um = to_u64_math (convert ctx av aty i64_ty) in
      (bind um (fun u ->
         bind (capp U.ModInteger [ u; cint (Z.of_string "4294967296") ]) (fun lo ->
           ite (is_zero_bool lo)
             (add_int (cint_i 32) (ctz32_gen ctx (capp U.DivideInteger [ u; cint (Z.of_string "4294967296") ])))
             (ctz32_gen ctx lo))), i32_ty)
  | "memcpy" ->
      need 3;
      let dv, _ = gen_arg 0 () in let sv, _ = gen_arg 1 () in let nv, _ = gen_arg 2 () in
      (bind dv (fun d -> bind sv (fun s -> bind nv (fun n ->
         seq (capp U.MemCopy [ d; s; n ]) d))), Ptr (int_ty 8 false))
  | "memmove" ->
      need 3;
      let dv, _ = gen_arg 0 () in let sv, _ = gen_arg 1 () in let nv, _ = gen_arg 2 () in
      (bind dv (fun d -> bind sv (fun s -> bind nv (fun n ->
         seq (capp U.MemMove [ d; s; n ]) d))), Ptr (int_ty 8 false))
  | "memset" ->
      need 3;
      let dv, _ = gen_arg 0 () in let vv, _ = gen_arg 1 () in let nv, _ = gen_arg 2 () in
      (bind dv (fun d -> bind vv (fun v -> bind nv (fun n ->
         seq (capp U.MemSet [ d; wrap64 v; n ]) d))), Ptr (int_ty 8 false))
  | "memcmp" ->
      need 3;
      let av, _ = gen_arg 0 () in let bv, _ = gen_arg 1 () in let nv, _ = gen_arg 2 () in
      (bind av (fun a -> bind bv (fun b -> bind nv (fun n ->
         capp U.MemCmp [ a; b; n ]))), i32_ty)
  | "strlen" ->
      need 1;
      let pv, _ = gen_arg 0 () in
      (bind pv (fun p ->
         let recn = fresh "slrec" and acc = fresh "slacc" in
         let byte = capp U.MemLoadU8 [ add_int p (var acc) ] in
         let body =
           ite (is_zero_bool byte) (var acc)
             (U.Apply (var recn, add_int (var acc) cone))
         in
         U.Apply (z_comb (), U.Lambda (recn, U.Lambda (acc, body))) |> fun t ->
         U.Apply (t, czero)), u32_ty)
  | "strcmp" | "strncmp" ->
      let bounded = fname = "strncmp" in
      if bounded then need 3 else need 2;
      let av, _ = gen_arg 0 () in let bv, _ = gen_arg 1 () in
      let nv = if bounded then fst (gen_arg 2 ()) else cint_i 0 in
      (bind av (fun a ->
         bind bv (fun b ->
           (* R1-B5: the bound converts to C [size_t] ([to_u32])
              BEFORE the bound-first check, so [-1] becomes a huge
              bound and the comparison runs (returns negative),
              instead of reading as a negative (never-reached) count. *)
           bind (to_u32 nv) (fun n ->
             let recn = fresh "screc" and i = fresh "sci" in
             let ba = capp U.MemLoadU8 [ add_int a (var i) ] in
             let bb = capp U.MemLoadU8 [ add_int b (var i) ] in
             (* Bound check first: strncmp(..., 0) must return 0
                without loading any byte, and byte i is loaded only
                when i < n (exact per-load count, never past n). *)
             let compare =
               bind ba (fun x ->
                 bind bb (fun y ->
                   let d = sub_int x y in
                   ite (is_zero_bool d)
                     (ite (is_zero_bool x) czero
                        (U.Apply (var recn, add_int (var i) cone)))
                     d))
             in
             let body =
               if bounded then ite (lt_int (var i) n) compare czero
               else compare
             in
             U.Apply (z_comb (), U.Lambda (recn, U.Lambda (i, body))) |> fun t ->
             U.Apply (t, czero)))), i32_ty)
  | "strcpy" ->
      need 2;
      let dv, _ = gen_arg 0 () in let sv, _ = gen_arg 1 () in
      (bind dv (fun d ->
         bind sv (fun s ->
           let recn = fresh "scpyn" and i = fresh "scpyi" in
           let byte = capp U.MemLoadU8 [ add_int s (var i) ] in
           let body =
             bind byte (fun bb ->
               seq (capp U.MemStore8 [ add_int d (var i); bb ])
                 (ite (is_zero_bool bb) d (U.Apply (var recn, add_int (var i) cone))))
           in
           U.Apply (z_comb (), U.Lambda (recn, U.Lambda (i, body))) |> fun t ->
           U.Apply (t, czero))), Ptr (int_ty 8 false))
  | "strncpy" ->
      need 3;
      let dv, _ = gen_arg 0 () in let sv, _ = gen_arg 1 () in let nv, _ = gen_arg 2 () in
      (bind dv (fun d ->
         bind sv (fun s ->
           bind nv (fun n ->
             let recn = fresh "snrec" and i = fresh "sni" and dn = fresh "sndone" in
             let byte = capp U.MemLoadU8 [ add_int s (var i) ] in
             let body =
               ite (lt_int n (add_int (var i) cone)) d
                 (bind byte (fun bb ->
                    let store_byte = ite (is_zero_bool (var dn)) bb czero in
                    bind store_byte (fun sb ->
                      seq (capp U.MemStore8 [ add_int d (var i); sb ])
                        (U.Apply
                           (U.Apply
                              (var recn, add_int (var i) cone),
                            ite (is_zero_bool (var dn))
                              (ite (is_zero_bool bb) cone czero) cone)))))
             in
             (U.Apply
                (U.Apply (z_comb (), zloop2_body recn i dn body), czero)) |> fun t ->
             U.Apply (t, czero)))), Ptr (int_ty 8 false))
  | "malloc" ->
      need 1;
      let nv, _ = gen_arg 0 () in
      (malloc_of_bound ctx nv, Ptr Void)
  | "calloc" ->
      need 2;
      let nv, _ = gen_arg 0 () in let sv, _ = gen_arg 1 () in
      (bind nv (fun n ->
         bind sv (fun s ->
           bind (mul_int n s) (fun total ->
             bind (malloc_of_bound ctx total) (fun p ->
               seq (capp U.MemSet [ p; czero; total ]) p)))), Ptr Void)
  | "realloc" ->
      need 2;
      let pv, _ = gen_arg 0 () in let nv, _ = gen_arg 1 () in
      (bind pv (fun p ->
         bind nv (fun n ->
           bind (malloc_of_bound ctx n) (fun np ->
             seq (capp U.MemCopy [ np; p; n ]) np))), Ptr Void)
  | "free" ->
      need 1;
      let pv, _ = gen_arg 0 () in (seq pv czero, i32_ty)
  | "abs" ->
      need 1;
      let av, aty = gen_arg 0 () in
      (bind av (fun a ->
         bind (if is_u64_ty ctx.pctx aty then wrap32_math a else wrap32 a) (fun x ->
           ite (lt_int x czero) (capp U.I32Sub [ czero; x ]) x)), i32_ty)
  | "labs" | "llabs" ->
      need 1;
      let av, _ = gen_arg 0 () in
      (bind av (fun a ->
         ite (lt_int a czero) (sub_int czero a) a), i64_ty)
  | "fabsf" | "fabs" | "sqrtf" | "sqrt" | "floorf" | "floor"
    | "ceilf" | "ceil" | "sinf" | "sin" | "cosf" | "cos" ->
      need 1;
      let av, aty = gen_arg 0 () in
      let bits =
        if String.ends_with ~suffix:"f" fname then 32
        else
          (match resolved_ty ctx aty with
           | FloatTy b -> b
           | _ -> 64)
      in
      let cv = convert ctx av aty (FloatTy bits) in
      (match fname with
       | "fabsf" | "fabs" -> (f_clear_sign bits cv, FloatTy bits)
       | "sqrtf" | "sqrt" -> (float_sqrt_term bits cv, FloatTy bits)
       | "floorf" | "floor" -> (float_floor_ceil_term bits cv false, FloatTy bits)
       | "ceilf" | "ceil" -> (float_floor_ceil_term bits cv true, FloatTy bits)
       | "sinf" | "sin" -> (float_sincos_term ctx bits cv false, FloatTy bits)
       | _ -> (float_sincos_term ctx bits cv true, FloatTy bits))
  | "atan2f" | "atan2" ->
      need 2;
      let yv, yty = gen_arg 0 () in
      let xv, xty = gen_arg 1 () in
      let bits =
        if fname = "atan2f" then 32
        else
          (match resolved_ty ctx yty with
           | FloatTy b -> b
           | _ -> 64)
      in
      let ycv = convert ctx yv yty (FloatTy bits) in
      let xcv = convert ctx xv xty (FloatTy bits) in
      (float_atan2_term ctx bits ycv xcv, FloatTy bits)
  | "__builtin_va_start" ->
      need 1;
      (match lookup_env ctx "__va_ptr" with
       | None -> fail at "__builtin_va_start outside a variadic function"
       | Some slot ->
           let ap_expr = List.nth args 0 in
           let ap_addr, ap_ty = gen_addr ctx ap_expr in
           let va_val = load_term ctx (slot_addr_term ctx slot) slot.slot_ty in
           (bind ap_addr (fun aa ->
              bind va_val (fun vv -> seq (store_term ctx aa ap_ty vv) czero)),
            Void))
  | "__builtin_va_arg" ->
      need 2;
      let ap_expr = List.nth args 0 in
      let target_ty =
        match (List.nth args 1).node with
        | Cast (t, _) -> t
        | _ -> i32_ty
      in
      let rt = resolve ctx.pctx target_ty in
      let ap_addr, ap_ty = gen_addr ctx ap_expr in
      (bind ap_addr (fun aa ->
         bind (load_term ctx aa ap_ty) (fun p ->
           let slot =
             match rt with
             | Struct _ | Union _ | Array _ -> 4
             | _ -> max 4 (ty_size ctx.pctx rt)
           in
           let value =
             match rt with
             | Struct _ | Union _ | Array _ -> p
             | _ -> load_term ctx p rt
           in
           bind value (fun vv ->
             seq (store_term ctx aa ap_ty (add_int p (cint_i slot))) vv))),
       target_ty)
  | "__builtin_va_end" ->
      need 1;
      let av, _ = gen_arg 0 () in
      (seq av czero, Void)
  | "abort" | "__builtin_trap" | "__builtin_unreachable" ->
      (U.Error, i32_ty)
  | _ ->
      fail at ("undefined function " ^ fname ^ " in the uplcrane-v2 backend (no definition and no builtin mapping)")

and filter_map2 f l1 l2 =
  let rec go acc = function
    | [], _ | _, [] -> List.rev acc
    | x :: xs, y :: ys ->
        (match f x y with Some v -> go (v :: acc) (xs, ys) | None -> go acc (xs, ys))
  in go [] (l1, l2)

let () = call_gen_impl := call_gen

(* ---------- initializer stores (runtime, for locals) ---------- *)

let rec write_init_term ctx addr_term ty e =
  (match e.node with
   | CompoundLit (_, _, items) ->
       write_init_term ctx addr_term ty { e with node = InitList items }
   | Cast (t, inner) ->
       (match inner.node with
        | InitList items ->
            write_init_term ctx addr_term t { e with node = InitList items }
        | _ -> write_init_term_agg ctx addr_term ty e)
   | _ -> write_init_term_agg ctx addr_term ty e)

and write_init_term_agg ctx addr_term ty e =
  let ty_r = resolved_ty ctx ty in
  bind addr_term (fun av ->
    match ty_r, e.node with
    | (Int _ | Ptr _ | FloatTy _), InitList [ (_, v) ] ->
        write_init_term ctx av ty_r v
    | Array (el, alen), InitList items ->
        let items = expand_init_list ctx.pctx ty_r items in
        let esz = ty_size ctx.pctx el in
        let rec go idx (acc : (string option * expr) list) k =
          match acc with
          | [] -> List.rev k
          | (designated, v) :: rest ->
              let idx =
                match designated with
                | Some f when String.starts_with ~prefix:"#" f ->
                    (match int_of_string_opt (String.sub f 1 (String.length f - 1)) with
                     | Some n -> n
                     | None -> fail v.at "malformed array designator")
                | Some _ -> fail v.at "field designator in an array initializer"
                | None -> idx
              in
              if alen >= 0 && (idx < 0 || idx >= alen) then
                fail v.at "array initializer index out of bounds";
              let elem_addr = if idx = 0 then av else add_int av (cint_i (idx * esz)) in
              go (idx + 1) rest (write_init_term ctx elem_addr el v :: k)
        in
        List.fold_left (fun acc t -> seq acc t) cunit (go 0 items [])
    | Array (el, _), StringLit s ->
        (match resolved_ty ctx el with
         | Int { bits = 8; _ } ->
             let stores =
               List.init (String.length s + 1) (fun i ->
                 let byte = if i < String.length s then Char.code s.[i] else 0 in
                 capp U.MemStore8 [ add_int av (cint_i i); cint_i byte ])
             in
             List.fold_left (fun acc t -> seq acc t) cunit stores
         | _ -> fail e.at "string initializer for non-char array")
    | Struct _, InitList items ->
        let items = expand_init_list ctx.pctx ty_r items in
        let fields, _, _ =
          match struct_layout_of ctx.pctx ty_r with Some x -> x | None -> fail e.at "bad struct"
        in
        (* Unnamed bitfield padding occupies layout space but is not an
           initializer target; positional/designated sequences run over
           the remaining fields. *)
        let fields = List.filter (fun (n, _, _) -> not (bf_is_padding_layout n)) fields in
        let rec go idx (rest : (string option * expr) list) k =
          match rest with
          | [] -> List.rev k
          | (designated, v) :: tl ->
              let field =
                match designated with
                | Some fname ->
                    (* W4B 2b: a designated initializer resumes the
                       implicit sequence at the field *after* the
                       designated one (C99 6.7.9), not at the running
                       counter position. *)
                    (match
                       List.find_opt
                         (fun (_, (n, _, _)) -> field_entry_name_match n fname)
                         (List.mapi (fun i x -> (i, x)) fields)
                     with
                     | Some (fi, (n, t, o)) -> (n, t, o, fi + 1)
                     | None -> fail v.at ("no field " ^ fname))
                | None ->
                    if idx >= List.length fields then fail v.at "too many struct initializers";
                    let (n, t, o) = List.nth fields idx in (n, t, o, idx + 1)
              in
              let (lname, fty, off, next_idx) = field in
              let faddr = if off = 0 then av else add_int av (cint_i off) in
              let store =
                match bf_layout_parse lname with
                | Some (w, bp, _) ->
                    let vv, vt = gen_expr ctx v in
                    bf_rmw_store ctx faddr fty w bp vv vt
                | None -> write_init_term ctx faddr fty v
              in
              go next_idx tl (store :: k)
        in
        List.fold_left (fun acc t -> seq acc t) cunit (go 0 items [])
    | Union _, InitList items ->
        let items = expand_init_list ctx.pctx ty_r items in
        (match items with
         | [] -> cunit
         | (designated, v) :: _ ->
             let fields, _, _ =
               match struct_layout_of ctx.pctx ty_r with Some x -> x | None -> fail e.at "bad union"
             in
             let lname, fty =
               match designated with
               | Some n ->
                   (match List.find_opt (fun (fn, _, _) -> field_entry_name_match fn n) fields with
                    | Some (fn, t, _) -> (fn, t)
                    | None -> fail v.at ("no field " ^ n))
               | None ->
                   (match List.find_opt (fun (fn, _, _) -> not (bf_is_padding_layout fn)) fields with
                    | Some (n, t, _) -> (n, t)
                    | None -> fail e.at "empty union")
             in
             (match bf_layout_parse lname with
              | Some (w, bp, _) ->
                  let vv, vt = gen_expr ctx v in
                  bf_rmw_store ctx av fty w bp vv vt
              | None -> write_init_term ctx av fty v))
    | _ ->
        (match ty_r with
         | Struct _ | Union _ | Array _ ->
             (* aggregate value (e.g. struct-returning call): copy its bytes *)
             let v, _vt = gen_expr ctx e in
             bind v (fun vv ->
               capp U.MemCopy [ av; vv; cint_i (ty_size ctx.pctx ty_r) ])
         | _ ->
             let v, vt = gen_expr ctx e in
             bind v (fun vv ->
               let converted = convert ctx vv vt ty_r in
               bind converted (fun cv -> store_term ctx av ty_r cv))))

(* ---------- compound literals (block scope: frame temp) ---------- *)

let compound_addr_gen (ctx : gctx) id ty items at =
  let ty_r = compound_resolved_ty ctx ty items in
  let fi = ctx.pctx.funcs.(ctx.cur_fn) in
  match Hashtbl.find_opt fi.fi_compound_offsets id with
  | Some off ->
      let addr = local_addr_term ctx.fb off in
      let init_expr : expr = { node = InitList items; at } in
      let term =
        bind addr (fun av ->
          seq
            (capp U.MemSet [ av; czero; cint_i (ty_size ctx.pctx ty_r) ])
            (seq (write_init_term ctx av ty_r init_expr) av))
      in
      (term, ty_r)
  | None -> fail at "compound literal was not allocated a frame slot"

let () = compound_addr_impl := compound_addr_gen

(* ---------- structured statement lowering ---------- *)

let lower_decl ctx info k =
  let slot = decl_slot ctx info in
  let addr = slot_addr_term ctx slot in
  (* slot_ty carries the initializer-sized array length resolved at
     frame layout; [info.dty] may still be incomplete ([int a[] = {...}]). *)
  let ty_r = resolved_ty ctx slot.slot_ty in
  match info.dinit with
  | None -> k ()
  | Some init ->
      if info.dis_static then k ()
      else
        (match ty_r with
         | Struct _ | Union _ | Array _ ->
             bind addr (fun av ->
               seq (capp U.MemSet [ av; czero; cint_i (ty_size ctx.pctx ty_r) ])
                 (seq (write_init_term ctx av ty_r init) (k ())))
         | _ ->
             (* Descent 3.14: brace-enclosed scalar initializers
                [{ expr }] route through [write_init_term], whose
                scalar arm unwraps the single-element list. *)
             seq (write_init_term ctx addr ty_r init) (k ()))

(* ---------- switch dispatch helpers ---------- *)

(* Canonical mathematical value of [z] in integer type [ty]: the exact
   value [convert] produces at runtime for a constant term. *)
let canon_z_to_ty ctx z ty =
  match resolve ctx ty with
  | Int { bits; signed; is_bool } ->
      if is_bool then (if Z.equal z Z.zero then Z.zero else Z.one)
      else begin
        let m = Z.shift_left Z.one bits in
        let v = Z.erem z m in
        if signed && Z.compare v (Z.shift_left Z.one (bits - 1)) >= 0
        then Z.sub v m else v
      end
  | Ptr _ ->
      let m = Z.shift_left Z.one 32 in Z.erem z m
  | _ -> z

let rec stmt_always_exits (s : stmt) =
  match s.stmt with
  | Break | Return _ -> true
  | Block ss ->
      (match List.rev ss with s :: _ -> stmt_always_exits s | [] -> false)
  | Label (_, inner) -> stmt_always_exits inner
  | If (_, a, Some b) -> stmt_always_exits a && stmt_always_exits b
  | _ -> false

let stmts_always_exit = function
  | [] -> false
  | ss -> stmt_always_exits (List.nth ss (List.length ss - 1))

(* Balanced binary dispatch over sorted (canonical value, leaf term)
   entries.  The scrutinee term [v] is already converted to the common
   integer type; leaves compare by equality, internal nodes by [<]. *)
let binary_dispatch v entries default_term =
  let rec go = function
    | [] -> default_term
    | [ (z, t) ] ->
        ite (capp U.EqualsInteger [ v; cint z ]) t default_term
    | es ->
        let len = List.length es in
        let rec split k acc = function
          | [] -> (List.rev acc, [])
          | ys when k <= 0 -> (List.rev acc, ys)
          | y :: tl -> split (k - 1) (y :: acc) tl
        in
        let (left, right) = split (len / 2) [] es in
        let pivot = fst (List.hd right) in
        ite (lt_int v (cint pivot)) (go left) (go right)
  in
  go entries

(* Sort (value, payload) pairs by value (stable) and drop duplicates
   keeping the first payload in source order. *)
let sort_dedup_entries entries =
  let indexed = List.mapi (fun i (z, p) -> (z, i, p)) entries in
  let sorted =
    List.sort
      (fun (z1, i1, _) (z2, i2, _) ->
        let c = Z.compare z1 z2 in if c <> 0 then c else Int.compare i1 i2)
      indexed
  in
  let rec dedup acc = function
    | [] -> List.rev acc
    | (z, _, p) :: tl ->
        (match acc with
         | (z', _) :: _ when Z.equal z z' -> dedup acc tl
         | _ -> dedup ((z, p) :: acc) tl)
  in
  dedup [] sorted


let rec lower_block ctx stmts k =
  match stmts with
  | [] -> k ()
  | s :: rest ->
      (match s.stmt with
       | Decl info when is_fn_decl_noinit ctx info ->
           lower_block ctx rest k
       | Decl info ->
           let slot = decl_slot ctx info in
           let ctx' = { ctx with env = (info.dname, slot) :: ctx.env } in
           lower_decl ctx' info (fun () -> lower_block ctx' rest k)
       | _ -> lower_stmt ctx s (fun () -> lower_block ctx rest k))

and lower_stmt ctx (s : stmt) k =
  match s.stmt with
  | Block ss -> lower_block ctx ss k
  | Decl info when is_fn_decl_noinit ctx info -> k ()
  | Decl info ->
      let slot = decl_slot ctx info in
      let ctx' = { ctx with env = (info.dname, slot) :: ctx.env } in
      lower_decl ctx' info k
  | ExprStmt None -> k ()
  | ExprStmt (Some e) ->
      let v, _ = gen_expr ctx e in seq v (k ())
  | If (cond, yes, no) ->
      (match (if has_float_syntax cond || not (fold_names_ok ctx cond) then None
              else (try Some (const_eval ctx.pctx cond) with V2Error _ -> None)) with
       | Some z ->
           (match (if Z.equal z Z.zero then no else Some yes) with
            | Some br -> lower_stmt ctx br k
            | None -> k ())
       | None ->
      (* Share the continuation: generating [k] at both branch leaves
         duplicates the whole remaining program at every nested [if]
         (exponential term growth on branchy functions). Bind a delayed
         continuation once; branches force it. *)
      let cv, cty = gen_expr ctx cond in
      let kk = fresh "ifcont" in
      let kb () = U.Force (var kk) in
      let yes_t = lower_stmt ctx yes kb in
      let no_t =
        match no with Some n -> lower_stmt ctx n kb | None -> kb ()
      in
      let if_t =
        bind cv (fun vv -> ite (cond_falsey_term ctx vv cty) no_t yes_t)
      in
      U.Apply (U.Lambda (kk, if_t), U.Delay (k ())))
  | While (cond, body) -> lower_while ctx cond body k
  | DoWhile (body, cond) -> lower_do_while ctx body cond k
  | For (init, cond, step, body) -> lower_for ctx init cond step body k
  | Switch (value, cases) -> lower_switch ctx value cases k
  | Break ->
      (match ctx.break_h with
       | Some h -> h ()
       | None -> fail s.at "break outside a loop or switch")
  | Continue ->
      (match ctx.continue_h with
       | Some h -> h ()
       | None -> fail s.at "continue outside a loop")
  | Return None -> ctx.return_h (default_return_value ctx)
  | Return (Some e) ->
      let v, vt = gen_expr ctx e in
      bind v (fun vv -> ctx.return_h (convert_return ctx vv vt))
  | Goto _ | Label _ ->
      fail s.at "goto/label reached structured lowering (pc mode should have handled it)"

and default_return_value ctx =
  match resolved_ty ctx ctx.fret with
  | Void -> czero
  | t -> convert ctx czero i32_ty t

and convert_return ctx v vt =
  match resolved_ty ctx ctx.fret with
  | Void -> czero
  | t -> convert ctx v vt t

and loop_exit_case ctx k loopt =
  let u = fresh "lxu" and fb2 = fresh "lxf" in
  let r = fresh "lxr" and fb3 = fresh "lxf2" in
  let u0 = fresh "lx0" and fb0 = fresh "lxf0" in
  U.Case
    ( loopt,
      [ U.Lambda (u0, U.Lambda (fb0, U.Error));
        U.Lambda (u, U.Lambda (fb2, k ()));
        U.Lambda (r, U.Lambda (fb3, ctx.return_h (var r))) ] )

and lower_while ctx cond body k =
  let recn = fresh "wrec" and lfb = fresh "wfb" in
  let exit1 = U.Constr (1, [ cunit; var lfb ]) in
  let rec_call = U.Apply (var recn, var lfb) in
  let ctx_body =
    { ctx with fb = lfb;
      break_h = Some (fun () -> exit1);
      continue_h = Some (fun () -> rec_call);
      return_h = (fun rv -> U.Constr (2, [ rv; var lfb ])) }
  in
  let body_term = lower_stmt ctx_body body (fun () -> rec_call) in
  let cv, cty = gen_expr ctx_body cond in
  let loop_body =
    bind cv (fun vv -> ite (cond_falsey_term ctx_body vv cty) exit1 body_term)
  in
  let loopfn = U.Lambda (recn, U.Lambda (lfb, loop_body)) in
  let loopt = U.Apply (U.Apply (z_comb (), loopfn), var ctx.fb) in
  loop_exit_case ctx k loopt

and lower_do_while ctx body cond k =
  let recn = fresh "drec" and lfb = fresh "dfb" in
  let exit1 = U.Constr (1, [ cunit; var lfb ]) in
  let rec_call = U.Apply (var recn, var lfb) in
  let check ctx_body =
    let cv, cty = gen_expr ctx_body cond in
    bind cv (fun vv -> ite (cond_falsey_term ctx_body vv cty) exit1 rec_call)
  in
  let ctx_body =
    { ctx with fb = lfb;
      break_h = Some (fun () -> exit1);
      continue_h = Some (fun () -> check { ctx with fb = lfb });
      return_h = (fun rv -> U.Constr (2, [ rv; var lfb ])) }
  in
  let body_term = lower_stmt ctx_body body (fun () -> check ctx_body) in
  let loopfn = U.Lambda (recn, U.Lambda (lfb, body_term)) in
  let loopt = U.Apply (U.Apply (z_comb (), loopfn), var ctx.fb) in
  loop_exit_case ctx k loopt

and lower_for ctx init cond step body k =
  let ctx1 =
    match init with
    | Some s ->
        let infos = ref [] in
        walk_all_decls (fun info -> infos := info :: !infos) s;
        List.fold_left
          (fun c info ->
            if is_fn_decl_noinit c info then c
            else
              let slot = decl_slot ctx info in
              { c with env = (info.dname, slot) :: c.env })
          ctx (List.rev !infos)
    | None -> ctx
  in
  let recn = fresh "frec" and lfb = fresh "ffb" in
  let exit1 = U.Constr (1, [ cunit; var lfb ]) in
  let rec_call = U.Apply (var recn, var lfb) in
  let rec ctx_body =
    { ctx1 with fb = lfb;
      break_h = Some (fun () -> exit1);
      continue_h = Some (fun () ->
        (match step with
         | None -> rec_call
         | Some e ->
             let sv, _ = gen_expr ctx_body e in seq sv rec_call));
      return_h = (fun rv -> U.Constr (2, [ rv; var lfb ])) }
  in
  let after_body () =
    (match step with
     | None -> rec_call
     | Some e ->
         let sv, _ = gen_expr ctx_body e in seq sv rec_call)
  in
  let body_term = lower_stmt ctx_body body after_body in
  let loop_body =
    (match cond with
     | None -> body_term
     | Some c ->
         let cv, cty = gen_expr ctx_body c in
         bind cv (fun vv -> ite (cond_falsey_term ctx_body vv cty) exit1 body_term))
  in
  let loopfn = U.Lambda (recn, U.Lambda (lfb, loop_body)) in
  let loopt = U.Apply (U.Apply (z_comb (), loopfn), var ctx.fb) in
  let loop_term = loop_exit_case ctx k loopt in
  (match init with
   | None -> loop_term
   | Some s -> lower_stmt ctx1 s (fun () -> loop_term))

and lower_switch ctx value cases k =
  (* Share the exit continuation across all cases (see [If]). *)
  let kk = fresh "swcont" in
  let kb () = U.Force (var kk) in
  let k0 = k in
  let k = kb in
  let vv, vt = gen_expr ctx value in
  let n = List.length cases in
  let default_idx =
    let rec find i = function
      | [] -> None
      | (None, _) :: _ -> Some i
      | _ :: rest -> find (i + 1) rest
    in find 0 cases
  in
  (* fall(i): statements from case i to the end, break exits the switch *)
  let fall i =
    let stmts =
      let rec take_from idx acc =
        if idx >= n then List.rev acc
        else take_from (idx + 1) (List.rev_append (snd (List.nth cases idx)) acc)
      in take_from i []
    in
    let ctx_sw = { ctx with break_h = Some (fun () -> k ()) } in
    lower_block ctx_sw stmts k
  in
  (* Fast path: every case body exits the switch (break/return), so each
     case is its own leaf and dispatch is a balanced binary search over
     canonical constant values instead of a linear equality chain with
     O(n^2) duplicated fall-through suffixes.  Falls back (None) to the
     linear chain for fall-through bodies or non-constant labels. *)
  let binary_t =
    try
      let is_int_ty t =
        match resolve ctx.pctx t with Int _ -> true | _ -> false
      in
      if not (is_int_ty vt) then None
      else begin
        (* Effective leaf of case i: its body concatenated with the
           following fall-through bodies, truncated after the first
           body that always exits the switch (later statements are
           unreachable on that path).  Empty bodies contribute
           nothing; a suffix running off the end falls out of the
           switch to the continuation.  This makes every switch with
           constant labels dispatchable, fall-through or not. *)
        let leaf_stmts_of i =
          let rec go j acc =
            if j >= n then acc
            else
              let ss = snd (List.nth cases j) in
              let acc = acc @ ss in
              if ss <> [] && stmts_always_exit ss then acc else go (j + 1) acc
          in
          go i []
        in
        let label_tys =
          List.map
            (fun (l, _) ->
              match l with
              | None -> None
              | Some ce ->
                  let kt = infer_ty ctx ce in
                  if is_int_ty kt then Some (ce, kt) else raise_notrace (Failure "non-int case label"))
            cases
        in
        let ct =
          List.fold_left
            (fun acc -> function
              | None -> acc
              | Some (_, kt) -> common_int_ty ctx.pctx acc kt)
            vt label_tys
        in
        let n_labels =
          List.fold_left (fun a -> function Some _ -> a + 1 | None -> a) 0 label_tys
        in
        if n_labels < 4 then None
        else if n_labels >= switch_case_min then begin
          (* Large switch: dispatch through UPLC Case over a
             constructor carrying the frame base.  Each arm becomes a
             separate IR CaseTarget function instead of being inlined
             into one mega-closure whose first-call JIT compile
             dominates startup (SNES cpu/spc opcode dispatch).
             Immediately-applied lambdas would be beta-reduced back
             into the caller by the IR lowerer, so Case is the
             outlining vehicle that survives. *)
          let label_entries =
            List.fold_left
              (fun acc i ->
                match fst (List.nth cases i) with
                | None -> acc
                | Some ce ->
                    let z = canon_z_to_ty ctx.pctx (const_eval ctx.pctx ce) ct in
                    (z, leaf_stmts_of i) :: acc)
              [] (List.init n (fun i -> i))
            |> List.rev
            |> sort_dedup_entries
          in
          let n_entries = List.length label_entries in
          let default_tag = n_entries in
          let branch_of stmts =
            let param = fresh "swfb" in
            let ctx_sw =
              { ctx with fb = param; break_h = Some (fun () -> k ()) }
            in
            let body =
              match stmts with
              | [] -> k ()
              | ss -> lower_block ctx_sw ss k
            in
            U.Lambda (param, body)
          in
          let branches =
            List.map (fun (_, stmts) -> branch_of stmts) label_entries
            @ [ branch_of
                  (match default_idx with
                   | None -> []
                   | Some d -> leaf_stmts_of d) ]
          in
          let constr_of tag = U.Constr (tag, [ var ctx.fb ]) in
          let rec tag_tree vc = function
            | [] -> constr_of default_tag
            | [ (z, tag) ] ->
                ite (capp U.EqualsInteger [ vc; cint z ]) (constr_of tag)
                  (constr_of default_tag)
            | es ->
                let len = List.length es in
                let rec split k acc = function
                  | [] -> (List.rev acc, [])
                  | ys when k <= 0 -> (List.rev acc, ys)
                  | y :: tl -> split (k - 1) (y :: acc) tl
                in
                let (left, right) = split (len / 2) [] es in
                let pivot = fst (List.hd right) in
                ite (lt_int vc (cint pivot)) (tag_tree vc left)
                  (tag_tree vc right)
          in
          let tagged =
            List.mapi (fun j (z, _) -> (z, j)) label_entries
          in
          Some
            (bind vv (fun var_v ->
               bind (convert ctx var_v vt ct) (fun vc ->
                 U.Case (tag_tree vc tagged, branches))))
        end
        else begin
          let leaf_term_of stmts =
            match stmts with
            | [] -> k ()
            | ss ->
                let ctx_sw = { ctx with break_h = Some (fun () -> k ()) } in
                lower_block ctx_sw ss k
          in
          let default_term =
            match default_idx with
            | None -> k ()
            | Some d -> leaf_term_of (leaf_stmts_of d)
          in
          let entries =
            List.fold_left
              (fun acc i ->
                match fst (List.nth cases i) with
                | None -> acc
                | Some ce ->
                    let z = canon_z_to_ty ctx.pctx (const_eval ctx.pctx ce) ct in
                    (z, leaf_term_of (leaf_stmts_of i)) :: acc)
              [] (List.init n (fun i -> i))
            |> List.rev
          in
          let entries = sort_dedup_entries entries in
          Some
            (bind vv (fun var_v ->
               bind (convert ctx var_v vt ct) (fun vc ->
                 binary_dispatch vc entries default_term)))
        end
      end
    with
    | V2Error _ ->
        if Sys.getenv_opt "UPLCC_V2_DEBUG_SWITCH" <> None then
          Printf.eprintf "switch-fallback V2Error n=%d\n%!" n;
        None
    | Failure msg ->
        if Sys.getenv_opt "UPLCC_V2_DEBUG_SWITCH" <> None then
          Printf.eprintf "switch-fallback %s n=%d fn=%s loc=%s:%d\n%!" msg n
            ctx.pctx.funcs.(ctx.cur_fn).fi_def.fname
            value.at.filename value.at.line_start;
        None
  in
  (match binary_t with
   | Some switch_t -> U.Apply (U.Lambda (kk, switch_t), U.Delay (k0 ()))
   | None ->
       let switch_t = bind vv (fun var_v ->
         let rec chain i =
           if i >= n then
             (match default_idx with Some d -> fall d | None -> k ())
           else
             (match fst (List.nth cases i) with
              | None -> chain (i + 1)
              | Some ce ->
                  let kv, kt = gen_expr ctx ce in
                  let ct = common_int_ty ctx.pctx vt kt in
                  let eq =
                    capp U.EqualsInteger [ convert ctx var_v vt ct; convert ctx kv kt ct ]
                  in
                  ite eq (fall i) (chain (i + 1)))
         in
         chain 0) in
       U.Apply (U.Lambda (kk, switch_t), U.Delay (k0 ())))

(* ---------- pc-state-machine lowering (goto/label functions) ---------- *)

type pterm =
  | PJump of int
  | PJumpLabel of string
  | PBranch of expr * int * int
  | PSwitch of expr * (expr * int) list * int
  | PReturn of expr option

type pblock = {
  pid : int;
  pleaves : stmt list;
  pterm : pterm ref;
  penv : (string * slot) list;
}

type fctx = { break_tgt : int option; cont_tgt : int option }

let lower_pc_mode ctx0 body =
  let blocks : (int, pblock) Hashtbl.t = Hashtbl.create 32 in
  let labels : (string, int) Hashtbl.t = Hashtbl.create 32 in
  let counter = ref 0 in
  let reserve () =
    let id = !counter in incr counter;
    Hashtbl.replace blocks id
      { pid = id; pleaves = []; pterm = ref (PJump (-1)); penv = [] };
    id
  in
  let set_block id leaves term env =
    let b = Hashtbl.find blocks id in
    b.pterm := term;
    Hashtbl.replace blocks id { b with pleaves = leaves; penv = env }
  in
  let mkstmt at stmt : stmt = { stmt; at } in
  let env_push_decl env (info : decl_info) =
    if is_fn_decl_noinit ctx0 info then env
    else
      let slot = decl_slot ctx0 info in
      (info.dname, slot) :: env
  in
  let rec flatten_list env succ fctx ss =
    match ss with
    | [] -> succ
    | s :: rest ->
        let env_rest =
          match s.stmt with Decl info -> env_push_decl env info | _ -> env
        in
        let rest_entry = flatten_list env_rest succ fctx rest in
        flatten_stmt env rest_entry fctx s
  and flatten_stmt env succ fctx (s : stmt) =
    match s.stmt with
    | Block ss -> flatten_list env succ fctx ss
    | Decl _ | ExprStmt _ ->
        let id = reserve () in set_block id [ s ] (PJump succ) env; id
    | If (c, yes, no) ->
        let else_b =
          (match no with Some n -> flatten_stmt env succ fctx n | None -> succ)
        in
        let then_b = flatten_stmt env succ fctx yes in
        let id = reserve () in set_block id [] (PBranch (c, then_b, else_b)) env; id
    | While (c, body) ->
        let hdr = reserve () in
        let body_b = flatten_stmt env hdr { break_tgt = Some succ; cont_tgt = Some hdr } body in
        set_block hdr [] (PBranch (c, body_b, succ)) env; hdr
    | DoWhile (body, c) ->
        let cond_b = reserve () in
        let body_b =
          flatten_stmt env cond_b { break_tgt = Some succ; cont_tgt = Some cond_b } body
        in
        set_block cond_b [] (PBranch (c, body_b, succ)) env; body_b
    | For (init, cond, step, body) ->
        let env1 =
          match init with
          | Some is ->
              let infos = ref [] in
              walk_all_decls (fun info -> infos := info :: !infos) is;
              List.fold_left (fun e info -> env_push_decl e info) env
                (List.rev !infos)
          | None -> env
        in
        let hdr = reserve () in
        let step_b =
          (match step with
           | None -> hdr
           | Some e ->
               let id = reserve () in
               set_block id [ mkstmt s.at (ExprStmt (Some e)) ] (PJump hdr) env1; id)
        in
        let body_b =
          flatten_stmt env1 step_b { break_tgt = Some succ; cont_tgt = Some step_b } body
        in
        let cond_e =
          match cond with Some c -> c | None -> { node = IntLit (Z.one, Dec, No_suffix); at = s.at }
        in
        set_block hdr [] (PBranch (cond_e, body_b, succ)) env1;
        (match init with
         | None -> hdr
         | Some is -> flatten_stmt env hdr fctx is)
    | Switch (v, cases) ->
        (* Flatten each case body exactly once (D2 #18): the entry of
           case [i+1] is the fallthrough successor of case [i], so a
           [Label] in a later case is registered a single time and a
           [goto] (or plain fallthrough) into it lands on that one
           shared block.  Concatenating suffixes per case instead
           re-flattened every later body per earlier case and raised
           a false "duplicate label" for any labelled case that was
           not the first.  Entries are built back-to-front so each
           body's successor is known when it is flattened. *)
        let default_entry = ref succ in
        (* Environment at the entry of each case: the switch env plus
           the direct [Decl]s of all preceding case bodies, mirroring
           the threading [flatten_list] applies over the concatenated
           bodies (a direct dispatch or [goto] into a case resolves
           the same names fallthrough would). *)
        let entry_envs =
          let rec prefix env_acc acc = function
            | [] -> List.rev acc
            | (_, ss) :: rest ->
                let env' =
                  List.fold_left
                    (fun e (st : stmt) ->
                      match st.stmt with
                      | Decl info -> env_push_decl e info
                      | _ -> e)
                    env_acc ss
                in
                prefix env' (env_acc :: acc) rest
          in
          prefix env [] cases
        in
        let switch_fctx = { fctx with break_tgt = Some succ } in
        let entries_rev = ref [] in
        let next_succ = ref succ in
        let idx_envs = List.rev entry_envs in
        let idx_cases = List.rev cases in
        List.iter2
          (fun (label, ss) case_env ->
            let e = flatten_list case_env !next_succ switch_fctx ss in
            entries_rev := (label, e) :: !entries_rev;
            (match label with None -> default_entry := e | _ -> ());
            next_succ := e)
          idx_cases idx_envs;
        let entries = !entries_rev in
        let cmp_entries =
          List.filter_map (fun (l, e) -> match l with Some ce -> Some (ce, e) | None -> None) entries
        in
        let id = reserve () in
        set_block id [] (PSwitch (v, cmp_entries, !default_entry)) env; id
    | Break ->
        (match fctx.break_tgt with
         | Some t -> let id = reserve () in set_block id [] (PJump t) env; id
         | None -> fail s.at "break outside a loop or switch")
    | Continue ->
        (match fctx.cont_tgt with
         | Some t -> let id = reserve () in set_block id [] (PJump t) env; id
         | None -> fail s.at "continue outside a loop")
    | Return e ->
        let id = reserve () in set_block id [] (PReturn e) env; id
    | Goto name ->
        let id = reserve () in set_block id [] (PJumpLabel name) env; id
    | Label (name, inner) ->
        let entry = flatten_stmt env succ fctx inner in
        (if Hashtbl.mem labels name then fail s.at ("duplicate label " ^ name));
        Hashtbl.replace labels name entry;
        entry
  in
  let exit_id = reserve () in
  set_block exit_id [] (PReturn None) ctx0.env;
  let fctx0 = { break_tgt = None; cont_tgt = None } in
  let entry = flatten_stmt ctx0.env exit_id fctx0 body in
  (* resolve label jumps *)
  Hashtbl.iter
    (fun _id b ->
      match !(b.pterm) with
      | PJumpLabel name ->
          (match Hashtbl.find_opt labels name with
           | Some t -> b.pterm := PJump t
           | None -> fail_unreach ("undefined label " ^ name))
      | _ -> ())
    blocks;
  (* generate the Z-loop over (fb) with pc in a frame slot: arity-1
     loops are the shape uplcrane's JIT reliably recognizes/executes *)
  let pc_off =
    match ctx0.pctx.funcs.(ctx0.cur_fn).fi_pc_offset with
    | Some o -> o
    | None -> fail_unreach "pc lowering without a pc frame slot"
  in
  let recn = fresh "pcrec" and lfb = fresh "pcfb" in
  let pc_addr () = add_int (var lfb) (cint_i pc_off) in
  let rec_call target =
    seq (capp U.MemStore32 [ pc_addr (); cint_i target ])
      (U.Apply (var recn, var lfb))
  in
  let nblocks = !counter in
  let block_term (b : pblock) =
    let ctx_b = { ctx0 with fb = lfb; env = b.penv } in
    let rec gen_leaves env leaves k =
      match leaves with
      | [] -> k ()
      | leaf :: rest ->
          (match leaf.stmt with
           | Decl info when is_fn_decl_noinit ctx_b info ->
               gen_leaves env rest k
           | Decl info ->
               let slot = decl_slot ctx_b info in
               let env' = (info.dname, slot) :: env in
               let ctx' = { ctx_b with env = env' } in
               lower_decl ctx' info (fun () -> gen_leaves env' rest k)
           | ExprStmt None -> gen_leaves env rest k
           | ExprStmt (Some e) ->
               let v, _ = gen_expr ctx_b e in seq v (gen_leaves env rest k)
           | _ -> fail leaf.at "non-leaf statement in pc block")
    in
    let terminator =
      match !(b.pterm) with
      | PJump t -> rec_call t
      | PJumpLabel name ->
          (match Hashtbl.find_opt labels name with
           | Some t -> rec_call t
           | None -> fail_unreach ("undefined label " ^ name))
      | PBranch (c, t1, t2) ->
          let cv, _ = gen_expr ctx_b c in
          bind cv (fun vv -> ite (is_zero_bool vv) (rec_call t2) (rec_call t1))
      | PSwitch (v, cmp_entries, def) ->
          let vv, vt = gen_expr ctx_b v in
          (* Balanced binary dispatch for dense constant switches;
             linear equality chain otherwise. *)
          let binary_t =
            try
              let is_int_ty t =
                match resolve ctx_b.pctx t with Int _ -> true | _ -> false
              in
              if not (is_int_ty vt) || List.length cmp_entries < 4 then None
              else begin
                let label_tys =
                  List.map (fun (ce, t) -> (ce, t, infer_ty ctx_b ce)) cmp_entries
                in
                if not (List.for_all (fun (_, _, kt) -> is_int_ty kt) label_tys)
                then None
                else begin
                  let ct =
                    List.fold_left
                      (fun acc (_, _, kt) -> common_int_ty ctx_b.pctx acc kt)
                      vt label_tys
                  in
                  let entries =
                    sort_dedup_entries
                      (List.map
                         (fun (ce, target) ->
                           (canon_z_to_ty ctx_b.pctx (const_eval ctx_b.pctx ce) ct,
                            rec_call target))
                         cmp_entries)
                  in
                  Some
                    (bind vv (fun var_v ->
                       bind (convert ctx_b var_v vt ct) (fun vc ->
                         binary_dispatch vc entries (rec_call def))))
                end
              end
            with V2Error _ -> None
          in
          (match binary_t with
           | Some t -> t
           | None ->
               bind vv (fun var_v ->
                 let rec chain = function
                   | [] -> rec_call def
                   | (ce, target) :: rest ->
                       let kv, kt = gen_expr ctx_b ce in
                       let ct = common_int_ty ctx_b.pctx vt kt in
                       let eq =
                         capp U.EqualsInteger
                           [ convert ctx_b var_v vt ct; convert ctx_b kv kt ct ]
                       in
                       ite eq (rec_call target) (chain rest)
                 in chain cmp_entries))
      | PReturn None ->
          U.Constr (0, [ default_return_value ctx_b; var lfb ])
      | PReturn (Some e) ->
          let v, vt = gen_expr ctx_b e in
          bind v (fun vv -> U.Constr (0, [ convert_return ctx_b vv vt; var lfb ]))
    in
    gen_leaves b.penv b.pleaves (fun () -> terminator)
  in
  let rec dispatch i =
    if i >= nblocks then U.Error
    else if i = nblocks - 1 then block_term (Hashtbl.find blocks i)
    else
      ite (capp U.EqualsInteger [ capp U.MemLoadU32 [ pc_addr () ]; cint_i i ])
        (block_term (Hashtbl.find blocks i)) (dispatch (i + 1))
  in
  let loopfn = U.Lambda (recn, U.Lambda (lfb, dispatch 0)) in
  let loopt =
    seq (capp U.MemStore32
           [ add_int (var ctx0.fb) (cint_i pc_off); cint_i entry ])
      (U.Apply (U.Apply (z_comb (), loopfn), var ctx0.fb))
  in
  (* PReturn blocks already yield the function-result Constr(0, [ret, fb])
     that [return_h] produces in structured mode: return it as-is. *)
  loopt

(* ---------- function generation ---------- *)

let gen_function pctx _table_name idx =
  let fi = pctx.funcs.(idx) in
  let fn = fi.fi_def in
  let fbname = fresh "fb" in
  let table_param = fresh "table" in
  let argnames = List.init pctx.max_args (fun _ -> fresh "a") in
  let global_env =
    List.map
      (fun g -> (g.gi_name, { slot_off = None; slot_addr = Some g.gi_addr; slot_ty = g.gi_ty }))
      pctx.globals
  in
  let param_env =
    List.mapi
      (fun i (name, ty) ->
        let off = List.nth fi.fi_param_offsets i in
        (name, { slot_off = Some off; slot_addr = None; slot_ty = ty }))
      fn.fparams
  in
  let ctx0 =
    { pctx; fb = fbname; table = table_param; fret = fn.fret; cur_fn = idx;
      env = param_env @ global_env; break_h = None; continue_h = None;
      return_h = (fun rv -> U.Constr (0, [ rv; var fbname ])) }
  in
  let body =
    match fn.fbody with
    | Some b -> b
    | None -> fail_unreach "function without body"
  in
  let prologue =
    List.fold_left
      (fun acc i ->
        let (_, pty) = List.nth fn.fparams i in
        match resolved_ty ctx0 pty with
        | Struct _ | Union _ -> acc (* caller copies bytes into the slot *)
        | _ ->
            let off = List.nth fi.fi_param_offsets i in
            let addr = local_addr_term fbname off in
            let store = store_term ctx0 addr pty (var (List.nth argnames i)) in
            seq acc store)
      cunit (List.init (List.length fn.fparams) (fun i -> i))
  in
  let body_term =
    if contains_goto_or_label body then lower_pc_mode ctx0 body
    else lower_stmt ctx0 body (fun () -> ctx0.return_h (default_return_value ctx0))
  in
  let full = seq prologue body_term in
  List.fold_right (fun n acc -> U.Lambda (n, acc)) (table_param :: fbname :: argnames) full

(* ---------- program context construction ---------- *)

let rec ty_walk f ty =
  f ty;
  match ty with
  | Ptr t | Array (t, _) -> ty_walk f t
  | Struct (_, fields, _) | Union (_, fields, _) -> List.iter (fun (_, t) -> ty_walk f t) fields
  | Fn (ret, params) -> ty_walk f ret; List.iter (fun (_, t) -> ty_walk f t) params
  | _ -> ()

let array_len_of_init ctx at ty init =
  match ty, (match init with Some e -> Some e.node | None -> None) with
  | Array (_, len), _ when len >= 0 -> ty
  | Array (el, -1), Some (InitList items) -> Array (el, init_list_len_for ctx ty items)
  | Array (el, -1), Some (StringLit s) -> Array (el, String.length s + 1)
  | Array _, _ -> fail at "array with incomplete size and no initializer"
  | _ -> ty

let write_le bytes addr z width at =
  let addr = addr - image_base in
  let mask = Z.shift_left Z.one (width * 8) in
  let v = Z.erem z mask in
  if addr < 0 || addr + width > Bytes.length bytes then
    fail at "initializer escapes the linear-memory image";
  for i = 0 to width - 1 do
    let byte = Z.to_int (Z.erem (Z.shift_right v (8 * i)) (Z.of_int 256)) in
    Bytes.set bytes (addr + i) (Char.chr byte)
  done

let read_le z_of_bytes bytes addr width =
  let base = addr - image_base in
  let acc = ref Z.zero in
  for i = width - 1 downto 0 do
    acc := Z.add (Z.mul !acc (Z.of_int 256))
      (Z.of_int (Char.code (Bytes.get bytes (base + i))))
  done;
  z_of_bytes !acc

let bf_image_insert ctx bytes addr fty v w bp at =
  let unit_sz = ty_size ctx fty in
  let z = const_eval ctx v in
  let bits = bf_const_mask w false z in
  let cur = read_le (fun z -> z) bytes addr unit_sz in
  let low = Z.erem cur (bf_pow2 bp) in
  let high =
    Z.mul (Z.div cur (bf_pow2 (bp + w))) (bf_pow2 (bp + w))
  in
  let nv = Z.add (Z.add low high) (Z.mul bits (bf_pow2 bp)) in
  ignore at;
  write_le bytes addr nv unit_sz at

let rec write_image_init ctx bytes addr ty (e : expr) =
  match e.node with
  | CompoundLit (_, _, items) ->
      write_image_init ctx bytes addr ty { e with node = InitList items }
  | Cast (t, inner) ->
      (match inner.node with
       | InitList items ->
           write_image_init ctx bytes addr t { e with node = InitList items }
       | _ -> write_image_init_agg ctx bytes addr ty e)
  | _ -> write_image_init_agg ctx bytes addr ty e

and write_image_init_agg ctx bytes addr ty (e : expr) =
  let ty_r = resolve ctx ty in
  match ty_r, e.node with
  | Array (el, alen), InitList items ->
      let items = expand_init_list ctx ty_r items in
      let esz = ty_size ctx el in
      let idx = ref 0 in
      List.iter
        (fun (d, (v : expr)) ->
          idx :=
            (match d with
             | Some f when String.starts_with ~prefix:"#" f ->
                 (match int_of_string_opt (String.sub f 1 (String.length f - 1)) with
                  | Some n -> n
                  | None -> fail v.at "malformed array designator")
             | Some _ -> fail v.at "field designator in an array initializer"
             | None -> !idx);
          if alen >= 0 && (!idx < 0 || !idx >= alen) then
            fail v.at "array initializer index out of bounds";
          write_image_init ctx bytes (addr + !idx * esz) el v;
          incr idx)
        items
  | Array (el, _), StringLit s ->
      (match resolve ctx el with
       | Int { bits = 8; _ } ->
           String.iteri (fun i c -> Bytes.set bytes (addr - image_base + i) c) s;
           Bytes.set bytes (addr - image_base + String.length s) '\x00'
       | _ -> fail e.at "string initializer for non-char array")
  | Struct _, InitList items ->
      let items = expand_init_list ctx ty_r items in
      let fields, _, _ =
        match struct_layout_of ctx ty_r with Some x -> x | None -> fail e.at "bad struct"
      in
      let fields = List.filter (fun (n, _, _) -> not (bf_is_padding_layout n)) fields in
      let rec go idx (items : (string option * expr) list) =
        match items with
        | [] -> ()
        | (designated, v) :: tl ->
            let (lname, fty, off, next) =
              match designated with
              | Some fname ->
                  (* W4B 2b (global image twin of the local fix): the
                     implicit sequence resumes after the designated
                     field (C99 6.7.9). *)
                  (match
                     List.find_opt
                       (fun (_, (n, _, _)) -> field_entry_name_match n fname)
                       (List.mapi (fun i x -> (i, x)) fields)
                   with
                   | Some (fi, (n, t, o)) -> (n, t, o, fi + 1)
                   | None -> fail v.at ("no field " ^ fname))
              | None ->
                  if idx >= List.length fields then fail v.at "too many struct initializers";
                  let (n, t, o) = List.nth fields idx in (n, t, o, idx + 1)
            in
            (match bf_layout_parse lname with
             | Some (w, bp, _) ->
                 bf_image_insert ctx bytes (addr + off) fty v w bp v.at
             | None -> write_image_init ctx bytes (addr + off) fty v);
            go next tl
      in go 0 items
  | Union _, InitList items ->
      let items = expand_init_list ctx ty_r items in
      (match items with
       | [] -> ()
       | (designated, v) :: _ ->
           let fields, _, _ =
             match struct_layout_of ctx ty_r with Some x -> x | None -> fail e.at "bad union"
           in
           let lname, fty =
             match designated with
             | Some n ->
                 (match List.find_opt (fun (fn, _, _) -> field_entry_name_match fn n) fields with
                  | Some (fn, t, _) -> (fn, t)
                  | None -> fail v.at ("no field " ^ n))
             | None ->
                 (match List.find_opt (fun (fn, _, _) -> not (bf_is_padding_layout fn)) fields with
                  | Some (n, t, _) -> (n, t)
                  | None -> fail e.at "empty union")
           in
           (match bf_layout_parse lname with
            | Some (w, bp, _) -> bf_image_insert ctx bytes addr fty v w bp v.at
            | None -> write_image_init ctx bytes addr fty v))
  | _ ->
      (match ty_r with
       | Struct _ | Union _ | Array _ ->
           fail e.at "aggregate global initializer must be a brace-enclosed list"
       | _ ->
           let z =
             match ty_r with
             | FloatTy 32 | FloatTy 64 ->
                 (* GAP-09 sibling: an integer constant initializing a
                    float element ([playerMins = {-15, -15, -24}])
                    must be converted to float bits; storing the raw
                    integer ([-15] -> [0xFFFFFFF1]) read back as a
                    NaN/denormal float.  Float-typed constants whose
                    [const_eval] already yields f64 bits pass through
                    the bits interpretation. *)
                 let bits_of_float f =
                   if ty_r = FloatTy 32 then f32_bits_u32_z f
                   else f64_bits_z f
                 in
                 (match const_float_opt ctx e with
                  | Some f -> bits_of_float f
                  | None ->
                      let z0 = const_eval ctx e in
                      (match
                         (try Some (resolve ctx (const_infer_ty ctx e))
                          with V2Error _ -> None)
                       with
                       | Some (FloatTy _) ->
                           bits_of_float (Int64.float_of_bits (Z.to_int64 z0))
                       | _ -> bits_of_float (Z.to_float z0)))
             | _ -> const_eval ctx e
           in
           let sz = ty_size ctx ty_r in
           write_le bytes addr z sz e.at)

(* Location-blind structural equality, used only to dedupe
   byte-identical duplicate definitions (amalgamated game-engine
   sources occasionally repeat a wrapper verbatim).  Non-identical
   duplicates still fail as duplicate definitions downstream. *)
let rec expr_eq (a : expr) (b : expr) : bool = node_eq a.node b.node
and node_eq (a : expr_node) (b : expr_node) : bool =
  match a, b with
  | IntLit (x, _, _), IntLit (y, _, _) -> Z.equal x y
  | FloatLit x, FloatLit y -> x = y
  | StringLit x, StringLit y -> x = y
  | Name x, Name y -> x = y
  | Member (x, f), Member (y, g) -> f = g && expr_eq x y
  | Arrow (x, f), Arrow (y, g) -> f = g && expr_eq x y
  | Index (x, i), Index (y, j) -> expr_eq x y && expr_eq i j
  | Call (x, xs), Call (y, ys) ->
      expr_eq x y && List.length xs = List.length ys
      && List.for_all2 expr_eq xs ys
  | Unary (o1, x), Unary (o2, y) -> o1 = o2 && expr_eq x y
  | Binary (o1, x, u), Binary (o2, y, v) ->
      o1 = o2 && expr_eq x y && expr_eq u v
  | Ternary (x, u, w), Ternary (y, v, z) ->
      expr_eq x y && expr_eq u v && expr_eq w z
  | Cast (t1, x), Cast (t2, y) -> t1 = t2 && expr_eq x y
  | Assign (o1, x, u), Assign (o2, y, v) ->
      o1 = o2 && expr_eq x y && expr_eq u v
  | IncDec (x, d1, p1), IncDec (y, d2, p2) ->
      d1 = d2 && p1 = p2 && expr_eq x y
  | SizeofTy t1, SizeofTy t2 -> t1 = t2
  | SizeofExpr x, SizeofExpr y -> expr_eq x y
  | InitList xs, InitList ys ->
      List.length xs = List.length ys
      && List.for_all2
           (fun (f1, v1) (f2, v2) -> f1 = f2 && expr_eq v1 v2) xs ys
  | CompoundLit (_, t1, xs), CompoundLit (_, t2, ys) ->
      t1 = t2
      && List.length xs = List.length ys
      && List.for_all2
           (fun (f1, v1) (f2, v2) -> f1 = f2 && expr_eq v1 v2) xs ys
  | Comma (x, u), Comma (y, v) -> expr_eq x y && expr_eq u v
  | _ -> false

and stmt_eq (a : stmt) (b : stmt) : bool =
  match a.stmt, b.stmt with
  | Block xs, Block ys ->
      List.length xs = List.length ys && List.for_all2 stmt_eq xs ys
  | Decl x, Decl y -> decl_info_eq x y
  | ExprStmt x, ExprStmt y -> opt_expr_eq x y
  | If (c1, a1, b1), If (c2, a2, b2) ->
      expr_eq c1 c2 && stmt_eq a1 a2 && opt_stmt_eq b1 b2
  | While (c1, a1), While (c2, a2) -> expr_eq c1 c2 && stmt_eq a1 a2
  | DoWhile (a1, c1), DoWhile (a2, c2) -> stmt_eq a1 a2 && expr_eq c1 c2
  | For (i1, c1, s1, b1), For (i2, c2, s2, b2) ->
      opt_stmt_eq i1 i2 && opt_expr_eq c1 c2 && opt_expr_eq s1 s2
      && stmt_eq b1 b2
  | Switch (v1, cs1), Switch (v2, cs2) ->
      expr_eq v1 v2 && List.length cs1 = List.length cs2
      && List.for_all2
           (fun (l1, ss1) (l2, ss2) ->
             opt_expr_eq l1 l2 && List.length ss1 = List.length ss2
             && List.for_all2 stmt_eq ss1 ss2)
           cs1 cs2
  | Return x, Return y -> opt_expr_eq x y
  | Break, Break -> true
  | Continue, Continue -> true
  | Goto x, Goto y -> x = y
  | Label (x, a1), Label (y, a2) -> x = y && stmt_eq a1 a2
  | _ -> false

and opt_expr_eq a b =
  match a, b with
  | None, None -> true
  | Some x, Some y -> expr_eq x y
  | _ -> false

and opt_stmt_eq a b =
  match a, b with
  | None, None -> true
  | Some x, Some y -> stmt_eq x y
  | _ -> false

and decl_info_eq (a : decl_info) (b : decl_info) : bool =
  a.dname = b.dname && a.dty = b.dty && a.dis_static = b.dis_static
  && opt_expr_eq a.dinit b.dinit

(* Weak-symbol encoding (G5): the parser stores a weak function or
   global definition under [name ^ "#weak"] ('#' cannot appear in a C
   identifier).  Resolution strips the suffix: a strong definition
   wins over any weak one; a lone weak definition registers under the
   plain name.  The AST record shapes are unchanged. *)
let weak_suffix = "#weak"
let strip_weak_name n =
  let l = String.length weak_suffix and ln = String.length n in
  if ln > l && String.sub n (ln - l) l = weak_suffix
  then String.sub n 0 (ln - l) else n
let is_weak_name n = String.length n > String.length weak_suffix
  && String.sub n (String.length n - String.length weak_suffix)
       (String.length weak_suffix) = weak_suffix

let fn_def_eq (a : fn_def) (b : fn_def) : bool =
  a.fname = b.fname && a.fret = b.fret
  && List.length a.fparams = List.length b.fparams
  && List.for_all2 (fun (n1, t1) (n2, t2) -> n1 = n2 && t1 = t2)
       a.fparams b.fparams
  && opt_stmt_eq a.fbody b.fbody
let dedupe_identical_function_defs (prog : program) : program =
  let seen : fn_def list ref = ref [] in
  let declarations =
    List.filter
      (function
        | FunctionDecl f when Option.is_some f.fbody ->
            if List.exists (fun g -> fn_def_eq g f) !seen then false
            else begin
              seen := f :: !seen;
              true
            end
        | _ -> true)
      prog.declarations
  in
  { prog with declarations }

(* R1-B6 (+ G5): validate every original function declaration BEFORE
   [uplc_c_v2_opt] can inline or eliminate a duplicate.  Incompatible
   prototype/definition redeclarations and non-identical duplicate
   strong definitions are errors; identical duplicates are dropped;
   a strong definition silently replaces weak definitions of the
   same name, and a lone weak definition is kept (registered under
   the plain name downstream). *)
let validate_program (prog : program) : program =
  (* Parameter names are not part of a function type (fresh
     [__arg_N] names for unnamed fn-pointer parameters must not make
     identical declarations "incompatible"). *)
  let rec norm_ty ty = norm_aux [] ty
  and norm_aux seen ty =
    (* [seen] breaks expansion cycles: self-referential structs
       (linked lists via [Ptr (Named tag)]) keep the [Named tag]
       reference instead of expanding forever. *)
    match ty with
    | Named tag ->
        if List.mem tag seen then Named tag
        else
          (match List.find_opt (fun (d : struct_def) -> d.stag = tag) prog.structs with
           | Some d ->
               let base =
                 if d.skind = `Struct then Struct (tag, d.sfields, d.spack)
                 else Union (tag, d.sfields, d.spack)
               in
               norm_aux (tag :: seen) base
           | None -> i32_ty)
    | Ptr t -> Ptr (norm_aux seen t)
    | Array (t, n) -> Array (norm_aux seen t, n)
    | Fn (r, ps) ->
        Fn (norm_aux seen r, List.map (fun (_, t) -> ("", norm_aux seen t)) ps)
    | Struct (tag, fs, pk) ->
        Struct (tag, List.map (fun (n, t) -> (n, norm_aux (tag :: seen) t)) fs, pk)
    | Union (tag, fs, pk) ->
        Union (tag, List.map (fun (n, t) -> (n, norm_aux (tag :: seen) t)) fs, pk)
    | t -> t
  in
  let norm_param ty =
    match norm_ty ty with
    | Array (el, _) -> Ptr el
    | Fn _ as t -> Ptr t
    | t -> t
  in
  let fn_sig_compat (a : fn_def) (b : fn_def) =
    norm_ty a.fret = norm_ty b.fret
    && (match a.fparams, b.fparams with
        | [], _ | _, [] -> true (* old-style unspecified params *)
        | _ ->
            List.length a.fparams = List.length b.fparams
            && List.for_all2
                 (fun (_, ta) (_, tb) -> norm_param ta = norm_param tb)
                 a.fparams b.fparams)
  in
  let decls = ref [] in
  let defs_by_name : (string, fn_def list) Hashtbl.t = Hashtbl.create 32 in
  List.iter
    (function
     | FunctionDecl f ->
         let key = strip_weak_name f.fname in
         let prevs = Option.value (Hashtbl.find_opt defs_by_name key) ~default:[] in
         List.iter
           (fun p ->
             if not (fn_sig_compat p f) then
               fail f.fat
                 ("incompatible declaration of function " ^ key))
           prevs;
         if Option.is_some f.fbody then begin
           let strong = List.filter (fun p -> Option.is_some p.fbody && not (is_weak_name p.fname)) prevs in
           if not (is_weak_name f.fname) then begin
             List.iter
               (fun p ->
                 if not (fn_def_eq p f) then
                   fail f.fat ("duplicate function definition " ^ key))
               strong
           end
         end;
         Hashtbl.replace defs_by_name key (f :: prevs);
         decls := f :: !decls
     | _ -> ())
    prog.declarations;
  (* Drop weak definitions when a strong definition exists, drop
     identical duplicates, and keep the first lone weak definition. *)
  let keep_def (f : fn_def) : bool =
    let key = strip_weak_name f.fname in
    match Option.is_some f.fbody with
    | false -> true
    | true ->
        let all = Option.value (Hashtbl.find_opt defs_by_name key) ~default:[] in
        let bodies = List.filter (fun p -> Option.is_some p.fbody) all in
        let has_strong = List.exists (fun p -> not (is_weak_name p.fname)) bodies in
        if is_weak_name f.fname && has_strong then false
        else begin
          (* identical duplicate: keep only the first occurrence *)
          let rec seen_before = function
            | [] -> false
            | p :: tl ->
                if p == f then false
                else if fn_def_eq p f then true else seen_before tl
          in
          not (seen_before (List.rev bodies))
        end
  in
  let kept_weak = Hashtbl.create 32 in
  let declarations =
    List.filter_map
      (function
       | FunctionDecl f when Option.is_some f.fbody ->
           if not (keep_def f) then None
           else if is_weak_name f.fname then begin
             let key = strip_weak_name f.fname in
             if Hashtbl.mem kept_weak key then None
             else begin Hashtbl.replace kept_weak key (); Some (FunctionDecl f) end
           end else Some (FunctionDecl f)
       | d -> Some d)
      prog.declarations
  in
  ignore decls;
  { prog with declarations }


let build_pctx (prog : program) : pctx =
  let structs : (string, struct_def) Hashtbl.t = Hashtbl.create 32 in
  List.iter (fun d -> Hashtbl.replace structs d.stag d) prog.structs;
  let enum_consts : (string, Z.t) Hashtbl.t = Hashtbl.create 32 in
  List.iter
    (fun (_, members) -> List.iter (fun (n, z) -> Hashtbl.replace enum_consts n z) members)
    prog.enums;
  let defs =
    let acc = ref [] in
    List.iter
      (function
        | FunctionDecl f when Option.is_some f.fbody ->
            if not (List.exists (fun g -> fn_def_eq g f) !acc) then
              acc := f :: !acc
        | _ -> ())
      prog.declarations;
    (* G5 backstop (validate_program normally resolved these): a
       strong definition replaces a weak one under the plain name. *)
    let has_strong key =
      List.exists
        (fun g ->
          strip_weak_name g.fname = key && not (is_weak_name g.fname))
        !acc
    in
    List.filter
      (fun f ->
        not (is_weak_name f.fname && has_strong (strip_weak_name f.fname)))
      (List.rev !acc)
  in
  let fidx : (string, int) Hashtbl.t = Hashtbl.create 32 in
  let func_ret : (string, ty) Hashtbl.t = Hashtbl.create 32 in
  let seen_defs : (string, fn_def) Hashtbl.t = Hashtbl.create 32 in
  List.iter
    (function
      | FunctionDecl f ->
          let key = strip_weak_name f.fname in
          Hashtbl.replace func_ret key f.fret;
          if Option.is_some f.fbody then begin
            (match Hashtbl.find_opt seen_defs key with
             | Some prev when fn_def_eq prev f -> ()
             | Some prev when is_weak_name prev.fname
                              && not (is_weak_name f.fname) ->
                 (* strong replaces weak (validate_program path) *)
                 Hashtbl.replace seen_defs key f
             | Some _prev when is_weak_name f.fname -> ()
             | Some _ ->
                 fail f.fat ("duplicate function definition " ^ key)
             | None ->
                 Hashtbl.replace seen_defs key f;
                 Hashtbl.add fidx key (Hashtbl.length fidx))
          end
      | _ -> ())
    prog.declarations;
  (* [defs] above is in declaration order; [fidx] indices must match
     it.  Rebuild [fidx] from [defs] when a weak/strong replacement
     changed the winner (indices are otherwise identical). *)
  Hashtbl.clear fidx;
  List.iteri (fun i f -> Hashtbl.replace fidx (strip_weak_name f.fname) i) defs;
  (* frame layout needs sizes; build a provisional context for ty_size.
     Function/global tables are patched in below before any const_eval. *)
  let provisional =
    { prog; structs; enum_consts; funcs = [||]; fidx; func_ret;
      globals = []; gmap = Hashtbl.create 16; externs = Hashtbl.create 16;
      statics = Hashtbl.create 16; compound_temps = Hashtbl.create 16;
      strings = Hashtbl.create 16;
      image = Bytes.empty; heap_start = 0; max_frame = 0; max_args = 1;
      export_fns = []; doom_abi = false; stack_top = stack_top }
  in
  let max_args = ref 1 in
  let see_ty ty = ty_walk (fun t -> match t with Fn (_, ps) -> max_args := max !max_args (List.length ps) | _ -> ()) ty in
  List.iter
    (function
      | FunctionDecl f ->
          see_ty f.fret; List.iter (fun (_, t) -> see_ty t) f.fparams;
          walk_stmt_exprs
            (fun e -> match e.node with Call (_, args) -> max_args := max !max_args (List.length args) | _ -> ())
            (Option.value f.fbody ~default:{ stmt = Block []; at = f.fat })
      | GlobalDecl g -> see_ty g.gty
      | TypedefDecl (_, t, _) -> see_ty t
      | EnumDecl _ -> ())
    prog.declarations;
  List.iter (fun f -> max_args := max !max_args (List.length f.fparams)) defs;
  let funcs =
    Array.of_list
      (List.mapi
         (fun idx fn ->
           let param_offsets_rev = ref [] in
           let off = ref 0 in
           List.iter
             (fun (_, pty) ->
               let sz, al = size_align provisional pty in
               off := align_up !off al;
               param_offsets_rev := !off :: !param_offsets_rev;
               off := !off + sz)
             fn.fparams;
           let decl_offsets : (int, int) Hashtbl.t = Hashtbl.create 32 in
           let decl_tys : (int, ty) Hashtbl.t = Hashtbl.create 32 in
           (match fn.fbody with
            | Some body ->
                walk_all_decls
                  (fun info ->
                    if not info.dis_static && not info.dis_extern
                       && not (Hashtbl.mem decl_offsets info.did) then begin
                      let ty = array_len_of_init provisional info.dat info.dty info.dinit in
                      let sz, al = size_align provisional ty in
                      off := align_up !off al;
                      Hashtbl.replace decl_offsets info.did !off;
                      Hashtbl.replace decl_tys info.did ty;
                      off := !off + sz
                    end)
                  body
            | None -> ());
           let compound_offsets : (int, int) Hashtbl.t = Hashtbl.create 8 in
           let compound_tys : (int, ty) Hashtbl.t = Hashtbl.create 8 in
           (match fn.fbody with
            | Some body ->
                walk_stmt_exprs
                  (fun e ->
                    let collect id ty items =
                      if not (Hashtbl.mem compound_offsets id) then begin
                        let ty =
                          match resolve provisional ty with
                          | Array (el, -1) -> Array (el, init_list_len_for provisional ty items)
                          | t -> t
                        in
                        let sz, al = size_align provisional ty in
                        off := align_up !off al;
                        Hashtbl.replace compound_offsets id !off;
                        Hashtbl.replace compound_tys id ty;
                        off := !off + sz
                      end
                    in
                    match e.node with
                    | CompoundLit (id, ty, items) -> collect id ty items
                    | Cast (ty, { node = InitList items; _ }) ->
                        collect (legacy_compound_id e.at) ty items
                    | _ -> ())
                  body
            | None -> ());
           let pc_offset =
             match fn.fbody with
             | Some body when contains_goto_or_label body ->
                 let o = align_up !off 4 in
                 off := o + 4;
                 Some o
             | _ -> None
           in
           { fi_def = fn; fi_index = idx;
             fi_frame_size = max 8 (align_up !off 8);
             fi_param_offsets = List.rev !param_offsets_rev;
             fi_decl_offsets = decl_offsets; fi_decl_tys = decl_tys;
             fi_compound_offsets = compound_offsets;
             fi_compound_tys = compound_tys;
             fi_pc_offset = pc_offset })
         defs)
  in
  let max_frame =
    Array.fold_left (fun m fi -> max m fi.fi_frame_size) 8 funcs
  in
  (* globals: explicit declarations in order, then static locals *)
  let externs : (string, unit) Hashtbl.t = Hashtbl.create 16 in
  let explicit_all =
    List.filter_map
      (function
        | GlobalDecl g ->
            if g.gextern then (Hashtbl.replace externs (strip_weak_name g.gname) (); None)
            else Some (g.gname,
                       { gi_name = strip_weak_name g.gname; gi_ty = array_len_of_init provisional g.gat g.gty g.ginit;
                         gi_addr = 0; gi_init = g.ginit; gi_const = g.gconst; gi_bss = Option.is_none g.ginit }, None)
        | _ -> None)
      prog.declarations
  in
  (* G5: a strong global definition replaces weak ones of the
     same (stripped) name; weak-only definitions keep the first. *)
  let explicit =
    let strong_names =
      List.filter_map
        (function
         | GlobalDecl g when not g.gextern && not (is_weak_name g.gname) ->
             Some (strip_weak_name g.gname)
         | _ -> None)
        prog.declarations
    in
    let seen_weak : (string, unit) Hashtbl.t = Hashtbl.create 16 in
    List.filter_map
      (fun (orig_name, gi, key) ->
        if is_weak_name orig_name then begin
          if List.mem gi.gi_name strong_names then None
          else if Hashtbl.mem seen_weak gi.gi_name then None
          else begin
            Hashtbl.replace seen_weak gi.gi_name ();
            Some (gi, key)
          end
        end else Some (gi, key))
      explicit_all
  in
  let statics_list =
    List.concat_map
      (fun fi ->
        let acc = ref [] in
        (match fi.fi_def.fbody with
         | Some body ->
             walk_all_decls
               (fun info ->
                 if info.dis_static then
                   acc := ({ gi_name = fi.fi_def.fname ^ "#" ^ info.dname;
                             gi_ty = array_len_of_init provisional info.dat info.dty info.dinit;
                             gi_addr = 0; gi_init = info.dinit;
                             gi_const = info.dis_const;
                             gi_bss = Option.is_none info.dinit },
                           Some (fi.fi_index, info.did)) :: !acc)
               body
         | None -> ());
        List.rev !acc)
      (Array.to_list funcs)
  in
  let all_globals = explicit @ statics_list in
  let offset = ref image_base in
  let data_end = ref image_base in
  let globals_with_addrs =
    List.map
      (fun (g, static_key) ->
        let al = ty_align provisional g.gi_ty in
        offset := align_up !offset al;
        let addr = !offset in
        offset := addr + ty_size provisional g.gi_ty;
        if not g.gi_bss then data_end := max !data_end !offset;
        ({ g with gi_addr = addr }, static_key))
      all_globals
  in
  let globals = List.map fst globals_with_addrs in
  let gmap : (string, global_info) Hashtbl.t = Hashtbl.create 32 in
  List.iter (fun g -> Hashtbl.replace gmap g.gi_name g) globals;
  let statics : (int * int, int) Hashtbl.t = Hashtbl.create 16 in
  List.iter
    (fun (g, key) ->
      match key with
      | Some k -> Hashtbl.replace statics k g.gi_addr
      | None -> ())
    globals_with_addrs;
  (* file-scope compound literals (address-taken in global
     initializers): image-backed temps initialized below.  Direct
     aggregate global initializers write into their own storage and
     do not need the temp, but allocating it uniformly is harmless
     and keeps [&]compound constant evaluation simple. *)
  let compound_temps : (int, int * ty) Hashtbl.t = Hashtbl.create 8 in
  let compound_temp_inits : (int * ty * (string option * expr) list * Loc.t) list ref =
    ref []
  in
  List.iter
    (fun g ->
      Option.iter
        (fun init ->
          walk_expr
            (fun e ->
              let collect id ty items =
                if not (Hashtbl.mem compound_temps id) then begin
                  let ty =
                    match resolve provisional ty with
                    | Array (el, -1) -> Array (el, init_list_len_for provisional ty items)
                    | t -> t
                  in
                  let al = ty_align provisional ty in
                  offset := align_up !offset al;
                  let addr = !offset in
                  offset := addr + ty_size provisional ty;
                  data_end := max !data_end !offset;
                  Hashtbl.replace compound_temps id (addr, ty);
                  compound_temp_inits := (addr, ty, items, e.at) :: !compound_temp_inits
                end
              in
              match e.node with
              | CompoundLit (id, ty, items) -> collect id ty items
              | Cast (ty, { node = InitList items; _ }) ->
                  collect (legacy_compound_id e.at) ty items
              | _ -> ())
            init)
        g.gi_init)
    globals;
  (* string literals in scan order *)
  let strings : (string, int) Hashtbl.t = Hashtbl.create 32 in
  let alloc_string s =
    if not (Hashtbl.mem strings s) then begin
      Hashtbl.replace strings s !offset;
      offset := !offset + String.length s + 1;
      data_end := max !data_end !offset
    end
  in
  let scan_exprs e = walk_expr (fun x -> match x.node with StringLit s -> alloc_string s | _ -> ()) e in
  List.iter (fun g -> Option.iter scan_exprs g.gi_init) globals;
  Array.iter
    (fun fi ->
      (match fi.fi_def.fbody with
       | Some body ->
           walk_stmt_exprs (fun x -> match x.node with StringLit s -> alloc_string s | _ -> ()) body
       | None -> ()))
    funcs;
  let image_len = !data_end - image_base in
  (* doom-host ABI layout: the guest's own allocator owns the fixed
     range [0x100000, 0xF00000) and the host places the WAD at
     16 MiB in a 64 MiB linear memory. When the doom_guest_* exports
     are present, the static image must end below the guest heap, the
     backend bump heap starts above it (below the WAD slot), and the
     shadow stack grows down from just under 64 MiB. *)
  let doom_abi =
    List.for_all (fun n -> Hashtbl.mem fidx n)
      [ "doom_guest_init"; "doom_guest_tick"; "doom_guest_fb_ptr" ]
  in
  (* G4: the doom guest heap base slides up past a >1 MiB static+BSS
     image (64 KiB aligned) instead of rejecting it; images that fit
     below 0x100000 keep the exact legacy PureDOOM layout.  The
     backend bump heap keeps its legacy 0xF00000 start unless the
     image itself ends above it.  An explicit [UPLCC_V2_MEM_SIZE]
     (bytes, set by [uplcc --mem-size]) puts the shadow stack top at
     the top of that linear memory; otherwise the default top scales
     up above the image when needed. *)
  let mem_size_env =
    match Sys.getenv_opt "UPLCC_V2_MEM_SIZE" with
    | Some s -> (try Some (int_of_string s) with _ -> None)
    | None -> None
  in
  let doom_heap_base =
    if !offset <= 0x100000 then 0x100000 else align_up !offset 65536
  in
  let heap_start =
    if doom_abi then max (align_up !offset 8) (max 0xF00000 doom_heap_base)
    else align_up !offset 8
  in
  let default_top = if doom_abi then 0x3FF0000 else stack_top in
  let requested_top =
    match mem_size_env with
    | Some ms when ms > 65536 -> ms - 65536
    | _ -> default_top
  in
  let host_stack_top =
    if heap_start + 1024 * 1024 <= requested_top then requested_top
    else align_up (heap_start + 1024 * 1024) 65536
  in
  if host_stack_top <= heap_start then
    fail_unreach "linear-memory image overlaps the shadow stack region";
  let export_fns =
    List.filter_map
      (fun fi -> if fi.fi_def.fexport_loop then Some fi.fi_index else None)
      (Array.to_list funcs)
  in
  let ctx0 =
    { prog; structs; enum_consts; funcs; fidx; func_ret; globals; gmap;
      externs; statics; compound_temps; strings; image = Bytes.empty; heap_start;
      max_frame; max_args = !max_args; export_fns;
      doom_abi; stack_top = host_stack_top }
  in
  let image = Bytes.make image_len '\x00' in
  List.iter
    (fun (addr, ty, items, at) ->
      write_image_init ctx0 image addr ty { node = InitList items; at })
    !compound_temp_inits;
  List.iter
    (fun g ->
      (match g.gi_init with
       | Some init -> write_image_init ctx0 image g.gi_addr g.gi_ty init
       | None -> ()))
    globals;
  Hashtbl.iter
    (fun s addr ->
      String.iteri (fun i c -> Bytes.set image (addr - image_base + i) c) s;
      Bytes.set image (addr - image_base + String.length s) '\x00')
    strings;
  { ctx0 with image }

let term_node_count t =
  let count = ref 0 in
  let stack = ref [ t ] in
  while !stack <> [] do
    let cur = List.hd !stack in
    stack := List.tl !stack;
    incr count;
    match cur with
    | U.TLocated (_, x) -> stack := x :: !stack
    | U.Apply (a, b) -> stack := a :: b :: !stack
    | U.Lambda (_, a) -> stack := a :: !stack
    | U.Delay a | U.Force a -> stack := a :: !stack
    | U.Constr (_, fs) -> stack := fs @ !stack
    | U.Case (s, bs) -> stack := s :: bs @ !stack
    | U.Var _ | U.Constant _ | U.Builtin _ | U.Error -> ()
  done;
  !count

let build_program_term pctx =
  let n = Array.length pctx.funcs in
  if n = 0 then fail_unreach "no function definitions in the uplcrane-v2 program";
  let table_name = fresh "table" in
  let trace = Sys.getenv_opt "UPLCC_V2_TRACE" <> None in
  let fn_terms =
    List.init n (fun i ->
      let t = gen_function pctx table_name i in
      if trace then
        prerr_endline
          (Printf.sprintf "fn %d %s nodes=%d" i pctx.funcs.(i).fi_def.fname
             (term_node_count t));
      t)
  in
  let fn_terms =
    let span = table_span n in
    let dummy = U.Lambda (fresh "dummyfn", U.Error) in
    fn_terms @ List.init (span - n) (fun _ -> dummy)
  in
  let rec build_tree = function
    | [ x ] -> x
    | xs ->
        let rec chunks acc = function
          | [] -> List.rev acc
          | l ->
              let rec take k acc = function
                | [] -> (List.rev acc, [])
                | y :: tl when k <= 0 -> (List.rev acc, y :: tl)
                | y :: tl -> take (k - 1) (y :: acc) tl
              in
              let (c, rest) = take table_arity [] l in
              chunks (U.Constr (0, c) :: acc) rest
        in
        build_tree (chunks [] xs)
  in
  let dummy_ctx =
    { pctx; fb = fresh "dummyfb"; table = table_name; fret = i32_ty;
      cur_fn = 0; env = []; break_h = None; continue_h = None;
      return_h = (fun x -> x) }
  in
  (* doom-host exports: Constr 0 [init_fn, tick_fn, fb_info_fn] where
     init takes Constr 0 [wad_ptr, wad_len], tick takes one integer,
     and fb_info(unit) returns Constr 0 [fb_ptr, gametic]. *)
  let call_export idx arg_terms =
    let fi = pctx.funcs.(idx) in
    let fb_c = cint_i (pctx.stack_top - fi.fi_frame_size) in
    let padn = max 0 (pctx.max_args - List.length arg_terms) in
    let args =
      var table_name :: fb_c :: (arg_terms @ List.init padn (fun _ -> czero))
    in
    extract_result (dispatch_const dummy_ctx (var table_name) 0 (table_span n) idx args)
  in
  let doom_result () =
    let init_idx = Hashtbl.find pctx.fidx "doom_guest_init" in
    let tick_idx = Hashtbl.find pctx.fidx "doom_guest_tick" in
    let fb_idx = Hashtbl.find pctx.fidx "doom_guest_fb_ptr" in
    let arg = fresh "expin" and wp = fresh "expwad" and wl = fresh "expwlen" in
    let init_wrap =
      U.Lambda
        ( arg,
          U.Case
            ( var arg,
              [ U.Lambda (wp, U.Lambda (wl, call_export init_idx [ var wp; var wl ])) ] ) )
    in
    let tic = fresh "exptic" in
    let tick_wrap = U.Lambda (tic, call_export tick_idx [ var tic ]) in
    let unit_v = fresh "expunit" in
    let gametic_term =
      match Hashtbl.find_opt pctx.fidx "doom_guest_gametic" with
      | Some gi -> call_export gi []
      | None ->
          (match Hashtbl.find_opt pctx.gmap "gametic" with
           | Some g -> capp U.MemLoadI32 [ cint_i g.gi_addr ]
           | None -> czero)
    in
    let fb_wrap =
      U.Lambda
        ( unit_v,
          bind (call_export fb_idx []) (fun fbp ->
            bind gametic_term (fun gt -> U.Constr (0, [ fbp; gt ]))) )
    in
    (* Optional extended SNES/interactive exports, mirroring
       wasm2uplc's entry builder slot-for-slot: 3=key_down(key),
       4=key_up(key) (void, sequenced to unit), 5=sound_ptr()
       (result returned directly), 6=init_net(ptr, len, cfg)
       (void, sequenced to unit), 7=net_tick(tic, p1, p2)
       (frame-count result returned directly).  Slots 3-5 are
       emitted (integer 0 when absent) iff any extended export is
       defined, and slots 6-7 likewise iff a net export is defined,
       so guests without extended exports keep the exact legacy
       3-field entry.  Seeding (image/heap) already ran once at
       entry evaluation above, so init_net needs no re-seeding. *)
    let opt_wrap name make =
      match Hashtbl.find_opt pctx.fidx name with
      | Some idx -> Some (make idx)
      | None -> None
    in
    let key_wrap name tag =
      opt_wrap name (fun idx ->
        let k = fresh tag in
        U.Lambda (k, seq (call_export idx [ var k ]) cunit))
    in
    let key_down_wrap = key_wrap "doom_guest_key_down" "expkeydown" in
    let key_up_wrap = key_wrap "doom_guest_key_up" "expkeyup" in
    let sound_ptr_wrap =
      opt_wrap "doom_guest_sound_ptr" (fun idx ->
        let u = fresh "expsound" in
        U.Lambda (u, call_export idx []))
    in
    let init_net_wrap =
      opt_wrap "doom_guest_init_net" (fun idx ->
        let p = fresh "expnetptr" and l = fresh "expnetlen" and g = fresh "expnetcfg" in
        U.Lambda
          ( p,
            U.Lambda
              ( l, U.Lambda (g, seq (call_export idx [ var p; var l; var g ]) cunit)) ))
    in
    let net_tick_wrap =
      opt_wrap "doom_guest_net_tick" (fun idx ->
        let t = fresh "expnettick" and a = fresh "expnetp1" and b = fresh "expnetp2" in
        U.Lambda
          ( t, U.Lambda (a, U.Lambda (b, call_export idx [ var t; var a; var b ]))) )
    in
    let has_ext =
      match key_down_wrap, key_up_wrap, sound_ptr_wrap, init_net_wrap, net_tick_wrap with
      | None, None, None, None, None -> false
      | _ -> true
    in
    let or_zero = function Some w -> w | None -> czero in
    let fields =
      if not has_ext then [ init_wrap; tick_wrap; fb_wrap ]
      else begin
        let ext = [ or_zero key_down_wrap; or_zero key_up_wrap; or_zero sound_ptr_wrap ] in
        match init_net_wrap, net_tick_wrap with
        | None, None -> init_wrap :: tick_wrap :: fb_wrap :: ext
        | _ ->
            init_wrap :: tick_wrap :: fb_wrap :: ext
            @ [ or_zero init_net_wrap; or_zero net_tick_wrap ]
      end
    in
    U.Constr (0, fields)
  in
  let result =
    if pctx.doom_abi then doom_result ()
    else if pctx.export_fns <> [] then begin
      if List.length pctx.export_fns <> 3 then
        fail_unreach "[[uplcrane::export_loop]] requires exactly three exported functions (init, tick, fb_info)";
      (* G7: forward the host arguments into the dispatched function
         (init receives the host [Constr 0 [ptr, len]], tick the frame
         integer) instead of dispatching with all-zero user args, and
         lower a struct-by-value fb_info return to the host
         [Constr 0 [field0, field1, ...]] contract. *)
      let call_export_fwd idx arg_terms =
        let fi = pctx.funcs.(idx) in
        let fb_c = cint_i (pctx.stack_top - fi.fi_frame_size) in
        let padn = max 0 (pctx.max_args - List.length arg_terms) in
        let args =
          var table_name :: fb_c :: (arg_terms @ List.init padn (fun _ -> czero))
        in
        extract_result (dispatch_const dummy_ctx (var table_name) 0 (table_span n) idx args)
      in
      let fwd_wrap idx =
        let fi = pctx.funcs.(idx) in
        match List.length fi.fi_def.fparams with
        | 0 ->
            let u = fresh "expu" in
            U.Lambda (u, call_export_fwd idx [])
        | 1 ->
            let v = fresh "expv" in
            U.Lambda (v, call_export_fwd idx [ var v ])
        | nparams ->
            let arg = fresh "exparg" in
            let pvars = List.init nparams (fun _ -> fresh "expf") in
            let rec nest = function
              | [] -> call_export_fwd idx (List.map var pvars)
              | v :: tl -> U.Lambda (v, nest tl)
            in
            U.Lambda (arg, U.Case (var arg, [ nest pvars ]))
      in
      let fb_wrap idx =
        let fi = pctx.funcs.(idx) in
        let u = fresh "expfbunit" in
        let rt = resolve pctx fi.fi_def.fret in
        let fb_result res =
          match rt with
          | Struct _ | Union _ ->
              (match struct_layout_of pctx rt with
               | None -> U.Constr (0, [ res ])
               | Some (fields0, _, _) ->
                   let fields =
                     List.filter
                       (fun (nm, _, _) -> not (bf_is_padding_layout nm))
                       fields0
                   in
                   let terms =
                     List.map
                       (fun (nm, fty, off) ->
                         match bf_layout_parse nm with
                         | Some _ -> cint_i 0
                         | None ->
                             (match resolve pctx fty with
                              | Struct _ | Union _ | Array _ ->
                                  add_int res (cint_i off)
                              | _ ->
                                  load_term dummy_ctx
                                    (add_int res (cint_i off)) fty))
                       fields
                   in
                   (match terms with
                    | [] -> U.Constr (0, [ res ])
                    | ts -> U.Constr (0, ts)))
          | _ -> U.Constr (0, [ res ])
        in
        U.Lambda (u, bind (call_export_fwd idx []) (fun res -> fb_result res))
      in
      let init_idx, tick_idx, fb_idx =
        match pctx.export_fns with
        | [ a; b; c ] -> (a, b, c)
        | _ -> fail_unreach "export_loop arity"
      in
      U.Constr (0, [ fwd_wrap init_idx; fwd_wrap tick_idx; fb_wrap fb_idx ])
    end else begin
      (match Hashtbl.find_opt pctx.fidx "main" with
       | None ->
           fail_unreach "no main function and no [[uplcrane::export_loop]] exports in the uplcrane-v2 program"
       | Some idx ->
           let fi = pctx.funcs.(idx) in
           let fb_c = cint_i (pctx.stack_top - fi.fi_frame_size) in
           let args = var table_name :: fb_c :: List.init pctx.max_args (fun _ -> czero) in
           extract_result (dispatch_const dummy_ctx (var table_name) 0 (table_span n) idx args))
    end
  in
  let with_heap =
    seq (capp U.MemStore32 [ cint_i heap_ptr_addr; cint_i pctx.heap_start ]) result
  in
  let with_image =
    if Bytes.length pctx.image = 0 then with_heap
    else
      seq (capp U.MemInit [ cint_i image_base; U.Constant (U.ByteString pctx.image) ]) with_heap
  in
  U.mk_program ~version:(1, 1, 0)
    (U.Apply (U.Lambda (table_name, with_image), build_tree fn_terms))

let parse_source ~filename ?include_dirs ?tu_prefix source =
  Uplc_c_v2_parse.parse ~filename ?include_dirs ?tu_prefix source

let compile_program ?config prog0 =
  let config =
    let base =
      match config with
      | Some c -> c
      | None -> Cabol_backend.Backend_config.default ()
    in
    { base with
      Cabol_backend.Backend_config.target = Cabol_backend.Backend_config.Uplcrane_v2;
      entry_mode = Cabol_backend.Backend_config.Main_zero }
  in
  fresh_counter := 0;
  try
    (* R1-B6: validate (and weak-resolve) the original declarations
       before the optimizer gets a chance to inline/eliminate. *)
    let prog0 = validate_program prog0 in
    let prog0 = dedupe_identical_function_defs prog0 in
    let prog =
      try Uplc_c_v2_opt.optimize_program prog0 with _ -> prog0
    in
    let pctx = build_pctx prog in
    let program = build_program_term pctx in
    let text =
      Cabol_uplc.Uplc_pp.string_of_program_gated ~allow_uplcrane_v2:true
        ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:true program
    in
    let arts : Cabol_backend.Backend_artifacts.t =
      { uplc_program = program;
        uplc_text = text;
        uplc_compact_text = None;
        source_map_v3 = None;
        structural_report =
          { Cabol_backend.Backend_artifacts.pre_opt_ok = true;
            post_opt_ok = true;
            messages = [ "uplcrane-v2 direct backend: no Cardano_ir/CPS/optimize pass" ] };
        build_fingerprint =
          Digest.string text |> Digest.to_hex;
        residual_mode = None;
        effective_optimization = config.optimization;
        script_params_info = None }
    in
    { Cabol_backend.Compile.artifacts = Some arts; diagnostics = [] }
  with V2Error d ->
    { Cabol_backend.Compile.artifacts = None; diagnostics = [ d ] }

let compile_source_with ?config ~filename ?include_dirs source =
  match parse_source ~filename ?include_dirs source with
  | Error d -> { Cabol_backend.Compile.artifacts = None; diagnostics = [ d ] }
  | Ok prog0 -> compile_program ?config prog0

let compile_source ~filename ?include_dirs source =
  compile_source_with ~filename ?include_dirs source
