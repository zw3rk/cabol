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
  | Ffi_f32
  | Ffi_f64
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

let cif_char_of_ty = function
  | Ffi_void -> Some 'v'
  | Ffi_bool -> Some 'b'
  | Ffi_i32 -> Some 'i'
  | Ffi_u32 -> Some 'u'
  | Ffi_i64 -> Some 'l'
  | Ffi_cstr -> Some 's'
  | Ffi_nullable_cstr -> Some 'S'
  | Ffi_ptr -> Some 'p'
  | Ffi_f32 -> Some 'F'
  | Ffi_f64 -> Some 'D'
  | Ffi_i8 -> Some 'y'
  | Ffi_u8 -> Some 'c'
  | Ffi_i16 -> Some 'h'
  | Ffi_u16 -> Some 't'
  | Ffi_u64 -> Some 'g'
  | Ffi_size_t -> Some 'z'
  | Ffi_struct _ | Ffi_fn_ptr -> None

let ty_of_cif_char = function
  | 'v' -> Some Ffi_void
  | 'b' -> Some Ffi_bool
  | 'i' -> Some Ffi_i32
  | 'u' -> Some Ffi_u32
  | 'l' -> Some Ffi_i64
  | 's' -> Some Ffi_cstr
  | 'S' -> Some Ffi_nullable_cstr
  | 'p' -> Some Ffi_ptr
  | 'F' -> Some Ffi_f32
  | 'D' -> Some Ffi_f64
  | 'y' -> Some Ffi_i8
  | 'c' -> Some Ffi_u8
  | 'h' -> Some Ffi_i16
  | 't' -> Some Ffi_u16
  | 'g' -> Some Ffi_u64
  | 'z' -> Some Ffi_size_t
  | _ -> None

let string_of_cif c =
  let arg_chars =
    List.filter_map cif_char_of_ty c.cif_args |> List.to_seq
    |> Seq.map (String.make 1) |> List.of_seq
  in
  let args =
    if c.cif_variadic then
      let fixed, rest =
        let rec split n xs =
          if n <= 0 then ([], xs)
          else
            match xs with
            | [] -> ([], [])
            | x :: r ->
                let a, b = split (n - 1) r in
                (x :: a, b)
        in
        split c.cif_fixed arg_chars
      in
      String.concat "" fixed ^ "|" ^ String.concat "" rest
    else String.concat "" arg_chars
  in
  let ret =
    match cif_char_of_ty c.cif_ret with
    | Some ch -> String.make 1 ch
    | None -> "?"
  in
  args ^ "->" ^ ret

let parse_cif s =
  let fail msg = err "FFI-E4002" (Printf.sprintf "invalid CIF %S: %s" s msg) in
  let arrow = try String.index s '-' with Not_found -> -1 in
  if arrow < 0 || arrow + 1 >= String.length s || s.[arrow + 1] <> '>' then
    fail "expected '<args>-><ret>'"
  else
    let args_s = String.sub s 0 arrow in
    let ret_s = String.sub s (arrow + 2) (String.length s - arrow - 2) in
    if String.length ret_s <> 1 then fail "return type must be one code"
    else
      match ty_of_cif_char ret_s.[0] with
      | None -> fail "unknown return type code"
      | Some ret -> (
          match String.split_on_char '|' args_s with
          | [ fixed_s ] | [ fixed_s; "" ] ->
              let parse_side side =
                let rec go i acc =
                  if i >= String.length side then Ok (List.rev acc)
                  else
                    match ty_of_cif_char side.[i] with
                    | Some t -> go (i + 1) (t :: acc)
                    | None -> Stdlib.Error side.[i]
                in
                go 0 []
              in
              (match parse_side fixed_s with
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
          | [ fixed_s; var_s ] ->
              let parse_side side =
                let rec go i acc =
                  if i >= String.length side then Ok (List.rev acc)
                  else
                    match ty_of_cif_char side.[i] with
                    | Some t -> go (i + 1) (t :: acc)
                    | None -> Stdlib.Error side.[i]
                in
                go 0 []
              in
              (match (parse_side fixed_s, parse_side var_s) with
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

let check_target target =
  match target with
  | Backend_config.Uplcrane_v1 | Backend_config.Uplcrane_v1_ext -> Ok ()
  | _ ->
      err "FFI-E4001"
        (Printf.sprintf
           "foreign primitive requires UPLCRANE-V1 / UPLCRANE-V1-EXT \\
            target (got %s)"
           (Backend_config.string_of_target target))

let validate_cif target c =
  match check_target target with
  | Stdlib.Error _ as e -> e
  | Ok () ->
      let tys = c.cif_args @ [ c.cif_ret ] in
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
  | Backend_config.Uplcrane_v1_ext -> true
  | Backend_config.Uplcrane_v1 -> not (is_uplcrane_ext_builtin b)
  | Backend_config.Cardano_uplc_v1 | Backend_config.Cardano_uplc_v2
  | Backend_config.Cardano_uplc_v3 ->
      not (is_ffi_builtin b)

let gate_for_target target =
  match target with
  | Backend_config.Uplcrane_v1_ext -> (true, true)
  | Backend_config.Uplcrane_v1 -> (true, false)
  | _ -> (false, false)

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
  let seen = Hashtbl.create 16 in
  List.filter
    (fun d ->
      List.mem d.symbol reachable
      && not (Hashtbl.mem seen d.symbol)
      && (Hashtbl.replace seen d.symbol (); true))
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

let data_list_term elems =
  let nil =
    Apply (Force (Builtin MkNilData), mk_unit)
  in
  List.fold_right
    (fun e acc -> Apply (Apply (Force (Builtin MkCons), e), acc))
    elems nil

let ffi_call_term handle_name cif args =
  apply_builtin FfiCall
    [
      Var handle_name;
      mk_string (string_of_cif cif);
      apply_builtin ListData [ data_list_term args ];
    ]

type field_spec = { f_name : string; f_ty : ffi_ty }

let rec size_align_of_ty = function
  | Ffi_void | Ffi_fn_ptr -> (0, 1)
  | Ffi_bool | Ffi_i8 | Ffi_u8 -> (1, 1)
  | Ffi_i16 | Ffi_u16 -> (2, 2)
  | Ffi_i32 | Ffi_u32 | Ffi_f32 -> (4, 4)
  | Ffi_i64 | Ffi_u64 | Ffi_f64 | Ffi_ptr | Ffi_size_t -> (8, 8)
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
     delays evaluated only when chosen. *)
  Apply
    ( Apply
        ( Apply (Force (Builtin IfThenElse), cond), Delay v_term ),
      Delay sub )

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
  | Ffi_i32 | Ffi_f32 -> sign_extend 32 unsigned
  | Ffi_i64 | Ffi_f64 -> sign_extend 64 unsigned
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
  let trimmed = String.trim s in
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
