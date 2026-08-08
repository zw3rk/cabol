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

module Wirth = struct
  let error fmt =
    Printf.ksprintf (fun msg -> Error ("PasCard Wirth formatter: " ^ msg)) fmt

  let is_alpha c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'

  let is_alnum c =
    is_alpha c || (c >= '0' && c <= '9') || c = '-'

  let identifier (what : string) (s : string) =
    if String.length s = 0 then error "%s must be non-empty" what
    else if
      not (is_alpha s.[0])
      || not
           (let rec loop i =
              i = String.length s || (is_alnum s.[i] && loop (i + 1))
            in
            loop 1)
    then error "%s %S is not a lexer-safe identifier" what s
    else
      match Lexer.ident_or_kw s with
      | Parser.IDENT actual when String.equal actual s -> Ok s
      | _ -> error "%s %S is a reserved keyword" what s

  let nonnegative (what : string) n =
    if n < 0 then error "%s must be non-negative" what else Ok (string_of_int n)

  let reject_message msg =
    if msg = "" then error "reject message must be non-empty"
    else
      let words = String.split_on_char ' ' msg in
      if List.exists (( = ) "") words then
        error "reject message %S is not reproducible by reject_words" msg
      else
        let word = function
          | w when is_alpha w.[0] && String.for_all is_alnum w -> (
              match identifier "reject message word" w with
              | Ok _ -> Ok ()
              | Error e -> Error e)
          | w ->
              (match int_of_string_opt w with
              | Some n when n >= 0 && string_of_int n = w -> Ok ()
              | _ -> error "reject message word %S is not lexer-safe" w)
        in
        match
          List.find_map
            (fun w -> match word w with Ok () -> None | Error e -> Some e)
            words
        with
        | Some e -> Error e
        | None -> Ok ("reject " ^ msg)

  let cardano_predicate = function
    | Cardano_signed_by signer -> (
        match identifier "signer" signer with
        | Ok signer -> Ok ("require Context.Tx.SignedBy(" ^ signer ^ ")")
        | Error e -> Error e)
    | Cardano_signer_count_at_least (threshold, authorized) ->
        if authorized = [] then error "signer-count predicate needs signers"
        else
          let rec identifiers acc = function
            | [] -> Ok (List.rev acc)
            | signer :: rest -> (
                match identifier "authorized signer" signer with
                | Ok signer -> identifiers (signer :: acc) rest
                | Error e -> Error e)
          in
          (match
             ( nonnegative "signer-count threshold" threshold,
               identifiers [] authorized )
           with
          | Ok threshold, Ok authorized ->
              Ok
                (Printf.sprintf
                   "require Context.Tx.SignerCountAtLeast(%s, %s)" threshold
                   (String.concat ", " authorized))
          | Error e, _ | _, Error e -> Error e)
    | Cardano_validity_starts_at_or_after lower -> (
        match nonnegative "validity lower bound" lower with
        | Ok lower ->
            Ok ("require Context.Validity.StartsAtOrAfter(" ^ lower ^ ")")
        | Error e -> Error e)
    | Cardano_value_paid_to_at_least (address, amount) -> (
        match
          (identifier "payment address" address,
           nonnegative "payment amount" amount)
        with
        | Ok address, Ok amount ->
            Ok
              (Printf.sprintf "require Context.Tx.ValuePaidToAtLeast(%s, %s)"
                 address amount)
        | Error e, _ | _, Error e -> Error e)

  let rec statements (s : stmt) : (string list, string) result =
    match s with
    | Accept -> Ok [ "accept" ]
    | Reject msg -> (
        match reject_message msg with
        | Ok line -> Ok [ line ]
        | Error e -> Error e)
    | Require_cardano predicate -> (
        match cardano_predicate predicate with
        | Ok line -> Ok [ line ]
        | Error e -> Error e)
    | Seq (a, b) ->
        (match (statements a, statements b) with
        | Ok a, Ok b -> Ok (a @ b)
        | Error e, _ | _, Error e -> Error e)
    | Require _ | Let _ | If _ ->
        error
          "scalar Pascal grammar is deferred; cannot format legacy directive \
           AST node"
    | RequireLovelaceLeq _ | RequireValueLeq _ | Call_stmt _ | Case _ ->
        error "unsupported statement node"

  let render (p : program) =
    let params_result =
      if p.params = [] then error "params must be non-empty"
      else
        let params = List.map (identifier "parameter") p.params in
        let rec collect = function
          | [] -> Ok []
          | Ok p :: rest ->
              (match collect rest with
              | Ok rest -> Ok (p :: rest)
              | Error e -> Error e)
          | Error e :: _ -> Error e
        in
        collect params
    in
    let metadata =
      match
        (identifier "program name" p.name,
         params_result,
         p.spending_view, p.redeemer, p.schema, p.types, p.functions)
      with
      | Error e, _, _, _, _, _, _ -> Error e
      | _, Error e, _, _, _, _, _ -> Error e
      | Ok name, Ok params, None, None, None, [], [] ->
          Ok (name, params)
      | _, _, _, _, _, _, _ ->
          error "unsupported program metadata"
    in
    match (metadata, statements p.body, p.purpose) with
    | Error e, _, _ -> Error e
    | _, Error e, _ -> Error e
    | Ok (name, params), Ok statements, purpose ->
        let header =
          [ "program " ^ name ^ ";"; "params " ^ String.concat " " params ]
          @
          (match purpose with
          | None -> []
          | Some p ->
              [
                "purpose "
                ^ String.lowercase_ascii
                    (Cabol_kernel.Script_context.purpose_to_string p);
              ])
        in
        let body_lines =
          List.map (fun line -> "  " ^ line ^ ";") statements
        in
        Ok
          (String.concat "\n"
             (header @ [ "begin" ] @ body_lines @ [ "end." ])
           ^ "\n")
end

let wirth_program (p : program) : (string, string) result =
  match Wirth.render p with
  | Error _ as error -> error
  | Ok source -> (
      match Parse.of_string source with
      | Error msg ->
          Error
            ("PasCard Wirth formatter: generated source did not reparse: "
            ^ msg)
      | Ok reparsed when reparsed = p -> Ok source
      | Ok _ ->
          Error
            "PasCard Wirth formatter: generated source would change AST \
             structure")
