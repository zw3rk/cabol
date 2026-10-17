open Syntax_ast

let precedence (node : expr_node) =
  match node with
  | Integer _ | Boolean _ | String _ | Identifier _ | Call _
  | Transaction_outputs _
  | Field_projection _ | Parenthesized _ ->
      6
  | Unary _ | Membership _ -> 5
  | Binary ((Multiply | Divide | Mod), _, _) -> 4
  | Binary ((Add | Subtract), _, _) -> 3
  | Binary ((Equal | Not_equal | Less | Less_equal | Greater | Greater_equal), _, _) ->
      2
  | Binary (And, _, _) -> 1
  | Binary (Or, _, _) -> 0

let binary_operator = function
  | Multiply -> "*"
  | Divide -> "/"
  | Mod -> "MOD"
  | Add -> "+"
  | Subtract -> "-"
  | Equal -> "="
  | Not_equal -> "<>"
  | Less -> "<"
  | Less_equal -> "<="
  | Greater -> ">"
  | Greater_equal -> ">="
  | And -> "AND"
  | Or -> "OR"

let unary_operator = function
  | Negate -> "-"
  | Positive -> "+"
  | Not -> "NOT "

let quote_string value =
  "\"" ^ String.concat "\"\"" (String.split_on_char '"' value) ^ "\""

let indent level text =
  if text = "" then "" else String.make (2 * level) ' ' ^ text

let rec expression ?(parent_precedence = 0) (value : expr) =
  let own_precedence = precedence value.node in
  let text =
    match value.node with
    | Integer value -> Z.to_string value
    | Boolean true -> "TRUE"
    | Boolean false -> "FALSE"
    | String value -> quote_string value
    | Identifier identifier -> identifier.spelling
    | Call (callee, arguments) ->
        callee.spelling ^ "("
        ^ String.concat ", " (List.map (fun argument -> expression argument) arguments)
        ^ ")"
    | Transaction_outputs (bound, _) ->
        (match bound with
         | Some value -> "TRANSACTION OUTPUTS UP TO " ^ Z.to_string value
         | None -> "TRANSACTION OUTPUTS")
    | Field_projection (receiver, field) ->
        expression receiver ^ "." ^ field.spelling
    | Parenthesized inner -> "(" ^ expression inner ^ ")"
    | Unary (operator, inner) ->
        let inner_text =
          if precedence inner.node < own_precedence then
            "(" ^ expression inner ^ ")"
          else expression inner
        in
        unary_operator operator ^ inner_text
    | Membership (element, collection) ->
        let left_text = expression ~parent_precedence:own_precedence element in
        let right_needs_parens = precedence collection.node <= own_precedence in
        let right_text =
          if right_needs_parens then "(" ^ expression collection ^ ")"
          else expression collection
        in
        left_text ^ " IN " ^ right_text
    | Binary (operator, left, right) ->
        let left_text =
          expression ~parent_precedence:own_precedence left
        in
        let right_needs_parens =
          precedence right.node < own_precedence
          || precedence right.node = own_precedence
        in
        let right_text =
          if right_needs_parens then "(" ^ expression right ^ ")"
          else expression right
        in
        left_text ^ " " ^ binary_operator operator ^ " " ^ right_text
  in
  if own_precedence < parent_precedence then "(" ^ text ^ ")" else text

let literal = function
  | Integer_literal value -> Z.to_string value
  | Boolean_literal true -> "TRUE"
  | Boolean_literal false -> "FALSE"
  | String_literal value -> quote_string value
  | Enum_constructor_literal identifier -> identifier.spelling

(* R-A: [CASE Label (Name AS Type, …)] payload binds render round-trippable
   on the CASE line; the plain arm keeps its exact spelling. *)
let case_binds binds =
  match binds with
  | [] -> ""
  | _ ->
      " ("
      ^ String.concat ", "
          (List.map
             (fun (bind : case_bind) ->
               bind.bind_name.spelling ^ " AS " ^ bind.bind_type.spelling)
             binds)
      ^ ")"

let type_declaration_lines level (declaration : type_declaration) =
  match declaration.node with
  | Enum (name, constructors) ->
      [ indent level
          ("TYPE " ^ name.spelling ^ " AS ENUM ("
           ^ String.concat ", "
               (List.map (fun (value : identifier) -> value.spelling) constructors)
           ^ ")") ]
  | Record (name, fields) ->
      indent level ("TYPE " ^ name.spelling ^ " AS RECORD")
      :: List.map
           (fun (field : record_field) ->
             indent (level + 1)
               (field.name.spelling ^ " AS " ^ field.type_name.spelling))
           fields
      @ [ indent level "END TYPE" ]
  | Constr (name, tag, fields) ->
      let field_text =
        String.concat ", "
          (List.map
             (fun (field : constr_field) ->
               field.name.spelling ^ " AS " ^ field.type_name.spelling)
             fields)
      in
      [ indent level
          ("TYPE " ^ name.spelling ^ " AS CONSTR " ^ Z.to_string tag ^ " ("
           ^ field_text ^ ")") ]
  | List (name, element, bound, _) ->
      [ indent level
          ("TYPE " ^ name.spelling ^ " AS LIST OF " ^ element.spelling
           ^ " MAX " ^ Z.to_string bound) ]

let function_lines level (declaration : function_declaration) =
  let parameters =
    String.concat ", "
      (List.map
         (fun (parameter : function_parameter) ->
           parameter.name.spelling ^ " AS " ^ parameter.type_name.spelling)
         declaration.parameters)
  in
  [ indent level
      ("FUNCTION " ^ declaration.name.spelling ^ "(" ^ parameters ^ ") AS "
       ^ declaration.return_type.spelling);
    indent (level + 1)
      ("RETURN " ^ expression declaration.return_expression);
    indent level "END FUNCTION" ]

(* EP-ADABASIC M5: leading comments print on their own lines above
   the item; a trailing comment joins the item's first line. *)
let with_trivia level leading trailing lines =
  List.map (indent level) leading
  @ (match lines, trailing with
     | first :: rest, Some comment -> (first ^ " " ^ comment) :: rest
     | _ -> lines)

(* Comments and blanks keyed by source line (see [Syntax_ast.trivia]):
   the run above [line] and the comment on it, around the formatted
   [lines] of that one source line. *)
let decorate ?above_level (trivia : trivia) level line lines =
  let above_level = Option.value above_level ~default:level in
  let above =
    match List.assoc_opt line trivia.above with
    | Some run -> List.map (indent above_level) run
    | None -> []
  in
  above
  @ (match lines, List.assoc_opt line trivia.trailing with
     | first :: rest, Some comment -> (first ^ " " ^ comment) :: rest
     | _ -> lines)

let line_of (span : Syntax.span) = span.Syntax.start.Syntax.line
let end_line_of (span : Syntax.span) = span.Syntax.stop.Syntax.line

let item_end_line = function
  | Declaration declaration -> end_line_of declaration.span
  | Statement statement -> end_line_of statement.span

let rec item_lines t level (item : item) =
  match item with
  | Declaration declaration ->
      with_trivia level declaration.leading declaration.trailing
        [ indent level
            (match declaration.node with
             | Dim (name, type_name) ->
                 "DIM " ^ name.spelling ^ " AS " ^ type_name.spelling
             | Dim_init (name, type_name, value) ->
                 (* Route landing 2026-10-03 lane QR-A: the locked typed-local
                    spelling renders round-trippable. *)
                 "DIM " ^ name.spelling ^ " AS " ^ type_name.spelling
                 ^ " = " ^ expression value
             | Let (name, value) ->
                 "LET " ^ name.spelling ^ " = " ^ expression value
             | Const (name, value) ->
                 "CONST " ^ name.spelling ^ " = " ^ expression value
             | Typed_const (name, type_name, value) ->
                 "CONST " ^ name.spelling ^ " AS " ^ type_name.spelling
                 ^ " = " ^ expression value) ]
  | Statement statement ->
      with_trivia level statement.leading statement.trailing
        (statement_lines t level statement)

and block_lines t level (block : block) =
  List.concat_map (item_lines t level) block.items

(* A terminator or arm head on its own source line: it carries the
   comments above it and its own trailing comment. *)
and at_line ?above_level t level line text =
  decorate ?above_level t level line [ indent level text ]

and statement_lines t level (statement : statement) =
  let terminator text =
    at_line ~above_level:(level + 1) t level (end_line_of statement.span) text
  in
  match statement.node with
  | Require value -> [ indent level ("REQUIRE " ^ expression value) ]
  | Accept -> [ indent level "ACCEPT" ]
  | Reject message -> [ indent level ("REJECT " ^ quote_string message) ]
  | Assign (name, value) ->
      [ indent level (name.spelling ^ " = " ^ expression value) ]
  | Compute (name, type_name, value) ->
      [ indent level
          ("COMPUTE " ^ name.spelling ^ " AS " ^ type_name.spelling
           ^ " = " ^ expression value) ]
  | Sum_into (value, name) ->
      [ indent level ("SUM " ^ expression value ^ " INTO " ^ name.spelling) ]
  | If (condition, then_block, else_block) ->
      let else_head () =
        let after =
          match List.rev then_block.items with
          | last :: _ -> item_end_line last
          | [] -> line_of statement.span
        in
        match List.find_opt (fun l -> l > after) t.else_lines with
        | Some line -> at_line ~above_level:(level + 1) t level line "ELSE"
        | None -> [ indent level "ELSE" ]
      in
      (match then_block.items, else_block.items with
       | [ Statement then_statement ], []
         when (match then_statement.node with
               | Accept | Reject _ | Require _ -> true
               | _ -> false)
              && (line_of then_statement.span = line_of statement.span
                  || (then_statement.leading = []
                      && then_statement.trailing = None)) ->
           (* One-line form; a comment on the inner statement's own line
              (when it sits below the IF) needs the block form below. *)
           [ indent level
               ("IF " ^ expression condition ^ " THEN "
                ^ String.concat " "
                    (statement_lines t 0 then_statement
                     |> List.map String.trim));
           ]
           @ terminator "END IF"
       | _, [] ->
           indent level ("IF " ^ expression condition ^ " THEN")
           :: block_lines t (level + 1) then_block
           @ terminator "END IF"
       | _ ->
           indent level ("IF " ^ expression condition ^ " THEN")
           :: block_lines t (level + 1) then_block
           @ else_head ()
           @ block_lines t (level + 1) else_block
           @ terminator "END IF")
  | Select (scrutinee, cases, otherwise) ->
      indent level ("SELECT CASE " ^ expression scrutinee)
      :: List.concat_map
           (fun (arm : case_arm) ->
             at_line t level (line_of arm.span)
               ("CASE " ^ literal arm.pattern ^ case_binds arm.binds)
             @ block_lines t (level + 1) arm.body)
           cases
      @ (match otherwise with
         | None -> []
         | Some (arm : default_arm) ->
             at_line t level (line_of arm.span) "CASE ELSE"
             @ block_lines t (level + 1) arm.body)
      @ terminator "END SELECT"
  | For_each (name, iterable, body) ->
      [ indent level
          ("FOR EACH " ^ name.spelling ^ " IN " ^ expression iterable) ]
      @ block_lines t (level + 1) body
      @ terminator ("NEXT " ^ name.spelling)
  | With_as (path, type_name, body) ->
      indent level ("WITH " ^ expression path ^ " AS " ^ type_name.spelling)
      :: block_lines t (level + 1) body
      @ terminator "END WITH"
  | Match_as (path, arms, default_arm) ->
      indent level ("MATCH " ^ expression path)
      :: List.concat_map
           (fun (arm : match_arm) ->
             at_line t level (line_of arm.span)
               ("WHEN AS " ^ arm.type_name.spelling)
             @ block_lines t (level + 1) arm.body)
           arms
      @ (at_line t level (line_of default_arm.span) "WHEN OTHER"
         @ block_lines t (level + 1) default_arm.body)
      @ terminator "END MATCH"

let purpose_text = function
  | Spending -> "SPENDING"
  | Minting -> "MINTING"
  | Certifying -> "CERTIFYING"
  | Rewarding -> "REWARDING"
  | Voting -> "VOTING"
  | Proposing -> "PROPOSING"
  | Any -> "ANY"
  | Unsupported_purpose identifier -> identifier.spelling

let validator_lines (t : trivia) (validator : Syntax_ast.validator) =
  (* EP-ADABASIC M1: R1 prints no purpose; R2 keeps its
     purpose-line spelling. EP-ADABASIC M5: a locked header keeps
     the locked purpose line instead of the older spelling. *)
  let header =
    match validator.purpose, validator.context with
    (* R2 with a context keeps the purpose-line spelling: the
       header stays two-token and the line below carries ANY. *)
    | (None, _ | Some Any, Some _) -> "VALIDATOR " ^ validator.name.spelling
    | Some _, _ when validator.locked_header ->
        "VALIDATOR " ^ validator.name.spelling
    | Some validator_purpose, _ ->
        "VALIDATOR " ^ validator.name.spelling ^ " "
        ^ purpose_text validator_purpose
  in
  let parameters =
    List.concat_map
      (fun (parameter : Syntax_ast.parameter) ->
        at_line t 1 (line_of parameter.span)
          ("PARAMETER " ^ parameter.name.spelling ^ " AS "
           ^ parameter.type_name.spelling))
      validator.parameters
  in
  let context =
    match validator.context with
    | None -> []
    | Some name ->
        let text =
          match validator.purpose with
          | Some Any -> "ANY CONTEXT " ^ name.spelling
          | Some locked when validator.locked_header ->
              purpose_text locked ^ " CONTEXT " ^ name.spelling
          | _ -> "CONTEXT " ^ name.spelling ^ " AS SCRIPTCONTEXT"
        in
        at_line t 1 (line_of name.span) text
  in
  at_line t 0 (line_of validator.span) header
  @ context @ parameters
  @ List.concat_map (item_lines t 1) validator.items
  @ at_line ~above_level:1 t 0 (end_line_of validator.span) "END VALIDATOR"

(* Locked-spelling files print the design's 4-space indent and keep the
   author's blank lines; older spellings keep the 2-space layout without
   blank lines (EP-ADABASIC fix-up B-1). *)
let finish ~locked lines =
  if locked then
    List.map
      (fun line ->
        let spaces = ref 0 in
        while !spaces < String.length line && line.[!spaces] = ' ' do
          incr spaces
        done;
        String.make !spaces ' ' ^ line)
      lines
  else List.filter (fun line -> line <> "") lines

let format program =
  let t = program.trivia in
  match program.validators with
  | [] ->
      let envelope =
        match program.envelope.kind with
        | Program -> "PROGRAM "
        | Contract -> "CONTRACT "
      in
      String.concat "\n"
        (finish ~locked:false
           (at_line t 0 (line_of program.envelope.span)
              (envelope ^ program.envelope.name.spelling)
            @ List.concat_map (item_lines t 0) program.items))
  | validators ->
      let locked =
        List.exists
          (fun (validator : Syntax_ast.validator) -> validator.locked_header)
          validators
      in
      let target_text =
        match program.target with
        | Some target when
            String.lowercase_ascii target.spelling = "cardano.plutusv3" ->
            "Cardano.PlutusV3"
        | Some target -> target.spelling
        | None -> "Cardano.PlutusV3"
      in
      let target_line =
        match program.target with
        | Some target -> line_of target.span
        | None -> 0
      in
      at_line t 0 (line_of program.envelope.span)
        ("CONTRACT " ^ program.envelope.name.spelling)
      @ at_line t 0 target_line ("TARGET " ^ target_text)
      @ List.concat_map
          (fun (module_name : identifier) ->
            at_line t 0 (line_of module_name.span)
              ("USES " ^ module_name.spelling))
          program.uses
      @ List.concat_map
          (fun (declaration : type_declaration) ->
            decorate t 0 (line_of declaration.span)
              (type_declaration_lines 0 declaration))
          program.type_declarations
      @ List.concat_map
          (fun (declaration : function_declaration) ->
            decorate t 0 (line_of declaration.span)
              (function_lines 0 declaration))
          program.functions
      @ List.concat_map (validator_lines t) validators
      @ at_line t 0 (end_line_of program.span) "END CONTRACT"
      @ List.map (indent 0) t.footer
      |> finish ~locked |> String.concat "\n"

let format_program = format
