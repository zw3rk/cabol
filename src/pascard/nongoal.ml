(** PasCard general-purpose non-goals (OX-E11).

    Documented exclusions — pointers, [file of], object/class types,
    exception/[raise], and {e direct} unrestricted recursion (a
    function/procedure that names itself {e inside its declared body}) —
    are refused with stable located [PASC-E24xx] codes rather than generic
    [PASC-P5-E010] fallthrough.

    This module owns its tokenizer (retaining [NEWLINE]) and returns a
    neutral [hit]. Callers ([Surface_bridge], [Smoke], [Parse]) convert hits
    into route diagnostics. When several exclusions appear, [detect] reports
    the earliest source span. Non-recursive [function]/[procedure] forms,
    including a later main-program call of the same name, are not hits. *)

module S = Surface_ast

type hit = {
  code : string;
  message : string;
  span : S.span;
}

type located = {
  token : Parser.token;
  span : S.span;
}

let pointer = "PASC-E2401"
let file_of = "PASC-E2402"
let object_class = "PASC-E2403"
let exception_raise = "PASC-E2404"
let unrestricted_recursion = "PASC-E2405"

let position (p : Lexing.position) : S.position =
  {
    S.offset = p.pos_cnum;
    line = p.pos_lnum;
    column = p.pos_cnum - p.pos_bol + 1;
  }

(** Shared lexer ([Lexer.token]). [NEWLINE] is retained so line-oriented
    [function name … = expr] bodies end at the line change rather than
    swallowing the rest of the program.

    Pointer [^] raises [Lexer.Error]; we record a located pointer hit and
    continue so earlier exclusions (e.g. [type T = object]) still compete in
    earliest-span selection. *)
type tokenize_ok = {
  tokens : located list;
  pointer_hits : hit list;
}

let pointer_hit ~filename (lex_position : Lexing.position) : hit =
  let p = position lex_position in
  {
    code = pointer;
    message =
      "pointer types (^) are not PasCard; on-chain validators have no manual \
       memory";
    span = { S.filename = filename; start_pos = p; end_pos = p };
  }

let tokenize ~filename source : (tokenize_ok, hit) result =
  let lexbuf = Lexing.from_string source in
  lexbuf.lex_curr_p <- { lexbuf.lex_curr_p with pos_fname = filename };
  let rec loop tokens pointer_hits =
    try
      let token = Lexer.token lexbuf in
      let span =
        {
          S.filename = filename;
          start_pos = position (Lexing.lexeme_start_p lexbuf);
          end_pos = position (Lexing.lexeme_end_p lexbuf);
        }
      in
      match token with
      | Parser.EOF ->
          Ok
            {
              tokens = List.rev ({ token; span } :: tokens);
              pointer_hits = List.rev pointer_hits;
            }
      | _ -> loop ({ token; span } :: tokens) pointer_hits
    with Lexer.Error (message, lex_position) ->
      if String.contains message '^' then
        (* [^] already consumed by the unexpected-character rule; resume. *)
        loop tokens (pointer_hit ~filename lex_position :: pointer_hits)
      else
        Error
          {
            code = "PASC-P5-E010";
            message;
            span =
              (let p = position lex_position in
               { S.filename = filename; start_pos = p; end_pos = p });
          }
  in
  loop [] []

let word_ci = function
  | Parser.IDENT spelling -> Some (String.lowercase_ascii spelling)
  | Parser.FUNCTION -> Some "function"
  | Parser.END_FUNCTION -> Some "end-function"
  | Parser.CALL -> Some "call"
  | _ -> None

let ident_spelling = function
  | Parser.IDENT spelling -> Some (String.lowercase_ascii spelling)
  | _ -> None

let is_routine_start (t : located) =
  match t.token, word_ci t.token with
  | Parser.FUNCTION, _ -> true
  | _, Some "procedure" -> true
  | _ -> false

let detect_file_of tokens =
  let rec loop = function
    | t :: rest -> (
        match word_ci t.token with
        | Some "file" -> (
            match rest with
            | { token = Parser.OF; _ } :: _ ->
                Some
                  {
                    code = file_of;
                    message =
                      "file of is not PasCard; on-chain validators have no file \
                       types";
                    span = t.span;
                  }
            | _ -> loop rest)
        | _ -> loop rest)
    | [] -> None
  in
  loop tokens

let is_statement_leader = function
  | None -> true
  | Some { token; _ } -> (
      match token with
      | Parser.BEGIN_KW | Parser.SEMI | Parser.NEWLINE | Parser.ELSE
      | Parser.THEN | Parser.DO | Parser.OTHERWISE | Parser.WHEN ->
          true
      | _ -> false)

(** [object]/[class] only as the type RHS of [type Name = object|class …],
    never as an ordinary binder ([type object = …], [SignedBy(object)]) or
    callee spelling. Colon/of type references to a user name [object] are
    not hits. *)
let detect_object_class tokens =
  let rec loop = function
    | { token = Parser.TYPE; _ }
      :: { token = Parser.IDENT _; _ }
      :: ({ token = Parser.EQ; _ } | { token = Parser.ASSIGN; _ })
      :: (t :: _ as rest) -> (
        match word_ci t.token with
        | Some ("object" | "class") ->
            Some
              {
                code = object_class;
                message =
                  "object/class types are not PasCard; use records, variants, \
                   or action enumerations";
                span = t.span;
              }
        | _ -> loop rest)
    | _ :: rest -> loop rest
    | [] -> None
  in
  loop tokens

(** [raise]/[exception] only as statement/declaration heads, never as ordinary
    binder or callee spellings. *)
let detect_exception_raise tokens =
  let rec loop prev = function
    | t :: rest -> (
        match word_ci t.token with
        | Some "raise" when is_statement_leader prev ->
            Some
              {
                code = exception_raise;
                message =
                  "raise/exception is not PasCard; validators fail closed with \
                   reject/require, not non-local exceptions";
                span = t.span;
              }
        | Some "exception" when is_statement_leader prev -> (
            (* [exception Name …] declaration head; bare [exception;] also. *)
            match rest with
            | { token = Parser.IDENT _; _ } :: _
            | { token = Parser.SEMI; _ } :: _
            | { token = Parser.NEWLINE; _ } :: _
            | [] ->
                Some
                  {
                    code = exception_raise;
                    message =
                      "raise/exception is not PasCard; validators fail closed \
                       with reject/require, not non-local exceptions";
                    span = t.span;
                  }
            | _ -> loop (Some t) rest)
        | _ -> loop (Some t) rest)
    | [] -> None
  in
  loop None tokens

(** Expression body after [=]/[:=]: ends at [;], newline, [end-function], or
    the next peer routine — never the remainder of the program. *)
let take_expr_body tokens =
  let rec loop depth acc = function
    | [] -> (List.rev acc, [])
    | ({ token = Parser.NEWLINE; _ } :: rest) when depth = 0 ->
        (List.rev acc, rest)
    | ({ token = Parser.SEMI; _ } as t) :: rest when depth = 0 ->
        (List.rev (t :: acc), rest)
    | ({ token = Parser.END_FUNCTION; _ } as t) :: rest when depth = 0 ->
        (List.rev acc, t :: rest)
    | t :: rest when depth = 0 && is_routine_start t -> (List.rev acc, t :: rest)
    | ({ token = Parser.LPAREN; _ } as t) :: rest ->
        loop (depth + 1) (t :: acc) rest
    | ({ token = Parser.RPAREN; _ } as t) :: rest ->
        loop (max 0 (depth - 1)) (t :: acc) rest
    | t :: rest -> loop depth (t :: acc) rest
  in
  loop 0 [] tokens

(** [begin] … [end] body (nesting-aware). *)
let take_begin_end_body tokens =
  let rec loop nest acc = function
    | [] -> (List.rev acc, [])
    | ({ token = Parser.BEGIN_KW; _ } as t) :: rest ->
        loop (nest + 1) (t :: acc) rest
    | ({ token = Parser.END_KW; _ } as t) :: rest ->
        if nest <= 1 then (List.rev (t :: acc), rest)
        else loop (nest - 1) (t :: acc) rest
    | ({ token = Parser.END_FUNCTION; _ } as t) :: rest when nest = 1 ->
        (List.rev acc, t :: rest)
    | t :: rest -> loop nest (t :: acc) rest
  in
  loop 1 [] tokens

(** Line-oriented block: statements until [end-function]. *)
let take_end_function_body tokens =
  let rec loop acc = function
    | [] -> (List.rev acc, [])
    | ({ token = Parser.END_FUNCTION; _ } as t) :: rest ->
        (List.rev (t :: acc), rest)
    | t :: rest when is_routine_start t -> (List.rev acc, t :: rest)
    | t :: rest -> loop (t :: acc) rest
  in
  loop [] tokens

type body_kind =
  | Expr_start of located list
  | Begin_start of located list
  | End_function_start of located list
  | No_body of located list
      (** No body tokens; [located list] is the continuation after the routine. *)

(** Skip the parameter / return-type signature after the routine name, then
    classify where the body starts (and what continues after an empty body). *)
let classify_after_name tokens : body_kind =
  let rec skip_type = function
    | { token = Parser.IDENT _; _ } :: rest
    | { token = Parser.INTEGER_KW; _ } :: rest
    | { token = Parser.BOOLEAN_KW; _ } :: rest ->
        after_sig 0 rest
    | rest -> after_sig 0 rest
  and after_semi = function
    | { token = Parser.NEWLINE; _ } :: rest -> after_semi rest
    | { token = Parser.BEGIN_KW; _ } :: rest -> Begin_start rest
    | ({ token = Parser.EQ; _ } | { token = Parser.ASSIGN; _ }) :: rest ->
        Expr_start rest
    | { token = Parser.END_FUNCTION; _ } :: rest -> No_body rest
    | rest -> End_function_start rest
  and after_sig depth = function
    | [] -> No_body []
    | { token = Parser.LPAREN; _ } :: rest -> after_sig (depth + 1) rest
    | { token = Parser.RPAREN; _ } :: rest -> after_sig (max 0 (depth - 1)) rest
    | ({ token = Parser.EQ; _ } | { token = Parser.ASSIGN; _ }) :: rest
      when depth = 0 ->
        Expr_start rest
    | { token = Parser.BEGIN_KW; _ } :: rest when depth = 0 -> Begin_start rest
    | { token = Parser.SEMI; _ } :: rest when depth = 0 -> after_semi rest
    | { token = Parser.NEWLINE; _ } :: rest when depth = 0 ->
        End_function_start rest
    | { token = Parser.END_FUNCTION; _ } :: rest when depth = 0 -> No_body rest
    | { token = Parser.COLON; _ } :: rest when depth = 0 -> skip_type rest
    | t :: rest when depth = 0 && is_routine_start t -> No_body (t :: rest)
    | _ :: rest -> after_sig depth rest
  in
  after_sig 0 tokens

let split_routine_body after_name =
  match classify_after_name after_name with
  | No_body rest -> ([], rest)
  | Expr_start start -> take_expr_body start
  | Begin_start start -> take_begin_end_body start
  | End_function_start start -> take_end_function_body start

(** A self-call is [call Name …] or [Name (…)] inside the routine body only. *)
let find_self_call ~name body =
  let rec loop = function
    | [] -> None
    | t :: rest -> (
        match word_ci t.token, rest with
        | Some "call", callee :: _ -> (
            match ident_spelling callee.token with
            | Some spelling when String.equal spelling name -> Some callee.span
            | _ -> loop rest)
        | Some spelling, { token = Parser.LPAREN; _ } :: _
          when String.equal spelling name ->
            Some t.span
        | _ -> loop rest)
  in
  loop body

let detect_unrestricted_recursion tokens =
  let rec loop = function
    | [] -> None
    | t :: rest ->
        if not (is_routine_start t) then loop rest
        else
          match rest with
          | name_tok :: after_name -> (
              match ident_spelling name_tok.token with
              | None -> loop rest
              | Some name ->
                  let body, after_body = split_routine_body after_name in
                  (match find_self_call ~name body with
                   | Some span ->
                       Some
                         {
                           code = unrestricted_recursion;
                           message =
                             "direct unrestricted recursion is not PasCard; \
                              function/procedure bodies must not call themselves";
                           span;
                         }
                   | None -> loop after_body))
          | [] -> None
  in
  loop tokens

let span_start_key (h : hit) =
  let p = h.span.S.start_pos in
  (p.offset, p.line, p.column)

(** Prefer the earliest source span when several non-goals appear. *)
let earliest_hit = function
  | [] -> None
  | first :: rest ->
      Some
        (List.fold_left
           (fun best next ->
             if span_start_key next < span_start_key best then next else best)
           first rest)

let detect_tokens tokens =
  List.filter_map
    (fun detect -> detect tokens)
    [ detect_file_of;
      detect_object_class;
      detect_exception_raise;
      detect_unrestricted_recursion;
    ]

(** Earliest non-goal hit in source order, if any. Pointer [^] hits from the
    lexer participate in the same earliest-span choice as token-based
    exclusions. *)
let detect ~filename source : hit option =
  match tokenize ~filename source with
  | Error _ -> None
  | Ok { tokens; pointer_hits } ->
      earliest_hit (pointer_hits @ detect_tokens tokens)
