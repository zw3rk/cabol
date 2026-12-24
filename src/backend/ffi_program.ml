(** Shared direct-uplcrane lowering. See [ffi_program.mli]. *)

open Cabol_uplc.Uplc_ast

type decl = {
  d_name : string;
  d_lib : string;
  d_symbol : string;
  d_cif : Foreign_ffi.cif;
}

let effective_target ~cfg_target ~in_source =
  if Backend_config.is_uplcrane_target cfg_target then cfg_target
  else Option.value in_source ~default:cfg_target

let loc_of_line ~filename line =
  {
    Diagnostic.filename;
    line_start = line;
    line_end = line;
    col_start = 1;
    col_end = 2;
  }

let line_at src off =
  let n = ref 1 in
  for i = 0 to min off (String.length src - 1) do
    if src.[i] = '\n' then incr n
  done;
  !n

let diag ~language_id ~filename ~line ~code message =
  Diagnostic.error ~code ~message
    ~primary:(loc_of_line ~filename line)
    ~origin:Diagnostic.Parser ~language_id ()

let guard_target ~language_id ~filename ~line target =
  match Foreign_ffi.check_target target with
  | Ok () -> Ok ()
  | Error e ->
      Error
        (diag ~language_id ~filename ~line ~code:e.Foreign_ffi.code
           e.Foreign_ffi.message)

let check_decl ~language_id ~filename ~line target (d : decl) =
  match Foreign_ffi.validate_cif target d.d_cif with
  | Ok () -> Ok ()
  | Error e ->
      Error
        (diag ~language_id ~filename ~line ~code:e.Foreign_ffi.code
           (Printf.sprintf "%s (symbol %S in %S): %s" e.Foreign_ffi.code
              d.d_symbol d.d_lib e.Foreign_ffi.message))

type ctx = {
  decls : decl list;
  sym_names : (string, name) Hashtbl.t; (* decl name (lowercased) -> sym var *)
  used_symbols : (string * string) list ref; (* (lib, symbol) keys *)
}

let lower (s : string) =
  String.lowercase_ascii (String.trim s)

let make_ctx decls =
  {
    decls;
    sym_names = Hashtbl.create 8;
    used_symbols = ref [];
  }

let find_decl ctx name =
  let want = lower name in
  List.find_opt (fun d -> lower d.d_name = want) ctx.decls

let sym_name ctx (d : decl) =
  let key = lower d.d_name in
  match Hashtbl.find_opt ctx.sym_names key with
  | Some n -> n
  | None ->
      let sym =
        String.map
          (fun c ->
            if
              (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
              || (c >= '0' && c <= '9') || c = '_'
            then c
            else '_')
          d.d_symbol
      in
      let n = fresh_name ("ffi_sym_" ^ sym) in
      Hashtbl.replace ctx.sym_names key n;
      (* Key reachability by (lib, symbol): the same C symbol name in
         two libraries must hoist both declarations (wave-5A 3a). *)
      if not (List.mem (d.d_lib, d.d_symbol) !(ctx.used_symbols)) then
        ctx.used_symbols :=
          !(ctx.used_symbols) @ [ (d.d_lib, d.d_symbol) ];
      n

let int_term z = Constant (Integer z)
let bytes_term s = Constant (ByteString (Bytes.of_string s))
let data_int t = apply_builtin IData [ t ]
let data_bytes s = apply_builtin BData [ bytes_term s ]
let data_bytes_term t = apply_builtin BData [ t ]

let data_arg ty t =
  match ty with
  | Foreign_ffi.Ffi_cstr | Foreign_ffi.Ffi_nullable_cstr -> data_bytes_term t
  | Foreign_ffi.Ffi_struct _ -> t
  | _ -> data_int t

let call ctx (d : decl) args =
  let sym = sym_name ctx d in
  let raw = Foreign_ffi.ffi_call_term sym d.d_cif args in
  match d.d_cif.Foreign_ffi.cif_ret with
  | Foreign_ffi.Ffi_void ->
      let u = fresh_name "ffi_void" in
      Apply (Lambda (u, mk_unit), raw)
  | Foreign_ffi.Ffi_cstr
  | Foreign_ffi.Ffi_nullable_cstr
  | Foreign_ffi.Ffi_struct _ ->
      raw
  | _ -> apply_builtin UnIData [ raw ]

let finish ?config ~target ~language_id ctx body =
  let cfg =
    Option.value config
      ~default:
        {
          (Backend_config.default ()) with
          Backend_config.target;
          Backend_config.entry_mode = Backend_config.Main_zero;
          Backend_config.language_id;
        }
  in
  let externs =
    List.map
      (fun d ->
        {
          Foreign_ffi.lib = d.d_lib;
          symbol = d.d_symbol;
          cif = d.d_cif;
        })
      ctx.decls
  in
  let hoisted = Foreign_ffi.hoisted_symbols !(ctx.used_symbols) externs in
  let named =
    List.filter_map
      (fun d ->
        match Hashtbl.find_opt ctx.sym_names (lower d.d_name) with
        | Some n -> Some ((d.d_lib, d.d_symbol), n)
        | None -> None)
      ctx.decls
  in
  let bindings = Foreign_ffi.prologue_bindings_named named hoisted in
  let term =
    List.fold_right
      (fun (n, v) acc -> Apply (Lambda (n, acc), v))
      bindings body
  in
  let prog = mk_program ~version:(1, 1, 0) term in
  let allow_ffi, allow_ext = Foreign_ffi.gate_for_target target in
  let allow_v2 = Foreign_ffi.gate_for_target_v2 target in
  let uplc_text =
    Cabol_uplc.Uplc_pp.string_of_program_gated
      ~allow_uplcrane_ffi:allow_ffi ~allow_uplcrane_ext:allow_ext ~allow_uplcrane_v2:allow_v2 prog
  in
  let compact =
    Cabol_uplc.Uplc_pp.string_of_program_compact_gated
      ~allow_uplcrane_ffi:allow_ffi ~allow_uplcrane_ext:allow_ext ~allow_uplcrane_v2:allow_v2 prog
  in
  let artifacts : Backend_artifacts.t =
    {
      uplc_program = prog;
      uplc_text;
      uplc_compact_text = Some compact;
      source_map_v3 = None;
      structural_report =
        { Backend_artifacts.pre_opt_ok = true; post_opt_ok = true; messages = [] };
      build_fingerprint = Digest.to_hex (Digest.string uplc_text);
      residual_mode = None;
      effective_optimization = cfg.Backend_config.optimization;
      script_params_info = None;
    }
  in
  { Compile.artifacts = Some artifacts; diagnostics = [] }

let outcome_error diags = { Compile.artifacts = None; diagnostics = diags }

(* ------------------------------------------------------------------ *)
(* Text helpers                                                        *)
(* ------------------------------------------------------------------ *)

let find_ci_from haystack from needle =
  let n = String.length needle and m = String.length haystack in
  let rec go i =
    if i + n > m then -1
    else if String.lowercase_ascii (String.sub haystack i n) =
            String.lowercase_ascii needle
    then i
    else go (i + 1)
  in
  go (max 0 from)

let contains_ci haystack needle = find_ci_from haystack 0 needle >= 0

let split_top_level sep s =
  let n = String.length s in
  let rec go i depth quote acc start =
    if i >= n then
      List.rev (String.sub s start (n - start) :: acc)
    else
      let c = s.[i] in
      match quote with
      | Some q ->
          if c = q then go (i + 1) depth None acc start
          else go (i + 1) depth quote acc start
      | None ->
          if c = '"' || c = '\'' then go (i + 1) depth (Some c) acc start
          else if c = '(' || c = '[' || c = '{' then
            go (i + 1) (depth + 1) None acc start
          else if c = ')' || c = ']' || c = '}' then
            go (i + 1) (depth - 1) None acc start
          else if c = sep && depth <= 0 then
            go (i + 1) 0 None
              (String.sub s start (i - start) :: acc)
              (i + 1)
          else go (i + 1) depth None acc start
  in
  go 0 0 None [] 0
