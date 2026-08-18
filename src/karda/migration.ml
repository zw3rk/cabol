(** Karda tabular-dialect retirement (R5).

    Karda is an APL/K/q-inspired on-chain array language. The old
    line-oriented tabular dialect ([TABLE] / [ROW] / [SCHEMA] /
    [THRESHOLD] / [CONSTRAINT] / table-form [ASSERT] / [SUM(col)]) is not
    Karda and is no longer accepted by any public source route. A tabular
    source is reported once, at its {e first} significant tabular token,
    under the stable code [KARD-E1008].

    Detection is token- and statement-aware rather than a substring scan:

    - [#] and [%] line comments are skipped, so prose may discuss [TABLE];
    - string literal contents are skipped, honoring backslash escapes;
    - an identifier that merely contains a retired word (e.g. [table_total])
      is an ordinary name;
    - a retired word is significant only where a statement can start, except
      [SUM ( col )] which is tabular anywhere.

    [ASSERT <value> IN SIGNERS] is Karda vector syntax and stays valid; every
    other statement-leading [ASSERT] form is tabular. Canonical array programs
    spell summation [+/], never [SUM(col)], so the parenthesized form is
    unambiguous. *)

type kind = Word of string | Lparen | Rparen | Colon | Punct

type token = { kind : kind; line : int; column : int }

type hit = { token : string; line : int; column : int }

let code = "KARD-E1008"

let is_ident_start c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'

let is_ident_rest c = is_ident_start c || (c >= '0' && c <= '9') || c = '-'

(** Lex [src] into statements of located tokens. Statements break on newlines
    and [;]. Comments and string literals contribute no tokens, so they can
    never trip the boundary. *)
let lex (src : string) : token list list =
  let n = String.length src in
  let statements = ref [] in
  let current = ref [] in
  let line = ref 1 and column = ref 1 in
  let i = ref 0 in
  let advance () =
    (if src.[!i] = '\n' then begin
       incr line;
       column := 1
     end
     else incr column);
    incr i
  in
  let finish () =
    if !current <> [] then statements := List.rev !current :: !statements;
    current := []
  in
  let push kind ~line ~column = current := { kind; line; column } :: !current in
  while !i < n do
    let c = src.[!i] in
    if c = '#' || c = '%' then while !i < n && src.[!i] <> '\n' do advance () done
    else if c = '/' && !i + 1 < n && src.[!i + 1] = '/' then
      while !i < n && src.[!i] <> '\n' do advance () done
    else if c = '\n' || c = ';' then begin
      finish ();
      advance ()
    end
    else if c = ' ' || c = '\t' || c = '\r' then advance ()
    else if c = '"' then begin
      advance ();
      let closed = ref false in
      while (not !closed) && !i < n do
        if src.[!i] = '\\' && !i + 1 < n then begin
          advance ();
          advance ()
        end
        else if src.[!i] = '"' then begin
          advance ();
          closed := true
        end
        else advance ()
      done;
      (* A string is one opaque token: its contents are never keywords. *)
      push Punct ~line:!line ~column:!column
    end
    else if is_ident_start c then begin
      let start_line = !line and start_column = !column in
      let start = !i in
      while !i < n && is_ident_rest src.[!i] do
        advance ()
      done;
      let word = String.sub src start (!i - start) in
      push (Word (String.uppercase_ascii word)) ~line:start_line
        ~column:start_column
    end
    else begin
      let start_line = !line and start_column = !column in
      let kind =
        if c = '(' then Lparen
        else if c = ')' then Rparen
        else if c = ':' then Colon
        else Punct
      in
      advance ();
      push kind ~line:start_line ~column:start_column
    end
  done;
  finish ();
  List.rev !statements

(** Retired statement-leading keywords. [THRESHOLD] and [CONSTRAINT] have no
    canonical or vector spelling, so leading them is always the table form. *)
let retired_leading = [ "TABLE"; "ROW"; "SCHEMA"; "THRESHOLD"; "CONSTRAINT" ]

(** The sole surviving [ASSERT]: the Karda signer-membership vector.
    Any other name, arity, or trailing token is the retired table form.

    Shape rather than token count. The credential sits between [ASSERT] and
    [IN SIGNERS] and may lex as several tokens: this lexer starts identifiers
    on letters only, so a hex public-key hash beginning with a digit -- about
    six in sixteen of them -- becomes a run of [Punct] plus a [Word], not the
    single token a fixed four-token pattern expects. Matching on the count
    rejected [ASSERT 0011ff IN SIGNERS] while accepting [ASSERT ab11ff IN
    SIGNERS], which contradicted the documented rule that the vector form
    stays valid for ANY credential (found by independent review 2026-08-18).

    A retired keyword anywhere in the credential still makes the statement
    table form, so [ASSERT x TABLE y IN SIGNERS] is not exempted here. *)
let is_vector_assert (tokens : token list) : bool =
  match List.map (fun t -> t.kind) tokens with
  | Word "ASSERT" :: rest -> (
      match List.rev rest with
      | Word "SIGNERS" :: Word "IN" :: credential ->
          credential <> []
          && not
               (List.exists
                  (function
                    | Word w -> List.mem w retired_leading || w = "SUM"
                    | _ -> false)
                  credential)
      | _ -> false)
  | _ -> false

(** [SUM ( col )] is tabular wherever it appears; canonical Karda sums with
    [+/]. Matched on token kinds so [SUM(val)] and [SUM ( val )] agree. *)
let rec sum_call_hit (tokens : token list) : hit option =
  match tokens with
  | ({ kind = Word "SUM"; line; column } as _sum)
    :: { kind = Lparen; _ }
    :: { kind = Word _; _ }
    :: { kind = Rparen; _ }
    :: _ ->
      Some { token = "SUM"; line; column }
  | _ :: rest -> sum_call_hit rest
  | [] -> None

let statement_hit (tokens : token list) : hit option =
  match tokens with
  (* A canonical Karda binding is `name: expr`, and every binding starts a
     statement, so a retired word followed by a colon is an ordinary name --
     `row: int' signed` is a binding, not a ROW table row. The retired table
     forms never carried a colon (`TABLE t`, `ROW a b`, `THRESHOLD 25`).
     Without this, naming a binding `row` or `constraint` was refused as
     tabular while `rows` compiled, which is a false positive on legal Karda
     (found by independent review 2026-08-18). *)
  | { kind = Word word; _ } :: { kind = Colon; _ } :: _
    when List.mem word retired_leading ->
      None
  | { kind = Word word; line; column } :: _
    when List.mem word retired_leading ->
      Some { token = word; line; column }
  | ({ kind = Word "ASSERT"; line; column } :: _) when not (is_vector_assert tokens)
    ->
      Some { token = "ASSERT"; line; column }
  | _ -> sum_call_hit tokens

(** First significant tabular token in [src], or [None] for a source that the
    array language still owns. *)
let detect (src : string) : hit option =
  List.fold_left
    (fun found statement ->
      match found with Some _ -> found | None -> statement_hit statement)
    None (lex src)

(** Shared diagnostic body. The library and the CLI must agree on this text. *)
let message (hit : hit) : string =
  Printf.sprintf
    "the tabular dialect is not Karda: %S belongs to the retired \
     TABLE/ROW/SCHEMA/THRESHOLD/CONSTRAINT surface, which the public Karda \
     route no longer accepts. Karda is an APL/K/q-inspired array language; \
     rewrite this program with array syntax. A SQL-like table language \
     (CardaSQL) is separate future work and is not part of Karda."
    hit.token

let span (hit : hit) : Syntax.span =
  let start_pos = { Syntax.line = hit.line; column = hit.column } in
  let end_pos =
    { Syntax.line = hit.line; column = hit.column + String.length hit.token }
  in
  { Syntax.start_pos; end_pos }

let error (hit : hit) : Typed.error =
  { Typed.code; span = span hit; message = message hit }

(** CLI rendering: the actual source path, line, and column, then the exact
    shared code and body. *)
let located ~(path : string) (hit : hit) : string =
  Printf.sprintf "%s:%d:%d: %s: %s" path hit.line hit.column code (message hit)
