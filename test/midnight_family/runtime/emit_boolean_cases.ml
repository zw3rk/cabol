(* Produce executors through authentic source parsing and the production
   checked admission/rendering seam. Runtime expectations live in the driver. *)
module C = Cabol_midnight.Checked_input
module S = Cabol_midnight.Product_service

let read path = let channel=open_in_bin path in
  Fun.protect ~finally:(fun()->close_in_noerr channel)
    (fun()->really_input_string channel (in_channel_length channel))
let write path text = let channel=open_out_bin path in
  Fun.protect ~finally:(fun()->close_out_noerr channel)(fun()->output_string channel text)
let replace from into text=Str.global_replace(Str.regexp_string from)into text

let prepare ~filename source =
  let program=match Cabol_parser.Parse.parse_string ~filename source with
    | Ok program->program | Error error->failwith(Cabol_parser.Parse.format_error error) in
  let warnings=Cabol_validation.Type_checker.check_program program in
  if warnings<>[] then failwith "Source type check failed";
  let ir=Cabol_midnight.Midnight_ir.lower_program program in
  let checked=match Cabol_midnight.Cabol_boolean_adapter.of_ir ir with
    | Checked checked->checked | Outside_subset->failwith "Source did not use the migrated boundary"
    | Invalid errors->failwith(String.concat ";" (List.map(fun(e:C.diagnostic)->e.code^":"^e.message)errors)) in
  match S.prepare_checked checked with Ok prepared->prepared | Error errors ->
    failwith(String.concat ";" (List.map(fun(e:C.diagnostic)->e.code^":"^e.message)errors))

let () =
  if Array.length Sys.argv<>3 then failwith "usage: emit_boolean_cases SOURCE OUTPUT-DIR";
  let source=read Sys.argv.(1) and directory=Sys.argv.(2) in
  if not(Sys.file_exists directory)then Unix.mkdir directory 0o700;
  let guarded_body ~reject_first =
    let guard=if reject_first then "ACCEPTING EQUAL PROPOSED" else "NOT (ACCEPTING EQUAL PROPOSED)" in
    let rejecting="        REJECT-TRANSACTION BECAUSE \"STATE IS UNCHANGED\" CODE \"BOOL-UNCHANGED\"\n" in
    let writing="        MOVE PROPOSED TO ACCEPTING WITH DISCLOSURE\n        EXIT-CIRCUIT\n" in
    let first,second=if reject_first then rejecting,writing else writing,rejecting in
    "    IF "^guard^"\n"^first^"    ELSE\n"^second^"    END-IF.\n\nEND CONTRACT BOOLEAN-LEDGER-TRANSITION.\n" in
  let alternate_body text =
    let index=Str.search_forward(Str.regexp_string "    IF ACCEPTING EQUAL PROPOSED")source 0 in
    String.sub source 0 index ^ text in
  let variants=[
    "not-and",replace "IF ACCEPTING EQUAL PROPOSED" "IF NOT ACCEPTING AND PROPOSED" source;
    "or",replace "IF ACCEPTING EQUAL PROPOSED" "IF ACCEPTING OR PROPOSED" source;
    "literal-false",replace "IF ACCEPTING EQUAL PROPOSED" "IF ACCEPTING EQUAL FALSE" source;
    "literal-true",replace "IF ACCEPTING EQUAL PROPOSED" "IF ACCEPTING EQUAL TRUE" source;
    "repeated",replace "IF ACCEPTING EQUAL PROPOSED" "IF NOT ACCEPTING AND (PROPOSED OR ACCEPTING)" source;
    "repeated-twice",alternate_body "    IF NOT (ACCEPTING AND ACCEPTING)\n        REJECT-TRANSACTION BECAUSE \"STATE IS UNCHANGED\" CODE \"BOOL-UNCHANGED\"\n    END-IF.\n    IF NOT (ACCEPTING AND ACCEPTING)\n        REJECT-TRANSACTION BECAUSE \"STATE IS UNCHANGED\" CODE \"BOOL-UNCHANGED\"\n    END-IF.\n    MOVE PROPOSED TO ACCEPTING WITH DISCLOSURE.\n    EXIT-CIRCUIT.\nEND CONTRACT BOOLEAN-LEDGER-TRANSITION.\n";
    "reject-first",alternate_body(guarded_body ~reject_first:true);
    "reject-last",alternate_body(guarded_body ~reject_first:false)] in
  let rows=List.concat_map(fun (kind,variant)->List.map(fun initial->
    let name=kind^"-"^string_of_bool initial in
    let filename=Filename.concat directory(name^".cabol") in
    let source=replace "VALUE FALSE" (if initial then "VALUE TRUE" else "VALUE FALSE") variant in
    write filename source;
    let prepared=prepare ~filename source in
    let ir=S.ir prepared in
    let module_path=Filename.concat directory(name^".mjs") in
    write module_path (Cabol_midnight.Direct_executor_template.render
      ~contract_name:ir.contract_name ~exec_ir_text:(Cabol_midnight.Exec_ir_emit.render ir)
      ~circuits:(S.circuits prepared));
    `Assoc["name",`String name;"kind",`String kind;"initial",`Bool initial;
      "module",`String module_path;"source",`String filename]) [false;true])
    variants in
  write(Filename.concat directory "cases.json")(Yojson.Safe.pretty_to_string(`List rows)^"\n")
