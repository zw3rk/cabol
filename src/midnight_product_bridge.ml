type error = { code : string; message : string; exit_code : int;
               operation_id : string option }
type response = { result : Yojson.Safe.t; exit_code : int }
let errors = [
  "INTERNAL", ("Runtime operation failed", 1);
  "INPUT", ("Invalid runtime input", 2);
  "PACKAGE", ("Invalid contract package", 3);
  "ENVIRONMENT", ("Runtime environment unavailable", 4);
  "REJECT", ("Contract execution rejected", 5);
  "CHAIN", ("Transaction failed on chain", 6);
  "PENDING", ("Transaction outcome unresolved", 7);
  "RESERVED", ("Dependent state is reserved by an unresolved operation", 7);
  "REVISION", ("Private state revision conflict", 7);
  "WITNESS", ("Invalid witness callback or value", 2)
]
let error ?operation_id kind =
  let kind = if List.mem_assoc kind errors then kind else "INTERNAL" in
  let message, exit_code = List.assoc kind errors in
  {code="MIDNIGHT-PRODUCT-" ^ kind;message;exit_code;operation_id}
let operations = ["deploy";"call";"read";"describe";"prove";
                  "transaction-status";"transaction-resume"]
let write = function "deploy" | "call" -> true | _ -> false
let unresolved ~operation ?operation_id () =
  error ?operation_id (if write operation then "PENDING" else "ENVIRONMENT")
exception Invalid
let fields = function `Assoc xs -> xs | _ -> raise Invalid
let field key value = match List.assoc_opt key (fields value) with
  | Some value -> value | None -> raise Invalid
let string = function `String s -> s | _ -> raise Invalid
let keys expected value =
  if List.sort String.compare (List.map fst (fields value)) <>
     List.sort String.compare expected then raise Invalid

let parse_response ~operation ?operation_id ~process_exit text =
  try
    if not (List.mem operation operations) then raise Invalid;
    let response = match Midnight_product_json.parse text with
      | Ok value -> value | Error _ -> raise Invalid in
    if field "format" response <> `String "cabol-midnight-product-result" ||
       field "version" response <> `Int 1 then raise Invalid;
    match field "ok" response with
    | `Bool true ->
        keys ["format";"version";"ok";"operation";"result"] response;
        if field "operation" response <> `String operation then raise Invalid;
        let result = field "result" response in
        let xs = fields result in
        let result_exits = if List.mem operation
            ["transaction-status";"transaction-resume"]
          then [0;1;2;3;4;5;6;7] else [0;5;6;7] in
        let exit_code = match List.assoc_opt "exitCode" xs with
          | None -> 0 | Some (`Int n) when List.mem n result_exits -> n
          | _ -> raise Invalid in
        if process_exit <> exit_code then raise Invalid;
        (match operation_id with
         | Some id when List.mem operation ["deploy";"call";"transaction-status";"transaction-resume"] ->
             if field "operationId" result <> `String id then raise Invalid
         | _ -> ());
        Ok {result;exit_code}
    | `Bool false ->
        let xs = fields response in
        let expected = if List.mem_assoc "operation" xs then
            ["format";"version";"ok";"operation";"error"]
          else ["format";"version";"ok";"error"] in
        keys expected response;
        (match List.assoc_opt "operation" xs with
         | Some value when value <> `String operation -> raise Invalid | _ -> ());
        let supplied = field "error" response in
        keys ["code";"message";"exitCode"] supplied;
        ignore (string (field "message" supplied));
        let code = string (field "code" supplied) in
        let kind = List.find_map (fun (kind, _) ->
          if code = "MIDNIGHT-PRODUCT-" ^ kind then Some kind else None) errors in
        let kind = match kind with Some kind -> kind | None -> raise Invalid in
        let safe = error ?operation_id kind in
        if field "exitCode" supplied <> `Int safe.exit_code ||
           process_exit <> safe.exit_code then raise Invalid;
        Error safe
    | _ -> raise Invalid
  with Invalid -> Error (unresolved ~operation ?operation_id ())

let invoke ?environment ~runner ~timeout_seconds ~request () =
  try
    let operation = string (field "operation" request) in
    if not (List.mem operation operations) then raise Invalid;
    let operation_id = match List.assoc_opt "operationId" (fields request) with
      | None -> None | Some value -> Some (string value) in
    match Cabol_midnight.Direct_toolchain.run_capture ?environment
        ~stdin:(Yojson.Safe.to_string request ^ "\n")
        ~timeout_seconds ~executable:runner ~args:[] () with
    | Error _ -> Error (error ?operation_id "ENVIRONMENT")
    | Ok (process, stdout) ->
        (match process.status with
         | Cabol_midnight.Direct_toolchain.Exited process_exit ->
             parse_response ~operation ?operation_id ~process_exit stdout
         | _ -> Error (unresolved ~operation ?operation_id ()))
  with Invalid -> Error (error "INPUT")

let valid_uuid value =
  String.length value = 36 &&
  String.for_all (fun c -> (c >= '0' && c <= '9') ||
    (c >= 'a' && c <= 'f') || c = '-') value &&
  value.[8] = '-' && value.[13] = '-' && value.[18] = '-' && value.[23] = '-' &&
  value.[14] = '4' && List.mem value.[19] ['8';'9';'a';'b'] &&
  String.fold_left (fun count c -> if c = '-' then count + 1 else count) 0 value = 4

let new_operation_id ?environment ~runner () =
  match Cabol_midnight.Direct_toolchain.run_capture ?environment
      ~timeout_seconds:10. ~executable:runner ~args:["--new-operation-id"] () with
  | Ok (process, stdout) ->
      let value = if String.length stdout = 37 && stdout.[36] = '\n'
        then String.sub stdout 0 36 else stdout in
      if process.status = Cabol_midnight.Direct_toolchain.Exited 0 && valid_uuid value
      then Ok value else Error (error "ENVIRONMENT")
  | Error _ -> Error (error "ENVIRONMENT")
