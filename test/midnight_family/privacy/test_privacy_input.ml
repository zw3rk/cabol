open OUnit2
module P = Cabol_midnight.Privacy_input

let span : P.span = {filename="privacy.cabol";line_start=7;col_start=2;line_end=7;col_end=20}
let id ordinal : P.declaration_id = {frontend="test";ordinal}
let zeros width = String.make width '\000'

let status : P.declaration = {id=id 0;name="BoardStatus";
  value_type=P.Uint{bits=64;max=9};storage=P.Public_ledger;
  initial_value=P.Uint_lit 0;span}
let message : P.declaration = {id=id 1;name="CurrentMessage";
  value_type=P.Bytes{width=64;policy=P.Padded};storage=P.Public_ledger;
  initial_value=P.Bytes_lit "";span}
let author : P.declaration = {id=id 2;name="AuthorKey";
  value_type=P.Bytes{width=32;policy=P.Exact};storage=P.Public_ledger;
  initial_value=P.Bytes_lit (zeros 32);span}
let domain : P.declaration = {id=id 3;name="DomainSeparator";
  value_type=P.Bytes{width=10;policy=P.Exact};storage=P.Local;
  initial_value=P.Bytes_lit "bboard:pk:";span}
let secret : P.declaration = {id=id 4;name="SecretKey";
  value_type=P.Bytes{width=32;policy=P.Exact};storage=P.Witness;
  initial_value=P.Absent;span}
let derived : P.declaration = {id=id 5;name="DerivedKey";
  value_type=P.Bytes{width=32;policy=P.Exact};storage=P.Witness;
  initial_value=P.Absent;span}
let passing : P.declaration = {id=id 6;name="PassingMessage";
  value_type=P.Bytes{width=64;policy=P.Padded};storage=P.Public_argument;
  initial_value=P.Absent;span}

let declarations = [status;message;author;domain;secret;derived;passing]
let ref_status = P.Reference(status.id,span)
let ref_message = P.Reference(message.id,span)
let ref_author = P.Reference(author.id,span)
let ref_domain = P.Reference(domain.id,span)
let ref_secret = P.Reference(secret.id,span)
let ref_derived = P.Reference(derived.id,span)
let ref_passing = P.Reference(passing.id,span)
let hash = P.Hash{args=[ref_domain;ref_secret];span}
let fetch = P.Fetch_witness{callback="GET-LOCAL-WITNESS";target=secret.id;span}
let derive = P.Assign_local{target=derived.id;value=hash;span}
let auth_guard = P.Equal(ref_derived,ref_author,span)

let post : P.entry = {id=id 7;name="PostMessage";arguments=[passing.id];
  effects=[
    P.Reject_if{condition=P.Not(P.Equal(ref_status,P.Uint_lit 0,span),span);
      code="BB-POST-001";message="BOARD IS OCCUPIED";span};
    fetch; derive;
    P.Write_public{target=status.id;value=P.Uint_lit 1;span};
    P.Write_public{target=message.id;value=ref_passing;span};
    P.Write_public{target=author.id;value=ref_derived;span};
    P.Return_unit span];
  result_type=P.Unit;span}
let clear : P.entry = {id=id 8;name="ClearMessage";arguments=[];
  effects=[
    P.Reject_if{condition=P.Not(P.Equal(ref_status,P.Uint_lit 1,span),span);
      code="BB-CLEAR-001";message="BOARD IS VACANT";span};
    fetch; derive;
    P.Reject_if{condition=P.Not(auth_guard,span);
      code="BB-AUTH-001";message="NOT THE AUTHOR";span};
    P.Write_public{target=status.id;value=P.Uint_lit 0;span};
    P.Write_public{target=message.id;value=P.Bytes_lit "";span};
    P.Write_public{target=author.id;value=P.Bytes_lit (zeros 32);span};
    P.Return_unit span];
  result_type=P.Unit;span}
let reference : P.contract = {frontend="test";name="PrivacyBulletinBoard";
  target=P.Midnight_zkir_v1;declarations;entries=[post;clear];span}

let checked c = match P.check c with Ok c -> c | Error errors ->
  assert_failure (String.concat "\n" (List.map (fun (e:P.diagnostic)->e.code^": "^e.message) errors))
let rejects code c = match P.check c with Ok _ -> assert_failure ("accepted "^code) | Error errors ->
  assert_bool ("missing "^code) (List.exists (fun (d:P.diagnostic)->d.code=code) errors); errors
let with_decls declarations = {reference with declarations}
let with_effects effects = {reference with entries=[{post with effects}]}

let test_reference _ =
  let ok = checked reference in
  assert_equal 2 (List.length (P.contract ok).entries);
  let provenance = P.provenance ok in
  assert_equal (`String "test") (Yojson.Safe.Util.member "frontend" provenance);
  let callbacks = Yojson.Safe.Util.(provenance |> member "callbacks" |> to_list) in
  assert_equal [`String "GET-LOCAL-WITNESS"] callbacks;
  let decls = Yojson.Safe.Util.(provenance |> member "declarations" |> to_list) in
  assert_equal 7 (List.length decls);
  let author_json = List.find (fun decl ->
    Yojson.Safe.Util.(decl |> member "name") = `String "AuthorKey") decls in
  assert_equal (`String "Bytes<32>[exact]")
    (Yojson.Safe.Util.member "valueType" author_json);
  assert_equal (`String "witness") (Yojson.Safe.Util.member "storage" author_json);
  (* Three ordered public writes on one successful path are legal here;
     the Boolean one-write law lives in Checked_input, untouched. *)
  let writes = List.filter (function P.Write_public _ -> true | _ -> false) post.effects in
  assert_equal 3 (List.length writes)

let test_private_control _ =
  (* A tainted condition enclosing a public write is refused ... *)
  let guarded = with_effects [fetch; derive;
    P.If{condition=auth_guard;then_body=[
      P.Write_public{target=status.id;value=P.Uint_lit 0;span}];
      else_body=[];span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-PRIVATE-CONTROL" guarded);
  (* ... while a rejecting private guard is admitted. *)
  let rejecting = with_effects [fetch; derive;
    P.Reject_if{condition=P.Not(auth_guard,span);
      code="BB-AUTH-001";message="NOT THE AUTHOR";span};
    P.Write_public{target=status.id;value=P.Uint_lit 0;span};
    P.Return_unit span] in
  ignore (checked rejecting);
  (* A hash over an unfetched witness is refused at the read, before any
     declassification question arises; the first case above shows the
     tainted hash result itself still counts as private control. *)
  let unread_secret = with_effects [derive; P.Return_unit span] in
  ignore (rejects "MIDNIGHT-DEFINITE-ASSIGNMENT" unread_secret)

let test_witness_laws _ =
  let other = with_effects [
    P.Fetch_witness{callback="GET-OTHER-WITNESS";target=secret.id;span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-WITNESS-CALLBACK" other);
  let boolean_witness = with_decls (status :: message :: author :: domain ::
    [{secret with value_type=P.Boolean; initial_value=P.Absent}] @ [derived; passing]) in
  ignore (rejects "MIDNIGHT-WITNESS-TYPE" boolean_witness);
  let mismatched = {reference with entries=[
    {post with effects=[fetch; derive; P.Return_unit span]};
    {clear with effects=[
      P.Fetch_witness{callback="GET-LOCAL-WITNESS";target=derived.id;span};
      P.Return_unit span]}]} in
  ignore (checked mismatched);
  let other_width = {secret with id=id 9; name="OtherSecret";
    value_type=P.Bytes{width=16;policy=P.Exact}} in
  let conflicted = {reference with
    declarations=reference.declarations @ [other_width];
    entries=[{post with effects=[
      fetch;
      P.Fetch_witness{callback="GET-LOCAL-WITNESS";target=other_width.id;span};
      P.Return_unit span]}]} in
  ignore (rejects "MIDNIGHT-WITNESS-SIGNATURE" conflicted)

let test_boundaries _ =
  let over_exact = with_decls [status; message;
    {author with initial_value=P.Bytes_lit (zeros 31)}; domain; secret; derived; passing] in
  ignore (rejects "MIDNIGHT-BYTES-BOUNDARY" over_exact);
  let over_padded = with_decls [status;
    {message with initial_value=P.Bytes_lit (String.make 65 ' ')}; author; domain; secret; derived; passing] in
  ignore (rejects "MIDNIGHT-BYTES-BOUNDARY" over_padded);
  let over_uint = with_effects [fetch; derive;
    P.Write_public{target=status.id;value=P.Uint_lit 10;span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-UINT-BOUND" over_uint);
  let hash_uint = with_effects [fetch;
    P.Assign_local{target=derived.id;
      value=P.Hash{args=[ref_status];span};span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-HASH-TYPE" hash_uint);
  let read_after_write = with_effects [
    P.Write_public{target=status.id;value=P.Uint_lit 1;span};
    P.Require{condition=P.Equal(ref_status,P.Uint_lit 1,span);
      code="LATE";message="late guard";span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-READ-AFTER-WRITE" read_after_write);
  ignore (rejects "MIDNIGHT-FALLTHROUGH" (with_effects [
    P.Write_public{target=status.id;value=P.Uint_lit 1;span}]));
  ignore (rejects "MIDNIGHT-UNREACHABLE" (with_effects [
    P.Return_unit span;
    P.Write_public{target=status.id;value=P.Uint_lit 1;span}]))

let ()=run_test_tt_main("typed privacy boundary" >::: [
  "reference bulletin-board shape with ordered disclosure writes" >:: test_reference;
  "rejecting private guards versus enclosing private control" >:: test_private_control;
  "enrolled callbacks, witness types and signatures" >:: test_witness_laws;
  "exact/padded, scalar, hash, read-order and termination bounds" >:: test_boundaries])
