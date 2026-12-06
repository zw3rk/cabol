(** AdaBasic retro-control non-goals (OX-F07).

    Documented exclusions — line-number control, [GOTO]/[GOSUB],
    [ON ERROR RESUME NEXT], dynamic/implicit [Variant], runtime [INPUT]/[PRINT],
    and unbounded [DO]/[WHILE]/[LOOP] — are refused at the statement boundary
    with stable located [ABAS-E23xx] codes. They must not fall through to a
    generic "malformed assignment" or unknown-type path. *)

open Syntax

let line_number_control = "ABAS-E2301"
let unstructured_jump = "ABAS-E2302"
let on_error_resume = "ABAS-E2303"
let variant_typing = "ABAS-E2304"
let runtime_io = "ABAS-E2305"
let unbounded_loop = "ABAS-E2306"

(** Wave 0: VB.NET LINQ and SQL query expressions are permanently banned in
    AdaBasic (see lode/language-family/ADABASIC-LINQ-W8.md). *)
let linq_sql_ban = "ABAS-E2308"

let is_keyword keyword (token : token) =
  match token with
  | { kind = Keyword actual; _ } -> actual = keyword
  | _ -> false

let word_spelling (token : token) : string option =
  match token.kind with
  | Identifier spelling -> Some (String.uppercase_ascii spelling)
  | Keyword keyword -> Some (keyword_name keyword)
  | _ -> None

let error_at (token : token) code message : error =
  { code; message; span = token.span }

let variant_type_error (token : token) : error =
  error_at token variant_typing
    "Variant is not AdaBasic; declare an explicit nominal type"

(** [DIM name] without [AS], or [DIM … AS Variant]. *)
let dim_variant_shape (tokens : token list) : error option =
  match tokens with
  | dim_token :: name_token :: rest when is_keyword Dim dim_token -> (
      match name_token.kind with
      | Identifier _ -> (
          match rest with
          | [] ->
              Some
                (error_at name_token variant_typing
                   "implicit Variant declarations are not AdaBasic; declare an \
                    explicit nominal type with DIM … AS <Type>")
          | as_token :: type_token :: _
            when is_keyword As as_token
                 &&
                 (match word_spelling type_token with
                  | Some "VARIANT" -> true
                  | _ -> false) ->
              Some (variant_type_error type_token)
          | _ -> None)
      | _ -> None)
  | _ -> None

let is_assignment_tail (tokens : token list) =
  match tokens with
  | _ :: { kind = Operator Equal; _ } :: _ -> true
  | _ -> false

let detect_statement (tokens : token list) : error option =
  match tokens with
  | [] -> None
  | ({ kind = Integer _; _ } as token) :: _ ->
      Some
        (error_at token line_number_control
           "line-number control is not AdaBasic; use structured IF/FOR/SELECT \
            without statement numbers")
  | _ -> (
      match dim_variant_shape tokens with
      | Some _ as hit -> hit
      | None ->
          if is_assignment_tail tokens then None
          else
            match List.map word_spelling tokens with
            | Some "ON" :: Some "ERROR" :: _ ->
                let token = List.hd tokens in
                Some
                  (error_at token on_error_resume
                     "ON ERROR RESUME NEXT is not AdaBasic; validators must fail \
                      closed without resume-next error handling")
            | Some ("GOTO" | "GOSUB") :: _ ->
                let token = List.hd tokens in
                Some
                  (error_at token unstructured_jump
                     "GOTO/GOSUB is not AdaBasic; use structured IF, SELECT, and \
                      FOR EACH")
            | Some ("PRINT" | "INPUT") :: _ ->
                let token = List.hd tokens in
                Some
                  (error_at token runtime_io
                     "runtime INPUT/PRINT are not AdaBasic; validators are \
                      display-free policy statements")
            | Some ("DO" | "WHILE" | "UNTIL" | "WEND" | "LOOP") :: _ ->
                let token = List.hd tokens in
                Some
                  (error_at token unbounded_loop
                     "unbounded DO/WHILE/LOOP is not AdaBasic; use FOR EACH … UP \
                      TO N or a numeric FOR with an explicit MAX bound")
            | Some ("FROM" | "WHERE" | "JOIN") :: None :: _ ->
                (* Call-shaped head ([FROM(…)]): a helper name, not a query —
                   keep the generic malformed-assignment path. *)
                None
            | Some (("FROM" | "WHERE" | "JOIN") as word) :: _ ->
                let token = List.hd tokens in
                Some
                  (error_at token linq_sql_ban
                     (Printf.sprintf
                        "%s is not AdaBasic; VB.NET LINQ and SQL query \
                         expressions (FROM … IN … WHERE … SELECT) are \
                         permanently banned — aggregate with a structured \
                         FOR EACH … NEXT loop and an accumulator (DIM Total \
                         AS Lovelace = 0 + Total = Total + Out.Lovelace)"
                        word))
            | _ -> None)

(** Detect a non-goal on one physical source line via the shared lexer. *)
let detect_line ~filename ~line_number text : error option =
  match lex ~filename text with
  | Error _ -> None
  | Ok lines -> (
      match lines with
      | [ logical ] -> (
          match detect_statement (logical_tokens logical) with
          | None -> None
          | Some error ->
              let span =
                {
                  start =
                    {
                      filename;
                      line = line_number;
                      column = error.span.start.column;
                    };
                  stop =
                    {
                      filename;
                      line = line_number;
                      column = error.span.stop.column;
                    };
                }
              in
              Some { error with span })
      | _ -> None)
