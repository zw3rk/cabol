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
    - The whole signatories list is validated (every element is bytes Data
      of exactly 28 bytes; any length, no count limit) before membership is
      evaluated. *)

module Core = Basic_core
module Builder = Cabol_backend.Cps_builder
module Cps = Cabol_cps.Cps_ast
module Pv3 = Cabol_common.Plutus_v3
module PP = Cabol_common.Purpose_payload
module Runtime = Basic_signer_runtime
module Pure = Basic_pure_cps
module Policy = Cabol_common.Check_policy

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

(* A kind test immediately before an unwrap is a fault guard. A ledger field
   also drops it when ledger-context is off. [unwrap ()] is the argument of
   [when_data_kind], so its binders are allocated first, the same order as
   the checked form. *)
(** Lane 57: with field-kinds off every kind probe is omitted,
    whatever guards it; the unwrap still faults on the wrong kind.
    D2 (user decision 2026-11-05): with the D2 bit set (default/O3
    level) the fault-guard disjunct drops the same way — the probe
    always guards the matching unwrap ([with_unconstr]/[with_un_int]/
    [with_un_bytes]/[with_un_list]), which faults on the wrong kind;
    -O0/-O1 keep every named check. *)
let skips_kind policy ~ledger =
  (ledger && not (Policy.class_on policy Policy.Ledger_context))
  || (not (Policy.class_on policy Policy.Fault_guards)
     || Policy.d2_on policy)
  || not (Policy.class_on policy Policy.Field_kinds)

let with_unwrapped ?(policy = Policy.all_on) ?(ledger = false) supply span
    data_var ~kind ~prim ~label body =
  let unwrap () =
    let sp = Runtime.builder_span span in
    let k = Pure.fresh supply (label ^ "_k") span in
    let out = Pure.fresh supply label span in
    Builder.letcont sp k [ out ] (body out)
      (Builder.prim sp prim [ v sp data_var ] k)
  in
  if skips_kind policy ~ledger then unwrap ()
  else when_data_kind supply span data_var kind (unwrap ())

let with_unconstr ?(policy = Policy.all_on) ?(ledger = false) supply span
    data_var body =
  with_unwrapped ~policy ~ledger supply span data_var ~kind:0
    ~prim:Cps.PUnConstrData ~label:"pair" body

let with_un_int ?(policy = Policy.all_on) ?(ledger = false) supply span
    data_var body =
  with_unwrapped ~policy ~ledger supply span data_var ~kind:3
    ~prim:Cps.PUnIData ~label:"int" body

let with_un_bytes ?(policy = Policy.all_on) ?(ledger = false) supply span
    data_var body =
  with_unwrapped ~policy ~ledger supply span data_var ~kind:4
    ~prim:Cps.PUnBData ~label:"bytes" body

let with_un_list ?(policy = Policy.all_on) ?(ledger = false) supply span
    data_var body =
  with_unwrapped ~policy ~ledger supply span data_var ~kind:2
    ~prim:Cps.PUnListData ~label:"list" body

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

(* Like [exact], but the tails reached after the advances in [track]
   are handed to [body] as [(position, tail-var)]. A tracked tail is bound
   by the same [with_tail] step that advances the proof, so exposing it
   adds no prim; a head over an exposed tail is a first visit (the proof
   never reads heads). Tails advance only over cells proven nonempty just
   before, so no builtin can fault where [exact] + [nth] could not.
   Positions are 1-based advance counts and must satisfy 1 <= p <= n. *)
let exact_tracked supply span list_var track n reject body =
  List.iter
    (fun p ->
      if p < 1 || p > n then invalid_arg "exact_tracked: track out of range")
    track;
  let sp = Runtime.builder_span span in
  let rec go pos remaining var acc =
    if remaining = 0 then
      let k = Pure.fresh supply "null_k" span in
      let is_null = Pure.fresh supply "is_null" span in
      Builder.letcont sp k [ is_null ]
        (Builder.if_ sp (v sp is_null) (body acc) (Builder.error sp reject))
        (Builder.prim sp Cps.PNullList [ v sp var ] k)
    else
      (* Test for the end of the list before every tail step. *)
      let k = Pure.fresh supply "null_k" span in
      let is_null = Pure.fresh supply "is_null" span in
      Builder.letcont sp k [ is_null ]
        (Builder.if_ sp (v sp is_null) (Builder.error sp reject)
           (with_tail supply span var (fun tail ->
                go (pos + 1) (remaining - 1) tail
                  (if List.mem (pos + 1) track then (pos + 1, tail) :: acc
                   else acc))))
        (Builder.prim sp Cps.PNullList [ v sp var ] k)
  in
  go 0 n list_var []

let check_tag supply span tag_var expected reject body =
  let sp = Runtime.builder_span span in
  let k = Pure.fresh supply "tag_eq_k" span in
  let ok = Pure.fresh supply "tag_ok" span in
  Builder.letcont sp k [ ok ]
    (Builder.if_ sp (v sp ok) body (Builder.error sp reject))
    (Builder.prim sp Cps.PEq [ v sp tag_var; zint sp expected ] k)

(* Lane 61: tag upper bound for the open variant families (TxCert,
   Voter, GovernanceAction). Like [check_tag] this is a named check at
   every level: no builtin follows the bound test on an unread payload,
   so D2 keeps it at default/O3 as well as -O0/-O1. *)
let check_tag_lt supply span tag_var bound reject body =
  let sp = Runtime.builder_span span in
  let k = Pure.fresh supply "tag_lt_k" span in
  let ok = Pure.fresh supply "tag_lt_ok" span in
  Builder.letcont sp k [ ok ]
    (Builder.if_ sp (v sp ok) body (Builder.error sp reject))
    (Builder.prim sp Cps.PLt [ v sp tag_var; zint sp bound ] k)

(* Lane 61: one tag of a closed set (Credential 0|1, Maybe Just|Nothing).
   Named at every level for the same reason as [check_tag_lt]. *)
let check_tag_in supply span tag_var tags reject body =
  let sp = Runtime.builder_span span in
  let rec go = function
    | [] -> Builder.error sp reject
    | [ expected ] -> check_tag supply span tag_var expected reject body
    | expected :: rest ->
        let k = Pure.fresh supply "tag_in_k" span in
        let ok = Pure.fresh supply "tag_in_ok" span in
        Builder.letcont sp k [ ok ]
          (Builder.if_ sp (v sp ok) body (go rest))
          (Builder.prim sp Cps.PEq [ v sp tag_var; zint sp expected ] k)
  in
  go tags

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
  txinfo_range_tail : Cps.var;
      (* the TxInfo field-list tail after 7 advances (ledger on); its head
         is the valid_range field. [""] when ledger-context is off, where
         consumers re-walk with [nth] and never touch it. *)
  txinfo_sigs_tail : Cps.var;
      (* the TxInfo field-list tail after 8 advances (ledger on); its head
         is the signatories field. [""] when ledger-context is off. *)
  si_fields : Cps.var option;
      (* the ScriptInfo fields, unwrapped once by the purpose check; [None]
         for a context decoded with no purpose *)
  si_maybe_tail : Cps.var;
      (* the ScriptInfo field-list tail after 1 advance (ledger on); its
         head is the Maybe datum field. [""] when unchecked or purposeless,
         where the datum reader is unreachable. *)
}

(* Review A-2: every general-lowered script pins the TxInfo envelope —
   tag 0 with exactly the 16 Plutus V3 fields — before any read, so a
   lone ACCEPT is as strict as the older port. The tails after 7 and 8
   advances (valid_range, signatories) are exposed so consumers head them
   instead of re-walking the proven chain. *)
let check_txinfo_shape ?(policy = Policy.all_on) supply span txinfo_var body =
  with_unconstr ~policy supply span txinfo_var (fun pair ->
      with_fst supply span pair (fun tag ->
          check_tag supply span tag Pv3.TxInfo.constr_tag
            "AdaBasic TxInfo constructor tag mismatch"
            (with_snd supply span pair (fun fields ->
                 exact_tracked supply span fields
                   [ Pv3.TxInfo.valid_range; Pv3.TxInfo.signatories ]
                   (Pv3.TxInfo.treasury_donation + 1)
                   "AdaBasic TxInfo field list is malformed"
                   (fun tails -> body fields tails)))))

(* The spending boundary: a Spending ScriptInfo carries a TxOutRef as its
   first field. Validate it explicitly (Basic_spent_ref) before any body
   runs; every other purpose passes straight through. *)
let with_spent_ref ?(fault = true) ?(d2_checks = false) supply span purpose
    si_fields body =
  match purpose with
  | Core.Spending ->
      Basic_spent_ref.with_reference ~fault ~d2_checks
        ~fresh:(fun () -> Pure.fresh supply "spent_ref" span)
        ~si_fields body
  | _ -> body

(* Lane 61: per-purpose ScriptInfo payload validation for a named
   purpose, run when [check_payload] holds. The general lowering passes
   [true] (B3, ledger-shape review r1; user decision 2026-11-09), so an
   unread wrong-kind payload rejects by default there too; the
   [--unchecked=ledger-context] path never reaches this check. (The WITH
   narrowing route proves unread payloads unconditionally through the
   shared backend gate instead.) [with_spent_ref]
   already proves the spending TxOutRef; what remains is every other
   payload shape of the shared table: the spending datum Maybe envelope,
   the minting currency kind, the rewarding credential envelope, the
   certifying index kind and TxCert envelope, the voting Voter envelope,
   and the proposing index/procedure shapes. Scalar leaf kinds
   (currency, indices, deposit, credential hashes) are named checks with
   no unwrap following them: dropping one would turn a reject into an
   accept, so they stay whenever ledger-context is on (they are not
   fault-guards). Nested constructor envelopes reuse the D2-aware
   unwrap probes ([with_unconstr] faults at default/O3 where the
   guarded builtin rejects the same input and named-checks at -O1),
   so no separate kind probe stands in front of them; their tags,
   arities and variant bounds are named checks that stay at
   default/O3 and -O0/-O1. Datum contents inside Just stay readers'
   business, as do per-variant TxCert/Voter/GovernanceAction arities
   (the envelope-only law). With scriptinfo-payload off the whole block
   is skipped, matching the dropped outer arity proof. *)
let pp_kind_code : PP.kind -> int = function
  | PP.Data_constr -> 0
  | PP.Data_map -> 1
  | PP.Data_list -> 2
  | PP.Data_int -> 3
  | PP.Data_bytes -> 4

let require_payload_kind ?(policy = Policy.all_on) supply span data_var
    (want : PP.kind) reject body =
  if not (Policy.class_on policy Policy.Ledger_context) then body
  else
    let sp = Runtime.builder_span span in
    let k = Pure.fresh supply "pp_kind_k" span in
    let ok = Pure.fresh supply "pp_kind_ok" span in
    let branch i = Builder.bool sp (i = pp_kind_code want) in
    Builder.letcont sp k [ ok ]
      (Builder.if_ sp (v sp ok) body (Builder.error sp reject))
      (Builder.prim sp Cps.PChooseData
         [ v sp data_var; branch 0; branch 1; branch 2; branch 3; branch 4;
           branch 5 ]
         k)

let require_credential_shape ?(policy = Policy.all_on) supply span ~si_on
    cred_var reject body =
  (* No separate kind probe: [with_unconstr] is D2-aware (builtin fault
     at default/O3, named check at -O1). *)
  with_unconstr ~policy ~ledger:true supply span cred_var (fun pair ->
      with_fst supply span pair (fun tag ->
          with_snd supply span pair (fun fields ->
              (if si_on then fun b ->
                check_tag_in supply span tag PP.credential_tags reject b
               else fun b -> b)
                ((if si_on then fun b ->
                   exact supply span fields PP.credential_arity reject b
                  else fun b -> b)
                   (nth supply span fields 0 (fun hash ->
                      require_payload_kind ~policy supply span hash
                        PP.credential_field_kind reject body))))))

let require_maybe_datum_shape ?(policy = Policy.all_on) supply span
    ~si_on maybe_var reject body =
  (* No separate kind probe: [with_unconstr] is D2-aware (builtin fault
     at default/O3, named check at -O1). *)
  with_unconstr ~policy ~ledger:true supply span maybe_var (fun pair ->
      with_fst supply span pair (fun tag ->
          with_snd supply span pair (fun fields ->
              if not si_on then body
              else
                check_tag_in supply span tag
                  [ PP.maybe_just_tag; PP.maybe_nothing_tag ]
                  reject
                     (let k = Pure.fresh supply "pp_just_k" span in
                      let is_just =
                        Pure.fresh supply "pp_is_just" span
                      in
                      Builder.letcont
                        (Runtime.builder_span span)
                        k [ is_just ]
                        (Builder.if_ (Runtime.builder_span span)
                           (v (Runtime.builder_span span) is_just)
                           (exact supply span fields PP.maybe_just_arity
                              reject body)
                           (exact supply span fields
                              PP.maybe_nothing_arity reject body))
                        (Builder.prim
                           (Runtime.builder_span span)
                           Cps.PEq
                           [ v (Runtime.builder_span span) tag;
                             zint (Runtime.builder_span span)
                               PP.maybe_just_tag ]
                           k)))))

let require_payload_shape ?(policy = Policy.all_on) supply span named
    si_fields body =
  let si_on =
    Policy.class_on policy Policy.Ledger_context
    && Policy.class_on policy Policy.Scriptinfo_payload
  in
  if not si_on then body
  else
    match named with
    | Core.Spending ->
        nth supply span si_fields Pv3.ScriptInfo.Spending.maybe_datum_idx
          (fun maybe ->
            require_maybe_datum_shape ~policy supply span ~si_on maybe
              "AdaBasic spending datum option is malformed" body)
    | Core.Minting ->
        nth supply span si_fields Pv3.ScriptInfo.Minting.currency_symbol_idx
          (fun currency ->
            require_payload_kind ~policy supply span currency
              PP.Data_bytes "AdaBasic minting currency symbol is malformed"
              body)
    | Core.Rewarding ->
        nth supply span si_fields Pv3.ScriptInfo.Rewarding.credential_idx
          (fun cred ->
            require_credential_shape ~policy supply span ~si_on cred
              "AdaBasic rewarding credential is malformed" body)
    | Core.Certifying ->
        nth supply span si_fields Pv3.ScriptInfo.Certifying.index_idx
          (fun index ->
            require_payload_kind ~policy supply span index PP.index_kind
              "AdaBasic certifying index is malformed"
              (nth supply span si_fields
                 Pv3.ScriptInfo.Certifying.certificate_idx
                 (fun cert ->
                   (* No separate kind probe: [with_unconstr] below
                      is D2-aware. *)
                   with_unconstr ~policy ~ledger:true supply span cert
                     (fun pair ->
                       with_fst supply span pair (fun tag ->
                           check_tag_lt supply span tag
                             PP.txcert_tag_bound
                             "AdaBasic certifying certificate is malformed"
                             body)))))
    | Core.Voting ->
        nth supply span si_fields Pv3.ScriptInfo.Voting.voter_idx
          (fun voter ->
            (* No separate kind probe: [with_unconstr] below is
               D2-aware. *)
            with_unconstr ~policy ~ledger:true supply span voter
              (fun pair ->
                with_fst supply span pair (fun tag ->
                    check_tag_lt supply span tag PP.voter_tag_bound
                      "AdaBasic voting voter is malformed" body)))
    | Core.Proposing ->
        nth supply span si_fields Pv3.ScriptInfo.Proposing.index_idx
          (fun index ->
            require_payload_kind ~policy supply span index PP.index_kind
              "AdaBasic proposing index is malformed"
              (nth supply span si_fields
                 Pv3.ScriptInfo.Proposing.procedure_idx
                 (fun proposal ->
                   (* No separate kind probe: [with_unconstr] below
                      is D2-aware. *)
                   with_unconstr ~policy ~ledger:true supply span
                     proposal
                     (fun pair ->
                       with_fst supply span pair (fun tag ->
                           with_snd supply span pair (fun fields ->
                                  check_tag supply span tag
                                    PP.proposal_procedure_tag
                                    "AdaBasic proposing procedure is malformed"
                                    (exact supply span fields
                                       PP.proposal_procedure_arity
                                       "AdaBasic proposing procedure is malformed"
                                       (nth supply span fields 0
                                          (fun deposit ->
                                            require_payload_kind ~policy
                                              supply span deposit
                                              PP.proposal_deposit_kind
                                              "AdaBasic proposing procedure is malformed"
                                              (nth supply span fields 1
                                                 (fun return_addr ->
                                                   require_credential_shape
                                                     ~policy supply span
                                                     ~si_on return_addr
                                                     "AdaBasic proposing procedure is malformed"
                                                     (nth supply span
                                                        fields 2
                                                        (fun action ->
                                                          (* No separate kind
                                                             probe:
                                                             [with_unconstr]
                                                             below is
                                                             D2-aware. *)
                                                          with_unconstr
                                                            ~policy
                                                            ~ledger:true
                                                            supply span
                                                            action
                                                            (fun apair ->
                                                              with_fst
                                                                supply
                                                                span
                                                                apair
                                                                (fun atag ->
                                                                  check_tag_lt
                                                                    supply
                                                                    span
                                                                    atag
                                                                    PP.gov_action_tag_bound
                                                                    "AdaBasic proposing procedure is malformed"
                                                                    body)))))))))))))))
    | Core.Any ->
        invalid_arg "basic_ctx_decode: ANY has no payload shape"

(* Ledger shape is off. Project the fields the body reads: no tag, arity,
   or spent-reference check. A named purpose still exposes [si_fields]. *)
let project_context_unchecked supply span ~policy ~purpose ~ctx_var ~body =
  with_unconstr ~policy ~ledger:true supply span ctx_var (fun pair ->
      with_snd supply span pair (fun fields ->
          nth supply span fields 0 (fun txinfo ->
              with_unconstr ~policy ~ledger:true supply span txinfo
                (fun tx_pair ->
                  with_snd supply span tx_pair (fun txinfo_fields ->
                      nth supply span fields 1 (fun redeemer ->
                          nth supply span fields 2 (fun scriptinfo ->
                              let decoded =
                                { txinfo; redeemer; scriptinfo; txinfo_fields;
                                  txinfo_range_tail = "";
                                  txinfo_sigs_tail = "";
                                  si_fields = None; si_maybe_tail = "" }
                              in
                              match purpose with
                              | None | Some Core.Any -> body decoded
                              | Some named ->
                                  with_unconstr ~policy ~ledger:true supply
                                    span scriptinfo (fun si_pair ->
                                      let after si_fields =
                                        body
                                          { decoded with
                                            si_fields = Some si_fields }
                                      in
                                      if
                                        (not
                                           (Policy.class_on policy
                                              Policy.Purpose))
                                        || not
                                             (Policy.class_on policy
                                                Policy.Purpose_tag)
                                      then with_snd supply span si_pair after
                                      else
                                        let tag, _ =
                                          purpose_tag_arity named
                                        in
                                        with_fst supply span si_pair
                                          (fun si_tag ->
                                            check_tag supply span si_tag tag
                                              "AdaBasic wrong script purpose"
                                              (with_snd supply span si_pair
                                                 after))))))))))

(* Decode the ScriptContext triple and, for a named purpose, check the
   purpose tag and exact arity once. R2 decodes with no purpose check.
   The envelope is strict: exactly three context fields (A-2).
   Ledger-context off projects without those shape checks. Purpose off
   drops only the ScriptInfo tag; the arity and the spent reference stay.
   Lane 61: [check_payload] gates the per-purpose payload proof on the
   program actually reading datum fields through the payload. The
   general route decodes only what the program reads; the WITH
   narrowing route proves unread payloads through the shared backend
   gate instead. *)
let with_context ?(policy = Policy.all_on) supply span ~purpose ~ctx_var
    ~check_payload ~body =
  (* Lane 57: txinfo-arity off drops the envelope proofs the same way
     ledger-context off does; the purpose tag still follows purpose. *)
  if
    (not (Policy.class_on policy Policy.Ledger_context))
    || not (Policy.class_on policy Policy.Txinfo_arity)
  then project_context_unchecked supply span ~policy ~purpose ~ctx_var ~body
  else
    with_unconstr ~policy supply span ctx_var (fun pair ->
        with_fst supply span pair (fun tag ->
            check_tag supply span tag Pv3.ScriptContext.constr_tag
              "AdaBasic ScriptContext constructor tag mismatch"
              (with_snd supply span pair (fun fields ->
                   exact_tracked supply span fields [ 1; 2 ] 3
                     "AdaBasic ScriptContext field list is malformed"
                     (fun ctx_tails ->
                       with_head supply span fields (fun txinfo ->
                           check_txinfo_shape ~policy supply span txinfo
                             (fun txinfo_fields tx_tails ->
                               with_head supply span
                                 (List.assoc 1 ctx_tails)
                                 (fun redeemer ->
                                   with_head supply span
                                     (List.assoc 2 ctx_tails)
                                     (fun scriptinfo ->
                                       let decoded =
                                         { txinfo; redeemer; scriptinfo;
                                           txinfo_fields;
                                           txinfo_range_tail =
                                             List.assoc Pv3.TxInfo.valid_range
                                               tx_tails;
                                           txinfo_sigs_tail =
                                             List.assoc Pv3.TxInfo.signatories
                                               tx_tails;
                                           si_fields = None;
                                           si_maybe_tail = "" }
                                       in
                                       match purpose with
                                       | None -> body decoded
                                       | Some Core.Any ->
                                           (* R2 (user decision 2026-11-12):
                                              the ScriptInfo must be a
                                              constructor; tag, arity and
                                              payload stay raw. [~ledger:true]
                                              keeps the MAIN raw bind with
                                              ledger-context off; D2 is the
                                              helper's own (named check at
                                              -O0/-O1, the unwrap's fault at
                                              default/O3). *)
                                           with_unconstr ~policy ~ledger:true
                                             supply span scriptinfo
                                             (fun _ -> body decoded)
                                       | Some named ->
                                           let tag, arity =
                                             purpose_tag_arity named
                                           in
                                           let reject =
                                             "AdaBasic wrong script purpose"
                                           in
                                           (* D2 (user decision 2026-11-05):
                                              the reference kind test
                                              drops at default/O3 (its
                                              [unConstrData] faults on a
                                              non-Constr); id/idx kind
                                              tests stay regardless. *)
                                           let fault =
                                             Policy.class_on policy
                                               Policy.Fault_guards
                                             && Policy.class_on policy
                                                  Policy.Field_kinds
                                             && not
                                                  (Policy.d2_on policy)
                                           in
                                           (* Lane 57: scriptinfo-payload
                                              off drops the ScriptInfo
                                              arity proof; the fields
                                              stay projected and the
                                              tail stays empty, as on
                                              the unchecked path. *)
                                           let si_shapes =
                                             Policy.class_on policy
                                               Policy.Scriptinfo_payload
                                           in
                                           with_unconstr ~policy supply span
                                             scriptinfo (fun si_pair ->
                                               let after si_fields =
                                                 if not si_shapes then
                                                   body
                                                     { decoded with
                                                       si_fields =
                                                         Some si_fields;
                                                       si_maybe_tail = "" }
                                                 else
                                                   exact_tracked supply span
                                                     si_fields [ 1 ] arity
                                                     reject
                                                     (fun si_tails ->
                                                       (* Lane 57:
                                                          txoutref-walk off
                                                          drops the nested
                                                          TxOutRef check;
                                                          it binds nothing,
                                                          so skipping runs
                                                          the body. *)
                                                       let cont =
                                                         body
                                                           { decoded with
                                                             si_fields =
                                                               Some
                                                                 si_fields;
                                                             si_maybe_tail =
                                                               List.assoc 1
                                                                 si_tails }
                                                       in
                                                       (* Lane 61: prove the
                                                          per-purpose
                                                          payload shape
                                                          when
                                                          [check_payload]
                                                          holds, before
                                                          the body (and
                                                          the
                                                          spent-reference
                                                          walk) runs. *)
                                                       let cont =
                                                         if not check_payload
                                                         then cont
                                                         else
                                                           require_payload_shape
                                                             ~policy supply
                                                             span named
                                                             si_fields cont
                                                       in
                                                       if
                                                         not
                                                           (Policy.class_on
                                                              policy
                                                              Policy.Txoutref_walk)
                                                       then cont
                                                       else
                                                         with_spent_ref
                                                           ~fault
                                                           ~d2_checks:
                                                             (not
                                                                (Policy.d2_on
                                                                   policy))
                                                             supply span
                                                           named si_fields
                                                           cont)
                                               in
                                              if
                                                (not
                                                   (Policy.class_on policy
                                                      Policy.Purpose))
                                                || not
                                                     (Policy.class_on policy
                                                        Policy.Purpose_tag)
                                              then
                                                with_snd supply span si_pair
                                                  after
                                              else
                                                with_fst supply span si_pair
                                                  (fun si_tag ->
                                                    check_tag supply span
                                                      si_tag tag reject
                                                      (with_snd supply span
                                                         si_pair after))))))))))))

(* Validate the whole signatories list. The TxInfo field is Data, and the
   list builtins need a list value (never Data), so unListData first; every
   element must be bytes Data of exactly 28 bytes (a declared PaymentKeyHash)
   or the script rejects explicitly. The list may have any length: no count
   is kept (the former LD-A3 limit of 8 is removed). The body receives the
   LIST value, which the membership walk consumes directly. *)
let with_signers ?(policy = Policy.all_on) supply span ~txinfo_fields
    ~sigs_tail ~body =
  (* Lane 57: txinfo-arity off takes the re-walk path the same way
     ledger-context off does; the proven tail is unbound then. *)
  if
    (not (Policy.class_on policy Policy.Ledger_context))
    || not (Policy.class_on policy Policy.Txinfo_arity)
  then
    nth supply span txinfo_fields Pv3.TxInfo.signatories (fun signatories ->
        with_un_list ~policy ~ledger:true supply span signatories body)
  else
    let fault_on = Policy.class_on policy Policy.Fault_guards in
    (* Lane 57: field-kinds off drops the inlined ChooseData probes too.
       The null test that ends the walk, and the 28-byte length, stay.
       D2 (user decision 2026-11-05): with the D2 bit set (default/O3)
       the probes drop the same way — the signatories probe guards
       [unListData], the element probe guards [unBData], and the
       28-byte length check stays; -O0/-O1 keep every named check. *)
    let kind data want cont =
      if
        fault_on
        && Policy.class_on policy Policy.Field_kinds
        && not (Policy.d2_on policy)
      then when_data_kind supply span data want cont
      else cont
    in
    let sp = Runtime.builder_span span in
  (* [sigs_tail] is the TxInfo tail after 8 advances, exposed by the
     shape proof: heading it replaces the 8-tail [nth] re-descent. *)
  (fun _fields ->
                 with_head supply span sigs_tail
                   (fun signatories ->
                     let unlist_k = Pure.fresh supply "sig_unl_k" span in
                     let xs_list = Pure.fresh supply "sig_xs_list" span in
                     let self = Pure.fresh supply "sig_self" span in
                     let xs = Pure.fresh supply "sig_xs" span in
                     let callback = Pure.fresh supply "sig_k" span in
                     let null_k = Pure.fresh supply "sig_null_k" span in
                     let is_null = Pure.fresh supply "sig_is_null" span in
                     let head_k = Pure.fresh supply "sig_hd_k" span in
                     let head = Pure.fresh supply "sig_hd" span in
                     let bytes_k = Pure.fresh supply "sig_b_k" span in
                     let bytes = Pure.fresh supply "sig_b" span in
                     let tail_k = Pure.fresh supply "sig_tl_k" span in
                     let tail = Pure.fresh supply "sig_tl" span in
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
                                     (Builder.app sp (v sp self)
                                        [ v sp tail; v sp callback ])
                                     (Builder.prim sp Cps.PTailList
                                        [ v sp xs ] tail_k)))
                                  (kind head 4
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
                                   (lambda callback loop_body))))
                          (Builder.app sp (v sp loop)
                             [ v sp xs_list;
                               lambda done_ (body xs_list) ]))
                       (kind signatories 2
                          (Builder.prim sp Cps.PUnListData [ v sp signatories ]
                             unlist_k)))) txinfo_fields

(* Decode one interval Bound to (extended-tag, extended-fields,
   closure-tag): Constr 0 [Extended, Closure] with exact arity. *)
let with_bound_parts ?(policy = Policy.all_on) supply span bound_var reject body =
  with_unconstr ~policy supply span bound_var (fun pair ->
      with_fst supply span pair (fun tag ->
          check_tag supply span tag Pv3.Interval.Bound.constr_tag reject
            (with_snd supply span pair (fun fields ->
                 exact_tracked supply span fields [ 1 ] 2 reject
                   (fun tails ->
                     with_head supply span fields (fun extended ->
                         with_head supply span (List.assoc 1 tails)
                           (fun closure ->
                             with_unconstr ~policy supply span closure
                               (fun closure_pair ->
                                 with_fst supply span closure_pair
                                   (fun closure_tag ->
                                     with_snd supply span closure_pair
                                       (fun closure_fields ->
                                         exact supply span closure_fields 0
                                           reject
                                           (body extended
                                              closure_tag)))))))))))

(* The integer inside a Finite point whose pair is already unwrapped and
   whose tag is already proven to be Finite: exactly one field, integer. *)
let with_finite_payload ?(policy = Policy.all_on) supply span pair reject body =
  with_snd supply span pair (fun fields ->
      exact supply span fields 1 reject
        (nth supply span fields 0 (fun t_data ->
             with_un_int ~policy supply span t_data body)))

(* Decode Finite [t] to its integer; anything else rejects. *)
let with_finite ?(policy = Policy.all_on) supply span extended_var reject body =
  with_unconstr ~policy supply span extended_var (fun pair ->
      with_fst supply span pair (fun tag ->
          check_tag supply span tag Pv3.Interval.Extended.finite_tag reject
            (with_finite_payload ~policy supply span pair reject body)))

(* Ledger shape of the validity range is off. A finite lower point still
   yields an integer. Closure tag 0 is open (t + 1); every other tag,
   including a closure Constr 2 [], is closed (t) and is not rejected. *)
let project_validity_lower_unchecked supply span ~policy ~txinfo_fields ~body =
  let sp = Runtime.builder_span span in
  nth supply span txinfo_fields Pv3.TxInfo.valid_range (fun range ->
      with_unconstr ~policy ~ledger:true supply span range (fun range_pair ->
          with_snd supply span range_pair (fun range_fields ->
              nth supply span range_fields 0 (fun lower ->
                  with_unconstr ~policy ~ledger:true supply span lower
                    (fun lower_pair ->
                      with_snd supply span lower_pair (fun lb_fields ->
                          nth supply span lb_fields 0 (fun extended ->
                              nth supply span lb_fields 1 (fun closure ->
                                  with_unconstr ~policy ~ledger:true supply
                                    span extended (fun ext_pair ->
                                      with_fst supply span ext_pair
                                        (fun ext_tag ->
                                          check_tag supply span ext_tag
                                            Pv3.Interval.Extended.finite_tag
                                            "AdaBasic validity lower bound is not finite"
                                            (with_snd supply span ext_pair
                                               (fun ext_fields ->
                                                  nth supply span ext_fields 0
                                                    (fun t_data ->
                                                      with_un_int ~policy
                                                        ~ledger:true supply
                                                        span t_data (fun t ->
                                                          with_unconstr
                                                            ~policy
                                                            ~ledger:true
                                                            supply span
                                                            closure
                                                            (fun clos_pair ->
                                                              with_fst supply
                                                                span clos_pair
                                                                (fun clos_tag ->
                                                                  let open_k =
                                                                    Pure.fresh
                                                                      supply
                                                                      "open_k"
                                                                      span
                                                                  in
                                                                  let opened =
                                                                    Pure.fresh
                                                                      supply
                                                                      "open"
                                                                      span
                                                                  in
                                                                  let bump_k =
                                                                    Pure.fresh
                                                                      supply
                                                                      "bump_k"
                                                                      span
                                                                  in
                                                                  let bumped =
                                                                    Pure.fresh
                                                                      supply
                                                                      "bumped"
                                                                      span
                                                                  in
                                                                  let eff_k =
                                                                    Pure.fresh
                                                                      supply
                                                                      "eff_k"
                                                                      span
                                                                  in
                                                                  let eff =
                                                                    Pure.fresh
                                                                      supply
                                                                      "eff"
                                                                      span
                                                                  in
                                                                  let closed_branch =
                                                                    Builder.letcont
                                                                      sp eff_k
                                                                      [ eff ]
                                                                      (body eff)
                                                                      (Builder.cont_app
                                                                         sp
                                                                         eff_k
                                                                         [ v sp t ])
                                                                  in
                                                                  let open_branch =
                                                                    Builder.letcont
                                                                      sp bump_k
                                                                      [ bumped ]
                                                                      (Builder.letcont
                                                                         sp
                                                                         eff_k
                                                                         [ eff ]
                                                                         (body
                                                                            eff)
                                                                         (Builder.cont_app
                                                                            sp
                                                                            eff_k
                                                                            [ v sp
                                                                                bumped ]))
                                                                      (Builder.prim
                                                                         sp
                                                                         Cps.PAdd
                                                                         [ v sp t;
                                                                           zint sp
                                                                             1 ]
                                                                         bump_k)
                                                                  in
                                                                  Builder.letcont
                                                                    sp open_k
                                                                    [ opened ]
                                                                    (Builder.if_
                                                                       sp
                                                                       (v sp
                                                                          opened)
                                                                       open_branch
                                                                       closed_branch)
                                                                    (Builder.prim
                                                                       sp
                                                                       Cps.PEq
                                                                       [ v sp
                                                                           clos_tag;
                                                                         zint sp
                                                                           0 ]
                                                                       open_k)))))))))))))))))

(* Ledger shape of the upper bound is off. Closure tag 0 is open (t - 1);
   every other closure tag is closed. An extended tag other than Finite
   reads as no upper bound. *)
let project_validity_upper_unchecked supply span ~policy ~txinfo_fields ~body =
  let sp = Runtime.builder_span span in
  let z = Pure.fresh supply "zero" span in
  let f = Pure.fresh supply "fin" span in
  let inf = Pure.fresh supply "inf" span in
  Builder.let_ sp z (Builder.integer sp Z.zero)
    (Builder.let_ sp f (Builder.bool sp false)
       (Builder.let_ sp inf (Builder.bool sp true)
          (nth supply span txinfo_fields Pv3.TxInfo.valid_range (fun range ->
               with_unconstr ~policy ~ledger:true supply span range
                 (fun range_pair ->
                   with_snd supply span range_pair (fun range_fields ->
                       nth supply span range_fields 1 (fun upper ->
                           with_unconstr ~policy ~ledger:true supply span upper
                             (fun up_pair ->
                               with_snd supply span up_pair (fun ub_fields ->
                                   nth supply span ub_fields 0 (fun extended ->
                                       nth supply span ub_fields 1
                                         (fun closure ->
                                           with_unconstr ~policy ~ledger:true
                                             supply span extended
                                             (fun ext_pair ->
                                               with_fst supply span ext_pair
                                                 (fun ext_tag ->
                                                   let fin_k =
                                                     Pure.fresh supply "fin_k"
                                                       span
                                                   in
                                                   let is_fin =
                                                     Pure.fresh supply "is_fin"
                                                       span
                                                   in
                                                   let neg_k =
                                                     Pure.fresh supply "neg_k"
                                                       span
                                                   in
                                                   let is_neg =
                                                     Pure.fresh supply "is_neg"
                                                       span
                                                   in
                                                   let pos_k =
                                                     Pure.fresh supply "pos_k"
                                                       span
                                                   in
                                                   let is_pos =
                                                     Pure.fresh supply "is_pos"
                                                       span
                                                   in
                                                   let infinite = body z inf in
                                                   let finite_branch =
                                                     with_snd supply span
                                                       ext_pair
                                                       (fun ext_fields ->
                                                         nth supply span
                                                           ext_fields 0
                                                           (fun t_data ->
                                                             with_un_int ~policy
                                                               ~ledger:true
                                                               supply span
                                                               t_data (fun t ->
                                                                 with_unconstr
                                                                   ~policy
                                                                   ~ledger:true
                                                                   supply span
                                                                   closure
                                                                   (fun clos_pair ->
                                                                     with_fst
                                                                       supply
                                                                       span
                                                                       clos_pair
                                                                       (fun clos_tag ->
                                                                         let open_k =
                                                                           Pure.fresh
                                                                             supply
                                                                             "open_k"
                                                                             span
                                                                         in
                                                                         let opened =
                                                                           Pure.fresh
                                                                             supply
                                                                             "open"
                                                                             span
                                                                         in
                                                                         let sub_k =
                                                                           Pure.fresh
                                                                             supply
                                                                             "sub_k"
                                                                             span
                                                                         in
                                                                         let subbed =
                                                                           Pure.fresh
                                                                             supply
                                                                             "subbed"
                                                                             span
                                                                         in
                                                                         let eff_k =
                                                                           Pure.fresh
                                                                             supply
                                                                             "eff_k"
                                                                             span
                                                                         in
                                                                         let eff =
                                                                           Pure.fresh
                                                                             supply
                                                                             "eff"
                                                                             span
                                                                         in
                                                                         let closed_branch =
                                                                           Builder.letcont
                                                                             sp
                                                                             eff_k
                                                                             [ eff ]
                                                                             (body
                                                                                eff
                                                                                f)
                                                                             (Builder.cont_app
                                                                                sp
                                                                                eff_k
                                                                                [ v sp
                                                                                    t ])
                                                                         in
                                                                         let open_branch =
                                                                           Builder.letcont
                                                                             sp
                                                                             sub_k
                                                                             [ subbed ]
                                                                             (Builder.letcont
                                                                                sp
                                                                                eff_k
                                                                                [ eff ]
                                                                                (body
                                                                                   eff
                                                                                   f)
                                                                                (Builder.cont_app
                                                                                   sp
                                                                                   eff_k
                                                                                   [ v sp
                                                                                       subbed ]))
                                                                             (Builder.prim
                                                                                sp
                                                                                Cps.PSub
                                                                                [ v sp
                                                                                    t;
                                                                                  zint
                                                                                    sp
                                                                                    1 ]
                                                                                sub_k)
                                                                         in
                                                                         Builder.letcont
                                                                           sp
                                                                           open_k
                                                                           [ opened ]
                                                                           (Builder.if_
                                                                              sp
                                                                              (v sp
                                                                                 opened)
                                                                              open_branch
                                                                              closed_branch)
                                                                           (Builder.prim
                                                                              sp
                                                                              Cps.PEq
                                                                              [ v sp
                                                                                  clos_tag;
                                                                                zint
                                                                                  sp 0 ]
                                                                              open_k))))))
                                                   in
                                                   let dispatch =
                                                     Builder.if_ sp
                                                       (v sp is_fin)
                                                       finite_branch
                                                       (Builder.if_ sp
                                                          (v sp is_neg)
                                                          infinite
                                                          (Builder.if_ sp
                                                             (v sp is_pos)
                                                             infinite infinite))
                                                   in
                                                   Builder.letcont sp fin_k
                                                     [ is_fin ]
                                                     (Builder.letcont sp neg_k
                                                        [ is_neg ]
                                                        (Builder.letcont sp
                                                           pos_k [ is_pos ]
                                                           dispatch
                                                           (Builder.prim sp
                                                              Cps.PEq
                                                              [ v sp ext_tag;
                                                                zint sp
                                                                  Pv3.Interval
                                                                    .Extended
                                                                    .pos_inf_tag
                                                              ]
                                                              pos_k))
                                                        (Builder.prim sp
                                                           Cps.PEq
                                                           [ v sp ext_tag;
                                                             zint sp
                                                               Pv3.Interval
                                                                 .Extended
                                                                 .neg_inf_tag
                                                           ]
                                                           neg_k))
                                                     (Builder.prim sp Cps.PEq
                                                        [ v sp ext_tag;
                                                          zint sp
                                                            Pv3.Interval
                                                              .Extended
                                                              .finite_tag ]
                                                        fin_k))))))))))))))

(* The effective validity lower bound: closed t reads t, open t reads
   t + 1; an infinite or malformed lower bound rejects. *)
let with_validity_lower ?(policy = Policy.all_on) supply span ~txinfo_fields
    ~range_tail ~body =
  (* Lane 57: txinfo-arity off takes the unchecked projection the same
     way ledger-context off does; the proven tail is unbound then. *)
  if
    (not (Policy.class_on policy Policy.Ledger_context))
    || not (Policy.class_on policy Policy.Txinfo_arity)
  then
    project_validity_lower_unchecked supply span ~policy ~txinfo_fields ~body
  else
  let sp = Runtime.builder_span span in
  (* [range_tail] is the TxInfo tail after 7 advances, exposed by the shape
     proof: heading it replaces the 7-tail [nth] re-descent. *)
  (fun _fields ->
                 with_head supply span range_tail (fun range ->
                     with_unconstr ~policy supply span range (fun range_pair ->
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
                                           with_bound_parts ~policy supply span lower
                                             "AdaBasic validity interval is \
                                              malformed"
                                             (fun extended closure_tag ->
                                               with_finite ~policy supply span extended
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
let with_validity_upper ?(policy = Policy.all_on) supply span ~txinfo_fields
    ~range_tail ~body =
  (* Lane 57: txinfo-arity off takes the unchecked projection the same
     way ledger-context off does; the proven tail is unbound then. *)
  if
    (not (Policy.class_on policy Policy.Ledger_context))
    || not (Policy.class_on policy Policy.Txinfo_arity)
  then
    project_validity_upper_unchecked supply span ~policy ~txinfo_fields ~body
  else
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
          (* [range_tail] is the TxInfo tail after 7 advances, exposed by
             the shape proof: heading it replaces the [nth] re-descent. *)
          ((fun _fields ->
                 with_head supply span range_tail (fun range ->
                     with_unconstr ~policy supply span range (fun range_pair ->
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
                                           with_bound_parts ~policy supply span upper
                                             "AdaBasic validity interval is \
                                              malformed"
                                             (fun extended closure_tag ->
                                               with_unconstr ~policy supply span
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
                                                         with_finite_payload ~policy
                                                           supply span ext_pair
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
let rec with_datum_fields ?(policy = Policy.all_on) supply span ~si_fields
    ~maybe_tail ~(record : Core.record_declaration) ~body =
  (* [maybe_tail] is the ScriptInfo tail after 1 advance, exposed by the
     purpose check (ledger on); heading it replaces the [nth] re-descent.
     Ledger-context off re-walks with [nth] as before. Lane 57:
     txinfo-arity or scriptinfo-payload off re-walks too: the tail is
     unbound then (the envelope/arity proof that exposed it is gone). *)
  (fun si_fields ->
          (if
             (not (Policy.class_on policy Policy.Ledger_context))
             || not (Policy.class_on policy Policy.Txinfo_arity)
             || not (Policy.class_on policy Policy.Scriptinfo_payload)
           then nth supply span si_fields 1
           else with_head supply span maybe_tail)
            (fun maybe ->
              with_unconstr ~policy supply span maybe (fun maybe_pair ->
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
                                   with_unconstr ~policy supply span datum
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
                                                  let track =
                                                    List.init
                                                      (max 0 (arity - 1))
                                                      (fun i -> i + 1)
                                                  in
                                                  exact_tracked supply span
                                                    datum_fields track arity
                                                    "AdaBasic datum constructor shape mismatch"
                                                    (fun tails ->
                                                       bind_datum_fields
                                                         ~policy supply span
                                                         datum_fields tails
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

and bind_datum_fields ?(policy = Policy.all_on) supply span datum_fields tails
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
            (* Field 0 is the head; every later field heads the tail the
               arity proof exposed instead of re-walking from the head. *)
            let head_of =
              if index = 0 then datum_fields else List.assoc index tails
            in
            with_head supply span head_of (fun field_data ->
                let continue var =
                  walk (index + 1) ((field.Core.field_name, var) :: binders)
                    rest
                in
                match decode with
                | `Int -> with_un_int ~policy supply span field_data continue
                | `Bytes -> with_un_bytes ~policy supply span field_data continue
                | `Key28 ->
                    with_un_bytes ~policy supply span field_data (fun var ->
                        when_length_28 supply span var (continue var))))
  in
  walk 0 [] fields

(* Decode the script redeemer Constr tag for bindless SELECT CASE
   dispatch. A non-Constr redeemer traps fail-closed in the builtin. *)
let with_redeemer_tag ?(policy = Policy.all_on) supply span ~redeemer ~body =
  with_unconstr ~policy supply span redeemer (fun pair ->
      with_fst supply span pair body)

(* Lane 89 r2 (FAM-1 parity): the redeemer value views and the script
   field projections. These mirror the residual narrowing/record routes'
   projections exactly: raw unwraps with no kind probe. The envelope and
   purpose gates above are the check (a program that reaches these
   projections on a well-formed context decodes the same values the
   older routes read); a wrong-shaped value traps fail-closed in the
   builtin, the same rejection kind as the older routes produce. *)

(* A raw unwrap with no kind probe: the residual projections this mirrors
   are unconditional. *)
let with_raw_unwrap supply span data_var ~prim ~label body =
  let sp = Runtime.builder_span span in
  let k = Pure.fresh supply (label ^ "_k") span in
  let out = Pure.fresh supply label span in
  Builder.letcont sp k [ out ] (body out)
    (Builder.prim sp prim [ v sp data_var ] k)

(* The redeemer as an integer (time/deadline views): raw unIData. *)
let with_redeemer_int supply span ~redeemer ~body =
  with_raw_unwrap supply span redeemer ~prim:Cps.PUnIData ~label:"rint" body

(* The redeemer as bytes (key view): raw unBData. *)
let with_redeemer_bytes supply span ~redeemer ~body =
  with_raw_unwrap supply span redeemer ~prim:Cps.PUnBData ~label:"rbytes"
    body

(* The spent TxOutRef field 0 (transaction id bytes): head the ScriptInfo
   fields, unwrap the TxOutRef Constr, take field 0, decode bytes. All
   raw, as the residual route projects it. *)
let with_script_ref_id supply span ~si_fields ~body =
  with_head supply span si_fields (fun ref_data ->
      with_raw_unwrap supply span ref_data ~prim:Cps.PUnConstrData
        ~label:"ref_pair" (fun pair ->
          with_snd supply span pair (fun fields ->
              with_head supply span fields (fun id_data ->
                  with_raw_unwrap supply span id_data ~prim:Cps.PUnBData
                    ~label:"ref_id" body))))

(* The minting CurrencySymbol (policy bytes): head the ScriptInfo fields
   and decode bytes. Raw, as the residual route projects it. *)
let with_script_policy supply span ~si_fields ~body =
  with_head supply span si_fields (fun policy_data ->
      with_raw_unwrap supply span policy_data ~prim:Cps.PUnBData
        ~label:"policy" body)
