open Cabol_common.Ast

type result =
  | Outside_subset
  | Invalid of Checked_input.diagnostic list
  | Checked of Checked_input.checked

exception Outside
exception Invalid_source of Checked_input.diagnostic list

let frontend = "cabol"

let span (loc : loc) : Checked_input.span =
  {
    filename = loc.filename;
    line_start = loc.line_start;
    col_start = loc.col_start;
    line_end = loc.line_end;
    col_end = loc.col_end;
  }

let invalid loc code message =
  raise
    (Invalid_source
       [ { Checked_input.code = code; message; span = span loc } ])

let is_boolean_type (decl : Midnight_ir.declaration) =
  String.equal decl.value_type.compact_type "Boolean"

let is_valid_compact_identifier text =
  let valid_first = function 'a' .. 'z' | 'A' .. 'Z' | '_' -> true | _ -> false in
  let valid_rest = function
    | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' -> true
    | _ -> false
  in
  String.length text > 0 && valid_first text.[0]
  && String.for_all valid_rest text

let declaration_id ordinal : Checked_input.declaration_id =
  { frontend; ordinal }

let id_table (decls : Midnight_ir.declaration list) =
  let table = Hashtbl.create (List.length decls) in
  List.iteri
    (fun ordinal (decl : Midnight_ir.declaration) ->
      if Hashtbl.mem table decl.compact_name then
        invalid decl.loc "MIDNIGHT-CABOL-ADAPTER-NAME-COLLISION"
          ("CABOL declarations share the native name " ^ decl.compact_name);
      Hashtbl.add table decl.compact_name (declaration_id ordinal))
    decls;
  table

let declaration_by_id (decls : Midnight_ir.declaration list) id =
  let rec find ordinal = function
    | [] -> None
    | decl :: rest ->
        if declaration_id ordinal = id then Some decl
        else find (ordinal + 1) rest
  in
  find 0 decls

let ordinal_by_compact decls compact =
  let rec find ordinal = function
    | [] -> None
    | (decl : Midnight_ir.declaration) :: rest ->
        if String.equal decl.compact_name compact then Some ordinal
        else find (ordinal + 1) rest
  in
  find 0 decls

let ids_for_entry decls (circuit : Midnight_ir.circuit) =
  List.map
    (fun (arg : Midnight_ir.declaration) ->
      match ordinal_by_compact decls arg.compact_name with
      | Some ordinal -> declaration_id ordinal
      | None -> invalid circuit.Midnight_ir.loc
          "MIDNIGHT-CABOL-ADAPTER-ARGUMENT"
          ("Entry argument " ^ arg.compact_name ^ " does not resolve to a declaration"))
    circuit.Midnight_ir.public_args

let initial_boolean (decl : Midnight_ir.declaration) =
  let invalid_initializer () =
    invalid decl.loc "MIDNIGHT-CABOL-ADAPTER-INITIALIZER"
      ("Boolean declaration " ^ decl.compact_name ^ " has a non-Boolean initializer")
  in
  match decl.storage, decl.value with
  | Midnight_ir.Linkage, None -> None
  | (Midnight_ir.Ledger | Midnight_ir.Working), None -> Some false
  | Midnight_ir.Witness, None -> raise Outside
  | _, Some (OpBool value) -> Some value
  | _, Some (OpIdentifier ("LOW-VALUE" | "LOW-VALUES")) -> Some false
  | Midnight_ir.Linkage, Some _ -> invalid_initializer ()
  | Midnight_ir.Witness, Some _ -> raise Outside
  | _, Some _ ->
      invalid_initializer ()

let declaration_shape_supported decls (circuit : Midnight_ir.circuit) ir =
  ir.Midnight_ir.synthetic_values = []
  && ir.conditions = []
  && List.length (List.filter (fun (d : Midnight_ir.declaration) -> d.storage = Midnight_ir.Ledger) decls) = 1
  && List.for_all
       (fun (decl : Midnight_ir.declaration) ->
         is_boolean_type decl
         && decl.map_of = None
         && decl.occurs = None
         && (match decl.storage with
            | Midnight_ir.Ledger | Midnight_ir.Working | Midnight_ir.Linkage -> true
            | Midnight_ir.Witness -> false))
       decls
  && List.for_all
       (fun (arg : Midnight_ir.declaration) ->
         is_boolean_type arg)
       circuit.public_args

let source_declaration ordinal (decl : Midnight_ir.declaration) =
  let storage =
    match decl.storage with
    | Midnight_ir.Ledger -> Checked_input.Public_ledger
    | Midnight_ir.Working -> Checked_input.Local
    | Midnight_ir.Linkage -> Checked_input.Public_argument
    | Midnight_ir.Witness -> raise Outside
  in
  { Checked_input.id = declaration_id ordinal;
    name = decl.source_name;
    value_type = Checked_input.Boolean;
    storage;
    initial_value = initial_boolean decl;
    span = span decl.loc }

let parse_expression ~loc ids compact =
  let rec parse compact =
    let compact = Direct_zkir_plan.strip_balanced_outer_parens compact in
    match compact with
    | "true" -> Checked_input.Boolean_literal (true, span loc)
    | "false" -> Checked_input.Boolean_literal (false, span loc)
    | _ ->
        (match Direct_zkir_plan.parse_top_level_binary compact with
            | Some (left, "==", right) ->
                Checked_input.Equal (parse left, parse right, span loc)
            | Some (left, "!=", right) ->
                Checked_input.Not
                  (Checked_input.Equal (parse left, parse right, span loc), span loc)
            | Some (left, "&&", right) ->
                Checked_input.And (parse left, parse right, span loc)
            | Some (left, "||", right) ->
                Checked_input.Or (parse left, parse right, span loc)
            | Some _ -> raise Outside
            | None ->
                match Direct_zkir_plan.parse_unary_not compact with
                | Some operand -> Checked_input.Not (parse operand, span loc)
                | None ->
                if not (is_valid_compact_identifier compact) then
                  invalid loc "MIDNIGHT-CABOL-ADAPTER-EXPRESSION"
                    "CABOL Boolean expression is not a supported typed literal or reference";
                (match Hashtbl.find_opt ids compact with
                | Some id -> Checked_input.Reference (id, span loc)
                | None ->
                    invalid loc "MIDNIGHT-CABOL-ADAPTER-REFERENCE"
                      ("Unresolved CABOL Boolean reference " ^ compact)))
  in
  parse compact

let compact_target ~loc ids expression =
  let compact =
    Direct_zkir_plan.strip_balanced_outer_parens expression.Midnight_ir.compact_checked
  in
  match Hashtbl.find_opt ids compact with
  | Some id -> id
  | None ->
      if is_valid_compact_identifier compact then
        invalid loc "MIDNIGHT-CABOL-ADAPTER-REFERENCE"
          ("Unresolved CABOL Boolean assignment target " ^ compact)
      else
        invalid loc "MIDNIGHT-CABOL-ADAPTER-TARGET"
          "CABOL assignment target is not a declaration reference"

let rec count_assignments statements =
  List.fold_left
    (fun count (statement : Midnight_ir.statement) ->
      count
      + match statement with
        | Midnight_ir.Assign _ -> 1
        | Midnight_ir.If { then_body; else_body; _ } ->
            count_assignments then_body + count_assignments else_body
        | _ -> 0)
    0 statements

let rec translate_statements ~decls ~ids statements =
  List.concat_map
    (fun (statement : Midnight_ir.statement) ->
      let loc =
        match statement with
        | Midnight_ir.Assign { loc; _ }
        | Midnight_ir.If { loc; _ }
        | Midnight_ir.Reject { loc; _ }
        | Midnight_ir.ExitCircuit loc -> loc
        | _ -> raise Outside
      in
      let source_span = span loc in
      match statement with
      | Midnight_ir.Assign { target; source; disclosure; loc; _ } ->
          let target_id = compact_target ~loc ids target in
          let target_decl =
            match declaration_by_id decls target_id with
            | Some decl -> decl
            | None -> invalid loc "MIDNIGHT-CABOL-ADAPTER-REFERENCE" "Unresolved assignment target"
          in
          if target_decl.storage <> Midnight_ir.Ledger then
            (if target_decl.storage = Midnight_ir.Working && not disclosure then raise Outside
             else invalid loc "MIDNIGHT-CABOL-ADAPTER-WRITE" "Public write must target the declared ledger cell");
          if not disclosure then
            invalid loc "MIDNIGHT-CABOL-ADAPTER-WRITE" "Ledger assignment must explicitly disclose the public write";
          [ Checked_input.Write_public
              { target = target_id; value = parse_expression ~loc ids source.compact_checked; span = source_span } ]
      | Midnight_ir.If { condition; then_body; else_body; loc } ->
          [ Checked_input.If
              { condition = parse_expression ~loc ids condition.compact_checked;
                then_body = translate_statements ~decls ~ids then_body;
                else_body = translate_statements ~decls ~ids else_body;
                span = source_span } ]
      | Midnight_ir.Reject { code; reason; loc = _ } ->
          [ Checked_input.Reject
              { code; message = Option.value reason ~default:"Transaction rejected"; span = source_span } ]
      | Midnight_ir.ExitCircuit loc -> [ Checked_input.Return_unit (span loc) ]
      | _ -> raise Outside)
    statements

let of_ir (ir : Midnight_ir.t) =
  let rec supported_statements statements =
    List.for_all
      (function
        | Midnight_ir.Assign _ | Midnight_ir.Reject _ | Midnight_ir.ExitCircuit _ -> true
        | Midnight_ir.If { then_body; else_body; _ } ->
            supported_statements then_body && supported_statements else_body
        | _ -> false)
      statements
  in
  match ir.circuits with
  | [ circuit ]
    when String.equal circuit.return_type "[]"
         && declaration_shape_supported ir.declarations circuit ir
         && supported_statements circuit.body
         && count_assignments circuit.body <= 1 ->
      (try
         let ids = id_table ir.declarations in
         let declarations =
           List.mapi source_declaration ir.declarations
         in
         List.iter
           (fun (decl : Midnight_ir.declaration) ->
             if decl.storage = Midnight_ir.Linkage
                && not
                     (List.exists
                        (fun (arg : Midnight_ir.declaration) ->
                          String.equal arg.compact_name decl.compact_name
                          && arg.storage = Midnight_ir.Linkage)
                        circuit.public_args)
             then
               invalid decl.loc "MIDNIGHT-CABOL-ADAPTER-ARGUMENT"
                 ("CABOL linkage declaration " ^ decl.compact_name
                ^ " is not a public argument of the entry"))
           ir.declarations;
         let arguments = ids_for_entry ir.declarations circuit in
         let entry =
           {
             Checked_input.id = declaration_id (List.length ir.declarations);
             name = circuit.source_name;
             arguments;
             effects = translate_statements ~decls:ir.declarations ~ids circuit.body;
             result_type = Checked_input.Unit;
             span = span circuit.loc;
           }
         in
         let contract =
           {
             Checked_input.frontend = frontend;
             name = ir.contract_name;
             target = Checked_input.Midnight_zkir_v1;
             declarations;
             entries = [ entry ];
             span = span circuit.loc;
           }
         in
         (match Checked_input.check contract with
         | Ok checked -> Checked checked
         | Error diagnostics -> Invalid diagnostics)
       with
      | Outside -> Outside_subset
      | Invalid_source diagnostics -> Invalid diagnostics)
  | _ -> Outside_subset
