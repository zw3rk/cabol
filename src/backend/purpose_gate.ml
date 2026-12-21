(** S-02: the ScriptInfo purpose gate. See the interface for why it is shared. *)

module C = Cabol_cps.Cps_ast
module P = Cabol_common.Plutus_v3

exception Purpose_gate_error of string

type purpose =
  | Spending
  | Minting
  | Rewarding
  | Certifying
  | Voting
  | Proposing

let v sp name = Cps_builder.var sp name
let i sp n = Cps_builder.int sp n

(** The ScriptInfo shape a purpose must present: constructor tag and arity.

    Spending is [Constr 1 [TxOutRef; Maybe Datum]] and Minting is
    [Constr 0 [CurrencySymbol]], so the two differ in both tag and arity and
    neither can satisfy the other's gate. *)
let guard_shape = function
  | Spending -> (P.ScriptInfo.spending_tag, 2)
  | Minting -> (P.ScriptInfo.minting_tag, 1)
  | Rewarding -> (P.ScriptInfo.rewarding_tag, 1)
  | Certifying -> (P.ScriptInfo.certifying_tag, 2)
  | Voting -> (P.ScriptInfo.voting_tag, 1)
  | Proposing -> (P.ScriptInfo.proposing_tag, 2)

module PP = Cabol_common.Purpose_payload

(** Binder pool for the payload section of [gate_term_core]: a distinct
    [pz] prefix keeps payload binders clear of both the body and the tag
    walk's [z]-names. Defined here (rather than in the injected names
    module) because only this file uses it. Lane 48r3 B2: the TxInfo
    envelope walk costs one binder sextet per field plus the entry
    guards, so the pool grows 128 -> 256. *)
let for_payload_body ~body =
  Purpose_gate_names.(fresh_names ~prefix:"pz" (term_names body) 256)

let pp_purpose = function
  | Spending -> PP.Spending
  | Minting -> PP.Minting
  | Rewarding -> PP.Rewarding
  | Certifying -> PP.Certifying
  | Voting -> PP.Voting
  | Proposing -> PP.Proposing

let kind_code : PP.kind -> int = function
  | PP.Data_constr -> 0
  | PP.Data_map -> 1
  | PP.Data_list -> 2
  | PP.Data_int -> 3
  | PP.Data_bytes -> 4

(** Convert the kernel purpose carried in [Backend_input.purpose] (set by
    every frontend) to the gate's purpose, so a declared purpose can gate
    its residual without a second translation layer drifting from the first.

    Total: both types name exactly the six V3 script purposes. Unknown /
    unstateable purposes do not exist here — a gate built from this value
    fails closed on any ScriptInfo that does not match the declared shape. *)
let of_kernel_purpose (p : Cabol_kernel.Script_context.purpose) : purpose =
  match p with
  | Cabol_kernel.Script_context.Spending -> Spending
  | Cabol_kernel.Script_context.Minting -> Minting
  | Cabol_kernel.Script_context.Rewarding -> Rewarding
  | Cabol_kernel.Script_context.Certifying -> Certifying
  | Cabol_kernel.Script_context.Voting -> Voting
  | Cabol_kernel.Script_context.Proposing -> Proposing

(** Ledger-context opt-out for the purpose gate (lane 96 r4, ruling 18).
    See the interface for the contract. *)
type ledger_checks =
  [ `All
  | `Purpose_tag_only
  ]

(** Validate ScriptContext field 2 and then run [body] unchanged.

    Extracts the ScriptInfo, requires the constructor tag and field count of
    [purpose], and only then reaches [body]. The prefix dominates the body, so
    no business logic can run before the purpose is proven. [body] is spliced
    as an untouched subtree — nothing inside it is rewritten.

    Lane 63: with [~payload:true] the gate additionally proves the
    per-purpose ScriptInfo payload on the values its own walk already
    unpacks (the TxInfo envelope and each ScriptInfo field against the
    shared purpose-payload table), instead of a separate pre-walk
    re-decoding ScriptContext / ScriptInfo / TxOutRef / Maybe ahead of
    this one. The check set is exactly the old separate pre-walk's, in the same
    order relative to the body, with every failure the same error term;
    only the duplicate context and ScriptInfo walks are gone. [payload]
    is required (not optional) so no unerasable optional stands before
    the labeled body (warning 16); the thin wrappers below fix it. Call
    sites pass [~payload:true] to the term finalizer instead of wrapping
    the discharged program in the removed pre-walk. *)
let[@warning "-16"] gate_term_core ~sp ~context_var ~reject ~reject_tag
    ~purpose ~payload ~spent_ref ?reject_term_opt ~(body : C.term) =
  (* Lane 96 r4 item 2b: the fused spent-reference check only exists on the
     Spending gate's plain walk. Anything else is a programming error, failed
     here rather than silently discharging without the recorded check. *)
  (match spent_ref with
   | None -> ()
   | Some _ ->
       if payload then
         raise (Purpose_gate_error
           "Purpose_gate.gate_term_core: spent_ref with payload (the plain \
            walk only)");
       if purpose <> Spending then
         raise (Purpose_gate_error
           "Purpose_gate.gate_term_core: spent_ref requires Spending"));
  (* Lane 88 (B1): when [reject_term_opt] is [Some t], every guard failure
     runs [t] instead of the located error, so a purpose-gated leg composes
     under [or]/[not]/[if] exactly like an unguarded check. [None] keeps the
     established error terms bit-identically. *)
  let reject_term =
    match reject_term_opt with
    | Some t -> t
    | None -> Cps_builder.error sp reject
  in
  (* Lane 63r2 N3: the tag legs (the old outer tag gate's check set) reject
     with [reject_tag]; the payload legs (the old pre-walk's set) with
     [reject]. Same text shares one node, so single-text callers are
     byte-identical to before. *)
  let reject_tag_term =
    match reject_term_opt with
    | Some t -> t
    | None ->
        if reject_tag = reject then reject_term
        else Cps_builder.error sp reject_tag
  in
  let table = PP.spec (pp_purpose purpose) in
  (* Lane 63: binder pool for the payload section below. The tag walk
     further below draws exactly the 38 [for_body] names in the same
     order as before, so tag-gate evidence is unchanged; the payload
     section draws from this disjoint [pz] pool, exactly as the old
     pre-walk did. *)
  let pool = ref (for_payload_body ~body) in
  let fresh () =
    match !pool with
    | name :: rest ->
        pool := rest;
        name
    | [] -> raise (Purpose_gate_error "Purpose_gate.gate_term_core: name pool exhausted")
  in
  let pv name = Cps_builder.var sp name in
  let bind1 prim args name next =
    let k = fresh () in
    Cps_builder.letcont sp k [ name ] next
      (Cps_builder.prim sp prim args k)
  in
  (* Kind test: [chooseData] with [true] only in the wanted branch.
     [next] is a thunk: the continuation term is built once, when the
     kind test passes during gate construction. *)
  let expect_kind reject_term cell want next =
    let k = fresh () and ok = fresh () in
    let branch i = Cps_builder.bool sp (i = want) in
    Cps_builder.letcont sp k [ ok ]
      (Cps_builder.if_ sp (pv ok) (next ()) reject_term)
      (Cps_builder.prim sp C.PChooseData
         [ pv cell; branch 0; branch 1; branch 2; branch 3; branch 4;
           branch 5 ]
         k)
  in
  (* Null-proven exact walk: [fields] has exactly [n] elements, binding
     each head; [k] receives their names. [rej] is the error term a
     short/long list ends in: the payload legs pass the payload reject,
     the ScriptInfo-arity leg the tag reject. *)
  let rec take_fields rej fields n k =
    if n = 0 then
      let kk = fresh () and is_null = fresh () in
      Cps_builder.letcont sp kk [ is_null ]
        (Cps_builder.if_ sp (pv is_null) (k []) rej)
        (Cps_builder.prim sp C.PNullList [ pv fields ] kk)
    else
      let null_k = fresh () and is_null = fresh () in
      Cps_builder.letcont sp null_k [ is_null ]
        (Cps_builder.if_ sp (pv is_null) rej
           (let head = fresh () and head_k = fresh () in
            let tail = fresh () and tail_k = fresh () in
            Cps_builder.letcont sp head_k [ head ]
              (Cps_builder.letcont sp tail_k [ tail ]
                 (take_fields rej tail (n - 1) (fun rest -> k (head :: rest)))
                 (Cps_builder.prim sp C.PTailList [ pv fields ] tail_k))
              (Cps_builder.prim sp C.PHeadList [ pv fields ] head_k)))
        (Cps_builder.prim sp C.PNullList [ pv fields ] null_k)
  in
  let with_pair cell k =
    let pair = fresh () in
    bind1 C.PUnConstrData [ pv cell ] pair (k pair)
  in
  (* Tag test on an already-unwrapped pair ([next] is the built
     continuation term). *)
  let expect_tag_on reject_term tagv want next =
    let eq_k = fresh () and eq = fresh () in
    Cps_builder.letcont sp eq_k [ eq ]
      (Cps_builder.if_ sp (pv eq) next reject_term)
      (Cps_builder.prim sp C.PEq [ pv tagv; Cps_builder.int sp want ] eq_k)
  in
  (* Disjunction over [tags]: the first matching tag runs [next];
     anything else falls through to the next tag, and an empty list (or
     no match) rejects. [next] is bound once under a nullary join
     continuation and cont-applied from every matching tag, so a
     multi-tag disjunction does not splice the whole program body once
     per tag. *)
  let expect_tag_in_on reject_term tagv tags next =
    let join_k = fresh () in
    let join_app = Cps_builder.cont_app sp join_k [] in
    let rec check = function
      | [] -> reject_term
      | tag :: rest ->
          let eq_k = fresh () and eq = fresh () in
          Cps_builder.letcont sp eq_k [ eq ]
            (Cps_builder.if_ sp (pv eq) join_app (check rest))
            (Cps_builder.prim sp C.PEq
               [ pv tagv; Cps_builder.int sp tag ] eq_k)
    in
    Cps_builder.letcont sp join_k [] next (check tags)
  in
  let expect_tag_lt_on reject_term tagv bound next =
    let lt_k = fresh () and ok = fresh () in
    Cps_builder.letcont sp lt_k [ ok ]
      (Cps_builder.if_ sp (pv ok) (next ()) reject_term)
      (Cps_builder.prim sp C.PLt [ pv tagv; Cps_builder.int sp bound ] lt_k)
  in
  (* One nested shape against its Data value. *)
  let rec check_nested reject_term (nested : PP.nested) cell next =
    match nested with
    | PP.Txoutref ->
        expect_kind reject_term cell 0 (fun () ->
            with_pair cell (fun pair ->
                let tag_k = fresh () and tagv = fresh () in
                let fields_k = fresh () and fields = fresh () in
                Cps_builder.letcont sp tag_k [ tagv ]
                  (Cps_builder.letcont sp fields_k [ fields ]
                     (expect_tag_on reject_term tagv PP.txoutref_tag
                        (take_fields reject_term fields PP.txoutref_arity
                           (function
                             | [ txid; idx ] ->
                                 expect_kind reject_term txid
                                   (kind_code PP.Data_bytes) (fun () ->
                                   expect_kind reject_term idx
                                     (kind_code PP.Data_int)
                                     (fun () -> next ()))
                             | _ -> reject_term)))
                     (Cps_builder.prim sp C.PSndPair [ pv pair ] fields_k))
                  (Cps_builder.prim sp C.PFstPair [ pv pair ] tag_k)))
    | PP.Credential ->
        expect_kind reject_term cell 0 (fun () ->
            with_pair cell (fun pair ->
                let tag_k = fresh () and tagv = fresh () in
                let fields_k = fresh () and fields = fresh () in
                Cps_builder.letcont sp tag_k [ tagv ]
                  (Cps_builder.letcont sp fields_k [ fields ]
                     (expect_tag_in_on reject_term tagv PP.credential_tags
                        (take_fields reject_term fields PP.credential_arity
                           (function
                             | [ hash ] ->
                                 expect_kind reject_term hash
                                   (kind_code PP.credential_field_kind)
                                   (fun () -> next ())
                             | _ -> reject_term)))
                     (Cps_builder.prim sp C.PSndPair [ pv pair ] fields_k))
                  (Cps_builder.prim sp C.PFstPair [ pv pair ] tag_k)))
    | PP.Maybe_datum ->
        expect_kind reject_term cell 0 (fun () ->
            with_pair cell (fun pair ->
                let tag_k = fresh () and tagv = fresh () in
                let fields_k = fresh () and fields = fresh () in
                let just_eq_k = fresh () and is_just = fresh () in
                let nothing_eq_k = fresh () and is_nothing = fresh () in
                Cps_builder.letcont sp tag_k [ tagv ]
                  (Cps_builder.letcont sp fields_k [ fields ]
                     (Cps_builder.letcont sp just_eq_k [ is_just ]
                        (Cps_builder.if_ sp (pv is_just)
                           (take_fields reject_term fields PP.maybe_just_arity (fun _ ->
                                next ()))
                           (Cps_builder.letcont sp nothing_eq_k [ is_nothing ]
                              (Cps_builder.if_ sp (pv is_nothing)
                                 (take_fields reject_term fields PP.maybe_nothing_arity
                                    (fun _ -> next ()))
                                 reject_term)
                              (Cps_builder.prim sp C.PEq
                                 [ pv tagv
                                 ; Cps_builder.int sp PP.maybe_nothing_tag
                                 ]
                                 nothing_eq_k)))
                        (Cps_builder.prim sp C.PEq
                           [ pv tagv; Cps_builder.int sp PP.maybe_just_tag ]
                           just_eq_k))
                     (Cps_builder.prim sp C.PSndPair [ pv pair ] fields_k))
                  (Cps_builder.prim sp C.PFstPair [ pv pair ] tag_k)))
    | PP.Txcert ->
        expect_kind reject_term cell 0 (fun () ->
            with_pair cell (fun pair ->
                let tag_k = fresh () and tagv = fresh () in
                Cps_builder.letcont sp tag_k [ tagv ]
                  (expect_tag_lt_on reject_term tagv PP.txcert_tag_bound
                     (fun () -> next ()))
                  (Cps_builder.prim sp C.PFstPair [ pv pair ] tag_k)))
    | PP.Voter ->
        expect_kind reject_term cell 0 (fun () ->
            with_pair cell (fun pair ->
                let tag_k = fresh () and tagv = fresh () in
                Cps_builder.letcont sp tag_k [ tagv ]
                  (expect_tag_lt_on reject_term tagv PP.voter_tag_bound
                     (fun () -> next ()))
                  (Cps_builder.prim sp C.PFstPair [ pv pair ] tag_k)))
    | PP.Gov_action ->
        expect_kind reject_term cell 0 (fun () ->
            with_pair cell (fun pair ->
                let tag_k = fresh () and tagv = fresh () in
                Cps_builder.letcont sp tag_k [ tagv ]
                  (expect_tag_lt_on reject_term tagv PP.gov_action_tag_bound
                     (fun () -> next ()))
                  (Cps_builder.prim sp C.PFstPair [ pv pair ] tag_k)))
    | PP.Proposal_procedure ->
        expect_kind reject_term cell 0 (fun () ->
            with_pair cell (fun pair ->
                let tag_k = fresh () and tagv = fresh () in
                let fields_k = fresh () and fields = fresh () in
                Cps_builder.letcont sp tag_k [ tagv ]
                  (Cps_builder.letcont sp fields_k [ fields ]
                     (expect_tag_on reject_term tagv PP.proposal_procedure_tag
                        (take_fields reject_term fields PP.proposal_procedure_arity
                           (function
                             | [ deposit; return_addr; action ] ->
                                 expect_kind reject_term deposit
                                   (kind_code PP.proposal_deposit_kind)
                                   (fun () ->
                                     check_nested reject_term PP.Credential
                                       return_addr
                                       (fun () ->
                                         check_nested reject_term PP.Gov_action
                                           action
                                           (fun () -> next ())))
                             | _ -> reject_term)))
                     (Cps_builder.prim sp C.PSndPair [ pv pair ] fields_k))
                  (Cps_builder.prim sp C.PFstPair [ pv pair ] tag_k)))
  in
  (* One spec field against its value. *)
  let check_field reject_term (field : PP.field) cell next =
    match field.PP.nested with
    | None ->
        expect_kind reject_term cell
          (kind_code field.PP.kind)
          next
    | Some nested ->
        (* Lane 48r3 C1: every nested field is [Data_constr] and every
           nested handler kind-tests [cell] itself, so the field-level
           test would only re-prove the same property. The handler's own
           test stays the single check. *)
        check_nested reject_term nested cell (fun () -> next ())
  in
  (* Lane 63: all payload fields against the table, ending in [body]. *)
  let rec check_all reject_term fs vs =
    match (fs, vs) with
    | ([], []) -> body
    | (f :: frest, v :: vrest) ->
        check_field reject_term f v (fun () -> check_all reject_term frest vrest)
    | (_, _) -> reject_term
  in
  (* Lane 63: the context tag (0) and exact triple arity, restoring the
     separate pre-walk's check set: the tag walk above proves at-least-3
     and never reads the context tag. Both run only with [payload]. *)
  let check_ctx_tag c_pair next =
    let tag_k = fresh () and tagv = fresh () in
    Cps_builder.letcont sp tag_k [ tagv ]
      (expect_tag_on reject_term tagv 0 next)
      (Cps_builder.prim sp C.PFstPair [ pv c_pair ] tag_k)
  in
  let check_ctx_arity c_t2 next =
    let tail_k = fresh () and tail = fresh () in
    let null_k = fresh () and is_null = fresh () in
    Cps_builder.letcont sp tail_k [ tail ]
      (Cps_builder.letcont sp null_k [ is_null ]
         (Cps_builder.if_ sp (pv is_null) next reject_term)
         (Cps_builder.prim sp C.PNullList [ pv tail ] null_k))
      (Cps_builder.prim sp C.PTailList [ pv c_t2 ] tail_k)
  in
  (* Lane 48r3 B2: the TxInfo envelope (tag 0, exactly 16 Conway fields,
     as CardaLog checks) is validated here; TxInfo field contents stay
     readers' business, as in the CardaLog gate. *)
  let check_tx_info tx_info next =
    expect_kind reject_term tx_info 0 (fun () ->
        with_pair tx_info (fun tx_pair ->
            let tag_k = fresh () and tagv = fresh () in
            let fields_k = fresh () and fields = fresh () in
            Cps_builder.letcont sp tag_k [ tagv ]
              (Cps_builder.letcont sp fields_k [ fields ]
                 (expect_tag_on reject_term tagv PP.txinfo_tag
                    (take_fields reject_term fields PP.txinfo_arity (fun _ -> next ())))
                 (Cps_builder.prim sp C.PSndPair [ pv tx_pair ] fields_k))
              (Cps_builder.prim sp C.PFstPair [ pv tx_pair ] tag_k)))
  in
  match Purpose_gate_names.for_body ~body with
  | [ c_uc_k; c_pair; c_snd_k; c_fields;
      c_n1_k; c_n1; c_t1_k; c_t1; c_n2_k; c_n2; c_t2_k; c_t2;
      si_k; si; si_uc_k; si_pair; si_tag_k; si_tag; tag_eq_k; tag_eq;
      si_snd_k; si_fields;
      si_n1_k; si_n1; si_t1_k; si_t1; si_n2_k; si_n2; si_t2_k; si_t2;
      two_k; two; c_kind_k; c_kind; si_hn_k; si_hn; si_kind_k; si_kind ] ->
      let expected_tag, expected_fields = guard_shape purpose in
      (* Null-proven step: [current] must be non-empty, else the error
         term (a short list errors here instead of faulting the tail
         builtin); then step the tail and continue. *)
      let step null_k is_null tail_k tail current continue =
        Cps_builder.letcont sp null_k [ is_null ]
          (Cps_builder.if_ sp (v sp is_null) reject_tag_term
             (Cps_builder.letcont sp tail_k [ tail ] continue
                (Cps_builder.prim sp C.PTailList [ v sp current ] tail_k)))
          (Cps_builder.prim sp C.PNullList [ v sp current ] null_k)
      in
      (* Exactly [steps] tails, then the list must be empty: a short
         list errors on its missing tail, a long one on the emptiness
         check. The final emptiness names are shared by both walks. *)
      let tails steps current finish =
        let rec walk current = function
          | [] ->
              Cps_builder.letcont sp two_k [ two ]
                (Cps_builder.if_ sp (v sp two) finish reject_tag_term)
                (Cps_builder.prim sp C.PNullList [ v sp current ] two_k)
          | (null_k, is_null, tail_k, tail) :: rest ->
              step null_k is_null tail_k tail current (walk tail rest)
        in
        walk current steps
      in
      let si_tails_plain =
        tails
          (List.filteri
             (fun index _ -> index < expected_fields)
             [ (si_n1_k, si_n1, si_t1_k, si_t1);
               (si_n2_k, si_n2, si_t2_k, si_t2) ])
          si_fields
          (match spent_ref with
           | None -> body
           | Some (spent_sp, spent_reject) ->
               (* Lane 96 r4 item 2b: [si_fields] is proven exactly
                  [expected_fields] (2 for Spending) above, so its head is
                  the spent TxOutRef and cannot fault. Prove it a
                  well-formed reference in this same walk instead of
                  re-decoding ScriptContext/ScriptInfo around the gate.
                  Failures reject with the spent message at the spent
                  site; the check set is [check_nested PP.Txoutref]'s. *)
               let spent_reject_term =
                 Cps_builder.error spent_sp spent_reject
               in
               let ref_null_k = fresh () and ref_null = fresh () in
               let ref_k = fresh () and ref_value = fresh () in
               Cps_builder.letcont spent_sp ref_null_k [ ref_null ]
                 (Cps_builder.if_ spent_sp (pv ref_null) spent_reject_term
                    (Cps_builder.letcont spent_sp ref_k [ ref_value ]
                       (check_nested spent_reject_term PP.Txoutref
                          ref_value (fun () -> body))
                       (Cps_builder.prim spent_sp C.PHeadList [ pv si_fields ]
                          ref_k)))
                 (Cps_builder.prim spent_sp C.PNullList [ pv si_fields ]
                    ref_null_k))
      in
      (* Lane 63: with [payload] the arity walk above is replaced by a
         binding walk over the same already-unpacked [si_fields] list,
         proving each payload field against the table before the body.
         Without [payload] the walk above stands unchanged. *)
      let si_tails =
        if payload then
          take_fields reject_tag_term si_fields
            (List.length table.PP.fields)
            (fun si_values ->
              check_all reject_term table.PP.fields si_values)
        else si_tails_plain
      in
      let si_snd =
        Cps_builder.letcont sp si_snd_k [ si_fields ] si_tails
          (Cps_builder.prim sp C.PSndPair [ v sp si_pair ] si_snd_k)
      in
      let tag_check =
        Cps_builder.letcont sp tag_eq_k [ tag_eq ]
          (Cps_builder.if_ sp (v sp tag_eq) si_snd reject_tag_term)
          (Cps_builder.prim sp C.PEq
             [ v sp si_tag; i sp expected_tag ] tag_eq_k)
      in
      let si_tag_body =
        Cps_builder.letcont sp si_tag_k [ si_tag ] tag_check
          (Cps_builder.prim sp C.PFstPair [ v sp si_pair ] si_tag_k)
      in
      (* Lane 48r3 N1: the ScriptInfo head is null-proven and kind-tested
         before [unConstrData] runs, so [ScriptInfo = I 0] (or a short
         context) ends in the error term instead of faulting a builtin. *)
      let si_uncons_body =
        Cps_builder.letcont sp si_uc_k [ si_pair ] si_tag_body
          (Cps_builder.prim sp C.PUnConstrData [ v sp si ] si_uc_k)
      in
      let si_kind_check =
        Cps_builder.letcont sp si_kind_k [ si_kind ]
          (Cps_builder.if_ sp (v sp si_kind) si_uncons_body reject_tag_term)
          (Cps_builder.prim sp C.PChooseData
             [ v sp si;
               Cps_builder.bool sp true;
               Cps_builder.bool sp false;
               Cps_builder.bool sp false;
               Cps_builder.bool sp false;
               Cps_builder.bool sp false;
               Cps_builder.bool sp false ]
             si_kind_k)
      in
      let si_head =
        Cps_builder.letcont sp si_k [ si ] si_kind_check
          (Cps_builder.prim sp C.PHeadList [ v sp c_t2 ] si_k)
      in
      let si_head_null =
        (* Lane 63: with [payload] the exact triple arity is proven here
           (the walk above only proves at-least-3), then the TxInfo
           envelope on the already-walked context fields, before the
           ScriptInfo checks below — the same order as the separate
           pre-walk it replaces. [c_fields] is proven non-empty by the
           first step above, so the heads cannot fault. *)
        let after_txinfo =
          if payload then
            let tx_h = fresh () and tx_h_k = fresh () in
            Cps_builder.letcont sp tx_h_k [ tx_h ]
              (check_tx_info tx_h (fun () -> si_head))
              (Cps_builder.prim sp C.PHeadList [ v sp c_fields ] tx_h_k)
          else si_head
        in
        let after_arity =
          if payload then check_ctx_arity c_t2 after_txinfo
          else after_txinfo
        in
        Cps_builder.letcont sp si_hn_k [ si_hn ]
          (Cps_builder.if_ sp (v sp si_hn) reject_tag_term after_arity)
          (Cps_builder.prim sp C.PNullList [ v sp c_t2 ] si_hn_k)
      in
      (* The context walk takes two tails and heads the rest (extra
         context fields stay ignored, as before); the steps and the
         ScriptInfo head are null-proven, so a short context errors
         instead of faulting. *)
      let c_tails =
        step c_n1_k c_n1 c_t1_k c_t1 c_fields
          (step c_n2_k c_n2 c_t2_k c_t2 c_t1 si_head_null)
      in
      let c_snd_plain =
        Cps_builder.letcont sp c_snd_k [ c_fields ] c_tails
          (Cps_builder.prim sp C.PSndPair [ v sp c_pair ] c_snd_k)
      in
      (* Lane 63: with [payload] the context tag is proven right after
         the unwrap, before the field walk below. *)
      let c_snd =
        if payload then check_ctx_tag c_pair c_snd_plain else c_snd_plain
      in
      let c_uncons =
        Cps_builder.letcont sp c_uc_k [ c_pair ] c_snd
          (Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] c_uc_k)
      in
      (* Lane 48r3 N1: the context must be Constr data before
         [unConstrData] runs; anything else is the error term, never a
         builtin fault. *)
      Cps_builder.letcont sp c_kind_k [ c_kind ]
        (Cps_builder.if_ sp (v sp c_kind) c_uncons reject_tag_term)
        (Cps_builder.prim sp C.PChooseData
           [ v sp context_var;
             Cps_builder.bool sp true;
             Cps_builder.bool sp false;
             Cps_builder.bool sp false;
             Cps_builder.bool sp false;
             Cps_builder.bool sp false;
             Cps_builder.bool sp false ]
           c_kind_k)
  (* Unreachable in practice — gate_names returns exactly [count] fresh
     names — but the fallback must fail closed, not run the body ungated:
     an internal bookkeeping bug must not turn into a purpose bypass. *)
  | _ -> reject_term

(** Lane 96 r4 (ruling 18 opt-out): the purpose-tag-only gate. Proves
    only the ScriptInfo purpose tag: the context is unwrapped raw,
    ScriptContext field 2 is projected raw, the ScriptInfo is unwrapped
    raw, and its tag must equal the purpose tag — every other envelope,
    arity, payload and spent-reference check is dropped, so a malformed
    envelope faults a builtin or runs the body instead of ending in an
    error term, exactly like the general route's unchecked projection.
    The tag mismatch itself still ends in [reject_tag], at every level.
    Wrapper names are the tag walk's names in order, so they cannot
    collide with anything already bound in [body]. *)
let gate_term_tag_only ~sp ~context_var ~reject ~reject_tag ~purpose
    ~(body : C.term) =
  let reject_tag_term =
    if reject_tag = reject then Cps_builder.error sp reject
    else Cps_builder.error sp reject_tag
  in
  let expected_tag, _ = guard_shape purpose in
  let pv name = Cps_builder.var sp name in
  match Purpose_gate_names.for_body ~body with
  | c_uc_k :: c_pair :: c_snd_k :: c_fields :: _c_n1_k :: _c_n1 :: c_t1_k
    :: c_t1 :: _c_n2_k :: _c_n2 :: c_t2_k :: c_t2 :: si_k :: si
    :: si_uc_k :: si_pair :: si_tag_k :: si_tag :: tag_eq_k :: tag_eq :: _
    ->
      let tag_check =
        Cps_builder.letcont sp tag_eq_k [ tag_eq ]
          (Cps_builder.if_ sp (pv tag_eq) body reject_tag_term)
          (Cps_builder.prim sp C.PEq
             [ pv si_tag; Cps_builder.int sp expected_tag ] tag_eq_k)
      in
      let si_tag_body =
        Cps_builder.letcont sp si_tag_k [ si_tag ] tag_check
          (Cps_builder.prim sp C.PFstPair [ pv si_pair ] si_tag_k)
      in
      let si_uncons_body =
        Cps_builder.letcont sp si_uc_k [ si_pair ] si_tag_body
          (Cps_builder.prim sp C.PUnConstrData [ pv si ] si_uc_k)
      in
      let si_head =
        Cps_builder.letcont sp si_k [ si ] si_uncons_body
          (Cps_builder.prim sp C.PHeadList [ pv c_t2 ] si_k)
      in
      let c_t2_body =
        Cps_builder.letcont sp c_t2_k [ c_t2 ] si_head
          (Cps_builder.prim sp C.PTailList [ pv c_t1 ] c_t2_k)
      in
      let c_t1_body =
        Cps_builder.letcont sp c_t1_k [ c_t1 ] c_t2_body
          (Cps_builder.prim sp C.PTailList [ pv c_fields ] c_t1_k)
      in
      let c_snd_body =
        Cps_builder.letcont sp c_snd_k [ c_fields ] c_t1_body
          (Cps_builder.prim sp C.PSndPair [ pv c_pair ] c_snd_k)
      in
      Cps_builder.letcont sp c_uc_k [ c_pair ] c_snd_body
        (Cps_builder.prim sp C.PUnConstrData [ pv context_var ] c_uc_k)
  | _ -> reject_tag_term

(** Lane 63: the tag-and-arity-only gate. Same signature as before;
    delegates to the core with [[payload]] fixed to [false]. *)
let gate_term ~sp ~context_var ~reject ~purpose ~(body : C.term) =
  gate_term_core ~sp ~context_var ~reject ~reject_tag:reject ~purpose
    ~payload:false ~spent_ref:None ?reject_term_opt:None ~body

let gate_program ~reject ~purpose (program : C.program) : C.program =
  match program.params with
  | [] -> program
  | context_var :: _ ->
      let sp = Cps_builder.synthetic_span ~filename:"purpose-gate" () in
      { program with
        body = gate_term ~sp ~context_var ~reject ~purpose ~body:program.body }
