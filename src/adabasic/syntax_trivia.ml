(** EP-ADABASIC M5: comment attachment (trivia).

    The lexer keeps each single-segment line's comment on
    [Syntax.logical_line]; [parse_lines] drops comment-only lines
    before parsing. This module re-attaches them afterwards, by
    physical line number, so the statement parsers stay untouched:

    - an item's {i leading} comments are the comment-only lines above
      its first line, scanning upward past blank lines and stopping at
      code (or the file start);
    - an item's {i trailing} comment is the comment on its own first
      line, if that line carries code and a comment.

    Each comment attaches to at most one item: a code line between two
    items stops both scans. Comments before a block terminator (END
    IF, END VALIDATOR, …), before the envelope, or on continued lines
    are dropped — a documented boundary. The scan is per item, so
    comments inside nested blocks attach to the nested items. *)

module Ast = Syntax_ast

type line_info = {
  has_code : bool;
  comment : string option;
}

module Int_map = Map.Make (Int)

type lines = line_info Int_map.t

let lines_of_lexed (lexed : Syntax.logical_line list) : lines =
  List.fold_left
    (fun map line ->
      let number =
        match line.Syntax.physical_spans with
        | span :: _ -> span.Syntax.start.Syntax.line
        | [] -> 0
      in
      if number < 1 then map
      else
        Int_map.add number
          { has_code = line.Syntax.tokens <> [];
            comment = line.Syntax.comment }
          map)
    Int_map.empty lexed

let leading_for lines start_line =
  let rec scan line acc =
    if line < 1 then acc
    else
      match Int_map.find_opt line lines with
      | None -> acc
      | Some { has_code = true; _ } -> acc
      | Some { has_code = false; comment = None } -> scan (line - 1) acc
      | Some { has_code = false; comment = Some comment } ->
          scan (line - 1) (comment :: acc)
  in
  scan (start_line - 1) []

let trailing_for lines start_line =
  match Int_map.find_opt start_line lines with
  | Some { has_code = true; comment } -> comment
  | _ -> None

let rec attach_block lines (block : Ast.block) : Ast.block =
  { block with Ast.items = List.map (attach_item lines) block.items }

and attach_item lines : Ast.item -> Ast.item = function
  | Ast.Declaration declaration ->
      Ast.Declaration (attach_declaration lines declaration)
  | Ast.Statement statement -> Ast.Statement (attach_statement lines statement)

and attach_declaration lines (declaration : Ast.declaration) =
  let start = declaration.Ast.span.Syntax.start.Syntax.line in
  { declaration with
    Ast.leading = leading_for lines start;
    Ast.trailing = trailing_for lines start }

and attach_statement lines (statement : Ast.statement) =
  let start = statement.Ast.span.Syntax.start.Syntax.line in
  let node =
    match statement.Ast.node with
    | Ast.If (condition, then_block, else_block) ->
        Ast.If
          ( condition, attach_block lines then_block,
            attach_block lines else_block )
    | Ast.Select (scrutinee, cases, otherwise) ->
        Ast.Select
          ( scrutinee,
            List.map (attach_case lines) cases,
            Option.map (attach_default lines) otherwise )
    | Ast.For_each (name, iterable, body) ->
        Ast.For_each (name, iterable, attach_block lines body)
    | Ast.With_as (path, type_name, body) ->
        Ast.With_as (path, type_name, attach_block lines body)
    | Ast.Match_as (path, arms, default_arm) ->
        Ast.Match_as
          ( path,
            List.map (attach_match_arm lines) arms,
            attach_default lines default_arm )
    | ( Ast.Require _ | Ast.Accept | Ast.Reject _ | Ast.Assign _
      | Ast.Compute _ | Ast.Sum_into _ ) as node ->
        node
  in
  { statement with
    Ast.node;
    Ast.leading = leading_for lines start;
    Ast.trailing = trailing_for lines start }

and attach_case lines (arm : Ast.case_arm) : Ast.case_arm =
  { arm with Ast.body = attach_block lines arm.Ast.body }

and attach_default lines (arm : Ast.default_arm) : Ast.default_arm =
  { arm with Ast.body = attach_block lines arm.Ast.body }

and attach_match_arm lines (arm : Ast.match_arm) : Ast.match_arm =
  { arm with Ast.body = attach_block lines arm.Ast.body }

let attach_program lines (program : Ast.program) : Ast.program =
  let validators =
    List.map
      (fun (validator : Ast.validator) ->
        { validator with
          Ast.items = List.map (attach_item lines) validator.Ast.items })
      program.Ast.validators
  in
  { program with
    Ast.items = List.map (attach_item lines) program.Ast.items;
    Ast.validators = validators }
