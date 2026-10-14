module S = Cabol_karda.Midnight_privacy_syntax
module K = Cabol_karda.Midnight_privacy_check
module P = Cabol_midnight.Privacy_input

let fail message = failwith message
let assert_true condition message = if not condition then fail message

let fixture_path = "test/midnight_family/fixtures/privacy_bulletin_board.k"
let boolean_path = "test/midnight_family/karda/boolean_transition.karda"

let read path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel))

let replace_once text before after =
  let before_length = String.length before in
  let text_length = String.length text in
  let rec locate index =
    if index + before_length > text_length then None
    else if String.sub text index before_length = before then Some index
    else locate (index + 1)
  in
  match locate 0 with
  | None -> fail ("fixture fragment not found: " ^ before)
  | Some index ->
      String.sub text 0 index ^ after
      ^ String.sub text (index + before_length)
          (text_length - index - before_length)

let replace_all text before after =
  let before_length = String.length before in
  let text_length = String.length text in
  let buffer = Buffer.create text_length in
  let rec loop index =
    if index + before_length > text_length then begin
      Buffer.add_substring buffer text index (text_length - index);
      Buffer.contents buffer
    end else if String.sub text index before_length = before then begin
      Buffer.add_string buffer after;
      loop (index + before_length)
    end else begin
      Buffer.add_char buffer text.[index];
      loop (index + 1)
    end
  in
  loop 0

let checked_of filename text =
  match K.check_source ~filename ~source:text with
  | Ok checked -> checked
  | Error errors ->
      fail ("expected checked privacy input, got: "
            ^ String.concat "; "
                (List.map (fun (d : P.diagnostic) ->
                   d.P.code ^ ": " ^ d.P.message) errors))

let rejected filename text =
  match K.check_source ~filename ~source:text with
  | Ok _ -> false
  | Error _ -> true

let ledger_cells contract =
  List.filter
    (fun (d : P.declaration) -> d.P.storage = P.Public_ledger)
    (P.contract contract).P.declarations

let test_claims_source () =
  let source = read fixture_path in
  assert_true
    (K.claims_source ~filename:"privacy_bulletin_board.k" ~source)
    "the privacy selector missed the approved Karda source";
  let boolean_source = read boolean_path in
  assert_true
    (not (K.claims_source ~filename:"boolean_transition.karda"
            ~source:boolean_source))
    "the privacy selector claimed the Boolean transition source";
  assert_true
    (not (K.claims_source ~filename:"cardano.karda"
            ~source:"imports:`PlutusV3;"))
    "the privacy selector claimed a Cardano source";
  (* Lexical selection survives an invalid initializer: admission, not
     selection, refuses it. *)
  let bad_init =
    replace_once source "`status;0b" "`status;7" in
  assert_true
    (K.claims_source ~filename:"privacy_bulletin_board.k" ~source:bad_init)
    "the selector let an invalid claimed initializer fall through";
  assert_true (rejected "privacy_bulletin_board.k" bad_init)
    "a numeric status initializer was admitted"

let test_reference_and_typed_ids () =
  let source = read fixture_path in
  let checked = checked_of fixture_path source in
  let contract = P.contract checked in
  assert_true (contract.P.frontend = "karda") "frontend identity changed";
  assert_true (contract.P.target = P.Midnight_zkir_v1) "target changed";
  assert_true (contract.P.span.P.filename = fixture_path)
    "contract source filename was not preserved";
  assert_true (contract.P.span.P.line_start = 1
               && contract.P.span.P.line_end = 37)
    "contract source span does not cover the reference fixture";
  assert_true (List.length contract.P.declarations = 10)
    ("declaration count changed: "
     ^ string_of_int (List.length contract.P.declarations));
  assert_true (List.length (ledger_cells checked) = 3)
    "ledger cell count changed";
  let ledger_names =
    List.map (fun (d : P.declaration) -> d.P.name) (ledger_cells checked) in
  assert_true (ledger_names = [ "status"; "message"; "author" ])
    "ledger symbols were not preserved";
  assert_true
    (List.map (fun (e : P.entry) -> e.P.name) contract.P.entries
     = [ "post"; "clear" ])
    "export order or entry names changed";
  let post = List.nth contract.P.entries 0 in
  let clear = List.nth contract.P.entries 1 in
  assert_true (post.P.result_type = P.Unit && clear.P.result_type = P.Unit)
    "entries must return unit";
  (* The reference board keeps one post argument and zero clear
     arguments: ledger-bound parameters alias their cells. *)
  assert_true (List.length post.P.arguments = 1)
    "post lost its public message argument";
  assert_true (clear.P.arguments = [])
    "clear gained an argument";
  let check_entry entry writes_expected effects_expected =
    let fetches = List.filter (function
      | P.Fetch_witness _ -> true | _ -> false) entry.P.effects in
    assert_true (List.length fetches = 1)
      (entry.P.name ^ " lost its ordered witness fetch");
    (match fetches with
     | [ P.Fetch_witness { callback; _ } ] ->
         assert_true (callback = "GET-LOCAL-WITNESS")
           "the enrolled callback identity changed"
     | _ -> fail "unreachable");
    let writes = List.filter (function
      | P.Write_public _ -> true | _ -> false) entry.P.effects in
    assert_true (List.length writes = writes_expected)
      (entry.P.name ^ " lost an ordered disclosure write");
    assert_true (List.length entry.P.effects = effects_expected)
      (entry.P.name ^ " effect count changed");
    (match List.rev entry.P.effects with
     | P.Return_unit _ :: _ -> ()
     | _ -> fail (entry.P.name ^ " does not return unit after its writes"));
    assert_true (entry.P.span.P.filename = fixture_path
                 && entry.P.span.P.line_start >= 1)
      "entry source location was not preserved"
  in
  check_entry post 3 7;
  check_entry clear 3 8;
  (* The tainted author-equality guard is a rejecting guard, admitted. *)
  let has_auth_guard = List.exists (function
    | P.Require { code; _ } -> code = "BB-AUTH-001"
    | _ -> false) clear.P.effects in
  assert_true has_auth_guard "the clear author guard was lost";
  (* Declaration identities: every reference resolves to a declared id
     with an exact source span. *)
  let ids =
    List.map (fun (d : P.declaration) -> d.P.id) contract.P.declarations in
  assert_true
    (List.length (List.sort_uniq compare ids) = List.length ids)
    "declaration identities are not unique";
  List.iter (fun (d : P.declaration) ->
    assert_true (d.P.span.P.filename = fixture_path
                 && d.P.span.P.line_start >= 1)
      ("declaration " ^ d.P.name ^ " lost its source span"))
    contract.P.declarations;
  (* Provenance retains identifiers without source text. *)
  let provenance = P.provenance checked in
  let rendered = Yojson.Safe.to_string provenance in
  assert_true (String.length rendered > 0) "provenance rendering failed"

let test_domain_and_codes_are_not_admission_keys () =
  let source = read fixture_path in
  (* A different 10-byte domain and different guard codes still check:
     domain contents and board-specific guard identity are reference
     values, not admission rules. *)
  let varied =
    source
    |> fun s -> replace_once s "\"bboard:pk:\"" "\"other:dom:\""
    |> fun s -> replace_once s "\"BB-POST-001\"" "\"XX-POST-42\""
    |> fun s -> replace_once s "\"BB-CLEAR-001\"" "\"XX-CLEAR-42\""
    |> fun s -> replace_once s "\"BB-AUTH-001\"" "\"XX-AUTH-42\"" in
  let contract = P.contract (checked_of fixture_path varied) in
  assert_true (List.length contract.P.entries = 2)
    "renamed domain/codes broke admission";
  (* A different-width typed domain also checks: hashing accepts any
     typed byte domain. *)
  let wide_domain =
    source
    |> fun s -> replace_once s "boardPk:MidnightV1.bytes10["
         "boardPk:MidnightV1.bytes12["
    |> fun s -> replace_once s "\"bboard:pk:\"" "\"bboard:pk:xy\"" in
  let contract = P.contract (checked_of fixture_path wide_domain) in
  assert_true (List.length contract.P.entries = 2)
    "a general typed hash domain was refused"

let test_renamed_names () =
  let source = read fixture_path in
  let renamed =
    source
    |> fun s -> replace_all s "boardPk" "domainTag"
    |> fun s -> replace_all s "secret" "s1"
    |> fun s -> replace_all s "`post" "`publish"
    |> fun s -> replace_all s ";post;" ";publish;"
    |> fun s -> replace_once s "post:{" "publish:{"
    |> fun s -> replace_all s "postEntry" "publishEntry" in
  let contract = P.contract (checked_of fixture_path renamed) in
  assert_true
    (List.map (fun (e : P.entry) -> e.P.name) contract.P.entries
     = [ "publish"; "clear" ])
    "renamed entry symbols were not retained";
  assert_true
    (List.exists
       (fun (d : P.declaration) -> d.P.name = "domainTag")
       contract.P.declarations)
    "renamed domain declaration was not retained"

let test_general_single_write_and_uint () =
  let seal = {|imports:`MidnightV1;

flag:MidnightV1.ledgerBoolean[`flag;0b];

seal:{[flagNow]
  require["SEAL-001";flagNow=0b];
  MidnightV1.disclosedWrite[`flag;1b]
};

sealEntry:MidnightV1.entry[`seal;seal;MidnightV1.params[MidnightV1.ledgerParam[`flagNow;`flag]]];
MidnightV1.export[`seal;sealEntry];
|} in
  let contract = P.contract (checked_of "seal.k" seal) in
  assert_true (List.length contract.P.entries = 1)
    "the single-write circuit was refused";
  let bump = {|imports:`MidnightV1;

counter:MidnightV1.ledgerUint64[`counter;0;9];

bump:{[current]
  require["BUMP-001";current=0];
  MidnightV1.disclosedWrite[`counter;1]
};

bumpEntry:MidnightV1.entry[`bump;bump;MidnightV1.params[MidnightV1.ledgerParam[`current;`counter]]];
MidnightV1.export[`bump;bumpEntry];
|} in
  let contract = P.contract (checked_of "bump.k" bump) in
  assert_true (List.length contract.P.entries = 1)
    "the bounded unsigned circuit was refused"

let test_rejections () =
  let source = read fixture_path in
  let cases = [
    "missing disclosure",
    replace_once source "MidnightV1.disclosedWrite[`status;1b]"
      "MidnightV1.write[`status;1b]";
    "unsupported callback width",
    replace_once source "witnessCallback32" "witnessCallback16";
    "wrong ledger width",
    replace_once source "ledgerBytes32" "ledgerBytes17";
    "overlong exact literal",
    replace_once source "\"bboard:pk:\"" "\"bboard:pk:x\"";
    "use before assignment",
    replace_once source "require[\"BB-POST-001\";statusNow=0b]"
      "require[\"BB-POST-001\";key=key]";
    "cross-entry local",
    replace_once source "w2:MidnightV1.disclosedWrite[`message;`blankMessage]"
      "w2:MidnightV1.disclosedWrite[`message;proposed]";
    "raw witness publication",
    replace_once source "w2:MidnightV1.disclosedWrite[`message;proposed]"
      "w2:MidnightV1.disclosedWrite[`message;secret]";
    "numeric status comparison",
    replace_once source "statusNow=0b" "statusNow=0";
    "numeric status write",
    replace_once source "w1:MidnightV1.disclosedWrite[`status;1b]"
      "w1:MidnightV1.disclosedWrite[`status;1]";
    "seq3 out of source order",
    replace_once source "MidnightV1.seq3[w1;w2;w3]"
      "MidnightV1.seq3[w2;w1;w3]";
    "seq3 consumes a write twice",
    replace_once source "MidnightV1.seq3[w1;w2;w3]"
      "MidnightV1.seq3[w1;w1;w3]";
    "seq3 names no write action",
    replace_once source "MidnightV1.seq3[w1;w2;w3]"
      "MidnightV1.seq3[w1;w2;w9]";
    "hash of non-bytes",
    replace_once source "persistentHash[`boardPk;`secret]"
      "persistentHash[`boardPk;statusNow]";
    "unknown callback descriptor",
    replace_once source "fetchWitness[`getWitness]"
      "fetchWitness[`missing]";
    "unknown ledger symbol",
    replace_once source "disclosedWrite[`status;1b]"
      "disclosedWrite[`other;1b]";
    "ambiguous cross-entry repeat",
    replace_once source "key:MidnightV1.persistentHash[`boardPk;`secret]"
      "key:MidnightV1.fetchWitness[`getWitness]";
    "ledger symbol collides with binding",
    replace_once source "status:MidnightV1.ledgerBoolean[`status;0b]"
      "status:MidnightV1.ledgerBoolean[`boardPk;0b]";
  ] in
  List.iter (fun (label, text) ->
    assert_true (rejected fixture_path text) (label ^ " was admitted"))
    cases;
  assert_true (rejected fixture_path (source ^ "junk"))
    "trailing q tokens were silently ignored"

let () =
  test_claims_source ();
  test_reference_and_typed_ids ();
  test_domain_and_codes_are_not_admission_keys ();
  test_renamed_names ();
  test_general_single_write_and_uint ();
  test_rejections ();
  print_endline
    "Karda Midnight privacy: typed post/clear admission, general \
     single-write/uint circuits, and source rejection controls passed"
