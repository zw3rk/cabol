(* Karda locked surface: the purpose decoders and policy assembly
   (M2 split). *)
open Locked_ast
open Locked_emit
(* [Schema] arrives via Locked_emit: Plutus V3 shapes come from the
   primitive table only (M4). *)
(* The spending combinator's datum decode: ScriptInfo must be the spending
    shape (Constr 1) and carry a required-Just datum (Nothing or a wrong
    Maybe shape = fail-closed error), whose Constr tag and arity must match
    the declared datum type.  Continuations are defined immediately around
    their unique jump site; [k_body] scopes the whole dispatch. *)
let decode_datum ~(declared_tag : int) ~(declared_arity : int)
    ~(declared_spelling : string) ~(scriptinfo : C.var)
    ~(body : flds:C.var -> C.term) : C.term =
  let absent_message =
    "karda spendingValidator: the spending datum is absent (the combinator \
     fixes datum presence: a required-Just datum is demanded)"
  in
  let just_arity_message =
    "karda spendingValidator: the Just datum does not carry exactly one \
     field (AUTH:932-936: Just has exactly one field)"
  in
  let wrong_type_message =
    Printf.sprintf
      "karda spendingValidator: the datum does not have the declared type \
       %s (expected Constr tag %d with exactly %d fields) — the combinator \
       fixes datum type"
      declared_spelling declared_tag declared_arity
  in
  let spending_shape_message =
    "karda spendingValidator: the ScriptInfo is not the spending shape \
     (Constr 1) — the combinator fixes the purpose at its call site"
  in
  let k_body = H.fresh_cont "lk_k_body" in
  let d_flds = H.fresh_var "lk_d_flds" in
  let d_pair = H.fresh_var "lk_d_pair" in
  let d_tag = H.fresh_var "lk_d_tag" in
  let tag_ok = H.fresh_var "lk_d_tag_ok" in
  let k_tag = H.fresh_cont "lk_k_tag" in
  let datum = H.fresh_var "lk_datum" in
  let m_flds = H.fresh_var "lk_m_flds" in
  let m_empty = H.fresh_var "lk_m_empty" in
  let k_empty = H.fresh_cont "lk_k_empty" in
  let m_pair = H.fresh_var "lk_m_pair" in
  let m_tag = H.fresh_var "lk_m_tag" in
  let is_just = H.fresh_var "lk_is_just" in
  let k_just = H.fresh_cont "lk_k_just" in
  let maybe_d = H.fresh_var "lk_maybe_d" in
  let si_pair = H.fresh_var "lk_si_pair" in
  let si_tag = H.fresh_var "lk_si_tag" in
  let is_spending = H.fresh_var "lk_si_spend" in
  let k_spend = H.fresh_cont "lk_k_spend" in
  let si_fields = H.fresh_var "lk_si_fields" in
  (* Datum tag + exact arity, then jump to the policy body. *)
  let datum_check =
    H.bind_primop C.PUnConstrData [ C.TVar datum ] d_pair
      (H.bind_primop C.PFstPair [ C.TVar d_pair ] d_tag
         (C.TLetCont (k_tag, [ tag_ok ],
             C.TIf (C.TVar tag_ok,
               H.bind_primop C.PSndPair [ C.TVar d_pair ] d_flds
                 (H.validate_exact_list ~from_var:d_flds
                    ~expected:declared_arity ~reject:wrong_type_message
                    (C.TContApp (k_body, [ C.TVar d_flds ]))),
               C.TError wrong_type_message),
             C.TPrimApp
               ( C.PEq,
                 [ C.TVar d_tag; C.TValue (C.VInt declared_tag) ],
                 k_tag ))))
  in
  (* Just (Constr 0): exactly one field, whose head is the business
     datum (M4 strictness: the old null check accepted extra fields; an
     empty Just keeps the absent-datum message). *)
  let just_branch =
    H.bind_primop C.PSndPair [ C.TVar m_pair ] m_flds
      (C.TLetCont (k_empty, [ m_empty ],
          C.TIf (C.TVar m_empty, C.TError absent_message,
            H.validate_exact_list ~from_var:m_flds ~expected:1
              ~reject:just_arity_message
              (H.bind_primop C.PHeadList [ C.TVar m_flds ] datum datum_check)),
          C.TPrimApp (C.PNullList, [ C.TVar m_flds ], k_empty)))
  in
  let maybe_check =
    C.TLetCont (k_just, [ is_just ],
      C.TIf (C.TVar is_just, just_branch, C.TError absent_message),
      C.TPrimApp
        ( C.PEq,
          [ C.TVar m_tag; C.TValue (C.VInt Schema.Maybe.just_tag) ],
          k_just ))
  in
  let maybe_read =
    H.access_field_at si_fields Schema.ScriptInfo.Spending.maybe_datum_idx maybe_d
      (H.bind_primop C.PUnConstrData [ C.TVar maybe_d ] m_pair
         (H.bind_primop C.PFstPair [ C.TVar m_pair ] m_tag maybe_check))
  in
  let spending_check =
    C.TLetCont (k_spend, [ is_spending ],
      C.TIf (C.TVar is_spending,
        H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields
          (H.validate_exact_list ~from_var:si_fields ~expected:2
             ~reject:
               "karda spendingValidator: the ScriptInfo is not the spending \
                shape (Constr 1 [TxOutRef; Maybe Datum]: exactly 2 fields) \
                — the combinator fixes the purpose at its call site"
             maybe_read),
        C.TError spending_shape_message),
      C.TPrimApp
        ( C.PEq,
          [ C.TVar si_tag; C.TValue (C.VInt Schema.ScriptInfo.spending_tag) ],
          k_spend ))
  in
  C.TLetCont (k_body, [ d_flds ], body ~flds:d_flds,
    H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair
      (H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag spending_check))

(** The rewarding combinator's credential decode (the X-R lane): ScriptInfo
    must be the rewarding shape (Constr 2 [Credential]) and the credential
    (field 0) must match the DATUM-DECLARED record — the declared Constr tag
    and exact arity the combinator fixes ("the combinator fixes datum
    type", mirrored for the reward credential).  A wrong-purpose or
    malformed shape = fail-closed located CEK error; the boundary never
    fabricates identity (FAM-2).  Same continuation discipline as
    [decode_datum]. *)
let decode_credential ~(declared_tag : int) ~(declared_arity : int)
    ~(declared_spelling : string) ~(scriptinfo : C.var)
    ~(body : flds:C.var -> C.term) : C.term =
  let wrong_type_message =
    Printf.sprintf
      "karda rewardingValidator: the reward credential does not have the \
       declared record %s (expected Constr tag %d with exactly %d fields) — \
       the combinator fixes credential type"
      declared_spelling declared_tag declared_arity
  in
  let rewarding_shape_message =
    "karda rewardingValidator: the ScriptInfo is not the rewarding shape \
     (Constr 2 [Credential]) — the combinator fixes the purpose at its \
     call site"
  in
  let k_body = H.fresh_cont "lk_k_body" in
  let c_flds = H.fresh_var "lk_c_flds" in
  let c_pair = H.fresh_var "lk_c_pair" in
  let c_tag = H.fresh_var "lk_c_tag" in
  let tag_ok = H.fresh_var "lk_c_tag_ok" in
  let k_tag = H.fresh_cont "lk_k_tag" in
  let credential = H.fresh_var "lk_credential" in
  let si_pair = H.fresh_var "lk_si_pair" in
  let si_tag = H.fresh_var "lk_si_tag" in
  let is_rewarding = H.fresh_var "lk_si_reward" in
  let k_reward = H.fresh_cont "lk_k_reward" in
  let si_fields = H.fresh_var "lk_si_fields" in
  (* Credential tag + exact arity, then jump to the policy body. *)
  let credential_check =
    H.bind_primop C.PUnConstrData [ C.TVar credential ] c_pair
      (H.bind_primop C.PFstPair [ C.TVar c_pair ] c_tag
         (C.TLetCont (k_tag, [ tag_ok ],
             C.TIf (C.TVar tag_ok,
               H.bind_primop C.PSndPair [ C.TVar c_pair ] c_flds
                 (H.validate_exact_list ~from_var:c_flds
                    ~expected:declared_arity ~reject:wrong_type_message
                    (C.TContApp (k_body, [ C.TVar c_flds ]))),
               C.TError wrong_type_message),
             C.TPrimApp
               ( C.PEq,
                 [ C.TVar c_tag; C.TValue (C.VInt declared_tag) ],
                 k_tag ))))
  in
  let rewarding_check =
    C.TLetCont (k_reward, [ is_rewarding ],
      C.TIf (C.TVar is_rewarding,
        H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields
          (H.access_field_at si_fields Schema.ScriptInfo.Rewarding.credential_idx
             credential credential_check),
        C.TError rewarding_shape_message),
      C.TPrimApp
        ( C.PEq,
          [ C.TVar si_tag; C.TValue (C.VInt Schema.ScriptInfo.rewarding_tag) ],
          k_reward ))
  in
  C.TLetCont (k_body, [ c_flds ], body ~flds:c_flds,
    H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair
      (H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag rewarding_check))

(** The minting combinator's policy-id decode (R3-MK): the minting
    ScriptInfo IS a Constr — Constr 0 [CurrencySymbol] — and the declared
    record is the DATUM-DECLARED POLICY ID: the combinator fixes the
    ScriptInfo's own Constr tag + exact arity against the declared record
    (a wrong-purpose shape — spending Constr 1, rewarding Constr 2, … — or
    a declared record whose arity the minting shape cannot have both
    reject fail-closed), then hands the policy its second parameter as the
    ScriptInfo's own field list: field 0 reads the currency symbol — the
    context-derived own policy id (FAM-2, never a literal, KRD-12).  Same
    continuation discipline as [decode_datum]/[decode_credential]. *)
let decode_minting ~(declared_tag : int) ~(declared_arity : int)
    ~(declared_spelling : string) ~(scriptinfo : C.var)
    ~(body : flds:C.var -> C.term) : C.term =
  let wrong_shape_message =
    Printf.sprintf
      "karda mintingValidator: the ScriptInfo does not have the declared \
       record %s (expected Constr tag %d with exactly %d fields) — the \
       combinator fixes the minting purpose at its call site"
      declared_spelling declared_tag declared_arity
  in
  let k_body = H.fresh_cont "lk_k_body" in
  let si_pair = H.fresh_var "lk_si_pair" in
  let si_tag = H.fresh_var "lk_si_tag" in
  let is_declared = H.fresh_var "lk_si_declared" in
  let k_declared = H.fresh_cont "lk_k_declared" in
  let si_fields = H.fresh_var "lk_si_fields" in
  (* The ScriptInfo's own tag + exact arity (the declared record's shape),
     then jump to the policy body with the ScriptInfo's field list. *)
  let declared_check =
    C.TLetCont (k_declared, [ is_declared ],
      C.TIf (C.TVar is_declared,
        H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields
          (H.validate_exact_list ~from_var:si_fields
             ~expected:declared_arity ~reject:wrong_shape_message
             (C.TContApp (k_body, [ C.TVar si_fields ]))),
        C.TError wrong_shape_message),
      C.TPrimApp
        ( C.PEq, [ C.TVar si_tag; C.TValue (C.VInt declared_tag) ],
          k_declared ))
  in
  let tag_read = H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag declared_check in
  C.TLetCont (k_body, [ si_fields ], body ~flds:si_fields,
    H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair tag_read)

(** The certifying combinator's certificate decode (R3-XK): ScriptInfo must
    be the certifying shape — Constr 3 [Integer; TxCert], exact arity 2,
    the purpose the combinator fixes — and the certificate (field 1) must
    match the DATUM-DECLARED record (the declared Constr tag + exact arity:
    "which cert kind" — the declared shape IS the runtime predicate, the
    rewarding credential law).  The policy's second parameter reads the
    TxCert's declared fields.  A wrong-purpose ScriptInfo, a wrong
    ScriptInfo arity, or a certificate shape the declared record cannot
    have rejects fail-closed with a located CEK error.  Same continuation
    discipline as [decode_datum]/[decode_credential]/[decode_minting]. *)
let decode_certifying ~(declared_tag : int) ~(declared_arity : int)
    ~(declared_spelling : string) ~(scriptinfo : C.var)
    ~(body : flds:C.var -> C.term) : C.term =
  let wrong_shape_message =
    "karda certifyingValidator: the ScriptInfo is not the certifying shape \
     (Constr 3 [Integer; TxCert]) — the combinator fixes the purpose at \
     its call site"
  in
  let wrong_type_message =
    Printf.sprintf
      "karda certifyingValidator: the certificate does not have the \
       declared record %s (expected Constr tag %d with exactly %d fields) \
       — the combinator fixes certificate type"
      declared_spelling declared_tag declared_arity
  in
  let k_body = H.fresh_cont "lk_k_body" in
  let c_flds = H.fresh_var "lk_c_flds" in
  let c_pair = H.fresh_var "lk_c_pair" in
  let c_tag = H.fresh_var "lk_c_tag" in
  let tag_ok = H.fresh_var "lk_c_tag_ok" in
  let k_tag = H.fresh_cont "lk_k_tag" in
  let certificate = H.fresh_var "lk_certificate" in
  let si_pair = H.fresh_var "lk_si_pair" in
  let si_tag = H.fresh_var "lk_si_tag" in
  let is_certifying = H.fresh_var "lk_si_cert" in
  let k_cert = H.fresh_cont "lk_k_cert" in
  let si_fields = H.fresh_var "lk_si_fields" in
  (* Certificate tag + exact arity, then jump to the policy body. *)
  let certificate_check =
    H.bind_primop C.PUnConstrData [ C.TVar certificate ] c_pair
      (H.bind_primop C.PFstPair [ C.TVar c_pair ] c_tag
         (C.TLetCont (k_tag, [ tag_ok ],
             C.TIf (C.TVar tag_ok,
               H.bind_primop C.PSndPair [ C.TVar c_pair ] c_flds
                 (H.validate_exact_list ~from_var:c_flds
                    ~expected:declared_arity ~reject:wrong_type_message
                    (C.TContApp (k_body, [ C.TVar c_flds ]))),
               C.TError wrong_type_message),
             C.TPrimApp
               ( C.PEq,
                 [ C.TVar c_tag; C.TValue (C.VInt declared_tag) ],
                 k_tag ))))
  in
  let certifying_check =
    C.TLetCont (k_cert, [ is_certifying ],
      C.TIf (C.TVar is_certifying,
        H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields
          (H.validate_exact_list ~from_var:si_fields
             ~expected:2 ~reject:wrong_shape_message
             (H.access_field_at si_fields Schema.ScriptInfo.Certifying.certificate_idx
                certificate certificate_check)),
        C.TError wrong_shape_message),
      C.TPrimApp
        ( C.PEq,
          [ C.TVar si_tag; C.TValue (C.VInt Schema.ScriptInfo.certifying_tag) ],
          k_cert ))
  in
  C.TLetCont (k_body, [ c_flds ], body ~flds:c_flds,
    H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair
      (H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag certifying_check))

(** The voting combinator's voter decode (R3-XK): ScriptInfo must be the
    voting shape — Constr 4 [Voter], exact arity 1, the purpose the
    combinator fixes — and the voter (field 0) must match the
    DATUM-DECLARED record (the declared Constr tag + exact arity: "which
    role voted" — committee member Constr 0 [PubKeyHash], DRep Constr 1
    [ScriptHash], stake pool Constr 2 [PubKeyHash]; the declared shape IS
    the runtime predicate, the rewarding credential law).  The policy's
    second parameter reads the Voter's declared fields (the voter's key
    hash — the context-only signatory-membership leg).  A wrong-purpose
    ScriptInfo, a wrong ScriptInfo arity, or a voter shape the declared
    record cannot have rejects fail-closed with a located CEK error. *)
let decode_voting ~(declared_tag : int) ~(declared_arity : int)
    ~(declared_spelling : string) ~(scriptinfo : C.var)
    ~(body : flds:C.var -> C.term) : C.term =
  let wrong_shape_message =
    "karda votingValidator: the ScriptInfo is not the voting shape \
     (Constr 4 [Voter]) — the combinator fixes the purpose at its call site"
  in
  let wrong_type_message =
    Printf.sprintf
      "karda votingValidator: the voter does not have the declared record \
       %s (expected Constr tag %d with exactly %d fields) — the combinator \
       fixes voter type"
      declared_spelling declared_tag declared_arity
  in
  let k_body = H.fresh_cont "lk_k_body" in
  let v_flds = H.fresh_var "lk_v_flds" in
  let v_pair = H.fresh_var "lk_v_pair" in
  let v_tag = H.fresh_var "lk_v_tag" in
  let tag_ok = H.fresh_var "lk_v_tag_ok" in
  let k_tag = H.fresh_cont "lk_k_tag" in
  let voter = H.fresh_var "lk_voter" in
  let si_pair = H.fresh_var "lk_si_pair" in
  let si_tag = H.fresh_var "lk_si_tag" in
  let is_voting = H.fresh_var "lk_si_vote" in
  let k_vote = H.fresh_cont "lk_k_vote" in
  let si_fields = H.fresh_var "lk_si_fields" in
  (* Voter tag + exact arity, then jump to the policy body. *)
  let voter_check =
    H.bind_primop C.PUnConstrData [ C.TVar voter ] v_pair
      (H.bind_primop C.PFstPair [ C.TVar v_pair ] v_tag
         (C.TLetCont (k_tag, [ tag_ok ],
             C.TIf (C.TVar tag_ok,
               H.bind_primop C.PSndPair [ C.TVar v_pair ] v_flds
                 (H.validate_exact_list ~from_var:v_flds
                    ~expected:declared_arity ~reject:wrong_type_message
                    (C.TContApp (k_body, [ C.TVar v_flds ]))),
               C.TError wrong_type_message),
             C.TPrimApp
               ( C.PEq,
                 [ C.TVar v_tag; C.TValue (C.VInt declared_tag) ],
                 k_tag ))))
  in
  let voting_check =
    C.TLetCont (k_vote, [ is_voting ],
      C.TIf (C.TVar is_voting,
        H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields
          (H.validate_exact_list ~from_var:si_fields
             ~expected:1 ~reject:wrong_shape_message
             (H.access_field_at si_fields Schema.ScriptInfo.Voting.voter_idx
                voter voter_check)),
        C.TError wrong_shape_message),
      C.TPrimApp
        ( C.PEq, [ C.TVar si_tag; C.TValue (C.VInt Schema.ScriptInfo.voting_tag) ],
          k_vote ))
  in
  C.TLetCont (k_body, [ v_flds ], body ~flds:v_flds,
    H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair
      (H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag voting_check))

(** The proposing combinator's procedure decode (R3-XK): ScriptInfo must be
    the proposing shape — Constr 5 [Integer; ProposalProcedure], exact
    arity 2, the purpose the combinator fixes — and the proposal procedure
    (field 1) must match the DATUM-DECLARED record (the declared Constr
    tag + exact arity: the ProposalProcedure is itself Constr 0 [deposit;
    returnAddr; governanceAction], so a tag-0 three-field record declares
    exactly the procedure shape).  The policy's second parameter reads the
    procedure's declared fields (the deposit Integer and the return
    address key hash; the governance action is an opaque nested Constr —
    a concrete use of it fails the CEK, fail-closed).  A wrong-purpose
    ScriptInfo, a wrong ScriptInfo arity, or a procedure shape the
    declared record cannot have rejects fail-closed with a located CEK
    error. *)
let decode_proposing ~(declared_tag : int) ~(declared_arity : int)
    ~(declared_spelling : string) ~(scriptinfo : C.var)
    ~(body : flds:C.var -> C.term) : C.term =
  let wrong_shape_message =
    "karda proposingValidator: the ScriptInfo is not the proposing shape \
     (Constr 5 [Integer; ProposalProcedure]) — the combinator fixes the \
     purpose at its call site"
  in
  let wrong_type_message =
    Printf.sprintf
      "karda proposingValidator: the proposal procedure does not have the \
       declared record %s (expected Constr tag %d with exactly %d fields) \
       — the combinator fixes procedure type"
      declared_spelling declared_tag declared_arity
  in
  let k_body = H.fresh_cont "lk_k_body" in
  let p_flds = H.fresh_var "lk_p_flds" in
  let p_pair = H.fresh_var "lk_p_pair" in
  let p_tag = H.fresh_var "lk_p_tag" in
  let tag_ok = H.fresh_var "lk_p_tag_ok" in
  let k_tag = H.fresh_cont "lk_k_tag" in
  let procedure = H.fresh_var "lk_procedure" in
  let si_pair = H.fresh_var "lk_si_pair" in
  let si_tag = H.fresh_var "lk_si_tag" in
  let is_proposing = H.fresh_var "lk_si_prop" in
  let k_prop = H.fresh_cont "lk_k_prop" in
  let si_fields = H.fresh_var "lk_si_fields" in
  (* Procedure tag + exact arity, then jump to the policy body. *)
  let procedure_check =
    H.bind_primop C.PUnConstrData [ C.TVar procedure ] p_pair
      (H.bind_primop C.PFstPair [ C.TVar p_pair ] p_tag
         (C.TLetCont (k_tag, [ tag_ok ],
             C.TIf (C.TVar tag_ok,
               H.bind_primop C.PSndPair [ C.TVar p_pair ] p_flds
                 (H.validate_exact_list ~from_var:p_flds
                    ~expected:declared_arity ~reject:wrong_type_message
                    (C.TContApp (k_body, [ C.TVar p_flds ]))),
               C.TError wrong_type_message),
             C.TPrimApp
               ( C.PEq,
                 [ C.TVar p_tag; C.TValue (C.VInt declared_tag) ],
                 k_tag ))))
  in
  let proposing_check =
    C.TLetCont (k_prop, [ is_proposing ],
      C.TIf (C.TVar is_proposing,
        H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields
          (H.validate_exact_list ~from_var:si_fields
             ~expected:2 ~reject:wrong_shape_message
             (H.access_field_at si_fields Schema.ScriptInfo.Proposing.procedure_idx
                procedure procedure_check)),
        C.TError wrong_shape_message),
      C.TPrimApp
        ( C.PEq,
          [ C.TVar si_tag; C.TValue (C.VInt Schema.ScriptInfo.proposing_tag) ],
          k_prop ))
  in
  C.TLetCont (k_body, [ p_flds ], body ~flds:p_flds,
    H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair
      (H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag proposing_check))

(** The whole exported policy: ScriptContext decode → the purpose shape the
    combinator fixed (spending: Constr 1 + required-Just datum of the
    declared type; rewarding: Constr 2 [Credential] with the declared
    record's tag + arity; minting: the ScriptInfo's own Constr shape as the
    declared record fixes it; certifying: Constr 3 [Integer; TxCert] with
    the declared record's tag + arity on the TxCert; voting: Constr 4
    [Voter] likewise on the Voter; proposing: Constr 5 [Integer;
    ProposalProcedure] likewise on the ProposalProcedure; R2: no purpose
    check; R1: no context decode at all) → the policy statements → the
    Boolean→Unit boundary. *)
let build_policy ~(path : string) ~(source : string) (checked : checked_program)
    : Compile.compile_outcome =
  let stmts = checked.cp_stmts in
  let final = checked.cp_final in
  let declared = checked.cp_declared in
  let combinator_name = kind_name checked.cp_kind in
  (* R1/R2 declare no datum type, so the boundary message names the rule. *)
  let policy_noun =
    match checked.cp_kind with
    | KNoPurpose -> "no-purpose"
    | KAnyPurpose -> "any-purpose"
    | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing ->
        declared
  in
  let policy_false_message =
    Printf.sprintf
      "karda %s: the policy returned 0b (%s policy — the \
       Boolean-to-Unit conversion is combinator boundary work)"
      combinator_name policy_noun
  in
  let bool_boundary result =
    C.TIf (C.TVar result,
      C.THalt (C.TValue C.VUnit),
      C.TError policy_false_message)
  in
  let body ~(txinfo : C.var) ~(scriptinfo : C.var) ~(redeemer : C.var)
      : C.term =
    let decode =
      match checked.cp_kind with
      | KSpending -> decode_datum ~declared_tag:checked.cp_tag
            ~declared_arity:checked.cp_arity ~declared_spelling:declared
            ~scriptinfo
      | KRewarding -> decode_credential ~declared_tag:checked.cp_tag
            ~declared_arity:checked.cp_arity ~declared_spelling:declared
            ~scriptinfo
      | KMinting -> decode_minting ~declared_tag:checked.cp_tag
            ~declared_arity:checked.cp_arity ~declared_spelling:declared
            ~scriptinfo
      | KCertifying -> decode_certifying ~declared_tag:checked.cp_tag
            ~declared_arity:checked.cp_arity ~declared_spelling:declared
            ~scriptinfo
      | KVoting -> decode_voting ~declared_tag:checked.cp_tag
            ~declared_arity:checked.cp_arity ~declared_spelling:declared
            ~scriptinfo
      | KProposing -> decode_proposing ~declared_tag:checked.cp_tag
            ~declared_arity:checked.cp_arity ~declared_spelling:declared
            ~scriptinfo
      | KAnyPurpose ->
          (* R2 decodes the context and has no purpose check. The checker
             leaves no datum-field reads (no datum parameter), so the
             field list is an unused placeholder. *)
          fun ~body ->
            let flds = H.fresh_var "lk_unused_flds" in
            body ~flds
      | KNoPurpose ->
          invalid_arg "locked_surface: R1 never decodes a context shape"
    in
    (* R2 alone reads the redeemer cell (LRedeemer lowers through it). *)
    let init_env =
      match checked.cp_kind with
      | KAnyPurpose -> [ (redeemer_name, redeemer, RData) ]
      | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing
      | KNoPurpose ->
          []
    in
    let policy_body ~flds ~own_policy =
      emit_stmts ~path ~env:init_env ~datum_flds:flds ~txinfo ~own_policy
        stmts final ~k_result:bool_boundary
    in
    if checked.cp_mentions_mint then
      (* The policy body reads the minted value: derive the own policy id
         from the context once (FAM-2 — identity from the ScriptInfo, never
         a literal), then run the policy against it.  Under the minting
         combinator the decode ALREADY fixed the ScriptInfo shape, so the
         own policy id is the declared field-0 read — no second dispatch. *)
      (match checked.cp_kind with
       | KMinting ->
           decode ~body:(fun ~flds ->
               let own = H.fresh_var "lk_own_policy" in
               H.access_field_at flds
                 Schema.ScriptInfo.Minting.currency_symbol_idx own
                 (policy_body ~flds ~own_policy:(Some own)))
       | KSpending | KRewarding | KCertifying | KVoting | KProposing
       | KAnyPurpose ->
           decode ~body:(fun ~flds ->
               derive_own_policy ~txinfo ~scriptinfo ~found:(fun own ->
                   policy_body ~flds ~own_policy:(Some own)))
       | KNoPurpose ->
           invalid_arg "locked_surface: R1 never reads the minted value")
    else
      (* No mint view: lower exactly as before (no identity walk). *)
      decode ~body:(fun ~flds -> policy_body ~flds ~own_policy:None)
  in
  let cps_program =
    let program_name =
      match checked.cp_kind with
      | KSpending -> "karda-locked-surface"
      | KRewarding -> "karda-locked-rewarding"
      | KMinting -> "karda-locked-minting"
      | KCertifying -> "karda-locked-certifying"
      | KVoting -> "karda-locked-voting"
      | KProposing -> "karda-locked-proposing"
      | KNoPurpose -> "karda-locked-validator"
      | KAnyPurpose -> "karda-locked-any"
    in
    match checked.cp_kind with
    | KNoPurpose ->
        (* R1: the script ignores its argument and decodes nothing — the
           closed policy value alone (the c00_accept shape for 1b). The
           placeholder variables stay unreferenced: the checker leaves no
           context reads in an R1 body. *)
        let flds = H.fresh_var "lk_unused_flds" in
        let txinfo = H.fresh_var "lk_unused_tx" in
        Cps_builder.program ~name:program_name ~params:[ "ctx" ]
          ~body:
            (emit_stmts ~path ~env:[] ~datum_flds:flds ~txinfo
               ~own_policy:None stmts final ~k_result:bool_boundary)
          ()
    | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing
    | KAnyPurpose ->
        Cps_builder.program ~name:program_name ~params:[ "ctx" ]
          ~body:(bind_context ~path ~body) ()
  in
  let backend_purpose =
    match checked.cp_kind with
    | KSpending -> Some Cabol_kernel.Script_context.Spending
    | KRewarding -> Some Cabol_kernel.Script_context.Rewarding
    | KMinting -> Some Cabol_kernel.Script_context.Minting
    | KCertifying -> Some Cabol_kernel.Script_context.Certifying
    | KVoting -> Some Cabol_kernel.Script_context.Voting
    | KProposing -> Some Cabol_kernel.Script_context.Proposing
    | KNoPurpose | KAnyPurpose -> None
  in
  let input : Backend_input.t =
    { Backend_input.program = cps_program;
      source_files = [ { Backend_input.path; content = Some source } ];
      field_strategy = Backend_input.No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = backend_purpose;
      source_map_locs = None }
  in
  let config =
    let c = Backend_config.default () in
    { c with
      Backend_config.language_id = "karda";
      language_version = "0.0.0";
      compiler_version = "karda-locked-surface";
      deterministic_seed = "karda-locked-surface";
      residual_mode = Some Arts.Residual;
      emit_source_map = true }
  in
  Compile.compile_from_cps config input
