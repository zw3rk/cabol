(* XR lane (gap-closure 2026-10-03) — the pascard rewarding boundary tests.

   Value-level, per COMMON-LAWS: the rewarding guards
   (WithdrawsFrom / WithdrawsAtLeast over TxInfo.wdrl) are compiled
   through the locked route (the purpose is spelled by the RewardingScript
   cast) and evaluated on concrete Plutus V3 ScriptContext fixtures — a
   REWARDING ScriptContext (Constr 2 [Credential]) for the accepts, and
   foreign-purpose fixtures rejecting through the runtime gate. Also pins:
   the withdrawals-map duplicate law, the whole-credential key match (tag
   + bytes against the rewarded variant — a same-bytes other-variant key
   is a different credential and never matches; well-formed foreign keys
   are skipped wherever they appear (map-lookup semantics, USER DECISION
   2026-11-04 "Skip foreign entries"); malformed key tags reject
   fail-closed), and additivity (the GEN-7 empty rewarding accept keeps
   its residual; the route register shell-4 retires with the single
   retirement diagnostic). The RewardCredIs value verdicts are covered by
   the locked battery [test_cred_agrees] (test/pascard/test_ep_rewarding.ml).
   See the pass-2 report for the retired old-route pins
   (E013/E025/E022/E005/E009 codes, parse-shape pins, PubKey and
   RewardCred-subject forms) and GAP notes. *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Diag = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Fix = Cabol_kernel.Sc_fixture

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

(* Lane 88 r22 pass-2: the older-route value batteries below compile
   through the locked route (the purpose is spelled by the RewardingScript
   cast). *)
let locked_ok ~msg src =
  let outcome =
    Cabol_pascard.Pascard.compile_source
      ~check_policy:Cabol_common.Check_policy.all_on src
  in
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
      assert_failure (Printf.sprintf "%s: locked compile failed: [%s]" msg diags)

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

(* Lane 88 r22 pass-2: the older-route leg went with the retired route;
   the envelope rows below keep their verdicts on the twin-off/twin-on
   pair (the [old] expectation in each row is kept as documentation of
   the retired agreement but no longer executed). *)
let xr_check3 ~what ~old:_ ~off ~on (f_arts, n_arts) ctx =
  let show = function `Accept -> "accept" | `Reject -> "reject" in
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

(* ------------------------------------------------------------------ *)
(* 1-4. RewardCredIs — value-level accept/reject (locked).              *)
(* ------------------------------------------------------------------ *)

(* Lane 88 r22 pass-2: [test_reward_cred_is_literal] and
   [test_reward_cred_is_const] are covered by the locked battery
   [test_cred_agrees] (test/pascard/test_ep_rewarding.ml) — the same
   match/mismatch/script-same-bytes verdicts on a locked const gate.
   [test_reward_cred_is_self] (the FAM-2 identity form reading
   [Context.RewardCred]) and [test_reward_cred_is_pub_key] (the
   stake-key predicate) have no locked spelling — the locked
   [RewardCredIs] takes a const key, and the rewarded-credential
   subject and pubkey predicate exist only on the older route. See the
   pass-2 report GAP notes. *)

(* 5-6. Withdrawals probes — value-level accept/reject.                *)
(* ------------------------------------------------------------------ *)

(* Lane 88 r22 pass-2: rewritten to the locked surface — the rewarding
   purpose is spelled by the RewardingScript cast and keys are consts
   spelling the same key bytes (the older quoted literal has no locked
   spelling: quoted keys refuse with PASC-P5-E005). Every accept/reject
   verdict below is unchanged. *)
let locked_withdraws_from =
  Printf.sprintf
    {|program WdrlFrom;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  target: PaymentKeyHash = PaymentKeyHash('%s');
var
  Rwd: PlutusV3.RewardingScript;
begin
  Rwd :=
    ctx.ScriptInfo as PlutusV3.RewardingScript;
  require(WithdrawsFrom(ctx.TxInfo, target));
  accept
end.|}
    target_hex

let locked_withdraws_at_least =
  Printf.sprintf
    {|program WdrlMin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  target: PaymentKeyHash = PaymentKeyHash('%s');
var
  Rwd: PlutusV3.RewardingScript;
begin
  Rwd :=
    ctx.ScriptInfo as PlutusV3.RewardingScript;
  require(WithdrawsAtLeast(ctx.TxInfo, target, 1000));
  accept
end.|}
    target_hex

let locked_composite_script =
  Printf.sprintf
    {|program WdrlBoth;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  target: PaymentKeyHash = PaymentKeyHash('%s');
var
  Rwd: PlutusV3.RewardingScript;
begin
  Rwd :=
    ctx.ScriptInfo as PlutusV3.RewardingScript;
  require(WithdrawsFrom(ctx.TxInfo, target));
  require(WithdrawsAtLeast(ctx.TxInfo, target, 1000));
  accept
end.|}
    target_hex

let test_withdraws_from_literal _ =
  let arts = locked_ok ~msg:"WithdrawsFrom(const)" locked_withdraws_from in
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
  (* A const key matches the rewarded script credential with the same
     payload: a script withdrawal by the rewarded script accepts. *)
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

(* Lane 88 r22 pass-2: [test_withdraws_from_reward_cred] (the FAM-2
   [Context.RewardCred] subject form) has no locked spelling — the locked
   [WithdrawsFrom] takes a const key. See the pass-2 report GAP note. *)

let test_withdraws_at_least _ =
  let arts =
    locked_ok ~msg:"WithdrawsAtLeast" locked_withdraws_at_least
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

(* Lane 88 r26 (FAM-1 rule 4): the retired negative-minimum cell moves
   to the locked surface — a negative bound is not a value operand, so
   the program refuses at check time (PASC-EP-E008) and never evaluates. *)
let locked_withdraws_at_least_negative =
  Printf.sprintf
    {|program WdrlMinNeg;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  target: PaymentKeyHash = PaymentKeyHash('%s');
var
  Rwd: PlutusV3.RewardingScript;
begin
  Rwd :=
    ctx.ScriptInfo as PlutusV3.RewardingScript;
  require(WithdrawsAtLeast(ctx.TxInfo, target, -1));
  accept
end.|}
    target_hex

let test_withdraws_at_least_negative_refuses _ =
  let outcome = Pascard.compile_source locked_withdraws_at_least_negative in
  assert_bool "negative minimum must report an error"
    (Diag.has_error outcome.Cabol_backend.Compile.diagnostics);
  assert_bool "negative minimum must carry PASC-EP-E008"
    (List.exists
       (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-EP-E008")
       outcome.Cabol_backend.Compile.diagnostics)

(* Lane 88 r22 pass-2: [test_composite] (the pubkey-reward program gating
   on [RewardCredIsPubKey] plus [Context.RewardCred] withdrawals) has no
   locked spelling — the pubkey predicate and the rewarded-credential
   subject exist only on the older route. The withdrawals
   presence/quantity verdicts stay covered by [test_withdraws_twin]
   below. See the pass-2 report GAP note. *)

let test_composite_script _ =
  (* Withdrawals-only composite on a script reward: the whole-credential
     match carries both guards. *)
  let arts = locked_ok ~msg:"script composite" locked_composite_script in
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
  (* Lane 88 r22 pass-2: locked const artifacts (the quoted-literal and
     [Context.RewardCred] operand forms have no locked spelling). The
     skip/malformed/topup verdicts below are unchanged. *)
  let wf = locked_ok ~msg:"WithdrawsFrom(const)" locked_withdraws_from in
  let wal = locked_ok ~msg:"WithdrawsAtLeast(const)" locked_withdraws_at_least in
  let comp = locked_ok ~msg:"const composite" locked_composite_script in
  let pk_probes = [ ("const", wf) ] in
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
    [ ("const", wal) ];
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
    [ ("const", wf); ("AtLeast", wal); ("composite", comp) ];
  (* Amount cells differ by probe kind: the presence probe accepts on own
     presence whatever the amount; the bound probes fail own@500 even
     beside a huge foreign entry and accept own@1000. *)
  assert_unit ~msg:"sc presence ignores amounts (const own@500 accepts)"
    (eval wf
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
    [ ("AtLeast", wal); ("composite", comp) ]

(* ------------------------------------------------------------------ *)
(* 7-8. Wrong-purpose gates and located diagnostics (retired).       *)
(* ------------------------------------------------------------------ *)

(* Lane 88 r22 pass-2: [test_wrong_purpose_compile_refusal] (PASC-P5-E013),
   [test_located_diagnostics] (PASC-P5-E025/E022/E005/E009 rows) and
   [test_malformed_purpose_shapes] (dotted-path parse refuses plus the
   PASC-P5-E022 teaching-surface row) went with the retired route — they
   pin old-route codes and parse shapes with no locked spelling.
   [test_wrong_purpose_runtime_gate] is covered by the locked battery
   [test_spending_si_agrees] (test/pascard/test_ep_rewarding.ml) — a
   Spending ScriptInfo rejects on a locked rewarding gate — and by the
   twin-10 envelope purpose rows below. The datum/redeemer/int-slot/
   digest operand rows, the negative-minimum row, the flat-body law and
   the cross-purpose E013 class have no locked battery; see the pass-2
   report GAP notes. *)

(* 9. Additivity pins.                                                 *)
(* ------------------------------------------------------------------ *)

(* Lane 88 r22 pass-2: rewritten to the locked surface — the empty
   accept is a bare RewardingScript cast and the value probe reads its
   beneficiary from the spending datum. Every verdict below is
   unchanged. *)
let locked_empty_rewarding =
  {|program AnyReward;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Rwd: PlutusV3.RewardingScript;
begin
  Rwd :=
    ctx.ScriptInfo as PlutusV3.RewardingScript;
  accept
end.|}

let locked_value_pred =
  {|program VpStill;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    beneficiary: PaymentKeyHash;
    amount: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  Claim: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Claim :=
    Spend.Datum as D;
  require(OutputPaysLovelaceAtLeast(ctx.TxInfo, Claim.beneficiary, 100));
  accept
end.|}

let test_additivity _ =
  (* The GEN-7 empty rewarding accept keeps its residual: matching
     ScriptInfo accepts, Spending rejects. *)
  let arts = locked_ok ~msg:"empty rewarding accept compiles" locked_empty_rewarding in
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
  (* A value-predicate program still compiles and evaluates as before:
     the spending guard rejects the foreign-purpose fixture. *)
  let arts = locked_ok ~msg:"value predicates still compile" locked_value_pred in
  assert_failure_outcome ~msg:"value probe still rejects on the rewarding fixture (purpose gate)"
    (eval arts (rewarding_ctx ~cred:(pubkey_cred target_bytes) ()))

(* ------------------------------------------------------------------ *)
(* 10t. Twin 10 (lane 88 r10): locked WithdrawsFrom/WithdrawsAtLeast   *)
(* forward spellings (presence + quantity walks over TxInfo.wdrl)      *)
(* ------------------------------------------------------------------ *)

module Twin10_CPt = Cabol_common.Check_policy
module Twin10_Env = Cabol_pascard.Flagship_envelope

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
  (* Lane 88 r22 pass-2: the older-route leg went with the retired route;
     every row below is kept on the twin-off/twin-on pair. *)
  let run_pair ~label ~opt ~new_src ~rows ~accept_ctx =
    let off_arts =
      twin10_arts ~label:"off" ~opt ~ledger:false twin10_compile_new new_src
    in
    let on_arts =
      twin10_arts ~label:"on" ~opt ~ledger:true twin10_compile_new new_src
    in
    let check ~what wants ctx =
      let off_ev = eval off_arts ctx in
      let on_ev = eval on_arts ctx in
      let verdict ev =
        if Eval.is_unit_success ev then `Accept
        else if Eval.is_failure ev then `Reject
        else
          assert_failure
            (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
      in
      assert_equal ~msg:("twin-off/" ^ what) wants (verdict off_ev);
      assert_equal ~msg:("twin-on/" ^ what) wants (verdict on_ev)
    in
    List.iter (fun (name, wants, ctx) -> check ~what:name wants ctx) rows;
    (* Lane 88 r12 (BL-1/B2): envelope rows on the pair accept
       context. *)
    List.iter
      (fun (name, old, off, on, ctx) ->
        xr_check3 ~what:name ~old ~off ~on (off_arts, on_arts) ctx)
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
    (* Lane 88 r22 pass-2: the twin-vs-old cost comparison went with the
       retired route; the twin figures below are kept for the lowering
       work. *)
    let off_cost = cost_of ~what:"off" off_arts in
    let on_cost = cost_of ~what:"on" on_arts in
    Printf.printf "twin10-twin uplc %s: off_len=%d on_len=%d\n%!" label
      (String.length off_arts.Arts.uplc_text)
      (String.length on_arts.Arts.uplc_text);
    let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
    Printf.printf "twin10-twin cost %s accept: off=%s on=%s\n%!" label
      (show off_cost) (show on_cost)
  in
  (* Presence rows mirror the older const form: the whole-credential
     match is variant-sensitive, duplicates and malformed keys reject. *)
  run_pair ~label:"from-default" ~opt:None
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
  run_pair ~label:"at-least-default" ~opt:None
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
      ];
  run_pair ~label:"at-least-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)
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
         "WithdrawsFrom(const) presence probes incl. variant + duplicate law"
         >:: test_withdraws_from_literal;
         "WithdrawsAtLeast lovelace bound"
         >:: test_withdraws_at_least;
         "WithdrawsAtLeast negative minimum refuses (E008)"
         >:: test_withdraws_at_least_negative_refuses;
         "twin 10 WithdrawsFrom/AtLeast locked twin" >:: test_withdraws_twin;
         "twin 10 operand law (quoted E005)"
         >:: test_withdraws_twin_operand_law;
         "withdrawals-only composite on a script reward"
         >:: test_composite_script;
         "skip-foreign map-lookup cells (const, AtLeast, composite)"
         >:: test_withdraws_skip_foreign;
         "additivity: locked empty rewarding + value guard + shell-4 retires"
         >:: test_additivity;
       ]

let () = run_test_tt_main suite
