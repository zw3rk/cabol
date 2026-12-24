module S = Midnight_privacy_syntax
module B = Cabol_midnight.Bounded_vector_input
module C = Cabol_midnight.Checked_input

exception Refusal of S.span * string * string
let fail span code message = raise (Refusal (span, code, message))

let claims_source = Midnight_vector_syntax.claims_source

let convert_span (span : S.span) : B.span = {
  filename = span.filename; line_start = span.line_start; col_start = span.col_start;
  line_end = span.line_end; col_end = span.col_end }

let to_checked (diagnostic : B.diagnostic) : C.diagnostic = {
  C.code = diagnostic.code; message = diagnostic.message;
  span = { C.filename = diagnostic.span.filename;
    line_start = diagnostic.span.line_start; col_start = diagnostic.span.col_start;
    line_end = diagnostic.span.line_end; col_end = diagnostic.span.col_end } }

let check_source ~filename ~source =
  let diagnostic (span : S.span) code message =
    Error [{ C.code; message; span = {
      C.filename = span.filename; line_start = span.line_start;
      col_start = span.col_start; line_end = span.line_end;
      col_end = span.col_end } }] in
  match S.parse ~filename source with
  | Error (d :: _) -> diagnostic d.span d.code d.message
  | Error [] -> Error []
  | Ok program ->
    let expression_span = function
      | S.Bool (_,s) | S.Int (_,s) | S.String (_,s) | S.Backtick (_,s) | S.Name (_,s)
      | S.And (_,_,s) | S.Or (_,_,s) | S.Equal (_,_,s) | S.Not_equal (_,_,s)
      | S.Index (_,_,s) -> s
      | S.Apply {span;_} -> span in
    let index_of vector_name span = function
      | S.Index (S.Name (name,_), S.Int (index,_), _) when name=vector_name && index=0 -> B.First
      | S.Index (S.Name (name,_), S.Int (index,_), _) when name=vector_name && index=1 -> B.Second
      | S.Index (S.Name (name,_), S.Int (index,_), at) when name=vector_name ->
          fail at "KARDA-MIDNIGHT-VECTOR-INDEX" (Printf.sprintf "Static vector index %d is outside the supported range 0..1" index)
      | S.Index (S.Name (name,_), _, at) when name=vector_name ->
          fail at "KARDA-MIDNIGHT-VECTOR-INDEX" "Vector index must be the static literal 0 or 1"
      | _ -> fail span "KARDA-MIDNIGHT-VECTOR-INDEX" "Expected values[0] or values[1]" in
    let descriptor span = function
      | S.Apply outer when outer.module_name="MidnightV1" && outer.combinator="params" ->
          (match outer.args with
           | [S.Apply vector] when vector.module_name="MidnightV1" && vector.combinator="publicUint64Vector" ->
               (match vector.args with
                | [S.Backtick (name,_); S.Int (2,_)] -> Some name
                | _ -> fail vector.span "KARDA-MIDNIGHT-VECTOR-SHAPE" "Vector input is publicUint64Vector[`name;2]")
           | [] -> None
           | _ -> fail span "KARDA-MIDNIGHT-VECTOR-PARAM" "An entry takes one fixed public Uint64 vector")
      | _ -> fail span "KARDA-MIDNIGHT-VECTOR-PARAM" "Entry arguments use MidnightV1.params" in
    let ledger_decls = List.filter (fun (d : S.top_declaration) -> d.combinator="ledgerUint64") program.declarations in
    let entries = List.filter (fun (d : S.top_declaration) -> d.combinator="vectorEntry") program.declarations in
    let other_decls = List.filter (fun (d : S.top_declaration) -> d.combinator<>"ledgerUint64" && d.combinator<>"vectorEntry") program.declarations in
    try
      if program.import_symbol <> "MidnightV1" then fail program.span "KARDA-MIDNIGHT-VECTOR-IMPORT" "The bounded-vector frontend requires imports:`MidnightV1";
      let ledger = match ledger_decls with [d] -> d | d::_ -> fail d.span "KARDA-MIDNIGHT-VECTOR-LEDGER" "Exactly one scalar ledger declaration is supported" | [] -> fail program.span "KARDA-MIDNIGHT-VECTOR-LEDGER" "Missing scalar ledger declaration" in
      if ledger.module_name<>"MidnightV1" then fail ledger.span "KARDA-MIDNIGHT-VECTOR-LEDGER" "Ledger declaration must use MidnightV1";
      let ledger_name = match ledger.args with
        | [S.Backtick (name,_); S.Int (0,_)] -> name
        | _ -> fail ledger.span "KARDA-MIDNIGHT-VECTOR-LEDGER" "ledgerUint64 requires a symbol and zero initializer" in
      if other_decls<>[] then fail (List.hd other_decls).span "KARDA-MIDNIGHT-VECTOR-DECLARATION" "Only ledgerUint64 and vectorEntry declarations are admitted";
      if entries=[] || List.length program.lambdas<>List.length entries || List.length program.exports<>List.length entries then
        fail program.span "KARDA-MIDNIGHT-VECTOR-ENTRIES" "Every declared vector entry and lambda is exported exactly once";
      let duplicate values = List.length values <> List.length (List.sort_uniq String.compare values) in
      if duplicate (List.map (fun (d:S.top_declaration)->d.name) entries)
         || duplicate (List.map (fun (l:S.lambda)->l.name) program.lambdas)
         || duplicate (List.map (fun (e:S.export_decl)->e.symbol) program.exports)
         || duplicate (List.map (fun (e:S.export_decl)->e.entry_name) program.exports) then
        fail program.span "KARDA-MIDNIGHT-VECTOR-DUPLICATE" "Vector entry declarations, lambdas and exports must resolve uniquely";
      let all_bindings = ledger.name :: (List.map (fun (d:S.top_declaration)->d.name) entries
        @ List.map (fun (l:S.lambda)->l.name) program.lambdas) in
      if duplicate all_bindings then fail program.span "KARDA-MIDNIGHT-VECTOR-DUPLICATE" "Ledger, entry declarations and lambdas share one unique top-level namespace";
      let vector_name = ref None in
      let operations = ref [] in
      let add name operation write_target return_name vector_operand vector_length span =
        operations := (name,operation,write_target,return_name,vector_operand,vector_length,span)::!operations in
      let registered = ref [] in
      List.iter (fun (export : S.export_decl) ->
        let entry_decl = match List.find_opt (fun (d:S.top_declaration)->d.name=export.entry_name) entries with
          | Some d -> d | None -> fail export.span "KARDA-MIDNIGHT-VECTOR-EXPORT" "Export names an unknown vectorEntry" in
        if export.entry_name<>entry_decl.name then
          fail export.span "KARDA-MIDNIGHT-VECTOR-EXPORT" "Export must name its vectorEntry declaration";
        let symbol, lambda_name, params = match entry_decl.args with
          | [S.Backtick (symbol,_); S.Name (lambda,_); params] -> symbol,lambda,params
          | _ -> fail entry_decl.span "KARDA-MIDNIGHT-VECTOR-ENTRY" "vectorEntry takes symbol, lambda and typed params" in
        if symbol<>export.symbol then fail entry_decl.span "KARDA-MIDNIGHT-VECTOR-ENTRY" "Entry symbol must match its export";
        if entry_decl.module_name<>"MidnightV1" then fail entry_decl.span "KARDA-MIDNIGHT-VECTOR-ENTRY" "Entry must use MidnightV1.vectorEntry";
        let lambda = match List.find_opt (fun (l:S.lambda)->l.name=lambda_name) program.lambdas with
          | Some l -> l | None -> fail entry_decl.span "KARDA-MIDNIGHT-VECTOR-LAMBDA" "vectorEntry names an unknown lambda" in
        if List.mem lambda_name !registered then fail lambda.span "KARDA-MIDNIGHT-VECTOR-LAMBDA" "Lambda must be referenced once";
        registered := lambda_name :: !registered;
        let vector = descriptor entry_decl.span params in
        (match vector with
         | Some name -> (match !vector_name with None -> vector_name:=Some name | Some previous when previous=name -> ()
             | Some _ -> fail entry_decl.span "KARDA-MIDNIGHT-VECTOR-NAME" "Every entry shares one vector input name")
         | None -> ());
        let write_value name = function
          | S.Apply a when a.module_name="MidnightV1" && a.combinator="write" ->
              (match a.args with
               | [S.Backtick (cell,_); value] when cell=ledger_name -> value
               | _ -> fail a.span "KARDA-MIDNIGHT-VECTOR-WRITE" "write targets the scalar ledger and one Uint64 value")
          | _ -> fail lambda.span "KARDA-MIDNIGHT-VECTOR-WRITE" ("Expected a write action binding "^name) in
        let ledger_read = function
          | S.Apply a when a.module_name="MidnightV1" && a.combinator="ledgerRead" ->
              (match a.args with [S.Backtick (cell,_)] when cell=ledger_name -> ()
               | _ -> fail a.span "KARDA-MIDNIGHT-VECTOR-READ" "ledgerRead targets the declared scalar ledger")
          | _ -> fail lambda.span "KARDA-MIDNIGHT-VECTOR-READ" "Expected MidnightV1.ledgerRead for this result" in
        let vector_param = match vector, lambda.parameters with
          | Some name, [(parameter,_)] when parameter=name -> name
          | Some _, [(parameter,_)] -> fail lambda.span "KARDA-MIDNIGHT-VECTOR-BINDER" ("Lambda parameter " ^ parameter ^ " must match the typed public vector name")
          | Some _, _ -> fail lambda.span "KARDA-MIDNIGHT-VECTOR-ARITY" "Vector entries take exactly one vector argument"
          | None, [] -> ""
          | None, _ -> fail lambda.span "KARDA-MIDNIGHT-VECTOR-ARITY" "Scalar read entry takes no arguments" in
        let operation, write_target, return_name, vector_operand, vector_length =
          match lambda.statements, lambda.tail, vector with
          | [S.Bind local; S.Bind action], S.Name (returned,_), Some _ ->
              if local.name=action.name || local.name=vector_param || action.name=vector_param then
                fail action.span "KARDA-MIDNIGHT-VECTOR-SHADOW" "Parameter, selected value and write action have distinct names";
              let index = index_of vector_param local.span local.value in
              let value = write_value action.name action.value in
              (match value with S.Name (n,_) when n=local.name -> () | _ -> fail action.span "KARDA-MIDNIGHT-VECTOR-WRITE" "Write uses the selected Uint64 local");
              if returned<>local.name then fail lambda.span "KARDA-MIDNIGHT-VECTOR-RETURN" "Return the selected Uint64 local";
              (B.Set_from_vector {index;result=B.Selected_local}, Some ledger_name, returned, Some vector_param, Some 2)
          | [S.Bind action], S.Index _, Some _ ->
              if action.name=vector_param then fail action.span "KARDA-MIDNIGHT-VECTOR-SHADOW" "Write action and vector parameter have distinct names";
              let value = write_value action.name action.value in
              let index = index_of vector_param action.span value in
              let returned = index_of vector_param (expression_span lambda.tail) lambda.tail in
              if index<>returned then fail lambda.span "KARDA-MIDNIGHT-VECTOR-RETURN" "Return the same selected element that was written";
              (B.Set_from_vector {index;result=B.Selected_element}, Some ledger_name, vector_param, Some vector_param, Some 2)
          | [S.Bind action], tail, Some _ ->
              if action.name=vector_param then fail action.span "KARDA-MIDNIGHT-VECTOR-SHADOW" "Write action and vector parameter have distinct names";
              let value = write_value action.name action.value in
              let index = index_of vector_param action.span value in
              ledger_read tail;
              (B.Set_from_vector {index;result=B.Ledger_read}, Some ledger_name, ledger_name, Some vector_param, Some 2)
          | [], tail, None -> ledger_read tail; (B.Read_ledger, None, ledger_name, None, None)
          | _ -> fail lambda.span "KARDA-MIDNIGHT-VECTOR-SHAPE" "Entry must perform one static vector write and a supported scalar return" in
        add export.symbol operation write_target return_name vector_operand vector_length lambda.span) program.exports;
      if List.length !registered<>List.length program.lambdas then fail program.span "KARDA-MIDNIGHT-VECTOR-LAMBDA" "Every lambda belongs to exactly one exported entry";
      let vector_name = match !vector_name with Some name -> name | None -> fail program.span "KARDA-MIDNIGHT-VECTOR-INPUT" "Vector input is missing" in
      let contract : B.contract = { frontend="karda";
        name=(try Filename.chop_extension(Filename.basename filename) with _->Filename.basename filename);
        target=B.Midnight_zkir_v1; ledger_name; ledger_span=convert_span ledger.span;
        vector_name; vector_span=convert_span program.span;
        entries=List.rev_map (fun (name,operation,write_target,return_name,vector_operand,vector_length,span)->
          {B.name=name;operation;write_target;return_name;vector_operand;vector_length;span=convert_span span}) !operations;
        span=convert_span program.span } in
      (match B.check contract with Ok checked -> Ok checked | Error diagnostics -> Error(List.map to_checked diagnostics))
    with Refusal (span,code,message) -> diagnostic span code message
