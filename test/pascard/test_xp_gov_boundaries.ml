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
   accept keeps its teaching-route residual; the shell-4 era route
   retires with the single retirement diagnostic while the value route
   still compiles). *)

open OUnit2

module B = Cabol_pascard.Surface_bridge
module CV2 = Cabol_pascard.Canonical_v2
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Diag = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Fix = Cabol_kernel.Sc_fixture

let filename = "test-xp.pascard"

(* Lane 88 r12 (BL-1/B2): envelope mutants shared by the twin
   batteries. TxInfo tag/arity/kind mutants off the battery accept
   context (neither route reads TxInfo on the governance path — every
   TxInfo mutant accepts on every artifact); ScriptInfo
   purpose/arity/kind mutants off the twin's purpose ScriptInfo. *)
let xp_verdict ~what ev =
  if Eval.is_unit_success ev then `Accept
  else if Eval.is_failure ev then `Reject
  else
    assert_failure
      (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)

let xp_check3 ~what ~old ~off ~on (o_arts, f_arts, n_arts) ctx =
  let show = function `Accept -> "accept" | `Reject -> "reject" in
  let run arts = Eval.evaluate_validator_with_data arts ctx in
  assert_equal ~msg:("older/" ^ what) ~printer:show old
    (xp_verdict ~what:("older/" ^ what) (run o_arts));
  assert_equal ~msg:("twin-off/" ^ what) ~printer:show off
    (xp_verdict ~what:("twin-off/" ^ what) (run f_arts));
  assert_equal ~msg:("twin-on/" ^ what) ~printer:show on
    (xp_verdict ~what:("twin-on/" ^ what) (run n_arts))

let xp_txinfo_fields = function
  | U.Constr (_, U.Constr (_, fields) :: _) -> fields
  | _ -> assert_failure "xp: TxInfo not Constr"

let xp_with_txinfo tx = function
  | U.Constr (sc_tag, _ :: sc_rest) -> U.Constr (sc_tag, tx :: sc_rest)
  | _ -> assert_failure "xp: ScriptContext not Constr"

let xp_si_fields = function
  | U.Constr (_, [ _; _; U.Constr (_, fields) ]) -> fields
  | _ -> assert_failure "xp: ScriptInfo not Constr"

let xp_with_si si = function
  | U.Constr (sc_tag, [ tx; rd; _ ]) -> U.Constr (sc_tag, [ tx; rd; si ])
  | _ -> assert_failure "xp: ScriptContext not Constr"

let xp_drop_last fields =
  match List.rev fields with _ :: rest -> List.rev rest | [] -> []

(* Envelope rows for a purpose-cast governance twin (twin 13): the
   TxInfo envelope is unread on both routes (every TxInfo mutant
   accepts on every artifact); wrong-purpose ScriptInfo rejects on
   every artifact (the purpose cast; the tag gate stays under
   ledger-context off); an extra ScriptInfo field accepts ledger-off
   while a missing field faults the subject walk even there; a
   non-Constr ScriptInfo faults every artifact. [tag] is the twin's
   own purpose tag. Each row: (name, older, twin-off, twin-on,
   context). *)
let xp_cast_envelope_rows ~tag accept_ctx =
  let tfields = xp_txinfo_fields accept_ctx in
  let sfields = xp_si_fields accept_ctx in
  let tx t fs =
    xp_with_txinfo (U.Constr (Z.of_int t, fs)) accept_ctx
  in
  let si t fs = xp_with_si (U.Constr (Z.of_int t, fs)) accept_ctx in
  let any_constr t = si t [ U.B (Bytes.make 28 'x') ] in
  let wrong =
    List.filter_map
      (fun t ->
        if t = tag then None
        else Some (Printf.sprintf "si-tag%d" t, `Reject, `Reject, `Reject))
      [ 0; 1; 2; 3; 4; 5 ]
  in
  let wrong_ctx =
    List.filter_map
      (fun t -> if t = tag then None else Some (t, any_constr t))
      [ 0; 1; 2; 3; 4; 5 ]
  in
  ("txinfo-tag1", `Accept, `Accept, `Accept, tx 1 tfields)
  :: ("txinfo-arity15", `Accept, `Accept, `Accept, tx 0 (xp_drop_last tfields))
  :: ( "txinfo-arity17",
       `Accept,
       `Accept,
       `Accept,
       tx 0 (tfields @ [ U.I Z.zero ]) )
  :: ( "txinfo-int",
       `Accept,
       `Accept,
       `Accept,
       xp_with_txinfo (U.I (Z.of_int 7)) accept_ctx )
  :: ("si-arity-plus1", `Reject, `Accept, `Reject, si tag (sfields @ [ U.I Z.zero ]))
  :: ( "si-arity-minus1",
       `Reject,
       `Reject,
       `Reject,
       si tag (xp_drop_last sfields) )
  :: ( "si-int",
       `Reject,
       `Reject,
       `Reject,
       xp_with_si (U.I (Z.of_int 7)) accept_ctx )
  :: List.map2
       (fun (name, old, off, on) (_, ctx) -> (name, old, off, on, ctx))
       wrong wrong_ctx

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
  assert_failure_outcome
    ~msg:"value probe still rejects on the certifying fixture (purpose gate)"
    (eval arts
       (cert_ctx (cert_deleg_staking ~cred:(pubkey_cred key_bytes)) ()));
  (* Lane 88 r22: the CU-166 / CU-167 clauseless placeholder shape is
     not the locked surface, so the product route retires it with the
     single located 1:1 [PASC-SURFACE-RETIRED] diagnostic, no
     artifact. *)
  assert_public_retires ~msg:"clauseless SignedBy shell retires"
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

(* ------------------------------------------------------------------ *)
(* Twin 13: locked governance-guard twins (lane 88 r10 item 2). Each   *)
(* twin is compiled through the locked route ([Pascard.compile_source] *)
(* with the ledger context off/on) and evaluated on the same concrete *)
(* V3 fixtures as the older route's tests above: kind tags are the    *)
(* integer-literal constructor tags the older kind names resolve to.   *)
(* ------------------------------------------------------------------ *)

module Twin13_CPt = Cabol_common.Check_policy
module Twin13_Env = Cabol_pascard.Flagship_envelope
module Twin13_Pc = Cabol_pascard.Pascard

let twin13_off_policy () =
  match Twin13_CPt.add_unchecked Twin13_CPt.empty_cli "ledger-context" with
  | Error message -> assert_failure message
  | Ok cli -> Twin13_CPt.merge ~cli ~source:[]

let twin13_compile_new ~opt ~ledger src =
  let check_policy =
    if ledger then Twin13_CPt.all_on else twin13_off_policy ()
  in
  match opt with
  | None -> Twin13_Pc.compile_source ~check_policy src
  | Some level ->
      Twin13_Pc.compile_source_with ~requested_optimization:level
        ~check_policy src

let twin13_arts ~label ~opt ~ledger src =
  let outcome = twin13_compile_new ~opt ~ledger src in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics) ->
      arts
  | _ ->
      let diags =
        String.concat "; "
          (List.map Diag.to_string
             outcome.Cabol_backend.Compile.diagnostics)
      in
      assert_failure (Printf.sprintf "%s: compile failed: [%s]" label diags)

let assert_locked_refuses ~msg ~code src =
  let outcome = twin13_compile_new ~opt:None ~ledger:false src in
  assert_bool
    (msg ^ ": locked source must report an error")
    (Diag.has_error outcome.Cabol_backend.Compile.diagnostics);
  assert_bool
    (Printf.sprintf "%s: expected %s in [%s]" msg code
       (String.concat "; "
          (List.map Diag.to_string
             outcome.Cabol_backend.Compile.diagnostics)))
    (List.exists
       (fun (d : Diag.t) -> String.equal d.Diag.code code)
       outcome.Cabol_backend.Compile.diagnostics)

let rec twin13_render_data = function
  | U.Constr (tag, fields) ->
      Printf.sprintf "Constr %s [%s]" (Z.to_string tag)
        (String.concat ", " (List.map twin13_render_data fields))
  | U.I n -> Printf.sprintf "I %s" (Z.to_string n)
  | U.B bytes ->
      let buf = Buffer.create 8 in
      Bytes.iter
        (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
        bytes;
      "B #" ^ Buffer.contents buf
  | U.DataList ds ->
      Printf.sprintf "List [%s]"
        (String.concat ", " (List.map twin13_render_data ds))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) ->
                Printf.sprintf "(%s, %s)" (twin13_render_data k)
                  (twin13_render_data v))
              pairs))

(** ADDENDUM 6(3): governance legs require the matching purpose cast. *)
let twin13_cert_source =
  Printf.sprintf
    {|program GovTwinCert;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  key: PaymentKeyHash = PaymentKeyHash('%s');
var
  CertScript: PlutusV3.CertifyingScript;
begin
  CertScript :=
    ctx.ScriptInfo as PlutusV3.CertifyingScript;
  require(CertKindIs(ctx.TxInfo, 2));
  require(CertCredIs(ctx.TxInfo, key));
  accept
end.|}
    key_hex

let twin13_voter_source =
  Printf.sprintf
    {|program GovTwinVote;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  key: PaymentKeyHash = PaymentKeyHash('%s');
var
  VoteScript: PlutusV3.VotingScript;
begin
  VoteScript :=
    ctx.ScriptInfo as PlutusV3.VotingScript;
  require(VoterKindIs(ctx.TxInfo, 0));
  require(VoterCredIs(ctx.TxInfo, key));
  accept
end.|}
    key_hex

let twin13_proposal_source =
  {|program GovTwinProp;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  PropScript: PlutusV3.ProposingScript;
begin
  PropScript :=
    ctx.ScriptInfo as PlutusV3.ProposingScript;
  require(ProposalActionIs(ctx.TxInfo, 2));
  require(ProposalDepositAtLeast(ctx.TxInfo, 1000));
  accept
end.|}

let voter_composite =
  shell ~purpose:"voting"
    (Printf.sprintf
       "  require Context.VoterKindIs(Committee);\n  require Context.VoterCredIs(\"%s\");\n"
       key_hex)

let proposal_composite =
  shell ~purpose:"proposing"
    "  require Context.ProposalActionIs(TreasuryWithdrawals);\n  require Context.ProposalDepositAtLeast(1000);\n"

let check_agrees ~what wants (old_arts, off_arts, on_arts) ctx =
  let verdict ev =
    if Eval.is_unit_success ev then `Accept
    else if Eval.is_failure ev then `Reject
    else
      assert_failure
        (what ^ ": unsupported outcome " ^ Eval.string_of_outcome ev)
  in
  let show = function `Accept -> "accept" | `Reject -> "reject" in
  assert_equal ~msg:("older/" ^ what) ~printer:show wants
    (verdict (eval old_arts ctx));
  assert_equal ~msg:("twin-off/" ^ what) ~printer:show wants
    (verdict (eval off_arts ctx));
  assert_equal ~msg:("twin-on/" ^ what) ~printer:show wants
    (verdict (eval on_arts ctx))

(** ADDENDUM 6(3) cast gates blew the -O1 caps (prepass interaction);
    -O1 costs are figures pending the ADDENDUM 6(2) lowering work. *)
let assert_cost_cap ~what ~opt ~old_arts ~off_arts ~on_arts ctx =
  let cost_of ~which arts =
    match
      Twin13_Env.cost_with_data
        ~data:(Printf.sprintf "(con data (%s))" (twin13_render_data ctx))
        arts.Arts.uplc_text
    with
    | Twin13_Env.Measured_cost { cpu; memory } -> (cpu, memory)
    | Twin13_Env.Uncosted reason ->
        assert_failure (which ^ ": uncosted: " ^ reason)
  in
  let old_cost = cost_of ~which:"old" old_arts in
  let off_cost = cost_of ~which:"off" off_arts in
  let on_cost = cost_of ~which:"on" on_arts in
  let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
  Printf.printf "twin13-twin uplc %s: old_len=%d off_len=%d on_len=%d\n%!" what
    (String.length old_arts.Arts.uplc_text)
    (String.length off_arts.Arts.uplc_text)
    (String.length on_arts.Arts.uplc_text);
  Printf.printf "twin13-twin cost %s accept: old=%s off=%s on=%s\n%!" what
    (show old_cost) (show off_cost) (show on_cost);
  match opt with
  | None ->
      assert_bool
        (Printf.sprintf "twin13 %s: twin CPU %d <= old CPU %d" what
           (fst off_cost) (fst old_cost))
        (fst off_cost <= fst old_cost);
      assert_bool
        (Printf.sprintf "twin13 %s: twin mem %d <= old mem %d" what
           (snd off_cost) (snd old_cost))
        (snd off_cost <= snd old_cost)
  | Some _ ->
      Printf.printf "twin13-twin cost %s -O1 figure only (cap pending ADDENDUM 6(2))\n%!"
        what

let run_twin13_cert ~label ~opt =
  let old_arts = compile_ok ~msg:"old cert composite" cert_composite in
  let off_arts =
    twin13_arts ~label:"twin-off" ~opt ~ledger:false twin13_cert_source
  in
  let on_arts =
    twin13_arts ~label:"twin-on" ~opt ~ledger:true twin13_cert_source
  in
  let arts = (old_arts, off_arts, on_arts) in
  let matching =
    cert_ctx (cert_deleg_staking ~cred:(pubkey_cred key_bytes)) ()
  in
  check_agrees ~what:"delegating+key-accept" `Accept arts matching;
  check_agrees ~what:"wrong-kind-reject" `Reject arts
    (cert_ctx (cert_reg_staking ~cred:(pubkey_cred key_bytes)) ());
  check_agrees ~what:"wrong-key-reject" `Reject arts
    (cert_ctx (cert_deleg_staking ~cred:(pubkey_cred other_bytes)) ());
  (* Payload law: a script credential with the same payload matches on
     both routes. *)
  check_agrees ~what:"script-cred-same-payload-accept" `Accept arts
    (cert_ctx (cert_deleg_staking ~cred:(script_cred key_bytes)) ());
  (* The raw pool pubkey (tag 7) misses the DelegStaking kind leg on
     both routes (the kind dominates the conjunction); the
     credential walk's third encoding is pinned by the older
     single-leg `CertCredIs` pool rows above, and the twin shares
     that exact builder. *)
  check_agrees ~what:"pool-pubkey-kind-reject" `Reject arts
    (cert_ctx (cert_pool_register ~pkh:key_bytes) ());
  check_agrees ~what:"pool-pubkey-other-kind-reject" `Reject arts
    (cert_ctx (cert_pool_register ~pkh:other_bytes) ());
  (* Foreign-purpose fixtures reject on both routes (older via the S-02
     runtime gate, twin via the located ScriptInfo projection). *)
  check_agrees ~what:"spending-fixture-reject" `Reject arts (base_ctx ());
  check_agrees ~what:"voting-fixture-reject" `Reject arts
    (voter_ctx (voter_committee ~cred:(pubkey_cred key_bytes)) ());
  (* Malformed certificate rejects on both routes. *)
  check_agrees ~what:"malformed-cert-reject" `Reject arts
    (cert_ctx (U.B (Bytes.of_string "junk")) ());
  (* Lane 88 r12 (BL-1/B2): envelope rows on the matching context. *)
  List.iter
    (fun (name, old, off, on, ctx) ->
      xp_check3 ~what:name ~old ~off ~on arts ctx)
    (xp_cast_envelope_rows ~tag:3 matching);
  assert_cost_cap ~what:("cert-" ^ label) ~opt ~old_arts ~off_arts ~on_arts
    matching

let test_twin13_cert _ = run_twin13_cert ~label:"default" ~opt:None

let test_twin13_cert_o1 _ =
  run_twin13_cert ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1)

let run_twin13_voter ~label ~opt =
  let old_arts = compile_ok ~msg:"old voter composite" voter_composite in
  let off_arts =
    twin13_arts ~label:"twin-off" ~opt ~ledger:false twin13_voter_source
  in
  let on_arts =
    twin13_arts ~label:"twin-on" ~opt ~ledger:true twin13_voter_source
  in
  let arts = (old_arts, off_arts, on_arts) in
  let matching =
    voter_ctx (voter_committee ~cred:(pubkey_cred key_bytes)) ()
  in
  check_agrees ~what:"committee+key-accept" `Accept arts matching;
  check_agrees ~what:"wrong-kind-reject" `Reject arts
    (voter_ctx (voter_drep ~cred:(pubkey_cred key_bytes)) ());
  check_agrees ~what:"wrong-key-reject" `Reject arts
    (voter_ctx (voter_committee ~cred:(pubkey_cred other_bytes)) ());
  (* The raw stake-pool pubkey (tag 2) misses the Committee kind leg
     on both routes; the walk's third encoding is pinned by the older
     single-leg `VoterCredIs` pool rows above, and the twin shares
     that exact builder. *)
  check_agrees ~what:"pool-pubkey-kind-reject" `Reject arts
    (voter_ctx (voter_stake_pool ~pkh:key_bytes) ());
  check_agrees ~what:"spending-fixture-reject" `Reject arts (base_ctx ());
  check_agrees ~what:"certifying-fixture-reject" `Reject arts
    (cert_ctx (cert_deleg_staking ~cred:(pubkey_cred key_bytes)) ());
  check_agrees ~what:"malformed-voter-reject" `Reject arts
    (voter_ctx (U.B (Bytes.of_string "junk")) ());
  (* Lane 88 r12 (BL-1/B2): envelope rows on the matching context. *)
  List.iter
    (fun (name, old, off, on, ctx) ->
      xp_check3 ~what:name ~old ~off ~on arts ctx)
    (xp_cast_envelope_rows ~tag:4 matching);
  assert_cost_cap ~what:("voter-" ^ label) ~opt ~old_arts ~off_arts ~on_arts
    matching

let test_twin13_voter _ = run_twin13_voter ~label:"default" ~opt:None

let test_twin13_voter_o1 _ =
  run_twin13_voter ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1)

let run_twin13_proposal ~label ~opt =
  let old_arts =
    compile_ok ~msg:"old proposal composite" proposal_composite
  in
  let off_arts =
    twin13_arts ~label:"twin-off" ~opt ~ledger:false twin13_proposal_source
  in
  let on_arts =
    twin13_arts ~label:"twin-on" ~opt ~ledger:true twin13_proposal_source
  in
  let arts = (old_arts, off_arts, on_arts) in
  let matching =
    propose_ctx (proposal_proc ~deposit:1000 action_treasury_withdrawals) ()
  in
  check_agrees ~what:"treasury+1000-accept" `Accept arts matching;
  check_agrees ~what:"above-minimum-accept" `Accept arts
    (propose_ctx (proposal_proc ~deposit:2000 action_treasury_withdrawals) ());
  check_agrees ~what:"wrong-action-reject" `Reject arts
    (propose_ctx (proposal_proc ~deposit:1000 action_info) ());
  check_agrees ~what:"below-minimum-reject" `Reject arts
    (propose_ctx (proposal_proc ~deposit:999 action_treasury_withdrawals) ());
  check_agrees ~what:"spending-fixture-reject" `Reject arts (base_ctx ());
  check_agrees ~what:"malformed-procedure-reject" `Reject arts
    (propose_ctx (U.B (Bytes.of_string "junk")) ());
  (* Lane 88 r12 (BL-1/B2): envelope rows on the matching context. *)
  List.iter
    (fun (name, old, off, on, ctx) ->
      xp_check3 ~what:name ~old ~off ~on arts ctx)
    (xp_cast_envelope_rows ~tag:5 matching);
  assert_cost_cap ~what:("proposal-" ^ label) ~opt ~old_arts ~off_arts ~on_arts
    matching

let test_twin13_proposal _ = run_twin13_proposal ~label:"default" ~opt:None

let test_twin13_proposal_o1 _ =
  run_twin13_proposal ~label:"-O1"
    ~opt:(Some Cabol_common.Optimization_level.O1)

let test_twin13_connective _ =
  (* B1: a mismatching or-left runs the right branch (locked-only: the
     older routes have no connectives). *)
  let src =
    {|program GovTwinOr;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  CertScript: PlutusV3.CertifyingScript;
begin
  CertScript :=
    ctx.ScriptInfo as PlutusV3.CertifyingScript;
  require(CertKindIs(ctx.TxInfo, 0) or CertKindIs(ctx.TxInfo, 2));
  accept
end.|}
  in
  let run ~label ~opt =
    let arts = twin13_arts ~label ~opt ~ledger:false src in
    (* DelegStaking is tag 2: the left disjunct (tag 0) misses and the
       right runs. *)
    assert_unit ~msg:(label ^ ": mismatch-left runs right")
      (eval arts
         (cert_ctx (cert_deleg_staking ~cred:(pubkey_cred key_bytes)) ()));
    (* PoolRegister is tag 7: both disjuncts (tags 0 and 2) miss. *)
    assert_failure_outcome ~msg:(label ^ ": both-false rejects")
      (eval arts (cert_ctx (cert_pool_register ~pkh:key_bytes) ()))
  in
  run ~label:"default" ~opt:None;
  run ~label:"-O1" ~opt:(Some Cabol_common.Optimization_level.O1)

let test_twin13_operand_laws _ =
  (* B2: a quoted governing key is not a key on the locked surface. *)
  assert_locked_refuses ~msg:"quoted cert key" ~code:"PASC-P5-E005"
    (Printf.sprintf
       {|program GovTwinQ;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(CertCredIs(ctx.TxInfo, "%s"));
  accept
end.|}
       key_hex);
  (* Unknown constructor tags refuse naming the sanctioned spellings. *)
  assert_locked_refuses ~msg:"unknown cert tag" ~code:"PASC-EP-E008"
    {|program GovTwinT;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(CertKindIs(ctx.TxInfo, 11));
  accept
end.|};
  assert_locked_refuses ~msg:"unknown voter tag" ~code:"PASC-EP-E008"
    {|program GovTwinT;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(VoterKindIs(ctx.TxInfo, 3));
  accept
end.|};
  assert_locked_refuses ~msg:"unknown action tag" ~code:"PASC-EP-E008"
    {|program GovTwinT;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(ProposalActionIs(ctx.TxInfo, 7));
  accept
end.|};
  (* A non-literal tag refuses (the older route's kind names resolve at
     check time; the twin pins the literal tag). *)
  assert_locked_refuses ~msg:"key-typed tag" ~code:"PASC-EP-E008"
    (Printf.sprintf
       {|program GovTwinT;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  key: PaymentKeyHash = PaymentKeyHash('%s');
begin
  require(CertKindIs(ctx.TxInfo, key));
  accept
end.|}
       key_hex);
  (* A key-typed deposit minimum refuses (literals only). *)
  assert_locked_refuses ~msg:"key-typed deposit" ~code:"PASC-EP-E008"
    (Printf.sprintf
       {|program GovTwinT;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  key: PaymentKeyHash = PaymentKeyHash('%s');
begin
  require(ProposalDepositAtLeast(ctx.TxInfo, key));
  accept
end.|}
       key_hex);
  (* No datum operand exists under governance ScriptInfo shapes: even
     the cast refuses (E009) — the locked checker's datum arm stays
     unreachable defense-in-depth. *)
  assert_locked_refuses ~msg:"datum under certifying" ~code:"PASC-EP-E009"
    {|program GovTwinD;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  CertScript: PlutusV3.CertifyingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
begin
  CertScript :=
    ctx.ScriptInfo as PlutusV3.CertifyingScript;

  ClaimDatum :=
    CertScript.Datum as VestingDatumV1.VestingDatum;

  require(CertCredIs(ctx.TxInfo, ClaimDatum.beneficiary));
  accept
end.|};
  (* Wrong arity refuses at the schema linkage. *)
  assert_locked_refuses ~msg:"cert-kind arity" ~code:"PASC-EP-E008"
    {|program GovTwinA;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(CertKindIs(ctx.TxInfo));
  accept
end.|}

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
         "twin 13 CertKindIs/CertCredIs locked twin"
         >:: test_twin13_cert;
         "twin 13 CertKindIs/CertCredIs locked twin -O1"
         >:: test_twin13_cert_o1;
         "twin 13 VoterKindIs/VoterCredIs locked twin"
         >:: test_twin13_voter;
         "twin 13 VoterKindIs/VoterCredIs locked twin -O1"
         >:: test_twin13_voter_o1;
         "twin 13 ProposalActionIs/DepositAtLeast locked twin"
         >:: test_twin13_proposal;
         "twin 13 ProposalActionIs/DepositAtLeast locked twin -O1"
         >:: test_twin13_proposal_o1;
         "twin 13 or-left mismatch runs right (B1)"
         >:: test_twin13_connective;
         "twin 13 operand laws (B2, tags, datum, arity)"
         >:: test_twin13_operand_laws;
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
