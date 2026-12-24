(** Foreign C FFI substrate. See [foreign_ffi.mli]. *)

open Cabol_uplc.Uplc_ast

type ffi_ty =
  | Ffi_void
  | Ffi_bool
  | Ffi_i8
  | Ffi_u8
  | Ffi_i16
  | Ffi_u16
  | Ffi_i32
  | Ffi_u32
  | Ffi_i64
  | Ffi_u64
  | Ffi_size_t
  | Ffi_f32 (** IEEE bits carried as Integer Data (uplcrane [F]). *)
  | Ffi_f64 (** IEEE bits carried as Integer Data (uplcrane [D]). *)
  | Ffi_f32_int (** Integer value converted to f32 (uplcrane [f]). *)
  | Ffi_f64_int (** Integer value converted to f64 (uplcrane [d]). *)
  | Ffi_ptr
  | Ffi_cstr
  | Ffi_nullable_cstr
  | Ffi_struct of string * ffi_ty list
  | Ffi_fn_ptr

let string_of_ffi_ty = function
  | Ffi_void -> "void"
  | Ffi_bool -> "bool"
  | Ffi_i8 -> "i8"
  | Ffi_u8 -> "u8"
  | Ffi_i16 -> "i16"
  | Ffi_u16 -> "u16"
  | Ffi_i32 -> "i32"
  | Ffi_u32 -> "u32"
  | Ffi_i64 -> "i64"
  | Ffi_u64 -> "u64"
  | Ffi_size_t -> "size_t"
  | Ffi_f32 -> "f32"
  | Ffi_f64 -> "f64"
  | Ffi_f32_int -> "f32_int"
  | Ffi_f64_int -> "f64_int"
  | Ffi_ptr -> "ptr"
  | Ffi_cstr -> "cstr"
  | Ffi_nullable_cstr -> "nullable_cstr"
  | Ffi_struct (name, _) -> "struct " ^ name
  | Ffi_fn_ptr -> "fn_ptr"

type cif = {
  cif_args : ffi_ty list;
  cif_fixed : int;
  cif_variadic : bool;
  cif_ret : ffi_ty;
}

type abi_error = { code : string; message : string }

let string_of_abi_error e =
  Printf.sprintf "%s: %s" e.code e.message

let err code message = Stdlib.Error { code; message }

(* CIF codes reconciled against uplcrane [src/ffi.rs] [parse_one_type]:
   v,b,c,h,H,i,u,l,L,z,p,s,S,f,F,d,D,{...}. Note uplcrane has no bool
   code: [b] is U8, and [_Bool] shares its 1-byte layout, so [Ffi_bool]
   also encodes as [b] (parsing [b] yields [Ffi_u8]). [F]/[D] carry raw
   IEEE bits as Integer Data; [f]/[d] convert an Integer value. *)
let cif_char_of_ty = function
  | Ffi_void -> Some 'v'
  | Ffi_bool | Ffi_u8 -> Some 'b'
  | Ffi_i32 -> Some 'i'
  | Ffi_u32 -> Some 'u'
  | Ffi_i64 -> Some 'l'
  | Ffi_cstr -> Some 's'
  | Ffi_nullable_cstr -> Some 'S'
  | Ffi_ptr -> Some 'p'
  | Ffi_f32 -> Some 'F'
  | Ffi_f64 -> Some 'D'
  | Ffi_f32_int -> Some 'f'
  | Ffi_f64_int -> Some 'd'
  | Ffi_i8 -> Some 'c'
  | Ffi_i16 -> Some 'h'
  | Ffi_u16 -> Some 'H'
  | Ffi_u64 -> Some 'L'
  | Ffi_size_t -> Some 'z'
  | Ffi_struct _ | Ffi_fn_ptr -> None

let ty_of_cif_char = function
  | 'v' -> Some Ffi_void
  | 'b' -> Some Ffi_u8
  | 'i' -> Some Ffi_i32
  | 'u' -> Some Ffi_u32
  | 'l' -> Some Ffi_i64
  | 's' -> Some Ffi_cstr
  | 'S' -> Some Ffi_nullable_cstr
  | 'p' -> Some Ffi_ptr
  | 'F' -> Some Ffi_f32
  | 'D' -> Some Ffi_f64
  | 'f' -> Some Ffi_f32_int
  | 'd' -> Some Ffi_f64_int
  | 'c' -> Some Ffi_i8
  | 'h' -> Some Ffi_i16
  | 'H' -> Some Ffi_u16
  | 'L' -> Some Ffi_u64
  | 'z' -> Some Ffi_size_t
  | _ -> None

let rec string_of_ty_cif ty =
  match cif_char_of_ty ty with
  | Some ch -> String.make 1 ch
  | None -> (
      match ty with
      | Ffi_struct (_, fields) ->
          (* Name is documentation only; uplcrane struct codes are anonymous. *)
          "{" ^ String.concat "" (List.map string_of_ty_cif fields) ^ "}"
      | _ -> "?")

let string_of_cif c =
  let arg_strs = List.map string_of_ty_cif c.cif_args in
  let args =
    if c.cif_variadic then
      let fixed =
        List.filteri (fun i _ -> i < c.cif_fixed) arg_strs
      in
      let rest =
        List.filteri (fun i _ -> i >= c.cif_fixed) arg_strs
      in
      String.concat "" fixed ^ "|" ^ String.concat "" rest
    else String.concat "" arg_strs
  in
  args ^ "->" ^ string_of_ty_cif c.cif_ret

let parse_cif s =
  let fail msg = err "FFI-E4002" (Printf.sprintf "invalid CIF %S: %s" s msg) in
  let arrow = try String.index s '-' with Not_found -> -1 in
  if arrow < 0 || arrow + 1 >= String.length s || s.[arrow + 1] <> '>' then
    fail "expected '<args>-><ret>'"
  else
    let args_s = String.sub s 0 arrow in
    let ret_s = String.sub s (arrow + 2) (String.length s - arrow - 2) in
    (* Type-token parser over one side: single codes plus nested
       [{...}] struct codes, mirroring uplcrane [parse_type_list]. *)
    let parse_ty_list side =
      let n = String.length side in
      let rec list stop_at_brace i acc =
        if i >= n then
          if stop_at_brace then Stdlib.Error '}' else Ok (List.rev acc, i)
        else if stop_at_brace && side.[i] = '}' then Ok (List.rev acc, i + 1)
        else if side.[i] = ' ' || side.[i] = '\t' || side.[i] = ',' then
          list stop_at_brace (i + 1) acc
        else
          (match one i with
           | Ok (t, j) -> list stop_at_brace j (t :: acc)
           | Stdlib.Error _ as e -> e)
      and one i =
        if side.[i] = '{' then
          (match list true (i + 1) [] with
           | Ok (fields, j) -> Ok (Ffi_struct ("", fields), j)
           | Stdlib.Error _ as e -> e)
        else
          (match ty_of_cif_char side.[i] with
           | Some t -> Ok (t, i + 1)
           | None -> Stdlib.Error side.[i])
      in
      list false 0 []
    in
    let parse_side side =
      match parse_ty_list side with
      | Ok (tys, _) -> Ok tys
      | Stdlib.Error ch -> Stdlib.Error ch
    in
    (match parse_side ret_s with
     | Stdlib.Error _ -> fail "unknown return type code"
     | Ok [ ret ] -> (
         match String.split_on_char '|' args_s with
         | [ fixed_s ] | [ fixed_s; "" ] -> (
             match parse_side fixed_s with
             | Ok fixed ->
                 Ok
                   {
                     cif_args = fixed;
                     cif_fixed = List.length fixed;
                     cif_variadic = false;
                     cif_ret = ret;
                   }
             | Stdlib.Error ch ->
                 fail
                   (Printf.sprintf "unknown argument type code %C" ch))
         | [ fixed_s; var_s ] -> (
             match (parse_side fixed_s, parse_side var_s) with
             | Ok fixed, Ok variadic ->
                 Ok
                   {
                     cif_args = fixed @ variadic;
                     cif_fixed = List.length fixed;
                     cif_variadic = variadic <> [];
                     cif_ret = ret;
                   }
             | Stdlib.Error ch, _ | _, Stdlib.Error ch ->
                 fail
                   (Printf.sprintf "unknown argument type code %C" ch))
         | _ -> fail "multiple '|' variadic boundaries")
     | Ok _ -> fail "return type must be exactly one code")

let check_target target =
  match target with
  | Backend_config.Uplcrane_v1 | Backend_config.Uplcrane_v1_ext
  | Backend_config.Uplcrane_v2 ->
      Ok ()
  | _ ->
      err "FFI-E4001"
        (Printf.sprintf
           "foreign primitive requires UPLCRANE-V1 / UPLCRANE-V1-EXT \\
            target (got %s)"
           (Backend_config.string_of_target target))

let rec flatten_tys = function
  | Ffi_struct (_, fields) -> List.concat_map flatten_tys fields
  | t -> [ t ]

let validate_cif target c =
  match check_target target with
  | Stdlib.Error _ as e -> e
  | Ok () ->
      let tys = List.concat_map flatten_tys (c.cif_args @ [ c.cif_ret ]) in
      if List.exists (fun t -> t = Ffi_fn_ptr) tys then
        err "FFI-E4006"
          "C callbacks / function-pointer parameters are rejected \\
           (ffi_closure is unsupported)"
      else if c.cif_variadic && not (Backend_config.allows_uplcrane_ext target) then
        err "FFI-E4005"
          "variadic C functions are rejected on Uplcrane_v1; use the '|' \\
           boundary on Uplcrane_v1_ext"
      else if
        not (Backend_config.allows_uplcrane_ext target)
        && List.exists
             (function
               | Ffi_i8 | Ffi_i16 | Ffi_u16 | Ffi_u64 | Ffi_size_t -> true
               | _ -> false)
             tys
      then
        err "FFI-E4007"
          "unsupported scalar CIF width(s) on Uplcrane_v1 (int8_t, \\
           int16_t, uint16_t, uint64_t, size_t, long); use \\
           int32_t/uint32_t/int64_t/uint8_t or target uplcrane-v1-ext"
      else Ok ()

let allows_builtin target b =
  match target with
  | Backend_config.Uplcrane_v2 -> true
  | Backend_config.Uplcrane_v1_ext -> not (is_uplcrane_v2_builtin b)
  | Backend_config.Uplcrane_v1 ->
      not (is_uplcrane_ext_builtin b) && not (is_uplcrane_v2_builtin b)
  | Backend_config.Cardano_uplc_v1 | Backend_config.Cardano_uplc_v2
  | Backend_config.Cardano_uplc_v3 ->
      not (is_ffi_builtin b)

let gate_for_target target =
  match target with
  | Backend_config.Uplcrane_v1_ext | Backend_config.Uplcrane_v2 ->
      (true, true)
  | Backend_config.Uplcrane_v1 -> (true, false)
  | _ -> (false, false)

let gate_for_target_v2 target = Backend_config.allows_uplcrane_v2 target

let target_rejection target term =
  let rec walk = function
    | TLocated (_, t) -> walk t
    | Builtin b ->
        if allows_builtin target b then None
        else
          Some
            (Printf.sprintf
               "FFI-E4001 (BE-FFI-TARGET): uplcrane builtin %s is not \\
                available on target %s"
               (string_of_builtin b)
               (Backend_config.string_of_target target))
    | Apply (f, x) -> (match walk f with Some _ as r -> r | None -> walk x)
    | Lambda (_, body) | Delay body | Force body -> walk body
    | Constr (_, fields) ->
        List.find_map walk fields
    | Case (s, branches) -> (
        match walk s with
        | Some _ as r -> r
        | None -> List.find_map walk branches)
    | Var _ | Constant _ | Error -> None
  in
  walk term

type extern_decl = { lib : string; symbol : string; cif : cif }

let hoisted_symbols reachable decls =
  (* Reachability and dedup key on [(lib, symbol)]: two libraries may
     export the same C symbol name, and keying on the symbol alone
     dropped the second library's declaration, leaving its call-site
     variable free in the emitted UPLC (wave-5A 3a). *)
  let seen = Hashtbl.create 16 in
  List.filter
    (fun d ->
      let key = (d.lib, d.symbol) in
      List.mem key reachable
      && not (Hashtbl.mem seen key)
      && (Hashtbl.replace seen key (); true))
    decls

let sanitize s =
  String.map
    (fun c ->
      if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9') || c = '_'
      then c
      else '_')
    s

let prologue_bindings decls =
  let handles : (string, name) Hashtbl.t = Hashtbl.create 8 in
  let handle_of lib =
    match Hashtbl.find_opt handles lib with
    | Some h -> h
    | None ->
        let h = fresh_name ("ffi_handle_" ^ sanitize lib) in
        Hashtbl.replace handles lib h;
        h
  in
  let bindings = ref [] in
  List.iter
    (fun d ->
      let h = handle_of d.lib in
      if List.for_all (fun (n, _) -> n <> h) !bindings then
        bindings :=
          (h, apply_builtin FfiOpen [ mk_string d.lib ]) :: !bindings;
      bindings :=
        ( fresh_name ("ffi_sym_" ^ sanitize d.symbol),
          apply_builtin FfiSym [ Var h; mk_string d.symbol ] )
        :: !bindings)
    decls;
  List.rev !bindings

let prologue_bindings_named named decls =
  let handles : (string, name) Hashtbl.t = Hashtbl.create 8 in
  let handle_of lib =
    match Hashtbl.find_opt handles lib with
    | Some h -> h
    | None ->
        let h = fresh_name ("ffi_handle_" ^ sanitize lib) in
        Hashtbl.replace handles lib h;
        h
  in
  let bindings = ref [] in
  List.iter
    (fun d ->
      let h = handle_of d.lib in
      if List.for_all (fun (n, _) -> n <> h) !bindings then
        bindings :=
          (h, apply_builtin FfiOpen [ mk_string d.lib ]) :: !bindings;
      (* Keyed by [(lib, symbol)]; every distinct caller name for the
         same key gets its own binding so no call-site alias is left
         free (wave-5A 3a). The handle is bound once per library. *)
      let syms =
        let names =
          List.filter_map
            (fun (k, n) -> if k = (d.lib, d.symbol) then Some n else None)
            named
        in
        match names with
        | [] -> [ fresh_name ("ffi_sym_" ^ sanitize d.symbol) ]
        | _ -> names
      in
      List.iter
        (fun sym ->
          bindings :=
            (sym, apply_builtin FfiSym [ Var h; mk_string d.symbol ])
            :: !bindings)
        syms)
    decls;
  List.rev !bindings

let data_list_term elems =
  let nil =
    (* [mkNilData] has force-count 0 in uplcrane (no type variable);
       forcing it is a runtime type error. *)
    Apply (Builtin MkNilData, mk_unit)
  in
  List.fold_right
    (fun e acc -> Apply (Apply (Force (Builtin MkCons), e), acc))
    elems nil

let ffi_call_term handle_name cif args =
  apply_builtin FfiCall
    [
      Var handle_name;
      mk_string (string_of_cif cif);
      (* Live uplcrane expects a raw [List Data] value here (its
         FfiCall handler reads a heap list), not a [listData]-wrapped
         Data value. *)
      data_list_term args;
    ]

type field_spec = { f_name : string; f_ty : ffi_ty }

let rec size_align_of_ty = function
  | Ffi_void | Ffi_fn_ptr -> (0, 1)
  | Ffi_bool | Ffi_i8 | Ffi_u8 -> (1, 1)
  | Ffi_i16 | Ffi_u16 -> (2, 2)
  | Ffi_i32 | Ffi_u32 | Ffi_f32 | Ffi_f32_int -> (4, 4)
  | Ffi_i64 | Ffi_u64 | Ffi_f64 | Ffi_f64_int | Ffi_ptr | Ffi_size_t -> (8, 8)
  | Ffi_cstr | Ffi_nullable_cstr -> (8, 8)
  | Ffi_struct (_, fields) ->
      let _, total = struct_layout_of_fields fields in
      (total, 8)

and struct_layout_of_fields fields =
  let align_up n a = ((n + a - 1) / a) * a in
  let rec go off max_align acc = function
    | [] -> (List.rev acc, align_up off max_align)
    | f :: rest ->
        let size, align = size_align_of_ty f in
        let off = align_up off align in
        go (off + size) (max max_align align) ((off, size) :: acc) rest
  in
  go 0 1 [] fields

let struct_layout fields =
  let specs =
    List.map
      (fun f -> { f_name = f.f_name; f_ty = f.f_ty })
      fields
  in
  let tys = List.map (fun f -> f.f_ty) specs in
  struct_layout_of_fields tys

let int_term n = Constant (Integer (Z.of_int n))

let sign_extend bits v_term =
  let range = Z.shift_left Z.one bits in
  let half = Z.shift_left Z.one (bits - 1) in
  let cond =
    apply_builtin LessThanInteger [ v_term; Constant (Integer half) ]
  in
  let sub =
    apply_builtin SubtractInteger [ v_term; Constant (Integer range) ]
  in
  (* IfThenElse takes 1 force for its type variable; branches are
     delays evaluated only when chosen, and the delayed result is
     forced so the field value is a plain Integer. *)
  Force
    (Apply
       ( Apply
           ( Apply (Force (Builtin IfThenElse), cond), Delay v_term ),
         Delay sub ))

let extract_field_term fields name data_term =
  let layout, _total = struct_layout fields in
  let idx =
    let rec find i = function
      | [] -> None
      | f :: rest -> if f.f_name = name then Some i else find (i + 1) rest
    in
    find 0 fields
  in
  let field, (offset, size) =
    match (idx, List.nth_opt layout) with
    | Some i, _ -> (List.nth fields i, List.nth layout i)
    | None, _ ->
        invalid_arg
          (Printf.sprintf "extract_field_term: unknown field %S" name)
  in
  let bytes =
    apply_builtin UnBData [ data_term ]
    |> fun bs ->
      apply_builtin SliceByteString [ int_term offset; int_term size; bs ]
  in
  let unsigned =
    apply_builtin ByteStringToInteger [ mk_bool false; bytes ]
  in
  match field.f_ty with
  | Ffi_u8 ->
      (* indexByteString of the single sliced byte. *)
      apply_builtin IndexByteString [ bytes; int_term 0 ]
  | Ffi_i8 -> sign_extend 8 unsigned
  | Ffi_i16 -> sign_extend 16 unsigned
  | Ffi_i32 | Ffi_f32 | Ffi_f32_int -> sign_extend 32 unsigned
  | Ffi_i64 | Ffi_f64 | Ffi_f64_int -> sign_extend 64 unsigned
  | Ffi_u16 | Ffi_u32 | Ffi_u64 | Ffi_size_t -> unsigned
  | Ffi_bool -> apply_builtin LessThanInteger [ int_term 0; unsigned ]
  | Ffi_ptr | Ffi_cstr | Ffi_nullable_cstr -> bytes
  | Ffi_void | Ffi_fn_ptr | Ffi_struct _ ->
      invalid_arg
        (Printf.sprintf
           "extract_field_term: unsupported field type %s"
           (string_of_ffi_ty field.f_ty))

let opaque_passthrough t = t

let parse_uplcrane_eval_output s =
  (* Real [uplcrane eval --engine fast] stdout is prefixed, e.g.
     [JIT-Fast (248.54 us): Ok(Constant(Integer(42)))]; bare [Ok(...)]
     is also accepted. Locate the result payload at end of line. *)
  let trimmed =
    let t = String.trim s in
    let find_last needle =
      let n = String.length needle and m = String.length t in
      let rec go i =
        if i + n > m then None
        else if String.sub t i n = needle then
          (match go (i + 1) with Some _ as r -> r | None -> Some i)
        else go (i + 1)
      in
      go 0
    in
    match find_last ": Ok(" with
    | Some i -> String.sub t (i + 2) (String.length t - i - 2)
    | None -> (
        match find_last ": Err(" with
        | Some i -> String.sub t (i + 2) (String.length t - i - 2)
        | None -> t)
  in
  let strip_prefix p x =
    let n = String.length p in
    if String.length x >= n && String.sub x 0 n = p then
      Some (String.sub x n (String.length x - n))
    else None
  in
  let strip_suffix suf x =
    let n = String.length suf in
    let m = String.length x in
    if m >= n && String.sub x (m - n) n = suf then
      Some (String.sub x 0 (m - n))
    else None
  in
  let inner_of tag x =
    match strip_prefix tag x with
    | Some rest -> (
        match strip_suffix ")" rest with
        | Some inner -> Some (String.trim inner)
        | None -> None)
    | None -> None
  in
  match inner_of "Ok(" trimmed with
  | Some v -> Ok v
  | None -> (
      match inner_of "Err(" trimmed with
      | Some v -> Stdlib.Error v
      | None ->
          Stdlib.Error
            (Printf.sprintf
               "unrecognized uplcrane eval output: %S" trimmed))

let uplcrane_exit_status s =
  match parse_uplcrane_eval_output s with Ok _ -> 0 | Stdlib.Error _ -> 1
