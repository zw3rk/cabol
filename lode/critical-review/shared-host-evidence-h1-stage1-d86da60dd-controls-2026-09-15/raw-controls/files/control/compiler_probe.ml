(* Finite Stage 1 compiler-libs control. No product walker or resolver imports.
   Structural indexes select every binding, not the first matching name. *)
open Asttypes
open Parsetree

let span loc =
  Printf.sprintf "[%d,%d,%b]" loc.Location.loc_start.Lexing.pos_cnum
    loc.Location.loc_end.Lexing.pos_cnum loc.Location.loc_ghost

let parse path =
  let channel = open_in_bin path in
  let lexbuf = Lexing.from_channel channel in
  Location.init lexbuf path;
  let tree = Fun.protect ~finally:(fun () -> close_in channel)
      (fun () -> Parse.implementation lexbuf) in
  let rows = List.mapi (fun index item ->
    match item.pstr_desc with
    | Pstr_value (Nonrecursive, [binding]) ->
      begin match binding.pvb_pat.ppat_desc with
      | Ppat_var name ->
        let constructor, text, token = match binding.pvb_expr.pexp_desc with
          | Pexp_constant {pconst_desc = Pconst_integer (value, None); _} ->
              "Pexp_constant", value, binding.pvb_expr.pexp_loc
          | Pexp_ident {txt = Longident.Lident value; loc} ->
              "Pexp_ident", value, loc
          | _ -> failwith "Stage 1 only admits integer or direct identifier RHS"
        in
        Printf.sprintf
          "{\"index\":%d,\"structure\":%s,\"pattern\":%s,\"name\":%S,\"name_span\":%s,\"rhs\":%s,\"constructor\":%S,\"text\":%S,\"token\":%s}"
          index (span item.pstr_loc) (span binding.pvb_pat.ppat_loc)
          name.txt (span name.loc) (span binding.pvb_expr.pexp_loc)
          constructor text (span token)
      | _ -> failwith "Stage 1 only admits variable patterns"
      end
    | _ -> failwith "Stage 1 only admits singleton nonrecursive bindings") tree
  in
  Printf.printf "[%s]\n" (String.concat "," rows)

(* CMTs retain environment summaries even when lookup tables are stripped.
   This exact fixture has no opens or shadowing of its own source bindings.
   Preserve the summary order and every value from this source; do not select
   names from the certificate or reconstruct an expected environment. *)
let local_environment source env =
  let rec values = function
    | Env.Env_empty -> []
    | Env.Env_value (previous, id, description) ->
        let earlier = values previous in
        if description.Types.val_loc.Location.loc_start.Lexing.pos_fname = source then
          earlier @ [Printf.sprintf "{\"name\":%S,\"declaration\":%s}"
                       (Ident.name id) (span description.Types.val_loc)]
        else earlier
    | Env.Env_type (previous, _, _)
    | Env.Env_extension (previous, _, _)
    | Env.Env_module (previous, _, _, _)
    | Env.Env_modtype (previous, _, _)
    | Env.Env_class (previous, _, _)
    | Env.Env_cltype (previous, _, _)
    | Env.Env_open (previous, _)
    | Env.Env_functor_arg (previous, _)
    | Env.Env_constraints (previous, _)
    | Env.Env_copy_types previous
    | Env.Env_persistent (previous, _)
    | Env.Env_value_unbound (previous, _, _)
    | Env.Env_module_unbound (previous, _, _) -> values previous
  in
  "[" ^ String.concat "," (values (Env.summary env)) ^ "]"

let typed path =
  match (Cmt_format.read_cmt path).cmt_annots with
  | Cmt_format.Implementation tree ->
      begin match tree.Typedtree.str_items with
      | [_; _; {str_desc = Typedtree.Tstr_value (Nonrecursive, [binding]); _}] ->
          begin match binding.Typedtree.vb_expr.exp_desc with
          | Typedtree.Texp_ident (target, name, description) ->
              Printf.printf
                "{\"name\":%S,\"target\":%S,\"token\":%s,\"declaration\":%s,\"environment\":%s}\n"
                (Longident.last name.txt) (Path.name target)
                (span name.loc) (span description.Types.val_loc)
                (local_environment name.loc.Location.loc_start.Lexing.pos_fname
                   binding.Typedtree.vb_expr.exp_env)
          | _ -> failwith "selected RHS must be a typed identifier"
          end
      | _ -> failwith "typed control must have exactly three bindings"
      end
  | _ -> failwith "expected implementation CMT"

let () = match Array.to_list Sys.argv with
  | [_; "parse"; path] -> parse path
  | [_; "typed"; path] -> typed path
  | _ -> failwith "usage: compiler_probe (parse|typed) path"
