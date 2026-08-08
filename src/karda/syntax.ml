type position = {
  line : int;
  column : int;
}

type span = {
  start_pos : position;
  end_pos : position;
}

type 'a located = {
  node : 'a;
  span : span;
}

type reduction =
  | Sum

type expr =
  | String_literal of string
  | Integer_literal of Z.t
  | Projection of string list
  | Membership of expr located * expr located
  | Reduction of reduction * expr located
  | Lookup of expr located * expr located * expr located option

type binding = {
  name : string located;
  value : expr located;
}

type program = binding located list

type parse_error = {
  span : span;
  message : string;
}

let position ~line ~column = { line; column }

let point ~line ~column =
  let p = position ~line ~column in
  { start_pos = p; end_pos = p }

let span ~line ~start_column ~end_column =
  {
    start_pos = position ~line ~column:start_column;
    end_pos = position ~line ~column:end_column;
  }

let error ~line ~column message =
  Error { span = point ~line ~column; message }

let is_ident_start c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'

let is_ident_char c = is_ident_start c || (c >= '0' && c <= '9')

let skip_spaces line i =
  let rec loop j =
    if j < String.length line
       && (line.[j] = ' ' || line.[j] = '\t' || line.[j] = '\r')
    then loop (j + 1)
    else j
  in
  loop i

let keyword_at line i keyword =
  let length = String.length keyword in
  i + length <= String.length line
  && String.sub line i length = keyword
  &&
  (i + length = String.length line || not (is_ident_char line.[i + length]))

let parse_identifier ~line_no line i =
  if i >= String.length line || not (is_ident_start line.[i]) then
    error ~line:line_no ~column:(i + 1) "expected an identifier"
  else
    let rec last j =
      if j < String.length line && is_ident_char line.[j] then last (j + 1)
      else j
    in
    let next = last i in
    Ok
      ( String.sub line i (next - i),
        next,
        span ~line:line_no ~start_column:(i + 1) ~end_column:(next + 1) )

let parse_projection ~line_no line i =
  match parse_identifier ~line_no line i with
  | Error _ as error -> error
  | Ok (first, next, first_span) ->
      let rec loop parts j last_end_column =
        let j = skip_spaces line j in
        if j < String.length line && line.[j] = '.' then
          let after_dot = skip_spaces line (j + 1) in
          (match
             if after_dot >= String.length line
                || not (is_ident_start line.[after_dot])
             then
               error ~line:line_no ~column:(j + 1)
                 "expected an identifier after `.`"
             else parse_identifier ~line_no line after_dot
           with
          | Error _ as error -> error
          | Ok (part, next_part, part_span) ->
              loop (part :: parts) next_part part_span.end_pos.column)
        else
          Ok (first :: List.rev parts, j, last_end_column)
      in
      loop [] next first_span.end_pos.column

let parse_string ~line_no line i =
  let buffer = Buffer.create 16 in
  let rec loop j =
    if j >= String.length line then
      error ~line:line_no ~column:(i + 1) "unterminated string literal"
    else
      match line.[j] with
      | '"' ->
          Ok
            ( Buffer.contents buffer,
              j + 1,
              span ~line:line_no ~start_column:(i + 1) ~end_column:(j + 2) )
      | '\\' when j + 1 < String.length line ->
          (match line.[j + 1] with
          | '"' | '\\' as escaped ->
              Buffer.add_char buffer escaped;
              loop (j + 2)
          | _ ->
              error ~line:line_no ~column:(j + 1)
                "only \\\" and \\\\ escapes are supported")
      | '\\' ->
          error ~line:line_no ~column:(j + 1) "unterminated string escape"
      | c ->
          Buffer.add_char buffer c;
          loop (j + 1)
  in
  loop (i + 1)

let parse_integer ~line_no line i =
  let rec last j =
    if j < String.length line
       && ((line.[j] >= '0' && line.[j] <= '9') || (j = i && line.[j] = '-'))
    then last (j + 1)
    else j
  in
  let next = last i in
  if next = i || (next = i + 1 && line.[i] = '-') then
    error ~line:line_no ~column:(i + 1) "expected an integer"
  else
    let text = String.sub line i (next - i) in
    Ok (Z.of_string text, next,
        span ~line:line_no ~start_column:(i + 1) ~end_column:(next + 1))

let parse_lookup ~line_no line start =
  let keyword_end = start + String.length "lookup[" in
  let fail column message = error ~line:line_no ~column message in
  let first_start = skip_spaces line keyword_end in
  match parse_projection ~line_no line first_start with
  | Error _ as error -> error
  | Ok (source_path, after_source, source_end) ->
      let separator = skip_spaces line after_source in
      if separator >= String.length line || line.[separator] <> ';' then
        fail (separator + 1) "expected `;` after lookup source"
      else
        let key_start = skip_spaces line (separator + 1) in
        match parse_projection ~line_no line key_start with
        | Error _ as error -> error
        | Ok (key_path, after_key, key_end) ->
            let after_key = skip_spaces line after_key in
            let parsed_default =
              if after_key < String.length line && line.[after_key] = ']' then
                Ok (None, after_key)
              else if after_key < String.length line && line.[after_key] = ';' then
                let default_start = skip_spaces line (after_key + 1) in
                if not (keyword_at line default_start "default") then
                  Ok (None, -1)
                else
                  let colon = skip_spaces line (default_start + 7) in
                  if colon >= String.length line || line.[colon] <> ':' then
                    error ~line:line_no ~column:(colon + 1)
                      "expected `:` after `default`"
                  else
                    let value_start = skip_spaces line (colon + 1) in
                    (match parse_integer ~line_no line value_start with
                     | Error error -> Error error
                     | Ok (value, after_value, value_span) ->
                         let after_value = skip_spaces line after_value in
                         if after_value >= String.length line
                            || line.[after_value] <> ']' then
                           error ~line:line_no ~column:(after_value + 1)
                             "expected `]` after lookup default"
                         else
                           Ok
                             ( Some
                                 { node = Integer_literal value;
                                   span = value_span },
                               after_value ))
              else Ok (None, -1)
            in
            (match parsed_default with
             | Error error -> Error error
             | Ok (default, closing) ->
                 if closing < 0 then
                   fail (after_key + 1)
                     "expected `]` or `; default:INTEGER]` after lookup key"
                 else
                   let source =
                     { node = Projection source_path;
                       span = span ~line:line_no
                         ~start_column:(first_start + 1)
                         ~end_column:source_end }
                   in
                   let key =
                     { node = Projection key_path;
                       span = span ~line:line_no
                         ~start_column:(key_start + 1) ~end_column:key_end }
                   in
                   Ok
                     { node = Lookup (source, key, default);
                       span = span ~line:line_no ~start_column:(start + 1)
                         ~end_column:(closing + 2) })

let parse_expression ~line_no line i =
  let start = skip_spaces line i in
  if start + String.length "lookup[" <= String.length line
     && String.sub line start (String.length "lookup[") = "lookup[" then
    parse_lookup ~line_no line start
  else if start + 2 <= String.length line && String.sub line start 2 = "+/" then
    let operand = skip_spaces line (start + 2) in
    match parse_projection ~line_no line operand with
    | Error _ as error -> error
    | Ok (path, next, end_column) ->
        let trailing = skip_spaces line next in
        if trailing <> String.length line then
          error ~line:line_no ~column:(trailing + 1)
            "unexpected text after reduction expression"
        else
          Ok
            {
              node =
                Reduction
                  ( Sum,
                    {
                      node = Projection path;
                      span =
                        span ~line:line_no ~start_column:(operand + 1)
                          ~end_column;
                    } );
              span =
                span ~line:line_no ~start_column:(start + 1) ~end_column;
            }
  else if start < String.length line
          && ((line.[start] >= '0' && line.[start] <= '9')
              || line.[start] = '-') then
    (match parse_integer ~line_no line start with
     | Error _ as error -> error
     | Ok (value, next, literal_span) ->
         let trailing = skip_spaces line next in
         if trailing <> String.length line then
           error ~line:line_no ~column:(trailing + 1)
             "unexpected text after integer literal"
         else
           Ok { node = Integer_literal value; span = literal_span })
  else if start < String.length line && line.[start] = '"' then
    match parse_string ~line_no line start with
    | Ok (literal, next, literal_span) ->
        let after_literal = skip_spaces line next in
        if not (keyword_at line after_literal "in") then
          error ~line:line_no ~column:(after_literal + 1)
            "expected `in` after string literal"
        else
          let projection_start = skip_spaces line (after_literal + 2) in
          (match parse_projection ~line_no line projection_start with
          | Error _ as error -> error
          | Ok (path, projection_next, projection_end) ->
              let trailing = skip_spaces line projection_next in
              if trailing <> String.length line then
                error ~line:line_no ~column:(trailing + 1)
                  "unexpected text after membership expression"
              else
                Ok
                  {
                    node =
                      Membership
                        ( { node = String_literal literal; span = literal_span },
                          {
                            node = Projection path;
                            span =
                              span ~line:line_no
                                ~start_column:(projection_start + 1)
                                ~end_column:projection_end;
                          } );
                    span =
                      span ~line:line_no
                        ~start_column:literal_span.start_pos.column
                        ~end_column:projection_end;
                  })
    | Error _ as error -> error
  else
    match parse_projection ~line_no line start with
    | Error _ as error -> error
    | Ok (path, next, end_column) ->
        let trailing = skip_spaces line next in
        if trailing <> String.length line then
          error ~line:line_no ~column:(trailing + 1)
            "unexpected text after projection"
        else
          Ok
            {
              node = Projection path;
              span =
                span ~line:line_no ~start_column:(start + 1) ~end_column;
            }

let parse_line ~line_no line =
  let first = skip_spaces line 0 in
  if first = String.length line then Ok None
  else
    match parse_identifier ~line_no line first with
    | Error _ as error -> error
    | Ok (name, after_name, name_span) ->
        let colon = skip_spaces line after_name in
        if colon >= String.length line || line.[colon] <> ':' then
          error ~line:line_no ~column:(colon + 1)
            "expected `:` after binding name"
        else
          let expression_start = colon + 1 in
          (match parse_expression ~line_no line expression_start with
          | Error _ as error -> error
          | Ok value ->
              Ok
                (Some
                   {
                     node = { name = { node = name; span = name_span }; value };
                     span =
                       {
                         start_pos = name_span.start_pos;
                         end_pos = value.span.end_pos;
                       };
                   }))

let parse source =
  let lines = String.split_on_char '\n' source in
  let rec loop line_no seen acc = function
    | [] -> Ok (List.rev acc)
    | line :: rest ->
        (match parse_line ~line_no line with
        | Error _ as error -> error
        | Ok None -> loop (line_no + 1) seen acc rest
        | Ok (Some binding) ->
            if List.mem binding.node.name.node seen then
              Error
                {
                  span = binding.node.name.span;
                  message =
                    Printf.sprintf "duplicate binding name `%s`"
                      binding.node.name.node;
                }
            else
              loop (line_no + 1) (binding.node.name.node :: seen)
                (binding :: acc) rest)
  in
  loop 1 [] [] lines

let escape_string value =
  let buffer = Buffer.create (String.length value + 2) in
  String.iter
    (fun c ->
      if c = '"' || c = '\\' then Buffer.add_char buffer '\\';
      Buffer.add_char buffer c)
    value;
  Buffer.contents buffer

let rec pretty_expr expression =
  match expression.node with
  | String_literal value -> Printf.sprintf "\"%s\"" (escape_string value)
  | Integer_literal value -> Z.to_string value
  | Projection path -> String.concat "." path
  | Membership (literal, projection) ->
      Printf.sprintf "%s in %s" (pretty_expr literal) (pretty_expr projection)
  | Reduction (Sum, expression) -> "+/ " ^ pretty_expr expression
  | Lookup (source, key, default) ->
      let suffix =
        match default with
        | None -> "]"
        | Some value -> "; default:" ^ pretty_expr value ^ "]"
      in
      "lookup[" ^ pretty_expr source ^ "; " ^ pretty_expr key ^ suffix

let pretty program =
  program
  |> List.map (fun binding ->
         Printf.sprintf "%s: %s" binding.node.name.node
           (pretty_expr binding.node.value))
  |> String.concat "\n"

let string_of_position position =
  Printf.sprintf "line %d, column %d" position.line position.column

let string_of_span span =
  Printf.sprintf "%s-%s" (string_of_position span.start_pos)
    (string_of_position span.end_pos)

let string_of_parse_error error =
  Printf.sprintf "karda syntax %s: %s" (string_of_span error.span)
    error.message
