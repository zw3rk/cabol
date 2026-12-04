(* CABOL source renderers for generated-property models.
 *
 * The typed model remains source-free. The positive PBT-E renderer turns
 * validated success models into complete .cabol contracts that the real
 * parser must accept. The invalid-profile PBT-F renderer is deliberately
 * separate and only renders models that carry an expected diagnostic.
 *)

module Model = Generated_model

type render_error = {
  renderer_id : string;
  model_id : Model.model_id;
  diagnostic_code : string;
  message : string;
}

type rendered_source = {
  renderer_id : string;
  program_id : Model.model_id;
  contract_name : string;
  target : Model.compiler_target;
  source : string;
  source_model_ids : Model.model_id list;
}

type invalid_rendered_source = {
  renderer_id : string;
  program_id : Model.model_id;
  contract_name : string;
  target : Model.compiler_target;
  source : string;
  source_model_ids : Model.model_id list;
  expected_failure : Model.expected_failure;
  expected_parse_diagnostic_code : string option;
  expected_parse_message_fragment : string option;
  expected_lowerer_diagnostic_codes : string list;
}

let positive_renderer_id = "generated-positive-renderer-v1"

let invalid_renderer_id = "generated-invalid-profile-renderer-v1"

let render_error_with_renderer ~renderer_id ~model_id ~code ~message =
  { renderer_id; model_id; diagnostic_code = code; message }

let render_error ~model_id ~code ~message =
  render_error_with_renderer ~renderer_id:positive_renderer_id ~model_id
    ~code ~message

let concat_lines lines = String.concat "\n" lines ^ "\n"

let hex_nibble = function
  | '0' .. '9' as c -> Some (Char.code c - Char.code '0')
  | 'a' .. 'f' as c -> Some (10 + Char.code c - Char.code 'a')
  | 'A' .. 'F' as c -> Some (10 + Char.code c - Char.code 'A')
  | _ -> None

let ascii_string_of_hex hex =
  let length = String.length hex in
  if length mod 2 <> 0 then None
  else
    let bytes = Bytes.create (length / 2) in
    let rec loop offset =
      if offset >= length then Some (Bytes.to_string bytes)
      else
        match (hex_nibble hex.[offset], hex_nibble hex.[offset + 1]) with
        | Some high, Some low ->
            let value = (high lsl 4) + low in
            if value < 32 || value > 126 || value = Char.code '"' then None
            else (
              Bytes.set bytes (offset / 2) (Char.chr value);
              loop (offset + 2))
        | _ -> None
    in
    loop 0

let pic_x_width canonical_pic = Model.parse_pic_x_width canonical_pic

let render_usage_suffix = function
  | Model.Usage_display -> ""
  | Model.Usage_octet_vector -> " USAGE IS OCTET-VECTOR"
  | Model.Usage_computational_x -> " USAGE IS COMPUTATIONAL-X"
  | Model.Usage_zk_field_element -> " USAGE IS ZK-FIELD-ELEMENT"
  | Model.Usage_data -> " USAGE IS DATA"

let render_declaration ?(level = "01") declaration =
  match (declaration.Model.canonical_usage, declaration.canonical_pic) with
  | Model.Usage_octet_vector, canonical_pic -> (
      match pic_x_width canonical_pic with
      | Some width ->
          Ok
            (Printf.sprintf "%s  %s OCTET-VECTOR LENGTH %d." level
               declaration.source_name width)
      | None ->
          Error
            (render_error ~model_id:declaration.declaration_id
               ~code:"CABOL-RENDER-PIC-USAGE"
               ~message:"OCTET-VECTOR declaration is missing PIC X(N) width"))
  | _, Some pic ->
      Ok
        (Printf.sprintf "%s  %s %s%s." level declaration.source_name pic
           (render_usage_suffix declaration.canonical_usage))
  | _, None ->
      Error
        (render_error ~model_id:declaration.declaration_id
           ~code:"CABOL-RENDER-MISSING-PIC"
           ~message:"declaration has no canonical PIC to render")

let render_declaration_list render declarations =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | declaration :: rest -> (
        match render declaration with
        | Ok rendered -> loop (rendered :: acc) rest
        | Error error -> Error [ error ])
  in
  loop [] declarations

let expect_success program =
  match program.Model.expected_outcome with
  | Model.Expect_success _ -> Ok ()
  | Model.Expect_failure failure ->
      Error
        [
          render_error ~model_id:program.program_id
            ~code:"CABOL-RENDER-NOT-POSITIVE"
            ~message:
              (Printf.sprintf
                 "positive renderer cannot render expected failure %s"
                 failure.diagnostic_code);
        ]

let validate_before_render program =
  let violations = Model.validate_program program in
  if violations = [] then expect_success program
  else
    Error
      (List.map
         (fun violation ->
           render_error ~model_id:violation.Model.model_id
             ~code:violation.diagnostic_code ~message:violation.message)
         violations)

let all_ids program = Model.all_model_ids program

let find_declaration compact_name program =
  List.find_opt
    (fun (declaration : Model.declaration) ->
      declaration.Model.compact_name = compact_name)
    (Model.program_declarations program)

let find_declaration_by_source source_name program =
  List.find_opt
    (fun (declaration : Model.declaration) ->
      declaration.Model.source_name = source_name)
    (Model.program_declarations program)

let render_cardano_scalar_program program =
  match program.Model.declarations with
  | [ declaration ] -> (
      match render_declaration ~level:"    05" declaration with
      | Error error -> Error [ error ]
      | Ok rendered_declaration ->
          let source =
            concat_lines
              [
                "IDENTIFICATION DIVISION.";
                Printf.sprintf "CONTRACT-ID. %s." program.contract_name;
                "";
                "ENVIRONMENT DIVISION.";
                "CONFIGURATION SECTION.";
                "       COMPILER-TARGET. CARDANO-UPLC-V3.";
                "";
                "DATA DIVISION.";
                "LINKAGE SECTION.";
                "01  CONTRACT-INPUTS.";
                rendered_declaration;
                "";
                "PROCEDURE DIVISION.";
                "MAIN-LOGIC.";
                "    ACCEPT.";
                "";
                Printf.sprintf "END CONTRACT %s." program.contract_name;
              ]
          in
          Ok
            {
              renderer_id = positive_renderer_id;
              program_id = program.program_id;
              contract_name = program.contract_name;
              target = program.target;
              source;
              source_model_ids = all_ids program;
            })
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id
            ~code:"CABOL-RENDER-SHAPE"
            ~message:"Cardano scalar renderer expects exactly one declaration";
        ]

let expression_variable_source program compact_name =
  match find_declaration compact_name program with
  | Some declaration -> Ok declaration.Model.source_name
  | None ->
      Error
        (render_error ~model_id:program.Model.program_id
           ~code:"CABOL-RENDER-UNBOUND-VARIABLE"
           ~message:
             (Printf.sprintf "no declaration found for variable %s"
                compact_name))

let render_byte_operand program = function
  | Model.Expr_variable variable ->
      expression_variable_source program variable.compact_name
  | Model.Expr_bytes_hex { expression_id; bytes_hex; _ } -> (
      match ascii_string_of_hex bytes_hex with
      | Some text -> Ok (Printf.sprintf "\"%s\"" text)
      | None ->
          Error
            (render_error ~model_id:expression_id
               ~code:"CABOL-RENDER-BYTE-LITERAL"
               ~message:"byte literal operands must be printable ASCII"))
  | expression ->
      Error
        (render_error ~model_id:(Model.id_of_expression expression)
           ~code:"CABOL-RENDER-SHAPE"
           ~message:"byte operand renderer expects a variable or byte literal")

let render_domain_separator expression =
  match expression with
  | Model.Expr_bytes_hex { expression_id; bytes_hex; _ } -> (
      match ascii_string_of_hex bytes_hex with
      | Some text ->
          Ok
            (Printf.sprintf "01  DOMAIN-SEPARATOR OCTET-VECTOR LENGTH %d"
               (String.length text),
             Printf.sprintf "                         VALUE \"%s\"." text)
      | None ->
          Error
            (render_error ~model_id:expression_id
               ~code:"CABOL-RENDER-DOMAIN-SEPARATOR"
               ~message:"domain separator must be printable hex bytes"))
  | _ ->
      Error
        (render_error ~model_id:(Model.id_of_expression expression)
           ~code:"CABOL-RENDER-DOMAIN-SEPARATOR"
           ~message:"first persistent-hash argument must be bytes")

let render_persistent_hash_statement program = function
  | Model.Stmt_disclose
      {
        source =
          Model.Expr_intrinsic_call
            {
              intrinsic_name = "PERSISTENT-HASH";
              arguments = [ domain; Model.Expr_variable secret ];
              _;
            };
        target = Model.Expr_variable target;
        _;
      } -> (
      match
        ( render_domain_separator domain,
          expression_variable_source program secret.compact_name,
          expression_variable_source program target.compact_name )
      with
      | Ok domain_lines, Ok secret_name, Ok target_name ->
          Ok
            (domain_lines, target_name,
             [
               Printf.sprintf
                 "    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, %s)"
                 secret_name;
               Printf.sprintf "        TO %s WITH DISCLOSURE." target_name;
               "    EXIT-CIRCUIT.";
             ])
      | Error error, _, _ | _, Error error, _ | _, _, Error error ->
          Error [ error ])
  | Model.Stmt_disclose { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight pure-hash renderer expects disclosed PERSISTENT-HASH";
        ]
  | Model.Stmt_assign { statement_id; _ }
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:"Midnight pure-hash renderer expected disclosure first";
        ]

let render_midnight_pure_hash_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match entry.statements with
      | disclosure :: _ -> (
          match render_persistent_hash_statement program disclosure with
          | Error errors -> Error errors
          | Ok ((domain_header, domain_value), ledger_output, statements) -> (
              match
                ( find_declaration_by_source ledger_output program,
                  entry.public_arguments )
              with
              | Some ledger_declaration, [ argument ] -> (
                  match
                    ( render_declaration ledger_declaration,
                      render_declaration ~level:"    05" argument )
                  with
                  | Ok ledger_line, Ok argument_line ->
                      let source =
                        concat_lines
                          ([
                             "IDENTIFICATION DIVISION.";
                             Printf.sprintf "CONTRACT-ID. %s."
                               program.contract_name;
                             "";
                             "ENVIRONMENT DIVISION.";
                             "CONFIGURATION SECTION.";
                             "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                             "";
                             "DATA DIVISION.";
                             "WORKING-STORAGE SECTION.";
                             domain_header;
                             domain_value;
                             "";
                             "LEDGER-STORAGE SECTION.";
                             ledger_line;
                             "";
                             "LINKAGE SECTION.";
                             Printf.sprintf "01  %s-INPUTS." entry.source_name;
                             argument_line;
                             "";
                             "PROCEDURE DIVISION.";
                             "";
                             Printf.sprintf "ENTRY-POINT %s USING %s."
                               entry.source_name argument.source_name;
                           ]
                          @ statements
                          @ [
                              "";
                              Printf.sprintf "END CONTRACT %s."
                                program.contract_name;
                            ])
                      in
                      Ok
                        {
                          renderer_id = positive_renderer_id;
                          program_id = program.program_id;
                          contract_name = program.contract_name;
                          target = program.target;
                          source;
                          source_model_ids = all_ids program;
                        }
                  | Error error, _ | _, Error error -> Error [ error ])
              | _ ->
                  Error
                    [
                      render_error ~model_id:program.program_id
                        ~code:"CABOL-RENDER-SHAPE"
                        ~message:
                          "Midnight pure-hash renderer expects one ledger \
                           output and one public argument";
                    ]))
      | [] ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:"Midnight entry point has no statements";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:"Midnight pure-hash renderer expects one entry point";
        ]

let render_variable_disclosure_statement program = function
  | Model.Stmt_disclose
      {
        source = Model.Expr_variable source;
        target = Model.Expr_variable target;
        _;
      } -> (
      match
        ( expression_variable_source program source.compact_name,
          expression_variable_source program target.compact_name )
      with
      | Ok source_name, Ok target_name ->
          Ok
            [
              Printf.sprintf "    MOVE %s TO %s WITH DISCLOSURE." source_name
                target_name;
            ]
      | Error error, _ | _, Error error -> Error [ error ])
  | Model.Stmt_disclose { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight disclosed-write renderer expects a variable source \
               and target";
        ]
  | Model.Stmt_assign { statement_id; _ }
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight disclosed-write renderer expected disclosure first";
        ]

let disclosure_variable_declarations program = function
  | Model.Stmt_disclose
      {
        source = Model.Expr_variable source;
        target = Model.Expr_variable target;
        _;
      } -> (
      match
        ( find_declaration source.compact_name program,
          find_declaration target.compact_name program )
      with
      | Some source_declaration, Some target_declaration ->
          Ok (source_declaration, target_declaration)
      | None, _ ->
          Error
            [
              render_error ~model_id:program.program_id
                ~code:"CABOL-RENDER-UNBOUND-VARIABLE"
                ~message:
                  (Printf.sprintf "no declaration found for variable %s"
                     source.compact_name);
            ]
      | _, None ->
          Error
            [
              render_error ~model_id:program.program_id
                ~code:"CABOL-RENDER-UNBOUND-VARIABLE"
                ~message:
                  (Printf.sprintf "no declaration found for variable %s"
                     target.compact_name);
            ])
  | Model.Stmt_disclose { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight disclosed-write renderer expects a variable source \
               and target";
        ]
  | Model.Stmt_assign { statement_id; _ }
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight disclosed-write renderer expected disclosure first";
        ]

let render_midnight_disclosed_ledger_write_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match entry.statements with
      | [ disclosure; Model.Stmt_exit_circuit _ ] -> (
          match
            ( render_variable_disclosure_statement program disclosure,
              disclosure_variable_declarations program disclosure,
              entry.public_arguments )
          with
          | Error errors, _, _ -> Error errors
          | _, Error errors, _ -> Error errors
          | Ok statements, Ok (source_declaration, target_declaration), [ argument ]
            when source_declaration.privacy_role = Model.Public_entry_input
                 && target_declaration.privacy_role = Model.Public_ledger_output
                 && String.equal source_declaration.compact_name
                      argument.compact_name -> (
              match
                ( render_declaration target_declaration,
                  render_declaration ~level:"    05" argument )
              with
              | Ok ledger_line, Ok argument_line ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "LEDGER-STORAGE SECTION.";
                         ledger_line;
                         "";
                         "LINKAGE SECTION.";
                         Printf.sprintf "01  %s-INPUTS." entry.source_name;
                         argument_line;
                         "";
                         "PROCEDURE DIVISION.";
                         Printf.sprintf "ENTRY-POINT %s USING %s."
                           entry.source_name argument.source_name;
                       ]
                      @ statements
                      @ [
                          "    EXIT-CIRCUIT.";
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error, _ | _, Error error -> Error [ error ])
          | Ok _, Ok _, _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight disclosed-write renderer expects one public \
                       input argument and one public ledger output target";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight disclosed-write renderer expects disclosure \
                   followed by EXIT-CIRCUIT";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight disclosed-write renderer expects one entry point";
        ]

let render_branch_condition program = function
  | Model.Expr_intrinsic_call
      {
        intrinsic_name = "EQUAL";
        arguments =
          [
            Model.Expr_variable selector;
            Model.Expr_integer { value = 1; _ };
          ];
        semantic_domain = Model.Domain_boolean;
        _;
      } -> (
      match expression_variable_source program selector.compact_name with
      | Ok selector_name ->
          Ok (Printf.sprintf "%s EQUAL 1" selector_name)
      | Error error -> Error [ error ])
  | expression ->
      Error
        [
          render_error ~model_id:(Model.id_of_expression expression)
            ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight branch ledger-write renderer expects SELECTOR EQUAL \
               1 condition";
        ]

let render_scalar_operand program = function
  | Model.Expr_variable variable ->
      expression_variable_source program variable.compact_name
  | Model.Expr_integer { value; _ } -> Ok (string_of_int value)
  | expression ->
      Error
        (render_error ~model_id:(Model.id_of_expression expression)
           ~code:"CABOL-RENDER-SHAPE"
           ~message:
             "Midnight Boolean branch renderer expects scalar variable or \
              integer operands")

let rec render_boolean_condition program = function
  | Model.Expr_intrinsic_call
      {
        intrinsic_name = "CONTAINS";
        arguments = [ Model.Expr_variable receiver; Model.Expr_variable needle ];
        semantic_domain = Model.Domain_boolean;
        _;
      } -> (
      match
        ( expression_variable_source program receiver.compact_name,
          expression_variable_source program needle.compact_name )
      with
      | Ok receiver_source, Ok needle_source ->
          Ok (Printf.sprintf "%s CONTAINS %s" receiver_source needle_source)
      | Error error, _ | _, Error error -> Error [ error ])
  | Model.Expr_intrinsic_call
      {
        intrinsic_name = "EQUAL";
        arguments = [ left; right ];
        semantic_domain = Model.Domain_boolean;
        _;
      } -> (
      match
        (render_scalar_operand program left, render_scalar_operand program right)
      with
      | Ok left_source, Ok right_source ->
          Ok (Printf.sprintf "%s EQUAL %s" left_source right_source)
      | Error error, _ | _, Error error -> Error [ error ])
  | Model.Expr_intrinsic_call
      {
        intrinsic_name = "GREATER-THAN";
        arguments = [ left; right ];
        semantic_domain = Model.Domain_boolean;
        _;
      } -> (
      match
        (render_scalar_operand program left, render_scalar_operand program right)
      with
      | Ok left_source, Ok right_source ->
          Ok
            (Printf.sprintf "%s IS GREATER THAN %s" left_source right_source)
      | Error error, _ | _, Error error -> Error [ error ])
  | Model.Expr_intrinsic_call
      {
        intrinsic_name = ("AND" | "OR" as intrinsic_name);
        arguments = [ left; right ];
        semantic_domain = Model.Domain_boolean;
        _;
      } -> (
      match
        ( render_boolean_condition program left,
          render_boolean_condition program right )
      with
      | Ok left_source, Ok right_source ->
          Ok
            (Printf.sprintf "((%s) %s (%s))" left_source intrinsic_name
               right_source)
      | Error errors, _ | _, Error errors -> Error errors)
  | Model.Expr_intrinsic_call { expression_id; intrinsic_name; _ } ->
      Error
        [
          render_error ~model_id:expression_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              (Printf.sprintf
                 "Midnight Boolean branch renderer does not support \
                  intrinsic %s"
                 intrinsic_name);
        ]
  | expression ->
      Error
        [
          render_error ~model_id:(Model.id_of_expression expression)
            ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight Boolean branch renderer expects an intrinsic Boolean \
               condition";
        ]

let render_variable_return_statement ~indent program = function
  | Model.Stmt_return { value = Model.Expr_variable variable; _ } -> (
      match expression_variable_source program variable.compact_name with
      | Ok source_name ->
          Ok (Printf.sprintf "%sGOBACK RETURNING %s" indent source_name)
      | Error error -> Error [ error ])
  | Model.Stmt_return { value = Model.Expr_boolean { value; _ }; _ } ->
      Ok
        (Printf.sprintf "%sGOBACK RETURNING %s" indent
           (if value then "TRUE" else "FALSE"))
  | Model.Stmt_return { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight Boolean branch renderer expects variable return arms";
        ]
  | Model.Stmt_assign { statement_id; _ }
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight Boolean branch renderer expected GOBACK RETURNING in \
               branch body";
        ]

let render_nested_variable_disclosure_statement ~indent program = function
  | Model.Stmt_disclose
      {
        source = Model.Expr_variable source;
        target = Model.Expr_variable target;
        _;
      } -> (
      match
        ( expression_variable_source program source.compact_name,
          expression_variable_source program target.compact_name )
      with
      | Ok source_name, Ok target_name ->
          Ok
            (Printf.sprintf "%sMOVE %s TO %s WITH DISCLOSURE" indent
               source_name target_name)
      | Error error, _ | _, Error error -> Error [ error ])
  | Model.Stmt_disclose { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight branch ledger-write renderer expects variable \
               disclosure branches";
        ]
  | Model.Stmt_assign { statement_id; _ }
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight branch ledger-write renderer expected disclosure in \
               branch body";
        ]

let branch_disclosure_compacts = function
  | Model.Stmt_disclose
      {
        source = Model.Expr_variable source;
        target = Model.Expr_variable target;
        _;
      } ->
      Some (source.compact_name, target.compact_name)
  | _ -> None

let render_branch_if_statement ~then_compact ~else_compact ~target_compact
    program = function
  | Model.Stmt_if
      {
        condition;
        then_statements = [ then_disclosure ];
        else_statements = [ else_disclosure ];
        _;
      } -> (
      match
        ( render_branch_condition program condition,
          render_nested_variable_disclosure_statement ~indent:"        " program
            then_disclosure,
          render_nested_variable_disclosure_statement ~indent:"        " program
            else_disclosure,
          branch_disclosure_compacts then_disclosure,
          branch_disclosure_compacts else_disclosure )
      with
      | ( Ok condition_source,
          Ok then_line,
          Ok else_line,
          Some (then_source, then_target),
          Some (else_source, else_target) )
        when String.equal then_source then_compact
             && String.equal else_source else_compact
             && String.equal then_target target_compact
             && String.equal else_target target_compact ->
          Ok
            [
              Printf.sprintf "    IF %s" condition_source;
              then_line;
              "    ELSE";
              else_line;
              "    END-IF.";
            ]
      | Error errors, _, _, _, _
      | _, Error errors, _, _, _
      | _, _, Error errors, _, _ ->
          Error errors
      | _ ->
          Error
            [
              render_error ~model_id:program.Model.program_id
                ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight branch ledger-write renderer expects both branch \
                   arms to disclose their selected source to the same ledger \
                   target";
            ])
  | Model.Stmt_if { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight branch ledger-write renderer expects one disclosure \
               in each branch";
        ]
  | Model.Stmt_assign { statement_id; _ }
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight branch ledger-write renderer expected IF before \
               EXIT-CIRCUIT";
        ]

let render_midnight_branch_same_target_ledger_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | ( [ selector; then_argument; else_argument ],
          [ branch; Model.Stmt_exit_circuit _ ] ) -> (
          let ledger_outputs =
            program.declarations
            |> List.filter (fun declaration ->
                   declaration.Model.privacy_role = Model.Public_ledger_output)
          in
          match
            ( ledger_outputs,
              render_declaration_list render_declaration ledger_outputs,
              render_declaration ~level:"    05" selector,
              render_declaration ~level:"    05" then_argument,
              render_declaration ~level:"    05" else_argument,
              match ledger_outputs with
              | [ ledger_output ] ->
                  render_branch_if_statement
                    ~then_compact:then_argument.compact_name
                    ~else_compact:else_argument.compact_name
                    ~target_compact:ledger_output.compact_name program branch
              | _ ->
                  Error
                    [
                      render_error ~model_id:program.Model.program_id
                        ~code:"CABOL-RENDER-SHAPE"
                        ~message:
                          "Midnight branch ledger-write renderer expects one \
                           public ledger output target";
                    ] )
          with
          | ( [ _ledger_output ],
              Ok [ ledger_line ],
              Ok selector_line,
              Ok then_line,
              Ok else_line,
              Ok branch_lines )
            when String.equal selector.compact_name "selector" ->
              let source =
                concat_lines
                  ([
                     "IDENTIFICATION DIVISION.";
                     Printf.sprintf "CONTRACT-ID. %s."
                       program.contract_name;
                     "";
                     "ENVIRONMENT DIVISION.";
                     "CONFIGURATION SECTION.";
                     "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                     "";
                     "DATA DIVISION.";
                     "LEDGER-STORAGE SECTION.";
                     ledger_line;
                     "";
                     "LINKAGE SECTION.";
                     Printf.sprintf "01  %s-INPUTS." entry.source_name;
                     selector_line;
                     then_line;
                     else_line;
                     "";
                     "PROCEDURE DIVISION.";
                     Printf.sprintf
                       "ENTRY-POINT %s USING %s %s %s." entry.source_name
                       selector.source_name then_argument.source_name
                       else_argument.source_name;
                   ]
                  @ branch_lines
                  @ [
                      "    EXIT-CIRCUIT.";
                      "";
                      Printf.sprintf "END CONTRACT %s."
                        program.contract_name;
                    ])
              in
              Ok
                {
                  renderer_id = positive_renderer_id;
                  program_id = program.program_id;
                  contract_name = program.contract_name;
                  target = program.target;
                  source;
                  source_model_ids = all_ids program;
                }
          | _, Error errors, _, _, _, _ ->
              Error errors
          | _, _, Error error, _, _, _
          | _, _, _, Error error, _, _
          | _, _, _, _, Error error, _ ->
              Error [ error ]
          | _, _, _, _, _, Error errors ->
              Error errors
          | _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight branch ledger-write renderer expects one \
                       CURRENT-FIELD ledger output and selector/then/else \
                       public arguments";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight branch ledger-write renderer expects IF followed \
                   by EXIT-CIRCUIT";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight branch ledger-write renderer expects one entry point";
        ]

let render_boolean_binary_if_statement program = function
  | Model.Stmt_if
      {
        condition;
        then_statements = [ then_statement ];
        else_statements = [ else_statement ];
        _;
      } -> (
      match
        ( render_boolean_condition program condition,
          render_variable_return_statement ~indent:"        " program
            then_statement,
          render_variable_return_statement ~indent:"        " program
            else_statement )
      with
      | Ok condition_source, Ok then_line, Ok else_line ->
          Ok
            [
              Printf.sprintf "    IF %s" condition_source;
              then_line;
              "    ELSE";
              else_line;
              "    END-IF.";
            ]
      | Error errors, _, _ | _, Error errors, _ | _, _, Error errors ->
          Error errors)
  | Model.Stmt_if { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight Boolean branch renderer expects one return statement \
               in each branch";
        ]
  | Model.Stmt_assign { statement_id; _ }
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight Boolean branch renderer expected IF branch-return \
               statement";
        ]

let render_midnight_boolean_binary_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | ( [ left_value; right_value; check_value; floor_value; backup_value;
            backup_match ],
          [ branch ] ) -> (
          match
            ( render_declaration ~level:"    05" left_value,
              render_declaration ~level:"    05" right_value,
              render_declaration ~level:"    05" check_value,
              render_declaration ~level:"    05" floor_value,
              render_declaration ~level:"    05" backup_value,
              render_declaration ~level:"    05" backup_match,
              render_boolean_binary_if_statement program branch )
          with
          | ( Ok left_line,
              Ok right_line,
              Ok check_line,
              Ok floor_line,
              Ok backup_line,
              Ok backup_match_line,
              Ok branch_lines ) ->
              let source =
                concat_lines
                  ([
                     "IDENTIFICATION DIVISION.";
                     Printf.sprintf "CONTRACT-ID. %s."
                       program.contract_name;
                     "";
                     "ENVIRONMENT DIVISION.";
                     "CONFIGURATION SECTION.";
                     "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                     "";
                     "DATA DIVISION.";
                     "LINKAGE SECTION.";
                     Printf.sprintf "01  %s-INPUTS." entry.source_name;
                     left_line;
                     right_line;
                     check_line;
                     floor_line;
                     backup_line;
                     backup_match_line;
                     "";
                     "PROCEDURE DIVISION.";
                     Printf.sprintf
                       "ENTRY-POINT %s USING %s %s %s %s %s %s."
                       entry.source_name left_value.source_name
                       right_value.source_name check_value.source_name
                       floor_value.source_name backup_value.source_name
                       backup_match.source_name;
                   ]
                  @ branch_lines
                  @ [
                      "";
                      Printf.sprintf "END CONTRACT %s."
                        program.contract_name;
                    ])
              in
              Ok
                {
                  renderer_id = positive_renderer_id;
                  program_id = program.program_id;
                  contract_name = program.contract_name;
                  target = program.target;
                  source;
                  source_model_ids = all_ids program;
                }
          | Error error, _, _, _, _, _, _
          | _, Error error, _, _, _, _, _
          | _, _, Error error, _, _, _, _
          | _, _, _, Error error, _, _, _
          | _, _, _, _, Error error, _, _
          | _, _, _, _, _, Error error, _ ->
              Error [ error ]
          | _, _, _, _, _, _, Error errors -> Error errors)
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight Boolean branch renderer expects six public \
                   integer arguments and one IF branch";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight Boolean branch renderer expects one entry point";
        ]

let render_midnight_field_equality_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [ left_field; right_field ], [ branch ] -> (
          match
            ( render_declaration ~level:"    05" left_field,
              render_declaration ~level:"    05" right_field,
              render_boolean_binary_if_statement program branch )
          with
          | Ok left_line, Ok right_line, Ok branch_lines ->
              let source =
                concat_lines
                  ([
                     "IDENTIFICATION DIVISION.";
                     Printf.sprintf "CONTRACT-ID. %s."
                       program.contract_name;
                     "";
                     "ENVIRONMENT DIVISION.";
                     "CONFIGURATION SECTION.";
                     "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                     "";
                     "DATA DIVISION.";
                     "LINKAGE SECTION.";
                     Printf.sprintf "01  %s-INPUTS." entry.source_name;
                     left_line;
                     right_line;
                     "";
                     "PROCEDURE DIVISION.";
                     Printf.sprintf "ENTRY-POINT %s USING %s %s."
                       entry.source_name left_field.source_name
                       right_field.source_name;
                   ]
                  @ branch_lines
                  @ [
                      "";
                      Printf.sprintf "END CONTRACT %s."
                        program.contract_name;
                    ])
              in
              Ok
                {
                  renderer_id = positive_renderer_id;
                  program_id = program.program_id;
                  contract_name = program.contract_name;
                  target = program.target;
                  source;
                  source_model_ids = all_ids program;
                }
          | Error error, _, _ | _, Error error, _ -> Error [ error ]
          | _, _, Error errors -> Error errors)
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight Field equality renderer expects two public Field \
                   arguments and one IF branch";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight Field equality renderer expects one entry point";
        ]

let render_midnight_vector_includes_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [ allowed_keys; account_key ], [ branch ] -> (
          let render_vector_argument argument =
            Ok ("    " ^ String.trim argument.Model.spelling.source_text)
          in
          match
            ( render_vector_argument allowed_keys,
              render_vector_argument account_key,
              render_boolean_binary_if_statement program branch )
          with
          | Ok allowed_keys_line, Ok account_key_line, Ok branch_lines ->
              let source =
                concat_lines
                  ([
                     "IDENTIFICATION DIVISION.";
                     Printf.sprintf "CONTRACT-ID. %s."
                       program.contract_name;
                     "";
                     "ENVIRONMENT DIVISION.";
                     "CONFIGURATION SECTION.";
                     "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                     "";
                     "DATA DIVISION.";
                     "LINKAGE SECTION.";
                     Printf.sprintf "01  %s-INPUTS." entry.source_name;
                     allowed_keys_line;
                     account_key_line;
                     "";
                     "PROCEDURE DIVISION.";
                     Printf.sprintf "ENTRY-POINT %s USING %s %s."
                       entry.source_name allowed_keys.source_name
                       account_key.source_name;
                   ]
                  @ branch_lines
                  @ [
                      "";
                      Printf.sprintf "END CONTRACT %s." program.contract_name;
                    ])
              in
              Ok
                {
                  renderer_id = positive_renderer_id;
                  program_id = program.program_id;
                  contract_name = program.contract_name;
                  target = program.target;
                  source;
                  source_model_ids = all_ids program;
                }
          | Error error, _, _ | _, Error error, _ -> Error [ error ]
          | _, _, Error errors -> Error errors)
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight vector membership renderer expects ALLOWED-KEYS \
                   and ACCOUNT-KEY public arguments plus one IF branch";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight vector membership renderer expects one entry point";
        ]

let render_initialized_constant_declaration declaration =
  let source_text = String.trim declaration.Model.spelling.source_text in
  if source_text = "" then render_declaration declaration
  else Ok source_text

let render_witness_call_statement program = function
  | Model.Stmt_call
      {
        target_name = "GET-LOCAL-WITNESS";
        arguments = [];
        returning = Some (Model.Expr_variable returning);
        _;
      } -> (
      match expression_variable_source program returning.compact_name with
      | Ok returning_name ->
          Ok
            [
              "    CALL \"GET-LOCAL-WITNESS\"";
              Printf.sprintf "        RETURNING %s." returning_name;
            ]
      | Error error -> Error [ error ])
  | Model.Stmt_call { statement_id; target_name; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              (Printf.sprintf
                 "Midnight witness-hash renderer only supports no-argument \
                  GET-LOCAL-WITNESS RETURNING, got %s"
                 target_name);
        ]
  | Model.Stmt_assign { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:"Midnight witness-hash renderer expected CALL first";
        ]

let render_persistent_hash_assignment_statement program = function
  | Model.Stmt_assign
      {
        source =
          Model.Expr_intrinsic_call
            {
              intrinsic_name = "PERSISTENT-HASH";
              arguments =
                [
                  Model.Expr_variable domain;
                  Model.Expr_variable secret;
                ];
              _;
            };
        target = Model.Expr_variable target;
        _;
      } -> (
      match
        ( expression_variable_source program domain.compact_name,
          expression_variable_source program secret.compact_name,
          expression_variable_source program target.compact_name )
      with
      | Ok domain_name, Ok secret_name, Ok target_name ->
          Ok
            [
              Printf.sprintf
                "    MOVE FUNCTION PERSISTENT-HASH(%s, %s)" domain_name
                secret_name;
              Printf.sprintf "        TO %s." target_name;
            ]
      | Error error, _, _ | _, Error error, _ | _, _, Error error ->
          Error [ error ])
  | Model.Stmt_assign { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight witness-hash renderer expects PERSISTENT-HASH \
               assignment";
        ]
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight witness-hash renderer expected hash assignment second";
        ]

let render_midnight_witness_hash_disclosure_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [], [ call; assign_hash; disclosure; Model.Stmt_exit_circuit _ ] -> (
          let working_declarations =
            program.declarations
            |> List.filter (fun declaration ->
                   declaration.Model.privacy_role = Model.Source_only
                   || declaration.privacy_role = Model.Local_scratch)
          in
          let ledger_declarations =
            program.declarations
            |> List.filter (fun declaration ->
                   declaration.Model.privacy_role = Model.Public_ledger_output)
          in
          let witness_declarations =
            program.declarations
            |> List.filter (fun declaration ->
                   declaration.Model.privacy_role = Model.Private_witness_input)
          in
          match
            ( render_witness_call_statement program call,
              render_persistent_hash_assignment_statement program assign_hash,
              render_variable_disclosure_statement program disclosure,
              render_declaration_list render_initialized_constant_declaration
                working_declarations,
              render_declaration_list render_initialized_constant_declaration
                ledger_declarations,
              render_declaration_list render_declaration witness_declarations )
          with
          | Error errors, _, _, _, _, _
          | _, Error errors, _, _, _, _
          | _, _, Error errors, _, _, _
          | _, _, _, Error errors, _, _
          | _, _, _, _, Error errors, _
          | _, _, _, _, _, Error errors ->
              Error errors
          | ( Ok call_lines,
              Ok assign_lines,
              Ok disclosure_lines,
              Ok working_lines,
              Ok ledger_lines,
              Ok witness_lines ) ->
              let source =
                concat_lines
                  ([
                     "IDENTIFICATION DIVISION.";
                     Printf.sprintf "CONTRACT-ID. %s." program.contract_name;
                     "";
                     "ENVIRONMENT DIVISION.";
                     "CONFIGURATION SECTION.";
                     "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                     "";
                     "DATA DIVISION.";
                     "WORKING-STORAGE SECTION.";
                   ]
                  @ working_lines
                  @ [
                      "";
                      "LEDGER-STORAGE SECTION.";
                    ]
                  @ ledger_lines
                  @ [
                      "";
                      "WITNESS-STORAGE SECTION.";
                    ]
                  @ witness_lines
                  @ [
                      "";
                      "PROCEDURE DIVISION.";
                      Printf.sprintf "ENTRY-POINT %s." entry.source_name;
                    ]
                  @ call_lines @ assign_lines @ disclosure_lines
                  @ [
                      "    EXIT-CIRCUIT.";
                      "";
                      Printf.sprintf "END CONTRACT %s." program.contract_name;
                    ])
              in
              Ok
                {
                  renderer_id = positive_renderer_id;
                  program_id = program.program_id;
                  contract_name = program.contract_name;
                  target = program.target;
                  source;
                  source_model_ids = all_ids program;
                })
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight witness-hash renderer expects CALL, hash \
                   assignment, disclosure, and EXIT-CIRCUIT with no public \
                   arguments";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:"Midnight witness-hash renderer expects one entry point";
        ]

let render_midnight_privacy_bulletin_board_program program =
  match program.Model.entry_points with
  | [ post_entry; clear_entry ]
    when String.equal program.Model.program_id
           "model:program:midnight:privacy-bulletin-board"
         && String.equal post_entry.Model.source_name "POST-MESSAGE"
         && String.equal clear_entry.Model.source_name "CLEAR-MESSAGE" ->
      let source =
        concat_lines
          [
            "IDENTIFICATION DIVISION.";
            "CONTRACT-ID. PRIVACY-BULLETIN-BOARD.";
            "";
            "ENVIRONMENT DIVISION.";
            "CONFIGURATION SECTION.";
            "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
            "";
            "DATA DIVISION.";
            "";
            "WORKING-STORAGE SECTION.";
            "01  DOMAIN-SEPARATOR      OCTET-VECTOR LENGTH 10";
            "                           VALUE \"bboard:pk:\".";
            "01  DERIVED-KEY           OCTET-VECTOR LENGTH 32.";
            "";
            "LEDGER-STORAGE SECTION.";
            "01  BOARD-PUBLIC-STATE.";
            "    05  BOARD-STATUS        PIC 9 VALUE 0.";
            "        88  STATUS-VACANT   VALUE 0.";
            "        88  STATUS-OCCUPIED VALUE 1.";
            "    05  CURRENT-MESSAGE     PIC X(64) VALUE SPACES.";
            "    05  AUTHOR-PUBLIC-KEY   OCTET-VECTOR LENGTH 32 VALUE LOW-VALUES.";
            "";
            "WITNESS-STORAGE SECTION.";
            "01  LOCAL-USER-SECRETS.";
            "    05  SECRET-KEY          OCTET-VECTOR LENGTH 32.";
            "";
            "LINKAGE SECTION.";
            "01  POST-INPUTS.";
            "    05  PASSING-MESSAGE     PIC X(64).";
            "";
            "PROCEDURE DIVISION.";
            "";
            "ENTRY-POINT POST-MESSAGE USING PASSING-MESSAGE.";
            "    IF NOT STATUS-VACANT";
            "        REJECT-TRANSACTION";
            "            BECAUSE \"BOARD IS OCCUPIED\"";
            "            CODE \"BB-POST-001\"";
            "    END-IF.";
            "";
            "    CALL \"GET-LOCAL-WITNESS\"";
            "        RETURNING SECRET-KEY.";
            "";
            "    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)";
            "        TO DERIVED-KEY.";
            "";
            "    MOVE 1 TO BOARD-STATUS WITH DISCLOSURE.";
            "    MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE.";
            "    MOVE DERIVED-KEY TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE.";
            "";
            "    EXIT-CIRCUIT.";
            "";
            "ENTRY-POINT CLEAR-MESSAGE.";
            "    IF NOT STATUS-OCCUPIED";
            "        REJECT-TRANSACTION";
            "            BECAUSE \"BOARD IS VACANT\"";
            "            CODE \"BB-CLEAR-001\"";
            "    END-IF.";
            "";
            "    CALL \"GET-LOCAL-WITNESS\"";
            "        RETURNING SECRET-KEY.";
            "";
            "    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)";
            "        TO DERIVED-KEY.";
            "";
            "    IF DERIVED-KEY NOT EQUAL AUTHOR-PUBLIC-KEY";
            "        REJECT-TRANSACTION";
            "            BECAUSE \"NOT THE AUTHOR\"";
            "            CODE \"BB-AUTH-001\"";
            "    END-IF.";
            "";
            "    MOVE 0 TO BOARD-STATUS WITH DISCLOSURE.";
            "    MOVE SPACES TO CURRENT-MESSAGE WITH DISCLOSURE.";
            "    MOVE LOW-VALUES TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE.";
            "";
            "    EXIT-CIRCUIT.";
            "";
            "END CONTRACT PRIVACY-BULLETIN-BOARD.";
          ]
      in
      Ok
        {
          renderer_id = positive_renderer_id;
          program_id = program.program_id;
          contract_name = program.contract_name;
          target = program.target;
          source;
          source_model_ids = all_ids program;
        }
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight privacy bulletin-board renderer expects POST-MESSAGE \
               and CLEAR-MESSAGE entry points";
        ]

let render_return_statement program = function
  | Model.Stmt_return { value = Model.Expr_variable value; _ } -> (
      match expression_variable_source program value.compact_name with
      | Ok value_name ->
          Ok [ Printf.sprintf "    GOBACK RETURNING %s." value_name ]
      | Error error -> Error [ error ])
  | Model.Stmt_return { value = Model.Expr_boolean { value; _ }; _ } ->
      Ok
        [
          Printf.sprintf "    GOBACK RETURNING %s."
            (if value then "TRUE" else "FALSE");
        ]
  | Model.Stmt_return { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight read-only ledger renderer expects a variable return";
        ]
  | Model.Stmt_assign { statement_id; _ }
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight read-only ledger renderer expected GOBACK RETURNING";
        ]

let return_variable_declaration program = function
  | Model.Stmt_return { value = Model.Expr_variable value; _ } ->
      find_declaration value.compact_name program
  | _ -> None

let declaration_is_static_vector_return_argument declaration =
  declaration.Model.privacy_role = Model.Public_entry_input
  && Model.source_mentions declaration "OCCURS"
  &&
  match (declaration.semantic_domain, declaration.canonical_usage) with
  | Model.Domain_byte_vector, Model.Usage_octet_vector -> true
  | Model.Domain_integer, Model.Usage_display -> true
  | Model.Domain_field, Model.Usage_computational_x -> true
  | Model.Domain_boolean, Model.Usage_display -> true
  | _ -> false

let render_midnight_vector_return_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [ argument ], [ return_statement ] -> (
          match
            ( render_return_statement program return_statement,
              return_variable_declaration program return_statement )
          with
          | Error errors, _ -> Error errors
          | _, None ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight vector return renderer expects a bound return \
                       value";
                ]
          | Ok return_lines, Some return_declaration
            when argument.privacy_role = Model.Public_entry_input
                 && return_declaration.privacy_role = Model.Public_entry_input
                 && String.equal argument.compact_name
                      return_declaration.compact_name
                 && String.equal argument.source_name return_declaration.source_name
                 && declaration_is_static_vector_return_argument argument ->
              let argument_line =
                "    " ^ String.trim argument.Model.spelling.source_text
              in
              let source =
                concat_lines
                  ([
                     "IDENTIFICATION DIVISION.";
                     Printf.sprintf "CONTRACT-ID. %s." program.contract_name;
                     "";
                     "ENVIRONMENT DIVISION.";
                     "CONFIGURATION SECTION.";
                     "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                     "";
                     "DATA DIVISION.";
                     "LINKAGE SECTION.";
                     Printf.sprintf "01  %s-INPUTS." entry.source_name;
                     argument_line;
                     "";
                     "PROCEDURE DIVISION.";
                     Printf.sprintf "ENTRY-POINT %s USING %s."
                       entry.source_name argument.source_name;
                   ]
                  @ return_lines
                  @ [
                      "";
                      Printf.sprintf "END CONTRACT %s." program.contract_name;
                    ])
              in
              Ok
                {
                  renderer_id = positive_renderer_id;
                  program_id = program.program_id;
                  contract_name = program.contract_name;
                  target = program.target;
                  source;
                  source_model_ids = all_ids program;
                }
          | Ok _, Some _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight vector return renderer expects one public \
                       static OCCURS argument returned directly";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight vector return renderer expects one public \
                   argument and one direct return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:"Midnight vector return renderer expects one entry point";
        ]

let render_string_delimited_by_size_statement program = function
  | Model.Stmt_string_delimited_by_size
      {
        target = Model.Expr_variable target;
        sources = [ Model.Expr_variable left; Model.Expr_variable right ];
        _;
      } -> (
      match
        ( expression_variable_source program left.compact_name,
          expression_variable_source program right.compact_name,
          expression_variable_source program target.compact_name )
      with
      | Ok left_name, Ok right_name, Ok target_name ->
          Ok
            [
              Printf.sprintf "    STRING %s DELIMITED BY SIZE" left_name;
              Printf.sprintf "           %s DELIMITED BY SIZE" right_name;
              Printf.sprintf "        INTO %s" target_name;
              "    END-STRING.";
            ]
      | Error error, _, _ | _, Error error, _ | _, _, Error error ->
          Error [ error ])
  | Model.Stmt_string_delimited_by_size { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight STRING renderer expects two variable sources and one \
               variable target";
        ]
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_assign { statement_id; _ }
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight STRING renderer expected STRING DELIMITED BY SIZE \
               statement first";
        ]

let render_string_delimited_by_operand_statement program = function
  | Model.Stmt_string_delimited_by_operand
      {
        target = Model.Expr_variable target;
        source = Model.Expr_variable source;
        delimiter = Model.Expr_variable delimiter;
        pointer;
        _;
      } -> (
      match
        ( expression_variable_source program source.compact_name,
          expression_variable_source program delimiter.compact_name,
          expression_variable_source program target.compact_name,
          (match pointer with
          | None -> Ok []
          | Some (Model.Expr_variable pointer) -> (
              match expression_variable_source program pointer.compact_name with
              | Ok pointer_name ->
                  Ok [ Printf.sprintf "        WITH POINTER %s" pointer_name ]
              | Error error -> Error error)
          | Some expression ->
              Error
                (render_error ~model_id:(Model.id_of_expression expression)
                   ~code:"CABOL-RENDER-SHAPE"
                   ~message:
                     "Midnight runtime STRING pointer must be a variable")) )
      with
      | Ok source_name, Ok delimiter_name, Ok target_name, Ok pointer_lines ->
          Ok
            ([
              Printf.sprintf "    STRING %s DELIMITED BY %s INTO %s"
                source_name delimiter_name target_name;
            ]
            @ pointer_lines
            @ [
              "    END-STRING.";
            ])
      | Error error, _, _, _ | _, Error error, _, _
      | _, _, Error error, _ | _, _, _, Error error ->
          Error [ error ])
  | Model.Stmt_string_delimited_by_operand { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight runtime STRING renderer expects variable source, \
               delimiter, and target";
        ]
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_assign { statement_id; _ }
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight runtime STRING renderer expected STRING DELIMITED BY \
               operand statement first";
        ]

let render_unstring_delimited_by_operand_statement program = function
  | Model.Stmt_unstring_delimited_by_operand
      {
        source = Model.Expr_variable source;
        delimiter;
        targets =
          [
            Model.Expr_variable left_target;
            Model.Expr_variable right_target;
          ];
        pointer;
        _;
      } -> (
      match
        ( expression_variable_source program source.compact_name,
          render_byte_operand program delimiter,
          expression_variable_source program left_target.compact_name,
          expression_variable_source program right_target.compact_name,
          (match pointer with
          | None -> Ok []
          | Some (Model.Expr_variable pointer) -> (
              match expression_variable_source program pointer.compact_name with
              | Ok pointer_name ->
                  Ok [ Printf.sprintf "        WITH POINTER %s" pointer_name ]
              | Error error -> Error error)
          | Some expression ->
              Error
                (render_error ~model_id:(Model.id_of_expression expression)
                   ~code:"CABOL-RENDER-SHAPE"
                   ~message:
                     "Midnight runtime UNSTRING pointer must be a variable")) )
      with
      | ( Ok source_name,
          Ok delimiter_name,
          Ok left_name,
          Ok right_name,
          Ok pointer_lines ) ->
          Ok
            ([
              Printf.sprintf "    UNSTRING %s" source_name;
              Printf.sprintf "        DELIMITED BY %s" delimiter_name;
              Printf.sprintf "        INTO %s %s" left_name right_name;
            ]
            @ pointer_lines
            @ [
              "    END-UNSTRING.";
            ])
      | Error error, _, _, _, _ | _, Error error, _, _, _
      | _, _, Error error, _, _ | _, _, _, Error error, _
      | _, _, _, _, Error error ->
          Error [ error ])
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight runtime UNSTRING renderer expects variable source, \
               delimiter, and two variable targets";
        ]
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_assign { statement_id; _ }
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight runtime UNSTRING renderer expected UNSTRING \
               DELIMITED BY operand statement first";
        ]

let render_constant_arithmetic_operand = function
  | Model.Expr_integer { value; _ } -> Ok (string_of_int value)
  | expression ->
      Error
        (render_error ~model_id:(Model.id_of_expression expression)
           ~code:"CABOL-RENDER-SHAPE"
           ~message:
             "Midnight Uint<64> constant arithmetic renderer expects integer \
              literal operands")

let render_constant_arithmetic_expression = function
  | Model.Expr_binary_operation
      { operator; left; right; semantic_domain = Model.Domain_integer; _ } -> (
      match
        ( render_constant_arithmetic_operand left,
          render_constant_arithmetic_operand right )
      with
      | Ok left_text, Ok right_text ->
          Ok
            (Printf.sprintf "%s %s %s" left_text
               (Model.binary_operator_source operator)
               right_text)
      | Error error, _ | _, Error error -> Error error)
  | Model.Expr_binary_operation { expression_id; _ } ->
      Error
        (render_error ~model_id:expression_id ~code:"CABOL-RENDER-SHAPE"
           ~message:
             "Midnight Uint<64> constant arithmetic renderer expects integer \
              domain binary operation")
  | expression ->
      Error
        (render_error ~model_id:(Model.id_of_expression expression)
           ~code:"CABOL-RENDER-SHAPE"
           ~message:
             "Midnight Uint<64> constant arithmetic renderer expects binary \
              operation")

let render_constant_arithmetic_assignment_statement program = function
  | Model.Stmt_assign
      {
        target = Model.Expr_variable target;
        source;
        _;
      } -> (
      match
        ( expression_variable_source program target.compact_name,
          render_constant_arithmetic_expression source )
      with
      | Ok target_name, Ok expression ->
          Ok [ Printf.sprintf "    COMPUTE %s = %s." target_name expression ]
      | Error error, _ | _, Error error -> Error [ error ])
  | Model.Stmt_assign { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight Uint<64> constant arithmetic renderer expects variable \
               assignment target";
        ]
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight Uint<64> constant arithmetic renderer expected COMPUTE";
        ]

let supported_identity_domain = function
  | Model.Domain_boolean | Model.Domain_byte_vector | Model.Domain_field
  | Model.Domain_integer ->
      true
  | _ -> false

let render_identity_assignment_statement program = function
  | Model.Stmt_assign
      {
        source =
          Model.Expr_intrinsic_call
            {
              intrinsic_name = "IDENTITY";
              arguments = [ Model.Expr_variable source ];
              semantic_domain;
              _;
            };
        target = Model.Expr_variable target;
        _;
      }
    when supported_identity_domain semantic_domain -> (
      match
        ( expression_variable_source program source.compact_name,
          expression_variable_source program target.compact_name )
      with
      | Ok source_name, Ok target_name ->
          Ok
            [
              Printf.sprintf "    MOVE FUNCTION IDENTITY(%s)" source_name;
              Printf.sprintf "        TO %s." target_name;
            ]
      | Error error, _ | _, Error error -> Error [ error ])
  | Model.Stmt_assign { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight identity renderer expects supported IDENTITY \
               assignment";
        ]
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:"Midnight identity renderer expected assignment first";
        ]

let identity_assignment_declarations program = function
  | Model.Stmt_assign
      {
        source =
          Model.Expr_intrinsic_call
            {
              intrinsic_name = "IDENTITY";
              arguments = [ Model.Expr_variable source ];
              semantic_domain;
              _;
            };
        target = Model.Expr_variable target;
        _;
      }
    when supported_identity_domain semantic_domain -> (
      match
        ( find_declaration source.compact_name program,
          find_declaration target.compact_name program )
      with
      | Some source_declaration, Some target_declaration ->
          Ok (source_declaration, target_declaration)
      | None, _ ->
          Error
            [
              render_error ~model_id:program.program_id
                ~code:"CABOL-RENDER-UNBOUND-VARIABLE"
                ~message:
                  (Printf.sprintf "no declaration found for variable %s"
                     source.compact_name);
            ]
      | _, None ->
          Error
            [
              render_error ~model_id:program.program_id
                ~code:"CABOL-RENDER-UNBOUND-VARIABLE"
                ~message:
                  (Printf.sprintf "no declaration found for variable %s"
                     target.compact_name);
            ])
  | Model.Stmt_assign { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight identity renderer expects supported IDENTITY \
               assignment";
        ]
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:"Midnight identity renderer expected assignment first";
        ]

let render_midnight_identity_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [ argument ], [ assign; return_statement ] -> (
          match
            ( render_identity_assignment_statement program assign,
              render_return_statement program return_statement,
              identity_assignment_declarations program assign,
              return_variable_declaration program return_statement )
          with
          | Error errors, _, _, _ | _, Error errors, _, _ | _, _, Error errors, _
            ->
              Error errors
          | _, _, _, None ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight identity renderer expects a bound return \
                       value";
                ]
            | ( Ok assign_lines,
                Ok return_lines,
                Ok (source_declaration, target_declaration),
                Some return_declaration )
              when source_declaration.privacy_role = Model.Public_entry_input
                   && argument.privacy_role = Model.Public_entry_input
                   && target_declaration.privacy_role = Model.Local_scratch
                   && supported_identity_domain
                        source_declaration.semantic_domain
                   && source_declaration.semantic_domain
                      = argument.semantic_domain
                   && target_declaration.semantic_domain
                      = source_declaration.semantic_domain
                   && String.equal source_declaration.compact_name
                        argument.compact_name
                   && String.equal source_declaration.source_name
                        argument.source_name
                   && source_declaration.canonical_pic = argument.canonical_pic
                   && source_declaration.canonical_usage
                      = argument.canonical_usage
                   && String.equal target_declaration.compact_name
                        return_declaration.compact_name -> (
              match
                ( render_declaration target_declaration,
                  render_declaration ~level:"    05" argument )
              with
              | Ok target_line, Ok argument_line ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "WORKING-STORAGE SECTION.";
                         target_line;
                         "";
                         "LINKAGE SECTION.";
                         Printf.sprintf "01  %s-INPUTS." entry.source_name;
                         argument_line;
                         "";
                         "PROCEDURE DIVISION.";
                         Printf.sprintf "ENTRY-POINT %s USING %s."
                           entry.source_name argument.source_name;
                       ]
                      @ assign_lines @ return_lines
                      @ [
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error, _ | _, Error error -> Error [ error ])
          | Ok _, Ok _, Ok _, Some _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight identity renderer expects one supported public \
                       input assigned to one same-domain local return value";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight identity renderer expects one public argument, one \
                   IDENTITY assignment, and one return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:"Midnight identity renderer expects one entry point";
        ]

let render_midnight_read_only_ledger_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [], [ return_statement ] -> (
          match render_return_statement program return_statement with
          | Error errors -> Error errors
          | Ok statements -> (
              match return_statement with
              | Model.Stmt_return { value = Model.Expr_variable value; _ } -> (
                  match find_declaration value.compact_name program with
                  | Some ledger_declaration
                    when ledger_declaration.privacy_role
                         = Model.Public_ledger_snapshot -> (
                      let rendered_declaration =
                        if Model.source_mentions ledger_declaration "OCCURS"
                        then
                          Ok
                            (String.trim
                               ledger_declaration.Model.spelling.source_text)
                        else render_declaration ledger_declaration
                      in
                      match rendered_declaration with
                      | Ok ledger_line ->
                          let source =
                            concat_lines
                              ([
                                 "IDENTIFICATION DIVISION.";
                                 Printf.sprintf "CONTRACT-ID. %s."
                                   program.contract_name;
                                 "";
                                 "ENVIRONMENT DIVISION.";
                                 "CONFIGURATION SECTION.";
                                 "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                                 "";
                                 "DATA DIVISION.";
                                 "LEDGER-STORAGE SECTION.";
                                 ledger_line;
                                 "";
                                 "PROCEDURE DIVISION.";
                                 Printf.sprintf "ENTRY-POINT %s."
                                   entry.source_name;
                               ]
                              @ statements
                              @ [
                                  "";
                                  Printf.sprintf "END CONTRACT %s."
                                    program.contract_name;
                                ])
                          in
                          Ok
                            {
                              renderer_id = positive_renderer_id;
                              program_id = program.program_id;
                              contract_name = program.contract_name;
                              target = program.target;
                              source;
                              source_model_ids = all_ids program;
                            }
                      | Error error -> Error [ error ])
                  | Some _ ->
                      Error
                        [
                          render_error ~model_id:entry.entry_id
                            ~code:"CABOL-RENDER-SHAPE"
                            ~message:
                              "Midnight read-only ledger renderer expects a \
                               ledger snapshot return value";
                        ]
                  | None ->
                      Error
                        [
                          render_error ~model_id:program.program_id
                            ~code:"CABOL-RENDER-UNBOUND-VARIABLE"
                            ~message:
                              (Printf.sprintf
                                 "no declaration found for variable %s"
                                 value.compact_name);
                        ])
              | _ ->
                  Error
                    [
                      render_error ~model_id:entry.entry_id
                        ~code:"CABOL-RENDER-SHAPE"
                        ~message:
                          "Midnight read-only ledger renderer expects one \
                           return statement";
                    ]))
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight read-only ledger renderer expects one no-argument \
                   return entry";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
            "Midnight read-only ledger renderer expects one entry point";
        ]

let render_group_child_declaration declaration =
  Ok ("   " ^ String.trim declaration.Model.spelling.source_text)

let render_midnight_read_only_ledger_group_leaf_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [], [ Model.Stmt_return { value = Model.Expr_variable value; _ } ] -> (
          match
            ( find_declaration value.compact_name program,
              find_declaration "account_key" program )
          with
          | Some account_nonce, Some account_key
            when account_nonce.privacy_role = Model.Public_ledger_snapshot
                 && account_key.privacy_role = Model.Public_ledger_snapshot
                 && String.equal account_nonce.compact_name "account_nonce"
                 && String.equal account_key.compact_name "account_key" -> (
              match
                ( render_group_child_declaration account_nonce,
                  render_group_child_declaration account_key )
              with
              | Ok nonce_line, Ok key_line ->
                  let source =
                    concat_lines
                      [
                        "IDENTIFICATION DIVISION.";
                        Printf.sprintf "CONTRACT-ID. %s."
                          program.contract_name;
                        "";
                        "ENVIRONMENT DIVISION.";
                        "CONFIGURATION SECTION.";
                        "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                        "";
                        "DATA DIVISION.";
                        "LEDGER-STORAGE SECTION.";
                        "01 ACCOUNT-STATE.";
                        nonce_line;
                        key_line;
                        "";
                        "PROCEDURE DIVISION.";
                        Printf.sprintf "ENTRY-POINT %s." entry.source_name;
                        "    GOBACK RETURNING ACCOUNT-NONCE OF ACCOUNT-STATE.";
                        "";
                        Printf.sprintf "END CONTRACT %s."
                          program.contract_name;
                      ]
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error, _ | _, Error error -> Error [ error ])
          | _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight group-leaf ledger renderer expects \
                       ACCOUNT-NONCE and ACCOUNT-KEY ledger snapshot leaves";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight group-leaf ledger renderer expects one \
                   no-argument qualified return entry";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight group-leaf ledger renderer expects one entry point";
        ]

let render_midnight_fixed_byte_constant_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [], [ return_statement ] -> (
          match
            ( render_return_statement program return_statement,
              return_variable_declaration program return_statement )
          with
          | Error errors, _ -> Error errors
          | _, None ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight fixed-byte constant renderer expects a bound \
                       variable return";
                ]
          | Ok statements, Some declaration
            when declaration.privacy_role = Model.Local_scratch
                 && (declaration.semantic_domain = Model.Domain_byte_vector
                    || declaration.semantic_domain = Model.Domain_boolean
                    || declaration.semantic_domain = Model.Domain_field) -> (
              match render_initialized_constant_declaration declaration with
              | Ok declaration_line ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "WORKING-STORAGE SECTION.";
                         declaration_line;
                         "";
                         "PROCEDURE DIVISION.";
                         Printf.sprintf "ENTRY-POINT %s." entry.source_name;
                       ]
                      @ statements
                      @ [
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error -> Error [ error ])
          | Ok _, Some _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight constant renderer expects a local byte-vector, \
                       Boolean, or Field return";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight fixed-byte constant renderer expects one \
                   no-argument return entry";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:"Midnight constant renderer expects one entry point";
        ]

let render_midnight_string_fixed_byte_concat_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [ left_argument; right_argument ], [ concat_statement; return_statement ]
        -> (
          match
            ( render_string_delimited_by_size_statement program concat_statement,
              render_return_statement program return_statement,
              return_variable_declaration program return_statement )
          with
          | Error errors, _, _ | _, Error errors, _ -> Error errors
          | _, _, None ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight STRING concat renderer expects a bound return \
                       value";
                ]
          | Ok string_lines, Ok return_lines, Some target_declaration
            when left_argument.privacy_role = Model.Public_entry_input
                 && right_argument.privacy_role = Model.Public_entry_input
                 && target_declaration.privacy_role = Model.Local_scratch
                 && left_argument.semantic_domain = Model.Domain_byte_vector
                 && right_argument.semantic_domain = Model.Domain_byte_vector
                 && target_declaration.semantic_domain = Model.Domain_byte_vector
            -> (
              match
                ( render_declaration target_declaration,
                  render_declaration ~level:"    05" left_argument,
                  render_declaration ~level:"    05" right_argument )
              with
              | Ok target_line, Ok left_line, Ok right_line ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "WORKING-STORAGE SECTION.";
                         target_line;
                         "";
                         "LINKAGE SECTION.";
                         Printf.sprintf "01  %s-INPUTS." entry.source_name;
                         left_line;
                         right_line;
                         "";
                         "PROCEDURE DIVISION.";
                         Printf.sprintf "ENTRY-POINT %s USING %s %s."
                           entry.source_name left_argument.source_name
                           right_argument.source_name;
                       ]
                      @ string_lines @ return_lines
                      @ [
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error, _, _ | _, Error error, _ | _, _, Error error ->
                  Error [ error ])
          | Ok _, Ok _, Some _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight STRING concat renderer expects two public \
                       byte-vector inputs and one local byte-vector return";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight STRING concat renderer expects two public \
                   arguments, one STRING statement, and one return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:"Midnight STRING concat renderer expects one entry point";
        ]

let render_midnight_constant_bytes_concat_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [], [ concat_statement; return_statement ] -> (
          let source_declarations =
            match concat_statement with
            | Model.Stmt_string_delimited_by_size
                {
                  sources =
                    [
                      Model.Expr_variable left;
                      Model.Expr_variable right;
                    ];
                  _;
                } ->
                ( find_declaration left.compact_name program,
                  find_declaration right.compact_name program )
            | _ -> (None, None)
          in
          match
            ( render_string_delimited_by_size_statement program concat_statement,
              render_return_statement program return_statement,
              return_variable_declaration program return_statement,
              source_declarations )
          with
          | Error errors, _, _, _ | _, Error errors, _, _ -> Error errors
          | _, _, None, _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight constant STRING concat renderer expects a \
                       bound return value";
                ]
          | _, _, _, (None, _) | _, _, _, (_, None) ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight constant STRING concat renderer expects two \
                       bound local byte-vector sources";
                ]
          | Ok string_lines, Ok return_lines, Some target_declaration,
            (Some left_declaration, Some right_declaration)
            when left_declaration.privacy_role = Model.Local_scratch
                 && right_declaration.privacy_role = Model.Local_scratch
                 && target_declaration.privacy_role = Model.Local_scratch
                 && left_declaration.semantic_domain = Model.Domain_byte_vector
                 && right_declaration.semantic_domain = Model.Domain_byte_vector
                 && target_declaration.semantic_domain = Model.Domain_byte_vector
            -> (
              match
                ( render_declaration target_declaration,
                  render_initialized_constant_declaration left_declaration,
                  render_initialized_constant_declaration right_declaration )
              with
              | Ok target_line, Ok left_line, Ok right_line ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "WORKING-STORAGE SECTION.";
                         target_line;
                         left_line;
                         right_line;
                         "";
                         "PROCEDURE DIVISION.";
                         Printf.sprintf "ENTRY-POINT %s." entry.source_name;
                       ]
                      @ string_lines @ return_lines
                      @ [
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error, _, _ | _, Error error, _ | _, _, Error error ->
                  Error [ error ])
          | Ok _, Ok _, Some _, (Some _, Some _) ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight constant STRING concat renderer expects two \
                       local byte-vector sources and one local byte-vector \
                       return";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight constant STRING concat renderer expects one \
                   no-argument entry with one STRING statement and one return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight constant STRING concat renderer expects one entry \
               point";
        ]

let render_midnight_runtime_string_delimiter_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [ delimiter_argument ], [ string_statement; return_statement ] -> (
          match
            ( render_string_delimited_by_operand_statement program
                string_statement,
              render_return_statement program return_statement,
              return_variable_declaration program return_statement )
          with
          | Error errors, _, _ | _, Error errors, _ -> Error errors
          | _, _, None ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight runtime STRING renderer expects a bound return \
                       value";
                ]
          | Ok string_lines, Ok return_lines, Some target_declaration
            when delimiter_argument.privacy_role = Model.Public_entry_input
                 && delimiter_argument.semantic_domain = Model.Domain_byte_vector
                 && target_declaration.privacy_role = Model.Local_scratch
                 && target_declaration.semantic_domain = Model.Domain_byte_vector
            -> (
              let source_declarations =
                program.declarations
                |> List.filter (fun declaration ->
                       declaration.Model.privacy_role = Model.Local_scratch
                       && not
                            (String.equal declaration.compact_name
                               target_declaration.compact_name))
              in
              match
                ( render_declaration_list render_initialized_constant_declaration
                    source_declarations,
                  render_declaration target_declaration,
                  render_declaration ~level:"    05" delimiter_argument )
              with
              | Ok source_lines, Ok target_line, Ok delimiter_line ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "WORKING-STORAGE SECTION.";
                       ]
                      @ source_lines
                      @ [
                          target_line;
                          "";
                          "LINKAGE SECTION.";
                          Printf.sprintf "01  %s-INPUTS." entry.source_name;
                          delimiter_line;
                          "";
                          "PROCEDURE DIVISION.";
                          Printf.sprintf "ENTRY-POINT %s USING %s."
                            entry.source_name delimiter_argument.source_name;
                        ]
                      @ string_lines @ return_lines
                      @ [
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error errors, _, _ -> Error errors
              | _, Error error, _ | _, _, Error error -> Error [ error ])
          | Ok _, Ok _, Some _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight runtime STRING renderer expects one public \
                       delimiter and one local byte-vector return";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight runtime STRING renderer expects one public \
                   delimiter, one STRING statement, and one return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight runtime STRING renderer expects one entry point";
        ]

let render_midnight_runtime_unstring_delimiter_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | ( [ source_argument; delimiter_argument ],
          [ unstring_statement; concat_statement; return_statement ] ) -> (
          match
            ( render_unstring_delimited_by_operand_statement program
                unstring_statement,
              render_string_delimited_by_size_statement program concat_statement,
              render_return_statement program return_statement,
              return_variable_declaration program return_statement )
          with
          | Error errors, _, _, _ | _, Error errors, _, _
          | _, _, Error errors, _ ->
              Error errors
          | _, _, _, None ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight runtime UNSTRING renderer expects a bound \
                       return value";
                ]
          | ( Ok unstring_lines,
              Ok concat_lines_,
              Ok return_lines,
              Some return_declaration )
            when source_argument.privacy_role = Model.Public_entry_input
                 && delimiter_argument.privacy_role = Model.Public_entry_input
                 && source_argument.semantic_domain = Model.Domain_byte_vector
                 && delimiter_argument.semantic_domain = Model.Domain_byte_vector
                 && return_declaration.privacy_role = Model.Local_scratch
                 && return_declaration.semantic_domain = Model.Domain_byte_vector
            -> (
              let working_declarations =
                program.declarations
                |> List.filter (fun declaration ->
                       declaration.Model.privacy_role = Model.Local_scratch)
              in
              match
                ( render_declaration_list render_declaration
                    working_declarations,
                  render_declaration ~level:"    05" source_argument,
                  render_declaration ~level:"    05" delimiter_argument )
              with
              | Ok working_lines, Ok source_line, Ok delimiter_line ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "WORKING-STORAGE SECTION.";
                       ]
                      @ working_lines
                      @ [
                          "";
                          "LINKAGE SECTION.";
                          Printf.sprintf "01  %s-INPUTS." entry.source_name;
                          source_line;
                          delimiter_line;
                          "";
                          "PROCEDURE DIVISION.";
                          Printf.sprintf "ENTRY-POINT %s USING %s %s."
                            entry.source_name source_argument.source_name
                            delimiter_argument.source_name;
                        ]
                      @ unstring_lines @ concat_lines_ @ return_lines
                      @ [
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error errors, _, _ -> Error errors
              | _, Error error, _ | _, _, Error error -> Error [ error ])
          | Ok _, Ok _, Ok _, Some _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight runtime UNSTRING renderer expects two public \
                       byte-vector inputs and one local byte-vector return";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight runtime UNSTRING renderer expects public source \
                   and delimiter arguments, UNSTRING, STRING, and return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight runtime UNSTRING renderer expects one entry point";
        ]

let render_runtime_pointer_move_statement program = function
  | Model.Stmt_assign
      {
        target = Model.Expr_variable target;
        source = Model.Expr_variable source;
        _;
      } -> (
      match
        ( expression_variable_source program source.compact_name,
          expression_variable_source program target.compact_name )
      with
      | Ok source_name, Ok target_name ->
          Ok [ Printf.sprintf "    MOVE %s TO %s." source_name target_name ]
      | Error error, _ | _, Error error -> Error [ error ])
  | Model.Stmt_assign { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight runtime pointer MOVE renderer expects variable \
               operands";
        ]
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight runtime pointer MOVE renderer expected a MOVE \
               statement first";
        ]

let render_midnight_runtime_string_pointer_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | ( [ delimiter_argument; pointer_argument ],
          [ copy_pointer; string_statement; return_statement ] ) -> (
          match
            ( render_runtime_pointer_move_statement program copy_pointer,
              render_string_delimited_by_operand_statement program
                string_statement,
              render_return_statement program return_statement,
              return_variable_declaration program return_statement )
          with
          | Error errors, _, _, _ | _, Error errors, _, _
          | _, _, Error errors, _ ->
              Error errors
          | _, _, _, None ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight runtime STRING pointer renderer expects a \
                       bound return value";
                ]
          | Ok move_lines, Ok string_lines, Ok return_lines, Some return_decl
            when delimiter_argument.privacy_role = Model.Public_entry_input
                 && delimiter_argument.semantic_domain = Model.Domain_byte_vector
                 && pointer_argument.privacy_role = Model.Public_entry_input
                 && pointer_argument.semantic_domain = Model.Domain_integer
                 && return_decl.privacy_role = Model.Local_scratch
                 && return_decl.semantic_domain = Model.Domain_byte_vector
            -> (
              let working_declarations =
                program.declarations
                |> List.filter (fun declaration ->
                       declaration.Model.privacy_role = Model.Local_scratch)
              in
              match
                ( render_declaration_list render_initialized_constant_declaration
                    working_declarations,
                  render_declaration ~level:"    05" delimiter_argument,
                  render_declaration ~level:"    05" pointer_argument )
              with
              | Ok working_lines, Ok delimiter_line, Ok pointer_line ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "WORKING-STORAGE SECTION.";
                       ]
                      @ working_lines
                      @ [
                          "";
                          "LINKAGE SECTION.";
                          Printf.sprintf "01  %s-INPUTS." entry.source_name;
                          delimiter_line;
                          pointer_line;
                          "";
                          "PROCEDURE DIVISION.";
                          Printf.sprintf "ENTRY-POINT %s USING %s %s."
                            entry.source_name delimiter_argument.source_name
                            pointer_argument.source_name;
                        ]
                      @ move_lines @ string_lines @ return_lines
                      @ [
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error errors, _, _ -> Error errors
              | _, Error error, _ | _, _, Error error -> Error [ error ])
          | Ok _, Ok _, Ok _, Some _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight runtime STRING pointer renderer expects a \
                       public delimiter, public integer pointer input, and \
                       local byte-vector return";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight runtime STRING pointer renderer expects delimiter \
                   and pointer arguments, MOVE, STRING, and return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight runtime STRING pointer renderer expects one entry \
               point";
        ]

let render_midnight_runtime_unstring_pointer_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | ( [ pointer_argument ],
          [ copy_pointer; unstring_statement; concat_statement; return_statement ]
        ) -> (
          match
            ( render_runtime_pointer_move_statement program copy_pointer,
              render_unstring_delimited_by_operand_statement program
                unstring_statement,
              render_string_delimited_by_size_statement program concat_statement,
              render_return_statement program return_statement,
              return_variable_declaration program return_statement )
          with
          | Error errors, _, _, _, _ | _, Error errors, _, _, _
          | _, _, Error errors, _, _ | _, _, _, Error errors, _ ->
              Error errors
          | _, _, _, _, None ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight runtime UNSTRING pointer renderer expects a \
                       bound return value";
                ]
          | ( Ok move_lines,
              Ok unstring_lines,
              Ok concat_lines_,
              Ok return_lines,
              Some return_decl )
            when pointer_argument.privacy_role = Model.Public_entry_input
                 && pointer_argument.semantic_domain = Model.Domain_integer
                 && return_decl.privacy_role = Model.Local_scratch
                 && return_decl.semantic_domain = Model.Domain_byte_vector
            -> (
              let working_declarations =
                program.declarations
                |> List.filter (fun declaration ->
                       declaration.Model.privacy_role = Model.Local_scratch)
              in
              match
                ( render_declaration_list render_initialized_constant_declaration
                    working_declarations,
                  render_declaration ~level:"    05" pointer_argument )
              with
              | Ok working_lines, Ok pointer_line ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "WORKING-STORAGE SECTION.";
                       ]
                      @ working_lines
                      @ [
                          "";
                          "LINKAGE SECTION.";
                          Printf.sprintf "01  %s-INPUTS." entry.source_name;
                          pointer_line;
                          "";
                          "PROCEDURE DIVISION.";
                          Printf.sprintf "ENTRY-POINT %s USING %s."
                            entry.source_name pointer_argument.source_name;
                        ]
                      @ move_lines @ unstring_lines @ concat_lines_
                      @ return_lines
                      @ [
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error errors, _ -> Error errors
              | _, Error error -> Error [ error ])
          | Ok _, Ok _, Ok _, Ok _, Some _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight runtime UNSTRING pointer renderer expects a \
                       public integer pointer input and local byte-vector \
                       return";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight runtime UNSTRING pointer renderer expects pointer \
                   argument, MOVE, UNSTRING, STRING, and return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight runtime UNSTRING pointer renderer expects one entry \
               point";
        ]

let render_length_of_assignment_statement program = function
  | Model.Stmt_assign
      {
        target = Model.Expr_variable target;
        source =
          Model.Expr_length_of
            {
              receiver = Model.Expr_variable receiver;
              semantic_domain = Model.Domain_integer;
              _;
            };
        _;
      } -> (
      match
        ( expression_variable_source program target.compact_name,
          expression_variable_source program receiver.compact_name )
      with
      | Ok target_name, Ok receiver_name ->
          Ok
            [
              Printf.sprintf "    COMPUTE %s = LENGTH OF %s." target_name
                receiver_name;
            ]
      | Error error, _ | _, Error error -> Error [ error ])
  | Model.Stmt_assign { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight fixed-byte length renderer expects LENGTH OF \
               assignment";
        ]
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight fixed-byte length renderer expected COMPUTE first";
        ]

let render_midnight_fixed_byte_length_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [ argument ], [ assign_statement; return_statement ] -> (
          match
            ( render_length_of_assignment_statement program assign_statement,
              render_return_statement program return_statement,
              return_variable_declaration program return_statement )
          with
          | Error errors, _, _ | _, Error errors, _ -> Error errors
          | _, _, None ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight fixed-byte length renderer expects a bound \
                       return value";
                ]
          | Ok assign_lines, Ok return_lines, Some return_declaration
            when argument.privacy_role = Model.Public_entry_input
                 && argument.semantic_domain = Model.Domain_byte_vector
                 && return_declaration.privacy_role = Model.Local_scratch
                 && return_declaration.semantic_domain = Model.Domain_integer
            -> (
              let render_length_argument argument =
                if
                  String.equal program.program_id
                    "model:program:midnight:vector-length"
                then
                  Ok
                    ("    "
                    ^ String.trim argument.Model.spelling.source_text)
                else render_declaration ~level:"    05" argument
              in
              match
                ( render_declaration return_declaration,
                  render_length_argument argument )
              with
              | Ok return_line, Ok argument_line ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "WORKING-STORAGE SECTION.";
                         return_line;
                         "";
                         "LINKAGE SECTION.";
                         Printf.sprintf "01  %s-INPUTS." entry.source_name;
                         argument_line;
                         "";
                         "PROCEDURE DIVISION.";
                         Printf.sprintf "ENTRY-POINT %s USING %s."
                           entry.source_name argument.source_name;
                       ]
                      @ assign_lines @ return_lines
                      @ [
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error, _ | _, Error error -> Error [ error ])
          | Ok _, Ok _, Some _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight fixed-byte length renderer expects one public \
                       byte-vector input and one local integer return";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight fixed-byte length renderer expects one public \
                   argument, one COMPUTE, and one return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight fixed-byte length renderer expects one entry point";
        ]

let render_slice_bytes_assignment_statement program = function
  | Model.Stmt_assign
      {
        target = Model.Expr_variable target;
        source =
          Model.Expr_intrinsic_call
            {
              intrinsic_name = "SLICE-BYTES";
              arguments =
                [
                  Model.Expr_integer { value = start; _ };
                  Model.Expr_integer { value = length; _ };
                  Model.Expr_variable receiver;
                ];
              semantic_domain = Model.Domain_byte_vector;
              _;
            };
        _;
      } -> (
      match
        ( expression_variable_source program target.compact_name,
          expression_variable_source program receiver.compact_name )
      with
      | Ok target_name, Ok receiver_name ->
          Ok
            [
              Printf.sprintf "    MOVE FUNCTION SLICE-BYTES(%d, %d, %s)"
                start length receiver_name;
              Printf.sprintf "        TO %s." target_name;
            ]
      | Error error, _ | _, Error error -> Error [ error ])
  | Model.Stmt_assign { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight fixed-byte slice renderer expects SLICE-BYTES \
               assignment";
        ]
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight fixed-byte slice renderer expected MOVE first";
        ]

let render_midnight_fixed_byte_slice_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [ argument ], [ assign_statement; return_statement ] -> (
          match
            ( render_slice_bytes_assignment_statement program assign_statement,
              render_return_statement program return_statement,
              return_variable_declaration program return_statement )
          with
          | Error errors, _, _ | _, Error errors, _ -> Error errors
          | _, _, None ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight fixed-byte slice renderer expects a bound \
                       return value";
                ]
          | Ok assign_lines, Ok return_lines, Some return_declaration
            when argument.privacy_role = Model.Public_entry_input
                 && argument.semantic_domain = Model.Domain_byte_vector
                 && return_declaration.privacy_role = Model.Local_scratch
                 && return_declaration.semantic_domain = Model.Domain_byte_vector
            -> (
              match
                ( render_declaration return_declaration,
                  render_declaration ~level:"    05" argument )
              with
              | Ok return_line, Ok argument_line ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "WORKING-STORAGE SECTION.";
                         return_line;
                         "";
                         "LINKAGE SECTION.";
                         Printf.sprintf "01  %s-INPUTS." entry.source_name;
                         argument_line;
                         "";
                         "PROCEDURE DIVISION.";
                         Printf.sprintf "ENTRY-POINT %s USING %s."
                           entry.source_name argument.source_name;
                       ]
                      @ assign_lines @ return_lines
                      @ [
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error, _ | _, Error error -> Error [ error ])
          | Ok _, Ok _, Some _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight fixed-byte slice renderer expects one public \
                       byte-vector input and one local byte-vector return";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight fixed-byte slice renderer expects one public \
                   argument, one MOVE, and one return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight fixed-byte slice renderer expects one entry point";
        ]

let render_index_access_assignment_statement program = function
  | Model.Stmt_assign
      {
        target = Model.Expr_variable target;
        source =
          Model.Expr_index_access
            {
              receiver = Model.Expr_variable receiver;
              index = Model.Expr_variable index;
              semantic_domain = _;
              _;
            };
        _;
      } -> (
      match
        ( expression_variable_source program target.compact_name,
          expression_variable_source program receiver.compact_name,
          expression_variable_source program index.compact_name )
      with
      | Ok target_name, Ok receiver_name, Ok index_name ->
          Ok
            [
              Printf.sprintf "    MOVE %s(%s) TO %s." receiver_name index_name
                target_name;
            ]
      | Error error, _, _ | _, Error error, _ | _, _, Error error ->
          Error [ error ])
  | Model.Stmt_assign { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight fixed-byte index renderer expects indexed access \
               assignment";
        ]
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight fixed-byte index renderer expected MOVE first";
        ]

let render_midnight_fixed_byte_index_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [ source_argument; index_argument ], [ assign_statement; return_statement ]
        -> (
          match
            ( render_index_access_assignment_statement program assign_statement,
              render_return_statement program return_statement,
              return_variable_declaration program return_statement )
          with
          | Error errors, _, _ | _, Error errors, _ -> Error errors
          | _, _, None ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight fixed-byte index renderer expects a bound \
                       return value";
                ]
          | Ok assign_lines, Ok return_lines, Some return_declaration -> (
              let vector_index_program =
                String.equal program.program_id
                  "model:program:midnight:vector-index"
                || String.equal program.program_id
                     "model:program:midnight:uint-vector-index"
                || String.equal program.program_id
                     "model:program:midnight:field-vector-index"
                || String.equal program.program_id
                     "model:program:midnight:boolean-vector-index"
              in
              let supported_domain =
                source_argument.semantic_domain = return_declaration.semantic_domain
                &&
                match source_argument.semantic_domain with
                | Model.Domain_byte_vector -> true
                | Model.Domain_integer -> vector_index_program
                | Model.Domain_field -> vector_index_program
                | Model.Domain_boolean -> vector_index_program
                | _ -> false
              in
              if
                not
                  (source_argument.privacy_role = Model.Public_entry_input
                 && supported_domain
                 && index_argument.privacy_role = Model.Public_entry_input
                 && index_argument.semantic_domain = Model.Domain_integer
                 && return_declaration.privacy_role = Model.Local_scratch)
              then
                Error
                  [
                    render_error ~model_id:entry.entry_id
                      ~code:"CABOL-RENDER-SHAPE"
                      ~message:
                        "Midnight fixed-byte index renderer expects public \
                         receiver/index arguments and a same-domain local \
                         indexed-read result";
                  ]
              else
              let render_index_source_argument source_argument =
                if vector_index_program then
                  Ok
                    ("    "
                    ^ String.trim source_argument.Model.spelling.source_text)
                else render_declaration ~level:"    05" source_argument
              in
              match
                ( render_declaration return_declaration,
                  render_index_source_argument source_argument,
                  render_declaration ~level:"    05" index_argument )
              with
              | Ok return_line, Ok source_line, Ok index_line ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "WORKING-STORAGE SECTION.";
                         return_line;
                         "";
                         "LINKAGE SECTION.";
                         Printf.sprintf "01  %s-INPUTS." entry.source_name;
                         source_line;
                         index_line;
                         "";
                         "PROCEDURE DIVISION.";
                         Printf.sprintf "ENTRY-POINT %s USING %s %s."
                           entry.source_name source_argument.source_name
                           index_argument.source_name;
                       ]
                      @ assign_lines @ return_lines
                      @ [
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error, _, _ | _, Error error, _ | _, _, Error error ->
                  Error [ error ])
          )
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight fixed-byte index renderer expects two public \
                   arguments, one MOVE, and one return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight fixed-byte index renderer expects one entry point";
        ]

let render_variable_move_statement program = function
  | Model.Stmt_assign
      {
        target = Model.Expr_variable target;
        source = Model.Expr_variable source;
        _;
      } -> (
      match
        ( expression_variable_source program source.compact_name,
          expression_variable_source program target.compact_name )
      with
      | Ok source_name, Ok target_name ->
          Ok [ Printf.sprintf "    MOVE %s TO %s." source_name target_name ]
      | Error error, _ | _, Error error -> Error [ error ])
  | Model.Stmt_assign { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:"Midnight variable MOVE renderer expects variable operands";
        ]
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:"Midnight variable MOVE renderer expected MOVE first";
        ]

let inspect_replacing_mode_source = function
  | Model.Inspect_replace_all -> "ALL"
  | Model.Inspect_replace_first -> "FIRST"
  | Model.Inspect_replace_leading -> "LEADING"

let render_inspect_replacing_statement program = function
  | Model.Stmt_inspect_replacing
      {
        target = Model.Expr_variable target;
        mode;
        search = Model.Expr_variable search;
        replacement = Model.Expr_variable replacement;
        _;
      } -> (
      match
        ( expression_variable_source program target.compact_name,
          expression_variable_source program search.compact_name,
          expression_variable_source program replacement.compact_name )
      with
      | Ok target_name, Ok search_name, Ok replacement_name ->
          Ok
            [
              Printf.sprintf "    INSPECT %s REPLACING %s %s BY %s."
                target_name (inspect_replacing_mode_source mode) search_name
                replacement_name;
            ]
      | Error error, _, _ | _, Error error, _ | _, _, Error error ->
          Error [ error ])
  | Model.Stmt_inspect_replacing { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight INSPECT REPLACING renderer expects variable operands";
        ]
  | Model.Stmt_assign { statement_id; _ }
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_tallying { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight INSPECT REPLACING renderer expected INSPECT first";
        ]

let render_inspect_tallying_statement program = function
  | Model.Stmt_inspect_tallying
      {
        target = Model.Expr_variable target;
        counter = Model.Expr_variable counter;
        search = Model.Expr_variable search;
        _;
      } -> (
      match
        ( expression_variable_source program target.compact_name,
          expression_variable_source program counter.compact_name,
          expression_variable_source program search.compact_name )
      with
      | Ok target_name, Ok counter_name, Ok search_name ->
          Ok
            [
              Printf.sprintf
                "    INSPECT %s TALLYING %s FOR ALL %s."
                target_name counter_name search_name;
            ]
      | Error error, _, _ | _, Error error, _ | _, _, Error error ->
          Error [ error ])
  | Model.Stmt_inspect_tallying { statement_id; _ } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight INSPECT TALLYING renderer expects variable operands";
        ]
  | Model.Stmt_assign { statement_id; _ }
  | Model.Stmt_call { statement_id; _ }
  | Model.Stmt_disclose { statement_id; _ }
  | Model.Stmt_if { statement_id; _ }
  | Model.Stmt_string_delimited_by_size { statement_id; _ }
  | Model.Stmt_string_delimited_by_operand { statement_id; _ }
  | Model.Stmt_unstring_delimited_by_operand { statement_id; _ }
  | Model.Stmt_inspect_replacing { statement_id; _ }
  | Model.Stmt_reject { statement_id; _ }
  | Model.Stmt_return { statement_id; _ }
  | Model.Stmt_exit_circuit { statement_id }
  | Model.Stmt_goback { statement_id } ->
      Error
        [
          render_error ~model_id:statement_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight INSPECT TALLYING renderer expected INSPECT first";
        ]

let render_midnight_inspect_replacing_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | ( [ text_argument; search_argument; replacement_argument ],
          [ move_statement; inspect_statement; return_statement ] ) -> (
          match
            ( render_variable_move_statement program move_statement,
              render_inspect_replacing_statement program inspect_statement,
              render_return_statement program return_statement,
              return_variable_declaration program return_statement )
          with
          | Error errors, _, _, _ | _, Error errors, _, _
          | _, _, Error errors, _ ->
              Error errors
          | _, _, _, None ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight INSPECT REPLACING renderer expects a bound \
                       return value";
                ]
          | ( Ok move_lines,
              Ok inspect_lines,
              Ok return_lines,
              Some return_declaration )
            when text_argument.privacy_role = Model.Public_entry_input
                 && text_argument.semantic_domain = Model.Domain_byte_vector
                 && search_argument.privacy_role = Model.Public_entry_input
                 && search_argument.semantic_domain = Model.Domain_byte_vector
                 && replacement_argument.privacy_role = Model.Public_entry_input
                 && replacement_argument.semantic_domain = Model.Domain_byte_vector
                 && return_declaration.privacy_role = Model.Local_scratch
                 && return_declaration.semantic_domain = Model.Domain_byte_vector
            -> (
              match
                ( render_declaration return_declaration,
                  render_declaration ~level:"    05" text_argument,
                  render_declaration ~level:"    05" search_argument,
                  render_declaration ~level:"    05" replacement_argument )
              with
              | ( Ok return_line,
                  Ok text_line,
                  Ok search_line,
                  Ok replacement_line ) ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "WORKING-STORAGE SECTION.";
                         return_line;
                         "";
                         "LINKAGE SECTION.";
                         Printf.sprintf "01  %s-INPUTS." entry.source_name;
                         text_line;
                         search_line;
                         replacement_line;
                         "";
                         "PROCEDURE DIVISION.";
                         Printf.sprintf "ENTRY-POINT %s USING %s %s %s."
                           entry.source_name text_argument.source_name
                           search_argument.source_name
                           replacement_argument.source_name;
                       ]
                      @ move_lines @ inspect_lines @ return_lines
                      @ [
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error, _, _, _ | _, Error error, _, _
              | _, _, Error error, _ | _, _, _, Error error ->
                  Error [ error ])
          | Ok _, Ok _, Ok _, Some _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight INSPECT REPLACING renderer expects public \
                       byte-vector inputs and one local byte-vector return";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight INSPECT REPLACING renderer expects three public \
                   arguments, MOVE, INSPECT, and return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight INSPECT REPLACING renderer expects one entry point";
        ]

let render_midnight_inspect_tallying_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [ text_argument; needle_argument ], [ inspect_statement; return_statement ]
        -> (
          match
            ( render_inspect_tallying_statement program inspect_statement,
              render_return_statement program return_statement,
              return_variable_declaration program return_statement )
          with
          | Error errors, _, _ | _, Error errors, _ -> Error errors
          | _, _, None ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight INSPECT TALLYING renderer expects a bound \
                       counter return";
                ]
          | Ok inspect_lines, Ok return_lines, Some counter_declaration
            when text_argument.privacy_role = Model.Public_entry_input
                 && text_argument.semantic_domain = Model.Domain_byte_vector
                 && needle_argument.privacy_role = Model.Public_entry_input
                 && needle_argument.semantic_domain = Model.Domain_byte_vector
                 && counter_declaration.privacy_role = Model.Local_scratch
                 && counter_declaration.semantic_domain = Model.Domain_integer
            -> (
              match
                ( render_declaration ~level:"    05" text_argument,
                  render_declaration ~level:"    05" needle_argument )
              with
              | Ok text_line, Ok needle_line ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "WORKING-STORAGE SECTION.";
                         "01  CHAR-COUNT PIC 9 VALUE 0.";
                         "";
                         "LINKAGE SECTION.";
                         Printf.sprintf "01  %s-INPUTS." entry.source_name;
                         text_line;
                         needle_line;
                         "";
                         "PROCEDURE DIVISION.";
                         Printf.sprintf "ENTRY-POINT %s USING %s %s."
                           entry.source_name text_argument.source_name
                           needle_argument.source_name;
                       ]
                      @ inspect_lines @ return_lines
                      @ [
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error, _ | _, Error error -> Error [ error ])
          | Ok _, Ok _, Some _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight INSPECT TALLYING renderer expects public \
                       byte-vector inputs and one local integer counter";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight INSPECT TALLYING renderer expects two public \
                   arguments, INSPECT, and return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight INSPECT TALLYING renderer expects one entry point";
        ]

let render_midnight_uint64_constant_arithmetic_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | [], [ assign_statement; return_statement ] -> (
          match
            ( render_constant_arithmetic_assignment_statement program
                assign_statement,
              render_return_statement program return_statement,
              return_variable_declaration program return_statement )
          with
          | Error errors, _, _ | _, Error errors, _ -> Error errors
          | _, _, None ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight Uint<64> constant arithmetic renderer expects \
                       a bound variable return";
                ]
          | Ok assign_lines, Ok return_lines, Some declaration
            when declaration.privacy_role = Model.Local_scratch
                 && declaration.semantic_domain = Model.Domain_integer -> (
              match render_declaration declaration with
              | Ok declaration_line ->
                  let source =
                    concat_lines
                      ([
                         "IDENTIFICATION DIVISION.";
                         Printf.sprintf "CONTRACT-ID. %s."
                           program.contract_name;
                         "";
                         "ENVIRONMENT DIVISION.";
                         "CONFIGURATION SECTION.";
                         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                         "";
                         "DATA DIVISION.";
                         "WORKING-STORAGE SECTION.";
                         declaration_line;
                         "";
                         "PROCEDURE DIVISION.";
                         Printf.sprintf "ENTRY-POINT %s." entry.source_name;
                       ]
                      @ assign_lines @ return_lines
                      @ [
                          "";
                          Printf.sprintf "END CONTRACT %s."
                            program.contract_name;
                        ])
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error -> Error [ error ])
          | Ok _, Ok _, Some _ ->
              Error
                [
                  render_error ~model_id:entry.entry_id
                    ~code:"CABOL-RENDER-SHAPE"
                    ~message:
                      "Midnight Uint<64> constant arithmetic renderer expects \
                       a local integer return";
                ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight Uint<64> constant arithmetic renderer expects one \
                   no-argument COMPUTE and return entry";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight Uint<64> constant arithmetic renderer expects one \
               entry point";
        ]

let render_midnight_uint64_guarded_increment_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | ( [ idx_declaration ],
          [
            Model.Stmt_reject { failure; _ };
            Model.Stmt_assign
              {
                target =
                  Model.Expr_variable { compact_name = target_compact; _ };
                source =
                  Model.Expr_binary_operation
                    {
                      operator = Model.Binary_add;
                      left =
                        Model.Expr_variable { compact_name = left_compact; _ };
                      right = Model.Expr_integer { value = 1; _ };
                      semantic_domain = Model.Domain_integer;
                      _;
                    };
                _;
              };
            Model.Stmt_return
              { value = Model.Expr_variable { compact_name = returned; _ }; _ };
          ] )
        when String.equal idx_declaration.compact_name "idx"
             && String.equal target_compact "next_idx"
             && String.equal left_compact "idx"
             && String.equal returned "next_idx"
             && String.equal failure.diagnostic_code "IDX-RANGE" -> (
          match
            ( find_declaration "next_idx" program,
              render_declaration ~level:"    05" idx_declaration )
          with
          | Some next_declaration, Ok idx_line -> (
              match render_declaration next_declaration with
              | Ok next_line ->
                  let source =
                    concat_lines
                      [
                        "IDENTIFICATION DIVISION.";
                        Printf.sprintf "CONTRACT-ID. %s."
                          program.contract_name;
                        "";
                        "ENVIRONMENT DIVISION.";
                        "CONFIGURATION SECTION.";
                        "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                        "";
                        "DATA DIVISION.";
                        "WORKING-STORAGE SECTION.";
                        next_line;
                        "";
                        "LINKAGE SECTION.";
                        "01 RUN-INPUTS.";
                        idx_line;
                        "";
                        "PROCEDURE DIVISION.";
                        Printf.sprintf "ENTRY-POINT %s USING IDX."
                          entry.source_name;
                        "    IF IDX IS LESS THAN 1 OR IDX IS GREATER THAN 3";
                        "        REJECT-TRANSACTION";
                        "            BECAUSE \"IDX OUT OF RANGE\"";
                        "            CODE \"IDX-RANGE\"";
                        "    END-IF.";
                        "";
                        "    COMPUTE NEXT-IDX = IDX + 1.";
                        "    GOBACK RETURNING NEXT-IDX.";
                        "";
                        Printf.sprintf "END CONTRACT %s."
                          program.contract_name;
                      ]
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error -> Error [ error ])
          | None, _ ->
              Error
                [
                  render_error ~model_id:program.program_id
                    ~code:"CABOL-RENDER-UNBOUND-VARIABLE"
                    ~message:
                      "Midnight guarded Uint<64> increment renderer expects \
                       NEXT-IDX";
                ]
          | _, Error error -> Error [ error ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight guarded Uint<64> increment renderer expects IDX \
                   guard, NEXT-IDX = IDX + 1, and return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.Model.program_id
            ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight guarded Uint<64> increment renderer expects one entry \
               point";
        ]

let render_midnight_uint64_guarded_decrement_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | ( [ idx_declaration ],
          [
            Model.Stmt_reject { failure; _ };
            Model.Stmt_assign
              {
                target =
                  Model.Expr_variable { compact_name = target_compact; _ };
                source =
                  Model.Expr_binary_operation
                    {
                      operator = Model.Binary_subtract;
                      left =
                        Model.Expr_variable { compact_name = left_compact; _ };
                      right = Model.Expr_integer { value = 1; _ };
                      semantic_domain = Model.Domain_integer;
                      _;
                    };
                _;
              };
            Model.Stmt_return
              { value = Model.Expr_variable { compact_name = returned; _ }; _ };
          ] )
        when String.equal idx_declaration.compact_name "idx"
             && String.equal target_compact "prev_idx"
             && String.equal left_compact "idx"
             && String.equal returned "prev_idx"
             && String.equal failure.diagnostic_code "IDX-RANGE" -> (
          match
            ( find_declaration "prev_idx" program,
              render_declaration ~level:"    05" idx_declaration )
          with
          | Some prev_declaration, Ok idx_line -> (
              match render_declaration prev_declaration with
              | Ok prev_line ->
                  let source =
                    concat_lines
                      [
                        "IDENTIFICATION DIVISION.";
                        Printf.sprintf "CONTRACT-ID. %s."
                          program.contract_name;
                        "";
                        "ENVIRONMENT DIVISION.";
                        "CONFIGURATION SECTION.";
                        "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                        "";
                        "DATA DIVISION.";
                        "WORKING-STORAGE SECTION.";
                        prev_line;
                        "";
                        "LINKAGE SECTION.";
                        "01 RUN-INPUTS.";
                        idx_line;
                        "";
                        "PROCEDURE DIVISION.";
                        Printf.sprintf "ENTRY-POINT %s USING IDX."
                          entry.source_name;
                        "    IF IDX IS LESS THAN 1 OR IDX IS GREATER THAN 3";
                        "        REJECT-TRANSACTION";
                        "            BECAUSE \"IDX OUT OF RANGE\"";
                        "            CODE \"IDX-RANGE\"";
                        "    END-IF.";
                        "";
                        "    COMPUTE PREV-IDX = IDX - 1.";
                        "    GOBACK RETURNING PREV-IDX.";
                        "";
                        Printf.sprintf "END CONTRACT %s."
                          program.contract_name;
                      ]
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error -> Error [ error ])
          | None, _ ->
              Error
                [
                  render_error ~model_id:program.program_id
                    ~code:"CABOL-RENDER-UNBOUND-VARIABLE"
                    ~message:
                      "Midnight guarded Uint<64> decrement renderer expects \
                       PREV-IDX";
                ]
          | _, Error error -> Error [ error ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight guarded Uint<64> decrement renderer expects IDX \
                   guard, PREV-IDX = IDX - 1, and return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.Model.program_id
            ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight guarded Uint<64> decrement renderer expects one entry \
               point";
        ]

let render_midnight_uint64_guarded_delta_program (program : Model.program) =
  let render_operator = function
    | Model.Binary_add -> "+"
    | Model.Binary_subtract -> "-"
    | Model.Binary_multiply -> "*"
    | Model.Binary_divide -> "/"
  in
  let expression_text operator left right =
    match (left, right) with
    | ( Model.Expr_variable { compact_name = "idx"; _ },
        Model.Expr_integer { value; _ } ) ->
        Ok (Printf.sprintf "IDX %s %d" (render_operator operator) value)
    | ( Model.Expr_integer { value; _ },
        Model.Expr_variable { compact_name = "idx"; _ } )
      when operator = Model.Binary_add ->
        Ok (Printf.sprintf "%d + IDX" value)
    | _ ->
        Error
          (render_error ~model_id:program.program_id
             ~code:"CABOL-RENDER-SHAPE"
             ~message:
               "Midnight guarded Uint<64> delta renderer expects IDX +/- \
                literal or literal + IDX")
  in
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements) with
      | ( [ idx_declaration ],
          [
            Model.Stmt_reject { failure; _ };
            Model.Stmt_assign
              {
                target =
                  Model.Expr_variable { compact_name = target_compact; _ };
                source =
                  Model.Expr_binary_operation
                    {
                      operator;
                      left;
                      right;
                      semantic_domain = Model.Domain_integer;
                      _;
                    };
                _;
              };
            Model.Stmt_return
              { value = Model.Expr_variable { compact_name = returned; _ }; _ };
          ] )
        when String.equal idx_declaration.compact_name "idx"
             && String.equal target_compact returned
             && String.equal failure.diagnostic_code "IDX-RANGE" -> (
          match
            ( find_declaration target_compact program,
              render_declaration ~level:"    05" idx_declaration,
              expression_text operator left right )
          with
          | Some result_declaration, Ok idx_line, Ok expression -> (
              match render_declaration result_declaration with
              | Ok result_line ->
                  let source =
                    concat_lines
                      [
                        "IDENTIFICATION DIVISION.";
                        Printf.sprintf "CONTRACT-ID. %s."
                          program.contract_name;
                        "";
                        "ENVIRONMENT DIVISION.";
                        "CONFIGURATION SECTION.";
                        "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                        "";
                        "DATA DIVISION.";
                        "WORKING-STORAGE SECTION.";
                        result_line;
                        "";
                        "LINKAGE SECTION.";
                        "01 RUN-INPUTS.";
                        idx_line;
                        "";
                        "PROCEDURE DIVISION.";
                        Printf.sprintf "ENTRY-POINT %s USING IDX."
                          entry.source_name;
                        "    IF IDX IS LESS THAN 2 OR IDX IS GREATER THAN 4";
                        "        REJECT-TRANSACTION";
                        "            BECAUSE \"IDX OUT OF RANGE\"";
                        "            CODE \"IDX-RANGE\"";
                        "    END-IF.";
                        "";
                        Printf.sprintf "    COMPUTE %s = %s."
                          result_declaration.source_name expression;
                        Printf.sprintf "    GOBACK RETURNING %s."
                          result_declaration.source_name;
                        "";
                        Printf.sprintf "END CONTRACT %s."
                          program.contract_name;
                      ]
                  in
                  Ok
                    {
                      renderer_id = positive_renderer_id;
                      program_id = program.program_id;
                      contract_name = program.contract_name;
                      target = program.target;
                      source;
                      source_model_ids = all_ids program;
                    }
              | Error error -> Error [ error ])
          | None, _, _ ->
              Error
                [
                  render_error ~model_id:program.program_id
                    ~code:"CABOL-RENDER-UNBOUND-VARIABLE"
                    ~message:
                      "Midnight guarded Uint<64> delta renderer expects a \
                       declared result field";
                ]
          | _, Error error, _ | _, _, Error error -> Error [ error ])
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight guarded Uint<64> delta renderer expects IDX guard, \
                   one COMPUTE, and return";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.Model.program_id
            ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight guarded Uint<64> delta renderer expects one entry \
               point";
        ]

let render_midnight_unit_exit_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements, program.declarations) with
      | [], [ Model.Stmt_exit_circuit _ ], [] ->
          let source =
            concat_lines
              [
                "IDENTIFICATION DIVISION.";
                Printf.sprintf "CONTRACT-ID. %s." program.contract_name;
                "";
                "ENVIRONMENT DIVISION.";
                "CONFIGURATION SECTION.";
                "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                "";
                "DATA DIVISION.";
                "";
                "PROCEDURE DIVISION.";
                Printf.sprintf "ENTRY-POINT %s." entry.source_name;
                "    EXIT-CIRCUIT.";
                "";
                Printf.sprintf "END CONTRACT %s." program.contract_name;
              ]
          in
          Ok
            {
              renderer_id = positive_renderer_id;
              program_id = program.program_id;
              contract_name = program.contract_name;
              target = program.target;
              source;
              source_model_ids = all_ids program;
            }
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight unit EXIT-CIRCUIT renderer expects one \
                   no-argument entry with no declarations";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:
              "Midnight unit EXIT-CIRCUIT renderer expects one entry point";
        ]

let render_midnight_unit_goback_program program =
  match program.Model.entry_points with
  | [ entry ] -> (
      match (entry.public_arguments, entry.statements, program.declarations) with
      | [], [ Model.Stmt_goback _ ], [] ->
          let source =
            concat_lines
              [
                "IDENTIFICATION DIVISION.";
                Printf.sprintf "CONTRACT-ID. %s." program.contract_name;
                "";
                "ENVIRONMENT DIVISION.";
                "CONFIGURATION SECTION.";
                "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
                "";
                "DATA DIVISION.";
                "";
                "PROCEDURE DIVISION.";
                Printf.sprintf "ENTRY-POINT %s." entry.source_name;
                "    GOBACK.";
                "";
                Printf.sprintf "END CONTRACT %s." program.contract_name;
              ]
          in
          Ok
            {
              renderer_id = positive_renderer_id;
              program_id = program.program_id;
              contract_name = program.contract_name;
              target = program.target;
              source;
              source_model_ids = all_ids program;
            }
      | _ ->
          Error
            [
              render_error ~model_id:entry.entry_id ~code:"CABOL-RENDER-SHAPE"
                ~message:
                  "Midnight unit GOBACK renderer expects one no-argument entry \
                   with no declarations";
            ])
  | _ ->
      Error
        [
          render_error ~model_id:program.program_id ~code:"CABOL-RENDER-SHAPE"
            ~message:"Midnight unit GOBACK renderer expects one entry point";
        ]

let render_midnight_program program =
  if
    String.equal program.Model.program_id
      "model:program:midnight:privacy-bulletin-board"
  then render_midnight_privacy_bulletin_board_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:read-only-ledger-group-leaf"
  then render_midnight_read_only_ledger_group_leaf_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:boolean-binary"
  then render_midnight_boolean_binary_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:field-equality"
  then render_midnight_field_equality_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:vector-includes"
    || String.equal program.Model.program_id
         "model:program:midnight:uint-vector-includes"
    || String.equal program.Model.program_id
         "model:program:midnight:field-vector-includes"
    || String.equal program.Model.program_id
         "model:program:midnight:boolean-vector-includes"
  then render_midnight_vector_includes_program program
  else if
    String.equal program.Model.program_id "model:program:midnight:vector-return"
    || String.equal program.Model.program_id
         "model:program:midnight:uint-vector-return"
    || String.equal program.Model.program_id
         "model:program:midnight:field-vector-return"
    || String.equal program.Model.program_id
         "model:program:midnight:boolean-vector-return"
  then render_midnight_vector_return_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:branch-field-ledger-write"
    || String.equal program.Model.program_id
         "model:program:midnight:branch-boolean-ledger-write"
    || String.equal program.Model.program_id
         "model:program:midnight:branch-bytes-ledger-write"
  then render_midnight_branch_same_target_ledger_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:string-fixed-byte-concat"
  then render_midnight_string_fixed_byte_concat_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:constant-bytes-concat"
  then render_midnight_constant_bytes_concat_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:runtime-string-delimiter"
  then render_midnight_runtime_string_delimiter_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:runtime-unstring-delimiter"
  then render_midnight_runtime_unstring_delimiter_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:runtime-string-pointer"
  then render_midnight_runtime_string_pointer_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:runtime-unstring-pointer"
  then render_midnight_runtime_unstring_pointer_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:fixed-byte-length"
    || String.equal program.Model.program_id
         "model:program:midnight:vector-length"
  then render_midnight_fixed_byte_length_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:fixed-byte-slice"
  then render_midnight_fixed_byte_slice_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:fixed-byte-index"
    || String.equal program.Model.program_id "model:program:midnight:vector-index"
    || String.equal program.Model.program_id
         "model:program:midnight:uint-vector-index"
    || String.equal program.Model.program_id
         "model:program:midnight:field-vector-index"
    || String.equal program.Model.program_id
         "model:program:midnight:boolean-vector-index"
  then render_midnight_fixed_byte_index_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:inspect-replacing"
    || String.equal program.Model.program_id
         "model:program:midnight:inspect-replacing-first"
    || String.equal program.Model.program_id
         "model:program:midnight:inspect-replacing-leading"
  then render_midnight_inspect_replacing_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:inspect-tallying"
  then render_midnight_inspect_tallying_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:uint64-guarded-increment"
  then render_midnight_uint64_guarded_increment_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:uint64-guarded-decrement"
  then render_midnight_uint64_guarded_decrement_program program
  else if
    String.equal program.Model.program_id
      "model:program:midnight:uint64-guarded-add-delta"
    || String.equal program.Model.program_id
         "model:program:midnight:uint64-guarded-reversed-add-delta"
    || String.equal program.Model.program_id
         "model:program:midnight:uint64-guarded-subtract-delta"
  then render_midnight_uint64_guarded_delta_program program
  else if
    String.equal program.Model.program_id "model:program:midnight:unit-exit"
  then render_midnight_unit_exit_program program
  else if
    String.equal program.Model.program_id "model:program:midnight:unit-goback"
  then render_midnight_unit_goback_program program
  else
    match program.Model.entry_points with
  | [
   {
     statements =
       [
         Model.Stmt_call _;
         Model.Stmt_assign _;
         Model.Stmt_disclose { source = Model.Expr_variable _; _ };
         Model.Stmt_exit_circuit _;
       ];
     _;
   };
  ] ->
      render_midnight_witness_hash_disclosure_program program
  | [
   {
     statements =
       [
         Model.Stmt_disclose { source = Model.Expr_variable _; _ };
         Model.Stmt_exit_circuit _;
       ];
     _;
   };
  ] ->
      render_midnight_disclosed_ledger_write_program program
  | [
   {
     statements =
       [
         Model.Stmt_assign
           {
             source =
               Model.Expr_binary_operation
                 {
                   semantic_domain = Model.Domain_integer;
                   _;
                 };
             _;
           };
         Model.Stmt_return _;
       ];
     _;
   };
  ] ->
      render_midnight_uint64_constant_arithmetic_program program
  | [
   {
     statements =
       [
         Model.Stmt_assign
           {
             source =
               Model.Expr_intrinsic_call
                 {
                   intrinsic_name = "IDENTITY";
                   semantic_domain;
                   _;
                 };
             _;
           };
         Model.Stmt_return _;
       ];
     _;
   };
  ]
    when supported_identity_domain semantic_domain ->
      render_midnight_identity_program program
  | [ { statements = [ Model.Stmt_disclose _; Model.Stmt_exit_circuit _ ]; _ } ]
    ->
      render_midnight_pure_hash_program program
  | [ { statements = [ (Model.Stmt_return _ as return_statement) ]; _ } ] -> (
      match return_variable_declaration program return_statement with
      | Some declaration
        when declaration.privacy_role = Model.Public_ledger_snapshot ->
          render_midnight_read_only_ledger_program program
      | Some declaration when declaration.privacy_role = Model.Local_scratch ->
          render_midnight_fixed_byte_constant_program program
      | _ -> render_midnight_read_only_ledger_program program)
  | _ -> render_midnight_pure_hash_program program

let render_positive_program program =
  match validate_before_render program with
  | Error errors -> Error errors
  | Ok () -> (
      match program.Model.target with
      | Model.Cardano_uplc_v3 -> render_cardano_scalar_program program
      | Model.Midnight_zkir_v1 -> render_midnight_program program
      | Model.Unsupported_target { spelling; _ } ->
          Error
            [
              render_error ~model_id:program.program_id
                ~code:"CABOL-RENDER-TARGET"
                ~message:
                  (Printf.sprintf "cannot render unsupported target %s"
                     spelling);
            ])

let invalid_render_error ~model_id ~code ~message =
  render_error_with_renderer ~renderer_id:invalid_renderer_id ~model_id
    ~code ~message

let expected_failure_before_invalid_render program =
  let violations = Model.validate_program program in
  if violations <> [] then
    Error
      (List.map
         (fun violation ->
           invalid_render_error ~model_id:violation.Model.model_id
             ~code:violation.diagnostic_code ~message:violation.message)
         violations)
  else
    match program.Model.expected_outcome with
    | Model.Expect_failure failure -> Ok failure
    | Model.Expect_success _ ->
        Error
          [
            invalid_render_error ~model_id:program.program_id
              ~code:"CABOL-RENDER-NOT-INVALID"
              ~message:
                "invalid-profile renderer requires a modeled expected failure";
          ]

let invalid_source program failure ?expected_parse_diagnostic_code
    ?expected_parse_message_fragment
    ?(expected_lowerer_diagnostic_codes = []) source =
  Ok
    {
      renderer_id = invalid_renderer_id;
      program_id = program.Model.program_id;
      contract_name = program.contract_name;
      target = program.target;
      source;
      source_model_ids = all_ids program;
      expected_failure = failure;
      expected_parse_diagnostic_code;
      expected_parse_message_fragment;
      expected_lowerer_diagnostic_codes;
    }

let render_invalid_missing_target program failure =
  invalid_source program failure
    ~expected_parse_diagnostic_code:failure.diagnostic_code
    ~expected_parse_message_fragment:
      "CONFIGURATION SECTION requires COMPILER-TARGET"
    (concat_lines
       [
         "IDENTIFICATION DIVISION.";
         Printf.sprintf "CONTRACT-ID. %s." program.Model.contract_name;
         "";
         "ENVIRONMENT DIVISION.";
         "CONFIGURATION SECTION.";
         "";
         "DATA DIVISION.";
         "";
         "PROCEDURE DIVISION.";
         "MAIN-LOGIC.";
         "    ACCEPT.";
         "";
         Printf.sprintf "END CONTRACT %s." program.contract_name;
       ])

let render_invalid_unknown_target program failure target =
  invalid_source program failure
    ~expected_parse_diagnostic_code:failure.diagnostic_code
    ~expected_parse_message_fragment:
      (Printf.sprintf "Unknown COMPILER-TARGET %s" target)
    (concat_lines
       [
         "IDENTIFICATION DIVISION.";
         Printf.sprintf "CONTRACT-ID. %s." program.Model.contract_name;
         "";
         "ENVIRONMENT DIVISION.";
         "CONFIGURATION SECTION.";
         Printf.sprintf "       COMPILER-TARGET. %s." target;
         "";
         "DATA DIVISION.";
         "";
         "PROCEDURE DIVISION.";
         "MAIN-LOGIC.";
         "    ACCEPT.";
         "";
         Printf.sprintf "END CONTRACT %s." program.contract_name;
       ])

let render_invalid_old_hash_call program failure =
  invalid_source program failure
    ~expected_lowerer_diagnostic_codes:[ "MIDNIGHT-INTRINSIC-001" ]
    (concat_lines
       [
         "IDENTIFICATION DIVISION.";
         Printf.sprintf "CONTRACT-ID. %s." program.Model.contract_name;
         "";
         "ENVIRONMENT DIVISION.";
         "CONFIGURATION SECTION.";
         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
         "";
         "DATA DIVISION.";
         "WORKING-STORAGE SECTION.";
         "01 DOMAIN-SEPARATOR OCTET-VECTOR LENGTH 10 VALUE \"bboard:pk:\".";
         "01 DERIVED-KEY OCTET-VECTOR LENGTH 32.";
         "";
         "WITNESS-STORAGE SECTION.";
         "01 SECRET-KEY OCTET-VECTOR LENGTH 32.";
         "";
         "PROCEDURE DIVISION.";
         "ENTRY-POINT RUN.";
         "    CALL \"PERSISTENT-HASH\" USING DOMAIN-SEPARATOR SECRET-KEY";
         "        RETURNING DERIVED-KEY.";
         "    EXIT-CIRCUIT.";
         "";
         Printf.sprintf "END CONTRACT %s." program.contract_name;
       ])

let render_invalid_witness_using program failure =
  invalid_source program failure
    ~expected_lowerer_diagnostic_codes:[ "MIDNIGHT-WITNESS-002" ]
    (concat_lines
       [
         "IDENTIFICATION DIVISION.";
         Printf.sprintf "CONTRACT-ID. %s." program.Model.contract_name;
         "";
         "ENVIRONMENT DIVISION.";
         "CONFIGURATION SECTION.";
         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
         "";
         "DATA DIVISION.";
         "WITNESS-STORAGE SECTION.";
         "01 SECRET-KEY OCTET-VECTOR LENGTH 32.";
         "";
         "PROCEDURE DIVISION.";
         "ENTRY-POINT RUN.";
         "    CALL \"GET-LOCAL-WITNESS\" USING SECRET-KEY.";
         "    EXIT-CIRCUIT.";
         "";
         Printf.sprintf "END CONTRACT %s." program.contract_name;
       ])

let render_invalid_reversed_disclosure program failure =
  invalid_source program failure
    ~expected_parse_diagnostic_code:failure.diagnostic_code
    ~expected_parse_message_fragment:
      "DISCLOSE target FROM source is invalid"
    (concat_lines
       [
         "IDENTIFICATION DIVISION.";
         Printf.sprintf "CONTRACT-ID. %s." program.Model.contract_name;
         "";
         "ENVIRONMENT DIVISION.";
         "CONFIGURATION SECTION.";
         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
         "";
         "DATA DIVISION.";
         "LEDGER-STORAGE SECTION.";
         "01 BOARD-STATE.";
         "    05 CURRENT-MESSAGE PIC X(64).";
         "";
         "LINKAGE SECTION.";
         "01 POST-INPUTS.";
         "    05 PASSING-MESSAGE PIC X(64).";
         "";
         "PROCEDURE DIVISION.";
         "ENTRY-POINT POST USING PASSING-MESSAGE.";
         "    DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE.";
         "    EXIT-CIRCUIT.";
         "";
         Printf.sprintf "END CONTRACT %s." program.contract_name;
       ])

let render_invalid_duplicate_entry_point program failure =
  invalid_source program failure
    (concat_lines
       [
         "IDENTIFICATION DIVISION.";
         Printf.sprintf "CONTRACT-ID. %s." program.Model.contract_name;
         "";
         "ENVIRONMENT DIVISION.";
         "CONFIGURATION SECTION.";
         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
         "";
         "DATA DIVISION.";
         "";
         "PROCEDURE DIVISION.";
         "ENTRY-POINT RUN.";
         "    EXIT-CIRCUIT.";
         "";
         "ENTRY-POINT RUN.";
         "    EXIT-CIRCUIT.";
         "";
         Printf.sprintf "END CONTRACT %s." program.contract_name;
       ])

let render_invalid_duplicate_entry_argument program failure =
  invalid_source program failure
    (concat_lines
       [
         "IDENTIFICATION DIVISION.";
         Printf.sprintf "CONTRACT-ID. %s." program.Model.contract_name;
         "";
         "ENVIRONMENT DIVISION.";
         "CONFIGURATION SECTION.";
         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
         "";
         "DATA DIVISION.";
         "LINKAGE SECTION.";
         "01 RUN-INPUTS.";
         "    05 PASSING-MESSAGE PIC X(64).";
         "";
         "PROCEDURE DIVISION.";
         "ENTRY-POINT RUN USING PASSING-MESSAGE PASSING-MESSAGE.";
         "    EXIT-CIRCUIT.";
         "";
         Printf.sprintf "END CONTRACT %s." program.contract_name;
       ])

let render_invalid_mixed_zk_storage_sugar program failure =
  invalid_source program failure
    ~expected_lowerer_diagnostic_codes:
      [ "MIDNIGHT-TYPE-004"; "MIDNIGHT-TYPE-005" ]
    (concat_lines
       [
         "IDENTIFICATION DIVISION.";
         Printf.sprintf "CONTRACT-ID. %s." program.Model.contract_name;
         "";
         "ENVIRONMENT DIVISION.";
         "CONFIGURATION SECTION.";
         "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.";
         "";
         "DATA DIVISION.";
         "WORKING-STORAGE SECTION.";
         "01 BAD-BYTES OCTET-VECTOR LENGTH 32 USAGE IS ZK-FIELD-ELEMENT.";
         "01 BAD-SCALAR ZK-FIELD-ELEMENT USAGE IS OCTET-VECTOR.";
         "";
         "PROCEDURE DIVISION.";
         "ENTRY-POINT RUN.";
         "    EXIT-CIRCUIT.";
         "";
         Printf.sprintf "END CONTRACT %s." program.contract_name;
       ])

let render_invalid_profile_program program =
  match expected_failure_before_invalid_render program with
  | Error errors -> Error errors
  | Ok failure -> (
      match program.Model.program_id with
      | "model:program:invalid-target:missing" ->
          render_invalid_missing_target program failure
      | "model:program:invalid-target:unknown" ->
          render_invalid_unknown_target program failure "CARDANO-ZKIR-V9"
      | "model:program:invalid-target" ->
          render_invalid_unknown_target program failure "PLUTUS-UPLC-V3"
      | "model:program:invalid:old-hash-call" ->
          render_invalid_old_hash_call program failure
      | "model:program:invalid:witness-using" ->
          render_invalid_witness_using program failure
      | "model:program:invalid:reversed-disclosure" ->
          render_invalid_reversed_disclosure program failure
      | "model:program:invalid:duplicate-entry-point" ->
          render_invalid_duplicate_entry_point program failure
      | "model:program:invalid:duplicate-entry-argument" ->
          render_invalid_duplicate_entry_argument program failure
      | "model:program:invalid:mixed-zk-storage-sugar" ->
          render_invalid_mixed_zk_storage_sugar program failure
      | _ ->
          Error
            [
              invalid_render_error ~model_id:program.program_id
                ~code:"CABOL-RENDER-INVALID-SHAPE"
                ~message:
                  "no invalid-profile renderer exists for this model shape";
            ])

let format_render_error error =
  Printf.sprintf "%s:%s:%s" error.model_id error.diagnostic_code error.message

let format_render_errors errors =
  String.concat "; " (List.map format_render_error errors)
