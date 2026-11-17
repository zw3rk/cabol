(** Gap-closure 2026-10-03 lane X-R: residual lowering for the rewarding
    boundary (WO-XR-adabasic).

    This module owns the checked-Core shapes of REWARDING CONTEXT validators:
    a [REWARDING CONTEXT <ctx>] purpose line (the canonical skeleton's
    purpose-constrained context line, mirroring SPENDING CONTEXT), a body
    that decodes the purpose payload once — [WITH PAYLOAD AS <record>] — and
    states only the rewarding REQUIRE legs before ACCEPT:

    - REWARD_CREDENTIAL_EQ(credential) — the reward credential equals the
      Credential-typed payload field. Equality is bytewise on the credential
      payload, tag-sensitive: both well-formed shapes (PubKey tag 0, Script
      tag 1) decode the same way, a wrong tag fails closed (the lane I-A
      equality law).
    - REWARD_PAYS_TO_KEY(key) — the reward credential is a PubKey credential
      whose payload equals the PaymentKeyHash operand (a payload field read
      or a 56-hex keyhash literal, the V-A beneficiary law). A Script
      credential makes the predicate false (the policy rejects); any
      malformed shape fails closed.
    - REWARD_WITHDRAWN_PRESENT — the withdrawals view (TxInfo.wdrl, field 6)
      lists an entry keyed by the reward credential: the claim is visible in
      the transaction.
    - REWARD_WITHDRAWN_AT_LEAST(bound) — the lovelace withdrawn for the
      reward credential is >= the bound. The withdrawals map is keyed by
      Credential (Plutus V3 TxInfo field 6 is Map Credential Lovelace),
      so keys are unique: the matched entry's quantity
      (absent counts as 0 — the value predicates' law) must reach the bound.
      A bound from a payload field carries the runtime non-negative guard; a
      negative literal bound is rejected at check (ABAS-E2261).

    Runtime truth of the rewarding context (the substrate's S-02 model):

    - ScriptInfo for the Rewarding purpose is [Constr 2 [Credential]]; the
      S-02 purpose gate proves the tag and exact arity before any business
      leg runs, so a wrong-purpose or malformed ScriptInfo rejects with a
      named message — fail closed, never a fabricated identity (FAM-2). The
      credential itself is read from the context only.
    - A rewarding ScriptInfo carries no datum, so the policy payload rides
      the position every purpose shares: the redeemer. [WITH PAYLOAD AS
      <record>] decodes ScriptContext field 1 (the redeemer) as Constr 0
      with exactly the declared field count, binding each declared field
      once, in declaration order, typed as declared (bytes → UnBData, int →
      UnIData, Credential → raw Data decoded by the equality leg). A missing
      or malformed payload fails closed before any leg runs — no partly
      decoded payload reaches the policy.
    - The withdrawals walk reads the whole wdrl map with map-lookup
      semantics (user decision 2026-11-04 "Skip foreign entries"). The
      source writes no collection cap, and the compiler does not insert
      one. Keys are V3 Credentials — [Constr 0 [key-hash bytes]] or
      [Constr 1 [script-hash bytes]] — compared as a whole (tag and
      payload bytes) with the reward credential in the ScriptInfo
      Credential shape: a full match counts; a well-formed Credential that
      is not the reward credential is SKIPPED wherever it appears (before
      or after the match), leaving the accumulator unchanged. Any other
      key tag, a non-bytes key payload, or a key with the wrong arity
      fails closed. The matched entry's lovelace must decode as an integer
      or the shape fails closed. An exhausted map with no match rejects
      for PRESENT and counts 0 for AT_LEAST (the value predicates' law).
      Duplicate keys cannot arise from the ledger (Map keys are unique),
      so the walk keeps the inherited accumulate-on-match shape without
      any duplicate-specific rule: unobservable on ledger, fail-closed
      everywhere else.

    It does not inspect source paths, source bytes, contract names, or
    validator names. Every REWARDING CONTEXT validator is claimed (fail
    closed, located): bodies that do not decode [WITH PAYLOAD AS <record>]
    over rewarding legs are refused with a located diagnostic naming the
    sanctioned shape. Validators without a REWARDING purpose or without a
    context return [Not_applicable] and keep their exact previous routes
    (GEN-7 purpose-gated empty ACCEPT, ABAS-E2402) — additive-only. *)

module Core = Basic_core
module Builder = Cabol_backend.Cps_builder
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Runtime = Basic_signer_runtime
module Gate = Cabol_backend.Purpose_gate
module C = Cabol_cps.Cps_ast
module Layout = Cabol_kernel.Script_context.Layout
(* The kernel Layout re-export carries only the Spending and Minting
   ScriptInfo submodules (the recorded PasCard-lane gap); the Rewarding
   field index comes from the source-of-truth table directly. *)
module P = Cabol_common.Plutus_v3

type attempt =
  | Not_applicable
  | Compiled of Compile.compile_outcome
  | Lowering_error of Syntax.error

let malformed_core = "ABAS-XR-CORE"

let mk_error span code message = { Syntax.code = code; span; message }

let error_at span code message = Error (mk_error span code message)

let ( let* ) = Result.bind

(* The named runtime rejects (all fail closed). *)
let purpose_reject = "AdaBasic rewarding validator requires a REWARDING script purpose"
let payload_reject = "AdaBasic rewarding payload is missing or malformed"
let credential_reject = "AdaBasic rewarding credential REQUIRE failed"
let key_reject = "AdaBasic rewarding key REQUIRE failed"
let withdrawals_reject = "AdaBasic rewarding withdrawals REQUIRE failed"

type supply = {
  mutable next : int;
  mutable locations : (string * Cabol_common.Ast.loc) list;
}

let fresh supply label span =
  let name = Printf.sprintf "adabasic_rewarding_%s_%d" label supply.next in
  supply.next <- supply.next + 1;
  supply.locations <- (name, Runtime.backend_loc span) :: supply.locations;
  name

let sp_of (span : Syntax.span) = Runtime.builder_span span

let v sp name = Builder.var sp name
let i sp n = Builder.int sp n

let lambda parameter body =
  C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar parameter; body ])

let fix body = C.TApp (C.TValue (C.VBuiltin "fix"), [ body ])

(* ------------------------------------------------------------------ *)
(* CPS shape helpers (the shared-decoder shapes, as in the sibling      *)
(* residual routes; lane 48r2 S4 makes them total: every projection is  *)
(* null-proven and every unwrap kind-tested, so a malformed list ends   *)
(* in the error term instead of a fault)                                *)

(* Data constructor discriminator (ChooseData, branch order constr, map,
   list, integer, bytes): true only for the wanted kind. *)
let when_data_kind supply span ~label ~cell ~want ~reject body =
  let sp = sp_of span in
  let kind_k = fresh supply (label ^ "_kind_k") span in
  let kind_ok = fresh supply (label ^ "_kind_ok") span in
  let branch i = Builder.bool sp (i = want) in
  Builder.letcont sp kind_k [ kind_ok ]
    (Builder.if_ sp (v sp kind_ok) body (Builder.error sp reject))
    (Builder.prim sp C.PChooseData
       [ v sp cell; branch 0; branch 1; branch 2; branch 3; branch 4; branch 5 ]
       kind_k)

let when_not_null supply span ~label ~xs ~reject body =
  let sp = sp_of span in
  let null_k = fresh supply (label ^ "_null_k") span in
  let is_null = fresh supply (label ^ "_is_null") span in
  Builder.letcont sp null_k [ is_null ]
    (Builder.if_ sp (v sp is_null) (Builder.error sp reject) body)
    (Builder.prim sp C.PNullList [ v sp xs ] null_k)

(* List projection: exactly [index] tails then a head, binding [field_var].
   A shorter list errors (fail closed, error term). *)
let list_field supply span ~label ~from_var ~index ~field_var body =
  let sp = sp_of span in
  let reject = label ^ " is malformed" in
  let rec tails remaining current =
    if remaining = 0 then
      when_not_null supply span ~label ~xs:current ~reject
        (let head_k = fresh supply (label ^ "_head_k") span in
         Builder.letcont sp head_k [ field_var ] body
           (Builder.prim sp C.PHeadList [ v sp current ] head_k))
    else
      when_not_null supply span ~label ~xs:current ~reject
        (let tail_k = fresh supply (label ^ "_tail_k") span in
         let tail = fresh supply (label ^ "_tail") span in
         Builder.letcont sp tail_k [ tail ] (tails (remaining - 1) tail)
           (Builder.prim sp C.PTailList [ v sp current ] tail_k))
  in
  tails index from_var

(* Exact-arity list shape: [expected] elements then nil; a longer list is a
   shape mismatch and errors (fail closed). *)
let exact_list supply span ~label ~from_var ~expected body =
  let sp = sp_of span in
  let reject = label ^ " is malformed" in
  let rec tails index current =
    if index = expected then
      let null_k = fresh supply (label ^ "_shape_null_k") span in
      let is_null = fresh supply (label ^ "_shape_is_null") span in
      Builder.letcont sp null_k [ is_null ]
        (Builder.if_ sp (v sp is_null) body
           (Builder.error sp (label ^ " has the wrong field count")))
        (Builder.prim sp C.PNullList [ v sp current ] null_k)
    else
      when_not_null supply span ~label ~xs:current ~reject
        (let tail_k = fresh supply (label ^ "_shape_tail_k") span in
         let tail = fresh supply (label ^ "_shape_tail") span in
         Builder.letcont sp tail_k [ tail ] (tails (index + 1) tail)
           (Builder.prim sp C.PTailList [ v sp current ] tail_k))
  in
  tails 0 from_var

(* Constr decode: kind-test, unwrap, check the tag, deliver the field list.
   A non-constructor or wrong tag errors [reject_message] (fail closed). *)
let constr_tagged supply span ~label ~from_data ~tag ~reject_message
    ~fields_var body =
  let sp = sp_of span in
  let pair_k = fresh supply (label ^ "_pair_k") span in
  let pair = fresh supply (label ^ "_pair") span in
  let tag_k = fresh supply (label ^ "_tag_k") span in
  let tag_var = fresh supply (label ^ "_tag") span in
  let tag_ok_k = fresh supply (label ^ "_tag_ok_k") span in
  let tag_ok = fresh supply (label ^ "_tag_ok") span in
  let fields_k = fresh supply (label ^ "_fields_k") span in
  when_data_kind supply span ~label ~cell:from_data ~want:0
    ~reject:reject_message
    (Builder.letcont sp pair_k [ pair ]
       (Builder.letcont sp tag_k [ tag_var ]
          (Builder.letcont sp tag_ok_k [ tag_ok ]
             (Builder.if_ sp (v sp tag_ok)
                (Builder.letcont sp fields_k [ fields_var ] body
                   (Builder.prim sp C.PSndPair [ v sp pair ] fields_k))
                (Builder.error sp reject_message))
             (Builder.prim sp C.PEq [ v sp tag_var; i sp tag ] tag_ok_k))
          (Builder.prim sp C.PFstPair [ v sp pair ] tag_k))
       (Builder.prim sp C.PUnConstrData [ v sp from_data ] pair_k))

(* ScriptContext → TxInfo data and ScriptInfo. ScriptContext = Constr 0
   [TxInfo; Redeemer; ScriptInfo]. Also delivers the raw redeemer data (the
   rewarding payload position). *)
let decode_script_context supply span ~context_var ~txinfo_var ~redeemer_var
    ~script_info_var body =
  let sp = sp_of span in
  let sc_pair_k = fresh supply "context_pair_k" span in
  let sc_pair = fresh supply "context_pair" span in
  let sc_tag_k = fresh supply "context_tag_k" span in
  let sc_tag = fresh supply "context_tag" span in
  let sc_equal_k = fresh supply "context_tag_equal_k" span in
  let sc_equal = fresh supply "context_tag_equal" span in
  let sc_fields_k = fresh supply "context_fields_k" span in
  let sc_fields = fresh supply "context_fields" span in
  Builder.letcont sp sc_pair_k [ sc_pair ]
    (Builder.letcont sp sc_tag_k [ sc_tag ]
       (Builder.letcont sp sc_equal_k [ sc_equal ]
          (Builder.if_ sp (v sp sc_equal)
             (Builder.letcont sp sc_fields_k [ sc_fields ]
                (exact_list supply span ~label:"ScriptContext"
                   ~from_var:sc_fields
                   ~expected:(Layout.ScriptContext.script_info_idx + 1)
                   (list_field supply span ~label:"txinfo" ~from_var:sc_fields
                      ~index:Layout.ScriptContext.txinfo_idx
                      ~field_var:txinfo_var
                      (list_field supply span ~label:"redeemer"
                         ~from_var:sc_fields
                         ~index:Layout.ScriptContext.redeemer_idx
                         ~field_var:redeemer_var
                         (list_field supply span ~label:"script-info"
                            ~from_var:sc_fields
                            ~index:Layout.ScriptContext.script_info_idx
                            ~field_var:script_info_var body))))
                (Builder.prim sp C.PSndPair [ v sp sc_pair ] sc_fields_k))
             (Builder.error sp "ScriptContext constructor tag mismatch"))
          (Builder.prim sp C.PEq
             [ v sp sc_tag; i sp Layout.ScriptContext.constr_tag ]
             sc_equal_k))
       (Builder.prim sp C.PFstPair [ v sp sc_pair ] sc_tag_k))
    (Builder.prim sp C.PUnConstrData [ v sp context_var ] sc_pair_k)

(* TxInfo → its field list, checking the Conway constructor tag. *)
(* Lane 48r3 B2: the TxInfo envelope is tag 0 with exactly 16 Conway
   fields (the readers' business stays the fields themselves). *)
let decode_txinfo supply span ~txinfo_var ~txinfo_fields_var body =
  constr_tagged supply span ~label:"TxInfo" ~from_data:txinfo_var
    ~tag:Layout.TxInfo.constr_tag
    ~reject_message:"TxInfo constructor tag mismatch"
    ~fields_var:txinfo_fields_var
    (exact_list supply span ~label:"TxInfo" ~from_var:txinfo_fields_var
       ~expected:(Layout.TxInfo.treasury_donation + 1) body)

(* Lane 99 item 2 (ruling 18 opt-out): the ledger-context projections.
   Raw unwraps and field walks with no tag or arity checks — a
   malformed envelope faults a builtin instead of ending in an error
   term, exactly like the core boolean projection
   ([Basic_core_residual.decode_signatories_projected]) and the general
   route's unchecked projection. Separate [projected_] binders, in walk
   order, so the default path stays byte-identical; the payload,
   credential and leg checks below stay as they are (their classes stay
   on under [--unchecked=ledger-context]). *)
let decode_script_context_projected supply span ~context_var ~txinfo_var
    ~redeemer_var ~script_info_var body =
  let sp = sp_of span in
  let pair_k = fresh supply "projected_context_pair_k" span in
  let pair = fresh supply "projected_context_pair" span in
  let fields_k = fresh supply "projected_context_fields_k" span in
  let fields = fresh supply "projected_context_fields" span in
  let tx_k = fresh supply "projected_txinfo_k" span in
  let tail1_k = fresh supply "projected_tail1_k" span in
  let tail1 = fresh supply "projected_tail1" span in
  let redeemer_k = fresh supply "projected_redeemer_k" span in
  let tail2_k = fresh supply "projected_tail2_k" span in
  let tail2 = fresh supply "projected_tail2" span in
  let script_info_k = fresh supply "projected_script_info_k" span in
  Builder.letcont sp pair_k [ pair ]
    (Builder.letcont sp fields_k [ fields ]
       (Builder.letcont sp tx_k [ txinfo_var ]
          (Builder.letcont sp tail1_k [ tail1 ]
             (Builder.letcont sp redeemer_k [ redeemer_var ]
                (Builder.letcont sp tail2_k [ tail2 ]
                   (Builder.letcont sp script_info_k [ script_info_var ]
                      body
                      (Builder.prim sp C.PHeadList [ v sp tail2 ]
                         script_info_k))
                   (Builder.prim sp C.PTailList [ v sp tail1 ] tail2_k))
             (Builder.prim sp C.PHeadList [ v sp tail1 ] redeemer_k))
          (Builder.prim sp C.PTailList [ v sp fields ] tail1_k))
       (Builder.prim sp C.PHeadList [ v sp fields ] tx_k))
    (Builder.prim sp C.PSndPair [ v sp pair ] fields_k))
    (Builder.prim sp C.PUnConstrData [ v sp context_var ] pair_k)

let decode_txinfo_projected supply span ~txinfo_var ~txinfo_fields_var
    body =
  let sp = sp_of span in
  let pair_k = fresh supply "projected_txinfo_pair_k" span in
  let pair = fresh supply "projected_txinfo_pair" span in
  let fields_k = fresh supply "projected_txinfo_fields_k" span in
  Builder.letcont sp pair_k [ pair ]
    (Builder.letcont sp fields_k [ txinfo_fields_var ] body
       (Builder.prim sp C.PSndPair [ v sp pair ] fields_k))
    (Builder.prim sp C.PUnConstrData [ v sp txinfo_var ] pair_k)

(* [lhs_term <= rhs_var] succeeds, else error [reject]. *)
let threshold supply span ~lhs_term ~rhs_var ~reject ~success =
  let sp = sp_of span in
  let ok_k = fresh supply "threshold_ok_k" span in
  let ok = fresh supply "threshold_ok" span in
  Builder.letcont sp ok_k [ ok ]
    (Builder.if_ sp (v sp ok) success (Builder.error sp reject))
    (Builder.prim sp C.PLte [ lhs_term; v sp rhs_var ] ok_k)

(* Runtime non-negative guard for a bound read from a payload field: a
   negative bound makes [>=] trivially true, so it rejects. *)
let nonnegative_guard supply span ~var ~reject body =
  let sp = sp_of span in
  let ok_k = fresh supply "bound_nonnegative_k" span in
  let ok = fresh supply "bound_nonnegative" span in
  Builder.letcont sp ok_k [ ok ]
    (Builder.if_ sp (v sp ok) body (Builder.error sp reject))
    (Builder.prim sp C.PLte [ i sp 0; v sp var ] ok_k)

(* ------------------------------------------------------------------ *)
(* Credential equality — the shared payload-compare chain               *)

(* Decode a Credential Data (Constr 0 [PubKey hash] or Constr 1 [Script
   hash]) and compare its payload bytes against [expected_term]: equal →
   [success]; different → error [reject]; a wrong tag or a non-bytestring
   payload fails closed (a kind test errors — lane 48r2 S4). *)
let credential_payload_eq supply span ~label ~cred_data ~expected_term
    ~reject ~success =
  let sp = sp_of span in
  let pair_k = fresh supply (label ^ "_pair_k") span in
  let pair = fresh supply (label ^ "_pair") span in
  let tag_k = fresh supply (label ^ "_tag_k") span in
  let tag = fresh supply (label ^ "_tag") span in
  let is_pub_k = fresh supply (label ^ "_is_pub_k") span in
  let is_pub = fresh supply (label ^ "_is_pub") span in
  let is_script_k = fresh supply (label ^ "_is_script_k") span in
  let is_script = fresh supply (label ^ "_is_script") span in
  let payload_path () =
    let fields_k = fresh supply (label ^ "_fields_k") span in
    let fields = fresh supply (label ^ "_fields") span in
    let payload_data_k = fresh supply (label ^ "_payload_data_k") span in
    let payload_data = fresh supply (label ^ "_payload_data") span in
    let payload_k = fresh supply (label ^ "_payload_k") span in
    let payload = fresh supply (label ^ "_payload") span in
    let eq_k = fresh supply (label ^ "_eq_k") span in
    let eq = fresh supply (label ^ "_eq") span in
    Builder.letcont sp fields_k [ fields ]
      (Builder.letcont sp payload_data_k [ payload_data ]
         (when_data_kind supply span ~label ~cell:payload_data ~want:4
            ~reject
            (Builder.letcont sp payload_k [ payload ]
               (Builder.letcont sp eq_k [ eq ]
                  (Builder.if_ sp (v sp eq) success (Builder.error sp reject))
                  (Builder.prim sp C.PEqualsByteString
                     [ v sp payload; expected_term ] eq_k))
               (Builder.prim sp C.PUnBData [ v sp payload_data ] payload_k)))
         (Builder.prim sp C.PHeadList [ v sp fields ] payload_data_k))
      (Builder.prim sp C.PSndPair [ v sp pair ] fields_k)
  in
  Builder.letcont sp pair_k [ pair ]
    (Builder.letcont sp tag_k [ tag ]
       (Builder.letcont sp is_pub_k [ is_pub ]
          (Builder.if_ sp (v sp is_pub)
             (payload_path ())
             (Builder.letcont sp is_script_k [ is_script ]
                (Builder.if_ sp (v sp is_script)
                   (payload_path ())
                   (Builder.error sp reject))
                (Builder.prim sp C.PEq [ v sp tag; i sp 1 ] is_script_k)))
          (Builder.prim sp C.PEq [ v sp tag; i sp 0 ] is_pub_k))
       (Builder.prim sp C.PFstPair [ v sp pair ] tag_k))
    (Builder.prim sp C.PUnConstrData [ v sp cred_data ] pair_k)

(* Decode the reward credential once, right after the ScriptInfo unwrap:
   Credential = Constr 0 [PubKey hash] or Constr 1 [Script hash] — both
   shapes carry the hash payload at field 0, so one decode path serves both
   after the tag is validated ∈ {0, 1} — an exact membership test: a
   negative tag errors here (review F4: a bare <= 1 bound admits malformed
   negative tags; ledger-produced ScriptInfo tags are non-negative, and the
   route no longer relies on that assumption). Binds the tag and the payload
   bytes for the legs; a wrong tag errors here, a non-constr credential or
   non-bytestring payload errors (fail closed, error term — lane 48r2 S4) —
   both before any policy leg runs. *)
let decode_reward_credential supply span ~reward_cred_var ~tag_var
    ~payload_var body =
  let sp = sp_of span in
  let reject = "AdaBasic rewarding ScriptInfo credential is malformed" in
  let pair_k = fresh supply "rew-cred_pair_k" span in
  let pair = fresh supply "rew-cred_pair" span in
  let raw_tag_k = fresh supply "rew-cred_raw_tag_k" span in
  let raw_tag = fresh supply "rew-cred_raw_tag" span in
  let tag_ok_k = fresh supply "rew-cred_tag_ok_k" span in
  let tag_ok = fresh supply "rew-cred_tag_ok" span in
  let negative_k = fresh supply "rew-cred_negative_k" span in
  let negative = fresh supply "rew-cred_negative" span in
  let fields_k = fresh supply "rew-cred_fields_k" span in
  let fields = fresh supply "rew-cred_fields" span in
  let payload_data_k = fresh supply "rew-cred_payload_data_k" span in
  let payload_data = fresh supply "rew-cred_payload_data" span in
  let payload_k = fresh supply "rew-cred_payload_k" span in
  let tag_k = fresh supply "rew-cred_tag_k" span in
  when_data_kind supply span ~label:"rew-cred" ~cell:reward_cred_var ~want:0
    ~reject
    (Builder.letcont sp pair_k [ pair ]
       (Builder.letcont sp raw_tag_k [ raw_tag ]
          (Builder.letcont sp tag_ok_k [ tag_ok ]
          (Builder.if_ sp (v sp tag_ok)
             (Builder.letcont sp fields_k [ fields ]
                (Builder.letcont sp payload_data_k [ payload_data ]
                   (Builder.letcont sp payload_k [ payload_var ]
                      (Builder.letcont sp tag_k [ tag_var ] body
                         (Builder.cont_app sp tag_k [ v sp raw_tag ]))
                      (when_data_kind supply span ~label:"rew-cred"
                         ~cell:payload_data ~want:4 ~reject
                         (Builder.prim sp C.PUnBData
                            [ v sp payload_data ] payload_k)))
                   (Builder.prim sp C.PHeadList
                      [ v sp fields ] payload_data_k))
                (Builder.prim sp C.PSndPair [ v sp pair ] fields_k))
             (Builder.error sp reject))
          (Builder.letcont sp negative_k [ negative ]
             (Builder.if_ sp (v sp negative)
                (Builder.error sp reject)
                (Builder.prim sp C.PLte [ v sp raw_tag; i sp 1 ] tag_ok_k))
             (Builder.prim sp C.PLt [ v sp raw_tag; i sp 0 ] negative_k)))
       (Builder.prim sp C.PFstPair [ v sp pair ] raw_tag_k))
    (Builder.prim sp C.PUnConstrData [ v sp reward_cred_var ] pair_k))

(* ------------------------------------------------------------------ *)
(* The rewarding legs                                                   *)

(* REWARD_CREDENTIAL_EQ: the reward credential equals the Credential-typed
   payload field — the same payload-compare law as the lane I-A equality
   leg, applied to ScriptInfo's Rewarding credential. The reward payload is
   already decoded (byte form); the operand decodes tag-sensitively here. *)
let reward_credential_eq_leg supply span ~reward_payload_var ~cred_data
    ~reject ~success =
  credential_payload_eq supply span ~label:"rew-credeq" ~cred_data
    ~expected_term:(v (sp_of span) reward_payload_var) ~reject ~success

(* REWARD_PAYS_TO_KEY: the reward credential must BE a PubKey credential
   (tag 0) whose payload equals the key operand. A Script credential
   (tag 1) is a well-formed "no" — the predicate is false and the policy
   rejects. The reward credential's tag and payload are already decoded. *)
let reward_pays_to_key_leg supply span ~reward_tag_var ~reward_payload_var
    ~key_term ~reject ~success =
  let sp = sp_of span in
  let is_pub_k = fresh supply "rew-key_is_pub_k" span in
  let is_pub = fresh supply "rew-key_is_pub" span in
  let eq_k = fresh supply "rew-key_eq_k" span in
  let eq = fresh supply "rew-key_eq" span in
  Builder.letcont sp is_pub_k [ is_pub ]
    (Builder.if_ sp (v sp is_pub)
       (Builder.letcont sp eq_k [ eq ]
          (Builder.if_ sp (v sp eq) success (Builder.error sp reject))
          (Builder.prim sp C.PEqualsByteString
             [ v sp reward_payload_var; key_term ] eq_k))
       (Builder.error sp reject))
    (Builder.prim sp C.PEq [ v sp reward_tag_var; i sp 0 ] is_pub_k)

(* The withdrawals walk reads the whole wdrl map with map-lookup semantics
   (user decision 2026-11-04 "Skip foreign entries"). There is no compiler
   cap.
   loop(self, entries, acc):
     nil → on_nil acc
     head pair → V3 Credential (fst) decode, compared as a whole
       (tag and payload bytes) with the reward credential:
       Constr 0/1 [bytes] matching tag and bytes → qty = UnIData (snd) →
         on_match qty acc advance
       well-formed Credential, different tag or bytes →
         skip: advance with acc unchanged (the amount is never decoded)
       other key tag, non-bytes payload, or wrong arity →
         error withdrawals_reject (fail closed)
   The matched entry's lovelace must decode as an integer or the shape
   fails closed. *)
let withdrawals_walk supply span ~txinfo_fields_var ~reward_tag_var
    ~reward_payload_var ~on_nil ~on_match =
  let sp = sp_of span in
  let wdrl_data = fresh supply "rew-wdrl_data" span in
  let list_k = fresh supply "rew-wdrl_list_k" span in
  let entries = fresh supply "rew-wdrl_entries" span in
  let loop = fresh supply "rew-wdrl_loop" span in
  let self = fresh supply "rew-wdrl_self" span in
  let xs = fresh supply "rew-wdrl_xs" span in
  let acc = fresh supply "rew-wdrl_acc" span in
  let null_k = fresh supply "rew-wdrl_null_k" span in
  let is_nil = fresh supply "rew-wdrl_is_null" span in
  let head_k = fresh supply "rew-wdrl_head_k" span in
  let head = fresh supply "rew-wdrl_head" span in
  let tail_k = fresh supply "rew-wdrl_tail_k" span in
  let tail = fresh supply "rew-wdrl_tail" span in
  let key_data_k = fresh supply "rew-wdrl_key_data_k" span in
  let key_data = fresh supply "rew-wdrl_key_data" span in
  let value_data_k = fresh supply "rew-wdrl_value_data_k" span in
  let value_data = fresh supply "rew-wdrl_value_data" span in
  let advance acc_next =
    Builder.app sp (C.TVar self) [ v sp tail; v sp acc_next ]
  in
  (* The V3 Credential key of this entry: Constr 0 [key-hash bytes] or
     Constr 1 [script-hash bytes] with exactly one field, compared as a
     whole — tag and payload bytes — with the reward credential. A full
     match runs the amount path; a well-formed Credential that differs is
     skipped (the walk advances with the accumulator unchanged); any other
     key tag, a non-bytes payload, or the wrong arity fails closed. *)
  let credential_key_body () =
    let key_pair_k = fresh supply "rew-wdrl_key_pair_k" span in
    let key_pair = fresh supply "rew-wdrl_key_pair" span in
    let key_tag_k = fresh supply "rew-wdrl_key_tag_k" span in
    let key_tag = fresh supply "rew-wdrl_key_tag" span in
    let is_zero_k = fresh supply "rew-wdrl_key_is_zero_k" span in
    let is_zero = fresh supply "rew-wdrl_key_is_zero" span in
    let is_one_k = fresh supply "rew-wdrl_key_is_one_k" span in
    let is_one = fresh supply "rew-wdrl_key_is_one" span in
    let key_fields_k = fresh supply "rew-wdrl_key_fields_k" span in
    let key_fields = fresh supply "rew-wdrl_key_fields" span in
    let key_bytes_data_k = fresh supply "rew-wdrl_key_bytes_data_k" span in
    let key_bytes_data = fresh supply "rew-wdrl_key_bytes_data" span in
    let key_bytes_k = fresh supply "rew-wdrl_key_bytes_k" span in
    let key_bytes = fresh supply "rew-wdrl_key_bytes" span in
    let tag_eq_k = fresh supply "rew-wdrl_tag_eq_k" span in
    let tag_eq = fresh supply "rew-wdrl_tag_eq" span in
    let bytes_eq_k = fresh supply "rew-wdrl_bytes_eq_k" span in
    let bytes_eq = fresh supply "rew-wdrl_bytes_eq" span in
    let qty_k = fresh supply "rew-wdrl_qty_k" span in
    let qty = fresh supply "rew-wdrl_qty" span in
    (* Matched: the entry's lovelace must decode as an integer (fail
       closed, lane 48 kind guard want:3) before the match counts. The
       V3 key compare stays whole-credential (tag + bytes); lane 48's
       credential_payload_eq V2-key path is superseded here. *)
    let amount_body =
      Builder.letcont sp value_data_k [ value_data ]
        (Builder.letcont sp qty_k [ qty ]
           (on_match ~qty ~acc ~advance)
           (when_data_kind supply span ~label:"rew-wdrl"
              ~cell:value_data ~want:3 ~reject:withdrawals_reject
              (Builder.prim sp C.PUnIData [ v sp value_data ] qty_k)))
        (Builder.prim sp C.PSndPair [ v sp head ] value_data_k)
    in
    (* Skip: a well-formed foreign Credential advances past the entry with
       the accumulator unchanged; its amount is never decoded. *)
    let skip = Builder.app sp (C.TVar self) [ v sp tail; v sp acc ] in
    let bytes_body =
      Builder.letcont sp bytes_eq_k [ bytes_eq ]
        (Builder.if_ sp (v sp bytes_eq) amount_body skip)
        (Builder.prim sp C.PEqualsByteString
           [ v sp key_bytes; v sp reward_payload_var ] bytes_eq_k)
    in
    let tag_body =
      Builder.letcont sp tag_eq_k [ tag_eq ]
        (Builder.if_ sp (v sp tag_eq) bytes_body skip)
        (Builder.prim sp C.PEq [ v sp key_tag; v sp reward_tag_var ] tag_eq_k)
    in
    let payload_body =
      Builder.letcont sp key_bytes_data_k [ key_bytes_data ]
        (Builder.letcont sp key_bytes_k [ key_bytes ] tag_body
           (when_data_kind supply span ~label:"rew-wdrl-key"
              ~cell:key_bytes_data ~want:4 ~reject:withdrawals_reject
              (Builder.prim sp C.PUnBData
                 [ v sp key_bytes_data ] key_bytes_k)))
        (Builder.prim sp C.PHeadList [ v sp key_fields ] key_bytes_data_k)
    in
    (* A V3 Credential key carries exactly one field: a longer field list
       is the wrong arity and fails closed (fail closed, like every other
       malformed key shape wherever it appears). *)
    let arity_body =
      let arity_tail_k = fresh supply "rew-wdrl_key_arity_tail_k" span in
      let arity_tail = fresh supply "rew-wdrl_key_arity_tail" span in
      let arity_null_k = fresh supply "rew-wdrl_key_arity_null_k" span in
      let arity_null = fresh supply "rew-wdrl_key_arity_null" span in
      Builder.letcont sp arity_tail_k [ arity_tail ]
        (Builder.letcont sp arity_null_k [ arity_null ]
           (Builder.if_ sp (v sp arity_null) payload_body
              (Builder.error sp withdrawals_reject))
           (Builder.prim sp C.PNullList [ v sp arity_tail ] arity_null_k))
        (Builder.prim sp C.PTailList [ v sp key_fields ] arity_tail_k)
    in
    let fields_body =
      Builder.letcont sp key_fields_k [ key_fields ] arity_body
        (Builder.prim sp C.PSndPair [ v sp key_pair ] key_fields_k)
    in
    (* Exact {0, 1} tag membership: a negative or out-of-range key tag
       fails both equality tests and rejects (fail closed). *)
    let one_body =
      Builder.letcont sp is_one_k [ is_one ]
        (Builder.if_ sp (v sp is_one) fields_body
           (Builder.error sp withdrawals_reject))
        (Builder.prim sp C.PEq [ v sp key_tag; i sp 1 ] is_one_k)
    in
    let tag_dispatch =
      Builder.letcont sp is_zero_k [ is_zero ]
        (Builder.if_ sp (v sp is_zero) fields_body one_body)
        (Builder.prim sp C.PEq [ v sp key_tag; i sp 0 ] is_zero_k)
    in
    let unpair_body =
      Builder.letcont sp key_tag_k [ key_tag ] tag_dispatch
        (Builder.prim sp C.PFstPair [ v sp key_pair ] key_tag_k)
    in
    Builder.letcont sp key_pair_k [ key_pair ] unpair_body
      (when_data_kind supply span ~label:"rew-wdrl-key"
         ~cell:key_data ~want:0 ~reject:withdrawals_reject
         (Builder.prim sp C.PUnConstrData [ v sp key_data ] key_pair_k))
  in
  let walk_body =
    Builder.letcont sp null_k [ is_nil ]
      (Builder.if_ sp (v sp is_nil)
         (on_nil acc)
         (Builder.letcont sp head_k [ head ]
            (Builder.letcont sp tail_k [ tail ]
               (Builder.letcont sp key_data_k [ key_data ]
                  (Builder.letcont sp value_data_k [ value_data ]
                     (credential_key_body ())
                     (Builder.prim sp C.PSndPair
                        [ v sp head ] value_data_k))
                  (Builder.prim sp C.PFstPair
                     [ v sp head ] key_data_k))
               (Builder.prim sp C.PTailList [ v sp xs ] tail_k))
            (Builder.prim sp C.PHeadList [ v sp xs ] head_k)))
      (Builder.prim sp C.PNullList [ v sp xs ] null_k)
  in
  let unmap_walk =
    Builder.letcont sp list_k [ entries ]
      (Builder.let_ sp loop
         (fix
            (lambda self
               (lambda xs (lambda acc walk_body))))
         (Builder.app sp (C.TVar loop) [ v sp entries; i sp 0 ]))
      (Builder.prim sp C.PUnMapData [ v sp wdrl_data ] list_k)
  in
  (* Wiring: the withdrawals view is TxInfo field 6, a Map. *)
  list_field supply span ~label:"rew-wdrl" ~from_var:txinfo_fields_var
    ~index:Layout.TxInfo.wdrl ~field_var:wdrl_data unmap_walk

(* REWARD_WITHDRAWN_PRESENT: the walk counts the entries keyed by the
   reward credential (each matched entry's lovelace must still decode —
   the shape is validated, fail closed) and accepts when the count reaches
   1. The walk visits the whole map, so a malformed entry anywhere fails
   closed even after the match (the whole map must be well-formed); an
   exhausted map with no match rejects. *)
let reward_withdrawn_present_leg supply span ~txinfo_fields_var
    ~reward_tag_var ~reward_payload_var ~reject ~success =
  let sp = sp_of span in
  withdrawals_walk supply span ~txinfo_fields_var ~reward_tag_var
    ~reward_payload_var
    ~on_nil:(fun acc ->
       threshold supply span ~lhs_term:(i sp 1) ~rhs_var:acc ~reject
         ~success)
    ~on_match:(fun ~qty ~acc ~advance ->
       ignore qty;
       let acc2 = fresh supply "rew-wdrl_present_acc2" span in
       let add_k = fresh supply "rew-wdrl_present_add_k" span in
       Builder.letcont sp add_k [ acc2 ]
         (advance acc2)
         (Builder.prim sp C.PAdd [ v sp acc; i sp 1 ] add_k))

(* REWARD_WITHDRAWN_AT_LEAST: the matched entries' lovelace summed over
   the whole map (absent counts as 0; foreign entries are skipped and never
   count) must reach [bound_term]. *)
let reward_withdrawn_at_least_leg supply span ~txinfo_fields_var
    ~reward_tag_var ~reward_payload_var ~bound_term ~reject ~success =
  let sp = sp_of span in
  withdrawals_walk supply span ~txinfo_fields_var ~reward_tag_var
    ~reward_payload_var
    ~on_nil:(fun acc ->
       threshold supply span ~lhs_term:bound_term ~rhs_var:acc ~reject
         ~success)
    ~on_match:(fun ~qty ~acc ~advance ->
       let acc2 = fresh supply "rew-wdrl_acc2" span in
       let add_k = fresh supply "rew-wdrl_add_k" span in
       Builder.letcont sp add_k [ acc2 ]
         (advance acc2)
         (Builder.prim sp C.PAdd [ v sp acc; v sp qty ] add_k))

(* ------------------------------------------------------------------ *)
(* Payload decode and leg chaining                                      *)

type payload_element = Elem_bytes | Elem_int | Elem_data

let payload_element (typ : Core.typ) =
  match typ with
  | Core.PaymentKeyHash | Core.TxId | Core.ByteString -> Some Elem_bytes
  | Core.PosixTime | Core.Lovelace | Core.Integer -> Some Elem_int
  (* A Credential payload field is bound as raw Data; its Constr tag and
     payload are decoded by the equality leg itself. *)
  | Core.Credential -> Some Elem_data
  | _ -> None

(* Plan the payload bindings up front: every declared field gets its CPS
   variable name before any term is built; an unsupported field type is a
   located refusal here — no partly planned body can exist. *)
let plan_payload_binders supply (fields : Core.record_field list) =
  List.fold_left
    (fun acc (field : Core.record_field) ->
      let* binders = acc in
      match payload_element field.Core.typ with
      | None ->
          error_at field.Core.span malformed_core
            (Printf.sprintf
               "unsupported payload field type for %S under the rewarding \
                boundary (expected byte-typed, integer-typed, or \
                Credential-typed fields)"
               field.Core.field_name)
      | Some _ ->
          let binding =
            { Core.declared_name = field.Core.field_name;
              typ = field.Core.typ;
              kind = Core.Parameter;
              span = field.Core.span }
          in
          let var =
            fresh supply ("payload_" ^ field.Core.field_name) field.Core.span
          in
          Ok (binders @ [ (binding, var) ]))
    (Ok []) fields

(* Decode every declared payload field once, in declaration order, binding
   each to its planned variable (no partly decoded payload reaches the
   legs). The payload record's constructor is pinned tag 0 with exactly the
   declared field count — the same law as the datum decode. *)
let rec bind_payload_fields supply ~payload_fields_var ~index ~binders fields
    (body : C.term) =
  match fields with
  | [] -> body
  | (field : Core.record_field) :: rest -> (
      let sp = sp_of field.Core.span in
      let fdata =
        fresh supply ("payload_" ^ field.Core.field_name ^ "_data")
          field.Core.span
      in
      let decode_k =
        fresh supply ("payload_" ^ field.Core.field_name ^ "_decode_k")
          field.Core.span
      in
      let data_label = "payload-" ^ field.Core.field_name in
      let data_reject = data_label ^ " is malformed" in
      let producer =
        match payload_element field.Core.typ with
        | Some Elem_bytes ->
            when_data_kind supply field.Core.span ~label:data_label
              ~cell:fdata ~want:4 ~reject:data_reject
              (Builder.prim sp C.PUnBData [ v sp fdata ] decode_k)
        | Some Elem_int | None ->
            when_data_kind supply field.Core.span ~label:data_label
              ~cell:fdata ~want:3 ~reject:data_reject
              (Builder.prim sp C.PUnIData [ v sp fdata ] decode_k)
        (* A Credential field (Elem_data) is delivered raw — no primitive
           unwrap; its Constr shape is decoded by the equality leg — but the
           decode continuation must still be JUMPED, or everything after the
           field is dead code. *)
        | Some Elem_data -> Builder.cont_app sp decode_k [ v sp fdata ]
      in
      match List.nth_opt binders index with
      | None -> invalid_arg "lane X-R payload binder plan lost a field"
      | Some (_binding, var) ->
          let inner =
            bind_payload_fields supply ~payload_fields_var ~index:(index + 1)
              ~binders rest body
          in
          list_field supply field.Core.span
            ~label:("payload-" ^ field.Core.field_name)
            ~from_var:payload_fields_var ~index ~field_var:fdata
            (Builder.letcont sp decode_k [ var ] inner producer))

(* ------------------------------------------------------------------ *)
(* Operand resolution against the live payload field bindings           *)

let rec strip (expression : Core.expr) =
  match expression.Core.node with
  | Core.Parenthesized inner -> strip inner
  | _ -> expression

let same_binding left right =
  left.Core.kind = right.Core.kind && left.Core.typ = right.Core.typ
  && String.equal left.Core.declared_name right.Core.declared_name
  && left.Core.span = right.Core.span

let find_binder binders binding =
  List.find_map
    (fun (candidate, var) ->
      if same_binding candidate binding then Some var else None)
    binders

type byte_operand = Bytes_const of bytes | Bytes_var of string
type int_operand = Int_const of int | Int_var of string
(* A Credential operand resolves to the raw-Data variable of a live payload
   field binding; its Constr shape is decoded by the equality leg. *)
type cred_operand = Cred_var of string

(* A leg whose operands are resolved to terms/var names. *)
type resolved_leg =
  | RCredential_eq of cred_operand
  | RPays_to_key of byte_operand
  | RWithdrawn_present
  | RWithdrawn_at_least of int_operand

let resolve_credential ~what ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Name binding -> (
      match find_binder binders binding with
      | Some var when binding.Core.typ = Core.Credential ->
          Ok (Cred_var var)
      | Some _ ->
          error_at source.Core.span malformed_core
            (Printf.sprintf "%s operand must name a Credential payload field"
               what)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s operand does not name an exact live payload field binding"
               what))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s operand must be a Credential payload field read (credentials \
            carry no literal spelling on this surface; identity comes from \
            the transaction context only)"
           what)

let resolve_key ~what ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Keyhash bytes -> Ok (Bytes_const (Bytes.copy bytes))
  | Core.Name binding -> (
      match find_binder binders binding with
      | Some var when binding.Core.typ = Core.PaymentKeyHash ->
          Ok (Bytes_var var)
      | Some _ ->
          error_at source.Core.span malformed_core
            (Printf.sprintf "%s key must name a PaymentKeyHash payload field"
               what)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s key does not name an exact live payload field binding"
               what))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s key must be a payload field read or a 56-hex keyhash literal"
           what)

let resolve_bound ~what ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Int value when Z.fits_int value && Z.sign value >= 0 ->
      Ok (Int_const (Z.to_int value))
  | Core.Int value when Z.sign value >= 0 ->
      (* Review F5: a non-negative literal beyond the host-int range IS a
         bound literal — the check side accepts it (check_integer_bound_operand
         has no fits_int gate), so name the actual condition instead of
         mislabeling it as not-a-literal. *)
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s bound literal %s is beyond the host integer range; use an \
            Integer payload field read as the bound" what
           (Z.to_string value))
  | Core.Name binding -> (
      match find_binder binders binding with
      | Some var when binding.Core.typ = Core.Integer -> Ok (Int_var var)
      | Some _ ->
          error_at source.Core.span malformed_core
            (Printf.sprintf "%s bound must name an Integer payload field" what)
      | None ->
          error_at source.Core.span malformed_core
            (Printf.sprintf
               "%s bound does not name an exact live payload field binding"
               what))
  | _ ->
      error_at source.Core.span malformed_core
        (Printf.sprintf
           "%s bound must be a non-negative integer literal or an Integer \
            payload field read" what)

let resolve_leg _supply _span ~binders (expression : Core.expr) =
  let what =
    match (strip expression).Core.node with
    | Core.Reward_credential_eq _ -> "REWARD_CREDENTIAL_EQ"
    | Core.Reward_pays_to_key _ -> "REWARD_PAYS_TO_KEY"
    | Core.Reward_withdrawn_present -> "REWARD_WITHDRAWN_PRESENT"
    | Core.Reward_withdrawn_at_least _ -> "REWARD_WITHDRAWN_AT_LEAST"
    | _ -> "rewarding predicate"
  in
  match (strip expression).Core.node with
  | Core.Reward_credential_eq { credential } ->
      let* credential = resolve_credential ~what ~binders credential in
      Ok (RCredential_eq credential)
  | Core.Reward_pays_to_key { key } ->
      let* key = resolve_key ~what ~binders key in
      Ok (RPays_to_key key)
  | Core.Reward_withdrawn_present -> Ok RWithdrawn_present
  | Core.Reward_withdrawn_at_least { bound } ->
      let* bound = resolve_bound ~what ~binders bound in
      Ok (RWithdrawn_at_least bound)
  | _ -> error_at expression.Core.span malformed_core "not a rewarding predicate"

let byte_term sp = function
  | Bytes_const bytes -> Builder.value sp (C.VByteString bytes)
  | Bytes_var name -> v sp name

let int_term sp = function Int_const n -> i sp n | Int_var name -> v sp name

(* Build one resolved leg wrapping [success]. A payload-field bound
   additionally carries the runtime non-negative guard. *)
let build_leg supply span ~txinfo_fields_var ~reward_tag_var
    ~reward_payload_var (leg : resolved_leg) ~success =
  let reject = withdrawals_reject in
  let sp = sp_of span in
  let guard bound body =
    match bound with
    | Int_var name -> nonnegative_guard supply span ~var:name ~reject body
    | Int_const _ -> body
  in
  match leg with
  | RCredential_eq (Cred_var cred_var) ->
      reward_credential_eq_leg supply span ~reward_payload_var
        ~cred_data:cred_var ~reject:credential_reject ~success
  | RPays_to_key key ->
      reward_pays_to_key_leg supply span ~reward_tag_var ~reward_payload_var
        ~key_term:(byte_term sp key) ~reject:key_reject ~success
  | RWithdrawn_present ->
      reward_withdrawn_present_leg supply span ~txinfo_fields_var
        ~reward_tag_var ~reward_payload_var ~reject:withdrawals_reject ~success
  | RWithdrawn_at_least bound ->
      guard bound
        (reward_withdrawn_at_least_leg supply span ~txinfo_fields_var
           ~reward_tag_var ~reward_payload_var
           ~bound_term:(int_term sp bound)
           ~reject:withdrawals_reject ~success)

(* ScriptInfo (purpose-gated Rewarding) → the reward credential; the
   redeemer → Constr 0 payload fields; then the resolved legs. The gate
   already dominates the body; these decodes re-check the shapes they
   unwrap so a malformed context fails closed with a named message. *)
let payload_and_legs supply span ~script_info_var ~redeemer_var
    ~payload_fields_var ~field_count ~(fields : Core.record_field list)
    ~(binders : (Core.binding * string) list) ~txinfo_fields_var
    ~(resolved : resolved_leg list) ~accept =
  let si_fields = fresh supply "script_info_fields" span in
  let reward_cred = fresh supply "reward_credential" span in
  let reward_tag = fresh supply "reward_credential_tag" span in
  let reward_payload = fresh supply "reward_credential_payload" span in
  let legs =
    List.fold_right
      (fun leg success ->
        build_leg supply span ~txinfo_fields_var
          ~reward_tag_var:reward_tag ~reward_payload_var:reward_payload leg
          ~success)
      resolved accept
  in
  constr_tagged supply span ~label:"script-info" ~from_data:script_info_var
    ~tag:Layout.ScriptInfo.rewarding_tag ~reject_message:purpose_reject
    ~fields_var:si_fields
    (exact_list supply span ~label:"RewardingScript" ~from_var:si_fields
       ~expected:1
       (list_field supply span ~label:"RewardingScript" ~from_var:si_fields
          ~index:P.ScriptInfo.Rewarding.credential_idx
          ~field_var:reward_cred
          (* The reward credential decodes once (tag + payload bytes) before
             any policy leg runs. *)
          (decode_reward_credential supply span ~reward_cred_var:reward_cred
             ~tag_var:reward_tag ~payload_var:reward_payload
             (constr_tagged supply span ~label:"payload"
                ~from_data:redeemer_var ~tag:0 ~reject_message:payload_reject
                ~fields_var:payload_fields_var
                (exact_list supply span ~label:"payload"
                   ~from_var:payload_fields_var
                   ~expected:field_count
                   (bind_payload_fields supply ~payload_fields_var ~index:0
                      ~binders fields legs))))))

let backend_config () =
  let config = Config.default () in
  { config with
    language_id = "adabasic";
    language_version = "checked-core-rewarding";
    compiler_version = "adabasic-checked-core-rewarding";
    deterministic_seed = "adabasic-checked-core-rewarding";
    emit_source_map = true;
    residual_mode = Some Artifacts.Residual }

let lower_with ?requested_optimization
    ?(check_policy = Cabol_common.Check_policy.all_on) ~output_file ~filename
    ~source (contract : Core.contract) (validator : Core.validator)
    (record : Core.record_declaration) legs accept_span =
  (* Lane 99 item 2 (ruling 18 opt-out): with ledger-context off only
     the ScriptContext/TxInfo envelope drops (raw projection above and a
     tag-only purpose gate); the ScriptInfo, payload and leg checks stay,
     their classes stay on. *)
  let projected =
    not
      (Cabol_common.Check_policy.class_on check_policy
         Cabol_common.Check_policy.Ledger_context)
  in
  let span = validator.Core.span in
  let sp = sp_of span in
  let supply = { next = 0; locations = [] } in
  let context_var = "ctx" in
  let txinfo_var = fresh supply "txinfo" span in
  let txinfo_fields_var = fresh supply "txinfo_fields" span in
  let redeemer_var = fresh supply "redeemer" span in
  let script_info_var = fresh supply "script_info" span in
  let payload_fields_var = fresh supply "payload_fields" span in
  let accept =
    Builder.halt (sp_of accept_span) (Builder.unit (sp_of accept_span))
  in
  let* binders = plan_payload_binders supply record.Core.fields in
  let rec resolve_all acc = function
    | [] -> Ok (List.rev acc)
    | expression :: rest -> (
        match resolve_leg supply span ~binders expression with
        | Error error -> Error error
        | Ok leg -> resolve_all (leg :: acc) rest)
  in
  let* resolved = resolve_all [] legs in
  let body =
    payload_and_legs supply span ~script_info_var ~redeemer_var
      ~payload_fields_var ~field_count:(List.length record.Core.fields)
      ~fields:record.Core.fields ~binders ~txinfo_fields_var ~resolved
      ~accept
  in
  let body =
    if projected then
      Gate.gate_term_tag_only ~sp ~context_var ~reject:purpose_reject
        ~reject_tag:purpose_reject ~purpose:Gate.Rewarding ~body:
          (decode_script_context_projected supply span ~context_var
             ~txinfo_var ~redeemer_var ~script_info_var
             (decode_txinfo_projected supply span ~txinfo_var
                ~txinfo_fields_var body))
    else
      Gate.gate_term ~sp ~context_var ~reject:purpose_reject
        ~purpose:Gate.Rewarding ~body:
          (decode_script_context supply span ~context_var ~txinfo_var
             ~redeemer_var ~script_info_var
             (decode_txinfo supply span ~txinfo_var ~txinfo_fields_var body))
  in
  let program =
    Builder.program ~name:contract.Core.name ~params:[ context_var ] ~body ()
  in
  let locations = List.rev supply.locations in
  let explicit =
    { Input.loc_map = locations;
      use_locs = locations;
      use_site_names = List.map fst locations;
      output_file }
  in
  let program, locs =
    Runtime.Cps_spans.attach_program
      ~program_loc:(Runtime.Cps_spans.loc_of_span span) ~explicit ~filename
      ~source program
  in
  let input =
    { Input.program;
      source_files = [ { path = filename; content = Some source } ];
      field_strategy = Input.No_fields;
      language_id = "adabasic";
      language_version = "checked-core-rewarding";
      purpose = Some Cabol_kernel.Script_context.Rewarding;
      source_map_locs = Some locs }
  in
  Ok (Compile.compile_from_cps ?requested_optimization (backend_config ()) input)

(* ------------------------------------------------------------------ *)
(* Recognition                                                          *)

let lower ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5 =
  lower_with ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5

let is_reward_expression (expression : Core.expr) =
  match (strip expression).Core.node with
  | Core.Reward_credential_eq _ | Core.Reward_pays_to_key _
  | Core.Reward_withdrawn_present | Core.Reward_withdrawn_at_least _ ->
      true
  | _ -> false

(* [Require leg]* then ACCEPT; anything else in the body declines. *)
let rec reward_legs acc statements =
  match statements with
  | [] -> None
  | [ { Core.node = Core.Accept; span; _ } ] -> Some (List.rev acc, span)
  | { Core.node = Core.Require expression; _ } :: rest
    when is_reward_expression expression ->
      reward_legs (expression :: acc) rest
  | _ -> None

(* The payload body: exactly [WITH PAYLOAD AS <record>] (the checked path
   binds the name PAYLOAD), optionally carrying legs before ACCEPT. *)
let payload_body (validator : Core.validator) =
  match validator.Core.body with
  | [ { Core.node = Core.With_as (path, Core.Record reference, body); _ } ]
    -> (
      match path.Core.node with
      | Core.Name { declared_name = "PAYLOAD"; _ } -> Some (reference, body)
      | _ -> None)
  | _ -> None

let find_record (contract : Core.contract) (reference : Core.type_ref) =
  List.find_map
    (function
      | Core.Record_declaration record
        when String.equal
               (String.lowercase_ascii record.Core.record_name)
               (String.lowercase_ascii reference.Core.name) ->
          Some record
      | _ -> None)
    contract.type_declarations

(** Lane 99 r2 item 3 (q2 b4-4): the boundary admission for
    check==compile. [Ok ()] when this route would lower the validator;
    [Error error] with the exact refusal triple otherwise — but only
    for REQUIRE+ACCEPT and WITH-payload bodies this route would see
    (REWARDING CONTEXT, no parameters); anything else is [Ok ()] (not
    ours to judge: empty ACCEPT belongs to the core/context purpose
    gate, payload-free all-REWARD bodies and non-REQUIRE shapes like IF
    belong to the general route). A payload-free REQUIRE+ACCEPT body the
    route refuses but the CLI general_fallback lowers stays admitted, so
    the admission refuses exactly what the full chain refuses. Later
    lowering failures (unknown record and below) keep today's check
    behavior. *)
let is_require_accept_body (body : Core.statement list) =
  match List.rev body with
  | { Core.node = Core.Accept; _ } :: rest ->
      rest <> []
      && List.for_all
           (fun (s : Core.statement) ->
             match s.Core.node with
             | Core.Require _ -> true
             | _ -> false)
           (List.rev rest)
  | _ -> false

let admission_for_check (contract : Core.contract)
    (validator : Core.validator) : (unit, Syntax.error) result =
  if
    validator.Core.purpose <> Some Core.Rewarding
    || validator.Core.context = None
    || validator.Core.parameters <> []
  then Ok ()
  else
    let validator =
      Basic_core_residual.inline_validator contract.functions validator
    in
    let refuse message =
      Error (mk_error validator.Core.span malformed_core message)
    in
    match validator.Core.body with
    | [ { Core.node = Core.Accept; _ } ] -> Ok ()
    | _ -> (
        match payload_body validator with
        | None ->
            if not (is_require_accept_body validator.Core.body) then Ok ()
            else
              (match reward_legs [] validator.Core.body with
              | Some _ -> Ok ()
              | None ->
                  (* Lane 99 r4 B1: the CLI rescues this route's refusal
                     through general_fallback — admit exactly what the
                     fallback lowers (payload-free REQUIRE+ACCEPT bodies
                     the general route owns); anything else keeps the
                     route's triple, so check refuses what compile
                     refuses. *)
                  if Basic_general_cps.admits_for_check contract validator
                  then Ok ()
                  else
                    refuse
                      "a REWARDING CONTEXT validator decodes its policy payload with \
                       WITH PAYLOAD AS <record> and states REWARD_* REQUIRE legs before \
                       ACCEPT")
        | Some (_, inner) -> (
            match reward_legs [] inner with
            | None ->
                refuse
                  "a REWARDING CONTEXT payload body states only REWARD_* REQUIRE \
                   legs before ACCEPT"
            | Some _ -> Ok ()))

let try_compile_with ?requested_optimization
    ?(check_policy = Cabol_common.Check_policy.all_on) ~output_file ~filename
    ~source (contract : Core.contract) (validator : Core.validator) =
  if validator.Core.purpose <> Some Core.Rewarding || validator.Core.context = None
  then Not_applicable
  else
    (* FUNCTION-mediated operands resolve after the shared unfold. *)
    let validator = Basic_core_residual.inline_validator contract.functions validator in
    let refuse message =
      Lowering_error (mk_error validator.Core.span malformed_core message)
    in
    match payload_body validator with
    | None ->
        refuse
          "a REWARDING CONTEXT validator decodes its policy payload with \
           WITH PAYLOAD AS <record> and states REWARD_* REQUIRE legs before \
           ACCEPT"
    | Some (reference, inner) -> (
        match reward_legs [] inner with
        | None ->
            refuse
              "a REWARDING CONTEXT payload body states only REWARD_* REQUIRE \
               legs before ACCEPT"
        | Some (legs, accept_span) -> (
            match find_record contract reference with
            | Some record -> (
                match
                  lower_with ?requested_optimization ~check_policy ~output_file
                    ~filename ~source contract validator record legs
                    accept_span
                with
                | Ok outcome -> Compiled outcome
                | Error error -> Lowering_error error)
            | None ->
                refuse
                  (Printf.sprintf "unknown payload record %S"
                     reference.Core.name)))
let try_compile ~output_file ~filename ~source __p1 __p2 =
  try_compile_with ~output_file ~filename ~source __p1 __p2

