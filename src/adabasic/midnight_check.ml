module S = Midnight_syntax
module A = Syntax_ast
module C = Cabol_midnight.Checked_input

 type diagnostic = C.diagnostic
 exception Invalid of diagnostic

 let source_span filename (span : Syntax.span) : C.span = {
   filename;
   line_start = span.start.line;
   col_start = max 0 (span.start.column - 1);
   line_end = span.stop.line;
   col_end = max 0 (span.stop.column - 1);
 }

 let fail filename (span : Syntax.span) code message =
   raise (Invalid { C.code; message; span = source_span filename span })

 let normalized s = String.uppercase_ascii s
 let bool_type filename (typ : S.type_name) =
   if normalized typ.spelling <> "BOOLEAN" then
     fail filename typ.span "ABAS-MIDNIGHT-TYPE" "Midnight state and argument types must be BOOLEAN"

 let check_source ~filename ~source =
   match S.parse ~filename source with
   | Error error ->
       Error [{ C.code = error.code; message = error.message;
                span = source_span filename error.span }]
   | Ok program ->
     try
       let ledger = program.ledger in
       bool_type filename ledger.value_type;
       bool_type filename program.argument_type;
       let ledger_id = { C.frontend = "adabasic"; ordinal = 0 } in
       let argument_id = { C.frontend = "adabasic"; ordinal = 1 } in
       let entry_id = { C.frontend = "adabasic"; ordinal = 2 } in
       if normalized ledger.name.spelling = normalized program.argument_name.spelling then
         fail filename program.argument_name.span "ABAS-MIDNIGHT-DUPLICATE-NAME"
           "Ledger cell and argument names must be distinct";
       if normalized program.validator_name.spelling = normalized ledger.name.spelling
          || normalized program.validator_name.spelling = normalized program.argument_name.spelling then
         fail filename program.validator_name.span "ABAS-MIDNIGHT-DUPLICATE-NAME"
           "Validator name must be distinct from ledger and argument names";
       if normalized program.target.spelling <> "MIDNIGHTZKIRV1" then
         fail filename program.target.span "ABAS-MIDNIGHT-TARGET"
           ("Unsupported Midnight target " ^ program.target.spelling);
       let lookup name =
         if normalized name = normalized ledger.name.spelling then Some ledger_id
         else if normalized name = normalized program.argument_name.spelling then Some argument_id
         else None
       in
       let rec constant_bool (expr : A.expr) =
         match expr.node with
         | A.Boolean value -> value
         | A.Parenthesized inner -> constant_bool inner
         | A.Unary (A.Not, inner) -> not (constant_bool inner)
         | A.Binary (A.And, left, right) ->
             let left = constant_bool left in
             let right = constant_bool right in
             left && right
         | A.Binary (A.Or, left, right) ->
             let left = constant_bool left in
             let right = constant_bool right in
             left || right
         | A.Binary (A.Equal, left, right) -> constant_bool left = constant_bool right
         | A.Binary (A.Not_equal, left, right) -> constant_bool left <> constant_bool right
         | _ -> fail filename expr.span "ABAS-MIDNIGHT-INITIALIZER"
                  "Ledger INITIAL must be a constant Boolean expression"
       in
       let initial_value = constant_bool ledger.initial in
       let declarations = [
         { C.id = ledger_id; name = ledger.name.spelling; value_type = C.Boolean;
           storage = C.Public_ledger; initial_value = Some initial_value;
           span = source_span filename ledger.span };
         { C.id = argument_id; name = program.argument_name.spelling;
           value_type = C.Boolean; storage = C.Public_argument; initial_value = None;
           span = source_span filename program.argument_name.span };
       ] in
       let rec expression (expr : A.expr) : C.expression =
         let span = source_span filename expr.span in
         match expr.node with
         | A.Boolean value -> C.Boolean_literal (value, span)
         | A.Identifier id ->
             (match lookup id.spelling with
              | Some resolved -> C.Reference (resolved, span)
              | None -> fail filename id.span "ABAS-MIDNIGHT-UNRESOLVED"
                          ("Unresolved Midnight name " ^ id.spelling))
         | A.Parenthesized inner -> expression inner
         | A.Unary (A.Not, inner) -> C.Not (expression inner, span)
         | A.Binary (A.And, left, right) -> C.And (expression left, expression right, span)
         | A.Binary (A.Or, left, right) -> C.Or (expression left, expression right, span)
         | A.Binary (A.Equal, left, right) -> C.Equal (expression left, expression right, span)
         | A.Binary (A.Not_equal, left, right) ->
             C.Not (C.Equal (expression left, expression right, span), span)
         | A.Integer _ | A.String _ | A.Call _ | A.Transaction_outputs _
         | A.Field_projection _ | A.Unary (A.Negate, _) | A.Unary (A.Positive, _)
         | A.Binary _ | A.Membership _ ->
             fail filename expr.span "ABAS-MIDNIGHT-EXPRESSION"
               "Midnight Boolean expressions support Boolean literals, declared names, NOT, equality, AND and OR"
       in
       let rec statement (stmt : S.statement) : C.statement =
         let span = source_span filename stmt.span in
         match stmt.node with
         | S.If (condition, then_body, else_body) ->
             C.If { condition = expression condition;
                    then_body = List.map statement then_body;
                    else_body = List.map statement else_body; span }
         | S.Require condition ->
             C.Require { condition = expression condition;
                         code = "ABAS-MIDNIGHT-REQUIRE";
                         message = "AdaBasic REQUIRE condition failed"; span }
         | S.Reject expr ->
             (match expr.node with
              | A.String message -> C.Reject { code = "ABAS-MIDNIGHT-REJECT"; message; span }
              | _ -> fail filename expr.span "ABAS-MIDNIGHT-REJECT"
                       "REJECT requires a string message")
         | S.Write (name, value) ->
             (match lookup name.spelling with
              | Some resolved when resolved = ledger_id ->
                  C.Write_public { target = ledger_id; value = expression value; span }
              | Some _ -> fail filename name.span "ABAS-MIDNIGHT-WRITE-TARGET"
                           "WRITE must target the declared public ledger cell"
              | None -> fail filename name.span "ABAS-MIDNIGHT-UNRESOLVED"
                         ("Unresolved write target " ^ name.spelling))
         | S.Return_unit -> C.Return_unit span
       in
       let target = C.Midnight_zkir_v1 in
       let entry = {
         C.id = entry_id; name = program.validator_name.spelling;
         arguments = [argument_id]; effects = List.map statement program.body;
         result_type = C.Unit; span = source_span filename program.span;
       } in
       let contract = {
         C.frontend = "adabasic"; name = program.contract_name.spelling; target;
         declarations; entries = [entry]; span = source_span filename program.span;
       } in
       (match C.check contract with
        | Ok checked -> Ok checked
        | Error diagnostics -> Error diagnostics)
     with Invalid diagnostic -> Error [diagnostic]
