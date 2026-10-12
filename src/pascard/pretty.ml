(** PasCard surface pretty-printer (PASC-0 formatter prototype).

    Emits text that the line-oriented / Menhir surface can re-parse for
    the core multi-stmt subset (params, purpose, redeemer, let, require-*,
    lovelace-leq, accept/reject). Full control-form fidelity (multi-line
    if-eq/case) is best-effort. *)

open Ast

(* Annotate matches: [Unit]/[Int]/[Bool] are shared by [expr] and
   [redeemer_tag]; without types OCaml collapses the wrong sum. *)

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
  | Cardano_always_accept -> "require-always-accept"
  | Cardano_redeemer_message message ->
      Printf.sprintf "require-tx-redeemer-message %S" message
  | Cardano_redeemer_sha256 digest ->
      Printf.sprintf "require-tx-redeemer-sha256 %s" digest
  | Cardano_authority (tx, index) ->
      Printf.sprintf "require-authority %s %d" tx index
  | Cardano_authority_txid { tx_id; index; _ } ->
      (* Display only: the dotted form carries the DECODED 32-byte TxId
         payload, so no source spelling can be re-emitted here — the source
         line is the spelling of record (same posture as the <redeemer>
         display twins). *)
      Printf.sprintf "require-authority <decoded %d-byte txid> %d"
        (String.length tx_id)
        index
  | Cardano_mints_one -> "require-mints-one"
  | Cardano_signed_by_datum (field, _) ->
      (* Display only: the datum parameter keeps its canonical spelling
          [Datum]; the round-trip Wirth formatter refuses this predicate
          because the typed [params] binding is not carried in the AST. *)
      Printf.sprintf "require Context.Tx.SignedBy(Datum.%s)" field
  | Cardano_validity_datum (field, _) ->
      Printf.sprintf "require Context.Validity.StartsAtOrAfter(Datum.%s)" field
  | Cardano_signed_by_datum_record { field; record; _ } ->
      Printf.sprintf "require Context.Tx.SignedBy(%s.%s)" record field
  | Cardano_validity_datum_record { field; record; _ } ->
      Printf.sprintf "require Context.Validity.StartsAtOrAfter(%s.%s)" record
        field
  | Cardano_signed_by_datum_ref { field; record; _ } ->
      (* QR route-landing: display-only rendering of the fail-closed
         module-imported record read. *)
      Printf.sprintf "require SignedBy(ctx.TxInfo, %s.%s)" record field
  | Cardano_validity_datum_ref { field; record; _ } ->
      Printf.sprintf
        "require StartsAtOrAfter(ctx.TxInfo.Validity, %s.%s)" record field
  | Cardano_signed_by_redeemer ->
      "require Context.Tx.SignedBy(<redeemer>)"
  | Cardano_validity_redeemer ->
      "require Context.Validity.StartsAtOrAfter(<redeemer>)"
  | Cardano_signed_by_param { name; _ } ->
      (* PAS-26: display-only rendering — the parameter's value is sidecar
         configuration, never source text, so no source spelling exists to
         re-emit beyond the parameter name itself. *)
      Printf.sprintf "require SignedBy(ctx.TxInfo, <param %s>)" name
  | Cardano_validity_param { name; _ } ->
      Printf.sprintf
        "require StartsAtOrAfter(ctx.TxInfo.Validity, <param %s>)" name
  | Cardano_signed_by_name (name, _)
  | Cardano_signed_by_name_located { name; _ } ->
      Printf.sprintf "require ctx.tx.SignedBy(%s)" name
  | Cardano_validity_name (name, _)
  | Cardano_validity_name_located { name; _ } ->
      Printf.sprintf "require ctx.tx.Validity.StartsAtOrAfter(%s)" name

let pp_cardano_expr (p : cardano_predicate) : string =
  let s = pp_cardano_predicate p in
  let prefix = "require " in
  if String.length s >= 8 && String.sub s 0 8 = prefix then
    String.sub s 8 (String.length s - 8)
  else s

(** Operand pretty for surface forms that take [int|id|true|false]. *)
let rec pp_operand (e : expr) : string =
  match e with
  | Unit -> "unit"
  | Bool b -> if b then "true" else "false"
  | Int n -> string_of_int n
  | Var x -> x
  | Context_redeemer { context; projection } -> context ^ "." ^ projection
  | Eq _ | Ne _ | Lt _ | Le _ | Add _ | Call _ | Not _ | Cardano _ | When_arm _
    ->
      pp_expr e

and pp_expr (e : expr) : string =
  match e with
  | Unit -> "unit"
  | Bool b -> if b then "true" else "false"
  | Int n -> string_of_int n
  | Var x -> x
  | Context_redeemer { context; projection } -> context ^ "." ^ projection
  | Eq (a, b) -> pp_operand a ^ " = " ^ pp_operand b
  | Ne (a, b) -> pp_operand a ^ " <> " ^ pp_operand b
  | Lt (a, b) -> pp_operand a ^ " < " ^ pp_operand b
  | Le (a, b) -> pp_operand a ^ " <= " ^ pp_operand b
  | Add (a, b) -> "add " ^ pp_operand a ^ " " ^ pp_operand b
  | Call (f, args) ->
      "call " ^ f ^ " " ^ String.concat " " (List.map pp_operand args)
  | Not e -> "not " ^ pp_operand e
  | Cardano p -> pp_cardano_expr p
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
  | Narrow { nw_subject; nw_claim; nw_body } ->
      let subject =
        match nw_subject with
        | Narrow_path { root; selector; _ }
        | Narrow_path_located { root; selector; _ } -> root ^ "." ^ selector
        | Narrow_name { name; _ }
        | Narrow_name_located { name; _ } -> name
      in
      let claim =
        match nw_claim with
        | Claim_variant variant -> variant
        | Claim_name name -> name
      in
      Printf.sprintf "with %s as %s do\n%s" subject claim (pp_stmt nw_body)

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
             Printf.sprintf "type %s record %s\n" name fs
         | Subrange { name; lower; upper; _ } ->
             Printf.sprintf "type %s = %s..%s;\n" name (Z.to_string lower)
               (Z.to_string upper))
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
      if
        String.contains msg '"'
        || String.contains msg '\n'
        || String.contains msg '\r'
      then error "reject message %S is not parser-safe" msg
      else if List.exists (( = ) "") words then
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
        | None -> Ok ("reject(\"" ^ msg ^ "\")")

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
    | Cardano_always_accept -> Ok "require-always-accept"
    | Cardano_redeemer_message message ->
        Ok (Printf.sprintf "require-tx-redeemer-message %S" message)
    | Cardano_redeemer_sha256 digest -> (
        match identifier "redeemer digest" digest with
        | Ok digest -> Ok (Printf.sprintf "require-tx-redeemer-sha256 %s" digest)
        | Error e -> Error e)
    | Cardano_authority (tx, index) -> (
        match (identifier "authority tx" tx, nonnegative "authority index" index) with
        | Ok tx, Ok index ->
            Ok (Printf.sprintf "require-authority %s %s" tx index)
        | Error e, _ | _, Error e -> Error e)
    | Cardano_authority_txid { index; _ } ->
        Error
          (Printf.sprintf
             "the dotted AuthoritySpent leg carries the decoded 32-byte \
              TxId payload (index %d); the legacy re-format spelling takes \
              the raw source atom, so re-format from source"
             index)
    | Cardano_mints_one -> Ok "require-mints-one"
    | Cardano_signed_by_datum (field, _)
    | Cardano_validity_datum (field, _)
    | Cardano_signed_by_datum_record { field; _ }
    | Cardano_validity_datum_record { field; _ } ->
        Error
          (Printf.sprintf
             "datum-bound predicate on field %S needs the typed datum \
              parameter ('params Datum: <Record>; …'), which the host AST \
              does not carry; re-format from source" field)
    | Cardano_signed_by_datum_ref { field; _ }
    | Cardano_validity_datum_ref { field; _ } ->
        Error
          (Printf.sprintf
             "locked-surface datum read on field %S is fail-closed at \
              lowering (module-imported record); re-format from source"
             field)
    | Cardano_signed_by_redeemer | Cardano_validity_redeemer ->
        Error
          "redeemer-bound predicate needs the script-argument record \
           surface ('redeemer <name>: bytes|int'), which the host AST does \
           not carry; re-format from source"
    | Cardano_signed_by_param { name; _ } | Cardano_validity_param { name; _ }
      ->
        Error
          (Printf.sprintf
             "script-parameter predicate (param %S) is PAS-26 surface text; \
              re-format from source"
             name)
    | Cardano_signed_by_name (name, _)
    | Cardano_signed_by_name_located { name; _ }
    | Cardano_validity_name (name, _)
    | Cardano_validity_name_located { name; _ } ->
        Error
          (Printf.sprintf
             "name operand %S is resolved by the narrowing pass before the \
              program leaves the parser; it cannot be re-formatted from the \
              AST"
             name)

  let expr_precedence = function
    | Add _ -> 2
    | Eq _ | Ne _ | Lt _ | Le _ -> 1
    | Not _ -> 4
    | Unit | Bool _ | Int _ | Var _ | Context_redeemer _ -> 3
    | Call _ | When_arm _ | Cardano _ -> 3

  let wrap_expr ~(parent : int) ~(right : bool) ~(precedence : int)
      (text : string) =
    let equal_comparison = parent = 1 && precedence = 1 in
    let equal_right_add = parent = 2 && right && precedence = 2 in
    if precedence < parent || equal_comparison || equal_right_add then
      "(" ^ text ^ ")"
    else text

  let rec expression ~(parent : int) ~(right : bool) (e : expr) :
      (string, string) result =
    let precedence = expr_precedence e in
    let binary op a b =
      match
        ( expression ~parent:precedence ~right:false a,
        expression ~parent:precedence ~right:true b )
      with
      | Ok a, Ok b ->
        Ok
          (wrap_expr ~parent ~right ~precedence
             (a ^ " " ^ op ^ " " ^ b))
      | Error e, _ | _, Error e -> Error e
    in
    match e with
    | Unit -> error "Unit expression is unsupported"
    | Bool b ->
        Ok
        (wrap_expr ~parent ~right ~precedence
           (if b then "true" else "false"))
    | Int n ->
        if n = min_int then
          error
            "Int min_int cannot be represented as a Wirth integer literal"
        else Ok (wrap_expr ~parent ~right ~precedence (string_of_int n))
    | Var name -> (
        match identifier "variable" name with
        | Ok name -> Ok (wrap_expr ~parent ~right ~precedence name)
        | Error e -> Error e)
    | Eq (a, b) -> binary "=" a b
    | Ne (a, b) -> binary "<>" a b
    | Lt (a, b) -> binary "<" a b
    | Le (a, b) -> binary "<=" a b
    | Add (a, b) -> binary "+" a b
    | Call (name, args) -> (
        match identifier "function" name with
        | Error e -> Error e
        | Ok name ->
            let rec render_args acc = function
              | [] -> Ok (List.rev acc)
              | arg :: rest -> (
                  match expression ~parent:0 ~right:false arg with
                  | Error e -> Error e
                  | Ok arg -> render_args (arg :: acc) rest)
            in
            (match render_args [] args with
            | Error e -> Error e
            | Ok args ->
                Ok
                  (wrap_expr ~parent ~right ~precedence
                     (name ^ "(" ^ String.concat ", " args ^ ")"))))
    | Context_redeemer { context; projection } ->
        (match identifier "context" context, identifier "projection" projection with
         | Ok context, Ok projection ->
             Ok (wrap_expr ~parent ~right ~precedence
                   (context ^ "." ^ projection))
         | Error e, _ | _, Error e -> Error e)
    | Not e -> (
        match expression ~parent:4 ~right:false e with
        | Ok e ->
            Ok (wrap_expr ~parent ~right ~precedence ("not " ^ e))
        | Error e -> Error e)
    | Cardano p ->
        Ok
          (wrap_expr ~parent ~right ~precedence (pp_cardano_expr p))
    | When_arm _ -> error "When_arm expression is unsupported"

  let indent (prefix : string) (text : string) =
    text |> String.split_on_char '\n'
    |> List.map (fun line -> prefix ^ line)
    |> String.concat "\n"

  let append_semicolon (text : string) =
    match List.rev (String.split_on_char '\n' text) with
    | [] -> text
    | last :: rest ->
        String.concat "\n" (List.rev ((last ^ ";") :: rest))

  let compound (lines : string list) =
    "begin\n"
    ^ (lines
      |> List.map append_semicolon
      |> String.concat "\n"
      |> indent "    ")
    ^ "\n  end"

  let duplicate_case_labels (arms : (expr * stmt) list) : bool =
    let key (label : Ast.expr) =
      match label with
      | Ast.Int n -> Some ("int:" ^ string_of_int n)
      | Ast.Bool b -> Some ("bool:" ^ string_of_bool b)
      | Ast.When_arm { pat_tag; _ } ->
          Some ("tag:" ^ string_of_int pat_tag)
      | _ -> None
    in
    let rec loop seen = function
      | [] -> false
      | (label, _) :: rest -> (
          match key label with
          | Some key when List.exists (String.equal key) seen -> true
          | Some key -> loop (key :: seen) rest
          | None -> loop seen rest)
    in
    loop [] arms

  let case_pattern (pat : expr) : (string, string) result =
    match pat with
    | (Int _ | Bool _) as scalar -> expression ~parent:0 ~right:false scalar
    | When_arm { pat_tag; pat_binds; pat_label } -> (
        if pat_tag < 0 then
          error "case constructor %S has negative tag index %d" pat_label pat_tag
        else
        match identifier "case constructor label" pat_label with
        | Error e -> Error e
        | Ok label ->
            let rec validate_bind_names seen_names seen_indices = function
              | [] -> Ok ()
              | (name, index) :: rest -> (
                  match identifier "case payload binding" name with
                  | Error e -> Error e
                  | Ok _ when List.exists (String.equal name) seen_names ->
                      error "duplicate case payload binding %S" name
                  | Ok _ when index < 0 ->
                      error "case payload binding %S has negative field index %d"
                        name index
                  | Ok _ when List.mem index seen_indices ->
                      error "case payload binding %S has duplicate field index %d"
                        name index
                  | Ok _ when index <> List.length seen_names ->
                      error
                        "case payload binding %S has non-contiguous field index %d"
                        name index
                  | Ok _ ->
                      validate_bind_names (name :: seen_names)
                        (index :: seen_indices) rest)
            in
            (match validate_bind_names [] [] pat_binds with
            | Error e -> Error e
            | Ok () ->
                let binds =
                  match pat_binds with
                  | [] -> ""
                  | _ ->
                      "(" ^ String.concat ", " (List.map fst pat_binds) ^ ")"
                in
                Ok (label ^ binds)))
    | _ -> error "unsupported case arm pattern"

  let validate_case_metadata (types : type_decl list) (s : stmt) =
    let find_constructor label : ([ `Enum | `Variant ] * string * int) option =
      let matches =
        List.filter_map
          (function
            | Enum { name; tags } ->
                List.mapi (fun index tag -> (index, tag)) tags
                |> List.find_opt (fun (_, tag) -> String.equal label tag)
                |> Option.map (fun (index, _) -> (`Enum, name, index))
            | Variant { name; tags } ->
                List.mapi (fun index tag -> (index, tag)) tags
                |> List.find_opt (fun (_, tag) -> String.equal label tag)
                |> Option.map (fun (index, _) -> (`Variant, name, index))
            | Record _ | Subrange _ -> None)
          types
      in
      match matches with
      | [ (kind, name, index) ] -> Some (kind, name, index)
      | _ -> None
    in
    let rec stmt = function
      | Accept | Reject _ | Require_cardano _ | RequireLovelaceLeq _
      | RequireValueLeq _ | Call_stmt _ -> Ok ()
      | Narrow { nw_body; _ } -> stmt nw_body
      | If (_, t, e) -> (
          match stmt t with Error e -> Error e | Ok () -> stmt e)
      | Seq (a, b) -> (
          match stmt a with Error e -> Error e | Ok () -> stmt b)
      | Let (_, _, body) -> stmt body
      | Require _ -> Ok ()
      | Case { arms; default; _ } ->
          if arms = [] then error "case needs at least one arm"
          else if duplicate_case_labels arms then
            error "case contains duplicate semantic labels"
          else
            let rec arms_ok = function
              | [] -> stmt default
              | (pat, body) :: rest -> (
                  match pat with
                  | When_arm { pat_tag; pat_label; _ } -> (
                      if pat_tag < 0 then
                        error "case constructor %S has negative tag index %d"
                          pat_label pat_tag
                      else match find_constructor pat_label with
                      | None ->
                          error
                            "case constructor %S is not declared exactly once"
                            pat_label
                      | Some (_, _, index) when index <> pat_tag ->
                          error
                            "case constructor %S has tag %d, metadata says %d"
                            pat_label index pat_tag
                      | Some (`Enum, _, _) ->
                          error
                            "case constructor %S belongs to Enum; When_arm requires a Variant constructor"
                            pat_label
                      | Some (`Variant, _, _) -> (
                          match stmt body with
                          | Error e -> Error e
                          | Ok () -> arms_ok rest))
                  | (Int _ | Bool _) -> (
                      match stmt body with
                      | Error e -> Error e
                      | Ok () -> arms_ok rest)
                  | _ -> error "unsupported case arm pattern")
            in
            arms_ok arms
    in
    stmt s

  let rec statements (s : stmt) : (string list, string) result =
    match s with
    | Accept -> Ok [ "accept" ]
    | Reject msg -> (
        match reject_message msg with
        | Ok line -> Ok [ line ]
        | Error e -> Error e)
    | Narrow { nw_subject; nw_claim; nw_body } -> (
        (* The body is one statement on the narrowing surface, so a
           multi-statement body re-renders as the [begin … end] compound
           it desugared from. *)
        let subject_line =
          match nw_subject with
          | Narrow_path { root; selector; _ }
          | Narrow_path_located { root; selector; _ } -> (
              match
                ( identifier "narrowing root" root,
                  identifier "narrowing selector" selector )
              with
              | Ok root, Ok selector -> Ok (root ^ "." ^ selector)
              | Error e, _ | _, Error e -> Error e)
          | Narrow_name { name; _ }
          | Narrow_name_located { name; _ } -> (
              match identifier "narrowing name" name with
              | Ok name -> Ok name
              | Error e -> Error e)
        in
        let claim_line =
          match nw_claim with
          | Claim_variant variant -> Ok variant
          | Claim_name name -> (
              match identifier "narrowing claim" name with
              | Ok name -> Ok name
              | Error e -> Error e)
        in
        match (subject_line, claim_line, statements nw_body) with
        | Ok subject, Ok claim, Ok ([ single ]) ->
            Ok [ "with " ^ subject ^ " as " ^ claim ^ " do " ^ single ]
        | Ok subject, Ok claim, Ok many ->
            Ok [ "with " ^ subject ^ " as " ^ claim ^ " do " ^ compound many ]
        | Error e, _, _ | _, Error e, _ | _, _, Error e -> Error e)
    | Require_cardano predicate -> (
        match cardano_predicate predicate with
        | Ok line -> Ok [ line ]
        | Error e -> Error e)
    | Require (e, "require") -> (
        match expression ~parent:0 ~right:false e with
        | Ok e -> Ok [ "require(" ^ e ^ ")" ]
        | Error e -> Error e)
    | Require (_, message) ->
        error "Require message %S is not canonical" message
    | Let (name, e, body) -> (
        match
        ( identifier "const binding" name,
          expression ~parent:0 ~right:false e,
          statements body )
        with
        | Ok name, Ok e, Ok body ->
          Ok (("const " ^ name ^ " = " ^ e) :: body)
        | Error e, _, _ | _, Error e, _ | _, _, Error e -> Error e)
    | Seq (Let _, _) ->
        error "Seq with a Let on the left is not a canonical block shape"
    | Seq (a, b) -> (
        match (statements a, statements b) with
        | Ok a, Ok b -> Ok (a @ b)
        | Error e, _ | _, Error e -> Error e)
    | If (condition, then_s, else_s) -> (
        match
          ( expression ~parent:0 ~right:false condition,
            statements then_s,
            statements else_s )
        with
        | Ok condition, Ok then_lines, Ok else_lines ->
            Ok
              [
                "if " ^ condition ^ " then\n  " ^ compound then_lines
                ^ "\nelse\n  " ^ compound else_lines;
              ]
        | Error e, _, _ | _, Error e, _ | _, _, Error e -> Error e)
    | Case { scrut; arms; default } -> (
        if duplicate_case_labels arms then
          error "case contains duplicate semantic labels"
        else
          match
            ( expression ~parent:0 ~right:false scrut,
              List.map
                (fun (pat, body) ->
                  (case_pattern pat, statements body))
                arms,
              if default = Reject "case-no-match" then Ok None
              else
                match statements default with
                | Ok lines -> Ok (Some (compound lines))
                | Error e -> Error e )
          with
          | Error e, _, _ | _, _, Error e -> Error e
          | Ok scrut, rendered_arms, Ok default ->
              let rec collect acc = function
                | [] -> Ok (List.rev acc)
                | (Ok pat, Ok body) :: rest ->
                    collect (("  " ^ pat ^ ": " ^ compound body) :: acc) rest
                | (Error e, _) :: _ | (_, Error e) :: _ -> Error e
              in
              (match collect [] rendered_arms with
              | Error e -> Error e
              | Ok rendered_arms ->
                  let default_text =
                    match default with
                    | None -> ""
                    | Some body -> "\nelse\n  " ^ indent "  " body
                  in
                  Ok
                    [
                      "case " ^ scrut ^ " of\n"
                      ^ String.concat ";\n" rendered_arms
                      ^ default_text ^ "\nend" ]))
    | RequireLovelaceLeq _ | RequireValueLeq _ | Call_stmt _ ->
        error "unsupported statement node"

  let unique_names (kind : string) (names : string list) =
    let rec loop seen = function
      | [] -> Ok ()
      | name :: rest ->
          if List.exists (String.equal name) seen then
            error "duplicate %s %S" kind name
          else loop (name :: seen) rest
    in
    loop [] names

  let rec calls_in_expr = function
    | Call (name, args) ->
        name
        :: List.concat_map calls_in_expr args
    | Eq (a, b) | Ne (a, b) | Lt (a, b) | Le (a, b) | Add (a, b) ->
        calls_in_expr a @ calls_in_expr b
    | Not e -> calls_in_expr e
    | Unit | Bool _ | Int _ | Var _ | Context_redeemer _ | When_arm _
    | Cardano _ ->
        []

  let validate_functions (functions : fun_decl list) =
    match unique_names "function name" (List.map (fun f -> f.fun_name) functions) with
    | Error e -> Error e
    | Ok () ->
        let rec validate = function
          | [] -> Ok ()
          | f :: rest -> (
              match identifier "function name" f.fun_name with
              | Error e -> Error e
              | Ok _ -> (
                  match unique_names "parameter" f.fun_params with
                  | Error e -> Error e
                  | Ok () -> (
                      match f.fun_body with
                      | Block _ -> error "block functions are not canonical"
                      | Pure body -> (
                          match expression ~parent:0 ~right:false body with
                          | Error e -> Error e
                          | Ok _ -> validate rest))))
        in
        match validate functions with
        | Error e -> Error e
        | Ok () ->
            let find_function name =
              List.find_opt (fun f -> String.equal f.fun_name name) functions
            in
            let rec visit stack name =
              if List.exists (String.equal name) stack then
                error "recursive function cycle involving %S" name
              else
                match find_function name with
                | None -> Ok ()
                | Some { fun_body = Block _; _ } ->
                    error "block functions are not canonical"
                | Some { fun_body = Pure body; _ } ->
                    let rec visit_calls = function
                      | [] -> Ok ()
                      | called :: rest -> (
                          match visit (name :: stack) called with
                          | Error e -> Error e
                          | Ok () -> visit_calls rest)
                    in
                    visit_calls (calls_in_expr body)
            in
            let rec all = function
              | [] -> Ok ()
              | f :: rest -> (
                  match visit [] f.fun_name with
                  | Error e -> Error e
                  | Ok () -> all rest)
            in
            all functions

  let enum_lines (types : type_decl list) =
    let rec render seen acc = function
      | [] -> Ok (List.rev acc)
      | Record { name; _ } :: _ ->
          error "Record metadata %S is not canonical" name
      | Subrange { name; _ } :: _ ->
          error "Subrange metadata %S is not canonical" name
      | (Enum { name; tags } | Variant { name; tags }) as declaration :: rest -> (
          match
            ( identifier "type name" name,
              unique_names
                (match declaration with
                | Enum _ -> "enum tag"
                | Variant _ -> "variant tag"
                | Record _ | Subrange _ -> "type tag")
                tags )
          with
          | Ok name, Ok () ->
              let tag_kind =
                match declaration with
                | Enum _ -> "enum tag"
                | Variant _ -> "variant tag"
                | Record _ | Subrange _ -> "type tag"
              in
              let tags_result = List.map (identifier tag_kind) tags in
              let rec collect acc = function
                | [] -> Ok (List.rev acc)
                | Ok tag :: rest -> collect (tag :: acc) rest
                | Error e :: _ -> Error e
              in
              (match collect [] tags_result with
              | Error e -> Error e
              | Ok tags ->
                  if List.exists (String.equal name) seen then
                    error "duplicate type name %S" name
                  else
                    let keyword =
                      match declaration with
                      | Enum _ -> ""
                      | Variant _ -> "variant "
                      | Record _ | Subrange _ -> ""
                    in
                    render (name :: seen)
                      (Printf.sprintf "type %s = %s(%s);" name keyword
                         (String.concat ", " tags)
                      :: acc)
                      rest)
          | Error e, _ | _, Error e -> Error e)
    in
    render [] [] types

  let function_lines (functions : fun_decl list) =
    match validate_functions functions with
    | Error e -> Error e
    | Ok () ->
        let rec render acc = function
          | [] -> Ok (List.rev acc)
          | f :: rest -> (
              match f.fun_body with
              | Block _ -> error "block functions are not canonical"
              | Pure body -> (
                  match
                    ( List.map (identifier "parameter") f.fun_params,
                      expression ~parent:0 ~right:false body )
                  with
                  | params, Ok body ->
                      let rec collect acc = function
                        | [] -> Ok (List.rev acc)
                        | Ok param :: rest -> collect (param :: acc) rest
                        | Error e :: _ -> Error e
                      in
                      (match collect [] params with
                      | Error e -> Error e
                      | Ok params ->
                          render
                            (Printf.sprintf "function %s(%s) = %s;" f.fun_name
                               (String.concat ", " params) body
                            :: acc)
                            rest)
                  | _, Error e -> Error e))
        in
        render [] functions

  let validate_known_calls (p : program) =
    let find_function name =
      List.find_opt (fun f -> String.equal f.fun_name name) p.functions
    in
    let rec expr = function
      | Call (name, args) ->
          (match find_function name with
          | None -> error "unknown function %S" name
          | Some f when List.length args <> List.length f.fun_params ->
              error "function %S expects %d arguments, got %d" name
                (List.length f.fun_params) (List.length args)
          | Some _ ->
              let rec walk_args = function
                | [] -> Ok ()
                | arg :: rest -> (
                    match expr arg with
                    | Error e -> Error e
                    | Ok () -> walk_args rest)
              in
              walk_args args)
      | Eq (a, b) | Ne (a, b) | Lt (a, b) | Le (a, b) | Add (a, b) -> (
          match expr a with Error e -> Error e | Ok () -> expr b)
      | Not e -> expr e
      | Unit | Bool _ | Int _ | Var _ | Context_redeemer _ | When_arm _
      | Cardano _ ->
          Ok ()
    in
    let pattern = function
      | When_arm _ -> Ok ()
      | (Int _ | Bool _) as scalar -> expr scalar
      | _ -> error "unsupported case arm pattern"
    in
    let rec stmt = function
      | Accept | Reject _ | Require_cardano _ | RequireLovelaceLeq _
      | RequireValueLeq _ ->
          Ok ()
      | Narrow { nw_body; _ } -> stmt nw_body
      | If (condition, then_s, else_s) -> (
          match expr condition with
          | Error e -> Error e
          | Ok () -> (
              match stmt then_s with Error e -> Error e | Ok () -> stmt else_s))
      | Seq (a, b) -> (
          match stmt a with Error e -> Error e | Ok () -> stmt b)
      | Let (_, value, body) -> (
          match expr value with Error e -> Error e | Ok () -> stmt body)
      | Require (value, _) -> expr value
      | Call_stmt (name, args) ->
          expr (Call (name, args))
      | Case { scrut; arms; default } -> (
          match expr scrut with
          | Error e -> Error e
          | Ok () ->
              let rec walk_arms = function
                | [] -> stmt default
                | (pat, body) :: rest -> (
                    match pattern pat with
                    | Error e -> Error e
                    | Ok () -> (
                        match stmt body with
                        | Error e -> Error e
                        | Ok () -> walk_arms rest))
              in
              walk_arms arms)
    in
    let rec function_bodies = function
      | [] -> Ok ()
      | { fun_body = Block _; _ } :: _ -> error "block functions are not canonical"
      | { fun_body = Pure body; _ } :: rest -> (
          match expr body with
          | Error e -> Error e
          | Ok () -> function_bodies rest)
    in
    match validate_case_metadata p.types p.body with
    | Error e -> Error e
    | Ok () -> (
        match stmt p.body with
        | Error e -> Error e
        | Ok () -> function_bodies p.functions)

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
         p.spending_view, p.redeemer, p.schema)
      with
      | Error e, _, _, _, _ -> Error e
      | _, Error e, _, _, _ -> Error e
      | Ok name, Ok params, None, None, None ->
          (match (enum_lines p.types, function_lines p.functions) with
          | Ok types, Ok functions -> Ok (name, params, types @ functions)
          | Error e, _ | _, Error e -> Error e)
      | _, _, _, _, _ ->
          error "unsupported program metadata"
    in
    match (metadata, validate_known_calls p, statements p.body, p.purpose) with
    | Error e, _, _, _ -> Error e
    | _, Error e, _, _ -> Error e
    | _, _, Error e, _ -> Error e
    | Ok (name, params, declarations), Ok (), Ok statements, purpose ->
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
          @ declarations
        in
        let body_lines =
          statements
          |> List.map append_semicolon
          |> List.map (indent "  ")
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
      match Parse_checked.menhir_of_string_detailed source with
      | Error msg ->
          Error
            ("PasCard Wirth formatter: generated source did not reparse: "
            ^ Parse_checked.string_of_parse_error msg)
      | Ok detailed when Parse_checked.program_of_detailed detailed = p ->
          Ok source
      | Ok _ ->
          Error
            "PasCard Wirth formatter: generated source would change AST \
             structure")
