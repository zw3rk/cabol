(* Residual-closure 2026-10-05 stage R3 wave 2 lane XA: the governance
   boundaries (WO-R3-XA). Value-level tests through the real compiler — no
   structural smoke:

   - parse-positive: the canonical parse route accepts the purpose lines
     [CERTIFYING CONTEXT Ctx], [VOTING CONTEXT Ctx], [PROPOSING CONTEXT
     Ctx] (mirroring SPENDING/MINTING/REWARDING CONTEXT; the pre-lane
     ABAS-E2280 "never by analogy" DON'Ts are superseded by these
     sanctions) and the payload decode [WITH PAYLOAD AS <record>]; the
     parse tree carries the right purpose with the named context.
   - semantic: compile_source → reference CEK over concrete V3
     ScriptContext fixtures. Each purpose's policy view is its ScriptInfo
     payload — CertifyingScript Constr 3 [Integer index, TxCert],
     VotingScript Constr 4 [Voter], ProposingScript Constr 5 [Integer
     deposit, ProposalProcedure] — read from the transaction context only
     (FAM-2, no identity operand); the policy payload rides the redeemer
     (the purpose-shared payload position). The tests drive the accept and
     reject sides of the eight governance legs, the well-formed "no"
     shapes (pool-registration certificates, stake-pool voters), the
     runtime non-negative deposit guard, and the wrong-purpose rejections
     (a Spending or malformed ScriptInfo rejects — fail closed before any
     policy leg runs).
   - located diagnostics: exact error code + parser position (1-based
     line/column) for wrong arity (ABAS-E2293..E2298), wrong operand types
     (credentials ABAS-E2273, bounds ABAS-E2257, negative literals
     ABAS-E2261), unknown PROPOSAL_ACTION_IS kind words (ABAS-E2299), the
     reserved FUNCTION-name collisions, the dangling purpose line
     (ABAS-E2101 naming all six sanctioned spellings), and the route's
     fail-closed refusals (a governance CONTEXT body that is not
     [WITH PAYLOAD AS <record>] over that purpose's own legs —
     ABAS-XA-CORE).
   - recorded posture guards: the datum-module DIM under a CERTIFYING
     CONTEXT line keeps the located ABAS-E2279 refusal (datum is a
     spending concept — the lane MA posture extended to the three
     governance purposes).
   - additive-only guards: GEN-7 purpose-gated empty ACCEPT on the three
     purposes keeps its exact route both structural and with a CONTEXT
     prefix (owned by Basic_core_residual — never claimed by this lane);
     WITH PAYLOAD under SPENDING keeps the pre-lane WITH refusal; the
     format round-trip re-parses with the same purpose and context. *)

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

let cred_bytes = String.make 28 'C'
let other_bytes = String.make 28 'D'
let policy_hash = String.make 28 'G'

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)

(* Line map of the two-field single-leg skeleton:
   1 CONTRACT  2 TARGET  3-6 payload record  7 VALIDATOR
   8 the purpose line  9 WITH PAYLOAD AS <record>
   10 the REQUIRE leg  11 ACCEPT  12 END WITH  13 END VALIDATOR
   14 END CONTRACT.  A REQUIRE leg starts at column 9 (8 spaces), so the
   callee starts at column 17 (1-based parser columns). *)
let source_lines ~purpose ~record ~fields legs =
  String.concat "\n"
    ([ "CONTRACT XaGov";
       "TARGET PlutusV3";
       "TYPE " ^ record ^ " AS RECORD" ]
    @ List.map (fun field -> "  " ^ field) fields
    @ [ "END TYPE";
        "VALIDATOR Gov";
        "    " ^ purpose ^ " CONTEXT Ctx";
        "    WITH PAYLOAD AS " ^ record ]
    @ List.map (fun leg -> "        REQUIRE " ^ leg) legs
    @ [ "        ACCEPT";
        "    END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ])

let cert_source leg =
  source_lines ~purpose:"CERTIFYING" ~record:"CertPayload"
    ~fields:[ "At AS Integer"; "Who AS Credential" ]
    [ leg ]

let vote_source leg =
  source_lines ~purpose:"VOTING" ~record:"VotePayload"
    ~fields:[ "Who AS Credential" ] [ leg ]

let propose_source leg =
  source_lines ~purpose:"PROPOSING" ~record:"ProposalPayload"
    ~fields:[ "Bound AS Integer"; "Who AS Credential" ]
    [ leg ]

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

(* ------------------------------------------------------------------ *)
(* Concrete ScriptContext Data (Conway-exact shapes)                   *)

let d_b s = U.B (Bytes.of_string s)
let d_i n = U.I (Z.of_int n)
let d_constr tag fields = U.Constr (Z.of_int tag, fields)

let credential pkh = d_constr 0 [ d_b pkh ]
let script_credential sh = d_constr 1 [ d_b sh ]

(* TxCert (Conway — the PlutusLedgerApi/V3/Data/Contexts.hs declaration
   order, which is what ToData tags follow): RegStaking 0
   [Credential; Maybe Lovelace], UnRegStaking 1 [Credential; Maybe
   Lovelace], DelegStaking 2 [Credential; Delegatee], RegDeleg 3
   [Credential; Delegatee; Lovelace], RegDRep 4 [DRepCredential;
   Lovelace], UpdateDRep 5 [DRepCredential], UnRegDRep 6
   [DRepCredential; Lovelace], PoolRegister 7 [PubKeyHash; PubKeyHash],
   PoolRetire 8 [PubKeyHash; Integer], AuthHotCommittee 9 [Cold; Hot],
   ResignColdCommittee 10 [Cold]. Credential-carrying (field 0 is a
   Credential): 0-6, 9, 10; the pool kinds: 7, 8. (The R3-XA fix round
   replaced the round-1 inverted stand-in table.) *)
let d_maybe_nothing = d_constr 1 []  (* Maybe Lovelace = Nothing *)
let tx_cert_reg_staking cred = d_constr 0 [ cred; d_maybe_nothing ]
let tx_cert_un_reg_staking cred = d_constr 1 [ cred; d_maybe_nothing ]
let tx_cert_reg_drep cred deposit = d_constr 4 [ cred; d_i deposit ]
let tx_cert_pool_register pkh vfr = d_constr 7 [ d_b pkh; d_b vfr ]
let tx_cert_pool_retire pkh epochs = d_constr 8 [ d_b pkh; d_i epochs ]
let tx_cert_resign_cold cold = d_constr 10 [ cold ]

(* Voter (Conway): CommitteeVoter 0 [Credential], DRepVoter 1 [Credential],
   StakePoolVoter 2 [PubKeyHash]. *)
let voter_committee cred = d_constr 0 [ cred ]
let voter_drep cred = d_constr 1 [ cred ]
let voter_stake_pool kh = d_constr 2 [ d_b kh ]

(* GovernanceAction (Conway): ParameterChange 0, HardForkInitiation 1,
   TreasuryWithdrawals 2, NoConfidence 3, UpdateCommittee 4,
   NewConstitution 5, InfoAction 6. *)
let action_treasury_withdrawals =
  d_constr 2 [ U.Map []; d_b policy_hash ]

let action_info = d_constr 6 []

(* ProposalProcedure = Constr 0 [deposit; returnAddress; action]. *)
let proposal_procedure ~deposit ~addr ~action =
  d_constr 0 [ d_i deposit; addr; action ]

let certifying_script_info ~index cert =
  d_constr P.ScriptInfo.certifying_tag [ d_i index; cert ]

let voting_script_info voter = d_constr P.ScriptInfo.voting_tag [ voter ]

(* ProposingScript = Constr 5 [Integer index, ProposalProcedure]: the
   Integer is the 0-based proposal index, never the deposit (lane 99
   r27 B1). *)
let proposing_script_info ~index procedure =
  d_constr P.ScriptInfo.proposing_tag [ d_i index; procedure ]

let spending_script_info d =
  d_constr P.ScriptInfo.spending_tag
    [ d_constr 0 [ d_b "xa-tx"; d_i 0 ]; d_constr 0 [ d ] ]

let base_context =
  Sc.to_script_context_data ~signatories:[] ~validity_lower:0
    (Sc.Spending
       { tx_id = "xa-tx";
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

let with_redeemer payload ctx = with_field 1 payload ctx
let with_script_info info ctx = with_field 2 info ctx

(* The payload record rides the redeemer as Constr 0 in declaration
   order. *)
let payload_2 a b = d_constr 0 [ a; b ]
let payload_1 a = d_constr 0 [ a ]

let cert_ctx ~index ~cert ~who ~at () =
  base_context |> with_redeemer (payload_2 (d_i at) (credential who))
  |> with_script_info (certifying_script_info ~index cert)

let vote_ctx voter ~who () =
  base_context |> with_redeemer (payload_1 (credential who))
  |> with_script_info (voting_script_info voter)

let propose_ctx ~index ~procedure ~bound ~who () =
  base_context
  |> with_redeemer (payload_2 (d_i bound) (credential who))
  |> with_script_info (proposing_script_info ~index procedure)

(* ------------------------------------------------------------------ *)
(* Compile + evaluate                                                  *)

let diagnostic_text outcome =
  String.concat "; "
    (List.map Diagnostic.to_string outcome.Compile.diagnostics)

let compile_artifacts ~label src =
  let outcome = Canonical.compile_source ~filename:"xa_gov.abas" src in
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.Compile.diagnostics) ->
      arts
  | _ ->
      assert_failure
        (label ^ ": expected compile artifacts; diags=[" ^ diagnostic_text outcome ^ "]")

let compile_error ~label src =
  let outcome = Canonical.compile_source ~filename:"xa_gov.abas" src in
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
    let buffer = Buffer.create 128 in
    let formatter = Stdlib.Format.formatter_of_buffer buffer in
    Eval.pp_outcome formatter outcome;
    Stdlib.Format.pp_print_flush formatter ();
    assert_failure (label ^ ": got " ^ Buffer.contents buffer)

let assert_reject ~label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  if not (Eval.is_failure outcome) then
    assert_failure (label ^ ": expected reject, got success")
  else
    match outcome with
    | Eval.Failure m -> assert_bool (label ^ ": reject message") (m <> "")
    | _ -> ()

(* A reject via the policy's own Error term: the reference CEK surfaces a
   named well-formed "no" as the bare "error term" failure, while a
   builtin machine fault carries its own text (the round-1 PoolRegister
   walked its PubKeyHash into the credential decode and faulted
   "unConstrData: expected Constr Data"). An exact match proves the pool
   kinds take the policy's named refusal path, never a machine fault. *)
let assert_reject_policy_error ~label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  if not (Eval.is_failure outcome) then
    assert_failure (label ^ ": expected reject, got success")
  else
    match outcome with
    | Eval.Failure m ->
        assert_equal
          ~msg:(label ^ ": policy Error term (not a machine fault)")
          "error term" m
    | _ -> assert_failure (label ^ ": expected a failure message")

let assert_code_and_position ~label ~code ~line ~column (d, text) =
  assert_bool
    (Printf.sprintf "%s: expected code %s, got [%s]" label code text)
    (contains ~needle:code text);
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
(* Parse/check-positive (WO-R3-XA DoD (a))                             *)

let test_parse_positive _ =
  let cases =
    [ (cert_source "CERT_AT_INDEX(At)", Some Ast.Certifying);
      (vote_source "VOTER_IS_COMMITTEE()", Some Ast.Voting);
      (propose_source "PROPOSAL_DEPOSIT_AT_LEAST(Bound)", Some Ast.Proposing) ]
  in
  List.iter
    (fun (src, expected_purpose) ->
      match Parser.parse ~filename:"xa_gov.abas" src with
      | Error error ->
          assert_failure
            ("parse rejected the governance boundary: "
           ^ Syntax.error_to_string error)
      | Ok program -> (
          match program.validators with
          | [ validator ] -> (
              if validator.Ast.purpose <> expected_purpose then
                assert_failure "the purpose line lost its purpose"
              else
                match validator.Ast.context with
                | Some ctx ->
                    assert_equal ~printer:(fun s -> s) "Ctx" ctx.spelling
                | None -> assert_failure "expected the CONTEXT name")
          | _ -> assert_failure "expected exactly one validator"))
    cases

let test_compile_positive_route _ =
  List.iter
    (fun (label, src) ->
      let arts = compile_artifacts ~label src in
      assert_bool (label ^ ": expected a non-empty UPLC artifact")
        (String.length arts.Arts.uplc_text > 0))
    [ ("CERT_AT_INDEX", cert_source "CERT_AT_INDEX(At)");
      ("CERT_CREDENTIAL_IS", cert_source "CERT_CREDENTIAL_IS(Who)");
      ("VOTER_IS_COMMITTEE()", vote_source "VOTER_IS_COMMITTEE()");
      ("VOTER_IS_DREP()", vote_source "VOTER_IS_DREP()");
      ("VOTER_IS_STAKE_POOL()", vote_source "VOTER_IS_STAKE_POOL()");
      ("VOTER_CREDENTIAL_IS", vote_source "VOTER_CREDENTIAL_IS(Who)");
      ("PROPOSAL_DEPOSIT_AT_LEAST", propose_source "PROPOSAL_DEPOSIT_AT_LEAST(Bound)");
      ("PROPOSAL_ACTION_IS", propose_source "PROPOSAL_ACTION_IS(TREASURY_WITHDRAWALS)") ];
  (* Composed policy: two legs of one family in one body (one route). *)
  let arts =
    compile_artifacts ~label:"composed"
      (source_lines ~purpose:"PROPOSING" ~record:"ProposalPayload"
         ~fields:[ "Bound AS Integer"; "Who AS Credential" ]
         [ "PROPOSAL_ACTION_IS(INFO)";
           "PROPOSAL_DEPOSIT_AT_LEAST(Bound)" ])
  in
  assert_bool "composed: expected a non-empty UPLC artifact"
    (String.length arts.Arts.uplc_text > 0)

(* ------------------------------------------------------------------ *)
(* Semantics: CERT_AT_INDEX / CERT_CREDENTIAL_IS                       *)

let test_cert_at_index_semantics _ =
  let arts =
    compile_artifacts ~label:"cert-index" (cert_source "CERT_AT_INDEX(At)")
  in
  (* The ScriptInfo Integer index equals the payload field. *)
  assert_accept ~label:"cert-index 2 = 2" arts
    (cert_ctx ~index:2 ~cert:(tx_cert_reg_staking (credential cred_bytes))
       ~who:cred_bytes ~at:2 ());
  (* Equality is exact: a different index rejects. *)
  assert_reject ~label:"cert-index 1 <> 2" arts
    (cert_ctx ~index:1 ~cert:(tx_cert_reg_staking (credential cred_bytes))
       ~who:cred_bytes ~at:2 ());
  (* A negative field operand is a well-formed "no" (equality has no
     trivially-true trap). *)
  assert_reject ~label:"cert-index negative field" arts
    (cert_ctx ~index:0 ~cert:(tx_cert_reg_staking (credential cred_bytes))
       ~who:cred_bytes ~at:(-1) ());
  (* Literal index operands. *)
  let zero = compile_artifacts ~label:"cert-index-0" (cert_source "CERT_AT_INDEX(0)") in
  assert_accept ~label:"cert-index literal 0" zero
    (cert_ctx ~index:0 ~cert:(tx_cert_reg_staking (credential cred_bytes))
       ~who:cred_bytes ~at:9 ());
  assert_reject ~label:"cert-index literal 0 vs 1" zero
    (cert_ctx ~index:1 ~cert:(tx_cert_reg_staking (credential cred_bytes))
       ~who:cred_bytes ~at:9 ())

let test_cert_credential_is_semantics _ =
  let arts =
    compile_artifacts ~label:"cert-cred" (cert_source "CERT_CREDENTIAL_IS(Who)")
  in
  (* A REAL RegStaking certificate (tag 0, Maybe Lovelace = Nothing)
     whose Credential equals the payload field accepts — the flagship
     credential-carrying kind (mislabeled "pool" and rejected at round
     1; corrected in the R3-XA fix round). *)
  assert_accept ~label:"cert-cred reg staking" arts
    (cert_ctx ~index:0
       ~cert:(tx_cert_reg_staking (credential cred_bytes))
       ~who:cred_bytes ~at:0 ());
  (* UnRegStaking (tag 1) reads its Credential the same way. *)
  assert_accept ~label:"cert-cred un-reg staking" arts
    (cert_ctx ~index:0
       ~cert:(tx_cert_un_reg_staking (credential cred_bytes))
       ~who:cred_bytes ~at:0 ());
  (* The RegDRep kind (tag 4) reads its Credential the same way. *)
  assert_accept ~label:"cert-cred reg drep" arts
    (cert_ctx ~index:0 ~cert:(tx_cert_reg_drep (credential cred_bytes) 500)
       ~who:cred_bytes ~at:0 ());
  (* A Script credential (tag 1) carries the same payload shape. *)
  assert_accept ~label:"cert-cred script credential" arts
    (cert_ctx ~index:0
       ~cert:(tx_cert_reg_staking (script_credential cred_bytes))
       ~who:cred_bytes ~at:0 ());
  (* ResignColdCommittee (tag 10) is credential-carrying: its Cold
     credential matches (classified as unknown at round 1). *)
  assert_accept ~label:"cert-cred resign cold committee" arts
    (cert_ctx ~index:0 ~cert:(tx_cert_resign_cold (credential cred_bytes))
       ~who:cred_bytes ~at:0 ());
  (* Different credential bytes reject. *)
  assert_reject ~label:"cert-cred wrong bytes" arts
    (cert_ctx ~index:0
       ~cert:(tx_cert_reg_staking (credential other_bytes))
       ~who:cred_bytes ~at:0 ());
  (* PoolRegister (tag 7) carries no Credential: the named well-formed
     "no" — never a machine fault on the PubKeyHash (the round-1 fault
     the fix round closed). *)
  assert_reject_policy_error ~label:"cert-cred pool registration" arts
    (cert_ctx ~index:0
       ~cert:(tx_cert_pool_register cred_bytes other_bytes)
       ~who:cred_bytes ~at:0 ());
  (* PoolRetire (tag 8): the same named "no". *)
  assert_reject_policy_error ~label:"cert-cred pool retire" arts
    (cert_ctx ~index:0
       ~cert:(tx_cert_pool_retire cred_bytes 42)
       ~who:cred_bytes ~at:0 ());
  (* An unknown cert tag (past ResignColdCommittee 10) fails closed. *)
  assert_reject ~label:"cert-cred unknown tag" arts
    (cert_ctx ~index:0 ~cert:(d_constr 11 [ credential cred_bytes ])
       ~who:cred_bytes ~at:0 ());
  (* A negative cert tag fails closed (the lane X-R F4 membership test). *)
  assert_reject ~label:"cert-cred negative tag" arts
    (cert_ctx ~index:0 ~cert:(d_constr (-1) [ credential cred_bytes ])
       ~who:cred_bytes ~at:0 ())

(* ------------------------------------------------------------------ *)
(* Semantics: the voter role probes and VOTER_CREDENTIAL_IS            *)

let test_voter_role_semantics _ =
  let committee =
    compile_artifacts ~label:"voter-committee" (vote_source "VOTER_IS_COMMITTEE()")
  in
  assert_accept ~label:"committee voter is committee" committee
    (vote_ctx (voter_committee (credential cred_bytes)) ~who:cred_bytes ());
  assert_reject ~label:"drep voter is not committee" committee
    (vote_ctx (voter_drep (credential cred_bytes)) ~who:cred_bytes ());
  assert_reject ~label:"pool voter is not committee" committee
    (vote_ctx (voter_stake_pool cred_bytes) ~who:cred_bytes ());
  let drep = compile_artifacts ~label:"voter-drep" (vote_source "VOTER_IS_DREP()") in
  assert_accept ~label:"drep voter is drep" drep
    (vote_ctx (voter_drep (credential cred_bytes)) ~who:cred_bytes ());
  assert_reject ~label:"committee voter is not drep" drep
    (vote_ctx (voter_committee (credential cred_bytes)) ~who:cred_bytes ());
  let pool =
    compile_artifacts ~label:"voter-pool" (vote_source "VOTER_IS_STAKE_POOL()")
  in
  assert_accept ~label:"pool voter is stake pool" pool
    (vote_ctx (voter_stake_pool cred_bytes) ~who:cred_bytes ());
  assert_reject ~label:"drep voter is not stake pool" pool
    (vote_ctx (voter_drep (credential cred_bytes)) ~who:cred_bytes ())

let test_voter_credential_is_semantics _ =
  let arts =
    compile_artifacts ~label:"voter-cred" (vote_source "VOTER_CREDENTIAL_IS(Who)")
  in
  (* A committee voter whose Credential equals the payload field accepts. *)
  assert_accept ~label:"voter-cred committee" arts
    (vote_ctx (voter_committee (credential cred_bytes)) ~who:cred_bytes ());
  (* A DRep voter with the same Credential shape accepts. *)
  assert_accept ~label:"voter-cred drep" arts
    (vote_ctx (voter_drep (credential cred_bytes)) ~who:cred_bytes ());
  (* A Script credential (tag 1) carries the same payload shape. *)
  assert_accept ~label:"voter-cred script credential" arts
    (vote_ctx (voter_drep (script_credential cred_bytes)) ~who:cred_bytes ());
  (* Different bytes reject. *)
  assert_reject ~label:"voter-cred wrong bytes" arts
    (vote_ctx (voter_committee (credential other_bytes)) ~who:cred_bytes ());
  (* A stake-pool voter carries no Credential: a well-formed "no". *)
  assert_reject ~label:"voter-cred stake pool" arts
    (vote_ctx (voter_stake_pool cred_bytes) ~who:cred_bytes ())

(* ------------------------------------------------------------------ *)
(* Semantics: PROPOSAL_DEPOSIT_AT_LEAST / PROPOSAL_ACTION_IS           *)

let test_proposal_deposit_semantics _ =
  let arts =
    compile_artifacts ~label:"deposit"
      (propose_source "PROPOSAL_DEPOSIT_AT_LEAST(Bound)")
  in
  (* The compared deposit is ProposalProcedure field 0 (lane 99 r27 B1);
     the ScriptInfo Integer is the proposal index and never the deposit:
     index 7 with a zero deposit rejects even against bound 5. *)
  let ctx ~index ~deposit ~bound =
    propose_ctx ~index
      ~procedure:
        (proposal_procedure ~deposit ~addr:(credential other_bytes)
           ~action:action_info)
      ~bound ~who:other_bytes ()
  in
  assert_accept ~label:"deposit 100 >= 5" arts
    (ctx ~index:0 ~deposit:100 ~bound:5);
  assert_accept ~label:"deposit 100 >= 100" arts
    (ctx ~index:0 ~deposit:100 ~bound:100);
  assert_accept ~label:"deposit 100 >= 5 at index 7" arts
    (ctx ~index:7 ~deposit:100 ~bound:5);
  assert_reject ~label:"deposit 4 < 5" arts (ctx ~index:0 ~deposit:4 ~bound:5);
  assert_reject ~label:"deposit 0 at index 7" arts
    (ctx ~index:7 ~deposit:0 ~bound:5);
  assert_reject ~label:"deposit 0 at index 0" arts
    (ctx ~index:0 ~deposit:0 ~bound:5);
  (* A payload-field bound carries the runtime non-negative guard: a
     negative bound makes >= trivially true and rejects. *)
  assert_reject ~label:"deposit negative field bound" arts
    (ctx ~index:0 ~deposit:100 ~bound:(-3));
  (* Literal bounds. *)
  let literal =
    compile_artifacts ~label:"deposit-500"
      (propose_source "PROPOSAL_DEPOSIT_AT_LEAST(500)")
  in
  assert_accept ~label:"deposit literal 500 met" literal
    (ctx ~index:0 ~deposit:2_000_000 ~bound:9);
  assert_reject ~label:"deposit literal 500 below" literal
    (ctx ~index:0 ~deposit:499 ~bound:9)

let test_proposal_action_semantics _ =
  let treasury_procedure =
    proposal_procedure ~deposit:100 ~addr:(credential other_bytes)
      ~action:action_treasury_withdrawals
  in
  let info_procedure =
    proposal_procedure ~deposit:100 ~addr:(credential other_bytes)
      ~action:action_info
  in
  let treasury =
    compile_artifacts ~label:"action-treasury"
      (propose_source "PROPOSAL_ACTION_IS(TREASURY_WITHDRAWALS)")
  in
  assert_accept ~label:"treasury action is treasury" treasury
    (propose_ctx ~index:0 ~procedure:treasury_procedure ~bound:0
       ~who:other_bytes ());
  assert_reject ~label:"info action is not treasury" treasury
    (propose_ctx ~index:0 ~procedure:info_procedure ~bound:0
       ~who:other_bytes ());
  let info =
    compile_artifacts ~label:"action-info" (propose_source "PROPOSAL_ACTION_IS(INFO)")
  in
  assert_accept ~label:"info action is info" info
    (propose_ctx ~index:0 ~procedure:info_procedure ~bound:0
       ~who:other_bytes ());
  assert_reject ~label:"treasury action is not info" info
    (propose_ctx ~index:0 ~procedure:treasury_procedure ~bound:0
       ~who:other_bytes ());
  (* A malformed ProposalProcedure (wrong constructor tag) fails closed. *)
  assert_reject ~label:"action malformed procedure" treasury
    (propose_ctx ~index:0
       ~procedure:(d_constr 2 [ d_i 100; credential other_bytes; action_info ])
       ~bound:0 ~who:other_bytes ());
  (* A governance action of an unknown kind fails closed. *)
  let unknown_action_procedure =
    proposal_procedure ~deposit:100 ~addr:(credential other_bytes)
      ~action:(d_constr 9 [])
  in
  assert_reject ~label:"action unknown kind" treasury
    (propose_ctx ~index:0 ~procedure:unknown_action_procedure ~bound:0
       ~who:other_bytes ())

(* ------------------------------------------------------------------ *)
(* Fail-closed boundaries (WO-R3-XA constraint 2)                      *)

let test_wrong_purpose_rejects_located _ =
  let arts =
    compile_artifacts ~label:"wrong-purpose"
      (source_lines ~purpose:"CERTIFYING" ~record:"CertPayload"
         ~fields:[ "At AS Integer"; "Who AS Credential" ]
         [ "CERT_AT_INDEX(At)"; "CERT_CREDENTIAL_IS(Who)" ])
  in
  let payload = payload_2 (d_i 0) (credential cred_bytes) in
  (* The S-02 purpose gate dominates the body: a SPENDING program under the
     CERTIFYING context line rejects before any policy leg runs. *)
  let spending_ctx =
    base_context |> with_redeemer payload
    |> with_script_info
         (spending_script_info (credential cred_bytes))
  in
  assert_reject ~label:"spending script info under certifying validator" arts
    spending_ctx;
  (* A malformed ScriptInfo tag rejects. *)
  let malformed_ctx =
    cert_ctx ~index:0 ~cert:(tx_cert_reg_staking (credential cred_bytes))
      ~who:cred_bytes ~at:0 ()
    |> with_script_info (d_constr 7 [ d_i 0; tx_cert_reg_staking (credential cred_bytes) ])
  in
  assert_reject ~label:"malformed script info tag" arts malformed_ctx;
  (* A wrong-arity CertifyingScript (one field) rejects. *)
  let wrong_arity_ctx =
    cert_ctx ~index:0 ~cert:(tx_cert_reg_staking (credential cred_bytes))
      ~who:cred_bytes ~at:0 ()
    |> with_script_info
         (d_constr P.ScriptInfo.certifying_tag [ d_i 0 ])
  in
  assert_reject ~label:"certifying script info wrong arity" arts wrong_arity_ctx;
  (* A non-integer certificate index errors on the explicit kind test
     (lane 48r2 S4) — fail closed, never a machine fault. *)
  let bad_index_ctx =
    cert_ctx ~index:0 ~cert:(tx_cert_reg_staking (credential cred_bytes))
      ~who:cred_bytes ~at:0 ()
    |> with_script_info
         (d_constr P.ScriptInfo.certifying_tag
            [ credential cred_bytes;
              tx_cert_reg_staking (credential cred_bytes) ])
  in
  assert_reject_policy_error ~label:"malformed certificate index" arts
    bad_index_ctx;
  (* A zero-field CertifyingScript errors on the exact-arity shape check. *)
  let zero_field_ctx =
    cert_ctx ~index:0 ~cert:(tx_cert_reg_staking (credential cred_bytes))
      ~who:cred_bytes ~at:0 ()
    |> with_script_info (d_constr P.ScriptInfo.certifying_tag [])
  in
  assert_reject_policy_error ~label:"certifying script info zero fields" arts
    zero_field_ctx

let test_malformed_voting_script_info _ =
  let arts =
    compile_artifacts ~label:"voting-malformed"
      (vote_source "VOTER_IS_COMMITTEE()")
  in
  (* A non-constr Voter errors on the explicit kind test (lane 48r2 S4)
     — fail closed, never a machine fault. *)
  assert_reject_policy_error ~label:"voter not a constr" arts
    (vote_ctx (d_i 5) ~who:cred_bytes ());
  (* An unknown Voter tag fails closed. *)
  assert_reject ~label:"voter unknown tag" arts
    (vote_ctx (d_constr 9 [ credential cred_bytes ]) ~who:cred_bytes ());
  (* A zero-field VotingScript errors on the exact-arity shape check. *)
  assert_reject_policy_error ~label:"voting script info zero fields" arts
    (base_context
     |> with_redeemer (payload_1 (credential cred_bytes))
     |> with_script_info (d_constr P.ScriptInfo.voting_tag []))

let test_malformed_proposing_script_info _ =
  let arts =
    compile_artifacts ~label:"proposing-malformed"
      (propose_source "PROPOSAL_DEPOSIT_AT_LEAST(Bound)")
  in
  (* A non-integer procedure deposit errors on the explicit kind test
     (lane 48r2 S4) — fail closed, never a machine fault. *)
  assert_reject_policy_error ~label:"deposit not an integer" arts
    (base_context
     |> with_redeemer (payload_2 (d_i 0) (credential other_bytes))
     |> with_script_info
          (d_constr P.ScriptInfo.proposing_tag
             [ d_i 0;
               d_constr 0
                 [ credential cred_bytes;
                   credential other_bytes;
                   action_info ] ]));
  (* The ScriptInfo index is unread by every leg but kind-tested
     (lane 99 r29 B1): a non-integer index errors — fail closed, error
     term — per the 2026-11-09 ruling, even with a valid procedure. *)
  assert_reject_policy_error ~label:"bytes proposing index" arts
    (base_context
     |> with_redeemer (payload_2 (d_i 0) (credential other_bytes))
     |> with_script_info
          (d_constr P.ScriptInfo.proposing_tag
             [ d_b "x";
               proposal_procedure ~deposit:0
                 ~addr:(credential other_bytes) ~action:action_info ]));
  assert_reject_policy_error ~label:"constr proposing index" arts
    (base_context
     |> with_redeemer (payload_2 (d_i 0) (credential other_bytes))
     |> with_script_info
          (d_constr P.ScriptInfo.proposing_tag
             [ d_constr 0 [];
               proposal_procedure ~deposit:0
                 ~addr:(credential other_bytes) ~action:action_info ]));
  (* The procedure is exactly Constr 0 [deposit; returnAddr; action]
     (lane 99 r29 N1): a short procedure errors — fail closed. *)
  assert_reject_policy_error ~label:"short proposal procedure" arts
    (base_context
     |> with_redeemer (payload_2 (d_i 0) (credential other_bytes))
     |> with_script_info
          (d_constr P.ScriptInfo.proposing_tag
             [ d_i 0; d_constr 0 [ d_i 0; credential other_bytes ] ]));
  (* A zero-field ProposingScript errors on the exact-arity shape check. *)
  assert_reject_policy_error ~label:"proposing script info zero fields" arts
    (base_context
     |> with_redeemer (payload_2 (d_i 0) (credential other_bytes))
     |> with_script_info (d_constr P.ScriptInfo.proposing_tag []));
  (* A wrong-arity ProposingScript (one field) rejects. *)
  assert_reject ~label:"proposing script info wrong arity" arts
    (base_context
     |> with_redeemer (payload_2 (d_i 0) (credential other_bytes))
     |> with_script_info
          (d_constr P.ScriptInfo.proposing_tag
             [ d_i 100 ]))

let test_payload_fail_closed _ =
  let arts =
    compile_artifacts ~label:"payload"
      (cert_source "CERT_AT_INDEX(At)")
  in
  (* A non-constr payload errors on the explicit kind test
     (lane 48r2 S4) — fail closed, never a machine fault. *)
  assert_reject_policy_error ~label:"payload not a constr" arts
    (cert_ctx ~index:0 ~cert:(tx_cert_reg_staking (credential cred_bytes))
       ~who:cred_bytes ~at:0 ()
     |> with_redeemer (d_i 5));
  (* A wrong field count errors on the null-proven shape check. *)
  assert_reject_policy_error ~label:"payload wrong field count" arts
    (cert_ctx ~index:0 ~cert:(tx_cert_reg_staking (credential cred_bytes))
       ~who:cred_bytes ~at:0 ()
     |> with_redeemer (payload_1 (d_i 0)))

(* ------------------------------------------------------------------ *)
(* Located diagnostics (WO-R3-XA DoD (b))                              *)

(* Parse-position pins: the purpose line is physical line 8 in these
   sources; the purpose token starts at column 5 (four-space indent). The
   pre-lane E2280 refusals are superseded by the sanctions (the CERT/
   VOTER/PROPOSAL purpose words parse — pinned parse-positive above); the
   still-located refusal on this line is the dangling shape, naming all
   six sanctioned spellings. *)
let test_parse_diagnostics _ =
  let dangling_src =
    String.concat "\n"
      [ "CONTRACT XaGov"; "TARGET PlutusV3"; "TYPE CertPayload AS RECORD";
        "  At AS Integer"; "  Who AS Credential"; "END TYPE";
        "VALIDATOR Gov"; "    CERTIFYING CONTEXT"; "    ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let dangling = parse_error ~filename:"xa.abas" dangling_src in
  assert_equal ~msg:"dangling purpose line: code" "ABAS-E2101" dangling.code;
  assert_equal ~msg:"dangling purpose line: line" 8 dangling.span.start.line;
  assert_equal ~msg:"dangling purpose line: column" 5
    dangling.span.start.column;
  List.iter
    (fun spelling ->
      assert_bool
        (Printf.sprintf "dangling purpose line names %s: %s" spelling
           dangling.message)
        (contains ~needle:(spelling ^ " CONTEXT") dangling.message))
    [ "SPENDING"; "MINTING"; "CERTIFYING"; "REWARDING"; "VOTING";
      "PROPOSING" ]

(* Check-position pins (through the compile route, which reports check
   errors as located Typing diagnostics). The REQUIRE leg is physical line
   10; the "        REQUIRE " prefix is 16 characters, so a callee starts
   at column 17 (1-based parser columns). Arity errors locate at the call;
   operand-type errors at the operand. *)
let test_check_diagnostics _ =
  let at ~code ?(line = 10) ?(column = 17) src = (code, src, line, column) in
  List.iter
    (fun (code, src, line, column) ->
      assert_code_and_position
        ~label:(Printf.sprintf "%s at %d:%d" code line column)
        ~code ~line ~column
        (compile_error ~label:code src))
    [ at ~code:"ABAS-E2293" (cert_source "CERT_AT_INDEX()");
      at ~code:"ABAS-E2293" (cert_source "CERT_AT_INDEX(At, Who)");
      at ~code:"ABAS-E2294" (cert_source "CERT_CREDENTIAL_IS()");
      at ~code:"ABAS-E2294" (cert_source "CERT_CREDENTIAL_IS(Who, At)");
      at ~code:"ABAS-E2295" ~line:9 (vote_source "VOTER_IS_COMMITTEE(Who)");
      at ~code:"ABAS-E2295" ~line:9 (vote_source "VOTER_IS_DREP(Who)");
      at ~code:"ABAS-E2295" ~line:9 (vote_source "VOTER_IS_STAKE_POOL(Who)");
      at ~code:"ABAS-E2296" ~line:9 (vote_source "VOTER_CREDENTIAL_IS()");
      at ~code:"ABAS-E2297" (propose_source "PROPOSAL_DEPOSIT_AT_LEAST()");
      at ~code:"ABAS-E2298" (propose_source "PROPOSAL_ACTION_IS()");
      (* Operand types reuse the register rows the laws mirror. *)
      at ~code:"ABAS-E2257" ~column:31 (cert_source "CERT_AT_INDEX(Who)");
      at ~code:"ABAS-E2273" ~column:36 (cert_source "CERT_CREDENTIAL_IS(At)");
      at ~code:"ABAS-E2257" ~column:43
        (propose_source "PROPOSAL_DEPOSIT_AT_LEAST(Who)");
      at ~code:"ABAS-E2261" ~column:43
        (propose_source "PROPOSAL_DEPOSIT_AT_LEAST(-1)");
      at ~code:"ABAS-E2261" ~column:31 (cert_source "CERT_AT_INDEX(-2)");
      (* Unknown kind words get their own row. *)
      at ~code:"ABAS-E2299" ~column:36
        (propose_source "PROPOSAL_ACTION_IS(NONSENSE)");
      at ~code:"ABAS-E2299" ~column:36
        (propose_source "PROPOSAL_ACTION_IS(Who)") ];
  (* Unknown record type at the payload WITH. *)
  let unknown_src =
    String.concat "\n"
      [ "CONTRACT XaGov"; "TARGET PlutusV3"; "VALIDATOR Gov";
        "    CERTIFYING CONTEXT Ctx"; "    WITH PAYLOAD AS NoSuch";
        "        REQUIRE CERT_AT_INDEX(0)"; "        ACCEPT";
        "    END WITH"; "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let unknown = check_error ~filename:"xa.abas" unknown_src in
  assert_bool
    ("unknown payload record names the type: " ^ unknown.message)
    (contains ~needle:"NoSuch" unknown.message)

(* Reserved FUNCTION names collide with the intrinsics (the X-R/MA law). *)
let test_function_name_collision _ =
  let collision_src =
    String.concat "\n"
      [ "CONTRACT XaGov"; "TARGET PlutusV3";
        "TYPE CertPayload AS RECORD";
        "  At AS Integer";
        "  Who AS Credential";
        "END TYPE";
        "FUNCTION CERT_AT_INDEX(x AS Integer) AS Boolean";
        "  RETURN TRUE";
        "END FUNCTION";
        "VALIDATOR Gov";
        "    CERTIFYING CONTEXT Ctx";
        "    WITH PAYLOAD AS CertPayload";
        "        REQUIRE CERT_AT_INDEX(At)";
        "        ACCEPT";
        "    END WITH";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let (_, text) = compile_error ~label:"collision" collision_src in
  assert_bool
    ("FUNCTION collision names the reserved intrinsic: " ^ text)
    (contains ~needle:"reserved for CERT_AT_INDEX" text)

(* The route's fail-closed refusals: a governance CONTEXT body that does
   not decode WITH PAYLOAD AS <record> over that purpose's own legs gets a
   located ABAS-XA-CORE diagnostic naming the shape (never a silent
   accept). EP-ADABASIC M1: a mixed family is a purpose-specific read under
   the wrong named purpose, so the checker refuses it (ABAS-E2312) before
   the route runs. That pin flipped on purpose. *)
let test_route_refusals_located _ =
  (* A mixed family (a voting leg in a certifying body) refuses. *)
  let mixed_src =
    source_lines ~purpose:"CERTIFYING" ~record:"CertPayload"
      ~fields:[ "At AS Integer"; "Who AS Credential" ]
      [ "CERT_AT_INDEX(At)"; "VOTER_IS_COMMITTEE()" ]
  in
  assert_code_and_position ~label:"mixed family" ~code:"ABAS-E2312"
    ~line:11 ~column:17
    (compile_error ~label:"mixed family" mixed_src);
  (* A payload body with no legs at all (ACCEPT-only) refuses the same
     way. *)
  let empty_src =
    source_lines ~purpose:"VOTING" ~record:"VotePayload"
      ~fields:[ "Who AS Credential" ] []
  in
  assert_code_and_position ~label:"payload without legs" ~code:"ABAS-XA-CORE"
    ~line:6 ~column:1
    (compile_error ~label:"payload without legs" empty_src);
  (* A non-payload body (an enrolled-style REQUIRE under the purpose line)
     refuses: the payload decode is the sanctioned shape. *)
  let non_payload_src =
    String.concat "\n"
      [ "CONTRACT XaGov"; "TARGET PlutusV3"; "VALIDATOR Gov";
        "    PROPOSING CONTEXT Ctx";
        "        REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()"; "        ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  assert_code_and_position ~label:"non-payload body" ~code:"ABAS-XA-CORE"
    ~line:3 ~column:1
    (compile_error ~label:"non-payload body" non_payload_src)

(* The governance-context datum gate (the lane MA posture extended): a
   datum-module DIM under a CERTIFYING CONTEXT line is refused — the
   sanctioned datum form is SPENDING-only (datum is a spending concept).
   EP-ADABASIC M1: the refusal moved from the ABAS-E2279 shape gate to the
   ABAS-E2312 purpose table. This pin flipped on purpose. *)
let test_datum_dim_refused_under_governance _ =
  let dim_src =
    String.concat "\n"
      [ "CONTRACT XaDim"; "TARGET PlutusV3"; "USES VestingDatumV1";
        "VALIDATOR Gov";
        "    CERTIFYING CONTEXT Ctx";
        "    DIM ClaimDatum AS VestingDatum = Ctx.Datum";
        "    ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let (diagnostic, text) =
    compile_error ~label:"DIM under certifying" dim_src in
  assert_bool
    ("DIM under certifying names ABAS-E2312: " ^ text)
    (contains ~needle:"ABAS-E2312" text);
  assert_bool
    ("DIM under certifying names the SPENDING-only sanctioned form: " ^ text)
    (contains ~needle:"SPENDING purpose" text);
  match diagnostic.Diagnostic.primary with
  | None ->
      assert_failure "DIM under certifying: expected a located diagnostic"
  | Some loc ->
      assert_equal ~msg:"DIM under certifying: line" ~printer:string_of_int 6
        loc.Diagnostic.line_start

(* ------------------------------------------------------------------ *)
(* Additive-only guards                                                *)

(* GEN-7 purpose-gated empty ACCEPT keeps its exact route on all three
   purposes — structural (no CONTEXT) and with a CONTEXT prefix. Both are
   owned by Basic_core_residual before this lane's route and must not be
   claimed or refused by it. *)
let test_gen7_empty_accept_unchanged _ =
  List.iter
    (fun (purpose, kernel_purpose) ->
      let structural =
        String.concat "\n"
          [ "CONTRACT AnyGov"; "TARGET Cardano.PlutusV3";
            "VALIDATOR Main " ^ purpose; "ACCEPT"; "END VALIDATOR";
            "END CONTRACT"; "" ]
      in
      let arts = compile_artifacts ~label:(purpose ^ " structural ACCEPT") structural in
      let ctx =
        base_context
        |> with_script_info
             (match kernel_purpose with
              | `Certifying ->
                  certifying_script_info ~index:0
                    (tx_cert_reg_staking (credential cred_bytes))
              | `Voting -> voting_script_info (voter_committee (credential cred_bytes))
              | `Proposing ->
                  proposing_script_info ~index:0
                    (proposal_procedure ~deposit:0
                       ~addr:(credential other_bytes) ~action:action_info))
      in
      assert_accept ~label:(purpose ^ " structural ACCEPT gates") arts ctx;
      let with_context =
        String.concat "\n"
          [ "CONTRACT AnyGovCtx"; "TARGET Cardano.PlutusV3";
            "VALIDATOR Main " ^ purpose;
            "CONTEXT Ctx AS SCRIPTCONTEXT"; "ACCEPT"; "END VALIDATOR";
            "END CONTRACT"; "" ]
      in
      let arts_ctx =
        compile_artifacts ~label:(purpose ^ " CONTEXT ACCEPT") with_context
      in
      assert_accept ~label:(purpose ^ " CONTEXT ACCEPT gates") arts_ctx ctx)
    [ ("CERTIFYING", `Certifying); ("VOTING", `Voting);
      ("PROPOSING", `Proposing) ]

(* WITH PAYLOAD under a non-governance validator keeps the pre-lane WITH
   refusal (byte-identical law). *)
let test_payload_refused_outside_governance _ =
  let spending_src =
    String.concat "\n"
      [ "CONTRACT XaGov"; "TARGET PlutusV3"; "TYPE CertPayload AS RECORD";
        "  At AS Integer"; "END TYPE"; "VALIDATOR Claim SPENDING";
        "    CONTEXT Ctx AS SCRIPTCONTEXT"; "    WITH PAYLOAD AS CertPayload";
        "        REQUIRE CERT_AT_INDEX(0)"; "        ACCEPT";
        "    END WITH"; "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let error = check_error ~filename:"xa.abas" spending_src in
  assert_equal ~msg:"WITH PAYLOAD under SPENDING: code" "ABAS-E-NARROW"
    error.code;
  assert_bool
    ("WITH PAYLOAD under SPENDING keeps the pre-lane message: "
     ^ error.message)
    (contains ~needle:"must narrow DATUM or" error.message)

(* Format round-trip: the governance programs render and re-parse with the
   same purpose and context. *)
let test_format_round_trip _ =
  let src = cert_source "CERT_AT_INDEX(At)" in
  match Parser.parse ~filename:"xa_gov.abas" src with
  | Error error ->
      assert_failure ("round trip parse failed: " ^ Syntax.error_to_string error)
  | Ok program ->
      let formatted = Format.format program in
      assert_bool
        ("format renders the payload WITH: " ^ formatted)
        (contains ~needle:"WITH PAYLOAD AS CertPayload" formatted);
      match Parser.parse ~filename:"xa_gov.abas" formatted with
      | Error error ->
          assert_failure
            ("reparse failed: " ^ Syntax.error_to_string error)
      | Ok reparsed -> (
          match reparsed.validators with
          | [ validator ] -> (
              if validator.Ast.purpose <> Some Ast.Certifying then
                assert_failure "reparse lost the Certifying purpose"
              else
                match validator.Ast.context with
                | Some ctx ->
                    assert_equal ~printer:(fun s -> s) "Ctx" ctx.spelling
                | None -> assert_failure "reparse lost the context name")
          | _ -> assert_failure "reparse lost the validator")

(* ------------------------------------------------------------------ *)

let suite =
  "lane XA adabasic: the governance boundaries"
  >::: [
         "parse positive" >:: test_parse_positive;
         "compile positive route" >:: test_compile_positive_route;
         "CERT_AT_INDEX semantics" >:: test_cert_at_index_semantics;
         "CERT_CREDENTIAL_IS semantics" >:: test_cert_credential_is_semantics;
         "voter role semantics" >:: test_voter_role_semantics;
         "VOTER_CREDENTIAL_IS semantics" >:: test_voter_credential_is_semantics;
         "PROPOSAL_DEPOSIT_AT_LEAST semantics" >::
         test_proposal_deposit_semantics;
         "PROPOSAL_ACTION_IS semantics" >:: test_proposal_action_semantics;
         "wrong purpose rejects located" >:: test_wrong_purpose_rejects_located;
         "malformed voting script info" >:: test_malformed_voting_script_info;
         "malformed proposing script info" >::
         test_malformed_proposing_script_info;
         "payload fail closed" >:: test_payload_fail_closed;
         "parse diagnostics" >:: test_parse_diagnostics;
         "check diagnostics" >:: test_check_diagnostics;
         "function name collision" >:: test_function_name_collision;
         "route refusals located" >:: test_route_refusals_located;
         "datum DIM refused under governance" >::
         test_datum_dim_refused_under_governance;
         "GEN-7 empty ACCEPT unchanged" >:: test_gen7_empty_accept_unchanged;
         "WITH PAYLOAD refused outside governance" >::
         test_payload_refused_outside_governance;
         "format round trip" >:: test_format_round_trip;
       ]

let () = run_test_tt_main suite
