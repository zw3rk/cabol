type position = { line : int; column : int }
type span = { start_pos : position; end_pos : position }
type 'a located = { node : 'a; span : span }

type reduction = Sum | All | Any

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
  | Alignment of alignment
  | Greater_equal of expr located * expr located
  | Greater_than of expr located * expr located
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
  | Scan_op | Ge | Gt | Amp | Bar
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
  match parse_sum p with
  | Error _ as e -> e
  | Ok left ->
      if at p Equal then
       (ignore (take p);
        match parse_sum p with
        | Error _ as e -> e
        | Ok right ->
            Ok (located p (Equality_each (left, right))
                  (left.span.start_pos.column - 1)
                  (right.span.end_pos.column - 1)))
      else Ok left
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
and parse_primary p =
  match take p with
  | None -> parse_fail p "expected an expression"
  | Some { kind = String value; first; last } ->
      Ok (located p (String_literal value) first last)
  | Some { kind = Integer value; first; last } ->
      Ok (located p (Integer_literal value) first last)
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
                  | Purpose _ | Require _ | Require_always_accept _ -> names) rest))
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
  | Reduction _ | Scan _ -> 6
  | Membership _ -> 7
  | Int_each _ | Credential_each _ | Lovelace_of _ | Sha256_of _
  | Generic_each _ -> 8
  | String_literal _ | Integer_literal _ | Array_literal _ | Name _
  | Projection _ | Alignment _ | Lookup _ -> 9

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
    | Int_each value -> "int' " ^ child ~minimum_precedence:9 value
    | Credential_each value -> "credential' " ^ child ~minimum_precedence:9 value
    | Lovelace_of value -> "lovelace' " ^ child ~minimum_precedence:9 value
    | Sha256_of value -> "sha256' " ^ child ~minimum_precedence:9 value
    | Generic_each (name, [ ({ node = Array_literal _; _ } as value) ]) ->
        name.node ^ "'(" ^ child value ^ ")"
    | Generic_each (name, [ value ]) ->
        name.node ^ "' " ^ child ~minimum_precedence:9 value
    | Generic_each (name, values) ->
        name.node ^ "'[" ^ String.concat "; "
          (List.map (fun value -> child value) values) ^ "]"
    | Reduction (Sum, value) -> "+/ " ^ child ~minimum_precedence:7 value
    | Reduction (All, value) -> "&/ " ^ child ~minimum_precedence:7 value
    | Reduction (Any, value) -> "|/ " ^ child ~minimum_precedence:7 value
    | Scan value -> "+\\ " ^ child ~minimum_precedence:7 value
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
        child ~minimum_precedence:8
          ~equal_precedence_requires_parentheses:true left
        ^ " in "
        ^ child ~minimum_precedence:8
            ~equal_precedence_requires_parentheses:true right
    | Greater_equal (left, right) ->
        child ~minimum_precedence:4 ~equal_precedence_requires_parentheses:true left
        ^ " >= "
        ^ child ~minimum_precedence:4 ~equal_precedence_requires_parentheses:true right
    | Greater_than (left, right) ->
        child ~minimum_precedence:4 ~equal_precedence_requires_parentheses:true left
        ^ " > "
        ^ child ~minimum_precedence:4 ~equal_precedence_requires_parentheses:true right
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
  in
  if needs_parentheses then "(" ^ rendered ^ ")" else rendered

let serialize program =
  let rec validate_program names = function
    | [] -> ()
    | statement :: rest ->
        (match statement.node with
         | Purpose _ -> validate_program names rest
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
let string_of_parse_error e = Printf.sprintf "karda syntax %s: %s"
    (string_of_span e.span) e.message
