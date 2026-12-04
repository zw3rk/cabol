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
    P.Reject_if{condition=P.Not(P.Equal(ref_status,P.Uint_lit (0,span),span),span);
      code="BB-POST-001";message="BOARD IS OCCUPIED";span};
    fetch; derive;
    P.Write_public{target=status.id;value=P.Uint_lit (1,span);span};
    P.Write_public{target=message.id;value=ref_passing;span};
    P.Write_public{target=author.id;value=ref_derived;span};
    P.Return_unit span];
  result_type=P.Unit;span}
let clear : P.entry = {id=id 8;name="ClearMessage";arguments=[];
  effects=[
    P.Reject_if{condition=P.Not(P.Equal(ref_status,P.Uint_lit (1,span),span),span);
      code="BB-CLEAR-001";message="BOARD IS VACANT";span};
    fetch; derive;
    P.Reject_if{condition=P.Not(auth_guard,span);
      code="BB-AUTH-001";message="NOT THE AUTHOR";span};
    P.Write_public{target=status.id;value=P.Uint_lit (0,span);span};
    P.Write_public{target=message.id;value=P.Bytes_lit ("",span);span};
    P.Write_public{target=author.id;value=P.Bytes_lit (zeros 32,span);span};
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
  assert_equal (`String "ledger") (Yojson.Safe.Util.member "storage" author_json);
  (* Three ordered public writes on one successful path are legal here;
     the Boolean one-write law lives in Checked_input, untouched. *)
  let writes = List.filter (function P.Write_public _ -> true | _ -> false) post.effects in
  assert_equal 3 (List.length writes)

let test_scoped_private_native_names _ =
  let second_span = {span with P.line_start=12;line_end=12} in
  let local_secret_1 : P.declaration = {id=id 20;name="LocalSecret";
    value_type=P.Bytes{width=32;policy=P.Exact};storage=P.Local;
    initial_value=P.Absent;span} in
  let derived_key_1 : P.declaration = {id=id 21;name="DerivedKey";
    value_type=P.Bytes{width=32;policy=P.Exact};storage=P.Local;
    initial_value=P.Absent;span} in
  let local_secret_2 : P.declaration = {local_secret_1 with id=id 22;span=second_span} in
  let derived_key_2 : P.declaration = {derived_key_1 with id=id 23;span=second_span} in
  let mk_entry ordinal name (local_secret:P.declaration) (derived_key:P.declaration) at : P.entry = {
    id=id ordinal;name;arguments=[];result_type=P.Unit;span=at;
    effects=[
      P.Fetch_witness{callback="GET-LOCAL-WITNESS";target=secret.id;span=at};
      P.Assign_local{target=local_secret.P.id;value=P.Reference(secret.id,at);span=at};
      P.Assign_local{target=derived_key.P.id;
        value=P.Hash{args=[P.Reference(domain.id,at);P.Reference(local_secret.P.id,at)];span=at};span=at};
      P.Write_public{target=author.id;value=P.Reference(derived_key.P.id,at);span=at};
      P.Return_unit at]
  } in
  let contract = {reference with
    declarations=[status;author;domain;secret;local_secret_1;derived_key_1;local_secret_2;derived_key_2];
    entries=[mk_entry 30 "FirstEntry" local_secret_1 derived_key_1 span;
      mk_entry 31 "SecondEntry" local_secret_2 derived_key_2 second_span]} in
  let ok = checked contract in
  let native_local_1 = P.native_name ok local_secret_1.id in
  let native_local_2 = P.native_name ok local_secret_2.id in
  let native_derived_1 = P.native_name ok derived_key_1.id in
  let native_derived_2 = P.native_name ok derived_key_2.id in
  assert_equal (P.compact_name status.name) (P.native_name ok status.id);
  assert_bool "reused LocalSecret names resolve to distinct native bindings"
    (native_local_1 <> native_local_2);
  assert_bool "reused DerivedKey names resolve to distinct native bindings"
    (native_derived_1 <> native_derived_2);
  assert_equal (P.compact_name "LocalSecret" ^ "__p20") native_local_1;
  assert_equal (P.compact_name "LocalSecret" ^ "__p22") native_local_2;
  let provenance = P.provenance ok in
  let decls = Yojson.Safe.Util.(provenance |> member "declarations" |> to_list) in
  let local_rows = List.filter (fun row -> Yojson.Safe.Util.member "name" row = `String "LocalSecret") decls in
  assert_equal 2 (List.length local_rows);
  assert_equal [`String native_local_1;`String native_local_2]
    (List.map (fun row -> Yojson.Safe.Util.member "compactName" row) local_rows);
  assert_equal [`String "LocalSecret";`String "LocalSecret"]
    (List.map (fun row -> Yojson.Safe.Util.member "name" row) local_rows);
  assert_equal [span.line_start;second_span.line_start]
    (List.map (fun row -> Yojson.Safe.Util.(member "span" row |> member "lineStart" |> to_int)) local_rows);
  let prepared = match Cabol_midnight.Product_service.prepare_privacy ok with
    | Ok prepared -> prepared
    | Error errors -> assert_failure (String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code) errors)) in
  let lowered = Cabol_midnight.Product_service.ir prepared in
  let lowered_local_rows = List.filter (fun (d:Cabol_midnight.Midnight_ir.declaration) ->
    d.source_name="LocalSecret") lowered.declarations in
  assert_equal 2 (List.length lowered_local_rows);
  assert_equal [native_local_1;native_local_2]
    (List.map (fun (d:Cabol_midnight.Midnight_ir.declaration) -> d.compact_name) lowered_local_rows);
  assert_equal [span.line_start;second_span.line_start]
    (List.map (fun (d:Cabol_midnight.Midnight_ir.declaration) -> d.loc.line_start) lowered_local_rows);
  let first = List.find (fun (entry:Cabol_midnight.Midnight_ir.circuit) -> entry.source_name="FirstEntry") lowered.circuits in
  let hash_assignment = List.find_map (function
    | Cabol_midnight.Midnight_ir.Assign {target;source;_} when target.compact=native_derived_1 -> Some source.compact
    | _ -> None) first.body |> Option.get in
  let contains ~needle text =
    let n=String.length needle and m=String.length text in
    let rec loop i = i+n<=m && (String.sub text i n=needle || loop (i+1)) in
    loop 0 in
  assert_bool "hash operand contains first entry's local binding"
    (contains ~needle:native_local_1 hash_assignment);
  let second = List.find (fun (entry:Cabol_midnight.Midnight_ir.circuit) -> entry.source_name="SecondEntry") lowered.circuits in
  let second_hash = List.find_map (function
    | Cabol_midnight.Midnight_ir.Assign {target;source;_} when target.compact=native_derived_2 -> Some source.compact
    | _ -> None) second.body |> Option.get in
  assert_bool "second entry hash uses its own resolved LocalSecret binding"
    (contains ~needle:native_local_2 second_hash)

let test_native_name_collision_refusals _ =
  ignore (rejects "MIDNIGHT-DECLARATION-ID"
    (with_decls (declarations @ [{domain with id=status.id;name="AnotherCell"}])));
  let duplicate_ledger = {message with id=id 40;name=status.name;storage=P.Public_ledger;
    value_type=status.value_type;initial_value=status.initial_value} in
  ignore (rejects "MIDNIGHT-NAME-COLLISION" (with_decls (declarations @ [duplicate_ledger])));
  let base : P.declaration = {id=id 41;name="PrivateValue";
    value_type=P.Boolean;storage=P.Local;initial_value=P.Absent;span} in
  let duplicate_base : P.declaration = {base with id=id 44} in
  let generated_collision : P.declaration = {base with id=id 42;name="PrivateValue__p41"} in
  ignore (rejects "MIDNIGHT-NAME-COLLISION"
    (with_decls (declarations @ [base;duplicate_base;generated_collision])))

let test_enrolled_callback_native_name_collisions _ =
  ignore (checked reference);
  let callback_ledger : P.declaration = {status with id=id 50;
    name="GET_LOCAL_WITNESS";storage=P.Public_ledger;
    value_type=P.Boolean;initial_value=P.Bool false} in
  let errors = rejects "MIDNIGHT-NAME-COLLISION"
    (with_decls (declarations @ [callback_ledger])) in
  assert_bool "ledger collision points at the enrolled callback call"
    (List.exists (fun (d:P.diagnostic) -> d.span = span) errors);
  let callback_entry = {post with name="get-local-witness"} in
  ignore (rejects "MIDNIGHT-NAME-COLLISION"
    {reference with entries=[callback_entry; clear]})

let test_private_control _ =
  (* A tainted condition enclosing a public write is refused ... *)
  let guarded = with_effects [fetch; derive;
    P.If{condition=auth_guard;then_body=[
      P.Write_public{target=status.id;value=P.Uint_lit (0,span);span}];
      else_body=[];span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-PRIVATE-CONTROL" guarded);
  (* ... while a rejecting private guard is admitted. *)
  let rejecting = with_effects [fetch; derive;
    P.Reject_if{condition=P.Not(auth_guard,span);
      code="BB-AUTH-001";message="NOT THE AUTHOR";span};
    P.Write_public{target=status.id;value=P.Uint_lit (0,span);span};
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
    P.Write_public{target=status.id;value=P.Uint_lit (10,span);span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-UINT-BOUND" over_uint);
  let hash_uint = with_effects [fetch;
    P.Assign_local{target=derived.id;
      value=P.Hash{args=[ref_status];span};span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-HASH-TYPE" hash_uint);
  let read_after_write = with_effects [
    P.Write_public{target=status.id;value=P.Uint_lit (1,span);span};
    P.Require{condition=P.Equal(ref_status,P.Uint_lit (1,span),span);
      code="LATE";message="late guard";span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-READ-AFTER-WRITE" read_after_write);
  ignore (rejects "MIDNIGHT-FALLTHROUGH" (with_effects [
    P.Write_public{target=status.id;value=P.Uint_lit (1,span);span}]));
  ignore (rejects "MIDNIGHT-UNREACHABLE" (with_effects [
    P.Return_unit span;
    P.Write_public{target=status.id;value=P.Uint_lit (1,span);span}]))

let test_pc_taint _ =
  (* Secret control selects public literals into a local; the local stays
     tainted, so a later public write under its control is refused ... *)
  let laundered = with_effects [fetch; derive;
    P.If{condition=auth_guard;
      then_body=[P.Assign_local{target=domain.id;value=P.Bytes_lit (String.make 10 'a',span);span}];
      else_body=[P.Assign_local{target=domain.id;value=P.Bytes_lit (String.make 10 'b',span);span}];span};
    P.If{condition=P.Equal(ref_domain,P.Bytes_lit (String.make 10 'a',span),span);
      then_body=[P.Write_public{target=status.id;value=P.Uint_lit (0,span);span}];
      else_body=[];span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-PRIVATE-CONTROL" laundered);
  (* ... while the same shape under a public condition is admitted. *)
  let public_select = with_effects [
    P.If{condition=P.Equal(ref_status,P.Uint_lit (0,span),span);
      then_body=[P.Assign_local{target=domain.id;value=P.Bytes_lit (String.make 10 'a',span);span}];
      else_body=[P.Assign_local{target=domain.id;value=P.Bytes_lit (String.make 10 'b',span);span}];span};
    P.If{condition=P.Equal(ref_domain,P.Bytes_lit (String.make 10 'a',span),span);
      then_body=[P.Write_public{target=status.id;value=P.Uint_lit (0,span);span}];
      else_body=[];span};
    P.Return_unit span] in
  ignore (checked public_select)

let test_private_early_return _ =
  (* A unit return under private control decides whether later public
     writes run, so it is refused as a public boundary effect ... *)
  let early = with_effects [fetch; derive;
    P.If{condition=auth_guard;then_body=[P.Return_unit span];else_body=[];span};
    P.Write_public{target=status.id;value=P.Uint_lit (0,span);span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-PRIVATE-CONTROL" early);
  (* ... while the rejecting guard idiom with later writes stays admitted. *)
  let rejecting = with_effects [fetch; derive;
    P.If{condition=auth_guard;then_body=[P.Reject{code="BB-AUTH-001";message="NOT THE AUTHOR";span}];
      else_body=[];span};
    P.Write_public{target=status.id;value=P.Uint_lit (0,span);span};
    P.Return_unit span] in
  ignore (checked rejecting)

let test_byte_widths _ =
  (* A Bytes<64> reference cannot flow into a Bytes<32> cell ... *)
  let narrow = with_effects [fetch;
    P.Assign_local{target=derived.id;value=ref_message;span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-TYPE" narrow);
  (* ... nor compare against one. *)
  let unlike = with_effects [fetch; derive;
    P.Require{condition=P.Equal(ref_message,ref_derived,span);
      code="BB-WIDTH-001";message="WIDTH MISMATCH";span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-TYPE" unlike)

let test_nonboolean_conditions _ =
  let guard = with_effects [
    P.Require{condition=P.Uint_lit (1,span);code="BB-TYPE-001";message="NOT BOOLEAN";span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-TYPE" guard);
  let branch = with_effects [
    P.If{condition=ref_status;
      then_body=[P.Reject{code="BB-TYPE-002";message="NOT BOOLEAN";span}];
      else_body=[];span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-TYPE" branch);
  let logic = with_effects [
    P.Require{condition=P.Not(ref_status,span);code="BB-TYPE-003";message="NOT BOOLEAN";span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-TYPE" logic)

let test_single_wrong_callback_width _ =
  (* The enrolled signature is pinned: the first call with the wrong width
     is refused rather than learned. *)
  let narrow_witness = {secret with id=id 9; name="NarrowSecret";
    value_type=P.Bytes{width=16;policy=P.Exact}} in
  let contract = {reference with
    declarations=reference.declarations @ [narrow_witness];
    entries=[{post with effects=[
      P.Fetch_witness{callback="GET-LOCAL-WITNESS";target=narrow_witness.id;span};
      P.Return_unit span]}]} in
  ignore (rejects "MIDNIGHT-WITNESS-SIGNATURE" contract)

let test_unsigned_boundary _ =
  (* Widths other than Uint<64> stay on the existing route ... *)
  let wide = with_decls [{status with value_type=P.Uint{bits=65;max=9}}] in
  ignore (rejects "MIDNIGHT-TYPE" wide);
  (* ... as do bounds no picture can name: no silent narrowing and no host
     shift that could overflow. *)
  let unpictured = with_decls [{status with value_type=P.Uint{bits=64;max=10}}] in
  ignore (rejects "MIDNIGHT-TYPE" unpictured);
  let huge = with_decls [{status with value_type=P.Uint{bits=64;max=max_int}}] in
  ignore (rejects "MIDNIGHT-TYPE" huge);
  let negative = with_decls [{status with value_type=P.Uint{bits=64;max=0 - 1}}] in
  ignore (rejects "MIDNIGHT-UINT-BOUND" negative)

let test_no_uint_arguments _ =
  (* The native descriptor keeps the full Uint<64> range with no runtime
     narrower-bound check, so an external unsigned input cannot be proven
     bounded: it is refused. Reachable ledger/local Uint values come only
     from in-bound literals and same-bound copies (the reference board
     status is only initialized/written 0/1). *)
  let upass : P.declaration = {id=id 9;name="PassingCount";
    value_type=P.Uint{bits=64;max=9};storage=P.Public_argument;
    initial_value=P.Absent;span} in
  let contract = {reference with
    declarations=reference.declarations @ [upass];
    entries=[{post with arguments=[upass.id];
      effects=[
        P.Require{condition=P.Equal(P.Reference(upass.id,span),P.Uint_lit (0,span),span);
          code="BB-UINT-001";message="NOT ZERO";span};
        P.Return_unit span]}]} in
  ignore (rejects "MIDNIGHT-TYPE" contract)

let test_padded_equality_needs_exact_width _ =
  (* Assignment to a padded cell zero-right-pads at lowering, but equality
     compares exact widths: a short literal there would lower to a bare
     literal of unlike width, so it is refused in both operand orders ... *)
  let short_left = with_effects [fetch; derive;
    P.Require{condition=P.Equal(P.Bytes_lit ("",span),ref_message,span);
      code="BB-WIDTH-002";message="SHORT LITERAL";span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-TYPE" short_left);
  let short_right = with_effects [fetch; derive;
    P.Require{condition=P.Equal(ref_message,P.Bytes_lit ("hello",span),span);
      code="BB-WIDTH-003";message="SHORT LITERAL";span};
    P.Return_unit span] in
  ignore (rejects "MIDNIGHT-TYPE" short_right);
  (* ... while an exact-width literal equality is admitted. *)
  let exact = with_effects [fetch; derive;
    P.Require{condition=P.Not(P.Equal(ref_author,P.Bytes_lit (zeros 32,span),span),span);
      code="BB-AUTH-001";message="NOT THE AUTHOR";span};
    P.Write_public{target=status.id;value=P.Uint_lit (0,span);span};
    P.Return_unit span] in
  ignore (checked exact)

let test_exact_bytes _ =
  let ok = checked reference in
  let c = P.contract ok in
  let find name = List.find (fun (d:P.declaration) -> d.name = name) c.declarations in
  let initializer_text name = match (find name).initial_value with
    | P.Bytes_lit text -> text
    | _ -> assert_failure ("declaration " ^ name ^ " lost its bytes initializer") in
  (* Exact initializers: 32 zero bytes of author key, the domain tag, and
     the empty (zero-fillable) message. *)
  assert_equal (zeros 32) (initializer_text "AuthorKey");
  assert_equal "bboard:pk:" (initializer_text "DomainSeparator");
  assert_equal "" (initializer_text "CurrentMessage");
  (* CLEAR resets to the same exact bytes: SPACES means 64 zero bytes and
     LOW-VALUES means 32 zero bytes. *)
  let clear = List.nth c.entries 1 in
  let writes = List.filter_map (function
    | P.Write_public {target; value; span=_} -> Some (target, value)
    | _ -> None) clear.effects in
  assert_equal 3 (List.length writes);
  let value_of target = List.assoc target writes in
  let is_uint_zero = function P.Uint_lit (0, _) -> true | _ -> false in
  let is_empty_message = function P.Bytes_lit ("", _) -> true | _ -> false in
  let is_zero_key = function P.Bytes_lit (text, _) -> text = zeros 32 | _ -> false in
  assert_bool "status reset writes 0" (is_uint_zero (value_of status.id));
  assert_bool "message reset writes empty" (is_empty_message (value_of message.id));
  assert_bool "author reset writes 32 zero bytes" (is_zero_key (value_of author.id));
  (* The lowering discloses all three writes and renders the native
     zero-right-padding for the byte resets. *)
  let prepared = match Cabol_midnight.Product_service.prepare_privacy ok with
    | Ok prepared -> prepared
    | Error errors -> assert_failure ("accepted privacy contract failed product preparation: " ^
        String.concat "; " (List.map (fun d ->
          Printf.sprintf "%s:%d:%d [%s] %s" d.Cabol_midnight.Checked_input.span.filename
            d.span.line_start d.span.col_start d.code d.message) errors)) in
  let lowered = Cabol_midnight.Product_service.ir prepared in
  let open Cabol_midnight.Midnight_ir in
  let clear_circuit = List.find (fun circuit -> circuit.source_name = "ClearMessage") lowered.circuits in
  let disclosed = List.filter_map (function
    | Assign {target=_; source; disclosure=true; loc=_} -> Some source
    | _ -> None) clear_circuit.body in
  assert_equal 3 (List.length disclosed);
  let compacts = List.map (fun source -> source.compact) disclosed in
  assert_bool "status reset renders 0" (List.mem "0" compacts);
  assert_bool "message reset renders pad(64, zero fill)" (List.mem "pad(64, \"\")" compacts);
  assert_bool "author reset renders pad(32, zero fill)"
    (List.exists (fun compact ->
      compact = "pad(32, \"\")") compacts)

let ()=run_test_tt_main("typed privacy boundary" >::: [
  "reference bulletin-board shape with ordered disclosure writes" >:: test_reference;
  "entry-scoped private names lower without losing provenance" >:: test_scoped_private_native_names;
  "duplicate ledger and generated native names are refused" >:: test_native_name_collision_refusals;
  "enrolled callbacks cannot collide with declarations or entries" >:: test_enrolled_callback_native_name_collisions;
  "rejecting private guards versus enclosing private control" >:: test_private_control;
  "enrolled callbacks, witness types and signatures" >:: test_witness_laws;
  "exact/padded, scalar, hash, read-order and termination bounds" >:: test_boundaries;
  "program-counter taint survives laundering through public literals" >:: test_pc_taint;
  "private early return is refused, rejecting guards stay admitted" >:: test_private_early_return;
  "byte widths never cross on assignment or comparison" >:: test_byte_widths;
  "guard, branch and logical conditions must be Boolean" >:: test_nonboolean_conditions;
  "a single wrong-width callback is refused, not learned" >:: test_single_wrong_callback_width;
  "unsigned bounds stay picture-expressible Uint<64>" >:: test_unsigned_boundary;
  "unsigned public arguments are refused" >:: test_no_uint_arguments;
  "padded equality needs exact-width literals" >:: test_padded_equality_needs_exact_width;
  "exact init, post and clear bytes with zero-right-padding" >:: test_exact_bytes])
