(* Gap-closure 2026-10-03 lane X-R: the rewarding boundary (WO-XR-adabasic).
   Value-level tests through the real compiler — no structural smoke:

   - parse-positive: the canonical parse route accepts the purpose line
     [REWARDING CONTEXT Ctx] (mirroring SPENDING CONTEXT) and the payload
     decode [WITH PAYLOAD AS <record>]; the parse tree carries purpose
     Rewarding with the named context.
   - semantic: compile_source → reference CEK over concrete V3
     ScriptContext fixtures. The reward credential is ScriptInfo's
     Rewarding payload (Constr 2 [Credential]); the policy payload rides
     the redeemer (the purpose-shared payload position — RewardingScript
     carries no datum); the withdrawals view is TxInfo field 6. The tests
     drive the accept and reject sides of all four predicates, the
     tag-sensitivity laws (equality bytewise on the payload; a Script
     credential is a "no" for the pubkey probe), the withdrawals
     map-lookup law (foreign entries skipped wherever they appear; absent
     own entry: PRESENT rejects, AT_LEAST counts 0), the withdrawals
     fail-closed paths (malformed key tag, non-bytes key payload, wrong
     key arity, non-integer amount on the matched entry, negative bound),
     and the wrong-purpose rejections
     (a Spending or malformed ScriptInfo rejects — located at runtime by
     the S-02 gate message).
   - located diagnostics: exact error code + parser position (1-based
     line/column) for wrong arity, wrong operand types, credential and
     key literals, negative literal bounds, the (pre-wave-2, now
   superseded) CERTIFYING/VOTING
     purpose-line rejections (ABAS-E2280 stands; MINTING left with the
     R3 minting wave), the malformed purpose-line shapes,
     and the route's fail-closed refusals (a REWARDING CONTEXT body that
     does not decode WITH PAYLOAD AS over REWARD_* legs).
   - additive-only guard: WITH PAYLOAD outside a REWARDING validator keeps
     the pre-lane WITH refusal; the GEN-7 purpose-gated empty ACCEPT on
     `VALIDATOR Claim REWARDING` keeps its exact route (no context, no
     payload) and its gate. *)

open OUnit2

module A = Cabol_adabasic
module Canonical = A.Adabasic_canonical_cli
module Parser = A.Syntax_parser
module Ast = A.Syntax_ast
module Check = A.Basic_check
module Format = A.Syntax_format
module Syntax = A.Syntax
module Diagnostic = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast
module Sc = Cabol_kernel.Sc_fixture

let reward_hash = String.make 28 'R'
let other_hash = String.make 28 'X'
let stake_key = String.make 28 'K'

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)

(* Line map of the single-leg skeleton:
   1 CONTRACT  2 TARGET  3-7 payload record  8 VALIDATOR
   9 REWARDING CONTEXT Ctx  10 WITH PAYLOAD AS RewardPayload
   11 the REQUIRE leg  12 ACCEPT  13 END WITH  14 END VALIDATOR
   15 END CONTRACT.  A REQUIRE leg starts at column 9 (8 spaces). *)
let source_lines legs =
  String.concat "\n"
    ([ "CONTRACT XrReward";
       "TARGET PlutusV3";
       "TYPE RewardPayload AS RECORD";
       "  PayTo AS Credential";
       "  StakeKey AS PaymentKeyHash";
       "  Min AS Integer";
       "END TYPE";
       "VALIDATOR Claim";
       "    REWARDING CONTEXT Ctx";
       "    WITH PAYLOAD AS RewardPayload" ]
    @ List.map (fun leg -> "        REQUIRE " ^ leg) legs
    @ [ "        ACCEPT";
        "    END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ])

(* The single-leg skeleton: the REQUIRE lands on physical line 11,
   column 9. *)
let source leg = source_lines [ leg ]

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

(* ------------------------------------------------------------------ *)
(* Concrete ScriptContext Data                                         *)

let d_b s = U.B (Bytes.of_string s)
let d_i n = U.I (Z.of_int n)
let d_constr tag fields = U.Constr (Z.of_int tag, fields)

let script_credential hash = d_constr 1 [ d_b hash ]
let pubkey_credential hash = d_constr 0 [ d_b hash ]

(* The policy payload record: Constr 0 in declaration order
   (PayTo, StakeKey, Min), riding the redeemer position. *)
let payload ~payto ~stake ~min =
  d_constr 0 [ payto; d_b stake; d_i min ]

let rewarding_script_info cred = d_constr P.ScriptInfo.rewarding_tag [ cred ]

(* Withdrawals entries: keys are V3 Credentials (TxInfo field 6 is
   Map Credential Lovelace) — [pubkey_credential]/[script_credential]
   above already build those shapes. [pointer_key] keeps the old V2
   pointer spelling: under the V3 decode it is a malformed key (a
   non-bytes payload) and fails closed. *)
let pointer_key = d_constr 1 [ d_i 0 ]

let base_context =
  Sc.to_script_context_data ~signatories:[] ~validity_lower:0
    (Sc.Spending
       { tx_id = "xr-tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

(* Patch one ScriptContext field (Conway layout: [TxInfo; Redeemer;
   ScriptInfo]). *)
let with_field index value ctx =
  match ctx with
  | U.Constr (tag, fields) when List.length fields = 3 ->
      let fields' =
        List.mapi (fun i f -> if i = index then value else f) fields
      in
      U.Constr (tag, fields')
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

(* Patch one TxInfo field (Conway layout, 16 fields). *)
let with_txinfo_field index value ctx =
  match (ctx : U.data) with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
      match txinfo with
      | U.Constr (t, fields) when Z.equal t (Z.of_int P.TxInfo.constr_tag)
                                 && List.length fields = 16 ->
          let fields' =
            List.mapi (fun i f -> if i = index then value else f) fields
          in
          U.Constr (tag, [ U.Constr (t, fields'); redeemer; script_info ])
      | _ -> assert_failure "expected 16-field TxInfo")
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let with_redeemer payload ctx = with_field 1 payload ctx

let with_script_info info ctx = with_field 2 info ctx

let with_wdrl entries ctx =
  with_txinfo_field P.TxInfo.wdrl (U.Map entries) ctx

(* The standard rewarding context: the reward credential in ScriptInfo, the
   policy payload in the redeemer, withdrawals optional. *)
let rewarding_ctx ~cred ~payload ?(wdrl = []) () =
  base_context |> with_redeemer payload |> with_script_info (rewarding_script_info cred)
  |> with_wdrl wdrl

let spending_script_info d =
  d_constr P.ScriptInfo.spending_tag
    [ d_constr 0 [ d_b "xr-tx"; d_i 0 ]; d_constr 0 [ d ] ]

(* ------------------------------------------------------------------ *)
(* Compile + evaluate                                                  *)

let diagnostic_text outcome =
  String.concat "; "
    (List.map Diagnostic.to_string outcome.Compile.diagnostics)

let compile_artifacts ~label src =
  let outcome = Canonical.compile_source ~filename:"xr_reward.abas" src in
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.Compile.diagnostics) ->
      arts
  | _ ->
      assert_failure
        (label ^ ": expected compile artifacts; diags=[" ^ diagnostic_text outcome ^ "]")

let compile_error ~label src =
  let outcome = Canonical.compile_source ~filename:"xr_reward.abas" src in
  if
    (match outcome.Compile.artifacts with
     | Some _ when not (Diagnostic.has_error outcome.Compile.diagnostics) ->
         false
     | _ -> true)
  then
    match
      List.find_opt
        (fun (d : Diagnostic.t) -> Diagnostic.has_error [ d ])
        outcome.Compile.diagnostics
    with
    | Some d -> (d, diagnostic_text outcome)
    | None -> assert_failure (label ^ ": expected an Error diagnostic")
  else assert_failure (label ^ ": expected a compile error")

let assert_accept ~label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  if not (Eval.is_unit_success outcome) then
    assert_failure
      (label ^ ": got "
       ^ (match outcome with
          | Eval.Failure m -> "Failure(" ^ m ^ ")"
          | Eval.Unsupported m -> "Unsupported(" ^ m ^ ")"
          | Eval.Success _ -> "Success(non-unit)"))

let assert_reject ~label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  if not (Eval.is_failure outcome) then
    assert_failure (label ^ ": expected reject, got success")
  else
    match outcome with
    | Eval.Failure m -> assert_bool (label ^ ": reject message") (m <> "")
    | _ -> ()

(* A reject via the program's own Error term: the reference CEK surfaces
   the error term as the bare "error term" failure, while a builtin
   machine fault carries its own text (lane 48r2 S4: malformed Rewarding
   payloads must take the explicit-check path, never a fault). *)
let assert_reject_error_term ~label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  match outcome with
  | Eval.Failure m ->
      assert_equal ~msg:(label ^ ": Error term (not a machine fault)")
        "error term" m
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ ": expected reject")

(* Lane 99 item 4 (DEBT-DEFECTS-3): lowering diagnostics render with
   the bare message under code ABAS-LOWER, so route rows pin the code
   field plus the route's bare shape text ([~needle]); check-side rows
   keep pinning their exact code. *)
let assert_code_and_position ~label ~code ~line ~column ?(needle = "")
    (d, text) =
  let needle = if needle = "" then code else needle in
  assert_equal ~msg:(label ^ ": code") ~printer:(fun s -> s) code
    d.Diagnostic.code;
  assert_bool
    (Printf.sprintf "%s: expected %s, got [%s]" label needle text)
    (contains ~needle text);
  match d.Diagnostic.primary with
  | None -> assert_failure (label ^ ": expected a located diagnostic")
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") ~printer:string_of_int line
        loc.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": column") ~printer:string_of_int column
        loc.Diagnostic.col_start

let parse_error ~filename src =
  match Parser.parse ~filename src with
  | Error error -> error
  | Ok _ -> assert_failure "expected a parse error"

let check_error ~filename src =
  match Parser.parse ~filename src with
  | Error error -> error
  | Ok program -> (
      match Check.check program with
      | Error error -> error
      | Ok _ -> assert_failure "expected a check error")

(* ------------------------------------------------------------------ *)
(* Parse/check-positive (WO-XR-adabasic DoD (a))                       *)

let test_parse_positive _ =
  let src = source "REWARD_CREDENTIAL_EQ(PayTo)" in
  match Parser.parse ~filename:"xr_reward.abas" src with
  | Error error ->
      assert_failure
        ("parse rejected the rewarding boundary: "
       ^ Syntax.error_to_string error)
  | Ok program -> (
      match program.validators with
      | [ validator ] -> (
          (* The purpose line fixed the purpose and the context name. *)
          match validator.Ast.purpose with
          | Some Ast.Rewarding -> (
              match validator.Ast.context with
              | Some ctx -> assert_equal ~printer:(fun s -> s) "Ctx" ctx.spelling
              | None -> assert_failure "expected the REWARDING CONTEXT name")
          | _ -> assert_failure "expected the Rewarding purpose")
      | _ -> assert_failure "expected exactly one validator")

let test_compile_positive_route _ =
  List.iter
    (fun leg ->
      let arts = compile_artifacts ~label:leg (source leg) in
      assert_bool (leg ^ ": expected a non-empty UPLC artifact")
        (String.length arts.Arts.uplc_text > 0))
    [ "REWARD_CREDENTIAL_EQ(PayTo)";
      "REWARD_PAYS_TO_KEY(StakeKey)";
      "REWARD_WITHDRAWN_PRESENT()";
      "REWARD_WITHDRAWN_AT_LEAST(Min)";
      (* Composed policy: equality, key probe, and the withdrawals
         quantity in one body (one route). *)
    ];
  let arts =
    compile_artifacts ~label:"composed"
      (source_lines
         [ "REWARD_CREDENTIAL_EQ(PayTo)";
           "REWARD_PAYS_TO_KEY(StakeKey)";
           "REWARD_WITHDRAWN_AT_LEAST(Min)" ])
  in
  assert_bool "composed: expected a non-empty UPLC artifact"
    (String.length arts.Arts.uplc_text > 0)

(* ------------------------------------------------------------------ *)
(* Semantics: REWARD_CREDENTIAL_EQ                                     *)

let test_reward_credential_eq_semantics _ =
  let arts =
    compile_artifacts ~label:"eq" (source "REWARD_CREDENTIAL_EQ(PayTo)")
  in
  (* The payload-declared script credential equals the reward credential. *)
  assert_accept ~label:"eq equal script credential" arts
    (rewarding_ctx ~cred:(script_credential reward_hash)
       ~payload:(payload ~payto:(script_credential reward_hash)
                   ~stake:stake_key ~min:1)
       ());
  (* A different payload rejects. *)
  assert_reject ~label:"eq foreign credential" arts
    (rewarding_ctx ~cred:(script_credential reward_hash)
       ~payload:(payload ~payto:(script_credential other_hash)
                   ~stake:stake_key ~min:1)
       ());
  (* Equality is bytewise on the credential payload (the lane I-A law): a
     PubKey-tag reward credential with the equal payload compares equal. *)
  assert_accept ~label:"eq pubkey tag equal payload" arts
    (rewarding_ctx ~cred:(pubkey_credential reward_hash)
       ~payload:(payload ~payto:(script_credential reward_hash)
                   ~stake:stake_key ~min:1)
       ());
  (* Fail closed: a malformed credential tag (neither 0 nor 1). *)
  assert_reject ~label:"eq malformed reward credential tag" arts
    (rewarding_ctx ~cred:(d_constr 5 [ d_b reward_hash ])
       ~payload:(payload ~payto:(script_credential reward_hash)
                   ~stake:stake_key ~min:1)
       ());
  (* Fail closed: a NEGATIVE credential tag (review F4). The tag check is an
     exact {0,1} membership test, not a bare `<= 1` bound — a malformed
     `Constr (-1)` ScriptInfo credential fails at the decode, even at an
     equal payload (the leg that compares payload bytes cannot act on an
     unvalidated tag). *)
  assert_reject ~label:"eq negative reward credential tag" arts
    (rewarding_ctx ~cred:(d_constr (-1) [ d_b reward_hash ])
       ~payload:(payload ~payto:(script_credential reward_hash)
                   ~stake:stake_key ~min:1)
       ())

(* ------------------------------------------------------------------ *)
(* Semantics: REWARD_PAYS_TO_KEY                                       *)

let hex_of bytes =
  String.concat ""
    (List.init (Bytes.length bytes) (fun i ->
         Printf.sprintf "%02x" (Char.code (Bytes.get bytes i))))

let test_reward_pays_to_key_semantics _ =
  let arts =
    compile_artifacts ~label:"key" (source "REWARD_PAYS_TO_KEY(StakeKey)")
  in
  (* The reward credential is a PubKey credential at the payload key. *)
  assert_accept ~label:"key equal pubkey credential" arts
    (rewarding_ctx ~cred:(pubkey_credential stake_key)
       ~payload:(payload ~payto:(script_credential reward_hash)
                   ~stake:stake_key ~min:1)
       ());
  (* The 56-hex literal spelling (the beneficiary law). *)
  assert_accept ~label:"key 56-hex literal"
    (compile_artifacts ~label:"key-lit"
       (source
          (Printf.sprintf "REWARD_PAYS_TO_KEY(PaymentKeyHash(\"%s\"))"
             (hex_of (Bytes.of_string stake_key)))))
    (rewarding_ctx ~cred:(pubkey_credential stake_key)
       ~payload:(payload ~payto:(script_credential reward_hash)
                   ~stake:"unused" ~min:1)
       ());
  (* A Script credential is a well-formed "no": the predicate is false and
     the policy rejects — even at an equal payload. *)
  assert_reject ~label:"key script credential rejects" arts
    (rewarding_ctx ~cred:(script_credential stake_key)
       ~payload:(payload ~payto:(script_credential reward_hash)
                   ~stake:stake_key ~min:1)
       ());
  (* A different key rejects. *)
  assert_reject ~label:"key foreign key" arts
    (rewarding_ctx ~cred:(pubkey_credential other_hash)
       ~payload:(payload ~payto:(script_credential reward_hash)
                   ~stake:stake_key ~min:1)
       ());
  (* Fail closed: a malformed credential tag. *)
  assert_reject ~label:"key malformed credential tag" arts
    (rewarding_ctx ~cred:(d_constr 7 [ d_b stake_key ])
       ~payload:(payload ~payto:(script_credential reward_hash)
                   ~stake:stake_key ~min:1)
       ())

(* ------------------------------------------------------------------ *)
(* Semantics: the withdrawals view                                     *)

let test_reward_withdrawn_present_semantics _ =
  let arts =
    compile_artifacts ~label:"present"
      (source_lines
         [ "REWARD_CREDENTIAL_EQ(PayTo)"; "REWARD_WITHDRAWN_PRESENT()" ])
  in
  (* Script-credential reward: the claim is visible as a V3 Credential
     key (tag 1 with the script hash). *)
  let scred = script_credential reward_hash in
  let spay =
    payload ~payto:(script_credential reward_hash) ~stake:stake_key ~min:1
  in
  assert_accept ~label:"present with entry" arts
    (rewarding_ctx ~cred:scred ~payload:spay
       ~wdrl:[ (scred, d_i 2_000_000) ]
       ());
  (* An entry keyed by the reward credential at amount zero is still
     present (the view lists the credential). *)
  assert_accept ~label:"present at zero" arts
    (rewarding_ctx ~cred:scred ~payload:spay ~wdrl:[ (scred, d_i 0) ] ());
  (* Key-hash rewards read the same way, in the key shape (tag 0). *)
  let kcred = pubkey_credential reward_hash in
  let kpay =
    payload ~payto:(pubkey_credential reward_hash) ~stake:stake_key ~min:1
  in
  assert_accept ~label:"present key-hash entry" arts
    (rewarding_ctx ~cred:kcred ~payload:kpay
       ~wdrl:[ (kcred, d_i 2_000_000) ] ());
  (* An empty withdrawals view rejects. *)
  assert_reject ~label:"present empty view" arts
    (rewarding_ctx ~cred:scred ~payload:spay ());
  (* A foreign-only view rejects: the foreign entries are skipped, no own
     entry is found, the exhausted map rejects. *)
  assert_reject ~label:"present foreign entry" arts
    (rewarding_ctx ~cred:scred ~payload:spay
       ~wdrl:[ (script_credential other_hash, d_i 9_000_000) ]
       ());
  assert_reject ~label:"present foreign key entry" arts
    (rewarding_ctx ~cred:kcred ~payload:kpay
       ~wdrl:[ (pubkey_credential other_hash, d_i 9_000_000) ]
       ());
  (* Tag-sensitivity: equal payload bytes in the other Credential shape
     are a different credential and are skipped — a foreign-only view
     still rejects. *)
  assert_reject ~label:"present same-bytes key shape" arts
    (rewarding_ctx ~cred:scred ~payload:spay
       ~wdrl:[ (pubkey_credential reward_hash, d_i 9_000_000) ]
       ());
  assert_reject ~label:"present same-bytes script shape" arts
    (rewarding_ctx ~cred:kcred ~payload:kpay
       ~wdrl:[ (script_credential reward_hash, d_i 9_000_000) ]
       ());
  (* Map-lookup semantics (user decision 2026-11-04 "Skip foreign
     entries"): a well-formed foreign Credential is skipped wherever it
     appears — own-before-foreign, foreign-before-own (P7), and
     foreign-own-foreign all accept. *)
  assert_accept ~label:"present own entry before foreign" arts
    (rewarding_ctx ~cred:scred ~payload:spay
       ~wdrl:[ (scred, d_i 2); (script_credential other_hash, d_i 1) ]
       ());
  assert_accept ~label:"present foreign entry before own" arts
    (rewarding_ctx ~cred:scred ~payload:spay
       ~wdrl:[ (script_credential other_hash, d_i 1); (scred, d_i 2) ]
       ());
  assert_accept ~label:"present foreign own foreign" arts
    (rewarding_ctx ~cred:scred ~payload:spay
       ~wdrl:[ (script_credential other_hash, d_i 1); (scred, d_i 2);
               (pubkey_credential other_hash, d_i 3) ]
       ());
  (* Same-bytes other tag before the own entry is skipped: accepts. *)
  assert_accept ~label:"present same-bytes other tag before own" arts
    (rewarding_ctx ~cred:scred ~payload:spay
       ~wdrl:[ (pubkey_credential reward_hash, d_i 9_000_000); (scred, d_i 2) ]
       ());
  (* Malformed keys fail closed wherever they appear: before the own
     entry, and after it — the PRESENT walk visits the whole map (the
     whole map must be well-formed). *)
  assert_reject ~label:"present malformed key before own" arts
    (rewarding_ctx ~cred:scred ~payload:spay
       ~wdrl:[ (d_constr 9 [ d_b reward_hash ], d_i 1); (scred, d_i 2) ]
       ());
  assert_reject ~label:"present malformed key after own" arts
    (rewarding_ctx ~cred:scred ~payload:spay
       ~wdrl:[ (scred, d_i 2); (d_constr 9 [ d_b reward_hash ], d_i 1) ]
       ());
  (* Fail closed: a malformed entry amount (not an integer). *)
  assert_reject ~label:"present malformed amount" arts
    (rewarding_ctx ~cred:scred ~payload:spay ~wdrl:[ (scred, d_b "nan") ] ());
  (* Fail closed: a malformed key tag (neither 0 nor 1, including the
     negative shape). *)
  assert_reject ~label:"present malformed key tag" arts
    (rewarding_ctx ~cred:scred ~payload:spay
       ~wdrl:[ (d_constr 9 [ d_b reward_hash ], d_i 1) ] ());
  assert_reject ~label:"present negative key tag" arts
    (rewarding_ctx ~cred:scred ~payload:spay
       ~wdrl:[ (d_constr (-1) [ d_b reward_hash ], d_i 1) ] ());
  (* Fail closed: a key payload that is not a bytestring faults the
     decode (the old V2 pointer spelling lands here). *)
  assert_reject ~label:"present non-bytes key payload" arts
    (rewarding_ctx ~cred:scred ~payload:spay
       ~wdrl:[ (pointer_key, d_i 9_000_000) ] ())

let test_reward_withdrawn_at_least_semantics _ =
  let arts =
    compile_artifacts ~label:"at-least"
      (source "REWARD_WITHDRAWN_AT_LEAST(Min)")
  in
  let cred = pubkey_credential reward_hash in
  let ctx ~min ?(wdrl = []) () =
    rewarding_ctx ~cred
      ~payload:(payload ~payto:(script_credential reward_hash)
                  ~stake:stake_key ~min)
      ~wdrl ()
  in
  (* The withdrawn quantity reaches the bound; above the bound also
     accepts. *)
  assert_accept ~label:"at-least met" arts
    (ctx ~min:5 ~wdrl:[ (cred, d_i 5) ] ());
  assert_accept ~label:"at-least above" arts
    (ctx ~min:5 ~wdrl:[ (cred, d_i 6) ] ());
  (* A script-credential reward reads the same way, in the script shape. *)
  assert_accept ~label:"at-least script entry met" arts
    (rewarding_ctx ~cred:(script_credential reward_hash)
       ~payload:(payload ~payto:(script_credential reward_hash)
                   ~stake:stake_key ~min:5)
       ~wdrl:[ (script_credential reward_hash, d_i 5) ] ());
  assert_reject ~label:"at-least script entry below" arts
    (rewarding_ctx ~cred:(script_credential reward_hash)
       ~payload:(payload ~payto:(script_credential reward_hash)
                   ~stake:stake_key ~min:5)
       ~wdrl:[ (script_credential reward_hash, d_i 4) ] ());
  (* Tag-sensitivity: equal bytes in the other Credential shape are a
     different credential and are skipped — foreign-only, the sum stays 0
     and the bound rejects. *)
  assert_reject ~label:"at-least same-bytes script shape" arts
    (ctx ~min:5 ~wdrl:[ (script_credential reward_hash, d_i 5) ] ());
  (* The bound is >=: strictly below rejects. *)
  assert_reject ~label:"at-least below" arts
    (ctx ~min:5 ~wdrl:[ (cred, d_i 4) ] ());
  (* An absent entry counts as quantity 0 (the value predicates' law). *)
  assert_reject ~label:"at-least absent" arts (ctx ~min:1 ());
  assert_accept ~label:"at-least absent at bound zero" arts (ctx ~min:0 ());
  (* A negative payload-field bound makes >= trivially true and rejects
     (the runtime non-negative guard). *)
  assert_reject ~label:"at-least negative field bound" arts (ctx ~min:(-3) ());
  (* Literal bounds: non-negative literal, checked already (negative
     literals are a check-time located rejection — see diagnostics). *)
  let zero =
    compile_artifacts ~label:"at-least-0"
      (source "REWARD_WITHDRAWN_AT_LEAST(0)")
  in
  assert_accept ~label:"at-least literal 0 absent" zero (ctx ~min:1 ());
  let one =
    compile_artifacts ~label:"at-least-1"
      (source "REWARD_WITHDRAWN_AT_LEAST(1)")
  in
  assert_reject ~label:"at-least literal 1 absent" one (ctx ~min:1 ());
  (* The walk accumulates across entries with no compiler cap: eight
     repeated own-key entries of 1 meet a bound of 8 but not 9
     (duplicate keys cannot arise on ledger — Map keys are unique — so
     this exercises the loop itself through the reference evaluator). *)
  let repeated count = List.init count (fun _ -> (cred, d_i 1)) in
  assert_accept ~label:"at-least eight repeated entries meet bound" arts
    (ctx ~min:8 ~wdrl:(repeated 8) ());
  assert_reject ~label:"at-least repeated entries below bound" arts
    (ctx ~min:9 ~wdrl:(repeated 8) ());
  (* Foreign entries never count: nine foreign entries and no match
     reject on the threshold (the skipped sum 0 is below the bound), not
     on a credential check. *)
  let foreign index =
    (pubkey_credential (String.make 28 (Char.chr (index + 1))), d_i 1)
  in
  assert_reject ~label:"at-least nine foreign entries and no match" arts
    (ctx ~min:5 ~wdrl:(List.init 9 foreign) ());
  (* A foreign entry before the own entry (A9) is skipped: the match still
     counts. Foreign-own-foreign accepts the same way. *)
  assert_accept ~label:"at-least foreign entry before own" arts
    (ctx ~min:5
       ~wdrl:[ (pubkey_credential other_hash, d_i 100); (cred, d_i 5) ]
       ());
  assert_accept ~label:"at-least foreign own foreign" arts
    (ctx ~min:5
       ~wdrl:[ (pubkey_credential other_hash, d_i 7); (cred, d_i 5);
               (script_credential other_hash, d_i 8) ]
       ());
  (* Same-bytes other tag before the own entry is skipped: accepts. *)
  assert_accept ~label:"at-least same-bytes other tag before own" arts
    (ctx ~min:5
       ~wdrl:[ (script_credential reward_hash, d_i 9_000_000); (cred, d_i 5) ]
       ());
  (* Foreign entries carrying large amounts never count: own 5 plus
     foreign millions still rejects a bound of 6, and own 5 meets a bound
     of 5 despite a foreign fortune beside it. *)
  assert_reject ~label:"at-least foreign large amounts do not count" arts
    (ctx ~min:6
       ~wdrl:[ (cred, d_i 5); (pubkey_credential other_hash, d_i 9_000_000) ]
       ());
  assert_accept ~label:"at-least own met despite foreign large" arts
    (ctx ~min:5
       ~wdrl:[ (pubkey_credential other_hash, d_i 9_000_000); (cred, d_i 5) ]
       ());
  (* Malformed keys fail closed wherever they appear: before the own
     entry, and after it — the AT_LEAST walk visits the whole map (the
     whole map must be well-formed). *)
  assert_reject ~label:"at-least malformed key before own" arts
    (ctx ~min:5
       ~wdrl:[ (d_constr 9 [ d_b reward_hash ], d_i 5); (cred, d_i 5) ]
       ());
  assert_reject ~label:"at-least malformed key after own" arts
    (ctx ~min:5
       ~wdrl:[ (cred, d_i 5); (d_constr 9 [ d_b reward_hash ], d_i 5) ]
       ())

(* A composed policy (equality, key probe, and the withdrawals
   quantity in one body) reads the withdrawals view through the same
   V3 key decode: the reward must be a key credential at the payload
   stake key, and the entry is that same Credential key. *)
let test_reward_composed_withdrawal_semantics _ =
  let arts =
    compile_artifacts ~label:"composed"
      (source_lines
         [ "REWARD_CREDENTIAL_EQ(PayTo)";
           "REWARD_PAYS_TO_KEY(StakeKey)";
           "REWARD_WITHDRAWN_AT_LEAST(Min)" ])
  in
  let cred = pubkey_credential stake_key in
  let ctx ~min ~wdrl =
    rewarding_ctx ~cred
      ~payload:(payload ~payto:cred ~stake:stake_key ~min)
      ~wdrl ()
  in
  assert_accept ~label:"composed met" arts (ctx ~min:5 ~wdrl:[ (cred, d_i 5) ]);
  assert_reject ~label:"composed below" arts
    (ctx ~min:5 ~wdrl:[ (cred, d_i 4) ]);
  (* A script reward rejects at the key probe even with its own
     withdrawal present. *)
  let scred = script_credential stake_key in
  assert_reject ~label:"composed script reward rejects" arts
    (rewarding_ctx ~cred:scred
       ~payload:(payload ~payto:scred ~stake:stake_key ~min:5)
       ~wdrl:[ (scred, d_i 9) ] ())

(* ------------------------------------------------------------------ *)
(* Fail-closed boundaries (WO-XR-adabasic constraint 3)                *)

let test_wrong_purpose_rejects_located _ =
  let arts =
    compile_artifacts ~label:"wrong-purpose"
      (source_lines [ "REWARD_CREDENTIAL_EQ(PayTo)"; "REWARD_WITHDRAWN_PRESENT()" ])
  in
  let payload = payload ~payto:(script_credential reward_hash) ~stake:stake_key ~min:1 in
  (* The S-02 purpose gate dominates the body: any wrong-purpose or
     malformed ScriptInfo rejects before a policy leg runs. The reference
     CEK reports the (message-free) error term — the flat UPLC form of the
     shared backend — so the assertion is the fail-closed rejection. *)
  let spending_ctx =
    base_context |> with_redeemer payload
    |> with_script_info
         (spending_script_info (d_constr 0 [ d_b "xr-ben"; d_i 0 ]))
  in
  assert_reject ~label:"spending script info under rewarding validator" arts
    spending_ctx;
  let malformed_ctx =
    rewarding_ctx ~cred:(script_credential reward_hash) ~payload ()
    |> with_script_info (d_constr 7 [ script_credential reward_hash ])
  in
  assert_reject ~label:"malformed script info tag" arts malformed_ctx;
  let wrong_arity_ctx =
    rewarding_ctx ~cred:(script_credential reward_hash) ~payload ()
    |> with_script_info
         (d_constr P.ScriptInfo.rewarding_tag
            [ script_credential reward_hash; d_i 0 ])
  in
  assert_reject ~label:"rewarding script info wrong arity" arts wrong_arity_ctx;
  (* A zero-field RewardingScript errors on the exact-arity shape check
     (lane 48r2 S4) — fail closed, never a machine fault. *)
  let zero_field_ctx =
    rewarding_ctx ~cred:(script_credential reward_hash) ~payload ()
    |> with_script_info (d_constr P.ScriptInfo.rewarding_tag [])
  in
  assert_reject_error_term ~label:"rewarding script info zero fields" arts
    zero_field_ctx;
  (* A non-constr credential errors on the explicit kind test. *)
  let bad_cred_ctx =
    rewarding_ctx ~cred:(script_credential reward_hash) ~payload ()
    |> with_script_info (d_constr P.ScriptInfo.rewarding_tag [ d_i 5 ])
  in
  assert_reject_error_term ~label:"rewarding credential not a constr" arts
    bad_cred_ctx;
  (* A non-bytestring credential payload errors on the explicit kind test. *)
  let bad_cred_payload_ctx =
    rewarding_ctx ~cred:(script_credential reward_hash) ~payload ()
    |> with_script_info
         (d_constr P.ScriptInfo.rewarding_tag [ d_constr 0 [ d_i 5 ] ])
  in
  assert_reject_error_term ~label:"rewarding credential payload not bytes"
    arts bad_cred_payload_ctx

let test_payload_fail_closed _ =
  let arts =
    compile_artifacts ~label:"payload" (source "REWARD_CREDENTIAL_EQ(PayTo)")
  in
  let cred = script_credential reward_hash in
  (* A non-constr payload errors on the explicit kind test (lane 48r2 S4)
     — fail closed, never a machine fault. *)
  assert_reject_error_term ~label:"payload not a constr" arts
    (rewarding_ctx ~cred ~payload:(d_i 5) ());
  (* A wrong field count errors on the null-proven shape check. *)
  assert_reject_error_term ~label:"payload wrong field count" arts
    (rewarding_ctx ~cred ~payload:(d_constr 0 [ cred ]) ())

(* ------------------------------------------------------------------ *)
(* Located diagnostics (WO-XR-adabasic DoD (b))                        *)

(* Parse-position pins: the purpose line is physical line 7 in these
   seven-line-header sources; the purpose token starts at column 5
   (four-space indent). Residual-closure 2026-10-05 stage R3 lane MA:
   MINTING CONTEXT is no longer an ABAS-E2280 refusal (the minting wave
   sanctioned it — its E2280 pin moved to the lane MA suite as a
   parse-positive), so the still-refused purpose word pinned here is
   CERTIFYING. *)
let test_parse_diagnostics _ =
  (* Residual-closure 2026-10-05 stage R3 wave 2 lane XA: CERTIFYING
     CONTEXT and VOTING CONTEXT are no longer refusals — the governance
     wave sanctioned them (their E2280 pins moved to the lane XA suite as
     parse-positives); the same purpose-line shapes pinned here parse with
     the right purpose and context. *)
  let sanctioned_src purpose =
    String.concat "\n"
      [ "CONTRACT XrReward"; "TARGET PlutusV3"; "TYPE RewardPayload AS RECORD";
        "  PayTo AS Credential"; "END TYPE"; "VALIDATOR Claim";
        "    " ^ purpose ^ " CONTEXT Ctx"; "    ACCEPT"; "END VALIDATOR";
        "END CONTRACT"; "" ]
  in
  List.iter
    (fun (purpose, expected) ->
      match Parser.parse ~filename:"xr.abas" (sanctioned_src purpose) with
      | Error error ->
          assert_failure
            (Printf.sprintf "%s CONTEXT must parse: %s" purpose
               (Syntax.error_to_string error))
      | Ok program -> (
          match program.validators with
          | [ validator ] ->
              assert_equal ~msg:(purpose ^ " CONTEXT: purpose") (Some expected)
                validator.Ast.purpose;
              assert_equal ~msg:(purpose ^ " CONTEXT: context") "Ctx"
                (match validator.Ast.context with
                 | Some ctx -> ctx.Ast.spelling
                 | None -> "<none>")
          | _ -> assert_failure (purpose ^ " CONTEXT: validator lost")))
    [ ("CERTIFYING", Ast.Certifying); ("VOTING", Ast.Voting) ];
  (* A dangling purpose word (no CONTEXT <name>) keeps the located
     malformed-shape rejection, now naming both sanctioned spellings. *)
  let dangling_src =
    String.concat "\n"
      [ "CONTRACT XrReward"; "TARGET PlutusV3"; "TYPE RewardPayload AS RECORD";
        "  PayTo AS Credential"; "END TYPE"; "VALIDATOR Claim";
        "    REWARDING CONTEXT"; "    ACCEPT"; "END VALIDATOR";
        "END CONTRACT"; "" ]
  in
  let dangling = parse_error ~filename:"xr.abas" dangling_src in
  assert_equal ~msg:"dangling purpose line: code" "ABAS-E2101" dangling.code;
  assert_bool
    ("dangling purpose line names the rewarding spelling: "
     ^ dangling.message)
    (contains ~needle:"REWARDING CONTEXT" dangling.message)

(* Check-position pins (through the compile route, which reports check
   errors as located Typing diagnostics). The REQUIRE leg is physical line
   11; "        REQUIRE " is 16 characters, so a callee starts at column 17
   (1-based parser columns). Operand columns: REWARD_CREDENTIAL_EQ has 20
   characters (cols 17-36, `(` 37, operand 38); REWARD_PAYS_TO_KEY 18
   (cols 17-34, `(` 35, operand 36); REWARD_WITHDRAWN_AT_LEAST 25 (cols
   17-41, `(` 42, operand 43). Arity errors locate at the call. *)
let test_check_diagnostics _ =
  let at ~code ?(line = 11) ?(column = 17) leg = (code, leg, line, column) in
  List.iter
    (fun (code, leg, line, column) ->
      assert_code_and_position
        ~label:(Printf.sprintf "%s at %s" code leg)
        ~code ~line ~column
        (compile_error ~label:leg (source leg)))
    [ at ~code:"ABAS-E2281" "REWARD_CREDENTIAL_EQ()";
      at ~code:"ABAS-E2281" "REWARD_CREDENTIAL_EQ(PayTo, PayTo)";
      at ~code:"ABAS-E2282" "REWARD_PAYS_TO_KEY(StakeKey, Min)";
      at ~code:"ABAS-E2283" "REWARD_WITHDRAWN_PRESENT(Min)";
      at ~code:"ABAS-E2284" "REWARD_WITHDRAWN_AT_LEAST()";
      at ~code:"ABAS-E2273" ~column:38 "REWARD_CREDENTIAL_EQ(\"0c0c\")";
      at ~code:"ABAS-E2273" ~column:38 "REWARD_CREDENTIAL_EQ(StakeKey)";
      at ~code:"ABAS-E2254" ~column:36 "REWARD_PAYS_TO_KEY(Min)";
      at ~code:"ABAS-E2261" ~column:43 "REWARD_WITHDRAWN_AT_LEAST(-1)";
      at ~code:"ABAS-E2257" ~column:43 "REWARD_WITHDRAWN_AT_LEAST(PayTo)" ];
  (* Unknown record type at the payload WITH. *)
  let unknown_src =
    String.concat "\n"
      [ "CONTRACT XrReward"; "TARGET PlutusV3"; "VALIDATOR Claim";
        "    REWARDING CONTEXT Ctx"; "    WITH PAYLOAD AS NoSuch";
        "        REQUIRE REWARD_WITHDRAWN_PRESENT()"; "        ACCEPT";
        "    END WITH"; "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let unknown = check_error ~filename:"xr.abas" unknown_src in
  assert_bool
    ("unknown payload record names the type: " ^ unknown.message)
    (contains ~needle:"NoSuch" unknown.message)

(* The route's fail-closed refusals: a claimed REWARDING CONTEXT validator
   whose body is not the sanctioned shape gets a located ABAS-LOWER
   diagnostic carrying the route's bare shape text (never a silent
   accept). EP-ADABASIC M1: a
   spending-style datum decode is a purpose-specific read under the wrong
   named purpose, so the checker refuses it (ABAS-E2312) before the route
   runs. That pin flipped on purpose. *)
let test_route_refusals_located _ =
  (* A spending-style datum decode under the rewarding line. *)
  let datum_src =
    String.concat "\n"
      [ "CONTRACT XrReward"; "TARGET PlutusV3"; "TYPE RewardPayload AS RECORD";
        "  PayTo AS Credential"; "END TYPE"; "VALIDATOR Claim";
        "    REWARDING CONTEXT Ctx"; "    WITH DATUM AS RewardPayload";
        "        REQUIRE REWARD_WITHDRAWN_PRESENT()"; "        ACCEPT";
        "    END WITH"; "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  assert_code_and_position ~label:"datum decode under rewarding"
    ~code:"ABAS-E2312" ~line:8 ~column:10
    (compile_error ~label:"datum decode" datum_src);
  (* A body without any payload decode. *)
  let plain_src =
    String.concat "\n"
      [ "CONTRACT XrReward"; "TARGET PlutusV3"; "VALIDATOR Claim";
        "    REWARDING CONTEXT Ctx";
        "        REQUIRE REWARD_WITHDRAWN_PRESENT()"; "        ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  assert_code_and_position ~label:"no payload decode" ~code:"ABAS-LOWER"
    ~needle:"a REWARDING CONTEXT validator decodes its policy payload with WITH PAYLOAD AS <record> and states REWARD_* REQUIRE legs before ACCEPT"
    ~line:3 ~column:1
    (compile_error ~label:"no payload decode" plain_src);
  (* A mixed leg (a non-rewarding predicate) refuses the body. *)
  let mixed_src =
    String.concat "\n"
      [ "CONTRACT XrReward"; "TARGET PlutusV3"; "TYPE RewardPayload AS RECORD";
        "  PayTo AS Credential"; "END TYPE"; "VALIDATOR Claim";
        "    REWARDING CONTEXT Ctx"; "    WITH PAYLOAD AS RewardPayload";
        "        REQUIRE REWARD_CREDENTIAL_EQ(PayTo)";
        "        REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()"; "        ACCEPT";
        "    END WITH"; "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  assert_code_and_position ~label:"mixed leg" ~code:"ABAS-LOWER" ~line:6
    ~needle:"a REWARDING CONTEXT payload body states only REWARD_* REQUIRE legs before ACCEPT"
    ~column:1
    (compile_error ~label:"mixed leg" mixed_src)

(* ------------------------------------------------------------------ *)
(* Additive-only guards                                                *)

(* WITH PAYLOAD under a non-rewarding validator keeps the pre-lane WITH
   refusal (byte-identical law). *)
let test_payload_refused_outside_rewarding _ =
  let spending_src =
    String.concat "\n"
      [ "CONTRACT XrReward"; "TARGET PlutusV3"; "TYPE RewardPayload AS RECORD";
        "  PayTo AS Credential"; "END TYPE"; "VALIDATOR Claim SPENDING";
        "    CONTEXT Ctx AS SCRIPTCONTEXT"; "    WITH PAYLOAD AS RewardPayload";
        "        REQUIRE REWARD_WITHDRAWN_PRESENT()"; "        ACCEPT";
        "    END WITH"; "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let error = check_error ~filename:"xr.abas" spending_src in
  assert_equal ~msg:"WITH PAYLOAD under SPENDING: code" "ABAS-E-NARROW"
    error.code;
  assert_bool
    ("WITH PAYLOAD under SPENDING keeps the pre-lane message: "
     ^ error.message)
    (contains ~needle:"must narrow DATUM or" error.message)

(* The GEN-7 purpose-gated empty ACCEPT on `VALIDATOR Claim REWARDING`
   (no CONTEXT line, no payload) keeps its exact previous route: it gates
   the purpose and accepts. *)
let test_gen7_empty_accept_unchanged _ =
  let src =
    String.concat "\n"
      [ "CONTRACT XrEmpty"; "TARGET PlutusV3"; "VALIDATOR Claim REWARDING";
        "    ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let arts = compile_artifacts ~label:"gen7" src in
  assert_accept ~label:"gen7 rewarding context" arts
    (rewarding_ctx ~cred:(script_credential reward_hash)
       ~payload:(d_i 0) ());
  assert_reject ~label:"gen7 spending context" arts
    (base_context
     |> with_script_info
          (spending_script_info (d_constr 0 [ d_b "xr-ben"; d_i 0 ])))

(* Format round-trip: the rewarding program renders and re-parses with the
   same purpose and context. *)
let test_format_round_trip _ =
  let src = source "REWARD_CREDENTIAL_EQ(PayTo)" in
  match Parser.parse ~filename:"xr_reward.abas" src with
  | Error error ->
      assert_failure ("round trip parse failed: " ^ Syntax.error_to_string error)
  | Ok program ->
      let formatted = Format.format program in
      assert_bool
        ("format renders the payload WITH: " ^ formatted)
        (contains ~needle:"WITH PAYLOAD AS RewardPayload" formatted);
      match Parser.parse ~filename:"xr_reward.abas" formatted with
      | Error error ->
          assert_failure
            ("reparse failed: " ^ Syntax.error_to_string error)
      | Ok reparsed -> (
          match reparsed.validators with
          | [ validator ] -> (
              match validator.Ast.purpose with
              | Some Ast.Rewarding -> (
                  match validator.Ast.context with
                  | Some ctx ->
                      assert_equal ~printer:(fun s -> s) "Ctx" ctx.spelling
                  | None -> assert_failure "reparse lost the context name")
              | _ -> assert_failure "reparse lost the Rewarding purpose")
          | _ -> assert_failure "reparse lost the validator")

(* ------------------------------------------------------------------ *)

let suite =
  "lane X-R adabasic: the rewarding boundary"
  >::: [
         "parse positive" >:: test_parse_positive;
         "compile positive route" >:: test_compile_positive_route;
         "REWARD_CREDENTIAL_EQ semantics" >::
         test_reward_credential_eq_semantics;
         "REWARD_PAYS_TO_KEY semantics" >:: test_reward_pays_to_key_semantics;
         "REWARD_WITHDRAWN_PRESENT semantics" >::
         test_reward_withdrawn_present_semantics;
         "REWARD_WITHDRAWN_AT_LEAST semantics" >::
         test_reward_withdrawn_at_least_semantics;
         "composed withdrawal semantics" >::
         test_reward_composed_withdrawal_semantics;
         "wrong purpose rejects located" >:: test_wrong_purpose_rejects_located;
         "payload fail closed" >:: test_payload_fail_closed;
         "parse diagnostics" >:: test_parse_diagnostics;
         "check diagnostics" >:: test_check_diagnostics;
         "route refusals located" >:: test_route_refusals_located;
         "WITH PAYLOAD refused outside rewarding" >::
         test_payload_refused_outside_rewarding;
         "GEN-7 empty ACCEPT unchanged" >:: test_gen7_empty_accept_unchanged;
         "format round trip" >:: test_format_round_trip;
       ]

let () = run_test_tt_main suite
