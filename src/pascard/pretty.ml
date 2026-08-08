(** PasCard surface pretty-printer (PASC-0 formatter prototype).

    Emits text that the line-oriented / Menhir surface can re-parse for
    the core multi-stmt subset (params, purpose, redeemer, let, require-*,
    lovelace-leq, accept/reject). Full control-form fidelity (multi-line
    if-eq/case) is best-effort. *)

open Ast

(* Annotate matches: [Unit]/[Int]/[Bool] are shared by [expr] and
   [redeemer_tag]; without types OCaml collapses the wrong sum. *)

(** Operand pretty for surface forms that take [int|id|true|false]. *)
let rec pp_operand (e : expr) : string =
  match e with
  | Unit -> "unit"
  | Bool b -> if b then "true" else "false"
  | Int n -> string_of_int n
  | Var x -> x
  | Eq _ | Ne _ | Lt _ | Le _ | Add _ | Call _ | When_arm _ -> pp_expr e

and pp_expr (e : expr) : string =
  match e with
  | Unit -> "unit"
  | Bool b -> if b then "true" else "false"
  | Int n -> string_of_int n
  | Var x -> x
  | Eq (a, b) -> pp_operand a ^ " = " ^ pp_operand b
  | Ne (a, b) -> pp_operand a ^ " <> " ^ pp_operand b
  | Lt (a, b) -> pp_operand a ^ " < " ^ pp_operand b
  | Le (a, b) -> pp_operand a ^ " <= " ^ pp_operand b
  | Add (a, b) -> "add " ^ pp_operand a ^ " " ^ pp_operand b
  | Call (f, args) ->
      "call " ^ f ^ " " ^ String.concat " " (List.map pp_operand args)
  | When_arm { pat_tag; pat_binds; pat_label } ->
      let payload =
        if pat_binds = [] then ""
        else
          "("
          ^ String.concat ","
              (List.map (fun (n, i) -> n ^ "@" ^ string_of_int i) pat_binds)
          ^ ")"
      in
      Printf.sprintf "%s%s/*tag %d*/" pat_label payload pat_tag

(** Map [Require] AST back to surface keywords the parser accepts. *)
let pp_require (e : expr) : string =
  match e with
  | Bool true -> "require-true"
  | Bool false -> "require-false"
  | Eq (a, b) ->
      Printf.sprintf "require-eq %s %s" (pp_operand a) (pp_operand b)
  | Ne (a, b) ->
      Printf.sprintf "require-ne %s %s" (pp_operand a) (pp_operand b)
  | Lt (a, b) ->
      Printf.sprintf "require-lt %s %s" (pp_operand a) (pp_operand b)
  | Le (a, b) ->
      Printf.sprintf "require-le %s %s" (pp_operand a) (pp_operand b)
  | other -> "require " ^ pp_expr other

let pp_cardano_predicate = function
  | Cardano_signed_by signer ->
      "require Context.Tx.SignedBy(" ^ signer ^ ")"
  | Cardano_signer_count_at_least (threshold, authorized) ->
      Printf.sprintf "require Context.Tx.SignerCountAtLeast(%d, %s)" threshold
        (String.concat ", " authorized)
  | Cardano_validity_starts_at_or_after n ->
      Printf.sprintf "require Context.Validity.StartsAtOrAfter(%d)" n
  | Cardano_value_paid_to_at_least (addr, n) ->
      Printf.sprintf "require Context.Tx.ValuePaidToAtLeast(%s, %d)" addr n

let rec pp_stmt (s : stmt) : string =
  match s with
  | Accept -> "accept"
  | Reject msg ->
      if String.trim msg = "" then "reject" else "reject " ^ msg
  | Require (e, _) -> pp_require e
  | Require_cardano predicate -> pp_cardano_predicate predicate
  | RequireLovelaceLeq { need; have; _ } ->
      Printf.sprintf "lovelace-leq %d %d" need have
  | RequireValueLeq { need_lovelace; have_lovelace; _ } ->
      Printf.sprintf "require-value-leq %d %d" need_lovelace have_lovelace
  | Let (x, e, body) ->
      Printf.sprintf "let %s = %s\n%s" x (pp_expr e) (pp_stmt body)
  | Seq (a, b) -> pp_stmt a ^ "\n" ^ pp_stmt b
  | If (c, t, e) -> (
      (* Prefer multi-line if-eq / if-lt / … surface when condition is a
         binary compare on operands; else fall back to a one-liner. *)
      match c with
      | Eq (a, b) ->
          Printf.sprintf "if-eq %s %s\n%s\nelse\n%s\nend-if" (pp_operand a)
            (pp_operand b) (pp_stmt t) (pp_stmt e)
      | Ne (a, b) ->
          Printf.sprintf "if-ne %s %s\n%s\nelse\n%s\nend-if" (pp_operand a)
            (pp_operand b) (pp_stmt t) (pp_stmt e)
      | Lt (a, b) ->
          Printf.sprintf "if-lt %s %s\n%s\nelse\n%s\nend-if" (pp_operand a)
            (pp_operand b) (pp_stmt t) (pp_stmt e)
      | Le (a, b) ->
          Printf.sprintf "if-le %s %s\n%s\nelse\n%s\nend-if" (pp_operand a)
            (pp_operand b) (pp_stmt t) (pp_stmt e)
      | other ->
          Printf.sprintf "if %s then %s else %s" (pp_expr other) (pp_stmt t)
            (pp_stmt e))
  | Call_stmt (f, args) ->
      "call " ^ f ^ " " ^ String.concat " " (List.map pp_operand args)
  | Case { scrut; arms; default } ->
      let arms_s =
        String.concat "\n"
          (List.map
             (fun (p, b) ->
               Printf.sprintf "when %s\n%s" (pp_operand p) (pp_stmt b))
             arms)
      in
      Printf.sprintf "case %s\n%s\notherwise\n%s\nend-case" (pp_operand scrut)
        arms_s (pp_stmt default)

let pp_purpose (p : Cabol_kernel.Script_context.purpose option) : string =
  match p with
  | None -> ""
  | Some pur ->
      (* Lowercase matches surface docs; parser is case-insensitive. *)
      "purpose "
      ^ String.lowercase_ascii
          (Cabol_kernel.Script_context.purpose_to_string pur)
      ^ "\n"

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
