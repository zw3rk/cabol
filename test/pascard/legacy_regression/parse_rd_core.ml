(** Test-only recursive-descent PasCard parser core (PASC-0).

    Parameterized by an error sink so the historical installed string API
    and the private structured [Parse_diag] path share one authority. *)

module type ERROR = sig
  type t

  (** Rich private fail constructor used only inside [Make]. Historical
      public [Parse_rd.err] stays [?line] → [string] → result and is
      defined by the string instantiation, not here. *)
  val fail :
    ?filename:string ->
    ?code:string ->
    ?line:int ->
    ?text:string ->
    string ->
    t

  val io : filename:string -> string -> t
end

module Make (E : ERROR) = struct
let strip_one_block_comment (line : string) : string option =
  let len = String.length line in
  let find_opener () =
    (* Returns [Some (open_i, body_i, closer)] where [closer] is either
       [Brace] (single-char ['}']) or [Paren] (two-char ['*'])'). *)
    let rec scan i =
      if i >= len then None
      else if i + 1 < len && line.[i] = '(' && line.[i + 1] = '*' then
        Some (i, i + 2, `Paren)
      else if line.[i] = '{' then Some (i, i + 1, `Brace)
      else scan (i + 1)
    in
    scan 0
  in
  match find_opener () with
  | None -> None
  | Some (open_i, body_i, closer) ->
      let splice from_i =
        Some
          (String.concat ""
             [ String.sub line 0 open_i;
               String.sub line from_i (len - from_i) ])
      in
      let rec scan_body i =
        if i >= len then None (* unterminated on this line — leave as-is *)
        else match closer with
          | `Brace ->
              if line.[i] = '}' then splice (i + 1) else scan_body (i + 1)
          | `Paren ->
              if i + 1 < len && line.[i] = '*' && line.[i + 1] = ')' then
                splice (i + 2)
              else scan_body (i + 1)
      in
      scan_body body_i

(** Strip a single-line block comment (W6-013) first, then cut any trailing
    line comment ([# …] or [// …], earliest wins) on what remains. Block
    comments are removed repeatedly so multiple inline spans on one line all
    drop; unterminated/multi-line spans are left untouched for the Menhir
    primary path. *)
let strip_comment (line : string) : string =
  let rec drop_blocks acc =
    match strip_one_block_comment acc with
    | Some s -> drop_blocks s
    | None -> acc
  in
  let line = drop_blocks line in
  let cut_at i = String.sub line 0 i in
  let hash = String.index_opt line '#' in
  let slash =
    let len = String.length line in
    let rec loop i =
      if i + 1 >= len then None
      else if line.[i] = '/' && line.[i + 1] = '/' then Some i
      else loop (i + 1)
    in
    loop 0
  in
  match (hash, slash) with
  | None, None -> line
  | Some i, None | None, Some i -> cut_at i
  | Some h, Some s -> cut_at (min h s)

let trim = String.trim

(** Split on whitespace; empty tokens dropped. *)
let tokens (s : string) : string list =
  s |> String.split_on_char ' '
  |> List.filter (fun t -> String.trim t <> "")
  |> List.map String.trim

let lower_ascii (s : string) : string = String.lowercase_ascii s

type nline = { line : int; text : string }

(** Physical lines → non-empty logical lines with 1-based numbers. *)
let numbered_lines (src : string) : nline list =
  src |> String.split_on_char '\n'
  |> List.mapi (fun i l ->
         { line = i + 1; text = trim (strip_comment l) })
  |> List.filter (fun nl -> nl.text <> "")

let fail ?(filename = "<input>") ?(code = "PC-PARSE") ?line ?text
    (msg : string) : ('a, E.t) result =
  Error (E.fail ~filename ~code ?line ?text msg)

let parse_int ~ctx ~line (tok : string) : (int, E.t) result =
  match int_of_string_opt tok with
  | Some n -> Ok n
  | None ->
      fail ~line ~text:tok
        (Printf.sprintf "%s: expected integer, got %S" ctx tok)

let parse_purpose_token ~line (tok : string) :
    (Cabol_kernel.Script_context.purpose, E.t) result =
  match Cabol_kernel.Script_context.purpose_of_string tok with
  | Some p -> Ok p
  | None ->
      fail ~line ~text:tok
        (Printf.sprintf
           "unknown purpose %S (expected spending | minting | rewarding | \
            certifying | voting | proposing)"
           tok)

let parse_redeemer_token ~line (tok : string) :
    (Ast.redeemer_tag, E.t) result =
  match lower_ascii tok with
  | "unit" -> Ok Ast.Unit
  | "true" -> Ok (Ast.Bool true)
  | "false" -> Ok (Ast.Bool false)
  | "opaque" -> Ok Ast.Opaque
  | other -> (
      match int_of_string_opt other with
      | Some n -> Ok (Ast.Int n)
      | None ->
          fail ~line
            (Printf.sprintf
               "unknown redeemer %S (expected unit | true | false | <int> | \
                opaque)"
               tok))

(** Intermediate body item before folding into [Ast.stmt]. *)
type body_item =
  | Bind of string * Ast.expr
  | Stmt of Ast.stmt

let is_reserved_ident (id : string) : bool =
  match lower_ascii id with
  | "accept" | "reject" | "require-eq" | "require-lt" | "require-le"
  | "require-gt" | "require-ge" | "require-between" | "require-true"
  | "require-false"
  | "require-schema-lock" | "if-true-accept" | "if-eq-accept" | "if-ne-accept"
  | "if-gt-accept" | "if-ge-accept" | "if-eq" | "if-ne" | "if-lt" | "if-le"
  | "if-gt" | "if-ge" | "else" | "end-if" | "case" | "when" | "otherwise"
  | "end-case" | "lovelace-leq" | "require-value-leq" | "require-ne" | "let"
  | "params" | "purpose" | "redeemer" | "program" | "schema" | "type" | "enum"
  | "variant" | "record" | "function" | "end-function" | "call" | "add" | "true"
  | "false" | "bound" | "require-len" | "list" | "threshold" | "of" | "and" ->
      true
  | _ -> false

(** Bounds from [bound name max] headers (PASC-4); used by require-len. *)
let current_bounds_rd : (string * int) list ref = ref []

(** Types for case exhaustiveness (set while parsing headers). *)
let current_types_rd : Ast.type_decl list ref = ref []

let check_case_exhaustiveness_rd ~line ~(has_otherwise : bool)
    (arms : (Ast.expr * Ast.stmt) list) : (unit, E.t) result =
  let pat_names =
    List.filter_map
      (function Ast.Var name, _ -> Some name | _ -> None)
      arms
  in
  if pat_names = [] then Ok ()
  else
    let tags_of = function
      | Ast.Enum { tags; _ } | Ast.Variant { tags; _ } -> Some tags
      | Ast.Record _ | Ast.Subrange _ -> None
    in
    let rec find_owning = function
      | [] -> None
      | td :: rest -> (
          match tags_of td with
          | None -> find_owning rest
          | Some tags ->
              if List.exists (fun p -> List.exists (String.equal p) tags) pat_names
              then Some tags
              else find_owning rest)
    in
    match find_owning !current_types_rd with
    | None -> Ok ()
    | Some all_tags ->
        let rec dups seen = function
          | [] -> None
          | x :: xs ->
              if List.exists (String.equal x) seen then Some x
              else dups (x :: seen) xs
        in
        (match dups [] pat_names with
        | Some d ->
            fail ~line (Printf.sprintf "duplicate when %s in case" d)
        | None ->
            let missing =
              List.filter
                (fun t -> not (List.exists (String.equal t) pat_names))
                all_tags
            in
            if missing <> [] && not has_otherwise then
              fail ~line
                (Printf.sprintf
                   "case not exhaustive (missing when %s; add otherwise or \
                    cover all tags)"
                   (String.concat ", " missing))
            else Ok ())

(** Resolve a constructor [label] to its 0-based tag index in the owning
    enum/variant in [!current_types_rd], or [None] if not a declared tag. *)
let resolve_tag_index_rd (label : string) : int option =
  let tags_of = function
    | Ast.Enum { tags; _ } | Ast.Variant { tags; _ } -> Some tags
    | Ast.Record _ | Ast.Subrange _ -> None
  in
  let rec go = function
    | [] -> None
    | td :: rest -> (
        match tags_of td with
        | None -> go rest
        | Some tags -> (
            match
              List.find_map
                (fun (i, t) -> if String.equal t label then Some i else None)
                (List.mapi (fun i t -> (i, t)) tags)
            with
            | Some i -> Some i
            | None -> go rest))
  in
  go !current_types_rd

(** W15 / PASC-1/2: rewrite [case] arms whose pattern is a constructor label
    into [When_arm] patterns carrying the tag index + field binds. Binds come
    in source order; the i-th bind gets field index i. Bare [when Tag] arms
    resolve to a nullary [When_arm]. Numeric / non-label arms stay as-is. *)
let resolve_case_arms_rd (arms : (Ast.expr * (string * Ast.expr) list * Ast.stmt) list) :
    (Ast.expr * Ast.stmt) list =
  List.map
    (fun (pat, binds, body) ->
      match pat with
      | Ast.Var label -> (
          match resolve_tag_index_rd label with
          | Some tag ->
              let pat_binds = List.mapi (fun i (n, _) -> (n, i)) binds in
              (Ast.When_arm { pat_tag = tag; pat_binds; pat_label = label },
               body)
          | None -> (pat, body))
      | _ -> (pat, body))
    arms

(** Legacy [nest_case] for numeric / operand patterns. *)
let nest_case_rd scrut arms otherwise =
  let rec nest = function
    | [] -> otherwise
    | (pat, body) :: rest -> Ast.If (Ast.Eq (scrut, pat), body, nest rest)
  in
  nest arms

(** Build a [case]: residual [Case] when any arm has a field-bind payload
    ([when Tag(bind)]); otherwise legacy [nest_case] host-equality. *)
let build_case_rd ~(scrut : Ast.expr)
    ~(raw_arms : (Ast.expr * (string * Ast.expr) list * Ast.stmt) list)
    ~(otherwise : Ast.stmt) : Ast.stmt =
  let has_field_binds =
    List.exists
      (function Ast.Var _, _ :: _, _ -> true | _ -> false)
      raw_arms
  in
  if has_field_binds then
    let arms = resolve_case_arms_rd raw_arms in
    Ast.Case { scrut; arms; default = otherwise }
  else
    let arms = List.map (fun (p, _binds, b) -> (p, b)) raw_arms in
    nest_case_rd scrut arms otherwise

let parse_let_id ~line (id : string) : (string, E.t) result =
  if String.trim id = "" then fail ~line "let binding empty name"
  else if is_reserved_ident id then
    fail ~line (Printf.sprintf "let binding name %S is reserved" id)
  else if int_of_string_opt id <> None then
    fail ~line (Printf.sprintf "let binding name %S looks like an integer" id)
  else Ok id

(** Operand for residual comparisons: int | id | true | false. *)
let parse_eq_operand ~ctx ~line (tok : string) : (Ast.expr, E.t) result =
  match int_of_string_opt tok with
  | Some n -> Ok (Ast.Int n)
  | None -> (
      match lower_ascii tok with
      | "true" -> Ok (Ast.Bool true)
      | "false" -> Ok (Ast.Bool false)
      | _ -> (
          match parse_let_id ~line tok with
          | Ok name -> Ok (Ast.Var name)
          | Error _ ->
              fail ~line
                (Printf.sprintf
                   "%s: expected integer, identifier, or true/false, got %S" ctx
                   tok)))

(** [when Claim] or [when Claim(amount)] — returns the pattern expr plus any
    payload binds as [(bind_name, Var bind_name)]. The tag label is parsed as
    an operand (so it becomes [Var "Claim"]); binds are attached so
    [resolve_case_arms_rd] can give them 0-based field indices. *)
let parse_when_pat ~line (tok : string)
    : ((Ast.expr * (string * Ast.expr) list), E.t) result =
  let len = String.length tok in
  if len >= 3 && tok.[len - 1] = ')' then
    match String.index_opt tok '(' with
    | None ->
        (* No paren but trailing ')' — treat whole token as operand. *)
        (match parse_eq_operand ~ctx:"when" ~line tok with
         | Error m -> Error m
         | Ok e -> Ok (e, []))
    | Some i when i > 0 ->
        let tag = String.sub tok 0 i in
        let inner =
          String.sub tok (i + 1) (len - i - 2 (* drop "(" and ")" *))
        in
        (* Payload binds are comma-separated identifiers; each becomes a
           field bind at its 0-based index. *)
        let binds_of s =
          s
          |> String.split_on_char ','
          |> List.map String.trim
          |> List.filter_map
               (fun name ->
                 if name = "" then None
                 else
                   (* Validate as an identifier. *)
                   match parse_let_id ~line name with
                   | Error _ -> None (* leave for operand path to error *)
                   | Ok n -> Some (n, Ast.Var n))
        in
        (match parse_eq_operand ~ctx:"when" ~line tag with
         | Error m -> Error m
         | Ok e -> Ok (e, binds_of inner))
    | Some _ ->
        (match parse_eq_operand ~ctx:"when" ~line tok with
         | Error m -> Error m
         | Ok e -> Ok (e, []))
  else
    (match parse_eq_operand ~ctx:"when" ~line tok with
     | Error m -> Error m
     | Ok e -> Ok (e, []))

(** Parse a scalar expression (int | id | add a b | call f args…).
    Annotate results as [expr] — [Int]/[Bool] also inhabit [redeemer_tag]. *)
let parse_expr ~line (toks : string list) : (Ast.expr, E.t) result =
  let atom (t : string) : (Ast.expr, E.t) result =
    match int_of_string_opt t with
    | Some n -> Ok (Ast.Int n : Ast.expr)
    | None -> (
        match lower_ascii t with
        | "true" -> Ok (Ast.Bool true : Ast.expr)
        | "false" -> Ok (Ast.Bool false : Ast.expr)
        | _ -> (
            match parse_let_id ~line t with
            | Ok name -> Ok (Ast.Var name : Ast.expr)
            | Error m -> Error m))
  in
  match toks with
  | [] -> fail ~line "expected expression"
  | [ t ] -> atom t
  | "add" :: a :: b :: [] -> (
      match (atom a, atom b) with
      | Ok ea, Ok eb -> Ok (Ast.Add (ea, eb) : Ast.expr)
      | Error m, _ | _, Error m -> Error m)
  | "call" :: f :: args -> (
      match parse_let_id ~line f with
      | Error m -> Error m
      | Ok fname ->
          let rec go (acc : Ast.expr list) = function
            | [] -> Ok (List.rev acc)
            | t :: ts -> (
                match atom t with
                | Error m -> Error m
                | Ok e -> go (e :: acc) ts)
          in
          (match go [] args with
          | Error m -> Error m
          | Ok es -> Ok (Ast.Call (fname, es) : Ast.expr)))
  | _ ->
      fail ~line
        "expected expression (int | id | add a b | call f args…)"

(** Builtin nominal types allowed in schema field types (PASC-1). *)
let builtin_type_names =
  [
    "Int";
    "Bool";
    "Unit";
    "PubKeyHash";
    "PosixTime";
    "CurrencySymbol";
    "TokenAmount";
    "ByteString";
    "Lovelace";
    "TokenName";
  ]

let schema_to_kernel (s : Ast.schema_decl) : Cabol_kernel.Schema.t =
  Cabol_kernel.Schema.make ~name:s.schema_name ~version:s.schema_version
    ~fields:
      (List.map
         (fun (name, typ) -> { Cabol_kernel.Schema.name; typ })
         s.fields)

(** Split [toks] on bare [and] into non-empty segments (PASC-0 require chains). *)
let split_on_and (toks : string list) : string list list =
  let rec go acc cur = function
    | [] ->
        let seg = List.rev cur in
        if seg = [] then List.rev acc else List.rev (seg :: acc)
    | t :: ts when lower_ascii t = "and" ->
        let seg = List.rev cur in
        if seg = [] then go acc [] ts else go (seg :: acc) [] ts
    | t :: ts -> go acc (t :: cur) ts
  in
  go [] [] toks

let require_chain_seg_ok (seg : string list) : bool =
  match seg with
  | kw :: _ -> (
      match lower_ascii kw with
      | "require-eq" | "require-ne" | "require-lt" | "require-le" | "require-gt"
      | "require-ge" | "require-between" | "require-true" | "require-false"
      | "require-schema-lock" | "require-len" | "require-value-leq" | "threshold"
      | "lovelace-leq" ->
          true
      | _ -> false)
  | [] -> false

(** Single-line body statement (not let / not block openers).

    [schema] is needed for [require-schema-lock <hex>] host fingerprint
    check (PASC-1). Supports [require-eq a b and require-le c d …]. *)
let rec parse_simple_stmt ~line ~(schema : Ast.schema_decl option)
    (toks : string list) : (Ast.stmt, E.t) result =
  match split_on_and toks with
  | s1 :: s2 :: more when List.for_all require_chain_seg_ok (s1 :: s2 :: more)
    ->
      let rec chain = function
        | [] -> fail "internal empty and-chain"
        | [ one ] -> parse_simple_stmt_one ~line ~schema one
        | one :: rest -> (
            match parse_simple_stmt_one ~line ~schema one with
            | Error m -> Error m
            | Ok left -> (
                match chain rest with
                | Error m -> Error m
                | Ok right -> Ok (Ast.Seq (left, right))))
      in
      chain (s1 :: s2 :: more)
  | _ -> parse_simple_stmt_one ~line ~schema toks

and parse_simple_stmt_one ~line ~(schema : Ast.schema_decl option)
    (toks : string list) : (Ast.stmt, E.t) result =
  match toks with
  | [] -> fail ~line "empty body line"
  | kw :: rest -> (
      match lower_ascii kw with
      | "accept" ->
          if rest <> [] then fail ~line "accept takes no arguments"
          else Ok Ast.Accept
      | "reject" ->
          let msg =
            if rest = [] then "reject" else String.concat " " rest
          in
          Ok (Ast.Reject msg)
      | "require-true" ->
          if rest <> [] then fail ~line "require-true takes no arguments"
          else Ok (Ast.Require (Ast.Bool true, "require-true"))
      | "require-false" ->
          if rest <> [] then fail ~line "require-false takes no arguments"
          else Ok (Ast.Require (Ast.Bool false, "require-false"))
      | "require-schema-lock" -> (
          match rest with
          | [ hex ] -> (
              match schema with
              | None ->
                  fail ~line
                    "require-schema-lock needs a schema header on the program"
              | Some s ->
                  let fp =
                    Cabol_kernel.Schema.content_fingerprint
                      (schema_to_kernel s)
                  in
                  let hex = String.lowercase_ascii (String.trim hex) in
                  if String.equal fp hex then
                    Ok
                      (Ast.Require
                         (Ast.Bool true, "require-schema-lock"))
                  else
                    Ok
                      (Ast.Require
                         ( Ast.Bool false,
                           Printf.sprintf
                             "schema fingerprint mismatch (got %s, want %s)"
                             fp hex )))
          | _ ->
              fail ~line
                "require-schema-lock expects one hex fingerprint \
                 (require-schema-lock <hex>)")
      | "if-true-accept" ->
          if rest <> [] then fail ~line "if-true-accept takes no arguments"
          else Ok (Ast.If (Ast.Bool true, Ast.Accept, Ast.Reject "else"))
      | "if-eq-accept" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_eq_operand ~ctx:"if-eq-accept" ~line a,
                  parse_eq_operand ~ctx:"if-eq-accept" ~line b )
              with
              | Ok left, Ok right ->
                  Ok
                    (Ast.If
                       (Ast.Eq (left, right), Ast.Accept, Ast.Reject "else"))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              fail ~line
                "if-eq-accept expects two operands (if-eq-accept <int|id> \
                 <int|id>)")
      | "if-ne-accept" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_eq_operand ~ctx:"if-ne-accept" ~line a,
                  parse_eq_operand ~ctx:"if-ne-accept" ~line b )
              with
              | Ok left, Ok right ->
                  Ok
                    (Ast.If
                       (Ast.Ne (left, right), Ast.Accept, Ast.Reject "else"))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              fail ~line
                "if-ne-accept expects two operands (if-ne-accept <int|id> \
                 <int|id>)")
      | "if-gt-accept" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_eq_operand ~ctx:"if-gt-accept" ~line a,
                  parse_eq_operand ~ctx:"if-gt-accept" ~line b )
              with
              | Ok left, Ok right ->
                  Ok
                    (Ast.If
                       (Ast.Lt (right, left), Ast.Accept, Ast.Reject "else"))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              fail ~line
                "if-gt-accept expects two operands (if-gt-accept <int|id> \
                 <int|id>)")
      | "if-ge-accept" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_eq_operand ~ctx:"if-ge-accept" ~line a,
                  parse_eq_operand ~ctx:"if-ge-accept" ~line b )
              with
              | Ok left, Ok right ->
                  Ok
                    (Ast.If
                       (Ast.Le (right, left), Ast.Accept, Ast.Reject "else"))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              fail ~line
                "if-ge-accept expects two operands (if-ge-accept <int|id> \
                 <int|id>)")
      | "require-eq" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_eq_operand ~ctx:"require-eq" ~line a,
                  parse_eq_operand ~ctx:"require-eq" ~line b )
              with
              | Ok left, Ok right ->
                  Ok (Ast.Require (Ast.Eq (left, right), "require-eq"))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              fail ~line
                "require-eq expects two operands (require-eq <int|id> \
                 <int|id>)")
      | "require-ne" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_eq_operand ~ctx:"require-ne" ~line a,
                  parse_eq_operand ~ctx:"require-ne" ~line b )
              with
              | Ok left, Ok right ->
                  Ok (Ast.Require (Ast.Ne (left, right), "require-ne"))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              fail ~line
                "require-ne expects two operands (require-ne <int|id> \
                 <int|id>)")
      | "require-lt" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_eq_operand ~ctx:"require-lt" ~line a,
                  parse_eq_operand ~ctx:"require-lt" ~line b )
              with
              | Ok left, Ok right ->
                  Ok (Ast.Require (Ast.Lt (left, right), "require-lt"))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              fail ~line
                "require-lt expects two operands (require-lt <int|id> \
                 <int|id>)")
      | "require-le" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_eq_operand ~ctx:"require-le" ~line a,
                  parse_eq_operand ~ctx:"require-le" ~line b )
              with
              | Ok left, Ok right ->
                  Ok (Ast.Require (Ast.Le (left, right), "require-le"))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              fail ~line
                "require-le expects two operands (require-le <int|id> \
                 <int|id>)")
      | "require-gt" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_eq_operand ~ctx:"require-gt" ~line a,
                  parse_eq_operand ~ctx:"require-gt" ~line b )
              with
              | Ok left, Ok right ->
                  (* a > b ≡ b < a *)
                  Ok (Ast.Require (Ast.Lt (right, left), "require-gt"))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              fail ~line
                "require-gt expects two operands (require-gt <int|id> \
                 <int|id>)")
      | "require-ge" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_eq_operand ~ctx:"require-ge" ~line a,
                  parse_eq_operand ~ctx:"require-ge" ~line b )
              with
              | Ok left, Ok right ->
                  (* a ≥ b ≡ b ≤ a *)
                  Ok (Ast.Require (Ast.Le (right, left), "require-ge"))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              fail ~line
                "require-ge expects two operands (require-ge <int|id> \
                 <int|id>)")
      | "require-between" -> (
          match rest with
          | [ lo; x; hi ] -> (
              match
                ( parse_eq_operand ~ctx:"require-between" ~line lo,
                  parse_eq_operand ~ctx:"require-between" ~line x,
                  parse_eq_operand ~ctx:"require-between" ~line hi )
              with
              | Ok loe, Ok xe, Ok hie ->
                  Ok
                    (Ast.Seq
                       ( Ast.Require (Ast.Le (loe, xe), "require-between-lo"),
                         Ast.Require (Ast.Le (xe, hie), "require-between-hi") ))
              | Error m, _, _ | _, Error m, _ | _, _, Error m -> Error m)
          | _ ->
              fail ~line
                "require-between expects three operands (require-between <lo> \
                 <x> <hi>)")
      | "lovelace-leq" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_int ~ctx:"lovelace-leq" ~line a,
                  parse_int ~ctx:"lovelace-leq" ~line b )
              with
              | Ok need, Ok have ->
                  Ok
                    (Ast.RequireLovelaceLeq
                       {
                         need;
                         have;
                         message = "lovelace-insufficient";
                       })
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              fail ~line
                "lovelace-leq expects two integers (lovelace-leq <need> \
                 <have>)")
      | "require-value-leq" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_int ~ctx:"require-value-leq" ~line a,
                  parse_int ~ctx:"require-value-leq" ~line b )
              with
              | Ok need_lovelace, Ok have_lovelace ->
                  Ok
                    (Ast.RequireValueLeq
                       {
                         need_lovelace;
                         have_lovelace;
                         need_assets = [];
                         have_assets = [];
                         message = "value-insufficient";
                       })
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              fail ~line
                "require-value-leq expects two integers (require-value-leq \
                 <need_lovelace> <have_lovelace>)")
      | "require-len" -> (
          match rest with
          | [ name; ntok ] -> (
              match parse_int ~ctx:"require-len" ~line ntok with
              | Error m -> Error m
              | Ok n -> (
                  match List.assoc_opt name !current_bounds_rd with
                  | None ->
                      fail ~line
                        (Printf.sprintf
                           "require-len unknown bound %S (declare with 'bound \
                            %s <max>')"
                           name name)
                  | Some max_len ->
                      if n < 0 then
                        fail ~line "require-len length must be ≥ 0"
                      else if n > max_len then
                        Ok
                          (Ast.Require
                             ( Ast.Bool false,
                               Printf.sprintf
                                 "BOUND_EXCEEDED: %s len %d > max %d" name n
                                 max_len ))
                      else Ok (Ast.Require (Ast.Bool true, "require-len"))))
          | _ ->
              fail ~line "require-len expects 'require-len <name> <len>'")
      | "threshold" -> (
          (* threshold <need> of <present> *)
          match rest with
          | [ need_tok; "of"; present_tok ] | [ need_tok; "OF"; present_tok ]
            -> (
              match
                ( parse_eq_operand ~ctx:"threshold" ~line need_tok,
                  parse_eq_operand ~ctx:"threshold" ~line present_tok )
              with
              | Ok need, Ok present ->
                  Ok (Ast.Require (Ast.Le (need, present), "threshold"))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              fail ~line
                "threshold expects 'threshold <need> of <present>'")
      | other ->
          fail ~line
            (Printf.sprintf
               "unknown body keyword %S (expected accept | reject | let | \
                require-* | require-schema-lock | if-true-accept | \
                if-eq-accept | if-eq | if-lt | if-le | case | lovelace-leq | \
                require-value-leq | require-len | threshold)"
               other))

(** Fold body items: [Bind] wraps remainder as [Let]; [Stmt] right-folds
    via [Seq]. *)
let rec assemble_body (items : body_item list) : (Ast.stmt, E.t) result =
  match items with
  | [] ->
      fail
        "missing body (accept | reject | let | require-* | if-* | case | \
         lovelace-leq | require-value-leq)"
  | [ Stmt s ] -> Ok s
  | [ Bind (x, _) ] ->
      fail (Printf.sprintf "let %s = … needs a following body statement" x)
  | Bind (x, e) :: rest -> (
      match assemble_body rest with
      | Error m -> Error m
      | Ok body -> Ok (Ast.Let (x, e, body)))
  | Stmt s :: rest -> (
      match assemble_body rest with
      | Error m -> Error m
      | Ok tail -> Ok (Ast.Seq (s, tail)))

(** Parse a sequence of body items until a stop keyword (exclusive).

    [stop] returns true for the first line that ends the sequence.
    Used for [if]/[else]/[when]/[case] arm bodies.
    [schema] enables [require-schema-lock]. *)
let rec parse_items_until ~(schema : Ast.schema_decl option)
    ~(functions : Ast.fun_decl list ref) ~(stop : string list -> bool)
    (lines : nline list) : (body_item list * nline list, E.t) result =
  match lines with
  | [] -> Ok ([], [])
  | nl :: rest -> (
      let toks = tokens nl.text in
      if stop toks then Ok ([], lines)
      else
        match toks with
        | [] -> parse_items_until ~schema ~functions ~stop rest
        | kw :: args -> (
            match lower_ascii kw with
            | "list" -> (
                (* list name v1 v2 … → binds name_len, present + require-len fold *)
                match args with
                | [] -> fail ~line:nl.line ~text:nl.text "list needs a bound name"
                | name :: val_toks -> (
                    let rec parse_ints acc = function
                      | [] -> Ok (List.rev acc)
                      | t :: ts -> (
                          match int_of_string_opt t with
                          | Some n -> parse_ints (n :: acc) ts
                          | None ->
                              fail ~line:nl.line ~text:nl.text
                                (Printf.sprintf
                                   "list expects integers, got %S" t))
                    in
                    match parse_ints [] val_toks with
                    | Error m -> Error m
                    | Ok [] ->
                        fail ~line:nl.line ~text:nl.text "list expects at least one integer"
                    | Ok vals -> (
                        let len = List.length vals in
                        let present =
                          List.fold_left
                            (fun a x -> if x <> 0 then a + 1 else a)
                            0 vals
                        in
                        match List.assoc_opt name !current_bounds_rd with
                        | None ->
                            fail ~line:nl.line ~text:nl.text
                              (Printf.sprintf
                                 "list unknown bound %S (declare with 'bound \
                                  %s <max>')"
                                 name name)
                        | Some max_len ->
                            let req =
                              if len > max_len then
                                Ast.Require
                                  ( Ast.Bool false,
                                    Printf.sprintf
                                      "BOUND_EXCEEDED: %s len %d > max %d" name
                                      len max_len )
                              else Ast.Require (Ast.Bool true, "list-ok")
                            in
                            let items =
                              [
                                Bind (name ^ "_len", Ast.Int len);
                                Bind ("present", Ast.Int present);
                                Stmt req;
                              ]
                            in
                            match
                              parse_items_until ~schema ~functions ~stop rest
                            with
                            | Error m -> Error m
                            | Ok (more_items, leftover) ->
                                Ok (items @ more_items, leftover))))
            | "let" -> (
                match args with
                | id :: eq :: rhs when eq = "=" -> (
                    match
                      ( parse_let_id ~line:nl.line id,
                        parse_expr ~line:nl.line rhs )
                    with
                    | Error m, _ | _, Error m -> Error m
                    | Ok name, Ok e -> (
                        match
                          parse_items_until ~schema ~functions ~stop rest
                        with
                        | Error m -> Error m
                        | Ok (items, more) ->
                            Ok (Bind (name, e) :: items, more)))
                | _ ->
                    fail ~line:nl.line ~text:nl.text
                      "let expects 'let <id> = <expr>' (spaces around =)")
            | "function" -> (
                (* Block: function name p1 p2 \n <body> \n end-function *)
                match args with
                | [] -> fail ~line:nl.line ~text:nl.text "function needs a name"
                | name :: fparams -> (
                    match
                      parse_items_until ~schema ~functions
                        ~stop:(function
                          | k :: _ when lower_ascii k = "end-function" ->
                              true
                          | _ -> false)
                        rest
                    with
                    | Error m -> Error m
                    | Ok (items, after) -> (
                        match after with
                        | end_nl :: more
                          when match tokens end_nl.text with
                               | k :: _ when lower_ascii k = "end-function" ->
                                   true
                               | _ -> false -> (
                            match assemble_body items with
                            | Error m -> Error m
                            | Ok body ->
                                let fd =
                                  {
                                    Ast.fun_name = name;
                                    fun_params = fparams;
                                    fun_body = Ast.Block body;
                                  }
                                in
                                functions := !functions @ [ fd ];
                                parse_items_until ~schema ~functions ~stop more)
                        | _ ->
                            fail ~line:nl.line ~text:nl.text
                              ("function " ^ name ^ ": missing end-function"))))
            | "call" -> (
                (* Statement call: call f a b … *)
                match args with
                | [] -> fail ~line:nl.line ~text:nl.text "call needs a function name"
                | f :: arg_toks -> (
                    match parse_let_id ~line:nl.line f with
                    | Error m -> Error m
                    | Ok fname -> (
                        let rec go acc = function
                          | [] -> Ok (List.rev acc)
                          | t :: ts -> (
                              match
                                parse_eq_operand ~ctx:"call" ~line:nl.line t
                              with
                              | Error m -> Error m
                              | Ok e -> go (e :: acc) ts)
                        in
                        match go [] arg_toks with
                        | Error m -> Error m
                        | Ok es -> (
                            match
                              parse_items_until ~schema ~functions ~stop rest
                            with
                            | Error m -> Error m
                            | Ok (items, more) ->
                                Ok
                                  ( Stmt (Ast.Call_stmt (fname, es)) :: items,
                                    more )))))
            | "case" -> (
                match parse_case_block ~schema ~functions nl rest with
                | Error m -> Error m
                | Ok (stmt, more) -> (
                    match parse_items_until ~schema ~functions ~stop more with
                    | Error m -> Error m
                    | Ok (items, more') ->
                        Ok (Stmt stmt :: items, more')))
            | "if-eq" | "if-ne" | "if-lt" | "if-le" | "if-gt" | "if-ge" -> (
                match
                  parse_if_block ~schema ~functions ~kw:(lower_ascii kw) nl
                    rest
                with
                | Error m -> Error m
                | Ok (stmt, more) -> (
                    match parse_items_until ~schema ~functions ~stop more with
                    | Error m -> Error m
                    | Ok (items, more') ->
                        Ok (Stmt stmt :: items, more')))
            | "else" | "end-if" | "when" | "otherwise" | "end-case" ->
                if stop toks then Ok ([], lines)
                else
                  fail ~line:nl.line ~text:nl.text
                    (Printf.sprintf "unexpected %S (block structure error)" kw)
            | _ -> (
                match parse_simple_stmt ~line:nl.line ~schema toks with
                | Error m -> Error m
                | Ok stmt -> (
                    match parse_items_until ~schema ~functions ~stop rest with
                    | Error m -> Error m
                    | Ok (items, more) -> Ok (Stmt stmt :: items, more)))))

and items_to_stmt ~line:_ (items : body_item list) :
    (Ast.stmt, E.t) result =
  assemble_body items

and parse_case_block ~(schema : Ast.schema_decl option)
    ~(functions : Ast.fun_decl list ref) (open_nl : nline)
    (rest : nline list) : (Ast.stmt * nline list, E.t) result =
  let toks = tokens open_nl.text in
  match toks with
  | kw :: [ scrut_tok ] when lower_ascii kw = "case" -> (
      match parse_eq_operand ~ctx:"case" ~line:open_nl.line scrut_tok with
      | Error m -> Error m
      | Ok scrut ->
          let rec parse_arms (lines : nline list)
              (acc : (Ast.expr * (string * Ast.expr) list * Ast.stmt) list)
              (other : Ast.stmt option) :
              (Ast.stmt * nline list, E.t) result =
            match lines with
            | [] -> fail ~line:open_nl.line ~text:open_nl.text "case: missing end-case"
            | nl :: more -> (
                match tokens nl.text with
                | [] ->
                    fail ~line:nl.line ~text:nl.text
                      "case body expects when | otherwise | end-case"
                | k :: args -> (
                    match lower_ascii k with
                    | "when" -> (
                        match args with
                        | [ pat ] -> (
                            match parse_when_pat ~line:nl.line pat with
                            | Error m -> Error m
                            | Ok (pat_e, binds) -> (
                                match
                                  parse_items_until ~schema ~functions
                                    ~stop:(function
                                      | sk :: _ ->
                                          let sk = lower_ascii sk in
                                          sk = "when" || sk = "otherwise"
                                          || sk = "end-case"
                                      | [] -> false)
                                    more
                                with
                                | Error m -> Error m
                                | Ok (items, after) -> (
                                    match items_to_stmt ~line:nl.line items with
                                    | Error m -> Error m
                                    | Ok body ->
                                        parse_arms after
                                          ((pat_e, binds, body) :: acc) other)))
                        | _ ->
                            fail ~line:nl.line ~text:nl.text
                              "when expects one pattern (when \
                               <int|id|Tag(bind)>)")
                    | "otherwise" -> (
                        if Option.is_some other then
                          fail ~line:nl.line ~text:nl.text "duplicate otherwise in case"
                        else
                          match
                            parse_items_until ~schema ~functions
                              ~stop:(function
                                | sk :: _ -> lower_ascii sk = "end-case"
                                | [] -> false)
                              more
                          with
                          | Error m -> Error m
                          | Ok (items, after) -> (
                              match items_to_stmt ~line:nl.line items with
                              | Error m -> Error m
                              | Ok body ->
                                  parse_arms after acc (Some body)))
                    | "end-case" ->
                        let otherwise =
                          match other with
                          | Some s -> s
                          | None -> Ast.Reject "case-no-match"
                        in
                        if acc = [] then
                          fail ~line:open_nl.line ~text:open_nl.text
                            "case needs at least one when arm"
                        else
                          let arms_rev = List.rev acc in
                          let has_otherwise = Option.is_some other in
                          (* Exhaustiveness check sees patterns without binds. *)
                          let arms_for_check =
                            List.map
                              (fun (p, _binds, b) -> (p, b))
                              arms_rev
                          in
                          (match
                             check_case_exhaustiveness_rd ~line:open_nl.line
                               ~has_otherwise arms_for_check
                           with
                          | Error m -> Error m
                          | Ok () ->
                              Ok
                                ( build_case_rd ~scrut ~raw_arms:arms_rev
                                    ~otherwise,
                                  more ))
                    | _ ->
                        fail ~line:nl.line ~text:nl.text
                          "case body expects when | otherwise | end-case"))
          in
          parse_arms rest [] None)
  | kw :: _ when lower_ascii kw = "case" ->
      fail ~line:open_nl.line ~text:open_nl.text "case expects 'case <int|id>'"
  | _ -> fail ~line:open_nl.line ~text:open_nl.text "internal: parse_case_block"

and first_kw (nl : nline) : string option =
  match tokens nl.text with
  | k :: _ -> Some (lower_ascii k)
  | [] -> None

and parse_if_block ~(schema : Ast.schema_decl option)
    ~(functions : Ast.fun_decl list ref) ~kw (open_nl : nline)
    (rest : nline list) : (Ast.stmt * nline list, E.t) result =
  let toks = tokens open_nl.text in
  match toks with
  | _ :: a :: b :: [] -> (
      match
        ( parse_eq_operand ~ctx:kw ~line:open_nl.line a,
          parse_eq_operand ~ctx:kw ~line:open_nl.line b )
      with
      | Error m, _ | _, Error m -> Error m
      | Ok left, Ok right ->
          let cond =
            match kw with
            | "if-eq" -> Ast.Eq (left, right)
            | "if-ne" -> Ast.Ne (left, right)
            | "if-lt" -> Ast.Lt (left, right)
            | "if-le" -> Ast.Le (left, right)
            | "if-gt" -> Ast.Lt (right, left)
            | "if-ge" -> Ast.Le (right, left)
            | _ -> Ast.Eq (left, right)
          in
          (match
             parse_items_until ~schema ~functions
               ~stop:(function
                 | k :: _ ->
                     let k = lower_ascii k in
                     k = "else" || k = "end-if"
                 | [] -> false)
               rest
           with
          | Error m -> Error m
          | Ok (then_items, after_then) -> (
              match items_to_stmt ~line:open_nl.line then_items with
              | Error m -> Error m
              | Ok then_s -> (
                  match after_then with
                  | nl :: more when first_kw nl = Some "else" -> (
                      match
                        parse_items_until ~schema ~functions
                          ~stop:(function
                            | k :: _ -> lower_ascii k = "end-if"
                            | [] -> false)
                          more
                      with
                      | Error m -> Error m
                      | Ok (else_items, after_else) -> (
                          match items_to_stmt ~line:nl.line else_items with
                          | Error m -> Error m
                          | Ok else_s -> (
                              match after_else with
                              | nl2 :: more2 when first_kw nl2 = Some "end-if"
                                ->
                                  Ok (Ast.If (cond, then_s, else_s), more2)
                              | _ ->
                                  fail ~line:open_nl.line ~text:open_nl.text
                                    (kw ^ ": missing end-if after else"))))
                  | nl :: more when first_kw nl = Some "end-if" ->
                      Ok (Ast.If (cond, then_s, Ast.Reject "else"), more)
                  | _ ->
                      fail ~line:open_nl.line ~text:open_nl.text (kw ^ ": missing else or end-if")))))
  | _ ->
      fail ~line:open_nl.line ~text:open_nl.text
        (kw ^ " expects '" ^ kw ^ " <int|id> <int|id>'")

let is_header_keyword (kw : string) : bool =
  match lower_ascii kw with
  | "params" | "purpose" | "redeemer" | "schema" | "type" | "function" | "bound"
    ->
      true
  | _ -> false

(** Parse [field:Type] tokens into (name, typ) pairs. *)
let parse_schema_fields ~line (toks : string list) :
    ((string * string) list, E.t) result =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | t :: rest -> (
        match String.split_on_char ':' t with
        | [ name; typ ]
          when String.trim name <> "" && String.trim typ <> "" ->
            loop ((String.trim name, String.trim typ) :: acc) rest
        | _ ->
            fail ~line
              (Printf.sprintf "schema field expects name:Type, got %S" t))
  in
  loop [] toks

let known_type_name (types : Ast.type_decl list) (typ : string) : bool =
  List.exists (String.equal typ) builtin_type_names
  || List.exists
       (function
         | Ast.Enum { name; _ }
         | Ast.Variant { name; _ }
         | Ast.Record { name; _ } | Ast.Subrange { name; _ } ->
             String.equal name typ)
       types

let validate_schema_field_types ~line (types : Ast.type_decl list)
    (fields : (string * string) list) : (unit, E.t) result =
  let rec loop = function
    | [] -> Ok ()
    | (fname, typ) :: rest ->
        if known_type_name types typ then loop rest
        else
          fail ~line
            (Printf.sprintf
               "schema field %S has unknown type %S (declare with 'type %s \
                enum …' or use a builtin)"
               fname typ typ)
  in
  loop fields

(** Consume optional headers: params/purpose/redeemer/schema/type/bound. *)
let parse_headers (lines : nline list) :
    ( string list
      * Cabol_kernel.Script_context.purpose option
      * Ast.redeemer_tag option
      * Ast.schema_decl option
      * Ast.type_decl list
      * Ast.fun_decl list
      * nline list,
      E.t )
    result =
  let rec loop ~params ~purpose ~redeemer ~schema ~types ~functions ~bounds
      ~params_seen ~purpose_seen ~redeemer_seen ~schema_seen rest =
    match rest with
    | [] ->
        current_bounds_rd := List.rev bounds;
        current_types_rd := List.rev types;
        Ok
          ( params,
            purpose,
            redeemer,
            schema,
            List.rev types,
            List.rev functions,
            [] )
    | nl :: more -> (
        match tokens nl.text with
        | [] ->
            loop ~params ~purpose ~redeemer ~schema ~types ~functions ~bounds
              ~params_seen ~purpose_seen ~redeemer_seen ~schema_seen more
        | kw :: args when is_header_keyword kw -> (
            match lower_ascii kw with
            | "params" ->
                if params_seen then fail ~line:nl.line ~text:nl.text "duplicate params line"
                else
                  let params = if args = [] then [ "ctx" ] else args in
                  loop ~params ~purpose ~redeemer ~schema ~types ~functions
                    ~bounds ~params_seen:true ~purpose_seen ~redeemer_seen
                    ~schema_seen more
            | "function" -> (
                (* Pure: function name p… = <expr>
                   Block: function name p…   (body until end-function; not a header) *)
                let rec split_eq acc = function
                  | [] -> fail "no-eq"
                  | "=" :: rhs -> Ok (List.rev acc, rhs)
                  | x :: xs -> split_eq (x :: acc) xs
                in
                match split_eq [] args with
                | Error _ ->
                    (* No '=': block function starts in body stream, not header. *)
                    Ok
                      ( params,
                        purpose,
                        redeemer,
                        schema,
                        List.rev types,
                        List.rev functions,
                        nl :: more )
                | Ok ([], _) -> fail ~line:nl.line ~text:nl.text "function needs a name"
                | Ok (name :: fparams, rhs) -> (
                    match parse_expr ~line:nl.line rhs with
                    | Error m -> Error m
                    | Ok body ->
                        let fd =
                          {
                            Ast.fun_name = name;
                            fun_params = fparams;
                            fun_body = Ast.Pure body;
                          }
                        in
                        loop ~params ~purpose ~redeemer ~schema ~types
                          ~functions:(fd :: functions) ~bounds ~params_seen
                          ~purpose_seen ~redeemer_seen ~schema_seen more))
            | "type" -> (

                (* type Name enum|variant Tag…  |  type Name record f:T … *)
                let type_named n =
                  List.exists
                    (function
                      | Ast.Enum { name; _ }
                      | Ast.Variant { name; _ }
                      | Ast.Record { name; _ } | Ast.Subrange { name; _ } ->
                          String.equal name n)
                    types
                in
                match args with
                | name :: kind :: tags
                  when lower_ascii kind = "enum" && tags <> [] ->
                    if type_named name then
                      fail ~line:nl.line ~text:nl.text
                        (Printf.sprintf "duplicate type %S" name)
                    else
                      let td = Ast.Enum { name; tags } in
                      loop ~params ~purpose ~redeemer ~schema ~functions
                        ~types:(td :: types) ~bounds ~params_seen ~purpose_seen
                        ~redeemer_seen ~schema_seen more
                | name :: kind :: tags
                  when lower_ascii kind = "variant" && tags <> [] ->
                    if type_named name then
                      fail ~line:nl.line ~text:nl.text
                        (Printf.sprintf "duplicate type %S" name)
                    else
                      let td = Ast.Variant { name; tags } in
                      loop ~params ~purpose ~redeemer ~schema ~functions
                        ~types:(td :: types) ~bounds ~params_seen ~purpose_seen
                        ~redeemer_seen ~schema_seen more
                | name :: kind :: field_toks
                  when lower_ascii kind = "record" && field_toks <> [] -> (
                    if type_named name then
                      fail ~line:nl.line ~text:nl.text
                        (Printf.sprintf "duplicate type %S" name)
                    else
                      match parse_schema_fields ~line:nl.line field_toks with
                      | Error m -> Error m
                      | Ok fields ->
                          let td = Ast.Record { name; fields } in
                          loop ~params ~purpose ~redeemer ~schema ~functions
                            ~types:(td :: types) ~bounds ~params_seen ~purpose_seen
                            ~redeemer_seen ~schema_seen more)
                | _ ->
                    fail ~line:nl.line ~text:nl.text
                      "type expects 'type <Name> enum|variant <Tag>…' or \
                       'type <Name> record field:Type …'");
            | "schema" -> (
                if schema_seen then fail ~line:nl.line ~text:nl.text "duplicate schema line"
                else
                  match args with
                  | name :: ver :: fields -> (
                      match int_of_string_opt ver with
                      | None ->
                          fail ~line:nl.line ~text:nl.text
                            "schema expects 'schema <Name> <version> \
                             field:Type …'"
                      | Some schema_version -> (
                          match parse_schema_fields ~line:nl.line fields with
                          | Error m -> Error m
                          | Ok fl -> (
                              match
                                validate_schema_field_types ~line:nl.line
                                  (List.rev types) fl
                              with
                              | Error m -> Error m
                              | Ok () ->
                                  let schema =
                                    Some
                                      {
                                        Ast.schema_name = name;
                                        schema_version;
                                        fields = fl;
                                      }
                                  in
                                  loop ~params ~purpose ~redeemer ~schema ~functions
                                    ~types ~bounds ~params_seen ~purpose_seen
                                    ~redeemer_seen ~schema_seen:true more)))
                  | _ ->
                      fail ~line:nl.line ~text:nl.text
                        "schema expects 'schema <Name> <version> field:Type …'")
            | "bound" -> (
                match args with
                | [ name; max_tok ] -> (
                    match int_of_string_opt max_tok with
                    | None ->
                        fail ~line:nl.line ~text:nl.text
                          "bound expects 'bound <name> <max_len>'"
                    | Some max_len ->
                        if max_len < 0 then
                          fail ~line:nl.line ~text:nl.text "bound max_len must be ≥ 0"
                        else if List.exists (fun (n, _) -> String.equal n name) bounds
                        then
                          fail ~line:nl.line ~text:nl.text
                            (Printf.sprintf "duplicate bound %S" name)
                        else
                          loop ~params ~purpose ~redeemer ~schema ~types
                            ~functions ~bounds:((name, max_len) :: bounds)
                            ~params_seen ~purpose_seen ~redeemer_seen
                            ~schema_seen more)
                | _ ->
                    fail ~line:nl.line ~text:nl.text "bound expects 'bound <name> <max_len>'")
            | "purpose" -> (
                if purpose_seen then fail ~line:nl.line ~text:nl.text "duplicate purpose line"
                else
                  match args with
                  | [ tok ] -> (
                      match parse_purpose_token ~line:nl.line tok with
                      | Error m -> Error m
                      | Ok p ->
                          loop ~params ~purpose:(Some p) ~redeemer ~schema ~functions
                            ~types ~bounds ~params_seen ~purpose_seen:true
                            ~redeemer_seen ~schema_seen more)
                  | _ ->
                      fail ~line:nl.line ~text:nl.text
                        "purpose expects one token (purpose \
                         spending|minting|...)")
            | "redeemer" -> (
                if redeemer_seen then
                  fail ~line:nl.line ~text:nl.text "duplicate redeemer line"
                else
                  match args with
                  | [ tok ] -> (
                      match parse_redeemer_token ~line:nl.line tok with
                      | Error m -> Error m
                      | Ok tag ->
                          loop ~params ~purpose ~redeemer:(Some tag) ~schema ~functions
                            ~types ~bounds ~params_seen ~purpose_seen
                            ~redeemer_seen:true ~schema_seen more)
                  | _ ->
                      fail ~line:nl.line ~text:nl.text
                        "redeemer expects one token (redeemer \
                         unit|true|false|<int>|opaque)")
            | _ -> fail ~line:nl.line ~text:nl.text "internal header keyword mismatch")
        | _ ->
            current_bounds_rd := List.rev bounds;
            current_types_rd := List.rev types;
            Ok (params, purpose, redeemer, schema, List.rev types, List.rev functions, rest))
  in
  loop ~params:[ "ctx" ] ~purpose:None ~redeemer:None ~schema:None ~types:[]
    ~functions:[] ~bounds:[] ~params_seen:false ~purpose_seen:false
    ~redeemer_seen:false ~schema_seen:false lines


(** Structural Wirth framing: an actual [BEGIN_KW] token from the shared
    lexer. Comments are skipped by [Lexer.token]; identifiers/comments that
    merely spell "begin" do not count. Return as soon as [BEGIN_KW] appears so
    a later [Lexer.Error] (e.g. [@] after [accept]) cannot erase framing. *)
let source_has_begin_kw (src : string) : bool =
  let lexbuf = Lexing.from_string src in
  let rec loop () =
    try
      match Lexer.token lexbuf with
      | Parser.EOF -> false
      | Parser.BEGIN_KW -> true
      | _ -> loop ()
    with Lexer.Error _ -> false
  in
  loop ()

(** W6-010: detect Wirth dual-parse surface via real [BEGIN_KW], not substrings. *)
let looks_like_wirth (src : string) : bool = source_has_begin_kw src

(** Tokenize a Wirth line: split whitespace and isolate [:=] [;] [.] as tokens. *)
let wirth_tokens (s : string) : string list =
  let buf = Buffer.create 16 in
  let out = ref [] in
  let flush () =
    if Buffer.length buf > 0 then (
      out := Buffer.contents buf :: !out;
      Buffer.clear buf)
  in
  let n = String.length s in
  let rec go i =
    if i >= n then flush ()
    else
      let c = s.[i] in
      if c = ' ' || c = '\t' then (
        flush ();
        go (i + 1))
      else if i + 1 < n && c = ':' && s.[i + 1] = '=' then (
        flush ();
        out := ":=" :: !out;
        go (i + 2))
      else if c = ';' || c = '.' || c = ':' then (
        flush ();
        out := String.make 1 c :: !out;
        go (i + 1))
      else (
        Buffer.add_char buf c;
        go (i + 1))
  in
  go 0;
  List.rev !out

(** Parse a minimal Wirth body into Ast.stmt (W6-010/011/012).

    Supports a sequence of [id := expr] bindings followed by a terminal
    [accept]/[reject]/[case … of]. *)
let wirth_parse_stmts ~(line : int) (toks : string list) :
    (Ast.stmt, E.t) result =
  let toks = List.filter (fun t -> t <> ";") toks in
  let rec parse_one toks =
    match toks with
    | [] -> fail ~line "empty statement in begin…end"
    | t :: [] when lower_ascii t = "accept" -> Ok (Ast.Accept, [])
    | t :: msg :: rest when lower_ascii t = "reject" && rest = [] ->
        Ok (Ast.Reject (String.trim msg), [])
    | t :: msg :: rest
      when lower_ascii t = "reject"
           && (rest = []
              || lower_ascii (List.hd rest) = "accept"
              || lower_ascii (List.hd rest) = "case"
              || List.hd rest = ":="
              || false) ->
        (* reject is terminal; only consume msg *)
        Ok (Ast.Reject (String.trim msg), rest)
    | id :: ":=" :: rest when rest <> [] ->
        (* Bind until next := keyword-ish boundary: consume one operand token
           or integer; residual after operand continues. *)
        (match rest with
        | v :: more -> (
            match parse_eq_operand ~ctx:":=" ~line v with
            | Error m -> Error m
            | Ok e -> (
                match parse_seq more with
                | Error m -> Error m
                | Ok body -> Ok (Ast.Let (id, e, body), [])))
        | [] -> fail ~line ":= needs a right-hand side")
    | tcase :: scrut :: tof :: arms
      when lower_ascii tcase = "case" && lower_ascii tof = "of" ->
        let rec parse_arms acc = function
          | [] -> fail ~line "case of: missing end"
          | t :: rest when lower_ascii t = "end" -> (
              match rest with
              | [] | [ "." ] -> Ok (List.rev acc, None)
              | _ -> fail ~line "case of: trailing tokens after end")
          | t :: rest when lower_ascii t = "else" -> (
              let rest = match rest with ":" :: r -> r | r -> r in
              match rest with
              | a :: _ when lower_ascii a = "accept" ->
                  Ok (List.rev acc, Some Ast.Accept)
              | a :: msg :: _ when lower_ascii a = "reject" ->
                  Ok (List.rev acc, Some (Ast.Reject (String.trim msg)))
              | _ -> fail ~line "case of: else arm expects accept|reject")
          | ntok :: ":" :: a :: more when lower_ascii a = "accept" -> (
              match int_of_string_opt ntok with
              | None -> fail ~line ("case arm expects int tag, got " ^ ntok)
              | Some n ->
                  parse_arms
                    (((Ast.Int n : Ast.expr), [], Ast.Accept) :: acc)
                    more)
          | ntok :: ":" :: a :: msg :: more when lower_ascii a = "reject" -> (
              match int_of_string_opt ntok with
              | None -> fail ~line ("case arm expects int tag, got " ^ ntok)
              | Some n ->
                  parse_arms
                    (((Ast.Int n : Ast.expr), [], Ast.Reject (String.trim msg))
                    :: acc)
                    more)
          | other :: _ ->
              fail ~line (Printf.sprintf "case of: unexpected token %S" other)
        in
        (match parse_arms [] arms with
        | Error m -> Error m
        | Ok (raw_arms, otherwise) ->
            let otherwise =
              Option.value otherwise ~default:(Ast.Reject "case")
            in
            Ok
              ( build_case_rd ~scrut:(Ast.Var scrut) ~raw_arms ~otherwise,
                [] ))
    | other ->
        fail ~line
          (Printf.sprintf
             "Wirth stmt: expected accept | reject | id := expr | case … of, got \
              %S"
             (String.concat " " other))
  and parse_seq toks =
    match toks with
    | [] -> Ok Ast.Accept (* trailing empty after last bind → accept? no *)
    | _ -> (
        match parse_one toks with
        | Error m -> Error m
        | Ok (stmt, []) -> Ok stmt
        | Ok (stmt, more) -> (
            match parse_seq more with
            | Error m -> Error m
            | Ok rest -> Ok (Ast.Seq (stmt, rest))))
  in
  (* Prefer pure parse_one for whole body (handles Let chaining via :=). *)
  match parse_one toks with
  | Error m -> Error m
  | Ok (stmt, []) -> Ok stmt
  | Ok (stmt, more) -> (
      match parse_seq more with
      | Error m -> Error m
      | Ok rest -> Ok (Ast.Seq (stmt, rest)))

(** W6-010 dual-parse: [program Name; … begin … end.] → existing Ast. *)
let wirth_of_string (src : string) : (Ast.program, E.t) result =
  let lines = numbered_lines src in
  match lines with
  | [] -> fail "empty Wirth source"
  | first :: rest -> (
      let t0 = wirth_tokens first.text in
      match t0 with
      | tprog :: name :: rest0 when lower_ascii tprog = "program" ->
          let name = String.trim name in
          if name = "" then fail ~line:first.line ~text:first.text "empty program name"
          else
            let _rest0 =
              match rest0 with
              | ";" :: r -> r
              | r -> r
            in
            let rec find_begin binds = function
              | [] -> fail "Wirth: missing begin"
              | nl :: more -> (
                  match List.map lower_ascii (wirth_tokens nl.text) with
                  | "begin" :: _ -> Ok (List.rev binds, more)
                  | "var" :: _rest_toks ->
                      (* Minimal: var x: integer[; y: boolean] — defaults 0/false. *)
                      let rec parse_vars acc = function
                        | [] -> acc
                        | id :: ":" :: ty :: rest ->
                            let e =
                              match ty with
                              | "boolean" -> (Ast.Bool false : Ast.expr)
                              | _ -> (Ast.Int 0 : Ast.expr)
                            in
                            let rest =
                              match rest with
                              | ";" :: r -> r
                              | r -> r
                            in
                            parse_vars ((id, e) :: acc) rest
                        | _ :: rest -> parse_vars acc rest
                      in
                      let raw = wirth_tokens nl.text in
                      (* drop leading var *)
                      let after =
                        match raw with
                        | t :: r when lower_ascii t = "var" -> r
                        | r -> r
                      in
                      find_begin (parse_vars binds after) more
                  | toks when List.mem "begin" toks -> Ok (List.rev binds, more)
                  | _ -> find_begin binds more)
            in
            (match find_begin [] rest with
            | Error m -> Error m
            | Ok (var_binds, after_begin) ->
                let rec take_body acc = function
                  | [] ->
                      fail ~line:first.line ~text:first.text
                        "Wirth: missing end. (expected 'end.' to close begin…end)"
                  | nl :: more -> (
                      match List.map lower_ascii (wirth_tokens nl.text) with
                      | "end" :: [] | "end" :: "." :: [] | "end." :: [] ->
                          Ok (List.rev acc)
                      | _ -> take_body (nl :: acc) more)
                in
                (match take_body [] after_begin with
                | Error m -> Error m
                | Ok body_lines ->
                    let all_toks =
                      List.concat_map
                        (fun nl -> wirth_tokens nl.text)
                        body_lines
                    in
                    let line =
                      match body_lines with
                      | nl :: _ -> nl.line
                      | [] -> first.line
                    in
                    (match wirth_parse_stmts ~line all_toks with
                    | Error m -> Error m
                    | Ok body0 ->
                        let body =
                          List.fold_right
                            (fun (id, e) b -> Ast.Let (id, e, b))
                            var_binds body0
                        in
                        Ok
                          {
                            Ast.name;
                            params = [ "ctx" ];
                            body;
                            purpose =
                              Some Cabol_kernel.Script_context.Spending;
                            spending_view = None;
                            script_argument = None;
                            target = None;
                            redeemer = None;
                            schema = None;
                            types = [];
                            script_params = [];
                            functions = [];
                          })))
      | _ -> fail ~line:first.line ~text:first.text "Wirth: expected 'program <Name>;'")

let line_oriented_of_string (src : string) : (Ast.program, E.t) result =
  match numbered_lines src with
  | [] -> fail "empty source"
  | first :: rest -> (
      match tokens first.text with
      | kw :: name :: extra when lower_ascii kw = "program" ->
          if extra <> [] then
            fail ~line:first.line ~text:first.text "program line is 'program <Name>' (one name)"
          else if String.trim name = "" then
            fail ~line:first.line ~text:first.text "empty program name"
          else (
            match parse_headers rest with
            | Error m -> Error m
            | Ok (params, purpose, redeemer, schema, types, functions, body_lines)
              -> (
                let functions_ref = ref functions in
                match
                  parse_items_until ~schema ~functions:functions_ref
                    ~stop:(fun _ -> false) body_lines
                with
                | Error m -> Error m
                | Ok (items, leftover) -> (
                    match leftover with
                    | nl :: _ ->
                        fail ~line:nl.line ~text:nl.text
                          (Printf.sprintf
                             "unexpected trailing line %S" nl.text)
                    | [] -> (
                        match assemble_body items with
                        | Error m -> Error m
                        | Ok body ->
                            Ok
                              {
                                Ast.name;
                                params;
                                body;
                                purpose;
                                spending_view = None;
                                script_argument = None;
                                target = None;
                                redeemer;
                                schema;
                                types;
                                script_params = [];
                                functions = !functions_ref;
                              }))))
      | _ ->
          fail ~line:first.line ~text:first.text
            "first non-empty line must be 'program <Name>'")

let of_string (src : string) : (Ast.program, E.t) result =
  if looks_like_wirth src then
    match wirth_of_string src with
    | Ok p -> Ok p
    | Error wirth_err -> (
        match line_oriented_of_string src with
        | Ok p -> Ok p
        | Error _ -> Error wirth_err)
  else line_oriented_of_string src

let of_file (path : string) : (Ast.program, E.t) result =
  match
    try Ok (In_channel.with_open_text path In_channel.input_all) with
    | Sys_error msg -> Error (E.io ~filename:path msg)
  with
  | Error e -> Error e
  | Ok src -> of_string src

end
