(** S-02: the ScriptInfo purpose gate. See the interface for why it is shared. *)

module C = Cabol_cps.Cps_ast
module P = Cabol_common.Plutus_v3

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

(** Validate ScriptContext field 2 and then run [body] unchanged.

    Extracts the ScriptInfo, requires the constructor tag and field count of
    [purpose], and only then reaches [body]. The prefix dominates the body, so
    no business logic can run before the purpose is proven. [body] is spliced
    as an untouched subtree — nothing inside it is rewritten. *)
let gate_term ~sp ~context_var ~reject ~purpose ~(body : C.term) =
  let reject_term = Cps_builder.error sp reject in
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
          (Cps_builder.if_ sp (v sp is_null) reject_term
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
                (Cps_builder.if_ sp (v sp two) finish reject_term)
                (Cps_builder.prim sp C.PNullList [ v sp current ] two_k)
          | (null_k, is_null, tail_k, tail) :: rest ->
              step null_k is_null tail_k tail current (walk tail rest)
        in
        walk current steps
      in
      let si_tails =
        tails
          (List.filteri
             (fun index _ -> index < expected_fields)
             [ (si_n1_k, si_n1, si_t1_k, si_t1);
               (si_n2_k, si_n2, si_t2_k, si_t2) ])
          si_fields body
      in
      let si_snd =
        Cps_builder.letcont sp si_snd_k [ si_fields ] si_tails
          (Cps_builder.prim sp C.PSndPair [ v sp si_pair ] si_snd_k)
      in
      let tag_check =
        Cps_builder.letcont sp tag_eq_k [ tag_eq ]
          (Cps_builder.if_ sp (v sp tag_eq) si_snd reject_term)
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
          (Cps_builder.if_ sp (v sp si_kind) si_uncons_body reject_term)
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
        Cps_builder.letcont sp si_hn_k [ si_hn ]
          (Cps_builder.if_ sp (v sp si_hn) reject_term si_head)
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
      let c_snd =
        Cps_builder.letcont sp c_snd_k [ c_fields ] c_tails
          (Cps_builder.prim sp C.PSndPair [ v sp c_pair ] c_snd_k)
      in
      let c_uncons =
        Cps_builder.letcont sp c_uc_k [ c_pair ] c_snd
          (Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] c_uc_k)
      in
      (* Lane 48r3 N1: the context must be Constr data before
         [unConstrData] runs; anything else is the error term, never a
         builtin fault. *)
      Cps_builder.letcont sp c_kind_k [ c_kind ]
        (Cps_builder.if_ sp (v sp c_kind) c_uncons reject_term)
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

let gate_program ~reject ~purpose (program : C.program) : C.program =
  match program.params with
  | [] -> program
  | context_var :: _ ->
      let sp = Cps_builder.synthetic_span ~filename:"purpose-gate" () in
      { program with
        body = gate_term ~sp ~context_var ~reject ~purpose ~body:program.body }

module PP = Cabol_common.Purpose_payload

(** Binder pool for the payload gate below: a distinct [pz] prefix keeps
    payload binders clear of both the body and the tag gate's [z]-names,
    so the two wrappers compose without collision. Defined here (rather
    than in the injected names module) because only this file uses it.
    Lane 48r3 B2: the TxInfo envelope walk costs one binder sextet per
    field plus the entry guards, so the pool grows 128 -> 256. *)
let for_payload_body ~body =
  Purpose_gate_names.(fresh_names ~prefix:"pz" (term_names body) 256)

(** Lane 48r2 S3: the ScriptInfo payload gate for teaching routes.

    On top of [gate_term]'s tag and arity, this checks every payload
    field against the shared purpose-payload table: first-level Data
    kinds, TxOutRef/Credential/Maybe shapes, TxCert/Voter/GovernanceAction
    tag bounds, and the full ProposalProcedure shape. Every check ends in
    the error term (null-proven walks, kind-tested unwraps); the wrapper
    is unconditional — its only caller refuses [--unchecked] outright,
    so it runs under default checks alone. Wrapper names come from
    [for_payload_body], so they cannot collide with
    the body or the tag gate. *)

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

let gate_payload_term ~sp ~context_var ~reject ~purpose ~(body : C.term) =
  let reject_term = Cps_builder.error sp reject in
  let pool = ref (for_payload_body ~body) in
  let fresh () =
    match !pool with
    | name :: rest ->
        pool := rest;
        name
    | [] -> invalid_arg "Purpose_gate.gate_payload_term: name pool exhausted"
  in
  let v name = Cps_builder.var sp name in
  let bind1 prim args name next =
    let k = fresh () in
    Cps_builder.letcont sp k [ name ] next
      (Cps_builder.prim sp prim args k)
  in
  (* Kind test: [chooseData] with [true] only in the wanted branch.
     [next] is a thunk: the continuation term is built once, when the
     kind test passes during gate construction. *)
  let expect_kind cell want next =
    let k = fresh () and ok = fresh () in
    let branch i = Cps_builder.bool sp (i = want) in
    Cps_builder.letcont sp k [ ok ]
      (Cps_builder.if_ sp (v ok) (next ()) reject_term)
      (Cps_builder.prim sp C.PChooseData
         [ v cell; branch 0; branch 1; branch 2; branch 3; branch 4; branch 5 ]
         k)
  in
  (* Null-proven exact walk: [fields] has exactly [n] elements; [k]
     receives their names. *)
  let rec take_fields fields n k =
    if n = 0 then
      let kk = fresh () and is_null = fresh () in
      Cps_builder.letcont sp kk [ is_null ]
        (Cps_builder.if_ sp (v is_null) (k []) reject_term)
        (Cps_builder.prim sp C.PNullList [ v fields ] kk)
    else
      let null_k = fresh () and is_null = fresh () in
      Cps_builder.letcont sp null_k [ is_null ]
        (Cps_builder.if_ sp (v is_null) reject_term
           (let head = fresh () and head_k = fresh () in
            let tail = fresh () and tail_k = fresh () in
            Cps_builder.letcont sp head_k [ head ]
              (Cps_builder.letcont sp tail_k [ tail ]
                 (take_fields tail (n - 1) (fun rest -> k (head :: rest)))
                 (Cps_builder.prim sp C.PTailList [ v fields ] tail_k))
              (Cps_builder.prim sp C.PHeadList [ v fields ] head_k)))
        (Cps_builder.prim sp C.PNullList [ v fields ] null_k)
  in
  let with_pair cell k =
    let pair = fresh () in
    bind1 C.PUnConstrData [ v cell ] pair (k pair)
  in
  (* Tag test on an already-unwrapped pair ([next] is the built
     continuation term). *)
  let expect_tag_on tagv want next =
    let eq_k = fresh () and eq = fresh () in
    Cps_builder.letcont sp eq_k [ eq ]
      (Cps_builder.if_ sp (v eq) next reject_term)
      (Cps_builder.prim sp C.PEq [ v tagv; Cps_builder.int sp want ] eq_k)
  in
  (* Disjunction over [tags]: the first matching tag runs [next];
     anything else falls through to the next tag, and an empty list (or
     no match) rejects. [next] is bound once under a nullary join
     continuation and cont-applied from every matching tag, so a
     multi-tag disjunction does not splice the whole program body once
     per tag. *)
  let expect_tag_in_on tagv tags next =
    let join_k = fresh () in
    let join_app = Cps_builder.cont_app sp join_k [] in
    let rec check = function
      | [] -> reject_term
      | tag :: rest ->
          let eq_k = fresh () and eq = fresh () in
          Cps_builder.letcont sp eq_k [ eq ]
            (Cps_builder.if_ sp (v eq) join_app (check rest))
            (Cps_builder.prim sp C.PEq
               [ v tagv; Cps_builder.int sp tag ] eq_k)
    in
    Cps_builder.letcont sp join_k [] next (check tags)
  in
  let expect_tag_lt_on tagv bound next =
    let lt_k = fresh () and ok = fresh () in
    Cps_builder.letcont sp lt_k [ ok ]
      (Cps_builder.if_ sp (v ok) (next ()) reject_term)
      (Cps_builder.prim sp C.PLt [ v tagv; Cps_builder.int sp bound ] lt_k)
  in
  (* One nested shape against its Data value. *)
  let rec check_nested (nested : PP.nested) cell next =
    match nested with
    | PP.Txoutref ->
        expect_kind cell 0 (fun () ->
            with_pair cell (fun pair ->
                let tag_k = fresh () and tagv = fresh () in
                let fields_k = fresh () and fields = fresh () in
                Cps_builder.letcont sp tag_k [ tagv ]
                  (Cps_builder.letcont sp fields_k [ fields ]
                     (expect_tag_on tagv PP.txoutref_tag
                        (take_fields fields PP.txoutref_arity
                           (function
                             | [ txid; idx ] ->
                                 expect_kind txid
                                   (kind_code PP.Data_bytes) (fun () ->
                                   expect_kind idx (kind_code PP.Data_int)
                                     (fun () -> next ()))
                             | _ -> reject_term)))
                     (Cps_builder.prim sp C.PSndPair [ v pair ] fields_k))
                  (Cps_builder.prim sp C.PFstPair [ v pair ] tag_k)))
    | PP.Credential ->
        expect_kind cell 0 (fun () ->
            with_pair cell (fun pair ->
                let tag_k = fresh () and tagv = fresh () in
                let fields_k = fresh () and fields = fresh () in
                Cps_builder.letcont sp tag_k [ tagv ]
                  (Cps_builder.letcont sp fields_k [ fields ]
                     (expect_tag_in_on tagv PP.credential_tags
                        (take_fields fields PP.credential_arity
                           (function
                             | [ hash ] ->
                                 expect_kind hash
                                   (kind_code PP.credential_field_kind)
                                   (fun () -> next ())
                             | _ -> reject_term)))
                     (Cps_builder.prim sp C.PSndPair [ v pair ] fields_k))
                  (Cps_builder.prim sp C.PFstPair [ v pair ] tag_k)))
    | PP.Maybe_datum ->
        expect_kind cell 0 (fun () ->
            with_pair cell (fun pair ->
                let tag_k = fresh () and tagv = fresh () in
                let fields_k = fresh () and fields = fresh () in
                let just_eq_k = fresh () and is_just = fresh () in
                let nothing_eq_k = fresh () and is_nothing = fresh () in
                Cps_builder.letcont sp tag_k [ tagv ]
                  (Cps_builder.letcont sp fields_k [ fields ]
                     (Cps_builder.letcont sp just_eq_k [ is_just ]
                        (Cps_builder.if_ sp (v is_just)
                           (take_fields fields PP.maybe_just_arity (fun _ ->
                                next ()))
                           (Cps_builder.letcont sp nothing_eq_k [ is_nothing ]
                              (Cps_builder.if_ sp (v is_nothing)
                                 (take_fields fields PP.maybe_nothing_arity
                                    (fun _ -> next ()))
                                 reject_term)
                              (Cps_builder.prim sp C.PEq
                                 [ v tagv
                                 ; Cps_builder.int sp PP.maybe_nothing_tag
                                 ]
                                 nothing_eq_k)))
                        (Cps_builder.prim sp C.PEq
                           [ v tagv; Cps_builder.int sp PP.maybe_just_tag ]
                           just_eq_k))
                     (Cps_builder.prim sp C.PSndPair [ v pair ] fields_k))
                  (Cps_builder.prim sp C.PFstPair [ v pair ] tag_k)))
    | PP.Txcert ->
        expect_kind cell 0 (fun () ->
            with_pair cell (fun pair ->
                let tag_k = fresh () and tagv = fresh () in
                Cps_builder.letcont sp tag_k [ tagv ]
                  (expect_tag_lt_on tagv PP.txcert_tag_bound (fun () ->
                       next ()))
                  (Cps_builder.prim sp C.PFstPair [ v pair ] tag_k)))
    | PP.Voter ->
        expect_kind cell 0 (fun () ->
            with_pair cell (fun pair ->
                let tag_k = fresh () and tagv = fresh () in
                Cps_builder.letcont sp tag_k [ tagv ]
                  (expect_tag_lt_on tagv PP.voter_tag_bound (fun () ->
                       next ()))
                  (Cps_builder.prim sp C.PFstPair [ v pair ] tag_k)))
    | PP.Gov_action ->
        expect_kind cell 0 (fun () ->
            with_pair cell (fun pair ->
                let tag_k = fresh () and tagv = fresh () in
                Cps_builder.letcont sp tag_k [ tagv ]
                  (expect_tag_lt_on tagv PP.gov_action_tag_bound (fun () ->
                       next ()))
                  (Cps_builder.prim sp C.PFstPair [ v pair ] tag_k)))
    | PP.Proposal_procedure ->
        expect_kind cell 0 (fun () ->
            with_pair cell (fun pair ->
                let tag_k = fresh () and tagv = fresh () in
                let fields_k = fresh () and fields = fresh () in
                Cps_builder.letcont sp tag_k [ tagv ]
                  (Cps_builder.letcont sp fields_k [ fields ]
                     (expect_tag_on tagv PP.proposal_procedure_tag
                        (take_fields fields PP.proposal_procedure_arity
                           (function
                             | [ deposit; return_addr; action ] ->
                                 expect_kind deposit
                                   (kind_code PP.proposal_deposit_kind)
                                   (fun () ->
                                     check_nested PP.Credential return_addr
                                       (fun () ->
                                         check_nested PP.Gov_action action
                                           (fun () -> next ())))
                             | _ -> reject_term)))
                     (Cps_builder.prim sp C.PSndPair [ v pair ] fields_k))
                  (Cps_builder.prim sp C.PFstPair [ v pair ] tag_k)))
  in
  (* One spec field against its value. *)
  let check_field (field : PP.field) cell next =
    match field.PP.nested with
    | None ->
        expect_kind cell
          (kind_code field.PP.kind)
          next
    | Some nested ->
        (* Lane 48r3 C1: every nested field is [Data_constr] and every
           nested handler kind-tests [cell] itself, so the field-level
           test would only re-prove the same property. The handler's own
           test stays the single check. *)
        check_nested nested cell (fun () -> next ())
  in
  let table = PP.spec (pp_purpose purpose) in
  (* Lane 48r3 B2: the TxInfo envelope (tag 0, exactly 16 Conway fields,
     as CardaLog checks) is validated here; TxInfo field contents stay
     readers' business, as in the CardaLog gate. *)
  let check_tx_info tx_info next =
    expect_kind tx_info 0 (fun () ->
        with_pair tx_info (fun tx_pair ->
            let tag_k = fresh () and tagv = fresh () in
            let fields_k = fresh () and fields = fresh () in
            Cps_builder.letcont sp tag_k [ tagv ]
              (Cps_builder.letcont sp fields_k [ fields ]
                 (expect_tag_on tagv PP.txinfo_tag
                    (take_fields fields PP.txinfo_arity (fun _ -> next ())))
                 (Cps_builder.prim sp C.PSndPair [ v tx_pair ] fields_k))
              (Cps_builder.prim sp C.PFstPair [ v tx_pair ] tag_k)))
  in
  (* ScriptContext field 2 is the ScriptInfo; the envelope (tag 0, three
     fields) is re-proven here so the wrapper is self-contained. Lane
     48r3 N1: the context and ScriptInfo entries are kind-tested before
     their unwraps, so a non-constructor there ends in the error term
     instead of faulting [unConstrData]. *)
  expect_kind context_var 0 (fun () ->
      with_pair context_var (fun ctx_pair ->
          let ctx_tag_k = fresh () and ctx_tag = fresh () in
          let ctx_fields_k = fresh () and ctx_fields = fresh () in
          Cps_builder.letcont sp ctx_tag_k [ ctx_tag ]
            (Cps_builder.letcont sp ctx_fields_k [ ctx_fields ]
               (expect_tag_on ctx_tag PP.script_context_tag
                  (take_fields ctx_fields PP.script_context_arity
                     (function
                       | [ tx_info; _redeemer; si ] ->
                           check_tx_info tx_info (fun () ->
                               expect_kind si 0 (fun () ->
                                   with_pair si (fun si_pair ->
                                       let si_tag_k = fresh ()
                                       and si_tag = fresh () in
                                       let si_fields_k = fresh ()
                                       and si_fields = fresh () in
                                       Cps_builder.letcont sp si_tag_k
                                         [ si_tag ]
                                         (Cps_builder.letcont sp
                                            si_fields_k [ si_fields ]
                                            (expect_tag_on si_tag
                                               table.PP.tag
                                               (take_fields si_fields
                                                  (List.length
                                                     table.PP.fields)
                                                  (fun si_values ->
                                                    let rec check_all fields
                                                        values =
                                                      match (fields, values)
                                                      with
                                                      | ([], []) -> body
                                                      | (f :: fs, v :: vs) ->
                                                          check_field f v
                                                            (fun () ->
                                                              check_all fs
                                                                vs)
                                                      | (_, _) ->
                                                          reject_term
                                                    in
                                                    check_all
                                                      table.PP.fields
                                                      si_values)))
                                            (Cps_builder.prim sp
                                               C.PSndPair
                                               [ v si_pair ]
                                               si_fields_k))
                                         (Cps_builder.prim sp C.PFstPair
                                            [ v si_pair ]
                                            si_tag_k))))
                       | _ -> reject_term)))
               (Cps_builder.prim sp C.PSndPair [ v ctx_pair ] ctx_fields_k))
            (Cps_builder.prim sp C.PFstPair [ v ctx_pair ] ctx_tag_k)))

(** Binder pool for payload-gate source-map evidence: the same names
    [gate_payload_term] bound for [body]. *)
let payload_binder_names ~body = for_payload_body ~body
