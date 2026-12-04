(* XP lane (residual-closure 2026-10-05, R3 wave 2) — the pascard
   governance boundaries: CERTIFYING / VOTING / PROPOSING policy legs.

   Lowers the sanctioned dotted requires — [Context.CertKindIs(<kind>)],
   [Context.CertCredIs(<key>)], [Context.VoterKindIs(<kind>)],
   [Context.VoterCredIs(<key>)], [Context.ProposalActionIs(<kind>)],
   [Context.ProposalDepositAtLeast(<bound>)] — from the typed P5 program
   straight to CPS terms. This lane lives in pascard because the backend
   fragment module carries no certifying / voting / proposing policy
   fragments and [src/backend] is outside the lane's ACL — the recorded
   XR/V-P posture; the walks reuse the V-P module's CPS builders
   (library-private to this tree).

   Ground truth (Plutus V3 ScriptContext, Conway):

   - ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo];
   - CertifyingScript = Constr 3 [Integer cert_index, TxCert]; the
     certificate's governing key is its head field: a Credential
     (Constr 0 [B pubkey] | Constr 1 [B scripthash]) for the
     registration / deregistration / delegation / DRep / committee
     constructors, a raw PubKeyHash bytestring for the pool
     constructors — [CertCredIs] compares the payload bytes under all
     three encodings (the RewardCredIs payload law, extended);
   - VotingScript = Constr 4 [Voter]; Voter = Constr 0 CommitteeVoter
     [HotCommitteeCredential] | Constr 1 DRepVoter [DRepCredential] |
     Constr 2 StakePoolVoter [PubKeyHash] — [VoterCredIs] compares the
     payload bytes the same way;
   - ProposingScript = Constr 5 [Integer proposal_index,
     ProposalProcedure]; ProposalProcedure = Constr 0 [deposit: Integer,
     returnAddr: Credential, govAction: GovernanceAction]; GovernanceAction
     = Constr 0..6 (ParameterChange, HardForkInitiation,
     TreasuryWithdrawals, NoConfidence, UpdateCommittee,
     NewConstitution, InfoAction).

   The kind tables below are the complete Plutus V3 constructor sets —
   no subset, no invented kinds; an unknown kind name refuses located at
   resolve time (E005) instead of parsing to a silent tag.

   Laws (all fail closed, all located):

   - Purpose: each boundary is single-purpose and one-boundary-per-
     program. A certifying guard set requires the effective purpose
     Certifying (voting → Voting, proposing → Proposing); a foreign or
     absent effective purpose refuses located (PASC-P5-E013, the purpose
     gate's code family); mixing boundaries in one program refuses
     located (PASC-P5-E025). The compiled residual additionally carries
     the runtime S-02 purpose gate ([B.Purpose_gate], the family's
     shape), so a foreign-purpose fixture fed to a residual rejects at
     evaluation.
   - Identity from context only (FAM-2): the guards' subjects (the
     certificate, the voter, the proposal) are read from the ScriptInfo
     at run time — the EXPECTED key is the only literal/const, never
     fabricated, never an identity read.
   - Flat-body only: the guards lower as ONE pascard-side residual, so a
     program carries governance guards only; mixing with legacy fragment
     legs, value predicates, rewarding guards or case dispatch refuses
     located (PASC-P5-E025). No spending datum / redeemer / own-hash /
     output-datum operand exists under these purposes — such operands
     refuse located at check time, never a silent default.
   - The kind legs read only the constructor tag (the cert index / the
     proposal index stay unread — the source that needs them has no
     carrier on this surface; recorded, not silenced).

   Additive-only: programs without the governance forms never enter this
   route ([scan_program] returns [No_gov_guards]); the empty
   [purpose certifying/voting/proposing] accept programs keep their
   teaching-route residual byte for byte (GEN-7). *)

module S = Surface_ast
module P = Pascore
module C = Cabol_cps.Cps_ast
module B = Cabol_backend
module P3 = Cabol_common.Plutus_v3

open Cabol_backend

(* The V-P lane's CPS walk builders and shared diagnostics are
   library-private to this tree; the governance walks reuse them instead
   of duplicating the primitives (one walk idiom, one diagnostic shape). *)
module Vp = Value_predicates

let language_id = "pascard"
let language_version = "2"

(* PASC-P5-E025: route placement/composition refusals (the V-P placement
   law). Every refusal is fail-closed and located. *)
let placement_code = "PASC-P5-E025"

(* ------------------------------------------------------------------ *)
(* The ledger kind tables (complete Plutus V3 constructor sets)         *)
(* ------------------------------------------------------------------ *)

(** TxCert constructor spellings → Constr tags (Plutus V3, Conway). *)
let cert_kinds : (string * int) list =
  [
    ("RegStaking", 0);
    ("UnRegStaking", 1);
    ("DelegStaking", 2);
    ("RegDeleg", 3);
    ("RegDRep", 4);
    ("UpdateDRep", 5);
    ("UnRegDRep", 6);
    ("PoolRegister", 7);
    ("PoolRetire", 8);
    ("AuthHotCommittee", 9);
    ("ResignCommittee", 10);
  ]

(** Voter constructor spellings → Constr tags. *)
let voter_kinds : (string * int) list =
  [ ("Committee", 0); ("DRep", 1); ("StakePool", 2) ]

(** GovernanceAction constructor spellings → Constr tags. *)
let action_kinds : (string * int) list =
  [
    ("ParameterChange", 0);
    ("HardForkInitiation", 1);
    ("TreasuryWithdrawals", 2);
    ("NoConfidence", 3);
    ("UpdateCommittee", 4);
    ("NewConstitution", 5);
    ("InfoAction", 6);
  ]

let kind_of_name ~(table : (string * int) list) (name : string) : int option =
  let want = String.lowercase_ascii name in
  List.find_map
    (fun (spelling, tag) ->
       if String.equal (String.lowercase_ascii spelling) want then Some tag
       else None)
    table

let sanctioned_spellings ~(table : (string * int) list) : string =
  String.concat ", " (List.map fst table)

(* ------------------------------------------------------------------ *)
(* Scan                                                                 *)
(* ------------------------------------------------------------------ *)

(** One governance boundary per program. *)
type family = Cert_family | Vote_family | Propose_family

let family_of_predicate (pred : P.v2_predicate) : family option =
  match pred with
  | P.V2_cert_kind_is _ | P.V2_cert_cred_is _ -> Some Cert_family
  | P.V2_voter_kind_is _ | P.V2_voter_cred_is _ -> Some Vote_family
  | P.V2_proposal_action_is _ | P.V2_proposal_deposit_at_least _ ->
      Some Propose_family
  | _ -> None

let is_gov_predicate (pred : P.v2_predicate) : bool =
  family_of_predicate pred <> None

(** The family of the FIRST governance guard in the program (the claimed
    boundary); None when the program carries none. *)
let first_gov_family (program : P.v2_program) : family option =
  let rec walk = function
    | [] -> None
    | P.V2_require (pred, _) :: rest -> (
        match family_of_predicate pred with
        | Some f -> Some f
        | None -> walk rest)
    | P.V2_accept _ :: rest -> walk rest
    | P.V2_case { arms; default; _ } :: rest -> (
        let in_body stmts = walk stmts in
        match
          List.find_map (fun (arm : P.v2_case_arm) -> in_body arm.P.body) arms
        with
        | Some _ as hit -> hit
        | None -> (
            match in_body default with
            | Some _ as hit -> hit
            | None -> walk rest))
  in
  walk program.P.body

let family_purpose (f : family) : Cabol_kernel.Script_context.purpose =
  match f with
  | Cert_family -> Cabol_kernel.Script_context.Certifying
  | Vote_family -> Cabol_kernel.Script_context.Voting
  | Propose_family -> Cabol_kernel.Script_context.Proposing

let family_spelling (f : family) : string =
  match f with
  | Cert_family -> "certifying"
  | Vote_family -> "voting"
  | Propose_family -> "proposing"

let family_title (f : family) : string =
  match f with
  | Cert_family -> "Certifying"
  | Vote_family -> "Voting"
  | Propose_family -> "Proposing"

(** The ScriptInfo shape the family's purpose carries (for the operand
    refusal messages). *)
let family_scriptinfo_shape (f : family) : string =
  match f with
  | Cert_family -> "Constr 3 [Integer, TxCert]"
  | Vote_family -> "Constr 4 [Voter]"
  | Propose_family -> "Constr 5 [Integer, ProposalProcedure]"

type scan = No_gov_guards | Route_gov | Refuse of S.span * string

let scan_program (program : P.v2_program) : scan =
  let rec first_gov_pred = function
    | [] -> None
    | P.V2_require (pred, span) :: rest ->
        if is_gov_predicate pred then Some span else first_gov_pred rest
    | P.V2_accept _ :: rest -> first_gov_pred rest
    | P.V2_case { arms; default; _ } :: rest -> (
        let in_body stmts = first_gov_pred stmts in
        let arm_hit =
          List.find_map (fun (arm : P.v2_case_arm) -> in_body arm.P.body) arms
        in
        (match arm_hit with
         | Some span -> Some span
         | None -> (
             match in_body default with
             | Some span -> Some span
             | None -> first_gov_pred rest)))
  in
  let anywhere = first_gov_pred program.P.body in
  match anywhere with
  | None -> No_gov_guards
  | Some _ -> (
      (* The program claims the governance route. Refuse anything but a
         flat guards-only body of ONE boundary. *)
      let nested_hit =
        let rec walk = function
          | [] -> None
          | P.V2_case { arms; default; _ } :: rest -> (
              let in_stmts stmts = first_gov_pred stmts in
              let arm_hit =
                List.find_map
                  (fun (arm : P.v2_case_arm) -> in_stmts arm.P.body)
                  arms
              in
              (match arm_hit with
               | Some hit -> Some hit
               | None -> (
                   match in_stmts default with
                   | Some hit -> Some hit
                   | None -> walk rest)))
          | _ :: rest -> walk rest
        in
        walk program.P.body
      in
      match nested_hit with
      | Some span ->
          Refuse
            ( span,
              "governance boundary guards are flat-body require guards: this \
               use sits under case dispatch, which the governance route does \
               not wire (PASC-P5-E025); place the require at the program's \
               top level" )
      | None -> (
          let claimed =
            match first_gov_family program with
            | Some f -> f
            | None -> Cert_family
            (* unreachable: [anywhere] proved a guard exists *)
          in
          let rec offending = function
            | [] -> None
            | P.V2_require (pred, rspan) :: rest when is_gov_predicate pred -> (
                (* One boundary per program: an off-family guard refuses
                   naming both (their runtime gates can never both hold —
                   the ScriptInfo carries one variant). *)
                match family_of_predicate pred with
                | Some f when f <> claimed ->
                    Some
                      ( rspan,
                        Printf.sprintf
                          "%s and %s boundary guards cannot compose: a \
                           certifying residual runs under Certifying \
                           ScriptInfo, a voting one under Voting ScriptInfo, \
                           a proposing one under Proposing ScriptInfo — a \
                           program carries one governance boundary only \
                           (PASC-P5-E025)"
                          (family_spelling claimed)
                          (family_spelling f) )
                | _ -> offending rest)
            | P.V2_require (pred, rspan) :: rest -> (
                (* Name the kind of leg that cannot compose, so the refusal
                   is actionable. *)
                let what =
                  match pred with
                  | P.V2_output_pays_asset_at_least _
                  | P.V2_asset_paid_to_at_least _
                  | P.V2_output_pays_lovelace_at_least _
                  | P.V2_mints_asset_at_least _
                  | P.V2_mints_asset_exactly _
                  | P.V2_spends_asset_at_least _ ->
                      "a value predicate"
                  | P.V2_reward_cred_is _
                  | P.V2_reward_cred_is_pub_key _
                  | P.V2_withdraws_from _
                  | P.V2_withdraws_at_least _ ->
                      "a rewarding boundary guard"
                  | _ -> "a legacy predicate leg"
                in
                match offending rest with
                | Some other -> Some other
                | None -> Some (rspan, what))
            | P.V2_case { span = cspan; _ } :: _ ->
                Some (cspan, "a case dispatch")
            | P.V2_accept _ :: rest -> offending rest
          in
          match offending program.P.body with
          | Some (ospan, what) ->
              Refuse
                ( ospan,
                  Printf.sprintf
                    "%s cannot compose with governance boundary guards on \
                     this route: the guards lower as one pascard-side \
                     residual, so a program carries governance guards only \
                     (composition needs the backend fragment seam — the \
                     W1-recorded lane-ACL finding, S-C scope)" what )
          | None -> Route_gov))

(* ------------------------------------------------------------------ *)
(* Diagnostics                                                          *)
(* ------------------------------------------------------------------ *)

let error_outcome diagnostics : B.Compile.compile_outcome =
  { B.Compile.artifacts = None; diagnostics }

(** The effective purpose under the repo's source-wins convention (DEF-H-07)
    — shared with the V-P route. *)
let effective_purpose = Vp.effective_purpose

(** The governance boundaries are single-purpose (the E013 family law,
    mirrored): a boundary's guards require the effective purpose their
    ScriptInfo exists under, so a guard never compiles into a residual its
    own runtime gate can never satisfy. *)
let purpose_diagnostics ~(family : family)
    ~(purpose : Cabol_kernel.Script_context.purpose option)
    (program : P.v2_program) : B.Diagnostic.t list =
  match effective_purpose ~purpose program with
  | p when p = family_purpose family -> []
  | other ->
      [
        Vp.located_diagnostic ~code:"PASC-P5-E013" ~span:program.P.span
          ~message:
            (Printf.sprintf
               "%s boundary guards require purpose %s (the effective purpose \
                is %s; the %s boundary reads the %s ScriptInfo the %s \
                purpose carries — Constr %d)"
               (family_spelling family)
               (family_spelling family)
               (Cabol_kernel.Script_context.purpose_to_string other)
               (family_spelling family)
               (family_title family)
               (family_spelling family)
               (match family with
                | Cert_family -> P3.ScriptInfo.certifying_tag
                | Vote_family -> P3.ScriptInfo.voting_tag
                | Propose_family -> P3.ScriptInfo.proposing_tag));
      ]

(** Every operand must be in the governance slots' closed set: the EXPECTED
    key may be a quoted hex literal or a typed const ([Bytes_lit]); the
    deposit bound a non-negative integer literal. Datum / redeemer /
    own-hash / reward / output-datum reads refuse located — no spending
    datum exists under these purposes, and the other identity reads do not
    either. *)
let operand_problem ~(family : family) span (op : P.bytes_operand) :
    B.Diagnostic.t option =
  let refuse ?code ?(at = span) message =
    Some (Vp.located_diagnostic
            ~code:(Option.value code ~default:placement_code)
            ~span:at ~message)
  in
  match op with
  | P.Bytes_lit _ -> None
  | P.Bytes_datum _ ->
      refuse
        (Printf.sprintf
           "a %s residual has no spending datum to read: the %s ScriptInfo \
            carries only %s, so a Datum.<field> expected-key operand \
            refuses — spell the expected key as a quoted 56-hex literal or \
            a typed const"
           (family_spelling family)
           (family_title family)
           (family_scriptinfo_shape family))
  | P.Bytes_redeemer_field { index; index_span = at; _ } ->
      refuse ~at
        (Printf.sprintf
           "the redeemer field %d is unsupported in this position: \
            governance boundary guards cannot consume redeemer operands \
            (unsupported teaching lowering)"
           index)
  | P.Bytes_own_hash _ ->
      refuse
        "the running script's own credential does not exist under a \
         governance purpose: the own-credential forms are \
         Spending/Minting/Rewarding-only (the I-C law)"
  | P.Bytes_reward_cred _ ->
      refuse
        "the reward-credential read is a rewarding-boundary operand; \
         governance boundary guards take the EXPECTED key as a literal or \
         const only"
  | P.Bytes_output_datum_field { output_span = at; _ } ->
      refuse ~at
        "the output-datum read is unsupported in this position: governance \
         boundary guards cannot consume output-datum operands (composition \
         needs the fragment seam — the recorded S-C lane scope)"

let int_operand_problem ~(family : family) span (op : P.int_operand) :
    B.Diagnostic.t option =
  let refuse ?(at = span) message =
    Some (Vp.located_diagnostic ~code:placement_code ~span:at ~message)
  in
  match op with
  | P.Int_lit _ -> None
  | P.Int_datum _ ->
      refuse
        (Printf.sprintf
           "a %s residual has no spending datum to read: the %s ScriptInfo \
            carries only %s, so a Datum.<field> deposit bound refuses — \
            spell the bound as a non-negative integer literal"
           (family_spelling family)
           (family_title family)
           (family_scriptinfo_shape family))
  | P.Int_redeemer_field { index; index_span = at; _ } ->
      refuse ~at
        (Printf.sprintf
           "the redeemer field %d is unsupported in this position: \
            governance boundary guards cannot consume redeemer operands \
            (unsupported teaching lowering)"
           index)
  | P.Int_redeemer_tag at ->
      refuse ~at
        "the redeemer tag read is unsupported in this position: governance \
         boundary guards cannot consume redeemer operands (unsupported \
         teaching lowering)"
  | P.Int_output_datum_field { output_span = at; _ }
  | P.Int_output_datum_tag { output_span = at; _ } ->
      refuse ~at
        "the output-datum read is unsupported in this position: governance \
         boundary guards cannot consume output-datum operands (composition \
         needs the fragment seam — the recorded S-C lane scope)"
  | P.Int_arith { span = at; _ } ->
      refuse ~at
        "arithmetic deposit bounds are unsupported in this position: the \
         governance route takes the deposit bound as a non-negative \
         integer literal"

let predicate_operands (pred : P.v2_predicate) :
    P.bytes_operand list * P.int_operand list =
  match pred with
  | P.V2_cert_cred_is { expected; _ }
  | P.V2_voter_cred_is { expected; _ } -> ([ expected ], [])
  | P.V2_proposal_deposit_at_least { minimum; _ } -> ([], [ minimum ])
  | _ -> ([], [])

let check_guard_operands ~(family : family)
    (body : (P.v2_predicate * S.span) list) : B.Diagnostic.t list =
  List.concat_map
    (fun (pred, span) ->
       let bytes, ints = predicate_operands pred in
       List.filter_map (operand_problem ~family span) bytes
       @ List.filter_map (int_operand_problem ~family span) ints)
    body

(* ------------------------------------------------------------------ *)
(* The CPS walks                                                        *)
(* ------------------------------------------------------------------ *)

(** [k head_d] — the boundary's subject head Data, walked from the context:
    the ScriptContext (Constr 0) projects ScriptInfo (field 2), the
    purpose tag is checked, and the boundary's subject field projects.
    Wrong shapes run [reject] (fail closed, the backend tag-equality
    law). *)
let scriptinfo_subject b ~context_var ~(family : family) ~subject_index
    ~reject (k : string -> C.term) : C.term =
  Vp.expect_constr b ~scrut:context_var
    ~tag:0 (* ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo] *)
    ~reject (fun c_fields ->
      Vp.proj_field b ~fields:c_fields ~index:2 (fun si_d ->
        let purpose_tag =
          match family with
          | Cert_family -> P3.ScriptInfo.certifying_tag
          | Vote_family -> P3.ScriptInfo.voting_tag
          | Propose_family -> P3.ScriptInfo.proposing_tag
        in
        Vp.expect_constr b ~scrut:si_d ~tag:purpose_tag ~reject (fun si_fields ->
          Vp.proj_field b ~fields:si_fields ~index:subject_index k)))

(** The certificate: Certifying ScriptInfo = Constr 3 [index; cert]. *)
let cert_of b ~context_var ~reject (k : string -> C.term) : C.term =
  scriptinfo_subject b ~context_var ~family:Cert_family
    ~subject_index:P3.ScriptInfo.Certifying.certificate_idx ~reject k

(** The voter: Voting ScriptInfo = Constr 4 [voter]. *)
let voter_of b ~context_var ~reject (k : string -> C.term) : C.term =
  scriptinfo_subject b ~context_var ~family:Vote_family
    ~subject_index:P3.ScriptInfo.Voting.voter_idx ~reject k

(** The proposal procedure: Proposing ScriptInfo = Constr 5 [index; proc];
    ProposalProcedure = Constr 0 [deposit; returnAddr; govAction]. *)
let proposal_procedure_of b ~context_var ~reject (k : string -> C.term) :
    C.term =
  scriptinfo_subject b ~context_var ~family:Propose_family
    ~subject_index:P3.ScriptInfo.Proposing.procedure_idx ~reject (fun proc_d ->
      Vp.expect_constr b ~scrut:proc_d
        ~tag:0 (* ProposalProcedure = Constr 0 [I; Credential; GovAction] *)
        ~reject (fun proc_fields -> k proc_fields))

(** [k head_d] — the boundary subject's head field: the certificate's /
    voter's governing key (a wrapped Credential constr, or the raw pool
    pubkey bytestring). A non-Constr subject, or an empty field list,
    errors the builtin (fail closed). *)
let subject_head_key b ~(subject_d : string) (k : string -> C.term) : C.term
    =
  Vp.un_constr b ~scrut:subject_d (fun _tag fields ->
    Vp.proj_field b ~fields ~index:0 k)

(** [key_payload_match b ~head_d ~expected ~leg_false ~success] — the
    head key Data equals [expected] under ANY of the three ledger
    encodings of a governing key: Constr 0 [B payload] (pubkey
    credential), Constr 1 [B payload] (script credential), or the raw
    [B payload] (pool pubkeys). Exact-shape equality (PEqualsData), so
    extra fields or a wrong arity never match; a total mismatch runs
    [leg_false] (the B1 verdict site). Malformed unwraps fault in the
    builtin like the older route (the outer subject projection stays a
    located reject). *)
let key_payload_match b ~head_d ~(expected : Vp.bytes_term) ~leg_false
    ~success : C.term =
  let bytes_term = Vp.bytes_term_of b expected in
  let pb_k = Vp.fresh b "gpb" in
  let payload = Vp.fresh b "gpbv" in
  let nil_k = Vp.fresh b "gnl" in
  let nil_v = Vp.fresh b "gnlv" in
  let cons_k = Vp.fresh b "gcs" in
  let one = Vp.fresh b "gcsv" in
  let cred0_k = Vp.fresh b "gk0" in
  let cred0 = Vp.fresh b "gk0v" in
  let cred1_k = Vp.fresh b "gk1" in
  let cred1 = Vp.fresh b "gk1v" in
  let eq0_k = Vp.fresh b "ge0" in
  let eq0 = Vp.fresh b "ge0v" in
  let eq1_k = Vp.fresh b "ge1" in
  let eq1 = Vp.fresh b "ge1v" in
  let eqr_k = Vp.fresh b "ger" in
  let eqr = Vp.fresh b "gerv" in
  (* The raw-payload branch: [head = B payload] (pool pubkeys). *)
  let raw_branch =
    Vp.lc b eqr_k [ eqr ]
      (C.TIf (Vp.v b eqr, success, leg_false))
      (C.TPrimApp (C.PEqualsData, [ Vp.v b head_d; Vp.v b payload ], eqr_k))
  in
  (* The script-credential branch: [head = Constr 1 [payload]]. *)
  let script_branch =
    Vp.lc b eq1_k [ eq1 ]
      (C.TIf (Vp.v b eq1, success, raw_branch))
      (C.TPrimApp (C.PEqualsData, [ Vp.v b head_d; Vp.v b cred1 ], eq1_k))
  in
  (* The pubkey-credential branch: [head = Constr 0 [payload]]. *)
  let pubkey_branch =
    Vp.lc b eq0_k [ eq0 ]
      (C.TIf (Vp.v b eq0, success, script_branch))
      (C.TPrimApp (C.PEqualsData, [ Vp.v b head_d; Vp.v b cred0 ], eq0_k))
  in
  (* Binding order: payload bytes, nil list, singleton list, both
     candidate credentials, then the three-way equality dispatch. *)
  Vp.lc b pb_k [ payload ]
    (Vp.lc b nil_k [ nil_v ]
       (Vp.lc b cons_k [ one ]
          (Vp.lc b cred0_k [ cred0 ]
             (Vp.lc b cred1_k [ cred1 ] pubkey_branch
                (C.TPrimApp
                   (C.PConstrData, [ Vp.i b 1; Vp.v b one ], cred1_k)))
             (C.TPrimApp (C.PConstrData, [ Vp.i b 0; Vp.v b one ], cred0_k)))
          (C.TPrimApp (C.PMkCons, [ Vp.v b payload; Vp.v b nil_v ], cons_k)))
       (C.TPrimApp (C.PMkNilData, [ Vp.unit_t b ], nil_k)))
    (C.TPrimApp (C.PBData, [ bytes_term ], pb_k))

(** [kind_match b ~scrut_d ~kind ~leg_false ~success] — the Constr tag
    of [scrut_d] equals [kind]. A tag mismatch runs [leg_false] (the
    B1 verdict site). Malformed unwraps fault in the builtin like the
    older route (the outer subject projection stays a located
    reject). *)
let kind_match b ~scrut_d ~kind ~leg_false ~success : C.term =
  Vp.un_constr b ~scrut:scrut_d (fun tag _fields ->
    let eq_k = Vp.fresh b "gke" in
    let ok = Vp.fresh b "gkev" in
    Vp.lc b eq_k [ ok ]
      (C.TIf (Vp.v b ok, success, leg_false))
      (C.TPrimApp (C.PEq, [ Vp.v b tag; Vp.i b kind ], eq_k)))

(* ------------------------------------------------------------------ *)
(* Legs                                                                 *)
(* ------------------------------------------------------------------ *)

type operands = { bytes_vars : (string * string) list }

(** The EXPECTED key in a governance bytes slot: literals and consts only
    (the scan refuses every other shape first; this arm is the defensive
    posture). *)
let gov_bytes_operand ~(operands : operands) (op : P.bytes_operand) :
    (Vp.bytes_term, string) result =
  match op with
  | P.Bytes_lit (value, _) -> Ok (Vp.B_lit value)
  | other -> (
      match
        Vp.bytes_operand_term ~bytes_vars:operands.bytes_vars ~own:None other
      with
      | Ok _ -> Error "unsupported operand shape (internal: the scan and \
                       the leg builder disagree)"
      | Error message -> Error message)

exception Leg_error of B.Diagnostic.t

let pretty_guard_name = function
  | P.V2_cert_kind_is _ -> "CertKindIs"
  | P.V2_cert_cred_is _ -> "CertCredIs"
  | P.V2_voter_kind_is _ -> "VoterKindIs"
  | P.V2_voter_cred_is _ -> "VoterCredIs"
  | P.V2_proposal_action_is _ -> "ProposalActionIs"
  | P.V2_proposal_deposit_at_least _ -> "ProposalDepositAtLeast"
  | other -> Vp.pretty_predicate_name other

(** [deposit_at_least_leg_term b ~context_var ~span ~minimum ~reject
    ~leg_false ~success] — the shared proposal-deposit walk used by the
    fenced route and the locked twin: below-minimum runs [leg_false]
    (the B1 verdict site); malformed shapes stay located rejects. *)
let deposit_at_least_leg_term b ~context_var ~span ~minimum ~reject ~leg_false
    ~success : C.term =
  C.TLocated
    ( Vp.loc_of_span span,
      proposal_procedure_of b ~context_var ~reject (fun proc_fields ->
          Vp.proj_field b ~fields:proc_fields ~index:0 (fun deposit_d ->
              Vp.un_int b ~d:deposit_d (fun deposit ->
                  Vp.at_least b ~bound:(Vp.I_lit minimum) ~have:deposit
                    (fun ok -> C.TIf (Vp.v b ok, success, leg_false))))) )

(** One guard: CPS for the leg, wrapped [TLocated] at the guard's span so
    the source map names the require. *)
let guard_leg b ~context_var ~(operands : operands) ~span
    ~(pred : P.v2_predicate) ~success : (C.term, B.Diagnostic.t) result =
  let located term = Ok (C.TLocated (Vp.loc_of_span span, term)) in
  match pred with
  | P.V2_cert_kind_is { kind; kind_name; _ } ->
      let reject =
        Vp.reject_t b
          (Printf.sprintf
             "pascard-certifying: the certificate is not a %s certificate \
              (or the Certifying ScriptInfo / certificate shape is malformed)"
             kind_name)
      in
      located
        (cert_of b ~context_var ~reject (fun cert_d ->
             kind_match b ~scrut_d:cert_d ~kind ~leg_false:reject ~success))
  | P.V2_cert_cred_is { expected; _ } -> (
      let reject =
        Vp.reject_t b
          "pascard-certifying: the certificate's governing key does not \
           match the required key (or the Certifying ScriptInfo is \
           malformed)"
      in
      match gov_bytes_operand ~operands expected with
      | Error message ->
          Error (Vp.located_diagnostic ~code:placement_code ~span ~message)
      | Ok expected_term ->
          located
            (cert_of b ~context_var ~reject (fun cert_d ->
                 subject_head_key b ~subject_d:cert_d (fun head_d ->
                   key_payload_match b ~head_d ~expected:expected_term
                     ~leg_false:reject ~success))))
  | P.V2_voter_kind_is { kind; kind_name; _ } ->
      let reject =
        Vp.reject_t b
          (Printf.sprintf
             "pascard-voting: the voter is not the required %s voter (or \
              the Voting ScriptInfo / voter shape is malformed)"
             kind_name)
      in
      located
        (voter_of b ~context_var ~reject (fun voter_d ->
             kind_match b ~scrut_d:voter_d ~kind ~leg_false:reject ~success))
  | P.V2_voter_cred_is { expected; _ } -> (
      let reject =
        Vp.reject_t b
          "pascard-voting: the voter's credential does not match the \
           required key (or the Voting ScriptInfo is malformed)"
      in
      match gov_bytes_operand ~operands expected with
      | Error message ->
          Error (Vp.located_diagnostic ~code:placement_code ~span ~message)
      | Ok expected_term ->
          located
            (voter_of b ~context_var ~reject (fun voter_d ->
                 subject_head_key b ~subject_d:voter_d (fun head_d ->
                   key_payload_match b ~head_d ~expected:expected_term
                     ~leg_false:reject ~success))))
  | P.V2_proposal_action_is { kind; kind_name; _ } ->
      let reject =
        Vp.reject_t b
          (Printf.sprintf
             "pascard-proposing: the proposal's governance action is not %s \
              (or the Proposing ScriptInfo / procedure shape is malformed)"
             kind_name)
      in
      located
        (proposal_procedure_of b ~context_var ~reject (fun proc_fields ->
             Vp.proj_field b ~fields:proc_fields ~index:2 (fun action_d ->
               kind_match b ~scrut_d:action_d ~kind ~leg_false:reject ~success)))
  | P.V2_proposal_deposit_at_least { minimum; _ } -> (
      let reject =
        Vp.reject_t b
          "pascard-proposing: the proposal deposit is below the required \
           minimum (or the Proposing ScriptInfo / procedure shape is \
           malformed)"
      in
      match minimum with
      | P.Int_lit value ->
          Ok
            (deposit_at_least_leg_term b ~context_var ~span ~minimum:value
               ~reject ~leg_false:reject ~success)
      | _ ->
          (* The scan refuses non-literal bounds first; fail closed rather
             than guess. *)
          Error
            (Vp.located_diagnostic ~code:placement_code ~span
               ~message:
                 "the deposit bound is not an integer literal (internal: the \
                  scan and the leg builder disagree)"))
  | other ->
      Error
        (Vp.located_diagnostic ~code:placement_code ~span
           ~message:
             (Printf.sprintf
                "%s is not a governance boundary guard (internal: the scan \
                 and the leg builder disagree over %s)"
                placement_code (pretty_guard_name other)))

(* ------------------------------------------------------------------ *)
(* Program assembly                                                     *)
(* ------------------------------------------------------------------ *)

(** [Ok body] — the flat guard body as CPS, or the located refusal list. *)
let build_body (b : Vp.builder) ~(program : P.v2_program) :
    (C.term, B.Diagnostic.t list) result =
  let guards =
    List.filter_map
      (function
        | P.V2_require (pred, span) when is_gov_predicate pred ->
            Some (pred, span)
        | _ -> None)
      program.P.body
  in
  match program.P.parameters with
  | [] ->
      Error
        [
          Vp.located_diagnostic ~code:placement_code ~span:program.P.span
            ~message:
              "the governance route needs the ScriptContext parameter";
        ]
  | context_binding :: _ ->
      let context_var = context_binding.P.spelling in
      let rec chain operands = function
        | [] -> Cps_builder.halt b.sp (Vp.unit_t b)
        | (pred, span) :: rest -> (
            let success = chain operands rest in
            match
              guard_leg b ~context_var ~operands ~span ~pred ~success
            with
            | Ok term -> term
            | Error diagnostic -> raise (Leg_error diagnostic))
      in
      let term = chain { bytes_vars = [] } guards in
      (try Ok term with Leg_error d -> Error [ d ])

(** Compile the governance route: placement + purpose + operand checks,
    then CPS assembly, the S-02 purpose gate (the family's shape), and
    [compile_from_cps] under the canonical residual mode. Mirrors
    [Reward_cred.compile_program]. *)
let compile_program_with ?requested_optimization ?config
    ~(purpose : Cabol_kernel.Script_context.purpose option)
    ~(filename : string) ?output_file ~source (program : P.v2_program) :
    B.Compile.compile_outcome =
  let output_file = Option.value output_file ~default:(filename ^ ".uplc") in
  let family =
    match first_gov_family program with
    | Some f -> f
    | None -> Cert_family
    (* unreachable: the caller routes only guard-carrying programs *)
  in
  let purpose_checks = purpose_diagnostics ~family ~purpose program in
  let placement =
    match scan_program program with
    | Route_gov | No_gov_guards -> []
    | Refuse (span, message) ->
        [
          Vp.located_diagnostic ~code:placement_code ~span ~message;
        ]
  in
  let guards =
    List.filter_map
      (function
        | P.V2_require (pred, span) when is_gov_predicate pred ->
            Some (pred, span)
        | _ -> None)
      program.P.body
  in
  let operand_checks = check_guard_operands ~family guards in
  match (purpose_checks, placement, operand_checks) with
  | [], [], [] -> (
      let b = Vp.make_builder ~filename in
      match build_body b ~program with
      | Error diagnostics -> error_outcome diagnostics
      | Ok body ->
          let context_var =
            match program.P.parameters with
            | binding :: _ -> binding.P.spelling
            | [] -> "ctx"
          in
          let cps =
            Cps_builder.program
              ~name:program.P.name
              ~params:[ context_var ]
              ~body:
                (C.TLocated (Vp.loc_of_span program.P.span, body))
              ()
          in
          let gated =
            B.Purpose_gate.gate_program
              ~reject:
                (Printf.sprintf
                   "pascard-%s: the ScriptContext purpose does not match the \
                    declared %s gate"
                   (family_spelling family)
                   (family_title family))
              ~purpose:
                (B.Purpose_gate.of_kernel_purpose (family_purpose family))
              cps
          in
          let base =
            Option.value config ~default:(B.Backend_config.default ())
          in
          let config =
            {
              base with
              language_id;
              language_version;
              pretty = true;
              emit_source_map = true;
              residual_mode = Some B.Backend_artifacts.Residual;
            }
          in
          let input : B.Backend_input.t =
            {
              B.Backend_input.program = gated;
              source_files = [ { path = filename; content = Some source } ];
              field_strategy = B.Backend_input.No_fields;
              language_id;
              language_version;
              purpose = Some (family_purpose family);
              source_map_locs =
                Some
                  {
                    Backend_input.loc_map = [];
                    use_locs = [];
                    use_site_names = [];
                    output_file;
                  };
            }
          in
          B.Compile.compile_from_cps ?requested_optimization config input)
  | purpose, placement, operands ->
      error_outcome (purpose @ placement @ operands)

(** Check admission without building artifacts. *)
let compile_program ?config ~purpose ~filename ?output_file ~source __p1 =
  compile_program_with ?config ~purpose ~filename ?output_file ~source __p1

let check_program ~(purpose : Cabol_kernel.Script_context.purpose option)
    ~(filename : string) ?output_file ~source (program : P.v2_program) :
    B.Diagnostic.t list =
  let _ = filename and _ = output_file and _ = source in
  let family =
    match first_gov_family program with
    | Some f -> f
    | None -> Cert_family
    (* unreachable: the caller routes only guard-carrying programs *)
  in
  let purpose_checks = purpose_diagnostics ~family ~purpose program in
  let placement =
    match scan_program program with
    | Route_gov | No_gov_guards -> []
    | Refuse (span, message) ->
        [
          Vp.located_diagnostic ~code:placement_code ~span ~message;
        ]
  in
  let guards =
    List.filter_map
      (function
        | P.V2_require (pred, span) when is_gov_predicate pred ->
            Some (pred, span)
        | _ -> None)
      program.P.body
  in
  let operand_checks = check_guard_operands ~family guards in
  purpose_checks @ placement @ operand_checks
