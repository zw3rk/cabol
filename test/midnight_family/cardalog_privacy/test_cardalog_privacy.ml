module S = Cabol_cardalog.Midnight_privacy_syntax
module K = Cabol_cardalog.Midnight_privacy_check
module P = Cabol_midnight.Privacy_input
module C = Cabol_midnight.Checked_input

let fail message = failwith message
let assert_true condition message = if not condition then fail message

let read_fixture () =
  let channel =
    open_in_bin "test/midnight_family/fixtures/privacy_bulletin_board.clog"
  in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel))

let replace_once text before after =
  let rec locate index =
    if index + String.length before > String.length text then None
    else if String.sub text index (String.length before) = before then
      Some index
    else locate (index + 1)
  in
  match locate 0 with
  | None -> fail ("fixture fragment not found: " ^ before)
  | Some index ->
      String.sub text 0 index ^ after
      ^ String.sub text
          (index + String.length before)
          (String.length text - index - String.length before)

let replace_all text before after =
  let rec loop acc rest =
    match
      (let rec locate index =
         if index + String.length before > String.length rest then None
         else if String.sub rest index (String.length before) = before
         then Some index
         else locate (index + 1)
       in
       locate 0)
    with
    | None -> acc ^ rest
    | Some index ->
        loop
          (acc ^ String.sub rest 0 index ^ after)
          (String.sub rest
             (index + String.length before)
             (String.length rest - index - String.length before))
  in
  loop "" text

let filename = "privacy_bulletin_board.clog"

let checked text =
  match K.check_source ~filename ~source:text with
  | Ok checked -> checked
  | Error errors ->
      fail
        (String.concat "; "
           (List.map (fun d -> d.C.code ^ ": " ^ d.C.message) errors))

let rejected text =
  match K.check_source ~filename ~source:text with
  | Error _ -> true
  | Ok _ -> false

let rejection_codes text =
  match K.check_source ~filename ~source:text with
  | Error errors -> List.map (fun d -> d.C.code) errors
  | Ok _ -> fail "mutated source was accepted"

let first_code text =
  match K.check_source ~filename ~source:text with
  | Error (first :: _) -> first.C.code
  | Error [] -> fail "empty diagnostic list"
  | Ok _ -> fail "mutated source was accepted"

let assert_code expected text label =
  let got = first_code text in
  assert_true
    (String.equal got expected)
    (label ^ ": expected rejection " ^ expected ^ " but got " ^ got)

let first_span_filename text =
  match K.check_source ~filename ~source:text with
  | Error (first :: _) -> first.C.span.C.filename
  | Error [] -> fail "empty diagnostic list"
  | Ok _ -> fail "mutated source was accepted"

let test_claims () =
  let source = read_fixture () in
  assert_true
    (S.claims_source ~filename ~source)
    "the privacy selector missed the approved bulletin-board source";
  assert_true
    (K.claims_source ~filename ~source)
    "the privacy checker entry point does not claim its own fixture";
  let boolean_channel =
    open_in_bin "test/midnight_family/fixtures/boolean_transition.clog"
  in
  let boolean_source =
    Fun.protect ~finally:(fun () -> close_in_noerr boolean_channel)
      (fun () ->
        really_input_string boolean_channel
          (in_channel_length boolean_channel))
  in
  assert_true
    (not
       (S.claims_source ~filename:"boolean_transition.clog"
          ~source:boolean_source))
    "the privacy selector claimed the finite Boolean source";
  assert_true
    (not
       (S.claims_source ~filename:"cardano.clog"
          ~source:"parent(a, b).\nchild(b, c).\n"))
    "the privacy selector claimed a Cardano source"

let test_admission () =
  let contract = P.contract (checked (read_fixture ())) in
  assert_true (contract.P.frontend = "cardalog") "frontend identity changed";
  assert_true
    (contract.P.name = "private_bulletin_board")
    "contract name changed";
  assert_true
    (contract.P.target = P.Midnight_zkir_v1)
    "target changed";
  assert_true
    (contract.P.span.P.filename = filename)
    "contract source filename was lost";
  assert_true
    (List.length contract.P.declarations = 8)
    "declaration count changed (3 ledger + 3 post locals + 2 clear locals)";
  assert_true
    (List.length contract.P.entries = 2)
    "entry count changed";
  let declaration name =
    match
      List.find_opt
        (fun (d : P.declaration) -> String.equal d.P.name name)
        contract.P.declarations
    with
    | Some d -> d
    | None -> fail ("declaration not found: " ^ name)
  in
  let status = declaration "board_status" in
  assert_true
    (status.P.value_type = P.Boolean
    && status.P.storage = P.Public_ledger
    && status.P.initial_value = P.Bool false)
    "status cell changed";
  let message = declaration "current_message" in
  assert_true
    (message.P.value_type = P.Bytes { width = 64; policy = P.Padded }
    && message.P.initial_value = P.Bytes_lit (String.make 64 '\000'))
    "message cell is not the zero-padded Bytes64 cell";
  let author = declaration "author_key" in
  assert_true
    (author.P.value_type = P.Bytes { width = 32; policy = P.Exact })
    "author cell is not the exact Bytes32 cell";
  let passing = declaration "passing_message" in
  assert_true
    (passing.P.storage = P.Public_argument
    && passing.P.initial_value = P.Absent)
    "passing message is not a public argument";
  let secret_post = declaration "secret_key" in
  assert_true
    (secret_post.P.storage = P.Witness)
    "post secret is not witness storage";
  let post =
    match
      List.find_opt
        (fun (e : P.entry) -> String.equal e.P.name "post_message")
        contract.P.entries
    with
    | Some entry -> entry
    | None -> fail "post entry not found"
  in
  assert_true
    (post.P.arguments = [ passing.P.id ])
    "post arguments changed";
  assert_true
    (post.P.result_type = P.Unit)
    "post result changed";
  (match post.P.effects with
  | [
    P.Reject_if _;
    P.Fetch_witness { P.callback = callback; _ };
    P.Assign_local { P.value = P.Hash _; _ };
    P.Write_public _;
    P.Write_public _;
    P.Write_public _;
    P.Return_unit _;
  ] ->
      assert_true
        (String.equal callback "GET-LOCAL-WITNESS")
        "post witness callback changed"
  | _ ->
      fail
        "post effects did not retain guard, fetch, derive, three ordered \
         disclosed writes and unit return");
  let clear =
    match
      List.find_opt
        (fun (e : P.entry) -> String.equal e.P.name "clear_message")
        contract.P.entries
    with
    | Some entry -> entry
    | None -> fail "clear entry not found"
  in
  assert_true (clear.P.arguments = []) "clear arguments changed";
  (match clear.P.effects with
  | [
    P.Reject_if _;
    P.Fetch_witness _;
    P.Assign_local { P.value = P.Hash _; _ };
    P.Require { P.code = code; _ };
    P.Write_public _;
    P.Write_public _;
    P.Write_public _;
    P.Return_unit _;
  ] ->
      assert_true
        (String.equal code "BB-AUTH-001")
        "clear author requirement code changed"
  | _ ->
      fail
        "clear effects did not retain guard, fetch, derive, author \
         requirement, three ordered disclosed writes and unit return")

let test_renamed_board_admits () =
  (* Domain contents, guard codes and every public name are carried values,
     never admission rules: a fully renamed board with another domain still
     checks. *)
  let source =
    read_fixture ()
    |> fun s -> replace_all s "private_bulletin_board" "door_board"
    |> fun s -> replace_all s "post_message" "open_door"
    |> fun s -> replace_all s "clear_message" "shut_door"
    |> fun s -> replace_all s "board_status" "door_open"
    |> fun s -> replace_all s "current_message" "door_note"
    |> fun s -> replace_all s "author_key" "door_key"
    |> fun s -> replace_all s "passing_message" "note_in"
    |> fun s -> replace_all s "secret_key" "skey"
    |> fun s -> replace_all s "derived_key" "dkey"
    |> fun s -> replace_all s "bboard:pk:" "door:key:01"
    |> fun s -> replace_all s "BB-AUTH-001" "DOOR-AUTH-9"
  in
  let contract = P.contract (checked source) in
  assert_true
    (contract.P.name = "door_board")
    "renamed contract name was not retained";
  assert_true
    (List.length contract.P.declarations = 8
    && List.length contract.P.entries = 2)
    "renamed board shape changed"

let test_duplicate_write_collapses () =
  (* Set semantics do not duplicate effects: an identical repeated write is
     still admitted with one staged write per cell. *)
  let source =
    read_fixture ()
    ^ ":- write_after_success(post_message/1, author_key, \
       local(derived_key), once, disclosed).\n"
  in
  let contract = P.contract (checked source) in
  let post =
    match
      List.find_opt
        (fun (e : P.entry) -> String.equal e.P.name "post_message")
        contract.P.entries
    with
    | Some entry -> entry
    | None -> fail "post entry not found"
  in
  let writes =
    List.filter (function P.Write_public _ -> true | _ -> false)
      post.P.effects
  in
  assert_true
    (List.length writes = 3)
    "identical duplicate write was staged twice"

let test_rejections () =
  let source = read_fixture () in
  let cases =
    [
      ( "wrong width",
        replace_once source
          ":- new_ledger(author_key, bytes32, zero32)."
          ":- new_ledger(author_key, bytes32, zero64)." );
      ( "wrong type",
        replace_once source "secret_key, bytes32, witness"
          "secret_key, uint64, witness" );
      ( "missing disclosure",
        replace_once source
          ":- write_after_success(post_message/1, board_status, \
           constant(true), once, disclosed)."
          ":- write_after_success(post_message/1, board_status, \
           constant(true), once)." );
      ( "unsupported callback",
        replace_all source "GET-LOCAL-WITNESS" "LOCAL-ORACLE" );
      ( "use before assignment",
        replace_once source "persistent_hash(\"bboard:pk:\", secret_key)"
          "persistent_hash(\"bboard:pk:\", derived_key)" );
      ( "cross-entry local",
        replace_once source
          "equal(local(derived_key), ledger(author_key))"
          "equal(local(passing_message), ledger(author_key))" );
      ( "raw witness publication",
        replace_once source
          ":- write_after_success(post_message/1, author_key, \
           local(derived_key), once, disclosed)."
          ":- write_after_success(post_message/1, author_key, \
           local(secret_key), once, disclosed)." );
      ( "contradictory writes",
        source
        ^ ":- write_after_success(post_message/1, author_key, \
           constant(zero32), once, disclosed).\n" );
      ( "numeric widening",
        replace_once source
          ":- write_after_success(post_message/1, board_status, \
           constant(true), once, disclosed)."
          ":- write_after_success(post_message/1, board_status, \
           constant(1), once, disclosed)." );
    ]
  in
  List.iter
    (fun (label, text) ->
      assert_true (rejected text) (label ^ " was accepted"))
    cases;
  (* Rejection spans stay faithful to the checked source file. *)
  (match
     K.check_source ~filename
       ~source:(snd (List.hd (List.rev cases)))
   with
  | Error (first :: _) ->
      assert_true
        (first.C.span.C.filename = filename)
        "rejection span lost the source filename"
  | _ -> fail "numeric widening case was accepted")

let test_bare_local_hash_form () =
  (* The sanctioned bare-local hash atom resolves through the entry's typed
     scope; the explicit local(...) wrapper resolves to the same contract
     shape. Only earlier locals of the same entry resolve. *)
  let source = read_fixture () in
  let declaration contract name =
    match
      List.find_opt
        (fun (d : P.declaration) -> String.equal d.P.name name)
        contract.P.declarations
    with
    | Some d -> d
    | None -> fail ("declaration not found: " ^ name)
  in
  let contract = P.contract (checked source) in
  let derived = declaration contract "derived_key" in
  assert_true
    (derived.P.storage = P.Local
    && derived.P.value_type = P.Bytes { width = 32; policy = P.Exact })
    "bare-local derived key is not the bytes32 hash local";
  let wrapped =
    replace_all source "persistent_hash(\"bboard:pk:\", secret_key)"
      "persistent_hash(\"bboard:pk:\", local(secret_key))"
  in
  let wrapped_contract = P.contract (checked wrapped) in
  assert_true
    (List.length wrapped_contract.P.declarations
     = List.length contract.P.declarations
    && List.length wrapped_contract.P.entries = 2)
    "explicit local(...) hash form diverged from the bare-local form";
  let post_derivation =
    "entry_local(post_message/1, derived_key, bytes32, \
     derived(persistent_hash(\"bboard:pk:\", secret_key)))"
  in
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-HASH-ARGUMENT"
    (replace_once source post_derivation
       "entry_local(post_message/1, derived_key, bytes32, \
        derived(persistent_hash(\"bboard:pk:\", nosuch_local)))")
    "unknown bare hash atom";
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-DEFINITE-ASSIGNMENT"
    (replace_once source post_derivation
       "entry_local(post_message/1, derived_key, bytes32, \
        derived(persistent_hash(\"bboard:pk:\", derived_key)))")
    "forward bare hash atom";
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-HASH-ARGUMENT"
    (replace_once source post_derivation
       "entry_local(post_message/1, derived_key, bytes32, \
        derived(persistent_hash(\"bboard:pk:\", author_key)))")
    "bare ledger hash atom";
  let clear_derivation =
    "entry_local(clear_message/1, derived_key, bytes32, \
     derived(persistent_hash(\"bboard:pk:\", secret_key)))"
  in
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-SCOPE"
    (replace_once source clear_derivation
       "entry_local(clear_message/1, derived_key, bytes32, \
        derived(persistent_hash(\"bboard:pk:\", passing_message)))")
    "cross-entry bare hash atom"

let test_entry_directive_ownership () =
  (* A misspelled entry name must never silently drop its guard or write:
     the authorization stays checked. *)
  let source = read_fixture () in
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-REFERENCE"
    (replace_once source "require_after_success(clear_message/1,"
       "require_after_success(clear_mesage/1,")
    "misspelled require entry";
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-REFERENCE"
    (replace_once source
       "write_after_success(clear_message/1, board_status,"
       "write_after_success(clear_mesage/1, board_status,")
    "misspelled write entry";
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-REFERENCE"
    (source
     ^ ":- entry_local(nosuch_entry/1, extra, bytes32, \
        witness('GET-LOCAL-WITNESS')).\n")
    "unknown entry local";
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-PREDICATE-ARITY"
    (replace_once source
       "ledger_argument(post_message/1, 1, board_status)"
       "ledger_argument(post_message/2, 1, board_status)")
    "wrong-arity indicator"

let test_width_bounds () =
  (* Widths are validated before any allocation: oversized, zero and
     malformed widths are located refusals, never a String.make. *)
  let source = read_fixture () in
  let ledger = ":- new_ledger(author_key, bytes32, zero32)." in
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-WIDTH"
    (replace_once source ledger
       ":- new_ledger(author_key, bytes5000, zero5000).")
    "oversized bytes type";
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-WIDTH"
    (replace_once source ledger
       ":- new_ledger(author_key, bytes32, zero5000).")
    "oversized zero initializer";
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-WIDTH"
    (replace_once source ledger
       ":- new_ledger(author_key, bytes0, zero0).")
    "zero bytes width";
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-WIDTH"
    (replace_once source "constant(zero64)" "constant(zero0)")
    "zero0 literal";
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-TYPE"
    (replace_once source ledger
       ":- new_ledger(author_key, bytesXYZ, zero32).")
    "malformed bytes width";
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-WIDTH"
    (replace_once source "persistent_hash(\"bboard:pk:\", secret_key)"
       "persistent_hash(\"bboard:pk:\", zero5000)")
    "oversized zero hash argument";
  assert_true
    (String.equal
       (first_span_filename
          (replace_once source ledger
             ":- new_ledger(author_key, bytes32, zero5000)."))
       filename)
    "width rejection span lost the source filename"

let test_wrong_target_refused () =
  (* A wrong-target privacy source is recognizably refused: it stays inside
     the privacy grammar and never falls back to the Boolean route. *)
  let source =
    replace_once (read_fixture ()) ":- target(midnight_zkir_v1)."
      ":- target(midnight_zkir_v2)."
  in
  assert_true
    (S.claims_source ~filename ~source)
    "wrong-target privacy source left the privacy grammar";
  assert_code "CARDALOG-MIDNIGHT-PRIVACY-TARGET" source "wrong target"

let test_shared_taint_law () =
  (* The declarative subset cannot express private branching, but the shared
     boundary behind this adapter still refuses it: a witness-tainted
     condition enclosing a public write stays rejected. *)
  let span : P.span =
    {
      P.filename = filename;
      P.line_start = 1;
      P.col_start = 0;
      P.line_end = 1;
      P.col_end = 1;
    }
  in
  let id ordinal : P.declaration_id = { P.frontend = "test"; P.ordinal = ordinal } in
  let status : P.declaration =
    {
      P.id = id 0;
      P.name = "status";
      P.value_type = P.Boolean;
      P.storage = P.Public_ledger;
      P.initial_value = P.Bool false;
      P.span = span;
    }
  in
  let secret : P.declaration =
    {
      P.id = id 1;
      P.name = "secret";
      P.value_type = P.Bytes { width = 32; policy = P.Exact };
      P.storage = P.Witness;
      P.initial_value = P.Absent;
      P.span = span;
    }
  in
  let flag : P.declaration =
    {
      P.id = id 2;
      P.name = "flag";
      P.value_type = P.Boolean;
      P.storage = P.Local;
      P.initial_value = P.Absent;
      P.span = span;
    }
  in
  let secret_ref = P.Reference (secret.P.id, span) in
  let tainted_condition =
    P.Equal (secret_ref, secret_ref, span)
  in
  let entry : P.entry =
    {
      P.id = id 3;
      P.name = "poke";
      P.arguments = [];
      P.effects =
        [
          P.Fetch_witness
            { P.callback = "GET-LOCAL-WITNESS"; P.target = secret.P.id;
              P.span = span };
          P.Assign_local
            { P.target = flag.P.id; P.value = tainted_condition;
              P.span = span };
          P.If
            {
              P.condition = P.Reference (flag.P.id, span);
              P.then_body =
                [
                  P.Write_public
                    {
                      P.target = status.P.id;
                      P.value = P.Bool_lit (true, span);
                      P.span = span;
                    };
                ];
              P.else_body = [];
              P.span = span;
            };
          P.Return_unit span;
        ];
      P.result_type = P.Unit;
      P.span = span;
    }
  in
  let contract : P.contract =
    {
      P.frontend = "test";
      P.name = "taint_probe";
      P.target = P.Midnight_zkir_v1;
      P.declarations = [ status; secret; flag ];
      P.entries = [ entry ];
      P.span = span;
    }
  in
  (match P.check contract with
  | Ok _ -> fail "private control over a public write was accepted"
  | Error _ -> ())

let () =
  test_claims ();
  test_admission ();
  test_renamed_board_admits ();
  test_duplicate_write_collapses ();
  test_rejections ();
  test_bare_local_hash_form ();
  test_entry_directive_ownership ();
  test_width_bounds ();
  test_wrong_target_refused ();
  test_shared_taint_law ();
  print_endline
    "CardaLog Midnight privacy source: bulletin-board admission, \
     generalization, bare-local scopes, entry ownership, width bounds and \
     rejection controls passed"
