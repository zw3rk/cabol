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

let indent level text = String.make (2 * level) ' ' ^ text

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
        "TRANSACTION OUTPUTS UP TO " ^ Z.to_string bound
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

let rec item_lines level (item : item) =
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
        (statement_lines level statement)

and block_lines level (block : block) =
  List.concat_map (item_lines level) block.items

and statement_lines level (statement : statement) =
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
      (match then_block.items, else_block.items with
       | [ Statement then_statement ], [] ->
           (match then_statement.node with
            | Accept | Reject _ | Require _ ->
                [ indent level
                    ("IF " ^ expression condition ^ " THEN "
                     ^ String.concat " "
                         (statement_lines 0 then_statement
                          |> List.map String.trim));
                  indent level "END IF" ]
            | _ ->
                indent level ("IF " ^ expression condition ^ " THEN")
                :: block_lines (level + 1) then_block
                @ [ indent level "END IF" ])
       | _, [] ->
           indent level ("IF " ^ expression condition ^ " THEN")
           :: block_lines (level + 1) then_block
           @ [ indent level "END IF" ]
       | _ ->
           indent level ("IF " ^ expression condition ^ " THEN")
           :: block_lines (level + 1) then_block
           @ [ indent level "ELSE" ]
           @ block_lines (level + 1) else_block
           @ [ indent level "END IF" ])
  | Select (scrutinee, cases, otherwise) ->
      indent level ("SELECT CASE " ^ expression scrutinee)
      :: List.concat_map
           (fun arm ->
             indent level
               ("CASE " ^ literal arm.pattern ^ case_binds arm.binds)
             :: block_lines (level + 1) arm.body)
           cases
      @ (match otherwise with
         | None -> []
         | Some arm ->
             indent level "CASE ELSE" :: block_lines (level + 1) arm.body)
      @ [ indent level "END SELECT" ]
  | For_each (name, iterable, body) ->
      [ indent level
          ("FOR EACH " ^ name.spelling ^ " IN " ^ expression iterable) ]
      @ block_lines (level + 1) body
      @ [ indent level ("NEXT " ^ name.spelling) ]
  | With_as (path, type_name, body) ->
      indent level ("WITH " ^ expression path ^ " AS " ^ type_name.spelling)
      :: block_lines (level + 1) body
      @ [ indent level "END WITH" ]
  | Match_as (path, arms, default_arm) ->
      indent level ("MATCH " ^ expression path)
      :: List.concat_map
           (fun (arm : match_arm) ->
             indent level ("WHEN AS " ^ arm.type_name.spelling)
             :: block_lines (level + 1) arm.body)
           arms
      @ (indent level "WHEN OTHER" :: block_lines (level + 1) default_arm.body)
      @ [ indent level "END MATCH" ]

let format program =
  match program.validators with
  | [] ->
      let envelope =
        match program.envelope.kind with
        | Program -> "PROGRAM "
        | Contract -> "CONTRACT "
      in
      String.concat "\n"
        ((envelope ^ program.envelope.name.spelling)
         :: List.concat_map (item_lines 0) program.items)
  | validators ->
      let target =
        match program.target with
        | Some target when
            String.lowercase_ascii target.spelling = "cardano.plutusv3" ->
            "Cardano.PlutusV3"
        | Some target -> target.spelling
        | None -> "Cardano.PlutusV3"
      in
      let purpose = function
        | Spending -> "SPENDING"
        | Minting -> "MINTING"
        | Certifying -> "CERTIFYING"
        | Rewarding -> "REWARDING"
        | Voting -> "VOTING"
        | Proposing -> "PROPOSING"
        | Any -> "ANY"
        | Unsupported_purpose identifier -> identifier.spelling
      in
      let validator_lines (validator : Syntax_ast.validator) =
        (* EP-ADABASIC M1: R1 prints no purpose; R2 keeps its
           purpose-line spelling. EP-ADABASIC M5: a locked header keeps
           the locked purpose line instead of the older spelling. *)
        let header =
          match validator.purpose, validator.context with
          (* R2 with a context keeps the purpose-line spelling: the
             header stays two-token and the line below carries ANY. *)
          | (None, _ | Some Any, Some _) ->
              "VALIDATOR " ^ validator.name.spelling
          | Some _, _ when validator.locked_header ->
              "VALIDATOR " ^ validator.name.spelling
          | Some validator_purpose, _ ->
              "VALIDATOR " ^ validator.name.spelling ^ " "
              ^ purpose validator_purpose
        in
        let parameters =
          List.map
            (fun (parameter : Syntax_ast.parameter) ->
              indent 1
                ("PARAMETER " ^ parameter.name.spelling ^ " AS "
                 ^ parameter.type_name.spelling))
            validator.parameters
        in
        let context =
          match validator.context with
          | None -> []
          | Some name -> (
              match validator.purpose with
              | Some Any ->
                  [ indent 1 ("ANY CONTEXT " ^ name.spelling) ]
              | Some locked when validator.locked_header ->
                  [ indent 1 (purpose locked ^ " CONTEXT " ^ name.spelling) ]
              | _ ->
                  [ indent 1 ("CONTEXT " ^ name.spelling ^ " AS SCRIPTCONTEXT") ]
              )
        in
        header
        :: context @ parameters
        @ List.map (fun item -> String.concat "\n" (item_lines 1 item))
             validator.items
        @ [ "END VALIDATOR" ]
      in
      String.concat "\n"
        (([ "CONTRACT " ^ program.envelope.name.spelling; "TARGET " ^ target ]
          @ List.map
              (fun (module_name : identifier) -> "USES " ^ module_name.spelling)
              program.uses
          @ List.concat_map (type_declaration_lines 0)
              program.type_declarations
          @ List.concat_map (function_lines 0) program.functions
          @ List.concat_map validator_lines validators)
         @ [ "END CONTRACT" ])

let format_program = format
