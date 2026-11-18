(* AdaBasic check-class directives on the general vesting route. *)

open OUnit2

module CP = Cabol_common.Check_policy
module Cli = Cabol_adabasic.Adabasic_canonical_cli
module Diag = Cabol_backend.Diagnostic

let fixture =
  let root =
    match Sys.getenv_opt "ADABASIC_WORKSPACE_ROOT" with
    | Some root -> root
    | None -> Sys.getcwd ()
  in
  Filename.concat root "test/family/locked_fc01/family_vesting_claim.abas"

let read path = In_channel.with_open_text path In_channel.input_all

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let diag_text diags =
  String.concat "\n" (List.map Diag.to_string diags)

let uplc_of outcome =
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics) ->
      arts.Cabol_backend.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        ("compile failed: " ^ diag_text outcome.Cabol_backend.Compile.diagnostics)

let policy_off name =
  match CP.add_unchecked CP.empty_cli name with
  | Error msg -> assert_failure msg
  | Ok cli -> CP.merge ~cli ~source:[]

let insert_after_target line src =
  match String.split_on_char '\n' src with
  | contract :: target :: rest ->
      String.concat "\n" (contract :: target :: line :: rest)
  | _ -> assert_failure "fixture has no TARGET line"

let pure_source =
  "CONTRACT PureAccept\n\
   TARGET PlutusV3\n\
   VALIDATOR Main\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_source_pragma _ =
  let src = insert_after_target "PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK" (read fixture) in
  match Cabol_adabasic.Syntax_parser.parse ~filename:"pragma.abas" src with
  | Error error ->
      assert_failure (Cabol_adabasic.Syntax.error_to_string error)
  | Ok program ->
      let policy = CP.merge ~cli:CP.empty_cli ~source:program.checks in
      assert_bool "ledger off" (not policy.CP.ledger_context);
      assert_bool "fault stays" policy.CP.fault_guards;
      assert_bool "purpose stays" policy.CP.purpose;
      let lines = CP.warning_lines policy in
      assert_equal ~printer:string_of_int 1 (List.length lines);
      assert_bool "location" (contains (List.hd lines) "pragma.abas:3:1");
      assert_bool "class" (contains (List.hd lines) "ledger-context")

let test_unknown_pragma _ =
  let src = insert_after_target "PRAGMA SUPPRESS NOPE" (read fixture) in
  match Cabol_adabasic.Syntax_parser.parse ~filename:"bad.abas" src with
  | Ok _ -> assert_failure "unknown pragma was accepted"
  | Error error ->
      let text = Cabol_adabasic.Syntax.error_to_string error in
      assert_bool "ledger" (contains text "LEDGER_CONTEXT_CHECK");
      assert_bool "fault" (contains text "FAULT_GUARD_CHECK");
      assert_bool "purpose" (contains text "PURPOSE_CHECK")

let test_checked_beats_source _ =
  let src =
    insert_after_target "PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK" (read fixture)
  in
  match Cabol_adabasic.Syntax_parser.parse ~filename:"audit.abas" src with
  | Error error ->
      assert_failure (Cabol_adabasic.Syntax.error_to_string error)
  | Ok program -> (
      match CP.add_checked CP.empty_cli "all" with
      | Error msg -> assert_failure msg
      | Ok cli ->
          let policy = CP.merge ~cli ~source:program.checks in
          assert_bool "all on" (not (CP.any_off policy));
          assert_equal [] (CP.warning_lines policy))

let test_on_is_not_a_form _ =
  let src = insert_after_target "PRAGMA SUPPRESS PURPOSE_CHECK ON" (read fixture) in
  match Cabol_adabasic.Syntax_parser.parse ~filename:"on.abas" src with
  | Ok _ -> assert_failure "ON was accepted as a pragma"
  | Error error ->
      let text = Cabol_adabasic.Syntax.error_to_string error in
      assert_bool "form" (contains text "PRAGMA SUPPRESS")

let test_pure_refuses _ =
  let outcome =
    Cli.compile_source_with ~check_policy:(policy_off "purpose")
      ~filename:"pure.abas" pure_source
  in
  let text = diag_text outcome.Cabol_backend.Compile.diagnostics in
  assert_bool "refusal" (contains text "refuses unchecked check classes");
  assert_bool "route" (contains text "pure");
  assert_bool "class" (contains text "purpose")

let test_command_line_origin _ =
  let src = read fixture in
  let outcome =
    Cli.compile_source_with ~check_policy:(policy_off "purpose") ~filename:fixture
      src
  in
  let _ = uplc_of outcome in
  let lines = CP.warning_lines (policy_off "purpose") in
  assert_bool "command line" (contains (List.hd lines) "command line")

let test_default_identical _ =
  let plain = Cli.compile_source_with ~filename:fixture (read fixture) in
  let forced =
    Cli.compile_source_with ~check_policy:CP.all_on ~filename:fixture (read fixture)
  in
  assert_equal ~printer:(fun s -> s) (uplc_of plain) (uplc_of forced)

let o1 = Cabol_common.Optimization_level.O1

let uplc_o1 ?check_policy ~filename src =
  uplc_of (Cli.compile_source_with ?check_policy ~requested_optimization:o1 ~filename src)

let test_classes_change_uplc _ =
  let base = uplc_of (Cli.compile_source_with ~filename:fixture (read fixture)) in
  List.iter
    (fun name ->
      let got =
        uplc_of
          (Cli.compile_source_with ~check_policy:(policy_off name) ~filename:fixture
             (read fixture))
      in
      assert_bool (name ^ " UPLC unchanged") (got <> base))
    [ "ledger-context"; "purpose" ]

(** D2 reject-kind rule (2026-11-05): at the default O3 level the rule
    already drops every probe [fault-guards off] would drop, so turning
    that class off is a no-op there; at -O1 (D2 off) it still changes the
    output. *)
let test_fault_guards_off_noop_at_default _ =
  let base = uplc_of (Cli.compile_source_with ~filename:fixture (read fixture)) in
  let off =
    uplc_of
      (Cli.compile_source_with ~check_policy:(policy_off "fault-guards") ~filename:fixture
         (read fixture))
  in
  assert_equal ~printer:(fun s -> s) base off;
  let base_o1 = uplc_o1 ~filename:fixture (read fixture) in
  let off_o1 =
    uplc_o1 ~check_policy:(policy_off "fault-guards") ~filename:fixture
      (read fixture)
  in
  assert_bool "fault-guards off at O1 changed nothing" (off_o1 <> base_o1)

(** D2 reject-kind rule (2026-11-05): at the default O3 level the plain
    source's probes are dropped by the rule, so it coincides with the
    suppress-pragma source; at -O1 the pragma still restores the named
    checks. *)
let test_directive_changes_uplc _ =
  let src = read fixture in
  let off_src = insert_after_target "PRAGMA SUPPRESS FAULT_GUARD_CHECK" src in
  let on_uplc = uplc_of (Cli.compile_source_with ~filename:fixture src) in
  let off_uplc =
    uplc_of (Cli.compile_source_with ~filename:"fault.abas" off_src)
  in
  assert_equal ~printer:(fun s -> s) on_uplc off_uplc;
  let on_o1 = uplc_o1 ~filename:fixture src in
  let off_o1 = uplc_o1 ~filename:"fault.abas" off_src in
  assert_bool "directive dropped a guard at O1" (on_o1 <> off_o1)

(** Lane 96 r4 (ruling 18 opt-out): the forward routes project the
    ledger-context envelope when the class is off. One pin per twin
    route: the unchecked compile succeeds and differs from the checked
    one; the program's own checks still accept/reject by name at default
    and -O1; a dropped-check mutant (extra context field) accepts; the
    purpose-tag mismatch still rejects by name. *)

module U = Cabol_uplc.Uplc_ast
module Sc = Cabol_kernel.Sc_fixture
module Eval = Cabol_backend.Eval_reference

let key_h = String.make 28 '\171'
let key_o = String.make 28 '\205'

let signer_src =
  Printf.sprintf
    "CONTRACT T\n\
     TARGET PlutusV3\n\
     VALIDATOR V SPENDING\n\
     REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\"))\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
    (String.concat "" (List.init 28 (fun _ -> "ab")))

let deadline_src =
  "CONTRACT T\n\
   TARGET PlutusV3\n\
   VALIDATOR V SPENDING\n\
   REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(1000)\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let count_src =
  Printf.sprintf
    "CONTRACT T\n\
     TARGET PlutusV3\n\
     VALIDATOR V SPENDING\n\
     REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\")) AND \
     TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\"))\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
    (String.concat "" (List.init 28 (fun _ -> "ab")))
    (String.concat "" (List.init 28 (fun _ -> "cd")))

let paid_src =
  Printf.sprintf
    "CONTRACT T\n\
     TARGET PlutusV3\n\
     VALIDATOR V SPENDING\n\
     CONTEXT Ctx AS SCRIPTCONTEXT\n\
     REQUIRE VALUE_PAID_TO_AT_LEAST(PaymentKeyHash(\"%s\"), 40)\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
    (String.concat "" (List.init 28 (fun _ -> "ab")))

let policy_off2 a b =
  match CP.add_unchecked CP.empty_cli a with
  | Error msg -> assert_failure msg
  | Ok cli -> (
      match CP.add_unchecked cli b with
      | Error msg -> assert_failure msg
      | Ok cli2 -> CP.merge ~cli:cli2 ~source:[])

let ledger_off = policy_off "ledger-context"

let compile_uplc ?check_policy ?(opt = `Default) ~filename src =
  let out =
    match opt with
    | `Default -> Cli.compile_source_with ?check_policy ~filename src
    | `O1 ->
        Cli.compile_source_with ?check_policy
          ~requested_optimization:Cabol_common.Optimization_level.O1 ~filename
          src
  in
  uplc_of out

let spec =
  Sc.Spending
    {
      tx_id = "ruling-18";
      out_index = 0;
      redeemer_int = 0;
      deadline_posix_ms = 0;
      lovelace_have = 0;
      lovelace_need = 0;
      datum_beneficiary = "";
    }

let ctx_signers signatories =
  Sc.to_script_context_data ~signatories spec

let ctx_validity lower =
  Sc.to_script_context_data ~validity_lower:lower spec

let paid_output lovelace =
  U.Constr
    ( Z.of_int 0,
      [
        Sc.data_ledger_address ~pkh:key_h;
        Sc.data_map_value_ada ~lovelace;
        U.Constr (Z.of_int 0, []);
        U.Constr (Z.of_int 1, []);
      ] )

let ctx_paid outs =
  let base = Sc.to_script_context_data ~signatories:[ key_h ] spec in
  match base with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
      match txinfo with
      | U.Constr (t, fields) when List.length fields = 16 ->
          let fields' =
            List.mapi (fun i f -> if i = 2 then U.DataList outs else f) fields
          in
          U.Constr (tag, [ U.Constr (t, fields'); redeemer; script_info ])
      | _ -> assert_failure "pin: expected 16-field TxInfo")
  | _ -> assert_failure "pin: expected ScriptContext"

let ctx_arity4 ctx =
  match ctx with
  | U.Constr (tag, fields) ->
      U.Constr (tag, fields @ [ U.I (Z.of_int 0) ])
  | _ -> assert_failure "pin: expected Constr context"

let ctx_si_tag0 ctx =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; U.Constr (_, si_fields) ]) ->
      U.Constr (tag, [ txinfo; redeemer; U.Constr (Z.of_int 0, si_fields) ])
  | _ -> assert_failure "pin: expected ScriptContext with ScriptInfo"

let named_reject = "Failure(\"error term\")"

let check_accept label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  assert_bool
    (label ^ ": expected accept, got " ^ Eval.string_of_outcome outcome)
    (Eval.is_unit_success outcome)

let check_named_reject label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  assert_equal ~msg:(label ^ ": expected the named check")
    ~printer:(fun s -> s) named_reject
    (Eval.string_of_outcome outcome)

let compile_arts ~check_policy ?(opt = `Default) ~filename src =
  let out =
    match opt with
    | `Default -> Cli.compile_source_with ~check_policy ~filename src
    | `O1 ->
        Cli.compile_source_with ~check_policy
          ~requested_optimization:Cabol_common.Optimization_level.O1 ~filename
          src
  in
  match out.Cabol_backend.Compile.artifacts with
  | Some arts
    when not
           (Cabol_backend.Diagnostic.has_error
              out.Cabol_backend.Compile.diagnostics) ->
      arts
  | _ ->
      assert_failure
        ("pin compile failed: "
        ^ diag_text out.Cabol_backend.Compile.diagnostics)

(** One route's opt-out pin: unchecked compiles and differs; user cells
    agree at default and -O1; the dropped envelope mutant accepts; the
    wrong-purpose mutant still rejects by name. *)
let route_pin ~route ~filename src ~accept ~reject =
  let checked = compile_uplc ~filename src in
  let unchecked = compile_uplc ~check_policy:ledger_off ~filename src in
  assert_bool (route ^ ": unchecked UPLC identical to checked")
    (unchecked <> checked);
  List.iter
    (fun opt ->
      let arts = compile_arts ~check_policy:ledger_off ~opt ~filename src in
      check_accept (route ^ " accept") arts accept;
      check_named_reject (route ^ " reject") arts reject;
      check_accept (route ^ " arity4 accepts") arts (ctx_arity4 accept))
    [ `Default; `O1 ];
  let arts = compile_arts ~check_policy:ledger_off ~filename src in
  check_named_reject (route ^ " wrong purpose") arts (ctx_si_tag0 accept)

let test_opt_out_structural_signer _ =
  route_pin ~route:"structural-signer" ~filename:"opt-signer.abas" signer_src
    ~accept:(ctx_signers [ key_h ]) ~reject:(ctx_signers [ key_o ])

let test_opt_out_structural_deadline _ =
  route_pin ~route:"structural-deadline" ~filename:"opt-deadline.abas"
    deadline_src ~accept:(ctx_validity 1000) ~reject:(ctx_validity 999)

let test_opt_out_core_count _ =
  route_pin ~route:"core-count" ~filename:"opt-count.abas" count_src
    ~accept:(ctx_signers [ key_h; key_o ]) ~reject:(ctx_signers [ key_h ])

let test_opt_out_context_paid _ =
  route_pin ~route:"context-paid" ~filename:"opt-paid.abas" paid_src
    ~accept:(ctx_paid [ paid_output 50 ])
    ~reject:(ctx_paid [ paid_output 39 ])

(** Refusal pins: fault-guards off still refuses on every forward route,
    naming only that class when ledger-context is off alongside it. *)
let test_opt_out_refusals _ =
  let fault = policy_off "fault-guards" in
  let both = policy_off2 "ledger-context" "fault-guards" in
  List.iter
    (fun (route, filename, src) ->
      let outcome =
        Cli.compile_source_with ~check_policy:fault ~filename src
      in
      let text = diag_text outcome.Cabol_backend.Compile.diagnostics in
      assert_bool (route ^ ": no refusal") (contains text "refuses unchecked check classes");
      assert_bool (route ^ ": route") (contains text route);
      assert_bool (route ^ ": class") (contains text "fault-guards");
      let outcome2 =
        Cli.compile_source_with ~check_policy:both ~filename src
      in
      let text2 = diag_text outcome2.Cabol_backend.Compile.diagnostics in
      assert_bool (route ^ ": combined no refusal")
        (contains text2 "refuses unchecked check classes");
      assert_bool (route ^ ": combined names fault-guards")
        (contains text2 "fault-guards");
      assert_bool (route ^ ": combined leaks ledger-context")
        (not (contains text2 "ledger-context")))
    [
      ("structural", "opt-signer.abas", signer_src);
      ("structural", "opt-deadline.abas", deadline_src);
      ("core", "opt-count.abas", count_src);
      ("context", "opt-paid.abas", paid_src);
    ]

(** Lane 98 (Fable r3 N1): the core IF and enrolled shapes have no
    projected lowering. With ledger-context off they refuse with the
    located [ABAS-CHECK-ROUTE] naming the class — never the misleading
    E2401/CTX-CORE of routes that never owned these bodies — at default
    and -O1. The checked builds still compile. *)
let core_if_src =
  Printf.sprintf
    "CONTRACT T\n\
     TARGET PlutusV3\n\
     VALIDATOR V SPENDING\n\
     IF TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\")) THEN\n\
     ACCEPT\n\
     ELSE\n\
     REJECT \"unsigned\"\n\
     END IF\n\
     END VALIDATOR\n\
     END CONTRACT\n"
    (String.concat "" (List.init 28 (fun _ -> "ab")))

let core_certifying_accept_src =
  "CONTRACT T\n\
   TARGET PlutusV3\n\
   VALIDATOR V CERTIFYING\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let check_route_refusal ~route ~filename src =
  ignore (compile_uplc ~filename src);
  List.iter
    (fun opt ->
      let outcome =
        match opt with
        | `Default -> Cli.compile_source_with ~check_policy:ledger_off ~filename src
        | `O1 ->
            Cli.compile_source_with ~check_policy:ledger_off
              ~requested_optimization:Cabol_common.Optimization_level.O1
              ~filename src
      in
      let text = diag_text outcome.Cabol_backend.Compile.diagnostics in
      assert_bool (route ^ ": no ABAS-CHECK-ROUTE") (contains text "ABAS-CHECK-ROUTE");
      assert_bool (route ^ ": names the class") (contains text "ledger-context");
      assert_bool (route ^ ": route") (contains text ("route " ^ route));
      assert_bool (route ^ ": misleading E2401") (not (contains text "E2401"));
      assert_bool
        (route ^ ": misleading CTX-CORE")
        (not (contains text "CTX-CORE"));
      assert_bool
        (route ^ ": artifact despite refusal")
        (outcome.Cabol_backend.Compile.artifacts = None))
    [ `Default; `O1 ]

let test_opt_out_core_if_refuses _ =
  check_route_refusal ~route:"core" ~filename:"opt-core-if.abas" core_if_src

let test_opt_out_core_enrolled_refuses _ =
  check_route_refusal ~route:"core" ~filename:"opt-core-enrolled.abas"
    core_certifying_accept_src

(** Lane 98 r2 (Fable r1 B1): the four purpose-gated CONTEXT ACCEPT programs
    honour the ledger-context opt-out — the core route falls through to the
    context route, which lowers them as a raw projection with a tag-only
    purpose gate. Flag and in-source PRAGMA agree at default and -O1: the
    own purpose accepts, the wrong (Spending) purpose rejects by name, and
    the dropped-check envelope mutant accepts. *)
module SCT = Cabol_kernel.Script_context

let dummy_credential =
  U.Constr (Z.zero, [ U.B (Bytes.of_string (String.make 28 'c')) ])

let dummy_tx_cert = U.Constr (Z.zero, [ dummy_credential ])
let dummy_voter = U.Constr (Z.zero, [ dummy_credential ])
let dummy_gov_action = U.Constr (Z.of_int 6, [])

let dummy_proposal =
  U.Constr (Z.zero, [ U.I Z.zero; dummy_credential; dummy_gov_action ])

let script_info_of_purpose purpose =
  let tag = SCT.script_info_tag purpose in
  match purpose with
  | SCT.Rewarding -> U.Constr (Z.of_int tag, [ dummy_credential ])
  | SCT.Certifying ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_tx_cert ])
  | SCT.Voting -> U.Constr (Z.of_int tag, [ dummy_voter ])
  | SCT.Proposing ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_proposal ])
  | SCT.Spending | SCT.Minting ->
      assert_failure "B1 pin: Spending/Minting need no purpose-gate context"

let with_script_info script_info = function
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ ->
      assert_failure "B1 pin: expected ScriptContext Constr [txinfo; redeemer; ScriptInfo]"

let context_accept_src purpose =
  Printf.sprintf
    "CONTRACT T\n\
     TARGET PlutusV3\n\
     VALIDATOR V\n\
     %s CONTEXT Ctx\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
    purpose

let context_accept_pragma_src purpose =
  Printf.sprintf
    "CONTRACT T\n\
     TARGET PlutusV3\n\
     PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK\n\
     VALIDATOR V\n\
     %s CONTEXT Ctx\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
    purpose

let test_context_accept_opt_out purpose sc_purpose =
  let src = context_accept_src purpose in
  let pragma_src = context_accept_pragma_src purpose in
  let base =
    "opt-context-accept-" ^ String.lowercase_ascii purpose
  in
  let checked = compile_uplc ~filename:(base ^ ".abas") src in
  List.iter
    (fun opt ->
      let flag_uplc =
        compile_uplc ~check_policy:ledger_off ~opt
          ~filename:(base ^ ".abas") src
      in
      let pragma_uplc =
        compile_uplc ~opt ~filename:(base ^ "-pragma.abas") pragma_src
      in
      assert_bool
        (purpose ^ ": unchecked UPLC identical to checked")
        (flag_uplc <> checked);
      assert_equal
        ~msg:(purpose ^ ": PRAGMA differs from the flag")
        ~printer:(fun s -> s)
        flag_uplc pragma_uplc;
      let arts =
        compile_arts ~check_policy:ledger_off ~opt
          ~filename:(base ^ ".abas") src
      in
      let own_ctx =
        with_script_info (script_info_of_purpose sc_purpose)
          (ctx_signers [ key_h ])
      in
      check_accept (purpose ^ " own purpose accepts") arts own_ctx;
      check_named_reject
        (purpose ^ " spending rejects")
        arts (ctx_signers [ key_h ]);
      check_accept
        (purpose ^ " arity4 accepts")
        arts (ctx_arity4 own_ctx))
    [ `Default; `O1 ]

let test_opt_out_context_accept_certifying _ =
  test_context_accept_opt_out "CERTIFYING" SCT.Certifying

let test_opt_out_context_accept_rewarding _ =
  test_context_accept_opt_out "REWARDING" SCT.Rewarding

let test_opt_out_context_accept_voting _ =
  test_context_accept_opt_out "VOTING" SCT.Voting

let test_opt_out_context_accept_proposing _ =
  test_context_accept_opt_out "PROPOSING" SCT.Proposing

(** Lane 99 item 2: the pure route takes no context and proves no checks,
    so [--unchecked=ledger-context] (flag and PRAGMA) compiles it
    unchanged — byte-identical at default and -O1 — instead of refusing. *)
let test_pure_ledger_context_compiles_unchanged _ =
  List.iter
    (fun opt ->
      let checked = compile_uplc ~opt ~filename:"pure.abas" pure_source in
      let unchecked =
        compile_uplc ~opt ~check_policy:ledger_off ~filename:"pure.abas"
          pure_source
      in
      assert_equal ~msg:"pure: unchecked differs from checked"
        ~printer:(fun s -> s) checked unchecked;
      let pragma_src =
        insert_after_target "PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK" pure_source
      in
      let pragma =
        compile_uplc ~opt ~filename:"pure-pragma.abas" pragma_src
      in
      assert_equal ~msg:"pure: PRAGMA differs from the flag"
        ~printer:(fun s -> s) checked pragma)
    [ `Default; `O1 ]

(** Lane 99 item 2: the rewarding route honours [--unchecked=ledger-context].
    Only the ScriptContext/TxInfo envelope drops (unchecked UPLC differs);
    the ScriptInfo, payload and leg checks stay (own cells, arity4 accepts
    only unchecked, wrong purpose rejects by name); flag and PRAGMA agree;
    the checked artifact stays strict — all at default and -O1. *)
let rewarding_key_src =
  Printf.sprintf
    "CONTRACT T\n\
     TARGET PlutusV3\n\
     TYPE RewardPayload AS RECORD\n\
     PayTo AS Credential\n\
     END TYPE\n\
     VALIDATOR Claim\n\
     REWARDING CONTEXT Ctx\n\
     WITH PAYLOAD AS RewardPayload\n\
     REQUIRE REWARD_PAYS_TO_KEY(PaymentKeyHash(\"%s\"))\n\
     ACCEPT\n\
     END WITH\n\
     END VALIDATOR\n\
     END CONTRACT\n"
    (String.concat "" (List.init 28 (fun _ -> "ab")))

let rewarding_script_info_for key =
  U.Constr
    ( Z.of_int (SCT.script_info_tag SCT.Rewarding),
      [ U.Constr (Z.zero, [ U.B (Bytes.of_string key) ]) ] )

let reward_payload key =
  U.Constr
    (Z.zero, [ U.Constr (Z.zero, [ U.B (Bytes.of_string key) ]) ])

let ctx_rewarding key =
  match ctx_signers [] with
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr
        (tag, [ txinfo; reward_payload key; rewarding_script_info_for key ])
  | _ -> assert_failure "pin: expected ScriptContext"

let test_opt_out_rewarding _ =
  let src = rewarding_key_src in
  let filename = "opt-rewarding.abas" in
  let checked = compile_uplc ~filename src in
  let unchecked = compile_uplc ~check_policy:ledger_off ~filename src in
  assert_bool "rewarding: unchecked UPLC identical to checked"
    (unchecked <> checked);
  let pragma_src =
    insert_after_target "PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK" src
  in
  let pragma = compile_uplc ~filename:"opt-rewarding-pragma.abas" pragma_src in
  assert_equal ~msg:"rewarding: PRAGMA differs from the flag"
    ~printer:(fun s -> s) unchecked pragma;
  let accept = ctx_rewarding key_h in
  let reject = ctx_rewarding key_o in
  List.iter
    (fun opt ->
      let arts = compile_arts ~check_policy:ledger_off ~opt ~filename src in
      check_accept "rewarding accept" arts accept;
      check_named_reject "rewarding key" arts reject;
      check_accept "rewarding arity4 accepts" arts (ctx_arity4 accept);
      check_named_reject "rewarding spending rejects" arts
        (ctx_signers [ key_h ]);
      let strict = compile_arts ~check_policy:CP.all_on ~opt ~filename src in
      check_accept "rewarding checked accept" strict accept;
      check_named_reject "rewarding checked key" strict reject;
      check_named_reject "rewarding checked arity4" strict
        (ctx_arity4 accept))
    [ `Default; `O1 ]

(** Lane 99 r2 item 2: the core enrolled route honours
    [--unchecked=ledger-context] for signer/redeemer-message bodies (the
    FC02 hello-owner shape). Only the spent-reference proof drops
    (unchecked UPLC differs); the signer and redeemer-message checks stay
    (own-purpose accept, wrong signer/redeemer and wrong purpose reject
    by name, the dropped-check envelope mutant accepts); flag and PRAGMA
    agree; the checked artifact stays strict — all at default and -O1. *)
let enrolled_signer_redeemer_src =
  Printf.sprintf
    "CONTRACT T\n\
     TARGET PlutusV3\n\
     VALIDATOR V SPENDING\n\
     REQUIRE TRANSACTION_REDEEMER_MESSAGE(\"%s\")\n\
     REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\"))\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
    "Hello, World!"
    (String.concat "" (List.init 28 (fun _ -> "ab")))

let ctx_signer_redeemer key message =
  match ctx_signers [ key ] with
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; U.B (Bytes.of_string message); script_info ])
  | _ -> assert_failure "pin: expected ScriptContext"

let test_opt_out_core_enrolled_signer_redeemer _ =
  let src = enrolled_signer_redeemer_src in
  let filename = "opt-enrolled-signer-redeemer.abas" in
  let checked = compile_uplc ~filename src in
  let unchecked = compile_uplc ~check_policy:ledger_off ~filename src in
  assert_bool "enrolled signer/redeemer: unchecked UPLC identical to checked"
    (unchecked <> checked);
  let pragma_src =
    insert_after_target "PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK" src
  in
  let pragma =
    compile_uplc ~filename:"opt-enrolled-signer-redeemer-pragma.abas"
      pragma_src
  in
  assert_equal ~msg:"enrolled signer/redeemer: PRAGMA differs from the flag"
    ~printer:(fun s -> s) unchecked pragma;
  let accept = ctx_signer_redeemer key_h "Hello, World!" in
  let wrong_signer = ctx_signer_redeemer key_o "Hello, World!" in
  let wrong_message = ctx_signer_redeemer key_h "Goodbye, World!" in
  List.iter
    (fun opt ->
      let arts = compile_arts ~check_policy:ledger_off ~opt ~filename src in
      check_accept "enrolled signer/redeemer accept" arts accept;
      check_named_reject "enrolled signer/redeemer wrong signer" arts
        wrong_signer;
      check_named_reject "enrolled signer/redeemer wrong message" arts
        wrong_message;
      check_accept "enrolled signer/redeemer arity4 accepts" arts
        (ctx_arity4 accept);
      check_named_reject "enrolled signer/redeemer wrong purpose" arts
        (ctx_si_tag0 accept);
      let strict = compile_arts ~check_policy:CP.all_on ~opt ~filename src in
      check_accept "enrolled signer/redeemer checked accept" strict accept;
      check_named_reject "enrolled signer/redeemer checked wrong signer"
        strict wrong_signer;
      check_named_reject "enrolled signer/redeemer checked wrong message"
        strict wrong_message;
      check_named_reject "enrolled signer/redeemer checked arity4" strict
        (ctx_arity4 accept))
    [ `Default; `O1 ]

(** Lane 99 r2 item 2, lane 99 r3 B1 (REVIEW r2 SECURITY): the core
    enrolled route honours [--unchecked=ledger-context] for exact-one-mint
    bodies (the FC04 one-shot shape). Only the TxInfo/ScriptInfo envelope
    and payload shape gates drop (unchecked UPLC differs); EVERY user
    REQUIRE leg stays — the authority-spent membership test is the
    program's own check, not the "spent reference" SHAPE entry — so all
    four authority mutants (no inputs, an unrelated input, the authority
    TxId at the wrong index, a wrong TxId) reject by name, exactly as
    with the class on. The mint walk stays (own-policy one-token accept,
    empty and wrong-policy mints and the wrong purpose reject by name);
    flag and PRAGMA agree; the checked artifact stays strict — all at
    default and -O1. *)
let mint_policy = String.make 28 '\221'

let mint_authority_txid = String.make 32 '\017'

let mint_other_txid = String.make 32 '\042'

let minting_one_shot_src =
  Printf.sprintf
    "CONTRACT T\n\
     TARGET PlutusV3\n\
     VALIDATOR V MINTING\n\
     CONTEXT Ctx AS SCRIPTCONTEXT\n\
     WITH Ctx.SCRIPT AS MINTING\n\
     CONST AuthorityTxId AS TxId = \"%s\"\n\
     CONST AuthorityIndex AS Integer = 0\n\
     REQUIRE TRANSACTION_AUTHORITY_SPENT(AuthorityTxId, AuthorityIndex)\n\
     REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()\n\
     ACCEPT\n\
     END WITH\n\
     END VALIDATOR\n\
     END CONTRACT\n"
    (String.concat "" (List.init 64 (fun _ -> "1")))

let minting_one_shot_ctx ~entries ~input_refs =
  Sc.to_script_context_data
    ~mint:(Sc.data_mint_value entries)
    ~input_refs
    (Sc.Minting
       {
         currency_symbol = mint_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let test_opt_out_core_minting_one_shot _ =
  let src = minting_one_shot_src in
  let filename = "opt-minting-one-shot.abas" in
  let checked = compile_uplc ~filename src in
  let unchecked = compile_uplc ~check_policy:ledger_off ~filename src in
  assert_bool "minting one-shot: unchecked UPLC identical to checked"
    (unchecked <> checked);
  let pragma_src =
    insert_after_target "PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK" src
  in
  let pragma =
    compile_uplc ~filename:"opt-minting-one-shot-pragma.abas" pragma_src
  in
  assert_equal ~msg:"minting one-shot: PRAGMA differs from the flag"
    ~printer:(fun s -> s) unchecked pragma;
  let authority = [ (mint_authority_txid, 0) ] in
  let one_token = [ (mint_policy, [ ("tok", 1) ]) ] in
  let accept = minting_one_shot_ctx ~entries:one_token ~input_refs:authority in
  let no_authority = minting_one_shot_ctx ~entries:one_token ~input_refs:[] in
  let unrelated_input =
    minting_one_shot_ctx ~entries:one_token
      ~input_refs:[ (mint_other_txid, 0) ]
  in
  let wrong_index =
    minting_one_shot_ctx ~entries:one_token
      ~input_refs:[ (mint_authority_txid, 1) ]
  in
  let wrong_txid =
    minting_one_shot_ctx ~entries:one_token
      ~input_refs:[ (mint_other_txid, 1) ]
  in
  let authority_mutants =
    [
      ("no inputs", no_authority);
      ("unrelated input", unrelated_input);
      ("authority TxId at the wrong index", wrong_index);
      ("wrong TxId", wrong_txid);
    ]
  in
  let empty_mint = minting_one_shot_ctx ~entries:[] ~input_refs:authority in
  let wrong_mint =
    minting_one_shot_ctx
      ~entries:[ (mint_policy, [ ("tok", 2) ]) ]
      ~input_refs:authority
  in
  List.iter
    (fun opt ->
      let arts = compile_arts ~check_policy:ledger_off ~opt ~filename src in
      check_accept "minting one-shot accept" arts accept;
      List.iter
        (fun (name, ctx) ->
          check_named_reject ("minting one-shot unchecked " ^ name) arts ctx)
        authority_mutants;
      check_named_reject "minting one-shot empty mint" arts empty_mint;
      check_named_reject "minting one-shot wrong mint" arts wrong_mint;
      check_named_reject "minting one-shot wrong purpose" arts
        (ctx_signers [ key_h ]);
      check_accept "minting one-shot arity4 accepts" arts
        (ctx_arity4 accept);
      let strict = compile_arts ~check_policy:CP.all_on ~opt ~filename src in
      check_accept "minting one-shot checked accept" strict accept;
      List.iter
        (fun (name, ctx) ->
          check_named_reject ("minting one-shot checked " ^ name) strict ctx)
        authority_mutants;
      check_named_reject "minting one-shot checked empty mint" strict
        empty_mint;
      check_named_reject "minting one-shot checked arity4" strict
        (ctx_arity4 accept);
      let pragma_arts =
        compile_arts ~check_policy:CP.all_on ~opt
          ~filename:"opt-minting-one-shot-pragma.abas" pragma_src
      in
      check_accept "minting one-shot pragma accept" pragma_arts accept;
      List.iter
        (fun (name, ctx) ->
          check_named_reject
            ("minting one-shot pragma " ^ name)
            pragma_arts ctx)
        authority_mutants)
    [ `Default; `O1 ]

(** In-source suppression compiles to the same artifact as the flag. *)
let test_opt_out_pragma_matches_flag _ =
  let with_pragma =
    String.concat "\n"
      [
        "CONTRACT T";
        "TARGET PlutusV3";
        "PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK";
        "VALIDATOR V SPENDING";
        Printf.sprintf "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\"))"
          (String.concat "" (List.init 28 (fun _ -> "ab")));
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "";
      ]
  in
  let from_flag = compile_uplc ~check_policy:ledger_off ~filename:"opt-signer.abas" signer_src in
  let from_pragma = compile_uplc ~filename:"opt-signer-pragma.abas" with_pragma in
  assert_equal ~printer:(fun s -> s) from_flag from_pragma

let suite =
  "adabasic check policy"
  >::: [
         "source pragma" >:: test_source_pragma;
         "unknown pragma" >:: test_unknown_pragma;
         "checked beats source" >:: test_checked_beats_source;
         "ON is not a form" >:: test_on_is_not_a_form;
         "pure route refuses" >:: test_pure_refuses;
         "command line origin" >:: test_command_line_origin;
         "default identical" >:: test_default_identical;
         "classes change uplc" >:: test_classes_change_uplc;
         "fault-guards off noop at default" >:: test_fault_guards_off_noop_at_default;
         "directive changes uplc" >:: test_directive_changes_uplc;
         "opt-out structural signer" >:: test_opt_out_structural_signer;
         "opt-out structural deadline" >:: test_opt_out_structural_deadline;
         "opt-out core count" >:: test_opt_out_core_count;
         "opt-out context paid" >:: test_opt_out_context_paid;
         "opt-out refusals" >:: test_opt_out_refusals;
         "opt-out core IF refuses" >:: test_opt_out_core_if_refuses;
         "opt-out core enrolled refuses" >:: test_opt_out_core_enrolled_refuses;
         "opt-out context accept certifying"
         >:: test_opt_out_context_accept_certifying;
         "opt-out context accept rewarding"
         >:: test_opt_out_context_accept_rewarding;
         "opt-out context accept voting" >:: test_opt_out_context_accept_voting;
         "opt-out context accept proposing"
         >:: test_opt_out_context_accept_proposing;
         "opt-out pragma matches flag" >:: test_opt_out_pragma_matches_flag;
         "pure ledger-context compiles unchanged"
         >:: test_pure_ledger_context_compiles_unchanged;
         "opt-out rewarding" >:: test_opt_out_rewarding;
         "opt-out core enrolled signer/redeemer"
         >:: test_opt_out_core_enrolled_signer_redeemer;
         "opt-out core minting one-shot" >:: test_opt_out_core_minting_one_shot;
       ]

let () = run_test_tt_main suite
