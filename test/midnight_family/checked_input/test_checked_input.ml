open OUnit2
module C = Cabol_midnight.Checked_input
module S = Cabol_midnight.Product_service

let span : C.span = {filename="original.abas";line_start=7;col_start=2;line_end=7;col_end=20}
let id ordinal : C.declaration_id = {frontend="test";ordinal}
let cell : C.declaration = {id=id 0;name="Accepting";value_type=C.Boolean;
  storage=C.Public_ledger;initial_value=Some false;span}
let arg : C.declaration = {id=id 1;name="Proposed";value_type=C.Boolean;
  storage=C.Public_argument;initial_value=None;span}
let current = C.Reference(cell.id,span)
let proposed = C.Reference(arg.id,span)
let write = C.Write_public {target=cell.id;value=proposed;span}
let equal = C.Equal(current,proposed,span)
let entry : C.entry = {id=id 2;name="Transition";arguments=[arg.id];result_type=C.Unit;
  effects=[C.Reject_if {condition=equal;code="BOOL-UNCHANGED";message="STATE IS UNCHANGED";span};write;C.Return_unit span];span}
let reference : C.contract = {frontend="test";name="BooleanTransition";target=C.Midnight_zkir_v1;
  declarations=[cell;arg];entries=[entry];span}
let checked c = match C.check c with Ok c -> c | Error errors ->
  assert_failure (String.concat "\n" (List.map (fun (e:C.diagnostic)->e.code^": "^e.message) errors))
let rejects code c = match C.check c with Ok _ -> assert_failure ("accepted "^code) | Error errors ->
  assert_bool ("missing "^code) (List.exists (fun (d:C.diagnostic)->d.code=code) errors); errors
let prepare c = match S.prepare_checked (checked c) with Ok p -> p | Error errors ->
  assert_failure (String.concat "\n" (List.map (fun (e:C.diagnostic)->e.code^": "^e.message) errors))
let with_body body = {reference with entries=[{entry with effects=body}]}

let test_boundary _ =
  let prepared=prepare reference in
  assert_equal 1 (List.length (S.circuits prepared));
  let abi=Yojson.Safe.from_string (S.abi_text prepared) in
  let provenance=Yojson.Safe.Util.member "frontendProvenance" abi in
  assert_equal (`String "test") (Yojson.Safe.Util.member "frontend" provenance);
  let declaration=Yojson.Safe.Util.(provenance |> member "declarations" |> to_list |> List.hd) in
  assert_equal (`Int 0) (Yojson.Safe.Util.(declaration |> member "id" |> member "ordinal"));
  assert_equal (`String "original.abas") (Yojson.Safe.Util.(declaration |> member "span" |> member "file"));
  assert_equal (`Int 7) (Yojson.Safe.Util.(declaration |> member "span" |> member "lineStart"));
  let ir=S.ir prepared in
  assert_equal "original.abas" (List.hd ir.Cabol_midnight.Midnight_ir.circuits).loc.filename;
  let report=S.source_check_json prepared in
  assert_equal (`Bool false) (Yojson.Safe.Util.member "compileSucceeded" report);
  assert_equal (`String "not-requested") (Yojson.Safe.Util.member "proofVerified" report);
  (* The equality guard is policy, not admission: a general public Boolean
     write without this policy remains a legal checked contract. *)
  ignore(prepare(with_body[write;C.Return_unit span]));
  List.iter (fun literal ->
    ignore (prepare (with_body [C.Require {
      condition=C.Equal(current,C.Boolean_literal(literal,span),span);
      code="LITERAL-GUARD";message="literal guard";span};write;C.Return_unit span]))) [false;true];
  let reject=C.Reject{code="BOOL-UNCHANGED";message="STATE IS UNCHANGED";span} in
  ignore(prepare(with_body[C.If{condition=equal;then_body=[reject];
    else_body=[write;C.Return_unit span];span}]));
  ignore(prepare(with_body[C.If{condition=C.Not(equal,span);then_body=[write;C.Return_unit span];
    else_body=[reject];span}]));
  let or_guard=C.Or(current,C.Not(proposed,span),span) in
  ignore(prepare(with_body[C.Require{condition=or_guard;code="GUARD";message="guard";span};write;C.Return_unit span]))

let test_names_ids _ =
  let other={arg with id=id 3;name="A-B"} in
  let colliding={arg with id=id 4;name="A_B"} in
  ignore(rejects "MIDNIGHT-NAME-COLLISION" {reference with declarations=[cell;other;colliding]});
  ignore(rejects "MIDNIGHT-DECLARATION-ID" {reference with declarations=[cell;{arg with id=cell.id}]});
  ignore(rejects "MIDNIGHT-NAME" {reference with name="x); injected()"});
  ignore(rejects "MIDNIGHT-TARGET" {reference with target=C.Unsupported_target "CARDANO-UPLC-V3"});
  ignore(rejects "MIDNIGHT-INITIALIZER" {reference with declarations=[{cell with initial_value=None};arg]});
  ignore(rejects "MIDNIGHT-TYPE" {reference with declarations=[cell;{arg with value_type=C.Unit}]})

let test_scope_locations _ =
  let foreign={arg with id=id 3;name="OtherArgument"} in
  let bad_span={span with line_start=18;line_end=18;col_start=9;col_end=14} in
  let bad_write=C.Write_public{target=cell.id;value=C.Reference(foreign.id,bad_span);span} in
  let errors=rejects "MIDNIGHT-ARGUMENT-SCOPE"
    {reference with declarations=[cell;arg;foreign];entries=[{entry with effects=[bad_write;C.Return_unit span]}]} in
  let error=List.find(fun(d:C.diagnostic)->d.code="MIDNIGHT-ARGUMENT-SCOPE")errors in
  assert_equal bad_span error.span;
  ignore(rejects "MIDNIGHT-WRITE-TARGET" (with_body[C.Write_public{target=arg.id;value=current;span};C.Return_unit span]));
  ignore(rejects "MIDNIGHT-REFERENCE" (with_body[C.Require{condition=C.Reference(id 99,span);code="x";message="x";span};C.Return_unit span]))

let test_paths _ =
  ignore(rejects "MIDNIGHT-SECOND-WRITE" (with_body[write;write;C.Return_unit span]));
  let branch=C.If{condition=proposed;then_body=[write;C.Return_unit span];else_body=[write;C.Return_unit span];span} in
  ignore(checked(with_body[branch]));
  let branch=C.If{condition=proposed;then_body=[write];else_body=[];span} in
  ignore(rejects "MIDNIGHT-SECOND-WRITE" (with_body[branch;write;C.Return_unit span]));
  ignore(rejects "MIDNIGHT-FALLTHROUGH" (with_body[write]));
  ignore(rejects "MIDNIGHT-UNREACHABLE" (with_body[C.Return_unit span;write]));
  ignore(checked(with_body[write;write;C.Reject{code="ABORT";message="abort";span}]));
  let early=C.If{condition=proposed;then_body=[C.Return_unit span];else_body=[];span} in
  let checked=checked(with_body[early;write;C.Return_unit span]) in
  (match S.prepare_checked checked with
  | Ok _ -> assert_failure "Early branch return must not gain unsupported native eligibility"
  | Error errors -> assert_bool "Native refusal is an explicit source diagnostic"
      (List.exists(fun(d:C.diagnostic)->d.code="MIDNIGHT-SOURCE-UNSUPPORTED")errors))

let test_snapshot _ =
  let repeated = C.And(current,current,span) in
  let require = C.Require{condition=repeated;code="LIVE";message="live state";span} in
  let local : C.declaration = {id=id 3;name="CABOL-BOOL-SNAPSHOT-4";
    value_type=C.Boolean;storage=C.Local;initial_value=Some true;span} in
  let input={reference with declarations=reference.declarations@[local];
    entries=[{entry with effects=[require;require;write;C.Return_unit span]}]} in
  let prepared=prepare input in
  let abi=Yojson.Safe.from_string(S.abi_text prepared) in
  let captures=Yojson.Safe.Util.(abi |> member "frontendLowering" |> member "syntheticLocals" |> to_list) in
  assert_equal 2 (List.length captures);
  List.iter(fun capture->
    assert_equal (`Bool true) (Yojson.Safe.Util.member "synthetic" capture);
    assert_bool "capture avoids user native-name collision"
      (Yojson.Safe.Util.member "compactName" capture <> `String(C.compact_name local.name))) captures;
  let provenance=Yojson.Safe.Util.(abi |> member "frontendProvenance" |> member "declarations" |> to_list) in
  assert_equal 3 (List.length provenance);
  let exec=Cabol_midnight.Exec_ir_emit.to_yojson(S.ir prepared) in
  let rec reads = function
    | `Assoc fields -> (if List.assoc_opt "step" fields=Some(`String "query-read") then 1 else 0)
        + List.fold_left(fun n(_,v)->n+reads v)0 fields
    | `List rows -> List.fold_left(fun n row->n+reads row)0 rows
    | _ -> 0 in
  assert_equal 2 (reads exec);
  let assert_query_order_refused label candidate =
    match S.prepare_checked (checked candidate) with
    | Ok _ -> assert_failure (label ^ " bypassed the native query-order gate")
    | Error diagnostics ->
        assert_bool (label ^ " retains precise native refusal")
          (List.exists (fun (d:C.diagnostic) ->
             d.code="MIDNIGHT-SOURCE-UNSUPPORTED"
             && (try ignore(Str.search_forward
                  (Str.regexp_string "query-order-interleaved") d.message 0); true
                with Not_found -> false)) diagnostics)
  in
  let post_write_guard = C.Require{condition=current;code="LIVE";message="live state";span} in
  let after_write={input with entries=[{entry with effects=[write;post_write_guard;C.Return_unit span]}]} in
  assert_query_order_refused "post-write Boolean guard" after_write;
  let repeated_after_write={input with entries=[{entry with effects=[write;require;C.Return_unit span]}]} in
  assert_query_order_refused "post-write repeated Boolean guard" repeated_after_write

let ()=run_test_tt_main("checked Midnight boundary" >::: [
  "native service and general Boolean policies" >:: test_boundary;
  "names, IDs, target and types" >:: test_names_ids;
  "argument scope and original location" >:: test_scope_locations;
  "successful path write bounds and termination" >:: test_paths;
  "fresh ledger captures and name collisions" >:: test_snapshot])
