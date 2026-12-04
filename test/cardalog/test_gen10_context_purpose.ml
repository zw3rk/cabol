(** GEN-10 — typed Cardano purpose atom and user-named Constr dispatch.

    A purpose fact [purpose(certifying).] (or [script_purpose(...)]) gates
    always-accept on that ScriptInfo constructor. GEN-7 [go.] without a
    purpose fact stays Spending always-accept. Catalog spellings
    [purpose("fc00")] / [purpose(fc00)] fail closed.

    Two-arm Constr dispatch compiles with user heads [take] / [drop] and
    source tags; [fc05_claim] / [try_fc05_claim_exact] are not required.
    Named [try_fc05_*] / [try_fc06_*] matchers remain as fallbacks.
    GEN-5 mint-only still compiles. Extra ghost still fail-closes. *)

open OUnit2
open Cabol_cardalog
open Cabol_backend

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module Purpose = Cabol_kernel.Script_context
module Pv3 = Cabol_common.Plutus_v3

let current_policy_hex = "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let decode_hex hex =
  match Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex " ^ hex)

let current_policy = decode_hex current_policy_hex

let diagnostic_codes (out : Compile.compile_outcome) =
  String.concat " "
    (List.map (fun (d : Diagnostic.t) -> d.code) out.diagnostics)

let diagnostic_text (out : Compile.compile_outcome) =
  String.concat "; " (List.map Diagnostic.to_string out.diagnostics)

let compile_surface ~name source =
  try Surface.compile ~name source
  with Invalid_argument message ->
    {
      Compile.artifacts = None;
      diagnostics =
        [
          Diagnostic.error ~code:"CLOG-LC2-E-SHAPE" ~message
            ~origin:Diagnostic.Lowering ~language_id:"cardalog" ();
        ];
    }

let assert_not_shape ~label source =
  let out = compile_surface ~name:label source in
  assert_bool (label ^ ": must not refuse as CLOG-LC2-E-SHAPE")
    (not (includes (diagnostic_codes out) "CLOG-LC2-E-SHAPE"));
  out

let assert_arts ~label source =
  let out = assert_not_shape ~label source in
  match out.Compile.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (label ^ ": compile failed: " ^ diagnostic_codes out ^ " "
       ^ diagnostic_text out)

let write path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents)

let with_temp_pair ~prefix source k =
  let input = Filename.temp_file prefix ".clog" in
  let output = Filename.temp_file prefix ".uplc" in
  write input source;
  (try Sys.remove output with Sys_error _ -> ());
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun path -> try Sys.remove path with Sys_error _ -> ())
        [ input; output; output ^ ".map" ])
    (fun () -> k input output)

let go_fact_source = "pred go() is semidet.\ngo.\n"

let proposing_purpose_source =
  "pred go() is semidet.\n\
   script_purpose(proposing).\n\
   go.\n"

let mint_go_source =
  "pred mints_exactly_one() is semidet.\n\
   pred go() is semidet.\n\
   go :- mints_exactly_one.\n"

let extra_ghost_fact_source =
  "pred go() is semidet.\n\
   pred ghost(integer::in) is semidet.\n\
   go.\n\
   ghost(1).\n"

let extra_ghost_goal_source =
  "pred always_accept() is semidet.\n\
   pred ghost() is semidet.\n\
   pred go() is semidet.\n\
   go :- always_accept, ghost.\n"

let purpose_fc00_quoted_source =
  "pred go() is semidet.\n\
   purpose(\"fc00\").\n\
   go.\n"

let purpose_fc00_atom_source =
  "pred go() is semidet.\n\
   purpose(fc00).\n\
   go.\n"

(* User heads take/drop; source tags 2/3. No fc05_claim / claim_tag /
   selected_claim catalog names. *)
let take_drop_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_redeemer_constr(integer::out) is semidet.\n\
   pred take_tag(integer::in) is semidet.\n\
   pred drop_tag(integer::in) is semidet.\n\
   pred box_datum(payment_key_hash::out, integer::out) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred selected_take(integer::out) is semidet.\n\
   pred selected_drop(integer::out) is semidet.\n\
   pred take(integer::out) is semidet.\n\
   pred drop(payment_key_hash::out) is semidet.\n\
   \n\
   take_tag(2).\n\
   drop_tag(3).\n\
   \n\
   selected_take(Action) :- tx_redeemer_constr(Action), take_tag(Action).\n\
   selected_drop(Action) :- tx_redeemer_constr(Action), drop_tag(Action).\n\
   take(Lower) :- selected_take(Action), box_datum(Owner, Unlock), \
   tx_signatory(Owner), tx_validity_lower(Lower), Lower >= Unlock.\n\
   drop(Pkh) :- selected_drop(Action), box_datum(Pkh, Unlock), \
   tx_signatory(Pkh).\n"

let spending_ctx () =
  F.to_script_context_data ~signatories:[] ~output_addrs:[] ~validity_lower:0
    (F.c01_accept_fixture ())

let minting_ctx ~entries ~input_refs =
  F.to_script_context_data
    ~mint:(F.data_mint_value entries)
    ~input_refs
    (F.Minting
       {
         currency_symbol = current_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let known_purposes =
  [
    Purpose.Spending;
    Purpose.Minting;
    Purpose.Rewarding;
    Purpose.Certifying;
    Purpose.Voting;
    Purpose.Proposing;
  ]

let script_info_shape = function
  | Purpose.Spending -> (Pv3.ScriptInfo.spending_tag, 2)
  | Purpose.Minting -> (Pv3.ScriptInfo.minting_tag, 1)
  | Purpose.Rewarding -> (Pv3.ScriptInfo.rewarding_tag, 1)
  | Purpose.Certifying -> (Pv3.ScriptInfo.certifying_tag, 2)
  | Purpose.Voting -> (Pv3.ScriptInfo.voting_tag, 1)
  | Purpose.Proposing -> (Pv3.ScriptInfo.proposing_tag, 2)

let pubkey_credential pkh = U.Constr (Z.zero, [ U.B (Bytes.of_string pkh) ])

let dummy_tx_cert = U.Constr (Z.zero, [ pubkey_credential "cert-cred" ])

let dummy_voter = U.Constr (Z.zero, [ pubkey_credential "voter-pkh" ])

(* ProposalProcedure = Constr 0 [deposit; returnAddr; govAction] (the repo
   ledger law, src/pascard/gov_boundary.ml); InfoAction = Constr 6 []. *)
let dummy_proposal_procedure =
  U.Constr
    ( Z.zero,
      [ U.I Z.zero; pubkey_credential "proposal-cred"; U.Constr (Z.of_int 6, []) ]
    )

let script_info_of_purpose purpose =
  let tag, _arity = script_info_shape purpose in
  match purpose with
  | Purpose.Spending -> (
      match spending_ctx () with
      | U.Constr (_, [ _; _; ((U.Constr _) as script_info) ]) -> script_info
      | _ -> assert_failure "spending fixture is not a ScriptContext Constr")
  | Purpose.Minting ->
      U.Constr (Z.of_int tag, [ U.B (Bytes.of_string current_policy) ])
  | Purpose.Rewarding ->
      U.Constr (Z.of_int tag, [ pubkey_credential "reward-cred" ])
  | Purpose.Certifying ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_tx_cert ])
  | Purpose.Voting -> U.Constr (Z.of_int tag, [ dummy_voter ])
  | Purpose.Proposing ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_proposal_procedure ])

let with_script_info script_info =
  match spending_ctx () with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "spending fixture is not a ScriptContext Constr"

let context_of_purpose purpose =
  match purpose with
  | Purpose.Spending -> spending_ctx ()
  | Purpose.Minting -> minting_ctx ~entries:[] ~input_refs:[]
  | Purpose.Rewarding | Purpose.Certifying | Purpose.Voting | Purpose.Proposing
    ->
      with_script_info (script_info_of_purpose purpose)

let eval_ok arts ctx = Eval_reference.evaluate_validator_with_data arts ctx

let assert_purpose_gated_accept ~label arts selected =
  assert_equal ~msg:(label ^ " residual mode")
    (Some Backend_artifacts.Residual) arts.Backend_artifacts.residual_mode;
  let uplc = String.lowercase_ascii arts.Backend_artifacts.uplc_text in
  assert_bool (label ^ ": UPLC must not bake FC00 catalog names")
    (not (includes uplc "fc00"));
  List.iter
    (fun purpose ->
      let name = Purpose.purpose_to_string purpose in
      let data = context_of_purpose purpose in
      if Purpose.purpose_equal purpose selected then
        assert_bool (label ^ ": " ^ name ^ " accepts")
          (Eval_reference.is_unit_success (eval_ok arts data))
      else
        assert_bool (label ^ ": " ^ name ^ " rejects")
          (Eval_reference.is_failure (eval_ok arts data)))
    known_purposes

let assert_spending_always_accept ~label arts =
  assert_purpose_gated_accept ~label arts Purpose.Spending

let assert_refused ~label source =
  let surface = compile_surface ~name:label source in
  assert_equal ~msg:(label ^ " surface publishes no artifact") None
    surface.Compile.artifacts;
  with_temp_pair ~prefix:("cardalog-gen10-" ^ label ^ "-") source
    (fun input output ->
      match
        Cardalog_tooling.compile_public_structured ~input_file:input
          ~output_file:output
      with
      | Ok _ -> assert_failure (label ^ " public compile unexpectedly succeeded")
      | Error failure ->
          assert_bool (label ^ " public compile must not emit UPLC")
            (not (Sys.file_exists output));
          assert_bool (label ^ " must not lower a named vault residual")
            (not
               (includes
                  (String.lowercase_ascii failure.Cardalog_tooling.message)
                  "try_fc05_claim_exact")));
  surface

let assert_purpose_unstated ~label source =
  let out = assert_refused ~label source in
  let text = String.lowercase_ascii (diagnostic_text out) in
  assert_bool
    (label ^ " must locate purpose unstated (or equivalent), got: "
   ^ diagnostic_text out)
    (includes text "purpose unstated"
    || includes text "not a cardano"
    || includes text "script purpose"
    || includes (diagnostic_codes out) "CLOG-E2783");
  assert_bool (label ^ " must not silently Spending")
    (out.Compile.artifacts = None);
  assert_bool (label ^ " must not emit a vault residual")
    (not
       (includes text "try_fc05_claim_exact"
       || includes text "unknown vault action"))

(* Spending ScriptContext with Constr redeemer + Just-datum fields. *)
let spending_script_info datum =
  let open Cabol_common.Plutus_v3 in
  U.Constr
    ( Z.of_int ScriptInfo.spending_tag,
      [
        U.Constr
          (Z.zero, [ U.B (Bytes.of_string (String.make 32 't')); U.I Z.zero ]);
        U.Constr (Z.of_int Maybe.just_tag, [ datum ]);
      ] )

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext"

let with_outputs outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let open Cabol_common.Plutus_v3 in
      let fields =
        List.mapi
          (fun index field ->
            if index = TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext with 16-field TxInfo"

let dispatch_context ~redeemer ~signatories ~outputs ~lower ~datum () =
  let base =
    F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
      (F.Spending
         {
           tx_id = "tx";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = lower;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "unused";
         })
  in
  let outs =
    List.map (fun (pkh, lovelace) -> F.data_teaching_txout ~address:pkh ~lovelace ())
      outputs
  in
  base
  |> with_outputs outs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info datum)

let constr_tag tag = U.Constr (Z.of_int tag, [])

let eval_dispatch_ok arts data =
  Eval_reference.is_unit_success
    (Eval_reference.evaluate_validator_with_data arts data)

let eval_dispatch_fail arts data =
  Eval_reference.is_failure
    (Eval_reference.evaluate_validator_with_data arts data)

let owner_unlock_datum ~owner ~unlock =
  U.Constr (Z.zero, [ U.B (Bytes.of_string owner); U.I (Z.of_int unlock) ])

(** Lane 94 r25 (ADDENDUM 12(3)(7)): the typed certifying route is
    retired. Certifying is a grounded locked head; the same six-way
    purpose gate now runs on the locked module. *)
let certifying_locked_source =
  ":- module(cert_probe, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   \n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   \n\
   go(script_context(_Tx, _Redeemer, certifying_script(_Index, _Cert))).\n"

let locked_arts ~label source =
  match Locked_lower.compile ~filename:(label ^ ".clog") source with
  | Error error -> assert_failure (label ^ ": locked refused " ^ error.code)
  | Ok lowered -> (
      match lowered.Locked_lower.outcome.Compile.artifacts with
      | Some arts -> arts
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let test_purpose_certifying_gates _ =
  let arts = locked_arts ~label:"purpose-certifying" certifying_locked_source in
  assert_purpose_gated_accept ~label:"purpose-certifying" arts Purpose.Certifying;
  with_temp_pair ~prefix:"cardalog-gen10-purpose-certifying-"
    certifying_locked_source (fun input output ->
      match
        Cardalog_tooling.compile_public_structured ~input_file:input
          ~output_file:output
      with
      | Error failure ->
          assert_failure
            ("certifying locked public compile failed: "
           ^ failure.Cardalog_tooling.code ^ " "
           ^ failure.Cardalog_tooling.message)
      | Ok artifact ->
          assert_bool "public compile emitted UPLC"
            (String.length artifact.Cardalog_tooling.uplc_text > 0);
          assert_bool "public compile is residual"
            (artifact.residual_mode = Some Backend_artifacts.Residual);
          assert_bool "public UPLC must not bake FC00 catalog names"
            (not
               (includes
                  (String.lowercase_ascii artifact.Cardalog_tooling.uplc_text)
                  "fc00")))

let test_purpose_proposing_gates _ =
  let arts = assert_arts ~label:"purpose-proposing" proposing_purpose_source in
  assert_purpose_gated_accept ~label:"purpose-proposing" arts Purpose.Proposing

let test_gen7_go_without_purpose_still_spending _ =
  assert_bool "go. fact source has no purpose fact"
    (not (includes go_fact_source "purpose"));
  let arts = assert_arts ~label:"go-fact" go_fact_source in
  assert_spending_always_accept ~label:"go-fact" arts

let test_take_drop_user_named_dispatch _ =
  assert_bool "take/drop source must not require fc05_claim"
    (not
       (includes take_drop_source "fc05_claim"
       || includes take_drop_source "fc05_cancel"
       || includes take_drop_source "claim_tag"
       || includes take_drop_source "cancel_tag"
       || includes take_drop_source "selected_claim"
       || includes take_drop_source "selected_cancel"));
  let arts = assert_arts ~label:"take-drop" take_drop_source in
  let datum = owner_unlock_datum ~owner:"owner" ~unlock:1000 in
  let ctx ~tag ~signatories ~lower =
    dispatch_context ~redeemer:(constr_tag tag) ~signatories ~outputs:[] ~lower
      ~datum ()
  in
  assert_bool "take_tag(2) + owner signer + time >= unlock accepts"
    (eval_dispatch_ok arts (ctx ~tag:2 ~signatories:[ "owner" ] ~lower:1000));
  assert_bool "Constr 0 is not frozen Claim"
    (eval_dispatch_fail arts (ctx ~tag:0 ~signatories:[ "owner" ] ~lower:1000));
  assert_bool "take_tag(2) with early validity rejects"
    (eval_dispatch_fail arts (ctx ~tag:2 ~signatories:[ "owner" ] ~lower:999));
  assert_bool "take_tag(2) with the wrong signer rejects"
    (eval_dispatch_fail arts (ctx ~tag:2 ~signatories:[ "other" ] ~lower:1000));
  assert_bool "drop_tag(3) + owner signer accepts"
    (eval_dispatch_ok arts (ctx ~tag:3 ~signatories:[ "owner" ] ~lower:0));
  assert_bool "Constr 1 is not frozen Cancel"
    (eval_dispatch_fail arts (ctx ~tag:1 ~signatories:[ "owner" ] ~lower:0))

let test_gen5_mint_only_still_compiles _ =
  let arts = assert_arts ~label:"mint-go" mint_go_source in
  assert_equal ~msg:"mint residual mode" (Some Backend_artifacts.Residual)
    arts.Backend_artifacts.residual_mode;
  let one_token = [ (current_policy, [ ("nft", 1) ]) ] in
  assert_bool "GEN-5 mint-only one-token mint accepts"
    (Eval_reference.is_unit_success
       (eval_ok arts (minting_ctx ~entries:one_token ~input_refs:[])));
  assert_bool "GEN-5 mint-only empty mint rejects"
    (Eval_reference.is_failure
       (eval_ok arts (minting_ctx ~entries:[] ~input_refs:[])));
  assert_bool "GEN-5 mint-only spending purpose rejects"
    (Eval_reference.is_failure (eval_ok arts (spending_ctx ())))

let test_extra_ghost_fail_closes _ =
  ignore (assert_refused ~label:"extra-ghost-fact" extra_ghost_fact_source);
  ignore (assert_refused ~label:"extra-ghost-goal" extra_ghost_goal_source)

let test_purpose_fc00_fail_closes _ =
  assert_purpose_unstated ~label:"purpose-quoted-fc00" purpose_fc00_quoted_source;
  assert_purpose_unstated ~label:"purpose-atom-fc00" purpose_fc00_atom_source

let () =
  run_test_tt_main
    ("GEN-10 typed purpose and user-named dispatch"
    >::: [
           "purpose(certifying). + go. compiles and purpose-gates"
           >:: test_purpose_certifying_gates;
           "script_purpose(proposing). + go. compiles and purpose-gates"
           >:: test_purpose_proposing_gates;
           "GEN-7 go. without purpose fact still Spending always-accept"
           >:: test_gen7_go_without_purpose_still_spending;
           "user-named take/drop Constr dispatch uses source tags; no fc05_claim"
           >:: test_take_drop_user_named_dispatch;
           "GEN-5 mint-only mints_exactly_one still compiles"
           >:: test_gen5_mint_only_still_compiles;
           "extra ghost fact / extra ghost goal fail-close"
           >:: test_extra_ghost_fail_closes;
           "purpose(\"fc00\") / purpose(fc00) fail-close"
           >:: test_purpose_fc00_fail_closes;
         ])
