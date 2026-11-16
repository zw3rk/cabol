(* XP lane (residual-closure 2026-10-05, R3 wave 2) — the pascard
   governance boundary tests.

   Value-level, per COMMON-LAWS: each new governance guard
   (CertKindIs / CertCredIs / VoterKindIs / VoterCredIs /
   ProposalActionIs / ProposalDepositAtLeast) is compiled through the
   shipped public canonical route ([Canonical_v2.compile_source]) and
   evaluated on concrete Plutus V3 ScriptContext fixtures — the
   purpose's own ScriptInfo shape for the accepts, and the wrong-purpose
   cases both at compile time (the PASC-P5-E013 gate, declared AND
   default) and at evaluation time (a foreign-purpose fixture fed to a
   residual must reject through the runtime S-02 gate). Also pins: the
   one-boundary-per-program law (a mixed cert/voter program refuses
   located), the flat-body law (case dispatch refuses), the operand law
   (a datum expected-key refuses), the located unknown-kind refusal
   (E005), the deposit non-negative law (E009), FAM-2 (the guards read
   the subject from the context — an unread index never moves the
   verdict), and additivity (the GEN-7 empty [purpose certifying]
   accept keeps its teaching-route residual; the shell-4 era route and
   the value route still compile). *)

open OUnit2

module B = Cabol_pascard.Surface_bridge
module CV2 = Cabol_pascard.Canonical_v2
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Diag = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Fix = Cabol_kernel.Sc_fixture

let filename = "test-xp.pascard"

(* 56 hex chars = 28 bytes (the quoted key-hash literal law, PAS-08). *)
let hex56 c = String.make 56 c
let key_hex = hex56 '1'

(* The matching fixture payload bytes: 28 bytes of 0x11 / 0x22. *)
let key_bytes = Bytes.of_string (String.init 28 (fun _ -> Char.chr 0x11))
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

(* FAM-1 retirement (lane 88 r9): an older-route shell retires at the
   public route with located 1:1 [PASC-SURFACE-RETIRED] naming
   [route_label] and the locked form, and no artifact. *)
let assert_public_retired ~msg ~route_label src =
  let out = Pascard.compile_source src in
  assert_bool (msg ^ ": retired source produces no artifact")
    (Option.is_none out.Cabol_backend.Compile.artifacts);
  assert_bool (msg ^ ": retired source reports an error")
    (Diag.has_error out.Cabol_backend.Compile.diagnostics);
  match
    List.find_opt
      (fun (d : Diag.t) -> d.Diag.code = "PASC-SURFACE-RETIRED")
      out.Cabol_backend.Compile.diagnostics
  with
  | None -> assert_failure (msg ^ ": missing PASC-SURFACE-RETIRED")
  | Some d -> (
      (match d.Diag.primary with
      | None -> assert_failure (msg ^ ": retire diagnostic unlocated")
      | Some loc ->
          assert_equal ~msg:(msg ^ ": retire line") 1 loc.Diag.line_start;
          assert_equal ~msg:(msg ^ ": retire column") 1 loc.Diag.col_start);
      assert_bool (msg ^ ": names " ^ route_label)
        (let text = d.Diag.message in
         let n = String.length route_label and m = String.length text in
         let rec go i =
           if i + n > m then false
           else if String.sub text i n = route_label then true
           else go (i + 1)
         in
         go 0);
      assert_bool (msg ^ ": names the locked form")
        (let text = d.Diag.message in
         let needle = "locked surface" in
         let n = String.length needle and m = String.length text in
         let rec go i =
           if i + n > m then false
           else if String.sub text i n = needle then true
           else go (i + 1)
         in
         go 0))

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

(* ------------------------------------------------------------------ *)
(* Concrete V3 ScriptContext fixtures (the test_gen7 surgery: the      *)
(* purpose's ScriptInfo replaces the spending one at field 2).         *)
(* ------------------------------------------------------------------ *)

let pubkey_cred bytes = U.Constr (Z.zero, [ U.B bytes ])
let script_cred bytes = U.Constr (Z.one, [ U.B bytes ])

let base_ctx () =
  Fix.to_script_context_data ~signatories:[] ~validity_lower:0
    (Fix.Spending
       {
         tx_id = "xp-governance";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = "ben";
       })

let with_script_info (script_info : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext Constr"

(** CertifyingScript = Constr 3 [Integer cert_index, TxCert]. The index is
    caller-chosen so the FAM-2 pin can move it under a passing guard. *)
let cert_ctx ?(index = 0) (cert : U.data) () : U.data =
  with_script_info
    (U.Constr (Z.of_int 3, [ U.I (Z.of_int index); cert ]))
    (base_ctx ())

(** VotingScript = Constr 4 [Voter]. *)
let voter_ctx (voter : U.data) () : U.data =
  with_script_info (U.Constr (Z.of_int 4, [ voter ])) (base_ctx ())

(** ProposingScript = Constr 5 [Integer proposal_index, ProposalProcedure];
    ProposalProcedure = Constr 0 [deposit; returnAddr; govAction]. *)
let propose_ctx ?(index = 0) (proc : U.data) () : U.data =
  with_script_info
    (U.Constr (Z.of_int 5, [ U.I (Z.of_int index); proc ]))
    (base_ctx ())

(* TxCert fixtures: DelegStaking (Constr 2) [Credential, DRep];
   RegStaking (Constr 0) [Credential, Maybe Lovelace]; PoolRegister
   (Constr 7) [PubKeyHash, PubKeyHash] — the raw-payload head encoding. *)
let drep_abstain = U.Constr (Z.of_int 1, [])

let cert_deleg_staking ~(cred : U.data) =
  U.Constr (Z.of_int 2, [ cred; drep_abstain ])

let cert_reg_staking ~(cred : U.data) =
  U.Constr (Z.zero, [ cred; U.Constr (Z.one, []) ])

let cert_pool_register ~(pkh : bytes) =
  U.Constr (Z.of_int 7, [ U.B pkh; U.B (Bytes.of_string "vrf") ])

(* Voter fixtures: CommitteeVoter (Constr 0) [HotCommitteeCredential];
   DRepVoter (Constr 1) [DRepCredential]; StakePoolVoter (Constr 2)
   [PubKeyHash] — the raw-payload head encoding. *)
let voter_committee ~(cred : U.data) = U.Constr (Z.zero, [ cred ])
let voter_drep ~(cred : U.data) = U.Constr (Z.of_int 1, [ cred ])
let voter_stake_pool ~(pkh : bytes) = U.Constr (Z.of_int 2, [ U.B pkh ])

(* ProposalProcedure fixture with the caller's deposit and action. *)
let proposal_proc ~(deposit : int) (gov_action : U.data) =
  U.Constr
    ( Z.zero,
      [ U.I (Z.of_int deposit); pubkey_cred key_bytes; gov_action ] )

let action_treasury_withdrawals =
  U.Constr (Z.of_int 2, [ U.Map []; U.Constr (Z.one, []) ])

let action_info = U.Constr (Z.of_int 6, [])

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let shell ~purpose body =
  Printf.sprintf
    {|program GovGate;
params Context
purpose %s;
begin
%s
  accept
end.
|}
    purpose body

let cert_kind_is kind =
  shell ~purpose:"certifying"
    (Printf.sprintf "  require Context.CertKindIs(%s);" kind)

let cert_cred_is operand =
  shell ~purpose:"certifying"
    (Printf.sprintf "  require Context.CertCredIs(%s);" operand)

let cert_cred_is_const =
  Printf.sprintf
    {|program GovGate;
params Context
purpose certifying;
const target: PaymentKeyHash = "%s";
begin
  require Context.CertCredIs(target);
  accept
end.
|}
    key_hex

let voter_kind_is kind =
  shell ~purpose:"voting"
    (Printf.sprintf "  require Context.VoterKindIs(%s);" kind)

let voter_cred_is operand =
  shell ~purpose:"voting"
    (Printf.sprintf "  require Context.VoterCredIs(%s);" operand)

let proposal_action_is kind =
  shell ~purpose:"proposing"
    (Printf.sprintf "  require Context.ProposalActionIs(%s);" kind)

let proposal_deposit_at_least n =
  shell ~purpose:"proposing"
    (Printf.sprintf "  require Context.ProposalDepositAtLeast(%d);" n)

let cert_composite =
  Printf.sprintf
    {|program GovGate;
params Context
purpose certifying;
const target: PaymentKeyHash = "%s";
begin
  require Context.CertKindIs(DelegStaking);
  require Context.CertCredIs(target);
  accept
end.
|}
    key_hex

(* ------------------------------------------------------------------ *)
(* 1-2. CertKindIs / CertCredIs — value-level accept/reject.           *)
(* ------------------------------------------------------------------ *)

let test_cert_kind_is _ =
  let arts = compile_ok ~msg:"CertKindIs" (cert_kind_is "DelegStaking") in
  (* A DelegStaking certificate (Constr 2): accept. *)
  assert_unit ~msg:"DelegStaking certificate matches"
    (eval arts
       (cert_ctx (cert_deleg_staking ~cred:(pubkey_cred key_bytes)) ()));
  (* A RegStaking certificate (Constr 0): the kind leg rejects. *)
  assert_failure_outcome ~msg:"RegStaking certificate rejects the DelegStaking leg"
    (eval arts (cert_ctx (cert_reg_staking ~cred:(pubkey_cred key_bytes)) ()));
  (* A malformed certificate (raw bytes, not a Constr) errors the builtin:
     fail closed. *)
  assert_failure_outcome ~msg:"malformed certificate rejects"
    (eval arts (cert_ctx (U.B (Bytes.of_string "junk")) ()));
  (* Another sanctioned kind name resolves to its own tag. *)
  let reg_arts = compile_ok ~msg:"CertKindIs(RegStaking)" (cert_kind_is "RegStaking") in
  assert_unit ~msg:"RegStaking certificate matches the RegStaking leg"
    (eval reg_arts (cert_ctx (cert_reg_staking ~cred:(pubkey_cred key_bytes)) ()));
  assert_failure_outcome ~msg:"DelegStaking certificate rejects the RegStaking leg"
    (eval reg_arts
       (cert_ctx (cert_deleg_staking ~cred:(pubkey_cred key_bytes)) ()))

let test_cert_cred_is _ =
  let arts =
    compile_ok ~msg:"CertCredIs(lit)"
      (cert_cred_is ("\"" ^ key_hex ^ "\""))
  in
  (* PubKey credential carrying the target payload: accept. *)
  assert_unit ~msg:"pubkey-credential certificate matches"
    (eval arts
       (cert_ctx (cert_deleg_staking ~cred:(pubkey_cred key_bytes)) ()));
  (* A different payload: reject. *)
  assert_failure_outcome ~msg:"other payload rejects"
    (eval arts
       (cert_ctx (cert_deleg_staking ~cred:(pubkey_cred other_bytes)) ()));
  (* A Script credential with the SAME payload: accept — the equality is
     on the payload bytes, not the credential variant. *)
  assert_unit ~msg:"script credential with same payload matches"
    (eval arts
       (cert_ctx (cert_deleg_staking ~cred:(script_cred key_bytes)) ()));
  (* A raw pool pubkey head (PoolRegister, Constr 7): the third ledger
     encoding matches too. *)
  assert_unit ~msg:"raw pool pubkey matches"
    (eval arts (cert_ctx (cert_pool_register ~pkh:key_bytes) ()));
  assert_failure_outcome ~msg:"raw pool pubkey with other bytes rejects"
    (eval arts (cert_ctx (cert_pool_register ~pkh:other_bytes) ()));
  (* A non-key head (Integer) matches no encoding: reject. *)
  assert_failure_outcome ~msg:"integer head rejects"
    (eval arts
       (cert_ctx
          (U.Constr (Z.of_int 2, [ U.I (Z.of_int 7); drep_abstain ]))
          ()))

let test_cert_cred_is_const_and_fam2 _ =
  let arts = compile_ok ~msg:"CertCredIs(const)" cert_cred_is_const in
  assert_unit ~msg:"const target matches"
    (eval arts
       (cert_ctx (cert_reg_staking ~cred:(pubkey_cred key_bytes)) ()));
  assert_failure_outcome ~msg:"const target vs other credential rejects"
    (eval arts
       (cert_ctx (cert_reg_staking ~cred:(pubkey_cred other_bytes)) ()));
  (* FAM-2: the subject is read from the context — the certificate index
     the guard never states cannot move the verdict. *)
  assert_unit ~msg:"unread cert index cannot move the verdict"
    (eval arts
       (cert_ctx ~index:9 (cert_reg_staking ~cred:(pubkey_cred key_bytes)) ()))

let test_cert_composite _ =
  let arts = compile_ok ~msg:"cert composite" cert_composite in
  assert_unit ~msg:"composite accepts the matching fixture"
    (eval arts
       (cert_ctx (cert_deleg_staking ~cred:(pubkey_cred key_bytes)) ()));
  assert_failure_outcome ~msg:"composite rejects a RegStaking certificate"
    (eval arts (cert_ctx (cert_reg_staking ~cred:(pubkey_cred key_bytes)) ()));
  assert_failure_outcome ~msg:"composite rejects a foreign key"
    (eval arts
       (cert_ctx (cert_deleg_staking ~cred:(pubkey_cred other_bytes)) ()))

(* ------------------------------------------------------------------ *)
(* 3-4. VoterKindIs / VoterCredIs — value-level accept/reject.         *)
(* ------------------------------------------------------------------ *)

let test_voter_kind_is _ =
  let arts = compile_ok ~msg:"VoterKindIs" (voter_kind_is "Committee") in
  assert_unit ~msg:"CommitteeVoter matches"
    (eval arts
       (voter_ctx (voter_committee ~cred:(pubkey_cred key_bytes)) ()));
  assert_failure_outcome ~msg:"DRepVoter rejects the Committee leg"
    (eval arts (voter_ctx (voter_drep ~cred:(pubkey_cred key_bytes)) ()));
  assert_failure_outcome ~msg:"malformed voter rejects"
    (eval arts (voter_ctx (U.B (Bytes.of_string "junk")) ()));
  let pool_arts =
    compile_ok ~msg:"VoterKindIs(StakePool)" (voter_kind_is "StakePool")
  in
  assert_unit ~msg:"StakePoolVoter matches the StakePool leg"
    (eval pool_arts (voter_ctx (voter_stake_pool ~pkh:key_bytes) ()));
  assert_failure_outcome ~msg:"CommitteeVoter rejects the StakePool leg"
    (eval pool_arts
       (voter_ctx (voter_committee ~cred:(pubkey_cred key_bytes)) ()))

let test_voter_cred_is _ =
  let arts =
    compile_ok ~msg:"VoterCredIs(lit)"
      (voter_cred_is ("\"" ^ key_hex ^ "\""))
  in
  (* Committee hot credential with the target payload: accept. *)
  assert_unit ~msg:"committee hot credential matches"
    (eval arts
       (voter_ctx (voter_committee ~cred:(pubkey_cred key_bytes)) ()));
  (* A DRep voter credential with the same payload: accept (payload law). *)
  assert_unit ~msg:"drep credential with same payload matches"
    (eval arts (voter_ctx (voter_drep ~cred:(script_cred key_bytes)) ()));
  (* A raw stake-pool pubkey: the third encoding matches too. *)
  assert_unit ~msg:"raw stake-pool pubkey matches"
    (eval arts (voter_ctx (voter_stake_pool ~pkh:key_bytes) ()));
  assert_failure_outcome ~msg:"other payload rejects"
    (eval arts
       (voter_ctx (voter_committee ~cred:(pubkey_cred other_bytes)) ()))

(* ------------------------------------------------------------------ *)
(* 5-6. ProposalActionIs / ProposalDepositAtLeast — value level.       *)
(* ------------------------------------------------------------------ *)

let test_proposal_action_is _ =
  let arts =
    compile_ok ~msg:"ProposalActionIs"
      (proposal_action_is "TreasuryWithdrawals")
  in
  assert_unit ~msg:"TreasuryWithdrawals proposal matches"
    (eval arts
       (propose_ctx (proposal_proc ~deposit:1000 action_treasury_withdrawals)
          ()));
  assert_failure_outcome ~msg:"InfoAction proposal rejects"
    (eval arts (propose_ctx (proposal_proc ~deposit:1000 action_info) ()));
  assert_failure_outcome ~msg:"malformed procedure rejects"
    (eval arts (propose_ctx (U.B (Bytes.of_string "junk")) ()));
  let info_arts =
    compile_ok ~msg:"ProposalActionIs(InfoAction)"
      (proposal_action_is "InfoAction")
  in
  assert_unit ~msg:"InfoAction matches the InfoAction leg"
    (eval info_arts (propose_ctx (proposal_proc ~deposit:0 action_info) ()))

let test_proposal_deposit_at_least _ =
  let arts =
    compile_ok ~msg:"ProposalDepositAtLeast" (proposal_deposit_at_least 1000)
  in
  assert_unit ~msg:"deposit exactly at the minimum"
    (eval arts
       (propose_ctx (proposal_proc ~deposit:1000 action_info) ()));
  assert_unit ~msg:"deposit above the minimum"
    (eval arts
       (propose_ctx (proposal_proc ~deposit:2000 action_info) ()));
  assert_failure_outcome ~msg:"deposit below the minimum (999 < 1000)"
    (eval arts
       (propose_ctx (proposal_proc ~deposit:999 action_info) ()));
  assert_failure_outcome ~msg:"non-integer deposit errors the builtin"
    (eval arts
       (propose_ctx
          (U.Constr
             ( Z.zero,
               [ U.B key_bytes; pubkey_cred key_bytes; action_info ] ))
          ()))

(* ------------------------------------------------------------------ *)
(* 7. Wrong purpose — compile-time gate AND runtime gate.              *)
(* ------------------------------------------------------------------ *)

let wrong_purpose_src =
  Printf.sprintf
    {|program GovGate;
params Context
purpose spending;
begin
  require Context.CertKindIs(DelegStaking);
  accept
end.
|}

let no_purpose_src =
  Printf.sprintf
    {|program GovGate;
params Context
begin
  require Context.CertKindIs(DelegStaking);
  accept
end.
|}

let test_wrong_purpose_compile_refusal _ =
  (* A spending-declared program with certifying guards refuses located
     (PASC-P5-E013, at the program span), and produces no artifacts. *)
  let check = CV2.check_source ~filename wrong_purpose_src in
  assert_bool "spending purpose must be refused" (Diag.has_error check);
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
       check);
  (* Cross-boundary declarations refuse too: voting guards under a
     certifying declaration, proposing guards under a voting one. *)
  let check =
    CV2.check_source ~filename
      (shell ~purpose:"certifying" "  require Context.VoterKindIs(Committee);")
  in
  assert_bool
    "voting guards under purpose certifying must be refused"
    (List.exists
       (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E013")
       check);
  let check =
    CV2.check_source ~filename
      (shell ~purpose:"voting"
         "  require Context.ProposalDepositAtLeast(1);")
  in
  assert_bool
    "proposing guards under purpose voting must be refused"
    (List.exists
       (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E013")
       check)

let test_wrong_purpose_runtime_gate _ =
  (* A compiling certifying residual rejects SPENDING and VOTING fixtures
     at evaluation — the S-02 runtime purpose gate. *)
  let arts = compile_ok ~msg:"runtime gate" (cert_kind_is "DelegStaking") in
  assert_failure_outcome ~msg:"spending fixture rejects a certifying residual"
    (eval arts (base_ctx ()));
  assert_failure_outcome ~msg:"voting fixture rejects a certifying residual"
    (eval arts
       (voter_ctx (voter_committee ~cred:(pubkey_cred key_bytes)) ()));
  let vote_arts =
    compile_ok ~msg:"vote runtime gate" (voter_kind_is "Committee")
  in
  assert_failure_outcome ~msg:"certifying fixture rejects a voting residual"
    (eval vote_arts
       (cert_ctx (cert_deleg_staking ~cred:(pubkey_cred key_bytes)) ()));
  let prop_arts =
    compile_ok ~msg:"propose runtime gate"
      (proposal_deposit_at_least 1)
  in
  assert_failure_outcome ~msg:"spending fixture rejects a proposing residual"
    (eval prop_arts (base_ctx ()))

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

let test_mixed_families_refuse _ =
  (* A certifying guard and a voting guard in one program: the
     one-boundary law refuses located at the off-family guard (line 6). *)
  assert_diagnostic ~msg:"mixed cert/voter guards" ~code:"PASC-P5-E025"
    ~line:6
    (Printf.sprintf
       {|program GovGate;
params Context
purpose certifying;
begin
  require Context.CertKindIs(DelegStaking);
  require Context.VoterKindIs(Committee);
  accept
end.
|})

let test_located_diagnostics _ =
  (* Unknown certificate kind: located E005 at the kind identifier. *)
  assert_diagnostic ~msg:"unknown cert kind" ~code:"PASC-P5-E005" ~line:5
    (shell ~purpose:"certifying" "  require Context.CertKindIs(UnDeleg);");
  (* Unknown voter kind. *)
  assert_diagnostic ~msg:"unknown voter kind" ~code:"PASC-P5-E005" ~line:5
    (shell ~purpose:"voting" "  require Context.VoterKindIs(HotCred);");
  (* Unknown governance action kind. *)
  assert_diagnostic ~msg:"unknown action kind" ~code:"PASC-P5-E005" ~line:5
    (shell ~purpose:"proposing"
       "  require Context.ProposalActionIs(Reboot);");
  (* A negative deposit bound: E009 at the bound. *)
  assert_diagnostic ~msg:"negative deposit bound" ~code:"PASC-P5-E009"
    ~line:5
    (shell ~purpose:"proposing"
       "  require Context.ProposalDepositAtLeast(-1);");
  (* A datum expected-key: the governance ScriptInfo carries no spending
     datum — refused located at the require, never a silent default. *)
  assert_diagnostic ~msg:"datum operand refused" ~code:"PASC-P5-E025"
    ~line:8
    {|program GovGate;
params Context
purpose certifying;
type D record
  cred: PaymentKeyHash;
end;
begin
  require Context.CertCredIs(Datum.cred);
  accept
end.
|};
  (* Under case dispatch: flat-body law, located at the require. The case
     itself is well-formed (declared action enum, bare labels) so the
     refusal is the composition law, not a shape error. *)
  assert_diagnostic ~msg:"governance guard under case" ~code:"PASC-P5-E025"
    ~line:8
    {|program GovGate;
params Context
purpose certifying;
type Act = (Claim, Sweep);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.CertKindIs(DelegStaking);
    accept
  end;
  Sweep: begin
    accept
  end
  end
end.
|}

let test_malformed_shapes _ =
  (* CertKindIs with no operand: parse-refused (located). *)
  (match CV2.parse ~filename (shell ~purpose:"certifying" "  require Context.CertKindIs();") with
   | Ok _ -> assert_failure "CertKindIs() must not parse"
   | Error _ -> ());
  (* CertKindIs with a bytes operand: parse-refused. *)
  (match
     CV2.parse ~filename
       (shell ~purpose:"certifying"
          (Printf.sprintf "  require Context.CertKindIs(\"%s\");" key_hex))
   with
   | Ok _ -> assert_failure "CertKindIs(\"…\") must not parse"
   | Error _ -> ());
  (* An unknown dotted member: parse-refused, not a silent accept. *)
  (match
     CV2.parse ~filename
       (shell ~purpose:"certifying" "  require Context.CertIsNotReal(X);")
   with
   | Ok _ -> assert_failure "unknown governance member must not parse"
   | Error _ -> ());
  (* The two-dot spelling of a one-dot form is not the form: the dotted
     context path parse-refuses (fail closed, never a silent accept). *)
  (match
     CV2.parse ~filename
       (shell ~purpose:"certifying" "  require Context.Cert.KindIs(DelegStaking);")
   with
   | Ok _ -> assert_failure "two-dot Cert.KindIs must not parse"
   | Error _ -> ())

(* ------------------------------------------------------------------ *)
(* 9. Additivity pins.                                                 *)
(* ------------------------------------------------------------------ *)

let test_additivity _ =
  (* The GEN-7 empty certifying accept keeps its teaching-route residual:
     matching ScriptInfo accepts, Spending rejects. *)
  let empty =
    {|program AnyCert;
params Context
purpose certifying;
begin
  accept
end.
|}
  in
  parse_ok ~msg:"empty certifying accept parses" empty;
  let arts = compile_ok ~msg:"empty certifying accept compiles" empty in
  assert_unit ~msg:"empty accept takes the matching certifying fixture"
    (eval arts
       (cert_ctx (cert_deleg_staking ~cred:(pubkey_cred key_bytes)) ()));
  assert_failure_outcome ~msg:"empty accept still rejects Spending"
    (eval arts (base_ctx ()));
  (* FAM-1 retirement (lane 88 r9): the route register shell-4
     (era+purpose, minimal) retires at the public route — located 1:1
     [PASC-SURFACE-RETIRED] naming the menhir surface, no artifact. *)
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
  assert_public_retired ~msg:"shell-4 retires"
    ~route_label:"menhir script-record surface is retired" shell4;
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
  assert_failure_outcome
    ~msg:"value probe still rejects on the certifying fixture (purpose gate)"
    (eval arts
       (cert_ctx (cert_deleg_staking ~cred:(pubkey_cred key_bytes)) ()));
  (* FAM-1 retirement (lane 88 r9): the CU-166 / CU-167 clauseless
     placeholder shape retires on the public route — located 1:1
     [PASC-SURFACE-RETIRED] naming the canonical v2 surface, no
     artifact. *)
  assert_public_retired ~msg:"clauseless SignedBy shell retires"
    ~route_label:"canonical v2 surface is retired"
    {|program PlinthPlutarchComparisonCertifyingVo;
params Context
const signatory: PaymentKeyHash = "00000000000000000000000000000000000000000000000000000000";
begin
  require Context.Tx.SignedBy(signatory);
  accept
end.
|}

(* ------------------------------------------------------------------ *)
(* Suite                                                               *)
(* ------------------------------------------------------------------ *)

let suite =
  "xp-gov-boundaries"
  >::: [
         "CertKindIs value-level accept/reject"
         >:: test_cert_kind_is;
         "CertCredIs(literal) value-level accept/reject incl. pool pubkey"
         >:: test_cert_cred_is;
         "CertCredIs(const) + FAM-2 unread-index pin"
         >:: test_cert_cred_is_const_and_fam2;
         "composite certifying guard program"
         >:: test_cert_composite;
         "VoterKindIs value-level accept/reject"
         >:: test_voter_kind_is;
         "VoterCredIs value-level accept/reject incl. pool pubkey"
         >:: test_voter_cred_is;
         "ProposalActionIs value-level accept/reject"
         >:: test_proposal_action_is;
         "ProposalDepositAtLeast bound (boundary 999/1000/2000)"
         >:: test_proposal_deposit_at_least;
         "wrong purpose refuses at compile (declared, default, cross-boundary)"
         >:: test_wrong_purpose_compile_refusal;
         "wrong purpose rejects at evaluation (S-02 runtime gate)"
         >:: test_wrong_purpose_runtime_gate;
         "mixed families refuse located (one boundary per program)"
         >:: test_mixed_families_refuse;
         "located diagnostics for malformed uses"
         >:: test_located_diagnostics;
         "malformed shapes refuse located"
         >:: test_malformed_shapes;
         "additivity: teaching route + shell-4 + value route unchanged"
         >:: test_additivity;
       ]

let () = run_test_tt_main suite
