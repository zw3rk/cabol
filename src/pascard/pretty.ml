(** PasCard surface pretty-printer (PASC-0 formatter prototype). *)

open Ast

(* Annotate matches: [Unit]/[Int]/[Bool] are shared by [expr] and
   [redeemer_tag]; without types OCaml collapses the wrong sum. *)

let rec pp_expr (e : expr) : string =
  match e with
  | Unit -> "unit"
  | Bool b -> if b then "true" else "false"
  | Int n -> string_of_int n
  | Var x -> x
  | Eq (a, b) -> pp_expr a ^ " = " ^ pp_expr b
  | Ne (a, b) -> pp_expr a ^ " <> " ^ pp_expr b
  | Lt (a, b) -> pp_expr a ^ " < " ^ pp_expr b
  | Le (a, b) -> pp_expr a ^ " <= " ^ pp_expr b
  | Add (a, b) -> "add " ^ pp_expr a ^ " " ^ pp_expr b
  | Call (f, args) ->
      "call " ^ f ^ " " ^ String.concat " " (List.map pp_expr args)

let rec pp_stmt (s : stmt) : string =
  match s with
  | Accept -> "accept"
  | Reject msg -> "reject " ^ msg
  | Require (e, _) -> "require " ^ pp_expr e
  | RequireLovelaceLeq { need; have; _ } ->
      Printf.sprintf "lovelace-leq %d %d" need have
  | RequireValueLeq { need_lovelace; have_lovelace; _ } ->
      Printf.sprintf "require-value-leq %d %d" need_lovelace have_lovelace
  | Let (x, e, body) ->
      Printf.sprintf "let %s = %s\n%s" x (pp_expr e) (pp_stmt body)
  | Seq (a, b) -> pp_stmt a ^ "\n" ^ pp_stmt b
  | If (c, t, e) ->
      Printf.sprintf "if %s then %s else %s" (pp_expr c) (pp_stmt t)
        (pp_stmt e)
  | Call_stmt (f, args) ->
      "call " ^ f ^ " " ^ String.concat " " (List.map pp_expr args)

let pp_purpose (p : Cabol_kernel.Script_context.purpose option) : string =
  match p with
  | None -> ""
  | Some pur ->
      "purpose " ^ Cabol_kernel.Script_context.purpose_to_string pur ^ "\n"

let pp_redeemer (r : redeemer_tag option) : string =
  match r with
  | None -> ""
  | Some (tag : redeemer_tag) -> (
      match tag with
      | Unit -> "redeemer unit\n"
      | Int n -> Printf.sprintf "redeemer %d\n" n
      | Bool b -> Printf.sprintf "redeemer %b\n" b
      | Opaque -> "redeemer opaque\n")

let pp_schema (s : schema_decl option) : string =
  match s with
  | None -> ""
  | Some sch ->
      let fields =
        String.concat " "
          (List.map (fun (n, t) -> n ^ ":" ^ t) sch.fields)
      in
      Printf.sprintf "schema %s %d %s\n" sch.schema_name sch.schema_version
        fields

let pp_types (ts : type_decl list) : string =
  String.concat ""
    (List.map
       (function
         | Enum { name; tags } ->
             Printf.sprintf "type %s enum %s\n" name
               (String.concat " " tags)
         | Variant { name; tags } ->
             Printf.sprintf "type %s variant %s\n" name
               (String.concat " " tags)
         | Record { name; fields } ->
             let fs =
               String.concat " "
                 (List.map (fun (n, t) -> n ^ ":" ^ t) fields)
             in
             Printf.sprintf "type %s record %s\n" name fs)
       ts)

let pp_functions (fs : fun_decl list) : string =
  String.concat ""
    (List.map
       (fun (f : fun_decl) ->
         let ps = String.concat " " f.fun_params in
         match f.fun_body with
         | Pure e ->
             Printf.sprintf "function %s %s = %s\n" f.fun_name ps (pp_expr e)
         | Block s ->
             Printf.sprintf "function %s %s\n%s\nend-function\n" f.fun_name ps
               (pp_stmt s))
       fs)

let of_program (p : program) : string =
  let params = String.concat " " p.params in
  Printf.sprintf "program %s\nparams %s\n%s%s%s%s%s%s\n" p.name params
    (pp_purpose p.purpose) (pp_redeemer p.redeemer) (pp_types p.types)
    (pp_functions p.functions) (pp_schema p.schema) (pp_stmt p.body)
