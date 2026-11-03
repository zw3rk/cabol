type position = { line : int; column : int }
type span = { start_pos : position; end_pos : position }
type 'a located = { node : 'a; span : span }

type reduction = Sum | All | Any

(** One argument of a checked TxInfo value view.  Arguments are the sanctioned
    symbolic party [`` `script ``] (refused at typing until the own-script
    credential substrate lands) or a quoted hex string (payment credential,
    currency symbol, or token name — width-checked at typing).  The datum
    views (gap-closure WO D-K) add integer arguments — the declared Constr
    tag and field index — and the inline declared field-type symbol
    (`` `int ``); both are checked at typing, never here. *)
type view_arg =
  | View_script_symbol
  | View_hex_arg of string * span
  | View_int_arg of Z.t * span
  | View_type_arg of string * span

(** A checked TxInfo value view, `` tx[`domain;`key(args)] `` — the locked
    index-at-depth idiom of `` tx[`validity;`from] `` applied to value
    domains.  Keys are lowercase backtick symbols; the parenthesized argument
    list is omitted when the key takes none.  Keys are underscore-spelled
    (`` `lovelace_at ``): the lexer reads `-` outside identifiers as a signed
    integer start, so hyphenated keys would change existing parses.  The
    domain/key spellings are checked at access in {!Typed}: unknown keys and
    malformed identities are located refusals, never literals. *)
type value_view = {
  view_domain : string located;
      (** `` `outputs ``, `` `inputs ``, or `` `mint ``. *)
  view_key : string located;
      (** `` `lovelace_at ``, `` `asset_at ``, `` `asset ``:
          `` `count_at ``, and — datum reads — `` `datum_tag_at `` /
          `` `datum_field_at ``. *)
  view_args : view_arg located list;
}

type alignment = {
  left : expr located;
  right : expr located;
  on : expr located;
  missing : expr located;
}

and expr =
  | String_literal of string
  | Integer_literal of Z.t
  | Array_literal of expr located list
  | Name of string
  | Projection of string list
  | Int_each of expr located
  | Credential_each of expr located
  | Lovelace_of of expr located
  | Sha256_of of expr located
      (** [sha256' e] — the SHA-256 digest of [e], hex-encoded.

          An operator rather than a [redeemer.sha256] projection because
          hashing is a computation over a value, not a field of the context:
          the same digest may be taken of anything the language can name, and
          an operator composes where a projection would need one new path per
          hashable thing. String in, String out, since String is the only text
          element -- the result is compared against a hex literal. *)
  | Generic_each of string located * expr located list
  | Equality_each of expr located * expr located
  | Mask_where of expr located * expr located
  | Membership of expr located * expr located
  | Reduction of reduction * expr located
  | Scan of expr located
  | Value_view of value_view
      (** `` tx[`domain;`key(args)] `` — a checked TxInfo value view.  A read:
          the typing layer resolves the domain/key to a scalar Integer or
          Lovelace quantity and refuses unknown keys and malformed identity
          arguments at the view's own span. *)
  | Alignment of alignment
  | Greater_equal of expr located * expr located
  | Greater_than of expr located * expr located
  | Mul of expr located * expr located
      (** `` left * right `` — integer-width multiplication (WO-M-K). `%` is
          not a modulo spelling: the canonical lexer treats a percent sign as
          a line comment everywhere, so re-spelling it would change existing
          parses; multiplication spells `` * ``. *)
  | Div of expr located * expr located
      (** `` left / right `` — integer division truncating toward zero
          (UPLC ``quotientInteger``). A single `` / `` was previously a
          lex error (`` // `` keeps its comment reading), so accepting it is
          purely additive. *)
  | Mod of expr located * expr located
      (** `` left mod right `` — remainder with the sign of the left operand
          (UPLC ``remainderInteger``), the coherent partner of `` / ``:
          ``(a / b) * b + a mod b = a`` for every sign combination. Spelled
          as the q-kin keyword `` mod `` because the percent sign is the
          canonical line comment. *)
  | Boolean_and of expr located * expr located
  | Boolean_or of expr located * expr located
  | Lookup of expr located * expr located * expr located option

type binding = { name : string located; value : expr located }
type require = { message : string located; predicate : expr located }

(** The enrolled always-accept policy: a require that imposes no predicate.

    FC00 states "no condition of its own" as a program, and the array
    language has no vacuous expression to state it with -- [()] is not an
    expression, an empty array literal is refused, and a comparison over
    live context data ([count >= 0]) is a threshold surrogate rather than
    the policy itself. So the policy is enrolled as its own statement, the
    same shape as [require] with the predicate replaced by the policy's
    name. It is the whole program: the recogniser in {!Family_policy}
    accepts it alone and the lowering refuses anything around it. *)
type statement =
  | Purpose of Cabol_kernel.Script_context.purpose located
      (** Optional first-line header [purpose: certifying] (GEN-10). *)
  | Params of string located list
      (** KRD-29 parameter block: ``params:`fee`minimum`` — a backtick symbol
          vector of DECLARED script-parameter names in declaration order
          (SUB-PARAM-1: leading binders whose values come only from the
          deployment sidecar at compile time, never from source text). The
          backtick form is deliberate: ``params:[a; b]`` has always parsed as
          an ordinary binding of the name [params] to an array literal, so the
          block is spelled with the locked surface's symbol-vector idiom
          ([imports:`PlutusV3`VestingDatumV1;]) — the one spelling that is
          purely additive on this grammar. Untyped names: the declared value
          is raw Plutus Data from the sidecar; the consuming route states the
          consumption width (an integer bound reads it through unIData and
          rejects fail-closed on any other Data). *)
  | Binding of binding
  | Require of require
  | Require_always_accept of string located
type program = statement located list

let source_purpose_name = function
  | Cabol_kernel.Script_context.Spending -> "spending"
  | Minting -> "minting"
  | Certifying -> "certifying"
  | Rewarding -> "rewarding"
  | Voting -> "voting"
  | Proposing -> "proposing"

let declared_purpose (program : program) =
  match program with
  | { node = Purpose purpose; span } :: _ -> Some (purpose.node, span)
  | _ -> None

(** The KRD-29 parameter block when the program declares one: the located
    names in declaration order. At most one block is legal — the
    duplicate-block law (KARD-E2007) is {!Typed.check_program}'s, so callers
    here get the FIRST block and must not treat a second as absent; routes
    that never run the checker take [declared_params_exn] instead. *)
let declared_params (program : program) : string located list option =
  let rec find = function
    | [] -> None
    | { node = Params names; _ } :: _ -> Some names
    | _ :: rest -> find rest
  in
  find program

(** Array literals may contain scalar literals and names for scalar bindings.
    The parser can still reject two visibly different literal kinds, but a
    name's type is known only after dependency resolution. [Typed] performs
    the final homogeneous-scalar check. *)
let array_elements_have_valid_surface_shape values =
  let rec loop literal_kind = function
    | [] -> true
    | { node = Name _; _ } :: rest -> loop literal_kind rest
    | { node = String_literal _; _ } :: rest -> (
        match literal_kind with
        | None | Some `String -> loop (Some `String) rest
        | Some `Integer -> false)
    | { node = Integer_literal _; _ } :: rest -> (
        match literal_kind with
        | None | Some `Integer -> loop (Some `Integer) rest
        | Some `String -> false)
    | _ -> false
  in
  loop None values

type parse_error = { span : span; message : string }

let position ~line ~column = { line; column }
let point ~line ~column =
  let p = position ~line ~column in
  { start_pos = p; end_pos = p }
let span ~line ~start_column ~end_column =
  { start_pos = position ~line ~column:start_column;
    end_pos = position ~line ~column:end_column }
let error ~line ~column message = Error { span = point ~line ~column; message }

let is_ident_start c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'
let is_ident_char c = is_ident_start c || (c >= '0' && c <= '9')

type token_kind =
  | Ident of string | String of string | Integer of Z.t
  | Lbracket | Rbracket | Lparen | Rparen | Semicolon | Colon | Dot
  | Backtick
  | In | Where | Apostrophe | Equal | Sum_op | And_reduce | Or_reduce
  | Scan_op | Ge | Gt | Amp | Bar | Star | Slash
type token = { kind : token_kind; first : int; last : int }

let lex ~line_no line =
  let fail column message = error ~line:line_no ~column message in
  let rec loop i acc =
    let i =
      let rec skip j =
        if j < String.length line &&
           (line.[j] = ' ' || line.[j] = '\t' || line.[j] = '\r')
        then skip (j + 1) else j
      in skip i
    in
    if i >= String.length line then Ok (List.rev acc)
    else
      let one kind = loop (i + 1) ({ kind; first = i; last = i + 1 } :: acc) in
      match line.[i] with
      (* Line comments. `%` is what every checked-in Karda source already uses,
         and `//` is accepted alongside it. The canonical lexer had neither, so
         a commented canonical program failed to parse and compile_auto fell
         back to the vector leg parser, which then reported a misleading
         "expected SIGNER|PAID-TO|..." error instead of anything about
         comments. A language whose sources cannot carry a comment is not
         finished; found while porting FC03 to canonical syntax 2026-08-18. *)
      | '%' -> Ok (List.rev acc)
      | '/' when i + 1 < String.length line && line.[i + 1] = '/' ->
          Ok (List.rev acc)
      (* WO-M-K: a single `/` that already has a left operand on its line
         (an infix position) tokenizes as division. A `/` with NO preceding
         token on its line — the locked fixture's q-slash comment header
         (`/ Pure business logic …`, family_vesting_claim.karda:1) — keeps
         the pre-arithmetic lex error byte-identically (HARNESS.md pins
         `unexpected character` at line 1, column 1; additive-only law).
         `//` above keeps its comment reading, and `%` stays a comment —
         it is the canonical karda line comment, so modulo spells `mod`. *)
      | '/' when acc <> [] -> one Slash
      | '*' -> one Star
      | '[' -> one Lbracket | ']' -> one Rbracket
      | '(' -> one Lparen | ')' -> one Rparen | ';' -> one Semicolon
      | ':' -> one Colon | '.' -> one Dot | '`' -> one Backtick
      | '\'' -> one Apostrophe
      | '=' when i + 1 < String.length line && line.[i + 1] = '=' ->
          fail (i + 1) "unexpected `==`; use single `=`"
      | '=' -> one Equal
      | '&' when i + 1 < String.length line && line.[i + 1] = '/' ->
          loop (i + 2) ({ kind = And_reduce; first = i; last = i + 2 } :: acc)
      | '&' -> one Amp
      | '|' when i + 1 < String.length line && line.[i + 1] = '/' ->
          loop (i + 2) ({ kind = Or_reduce; first = i; last = i + 2 } :: acc)
      | '|' -> one Bar
      | '+' when i + 1 < String.length line && line.[i + 1] = '/' ->
          loop (i + 2) ({ kind = Sum_op; first = i; last = i + 2 } :: acc)
      | '+' when i + 1 < String.length line && line.[i + 1] = '\\' ->
          loop (i + 2) ({ kind = Scan_op; first = i; last = i + 2 } :: acc)
      | '>' when i + 1 < String.length line && line.[i + 1] = '=' ->
          loop (i + 2) ({ kind = Ge; first = i; last = i + 2 } :: acc)
      | '>' -> one Gt
      | '"' ->
          let buffer = Buffer.create 16 in
          let rec string_loop j =
            if j >= String.length line then fail (i + 1) "unterminated string literal"
            else match line.[j] with
            | '"' ->
                loop (j + 1)
                  ({ kind = String (Buffer.contents buffer);
                     first = i; last = j + 1 } :: acc)
            | '\\' when j + 1 < String.length line ->
                (match line.[j + 1] with
                 | '"' | '\\' as c -> Buffer.add_char buffer c; string_loop (j + 2)
                 | _ -> fail (j + 1) "only \\\" and \\\\ escapes are supported")
            | '\\' -> fail (j + 1) "unterminated string escape"
            | c -> Buffer.add_char buffer c; string_loop (j + 1)
          in string_loop (i + 1)
      | ('-' | '0' .. '9') ->
          if line.[i] = '-' &&
             (i + 1 >= String.length line ||
              line.[i + 1] < '0' || line.[i + 1] > '9')
          then fail (i + 1) "unexpected character"
          else
          let rec last j =
            if j < String.length line && line.[j] >= '0' && line.[j] <= '9'
            then last (j + 1) else j
          in
          let next = last (if line.[i] = '-' then i + 1 else i) in
          let text = String.sub line i (next - i) in
          loop next ({ kind = Integer (Z.of_string text);
                       first = i; last = next } :: acc)
      | c when is_ident_start c ->
          let rec last j =
            if j < String.length line && is_ident_char line.[j] then last (j + 1)
            else j
          in
          let next = last (i + 1) in
          let text = String.sub line i (next - i) in
          let kind =
            if text = "in" then In
            else if text = "where" then Where
            else Ident text
          in
          loop next ({ kind; first = i; last = next } :: acc)
      | _ -> fail (i + 1) "unexpected character"
  in
  loop 0 []

type parser = { line_no : int; tokens : token array; mutable index : int }
let current p =
  if p.index < Array.length p.tokens then Some p.tokens.(p.index) else None
let take p = let t = current p in Option.iter (fun _ -> p.index <- p.index + 1) t; t
let at p kind = match current p with Some t -> t.kind = kind | None -> false
let tok_span p first last =
  span ~line:p.line_no ~start_column:(first + 1) ~end_column:(last + 1)
let located p node first last = { node; span = tok_span p first last }
let parse_fail p message =
  let column = match current p with Some t -> t.first + 1
               | None -> (match Array.to_list p.tokens |> List.rev with
                          | t :: _ -> t.last | [] -> 1)
  in error ~line:p.line_no ~column message

let expect p kind message =
  match current p with
  | Some t when t.kind = kind -> ignore (take p); Ok t
  | _ -> parse_fail p message

let rec parse_expr p = parse_or p
and parse_or p =
  match parse_and p with
  | Error _ as e -> e
  | Ok left ->
      let rec loop left =
        if at p Bar then
          (ignore (take p);
           match parse_and p with
           | Error _ as e -> e
           | Ok right ->
               loop (located p (Boolean_or (left, right))
                       (left.span.start_pos.column - 1)
                       (right.span.end_pos.column - 1)))
        else Ok left
      in
      loop left
and parse_and p =
  match parse_where p with
  | Error _ as e -> e
  | Ok left ->
      let rec loop left =
        if at p Amp then
          (ignore (take p);
           match parse_where p with
           | Error _ as e -> e
           | Ok right ->
               loop (located p (Boolean_and (left, right))
                       (left.span.start_pos.column - 1)
                       (right.span.end_pos.column - 1)))
        else Ok left
      in
      loop left
and parse_where p =
  match parse_ge p with
  | Error _ as e -> e
  | Ok source ->
      if at p Where then
        (match take p with
         | None -> parse_fail p "expected `where`"
         | Some _ ->
         match parse_ge p with
         | Error _ as e -> e
         | Ok mask ->
             Ok (located p (Mask_where (source, mask))
                   (source.span.start_pos.column - 1)
                   (mask.span.end_pos.column - 1)))
      else Ok source
and parse_ge p =
  match parse_equality p with
  | Error e -> Error e
  | Ok left ->
      if at p Ge then
        (match take p with
         | None -> parse_fail p "expected `>=`"
         | Some _ ->
             (match parse_equality p with
              | Error e -> Error e
              | Ok right -> Ok (located p (Greater_equal (left, right))
                                  (left.span.start_pos.column - 1)
                                  (right.span.end_pos.column - 1))))
      else if at p Gt then
        (match take p with
         | None -> parse_fail p "expected `>`"
         | Some _ ->
             (match parse_equality p with
              | Error e -> Error e
              | Ok right -> Ok (located p (Greater_than (left, right))
                                  (left.span.start_pos.column - 1)
                                  (right.span.end_pos.column - 1))))
      else Ok left
and parse_equality p =
  match parse_mul p with
  | Error _ as e -> e
  | Ok left ->
      if at p Equal then
       (ignore (take p);
        match parse_mul p with
        | Error _ as e -> e
        | Ok right ->
            Ok (located p (Equality_each (left, right))
                  (left.span.start_pos.column - 1)
                  (right.span.end_pos.column - 1)))
      else Ok left
(* WO-M-K: the multiplicative level sits between equality (`=`) and the
   prefix reductions (`+/` `&/` `|/`), so `a * b >= c` reads `(a * b) >= c`
   and `+/ amounts * 2` reads `(+/ amounts) * 2`. Programs without `*`,
   `/`, or `mod` take exactly the old path (parse_equality → parse_sum),
   so no existing parse changes. *)
and parse_mul p =
  match parse_sum p with
  | Error _ as e -> e
  | Ok left ->
      let rec loop left =
        let operator =
          if at p Star then Some (fun l r -> Mul (l, r))
          else if at p Slash then Some (fun l r -> Div (l, r))
          else if at p (Ident "mod") then Some (fun l r -> Mod (l, r))
          else None
        in
        match operator with
        | None -> Ok left
        | Some build ->
            ignore (take p);
            (match parse_sum p with
             | Error _ as e -> e
             | Ok right ->
                 loop (located p (build left right)
                         (left.span.start_pos.column - 1)
                         (right.span.end_pos.column - 1)))
      in
      loop left
and parse_sum p =
  match current p with
  | Some { kind = Sum_op; first; _ } ->
      ignore (take p);
      (match parse_membership p with
       | Error _ as e -> e
       | Ok operand ->
           Ok (located p (Reduction (Sum, operand))
                 first (operand.span.end_pos.column - 1)))
  | Some { kind = And_reduce; first; _ } ->
      ignore (take p);
      (match parse_membership p with
       | Error _ as e -> e
       | Ok operand ->
           Ok (located p (Reduction (All, operand))
                 first (operand.span.end_pos.column - 1)))
  | Some { kind = Or_reduce; first; _ } ->
      ignore (take p);
      (match parse_membership p with
       | Error _ as e -> e
       | Ok operand ->
           Ok (located p (Reduction (Any, operand))
                 first (operand.span.end_pos.column - 1)))
  | Some { kind = Scan_op; first; _ } ->
      ignore (take p);
      (match parse_membership p with
       | Error _ as e -> e
       | Ok operand ->
           Ok (located p (Scan operand) first
                 (operand.span.end_pos.column - 1)))
  | _ -> parse_membership p
and parse_membership p =
  match parse_int_each p with
  | Error _ as e -> e
  | Ok left ->
      if at p In then
        (ignore (take p);
         match parse_int_each p with
         | Error _ as e -> e
         | Ok right -> Ok (located p (Membership (left, right))
                             (left.span.start_pos.column - 1)
                             (right.span.end_pos.column - 1)))
      else Ok left
and parse_each_arguments p =
  match expect p Lbracket "expected `[` after each function apostrophe" with
  | Error _ as e -> e
  | Ok _ ->
      if at p Rbracket then
        parse_fail p "generic each argument list must be nonempty"
      else
        let rec arguments acc =
          match parse_expr p with
          | Error _ as e -> e
          | Ok argument ->
              if at p Semicolon then
                (ignore (take p); arguments (argument :: acc))
              else
                (match expect p Rbracket
                         "expected `;` or `]` in each argument list" with
                 | Error _ as e -> e
                 | Ok close -> Ok (List.rev (argument :: acc), close))
        in
        arguments []

and parse_int_each p =
  if at p (Ident "int") || at p (Ident "credential") ||
     at p (Ident "lovelace") || at p (Ident "sha256") then
    (match take p with
     | None -> parse_fail p "expected contiguous apostrophe"
     | Some first ->
        (* The lexer intentionally keeps [int'] distinct from an identifier. *)
        (match current p with
         | Some { kind = Apostrophe; first = apostrophe_first; _ }
           when apostrophe_first = first.last ->
             ignore (take p);
             (match parse_primary p with
              | Error _ as e -> e
              | Ok operand ->
                  let node =
                    match first.kind with
                    | Ident "int" -> Some (Int_each operand)
                    | Ident "credential" -> Some (Credential_each operand)
                    | Ident "lovelace" -> Some (Lovelace_of operand)
                    | Ident "sha256" -> Some (Sha256_of operand)
                    | _ -> None
                  in
                  (match node with
                   | Some node ->
                       Ok (located p node first.first
                             (operand.span.end_pos.column - 1))
                   | None -> parse_fail p "expected a prefix expression"))
         | _ ->
             if first.kind = Ident "int" || first.kind = Ident "lovelace"
                || first.kind = Ident "sha256"
             then parse_primary_after_ident p first
             else parse_fail p "expected contiguous apostrophe"))
  else
    match current p with
    | Some { kind = Ident name; first; last } ->
        let next =
          if p.index + 1 < Array.length p.tokens
          then Some p.tokens.(p.index + 1)
          else None
        in
        (match next with
         | Some { kind = Apostrophe; first = apostrophe_first; _ }
           when apostrophe_first = last ->
             ignore (take p);
             ignore (take p);
             let arguments =
               if at p Lbracket then
                 (match parse_each_arguments p with
                  | Error _ as error -> error
                  | Ok (arguments, close) -> Ok (arguments, close.last))
               else
                 (match parse_primary p with
                  | Error _ as error -> error
                  | Ok argument ->
                      Ok ([ argument ], argument.span.end_pos.column - 1))
             in
             (match arguments with
              | Error _ as e -> e
              | Ok (arguments, last_column) ->
                  Ok (located p
                        (Generic_each
                           ({ node = name; span = tok_span p first last }, arguments))
                        first last_column))
         | Some { kind = Apostrophe; _ } ->
             ignore (take p);
             parse_fail p "function apostrophe must be contiguous with its name"
         | _ -> parse_primary p)
    | _ -> parse_primary p
and parse_primary_after_ident p first =
  (* Lookup is k's dict apply: `s`datum`. Contiguous `s.datum` is q's later
     field sugar, not k; `.` is apply-at-depth (spaced) or a special name
     (leading). *)
  let rec parts values last =
    if at p Backtick then
      (ignore (take p);
       match current p with
       | Some { kind = Ident value; last = next; _ } ->
           ignore (take p); parts (value :: values) next
       | _ -> parse_fail p "expected an identifier after `` ` ``")
    else if at p Dot then
      (match current p with
       | Some { first = dot_first; _ } when dot_first = last ->
           parse_fail p
             "`.` is apply-at-depth, not lookup; write `a`b` not `a.b`"
       | _ ->
           parse_fail p "apply-at-depth `.` is not implemented")
    else Ok (List.rev values, last)
  in
  let initial =
    match first.kind with
    | Ident s -> Ok s
    | _ -> parse_fail p "expected an identifier"
  in
  match initial with
  | Error _ as e -> e
  | Ok initial ->
  match parts [initial] first.last with
  | Error _ as e -> e
  | Ok (path, last) ->
      (match path with
       | [ name ] -> Ok (located p (Name name) first.first last)
       | _ -> Ok (located p (Projection path) first.first last))
and parse_alignment p first =
  let ( let* ) result continuation =
    match result with
    | Error _ as error -> error
    | Ok value -> continuation value
  in
  let* _ = expect p Lbracket "expected `[` after `align`" in
  let* left = parse_expr p in
  let* _ = expect p Semicolon "expected `;` after align left operand" in
  let* right = parse_expr p in
  let* _ = expect p Semicolon "expected `;` after align right operand" in
  let* on_label = current p |> function
    | Some ({ kind = Ident "on"; _ } as token) ->
        ignore (take p); Ok token
    | _ -> parse_fail p "expected `on` align label"
  in
  ignore on_label;
  let* _ = expect p Colon "expected `:` after align `on` label" in
  let* on = parse_expr p in
  let* _ = expect p Semicolon
              "expected `;` before align `missing` label" in
  let* missing_label = current p |> function
    | Some ({ kind = Ident "missing"; _ } as token) ->
        ignore (take p); Ok token
    | _ -> parse_fail p "expected `missing` align label"
  in
  ignore missing_label;
  let* _ = expect p Colon "expected `:` after align `missing` label" in
  let* missing = parse_expr p in
  let* close = expect p Rbracket "expected `]` after align" in
  Ok (located p (Alignment { left; right; on; missing }) first.first close.last)

(* A lowercase backtick symbol: the view domain/key spelling.  Uppercase or
   non-identifier symbols are a parse error at the symbol's own span — the
   locked idiom's keys are lowercase (`` tx[`validity;`from] ``, KRD-06). *)
and parse_view_symbol p what =
  match expect p Backtick (Printf.sprintf "expected a `` ` ``-symbol for the %s" what) with
  | Error _ as e -> e
  | Ok _ -> (
      match current p with
      | Some { kind = Ident value; first; last; _ } ->
          let lowercase_symbol =
            value <> ""
            && (let c = value.[0] in c >= 'a' && c <= 'z')
            && String.for_all
                 (function
                   | 'a' .. 'z' | '0' .. '9' | '_' -> true
                   | _ -> false)
                 value
          in
          if lowercase_symbol then begin
            ignore (take p);
            Ok (located p value first last)
          end
          else
            parse_fail p
              (Printf.sprintf
                 "checked-view %s must be a lowercase backtick symbol, got `%s`"
                 what value)
      | Some _ ->
          parse_fail p
            (Printf.sprintf
               "checked-view %s must be a lowercase backtick symbol"
               what)
      | None -> parse_fail p (Printf.sprintf "expected the checked-view %s" what))

(* One view argument: `` `script ``, a quoted string (hex-checked at
    typing), an integer literal (the datum views' tag/index — checked at
    typing), or a backtick symbol (the datum views' declared field type —
    checked at typing).  Parsing the wider argument shape for EVERY key
    keeps unknown-key refusals at the key's own span in {!Typed} (KARD-E2700)
    instead of a parse refusal at the first odd argument; arities are owned
    by typing exactly as before. *)
and parse_view_arg p =
  match current p with
  | Some { kind = Backtick; _ } -> (
      ignore (take p);
      match current p with
      | Some { kind = Ident "script"; first; last; _ } ->
          ignore (take p);
          Ok (located p View_script_symbol first last)
      | Some { kind = Ident value; first; last; _ } ->
          ignore (take p);
          Ok
            (located p (View_type_arg (value, tok_span p first last)) first
               last)
      | _ ->
          parse_fail p
            "expected a symbol after `` ` `` in a view argument (`script, or the datum views' declared field type)")
  | Some { kind = String value; first; last; _ } ->
      ignore (take p);
      Ok (located p (View_hex_arg (value, tok_span p first last)) first last)
  | Some { kind = Integer value; first; last; _ } ->
      ignore (take p);
      Ok (located p (View_int_arg (value, tok_span p first last)) first last)
  | _ ->
      parse_fail p
        "a view argument is `script, a quoted hex string, an integer literal, or a backtick field-type symbol"

(* The parenthesized view argument list: ``( arg ; arg )``.  Optional — every
    current key takes at least one argument, but the empty list is allowed
    here so the typing layer owns the arity refusal at the key's own span. *)
and parse_view_args p =
  if at p Lparen then
    (ignore (take p);
     let rec loop acc =
       match parse_view_arg p with
       | Error _ as e -> e
       | Ok arg ->
           if at p Semicolon then (ignore (take p); loop (arg :: acc))
           else if at p Rparen then
             (match take p with
              | None -> parse_fail p "expected `)`"
              | Some close -> Ok (List.rev (arg :: acc), close.last))
           else parse_fail p "expected `;` or `)` in view arguments"
     in
     loop [])
  else Ok ([], 0)

(* `` tx[`domain;`key(args)] `` — the checked value view.  Parses only the
    shape; the domain/key spellings, argument arities, and identity widths are
    checked at access in {!Typed}.  The datum keys parse their own argument
    shapes (party; integers; field type); every other key keeps the shared
    list, so existing spellings parse exactly as before. *)
and parse_value_view p =
  match expect p Lbracket "expected `[` after `tx` in a checked value view" with
  | Error _ as e -> e
  | Ok open_bracket -> (
      match parse_view_symbol p "domain" with
      | Error _ as e -> e
      | Ok domain -> (
          match expect p Semicolon "expected `;` after the view domain" with
          | Error _ as e -> e
          | Ok _ -> (
              match parse_view_symbol p "key" with
              | Error _ as e -> e
              | Ok key -> (
                  match parse_view_args p with
                  | Error _ as e -> e
                  | Ok (args, _args_end) -> (
                      match expect p Rbracket
                              "expected `]` after the checked value view" with
                      | Error _ as e -> e
                      | Ok close ->
                          Ok
                            (located p
                               (Value_view
                                  { view_domain = domain; view_key = key;
                                    view_args = args })
                               open_bracket.first
                               close.last))))))

and parse_primary p =
  match take p with
  | None -> parse_fail p "expected an expression"
  | Some { kind = String value; first; last } ->
      Ok (located p (String_literal value) first last)
  | Some { kind = Integer value; first; last } ->
      Ok (located p (Integer_literal value) first last)
  | Some { kind = Ident "tx"; _ } when at p Lbracket ->
      (* `` tx[`domain;`key(args)] `` — the checked value view.  Before this
         form existed, `tx` followed by `[` reached the binding/require
         parsers as a trailing `[` and was refused ("unexpected text after
         expression"), so accepting it here is purely additive. *)
      parse_value_view p
  | Some ({ kind = Ident "lookup"; first; _ } as lookup) when at p Lbracket ->
      ignore lookup;
      ignore (take p);
      (match parse_expr p with
       | Error _ as e -> e
       | Ok source ->
           match expect p Semicolon "expected `;` after lookup source" with
            | Error _ as e -> e
            | Ok _ ->
                match parse_expr p with
                 | Error _ as e -> e
                 | Ok key ->
                     let default =
                       if at p Semicolon then
                         (ignore (take p);
                          (match current p with
                          | Some { kind = Ident "default"; _ } ->
                              ignore (take p);
                              (match expect p Colon "expected `:` after `default`" with
                               | Error e -> Error e
                               | Ok _ ->
                                   (match current p with
                                    | Some { kind = Integer _; _ } ->
                                        (match parse_primary p with
                                         | Error e -> Error e
                                         | Ok value -> Ok (Some value))
                                    | _ -> parse_fail p "expected an integer"))
                          | _ -> Ok None))
                       else Ok None
                     in
                     (match default with
                      | Error _ as e -> e
                      | Ok default ->
                          match expect p Rbracket "expected `]` after lookup" with
                          | Error _ as e -> e
                          | Ok close ->
                              Ok (located p (Lookup (source, key, default)) first
                                    close.last)))
  | Some ({ kind = Ident "align"; first; last }) when at p Lbracket ->
      parse_alignment p { kind = Ident "align"; first; last }
  | Some { kind = Ident value; first; last } ->
      parse_primary_after_ident p { kind = Ident value; first; last }
  | Some { kind = Dot; first; _ } ->
      (* Special names: `.z`, `.z.ts`, `.Q`. Dots here are the namespace
         path, not dict lookup. *)
      let rec parts acc =
        match current p with
        | Some { kind = Ident s; last = next; _ } ->
            ignore (take p);
            if at p Dot then (
              match current p with
              | Some { first = dot_first; _ } when dot_first = next ->
                  ignore (take p);
                  parts (s :: acc)
              | _ -> Ok (List.rev (s :: acc), next))
            else Ok (List.rev (s :: acc), next)
        | _ -> parse_fail p "expected a name after `.`"
      in
      (match parts [] with
       | Error _ as e -> e
       | Ok ([], _) -> parse_fail p "expected a name after `.`"
       | Ok (segments, last) ->
           let name = "." ^ String.concat "." segments in
           Ok (located p (Name name) first last))
  | Some { kind = Lbracket; first; _ } ->
      let rec elements acc =
        if at p Rbracket then
          if acc = [] then parse_fail p "array literals must be nonempty"
          else
            (match take p with
             | None -> parse_fail p "expected `]`"
             | Some close ->
                 let values = List.rev acc in
                 (match values with
                  | first_value :: rest ->
                      (match first_value :: rest with
                      | values
                        when array_elements_have_valid_surface_shape values ->
                          Ok (located p (Array_literal values) first close.last)
                      | _ ->
                          parse_fail p
                            "array literal elements must be homogeneous strings, integers, or names bound to those scalar types")
                  | [] -> parse_fail p "array literals must be nonempty"))
        else
          match parse_expr p with
          | Error _ as e -> e
          | Ok value ->
              if at p Semicolon then
                (ignore (take p); elements (value :: acc))
              else if at p Rbracket then elements (value :: acc)
              else parse_fail p "expected `;` or `]` in array literal"
      in elements []
  | Some { kind = Lparen; first; _ } ->
      (match parse_expr p with
       | Error _ as e -> e
       | Ok expression ->
           (match expect p Rparen "expected `)` after parenthesized expression" with
            | Error _ as e -> e
            | Ok close ->
                Ok { expression with span = tok_span p first close.last }))
  | Some _ -> parse_fail p "expected an expression"

let parse_binding_line ~line_no line =
  match lex ~line_no line with
  | Error _ as e -> e
  | Ok tokens ->
      let p = { line_no; tokens = Array.of_list tokens; index = 0 } in
      match current p with
      | Some { kind = Ident name; first; last } ->
          ignore (take p);
          (match expect p Colon "expected `:` after binding name" with
           | Error _ as e -> e
           | Ok _ ->
               (match parse_expr p with
                | Error _ as e -> e
                | Ok _value when current p <> None ->
                    parse_fail p "unexpected text after expression"
                | Ok value ->
                    Ok (Binding { name = located p name first last; value }))
          )
      | _ -> parse_fail p "expected a binding name"

let parse_require_line ~line_no line =
  match lex ~line_no line with
  | Error _ as e -> e
  | Ok tokens ->
      let p = { line_no; tokens = Array.of_list tokens; index = 0 } in
      match current p with
      | Some { kind = Ident "require"; _ } ->
          ignore (take p);
          (match expect p Lbracket "expected `[` after `require`" with
           | Error _ as e -> e
           | Ok _ ->
               (match take p with
                | Some { kind = String message; first = mf; last = ml }
                  when message <> "" ->
                    (match expect p Rbracket "expected `]` after require message" with
                     | Error _ as e -> e
                     | Ok _ ->
                         (match parse_expr p with
                          | Error _ as e -> e
                          | Ok _predicate when current p <> None ->
                              parse_fail p "unexpected text after require predicate"
                          | Ok predicate ->
                              Ok (Require { message = located p message mf (ml - 1);
                                            predicate })))
                | Some { kind = String _; _ } ->
                    parse_fail p "require message must be a nonempty string"
                | _ -> parse_fail p "require message must be a nonempty string"))
      | _ -> parse_fail p "expected `require`"

(* The enrolled always-accept policy. Lexed with the same token stream as
   [require] -- underscores keep the keyword one identifier token -- but the
   statement ends at the closing bracket: there is no predicate to parse, and
   trailing text after it is refused rather than ignored. *)
let parse_require_always_accept_line ~line_no line =
  match lex ~line_no line with
  | Error _ as e -> e
  | Ok tokens ->
      let p = { line_no; tokens = Array.of_list tokens; index = 0 } in
      match current p with
      | Some { kind = Ident "require_always_accept"; _ } ->
          ignore (take p);
          (match expect p Lbracket
                   "expected `[` after `require_always_accept`" with
           | Error _ as e -> e
           | Ok _ ->
               (match take p with
                | Some { kind = String message; first = mf; last = ml }
                  when message <> "" ->
                    (match expect p Rbracket
                             "expected `]` after require message" with
                     | Error _ as e -> e
                     | Ok _ when current p <> None ->
                         parse_fail p "unexpected text after the policy statement"
                     | Ok _ ->
                         Ok
                           (Require_always_accept
                              (located p message mf (ml - 1))))
                | Some { kind = String _; _ } ->
                    parse_fail p "require message must be a nonempty string"
                | _ -> parse_fail p "require message must be a nonempty string"))
      | _ -> parse_fail p "expected `require_always_accept`"

(* GEN-10: one header line. Values are the six Plutus V3 purposes.
   Unknown names (including [fc00] / [fc05]) fail-close on the value token. *)
let purpose_expected =
  "purpose must be spending, minting, certifying, rewarding, voting, or proposing"

(* KRD-29 parameter block: one line, ``params:`fee`minimum``. The backtick
   symbol vector is the additive spelling — ``params:[a; b]`` has always been
   an ordinary binding (name [params], array-literal value), so the block
   dispatches only when the character after ``params:`` is a backtick and
   every existing binding keeps its exact parse. Shape law here; name law
   (duplicates, the reserved [ctx], binding collisions) is typing's. *)
let parse_params_line ~line_no line =
  match lex ~line_no line with
  | Error _ as e -> e
  | Ok tokens ->
      let p = { line_no; tokens = Array.of_list tokens; index = 0 } in
      let () =
        match current p with
        | Some { kind = Ident "params"; _ } -> ignore (take p)
        | _ -> ()
      in
      (match expect p Colon "expected `:` after `params`" with
       | Error _ as e -> e
       | Ok _ -> (
           match expect p Backtick
                   "expected a backtick symbol vector: params:`fee`minimum" with
           | Error _ as e -> e
           | Ok _ -> (
               let rec names acc =
                 match current p with
                 | Some { kind = Ident name; first; last; _ } ->
                     ignore (take p);
                     let located_name = located p name first last in
                     if at p Backtick then begin
                       ignore (take p);
                       names (located_name :: acc)
                     end
                     else Ok (List.rev (located_name :: acc))
                 | Some _ ->
                     parse_fail p
                       "a parameter block is a backtick symbol vector of names: \
                        params:`fee`minimum"
                 | None ->
                     parse_fail p
                       "expected a parameter name after `` ` ``"
               in
               match names [] with
               | Error _ as e -> e
               | Ok [] ->
                   parse_fail p
                     "the parameter block must declare at least one parameter name"
               | Ok names ->
                   if current p <> None then
                     parse_fail p "unexpected text after the parameter block"
                   else Ok (Params names))))

let parse_purpose_line ~line_no line =
  match lex ~line_no line with
  | Error _ as e -> e
  | Ok tokens ->
      let p = { line_no; tokens = Array.of_list tokens; index = 0 } in
      match current p with
      | Some { kind = Ident "purpose"; _ } ->
          ignore (take p);
          (match expect p Colon "expected `:` after `purpose`" with
           | Error _ as e -> e
           | Ok _ -> (
               match take p with
               | Some { kind = Ident name; first; last } ->
                   if current p <> None then
                     parse_fail p "unexpected text after purpose"
                   else (
                     match Cabol_kernel.Script_context.purpose_of_string name with
                     | Some purpose ->
                         Ok (Purpose (located p purpose first last))
                     | None ->
                         Error
                           {
                             span = tok_span p first last;
                             message =
                               Printf.sprintf "unknown purpose `%s`; %s" name
                                 purpose_expected;
                           })
               | Some t ->
                   Error { span = tok_span p t.first t.last; message = purpose_expected }
               | None -> parse_fail p purpose_expected))
      | _ -> parse_fail p "expected `purpose`"

let starts_with_keyword ~line ~first keyword =
  let n = String.length keyword in
  String.length line - first >= n
  && String.sub line first n = keyword
  && (first + n = String.length line || not (is_ident_char line.[first + n]))

(* KRD-29: the line is the parameter BLOCK only when the token after
   ``params:`` is a backtick — ``params:`fee`minimum``. Any other text after
   ``params:`` (``params: [1; 2]``, ``params: xs``) keeps the binding parser's
   exact historical behavior, including its errors. *)
let starts_with_params_block ~line ~first =
  starts_with_keyword ~line ~first "params"
  && (let n = String.length line in
      (* Skip the "params" keyword itself, whitespace, the colon, whitespace;
         a backtick there makes it the block. *)
      let rec skip i =
        if i >= n then None
        else
          match line.[i] with
          | ' ' | '\t' | '\r' -> skip (i + 1)
          | c -> Some (i, c)
      in
      match skip (first + String.length "params") with
      | Some (colon_i, ':') -> (
          match skip (colon_i + 1) with
          | Some (_, '`') -> true
          | _ -> false)
      | _ -> false)

let parse source =
  Compile_stage_probe.emit Canonical_parse;
  let lines = String.split_on_char '\n' source in
  let rec loop line_no acc names = function
    | [] -> Ok (List.rev acc)
    | line :: rest ->
        let first =
          let rec skip i =
            if i < String.length line &&
               (line.[i] = ' ' || line.[i] = '\t' || line.[i] = '\r')
            then skip (i + 1) else i
          in skip 0
        in
        (* Blank lines and whole-line comments carry no statement. The lexer
           also stops at a comment marker so a trailing comment after code
           works; this skip is what makes a comment-ONLY line legal, since
           otherwise it reaches the binding parser as an empty statement. *)
        let is_comment_line =
          first < String.length line
          && (line.[first] = '%'
             || (first + 1 < String.length line
                && line.[first] = '/' && line.[first + 1] = '/'))
        in
        if first = String.length line || is_comment_line then
          loop (line_no + 1) acc names rest
        else
          let parsed =
            if starts_with_keyword ~line ~first "purpose" then
              parse_purpose_line ~line_no line
            else if starts_with_keyword ~line ~first "require_always_accept" then
              parse_require_always_accept_line ~line_no line
            else if starts_with_keyword ~line ~first "require" then
              parse_require_line ~line_no line
            else if starts_with_params_block ~line ~first then
              parse_params_line ~line_no line
            else parse_binding_line ~line_no line
          in
          (match parsed with
           | Error _ as e -> e
           | Ok statement ->
               (match statement with
                | Binding binding when List.mem binding.name.node names ->
                    Error { span = binding.name.span;
                            message = Printf.sprintf
                              "duplicate binding name `%s`" binding.name.node }
                | Purpose _ when
                    List.exists
                      (fun (s : statement located) ->
                        match s.node with Purpose _ -> true | _ -> false)
                      acc ->
                    Error
                      {
                        span =
                          span ~line:line_no ~start_column:(first + 1)
                            ~end_column:(first + 8);
                        message = "duplicate `purpose:` header";
                      }
                | Purpose _ when acc <> [] ->
                    Error
                      {
                        span =
                          span ~line:line_no ~start_column:(first + 1)
                            ~end_column:(first + 8);
                        message =
                          "the `purpose:` header must be the first statement";
                      }
                | _ ->
               let s = { node = statement; span =
                 match statement with
                 | Purpose p ->
                     { start_pos = position ~line:line_no ~column:(first + 1);
                       end_pos = p.span.end_pos }
                 | Params names ->
                     { start_pos = position ~line:line_no ~column:(first + 1);
                       end_pos =
                         (match List.rev names with
                          | last :: _ -> last.span.end_pos
                          | [] ->
                              position ~line:line_no ~column:(first + 1)) }
                 | Binding b -> { start_pos = b.name.span.start_pos;
                                  end_pos = b.value.span.end_pos }
                 | Require r -> { start_pos =
                                    position ~line:line_no ~column:(first + 1);
                                  end_pos = r.predicate.span.end_pos }
                 | Require_always_accept m ->
                     { start_pos = position ~line:line_no ~column:(first + 1);
                       end_pos = m.span.end_pos } } in
               loop (line_no + 1) (s :: acc)
                 (match statement with
                  | Binding b -> b.name.node :: names
                  | Purpose _ | Params _ | Require _ | Require_always_accept _ ->
                      names) rest))
  in loop 1 [] [] lines

let escape_string value =
  let b = Buffer.create (String.length value + 2) in
  String.iter (fun c -> if c = '"' || c = '\\' then Buffer.add_char b '\\';
                         Buffer.add_char b c) value;
  Buffer.contents b

let is_reserved = function "in" | "where" -> true | _ -> false

let is_identifier value =
  String.length value > 0
  && is_ident_start value.[0]
  && (let rec loop index =
        index = String.length value
        || (is_ident_char value.[index] && loop (index + 1))
      in loop 1)
  && not (is_reserved value)

let invalid_shape message =
  invalid_arg ("Karda.Syntax.serialize: " ^ message)

let validate_identifier kind value =
  if not (is_identifier value) then
    invalid_shape (kind ^ " must be a lexer-valid identifier")

let validate_binding_name value =
  validate_identifier "binding names" value;
  if value = "require" then
    invalid_shape "binding names must not be the reserved `require` keyword"
  else if value = "require_always_accept" then
    invalid_shape
      "binding names must not be the reserved `require_always_accept` keyword"
  else if value = "purpose" then
    invalid_shape "binding names must not be the reserved `purpose` keyword"

let validate_string kind value =
  if String.contains value '\n' then
    invalid_shape (kind ^ " must not contain source newlines")

let validate_projection path =
  if List.length path < 2 then
    invalid_shape "projection paths must contain at least two identifiers";
  List.iter (validate_identifier "projection path components") path

let validate_view_symbol what value =
  if value = "" then invalid_shape (what ^ " must be a nonempty lowercase symbol")
  else if not
            (let c = value.[0] in c >= 'a' && c <= 'z')
            || not
                 (String.for_all
                    (function
                      | 'a' .. 'z' | '0' .. '9' | '_' -> true
                      | _ -> false)
                    value)
  then invalid_shape (what ^ " must be a lowercase backtick symbol")

let validate_view (view : value_view) =
  validate_view_symbol "view domains" view.view_domain.node;
  validate_view_symbol "view keys" view.view_key.node;
  List.iter
    (fun (arg : view_arg located) ->
      match arg.node with
      | View_script_symbol -> ()
      | View_hex_arg (value, _) -> validate_string "view arguments" value
      | View_int_arg _ -> ()
      | View_type_arg (value, _) ->
          validate_view_symbol "datum view field types" value)
    view.view_args

let rec validate_expr expression =
  match expression.node with
  | String_literal value -> validate_string "string literals" value
  | Integer_literal _ -> ()
  | Array_literal [] -> invalid_shape "array literals must be nonempty"
  | Array_literal (first :: rest) ->
      if not (array_elements_have_valid_surface_shape (first :: rest)) then
        invalid_shape
          "array literal elements must be homogeneous strings, integers, or names bound to those scalar types";
      List.iter validate_expr (first :: rest)
  | Name "credential" ->
      invalid_shape "bare `credential` is not representable in ordinary expression context"
  | Name name -> validate_identifier "names" name
  | Projection ("credential" :: _ as path) ->
      validate_projection path;
      invalid_shape
        "bare leading `credential` is not representable in ordinary expression context"
  | Projection path -> validate_projection path
  | Value_view view -> validate_view view
  | Int_each value | Credential_each value | Lovelace_of value | Sha256_of value
    -> validate_primary_operand value
  | Scan value | Reduction (_, value) -> validate_expr value
  | Generic_each (name, []) ->
      validate_identifier "generic each function names" name.node;
      invalid_shape "generic each argument list must be nonempty"
  | Generic_each (name, [ ({ node = Array_literal _; _ } as value) ]) ->
      validate_identifier "generic each function names" name.node;
      if name.node = "int" || name.node = "credential" || name.node = "lovelace" then
        invalid_shape "generic each function names cannot be specialized each names";
      validate_expr value
  | Generic_each (name, [ value ]) ->
      validate_identifier "generic each function names" name.node;
      if name.node = "int" || name.node = "credential" || name.node = "lovelace" then
        invalid_shape "generic each function names cannot be specialized each names";
      validate_primary_operand value
  | Generic_each (name, values) ->
      validate_identifier "generic each function names" name.node;
      if name.node = "int" || name.node = "credential" || name.node = "lovelace" then
        invalid_shape "generic each function names cannot be specialized each names";
      List.iter validate_expr values
  | Equality_each (left, right) | Mask_where (left, right)
  | Membership (left, right) | Greater_equal (left, right)
  | Greater_than (left, right)
  | Mul (left, right) | Div (left, right) | Mod (left, right)
  | Boolean_and (left, right) | Boolean_or (left, right) ->
      validate_expr left;
      validate_expr right
  | Alignment { left; right; on; missing } ->
      validate_expr left;
      validate_expr right;
      validate_expr on;
      validate_expr missing
  | Lookup (source, key, default) ->
      validate_expr source;
      validate_expr key;
      (match default with
       | None -> ()
       | Some ({ node = Integer_literal _; _ } as value) -> validate_expr value
       | Some _ -> invalid_shape "lookup default must be an integer literal")

and validate_primary_operand expression =
  match expression.node with
  | Name "credential" -> ()
  | Projection ("credential" :: _ as path) -> validate_projection path
  | _ -> validate_expr expression

let expression_precedence = function
  | Boolean_or _ -> 1
  | Boolean_and _ -> 2
  | Mask_where _ -> 3
  | Greater_equal _ | Greater_than _ -> 4
  | Equality_each _ -> 5
  | Mul _ | Div _ | Mod _ -> 6
  | Reduction _ | Scan _ -> 7
  | Membership _ -> 8
  | Int_each _ | Credential_each _ | Lovelace_of _ | Sha256_of _
  | Generic_each _ -> 9
  | String_literal _ | Integer_literal _ | Array_literal _ | Name _
  | Projection _ | Alignment _ | Lookup _ | Value_view _ -> 10

let rec serialize_expr ?(minimum_precedence = 0)
    ?(equal_precedence_requires_parentheses = false) expression =
  let own_precedence = expression_precedence expression.node in
  let needs_parentheses =
    own_precedence < minimum_precedence
    || (equal_precedence_requires_parentheses
        && own_precedence = minimum_precedence)
  in
  let child ?(minimum_precedence = 0)
      ?(equal_precedence_requires_parentheses = false) value =
    serialize_expr ~minimum_precedence ~equal_precedence_requires_parentheses value
  in
  let rendered =
    match expression.node with
    | String_literal value -> Printf.sprintf "\"%s\"" (escape_string value)
    | Integer_literal value -> Z.to_string value
    | Array_literal values ->
        "[" ^ String.concat "; " (List.map (fun value -> child value) values) ^ "]"
    | Name name -> name
    | Projection path -> String.concat "`" path
    | Int_each value -> "int' " ^ child ~minimum_precedence:10 value
    | Credential_each value -> "credential' " ^ child ~minimum_precedence:10 value
    | Lovelace_of value -> "lovelace' " ^ child ~minimum_precedence:10 value
    | Sha256_of value -> "sha256' " ^ child ~minimum_precedence:10 value
    | Generic_each (name, [ ({ node = Array_literal _; _ } as value) ]) ->
        name.node ^ "'(" ^ child value ^ ")"
    | Generic_each (name, [ value ]) ->
        name.node ^ "' " ^ child ~minimum_precedence:10 value
    | Generic_each (name, values) ->
        name.node ^ "'[" ^ String.concat "; "
          (List.map (fun value -> child value) values) ^ "]"
    | Reduction (Sum, value) -> "+/ " ^ child ~minimum_precedence:8 value
    | Reduction (All, value) -> "&/ " ^ child ~minimum_precedence:8 value
    | Reduction (Any, value) -> "|/ " ^ child ~minimum_precedence:8 value
    | Scan value -> "+\\ " ^ child ~minimum_precedence:8 value
    | Alignment { left; right; on; missing } ->
        "align[" ^ child left ^ "; " ^ child right
        ^ "; on:" ^ child on ^ "; missing:" ^ child missing ^ "]"
    | Equality_each (left, right) ->
        child ~minimum_precedence:5 ~equal_precedence_requires_parentheses:true left
        ^ " = "
        ^ child ~minimum_precedence:5 ~equal_precedence_requires_parentheses:true right
    | Mask_where (source, mask) ->
        child ~minimum_precedence:3 ~equal_precedence_requires_parentheses:true source
        ^ " where "
        ^ child ~minimum_precedence:3 ~equal_precedence_requires_parentheses:true mask
    | Membership (left, right) ->
        child ~minimum_precedence:9
          ~equal_precedence_requires_parentheses:true left
        ^ " in "
        ^ child ~minimum_precedence:9
            ~equal_precedence_requires_parentheses:true right
    | Greater_equal (left, right) ->
        child ~minimum_precedence:4 ~equal_precedence_requires_parentheses:true left
        ^ " >= "
        ^ child ~minimum_precedence:4 ~equal_precedence_requires_parentheses:true right
    | Greater_than (left, right) ->
        child ~minimum_precedence:4 ~equal_precedence_requires_parentheses:true left
        ^ " > "
        ^ child ~minimum_precedence:4 ~equal_precedence_requires_parentheses:true right
    | Mul (left, right) ->
        child ~minimum_precedence:6 ~equal_precedence_requires_parentheses:true left
        ^ " * "
        ^ child ~minimum_precedence:6 ~equal_precedence_requires_parentheses:true right
    | Div (left, right) ->
        child ~minimum_precedence:6 ~equal_precedence_requires_parentheses:true left
        ^ " / "
        ^ child ~minimum_precedence:6 ~equal_precedence_requires_parentheses:true right
    | Mod (left, right) ->
        child ~minimum_precedence:6 ~equal_precedence_requires_parentheses:true left
        ^ " mod "
        ^ child ~minimum_precedence:6 ~equal_precedence_requires_parentheses:true right
    | Boolean_and (left, right) ->
        child ~minimum_precedence:2 left
        ^ " & "
        ^ child ~minimum_precedence:2
            ~equal_precedence_requires_parentheses:true right
    | Boolean_or (left, right) ->
        child ~minimum_precedence:1 left
        ^ " | "
        ^ child ~minimum_precedence:1
            ~equal_precedence_requires_parentheses:true right
    | Lookup (source, key, default) ->
        let suffix = match default with
          | None -> "]"
          | Some value -> "; default:" ^ child value ^ "]"
        in "lookup[" ^ child source ^ "; " ^ child key ^ suffix
    | Value_view view ->
        let arg (a : view_arg located) =
          match a.node with
          | View_script_symbol -> "`script"
          | View_hex_arg (value, _) ->
              Printf.sprintf "\"%s\"" (escape_string value)
          | View_int_arg (value, _) -> Z.to_string value
          | View_type_arg (value, _) -> "`" ^ value
        in
        let args =
          match view.view_args with
          | [] -> ""
          | args ->
              "(" ^ String.concat ";" (List.map arg args) ^ ")"
        in
        Printf.sprintf "tx[`%s;`%s%s]" view.view_domain.node view.view_key.node
          args
  in
  if needs_parentheses then "(" ^ rendered ^ ")" else rendered

let serialize program =
  let rec validate_program names = function
    | [] -> ()
    | statement :: rest ->
        (match statement.node with
         | Purpose _ -> validate_program names rest
         | Params parameter_names ->
             if parameter_names = [] then
               invalid_shape "the parameter block must declare at least one name";
             List.iter
               (fun ({ node = name; span = _ } : string located) ->
                 validate_identifier "parameter names" name;
                 if name = "ctx" then
                   invalid_shape
                     "`ctx` is the entry context binder: parameter names must \
                      not be `ctx`")
               parameter_names;
             let rec seen = function
               | [] -> ()
               | { node = name; span = _ } :: tail ->
                   if List.exists (fun ({ node = n; _ } : string located) -> n = name) tail then
                     invalid_shape
                       (Printf.sprintf "duplicate parameter name `%s`" name);
                   seen tail
             in
             seen parameter_names;
             validate_program names rest
         | Binding { name; value } ->
             validate_binding_name name.node;
             if List.mem name.node names then
               invalid_shape (Printf.sprintf "duplicate binding name `%s`" name.node);
             validate_expr value;
             validate_program (name.node :: names) rest
         | Require { message; predicate } ->
             validate_string "require messages" message.node;
             if message.node = "" then
               invalid_shape "require messages must be nonempty strings";
             validate_expr predicate;
             validate_program names rest
         | Require_always_accept message ->
             validate_string "require messages" message.node;
             if message.node = "" then
               invalid_shape "require messages must be nonempty strings";
             validate_program names rest)
  in
  validate_program [] program;
  List.map (fun statement ->
    match statement.node with
    | Purpose p -> "purpose: " ^ source_purpose_name p.node
    | Params names ->
        "params:`" ^ String.concat "`" (List.map (fun n -> n.node) names)
    | Binding b -> b.name.node ^ ": " ^ serialize_expr b.value
    | Require r -> "require[" ^ Printf.sprintf "\"%s\"" (escape_string r.message.node)
                   ^ "] " ^ serialize_expr r.predicate
    | Require_always_accept m ->
        "require_always_accept["
        ^ Printf.sprintf "\"%s\"" (escape_string m.node) ^ "]") program
  |> String.concat "\n"

let pretty = serialize

let format_source source =
  match parse source with
  | Ok program -> Ok (serialize program)
  | Error error -> Error error

let string_of_position p = Printf.sprintf "line %d, column %d" p.line p.column
let string_of_span s = Printf.sprintf "%s-%s" (string_of_position s.start_pos)
    (string_of_position s.end_pos)
(* G2 (class 5, DEBT-DEFECTS-4): syntax errors name the file they came from.
   The default keeps the historical rendering byte-identical; callers with a
   real source path pass [~path]. *)
let string_of_parse_error ?(path = "") e =
  let legacy =
    Printf.sprintf "karda syntax %s: %s" (string_of_span e.span) e.message
  in
  if String.equal path "" then legacy else Printf.sprintf "%s:%s" path legacy

(** [declared_params] with the duplicate-block law enforced: a second
    [params:] block is a hard [Invalid_argument] naming the law, so a route
    that skips the checker can never silently compile only the first block. *)
let declared_params_exn (program : program) : string located list =
  let blocks =
    List.filter_map
      (fun (statement : statement located) ->
        match statement.node with
        | Params names -> Some names
        | _ -> None)
      program
  in
  match blocks with
  | [] -> []
  | [ names ] -> names
  | _ :: second :: _ ->
      invalid_arg
        (Printf.sprintf
           "karda syntax %s: duplicate `params:` block; a program declares at \
            most one parameter block (KARD-E2007)"
           (string_of_span (List.hd second).span))
