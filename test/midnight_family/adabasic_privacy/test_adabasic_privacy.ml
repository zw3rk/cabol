open OUnit2
module PC = Cabol_adabasic.Midnight_privacy_check
module P = Cabol_midnight.Privacy_input
module CI = Cabol_midnight.Checked_input

let fixture_path = "test/midnight_family/fixtures/privacy_bulletin_board.abas"
let boolean_path = "test/midnight_family/fixtures/boolean_transition.abas"

let read path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
      really_input_string channel (in_channel_length channel))

let replace_once source before after =
  let before_length = String.length before in
  let source_length = String.length source in
  let rec find index =
    if index + before_length > source_length then
      assert_failure ("fixture text not found: " ^ before)
    else if String.sub source index before_length = before then
      String.sub source 0 index ^ after
      ^ String.sub source (index + before_length)
          (source_length - index - before_length)
    else find (index + 1)
  in
  find 0

let fixture = lazy (read fixture_path)

let check_ok ?(filename = fixture_path) source =
  match PC.check_source ~filename ~source with
  | Ok checked -> checked
  | Error diagnostics ->
      let messages = List.map (fun (d : CI.diagnostic) ->
        Printf.sprintf "%s: %s" d.CI.code d.CI.message) diagnostics in
      assert_failure (String.concat "\n" messages)

let check_error ?(filename = "bad.abas") source =
  match PC.check_source ~filename ~source with
  | Error diagnostics -> diagnostics
  | Ok _ -> assert_failure "expected AdaBasic privacy rejection"

let has_code code diagnostics =
  List.exists (fun (d : CI.diagnostic) -> String.equal d.CI.code code) diagnostics

let find_decl contract name =
  List.find (fun (d : P.declaration) -> d.P.name = name)
    (P.contract contract).P.declarations

let write_targets entry =
  List.filter_map (function
    | P.Write_public { target; _ } -> Some target
    | _ -> None) entry.P.effects

(* The approved board with every name, message and domain tag renamed:
   admission must follow resolved typed declarations, never fixture
   spellings. The 8-byte domain also shows hashes accept any typed
   byte domain, not the fixture's 10 bytes. *)
let renamed = {|CONTRACT NoticePanel
TARGET MidnightZkirV1
LEDGER OpenFlag AS BOOLEAN INITIAL FALSE
LEDGER BodyText AS BYTES64 INITIAL ZERO-BYTES64
LEDGER OwnerHash AS BYTES32 INITIAL ZERO-BYTES32
CONST TagBytes AS BYTES8 = "tag:1234"
VALIDATOR Publish
    ARGUMENT NewBody AS MESSAGE64
    IF OpenFlag = TRUE THEN
        REJECT "PANEL IS BUSY"
    ELSE
        DIM SecretA AS BYTES32 = GET-LOCAL-WITNESS()
        DIM KeyA AS BYTES32 = PERSISTENT-HASH(TagBytes, SecretA)
        WRITE OpenFlag := TRUE WITH DISCLOSURE
        WRITE BodyText := NewBody WITH DISCLOSURE
        WRITE OwnerHash := KeyA WITH DISCLOSURE
        RETURN UNIT
    END IF
END VALIDATOR
VALIDATOR Retract
    IF OpenFlag = FALSE THEN
        REJECT "PANEL IS EMPTY"
    ELSE
        DIM SecretA AS BYTES32 = GET-LOCAL-WITNESS()
        DIM KeyA AS BYTES32 = PERSISTENT-HASH(TagBytes, SecretA)
        REQUIRE KeyA = OwnerHash ELSE REJECT "WRONG OWNER"
        WRITE OpenFlag := FALSE WITH DISCLOSURE
        WRITE BodyText := ZERO-BYTES64 WITH DISCLOSURE
        WRITE OwnerHash := ZERO-BYTES32 WITH DISCLOSURE
        RETURN UNIT
    END IF
END VALIDATOR
END CONTRACT
|}

(* A witness-tainted condition enclosing a public write: the shared
   boundary must refuse it as private control. *)
let private_control = {|CONTRACT MiniPanel
TARGET MidnightZkirV1
LEDGER Flag AS BOOLEAN INITIAL FALSE
LEDGER Body AS BYTES64 INITIAL ZERO-BYTES64
LEDGER Owner AS BYTES32 INITIAL ZERO-BYTES32
CONST Tag AS BYTES8 = "tag:1234"
VALIDATOR TryWrite
    DIM S AS BYTES32 = GET-LOCAL-WITNESS()
    DIM K AS BYTES32 = PERSISTENT-HASH(Tag, S)
    IF K = Owner THEN
        WRITE Flag := TRUE WITH DISCLOSURE
        RETURN UNIT
    ELSE
        REJECT "NO"
    END IF
END VALIDATOR
END CONTRACT
|}

let ordinary_program = {|PROGRAM Main
DIM flag AS BOOLEAN
flag = FALSE
END PROGRAM
|}

(* Boolean-shaped sources whose only privacy markers sit in a comment or
   a quoted message: the selector must not claim them, so they stay on
   the Boolean route instead of becoming privacy errors. *)
let boolean_marker_comment = {|CONTRACT CommentProbe
TARGET MidnightZkirV1
' Privacy markers live only in this comment: GET-LOCAL-WITNESS PERSISTENT-HASH WITH DISCLOSURE MESSAGE64
REM WITH DISCLOSURE and MESSAGE64 are comment words here too
LEDGER Accepting AS BOOLEAN INITIAL FALSE
VALIDATOR Transition
    ARGUMENT Proposed AS BOOLEAN
    IF Accepting = Proposed THEN
        REJECT "STATE IS UNCHANGED"
    ELSE
        WRITE Accepting := Proposed
        RETURN UNIT
    END IF
END VALIDATOR
END CONTRACT
|}

let boolean_marker_string = {|CONTRACT StringProbe
TARGET MidnightZkirV1
LEDGER Accepting AS BOOLEAN INITIAL FALSE
VALIDATOR Transition
    ARGUMENT Proposed AS BOOLEAN
    IF Accepting = Proposed THEN
        REJECT "MESSAGE64 GET-LOCAL-WITNESS WITH DISCLOSURE quoted only"
    ELSE
        WRITE Accepting := Proposed
        RETURN UNIT
    END IF
END VALIDATOR
END CONTRACT
|}

let test_fixture_complete _ =
  let checked = check_ok (Lazy.force fixture) in
  let contract = P.contract checked in
  assert_equal "adabasic" contract.P.frontend;
  assert_equal P.Midnight_zkir_v1 contract.P.target;
  assert_equal "BulletinBoard" contract.P.name;
  assert_equal 9 (List.length contract.P.declarations);
  assert_equal 2 (List.length contract.P.entries);
  let status = find_decl checked "BoardStatus" in
  assert_equal P.Boolean status.P.value_type;
  assert_equal P.Public_ledger status.P.storage;
  (match status.P.initial_value with
   | P.Bool false -> ()
   | _ -> assert_failure "BoardStatus must initialize to FALSE");
  let message = find_decl checked "CurrentMessage" in
  assert_equal (P.Bytes { width = 64; policy = P.Padded }) message.P.value_type;
  assert_equal P.Public_ledger message.P.storage;
  let author = find_decl checked "AuthorKey" in
  assert_equal (P.Bytes { width = 32; policy = P.Exact }) author.P.value_type;
  (* The 10-byte domain tag is asserted only here: it is reference
     fixture content, not a general admission rule. *)
  let domain = find_decl checked "DomainSeparator" in
  assert_equal P.Local domain.P.storage;
  (match domain.P.initial_value with
   | P.Bytes_lit "bboard:pk:" -> ()
   | _ -> assert_failure "DomainSeparator must initialize to bboard:pk:");
  let passing = find_decl checked "PassingMessage" in
  assert_equal P.Public_argument passing.P.storage;
  assert_equal (P.Bytes { width = 64; policy = P.Padded }) passing.P.value_type;
  assert_equal P.Absent passing.P.initial_value;
  let post = List.nth contract.P.entries 0 in
  let clear = List.nth contract.P.entries 1 in
  assert_equal "PostMessage" post.P.name;
  assert_equal "ClearMessage" clear.P.name;
  assert_equal [passing.P.id] post.P.arguments;
  assert_equal [] clear.P.arguments;
  let name_of id =
    (List.find (fun (d : P.declaration) -> d.P.id = id)
      contract.P.declarations).P.name in
  (* Explicit ordered disclosures in source order on both entries. *)
  assert_equal ["BoardStatus"; "CurrentMessage"; "AuthorKey"]
    (List.map name_of (write_targets
      (match post.P.effects with
       | [P.If { else_body; _ }] -> { post with P.effects = else_body }
       | _ -> assert_failure "post must guard on a top-level IF")));
  assert_equal ["BoardStatus"; "CurrentMessage"; "AuthorKey"]
    (List.map name_of (write_targets
      (match clear.P.effects with
       | [P.If { else_body; _ }] -> { clear with P.effects = else_body }
       | _ -> assert_failure "clear must guard on a top-level IF")));
  (* Post fetches, derives, writes three cells, then returns; the
     rejecting occupancy arm carries the source message. *)
  (match post.P.effects with
   | [P.If { condition = _; then_body = [P.Reject { message; _ }]; else_body; span = _ }] ->
       assert_equal "BOARD IS OCCUPIED" message;
       (match else_body with
        | [P.Fetch_witness _; P.Assign_local _;
           P.Write_public _; P.Write_public _; P.Write_public _;
           P.Return_unit _] -> ()
        | _ -> assert_failure "post else arm must fetch, derive, write x3, return")
   | _ -> assert_failure "post must be a top-level IF with a rejecting arm");
  (* Clear adds the rejecting author-equality guard before its writes. *)
  (match clear.P.effects with
   | [P.If { then_body = [P.Reject _]; else_body; span = _; _ }] ->
       (match else_body with
        | [P.Fetch_witness _; P.Assign_local _; P.Reject_if { message = guard_message; _ };
           P.Write_public _; P.Write_public _; P.Write_public _;
           P.Return_unit _] ->
            assert_equal "NOT THE AUTHOR" guard_message
        | _ -> assert_failure "clear else arm must fetch, derive, guard, write x3, return")
   | _ -> assert_failure "clear must be a top-level IF with a rejecting arm");
  (* One enrolled callback; every span identifies the fixture file. *)
  let provenance = P.provenance checked in
  let callbacks =
    Yojson.Safe.Util.(provenance |> member "callbacks" |> to_list) in
  assert_equal [`String "GET-LOCAL-WITNESS"] callbacks;
  assert_equal fixture_path contract.P.span.P.filename;
  List.iter (fun (d : P.declaration) ->
    assert_equal ~msg:("span file: " ^ d.P.name) fixture_path d.P.span.P.filename;
    assert_bool ("span lines: " ^ d.P.name) (d.P.span.P.line_start >= 1))
    contract.P.declarations

let test_renamed_general _ =
  let checked = check_ok ~filename:"renamed.abas" renamed in
  let contract = P.contract checked in
  assert_equal 2 (List.length contract.P.entries);
  assert_equal 9 (List.length contract.P.declarations);
  let domain = find_decl checked "TagBytes" in
  (match domain.P.initial_value with
   | P.Bytes_lit "tag:1234" -> ()
   | _ -> assert_failure "TagBytes must initialize to tag:1234")

let test_private_control_refused _ =
  let diagnostics = check_error ~filename:"control.abas" private_control in
  assert_bool "private control over public write refused"
    (has_code "MIDNIGHT-PRIVATE-CONTROL" diagnostics)

let test_wrong_widths_and_types _ =
  let source = Lazy.force fixture in
  let narrow = replace_once source
    "WRITE AuthorKey := DerivedKey WITH DISCLOSURE"
    "WRITE AuthorKey := PassingMessage WITH DISCLOSURE" in
  assert_bool "Bytes64 into Bytes32 refused"
    (has_code "ABAS-PRIVACY-TYPE" (check_error narrow));
  let into_bool = replace_once source
    "WRITE BoardStatus := TRUE WITH DISCLOSURE"
    "WRITE BoardStatus := PassingMessage WITH DISCLOSURE" in
  assert_bool "bytes into Boolean refused"
    (has_code "ABAS-PRIVACY-TYPE" (check_error into_bool));
  let integer_arg = replace_once source
    "ARGUMENT PassingMessage AS MESSAGE64"
    "ARGUMENT PassingMessage AS INTEGER" in
  assert_bool "numeric argument type refused"
    (has_code "ABAS-PRIVACY-TYPE" (check_error integer_arg));
  let integer_write = replace_once source
    "WRITE BoardStatus := TRUE WITH DISCLOSURE"
    "WRITE BoardStatus := 1 WITH DISCLOSURE" in
  assert_bool "integer literal refused: no numeric widening"
    (has_code "ABAS-PRIVACY-EXPRESSION" (check_error integer_write));
  let integer_ledger = replace_once source
    "LEDGER BoardStatus AS BOOLEAN INITIAL FALSE"
    "LEDGER BoardStatus AS INTEGER INITIAL FALSE" in
  assert_bool "numeric ledger type refused"
    (has_code "ABAS-PRIVACY-TYPE" (check_error integer_ledger))

let test_missing_disclosure _ =
  let source = replace_once (Lazy.force fixture)
    "WRITE BoardStatus := TRUE WITH DISCLOSURE"
    "WRITE BoardStatus := TRUE" in
  assert_bool "missing WITH DISCLOSURE refused"
    (has_code "ABAS-PRIVACY-DISCLOSURE" (check_error source))

let test_unsupported_callbacks _ =
  let source = Lazy.force fixture in
  let other = replace_once source
    "GET-LOCAL-WITNESS()" "GET-REMOTE-WITNESS()" in
  assert_bool "unenrolled callback refused"
    (has_code "ABAS-PRIVACY-CALL" (check_error other));
  let arity = replace_once source
    "GET-LOCAL-WITNESS()" "GET-LOCAL-WITNESS(LocalSecret)" in
  assert_bool "witness callback with arguments refused"
    (has_code "ABAS-PRIVACY-CALLBACK" (check_error arity))

let test_scoping _ =
  let source = Lazy.force fixture in
  let swapped = replace_once source
    "DIM LocalSecret AS BYTES32 = GET-LOCAL-WITNESS()\n        DIM DerivedKey AS BYTES32 = PERSISTENT-HASH(DomainSeparator, LocalSecret)"
    "DIM DerivedKey AS BYTES32 = PERSISTENT-HASH(DomainSeparator, LocalSecret)\n        DIM LocalSecret AS BYTES32 = GET-LOCAL-WITNESS()" in
  assert_bool "use before DIM refused"
    (has_code "ABAS-PRIVACY-UNRESOLVED" (check_error swapped));
  let cross_entry = replace_once source
    "WRITE CurrentMessage := ZERO-BYTES64 WITH DISCLOSURE"
    "WRITE CurrentMessage := PassingMessage WITH DISCLOSURE" in
  assert_bool "cross-entry local refused"
    (has_code "ABAS-PRIVACY-UNRESOLVED" (check_error cross_entry))

let test_raw_witness_publish _ =
  let source = replace_once (Lazy.force fixture)
    "WRITE AuthorKey := DerivedKey WITH DISCLOSURE"
    "WRITE AuthorKey := LocalSecret WITH DISCLOSURE" in
  assert_bool "raw witness publication refused"
    (has_code "ABAS-PRIVACY-WITNESS-PUBLISH" (check_error source))

let test_target_and_duplicates _ =
  let source = Lazy.force fixture in
  let target = replace_once source
    "TARGET MidnightZkirV1" "TARGET Cardano" in
  assert_bool "wrong target refused"
    (has_code "ABAS-PRIVACY-TARGET" (check_error target));
  let duplicate = replace_once source
    "LEDGER AuthorKey AS BYTES32" "LEDGER BoardStatus AS BYTES32" in
  assert_bool "duplicate declaration refused"
    (has_code "ABAS-PRIVACY-DUPLICATE-NAME" (check_error duplicate))

let test_spans _ =
  let source = replace_once (Lazy.force fixture)
    "WRITE AuthorKey := DerivedKey WITH DISCLOSURE"
    "WRITE AuthorKey := Nobody WITH DISCLOSURE" in
  let diagnostics = check_error source in
  let unresolved = List.find (fun (d : CI.diagnostic) ->
    String.equal d.CI.code "ABAS-PRIVACY-UNRESOLVED") diagnostics in
  assert_equal "bad.abas" unresolved.CI.span.CI.filename;
  assert_equal 16 unresolved.CI.span.CI.line_start

let test_claims_source _ =
  let claims = PC.claims_source ~filename:"selector.abas" in
  assert_bool "privacy source claimed"
    (claims ~source:(Lazy.force fixture));
  assert_bool "renamed privacy source claimed"
    (claims ~source:renamed);
  assert_bool "Boolean single-ledger source not claimed"
    (not (claims ~source:(read boolean_path)));
  assert_bool "ordinary program not claimed"
    (not (claims ~source:ordinary_program))

(* Markers confined to a comment or a quoted REJECT message are not
   code: Boolean-shaped sources carrying them stay unclaimed and keep
   the Boolean route. *)
let test_comment_and_string_not_claimed _ =
  let claims = PC.claims_source ~filename:"selector.abas" in
  assert_bool "comment markers not claimed"
    (not (claims ~source:boolean_marker_comment));
  assert_bool "quoted-message markers not claimed"
    (not (claims ~source:boolean_marker_string))

(* A wrong target keeps the source claimed so the failure is a located
   privacy error, never a Boolean fallback. *)
let test_wrong_target_claimed _ =
  let source = replace_once (Lazy.force fixture)
    "TARGET MidnightZkirV1" "TARGET Cardano" in
  assert_bool "wrong-target privacy source still claimed"
    (PC.claims_source ~filename:"selector.abas" ~source);
  assert_bool "wrong target is a located privacy error"
    (has_code "ABAS-PRIVACY-TARGET" (check_error source))

(* A lexer failure keeps the source claimed so it surfaces as a located
   ABAS-E-* privacy error. *)
let test_lex_error_claimed _ =
  let source = replace_once (Lazy.force fixture)
    "CONST DomainSeparator AS BYTES10 = \"bboard:pk:\""
    "CONST DomainSeparator AS BYTES10 = \"bboard:pk:" in
  assert_bool "lex-broken privacy source still claimed"
    (PC.claims_source ~filename:"selector.abas" ~source);
  assert_bool "unterminated string is a located lexer privacy error"
    (has_code "ABAS-E-UNTERMINATED-STRING" (check_error source))

(* A two-hop DIM-to-DIM alias of the raw witness must still be refused
   at publication: taint follows copies. *)
let test_witness_alias_chain _ =
  let source = replace_once (Lazy.force fixture)
    "WRITE AuthorKey := DerivedKey WITH DISCLOSURE"
    "DIM AliasCopy AS BYTES32 = LocalSecret\n        DIM AliasCopy2 AS BYTES32 = AliasCopy\n        WRITE AuthorKey := AliasCopy2 WITH DISCLOSURE" in
  assert_bool "aliased witness publication refused"
    (has_code "ABAS-PRIVACY-WITNESS-PUBLISH" (check_error source))

(* Repeating a DIM name inside one entry is a duplicate, even though the
   same local names validly recur across entries (the fixture and the
   renamed shape both admit those cross-entry repeats). *)
let test_same_entry_duplicate _ =
  let source = replace_once (Lazy.force fixture)
    "DIM DerivedKey AS BYTES32" "DIM LocalSecret AS BYTES32" in
  assert_bool "same-entry DIM duplicate refused"
    (has_code "ABAS-PRIVACY-DUPLICATE-NAME" (check_error source))

let suite = "adabasic-privacy" >::: [
  "fixture-post-clear-complete" >:: test_fixture_complete;
  "renamed-general-shape" >:: test_renamed_general;
  "private-control-refused" >:: test_private_control_refused;
  "wrong-widths-and-types" >:: test_wrong_widths_and_types;
  "missing-disclosure" >:: test_missing_disclosure;
  "unsupported-callbacks" >:: test_unsupported_callbacks;
  "entry-local-scoping" >:: test_scoping;
  "raw-witness-publish" >:: test_raw_witness_publish;
  "witness-alias-chain" >:: test_witness_alias_chain;
  "same-entry-duplicate" >:: test_same_entry_duplicate;
  "comment-and-string-not-claimed" >:: test_comment_and_string_not_claimed;
  "wrong-target-claimed" >:: test_wrong_target_claimed;
  "lex-error-claimed" >:: test_lex_error_claimed;
  "target-and-duplicates" >:: test_target_and_duplicates;
  "located-spans" >:: test_spans;
  "source-selection" >:: test_claims_source;
]

let () = run_test_tt_main suite
