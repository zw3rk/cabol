(* Karda locked surface: the purpose decoder and policy assembly
   (M2 split; M4: one generic decoder driven by the declaration). *)
open Locked_ast
open Locked_emit
(* [Schema] arrives via Locked_emit: Plutus V3 shapes come from the
   primitive table only (M4). *)

(* M4: the generic subject decode, driven by the combinator declaration.
    The ScriptInfo must be the declared SI shape (Constr [si_tag] with
    exactly [si_arity] fields); the subject cell must match the declared
    record's Constr tag and exact arity. The subject rule selects the
    cell: [SSelf] checks the ScriptInfo's OWN shape against the declared
    record (the minting law — the declared record fixes the minting
    purpose, and the policy reads the ScriptInfo's own field list);
    [SField]/[SJustField] read the cell off an SI field, the latter
    through the required-Just unwrap (Nothing, a non-Just tag, or a Just
    without exactly one field rejects fail-closed). Continuations are
    defined immediately around their unique jump site; [k_body] scopes
    the whole dispatch. *)
let decode_subject ~(combinator : string) ~(noun : string) ~(si_tag : int)
    ~(si_arity : int) ~(subject : subject) ~(declared_tag : int)
    ~(declared_arity : int) ~(declared_spelling : string)
    ~(scriptinfo : C.var) ~(body : flds:C.var -> C.term) : C.term =
  let wrong_shape_message =
    Printf.sprintf
      "karda %s: the ScriptInfo is not Constr %d with exactly %d fields — \
       the combinator fixes the purpose at its call site"
      combinator si_tag si_arity
  in
  let wrong_self_message =
    Printf.sprintf
      "karda %s: the ScriptInfo does not have the declared record %s \
       (expected Constr tag %d with exactly %d fields) — the combinator \
       fixes the purpose at its call site"
      combinator declared_spelling declared_tag declared_arity
  in
  let wrong_type_message =
    Printf.sprintf
      "karda %s: the %s does not have the declared type %s (expected \
       Constr tag %d with exactly %d fields) — the combinator fixes %s type"
      combinator noun declared_spelling declared_tag declared_arity noun
  in
  let absent_message =
    Printf.sprintf
      "karda %s: the required-Just %s is absent (the combinator fixes %s \
       presence: a required-Just %s is demanded)"
      combinator noun noun noun
  in
  let just_arity_message =
    Printf.sprintf
      "karda %s: the Just %s does not carry exactly one field \
       (AUTH:932-936: Just has exactly one field)" combinator noun
  in
  let k_body = H.fresh_cont "lk_k_body" in
  let k_flds = H.fresh_var "lk_k_flds" in
  let si_pair = H.fresh_var "lk_si_pair" in
  let si_tag_v = H.fresh_var "lk_si_tag" in
  let si_fields = H.fresh_var "lk_si_fields" in
  (* One cell against the declared record: Constr tag + exact arity, then
     jump to the policy body with the field list. *)
  let check_cell ~(cell : C.var) : C.term =
    let c_pair = H.fresh_var "lk_c_pair" in
    let c_tag = H.fresh_var "lk_c_tag" in
    let tag_ok = H.fresh_var "lk_c_tag_ok" in
    let k_tag = H.fresh_cont "lk_k_tag" in
    let c_flds = H.fresh_var "lk_c_flds" in
    H.bind_primop C.PUnConstrData [ C.TVar cell ] c_pair
      (H.bind_primop C.PFstPair [ C.TVar c_pair ] c_tag
         (C.TLetCont (k_tag, [ tag_ok ],
             C.TIf (C.TVar tag_ok,
               H.bind_primop C.PSndPair [ C.TVar c_pair ] c_flds
                 (H.validate_exact_list ~from_var:c_flds
                    ~expected:declared_arity ~reject:wrong_type_message
                    (C.TContApp (k_body, [ C.TVar c_flds ]))),
               C.TError wrong_type_message),
             C.TPrimApp
               ( C.PEq, [ C.TVar c_tag; C.TValue (C.VInt declared_tag) ],
                 k_tag ))))
  in
  (* The SI tag + exact arity, then the subject extraction. *)
  let si_dispatch ~(expected_tag : int) ~(expected_arity : int)
      ~(reject : string) ~(fields_term : C.term) : C.term =
    let is_shape = H.fresh_var "lk_si_shape" in
    let k_shape = H.fresh_cont "lk_k_shape" in
    C.TLetCont (k_shape, [ is_shape ],
      C.TIf (C.TVar is_shape,
        H.bind_primop C.PSndPair [ C.TVar si_pair ] si_fields
          (H.validate_exact_list ~from_var:si_fields ~expected:expected_arity
             ~reject fields_term),
        C.TError reject),
      C.TPrimApp
        ( C.PEq, [ C.TVar si_tag_v; C.TValue (C.VInt expected_tag) ], k_shape ))
  in
  let unpack_si (dispatch : C.term) : C.term =
    H.bind_primop C.PUnConstrData [ C.TVar scriptinfo ] si_pair
      (H.bind_primop C.PFstPair [ C.TVar si_pair ] si_tag_v dispatch)
  in
  match subject with
  | SSelf ->
      (* The minting law: the ScriptInfo's own shape against the declared
         record; the policy reads the ScriptInfo's own field list. *)
      C.TLetCont (k_body, [ k_flds ], body ~flds:k_flds,
        unpack_si
          (si_dispatch ~expected_tag:declared_tag
             ~expected_arity:declared_arity ~reject:wrong_self_message
             ~fields_term:(C.TContApp (k_body, [ C.TVar si_fields ]))))
  | SField idx ->
      let cell = H.fresh_var "lk_subject" in
      C.TLetCont (k_body, [ k_flds ], body ~flds:k_flds,
        unpack_si
          (si_dispatch ~expected_tag:si_tag ~expected_arity:si_arity
             ~reject:wrong_shape_message
             ~fields_term:
               (H.access_field_at si_fields idx cell (check_cell ~cell))))
  | SJustField idx ->
      let maybe_d = H.fresh_var "lk_maybe_d" in
      let m_pair = H.fresh_var "lk_m_pair" in
      let m_tag = H.fresh_var "lk_m_tag" in
      let is_just = H.fresh_var "lk_is_just" in
      let k_just = H.fresh_cont "lk_k_just" in
      let m_flds = H.fresh_var "lk_m_flds" in
      let m_empty = H.fresh_var "lk_m_empty" in
      let k_empty = H.fresh_cont "lk_k_empty" in
      let datum = H.fresh_var "lk_datum" in
      let just_branch =
        H.bind_primop C.PSndPair [ C.TVar m_pair ] m_flds
          (C.TLetCont (k_empty, [ m_empty ],
              C.TIf (C.TVar m_empty, C.TError absent_message,
                H.validate_exact_list ~from_var:m_flds ~expected:1
                  ~reject:just_arity_message
                  (H.bind_primop C.PHeadList [ C.TVar m_flds ] datum
                     (check_cell ~cell:datum))),
              C.TPrimApp (C.PNullList, [ C.TVar m_flds ], k_empty)))
      in
      let maybe_check =
        C.TLetCont (k_just, [ is_just ],
          C.TIf (C.TVar is_just, just_branch, C.TError absent_message),
          C.TPrimApp
            ( C.PEq, [ C.TVar m_tag; C.TValue (C.VInt Schema.Maybe.just_tag) ],
              k_just ))
      in
      C.TLetCont (k_body, [ k_flds ], body ~flds:k_flds,
        unpack_si
          (si_dispatch ~expected_tag:si_tag ~expected_arity:si_arity
             ~reject:wrong_shape_message
             ~fields_term:
               (H.access_field_at si_fields idx maybe_d
                  (H.bind_primop C.PUnConstrData [ C.TVar maybe_d ] m_pair
                     (H.bind_primop C.PFstPair [ C.TVar m_pair ] m_tag
                        maybe_check)))))

(** The whole exported policy: ScriptContext decode → the declared subject
    decode (the SI shape and subject cell the combinator declaration fixed;
    R2: no purpose check; R1: no context decode at all) → the policy
    statements → the Boolean→Unit boundary. *)
let build_policy ~(path : string) ~(source : string) (checked : checked_program)
    : Compile.compile_outcome =
  let stmts = checked.cp_stmts in
  let final = checked.cp_final in
  let declared = checked.cp_declared in
  let combinator_name = checked.cp_combinator in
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
      | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing ->
          decode_subject ~combinator:checked.cp_combinator
            ~noun:checked.cp_noun ~si_tag:checked.cp_si_tag
            ~si_arity:checked.cp_si_arity ~subject:checked.cp_subject
            ~declared_tag:checked.cp_tag ~declared_arity:checked.cp_arity
            ~declared_spelling:declared ~scriptinfo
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
