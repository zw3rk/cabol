(* D-P lane (gap-closure 2026-10-03) — pascard output-datum / continuation
   reads.

   Lowers the typed output-datum reads ([Context.Tx.OutputDatum(<output>)])
   and the flat-body guards that consume them straight to CPS terms,
   composing the residual with [Cps_builder] exactly the way the backend's
   [Residual_sc_fragment] walks do — the same posture as the VP lane,
   whose module this one reuses ([Value_predicates] has no .mli; both live
   in pascard because the backend fragment module is closed and
   [src/backend] is outside the lane's ACL). The walks mirror the
   documented Plutus V3 ledger shapes:

   - ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo] (3 fields);
   - TxInfo = Constr 0 [16 fields]; outputs = field 2, valid_range =
     field 7, signatories = field 8 ([Cabol_common.Plutus_v3.TxInfo]);
   - TxOut = Constr 0 [Address, Value, OutputDatum, Maybe ScriptRef];
   - OutputDatum = NoDatum (Constr 0 []) | OutputDatumHash (Constr 1
     [B hash]) | OutputDatum (Constr 2 [Data]);
   - Interval = Constr 0 [LowerBound, UpperBound]; Bound = Constr 0
     [Extended, Closure]; Extended = Finite (Constr 1 [I t]); Closure =
     False (Constr 0 []) | True (Constr 1 []). The walk checks constructor
     kind, then zero fields, then the tag. A malformed kind, a non-empty
     field list, or any other tag is the explicit reject. An open lower
     bound reads t+1.

   Fail-closed laws:

   - A read demands an INLINE datum: NoDatum and hash-only outputs are a
     named policy reject at the read (never a silent default); a
     non-Constr output/datum fails the UnConstrData builtin.
   - Reading field [n] of an output's datum pins that output's datum
     Constr arity to EXACTLY (highest field index read for that output)
     + 1 — the R-P law that the reads declare the ABI, at flat-body
     granularity. A read ONLY through [Tag] pins arity 0 (the bare-label
     ABI): a fielded datum for such an output rejects. Short field lists
     fail the tailList builtin before the gate; long lists hit the named
     arity reject.
   - The validity walk compares the effective lower endpoint (closure
     honored: open lower = t+1) against the read deadline — [<=] for
     StartsAtOrAfter, [<] for StartsAfter. A non-finite lower bound
     rejects (fail closed), matching the backend validity walk.

   Placement: the reads lower as ONE pascard-side residual, so a claimed
   program is a flat body of supported require guards ending in accept.
   Case dispatch, the paid legs, and the canonical-case-only legs
   (redeemer reads, Sha256, Message, AuthoritySpent, MintsExactlyOne,
   CountUnique, the VP value family) refuse located — composition needs
   the backend fragment seam, which is a lane-ACL finding, not a
   semantics decision. Purpose is Spending-only (the route may decode the
   Spending datum envelope for [Datum.<field>] operands); anything else
   is the located PASC-P5-E013 refusal, exactly the VP law. *)

module S = Surface_ast
module P = Pascore
module C = Cabol_cps.Cps_ast
module B = Cabol_backend
module P3 = Cabol_common.Plutus_v3
module VP = Value_predicates

open Cabol_backend

let language_id = VP.language_id
let language_version = VP.language_version

(* Same placement/composition code as the VP route: both pascard-side
   residual routes refuse misplacement in the same diagnostic family. *)
let placement_code = VP.placement_code

(* ------------------------------------------------------------------ *)
(* Scan / routing                                                      *)
(* ------------------------------------------------------------------ *)

type scan =
  | No_output_datum_reads
  | Route_output_datum
  | Refuse of S.span * string

let bytes_has_read = function
  | P.Bytes_output_datum_field _ -> true
  | _ -> false

let int_has_read = function
  | P.Int_output_datum_field _ | P.Int_output_datum_tag _ -> true
  | _ -> false

(* Whether the predicate carries an output-datum read anywhere in its
   operands. Every predicate family that takes operands is enumerated so
   a new family cannot silently bypass the scan. *)
let predicate_has_read = function
  | P.V2_signed_by { signer; _ } -> bytes_has_read signer
  | P.V2_validity_starts_at_or_after { deadline; _ }
  | P.V2_validity_starts_after { deadline; _ } ->
      int_has_read deadline
  | P.V2_validity_datum_deadline _ -> false
  | P.V2_value_paid_to_at_least { beneficiary; amount; _ } ->
      bytes_has_read beneficiary || int_has_read amount
  | P.V2_redeemer_message _ -> false
  | P.V2_redeemer_sha256 { digest; _ } -> bytes_has_read digest
  | P.V2_authority_spent _ -> false
  | P.V2_mints_exactly_one _ -> false
  | P.V2_unique_count_at_least _ -> false
  | P.V2_output_pays_asset_at_least { party; symbol; token; quantity; _ }
    ->
      bytes_has_read party || bytes_has_read symbol || bytes_has_read token
      || int_has_read quantity
  | P.V2_asset_paid_to_at_least { party; symbol; token; bound; _ } ->
      bytes_has_read party || bytes_has_read symbol || bytes_has_read token
      || int_has_read bound
  | P.V2_output_pays_lovelace_at_least { party; lovelace; _ } ->
      bytes_has_read party || int_has_read lovelace
  | P.V2_mints_asset_at_least { symbol; token; bound; _ } ->
      bytes_has_read symbol || bytes_has_read token || int_has_read bound
  | P.V2_mints_asset_exactly { symbol; token; quantity; _ } ->
      bytes_has_read symbol || bytes_has_read token
      || int_has_read quantity
  | P.V2_spends_asset_at_least { symbol; token; bound; _ } ->
      bytes_has_read symbol || bytes_has_read token || int_has_read bound
  (* I-P / T-P families (merged 2026-10-03): enumerated so the new
     families cannot silently bypass the scan; their legs compose-refuse
     below when the program carries output-datum reads. *)
  | P.V2_own_hash_is { expected; _ } -> bytes_has_read expected
  | P.V2_validity_ends_before { bound; _ }
  | P.V2_validity_ends_at_or_before { bound; _ } ->
      int_has_read bound
  (* XR family (2026-10-03): enumerated so the new family cannot silently
     bypass the scan; its guards compose-refuse below when the program
     carries output-datum reads. *)
  | P.V2_reward_cred_is { expected; _ } -> bytes_has_read expected
  | P.V2_reward_cred_is_pub_key _ -> false
  | P.V2_withdraws_from { cred; _ } -> bytes_has_read cred
  | P.V2_withdraws_at_least { cred; minimum; _ } ->
      bytes_has_read cred || int_has_read minimum
  (* XP family (2026-10-08): enumerated so the governance boundaries
     cannot silently bypass the scan; their guards compose-refuse below
     when the program carries output-datum reads. *)
  | P.V2_cert_kind_is _ -> false
  | P.V2_cert_cred_is { expected; _ } -> bytes_has_read expected
  | P.V2_voter_kind_is _ -> false
  | P.V2_voter_cred_is { expected; _ } -> bytes_has_read expected
  | P.V2_proposal_action_is _ -> false
  | P.V2_proposal_deposit_at_least { minimum; _ } -> int_has_read minimum

let compose_refusal what span =
  Refuse
    ( span,
      Printf.sprintf
        "%s cannot compose with output-datum reads on this route: \
         output-datum reads lower as one pascard-side residual, so a \
         program carries output-datum-reading guards only (composition \
         needs the backend fragment seam — a lane-ACL finding, not a \
         semantics decision)" what )

(* The legs this route lowers when the program carries reads. Everything
   else composes-refuses (located), naming the leg. *)
let supported_leg (pred : P.v2_predicate) : (unit, S.span * string) result
    =
  match pred with
  | P.V2_signed_by { signer; span; _ } -> (
      match signer with
      | P.Bytes_lit _ | P.Bytes_datum _ | P.Bytes_output_datum_field _ ->
          Ok ()
      | P.Bytes_redeemer_field _ ->
          Error (span, "a redeemer-field SignedBy")
      | P.Bytes_own_hash _ -> Error (span, "an own-hash SignedBy")
      | P.Bytes_reward_cred _ ->
          Error (span, "a reward-credential SignedBy"))
  | P.V2_validity_starts_at_or_after { deadline; span; _ }
  | P.V2_validity_starts_after { deadline; span; _ } -> (
      match deadline with
      | P.Int_lit _ | P.Int_datum _ | P.Int_output_datum_field _
      | P.Int_output_datum_tag _ ->
          Ok ()
      | P.Int_redeemer_field _ | P.Int_redeemer_tag _ ->
          Error (span, "a redeemer-field validity bound")
      | P.Int_arith _ -> Error (span, "an arithmetic validity bound"))
  | P.V2_validity_datum_deadline _ -> Ok ()
  | P.V2_value_paid_to_at_least { span; _ } ->
      Error (span, "a ValuePaidToAtLeast leg")
  | P.V2_redeemer_message { span; _ } ->
      Error (span, "a Redeemer.Message leg")
  | P.V2_redeemer_sha256 { span; _ } ->
      Error (span, "a Redeemer.Sha256 leg")
  | P.V2_authority_spent { span; _ } ->
      Error (span, "an AuthoritySpent leg")
  | P.V2_mints_exactly_one { span; _ } ->
      Error (span, "a MintsExactlyOne leg")
  | P.V2_unique_count_at_least { span; _ } ->
      Error (span, "a CountUnique leg")
  | P.V2_output_pays_asset_at_least { span; _ } ->
      Error (span, "an OutputPaysAssetAtLeast leg")
  | P.V2_asset_paid_to_at_least { span; _ } ->
      Error (span, "an AssetPaidToAtLeast leg")
  | P.V2_output_pays_lovelace_at_least { span; _ } ->
      Error (span, "an OutputPaysLovelaceAtLeast leg")
  | P.V2_mints_asset_at_least { span; _ } ->
      Error (span, "a MintsAssetAtLeast leg")
  | P.V2_mints_asset_exactly { span; _ } ->
      Error (span, "a MintsAssetExactly leg")
  | P.V2_spends_asset_at_least { span; _ } ->
      Error (span, "a SpendsAssetAtLeast leg")
  | P.V2_own_hash_is { span; _ } -> Error (span, "an OwnHashIs leg")
  | P.V2_validity_ends_before { span; _ } ->
      Error (span, "a ValidityEndsBefore leg")
  | P.V2_validity_ends_at_or_before { span; _ } ->
      Error (span, "a ValidityEndsAtOrBefore leg")
  | P.V2_reward_cred_is { span; _ } ->
      Error (span, "a RewardCredIs leg")
  | P.V2_reward_cred_is_pub_key { span; _ } ->
      Error (span, "a RewardCredIsPubKey leg")
  | P.V2_withdraws_from { span; _ } ->
      Error (span, "a WithdrawsFrom leg")
  | P.V2_withdraws_at_least { span; _ } ->
      Error (span, "a WithdrawsAtLeast leg")
  | P.V2_cert_kind_is { span; _ } -> Error (span, "a CertKindIs leg")
  | P.V2_cert_cred_is { span; _ } -> Error (span, "a CertCredIs leg")
  | P.V2_voter_kind_is { span; _ } -> Error (span, "a VoterKindIs leg")
  | P.V2_voter_cred_is { span; _ } -> Error (span, "a VoterCredIs leg")
  | P.V2_proposal_action_is { span; _ } ->
      Error (span, "a ProposalActionIs leg")
  | P.V2_proposal_deposit_at_least { span; _ } ->
      Error (span, "a ProposalDepositAtLeast leg")

let scan_program (program : P.v2_program) : scan =
  (* First read anywhere, noting whether it sits under a case dispatch. *)
  let rec first_read under_case = function
    | [] -> None
    | P.V2_require (pred, span) :: rest ->
        if predicate_has_read pred then Some (span, under_case)
        else first_read under_case rest
    | P.V2_accept _ :: rest -> first_read under_case rest
    | P.V2_case { arms; default; _ } :: rest -> (
        let in_stmts stmts = first_read true stmts in
        let arm_hit =
          List.find_map
            (fun (arm : P.v2_case_arm) -> in_stmts arm.P.body)
            arms
        in
        let hit =
          match arm_hit with
          | Some _ as hit -> hit
          | None -> in_stmts default
        in
        (match hit with
         | Some _ as hit -> hit
         | None -> first_read under_case rest))
  in
  match first_read false program.P.body with
  | None -> No_output_datum_reads
  | Some (read_span, under_case) ->
      if under_case then
        Refuse
          ( read_span,
            "this output-datum read sits under case dispatch, which the \
             output-datum route does not wire (PASC-P5-E025); place the \
             require at the program's top level" )
      else
        (* Flat placement: requires* then exactly one final accept. *)
        let rec placement = function
          | [] -> Some (program.P.span, "the body must end in accept")
          | [ P.V2_accept _ ] -> None
          | P.V2_require (pred, _rspan) :: rest -> (
              match supported_leg pred with
              | Ok () -> placement rest
              | Error (span, what) -> Some (span, what))
          | (P.V2_accept span | P.V2_case { span; _ }) :: _ ->
              Some (span, "accept must be the final statement")
        in
        (match program.P.body with
         | [] ->
             compose_refusal "the body must end in accept" program.P.span
         | body -> (
             match placement body with
             | Some (span, what) -> compose_refusal what span
             | None -> Route_output_datum))

(* ------------------------------------------------------------------ *)
(* Diagnostics                                                         *)
(* ------------------------------------------------------------------ *)

let error_outcome = VP.error_outcome

let flat_legs (body : P.v2_statement list) : (P.v2_predicate * S.span) list
    =
  List.filter_map
    (function P.V2_require (pred, span) -> Some (pred, span) | _ -> None)
    body

(* ------------------------------------------------------------------ *)
(* Per-output datum ABI (the reads declare the arity — R-P's law)      *)
(* ------------------------------------------------------------------ *)

(* For every output index read anywhere in the body: [Some max_field]
   when field reads exist (exact arity = max_field + 1), [None] when the
   output is read only through Tag (exact arity 0). Outputs never read
   are absent. *)
let output_arities (legs : (P.v2_predicate * S.span) list) :
    (int * int option) list =
  let ensure table output =
    if List.mem_assoc output table then table else (output, None) :: table
  in
  let add_field table output field =
    let table = ensure table output in
    let merged =
      match List.assoc output table with
      | Some m when field > m -> Some field
      | Some m -> Some m
      | None -> Some field
    in
    (output, merged) :: List.remove_assoc output table
  in
  let step table (pred, _) =
    match pred with
    | P.V2_signed_by
        { signer = P.Bytes_output_datum_field { output; field; _ }; _ } ->
        add_field table output field
    | P.V2_validity_starts_at_or_after
        { deadline = P.Int_output_datum_field { output; field; _ }; _ }
    | P.V2_validity_starts_after
        { deadline = P.Int_output_datum_field { output; field; _ }; _ } ->
        add_field table output field
    | P.V2_validity_starts_at_or_after
        { deadline = P.Int_output_datum_tag { output; _ }; _ }
    | P.V2_validity_starts_after
        { deadline = P.Int_output_datum_tag { output; _ }; _ } ->
        ensure table output
    | _ -> table
  in
  List.sort compare (List.fold_left step [] legs)

let arity_for arities output =
  match List.assoc_opt output arities with
  | Some (Some max_field) -> max_field + 1
  | Some None -> 0
  | None -> 0

(* ------------------------------------------------------------------ *)
(* CPS walks                                                           *)
(* ------------------------------------------------------------------ *)

(* Exact list-length gate: [arity] tail projections then a null check —
   the backend's "fixed number of tail projections plus one final null
   check" law. A short list fails the tailList builtin before the gate; a
   long list runs the named reject. *)
let exact_list_arity b ~fields ~arity ~reject (k : unit -> C.term) : C.term
    =
  let rec tails current n =
    if n = 0 then
      let nk = VP.fresh b "xa_null_k" in
      let is_nil = VP.fresh b "xa_nil" in
      C.TLetCont (nk, [ is_nil ],
        C.TIf (VP.v b is_nil, k (), reject),
        C.TPrimApp (C.PNullList, [ VP.v b current ], nk))
    else
      let tk = VP.fresh b "xa_tail_k" in
      let tv = VP.fresh b "xa_tl" in
      C.TLetCont (tk, [ tv ], tails tv (n - 1),
        C.TPrimApp (C.PTailList, [ VP.v b current ], tk))
  in
  tails fields arity

(* [k ~tag ~fields] — the inline datum of TxInfo.outputs[output], decoded
   as a Constr, after the exact-arity gate for that output. *)
let with_output_inline_datum b ~context_var ~output ~arity
    ~missing_reject ~shape_reject
    (k : tag:string -> fields:string -> C.term) : C.term =
  VP.txinfo_fields b ~context_var ~reject:missing_reject (fun ti_fields ->
    VP.outputs_list b ~ti_fields (fun outs ->
      VP.proj_field b ~fields:outs ~index:output (fun out ->
        VP.expect_constr b ~scrut:out ~tag:P3.TxOut.constr_tag
          ~reject:missing_reject (fun out_fields ->
            VP.proj_field b ~fields:out_fields ~index:P3.TxOut.datum
              (fun od ->
                VP.expect_constr b ~scrut:od
                  ~tag:P3.OutputDatum.inline_datum_tag
                  ~reject:missing_reject (fun od_fields ->
                    VP.proj_field b ~fields:od_fields
                      ~index:P3.OutputDatum.datum_value_idx
                      (fun datum_d ->
                        VP.un_constr b ~scrut:datum_d (fun dtag dfields ->
                          exact_list_arity b ~fields:dfields ~arity
                            ~reject:shape_reject (fun () ->
                              k ~tag:dtag ~fields:dfields)))))))))

let missing_reject b ~output =
  VP.reject_t b
    (Printf.sprintf
       "pascard-output-datum: output %d has no inline datum to read \
        (NoDatum and hash-only outputs are a policy failure at the read)"
       output)

let shape_reject b ~output =
  VP.reject_t b
    (Printf.sprintf
       "pascard-output-datum: output %d's datum has the wrong shape \
        (constructor arity does not match the reads)"
       output)

(* [k value] — decode field [field] of the output's inline datum as
   bytes. *)
let read_bytes_field b ~context_var ~arities ~output ~field
    (k : string -> C.term) : C.term =
  with_output_inline_datum b ~context_var ~output ~arity:(arity_for arities output)
    ~missing_reject:(missing_reject b ~output)
    ~shape_reject:(shape_reject b ~output)
    (fun ~tag ~fields ->
      ignore tag;
      VP.proj_field b ~fields ~index:field (fun d ->
        VP.un_bytes b ~d k))

(* [k value] — decode field [field] of the output's inline datum as an
   integer. *)
let read_int_field b ~context_var ~arities ~output ~field
    (k : string -> C.term) : C.term =
  with_output_inline_datum b ~context_var ~output ~arity:(arity_for arities output)
    ~missing_reject:(missing_reject b ~output)
    ~shape_reject:(shape_reject b ~output)
    (fun ~tag ~fields ->
      ignore tag;
      VP.proj_field b ~fields ~index:field (fun d -> VP.un_int b ~d k))

(* [k tag] — the output's inline datum Constr tag, as an integer (the tag
   half of UnConstrData is already an integer in the CPS term language).
   A Tag-only read pins the datum's arity to exactly 0. *)
let read_tag b ~context_var ~arities ~output (k : string -> C.term) : C.term
    =
  with_output_inline_datum b ~context_var ~output ~arity:(arity_for arities output)
    ~missing_reject:(missing_reject b ~output)
    ~shape_reject:(shape_reject b ~output)
    (fun ~tag ~fields ->
      ignore fields;
      k tag)

(* The signatories first-match membership walk (the backend's
   signer_present law: null → reject; head unBData equalsByteString →
   success; else recurse on the tail). [success] is the CPS term entered
   on a match. *)
let signer_present b ~context_var ~pkh_term ~reject ~success : C.term =
  let reject_term = VP.reject_t b reject in
  VP.txinfo_fields b ~context_var ~reject:reject_term (fun ti_fields ->
    VP.proj_field b ~fields:ti_fields ~index:P3.TxInfo.signatories
      (fun sig_d ->
        VP.un_list_data b ~d:sig_d (fun sig_list ->
          let xs = VP.fresh b "od_sig_xs" in
          let null_k = VP.fresh b "od_sig_null_k" in
          let is_nil = VP.fresh b "od_sig_nil" in
          let head_k = VP.fresh b "od_sig_head_k" in
          let head = VP.fresh b "od_sig_head" in
          let bytes_k = VP.fresh b "od_sig_unb_k" in
          let head_bytes = VP.fresh b "od_sig_bytes" in
          let eq_k = VP.fresh b "od_sig_eq_k" in
          let equal = VP.fresh b "od_sig_eq" in
          let tail_k = VP.fresh b "od_sig_tail_k" in
          let tail = VP.fresh b "od_sig_tail" in
          VP.fix_term b ~params:[ xs ] ~args:[ sig_list ]
            ~body:(fun ~self ->
              C.TLetCont (null_k, [ is_nil ],
                C.TIf (VP.v b is_nil,
                  reject_term,
                  C.TLetCont (head_k, [ head ],
                    C.TLetCont (bytes_k, [ head_bytes ],
                      C.TLetCont (eq_k, [ equal ],
                        C.TIf (VP.v b equal, success,
                          C.TLetCont (tail_k, [ tail ],
                            C.TApp (C.TVar self, [ VP.v b tail ]),
                            C.TPrimApp (C.PTailList, [ VP.v b xs ], tail_k))),
                        C.TPrimApp (C.PEqualsByteString,
                          [ pkh_term; VP.v b head_bytes ], eq_k)),
                      C.TPrimApp (C.PUnBData, [ VP.v b head ], bytes_k)),
                    C.TPrimApp (C.PHeadList, [ VP.v b xs ], head_k))),
                C.TPrimApp (C.PNullList, [ VP.v b xs ], null_k))))))

(* The validity lower-endpoint walk with the kernel's effective-endpoint
   semantics (open lower bound = t+1), compared against [deadline_term]:
   [<=] non-strict, [<] strict. A non-finite lower bound or a malformed
   interval rejects (fail closed), matching the backend validity walk.
   [success] is the CPS term entered when the comparison holds. *)
let validity_starts b ~context_var ~strict ~deadline_term ~reject ~success :
    C.term =
  let sp = Ep_decode.span_of b in
  let reject = VP.reject_t b reject in
  (* compare deadline_term op eff, then success : reject *)
  let compare_eff eff =
    let cmp_k = VP.fresh b "od_val_cmpk" in
    let cmp = VP.fresh b "od_val_cmp" in
    C.TLetCont (cmp_k, [ cmp ],
      C.TIf (VP.v b cmp, success, reject),
      C.TPrimApp
        ( (if strict then C.PLt else C.PLte),
          [ deadline_term; eff ],
          cmp_k ))
  in
  (* Closure is a Bool: constructor kind, zero fields, then tag 1
     (closed, eff = t) or tag 0 (open, eff = t + 1). Anything else is
     the explicit reject. The tag equalities below are unchanged. *)
  let closure_join cl_d t =
    let eff_k = VP.fresh b "od_val_effk" in
    let eff = VP.fresh b "od_val_eff" in
    let compare = compare_eff (VP.v b eff) in
    let add_k = VP.fresh b "od_val_addk" in
    let t1 = VP.fresh b "od_val_t1" in
    let clo_k = VP.fresh b "od_val_clok" in
    let is_closed = VP.fresh b "od_val_clo" in
    let open_k = VP.fresh b "od_val_openk" in
    let is_open = VP.fresh b "od_val_open" in
    let eff_producer =
      Ep_decode.expect_data_tag b ~d:cl_d ~want:0 ~reject (fun pair ->
        VP.un_constr_pair b ~pair (fun cl_tag cl_fields ->
          Ep_decode.check_list_len b ~xs:cl_fields ~n:0 ~reject (fun () ->
        C.TLetCont (clo_k, [ is_closed ],
          C.TIf (VP.v b is_closed,
            (* closed lower bound: effective endpoint is t *)
            Cps_builder.cont_app sp eff_k [ VP.v b t ],
            C.TLetCont (open_k, [ is_open ],
              C.TIf (VP.v b is_open,
                (* open lower bound: effective endpoint is t + 1 *)
                C.TLetCont (add_k, [ t1 ],
                  Cps_builder.cont_app sp eff_k [ VP.v b t1 ],
                  C.TPrimApp (C.PAdd, [ VP.v b t; VP.i b 1 ], add_k)),
                reject),
              C.TPrimApp (C.PEq, [ VP.v b cl_tag; VP.i b 0 ], open_k))),
          C.TPrimApp (C.PEq, [ VP.v b cl_tag; VP.i b 1 ], clo_k)))))
    in
    C.TLetCont (eff_k, [ eff ], compare, eff_producer)
  in
  (* Extended must be Finite (Constr 1); its field 0 is the POSIX time. *)
  let finite_join ext_d cl_d =
    VP.un_constr b ~scrut:ext_d (fun ext_tag ext_fields ->
      let fin_k = VP.fresh b "od_val_fink" in
      let is_fin = VP.fresh b "od_val_fin" in
      let decode_t =
        VP.proj_field b ~fields:ext_fields
          ~index:P3.Interval.Extended.finite_value_idx (fun t_d ->
            VP.un_int b ~d:t_d (fun t -> closure_join cl_d t))
      in
      C.TLetCont (fin_k, [ is_fin ],
        C.TIf (VP.v b is_fin, decode_t, reject),
        C.TPrimApp
          ( C.PEq,
            [ VP.v b ext_tag; VP.i b P3.Interval.Extended.finite_tag ],
            fin_k )))
  in
  (* Bound = Constr 0 [Extended, Closure]. *)
  let bound_join lb_d =
    VP.expect_constr b ~scrut:lb_d ~tag:P3.Interval.Bound.constr_tag
      ~reject (fun bf ->
        VP.proj_field b ~fields:bf ~index:P3.Interval.Bound.extended_idx
          (fun ext_d ->
            VP.proj_field b ~fields:bf
              ~index:P3.Interval.Bound.closure_idx (fun cl_d ->
                finite_join ext_d cl_d)))
  in
  VP.txinfo_fields b ~context_var ~reject (fun ti_fields ->
    VP.proj_field b ~fields:ti_fields ~index:P3.TxInfo.valid_range
      (fun range_d ->
        VP.expect_constr b ~scrut:range_d ~tag:P3.Interval.constr_tag
          ~reject (fun rf ->
            exact_list_arity b ~fields:rf ~arity:2 ~reject (fun () ->
              VP.proj_field b ~fields:rf
                ~index:P3.Interval.lower_bound_idx bound_join))))

(* ------------------------------------------------------------------ *)
(* Datum prologue needs (spending-datum operands)                      *)
(* ------------------------------------------------------------------ *)

let datum_needs (legs : (P.v2_predicate * S.span) list) :
    string list * string list =
  let bytes_f = ref [] in
  let int_f = ref [] in
  let add needs f =
    if not (List.mem f !needs) then needs := !needs @ [ f ]
  in
  List.iter
    (fun (pred, _) ->
      match pred with
      | P.V2_signed_by { signer = P.Bytes_datum f; _ } -> add bytes_f f
      | P.V2_validity_starts_at_or_after
          { deadline = P.Int_datum f; _ }
      | P.V2_validity_starts_after { deadline = P.Int_datum f; _ } ->
          add int_f f
      | P.V2_validity_datum_deadline _ -> add int_f "deadline"
      | _ -> ())
    legs;
  (!bytes_f, !int_f)

(* Compile-time located check: every spending-datum operand names a field
   declared by exactly one record. *)
let check_datum_fields ~(records : P.v2_record list)
    (legs : (P.v2_predicate * S.span) list) : B.Diagnostic.t list =
  List.concat_map
    (fun (pred, span) ->
      let check f =
        match VP.datum_field_index ~records f with
        | Ok _ -> []
        | Error message ->
            [
              VP.located_diagnostic ~code:placement_code ~span ~message;
            ]
      in
      match pred with
      | P.V2_signed_by { signer = P.Bytes_datum f; _ } -> check f
      | P.V2_validity_starts_at_or_after { deadline = P.Int_datum f; _ }
      | P.V2_validity_starts_after { deadline = P.Int_datum f; _ } ->
          check f
      | P.V2_validity_datum_deadline _ -> check "deadline"
      | _ -> [])
    legs

(* ------------------------------------------------------------------ *)
(* Legs                                                                *)
(* ------------------------------------------------------------------ *)

let leg_of_predicate b ~context_var ~operands ~arities ~success
    (pred, span) : (C.term, B.Diagnostic.t) result =
  let term_of term = Ok (C.TLocated (VP.loc_of_span span, term)) in
  let located message =
    Error (VP.located_diagnostic ~code:placement_code ~span ~message)
  in
  let signer_reject =
    "pascard-output-datum: no required signer present in the \
     transaction's signatories"
  in
  let validity_leg ~strict (deadline : P.int_operand) =
    match deadline with
    | P.Int_lit value ->
        if not (Z.fits_int value) then
          located "deadline is outside the finite backend integer range"
        else
          term_of
            (validity_starts b ~context_var ~strict
               ~deadline_term:(VP.z b value)
               ~reject:"pascard-output-datum: the validity window does \
                        not cover the continuation deadline"
               ~success)
    | P.Int_datum field -> (
        match List.assoc_opt field operands.VP.int_vars with
        | Some var ->
            term_of
              (validity_starts b ~context_var ~strict
                 ~deadline_term:(VP.v b var)
                 ~reject:"pascard-output-datum: the validity window does \
                          not cover the continuation deadline"
                 ~success)
        | None ->
            located
              (Printf.sprintf "datum field %S was not decoded" field))
    | P.Int_output_datum_field { output; field; _ } ->
        term_of
          (read_int_field b ~context_var ~arities ~output ~field (fun n ->
             validity_starts b ~context_var ~strict
               ~deadline_term:(VP.v b n)
               ~reject:"pascard-output-datum: the validity window does \
                        not cover the continuation deadline"
               ~success))
    | P.Int_output_datum_tag { output; _ } ->
        term_of
          (read_tag b ~context_var ~arities ~output (fun tag ->
             validity_starts b ~context_var ~strict
               ~deadline_term:(VP.v b tag)
               ~reject:"pascard-output-datum: the validity window does \
                        not cover the continuation deadline"
               ~success))
    | P.Int_redeemer_field _ | P.Int_redeemer_tag _ ->
        located
          "unreachable: the scan refuses redeemer-field validity bounds \
           on the output-datum route"
    | P.Int_arith _ ->
        located
          "unreachable: the scan refuses arithmetic validity bounds on \
           the output-datum route"
  in
  match pred with
  | P.V2_signed_by { signer; _ } -> (
      let signer_leg pkh_term =
        signer_present b ~context_var ~pkh_term ~reject:signer_reject
          ~success
      in
      match signer with
      | P.Bytes_lit (s, _) -> term_of (signer_leg (VP.byts b s))
      | P.Bytes_datum field -> (
          match List.assoc_opt field operands.VP.bytes_vars with
          | Some var -> term_of (signer_leg (VP.v b var))
          | None ->
              located
                (Printf.sprintf "datum field %S was not decoded" field))
      | P.Bytes_output_datum_field { output; field; _ } ->
          term_of
            (read_bytes_field b ~context_var ~arities ~output ~field
               (fun pkh -> signer_leg (VP.v b pkh)))
      | P.Bytes_redeemer_field _ ->
          located
            "unreachable: the scan refuses redeemer-field legs on the \
             output-datum route"
      | P.Bytes_own_hash _ ->
          located
            "unreachable: the scan refuses own-hash legs on the \
             output-datum route"
      | P.Bytes_reward_cred _ ->
          located
            "unreachable: the scan refuses reward-credential legs on the \
             output-datum route")
  | P.V2_validity_starts_at_or_after { deadline; _ } ->
      validity_leg ~strict:false deadline
  | P.V2_validity_starts_after { deadline; _ } ->
      validity_leg ~strict:true deadline
  | P.V2_validity_datum_deadline _ -> (
      (* Datum.deadline: the Spending datum's "deadline" field against the
         validity lower bound (the register's StartsAtOrAfter datum form). *)
      match List.assoc_opt "deadline" operands.VP.int_vars with
      | Some var ->
          term_of
            (validity_starts b ~context_var ~strict:false
               ~deadline_term:(VP.v b var)
               ~reject:"pascard-output-datum: the validity window does \
                        not cover the datum deadline"
               ~success)
      | None ->
          located
            "datum field \"deadline\" was not decoded: declare a record \
             carrying deadline")
  | other ->
      located
        (Printf.sprintf
           "unreachable: the scan refuses this leg on the output-datum \
            route (%s)"
           (VP.pretty_predicate_name other))

(* ------------------------------------------------------------------ *)
(* Body assembly                                                       *)
(* ------------------------------------------------------------------ *)

let build_body b ~(program : P.v2_program) :
    (C.term, B.Diagnostic.t list) result =
  match program.P.parameters with
  | [] ->
      Error
        [
          VP.located_diagnostic ~code:placement_code ~span:program.P.span
            ~message:
              "the output-datum route needs the ScriptContext parameter";
        ]
  | context_binding :: _ ->
      let context_var = context_binding.P.spelling in
      let legs = flat_legs program.P.body in
      let arities = output_arities legs in
      let bytes_fields, int_fields = datum_needs legs in
      let chain operands =
        let rec go = function
          | [] -> Cps_builder.halt (Ep_decode.span_of b) (VP.unit_t b)
          | leg :: rest ->
              let success = go rest in
              match
                leg_of_predicate b ~context_var ~operands ~arities ~success
                  leg
              with
              | Ok term -> term
              | Error diagnostic -> raise (VP.Leg_error diagnostic)
        in
        go legs
      in
      try
        Ok
          (if bytes_fields = [] && int_fields = [] then
             chain { VP.bytes_vars = []; int_vars = []; own = None }
           else
             VP.datum_prologue b ~context_var ~records:program.P.records
               ~bytes_fields ~int_fields
               ~reject:
                 (VP.reject_t b
                    "pascard-output-datum: a spending-datum operand could \
                     not be decoded (missing or malformed field)")
               (fun ~bytes_vars ~int_vars ->
                 chain { VP.bytes_vars; int_vars; own = None }))
      with VP.Leg_error d -> Error [ d ]

(* ------------------------------------------------------------------ *)
(* Compile / check entry points (mirrors the VP route)                 *)
(* ------------------------------------------------------------------ *)

let compile_program_with ?requested_optimization ?config
    ~(purpose : Cabol_kernel.Script_context.purpose option)
    ~(filename : string) ?output_file ~source (program : P.v2_program) :
    B.Compile.compile_outcome =
  let output_file = Option.value output_file ~default:(filename ^ ".uplc") in
  let purpose_checks = VP.purpose_diagnostics ~purpose program in
  let placement =
    match scan_program program with
    | Route_output_datum | No_output_datum_reads -> []
    | Refuse (span, message) ->
        [ VP.located_diagnostic ~code:placement_code ~span ~message ]
  in
  let datum_checks =
    check_datum_fields ~records:program.P.records
      (flat_legs program.P.body)
  in
  match (purpose_checks, placement, datum_checks) with
  | [], [], [] -> (
      let b = VP.make_builder ~filename in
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
              ~body:(C.TLocated (VP.loc_of_span program.P.span, body))
              ()
          in
          let gated =
            B.Purpose_gate.gate_program
              ~reject:
                "pascard-output-datum: the ScriptContext purpose does not \
                 match the declared Spending gate"
              ~purpose:
                (B.Purpose_gate.of_kernel_purpose
                   Cabol_kernel.Script_context.Spending)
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
              purpose = Some Cabol_kernel.Script_context.Spending;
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
  | purpose, placement, datum ->
      error_outcome (purpose @ placement @ datum)

let compile_program ?config ~purpose ~filename ?output_file ~source __p1 =
  compile_program_with ?config ~purpose ~filename ?output_file ~source __p1

let check_program ~(purpose : Cabol_kernel.Script_context.purpose option)
    ~(filename : string) ?output_file ~source (program : P.v2_program) :
    B.Diagnostic.t list =
  let _ = filename and _ = output_file and _ = source in
  let purpose_checks = VP.purpose_diagnostics ~purpose program in
  let placement =
    match scan_program program with
    | Route_output_datum | No_output_datum_reads -> []
    | Refuse (span, message) ->
        [ VP.located_diagnostic ~code:placement_code ~span ~message ]
  in
  let datum_checks =
    check_datum_fields ~records:program.P.records
      (flat_legs program.P.body)
  in
  purpose_checks @ placement @ datum_checks
