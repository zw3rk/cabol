(* Residual-closure 2026-10-05 stage R3 wave 2 lane XA: residual lowering
   for the three governance boundaries (WO-R3-XA) — CERTIFYING, VOTING,
   PROPOSING — following the wave-1 minting idiom (lane MA) and the lane
   X-R rewarding shape it was adapted from.

   This module owns the checked-Core shapes of CERTIFYING CONTEXT / VOTING
   CONTEXT / PROPOSING CONTEXT validators whose bodies decode the purpose
   payload once — [WITH PAYLOAD AS <record>] — and state only the purpose's
   own governance REQUIRE legs before ACCEPT. Each purpose's policy view is
   its ScriptInfo payload, read from the transaction context only (FAM-2 —
   the legs carry NO identity operand, and no identity literal spelling
   exists):

   - CERTIFYING — CertifyingScript = Constr 3 [Integer index, TxCert]:
     * CERT_AT_INDEX(index) — ScriptInfo's Integer index equals the
       operand (equality: an exact match; a negative field operand is a
       well-formed "no", and a negative literal is refused at check — the
       surface bound law ABAS-E2261 keeps one uniform spelling rule).
     * CERT_CREDENTIAL_IS(credential) — the certificate is one of the
       Conway credential-carrying cert kinds (TxCert tags 0–6 and 9–10;
       field 0 is a Credential for each) whose Credential equals the
       Credential-typed payload field (bytewise payload equality,
       tag-sensitive — the lane I-A/X-R equality law). The pool kinds
       (TxCertPoolRegister 7, TxCertPoolRetire 8) carry no Credential
       and are well-formed "no"s; an unknown or negative cert tag fails
       closed. (The R3-XA fix round corrected the round-1 classification
       to this authoritative PlutusLedgerApi/V3/Data/Contexts.hs
       declaration order.)
   - VOTING — VotingScript = Constr 4 [Voter] (Conway: CommitteeVoter 0
     [Credential], DRepVoter 1 [Credential], StakePoolVoter 2 [PubKeyHash]):
     * VOTER_IS_COMMITTEE / VOTER_IS_DREP / VOTER_IS_STAKE_POOL — the
       Voter tag probe (which committee/role voted).
     * VOTER_CREDENTIAL_IS(credential) — the voter is a committee or DRep
       voter whose Credential equals the operand; a stake-pool voter
       carries no Credential and is a well-formed "no"; an unknown voter
       tag fails closed at the decode.

   - PROPOSING — ProposingScript = Constr 5 [Integer index,
     ProposalProcedure] (the Integer is the 0-based index into
     txInfoProposalProcedures, never the deposit):
     * PROPOSAL_DEPOSIT_AT_LEAST(bound) — the proposal's deposit
       (ProposalProcedure field 0, a bare Integer) is >= the bound; a
       field bound carries the runtime non-negative guard (a negative
       bound would make >= trivially true), a negative literal is
       refused at check.
     * PROPOSAL_ACTION_IS(kind) — the ProposalProcedure (Constr 0
       [deposit, returnAddress, governanceAction]) carries a governance
       action of the named Conway kind (ParameterChange 0 … Info 6); a
       malformed procedure or action shape fails closed.

   No governance leg reads TxInfo (every policy view is the purpose's own
   ScriptInfo payload), so the route validates the ScriptContext shape
   and walks no further than the purpose payload — the generated UPLC
   pays only for the shapes the policy actually states.

   The purpose payload rides the position every V3 purpose shares: the
   redeemer (none of the three ScriptInfo shapes carries a datum).
   [WITH PAYLOAD AS <record>] decodes ScriptContext field 1 as Constr 0
   with exactly the declared field count, binding each declared field
   once, in declaration order, typed as declared — the lane X-R payload
   law verbatim. A missing or malformed payload fails closed before any
   leg runs.

   Wrong-purpose law (fail closed, located at runtime by the S-02 gate):
   the purpose gate (Certifying tag 3 arity 2, Voting tag 4 arity 1,
   Proposing tag 5 arity 2) dominates the body — a wrong-purpose or
   malformed ScriptInfo rejects with a named message before any policy
   leg runs; the per-purpose decodes re-check the shapes they unwrap so
   a malformed context fails closed too.

   It does not inspect source paths, source bytes, contract names, or
   validator names. Claiming is X-R-shaped: every CERTIFYING / VOTING /
   PROPOSING CONTEXT validator that reaches this route is claimed (fail
   closed, located) — bodies that do not decode [WITH PAYLOAD AS <record>]
   over that purpose's own legs are refused with a located diagnostic
   naming the sanctioned shape, never a silent accept. GEN-7 purpose-gated
   empty ACCEPT (with or without a CONTEXT) is owned by
   Basic_core_residual earlier in the dispatch chain and never arrives
   here; validators without one of the three purposes or without a
   context return [Not_applicable] and keep their exact previous routes
   (additive-only). *)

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
   ScriptInfo submodules (the recorded PasCard-lane gap); the governance
   field indices come from the source-of-truth table directly. *)
module P = Cabol_common.Plutus_v3

type attempt =
  | Not_applicable
  | Compiled of Compile.compile_outcome
  | Lowering_error of Syntax.error

let malformed_core = "ABAS-XA-CORE"

let mk_error span code message = { Syntax.code = code; span; message }

let error_at span code message = Error (mk_error span code message)

let ( let* ) = Result.bind

(* The named runtime rejects (all fail closed). *)
let cert_purpose_reject =
  "AdaBasic certifying validator requires a CERTIFYING script purpose"

let cert_reject = "AdaBasic certifying certificate REQUIRE failed"
let voting_purpose_reject =
  "AdaBasic voting validator requires a VOTING script purpose"

let voting_reject = "AdaBasic voting voter REQUIRE failed"
let voting_malformed = "AdaBasic voting voter is malformed"
let proposing_purpose_reject =
  "AdaBasic proposing validator requires a PROPOSING script purpose"

let proposing_reject = "AdaBasic proposing deposit REQUIRE failed"
let proposal_procedure_reject =
  "AdaBasic proposing proposal procedure is malformed"

let payload_reject = "AdaBasic governance payload is missing or malformed"

type supply = {
  mutable next : int;
  mutable locations : (string * Cabol_common.Ast.loc) list;
}

let fresh supply label span =
  let name = Printf.sprintf "adabasic_governance_%s_%d" label supply.next in
  supply.next <- supply.next + 1;
  supply.locations <- (name, Runtime.backend_loc span) :: supply.locations;
  name

let sp_of (span : Syntax.span) = Runtime.builder_span span

let v sp name = Builder.var sp name
let i sp n = Builder.int sp n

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

(* Constr decode without a tag pin: kind-test, unwrap and deliver the raw
   tag and the field list (the caller compares the tag against its own
   cases). *)
let constr_unwrapped supply span ~label ~from_data ~tag_var ~fields_var
    ~reject body =
  let sp = sp_of span in
  let pair_k = fresh supply (label ^ "_pair_k") span in
  let pair = fresh supply (label ^ "_pair") span in
  let tag_k = fresh supply (label ^ "_tag_k") span in
  let fields_k = fresh supply (label ^ "_fields_k") span in
  when_data_kind supply span ~label ~cell:from_data ~want:0 ~reject
    (Builder.letcont sp pair_k [ pair ]
       (Builder.letcont sp tag_k [ tag_var ]
          (Builder.letcont sp fields_k [ fields_var ] body
             (Builder.prim sp C.PSndPair [ v sp pair ] fields_k))
          (Builder.prim sp C.PFstPair [ v sp pair ] tag_k))
       (Builder.prim sp C.PUnConstrData [ v sp from_data ] pair_k))

(* ScriptContext → ScriptInfo data and the raw redeemer data (the governance
   payload position). ScriptContext = Constr 0 [TxInfo; Redeemer;
   ScriptInfo]. Lane 48r3 B2: the TxInfo envelope (tag 0, exactly 16
   Conway fields) is validated here, as the shared gate does; TxInfo
   field contents stay readers' business, and no governance leg walks
   into them. Lane 48r3 N1: the context is kind-tested before its
   unwrap, so a non-constructor ends in the error term instead of
   faulting [unConstrData]. *)
let decode_script_context supply span ~context_var ~redeemer_var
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
  let txinfo_var = fresh supply "txinfo" span in
  let tx_fields_var = fresh supply "txinfo_fields" span in
  when_data_kind supply span ~label:"ScriptContext" ~cell:context_var
    ~want:0 ~reject:"ScriptContext is malformed"
    (Builder.letcont sp sc_pair_k [ sc_pair ]
       (Builder.letcont sp sc_tag_k [ sc_tag ]
          (Builder.letcont sp sc_equal_k [ sc_equal ]
             (Builder.if_ sp (v sp sc_equal)
                (Builder.letcont sp sc_fields_k [ sc_fields ]
                   (exact_list supply span ~label:"ScriptContext"
                      ~from_var:sc_fields
                      ~expected:(Layout.ScriptContext.script_info_idx + 1)
                      (list_field supply span ~label:"txinfo"
                            ~from_var:sc_fields
                            ~index:Layout.ScriptContext.txinfo_idx
                            ~field_var:txinfo_var
                            (constr_tagged supply span ~label:"TxInfo"
                               ~from_data:txinfo_var
                               ~tag:Layout.TxInfo.constr_tag
                               ~reject_message:"TxInfo is malformed"
                               ~fields_var:tx_fields_var
                               (exact_list supply span ~label:"TxInfo"
                                  ~from_var:tx_fields_var
                                  ~expected:
                                    (Layout.TxInfo.treasury_donation + 1)
                                  (list_field supply span
                                     ~label:"redeemer"
                                     ~from_var:sc_fields
                                     ~index:Layout.ScriptContext.redeemer_idx
                                     ~field_var:redeemer_var
                                     (list_field supply span
                                        ~label:"script-info"
                                        ~from_var:sc_fields
                                        ~index:
                                          Layout.ScriptContext
                                            .script_info_idx
                                        ~field_var:script_info_var body))))))
                   (Builder.prim sp C.PSndPair [ v sp sc_pair ] sc_fields_k))
                (Builder.error sp "ScriptContext constructor tag mismatch"))
             (Builder.prim sp C.PEq
                [ v sp sc_tag; i sp Layout.ScriptContext.constr_tag ]
                sc_equal_k))
          (Builder.prim sp C.PFstPair [ v sp sc_pair ] sc_tag_k))
       (Builder.prim sp C.PUnConstrData [ v sp context_var ] sc_pair_k))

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
(* Credential equality — the shared payload-compare chain (lane X-R)    *)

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

(* ------------------------------------------------------------------ *)
(* The governance legs                                                  *)

(* CERT_AT_INDEX: ScriptInfo's Integer index equals the operand. Equality
   has no trivially-true trap: a negative field operand is a well-formed
   "no" (ledger cert indices are non-negative). *)
let cert_at_index_leg supply span ~index_var ~index_term ~reject ~success =
  let sp = sp_of span in
  let eq_k = fresh supply "cert_index_eq_k" span in
  let eq = fresh supply "cert_index_eq" span in
  Builder.letcont sp eq_k [ eq ]
    (Builder.if_ sp (v sp eq) success (Builder.error sp reject))
    (Builder.prim sp C.PEq [ index_term; v sp index_var ] eq_k)

(* CERT_CREDENTIAL_IS: the certificate is one of the Conway
   credential-carrying kinds — TxCertRegStaking 0, TxCertUnRegStaking 1,
   TxCertDelegStaking 2, TxCertRegDeleg 3, TxCertRegDRep 4,
   TxCertUpdateDRep 5, TxCertUnRegDRep 6, TxCertAuthHotCommittee 9,
   TxCertResignColdCommittee 10 (the PlutusLedgerApi/V3/Data/Contexts.hs
   TxCert declaration order, which is what ToData tags follow; DRep-,
   Cold- and HotCommitteeCredentials are Credentials at field 0) — whose
   Credential (field 0) equals the operand. The pool kinds
   (TxCertPoolRegister 7 [PubKeyHash; PubKeyHash], TxCertPoolRetire 8
   [PubKeyHash; Integer]) carry no Credential: a well-formed "no" — the
   predicate is false and the policy rejects. An unknown or negative cert
   tag fails closed (the lane X-R F4 membership test: no bare upper
   bound admits malformed negatives).
   (R3-XA fix round: the round-1 classification was inverted — it read
   tags 0–1 as pool and 2–9 as credential-carrying, rejecting real
   RegStaking certs and faulting on real PoolRegister.) *)
let cert_credential_is_leg supply span ~cert_data_var ~operand_var
    ~reject ~success =
  let sp = sp_of span in
  let pair_k = fresh supply "cert_pair_k" span in
  let pair = fresh supply "cert_pair" span in
  let tag_k = fresh supply "cert_tag_k" span in
  let tag = fresh supply "cert_tag" span in
  let negative_k = fresh supply "cert_tag_negative_k" span in
  let negative = fresh supply "cert_tag_negative" span in
  let le_cred6_k = fresh supply "cert_tag_le_cred6_k" span in
  let le_cred6 = fresh supply "cert_tag_le_cred6" span in
  let le_pool_k = fresh supply "cert_tag_le_pool_k" span in
  let le_pool = fresh supply "cert_tag_le_pool" span in
  let le_cred10_k = fresh supply "cert_tag_le_cred10_k" span in
  let le_cred10 = fresh supply "cert_tag_le_cred10" span in
  let fields_k = fresh supply "cert_fields_k" span in
  let fields = fresh supply "cert_fields" span in
  let cred_data_k = fresh supply "cert_cred_data_k" span in
  let cred_data = fresh supply "cert_cred_data" span in
  let cred_tag = fresh supply "cert_cred_tag" span in
  let cred_fields = fresh supply "cert_cred_fields" span in
  let cred_negative_k = fresh supply "cert_cred_tag_negative_k" span in
  let cred_negative = fresh supply "cert_cred_tag_negative" span in
  let cred_le1_k = fresh supply "cert_cred_tag_le1_k" span in
  let cred_le1 = fresh supply "cert_cred_tag_le1" span in
  let payload_data_k = fresh supply "cert_cred_payload_data_k" span in
  let payload_data = fresh supply "cert_cred_payload_data" span in
  let bytes_k = fresh supply "cert_cred_bytes_k" span in
  let cert_bytes = fresh supply "cert_cred_bytes" span in
  let pool_body =
    Builder.error sp
      "AdaBasic certifying certificate is a pool registration and carries no stake credential"
  in
  (* The certificate's own Credential decodes once (tag-sensitively,
     fail closed) to its payload bytes; the shared equality chain then
     decodes the operand Credential and compares the two payloads
     bytewise — the lane I-A/X-R equality law. *)
  let credential_body =
    Builder.letcont sp fields_k [ fields ]
      (Builder.letcont sp cred_data_k [ cred_data ]
         (constr_unwrapped supply span ~label:"cert-cred"
            ~from_data:cred_data ~tag_var:cred_tag ~fields_var:cred_fields
            ~reject
            (Builder.letcont sp cred_negative_k [ cred_negative ]
               (Builder.if_ sp (v sp cred_negative)
                  (Builder.error sp reject)
                  (Builder.letcont sp cred_le1_k [ cred_le1 ]
                     (Builder.if_ sp (v sp cred_le1)
                        (Builder.letcont sp payload_data_k [ payload_data ]
                           (when_data_kind supply span ~label:"cert-cred"
                              ~cell:payload_data ~want:4 ~reject
                              (Builder.letcont sp bytes_k [ cert_bytes ]
                                 (credential_payload_eq supply span
                                    ~label:"cert-cred-operand"
                                    ~cred_data:operand_var
                                    ~expected_term:(v sp cert_bytes) ~reject
                                    ~success)
                                 (Builder.prim sp C.PUnBData
                                    [ v sp payload_data ] bytes_k)))
                           (Builder.prim sp C.PHeadList
                              [ v sp cred_fields ] payload_data_k))
                        (Builder.error sp reject))
                     (Builder.prim sp C.PLte [ v sp cred_tag; i sp 1 ]
                        cred_le1_k)))
               (Builder.prim sp C.PLt [ v sp cred_tag; i sp 0 ]
                  cred_negative_k)))
      (Builder.prim sp C.PHeadList [ v sp fields ] cred_data_k))
    (Builder.prim sp C.PSndPair [ v sp pair ] fields_k)
  in
  Builder.letcont sp pair_k [ pair ]
    (Builder.letcont sp tag_k [ tag ]
       (Builder.letcont sp negative_k [ negative ]
          (Builder.if_ sp (v sp negative)
             (Builder.error sp reject)
             (Builder.letcont sp le_cred6_k [ le_cred6 ]
                (Builder.if_ sp (v sp le_cred6) credential_body
                   (Builder.letcont sp le_pool_k [ le_pool ]
                      (Builder.if_ sp (v sp le_pool) pool_body
                         (Builder.letcont sp le_cred10_k [ le_cred10 ]
                            (Builder.if_ sp (v sp le_cred10) credential_body
                               (Builder.error sp reject))
                            (Builder.prim sp C.PLte [ v sp tag; i sp 10 ]
                               le_cred10_k)))
                      (Builder.prim sp C.PLte [ v sp tag; i sp 8 ] le_pool_k)))
                (Builder.prim sp C.PLte [ v sp tag; i sp 6 ] le_cred6_k)))
       (Builder.prim sp C.PLt [ v sp tag; i sp 0 ] negative_k))
     (Builder.prim sp C.PFstPair [ v sp pair ] tag_k))
    (Builder.prim sp C.PUnConstrData [ v sp cert_data_var ] pair_k)

(* VOTER_IS_COMMITTEE / VOTER_IS_DREP / VOTER_IS_STAKE_POOL: the decoded
   Voter tag equals the probed role. *)
let voter_role_leg supply span ~voter_tag_var ~role_tag ~reject ~success =
  let sp = sp_of span in
  let eq_k = fresh supply "voter_role_eq_k" span in
  let eq = fresh supply "voter_role_eq" span in
  Builder.letcont sp eq_k [ eq ]
    (Builder.if_ sp (v sp eq) success (Builder.error sp reject))
    (Builder.prim sp C.PEq [ i sp role_tag; v sp voter_tag_var ] eq_k)

(* VOTER_CREDENTIAL_IS: a committee (0) or DRep (1) voter whose Credential
   equals the operand; a stake-pool voter (2) carries no Credential — a
   well-formed "no". The decode already rejected any other voter tag. *)
let voter_credential_is_leg supply span ~voter_tag_var ~voter_cred_var
    ~operand_var ~reject ~success =
  let sp = sp_of span in
  let le_drep_k = fresh supply "voter_cred_le_drep_k" span in
  let le_drep = fresh supply "voter_cred_le_drep" span in
  Builder.letcont sp le_drep_k [ le_drep ]
    (Builder.if_ sp (v sp le_drep)
       (credential_payload_eq supply span ~label:"voter-cred"
          ~cred_data:operand_var ~expected_term:(v sp voter_cred_var) ~reject
          ~success)
       (Builder.error sp
          "AdaBasic voting voter is a stake pool and carries no credential"))
    (Builder.prim sp C.PLte [ v sp voter_tag_var; i sp 1 ] le_drep_k)

(* PROPOSAL_DEPOSIT_AT_LEAST: the deposit is >= the bound. *)
let proposal_deposit_at_least_leg supply span ~deposit_var ~bound_term ~reject
    ~success =
  threshold supply span ~lhs_term:bound_term ~rhs_var:deposit_var ~reject
    ~success

(* PROPOSAL_ACTION_IS: ProposalProcedure = Constr 0 [deposit;
   returnAddress; governanceAction]; the action's constructor tag equals
   the kind's Conway tag. A wrong procedure tag errors (fail closed) at
   the decode; a non-constr action errors (total decoders — lane 48r2 S4). *)
let proposal_action_is_leg supply span ~procedure_data_var ~kind_tag ~success =
  let fields = fresh supply "procedure_fields" span in
  let action_data = fresh supply "governance_action_data" span in
  let action_fields = fresh supply "governance_action_fields" span in
  constr_tagged supply span ~label:"proposal-procedure"
    ~from_data:procedure_data_var ~tag:0
    ~reject_message:proposal_procedure_reject ~fields_var:fields
    (list_field supply span ~label:"proposal-procedure" ~from_var:fields
       ~index:2 ~field_var:action_data
       (constr_tagged supply span ~label:"governance-action"
          ~from_data:action_data ~tag:kind_tag
          ~reject_message:"AdaBasic proposing governance action REQUIRE failed"
          ~fields_var:action_fields success))

(* ------------------------------------------------------------------ *)
(* Payload decode and leg chaining (the lane X-R payload law verbatim)  *)

type payload_element = Elem_bytes | Elem_int | Elem_data

let payload_element (typ : Core.typ) =
  match typ with
  | Core.PaymentKeyHash | Core.TxId | Core.ByteString -> Some Elem_bytes
  | Core.PosixTime | Core.Lovelace | Core.Integer -> Some Elem_int
  (* A Credential payload field is bound as raw Data — the same sanctioned
     shape set as the rewarding and minting boundaries (byte-typed,
     integer-typed, and Credential-typed fields). *)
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
               "unsupported payload field type for %S under the governance \
                boundaries (expected byte-typed, integer-typed, or \
                Credential-typed fields)"
               field.Core.field_name)
      | Some _ ->
          let binding =
            { Core.declared_name = field.Core.field_name;
              typ = field.Core.typ;
              kind = Core.Parameter;
              span = field.Core.span;
              origin = Core.Origin_dynamic }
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
      | None -> invalid_arg "lane XA payload binder plan lost a field"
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

type int_operand = Int_const of int | Int_var of string
(* A Credential operand resolves to the raw-Data variable of a live payload
   field binding; its Constr shape is decoded by the equality leg. *)
type cred_operand = Cred_var of string

(* A leg whose operands are resolved to terms/var names. *)
type resolved_leg =
  | GCert_at_index of int_operand
  | GCert_credential_is of cred_operand
  | GVoter_is_committee
  | GVoter_is_drep
  | GVoter_is_stake_pool
  | GVoter_credential_is of cred_operand
  | GProposal_deposit_at_least of int_operand
  | GProposal_action_is of Core.governance_action_kind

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

let resolve_bound ~what ~binders (source : Core.expr) =
  let source = strip source in
  match source.Core.node with
  | Core.Int value when Z.fits_int value && Z.sign value >= 0 ->
      Ok (Int_const (Z.to_int value))
  | Core.Int value when Z.sign value >= 0 ->
      (* A non-negative literal beyond the host-int range IS a bound
         literal — name the actual condition (the lane X-R wording). *)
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
    | Core.Cert_at_index _ -> "CERT_AT_INDEX"
    | Core.Cert_credential_is _ -> "CERT_CREDENTIAL_IS"
    | Core.Voter_is_committee -> "VOTER_IS_COMMITTEE"
    | Core.Voter_is_drep -> "VOTER_IS_DREP"
    | Core.Voter_is_stake_pool -> "VOTER_IS_STAKE_POOL"
    | Core.Voter_credential_is _ -> "VOTER_CREDENTIAL_IS"
    | Core.Proposal_deposit_at_least _ -> "PROPOSAL_DEPOSIT_AT_LEAST"
    | Core.Proposal_action_is _ -> "PROPOSAL_ACTION_IS"
    | _ -> "governance predicate"
  in
  match (strip expression).Core.node with
  | Core.Cert_at_index { index } ->
      let* index = resolve_bound ~what ~binders index in
      Ok (GCert_at_index index)
  | Core.Cert_credential_is { credential } ->
      let* credential = resolve_credential ~what ~binders credential in
      Ok (GCert_credential_is credential)
  | Core.Voter_is_committee -> Ok GVoter_is_committee
  | Core.Voter_is_drep -> Ok GVoter_is_drep
  | Core.Voter_is_stake_pool -> Ok GVoter_is_stake_pool
  | Core.Voter_credential_is { credential } ->
      let* credential = resolve_credential ~what ~binders credential in
      Ok (GVoter_credential_is credential)
  | Core.Proposal_deposit_at_least { bound } ->
      let* bound = resolve_bound ~what ~binders bound in
      Ok (GProposal_deposit_at_least bound)
  | Core.Proposal_action_is { kind } -> Ok (GProposal_action_is kind)
  | _ -> error_at expression.Core.span malformed_core "not a governance predicate"

let int_term sp = function Int_const n -> i sp n | Int_var name -> v sp name

type family = [ `Certifying | `Voting | `Proposing ]

(* Build one resolved leg wrapping [success]. A payload-field deposit bound
   carries the runtime non-negative guard; the equality legs need no guard
   (a negative operand never equals a ledger value — well-formed "no"s). *)
let build_leg supply span ~(family : family) ~(index_var : string option)
    ~(cert_data_var : string option) ~(voter_tag_var : string option)
    ~(voter_cred_var : string option) ~(deposit_var : string option)
    ~(procedure_data_var : string option) (leg : resolved_leg) ~success =
  let sp = sp_of span in
  let guard bound body =
    match bound with
    | Int_var name ->
        nonnegative_guard supply span ~var:name ~reject:proposing_reject body
    | Int_const _ -> body
  in
  match (family, leg) with
  | `Certifying, GCert_at_index bound -> (
      match index_var with
      | Some index_var ->
          cert_at_index_leg supply span ~index_var
            ~index_term:(int_term sp bound) ~reject:cert_reject ~success
      | None -> invalid_arg "lane XA cert leg without the index binding")
  | `Certifying, GCert_credential_is (Cred_var operand_var) -> (
      match cert_data_var with
      | Some cert_data_var ->
          cert_credential_is_leg supply span ~cert_data_var
            ~operand_var ~reject:cert_reject ~success
      | None -> invalid_arg "lane XA cert leg without the certificate binding")
  | `Voting, GVoter_is_committee -> (
      match voter_tag_var with
      | Some voter_tag_var ->
          voter_role_leg supply span ~voter_tag_var ~role_tag:0
            ~reject:voting_reject ~success
      | None -> invalid_arg "lane XA voting leg without the voter binding")
  | `Voting, GVoter_is_drep -> (
      match voter_tag_var with
      | Some voter_tag_var ->
          voter_role_leg supply span ~voter_tag_var ~role_tag:1
            ~reject:voting_reject ~success
      | None -> invalid_arg "lane XA voting leg without the voter binding")
  | `Voting, GVoter_is_stake_pool -> (
      match voter_tag_var with
      | Some voter_tag_var ->
          voter_role_leg supply span ~voter_tag_var ~role_tag:2
            ~reject:voting_reject ~success
      | None -> invalid_arg "lane XA voting leg without the voter binding")
  | `Voting, GVoter_credential_is (Cred_var operand_var) -> (
      match (voter_tag_var, voter_cred_var) with
      | Some voter_tag_var, Some voter_cred_var ->
          voter_credential_is_leg supply span ~voter_tag_var ~voter_cred_var
            ~operand_var ~reject:voting_reject ~success
      | _ -> invalid_arg "lane XA voting leg without the voter bindings")
  | `Proposing, GProposal_deposit_at_least bound -> (
      match deposit_var with
      | Some deposit_var ->
          guard bound
            (proposal_deposit_at_least_leg supply span ~deposit_var
               ~bound_term:(int_term sp bound) ~reject:proposing_reject
               ~success)
      | None ->
          invalid_arg "lane XA proposing leg without the deposit binding")
  | `Proposing, GProposal_action_is kind -> (
      match procedure_data_var with
      | Some procedure_data_var ->
          proposal_action_is_leg supply span ~procedure_data_var
            ~kind_tag:(Core.governance_action_kind_tag kind) ~success
      | None ->
          invalid_arg "lane XA proposing leg without the procedure binding")
  | _ ->
      (* A cross-family leg cannot reach the builder: the recognizer pins
         each body to one purpose's leg family. *)
      invalid_arg "lane XA leg family mismatch"

(* The purpose-gated ScriptInfo → payload → legs chain. The gate already
   dominates the body; these decodes re-check the shapes they unwrap so a
   malformed context fails closed with a named message. *)
let payload_and_legs supply span ~(family : family) ~script_info_var
    ~redeemer_var ~payload_fields_var ~field_count
    ~(fields : Core.record_field list)
    ~(binders : (Core.binding * string) list) ~(resolved : resolved_leg list)
    ~accept =
  let sp = sp_of span in
  let si_fields = fresh supply "script_info_fields" span in
  let cert_index_var = fresh supply "cert_index" span in
  let cert_data_var = fresh supply "certificate_data" span in
  let voter_tag_var = fresh supply "voter_tag" span in
  let voter_cred_var = fresh supply "voter_credential" span in
  let voter_data = fresh supply "voter_raw_data" span in
  let deposit_var = fresh supply "proposal_deposit" span in
  let procedure_data_var = fresh supply "proposal_procedure" span in
  let legs =
    List.fold_right
      (fun leg success ->
        build_leg supply span ~family ~index_var:(Some cert_index_var)
          ~cert_data_var:(Some cert_data_var) ~voter_tag_var:(Some voter_tag_var)
          ~voter_cred_var:(Some voter_cred_var) ~deposit_var:(Some deposit_var)
          ~procedure_data_var:(Some procedure_data_var) leg ~success)
      resolved accept
  in
  let payload_decode =
    constr_tagged supply span ~label:"payload" ~from_data:redeemer_var ~tag:0
      ~reject_message:payload_reject ~fields_var:payload_fields_var
      (exact_list supply span ~label:"payload" ~from_var:payload_fields_var
         ~expected:field_count
         (bind_payload_fields supply ~payload_fields_var ~index:0 ~binders
            fields legs))
  in
  match family with
  | `Certifying ->
      (* Constr 3 [Integer index, TxCert]: UnIData the index (a non-integer
         index errors — fail closed, error term), keep the certificate
         raw for the legs. *)
      let index_data = fresh supply "cert_index_data" span in
      let index_k = fresh supply "cert_index_k" span in
      constr_tagged supply span ~label:"script-info"
        ~from_data:script_info_var ~tag:P.ScriptInfo.certifying_tag
        ~reject_message:cert_purpose_reject ~fields_var:si_fields
        (exact_list supply span ~label:"CertifyingScript"
           ~from_var:si_fields ~expected:2
           (list_field supply span ~label:"CertifyingScript"
              ~from_var:si_fields ~index:P.ScriptInfo.Certifying.index_idx
              ~field_var:index_data
              (Builder.letcont sp index_k [ cert_index_var ]
                 (list_field supply span ~label:"CertifyingScript"
                    ~from_var:si_fields
                    ~index:P.ScriptInfo.Certifying.certificate_idx
                    ~field_var:cert_data_var payload_decode)
                 (when_data_kind supply span ~label:"CertifyingScript"
                    ~cell:index_data ~want:3 ~reject:cert_purpose_reject
                    (Builder.prim sp C.PUnIData
                       [ v sp index_data ] index_k)))))
  | `Voting ->
      (* Constr 4 [Voter]: decode the Voter once — the tag for every leg,
         the credential-shape data for the equality leg. Branches:
         tag 0 (CommitteeVoter [Credential]) and tag 1 (DRepVoter
         [Credential]) bind the Credential raw; tag 2 (StakePoolVoter
         [PubKeyHash]) binds the raw key Data in its place — the equality
         leg rejects on tag <= 1 before that binding is ever dereferenced
         as a Credential, and any other tag errors here (fail closed)
         before any policy leg runs. *)
      let raw_tag = fresh supply "voter_raw_tag" span in
      let voter_fields = fresh supply "voter_fields" span in
      let is_committee_k = fresh supply "voter_is_committee_k" span in
      let is_committee = fresh supply "voter_is_committee" span in
      let is_drep_k = fresh supply "voter_is_drep_k" span in
      let is_drep = fresh supply "voter_is_drep" span in
      let is_pool_k = fresh supply "voter_is_pool_k" span in
      let is_pool = fresh supply "voter_is_pool" span in
      (* A committee/DRep voter's Credential decodes once (tag ∈ {0,1},
         fail closed) to its payload bytes — the lane X-R
         decode_reward_credential shape. *)
      let cred_branch () =
        let cred_constr = fresh supply "voter_cred_constr" span in
        let cred_tag = fresh supply "voter_cred_tag" span in
        let cred_fields = fresh supply "voter_cred_fields" span in
        let negative_k = fresh supply "voter_cred_negative_k" span in
        let negative = fresh supply "voter_cred_negative" span in
        let le1_k = fresh supply "voter_cred_le1_k" span in
        let le1 = fresh supply "voter_cred_le1" span in
        let payload_data_k = fresh supply "voter_cred_payload_data_k" span in
        let payload_data = fresh supply "voter_cred_payload_data" span in
        let bytes_k = fresh supply "voter_cred_bytes_k" span in
        let bind_tag_k = fresh supply "voter_bind_tag_k" span in
        let bind_cred_k = fresh supply "voter_bind_cred_k" span in
        list_field supply span ~label:"Voter" ~from_var:voter_fields ~index:0
          ~field_var:cred_constr
          (constr_unwrapped supply span ~label:"voter-cred"
             ~from_data:cred_constr ~tag_var:cred_tag ~fields_var:cred_fields
             ~reject:voting_malformed
             (Builder.letcont sp negative_k [ negative ]
                (Builder.if_ sp (v sp negative)
                   (Builder.error sp voting_malformed)
                   (Builder.letcont sp le1_k [ le1 ]
                      (Builder.if_ sp (v sp le1)
                         (Builder.letcont sp payload_data_k [ payload_data ]
                            (Builder.letcont sp bytes_k [ voter_cred_var ]
                               (Builder.letcont sp bind_tag_k [ voter_tag_var ]
                                  (Builder.letcont sp bind_cred_k
                                     [ voter_cred_var ] payload_decode
                                     (Builder.cont_app sp bind_cred_k
                                        [ v sp voter_cred_var ]))
                                  (Builder.cont_app sp bind_tag_k
                                     [ v sp raw_tag ]))
                               (when_data_kind supply span
                                  ~label:"voter-cred" ~cell:payload_data
                                  ~want:4 ~reject:voting_malformed
                                  (Builder.prim sp C.PUnBData
                                     [ v sp payload_data ] bytes_k)))
                            (Builder.prim sp C.PHeadList
                               [ v sp cred_fields ] payload_data_k))
                         (Builder.error sp voting_malformed))
                      (Builder.prim sp C.PLte [ v sp cred_tag; i sp 1 ]
                         le1_k)))
                (Builder.prim sp C.PLt [ v sp cred_tag; i sp 0 ] negative_k)))
      in
      (* A stake-pool voter's identity is the raw PubKeyHash bytes; the
         bytes are bound in the credential slot (the equality leg rejects
         on tag <= 1 before that binding is ever compared). *)
      let pool_branch () =
        let pool_data = fresh supply "voter_pool_data" span in
        let bytes_k = fresh supply "voter_pool_bytes_k" span in
        let bind_tag_k = fresh supply "voter_pool_bind_tag_k" span in
        let bind_cred_k = fresh supply "voter_pool_bind_cred_k" span in
        list_field supply span ~label:"Voter" ~from_var:voter_fields ~index:0
          ~field_var:pool_data
          (Builder.letcont sp bytes_k [ voter_cred_var ]
             (Builder.letcont sp bind_tag_k [ voter_tag_var ]
                (Builder.letcont sp bind_cred_k [ voter_cred_var ]
                   payload_decode
                   (Builder.cont_app sp bind_cred_k [ v sp voter_cred_var ]))
                (Builder.cont_app sp bind_tag_k [ i sp 2 ]))
             (when_data_kind supply span ~label:"Voter" ~cell:pool_data
                ~want:4 ~reject:voting_malformed
                (Builder.prim sp C.PUnBData [ v sp pool_data ] bytes_k)))
      in
      constr_tagged supply span ~label:"script-info"
        ~from_data:script_info_var ~tag:P.ScriptInfo.voting_tag
        ~reject_message:voting_purpose_reject ~fields_var:si_fields
        (exact_list supply span ~label:"VotingScript" ~from_var:si_fields
           ~expected:1
           (list_field supply span ~label:"VotingScript"
              ~from_var:si_fields ~index:P.ScriptInfo.Voting.voter_idx
              ~field_var:voter_data
              (constr_unwrapped supply span ~label:"voter"
                 ~from_data:voter_data ~tag_var:raw_tag
                 ~fields_var:voter_fields ~reject:voting_malformed
                 (Builder.letcont sp is_committee_k [ is_committee ]
                    (Builder.if_ sp (v sp is_committee) (cred_branch ())
                       (Builder.letcont sp is_drep_k [ is_drep ]
                          (Builder.if_ sp (v sp is_drep) (cred_branch ())
                             (Builder.letcont sp is_pool_k [ is_pool ]
                                (Builder.if_ sp (v sp is_pool)
                                   (pool_branch ())
                                   (Builder.error sp voting_malformed))
                                (Builder.prim sp C.PEq
                                   [ v sp raw_tag; i sp 2 ] is_pool_k)))
                          (Builder.prim sp C.PEq [ v sp raw_tag; i sp 1 ]
                             is_drep_k)))
                    (Builder.prim sp C.PEq [ v sp raw_tag; i sp 0 ]
                       is_committee_k)))))
  | `Proposing ->
      (* Constr 5 [Integer index, ProposalProcedure]: the deposit is field
         0 of the ProposalProcedure (Constr 0 [deposit, returnAddr,
         governanceAction]) — a bare Integer, since Plutus V3 Lovelace is
         a transparent newtype. The ScriptInfo Integer at field 0 is the
         0-based index into txInfoProposalProcedures, never the deposit
         (lane 99 r27 B1: the old code UnIData'd the index). The index is
         unread by every leg but kind-tested here (lane 99 r29 B1): a
         non-integer index errors — fail closed, error term — per the
         2026-11-09 ruling (a wrong Data kind in a ScriptInfo payload
         field rejects by default). Unwrap the procedure (tag 0, exactly
         3 fields, fail closed), UnIData its deposit field (a non-integer
         deposit errors — fail closed, error term), and keep the procedure
         raw for the legs. *)
      let index_data = fresh supply "proposal_index_data" span in
      let index_drop_k = fresh supply "proposal_index_drop_k" span in
      let index_drop = fresh supply "proposal_index_drop" span in
      let procedure_fields = fresh supply "proposal_procedure_fields" span in
      let deposit_data = fresh supply "proposal_deposit_data" span in
      let deposit_k = fresh supply "proposal_deposit_k" span in
      constr_tagged supply span ~label:"script-info"
        ~from_data:script_info_var ~tag:P.ScriptInfo.proposing_tag
        ~reject_message:proposing_purpose_reject ~fields_var:si_fields
        (exact_list supply span ~label:"ProposingScript"
           ~from_var:si_fields ~expected:2
           (list_field supply span ~label:"ProposingScript"
              ~from_var:si_fields ~index:P.ScriptInfo.Proposing.index_idx
              ~field_var:index_data
              (Builder.letcont sp index_drop_k [ index_drop ]
                 (list_field supply span ~label:"ProposingScript"
                    ~from_var:si_fields
                    ~index:P.ScriptInfo.Proposing.procedure_idx
                    ~field_var:procedure_data_var
                    (constr_tagged supply span ~label:"proposal-procedure"
                       ~from_data:procedure_data_var ~tag:0
                       ~reject_message:proposal_procedure_reject
                       ~fields_var:procedure_fields
                       (exact_list supply span ~label:"proposal-procedure"
                          ~from_var:procedure_fields ~expected:3
                          (list_field supply span
                             ~label:"proposal-procedure"
                             ~from_var:procedure_fields ~index:0
                             ~field_var:deposit_data
                             (Builder.letcont sp deposit_k [ deposit_var ]
                                payload_decode
                                (when_data_kind supply span
                                   ~label:"proposal-procedure"
                                   ~cell:deposit_data ~want:3
                                   ~reject:proposal_procedure_reject
                                   (Builder.prim sp C.PUnIData
                                      [ v sp deposit_data ]
                                      deposit_k)))))))
                 (when_data_kind supply span ~label:"ProposingScript"
                    ~cell:index_data ~want:3 ~reject:proposing_purpose_reject
                    (Builder.prim sp C.PUnIData [ v sp index_data ]
                       index_drop_k)))))

let backend_config version =
  let config = Config.default () in
  {
    config with
    language_id = "adabasic";
    language_version = version;
    compiler_version = "adabasic-" ^ version;
    deterministic_seed = "adabasic-" ^ version;
    emit_source_map = true;
    residual_mode = Some Artifacts.Residual;
  }

let lower_with ?requested_optimization ~output_file ~filename ~source (contract : Core.contract)
    (validator : Core.validator) (record : Core.record_declaration)
    (family : family) legs accept_span =
  let span = validator.Core.span in
  let sp = sp_of span in
  let supply = { next = 0; locations = [] } in
  let context_var = "ctx" in
  let redeemer_var = fresh supply "redeemer" span in
  let script_info_var = fresh supply "script_info" span in
  let payload_fields_var = fresh supply "payload_fields" span in
  let accept =
    Builder.halt (sp_of accept_span) (Builder.unit (sp_of accept_span))
  in
  let gate_purpose, purpose_reject, kernel_purpose, version =
    match family with
    | `Certifying ->
        ( Gate.Certifying,
          cert_purpose_reject,
          Cabol_kernel.Script_context.Certifying,
          "checked-core-governance-certifying" )
    | `Voting ->
        ( Gate.Voting,
          voting_purpose_reject,
          Cabol_kernel.Script_context.Voting,
          "checked-core-governance-voting" )
    | `Proposing ->
        ( Gate.Proposing,
          proposing_purpose_reject,
          Cabol_kernel.Script_context.Proposing,
          "checked-core-governance-proposing" )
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
    payload_and_legs supply span ~family ~script_info_var ~redeemer_var
      ~payload_fields_var ~field_count:(List.length record.Core.fields)
      ~fields:record.Core.fields ~binders ~resolved ~accept
  in
  let body =
    Gate.gate_term ~sp ~context_var ~reject:purpose_reject ~purpose:gate_purpose
      ~body:
        (decode_script_context supply span ~context_var ~redeemer_var
           ~script_info_var body)
  in
  let program =
    Builder.program ~name:contract.Core.name ~params:[ context_var ] ~body ()
  in
  let locations = List.rev supply.locations in
  let explicit =
    {
      Input.loc_map = locations;
      use_locs = locations;
      use_site_names = List.map fst locations;
      output_file;
    }
  in
  let program, locs =
    Runtime.Cps_spans.attach_program
      ~program_loc:(Runtime.Cps_spans.loc_of_span span) ~explicit ~filename
      ~source program
  in
  let input =
    {
      Input.program;
      source_files = [ { path = filename; content = Some source } ];
      field_strategy = Input.No_fields;
      language_id = "adabasic";
      language_version = version;
      purpose = Some kernel_purpose;
      source_map_locs = Some locs;
    }
  in
  Ok (Compile.compile_from_cps ?requested_optimization (backend_config version) input)

(* ------------------------------------------------------------------ *)
(* Recognition                                                          *)

let lower ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5 __p6 =
  lower_with ~output_file ~filename ~source __p1 __p2 __p3 __p4 __p5 __p6

let is_governance_expression (expression : Core.expr) : family option =
  match (strip expression).Core.node with
  | Core.Cert_at_index _ | Core.Cert_credential_is _ -> Some `Certifying
  | Core.Voter_is_committee | Core.Voter_is_drep | Core.Voter_is_stake_pool
  | Core.Voter_credential_is _ ->
      Some `Voting
  | Core.Proposal_deposit_at_least _ | Core.Proposal_action_is _ ->
      Some `Proposing
  | _ -> None

(* [Require leg]* then ACCEPT; anything else in the body declines. A mixed
   family (a certifying body with a voting leg) declines — the pinned body
   states one purpose's own legs. *)
let rec family_legs (family : family) acc statements =
  match statements with
  | [] -> None
  | [ { Core.node = Core.Accept; span; _ } ] -> Some (List.rev acc, span)
  | { Core.node = Core.Require expression; _ } :: rest -> (
      match is_governance_expression expression with
      | Some leg_family when leg_family = family ->
          family_legs family (expression :: acc) rest
      | _ -> None)
  | _ -> None

(* The payload body: exactly [WITH PAYLOAD AS <record>] (the checked path
   binds the name PAYLOAD), optionally carrying legs before ACCEPT. *)
let payload_body (validator : Core.validator) =
  match validator.Core.body with
  | [ { Core.node = Core.With_as (path, Core.Record reference, body); _ } ] -> (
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

(** Lane 99 r2 item 3 (q2 b5-CERTIFYING/VOTING/PROPOSING), r5 N1: the
    boundary admission for check==compile. [Ok ()] when the full chain
    would compile the validator; [Error error] with the exact refusal
    triple otherwise — but only for bodies this route would see
    (CERTIFYING/VOTING/PROPOSING CONTEXT, no parameters); anything else
    is [Ok ()] (not ours to judge). The route refuses every payload-free
    body, so for those the chain's verdict is the CLI general_fallback's:
    the admission admits exactly what the fallback lowers and refuses the
    route triple otherwise — including a payload-free body of only the
    purpose's own legs, which the general route declines, and
    non-REQUIRE shapes like IF over those legs. The bare ACCEPT stays
    admitted (the core GEN-7 gate owns and compiles it). WITH-payload
    bodies are admitted when their legs match (the route lowers them;
    later lowering failures keep today's check behavior). *)

let admission_for_check (contract : Core.contract)
    (validator : Core.validator) : (unit, Syntax.error) result =
  match validator.Core.purpose with
  | Some (Core.Certifying | Core.Voting | Core.Proposing)
    when validator.Core.context <> None && validator.Core.parameters = [] -> (
      let family, family_name, leg_names =
        match validator.Core.purpose with
        | Some Core.Certifying -> (`Certifying, "CERTIFYING", "CERT_*")
        | Some Core.Voting -> (`Voting, "VOTING", "VOTER_*")
        | _ -> (`Proposing, "PROPOSING", "PROPOSAL_*")
      in
      let validator =
        Basic_core_residual.inline_validator contract.functions validator
      in
      let refuse message =
        Error (mk_error validator.Core.span malformed_core message)
      in
      let refuse_body () =
        refuse
          (Printf.sprintf
             "a %s CONTEXT validator decodes its policy payload with WITH \
              PAYLOAD AS <record> and states %s REQUIRE legs before ACCEPT"
             family_name leg_names)
      in
      match validator.Core.body with
      | [ { Core.node = Core.Accept; _ } ] -> Ok ()
      | _ -> (
          match payload_body validator with
          | None ->
              (* Lane 99 r5 N1: the route refuses every payload-free body,
                 so the CLI general_fallback decides — admit exactly what
                 the fallback lowers (payload-free REQUIRE+ACCEPT bodies
                 and non-REQUIRE shapes the general route owns); anything
                 else keeps the route's triple, so check refuses exactly
                 what compile refuses, with the same code and span. *)
              if Basic_general_cps.admits_for_check contract validator
              then Ok ()
              else refuse_body ()
          | Some (_, inner) -> (
              match family_legs family [] inner with
              | None | Some ([], _) ->
                  refuse
                    (Printf.sprintf
                       "a %s CONTEXT payload body states only %s REQUIRE legs \
                        before ACCEPT" family_name leg_names)
              | Some _ -> Ok ())))
  | _ -> Ok ()

let try_compile_with ?requested_optimization ~output_file ~filename ~source (contract : Core.contract)
    (validator : Core.validator) =
  match (validator.Core.purpose, validator.Core.context) with
  | (Some (Core.Certifying | Core.Voting | Core.Proposing), Some _) -> (
      let family, family_name, leg_names =
        match validator.Core.purpose with
        | Some Core.Certifying -> (`Certifying, "CERTIFYING", "CERT_*")
        | Some Core.Voting -> (`Voting, "VOTING", "VOTER_*")
        | _ -> (`Proposing, "PROPOSING", "PROPOSAL_*")
      in
      (* FUNCTION-mediated operands resolve after the shared unfold. *)
      let validator =
        Basic_core_residual.inline_validator contract.functions validator
      in
      let refuse message =
        Lowering_error (mk_error validator.Core.span malformed_core message)
      in
      let refuse_body () =
        refuse
          (Printf.sprintf
             "a %s CONTEXT validator decodes its policy payload with WITH \
              PAYLOAD AS <record> and states %s REQUIRE legs before ACCEPT"
             family_name leg_names)
      in
      match payload_body validator with
      | None -> refuse_body ()
      | Some (reference, inner) -> (
          match family_legs family [] inner with
          | None ->
              refuse
                (Printf.sprintf
                   "a %s CONTEXT payload body states only %s REQUIRE legs \
                    before ACCEPT" family_name leg_names)
          | Some ([], _accept_span) ->
              (* A payload decode with no legs would accept on a proven
                 shape with no stated policy — never a silent accept. *)
              refuse
                (Printf.sprintf
                   "a %s CONTEXT payload body states only %s REQUIRE legs \
                    before ACCEPT" family_name leg_names)
          | Some (legs, accept_span) -> (
              match find_record contract reference with
              | Some record -> (
                  match
                    lower_with ?requested_optimization ~output_file ~filename ~source contract validator
                      record family legs accept_span
                  with
                  | Ok outcome -> Compiled outcome
                  | Error error -> Lowering_error error)
              | None ->
                  refuse
                    (Printf.sprintf "unknown payload record %S"
                       reference.Core.name))))
  | _ -> Not_applicable
let try_compile ~output_file ~filename ~source __p1 __p2 =
  try_compile_with ~output_file ~filename ~source __p1 __p2

