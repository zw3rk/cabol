(* XR lane (gap-closure 2026-10-03) — the pascard rewarding boundary tests.

   Value-level, per COMMON-LAWS: each new rewarding guard
   (RewardCredIs / RewardCredIsPubKey / WithdrawsFrom / WithdrawsAtLeast)
   is compiled through the shipped public canonical route
   ([Canonical_v2.compile_source]) and evaluated on concrete Plutus V3
   ScriptContext fixtures — a REWARDING ScriptContext (Constr 2
   [Credential]) for the accepts, and the wrong-purpose cases both at
   compile time (the E013 purpose gate) and at evaluation time (a Spending
   fixture fed to a rewarding residual must reject through the runtime
   S-02 gate). Also pins: the withdrawals-map duplicate law, the
   whole-credential key match (tag + bytes against the rewarded variant — a
   same-bytes other-variant key is a different credential and never matches;
   well-formed foreign keys are skipped wherever they appear (map-lookup
   semantics, USER DECISION 2026-11-04 "Skip foreign entries");
   malformed key tags reject fail-closed), the FAM-2 identity form
   (WithdrawsFrom(Context.RewardCred)), located diagnostics for malformed
   purpose shapes and operand misplacement, and additivity (the
   GEN-7 empty [purpose rewarding] accept keeps its teaching-route
   residual; the route register shell-4 retires with the single
   retirement diagnostic). *)

open OUnit2

module B = Cabol_pascard.Surface_bridge
module CV2 = Cabol_pascard.Canonical_v2
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Diag = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Fix = Cabol_kernel.Sc_fixture

let filename = "test-xr.pascard"

(* 56 hex chars = 28 bytes (the quoted key-hash literal law, PAS-08). *)
let hex56 c = String.make 56 c
let target_hex = hex56 '1'

(* The matching fixture payload bytes: 28 bytes of 0x11 / 0x22. *)
let target_bytes = Bytes.of_string (String.init 28 (fun _ -> Char.chr 0x11))
let other_bytes = Bytes.of_string (String.init 28 (fun _ -> Char.chr 0x22))

let assert_unit ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected unit success; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_unit_success ev)

let assert_failure_outcome ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected failure; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_failure ev)

let compile_ok ~msg src =
  let outcome = CV2.compile_source ~filename src in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics)
    ->
        assert_bool
          (Printf.sprintf "%s: expected a UPLC residual" msg)
          (String.length arts.Arts.uplc_text > 0);
        arts
  | _ ->
      let diags =
        String.concat "; "
          (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
      in
      assert_failure (Printf.sprintf "%s: compile failed: [%s]" msg diags)

let parse_ok ~msg src =
  match CV2.parse ~filename src with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: expected parse success; got %s" msg
           (B.error_to_string error))

module Pascard = Cabol_pascard.Pascard

(* Lane 88 r22: every non-locked source retires at the product route
   with the single located retirement diagnostic and no artifact. *)
let retire_code = "PASC-SURFACE-RETIRED"

let retire_message =
  "older PasCard surface is not supported; write the locked surface \
   instead: `uses PlutusV3;` with `plutus v3;`, typed `params`, and entry \
   casts - see examples/pascard/README.md for the supported shape"

let assert_public_retires ~msg src =
  let out = Pascard.compile_source src in
  assert_equal ~msg:(msg ^ ": retired source produces no artifact") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun d -> d.Diag.severity = Diag.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(msg ^ ": exactly one Error diagnostic")
    ~printer:string_of_int 1 (List.length errors);
  let d = List.hd errors in
  assert_equal ~msg:(msg ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) retire_code d.Diag.code;
  assert_equal ~msg:(msg ^ ": the retirement message")
    ~printer:(fun s -> s) retire_message d.Diag.message;
  match d.Diag.primary with
  | None -> assert_failure (msg ^ ": retire diagnostic unlocated")
  | Some loc ->
      assert_equal ~msg:(msg ^ ": primary line") ~printer:string_of_int 1
        loc.Diag.line_start;
      assert_equal ~msg:(msg ^ ": primary col start") ~printer:string_of_int
        1 loc.Diag.col_start;
      assert_equal ~msg:(msg ^ ": primary col end") ~printer:string_of_int 2
        loc.Diag.col_end

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

(* Lane 88 r12 (BL-1/B2): envelope mutants shared by the twin
   batteries. TxInfo tag/arity/kind mutants off the battery accept
   context; ScriptInfo purpose/arity/kind mutants off its Rewarding
   ScriptInfo. *)
let xr_verdict ~what ev =
  if Eval.is_unit_success ev then `Accept
  else if Eval.is_failure ev then `Reject
  else
    assert_failure
      (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)

let xr_check3 ~what ~old ~off ~on (o_arts, f_arts, n_arts) ctx =
  let show = function `Accept -> "accept" | `Reject -> "reject" in
  assert_equal ~msg:("older/" ^ what) ~printer:show old
    (xr_verdict ~what:("older/" ^ what) (eval o_arts ctx));
  assert_equal ~msg:("twin-off/" ^ what) ~printer:show off
    (xr_verdict ~what:("twin-off/" ^ what) (eval f_arts ctx));
  assert_equal ~msg:("twin-on/" ^ what) ~printer:show on
    (xr_verdict ~what:("twin-on/" ^ what) (eval n_arts ctx))

let xr_txinfo_fields = function
  | U.Constr (_, U.Constr (_, fields) :: _) -> fields
  | _ -> assert_failure "xr: TxInfo not Constr"

let xr_with_txinfo tx = function
  | U.Constr (sc_tag, _ :: sc_rest) -> U.Constr (sc_tag, tx :: sc_rest)
  | _ -> assert_failure "xr: ScriptContext not Constr"

let xr_si_fields = function
  | U.Constr (_, [ _; _; U.Constr (_, fields) ]) -> fields
  | _ -> assert_failure "xr: ScriptInfo not Constr"

let xr_with_si si = function
  | U.Constr (sc_tag, [ tx; rd; _ ]) -> U.Constr (sc_tag, [ tx; rd; si ])
  | _ -> assert_failure "xr: ScriptContext not Constr"

let xr_drop_last fields =
  match List.rev fields with _ :: rest -> List.rev rest | [] -> []

(* Envelope rows for the Rewarding-cast withdrawals twins (twin 10):
   the withdrawals walks check the TxInfo tag themselves and accept
   arity variance exactly like the older rewarding route; wrong-purpose
   ScriptInfo rejects on every artifact (the Rewarding cast; the tag
   gate stays under ledger-context off); an extra ScriptInfo field
   accepts ledger-off (arity legs are ledger-envelope checks) while a
   missing field rejects even there (the Rewarding credential payload
   read faults); a non-Constr ScriptInfo faults every artifact. Each
   row: (name, older, twin-off, twin-on, context). *)
let xr_cast_envelope_rows accept_ctx =
  let tfields = xr_txinfo_fields accept_ctx in
  let sfields = xr_si_fields accept_ctx in
  let tx tag fs =
    xr_with_txinfo (U.Constr (Z.of_int tag, fs)) accept_ctx
  in
  let si tag fs = xr_with_si (U.Constr (Z.of_int tag, fs)) accept_ctx in
  let policy28 = U.B (Bytes.make 28 'p') in
  let party28 = U.B (Bytes.make 28 'q') in
  [
    ("txinfo-tag1", `Reject, `Reject, `Reject, tx 1 tfields);
    ( "txinfo-arity15",
      `Accept,
      `Accept,
      `Accept,
      tx 0 (xr_drop_last tfields) );
    ( "txinfo-arity17",
      `Accept,
      `Accept,
      `Accept,
      tx 0 (tfields @ [ U.I Z.zero ]) );
    ( "txinfo-int",
      `Reject,
      `Reject,
      `Reject,
      xr_with_txinfo (U.I (Z.of_int 7)) accept_ctx );
    ("si-minting", `Reject, `Reject, `Reject, si 0 [ policy28 ]);
    ("si-spending", `Reject, `Reject, `Reject, si 1 [ party28 ]);
    ( "si-certifying",
      `Reject,
      `Reject,
      `Reject,
      si 3
        [
          U.I Z.zero;
          U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]);
        ] );
    ( "si-voting",
      `Reject,
      `Reject,
      `Reject,
      si 4 [ U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]) ] );
    ( "si-proposing",
      `Reject,
      `Reject,
      `Reject,
      si 5 [ U.Constr (Z.one, [ policy28; U.Constr (Z.zero, []) ]) ] );
    ( "si-arity-plus1",
      `Reject,
      `Accept,
      `Reject,
      si 2 (sfields @ [ U.I Z.zero ]) );
    ( "si-arity-minus1",
      `Reject,
      `Reject,
      `Reject,
      si 2 (xr_drop_last sfields) );
    ( "si-int",
      `Reject,
      `Reject,
      `Reject,
      xr_with_si (U.I (Z.of_int 7)) accept_ctx );
  ]

(* ------------------------------------------------------------------ *)
(* Concrete V3 ScriptContext fixtures (the test_gen7 surgery, plus the *)
(* withdrawals map on TxInfo field 6).                                 *)
(* ------------------------------------------------------------------ *)

let pubkey_cred bytes = U.Constr (Z.zero, [ U.B bytes ])
let script_cred bytes = U.Constr (Z.one, [ U.B bytes ])

(* V3 wdrl keys ARE Credentials (no StakingCredential wrapper — the ledger
   cannot build a wrapped key): the entry key is the credential itself. *)
let malformed_tag_key bytes = U.Constr (Z.of_int 2, [ U.B bytes ])

(** Replace TxInfo field 6 (wdrl) wholesale. *)
let set_wdrl (wdrl : U.data) (txinfo : U.data) : U.data =
  match txinfo with
  | U.Constr (tag, fields) when List.length fields > 6 ->
      U.Constr (tag, (List.mapi (fun i f -> if i = 6 then wdrl else f) fields))
  | _ -> assert_failure "fixture TxInfo is not a 16-field Constr"

(** A REWARDING ScriptContext: Constr 0 [TxInfo; Redeemer; ScriptInfo=Constr 2
    [Credential]], with the withdrawals map set. *)
let rewarding_ctx ?(wdrl = []) ~(cred : U.data) () : U.data =
  match
    Fix.to_script_context_data ~signatories:[] ~validity_lower:0
      (Fix.Spending
         {
           tx_id = "xr-rewarding";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 0;
           lovelace_have = 100;
           lovelace_need = 0;
           datum_beneficiary = "ben";
         })
  with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      let txinfo = set_wdrl (U.Map wdrl) txinfo in
      U.Constr (tag, [ txinfo; redeemer; U.Constr (Z.of_int 2, [ cred ]) ])
  | _ -> assert_failure "spending fixture is not a ScriptContext Constr"

(** The SPENDING fixture, unmodified — the wrong-purpose evaluation case. *)
let spending_ctx () =
  Fix.to_script_context_data ~signatories:[] ~validity_lower:0
    (Fix.Spending
       {
         tx_id = "xr-spending";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = "ben";
       })

(* A V3 withdrawals entry: the key is the whole credential (tag + bytes). *)
let wdrl_entry cred lovelace = (cred, U.I (Z.of_int lovelace))

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let shell body =
  Printf.sprintf
    {|program RewardGate;
params Context
purpose rewarding;
begin
%s
  accept
end.
|}
    body

let reward_cred_is_lit operand =
  shell (Printf.sprintf "  require Context.RewardCredIs(\"%s\");" operand)

let reward_cred_is_const =
  Printf.sprintf
    {|program RewardGate;
params Context
purpose rewarding;
const target: PaymentKeyHash = "%s";
begin
  require Context.RewardCredIs(target);
  accept
end.
|}
    target_hex

let reward_cred_is_self = shell "  require Context.RewardCredIs(Context.RewardCred);"

let reward_cred_is_pub_key = shell "  require Context.RewardCredIsPubKey();"

let withdraws_from operand =
  shell (Printf.sprintf "  require Context.Tx.WithdrawsFrom(%s);" operand)

let withdraws_from_reward_cred =
  shell "  require Context.Tx.WithdrawsFrom(Context.RewardCred);"

let withdraws_from_const =
  Printf.sprintf
    {|program RewardGate;
params Context
purpose rewarding;
const target: PaymentKeyHash = "%s";
begin
  require Context.Tx.WithdrawsFrom(target);
  accept
end.
|}
    target_hex

let withdraws_at_least cred n =
  shell
    (Printf.sprintf "  require Context.Tx.WithdrawsAtLeast(%s, %d);" cred n)

let composite =
  Printf.sprintf
    {|program RewardGate;
params Context
purpose rewarding;
const target: PaymentKeyHash = "%s";
begin
  require Context.RewardCredIsPubKey();
  require Context.Tx.WithdrawsFrom(Context.RewardCred);
  require Context.Tx.WithdrawsAtLeast(Context.RewardCred, 1000);
  accept
end.
|}
    target_hex

(* Withdrawals-only composite: no PubKey demand, so a script reward can
   accept on its own script withdrawal. *)
let composite_script =
  shell
    ("  require Context.Tx.WithdrawsFrom(Context.RewardCred);\n"
     ^ "  require Context.Tx.WithdrawsAtLeast(Context.RewardCred, 1000);\n")

(* ------------------------------------------------------------------ *)
(* 1-4. RewardCredIs — value-level accept/reject.                      *)
(* ------------------------------------------------------------------ *)

let test_reward_cred_is_literal _ =
  let arts = compile_ok ~msg:"RewardCredIs(lit)" (reward_cred_is_lit target_hex) in
  (* PubKey credential carrying the target payload: accept. *)
  assert_unit ~msg:"pubkey credential matches"
    (eval arts (rewarding_ctx ~cred:(pubkey_cred target_bytes) ()));
  (* A different payload: reject. *)
  assert_failure_outcome ~msg:"other payload rejects"
    (eval arts (rewarding_ctx ~cred:(pubkey_cred other_bytes) ()));
  (* A Script (stake script) credential with the SAME payload: accept — the
     equality is on the payload bytes, not the credential variant. *)
  assert_unit ~msg:"script credential with same payload matches"
    (eval arts (rewarding_ctx ~cred:(script_cred target_bytes) ()))

let test_reward_cred_is_const _ =
  let arts = compile_ok ~msg:"RewardCredIs(const)" reward_cred_is_const in
  assert_unit ~msg:"const target matches"
    (eval arts (rewarding_ctx ~cred:(pubkey_cred target_bytes) ()));
  assert_failure_outcome ~msg:"const target vs other credential rejects"
    (eval arts (rewarding_ctx ~cred:(pubkey_cred other_bytes) ()))

let test_reward_cred_is_self _ =
  (* The FAM-2 sanity form: the credential equals itself (identity from the
     context, never a literal). *)
  let arts = compile_ok ~msg:"RewardCredIs(RewardCred)" reward_cred_is_self in
  assert_unit ~msg:"self equality accepts"
    (eval arts (rewarding_ctx ~cred:(pubkey_cred other_bytes) ()))

let test_reward_cred_is_pub_key _ =
  let arts = compile_ok ~msg:"RewardCredIsPubKey()" reward_cred_is_pub_key in
  assert_unit ~msg:"pubkey credential accepts"
    (eval arts (rewarding_ctx ~cred:(pubkey_cred target_bytes) ()));
  assert_failure_outcome ~msg:"script credential rejects (stake script)"
    (eval arts (rewarding_ctx ~cred:(script_cred target_bytes) ()))

(* ------------------------------------------------------------------ *)
(* 5-6. Withdrawals probes — value-level accept/reject.                *)
(* ------------------------------------------------------------------ *)

let test_withdraws_from_literal _ =
  let arts = compile_ok ~msg:"WithdrawsFrom(lit)" (withdraws_from ("\"" ^ target_hex ^ "\"")) in
  assert_unit ~msg:"withdrawal for the credential present"
    (eval arts
       (rewarding_ctx ~cred:(pubkey_cred target_bytes)
          ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 1000 ]
       ()));
  assert_failure_outcome ~msg:"no withdrawal for the credential"
    (eval arts
       (rewarding_ctx ~cred:(pubkey_cred target_bytes)
          ~wdrl:[ wdrl_entry (pubkey_cred other_bytes) 1000 ]
       ()));
  assert_failure_outcome ~msg:"empty withdrawals map"
    (eval arts (rewarding_ctx ~cred:(pubkey_cred target_bytes) ()));
  (* A literal operand resolves the credential variant from the rewarded
     credential: a script withdrawal by the rewarded script accepts. *)
  assert_unit ~msg:"script withdrawal by the rewarded script accepts"
    (eval arts
       (rewarding_ctx ~cred:(script_cred target_bytes)
          ~wdrl:[ wdrl_entry (script_cred target_bytes) 1000 ]
       ()));
  (* A same-bytes other-variant key is a different credential: the entry is
     skipped, the map exhausts, not-found rejects. *)
  assert_failure_outcome ~msg:"other-variant key never matches"
    (eval arts
       (rewarding_ctx ~cred:(pubkey_cred target_bytes)
          ~wdrl:[ wdrl_entry (script_cred target_bytes) 1000 ]
       ()));
  assert_failure_outcome ~msg:"other-variant key never matches (script reward)"
    (eval arts
       (rewarding_ctx ~cred:(script_cred target_bytes)
          ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 1000 ]
       ()));
  (* A malformed key tag rejects fail-closed. *)
  assert_failure_outcome ~msg:"malformed key tag rejects"
    (eval arts
       (rewarding_ctx ~cred:(pubkey_cred target_bytes)
          ~wdrl:[ (malformed_tag_key target_bytes, U.I (Z.of_int 1000)) ]
       ()));
  (* The duplicate law: a second entry for the same key is a malformed map,
     rejected rather than merged. *)
  assert_failure_outcome ~msg:"duplicate matching entry rejects"
    (eval arts
       (rewarding_ctx ~cred:(pubkey_cred target_bytes)
          ~wdrl:[
            wdrl_entry (pubkey_cred target_bytes) 1000;
            wdrl_entry (pubkey_cred target_bytes) 2000;
          ]
       ()))

let test_withdraws_from_reward_cred _ =
  let arts =
    compile_ok ~msg:"WithdrawsFrom(RewardCred)" withdraws_from_reward_cred
  in
  (* The canonical FAM-2 form: the tx must withdraw from THE credential
     being rewarded, keyed by the context read. *)
  assert_unit ~msg:"withdrawal matches the rewarded credential"
    (eval arts
       (rewarding_ctx ~cred:(pubkey_cred target_bytes)
          ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 500 ]
       ()));
  (* The script variant is a whole-credential match too: a script reward
     accepts its own script withdrawal. *)
  assert_unit ~msg:"script withdrawal matches the rewarded script credential"
    (eval arts
       (rewarding_ctx ~cred:(script_cred target_bytes)
          ~wdrl:[ wdrl_entry (script_cred target_bytes) 500 ]
       ()));
  assert_failure_outcome ~msg:"withdrawal keyed by another credential"
    (eval arts
       (rewarding_ctx ~cred:(pubkey_cred target_bytes)
          ~wdrl:[ wdrl_entry (pubkey_cred other_bytes) 500 ]
       ()));
  assert_failure_outcome ~msg:"same bytes, other variant, is another credential"
    (eval arts
       (rewarding_ctx ~cred:(pubkey_cred target_bytes)
          ~wdrl:[ wdrl_entry (script_cred target_bytes) 500 ]
       ()))

let test_withdraws_at_least _ =
  let arts =
    compile_ok ~msg:"WithdrawsAtLeast"
      (withdraws_at_least ("\"" ^ target_hex ^ "\"") 1000)
  in
  assert_unit ~msg:"withdrawal exactly at the minimum"
    (eval arts
       (rewarding_ctx ~cred:(pubkey_cred target_bytes)
          ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 1000 ]
       ()));
  assert_unit ~msg:"withdrawal above the minimum"
    (eval arts
       (rewarding_ctx ~cred:(pubkey_cred target_bytes)
          ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 2000 ]
       ()));
  assert_failure_outcome ~msg:"withdrawal below the minimum (999 < 1000)"
    (eval arts
       (rewarding_ctx ~cred:(pubkey_cred target_bytes)
          ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 999 ]
       ()));
  (* The script variant carries the same bound: at/above accept, below
     rejects — the whole-credential match is variant-sensitive. *)
  assert_unit ~msg:"script withdrawal exactly at the minimum"
    (eval arts
       (rewarding_ctx ~cred:(script_cred target_bytes)
          ~wdrl:[ wdrl_entry (script_cred target_bytes) 1000 ]
       ()));
  assert_unit ~msg:"script withdrawal above the minimum"
    (eval arts
       (rewarding_ctx ~cred:(script_cred target_bytes)
          ~wdrl:[ wdrl_entry (script_cred target_bytes) 2000 ]
       ()));
  assert_failure_outcome ~msg:"script withdrawal below the minimum"
    (eval arts
       (rewarding_ctx ~cred:(script_cred target_bytes)
          ~wdrl:[ wdrl_entry (script_cred target_bytes) 999 ]
       ()));
  assert_failure_outcome ~msg:"same-bytes other-variant entry fails the bound"
    (eval arts
       (rewarding_ctx ~cred:(pubkey_cred target_bytes)
          ~wdrl:[ wdrl_entry (script_cred target_bytes) 5000 ]
       ()));
  assert_failure_outcome ~msg:"missing entry is quantity 0, fails the bound"
    (eval arts
       (rewarding_ctx ~cred:(pubkey_cred target_bytes)
          ~wdrl:[ wdrl_entry (pubkey_cred other_bytes) 5000 ]
       ()))

let test_composite _ =
  let arts = compile_ok ~msg:"composite" composite in
  assert_unit ~msg:"composite accepts on the matching fixture"
    (eval arts
       (rewarding_ctx ~cred:(pubkey_cred target_bytes)
          ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 1000 ]
       ()));
  assert_failure_outcome ~msg:"composite rejects a stake-script credential"
    (eval arts
       (rewarding_ctx ~cred:(script_cred target_bytes)
          ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 1000 ]
       ()))

let test_composite_script _ =
  (* Withdrawals-only composite on a script reward: the whole-credential
     match carries both guards. *)
  let arts = compile_ok ~msg:"script composite" composite_script in
  assert_unit ~msg:"script composite accepts its own script withdrawal"
    (eval arts
       (rewarding_ctx ~cred:(script_cred target_bytes)
          ~wdrl:[ wdrl_entry (script_cred target_bytes) 1000 ]
       ()));
  assert_failure_outcome ~msg:"script composite rejects below the minimum"
    (eval arts
       (rewarding_ctx ~cred:(script_cred target_bytes)
          ~wdrl:[ wdrl_entry (script_cred target_bytes) 999 ]
       ()));
  assert_failure_outcome ~msg:"script composite rejects the other variant"
    (eval arts
       (rewarding_ctx ~cred:(script_cred target_bytes)
          ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 1000 ]
       ()))

(* ------------------------------------------------------------------ *)
(* 6b. Skip-foreign map-lookup cells (USER DECISION 2026-11-04 "Skip   *)
(* foreign entries"). Only the queried credential's entry counts; a   *)
(* well-formed V3 Credential key that is not the queried one is        *)
(* SKIPPED wherever it appears. Malformed keys fail closed in either   *)
(* position: before own the walk aborts before reaching own; after own *)
(* the walk continues past the match (the duplicate-law scan) and      *)
(* aborts at the malformed key.                                        *)
(* ------------------------------------------------------------------ *)

let test_withdraws_skip_foreign _ =
  let own = pubkey_cred target_bytes in
  let foreign = pubkey_cred other_bytes in
  let xtag = script_cred target_bytes in
  let mal = malformed_tag_key target_bytes in
  let s_own = script_cred target_bytes in
  let s_foreign = script_cred other_bytes in
  let s_xtag = pubkey_cred target_bytes in
  let wf_lit =
    compile_ok ~msg:"WithdrawsFrom(lit)" (withdraws_from ("\"" ^ target_hex ^ "\""))
  in
  let wf_const = compile_ok ~msg:"WithdrawsFrom(const)" withdraws_from_const in
  let wf_rc =
    compile_ok ~msg:"WithdrawsFrom(RewardCred)" withdraws_from_reward_cred
  in
  let wal_lit =
    compile_ok ~msg:"WithdrawsAtLeast(lit)"
      (withdraws_at_least ("\"" ^ target_hex ^ "\"") 1000)
  in
  let wal_rc =
    compile_ok ~msg:"WithdrawsAtLeast(RewardCred)"
      (withdraws_at_least "Context.RewardCred" 1000)
  in
  let comp = compile_ok ~msg:"composite" composite in
  let comp_sc = compile_ok ~msg:"script composite" composite_script in
  let pk_probes =
    [ ("lit", wf_lit); ("const", wf_const); ("RewardCred", wf_rc) ]
  in
  (* Presence probes: foreign-first then own accepts on every operand kind. *)
  List.iter
    (fun (name, arts) ->
      assert_unit ~msg:("foreign-first then own accepts (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:own
              ~wdrl:[ wdrl_entry foreign 1000; wdrl_entry own 1000 ]
           ())))
    pk_probes;
  (* Presence probes: own then foreign accepts. *)
  List.iter
    (fun (name, arts) ->
      assert_unit ~msg:("own then foreign accepts (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:own
              ~wdrl:[ wdrl_entry own 1000; wdrl_entry foreign 1000 ]
           ())))
    pk_probes;
  (* Presence probes: foreign-only rejects. *)
  List.iter
    (fun (name, arts) ->
      assert_failure_outcome ~msg:("foreign-only rejects (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:own ~wdrl:[ wdrl_entry foreign 1000 ] ())))
    pk_probes;
  (* Presence probes: foreign-own-foreign accepts. *)
  List.iter
    (fun (name, arts) ->
      assert_unit ~msg:("foreign-own-foreign accepts (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:own
              ~wdrl:
                [
                  wdrl_entry foreign 1000;
                  wdrl_entry own 1000;
                  wdrl_entry foreign 2000;
                ]
           ())))
    pk_probes;
  (* Presence probes: same-bytes other-tag before own accepts (skipped). *)
  List.iter
    (fun (name, arts) ->
      assert_unit ~msg:("other-tag before own accepts (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:own
              ~wdrl:[ wdrl_entry xtag 1000; wdrl_entry own 1000 ]
           ())))
    pk_probes;
  (* Presence probes: malformed before AND after own both reject fail-closed. *)
  List.iter
    (fun (name, arts) ->
      assert_failure_outcome
        ~msg:("malformed before own rejects (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:own
              ~wdrl:[ (mal, U.I (Z.of_int 1000)); wdrl_entry own 1000 ]
           ()));
      assert_failure_outcome
        ~msg:("malformed after own rejects (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:own
              ~wdrl:[ wdrl_entry own 1000; (mal, U.I (Z.of_int 1000)) ]
           ())))
    pk_probes;
  (* AtLeast: large foreign amounts never count — own below the bound
     rejects even beside a huge foreign entry; own at the bound accepts;
     a huge foreign-only entry rejects (missing entry is quantity 0). *)
  List.iter
    (fun (name, arts) ->
      assert_failure_outcome
        ~msg:("large foreign never tops up own (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:own
              ~wdrl:[ wdrl_entry foreign 999999; wdrl_entry own 500 ]
           ()));
      assert_unit ~msg:("large foreign beside exact own accepts (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:own
              ~wdrl:[ wdrl_entry foreign 999999; wdrl_entry own 1000 ]
           ()));
      assert_failure_outcome ~msg:("large foreign-only rejects (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:own ~wdrl:[ wdrl_entry foreign 999999 ] ())))
    [ ("lit", wal_lit); ("RewardCred", wal_rc) ];
  (* Composite (pubkey reward): the skip-foreign cells carry both guards. *)
  assert_unit ~msg:"composite foreign-first then own accepts"
    (eval comp
       (rewarding_ctx ~cred:own
          ~wdrl:[ wdrl_entry foreign 1000; wdrl_entry own 1000 ]
       ()));
  assert_unit ~msg:"composite own then foreign accepts"
    (eval comp
       (rewarding_ctx ~cred:own
          ~wdrl:[ wdrl_entry own 1000; wdrl_entry foreign 1000 ]
       ()));
  assert_unit ~msg:"composite foreign-own-foreign accepts"
    (eval comp
       (rewarding_ctx ~cred:own
          ~wdrl:
            [ wdrl_entry foreign 1000; wdrl_entry own 1000; wdrl_entry foreign 2000 ]
       ()));
  assert_unit ~msg:"composite other-tag before own accepts"
    (eval comp
       (rewarding_ctx ~cred:own
          ~wdrl:[ wdrl_entry xtag 1000; wdrl_entry own 1000 ]
       ()));
  assert_failure_outcome ~msg:"composite malformed after own rejects"
    (eval comp
       (rewarding_ctx ~cred:own
          ~wdrl:[ wdrl_entry own 1000; (mal, U.I (Z.of_int 1000)) ]
       ()));
  assert_failure_outcome ~msg:"composite large foreign never tops up own"
    (eval comp
       (rewarding_ctx ~cred:own
          ~wdrl:[ wdrl_entry foreign 999999; wdrl_entry own 500 ]
       ()));
  (* Script reward: the same map-lookup walk from the other variant. *)
  List.iter
    (fun (name, arts) ->
      assert_unit ~msg:("sc foreign-first then own accepts (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:s_own
              ~wdrl:[ wdrl_entry s_foreign 1000; wdrl_entry s_own 1000 ]
           ()));
      assert_unit ~msg:("sc own then foreign accepts (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:s_own
              ~wdrl:[ wdrl_entry s_own 1000; wdrl_entry s_foreign 1000 ]
           ()));
      assert_unit ~msg:("sc other-tag before own accepts (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:s_own
              ~wdrl:[ wdrl_entry s_xtag 1000; wdrl_entry s_own 1000 ]
           ()));
      assert_failure_outcome ~msg:("sc foreign-only rejects (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:s_own ~wdrl:[ wdrl_entry s_foreign 1000 ] ()));
      assert_failure_outcome
        ~msg:("sc malformed after own rejects (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:s_own
              ~wdrl:[ wdrl_entry s_own 1000; (mal, U.I (Z.of_int 1000)) ]
           ())))
    [ ("RewardCred", wf_rc); ("AtLeast", wal_rc); ("composite", comp_sc) ];
  (* Amount cells differ by probe kind: the presence probe accepts on own
     presence whatever the amount; the bound probes fail own@500 even
     beside a huge foreign entry and accept own@1000. *)
  assert_unit ~msg:"sc presence ignores amounts (RewardCred own@500 accepts)"
    (eval wf_rc
       (rewarding_ctx ~cred:s_own
          ~wdrl:[ wdrl_entry s_foreign 999999; wdrl_entry s_own 500 ]
       ()));
  List.iter
    (fun (name, arts) ->
      assert_failure_outcome
        ~msg:("sc large foreign never tops up own (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:s_own
              ~wdrl:[ wdrl_entry s_foreign 999999; wdrl_entry s_own 500 ]
           ()));
      assert_unit ~msg:("sc large foreign beside exact own accepts (" ^ name ^ ")")
        (eval arts
           (rewarding_ctx ~cred:s_own
              ~wdrl:[ wdrl_entry s_foreign 999999; wdrl_entry s_own 1000 ]
           ())))
    [ ("AtLeast", wal_rc); ("composite", comp_sc) ]

(* ------------------------------------------------------------------ *)
(* 7. Wrong purpose — compile-time gate AND runtime gate.              *)
(* ------------------------------------------------------------------ *)

let wrong_purpose_src =
  Printf.sprintf
    {|program RewardGate;
params Context
purpose spending;
begin
  require Context.RewardCredIs("%s");
  accept
end.
|}
    target_hex

let no_purpose_src =
  Printf.sprintf
    {|program RewardGate;
params Context
begin
  require Context.RewardCredIs("%s");
  accept
end.
|}
    target_hex

let test_wrong_purpose_compile_refusal _ =
  (* A spending-declared program with rewarding guards refuses located
     (PASC-P5-E013, at the program span), and produces no artifacts. *)
  let check = CV2.check_source ~filename wrong_purpose_src in
  assert_bool "spending purpose must be refused"
    (Diag.has_error check);
  assert_bool
    (Printf.sprintf "expected PASC-P5-E013 in: %s"
       (String.concat "; " (List.map Diag.to_string check)))
    (List.exists
       (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E013")
       check);
  let outcome = CV2.compile_source ~filename wrong_purpose_src in
  assert_equal ~msg:"spending purpose produces no artifacts" None
    outcome.Cabol_backend.Compile.artifacts;
  (* No purpose clause: the effective purpose defaults to Spending — the
     same refusal (fail-closed, never a silent spending residual). *)
  let check = CV2.check_source ~filename no_purpose_src in
  assert_bool "missing purpose must be refused" (Diag.has_error check);
  assert_bool
    "expected PASC-P5-E013 for the default-purpose program"
    (List.exists
       (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E013")
       check)

let test_wrong_purpose_runtime_gate _ =
  (* A compiling rewarding residual rejects a SPENDING fixture at
     evaluation — the S-02 runtime purpose gate. *)
  let arts = compile_ok ~msg:"runtime gate" reward_cred_is_self in
  assert_failure_outcome ~msg:"spending fixture rejects a rewarding residual"
    (eval arts (spending_ctx ()));
  assert_failure_outcome ~msg:"minting-shaped ScriptInfo rejects"
    (eval arts
       (match spending_ctx () with
       | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
           U.Constr (tag,
             [ txinfo; redeemer;
               U.Constr (Z.zero, [ U.B (Bytes.of_string "policy") ]) ])
       | _ -> assert_failure "spending fixture is not a ScriptContext Constr"))

(* ------------------------------------------------------------------ *)
(* 8. Located diagnostics for malformed uses.                          *)
(* ------------------------------------------------------------------ *)

let assert_diagnostic ~msg ~code ~line src =
  let outcome = CV2.compile_source ~filename src in
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.code = code)
      outcome.Cabol_backend.Compile.diagnostics
  in
  match errors with
  | [] ->
      let all =
        String.concat "; "
          (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
      in
      assert_failure
        (Printf.sprintf "%s: expected %s; got [%s]" msg code all)
  | d :: _ -> (
      match d.Diag.primary with
      | Some primary ->
          assert_bool
            (Printf.sprintf
               "%s: expected primary at line %d; got %s:%d (%s)" msg line
               primary.Diag.filename primary.Diag.line_start d.Diag.message)
            (primary.Diag.line_start = line)
      | None ->
          assert_failure (Printf.sprintf "%s: diagnostic has no primary" msg))

let test_located_diagnostics _ =
  (* Under case dispatch: flat-body law, located at the require (line 8).
     The case itself is well-formed (declared action enum, bare labels) so
     the refusal is the composition law, not a shape error. *)
  assert_diagnostic ~msg:"rewarding guard under case" ~code:"PASC-P5-E025"
    ~line:8
    {|program RewardGate;
params Context
purpose rewarding;
type Act = (Claim, Sweep);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.RewardCredIsPubKey();
    accept
  end;
  Sweep: begin
    accept
  end
  end
end.
|};
  (* A datum operand: the rewarding ScriptInfo carries no spending datum —
     refused located at the require, never a silent default. *)
  assert_diagnostic ~msg:"datum operand refused" ~code:"PASC-P5-E025" ~line:8
    {|program RewardGate;
params Context
purpose rewarding;
type D record
  cred: PaymentKeyHash;
end;
begin
  require Context.RewardCredIs(Datum.cred);
  accept
end.
|};
  (* A redeemer operand: the recorded unsupported-read posture, located at
     the read's own index span (line 5, col 38 — the field index). *)
  assert_diagnostic ~msg:"redeemer operand refused" ~code:"PASC-P5-E022"
    ~line:5
    {|program RewardGate;
params Context
purpose rewarding;
begin
  require Context.Tx.WithdrawsFrom(Context.Redeemer.BytesField(0));
  accept
end.
|};
  (* A wrong-typed slot: RewardCred in an Integer slot is a located E005
     on the read (line 5). *)
  assert_diagnostic ~msg:"RewardCred in an int slot" ~code:"PASC-P5-E005"
    ~line:5
    {|program RewardGate;
params Context
purpose rewarding;
begin
  require Context.Validity.StartsAtOrAfter(Context.RewardCred);
  accept
end.
|};
  (* RewardCred as a Sha256 digest: located refusal (the digest is the
     expected preimage hash, not an identity). *)
  assert_diagnostic ~msg:"RewardCred as digest" ~code:"PASC-P5-E005" ~line:5
    {|program RewardGate;
params Context
purpose rewarding;
begin
  require Context.Redeemer.Sha256(Context.RewardCred);
  accept
end.
|};
  (* A negative withdrawal minimum: refused at resolve (E009, line 5). *)
  assert_diagnostic ~msg:"negative minimum" ~code:"PASC-P5-E009" ~line:5
    {|program RewardGate;
params Context
purpose rewarding;
begin
  require Context.Tx.WithdrawsAtLeast(Context.RewardCred, -1);
  accept
end.
|}

let test_malformed_purpose_shapes _ =
  (* RewardCredIsPubKey with an operand: parse-refused (located). *)
  (match CV2.parse ~filename (shell "  require Context.RewardCredIsPubKey(Datum.x);") with
   | Ok _ -> assert_failure "RewardCredIsPubKey(x) must not parse"
   | Error _ -> ());
  (* An unknown dotted member after RewardCred: parse-refused, not a
     silent accept. *)
  (match CV2.parse ~filename (shell "  require Context.RewardCredIs;") with
   | Ok _ -> assert_failure "bare Context.RewardCredIs must not parse"
   | Error _ -> ());
  (* Ctx.RewardCred in the legacy teaching surface refuses located, naming
     the read (E022), instead of a generic failure. *)
  assert_diagnostic ~msg:"RewardCred on the teaching surface"
    ~code:"PASC-P5-E022" ~line:5
    {|program RewardGate;
params Context
purpose spending;
begin
  require Context.Tx.SignedBy(Context.RewardCred);
  accept
end.
|}

(* ------------------------------------------------------------------ *)
(* 9. Additivity pins.                                                 *)
(* ------------------------------------------------------------------ *)

let test_additivity _ =
  (* The GEN-7 empty rewarding accept keeps its teaching-route residual:
     matching ScriptInfo accepts, Spending rejects. *)
  let empty =
    {|program AnyReward;
params Context
purpose rewarding;
begin
  accept
end.
|}
  in
  parse_ok ~msg:"empty rewarding accept parses" empty;
  let arts = compile_ok ~msg:"empty rewarding accept compiles" empty in
  assert_unit ~msg:"empty accept takes the matching rewarding fixture"
    (eval arts (rewarding_ctx ~cred:(pubkey_cred target_bytes) ()));
  assert_failure_outcome ~msg:"empty accept still rejects Spending"
    (eval arts (spending_ctx ()));
  (* Lane 88 r22: the route register shell-4 (era+purpose, minimal)
     is not the locked surface, so the product route retires it with
     the single located 1:1 [PASC-SURFACE-RETIRED] diagnostic, no
     artifact. *)
  let shell4 =
    {|program ShellFour;
plutus v3
purpose spending
params Context
begin
  accept
end.
|}
  in
  assert_public_retires ~msg:"shell-4 retires" shell4;
  (* A legacy value-predicate program still takes the V-P route: compiles
     and evaluates exactly as before the lane. *)
  let value_pred =
    {|program VpStill;
params Context
type D record
  beneficiary: PaymentKeyHash;
  amount: Integer;
end;
begin
  require Context.Tx.OutputPaysLovelaceAtLeast(Datum.beneficiary, 100);
  accept
end.
|}
  in
  let arts = compile_ok ~msg:"value predicates still compile" value_pred in
  assert_failure_outcome ~msg:"value probe still rejects on the rewarding fixture (purpose gate)"
    (eval arts (rewarding_ctx ~cred:(pubkey_cred target_bytes) ()))

(* ------------------------------------------------------------------ *)
(* 10t. Twin 10 (lane 88 r10): locked WithdrawsFrom/WithdrawsAtLeast   *)
(* forward spellings (presence + quantity walks over TxInfo.wdrl)      *)
(* ------------------------------------------------------------------ *)

module Twin10_CPt = Cabol_common.Check_policy
module Twin10_Env = Cabol_pascard.Flagship_envelope

let twin10_old_at_least_const =
  Printf.sprintf
    {|program RewardGate;
params Context
purpose rewarding;
const target: PaymentKeyHash = "%s";
begin
  require Context.Tx.WithdrawsAtLeast(target, 1000);
  accept
end.
|}
    target_hex

let twin10_new_from =
  Printf.sprintf
    {|program WdrlTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  cred: PaymentKeyHash = PaymentKeyHash('%s');
var
  Rwd: PlutusV3.RewardingScript;
begin
  Rwd :=
    ctx.ScriptInfo as PlutusV3.RewardingScript;
  require(WithdrawsFrom(ctx.TxInfo, cred));
  accept
end.|}
    target_hex

let twin10_new_at_least =
  Printf.sprintf
    {|program WdrlMinTwin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  cred: PaymentKeyHash = PaymentKeyHash('%s');
var
  Rwd: PlutusV3.RewardingScript;
begin
  Rwd :=
    ctx.ScriptInfo as PlutusV3.RewardingScript;
  require(WithdrawsAtLeast(ctx.TxInfo, cred, 1000));
  accept
end.|}
    target_hex

let twin10_off_policy () =
  match Twin10_CPt.add_unchecked Twin10_CPt.empty_cli "ledger-context" with
  | Error message -> assert_failure message
  | Ok cli -> Twin10_CPt.merge ~cli ~source:[]

let twin10_compile_old ~opt src =
  match opt with
  | None -> CV2.compile_source ~filename src
  | Some level -> CV2.compile_source_with ~requested_optimization:level ~filename src

let twin10_compile_new ~opt ~ledger src =
  let check_policy = if ledger then Twin10_CPt.all_on else twin10_off_policy () in
  match opt with
  | None -> Pascard.compile_source ~check_policy src
  | Some level ->
      Pascard.compile_source_with ~requested_optimization:level ~check_policy
        src

let twin10_arts ~label ~opt ~ledger compile src =
  let outcome = compile ~opt ~ledger src in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics) ->
      arts
  | _ ->
      let diags =
        String.concat "; "
          (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
      in
      assert_failure (Printf.sprintf "%s: compile failed: [%s]" label diags)

let rec twin10_render_data = function
  | U.Constr (tag, fields) ->
      Printf.sprintf "Constr %s [%s]" (Z.to_string tag)
        (String.concat ", " (List.map twin10_render_data fields))
  | U.I n -> Printf.sprintf "I %s" (Z.to_string n)
  | U.B bytes ->
      let buf = Buffer.create 8 in
      Bytes.iter
        (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
        bytes;
      "B #" ^ Buffer.contents buf
  | U.DataList ds ->
      Printf.sprintf "List [%s]" (String.concat ", " (List.map twin10_render_data ds))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) ->
                Printf.sprintf "(%s, %s)" (twin10_render_data k)
                  (twin10_render_data v))
              pairs))

let test_withdraws_twin _ =
  let run_pair ~label ~opt ~old_src ~new_src ~rows ~accept_ctx =
    let old_arts =
      twin10_arts ~label:"old" ~opt ~ledger:true
        (fun ~opt ~ledger:_ src -> twin10_compile_old ~opt src)
        old_src
    in
    let off_arts =
      twin10_arts ~label:"off" ~opt ~ledger:false twin10_compile_new new_src
    in
    let on_arts =
      twin10_arts ~label:"on" ~opt ~ledger:true twin10_compile_new new_src
    in
    let check ~what wants ctx =
      let want_ev = eval old_arts ctx in
      let off_ev = eval off_arts ctx in
      let on_ev = eval on_arts ctx in
      let verdict ev =
        if Eval.is_unit_success ev then `Accept
        else if Eval.is_failure ev then `Reject
        else
          assert_failure
            (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
      in
      assert_equal ~msg:("older/" ^ what)
        ~printer:(function `Accept -> "accept" | `Reject -> "reject")
        wants (verdict want_ev);
      assert_equal ~msg:("twin-off/" ^ what) wants (verdict off_ev);
      assert_equal ~msg:("twin-on/" ^ what) wants (verdict on_ev)
    in
    List.iter (fun (name, wants, ctx) -> check ~what:name wants ctx) rows;
    (* Lane 88 r12 (BL-1/B2): envelope rows on the pair accept
       context. *)
    List.iter
      (fun (name, old, off, on, ctx) ->
        xr_check3 ~what:name ~old ~off ~on (old_arts, off_arts, on_arts) ctx)
      (xr_cast_envelope_rows accept_ctx);
    let cost_of ~what arts =
      match
        Twin10_Env.cost_with_data
          ~data:(Printf.sprintf "(con data (%s))" (twin10_render_data accept_ctx))
          arts.Arts.uplc_text
      with
      | Twin10_Env.Measured_cost { cpu; memory } -> (cpu, memory)
      | Twin10_Env.Uncosted reason ->
          assert_failure (what ^ ": uncosted: " ^ reason)
    in
    let old_cost = cost_of ~what:"old" old_arts in
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    Printf.printf "twin10-twin uplc %s: old_len=%d off_len=%d on_len=%d\n%!" label
      (String.length old_arts.Arts.uplc_text)
      (String.length off_arts.Arts.uplc_text)
      (String.length on_arts.Arts.uplc_text);
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin10-twin cost %s accept: old=%s off=%s on=%s\n%!" label
      (show old_cost) (show off_cost) (show on_cost);
    assert_bool
      (Printf.sprintf "twin10 %s: twin CPU %d <= old CPU %d" label (fst off_cost)
         (fst old_cost))
      (fst off_cost <= fst old_cost);
    assert_bool
      (Printf.sprintf "twin10 %s: twin mem %d <= old mem %d" label
         (snd off_cost) (snd old_cost))
      (snd off_cost <= snd old_cost)
  in
  (* Presence rows mirror the older const form: the whole-credential
     match is variant-sensitive, duplicates and malformed keys reject. *)
  run_pair ~label:"from-default" ~opt:None ~old_src:withdraws_from_const
    ~new_src:twin10_new_from
    ~accept_ctx:
      (rewarding_ctx ~cred:(pubkey_cred target_bytes)
         ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 1000 ]
      ())
    ~rows:
      [
        ( "present-accept",
          `Accept,
          rewarding_ctx ~cred:(pubkey_cred target_bytes)
            ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 1000 ]
            () );
        ( "absent-reject",
          `Reject,
          rewarding_ctx ~cred:(pubkey_cred target_bytes)
            ~wdrl:[ wdrl_entry (pubkey_cred other_bytes) 1000 ]
            () );
        ("empty-reject", `Reject, rewarding_ctx ~cred:(pubkey_cred target_bytes) ());
        ( "script-variant-accept",
          `Accept,
          rewarding_ctx ~cred:(script_cred target_bytes)
            ~wdrl:[ wdrl_entry (script_cred target_bytes) 1000 ]
            () );
        ( "other-variant-reject",
          `Reject,
          rewarding_ctx ~cred:(pubkey_cred target_bytes)
            ~wdrl:[ wdrl_entry (script_cred target_bytes) 1000 ]
            () );
        ( "duplicate-reject",
          `Reject,
          rewarding_ctx ~cred:(pubkey_cred target_bytes)
            ~wdrl:
              [
                wdrl_entry (pubkey_cred target_bytes) 1000;
                wdrl_entry (pubkey_cred target_bytes) 2000;
              ]
            () );
      ];
  (* Quantity rows mirror the older minimum form: exact and above
     accept, below and missing reject (missing is quantity 0). *)
  run_pair ~label:"at-least-default" ~opt:None ~old_src:twin10_old_at_least_const
    ~new_src:twin10_new_at_least
    ~accept_ctx:
      (rewarding_ctx ~cred:(pubkey_cred target_bytes)
         ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 1000 ]
      ())
    ~rows:
      [
        ( "exact-accept",
          `Accept,
          rewarding_ctx ~cred:(pubkey_cred target_bytes)
            ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 1000 ]
            () );
        ( "above-accept",
          `Accept,
          rewarding_ctx ~cred:(pubkey_cred target_bytes)
            ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 2000 ]
            () );
        ( "below-reject",
          `Reject,
          rewarding_ctx ~cred:(pubkey_cred target_bytes)
            ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 999 ]
            () );
        ( "missing-reject",
          `Reject,
          rewarding_ctx ~cred:(pubkey_cred target_bytes)
            ~wdrl:[ wdrl_entry (pubkey_cred other_bytes) 5000 ]
            () );
        ( "other-variant-fails-bound",
          `Reject,
          rewarding_ctx ~cred:(pubkey_cred target_bytes)
            ~wdrl:[ wdrl_entry (script_cred target_bytes) 5000 ]
            () );
      ];
  (* -O1 verdict agreement + caps on both legs. *)
  run_pair ~label:"from-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)
    ~old_src:withdraws_from_const ~new_src:twin10_new_from
    ~accept_ctx:
      (rewarding_ctx ~cred:(pubkey_cred target_bytes)
         ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 1000 ]
      ())
    ~rows:
      [
        ( "present-accept",
          `Accept,
          rewarding_ctx ~cred:(pubkey_cred target_bytes)
            ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 1000 ]
            () );
        ( "absent-reject",
          `Reject,
          rewarding_ctx ~cred:(pubkey_cred target_bytes)
            ~wdrl:[ wdrl_entry (pubkey_cred other_bytes) 1000 ]
            () );
      ];
  run_pair ~label:"at-least-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)
    ~old_src:twin10_old_at_least_const ~new_src:twin10_new_at_least
    ~accept_ctx:
      (rewarding_ctx ~cred:(pubkey_cred target_bytes)
         ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 1000 ]
      ())
    ~rows:
      [
        ( "exact-accept",
          `Accept,
          rewarding_ctx ~cred:(pubkey_cred target_bytes)
            ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 1000 ]
            () );
        ( "below-reject",
          `Reject,
          rewarding_ctx ~cred:(pubkey_cred target_bytes)
            ~wdrl:[ wdrl_entry (pubkey_cred target_bytes) 999 ]
            () );
      ]

(* FAM-2 strictness (not a verdict flip) + rewarding-route operand law:
   the older route admits a quoted 56-hex credential while the locked
   twin refuses quoted strings in key slots (PASC-P5-E005), and the
   older route refuses datum credentials at check time, which the twin
   mirrors with PASC-EP-E008 (no datum on the rewarding route). *)
let test_withdraws_twin_operand_law _ =
  let quoted_src =
    {|program WdrlQuoted;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Rwd: PlutusV3.RewardingScript;
begin
  Rwd :=
    ctx.ScriptInfo as PlutusV3.RewardingScript;
  require(WithdrawsFrom(ctx.TxInfo, "11111111111111111111111111111111111111111111111111111111"));
  accept
end.|}
  in
  let outcome = Pascard.compile_source quoted_src in
  assert_equal ~msg:"quoted stake credential: no artifacts" None
    outcome.Cabol_backend.Compile.artifacts;
  let codes =
    List.map
      (fun (d : Diag.t) -> d.Diag.code)
      outcome.Cabol_backend.Compile.diagnostics
  in
  assert_bool "quoted stake credential refuses PASC-P5-E005"
    (List.mem "PASC-P5-E005" codes)

(* ------------------------------------------------------------------ *)
(* Suite                                                               *)
(* ------------------------------------------------------------------ *)

let suite =
  "xr-rewarding"
  >::: [
         "RewardCredIs(literal) value-level accept/reject"
         >:: test_reward_cred_is_literal;
         "RewardCredIs(const) value-level accept/reject"
         >:: test_reward_cred_is_const;
         "RewardCredIs(Context.RewardCred) identity-from-context"
         >:: test_reward_cred_is_self;
         "RewardCredIsPubKey() stake-key predicate"
         >:: test_reward_cred_is_pub_key;
         "WithdrawsFrom(literal) presence probes incl. variant + duplicate law"
         >:: test_withdraws_from_literal;
         "WithdrawsFrom(Context.RewardCred) FAM-2 form"
         >:: test_withdraws_from_reward_cred;
         "WithdrawsAtLeast lovelace bound"
         >:: test_withdraws_at_least;
         "twin 10 WithdrawsFrom/AtLeast locked twin" >:: test_withdraws_twin;
         "twin 10 operand law (quoted E005)"
         >:: test_withdraws_twin_operand_law;
         "composite guard program"
         >:: test_composite;
         "withdrawals-only composite on a script reward"
         >:: test_composite_script;
         "skip-foreign map-lookup cells (lit/const/RewardCred, AtLeast, composites)"
         >:: test_withdraws_skip_foreign;
         "wrong purpose refuses at compile (declared and default)"
         >:: test_wrong_purpose_compile_refusal;
         "wrong purpose rejects at evaluation (S-02 runtime gate)"
         >:: test_wrong_purpose_runtime_gate;
         "located diagnostics for malformed uses"
         >:: test_located_diagnostics;
         "malformed purpose shapes refuse located"
         >:: test_malformed_purpose_shapes;
         "additivity: teaching route + shell-4 + value route unchanged"
         >:: test_additivity;
       ]

let () = run_test_tt_main suite
