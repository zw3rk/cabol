(** EP-ADABASIC M2: the one helper module holding the context decoders.

    Every decoder is built with [Cps_builder] in this directory (never
    [Residual_sc_fragment], which always adds a purpose check — R2 must
    decode without one). Each decoder is continuation-passing: it
    validates its slice of the ScriptContext fail-closed and passes the
    decoded variables to [body].

    Shapes mirror the enrolled legs exactly (same verdicts):
    - ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo], exactly
      three fields (A-2).
    - TxInfo tag 0 with exactly 16 fields (A-2); valid_range field 7,
      signatories field 8.
    - Interval = Constr 0 [Lower, Upper]; Bound = Constr 0 [Extended,
      Closure]; Extended NegInf 0 / Finite 1 [t] / PosInf 2; Closure
      False 0 / True 1.
    - Spending ScriptInfo = Constr 1 [TxOutRef, Maybe Datum]; the datum
      is Constr 0 with exactly the record arity.
    - LD-A3: the whole signatories list is validated (every element
      unBData-decodes; at most 8) before membership is evaluated. *)

module Core = Basic_core
module Builder = Cabol_backend.Cps_builder
module Cps = Cabol_cps.Cps_ast
module Pv3 = Cabol_common.Plutus_v3
module Runtime = Basic_signer_runtime
module Pure = Basic_pure_cps

let v sp x = Builder.var sp x
let zint sp n = Builder.integer sp (Z.of_int n)

(* The decode of context Data is total: every unwrap of a Data value from
   the script context first tests the Data kind (ChooseData: 0 constr,
   1 map, 2 list, 3 integer, 4 bytes), and a value of another kind ends in
   the script's explicit reject, never in a builtin fault. This is the law
   PasCard's [Ep_decode.expect_data_tag] applies before every unwrap. *)
let malformed_value = "AdaBasic script context value is malformed"

(* [body] runs when [data_var] has Data kind [want]; else reject. *)
let when_data_kind supply span data_var want body =
  let sp = Runtime.builder_span span in
  let k = Pure.fresh supply "kind_k" span in
  let ok = Pure.fresh supply "kind_ok" span in
  let branch i = Builder.bool sp (i = want) in
  Builder.letcont sp k [ ok ]
    (Builder.if_ sp (v sp ok) body (Builder.error sp malformed_value))
    (Builder.prim sp Cps.PChooseData
       [ v sp data_var; branch 0; branch 1; branch 2; branch 3; branch 4;
         branch 5 ]
       k)

let with_unwrapped supply span data_var ~kind ~prim ~label body =
  when_data_kind supply span data_var kind
    (let sp = Runtime.builder_span span in
     let k = Pure.fresh supply (label ^ "_k") span in
     let out = Pure.fresh supply label span in
     Builder.letcont sp k [ out ] (body out)
       (Builder.prim sp prim [ v sp data_var ] k))

let with_unconstr supply span data_var body =
  with_unwrapped supply span data_var ~kind:0 ~prim:Cps.PUnConstrData
    ~label:"pair" body

let with_un_int supply span data_var body =
  with_unwrapped supply span data_var ~kind:3 ~prim:Cps.PUnIData ~label:"int"
    body

let with_un_bytes supply span data_var body =
  with_unwrapped supply span data_var ~kind:4 ~prim:Cps.PUnBData
    ~label:"bytes" body

let with_un_list supply span data_var body =
  with_unwrapped supply span data_var ~kind:2 ~prim:Cps.PUnListData
    ~label:"list" body

let with_fst supply span pair_var body =
  let sp = Runtime.builder_span span in
  let k = Pure.fresh supply "fst_k" span in
  let first = Pure.fresh supply "fst" span in
  Builder.letcont sp k [ first ] (body first)
    (Builder.prim sp Cps.PFstPair [ v sp pair_var ] k)

let with_snd supply span pair_var body =
  let sp = Runtime.builder_span span in
  let k = Pure.fresh supply "snd_k" span in
  let second = Pure.fresh supply "snd" span in
  Builder.letcont sp k [ second ] (body second)
    (Builder.prim sp Cps.PSndPair [ v sp pair_var ] k)

let with_head supply span list_var body =
  let sp = Runtime.builder_span span in
  let k = Pure.fresh supply "hd_k" span in
  let head = Pure.fresh supply "hd" span in
  Builder.letcont sp k [ head ] (body head)
    (Builder.prim sp Cps.PHeadList [ v sp list_var ] k)

let with_tail supply span list_var body =
  let sp = Runtime.builder_span span in
  let k = Pure.fresh supply "tl_k" span in
  let tail = Pure.fresh supply "tl" span in
  Builder.letcont sp k [ tail ] (body tail)
    (Builder.prim sp Cps.PTailList [ v sp list_var ] k)

(* Element [n] of a Data list (head/tail trap fail-closed on a short
   list — there is no silent default). *)
let rec nth supply span list_var n body =
  if n = 0 then with_head supply span list_var body
  else with_tail supply span list_var (fun tail -> nth supply span tail (n - 1) body)

(* A declared PaymentKeyHash is 28 bytes: the length of an unwrapped byte
   string is tested at the boundary, as PasCard's [expect_bytes28] does. *)
let when_length_28 supply span bytes_var body =
  let sp = Runtime.builder_span span in
  let lk = Pure.fresh supply "len_k" span in
  let len = Pure.fresh supply "len" span in
  let ek = Pure.fresh supply "len_eq_k" span in
  let ok = Pure.fresh supply "len_ok" span in
  Builder.letcont sp lk [ len ]
    (Builder.letcont sp ek [ ok ]
       (Builder.if_ sp (v sp ok) body
          (Builder.error sp "AdaBasic key hash is not 28 bytes"))
       (Builder.prim sp Cps.PEq [ v sp len; zint sp 28 ] ek))
    (Builder.prim sp Cps.PLengthOfByteString [ v sp bytes_var ] lk)

(* The list holds exactly [n] elements, else [reject]. *)
let rec exact supply span list_var n reject body =
  let sp = Runtime.builder_span span in
  if n = 0 then
    let k = Pure.fresh supply "null_k" span in
    let is_null = Pure.fresh supply "is_null" span in
    Builder.letcont sp k [ is_null ]
      (Builder.if_ sp (v sp is_null) body (Builder.error sp reject))
      (Builder.prim sp Cps.PNullList [ v sp list_var ] k)
  else
    (* Test for the end of the list before every tail step. *)
    let k = Pure.fresh supply "null_k" span in
    let is_null = Pure.fresh supply "is_null" span in
    Builder.letcont sp k [ is_null ]
      (Builder.if_ sp (v sp is_null) (Builder.error sp reject)
         (with_tail supply span list_var (fun tail ->
              exact supply span tail (n - 1) reject body)))
      (Builder.prim sp Cps.PNullList [ v sp list_var ] k)

let check_tag supply span tag_var expected reject body =
  let sp = Runtime.builder_span span in
  let k = Pure.fresh supply "tag_eq_k" span in
  let ok = Pure.fresh supply "tag_ok" span in
  Builder.letcont sp k [ ok ]
    (Builder.if_ sp (v sp ok) body (Builder.error sp reject))
    (Builder.prim sp Cps.PEq [ v sp tag_var; zint sp expected ] k)

let purpose_tag_arity = function
  | Core.Spending -> (Pv3.ScriptInfo.spending_tag, 2)
  | Core.Minting -> (Pv3.ScriptInfo.minting_tag, 1)
  | Core.Rewarding -> (Pv3.ScriptInfo.rewarding_tag, 1)
  | Core.Certifying -> (Pv3.ScriptInfo.certifying_tag, 2)
  | Core.Voting -> (Pv3.ScriptInfo.voting_tag, 1)
  | Core.Proposing -> (Pv3.ScriptInfo.proposing_tag, 2)
  | Core.Any ->
      invalid_arg "basic_ctx_decode: ANY has no purpose tag"

type context = {
  txinfo : Cps.var;
  redeemer : Cps.var;
  scriptinfo : Cps.var;
  txinfo_fields : Cps.var;
      (* the 16 TxInfo fields, unwrapped once by [check_txinfo_shape] *)
  si_fields : Cps.var option;
      (* the ScriptInfo fields, unwrapped once by the purpose check; [None]
         for a context decoded with no purpose *)
}

(* Review A-2: every general-lowered script pins the TxInfo envelope —
   tag 0 with exactly the 16 Plutus V3 fields — before any read, so a
   lone ACCEPT is as strict as the older port. *)
let check_txinfo_shape supply span txinfo_var body =
  with_unconstr supply span txinfo_var (fun pair ->
      with_fst supply span pair (fun tag ->
          check_tag supply span tag Pv3.TxInfo.constr_tag
            "AdaBasic TxInfo constructor tag mismatch"
            (with_snd supply span pair (fun fields ->
                 exact supply span fields
                   (Pv3.TxInfo.treasury_donation + 1)
                   "AdaBasic TxInfo field list is malformed"
                   (body fields)))))

(* The spending boundary: a Spending ScriptInfo carries a TxOutRef as its
   first field. Validate it explicitly (Basic_spent_ref) before any body
   runs; every other purpose passes straight through. *)
let with_spent_ref supply span purpose si_fields body =
  match purpose with
  | Core.Spending ->
      Basic_spent_ref.with_reference
        ~fresh:(fun () -> Pure.fresh supply "spent_ref" span)
        ~si_fields body
  | _ -> body

(* Decode the ScriptContext triple and, for a named purpose, check the
   purpose tag and exact arity once. R2 decodes with no purpose check.
   The envelope is strict: exactly three context fields (A-2). *)
let with_context supply span ~purpose ~ctx_var ~body =
  with_unconstr supply span ctx_var (fun pair ->
      with_fst supply span pair (fun tag ->
          check_tag supply span tag Pv3.ScriptContext.constr_tag
            "AdaBasic ScriptContext constructor tag mismatch"
            (with_snd supply span pair (fun fields ->
                 exact supply span fields 3
                   "AdaBasic ScriptContext field list is malformed"
                   (nth supply span fields 0 (fun txinfo ->
                        check_txinfo_shape supply span txinfo
                          (fun txinfo_fields ->
                          nth supply span fields 1 (fun redeemer ->
                               nth supply span fields 2 (fun scriptinfo ->
                                   let decoded =
                                     { txinfo; redeemer; scriptinfo;
                                       txinfo_fields; si_fields = None }
                                   in
                                   match purpose with
                                   | None | Some Core.Any -> body decoded
                                   | Some named ->
                                       let tag, arity =
                                         purpose_tag_arity named
                                       in
                                       let reject =
                                         "AdaBasic wrong script purpose"
                                       in
                                       with_unconstr supply span scriptinfo
                                         (fun si_pair ->
                                           with_fst supply span si_pair
                                             (fun si_tag ->
                                               check_tag supply span si_tag
                                                 tag reject
                                                 (with_snd supply span
                                                    si_pair
                                                    (fun si_fields ->
                                                      exact supply span
                                                        si_fields arity
                                                        reject
                                                        (with_spent_ref
                                                           supply span named
                                                           si_fields
                                                           (body
                                                              { decoded with
                                                                si_fields =
                                                                  Some
                                                                    si_fields })))))))))))))))

(* LD-A3: validate the whole signatories list. The TxInfo field is
   Data, and the list builtins need a list value (never Data), so
   unListData first; every element unBData-decodes (a non-bytes
   element traps fail-closed) and the count stays within the approved
   MAX 8. The body receives the LIST value, which the membership
   walk consumes directly. *)
let with_signers supply span ~txinfo_fields ~body =
  let sp = Runtime.builder_span span in
  (fun fields ->
                 nth supply span fields Pv3.TxInfo.signatories
                   (fun signatories ->
                     let unlist_k = Pure.fresh supply "sig_unl_k" span in
                     let xs_list = Pure.fresh supply "sig_xs_list" span in
                     let self = Pure.fresh supply "sig_self" span in
                     let xs = Pure.fresh supply "sig_xs" span in
                     let count = Pure.fresh supply "sig_n" span in
                     let callback = Pure.fresh supply "sig_k" span in
                     let null_k = Pure.fresh supply "sig_null_k" span in
                     let is_null = Pure.fresh supply "sig_is_null" span in
                     let head_k = Pure.fresh supply "sig_hd_k" span in
                     let head = Pure.fresh supply "sig_hd" span in
                     let bytes_k = Pure.fresh supply "sig_b_k" span in
                     let bytes = Pure.fresh supply "sig_b" span in
                     let tail_k = Pure.fresh supply "sig_tl_k" span in
                     let tail = Pure.fresh supply "sig_tl" span in
                     let bump_k = Pure.fresh supply "sig_n1_k" span in
                     let bumped = Pure.fresh supply "sig_n1" span in
                     let over_k = Pure.fresh supply "sig_over_k" span in
                     let over = Pure.fresh supply "sig_over" span in
                     let done_ = Pure.fresh supply "sig_done" span in
                     let loop_body =
                       Builder.letcont sp null_k [ is_null ]
                         (Builder.if_ sp (v sp is_null)
                            (Builder.app sp (v sp callback)
                               [ Builder.unit sp ])
                            (Builder.letcont sp head_k [ head ]
                               (Builder.letcont sp bytes_k [ bytes ]
                                  (when_length_28 supply span bytes
                                  (Builder.letcont sp tail_k [ tail ]
                                     (Builder.letcont sp bump_k [ bumped ]
                                        (Builder.letcont sp over_k [ over ]
                                           (Builder.if_ sp (v sp over)
                                              (Builder.error sp
                                                 "AdaBasic signatory list \
                                                  exceeds approved MAX 8")
                                              (Builder.app sp (v sp self)
                                                 [ v sp tail; v sp bumped;
                                                   v sp callback ]))
                                           (Builder.prim sp Cps.PLt
                                              [ zint sp 8; v sp bumped ]
                                              over_k))
                                        (Builder.prim sp Cps.PAdd
                                           [ v sp count; zint sp 1 ] bump_k))
                                     (Builder.prim sp Cps.PTailList
                                        [ v sp xs ] tail_k)))
                                  (when_data_kind supply span head 4
                                     (Builder.prim sp Cps.PUnBData
                                        [ v sp head ] bytes_k)))
                               (Builder.prim sp Cps.PHeadList [ v sp xs ]
                                  head_k)))
                         (Builder.prim sp Cps.PNullList [ v sp xs ] null_k)
                     in
                     let loop = Pure.fresh supply "sig_loop" span in
                     let lambda parameter term =
                       Cps.TApp
                         ( Cps.TValue (Cps.VBuiltin "lambda"),
                           [ Cps.TVar parameter; term ] )
                     in
                     let fix term =
                       Cps.TApp
                         (Cps.TValue (Cps.VBuiltin "fix"), [ term ])
                     in
                     Builder.letcont sp unlist_k [ xs_list ]
                       (Builder.let_ sp loop
                          (fix
                             (lambda self
                                (lambda xs
                                   (lambda count
                                      (lambda callback loop_body)))))
                          (Builder.app sp (v sp loop)
                             [ v sp xs_list; zint sp 0;
                               lambda done_ (body xs_list) ]))
                       (when_data_kind supply span signatories 2
                          (Builder.prim sp Cps.PUnListData [ v sp signatories ]
                             unlist_k)))) txinfo_fields

(* Decode one interval Bound to (extended-tag, extended-fields,
   closure-tag): Constr 0 [Extended, Closure] with exact arity. *)
let with_bound_parts supply span bound_var reject body =
  with_unconstr supply span bound_var (fun pair ->
      with_fst supply span pair (fun tag ->
          check_tag supply span tag Pv3.Interval.Bound.constr_tag reject
            (with_snd supply span pair (fun fields ->
                 exact supply span fields 2 reject
                   (nth supply span fields 0 (fun extended ->
                        nth supply span fields 1 (fun closure ->
                            with_unconstr supply span closure
                              (fun closure_pair ->
                                with_fst supply span closure_pair
                                  (fun closure_tag ->
                                    with_snd supply span closure_pair
                                      (fun closure_fields ->
                                        exact supply span closure_fields 0
                                          reject
                                          (body extended closure_tag)))))))))))

(* The integer inside a Finite point whose pair is already unwrapped and
   whose tag is already proven to be Finite: exactly one field, integer. *)
let with_finite_payload supply span pair reject body =
  with_snd supply span pair (fun fields ->
      exact supply span fields 1 reject
        (nth supply span fields 0 (fun t_data ->
             with_un_int supply span t_data body)))

(* Decode Finite [t] to its integer; anything else rejects. *)
let with_finite supply span extended_var reject body =
  with_unconstr supply span extended_var (fun pair ->
      with_fst supply span pair (fun tag ->
          check_tag supply span tag Pv3.Interval.Extended.finite_tag reject
            (with_finite_payload supply span pair reject body)))

(* The effective validity lower bound: closed t reads t, open t reads
   t + 1; an infinite or malformed lower bound rejects. *)
let with_validity_lower supply span ~txinfo_fields ~body =
  let sp = Runtime.builder_span span in
  (fun fields ->
                 nth supply span fields Pv3.TxInfo.valid_range (fun range ->
                     with_unconstr supply span range (fun range_pair ->
                         with_fst supply span range_pair (fun range_tag ->
                             check_tag supply span range_tag
                               Pv3.Interval.constr_tag
                               "AdaBasic validity interval is malformed"
                               (with_snd supply span range_pair
                                  (fun range_fields ->
                                    exact supply span range_fields 2
                                      "AdaBasic validity interval is malformed"
                                      (nth supply span range_fields 0
                                         (fun lower ->
                                           with_bound_parts supply span lower
                                             "AdaBasic validity interval is \
                                              malformed"
                                             (fun extended closure_tag ->
                                               with_finite supply span extended
                                                 "AdaBasic validity lower \
                                                  bound is not finite"
                                                 (fun t ->
                                                   let closed_k =
                                                     Pure.fresh supply
                                                       "closed_k" span
                                                   in
                                                   let closed =
                                                     Pure.fresh supply
                                                       "closed" span
                                                   in
                                                   let open_k =
                                                     Pure.fresh supply "open_k"
                                                       span
                                                   in
                                                   let opened =
                                                     Pure.fresh supply "open"
                                                       span
                                                   in
                                                   let eff_k =
                                                     Pure.fresh supply "eff_k"
                                                       span
                                                   in
                                                   let eff =
                                                     Pure.fresh supply "eff"
                                                       span
                                                   in
                                                   let bump_k =
                                                     Pure.fresh supply
                                                       "bump_k" span
                                                   in
                                                   let bumped =
                                                     Pure.fresh supply
                                                       "bumped" span
                                                   in
                                                   let closed_branch =
                                                     Builder.letcont sp eff_k
                                                       [ eff ] (body eff)
                                                       (Builder.cont_app sp
                                                          eff_k [ v sp t ])
                                                   in
                                                   let open_branch =
                                                     Builder.letcont sp bump_k
                                                       [ bumped ]
                                                       (Builder.letcont sp
                                                          eff_k [ eff ]
                                                          (body eff)
                                                          (Builder.cont_app sp
                                                             eff_k
                                                             [ v sp bumped ]))
                                                       (Builder.prim sp Cps.PAdd
                                                          [ v sp t; zint sp 1 ]
                                                          bump_k)
                                                   in
                                                   let malformed_branch =
                                                     Builder.error sp
                                                       "AdaBasic validity                                                         interval is malformed"
                                                   in
                                                   let dispatch =
                                                     Builder.if_ sp
                                                       (v sp closed)
                                                       closed_branch
                                                       (Builder.if_ sp
                                                          (v sp opened)
                                                          open_branch
                                                          malformed_branch)
                                                   in
                                                   Builder.letcont sp closed_k
                                                     [ closed ]
                                                     (Builder.letcont sp open_k
                                                        [ opened ] dispatch
                                                        (Builder.prim sp Cps.PEq
                                                           [ v sp closure_tag;
                                                             zint sp 0 ]
                                                           open_k))
                                                     (Builder.prim sp Cps.PEq
                                                        [ v sp closure_tag;
                                                          zint sp 1 ]
                                                        closed_k))))))))))) txinfo_fields

(* The effective validity upper bound as (value, infinite): closed t
   reads (t, false), open t reads (t - 1, false); an infinite upper
   bound reads (0, true) so every fence is FALSE; malformed rejects. *)
let with_validity_upper supply span ~txinfo_fields ~body =
  let sp = Runtime.builder_span span in
  (* Pre-bound (value, infinite-flag) pairs: finite cases pass their
     decoded value with [f] (false); the infinite corner passes the
     dummy zero [z] with [t] (true) so every fence is FALSE. *)
  let z = Pure.fresh supply "zero" span in
  let f = Pure.fresh supply "fin" span in
  let t = Pure.fresh supply "inf" span in
  Builder.let_ sp z (Builder.integer sp Z.zero)
    (Builder.let_ sp f (Builder.bool sp false)
       (Builder.let_ sp t (Builder.bool sp true)
          ((fun fields ->
                 nth supply span fields Pv3.TxInfo.valid_range (fun range ->
                     with_unconstr supply span range (fun range_pair ->
                         with_fst supply span range_pair (fun range_tag ->
                             check_tag supply span range_tag
                               Pv3.Interval.constr_tag
                               "AdaBasic validity interval is malformed"
                               (with_snd supply span range_pair
                                  (fun range_fields ->
                                    exact supply span range_fields 2
                                      "AdaBasic validity interval is malformed"
                                      (nth supply span range_fields 1
                                         (fun upper ->
                                           with_bound_parts supply span upper
                                             "AdaBasic validity interval is \
                                              malformed"
                                             (fun extended closure_tag ->
                                               with_unconstr supply span
                                                 extended (fun ext_pair ->
                                                   with_fst supply span
                                                     ext_pair (fun ext_tag ->
                                                       let fin_k =
                                                         Pure.fresh supply
                                                           "fin_k" span
                                                       in
                                                       let is_fin =
                                                         Pure.fresh supply
                                                           "is_fin" span
                                                       in
                                                       let neg_k =
                                                         Pure.fresh supply
                                                           "neg_k" span
                                                       in
                                                       let is_neg =
                                                         Pure.fresh supply
                                                           "is_neg" span
                                                       in
                                                       let pos_k =
                                                         Pure.fresh supply
                                                           "pos_k" span
                                                       in
                                                       let is_pos =
                                                         Pure.fresh supply
                                                           "is_pos" span
                                                       in
                                                       let finite_branch =
                                                         (* The point is already unwrapped and its tag
                                                            tested above: reuse them. *)
                                                         with_finite_payload supply
                                                           span ext_pair
                                                           "AdaBasic validity interval is malformed"
                                                           (fun tval ->
                                                             let closed_k =
                                                               Pure.fresh
                                                                 supply
                                                                 "closed_k"
                                                                 span
                                                             in
                                                             let closed =
                                                               Pure.fresh
                                                                 supply
                                                                 "closed"
                                                                 span
                                                             in
                                                             let open_k =
                                                               Pure.fresh
                                                                 supply
                                                                 "open_k"
                                                                 span
                                                             in
                                                             let opened =
                                                               Pure.fresh
                                                                 supply
                                                                 "open" span
                                                             in
                                                             let eff_k =
                                                               Pure.fresh
                                                                 supply
                                                                 "eff_k" span
                                                             in
                                                             let eff =
                                                               Pure.fresh
                                                                 supply "eff"
                                                                 span
                                                             in
                                                             let sub_k =
                                                               Pure.fresh
                                                                 supply
                                                                 "sub_k" span
                                                             in
                                                             let subbed =
                                                               Pure.fresh
                                                                 supply
                                                                 "subbed"
                                                                 span
                                                             in
                                                             let closed_branch =
                                                               Builder.letcont
                                                                 sp eff_k
                                                                 [ eff ]
                                                                 (body eff f)
                                                                 (Builder.cont_app
                                                                    sp eff_k
                                                                    [ v sp
                                                                        tval ])
                                                             in
                                                             let open_branch =
                                                               Builder.letcont
                                                                 sp sub_k
                                                                 [ subbed ]
                                                                 (Builder.letcont
                                                                    sp eff_k
                                                                    [ eff ]
                                                                    (body
                                                                       eff f)
                                                                    (Builder.cont_app
                                                                       sp
                                                                       eff_k
                                                                       [ v sp
                                                                           subbed ]))
                                                                 (Builder.prim
                                                                    sp Cps.PSub
                                                                    [ v sp tval;
                                                                      zint sp
                                                                        1 ]
                                                                    sub_k)
                                                             in
                                                             let malformed_branch =
                                                               Builder.error sp
                                                                 "AdaBasic validity interval is malformed"
                                                             in
                                                             let dispatch =
                                                               Builder.if_ sp
                                                                 (v sp closed)
                                                                 closed_branch
                                                                 (Builder.if_
                                                                    sp
                                                                    (v sp
                                                                       opened)
                                                                    open_branch
                                                                    malformed_branch)
                                                             in
                                                             Builder.letcont sp
                                                               closed_k
                                                               [ closed ]
                                                               (Builder.letcont
                                                                  sp open_k
                                                                  [ opened ]
                                                                  dispatch
                                                                  (Builder.prim
                                                                     sp
                                                                     Cps.PEq
                                                                     [ v sp
                                                                         closure_tag;
                                                                       zint sp
                                                                         0 ]
                                                                     open_k))
                                                               (Builder.prim sp
                                                                  Cps.PEq
                                                                  [ v sp
                                                                      closure_tag;
                                                                    zint sp 1 ]
                                                                  closed_k))
                                                       in
                                                       let dispatch =
                                                         Builder.if_ sp
                                                           (v sp is_fin)
                                                           finite_branch
                                                           (Builder.if_ sp
                                                              (v sp is_neg)
                                                              (body z t)
                                                              (Builder.if_ sp
                                                                 (v sp is_pos)
                                                                 (body z t)
                                                                 (Builder.error
                                                                    sp
                                                                    "AdaBasic validity interval is malformed")))
                                                       in
                                                       Builder.letcont sp fin_k
                                                         [ is_fin ]
                                                         (Builder.letcont sp
                                                            neg_k [ is_neg ]
                                                            (Builder.letcont sp
                                                               pos_k [ is_pos ]
                                                               dispatch
                                                               (Builder.prim sp
                                                                  Cps.PEq
                                                                  [ v sp
                                                                      ext_tag;
                                                                    zint sp
                                                                      Pv3.Interval.Extended
                                                                      .pos_inf_tag
                                                                  ]
                                                                  pos_k))
                                                            (Builder.prim sp
                                                               Cps.PEq
                                                               [ v sp ext_tag;
                                                                 zint sp
                                                                   Pv3.Interval.Extended
                                                                   .neg_inf_tag
                                                               ]
                                                               neg_k))
                                                         (Builder.prim sp
                                                            Cps.PEq
                                                            [ v sp ext_tag;
                                                              zint sp
                                                                Pv3.Interval.Extended
                                                                .finite_tag
                                                            ]
                                                            fin_k)))))))))))) txinfo_fields)))

(* The spending datum fields, positionally: Maybe Datum must be Just,
   the datum Constr 0 with exactly the record arity; each field
   unIData/unBData-decodes by its declared type. Anything else
   rejects. A field type outside the int/bytes surface is not a
   decoder failure — the general route declines the validator
   (Not_applicable) so the owning route (or its refusal) stands. *)
let rec with_datum_fields supply span ~si_fields
    ~(record : Core.record_declaration) ~body =
  (fun si_fields ->
          nth supply span si_fields 1 (fun maybe ->
              with_unconstr supply span maybe (fun maybe_pair ->
                  with_fst supply span maybe_pair (fun maybe_tag ->
                      let sp = Runtime.builder_span span in
                      let nothing_k = Pure.fresh supply "noth_k" span in
                      let is_nothing = Pure.fresh supply "is_noth" span in
                      let just_k = Pure.fresh supply "just_k" span in
                      let is_just = Pure.fresh supply "is_just" span in
                      let just_branch =
                        with_snd supply span maybe_pair
                          (fun maybe_fields ->
                            exact supply span maybe_fields 1
                              "AdaBasic spending datum is malformed"
                              (nth supply span maybe_fields 0
                                 (fun datum ->
                                   with_unconstr supply span datum
                                     (fun datum_pair ->
                                       with_fst supply span
                                         datum_pair (fun datum_tag ->
                                           check_tag supply span
                                             datum_tag 0
                                             "AdaBasic datum constructor shape mismatch"
                                             (with_snd supply span
                                                datum_pair
                                                (fun datum_fields ->
                                                  let arity =
                                                    List.length
                                                      record.Core.fields
                                                  in
                                                  exact supply span
                                                    datum_fields
                                                    arity
                                                    "AdaBasic datum constructor shape mismatch"
                                                    (bind_datum_fields
                                                       supply span
                                                       datum_fields
                                                       record.Core.fields
                                                       body))))))))
                      in
                      let absent_branch =
                        Builder.error sp
                          "AdaBasic spending datum is absent"
                      in
                      let malformed_branch =
                        Builder.error sp
                          "AdaBasic spending datum is malformed"
                      in
                      let dispatch =
                        Builder.if_ sp (v sp is_nothing)
                          absent_branch
                          (Builder.if_ sp (v sp is_just)
                             just_branch
                             malformed_branch)
                      in
                      Builder.letcont sp nothing_k [ is_nothing ]
                        (Builder.letcont sp just_k [ is_just ]
                           dispatch
                           (Builder.prim sp Cps.PEq
                              [ v sp maybe_tag;
                                zint sp Pv3.Maybe.just_tag ]
                              just_k))
                        (Builder.prim sp Cps.PEq
                           [ v sp maybe_tag;
                             zint sp Pv3.Maybe.nothing_tag ]
                           nothing_k))))) si_fields

and bind_datum_fields supply span datum_fields
    (fields : Core.record_field list) body =
  let rec walk index binders = function
    | [] -> body (List.rev binders)
    | (field : Core.record_field) :: rest -> (
        let element =
          match field.Core.typ with
          | Core.Integer | Core.PosixTime | Core.Lovelace -> Some `Int
          | Core.PaymentKeyHash -> Some `Key28
          | Core.ByteString | Core.TxId -> Some `Bytes
          | _ -> None
        in
        match element with
        | None ->
            Pure.unlowered field.Core.span
              (Printf.sprintf "datum field %S has no general lowering"
                 field.Core.field_name)
        | Some decode ->
            nth supply span datum_fields index (fun field_data ->
                let continue var =
                  walk (index + 1) ((field.Core.field_name, var) :: binders)
                    rest
                in
                match decode with
                | `Int -> with_un_int supply span field_data continue
                | `Bytes -> with_un_bytes supply span field_data continue
                | `Key28 ->
                    with_un_bytes supply span field_data (fun var ->
                        when_length_28 supply span var (continue var))))
  in
  walk 0 [] fields

(* Decode the script redeemer Constr tag for bindless SELECT CASE
   dispatch. A non-Constr redeemer traps fail-closed in the builtin. *)
let with_redeemer_tag supply span ~redeemer ~body =
  with_unconstr supply span redeemer (fun pair ->
      with_fst supply span pair body)
