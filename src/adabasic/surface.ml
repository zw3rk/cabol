(** AdaBasic ABAS-0/4 surface: line-oriented keyword dialect.

    Supports a teaching subset:
      PROGRAM name
      PURPOSE SPENDING|MINTING|REWARDING|…      (ABAS-4; optional; six purposes)
      FUNCTION Name(a, b) = a + b               (ABAS-3 multi-arg pure fn)
      CONST name = n                            (ABAS-0 top-level int constant)
      TYPE Name IS ENUM tag, tag, ...           (enum declaration)
      DIM x AS INT = n | Name(args…)
      DIM b AS BOOL = true|false
      DIM s AS <Enum> = tag                      (enum Dim; tag must be declared)
      REQUIRE x > n | x >= n | x = n | x < n | x <= n | x <> n
      FOR i = lo TO hi UP TO n                  (ABAS-3 bounded loop)
        REQUIRE …
      NEXT
      IF name > n THEN ACCEPT ELSE REJECT msg   (single-line IF)
      IF name >|>=|=|<|<=|<> n THEN             (multi-line IF)
        ACCEPT | REJECT [msg]
      ELSE
        ACCEPT | REJECT [msg]
      END IF
      EVALUATE name                             (multi-line SELECT CASE)
        WHEN <literal>
          ACCEPT | REJECT [msg] | IF ... END IF
        WHEN OTHER
          ACCEPT | REJECT [msg] | IF ... END IF
      END EVALUATE
      SELECT CASE name                          (W6-023: EVALUATE sugar)
        CASE "tag" | n | true | false
          ACCEPT | REJECT [msg] | IF ... END IF
        CASE ELSE
          ACCEPT | REJECT [msg] | IF ... END IF
      END SELECT
      FOR EACH o IN SC.OUTPUTS >= N             (W6-021: residual sugar, no RESIDUAL kw)
      NEXT o                                    (lowers to Residual_sc_outputs_foreach)
      FOR EACH o IN SC.OUTPUTS                  (W6-021: deferred-threshold residual form)
      NEXT o
      REQUIRE Total >= N                        (Total = the loop's running sum)
      ACCEPT / REJECT [msg]

    [EVALUATE] scrutinises one bound variable (typically an enum Dim) and
    dispatches on the first [WHEN] arm whose literal pattern equals the
    folded scrutinee; [WHEN OTHER] is the catch-all. Arm bodies are a single
    terminal statement (ACCEPT / REJECT / single- or multi-line IF). Maps
    into [Basic_ir.Evaluate], which host-folds and lowers under [No_fields].
    [SELECT CASE] (W6-023) is the Ada/COBOL-syntax sugar for [EVALUATE]:
    CASE → WHEN, CASE ELSE → WHEN OTHER, END SELECT → END EVALUATE; it maps
    to the same [Evaluate] node (byte-identical UPLC).
    [FOR EACH o IN SC.OUTPUTS … NEXT o] (W6-021) is the dual-parse idiom of
    [FOR EACH RESIDUAL o IN SC.OUTPUTS >= N] — the COBOL/Ada loop shape
    WITHOUT the [RESIDUAL] keyword. It lowers to the same
    [Residual_sc_outputs_foreach] node (byte-identical UPLC to
    [REQUIRE SC_OUTPUTS_SUM >= N]); the threshold is inline ([>= N]) or
    deferred to a [REQUIRE Total >= N] line after [NEXT o].

    High-quality errors include line numbers. Maps into [Basic_ir]. *)

open Basic_ir
open Cabol_backend

type parse_error = { line : int; message : string }

let err line message = Error { line; message }

let trim = String.trim

let parse_int s =
  try Ok (int_of_string (trim s)) with _ -> Error ("not an int: " ^ s)

let tokens (s : string) : string list =
  s |> String.split_on_char ' '
  |> List.map trim
  |> List.filter (fun t -> t <> "")

(** Parse a function call "Add2(3, 4)" into [Call (name, args)].

    Args are int literals only (teaching surface). *)
let parse_call_expr (s : string) : (expr, string) result =
  let s = trim s in
  match String.index_opt s '(' with
  | None -> Error "expected function call Name(…)"
  | Some i ->
      let fname = String.sub s 0 i |> trim in
      if fname = "" then Error "empty function name in call"
      else if not (String.ends_with ~suffix:")" s) then
        Error "function call missing closing )"
      else
        let inside =
          String.sub s (i + 1) (String.length s - i - 2) |> trim
        in
        let arg_toks =
          if inside = "" then []
          else
            inside |> String.split_on_char ',' |> List.map trim
            |> List.filter (fun t -> t <> "")
        in
        let rec parse_args acc = function
          | [] -> Ok (List.rev acc)
          | t :: rest -> (
              match parse_int t with
              | Error m -> Error m
              | Ok n -> parse_args (Lit_int n :: acc) rest)
        in
        match parse_args [] arg_toks with
        | Error m -> Error m
        | Ok args ->
            if List.length args < 1 then
              Error "function call needs at least one argument"
            else Ok (Call (fname, args))

(** Is [tok] a BOOL literal (any case)? *)
let is_bool_literal (tok : string) : bool =
  match String.lowercase_ascii tok with "true" | "false" -> true | _ -> false

(** Split "DIM x AS INT = 5" / "DIM s AS Status = Ok" / "DIM x AS INT = Add2(3,4)".

    Type mismatch between the declared [AS <ty>] and the init literal is NOT a
    parse failure: the Dim is built with the literal as-is ([ty=TInt;
    init=Lit_bool true], or [ty=TBool; init=Lit_int n]) and the mismatch is
    surfaced as a stable [ABAS-COERCE] typing reject by [Basic_ir.to_cps] /
    [Basic_types.check_init] at compile time. This gives a typed reject that
    names both sides rather than a vague "parse failed". *)
let parse_dim line =
  match tokens line with
  | "DIM" :: name :: "AS" :: "INT" :: "=" :: n :: [] -> (
      match parse_int n with
      | Ok i ->
          Ok
            (fun body ->
              Dim { name; ty = TInt; init = Lit_int i; body })
      | Error _ when is_bool_literal n ->
          (* INT ← BOOL: build the mismatched Dim; ABAS-COERCE at to_cps. *)
          let b = String.lowercase_ascii n = "true" in
          Ok
            (fun body ->
              Dim { name; ty = TInt; init = Lit_bool b; body })
      | Error _ -> (
          (* Allow call init: DIM x AS INT = Add2(3, 4) may be split oddly.
             Fall back to reconstructing after "=". *)
          match String.split_on_char '=' line with
          | _lhs :: rhs :: [] -> (
              match parse_call_expr rhs with
              | Ok init ->
                  Ok (fun body -> Dim { name; ty = TInt; init; body })
              | Error m -> Error m)
          | _ -> Error ("not an int: " ^ n)))
  | "DIM" :: name :: "AS" :: "INT" :: "=" :: rest when rest <> [] -> (
      (* "DIM x AS INT = Add2(3, 4)" → tokens after = may be multiple. *)
      let rhs = String.concat " " rest in
      match parse_call_expr rhs with
      | Ok init -> Ok (fun body -> Dim { name; ty = TInt; init; body })
      | Error m -> Error m)
  | "DIM" :: name :: "AS" :: "BOOL" :: "=" :: b :: [] -> (
      match String.lowercase_ascii b with
      | "true" ->
          Ok
            (fun body ->
              Dim { name; ty = TBool; init = Lit_bool true; body })
      | "false" ->
          Ok
            (fun body ->
              Dim { name; ty = TBool; init = Lit_bool false; body })
      | _ -> (
          (* BOOL ← INT: build the mismatched Dim; ABAS-COERCE at to_cps. *)
          match parse_int b with
          | Ok i ->
              Ok
                (fun body ->
                  Dim { name; ty = TBool; init = Lit_int i; body })
          | Error _ -> Error "BOOL init must be true/false"))
  | _ -> Error "expected: DIM name AS INT|BOOL|<Enum> = literal|Call(…)"

(** Parse "TYPE Status IS ENUM Ok, Pending, Failed".

    Returns a declaration that folds the new enum into the program
    [type_table] (used by enum Dims and [EVALUATE] scrutinees). Tags are
    comma-separated; whitespace and a trailing comma are tolerated. *)
let parse_type_enum line :
    ((Basic_types.type_table -> (Basic_types.type_table, string) result), string)
    result =
  match tokens line with
  | "TYPE" :: name :: "IS" :: "ENUM" :: rest ->
      let tags =
        rest
        |> String.concat " "
        |> String.split_on_char ','
        |> List.map trim
        |> List.filter (fun t -> t <> "")
      in
      if String.trim name = "" then Error "TYPE needs a name"
      else if tags = [] then Error "TYPE … IS ENUM needs at least one tag"
      else Ok (fun tt -> Basic_types.declare_enum tt ~name ~tags)
  | _ -> Error "expected: TYPE Name IS ENUM tag, tag, …"

(** Parse "DIM s AS Status = Ok" against a declared enum type.

    Returns a body-wrapping [Dim] builder, or [Error] if the enum type is
    unknown or the tag is not a member of it. Surfaces [Basic_types] tag
    validation so a typo'd tag is caught at parse time, not deep in a fold. *)
let parse_dim_enum ~line_no line (tt : Basic_types.type_table) :
    ((stmt -> stmt), parse_error) result =
  match tokens line with
  | "DIM" :: name :: "AS" :: enum_name :: "=" :: tag :: [] ->
      let ty = TEnum enum_name in
      if not (Basic_types.enum_tag_ok tt ~enum_name ~tag) then
        (match Basic_types.lookup_enum tt enum_name with
         | None ->
             err line_no
               (Printf.sprintf "DIM … AS %s: unknown enum type %S" enum_name enum_name)
         | Some _ ->
             err line_no
               (Printf.sprintf "DIM … AS %s = %s: tag %S is not a member of %s"
                  enum_name tag tag enum_name))
      else
        Ok (fun body -> Dim { name; ty; init = Lit_enum tag; body })
  | _ -> err line_no "expected: DIM name AS <Enum> = tag"

(** [is_let_assign line]: is this a [LET name = value] assign (W6-022)?

    [LET] is optional BASIC assign sugar: [LET name = value] desugars to a
    type-inferred [DIM name AS <T> = value], where [<T>] is [TInt] for an int
    literal or a [FUNCTION] call, and [TBool] for a [true]/[false] literal.
    The type is read off the RHS so the teaching surface stays terse —
    [LET x = 5] is exactly [DIM x AS INT = 5]. *)
let is_let_assign (line : string) : bool =
  String.uppercase_ascii (trim line) = "LET"
  || String.starts_with
       ~prefix:"LET "
       (String.uppercase_ascii (trim line))

(** [parse_let_assign line]: desugar [LET name = value] into a type-inferred
    [Dim] builder (W6-022). Returns the same [stmt -> stmt] shape as [parse_dim]
    so the build loop can route both through the generic DIM branch. The type
    is inferred from the RHS:

      - int literal [n]              → [TInt],   init [Lit_int n]
      - [true]/[false]               → [TBool],  init [Lit_bool b]
      - a [Name(args…)] function call → [TInt],   init [Call …]

    This is host-fold sugar only — it binds a compile-time constant exactly as
    [DIM] does; it is not a mutable on-chain store. *)
let parse_let_assign line :
    ((stmt -> stmt), string) result =
  let toks = tokens line in
  match toks with
  | "LET" :: name :: "=" :: rhs_toks when rhs_toks <> [] -> (
      let rhs = String.concat " " rhs_toks in
      match parse_int rhs with
      | Ok i -> Ok (fun body -> Dim { name; ty = TInt; init = Lit_int i; body })
      | Error _ -> (
          match String.lowercase_ascii rhs with
          | "true" ->
              Ok (fun body -> Dim { name; ty = TBool; init = Lit_bool true; body })
          | "false" ->
              Ok (fun body -> Dim { name; ty = TBool; init = Lit_bool false; body })
          | _ -> (
              (* Function call init: LET x = Add2(3, 4). *)
              match parse_call_expr rhs with
              | Ok init -> Ok (fun body -> Dim { name; ty = TInt; init; body })
              | Error m -> Error m)))
  | _ -> Error "expected: LET name = int|true|false|Call(…)"

(** RHS operand for a REQUIRE/IF comparison: an int literal, or a bare
    identifier (a [Var] that folds against [DIM]/[CONST] bindings at compile
    time). A non-int, non-identifier token is rejected. *)
let parse_rhs (tok : string) : (expr, string) result =
  match parse_int tok with
  | Ok i -> Ok (Lit_int i)
  | Error _ ->
      (* A bare identifier RHS: folds to its [DIM]/[CONST] value via env. *)
      let is_ident c = c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || c = '_' in
      if String.length tok > 0 && String.for_all is_ident tok then Ok (Var tok)
      else Error ("not an int or identifier: " ^ tok)

(** Build a REQUIRE statement for [lhs op rhs]. The message names the operator
    form so a failed REQUIRE points at the failed comparison. *)
let require_of ~(op : string) ~(mk_cond : expr -> expr -> expr) ~lhs ~rhs
    ~(cont : stmt) : stmt =
  let rhs_s =
    match rhs with Lit_int i -> string_of_int i | Var v -> v | _ -> "?"
  in
  Require
    {
      cond = mk_cond lhs rhs;
      message = Printf.sprintf "REQUIRE %s %s %s failed"
        (match lhs with Var v -> v | _ -> "?")
        op rhs_s;
      cont;
    }

(** A datum reference operand ([DATUM] or [DATUM.<field>]). The canonical
    policy arms refuse these, so a datum reference can never be swallowed as a
    literal signer or address; the source then falls through to the residual
    line scanner, which holds the DATUM declaration and can resolve it (or
    report the missing declaration with a line). *)
let is_datum_ref (tok : string) : bool =
  let u = String.uppercase_ascii tok in
  u = "DATUM" || String.starts_with ~prefix:"DATUM." u

let parse_require ~(line_no : int) (line : string) =
  let of_arm ~op ~mk_cond name rhs_tok =
    match parse_rhs rhs_tok with
    | Error m -> Error m
    | Ok rhs -> Ok (fun cont -> require_of ~op ~mk_cond ~lhs:(Var name) ~rhs ~cont)
  in
  (* Lane 89 B4 (FAM-2): the line scanner strips quotes and decodes
     56-hex keyhashes to real bytes
     ([Residual_line_dsl.normalize_source_keyhash_strict]); bare labels
     and short strings are located refusals naming the leg, never raw
     bytes. A mangled 56-char non-hex literal is a located refusal here
     too. *)
  let strip_quotes s =
    let n = String.length s in
    if n >= 2 && s.[0] = '"' && s.[n - 1] = '"' then String.sub s 1 (n - 2)
    else s
  in
  let keyhash_operand ~what name =
    match
      Cabol_backend.Residual_line_dsl.normalize_source_keyhash_strict
        ~line:line_no ~what (strip_quotes name)
    with
    | Ok key -> Ok key
    | Error (msg, err_line) ->
        Error (Printf.sprintf "line %d: %s" err_line msg)
  in
  match tokens line with
  (* Policy legs come BEFORE the generic comparison arms on purpose: the
     generic `REQUIRE name >= n` would otherwise swallow
     `REQUIRE TX_LOWER_BOUND >= 1000` as a host comparison against a variable
     named TX_LOWER_BOUND. These names are reserved for the ScriptContext
     policy, which is what the family ports and the line scanner already
     assume. *)
  (* ScriptContext policy legs, stated in the canonical grammar. The line
     scanner that parse_and_compile tries first accepts the same spelling; the
     point of having it here too is that the source can reach a policy through
     the language's OWN parser, which is what L2 requires. *)
  | [ "REQUIRE"; "ALWAYS_ACCEPT" ] ->
      Ok (fun cont -> Require_cardano (Ada_always_accept, cont))
  | [ "REQUIRE"; "HAS_SIGNER"; name ] when not (is_datum_ref name) -> (
      match keyhash_operand ~what:"HAS_SIGNER" name with
      | Ok key -> Ok (fun cont -> Require_cardano (Ada_has_signer key, cont))
      | Error m -> Error m)
  | [ "REQUIRE"; "HAS_SIGNER"; _ ] ->
      Error "HAS_SIGNER DATUM.<field> belongs to the datum route; declare \
             DATUM <field> AS KEYHASH before using it"
  | [ "REQUIRE"; "TX_LOWER_BOUND"; ">="; n ] when int_of_string_opt n <> None ->
      Ok (fun cont ->
          Require_cardano (Ada_lower_bound (int_of_string n), cont))
  | [ "REQUIRE"; "VALUE_PAID_TO"; addr; ">="; n ]
    when int_of_string_opt n <> None && not (is_datum_ref addr) -> (
      (* Lane 89 r3 (R2-B4): the payee is a FAM-2 key slot — 56-hex
         decodes to the 28-byte payment credential hash, exactly as
         HAS_SIGNER does on this source. Bare/quoted/short/non-hex
         labels are located refusals, never raw bytes. *)
      match keyhash_operand ~what:"VALUE_PAID_TO" addr with
      | Ok key ->
          Ok (fun cont ->
              Require_cardano
                (Ada_value_paid_to (key, int_of_string n), cont))
      | Error m -> Error m)
  | [ "REQUIRE"; "VALUE_PAID_TO"; _; ">="; _ ] ->
      Error "VALUE_PAID_TO cannot read the datum; give a literal address"
  | "REQUIRE" :: "SIGNER_COUNT" :: n :: "OF" :: names
    when int_of_string_opt n <> None && names <> [] ->
      (* Lane 89 B4 (FAM-2): normalize 56-hex → 28 bytes via
         keyhash_operand (quotes stripped); bare labels and short
         strings are located refusals. Duplicate checks run on the
         normalized axis in compile_cardano_policy. *)
      let rec normalize_all acc = function
        | [] -> Ok (List.rev acc)
        | name :: rest -> (
            match keyhash_operand ~what:"SIGNER_COUNT" name with
            | Ok key -> normalize_all (key :: acc) rest
            | Error m -> Error m)
      in
      (match normalize_all [] names with
      | Error m -> Error m
      | Ok authorized ->
          Ok
            (fun cont ->
              Require_cardano
                (Ada_signer_count (int_of_string n, authorized), cont)))
  | [ "REQUIRE"; "MINTS_ONE" ] ->
      Ok (fun cont -> Require_cardano (Ada_mints_one, cont))
  | [ "REQUIRE"; "AUTHORITY"; tx; ix ] when int_of_string_opt ix <> None -> (
      match
        Cabol_backend.Residual_line_dsl.normalize_source_txid ~line:line_no
          (strip_quotes tx)
      with
      | Ok tx_norm ->
          Ok
            (fun cont ->
              Require_cardano
                (Ada_authority (tx_norm, int_of_string ix), cont))
      | Error (msg, err_line) ->
          Error (Printf.sprintf "line %d: %s" err_line msg))
  | [ "REQUIRE"; "REDEEMER_SHA256"; hex ] ->
      Ok (fun cont -> Require_cardano (Ada_redeemer_sha256 hex, cont))
  | "REQUIRE" :: "REDEEMER_MESSAGE" :: rest when rest <> [] ->
      (* The message is a quoted string and [tokens] splits on whitespace, so
         rejoin and strip the quotes rather than demanding a single token. *)
      let joined = String.concat " " rest in
      let n = String.length joined in
      if n >= 2 && joined.[0] = '"' && joined.[n - 1] = '"' then
        let message = String.sub joined 1 (n - 2) in
        Ok (fun cont -> Require_cardano (Ada_redeemer_message message, cont))
      else Error "expected: REQUIRE REDEEMER_MESSAGE \"...\""
  | "REQUIRE" :: name :: ">" :: n :: [] -> of_arm ~op:">" ~mk_cond:(fun a b -> Gt (a, b)) name n
  | "REQUIRE" :: name :: ">=" :: n :: [] -> of_arm ~op:">=" ~mk_cond:(fun a b -> Ge (a, b)) name n
  | "REQUIRE" :: name :: "=" :: n :: [] -> of_arm ~op:"=" ~mk_cond:(fun a b -> Eq (a, b)) name n
  | "REQUIRE" :: name :: "<" :: n :: [] -> of_arm ~op:"<" ~mk_cond:(fun a b -> Lt (a, b)) name n
  | "REQUIRE" :: name :: "<=" :: n :: [] -> of_arm ~op:"<=" ~mk_cond:(fun a b -> Le (a, b)) name n
  | "REQUIRE" :: name :: "<>" :: n :: [] -> of_arm ~op:"<>" ~mk_cond:(fun a b -> Neq (a, b)) name n
  | _ ->
      Error
        "expected: REQUIRE name >|>=|=|<|<=|<> int-or-name, or REQUIRE \
         ALWAYS_ACCEPT"

let parse_accept_or_reject ~line_no line : (stmt, parse_error) result =
  let ul = String.uppercase_ascii line in
  if ul = "ACCEPT" then Ok Accept
  else if ul = "REJECT" || String.starts_with ~prefix:"REJECT " ul then
    (* DEF-I-07: whole-token REJECT. The old bare prefix also accepted
       REJECTION — and then took "ION" (String.sub line 7) as the rejection
       message; REJECT is a keyword, not any word that starts with it. *)
    let msg =
      if String.length line <= 6 then "reject"
      else String.sub line 7 (String.length line - 7) |> trim
    in
    Ok (Reject (if msg = "" then "reject" else msg))
  else err line_no ("expected ACCEPT or REJECT, got: " ^ line)

(** Condition head: IF name >|>=|=|<|<=|<> n THEN → (cond, remaining tokens).

    The RHS [n] is an int literal or a bare identifier (a [Var] that folds
    against [DIM]/[CONST] bindings), mirroring [parse_rhs] for REQUIRE. *)
let parse_if_head line :
    ((expr * string list), string) result =
  let of_arm ~mk_cond name n rest =
    match parse_rhs n with
    | Error m -> Error m
    | Ok rhs -> Ok (mk_cond (Var name) rhs, rest)
  in
  match tokens line with
  | "IF" :: name :: ">" :: n :: "THEN" :: rest ->
      of_arm ~mk_cond:(fun a b -> Gt (a, b)) name n rest
  | "IF" :: name :: ">=" :: n :: "THEN" :: rest ->
      of_arm ~mk_cond:(fun a b -> Ge (a, b)) name n rest
  | "IF" :: name :: "=" :: n :: "THEN" :: rest ->
      of_arm ~mk_cond:(fun a b -> Eq (a, b)) name n rest
  | "IF" :: name :: "<" :: n :: "THEN" :: rest ->
      of_arm ~mk_cond:(fun a b -> Lt (a, b)) name n rest
  | "IF" :: name :: "<=" :: n :: "THEN" :: rest ->
      of_arm ~mk_cond:(fun a b -> Le (a, b)) name n rest
  | "IF" :: name :: "<>" :: n :: "THEN" :: rest ->
      of_arm ~mk_cond:(fun a b -> Neq (a, b)) name n rest
  | _ -> Error "expected: IF name >|>=|=|<|<=|<> int-or-name THEN …"

(** Single-line: IF name > n THEN ACCEPT ELSE REJECT msg… *)
let parse_if_line line =
  match parse_if_head line with
  | Error m -> Error m
  | Ok (cond, rest) -> (
      match rest with
      | "ACCEPT" :: "ELSE" :: "REJECT" :: msg_toks ->
          let msg =
            if msg_toks = [] then "else" else String.concat " " msg_toks
          in
          Ok (If_then { cond; then_s = Accept; else_s = Reject msg })
      | [] ->
          (* Multi-line IF opener — caller consumes body lines. *)
          Error "MULTILINE_IF"
      | _ ->
          Error
            "expected: IF name >|>=|=|<|<=|<> int THEN ACCEPT ELSE REJECT [msg] \
             (or multi-line IF … THEN / ELSE / END IF)")

(** Is a line an [END IF] terminator (any of [END IF], [ENDIF], [END-IF])?

    The legacy PROGRAM parser retains its historical terminator spellings,
    but every structured multi-line IF must have one of them. *)
let is_end_if (line : string) : bool =
  let u = String.uppercase_ascii (trim line) in
  u = "END IF" || u = "ENDIF" || u = "END-IF"

(** Multi-line IF after opener [IF … THEN]:

      then_line
      ELSE
      else_line
      END IF

    The legacy spellings [ENDIF] and [END-IF] remain accepted on this retired
    surface. The omitted four-line form is rejected. *)
let parse_multiline_if ~cond ~line_no (rest : (int * string) list) :
    (stmt * (int * string) list, parse_error) result =
  match rest with
  | (ln_t, then_line) :: xs -> (
      match parse_accept_or_reject ~line_no:ln_t then_line with
      | Error e -> Error e
      | Ok then_s -> (
          match xs with
          | (ln_e, else_kw) :: xs2
            when String.uppercase_ascii (trim else_kw) = "ELSE" -> (
              match xs2 with
              | (ln_el, else_line) :: xs3 -> (
                  match parse_accept_or_reject ~line_no:ln_el else_line with
                  | Error e -> Error e
                  | Ok else_s -> (
                      match xs3 with
                      | (_ln, end_kw) :: xs4 when is_end_if end_kw ->
                          Ok (If_then { cond; then_s; else_s }, xs4)
                      | (ln, _) :: _ ->
                          err ln
                            "structured IF requires END IF (legacy terse form retired)"
                      | [] ->
                          err ln_el
                            "structured IF requires END IF (legacy terse form retired)"))
              | [] -> err ln_e "ELSE needs a statement")
          | (ln, _) :: _ -> err ln "expected ELSE in multi-line IF"
          | [] -> err line_no "multi-line IF needs ELSE branch"))
  | [] -> err line_no "multi-line IF needs THEN body"

(** Parse a [WHEN] arm literal pattern: INT, BOOL, or ENUM tag.

    A pattern token that parses as an integer is [Lit_int]; "true"/"false"
    (any case) is [Lit_bool]; anything else is an enum tag [Lit_enum]. This
    mirrors how a Status enum Dim initialises, so [WHEN Ok] matches a
    [DIM s AS Status = Ok] scrutinee under [Basic_ir.lit_equal]. *)
let parse_when_literal (pat : string) : (expr, string) result =
  match parse_int pat with
  | Ok i -> Ok (Lit_int i)
  | Error _ -> (
      match String.lowercase_ascii pat with
      | "true" -> Ok (Lit_bool true)
      | "false" -> Ok (Lit_bool false)
      | _ -> Ok (Lit_enum pat))

(** Parse one terminal arm body from the line list.

    ACCEPT / REJECT consume a single line; a single-line IF
    [IF … THEN ACCEPT ELSE REJECT msg] consumes one line; a multi-line IF
    [IF … THEN / ELSE / END IF] consumes four lines. Returns the parsed
    statement plus the remaining line list. *)
let parse_terminal_body (lines : (int * string) list) :
    (stmt * (int * string) list, parse_error) result =
  match lines with
  | [] -> err 0 "EVALUATE arm body expected a statement, found end of input"
  | (ln, line) :: rest ->
      let ul = String.uppercase_ascii line in
      if ul = "ACCEPT" then Ok (Accept, rest)
      else if String.starts_with ~prefix:"REJECT" ul then
        (match parse_accept_or_reject ~line_no:ln line with
         | Error e -> Error e
         | Ok s -> Ok (s, rest))
      else if String.starts_with ~prefix:"IF " ul then (
        match parse_if_line line with
        | Ok s -> Ok (s, rest)
        | Error "MULTILINE_IF" -> (
            match parse_if_head line with
            | Error m -> err ln m
            | Ok (cond, []) -> parse_multiline_if ~cond ~line_no:ln rest
            | Ok (_, _) ->
                err ln
                  "expected: IF name >|>=|=|<|<=|<> int THEN ACCEPT ELSE REJECT [msg]")
        | Error m -> err ln m)
      else
        err ln
          ("EVALUATE arm body must be ACCEPT | REJECT | IF …, got: " ^ line)

(** Multi-line EVALUATE after opener [EVALUATE name]:

      WHEN <literal>
        <terminal stmt>
      …
      WHEN OTHER
        <terminal stmt>
      END EVALUATE

    Collects named [WHEN] arms (in source order; first match wins at fold
    time), a mandatory [WHEN OTHER], then the closing [END EVALUATE]. Maps
    to [Basic_ir.Evaluate]. *)
let parse_evaluate ~scrutinee ~line_no (rest : (int * string) list) :
    (stmt * (int * string) list, parse_error) result =
  let rec collect_arms acc = function
    | [] -> err line_no "EVALUATE needs WHEN OTHER … END EVALUATE"
    | (ln, line) :: xs -> (
        match tokens line with
        | "WHEN" :: "OTHER" :: [] -> collect_other acc xs
        | "WHEN" :: pat :: [] -> (
            match parse_when_literal pat with
            | Error m -> err ln m
            | Ok lit -> (
                match parse_terminal_body xs with
                | Error e -> Error e
                | Ok (body, xs') -> collect_arms ((lit, body) :: acc) xs'))
        | _ ->
            err ln
              ("EVALUATE expected WHEN <pattern> or WHEN OTHER, got: " ^ line))
  and collect_other acc = function
    | [] -> err line_no "EVALUATE WHEN OTHER needs a body and END EVALUATE"
    | xs -> (
        match parse_terminal_body xs with
        | Error e -> Error e
        | Ok (otherwise, xs') -> (
            match xs' with
            | (_ln, end_kw) :: xs''
              when
                let u = String.uppercase_ascii (trim end_kw) in
                u = "END EVALUATE" || u = "ENDEVALUATE" || u = "END-EVALUATE" ->
                Ok
                  ( Evaluate
                      { scrutinee; cases = List.rev acc; otherwise },
                    xs'' )
            | (ln, _) :: _ ->
                err ln "EVALUATE expected END EVALUATE after WHEN OTHER body"
            | [] -> err line_no "EVALUATE needs END EVALUATE"))
  in
  collect_arms [] rest

(** Parse a CASE arm pattern: a quoted string literal ([CASE "X"]) or a bare
    literal token ([CASE Open], [CASE 3], [CASE true]).

    [SELECT CASE] (W6-023) is the Ada/COBOL-syntax sugar for [EVALUATE] and maps
    into the same [Basic_ir.Evaluate] node, so CASE patterns must parse into the
    same literal shapes [WHEN] patterns do. A quoted string names an enum tag
    (the teaching surface has no STRING value type), so [CASE "Open"] becomes
    [Lit_enum "Open"] — the honest match against an enum Dim scrutinee. *)
let parse_case_literal (pat : string) : (expr, string) result =
  let pat = trim pat in
  let len = String.length pat in
  if len >= 2 && pat.[0] = '"' && pat.[len - 1] = '"' then
    let inner = String.sub pat 1 (len - 2) in
    if inner = "" then Error "CASE pattern: empty quoted string"
    else Ok (Lit_enum inner)
  else parse_when_literal pat

(** Multi-line [SELECT CASE] (W6-023) — the Ada/COBOL-syntax sugar for
    [EVALUATE]:

      SELECT CASE <scrutinee>
        CASE <pattern>
          <terminal stmt>
        …
        CASE ELSE
          <terminal stmt>
      END SELECT

    Collects named [CASE] arms (in source order; first match wins at fold time),
    a mandatory [CASE ELSE], then the closing [END SELECT]. Maps to the same
    [Basic_ir.Evaluate] node [EVALUATE] produces — the only difference is the
    keyword spelling, so a [SELECT CASE] program lowers to byte-identical UPLC
    as the equivalent [EVALUATE]. [END SELECT] / [ENDSELECT] / [END-SELECT] are
    all accepted. *)
let parse_select_case ~scrutinee ~line_no (rest : (int * string) list) :
    (stmt * (int * string) list, parse_error) result =
  let is_end_select (l : string) : bool =
    let u = String.uppercase_ascii (trim l) in
    u = "END SELECT" || u = "ENDSELECT" || u = "END-SELECT"
  in
  let rec collect_arms acc = function
    | [] -> err line_no "SELECT CASE needs CASE ELSE … END SELECT"
    | (ln, line) :: xs -> (
        match tokens line with
        | "CASE" :: "ELSE" :: [] -> collect_else acc xs
        | "CASE" :: pat :: [] -> (
            match parse_case_literal pat with
            | Error m -> err ln m
            | Ok lit -> (
                match parse_terminal_body xs with
                | Error e -> Error e
                | Ok (body, xs') -> collect_arms ((lit, body) :: acc) xs'))
        | _ ->
            err ln
              ("SELECT CASE expected CASE <pattern> or CASE ELSE, got: " ^ line))
  and collect_else acc = function
    | [] -> err line_no "SELECT CASE CASE ELSE needs a body and END SELECT"
    | xs -> (
        match parse_terminal_body xs with
        | Error e -> Error e
        | Ok (otherwise, xs') -> (
            match xs' with
            | (_ln, end_kw) :: xs'' when is_end_select end_kw ->
                Ok
                  ( Evaluate
                      { scrutinee; cases = List.rev acc; otherwise },
                    xs'' )
            | (ln, _) :: _ ->
                err ln "SELECT CASE expected END SELECT after CASE ELSE body"
            | [] -> err line_no "SELECT CASE needs END SELECT"))
  in
  collect_arms [] rest

(** Parse [FUNCTION Add2(a, b) = a + b] (exactly two params, body a + b). *)
let parse_function_def line : (func_def, string) result =
  let ul = String.uppercase_ascii (trim line) in
  if not (String.starts_with ~prefix:"FUNCTION " ul) then
    Error "expected FUNCTION …"
  else
    let rest = String.sub line 9 (String.length line - 9) |> trim in
    match String.split_on_char '=' rest with
    | sig_s :: body_s :: [] -> (
        let sig_s = trim sig_s and body_s = trim body_s in
        match String.index_opt sig_s '(' with
        | None -> Error "FUNCTION needs Name(params)"
        | Some i ->
            let fname = String.sub sig_s 0 i |> trim in
            if fname = "" then Error "FUNCTION needs a name"
            else if not (String.ends_with ~suffix:")" sig_s) then
              Error "FUNCTION signature missing )"
            else
              let inside =
                String.sub sig_s (i + 1) (String.length sig_s - i - 2)
                |> trim
              in
              let params =
                if inside = "" then []
                else
                  inside |> String.split_on_char ',' |> List.map trim
                  |> List.filter (fun t -> t <> "")
              in
              if List.length params < 2 then
                Error "FUNCTION needs at least two parameters"
              else
                (* Body: p1 + p2  (first two params only for teaching Add). *)
                let body_toks = tokens body_s in
                match body_toks with
                | a :: "+" :: b :: [] ->
                    if List.mem a params && List.mem b params then
                      Ok
                        {
                          name = fname;
                          params;
                          body = Add (Var a, Var b);
                        }
                    else Error "FUNCTION body vars must be parameters"
                | _ ->
                    Error
                      "expected FUNCTION body: <param> + <param>")
    | _ -> Error "expected: FUNCTION Name(a, b) = a + b"

(** Parse [CONST name = n] (dossier §9: compile-time/global integer constant).

    A CONST is an immutable top-level integer binding; it is NOT initialised at
    runtime and is NOT assignable. It folds into the program [consts] table so
    a [REQUIRE x > Threshold] resolves the named constant before folding. Only
    integer literals are accepted (no calls/expressions) — [CONST] is not a
    general expression binding, matching the teaching surface's host-fold design. *)
let parse_const line : ((string * int), string) result =
  match tokens line with
  | "CONST" :: name :: "=" :: n :: [] -> (
      match parse_int n with
      | Ok v -> Ok (name, v)
      | Error _ -> Error "CONST value must be an integer literal")
  | _ -> Error "expected: CONST name = integer"

(** Parse FOR opener: [FOR i = lo TO hi UP TO n] (ints or simple names later). *)
let parse_for_head line :
    ((string * expr * expr * int), string) result =
  match tokens line with
  | "FOR" :: var :: "=" :: lo :: "TO" :: hi :: "UP" :: "TO" :: up :: [] -> (
      match (parse_int lo, parse_int hi, parse_int up) with
      | Ok l, Ok h, Ok u ->
          if u < 0 then Error "UP TO N must be non-negative"
          else Ok (var, Lit_int l, Lit_int h, u)
      | Error m, _, _ | _, Error m, _ | _, _, Error m -> Error m)
  | "FOR" :: "EACH" :: var :: "=" :: lo :: "TO" :: hi :: "UP" :: "TO" :: up
    :: [] -> (
      match (parse_int lo, parse_int hi, parse_int up) with
      | Ok l, Ok h, Ok u ->
          if u < 0 then Error "UP TO N must be non-negative"
          else Ok (var, Lit_int l, Lit_int h, u)
      | Error m, _, _ | _, Error m, _ | _, _, Error m -> Error m)
  | _ ->
      Error "expected: FOR [EACH] i = lo TO hi UP TO n"

(** Is [line] a residual-FOR opener?

    Two accepted surface forms, both routed to a top-level [Residual_for] node
    (the residual list walk):
    - [FOR RESIDUAL i = lo TO hi >= N]
    - [FOR EACH RESIDUAL i = lo TO hi >= N]  (ABAS-3 W12 alias)

    Defined before [is_for_opener] because that guard excludes these forms.
    Distinguished from a plain host-fold [FOR i = … UP TO n … NEXT] so the
    [build] loop can route it to a top-level [Residual_for] node instead of the
    depth-aware FOR/NEXT path. The [FOR RESIDUAL] / [FOR EACH RESIDUAL] prefix
    is unambiguous and never matches the regular FOR grammar. *)
let is_residual_for_opener (line : string) : bool =
  let ul = String.uppercase_ascii (trim line) in
  String.starts_with ~prefix:"FOR RESIDUAL " ul
  || String.starts_with ~prefix:"FOR EACH RESIDUAL " ul

(** Is [line] a FOR loop opener ([FOR …] or [FOR EACH …])?

    Excludes the residual-FOR form ([FOR RESIDUAL …]), which is a single-line
    top-level [Residual_for] node routed separately in [parse_program]. *)
let is_for_opener (line : string) : bool =
  let ul = String.uppercase_ascii line in
  String.starts_with ~prefix:"FOR " ul && not (is_residual_for_opener line)

(** Is [line] a residual-sum REQUIRE opener ([REQUIRE SUM …])?

    Distinguished from a plain [REQUIRE name >= n] so the [build] loop can
    route [REQUIRE SUM [..] >= N] to the residual list-walk entry. Only the
    [>=] comparison is supported (sum ≥ threshold ⇒ accept), matching the
    [Residual.compile_bounded_sum_residual] accept contract. *)
let is_residual_sum_require (line : string) : bool =
  let ul = String.uppercase_ascii line in
  String.starts_with ~prefix:"REQUIRE SUM " ul

(** Parse [FOR RESIDUAL i = lo TO hi >= N] (or the ABAS-3 W12 alias
    [FOR EACH RESIDUAL i = lo TO hi >= N]) into a [Residual_for] body-wrapping
    builder.

    Builds a [Basic_ir.Residual_for] node whose range is the inclusive
    [lo..hi] and whose [threshold] is N (accept when the summed range ≥ N).
    The continuation is whatever the rest of the program folds (typically
    [Accept]); a non-empty [cont] is fine because the residual route keys on a
    top-level [Residual_for]. Only the [>=] operator is accepted: it maps
    directly onto the residual [PLte(threshold, acc)] accept check (same
    contract as [REQUIRE SUM]). A bare [>] (without [=]) is rejected so it
    does not silently match. Returns a string error (caller adds the line
    number). *)
let parse_residual_for line : ((stmt -> stmt), string) result =
  (* Tokenise and drop the [>=] operator (and everything up to it) so a [>] in
     the range does not mis-split; threshold is the first token after [>=]. *)
  let toks = tokens line in
  let rec drop_ge = function
    | [] -> []
    | t :: rest when String.equal t ">=" -> rest
    | _ :: rest -> drop_ge rest
  in
  match drop_ge toks with
  | [ threshold_tok ] -> (
      match parse_int threshold_tok with
      | Error _ ->
          Error
          (Printf.sprintf
             "FOR RESIDUAL i = lo TO hi >= N: threshold %S is not an int"
             threshold_tok)
      | Ok threshold -> (
          (* The head before [>=] is either
             [FOR; RESIDUAL; var; =; lo; TO; hi] or the alias
             [FOR; EACH; RESIDUAL; var; =; lo; TO; hi]. *)
          let rec take_before_ge acc = function
            | [] -> List.rev acc
            | t :: _ when String.equal t ">=" -> List.rev acc
            | t :: rest -> take_before_ge (t :: acc) rest
          in
          match take_before_ge [] toks with
          | [ "FOR"; "RESIDUAL"; var; "="; lo; "TO"; hi ]
          | [ "FOR"; "EACH"; "RESIDUAL"; var; "="; lo; "TO"; hi ] -> (
              match (parse_int lo, parse_int hi) with
              | Ok l, Ok h ->
                  Ok
                    (fun cont ->
                      Residual_for
                        {
                          var;
                          from_i = l;
                          to_i = h;
                          threshold;
                          reject_message = None;
                          cont;
                        })
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              Error
                "expected: FOR [EACH] RESIDUAL i = lo TO hi >= N (need >= and \
                 int range)"))
  (* DEF-I-07: exact token count — tokens after the threshold used to be
     silently dropped ([threshold_tok :: _] never inspected the tail). *)
  | _ :: _ ->
      Error
        "FOR [EACH] RESIDUAL i = lo TO hi >= N: unexpected tokens after the \
         threshold"
  | [] -> Error "FOR RESIDUAL i = lo TO hi >= N: missing threshold"

(** Parse a list literal body between [ and ]: [1, 2, 3] → [1;2;3].

    Whitespace and a trailing comma are tolerated. Returns [Error] when the
    contents are not comma-separated integer literals, or the brackets are
    missing/malformed. [what] names the construct for error messages. *)
let parse_int_list_literal ~(what : string) (s : string) : (int list, string) result =
  let s = trim s in
  let len = String.length s in
  if len < 2 then Error (Printf.sprintf "%s needs [int, int, …]" what)
  else if s.[0] <> '[' then Error (Printf.sprintf "%s must start with [" what)
  else if s.[len - 1] <> ']' then Error (Printf.sprintf "%s must end with ]" what)
  else
    let inside = String.sub s 1 (len - 2) in
    let toks =
      inside |> String.split_on_char ',' |> List.map trim
      |> List.filter (fun t -> t <> "")
    in
    let rec parse acc = function
      | [] -> Ok (List.rev acc)
      | t :: rest -> (
          match parse_int t with
          | Error _ -> Error (Printf.sprintf "%s item %S is not an int" what t)
          | Ok n -> parse (n :: acc) rest)
    in
    parse [] toks

(** Parse [REQUIRE SUM [1, 2, 3] >= N] into a [Residual_sum] body-wrapping
    builder.

    Builds a [Basic_ir.Residual_sum] node whose [items] are the int list and
    [threshold] is N (accept when sum ≥ N). The continuation is whatever the
    rest of the program folds (typically [Accept]); a non-empty [cont] is
    fine because the residual route keys on a top-level [Residual_sum]. Only
    the [>=] operator is accepted: it maps directly onto the residual
    [PLte(threshold, acc)] accept check. A bare [>] (without [=]) is rejected
    so it does not silently match. Returns a string error (caller adds the
    line number), matching [parse_require]. *)
let parse_residual_sum line :
    ((stmt -> stmt), string) result =
  (* Locate the [>=] operator token via whitespace tokenisation so a [>] inside
     the int list (there is none) or a bare [>] does not mis-split. *)
  match
    List.fold_left
      (fun (acc, found) tok ->
        if found then (acc, found)
        else if String.equal tok ">=" then (acc, true)
        else (tok :: acc, found))
      ([], false) (tokens line)
    |> (fun (rev_before, found) -> (List.rev rev_before, found))
  with
  | (_, false) ->
      Error "expected: REQUIRE SUM [int, int, …] >= N (need >=)"
  | (before, true) -> (
      (* [after] = the tokens after the [>=] operator, taken from the raw line
         split on whitespace so the threshold is the first following token. *)
      let after_ge =
        (* Re-tokenise and drop everything up to and including ">=". *)
        let rec drop = function
          | [] -> []
          | t :: rest when String.equal t ">=" -> rest
          | _ :: rest -> drop rest
        in
        drop (tokens line)
      in
      match after_ge with
      | threshold_tok :: _ -> (
          match parse_int threshold_tok with
          | Error _ ->
              Error
                (Printf.sprintf
                   "REQUIRE SUM […] >= N: threshold %S is not an int"
                   threshold_tok)
          | Ok threshold -> (
              (* before = [REQUIRE; SUM; <list tokens>] *)
              match before with
              | "REQUIRE" :: "SUM" :: bracket_toks -> (
                  let bracket = String.concat " " bracket_toks in
                  match parse_int_list_literal ~what:"REQUIRE SUM" bracket with
                  | Error m -> Error m
                  | Ok items ->
                      Ok
                        (fun cont ->
                          Residual_sum
                            {
                              items;
                              threshold;
                              reject_message = None;
                              cont;
                            }))
              | _ -> Error "expected: REQUIRE SUM [int, int, …] >= N"))
      | [] -> Error "REQUIRE SUM […] >= N: missing threshold")

(* ========================================================================== *)
(* W14 / ABAS-2 — MAP surface (host STRING→INT map + residual values walk)     *)
(* ========================================================================== *)

(** Is [line] a MAP DIM opener ([DIM name AS MAP …])?

    Distinguished from a plain [DIM name AS INT|BOOL|<Enum>] so the [build]
    loop routes a map declaration to [Map_dim] (host container) instead of a
    typed scalar [Dim]. *)
let is_map_dim (line : string) : bool =
  let ul = String.uppercase_ascii line in
  (* L34: the old shape wrapped this in [try String.index ul 'M' with _ ->
     false] — vacuous, because every "DIM "-prefixed line already contains
     an 'M' in the prefix itself, so the guard never guarded anything. The
     predicate now tests exactly what it claims: the DIM's type token is
     MAP. *)
  if String.starts_with ~prefix:"DIM " ul then
    match tokens line with
    | "DIM" :: _ :: "AS" :: ty :: _ -> String.uppercase_ascii ty = "MAP"
    | _ -> false
  else false

(** Parse a map entry value body [{ "a" = 1, "b" = 5 }] into an
    [(string * int)] association list.

    Whitespace, a trailing comma, and single/double-quoted keys are tolerated.
    Returns [Error] when the braces are missing/malformed or an entry is not
    [key = int]. *)
let parse_map_entries (s : string) : ((string * int) list, string) result =
  let s = trim s in
  let len = String.length s in
  if len < 2 then Error "MAP needs { key = int, … }"
  else if s.[0] <> '{' then Error "MAP entries must start with {"
  else if s.[len - 1] <> '}' then Error "MAP entries must end with }"
  else
    let inside = String.sub s 1 (len - 2) in
    let entries =
      inside |> String.split_on_char ',' |> List.map trim
      |> List.filter (fun t -> t <> "")
    in
    let parse_entry t =
      match String.split_on_char '=' t |> List.map trim with
      | [ k; v ] ->
          let key =
            let klen = String.length k in
            if klen >= 2 && ((k.[0] = '"' && k.[klen - 1] = '"')
                            || (k.[0] = '\'' && k.[klen - 1] = '\''))
            then String.sub k 1 (klen - 2)
            else k
          in
          if key = "" then Error "MAP entry key is empty"
          else
            (match parse_int v with
             | Error _ -> Error (Printf.sprintf "MAP entry %S value is not an int" key)
             | Ok n -> Ok (key, n))
      | _ -> Error (Printf.sprintf "MAP entry %S is not key = int" t)
    in
    let rec loop acc = function
      | [] -> Ok (List.rev acc)
      | t :: rest -> (
          match parse_entry t with Error m -> Error m | Ok e -> loop (e :: acc) rest)
    in
    loop [] entries

(** Parse [DIM name AS MAP OF STRING TO INT = { k = v, … }] into a
    [Map_dim] body-wrapping builder plus a [map_decl].

    Returns [(decl, wrap)] where [decl] is the host STRING→INT map and [wrap]
    builds a [Map_dim] node wrapping the continuation. The [OF STRING TO INT]
    suffix is accepted (and ignored — the map kind is fixed STRING→INT) so a
    dossier-spelled declaration round-trips; a bare [DIM name AS MAP = {...}] is
    also accepted. Returns a string error (caller adds the line number). *)
let parse_map_dim line : ((Basic_ir.map_decl * (stmt -> stmt)), string) result =
  (* Drop the "DIM name AS MAP [OF STRING TO INT]" head, keep everything after
     the FIRST "=" as the entries body. The entries themselves contain "="
     (key = int), so a plain [String.split_on_char] would over-split; split on
     the first "=" only. *)
  match String.index_opt line '=' with
  | None ->
      Error "expected: DIM name AS MAP OF STRING TO INT = { key = int }"
  | Some i -> (
      let rhs = String.sub line (i + 1) (String.length line - i - 1) in
      match parse_map_entries rhs with
      | Error m -> Error m
      | Ok es -> (
          (* Recover the map name from the head tokens: DIM <name> AS MAP ... *)
          match tokens line with
          | "DIM" :: mname :: "AS" :: _ ->
              let decl = { mname; entries = es } in
              Ok (decl, (fun body -> Map_dim { name = mname; decl; body }))
          | _ ->
              Error
                "expected: DIM name AS MAP OF STRING TO INT = { key = int }"))

(** Is [line] a residual map REQUIRE ([REQUIRE MAP_SUM m >= N])?

    Distinguished from [REQUIRE SUM [..] >= N] and plain [REQUIRE name >= N]
    so the [build] loop routes a map residual to [Residual_map_sum] — the
    on-chain list walk over the declared map's values. *)
let is_residual_map_sum_require (line : string) : bool =
  let ul = String.uppercase_ascii line in
  String.starts_with ~prefix:"REQUIRE MAP_SUM " ul

(** Is [line] a host MAP_LOOKUP requirement ([REQUIRE MAP_LOOKUP(m, "k") op N])?

    Distinguished from plain REQUIRE / REQUIRE SUM / REQUIRE MAP_SUM so the
    [build] loop can resolve the lookup to a host integer (the map is a host
    container) and fold it as a normal comparison. *)
let is_map_lookup_require (line : string) : bool =
  let ul = String.uppercase_ascii line in
  String.starts_with ~prefix:"REQUIRE MAP_LOOKUP(" ul

(** Parse [REQUIRE MAP_LOOKUP(m, "key") op N] against declared [maps].

    Resolves [MAP_LOOKUP(m, "key")] to its host integer via the declared map
    [m] (a host STRING→INT container), then builds a normal [Require] whose
    LHS is the resolved [Lit_int] and RHS is N. A missing map or key is a
    located error. Supports all six comparison operators. Returns a string
    error (caller adds the line number). The RHS is validated once before the
    wrap function is returned, so a bad token is a located parse error, not a
    deferred crash. *)
let parse_map_lookup_require ~(maps : Basic_ir.map_decl list) (line : string)
    : ((stmt -> stmt), string) result =
  let open_paren =
    match String.index_opt line '(' with Some i -> i | None -> -1
  in
  let close_paren =
    match String.index_opt line ')' with Some i -> i | None -> -1
  in
  if open_paren < 0 || close_paren < 0 || close_paren <= open_paren then
    Error "expected: REQUIRE MAP_LOOKUP(map, key) op int"
  else
    let inside =
      String.sub line (open_paren + 1) (close_paren - open_paren - 1)
    in
    let parts = inside |> String.split_on_char ',' |> List.map trim in
    let strip_quotes s =
      let n = String.length s in
      if n >= 2 && ((s.[0] = '"' && s.[n - 1] = '"')
                   || (s.[0] = '\'' && s.[n - 1] = '\''))
      then String.sub s 1 (n - 2)
      else s
    in
    match parts with
    | [ mname_raw; key_raw ] -> (
        let mname = trim mname_raw in
        let key = strip_quotes (trim key_raw) in
        match Basic_ir.lookup_map maps mname with
        | None -> Error (Printf.sprintf "MAP_LOOKUP: map %S not declared" mname)
        | Some m -> (
            match Basic_ir.map_lookup m key with
            | None ->
                Error (Printf.sprintf "MAP_LOOKUP: key %S not in map %S" key mname)
            | Some v ->
                let lhs = Lit_int v in
                let after =
                  String.sub line (close_paren + 1)
                    (String.length line - close_paren - 1)
                  |> trim
                in
                (* Resolve op + RHS once; return a wrap that only threads cont. *)
                let result_of ~(op : string)
                    ~(mk_cond : expr -> expr -> expr) n =
                  match parse_rhs n with
                  | Error m -> Error m
                  | Ok rhs ->
                      Ok
                        (fun cont ->
                          require_of ~op ~mk_cond ~lhs ~rhs ~cont)
                in
                match tokens after with
                | ">" :: n :: [] -> result_of ~op:">" ~mk_cond:(fun a b -> Gt (a, b)) n
                | ">=" :: n :: [] -> result_of ~op:">=" ~mk_cond:(fun a b -> Ge (a, b)) n
                | "=" :: n :: [] -> result_of ~op:"=" ~mk_cond:(fun a b -> Eq (a, b)) n
                | "<" :: n :: [] -> result_of ~op:"<" ~mk_cond:(fun a b -> Lt (a, b)) n
                | "<=" :: n :: [] -> result_of ~op:"<=" ~mk_cond:(fun a b -> Le (a, b)) n
                | "<>" :: n :: [] -> result_of ~op:"<>" ~mk_cond:(fun a b -> Neq (a, b)) n
                | _ -> Error "expected: REQUIRE MAP_LOOKUP(m, key) >|>=|=|<|<=|<> int")
        )
    | _ ->
        Error "expected: REQUIRE MAP_LOOKUP(map, key) op int"

(** Parse [REQUIRE MAP_SUM m >= N] into a [Residual_map_sum] body-wrapping
    builder.

    Builds a [Basic_ir.Residual_map_sum] node whose [map_name] is [m] and
    [threshold] is N (accept when summed map values ≥ N). The map must be
    declared by an earlier [DIM m AS MAP …]; it is looked up at fold / compile
    time, so this parser does not validate the map exists (a missing map
    surfaces as [ABAS-RESIDUAL-MAP] at compile). Only the [>=] operator is
    accepted: it maps onto the residual [PLte(threshold, acc)] accept check
    (same contract as [REQUIRE SUM]). *)
let parse_residual_map_sum line : ((stmt -> stmt), string) result =
  match tokens line with
  | "REQUIRE" :: "MAP_SUM" :: mname :: ">=" :: thr :: [] -> (
      match parse_int thr with
      | Error _ ->
          Error
            (Printf.sprintf
               "REQUIRE MAP_SUM m >= N: threshold %S is not an int" thr)
      | Ok threshold ->
          Ok
            (fun cont ->
              Residual_map_sum
                { map_name = mname; threshold; reject_message = None; cont }))
  | _ -> Error "expected: REQUIRE MAP_SUM map >= N"

(** Is [line] a residual FOR EACH over a map ([FOR EACH RESIDUAL v IN m >= N])?

    Distinguished from [FOR RESIDUAL i = lo TO hi >= N] (range walk) and a
    host-fold [FOR EACH …] so the [build] loop routes a map residual FOR to
    [Residual_map_sum] — the same on-chain values walk reached via FOR EACH. *)
let is_residual_map_for_opener (line : string) : bool =
  let ul = String.uppercase_ascii (trim line) in
  String.starts_with ~prefix:"FOR EACH RESIDUAL " ul
  &&
  let toks = tokens line in
  (* Tokens: [FOR; EACH; RESIDUAL; v; IN; map; >=; N] — IN is at index 4. *)
  List.length toks >= 5
  && List.nth toks 4 |> String.uppercase_ascii |> String.equal "IN"

(** Parse [FOR EACH RESIDUAL v IN map >= N] into a [Residual_map_sum]
    body-wrapping builder.

    The [FOR EACH RESIDUAL v IN map] form is the FOR EACH alias of
    [REQUIRE MAP_SUM map >= N]: both route to [Residual_map_sum], the on-chain
    list walk over the declared map's values. The loop variable [v] names each
    value in the walk (not yet bound on-chain — the walk sums the values, like
    [Residual_for]); it is accepted syntactically so the surface reads
    naturally. Only the [>=] operator is accepted. *)
let parse_residual_map_for line : ((stmt -> stmt), string) result =
  (* Drop the [>=] operator (and everything up to it); threshold is the first
     token after [>=]. The head before [>=] is
     [FOR; EACH; RESIDUAL; v; IN; map]. *)
  let toks = tokens line in
  let rec drop_ge = function
    | [] -> []
    | t :: rest when String.equal t ">=" -> rest
    | _ :: rest -> drop_ge rest
  in
  match drop_ge toks with
  | [ thr_tok ] -> (
      match parse_int thr_tok with
      | Error _ ->
          Error
          (Printf.sprintf
             "FOR EACH RESIDUAL v IN map >= N: threshold %S is not an int" thr_tok)
      | Ok threshold -> (
          let rec take_before_ge acc = function
            | [] -> List.rev acc
            | t :: _ when String.equal t ">=" -> List.rev acc
            | t :: rest -> take_before_ge (t :: acc) rest
          in
          match take_before_ge [] toks with
          | [ "FOR"; "EACH"; "RESIDUAL"; _v; "IN"; mname ] ->
              Ok
                (fun cont ->
                  Residual_map_sum
                    { map_name = mname; threshold; reject_message = None; cont })
          | _ ->
              Error
                "expected: FOR EACH RESIDUAL v IN map >= N (need IN and >=)"))
  (* DEF-I-07: exact token count — tokens after the threshold used to be
     silently dropped ([thr_tok :: _] never inspected the tail). *)
  | _ :: _ ->
      Error
        "FOR EACH RESIDUAL v IN map >= N: unexpected tokens after the threshold"
  | [] -> Error "FOR EACH RESIDUAL v IN map >= N: missing threshold"

(* ========================================================================== *)
(* W15 / ABAS-3 — Tx.Outputs stand-in: host outputs list → residual walk        *)
(* ========================================================================== *)

(** Is [line] a [Tx.Outputs] stand-in DIM opener
    ([DIM name AS TX_OUTPUTS …])?

    Distinguished from [DIM name AS MAP …] and a plain scalar [DIM name AS
    INT|BOOL|<Enum>] so the [build] loop routes the declaration to
    [Tx_output_dim] (host-prepared output lovelace list). *)
let is_tx_output_dim (line : string) : bool =
  let ul = String.uppercase_ascii line in
  String.starts_with ~prefix:"DIM " ul
  &&
  let toks = tokens line in
  (match toks with
   | "DIM" :: _ :: "AS" :: ty :: _ ->
       String.uppercase_ascii ty = "TX_OUTPUTS"
   | _ -> false)

(** Parse [DIM name AS TX_OUTPUTS = [int, int, …]] into a [Tx_output_dim]
    body-wrapping builder plus a [tx_output_decl].

    Returns [(decl, wrap)] where [decl] is the host [Tx.Outputs] stand-in (a
    named list of output lovelace ints) and [wrap] builds a [Tx_output_dim]
    node wrapping the continuation. The amount list is a bracketed int list
    (reuses [parse_int_list_literal]); each int stands in for one output's
    lovelace amount. Returns a string error (caller adds the line number). *)
let parse_tx_output_dim line
    : ((Basic_ir.tx_output_decl * (stmt -> stmt)), string) result =
  match String.index_opt line '=' with
  | None ->
      Error "expected: DIM name AS TX_OUTPUTS = [int, int, …]"
  | Some i -> (
      let rhs = String.sub line (i + 1) (String.length line - i - 1) in
      match parse_int_list_literal ~what:"TX_OUTPUTS" rhs with
      | Error m -> Error m
      | Ok amounts -> (
          match tokens line with
          | "DIM" :: tname :: "AS" :: _ ->
              let decl = { Basic_ir.txoname = tname; amounts } in
              Ok
                ( decl,
                  (fun body -> Tx_output_dim { name = tname; decl; body }) )
          | _ ->
              Error "expected: DIM name AS TX_OUTPUTS = [int, int, …]"))

(** Is [line] a residual [Tx.Outputs] REQUIRE
    ([REQUIRE TX_OUTPUT_SUM outs >= N])?

    Distinguished from [REQUIRE MAP_SUM …], [REQUIRE SUM [..] …] and plain
    [REQUIRE name >= N] so the [build] loop routes a outputs residual to
    [Residual_tx_outputs] — the on-chain list walk over the declared stand-in's
    amounts. *)
let is_residual_tx_output_sum_require (line : string) : bool =
  let ul = String.uppercase_ascii line in
  String.starts_with ~prefix:"REQUIRE TX_OUTPUT_SUM " ul

(** Is [line] a residual real-SC outputs FOR EACH
    ([REQUIRE SC_OUTPUTS_SUM >= N])?

    Distinct from host stand-in [REQUIRE TX_OUTPUT_SUM outs >= N]: this form
    has no container name and routes to [Residual_sc_outputs_foreach] which
    walks TxInfo.outputs on the ScriptContext Data blob at UPLC runtime. *)
let is_residual_sc_outputs_sum_require (line : string) : bool =
  let ul = String.uppercase_ascii (String.trim line) in
  String.starts_with ~prefix:"REQUIRE SC_OUTPUTS_SUM " ul

(** Parse [REQUIRE SC_OUTPUTS_SUM >= N] → [Residual_sc_outputs_foreach]. *)
let parse_residual_sc_outputs_sum line : ((stmt -> stmt), string) result =
  match tokens line with
  | "REQUIRE" :: "SC_OUTPUTS_SUM" :: ">=" :: thr :: [] -> (
      match parse_int thr with
      | Error _ ->
          Error
            (Printf.sprintf
               "REQUIRE SC_OUTPUTS_SUM >= N: threshold %S is not an int" thr)
      | Ok threshold ->
          Ok
            (fun cont ->
              Residual_sc_outputs_foreach
                { threshold; reject_message = None; cont }))
  | _ -> Error "expected: REQUIRE SC_OUTPUTS_SUM >= N"

(** Parse [REQUIRE TX_OUTPUT_SUM outs >= N] into a [Residual_tx_outputs]
    body-wrapping builder.

    Builds a [Basic_ir.Residual_tx_outputs] node whose [txo_name] is [outs] and
    [threshold] is N (accept when summed output amounts ≥ N). The stand-in must
    be declared by an earlier [DIM outs AS TX_OUTPUTS = [..]]; it is looked up
    at fold / compile time, so this parser does not validate it exists (a
    missing stand-in surfaces as [ABAS-RESIDUAL-TX_OUTPUTS] at compile). Only
    the [>=] operator is accepted: it maps onto the residual [PLte(threshold,
    acc)] accept check (same contract as [REQUIRE MAP_SUM]). *)
let parse_residual_tx_output_sum line : ((stmt -> stmt), string) result =
  match tokens line with
  | "REQUIRE" :: "TX_OUTPUT_SUM" :: tname :: ">=" :: thr :: [] -> (
      match parse_int thr with
      | Error _ ->
          Error
            (Printf.sprintf
               "REQUIRE TX_OUTPUT_SUM outs >= N: threshold %S is not an int" thr)
      | Ok threshold ->
          Ok
            (fun cont ->
              Residual_tx_outputs
                { txo_name = tname; threshold; reject_message = None; cont }))
  | _ -> Error "expected: REQUIRE TX_OUTPUT_SUM outs >= N"

(** The distinguished real-ScriptContext outputs container name.

    [SC.OUTPUTS] (and its underscore alias [SC_OUTPUTS]) is not a host stand-in
    declared by a [DIM … AS TX_OUTPUTS]: it names the on-chain
    [ScriptContext → TxInfo.outputs] Data blob walked at UPLC runtime. A
    [FOR EACH RESIDUAL v IN SC.OUTPUTS >= N] is the FOR EACH sugar of
    [REQUIRE SC_OUTPUTS_SUM >= N] and routes to the same node,
    [Residual_sc_outputs_foreach]. Case-folded so the keyword works in any
    case ([sc.outputs], [Sc.Outputs], …), mirroring the rest of the surface. *)
let is_sc_outputs_container (cname : string) : bool =
  let uc = String.uppercase_ascii cname in
  String.equal uc "SC.OUTPUTS" || String.equal uc "SC_OUTPUTS"

(** Resolve a [FOR EACH RESIDUAL v IN <container> >= N] to the right residual
    node by container kind.

    A [FOR EACH RESIDUAL v IN name >= N] form names a container declared by an
    earlier [DIM … AS TX_OUTPUTS …] or [DIM … AS MAP …]. Both route to the same
    on-chain list walk (the residual sums the container's integer list); this
    decides only which table holds the container. A [name] that is neither a
    declared [Tx.Outputs] stand-in nor a declared map is a located error.

    The distinguished container [SC.OUTPUTS] (alias [SC_OUTPUTS]) is resolved
    first: it is not a host stand-in but the real ScriptContext outputs Data
    blob, so it routes to [Residual_sc_outputs_foreach] — the same node
    [REQUIRE SC_OUTPUTS_SUM >= N] produces.

    Returns [Ok wrap] where [wrap] builds the [Residual_sc_outputs_foreach],
    [Residual_tx_outputs] or [Residual_map_sum] node wrapping the continuation.
    The threshold is parsed here; a non-int threshold is a located error. *)
let parse_residual_for_each_in ~(maps : Basic_ir.map_decl list)
    ~(tx_outputs : Basic_ir.tx_output_decl list) (line : string)
    : ((stmt -> stmt), string) result =
  let toks = tokens line in
  let rec drop_ge = function
    | [] -> []
    | t :: rest when String.equal t ">=" -> rest
    | _ :: rest -> drop_ge rest
  in
  match drop_ge toks with
  | thr_tok :: _ -> (
      match parse_int thr_tok with
      | Error _ ->
          Error
            (Printf.sprintf
               "FOR EACH RESIDUAL v IN container >= N: threshold %S is not an \
                int"
               thr_tok)
      | Ok threshold -> (
          let rec take_before_ge acc = function
            | [] -> List.rev acc
            | t :: _ when String.equal t ">=" -> List.rev acc
            | t :: rest -> take_before_ge (t :: acc) rest
          in
          match take_before_ge [] toks with
          | [ "FOR"; "EACH"; "RESIDUAL"; _v; "IN"; cname ] -> (
              (* The distinguished SC.OUTPUTS container names the real
                 ScriptContext outputs Data blob (not a host stand-in), so it
                 routes to [Residual_sc_outputs_foreach] — the same node
                 [REQUIRE SC_OUTPUTS_SUM >= N] produces. Resolve it before the
                 declared-container lookups (which would reject it as
                 undeclared). *)
              if is_sc_outputs_container cname then
                Ok
                  (fun cont ->
                    Residual_sc_outputs_foreach
                      { threshold; reject_message = None; cont })
              else
                (* Resolve the container kind: a Tx.Outputs stand-in wins over a
                   map of the same name (defensive; names should not clash). *)
                match Basic_ir.lookup_tx_outputs tx_outputs cname with
                | Some _ ->
                    Ok
                      (fun cont ->
                        Residual_tx_outputs
                          {
                            txo_name = cname;
                            threshold;
                            reject_message = None;
                            cont;
                          })
                | None -> (
                    match Basic_ir.lookup_map maps cname with
                    | Some _ ->
                        Ok
                          (fun cont ->
                            Residual_map_sum
                              {
                                map_name = cname;
                                threshold;
                                reject_message = None;
                                cont;
                              })
                    | None ->
                        Error
                          (Printf.sprintf
                             "FOR EACH RESIDUAL v IN %S: %S is not a declared \
                              TX_OUTPUTS or MAP container"
                             cname cname)))
          | _ ->
              Error
                "expected: FOR EACH RESIDUAL v IN container >= N (need IN and \
                 >=)"))
  | [] -> Error "FOR EACH RESIDUAL v IN container >= N: missing threshold"

(** W6-021: is [line] the dual-parse [FOR EACH o IN SC.OUTPUTS] opener (the
    AdaBasic idiom form WITHOUT the [RESIDUAL] keyword)?

    Two spellings are accepted, both routing to a top-level
    [Residual_sc_outputs_foreach] (the real on-chain ScriptContext outputs walk):
    - [FOR EACH o IN SC.OUTPUTS >= N]   (inline threshold; NEXT o closes)
    - [FOR EACH o IN SC.OUTPUTS]        (threshold deferred to a following
      [REQUIRE Total >= N] line; NEXT o closes)

    This is the COBOL/Ada idiom shape the W6-021 surface wants: a loop over the
    ScriptContext outputs that reads as a plain iteration but lowers to the
    same residual sum as [REQUIRE SC_OUTPUTS_SUM]. Defined before the generic
    [FOR EACH] branch so the build loop routes it to the residual node instead
    of the host-fold [For_each] (whose grammar needs [= lo TO hi UP TO n] and
    so would otherwise reject it). The legacy [FOR EACH RESIDUAL o IN
    SC.OUTPUTS >= N] form is still matched first by [is_residual_map_for_opener]
    in the build loop, so it stays green. *)
let is_for_each_in_sc_outputs (line : string) : bool =
  let ul = String.uppercase_ascii (trim line) in
  String.starts_with ~prefix:"FOR EACH " ul
  &&
  (let toks = tokens line in
   match toks with
   | "FOR" :: "EACH" :: _ :: "IN" :: cname :: _ -> is_sc_outputs_container cname
   | _ -> false)

(** W6-021: parse [FOR EACH o IN SC.OUTPUTS >= N] (inline threshold) into a
    [Residual_sc_outputs_foreach] body-wrapping builder.

    The threshold may be omitted on the FOR line and deferred to a following
    [REQUIRE Total >= N] line (the residual sum form). This helper parses only
    the inline [>= N] case; a [None] return means "no inline threshold, look
    for REQUIRE Total after NEXT". Returns [Ok (Some threshold, wrap)] when the
    inline form carries a threshold, [Ok (None, id)] when the FOR line has no
    [>= N] (the body/NEXT/REQUIRE form), and [Error] only on a malformed
    inline threshold (non-int after [>=]). *)
let parse_for_each_sc_outputs_head line
    : (int option * (stmt -> stmt), string) result =
  let toks = tokens line in
  let rec drop_ge = function
    | [] -> []
    | t :: rest when String.equal t ">=" -> rest
    | _ :: rest -> drop_ge rest
  in
  match drop_ge toks with
  | [] -> Ok (None, fun cont -> cont)
  | thr_tok :: _ -> (
      match parse_int thr_tok with
      | Error _ ->
          Error
          (Printf.sprintf
             "FOR EACH o IN SC.OUTPUTS >= N: threshold %S is not an int" thr_tok)
      | Ok threshold ->
          Ok
            ( Some threshold,
              fun cont ->
                Residual_sc_outputs_foreach
                  { threshold; reject_message = None; cont } ))

(** W6-021: split lines for a [FOR EACH o IN … NEXT o] body up to the matching
    [NEXT <var>] (or bare [NEXT]).

    Each nested [FOR]/[FOR EACH] opener raises the depth; a [NEXT] (bare or
    with the loop var) lowers it. The [NEXT] that brings depth back to 0 closes
    THIS loop and is consumed. Returns (body_lines, lines_after_next).
    [for_var] is the loop variable name (the closer may repeat it as [NEXT o]);
    [for_line_no] feeds the error message. *)
let take_for_each_in_body ~(for_var : string) ~(for_line_no : int)
    (lines : (int * string) list)
    : (((int * string) list * (int * string) list), parse_error) result =
  let is_closer (l : string) =
    let toks = tokens (String.uppercase_ascii (trim l)) in
    match toks with
    | "NEXT" :: [] -> true
    | "NEXT" :: v :: [] -> String.uppercase_ascii v = String.uppercase_ascii for_var
    | _ -> false
  in
  let rec take depth acc = function
    | [] -> err for_line_no "FOR EACH needs NEXT"
    | (ln, l) :: rest ->
        if is_for_opener l then take (depth + 1) ((ln, l) :: acc) rest
        else if is_closer l then
          if depth = 0 then Ok (List.rev acc, rest)
          else take (depth - 1) ((ln, l) :: acc) rest
        else take depth ((ln, l) :: acc) rest
  in
  take 0 [] lines

let validate_sc_outputs_foreach_body
    (body_lines : (int * string) list) : (unit, parse_error) result =
  match body_lines with
  | [] -> Ok ()
  | (body_line_no, _) :: _ ->
      err body_line_no
        "FOR EACH o IN SC.OUTPUTS body is unsupported and was not ignored"

(** W6-021: parse the deferred-residual-sum threshold line
    [REQUIRE Total >= N] (or [REQUIRE total >= N], case-folded).

    [Total] is the virtual accumulator the residual SC-outputs walk sums into;
    only the [>=] operator is meaningful (sum ≥ threshold ⇒ accept), matching
    the residual [PLte(threshold, acc)] accept contract. The accumulator name
    is accepted in any case ([Total], [total], [TOTAL]) and is otherwise
    unconstrained — it names the loop's running sum, not a declared binding. *)
let parse_deferred_total_require (line : string) : (int, string) result =
  match tokens line with
  | "REQUIRE" :: accum :: ">=" :: n :: []
    when String.uppercase_ascii accum = "TOTAL" -> (
      match parse_int n with
      | Error _ ->
          Error
          (Printf.sprintf
             "REQUIRE Total >= N: threshold %S is not an int" n)
      | Ok threshold -> Ok threshold)
  | _ -> Error "expected: REQUIRE Total >= N"

(** Split lines for a FOR body up to the matching balanced [NEXT].

    Each nested [FOR]/[FOR EACH] opener raises the depth; each [NEXT] lowers
    it. The [NEXT] that brings depth back to 0 closes THIS loop and is
    consumed. Returns (body_lines, lines_after_next). Errors when an opener
    never finds its NEXT. [for_line] / [for_line_no] feed the error message. *)
let take_for_body ~(for_line_no : int) (lines : (int * string) list) :
    (((int * string) list * (int * string) list), parse_error) result =
  let rec take depth acc = function
    | [] -> err for_line_no "FOR needs NEXT"
    | (ln, l) :: rest ->
        let ul = String.uppercase_ascii (trim l) in
        if is_for_opener l then take (depth + 1) ((ln, l) :: acc) rest
        else if ul = "NEXT" then
          if depth = 0 then Ok (List.rev acc, rest)
          else take (depth - 1) ((ln, l) :: acc) rest
        else take depth ((ln, l) :: acc) rest
  in
  take 0 [] lines

(** Build a FOR body from lines between FOR and NEXT (default Accept for a
    non-empty body).

    Supports a nested [FOR … NEXT] block: an inner opener consumes its own
    balanced body up to its matching [NEXT] and recurses into a [For_each].
    Other body statements (ACCEPT / REJECT / REQUIRE / single- and multi-line
    IF) behave as in the single-level case. *)
let rec build_for_body (body_lines : (int * string) list) ~line_no :
    (stmt, parse_error) result =
  let has_terminal = function
    | Some _ -> true
    | None -> false
  in
  let rec build ~final = function
    | (ln, _) :: _ when has_terminal final ->
        err ln "unreachable statement after terminal"
    | [] -> (
        match final with
        | Some s -> Ok s
        | None -> Ok Accept)
    | (ln, line) :: xs ->
        (match
           Syntax_nongoal.detect_line ~filename:"<input>" ~line_number:ln line
         with
         | Some error -> err ln (Syntax.error_to_string error)
         | None ->
        let ul = String.uppercase_ascii line in
        if ul = "ACCEPT" then build ~final:(Some Accept) xs
        else if String.starts_with ~prefix:"REJECT" ul then (
          match parse_accept_or_reject ~line_no:ln line with
          | Error e -> Error e
          | Ok s -> build ~final:(Some s) xs)
        else if String.starts_with ~prefix:"REQUIRE " ul then (
          match parse_require ~line_no:ln line with
          | Error m -> err ln m
          | Ok wrap -> (
              match build ~final xs with
              | Error e -> Error e
              | Ok body -> Ok (wrap body)))
        else if String.starts_with ~prefix:"IF " ul then (
          match parse_if_line line with
          | Ok stmt -> build ~final:(Some stmt) xs
          | Error "MULTILINE_IF" -> (
              match parse_if_head line with
              | Error m -> err ln m
              | Ok (cond, []) -> (
                  match parse_multiline_if ~cond ~line_no:ln xs with
                  | Error e -> Error e
                  | Ok (stmt, rest) -> build ~final:(Some stmt) rest)
              | Ok (_, _) ->
                  err ln
                    "expected: IF name >|>=|=|<|<=|<> int THEN ACCEPT ELSE REJECT [msg]")
          | Error m -> err ln m)
        else if is_for_opener line then (
          (* Nested FOR: parse its head, then take its balanced body. *)
          match parse_for_head line with
          | Error m -> err ln m
          | Ok (var, from_e, to_e, up_to) -> (
              match take_for_body ~for_line_no:ln xs with
              | Error e -> Error e
              | Ok (inner_lines, after_inner) -> (
                  match build_for_body inner_lines ~line_no:ln with
                  | Error e -> Error e
                  | Ok inner_body ->
                      (* The inner FOR's continuation is whatever follows it
                         in this body; fold that as the [cont] of the inner
                         For_each. *)
                      (match build ~final after_inner with
                       | Error e -> Error e
                       | Ok after_stmt ->
                           Ok
                             (For_each
                                {
                                  var;
                                  from_e;
                                  to_e;
                                  up_to;
                                  body = inner_body;
                                  cont = after_stmt;
                                })))))
        else err ln ("FOR body: unsupported statement: " ^ line))
  in
  match body_lines with
  | [] -> Ok Accept
  | _ -> (
      match build ~final:None body_lines with
      | Error e -> Error e
      | Ok s -> Ok s
      | exception _ -> err line_no "FOR body parse failed")

let parse_program (src : string) : (program, parse_error) result =
  match Adabasic_canonical_cli.route_source ~filename:"<input>" src with
  | Adabasic_canonical_cli.Narrowing ->
      err 1
        "narrowing sources use PLUTUS V3 WITH … END WITH and are not legacy \
         PROGRAM programs"
  | Adabasic_canonical_cli.Not_adabasic ->
      err 1 "source is not AdaBasic (RT-A1: never a legacy PROGRAM)"
  | Canonical -> (
      match Syntax_parser.parse ~filename:"<input>" src with
      | Ok contract ->
          Ok
            {
              name = contract.Syntax_ast.envelope.name.spelling;
              params = [];
              body = Accept;
              type_table = Basic_types.empty_table;
              functions = [];
              consts = [];
              maps = [];
              tx_outputs = [];
              purpose = Some Cabol_kernel.Script_context.Spending;
            }
      | Error error ->
          err error.Syntax.span.start.line (Syntax.error_to_string error))
  | Legacy_program -> (
  let is_comment (l : string) : bool =
    String.starts_with ~prefix:"'" l
    ||
    let ul = String.uppercase_ascii l in
    (* COBOL-style REM ... / REM<rest> full-line comments. An inline trailing
       REM is not a comment; only a line whose first token is REM. *)
    String.starts_with ~prefix:"REM " ul || ul = "REM"
  in
  let lines =
    src |> String.split_on_char '\n'
    |> List.mapi (fun i l -> (i + 1, trim l))
    |> List.filter (fun (_, l) -> l <> "" && not (is_comment l))
  in
  match lines with
  | (ln, l) :: rest when String.starts_with ~prefix:"PROGRAM " l ->
      let name = String.sub l 8 (String.length l - 8) |> trim in
      if name = "" then err ln "PROGRAM needs a name"
      else
        (* [build] threads type_table, functions, consts, maps, purpose. *)
        let is_terminal = function
          | Accept | Reject _ -> true
          | _ -> false
        in
        let has_terminal = function
          | Some stmt -> is_terminal stmt
          | None -> false
        in
        let rec build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final
            = function
          | (line_no, _) :: _ when has_terminal final ->
              err line_no "unreachable statement after terminal"
          | [] -> (
              match final with
              | Some body ->
                  Ok
                    {
                      name;
                      params = [ "ctx" ];
                      body;
                      type_table = tt;
                      functions = List.rev functions;
                      consts = List.rev consts;
                      maps = List.rev maps;
                      tx_outputs = List.rev tx_outputs;
                      purpose;
                    }
              | None -> err ln "program needs a reachable ACCEPT or REJECT")
          | (line_no, line) :: xs -> (
              match
                Syntax_nongoal.detect_line ~filename:"<input>"
                  ~line_number:line_no line
              with
              | Some error -> err line_no (Syntax.error_to_string error)
              | None ->
              let ul = String.uppercase_ascii line in
              if String.starts_with ~prefix:"PURPOSE " ul then (
                let pstr =
                  String.sub line 8 (String.length line - 8) |> trim
                in
                match Cabol_kernel.Script_context.purpose_of_string pstr with
                | None ->
                    err line_no
                      (Printf.sprintf
                         "unknown PURPOSE %S (expected SPENDING|MINTING|…)"
                         pstr)
                | Some purp ->
                    build ~tt ~functions ~consts ~maps
                      ~tx_outputs ~purpose:(Some purp) ~final xs)
              else if String.starts_with ~prefix:"FUNCTION " ul then (
                match parse_function_def line with
                | Error m -> err line_no m
                | Ok fdef ->
                    if List.length fdef.params < 2 then
                      err line_no "FUNCTION needs at least two parameters"
                    else
                      build ~tt ~functions:(fdef :: functions) ~consts ~maps
                        ~tx_outputs ~purpose ~final xs)
              else if ul = "ACCEPT" then
                build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final:(Some Accept) xs
              else if String.starts_with ~prefix:"REJECT" ul then
                let msg =
                  if String.length line <= 6 then "reject"
                  else String.sub line 7 (String.length line - 7) |> trim
                in
                let msg = if msg = "" then "reject" else msg in
                build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final:(Some (Reject msg))
                  xs
              else if String.starts_with ~prefix:"CONST " ul then (
                match parse_const line with
                | Error m -> err line_no m
                | Ok c ->
                    build ~tt ~functions ~consts:(c :: consts) ~maps
                      ~tx_outputs ~purpose ~final xs)
              else if String.starts_with ~prefix:"TYPE " ul then (
                match parse_type_enum line with
                | Error m -> err line_no m
                | Ok declare -> (
                    match declare tt with
                    | Error m -> err line_no m
                    | Ok tt' ->
                        build ~tt:tt' ~functions ~consts ~maps ~tx_outputs
                          ~purpose ~final xs))
              else if is_tx_output_dim line then (
                (* DIM name AS TX_OUTPUTS = [..] → host [Tx.Outputs] stand-in
                   declaration. Routes to [Basic_ir.Tx_output_dim] (a
                   host-prepared output lovelace list); a later
                   [REQUIRE TX_OUTPUT_SUM] / [FOR EACH RESIDUAL o IN outs]
                   walks its amounts at UPLC runtime. Must precede the MAP DIM
                   and generic DIM branches. *)
                match parse_tx_output_dim line with
                | Error m -> err line_no m
                | Ok (decl, wrap) -> (
                    match
                      build ~tt ~functions ~consts ~maps
                        ~tx_outputs:(decl :: tx_outputs) ~purpose ~final xs
                    with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else if is_map_dim line then (
                (* DIM name AS MAP OF STRING TO INT = { … } → host map
                   declaration. Routes to [Basic_ir.Map_dim] (host STRING→INT
                   container); a later [REQUIRE MAP_SUM] / [FOR EACH RESIDUAL v
                   IN map] walks its values at UPLC runtime. Must precede the
                   generic DIM branch. *)
                match parse_map_dim line with
                | Error m -> err line_no m
                | Ok (decl, wrap) -> (
                    match
                      build ~tt ~functions ~consts ~maps:(decl :: maps)
                        ~tx_outputs ~purpose ~final xs
                    with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else if is_let_assign line then (
                (* LET name = value → type-inferred DIM (W6-022 assign sugar).
                   Routes to the same Dim node as the generic DIM branch, so a
                   [LET x = 5] binds [x] exactly as [DIM x AS INT = 5] would.
                   Must precede the generic DIM branch. *)
                match parse_let_assign line with
                | Error m -> err line_no m
                | Ok wrap -> (
                    match build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final xs with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else if String.starts_with ~prefix:"DIM " ul then (
                match parse_dim line with
                | Ok wrap -> (
                    match build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final xs with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body })
                | Error _ -> (
                    match parse_dim_enum ~line_no line tt with
                    | Error e -> Error e
                    | Ok wrap -> (
                        match build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final xs with
                        | Error e -> Error e
                        | Ok p -> Ok { p with body = wrap p.body })))
              else if is_map_lookup_require line then (
                (* REQUIRE MAP_LOOKUP(m, "key") op N → host map lookup resolved
                   to a [Lit_int], folded as a normal comparison. Must precede
                   the generic REQUIRE / REQUIRE SUM / REQUIRE MAP_SUM branches.
                   The map is a host container, so this is a host-fold (not a
                   residual) — the lookup is decided at compile time. *)
                match parse_map_lookup_require ~maps line with
                | Error m -> err line_no m
                | Ok wrap -> (
                    match build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final xs with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else if is_residual_sc_outputs_sum_require line then (
                (* A1: REQUIRE SC_OUTPUTS_SUM >= N → real SC Data FOR EACH. *)
                match parse_residual_sc_outputs_sum line with
                | Error m -> err line_no m
                | Ok wrap -> (
                    match build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final xs with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else if is_residual_tx_output_sum_require line then (
                (* REQUIRE TX_OUTPUT_SUM outs >= N → residual outputs walk.
                   Must precede the generic REQUIRE / REQUIRE SUM / REQUIRE
                   MAP_SUM branches. Routes to [Basic_ir.Residual_tx_outputs],
                   which [compile_program] compiles via the on-chain list walk
                   over the declared stand-in's amounts (not host-fold). *)
                match parse_residual_tx_output_sum line with
                | Error m -> err line_no m
                | Ok wrap -> (
                    match build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final xs with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else if is_residual_map_sum_require line then (
                (* REQUIRE MAP_SUM m >= N → residual map values walk.
                   Must precede the generic REQUIRE / REQUIRE SUM branches.
                   Routes to [Basic_ir.Residual_map_sum], which
                   [compile_program] compiles via the on-chain list walk over
                   the declared map's values (not host-fold). *)
                match parse_residual_map_sum line with
                | Error m -> err line_no m
                | Ok wrap -> (
                    match build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final xs with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else if is_residual_map_for_opener line then (
                (* FOR EACH RESIDUAL v IN container >= N → residual values walk
                   (the FOR EACH alias of REQUIRE MAP_SUM / REQUIRE
                   TX_OUTPUT_SUM). Must precede the FOR RESIDUAL / FOR EACH
                   branches. The container kind (map vs Tx.Outputs stand-in) is
                   resolved at build time against the declared maps and
                   tx_outputs; both route to the same on-chain list walk over
                   the container's integer list. *)
                match
                  parse_residual_for_each_in ~maps ~tx_outputs line
                with
                | Error m -> err line_no m
                | Ok wrap -> (
                    match build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final xs with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else if is_residual_sum_require line then (
                (* REQUIRE SUM [1, 2, 3] >= N → residual list-walk entry.
                   Must precede the generic REQUIRE branch (also starts with
                   "REQUIRE "). Routes to [Basic_ir.Residual_sum], which
                   [compile_program] compiles via the residual on-chain list
                   walk (not host-fold). *)
                match parse_residual_sum line with
                | Error m -> err line_no m
                | Ok wrap -> (
                    match build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final xs with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else if String.starts_with ~prefix:"REQUIRE " ul then (
                match parse_require ~line_no:line_no line with
                | Error m -> err line_no m
                | Ok wrap -> (
                    match build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final xs with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else if is_residual_for_opener line then (
                (* FOR RESIDUAL i = lo TO hi >= N → residual list-walk entry.
                   Must precede the generic FOR branch (also starts with
                   "FOR "). Routes to [Basic_ir.Residual_for], which
                   [compile_program] compiles via the residual on-chain list
                   walk over the range [lo..hi] (not host-fold). Single-line,
                   no NEXT — distinct from the host-fold FOR … UP TO … NEXT. *)
                match parse_residual_for line with
                | Error m -> err line_no m
                | Ok wrap -> (
                    match build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final xs with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else if is_for_each_in_sc_outputs line then
                (* W6-021: [FOR EACH o IN SC.OUTPUTS >= N … NEXT o] is the
                   AdaBasic idiom dual-parse of [FOR EACH RESIDUAL o IN
                   SC.OUTPUTS >= N] (the COBOL/Ada shape WITHOUT the RESIDUAL
                   keyword). Must precede the generic FOR branch (also starts
                   with "FOR EACH ") and follow the legacy [FOR EACH RESIDUAL …]
                   route. It lowers to a top-level [Residual_sc_outputs_foreach]
                   — the real on-chain ScriptContext outputs walk — so the
                   lowered UPLC and the stamped [residual_mode=Residual] are
                   byte-identical to [REQUIRE SC_OUTPUTS_SUM >= N].

                   The threshold is read either inline ([>= N] on the FOR line)
                   or deferred to a [REQUIRE Total >= N] line that follows
                   [NEXT o] (the residual-sum form). Non-empty loop bodies are
                   rejected until body-aware residual lowering exists; they are
                   never silently ignored. *)
                let for_var =
                  match tokens line with
                  | "FOR" :: "EACH" :: v :: _ -> v
                  | _ -> "o"
                in
                match parse_for_each_sc_outputs_head line with
                | Error m -> err line_no m
                | Ok (Some _threshold, inline_wrap) ->
                    (* Inline [>= N]: consume the body up to NEXT then wrap.
                       The residual node's continuation is whatever the rest
                       of the program folds (typically ACCEPT). *)
                    (match take_for_each_in_body ~for_var ~for_line_no:line_no xs with
                    | Error e -> Error e
                    | Ok (body_lines, after) ->
                        (match validate_sc_outputs_foreach_body body_lines with
                        | Error e -> Error e
                        | Ok () ->
                            (match
                               build ~tt ~functions ~consts ~maps ~tx_outputs
                                 ~purpose ~final after
                             with
                            | Error e -> Error e
                            | Ok p -> Ok { p with body = inline_wrap p.body })))
                | Ok (None, _id) ->
                    (* No inline threshold: the threshold is deferred to a
                       [REQUIRE Total >= N] line after NEXT. Take the body up
                       to NEXT, then expect the REQUIRE form. *)
                    (match take_for_each_in_body ~for_var ~for_line_no:line_no xs with
                    | Error e -> Error e
                    | Ok (body_lines, after) ->
                        (match validate_sc_outputs_foreach_body body_lines with
                        | Error e -> Error e
                        | Ok () ->
                            match after with
                            | (rln, rline) :: rest
                              when
                                String.starts_with ~prefix:"REQUIRE "
                                  (String.uppercase_ascii rline) -> (
                                match parse_deferred_total_require rline with
                                | Error m -> err rln m
                                | Ok threshold ->
                                    let wrap cont =
                                      Residual_sc_outputs_foreach
                                        { threshold; reject_message = None; cont }
                                    in
                                    (match
                                       build ~tt ~functions ~consts ~maps
                                         ~tx_outputs ~purpose ~final rest
                                     with
                                    | Error e -> Error e
                                    | Ok p -> Ok { p with body = wrap p.body }))
                            | (rln, _) :: _ ->
                                err rln
                                  "FOR EACH o IN SC.OUTPUTS … NEXT o needs a \
                                   REQUIRE Total >= N threshold"
                            | [] ->
                                err line_no
                                  "FOR EACH o IN SC.OUTPUTS … NEXT o needs a \
                                   following REQUIRE Total >= N"))
              else if
                String.starts_with ~prefix:"FOR " ul
                || String.starts_with ~prefix:"FOR EACH " ul
              then (
                match parse_for_head line with
                | Error m -> err line_no m
                | Ok (var, from_e, to_e, up_to) -> (
                    (* Depth-aware: a nested FOR's own NEXT must not close this
                       loop. [take_for_body] balances openers/closers. *)
                    match take_for_body ~for_line_no:line_no xs with
                     | Error e -> Error e
                     | Ok (body_lines, after) -> (
                         match
                           build_for_body body_lines ~line_no
                         with
                         | Error e -> Error e
                         | Ok for_body -> (
                             match after with
                             | [] ->
                                 err line_no
                                   "FOR needs a following reachable ACCEPT or REJECT"
                             | _ -> (
                                 match
                                   build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final after
                                 with
                                 | Error e -> Error e
                                 | Ok p ->
                                     Ok
                                       {
                                         p with
                                         body =
                                           For_each
                                             {
                                               var;
                                               from_e;
                                               to_e;
                                               up_to;
                                               body = for_body;
                                               cont = p.body;
                                             };
                                       })))))
              else if String.starts_with ~prefix:"IF " ul then (
                match parse_if_line line with
                | Ok stmt ->
                    build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final:(Some stmt) xs
                | Error "MULTILINE_IF" -> (
                    match parse_if_head line with
                    | Error m -> err line_no m
                    | Ok (cond, []) -> (
                        match
                          parse_multiline_if ~cond ~line_no xs
                        with
                        | Error e -> Error e
                        | Ok (stmt, rest) ->
                            build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final:(Some stmt)
                              rest)
                    | Ok (_, _) ->
                        err line_no
                          "expected: IF name >|>=|=|<|<=|<> int THEN ACCEPT \
                           ELSE REJECT [msg]")
                | Error m -> err line_no m)
              else if String.starts_with ~prefix:"EVALUATE " ul then (
                match tokens line with
                | "EVALUATE" :: scrut_name :: [] ->
                    let scrutinee = Var scrut_name in
                    (match parse_evaluate ~scrutinee ~line_no xs with
                     | Error e -> Error e
                     | Ok (stmt, rest) ->
                         build ~tt ~functions ~consts ~maps ~tx_outputs ~purpose ~final:(Some stmt)
                           rest)
                | _ ->
                    err line_no
                      "expected: EVALUATE <variable> (multi-line WHEN … END \
                       EVALUATE)")
              else if String.starts_with ~prefix:"SELECT CASE " ul then (
                (* W6-023: SELECT CASE <variable> is the Ada/COBOL-syntax sugar
                   for EVALUATE. It maps into the same [Basic_ir.Evaluate] node
                   (CASE → WHEN, CASE ELSE → WHEN OTHER, END SELECT → END
                   EVALUATE), so the lowered UPLC is byte-identical to the
                   equivalent EVALUATE program. Routed right after the EVALUATE
                   branch. *)
                match tokens line with
                | "SELECT" :: "CASE" :: scrut_name :: [] ->
                    let scrutinee = Var scrut_name in
                    (match parse_select_case ~scrutinee ~line_no xs with
                     | Error e -> Error e
                     | Ok (stmt, rest) ->
                         build ~tt ~functions ~consts ~maps ~tx_outputs
                           ~purpose ~final:(Some stmt) rest)
                | _ ->
                    err line_no
                      "expected: SELECT CASE <variable> (multi-line CASE … END \
                       SELECT)")
              else err line_no ("unknown statement: " ^ line))
        in
        build ~tt:Basic_types.empty_table ~functions:[] ~consts:[] ~maps:[]
          ~tx_outputs:[] ~purpose:(Some Cabol_kernel.Script_context.Spending)
          ~final:None rest
  | (ln, _) :: _ -> err ln "program must start with PROGRAM name"
  | [] -> err 1 "empty source")

(** ABAS-0 formatter prototype — reconstruct a readable surface form. *)

(** RHS/operand rendering: an int literal, a named variable (CONST/DIM), or a
    placeholder. Used by [pp_cond] so a REQUIRE/IF that names a CONST renders
    [name op Threshold] rather than [...]. *)
let pp_operand = function
  | Lit_int n -> string_of_int n
  | Var v -> v
  | _ -> "?"

(** Render a comparison condition [lhs op rhs] for REQUIRE/IF pretty-printing.

    Handles all six operators and either-order operands (the host fold may
    reorient a comparison; the pretty form keeps the source shape when both
    sides are [Var]/[Lit_int]). *)
let pp_cond = function
  | Gt (a, b) -> Printf.sprintf "%s > %s" (pp_operand a) (pp_operand b)
  | Ge (a, b) -> Printf.sprintf "%s >= %s" (pp_operand a) (pp_operand b)
  | Eq (a, b) -> Printf.sprintf "%s = %s" (pp_operand a) (pp_operand b)
  | Lt (a, b) -> Printf.sprintf "%s < %s" (pp_operand a) (pp_operand b)
  | Le (a, b) -> Printf.sprintf "%s <= %s" (pp_operand a) (pp_operand b)
  | Neq (a, b) -> Printf.sprintf "%s <> %s" (pp_operand a) (pp_operand b)
  | _ -> "…"

let rec pp_stmt = function
  | Accept -> "ACCEPT"
  | Reject msg -> "REJECT " ^ msg
  | Require_cardano (predicate, cont) ->
      (match predicate with
      | Ada_always_accept -> "REQUIRE ALWAYS_ACCEPT"
      | Ada_has_signer name -> "REQUIRE HAS_SIGNER " ^ name
      | Ada_lower_bound n -> Printf.sprintf "REQUIRE TX_LOWER_BOUND >= %d" n
      | Ada_value_paid_to (a, n) ->
          Printf.sprintf "REQUIRE VALUE_PAID_TO %s >= %d" a n
      | Ada_signer_count (n, names) ->
          Printf.sprintf "REQUIRE SIGNER_COUNT %d OF %s" n
            (String.concat " " names)
      | Ada_redeemer_message m ->
          Printf.sprintf "REQUIRE REDEEMER_MESSAGE %S" m
      | Ada_redeemer_sha256 h -> "REQUIRE REDEEMER_SHA256 " ^ h
      | Ada_authority (tx, i) -> Printf.sprintf "REQUIRE AUTHORITY %s %d" tx i
      | Ada_mints_one -> "REQUIRE MINTS_ONE")
      ^ "\n" ^ pp_stmt cont
  | Dim { name; ty; init; body } ->
      let ty_s =
        match ty with
        | TInt -> "INT"
        | TBool -> "BOOL"
        | TEnum e -> e
        | TMap -> "MAP"
      in
      let init_s =
        match init with
        | Lit_int n -> string_of_int n
        | Lit_bool b -> if b then "true" else "false"
        | Lit_enum t -> t
        | Call (f, args) ->
            let args_s =
              args
              |> List.map (function
                   | Lit_int n -> string_of_int n
                   | _ -> "?")
              |> String.concat ", "
            in
            Printf.sprintf "%s(%s)" f args_s
        | _ -> "?"
      in
      Printf.sprintf "DIM %s AS %s = %s\n%s" name ty_s init_s (pp_stmt body)
  | Require { cond; cont; _ } ->
      Printf.sprintf "REQUIRE %s\n%s" (pp_cond cond) (pp_stmt cont)
  | If_then { cond; then_s; else_s } ->
      (* Prefer multi-line pretty when bodies are terminal. *)
      Printf.sprintf "IF %s THEN\n%s\nELSE\n%s\nEND IF" (pp_cond cond)
        (pp_stmt then_s) (pp_stmt else_s)
  | Evaluate { scrutinee; cases; otherwise } ->
      let scrut =
        match scrutinee with Var x -> x | _ -> "…"
      in
      let pp_pat = function
        | Lit_int n -> string_of_int n
        | Lit_bool b -> if b then "true" else "false"
        | Lit_enum t -> t
        | _ -> "…"
      in
      let arms =
        cases
        |> List.map (fun (pat, body) ->
               Printf.sprintf "WHEN %s\n%s" (pp_pat pat) (pp_stmt body))
        |> String.concat "\n"
      in
      Printf.sprintf "EVALUATE %s\n%s\nWHEN OTHER\n%s\nEND EVALUATE" scrut
        arms (pp_stmt otherwise)
  | For_each { var; from_e; to_e; up_to; body; cont } ->
      let lo =
        match from_e with Lit_int n -> string_of_int n | _ -> "?"
      in
      let hi =
        match to_e with Lit_int n -> string_of_int n | _ -> "?"
      in
      Printf.sprintf "FOR %s = %s TO %s UP TO %d\n%s\nNEXT\n%s" var lo hi
        up_to (pp_stmt body) (pp_stmt cont)
  | Residual_sum { items; threshold; reject_message = _; cont } ->
      (* Pretty-print in the surface REQUIRE SUM [...] >= N form so the
         residual entry round-trips through the parser. [_] is ACCEPT unless
         the cont is something else (teaching programs use ACCEPT). *)
      let items_s =
        items |> List.map string_of_int |> String.concat ", "
      in
      Printf.sprintf "REQUIRE SUM [%s] >= %d\n%s" items_s threshold
        (pp_stmt cont)
  | Residual_for { var; from_i; to_i; threshold; reject_message = _; cont } ->
      (* Pretty-print in the surface FOR RESIDUAL … >= N form so the residual
         entry round-trips through the parser. [_] is ACCEPT unless the cont is
         something else (teaching programs use ACCEPT). *)
      Printf.sprintf "FOR RESIDUAL %s = %d TO %d >= %d\n%s" var from_i to_i
        threshold (pp_stmt cont)
  | Map_dim { name; decl; body } ->
      (* Pretty-print in the surface DIM … AS MAP OF STRING TO INT = { … } form
         so the declaration round-trips through the parser. Entries are
         quoted-key = int, comma-separated. *)
      let entries_s =
        decl.entries
        |> List.map (fun (k, v) -> Printf.sprintf "\"%s\" = %d" k v)
        |> String.concat ", "
      in
      Printf.sprintf "DIM %s AS MAP OF STRING TO INT = { %s }\n%s" name entries_s
        (pp_stmt body)
  | Residual_map_sum { map_name; threshold; reject_message = _; cont } ->
      (* Pretty-print in the surface REQUIRE MAP_SUM … >= N form so the residual
         map entry round-trips through the parser. [_] is ACCEPT unless the cont
         is something else (teaching programs use ACCEPT). *)
      Printf.sprintf "REQUIRE MAP_SUM %s >= %d\n%s" map_name threshold
        (pp_stmt cont)
  | Tx_output_dim { name; decl; body } ->
      (* Pretty-print in the surface DIM … AS TX_OUTPUTS = [..] form so the
         declaration round-trips through the parser. Amounts are comma-separated
         ints (each output's lovelace). *)
      let amounts_s =
        decl.amounts |> List.map string_of_int |> String.concat ", "
      in
      Printf.sprintf "DIM %s AS TX_OUTPUTS = [ %s ]\n%s" name amounts_s
        (pp_stmt body)
  | Residual_tx_outputs { txo_name; threshold; reject_message = _; cont } ->
      (* Pretty-print in the surface REQUIRE TX_OUTPUT_SUM … >= N form so the
         residual outputs entry round-trips through the parser. [_] is ACCEPT
         unless the cont is something else (teaching programs use ACCEPT). *)
      Printf.sprintf "REQUIRE TX_OUTPUT_SUM %s >= %d\n%s" txo_name threshold
        (pp_stmt cont)
  | Residual_sc_outputs_foreach { threshold; reject_message = _; cont } ->
      (* Pretty-print in the [REQUIRE SC_OUTPUTS_SUM] form (not the FOR EACH
         sugar) so the node round-trips: both [REQUIRE SC_OUTPUTS_SUM >= N]
         and [FOR EACH RESIDUAL o IN SC.OUTPUTS >= N] lower to this same node,
         so this is intentionally asymmetric with the FOR EACH sugar. *)
      Printf.sprintf "REQUIRE SC_OUTPUTS_SUM >= %d\n%s" threshold (pp_stmt cont)

(** Render declared enums as [TYPE … IS ENUM …] lines (one per enum).

    Emitted before the body so pretty output round-trips: an enum [DIM … AS
    <Enum>] or [EVALUATE] over an enum Dim needs the enum in scope to parse. *)
let pp_type_table (tt : Basic_types.type_table) : string =
  let decls =
    tt.enums
    |> List.rev
    |> List.map (fun (e : Basic_types.enum_decl) ->
           Printf.sprintf "TYPE %s IS ENUM %s" e.name (String.concat ", " e.tags))
  in
  match decls with [] -> "" | _ -> String.concat "\n" decls ^ "\n"

let pp_functions (fs : func_def list) : string =
  match fs with
  | [] -> ""
  | _ ->
      fs
      |> List.map (fun (f : func_def) ->
             let params = String.concat ", " f.params in
             let body_s =
               match f.body with
               | Add (Var a, Var b) -> Printf.sprintf "%s + %s" a b
               | _ -> "…"
             in
             Printf.sprintf "FUNCTION %s(%s) = %s" f.name params body_s)
      |> String.concat "\n"
      |> fun s -> s ^ "\n"

let pp_purpose (purpose : Cabol_kernel.Script_context.purpose option) : string =
  match purpose with
  | None -> ""
  | Some p ->
      "PURPOSE "
      ^ Cabol_kernel.Script_context.purpose_to_string p
      ^ "\n"

(** ABAS-0 (W13): render top-level [CONST name = n] lines (one per const).

    Emitted after PURPOSE and before FUNCTION/TYPE so pretty output round-trips:
    a CONST must be in scope before any REQUIRE that names it. *)
let pp_consts (consts : (string * int) list) : string =
  match consts with
  | [] -> ""
  | _ ->
      consts
      |> List.rev
      |> List.map (fun (n, v) -> Printf.sprintf "CONST %s = %d" n v)
      |> String.concat "\n"
      |> fun s -> s ^ "\n"

let pretty (p : program) : string =
  Printf.sprintf "PROGRAM %s\n%s%s%s%s%s\n" p.name (pp_purpose p.purpose)
    (pp_consts p.consts) (pp_functions p.functions) (pp_type_table p.type_table)
    (pp_stmt p.body)

(** Is this program exactly a chain of Cardano policy legs ending in ACCEPT?

    Whole-program recognition, deliberately: a policy leg has no meaning
    sitting among host statements, and the host fold refuses it for the same
    reason. Returns the legs in source order. *)
let rec cardano_policy_legs (s : stmt) : cardano_predicate list option =
  match s with
  | Accept -> Some []
  | Require_cardano (predicate, cont) ->
      Option.map (fun rest -> predicate :: rest) (cardano_policy_legs cont)
  | _ -> None

(** Compile a recognised policy through the SHARED residual builders.

    Same builders the line scanner uses, so the canonical route and the scanner
    emit the same artifact. That is the property that makes moving a port from
    one to the other a qualification step rather than a rewrite. *)
let compile_cardano_policy_with ?requested_optimization (legs : cardano_predicate list) :
    Compile.compile_outcome option =
  let module R = Cabol_backend.Residual_sc_pred in
  let signers =
    List.filter_map (function Ada_has_signer s -> Some s | _ -> None) legs
  in
  let deadline =
    List.find_map (function Ada_lower_bound n -> Some n | _ -> None) legs
  in
  let paid =
    List.find_map
      (function Ada_value_paid_to (a, n) -> Some (a, n) | _ -> None)
      legs
  in
  let threshold =
    List.find_map
      (function Ada_signer_count (n, names) -> Some (n, names) | _ -> None)
      legs
  in
  let message =
    List.find_map (function Ada_redeemer_message m -> Some m | _ -> None) legs
  in
  let sha256 =
    List.find_map (function Ada_redeemer_sha256 h -> Some h | _ -> None) legs
  in
  let authority =
    List.find_map
      (function Ada_authority (tx, i) -> Some (tx, i) | _ -> None)
      legs
  in
  let mints_one = List.exists (function Ada_mints_one -> true | _ -> false) legs in
  let hex_bytes hex =
    let n = String.length hex in
    if n mod 2 <> 0 then None
    else
      try
        Some
          (Bytes.init (n / 2) (fun i ->
               Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2))))
      with _ -> None
  in
  (* Anything not obviously well formed falls through to the line scanner,
     which owns the precise diagnostics. In particular a REPEATED leg must not
     be silently collapsed: List.find_map would take the first
     TX_LOWER_BOUND and ignore a contradictory second one, where the scanner
     reports ABAS-RESIDUAL-SC. Being more permissive than the route it is
     replacing would be a regression dressed up as coverage. *)
  let count f = List.length (List.filter f legs) in
  let repeated =
    count (function Ada_lower_bound _ -> true | _ -> false) > 1
    || count (function Ada_value_paid_to _ -> true | _ -> false) > 1
    || count (function Ada_signer_count _ -> true | _ -> false) > 1
    || count (function Ada_redeemer_message _ -> true | _ -> false) > 1
    || count (function Ada_redeemer_sha256 _ -> true | _ -> false) > 1
    || count (function Ada_authority _ -> true | _ -> false) > 1
    || count (function Ada_always_accept -> true | _ -> false) > 1
    || count (function Ada_mints_one -> true | _ -> false) > 1
  in
  if repeated then None
  else
  match legs with
  | [] -> None
  | [ Ada_always_accept ] -> Some (R.compile_accept_all_with ?requested_optimization ())
  | _ when List.exists (function Ada_always_accept -> true | _ -> false) legs ->
      (* Unconditional accept is not a conjunct; combining it with a condition
         is a source error, not a leg to be quietly dropped. *)
      None
  | _ when authority <> None || mints_one ->
      if signers <> [] || deadline <> None || paid <> None || threshold <> None
         || message <> None || sha256 <> None
      then None
      else
        Some
          (R.compile_minting_legs_with ?requested_optimization ~scope_name:"adabasic-fc04-mint"
             ~accept_site:"fc04-accept" ~mint_site:"fc04-mint-one"
             ~authority_site:"fc04-authority" ~mint_one:mints_one ?authority ())
  | _ when message <> None || sha256 <> None ->
      if deadline <> None || paid <> None || threshold <> None then None
      else if message <> None && sha256 <> None then None
      else
        let digest = Option.bind sha256 hex_bytes in
        if sha256 <> None && digest = None then None
        else
          Some
            (R.compile_redeemer_legs_with ?requested_optimization ~scope_name:"adabasic-fc02-redeemer"
               ~accept_site:"fc02-accept" ~signer_site:"fc02-signer"
               ~message_site:"fc02-redeemer" ~digest_site:"fc06-hashlock"
               ?message ?digest ~signers ())
  | _ -> (
      match threshold with
      | Some (n, authorized) ->
          (* Same constraints the scanner enforces. Falling through rather
             than accepting a malformed threshold keeps the canonical route
             from being MORE permissive than the one it replaces, which would
             turn a rejected source into a compiled one. *)
          let distinct =
            List.length (List.sort_uniq compare authorized)
            = List.length authorized
          in
          (* Reuse the SCANNER's own predicates rather than re-deriving them.
             Two independent copies of "what is a valid authorized name" drift,
             and mine already drifted twice while writing this: it let ">=" and
             then "ACCEPT" through, each caught by a different case in the
             existing rejection test. *)
          let clean =
            List.for_all
              (fun a ->
                a <> ""
                (* A well-formed name has no quote left after unquoting, so a
                   stray one means the token was malformed -- an opening-only
                   `"a1`, a closing-only `a1"`, an embedded quote. Structural,
                   because enumerating malformed shapes kept missing one. *)
                && (not (String.contains a '"'))
                && (not (Residual_sc_surface.is_reserved_authorized_token a))
                && not (Residual_sc_surface.is_operator_token a))
              authorized
          in
          if signers <> [] || deadline <> None || paid <> None then None
          else if n < 1 || n > List.length authorized then None
          else if (not distinct) || not clean then None
          else Some
            (Residual_sc_surface.compile_signer_count_ge_with ?requested_optimization ~authorized
               ~threshold:n ())
      | None ->
          if signers = [] && deadline = None && paid = None then None
          else Some (R.compile_residual_sc_legs_with ?requested_optimization ~signers ?deadline ?paid ()))

let compile_cardano_policy __p1 =
  compile_cardano_policy_with __p1

let legacy_program_outcome ~line ~message =
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-PARSE"
          ~message:(Printf.sprintf "line %d: %s" line message)
          ~origin:Cabol_backend.Diagnostic.Parser ~language_id:"adabasic" ();
      ];
  }

let parse_and_compile_with ?requested_optimization (src : string) : Compile.compile_outcome =
  match Adabasic_canonical_cli.route_source ~filename:"<input>" src with
  | Adabasic_canonical_cli.Canonical ->
      Adabasic_canonical_cli.compile_source_with ?requested_optimization ~filename:"<input>" src
  | Adabasic_canonical_cli.Narrowing -> (
      (* PARITY GAP (lane 89 r2): narrowing/record sources compile through
         the residual surface as on main; the retirement inside
         [Residual_sc_surface] is gated off until forward parity. *)
      match Residual_sc_surface.try_compile_with ?requested_optimization src with
      | Some out -> out
      | None ->
          legacy_program_outcome ~line:1
            ~message:
              "narrowing source did not compile (expected PLUTUS V3 WITH … END \
               WITH)")
  | Adabasic_canonical_cli.Not_adabasic ->
      {
        Compile.artifacts = None;
        diagnostics =
          [
            Cabol_backend.Diagnostic.error ~code:"ABAS-PARSE"
              ~message:"source is not AdaBasic (RT-A1)"
              ~origin:Cabol_backend.Diagnostic.Parser ~language_id:"adabasic"
              ();
          ];
      }
  | Adabasic_canonical_cli.Legacy_program -> (
      match Residual_sc_surface.try_compile_with ?requested_optimization src with
      | Some out -> out
      | None -> (
          (* L36: the source used to be parsed twice here — once for the
             cardano-policy projection, then once more for the fallback.
             One parse now feeds both. *)
          match parse_program src with
          | Error { line; message } ->
              {
                Compile.artifacts = None;
                diagnostics =
                  [
                    Cabol_backend.Diagnostic.error ~code:"ABAS-PARSE"
                      ~message:(Printf.sprintf "line %d: %s" line message)
                      ~origin:Cabol_backend.Diagnostic.Parser
                      ~language_id:"adabasic" ();
                  ];
              }
          | Ok p -> (
              match cardano_policy_legs p.body with
              | Some legs -> (
                  match compile_cardano_policy_with ?requested_optimization legs with
                  | Some out -> out
                  | None -> compile_program_with ?requested_optimization p)
              | None -> compile_program_with ?requested_optimization p)))

(** Teaching ScriptContext stand-in under which [parse_and_eval] observes the
    compiled artifact.

    2026-08-22 (adversarial review item: eval/compile route consistency).
    [adabasic eval] used to parse with the legacy PROGRAM scanner and run
    [Basic_ir.evaluate_program], whose host fold {b errors} on
    [Require_cardano] — so every policy source the compiler itself accepts
    (HAS_SIGNER / TX_LOWER_BOUND / VALUE_PAID_TO / SIGNER_COUNT /
    ALWAYS_ACCEPT residual routes) evaluated as
    [Failure "AdaBasic compile failed before eval"] / exit 2. Eval now goes
    through the {b same} routing as [parse_and_compile] and observes the
    compiled artifact with [Eval_reference.evaluate_validator_with_data]
    over a teaching ScriptContext fixture — the same observation channel the
    kernel tests and [Residual_sc_pred.eval_with_sc] use.

    Defaults are the {e vacuous} context: no signatories, validity lower
    bound 0, no outputs. Under it an unconditional accept still accepts, a
    REJECT still rejects, and every signer/deadline/payment demand honestly
    fails (nothing is signed, nothing is paid, time has not advanced). The
    CLI can override the signatories and validity lower bound so a policy
    can be driven to its accept side. *)
let parse_and_compile __p1 =
  parse_and_compile_with __p1

type eval_context = {
  eval_signatories : string list;
  eval_validity_lower : int;
}

let default_eval_context = { eval_signatories = []; eval_validity_lower = 0 }

(** The teaching ScriptContext [Data] for an {!eval_context}. *)
let eval_context_data (ctx : eval_context) : Cabol_uplc.Uplc_ast.data =
  let spending =
    Cabol_kernel.Sc_fixture.Spending
      {
        tx_id = "adabasic-eval";
        out_index = 0;
        redeemer_int = 0;
        deadline_posix_ms = 0;
        lovelace_have = 0;
        lovelace_need = 0;
        datum_beneficiary = "";
      }
  in
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~signatories:ctx.eval_signatories ~validity_lower:ctx.eval_validity_lower
    spending

(** BE-009 observational eval over the {e same} compile routing as
    [parse_and_compile].

    A compile failure (parse, typing, bound, purity…) yields [Failure]
    carrying the diagnostics; otherwise the compiled artifact is applied to
    the teaching ScriptContext stand-in for [context] (default:
    {!default_eval_context}) and observed by the reference CEK evaluator.
    Host-folded Accept lowers to a unit success and a Reject to a UPLC
    [Error] term evaluated as [Failure]; residual artifacts make their
    accept/reject decision inside the observed walk. Because this shares
    [parse_and_compile] with [compile], eval and compile agree on what is a
    program by construction. *)
let parse_and_eval_with ?requested_optimization ?(context = default_eval_context) (src : string) :
    Eval_reference.t =
  let out = parse_and_compile_with ?requested_optimization src in
  match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      Eval_reference.Failure
        (if diags = "" then "AdaBasic compile produced no artifacts before eval"
         else diags)
  | Some arts ->
      Eval_reference.evaluate_validator_with_data arts
        (eval_context_data context)

(** ABAS-2 teaching C01 from SC fixture flat params (host-fold, no TSelect).

    Binds [redeemer_tag], [deadline_posix_ms], [lovelace_have], [lovelace_need]
    as DIMs, then REQUIREs redeemer_tag = 0 and lovelace_have >= lovelace_need
    (via concrete ints from the fixture). *)
let parse_and_eval ?context __p1 =
  parse_and_eval_with ?context __p1

let c01_from_sc_fixture (fx : Cabol_kernel.Sc_fixture.t) : program =
  let params = Cabol_kernel.Sc_fixture.flat_int_params fx in
  let get k =
    match List.assoc_opt k params with
    | Some n -> n
    | None -> 0
  in
  let redeemer = get "redeemer_tag" in
  let have = get "lovelace_have" in
  let need = get "lovelace_need" in
  {
    name = "AdaBasic-C01-sc";
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    functions = [];
    consts = [];
    maps = [];
    tx_outputs = [];
    purpose = Some Cabol_kernel.Script_context.Spending;
    body =
      Dim
        {
          name = "redeemer_tag";
          ty = TInt;
          init = Lit_int redeemer;
          body =
            Dim
              {
                name = "lovelace_have";
                ty = TInt;
                init = Lit_int have;
                body =
                  Dim
                    {
                      name = "lovelace_need";
                      ty = TInt;
                      init = Lit_int need;
                      body =
                        Require
                          {
                            cond = Eq (Var "redeemer_tag", Lit_int 0);
                            message = "redeemer must be 0";
                            cont =
                              Require
                                {
                                  cond =
                                    Ge
                                      ( Var "lovelace_have",
                                        Lit_int need );
                                  message = "lovelace insufficient";
                                  cont = Accept;
                                };
                          };
                    };
              };
        };
  }

let compile_c01_sc_fixture (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome =
  compile_program (c01_from_sc_fixture fx)

(** ABAS-2 / BE-009: compile C01 SC fixture program and observationally
    eval via [Eval_reference.evaluate_validator] (dummy Unit ScriptContext). *)
let eval_c01_sc_fixture (fx : Cabol_kernel.Sc_fixture.t) : Eval_reference.t =
  evaluate_program (c01_from_sc_fixture fx)
