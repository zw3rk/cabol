(* PasCard privacy source admission: complete post/clear with three ledger
   cells, exact Bytes32 callback/hash, ordered disclosures and a rejecting
   private auth guard. Mirrors the Boolean syntax-test style: plain
   asserts, no new framework. *)

let fail message = failwith message
let assert_true condition message = if not condition then fail message

module Privacy = Cabol_midnight.Privacy_input

let source = {|program PrivacyBulletinBoard;
target MidnightZkirV1;

const BoardDomain = "bboard:pk:";

ledger boardStatus: Boolean := False;
ledger currentMessage: Bytes64 := ZeroBytes64;
ledger authorKey: Bytes32 := ZeroBytes32;

witness secretKey: Bytes32;

circuit post;
params passingMessage: Bytes64;
var derivedKey: Bytes32;
begin
  require(boardStatus = False);
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  MidnightV1.write(boardStatus, True) with disclosure;
  MidnightV1.write(currentMessage, passingMessage) with disclosure;
  MidnightV1.write(authorKey, derivedKey) with disclosure;
  return unit
end;

circuit clear;
var derivedKey: Bytes32;
begin
  require(boardStatus = True);
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  require(derivedKey = authorKey);
  MidnightV1.write(boardStatus, False) with disclosure;
  MidnightV1.write(currentMessage, ZeroBytes64) with disclosure;
  MidnightV1.write(authorKey, ZeroBytes32) with disclosure;
  return unit
end.
|}

let replace_once text old replacement =
  let old_length = String.length old in
  let rec find index =
    if index + old_length > String.length text then None
    else if String.sub text index old_length = old then Some index
    else find (index + 1)
  in
  match find 0 with
  | None -> fail ("fixture fragment not found: " ^ old)
  | Some index ->
      String.sub text 0 index ^ replacement
      ^ String.sub text (index + old_length)
          (String.length text - index - old_length)

let check_source text =
  match
    Cabol_pascard.Midnight_privacy_check.check_source ~filename:"board.pas"
      ~source:text
  with
  | Ok checked -> checked
  | Error errors ->
      fail
        (String.concat "; "
           (List.map
              (fun e ->
                e.Cabol_midnight.Checked_input.code ^ ": "
                ^ e.Cabol_midnight.Checked_input.message)
              errors))

let error_codes text =
  match
    Cabol_pascard.Midnight_privacy_check.check_source ~filename:"board.pas"
      ~source:text
  with
  | Ok _ -> []
  | Error errors ->
      List.map
        (fun e -> e.Cabol_midnight.Checked_input.code)
        errors

let invalid_source text =
  match
    Cabol_pascard.Midnight_privacy_check.check_source ~filename:"board.pas"
      ~source:text
  with
  | Error _ -> true
  | Ok _ -> false

let assert_rejected_code code text =
  let codes = error_codes text in
  assert_true (codes <> []) ("accepted source, expected " ^ code);
  assert_true (List.mem code codes)
    ("missing diagnostic " ^ code ^ ", got: " ^ String.concat "," codes)

let find_decl contract name =
  List.find
    (fun (d : Privacy.declaration) -> d.name = name)
    (Privacy.contract contract).declarations

let test_reference_and_spans () =
  let checked = check_source source in
  let contract = Privacy.contract checked in
  assert_true (contract.frontend = "pascard") "frontend provenance changed";
  assert_true
    (contract.target = Privacy.Midnight_zkir_v1)
    "Midnight target changed";
  assert_true
    (contract.span.filename = "board.pas" && contract.span.col_start = 0)
    "source filename or zero-based source column was not preserved";
  assert_true
    (contract.name = "PrivacyBulletinBoard")
    "program name was not retained";
  (* const + three ledger cells + witness + one param + two entry-local
     vars; entry-local vars never cross entries. *)
  assert_true
    (List.length contract.declarations = 8)
    "declaration count changed";
  assert_true (List.length contract.entries = 2) "entry count changed";
  let post = List.nth contract.entries 0
  and clear = List.nth contract.entries 1 in
  assert_true (post.name = "post") "post entry name changed";
  assert_true (clear.name = "clear") "clear entry name changed";
  assert_true
    (post.result_type = Privacy.Unit && clear.result_type = Privacy.Unit)
    "entries must return unit";
  let status = find_decl checked "boardStatus"
  and message = find_decl checked "currentMessage"
  and author = find_decl checked "authorKey"
  and passing = find_decl checked "passingMessage" in
  assert_true
    (status.value_type = Privacy.Boolean)
    "family status is Bool, never widened";
  (match message.value_type with
  | Privacy.Bytes { width = 64; policy = Privacy.Padded } -> ()
  | _ -> fail "message cell is not padded Bytes64");
  (match author.value_type with
  | Privacy.Bytes { width = 32; policy = Privacy.Exact } -> ()
  | _ -> fail "author cell is not exact Bytes32");
  assert_true
    (post.arguments = [ passing.id ])
    "post binds exactly its own public argument";
  assert_true (clear.arguments = []) "clear takes no public argument";
  (match post.effects with
  | [ Require _; Fetch_witness _; Assign_local _; Write_public w1;
      Write_public w2; Write_public w3; Return_unit _ ] ->
      assert_true
        (w1.target = status.id && w2.target = message.id
        && w3.target = author.id)
        "post writes lost ledger declaration identities or source order"
  | _ -> fail "post effects did not retain guard/fetch/derive/write order");
  (match clear.effects with
  | [ Require _; Fetch_witness _; Assign_local _; Require _; Write_public _;
      Write_public _; Write_public _; Return_unit _ ] ->
      ()
  | _ -> fail "clear effects did not retain rejecting auth-guard order");
  (* The auth guard references the entry-local derived key and the
     ledger author cell by declaration identity. *)
  (match List.nth clear.effects 3 with
  | Require { condition = Equal (Reference (derived, _), Reference (stored, _), _); _ } ->
      assert_true (derived <> stored) "auth guard compares a cell with itself"
  | _ -> fail "clear auth guard is not a typed equality")

let test_renamed_general_subset () =
  (* No board names, guard codes or domain contents are admission rules:
     a fully renamed source with a different domain still checks. *)
  let renamed =
    source
    |> fun text -> replace_once text "PrivacyBulletinBoard" "NoticeBoard"
    |> fun text -> replace_once text "circuit post;" "circuit publish;"
    |> fun text -> replace_once text "circuit clear;" "circuit retract;"
    |> fun text -> replace_once text "BoardDomain" "KeyDomain"
    |> fun text -> replace_once text "\"bboard:pk:\"" "\"other:dm:12\""
    |> fun text -> replace_once text "boardStatus" "openFlag"
    |> fun text -> replace_once text "passingMessage" "noteText"
  in
  let checked = check_source renamed in
  let contract = Privacy.contract checked in
  assert_true (contract.name = "NoticeBoard") "renamed program was not retained";
  assert_true
    ((List.nth contract.entries 0).name = "publish")
    "renamed entry was not retained";
  (* A hash over any typed byte domain is admitted, including an inline
     literal domain of matching width. *)
  let literal_domain =
    replace_once source "PersistentHash(BoardDomain, secretKey)"
      "PersistentHash(\"bboard:pk:\", secretKey)"
  in
  ignore (check_source literal_domain)

let test_rejections () =
  let cases =
    [
      "integer parameter", replace_once source "passingMessage: Bytes64" "passingMessage: Integer";
      "integer guard", replace_once source "require(boardStatus = False)" "require(boardStatus = 0)";
      "wrong width assignment", replace_once source "derivedKey := PersistentHash(BoardDomain, secretKey)" "derivedKey := currentMessage";
      "missing disclosure", replace_once source "MidnightV1.write(boardStatus, True) with disclosure" "MidnightV1.write(boardStatus, True)";
      "unsupported callback", replace_once source "getLocalWitness()" "getOtherWitness()";
      "unknown reference", replace_once source "require(boardStatus = False)" "require(missingCell = False)";
      "direct ledger assignment", replace_once source "MidnightV1.write(boardStatus, True) with disclosure" "boardStatus := True";
      "target mismatch", replace_once source "target MidnightZkirV1" "target CardanoUplcV3";
      "missing return", replace_once source "  MidnightV1.write(authorKey, derivedKey) with disclosure;\n  return unit\nend;" "  MidnightV1.write(authorKey, derivedKey) with disclosure;\nend;";
    ]
  in
  List.iter
    (fun (label, text) -> assert_true (invalid_source text) (label ^ " was accepted"))
    cases;
  assert_rejected_code "PASCARD-PRIVACY-DISCLOSURE"
    (replace_once source "MidnightV1.write(boardStatus, True) with disclosure"
       "MidnightV1.write(boardStatus, True)");
  assert_rejected_code "PASCARD-PRIVACY-WITNESS-CALLBACK"
    (replace_once source "getLocalWitness()" "getOtherWitness()");
  assert_rejected_code "PASCARD-PRIVACY-UNKNOWN-REFERENCE"
    (replace_once source "require(boardStatus = False)" "require(missingCell = False)");
  (* Entry-local bindings never cross entries. *)
  assert_rejected_code "PASCARD-PRIVACY-UNKNOWN-REFERENCE"
    (replace_once source "require(boardStatus = True);"
       "require(passingMessage = passingMessage);\n  require(boardStatus = True);");
  (* Use before assignment is refused at the shared boundary. *)
  assert_rejected_code "MIDNIGHT-DEFINITE-ASSIGNMENT"
    (replace_once source
       "  secretKey := MidnightV1.getLocalWitness();\n\
       \  derivedKey := PersistentHash(BoardDomain, secretKey);\n\
       \  require(derivedKey = authorKey);"
       "  require(derivedKey = authorKey);\n\
       \  secretKey := MidnightV1.getLocalWitness();\n\
       \  derivedKey := PersistentHash(BoardDomain, secretKey);");
  (* A private condition enclosing a public write is refused, while the
     rejecting auth guard stays admitted (see reference test). *)
  assert_rejected_code "MIDNIGHT-PRIVATE-CONTROL"
    (replace_once source "MidnightV1.write(boardStatus, True) with disclosure;"
       "if derivedKey = authorKey then begin\n\
       \    MidnightV1.write(boardStatus, True) with disclosure;\n\
       \  end;");
  assert_rejected_code "MIDNIGHT-PRIVATE-CONTROL"
    (replace_once source "MidnightV1.write(boardStatus, True) with disclosure;"
       "if derivedKey = authorKey then return unit;");
  (* Frontend restriction: raw witness bytes are never published, even
     with an explicit disclosure. *)
  assert_rejected_code "PASCARD-PRIVACY-WITNESS-DISCLOSURE"
    (replace_once source "MidnightV1.write(authorKey, derivedKey) with disclosure;"
       "MidnightV1.write(authorKey, secretKey) with disclosure;")

let test_comments_and_trailing_tokens () =
  let commented = "// frontend comment\n" ^ source in
  ignore (check_source commented);
  assert_true (invalid_source (source ^ " trailing"))
    "trailing source tokens were silently ignored"

let test_selection () =
  let claims text =
    Cabol_pascard.Midnight_privacy_check.claims_source ~filename:"selector.pas"
      ~source:text
  in
  assert_true (claims source) "privacy source was missed";
  assert_true
    (not
       (claims
          {|program BooleanTransition;
target MidnightZkirV1;
circuit transition;
ledger accepting: Boolean := False;
params proposed: Boolean;
begin
  require(accepting <> proposed);
  MidnightV1.write(accepting, proposed);
  return unit
end.
|}))
    "Boolean transition source selected the privacy route";
  assert_true
    (not (claims "program Example; witness x: Boolean; begin return unit end."))
    "source without a disclosure write selected the privacy route"

let () =
  test_reference_and_spans ();
  test_renamed_general_subset ();
  test_rejections ();
  test_comments_and_trailing_tokens ();
  test_selection ();
  print_endline
    "PasCard privacy syntax/checker: complete post/clear, typed effects and rejection controls passed"
