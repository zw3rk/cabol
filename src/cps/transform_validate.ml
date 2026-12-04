(** VALIDATE, ASSERT, and INSPECT statement transforms for CABOL CPS.

    These transforms expand blockchain-specific statements into CPS code
    that destructures V3 ScriptContext fields. They are non-recursive with
    respect to statement transforms — they generate CPS terms directly
    using Data-manipulation primops. *)

open Cabol_common.Ast
open Cps_ast
open Transform_context

module Utils = Transform_utils
module Error = Transform_error

let fresh_var = Utils.fresh_var
let fresh_cont = Utils.fresh_cont
let mk_var = Utils.mk_var
let mk_value = Utils.mk_value

(** {2 Plutus V3 field access helpers}

    Shared with [Transform_expr] via [Transform_v3_helpers] —
    moved out of this module 2026-05-19 to break the import cycle
    that prevented [Transform_expr.transform_arith_expr] from
    lowering [AELengthOf] via the same UnConstrData/SndPair chain. *)

let bind_primop = Transform_v3_helpers.bind_primop
let access_field_at = Transform_v3_helpers.access_field_at
let find_txinfo_var = Transform_v3_helpers.find_txinfo_var
let unpack_constr_fields = Transform_v3_helpers.unpack_constr_fields
let extract_txinfo_field = Transform_v3_helpers.extract_txinfo_field_cached
let find_field_index = Transform_v3_helpers.find_field_index
let with_iter_list = Transform_v3_helpers.with_iter_list

let is_empty_literal_operand = function
  | OpLiteral "" -> true
  | _ -> false

(** {2 Plutus V3 Bound closure decoding}

    A Plutus [Bound] is [Constr 0 [Extended, Closure]] where [Closure]
    is a Data boolean ([Constr 1 [] = True] closed / inclusive,
    [Constr 0 [] = False] strict / exclusive). The time validations
    below used to read only the [Extended] finite value and treat every
    bound as closed; the closure boolean was decoded by nothing in the
    tree. It is now part of every bound comparison:

    - effective inclusive lower endpoint = value + (strict ? 1 : 0)
      (first POSIX millisecond a strict lower bound admits — a CLOSED
      lower bound is not shifted)
    - effective inclusive upper endpoint = value − (strict ? 1 : 0)
      (last POSIX millisecond a strict upper bound admits — a CLOSED
      upper bound is not shifted)

    so [ValidateTimeAfter] accepts iff deadline < effective start,
    [ValidateTimeBefore] iff effective end < expiry, and
    [ValidateRangeEndAfter] iff deadline < effective end — exactly the
    Plutus [Interval] bound comparisons rather than raw finite values. *)

(** Effective inclusive endpoint of a Bound, in well-typed CPS.

    Reads the Bound's closure boolean (field 1, Data Bool: Constr 1 [] =
    True/closed, Constr 0 [] = False/strict) and hands [inner] the name
    of the effective-endpoint variable: the raw [value_var] when the
    bound is CLOSED, and value ± 1 when STRICT ([dir = 1] shifts a lower
    bound up, [dir = -1] an upper bound down) — exactly the Plutus
    [inclusiveLowerBound]/[inclusiveUpperBound] arithmetic. A CLOSED
    bound is never shifted; a STRICT one always is. Shifting the closed
    flag instead of the strict one was the inverted version of this
    arithmetic (caught by the 2026-08-21 adversarial validator).

    When [closure_tag] is supplied, the caller has already proved it is
    0 or 1 and that the constructor has no fields (the declared
    POSIX-TIME-RANGE boundary). Tag 0 shifts; the other admitted tag
    keeps [value_var]. When the tag is decoded here, the closure must
    be Constr 0 [] or Constr 1 []. Another tag, a field, or a
    non-constructor is the script error, never a closed reading.

    The strict/closed test is a Bool consumed by [TIf]; the ±1 lives in
    the branches as integer [addInteger]/[subtractInteger] — the Bool
    itself must never be an arithmetic operand (UPLC [addInteger] on a
    Bool is ill-typed and fails on chain). *)
let bound_effective_endpoint ?closure_tag ~(bound_fields : string)
    ~(prefix : string) ~(value_var : string) ~(dir : int)
    (inner : string -> Cps_ast.term) : Cps_ast.term =
  let strict = prefix ^ "_cl_strict" in
  let eff = prefix ^ "_eff" in
  let shift =
    if dir >= 0 then PAdd else PSub
  in
  let decide tag_var =
    bind_primop PEq [ TVar tag_var; mk_value (VInt 0) ] strict
      (TIf
         ( TVar strict,
           bind_primop shift
             [ TVar value_var; mk_value (VInt 1) ]
             eff (inner eff),
           inner value_var ))
  in
  match closure_tag with
  | Some tag_var -> decide tag_var
  | None ->
      let closure_data = prefix ^ "_cl_data" in
      bind_primop PTailList [ TVar bound_fields ] (prefix ^ "_cl_tail")
        (bind_primop PHeadList
           [ TVar (prefix ^ "_cl_tail") ]
           closure_data
           (Transform_v3_helpers.bound_closure_bool ~closure_data ~prefix
              ~value_var ~dir ~reject:"validity closure is not a Bool" inner))

let signatories_occurs_bound linkage_records =
  let target = Cabol_common.Plutus_v3.TxInfo.signatories in
  let rec search_entries entries =
    match entries with
    | [] -> None
    | entry :: rest ->
        (match entry.node with
         | DataDescription desc ->
             let here =
               match desc.field_index, desc.occurs with
               | Some idx, Some (count, _) when idx = target -> Some count
               | _ -> search_entries desc.subordinates
             in
             (match here with Some _ -> here | None -> search_entries rest)
         | ConditionName _ -> search_entries rest)
  in
  let rec search_records = function
    | [] -> None
    | (_, _, entries) :: rest ->
        (match search_entries entries with
         | Some _ as found -> found
         | None -> search_records rest)
  in
  search_records linkage_records

let bounded_list_contains elem_term list_var limit =
  let rec scan current_list remaining =
    if remaining <= 0 then
      mk_value (VBool false)
    else
      let k_null = fresh_cont "sig_bound_null" in
      let is_empty = fresh_var "sig_bound_empty" in
      let k_head = fresh_cont "sig_bound_head" in
      let current_sig = fresh_var "sig_bound_current" in
      let k_cmp = fresh_cont "sig_bound_cmp" in
      let is_match = fresh_var "sig_bound_match" in
      let on_miss =
        if remaining = 1 then
          mk_value (VBool false)
        else
          let k_tail = fresh_cont "sig_bound_tail" in
          let rest_sigs = fresh_var "sig_bound_rest" in
          TLetCont (k_tail, [rest_sigs],
            scan rest_sigs (remaining - 1),
            TPrimApp (PTailList, [TVar current_list], k_tail))
      in
      TLetCont (k_null, [is_empty],
        TIf (TVar is_empty,
          mk_value (VBool false),
          TLetCont (k_head, [current_sig],
            TLetCont (k_cmp, [is_match],
              TIf (TVar is_match,
                mk_value (VBool true),
                on_miss),
              TPrimApp (PEqualsData,
                [elem_term; TVar current_sig], k_cmp)),
            TPrimApp (PHeadList, [TVar current_list], k_head))),
        TPrimApp (PNullList, [TVar current_list], k_null))
  in
  scan list_var limit

(** {2 VALIDATE statement transforms} *)

(** Transform VALIDATE statement into CPS code *)
let transform_validate ctx = function
  | ValidateSignature id ->
      (* VALIDATE SIGNATURE: check if the given PKH is in transaction signatories.
         Extracts signatories from txInfo field 8 and delegates membership to
         the shared PListContains primitive, which codegen lowers to the same
         Data-list traversal used by ordinary list-membership expressions.

         The comparison uses PEqualsData against each signatory (already a
         Data-wrapped bytestring). When [id] is a LINKAGE field the lookup
         chain already yields Data, but a WORKING-STORAGE bytestring
         constant lands as a raw bytestring — wrap it with PBData so both
         sides of the equality are Data-typed.

         CBL-62 (checked by default): the key is one Data value — an
         unsubscripted table field reads a list where one key is
         expected. The production flattens `id OF quals` to the bare
         name before reading, so CBL-62 is decided from the kind the
         term call below returns for that bare name. *)
      (* CBL-62 decided from the kind the term call returns. *)
      let pkh_term, pkh_kind = Transform_expr.transform_identifier ctx id in
      Transform_expr.refuse_returned_kind ctx
        ?loc:(Transform_expr.resolve_id_loc ctx id)
        id pkh_kind;
      let is_linkage =
        Field_resolver.find_field_hierarchical
          ctx.linkage_records ctx.linkage_param_names id <> None
      in
      let pkh_to_check =
        if is_linkage then pkh_term
        else
          let pkh_raw  = fresh_var "pkh_raw"  in
          let pkh_data = fresh_var "pkh_data" in
          let k        = fresh_cont "pkh_lift" in
          TLet (pkh_raw, pkh_term,
            TLetCont (k, [pkh_data], TVar pkh_data,
              TPrimApp (PBData, [TVar pkh_raw], k)))
      in
      let context_param = find_txinfo_var ctx in

      let k_contains = fresh_cont "sig_contains" in
      let is_present = fresh_var "sig_present" in
      let pkh_var = fresh_var "sig_expected" in
      let validate_present =
        TIf (TVar is_present, mk_value VUnit,
          TError "Signature not found")
      in
      TLet (pkh_var, pkh_to_check,
        Transform_v3_helpers.with_signatory_list ctx context_param
          ~data_var:"sig_data" ~list_var:"sig_list" (
            match signatories_occurs_bound ctx.linkage_records with
            | Some limit ->
                TLet (is_present,
                  bounded_list_contains (TVar pkh_var) "sig_list" limit,
                  validate_present)
            | None ->
                TLetCont (k_contains, [is_present],
                  validate_present,
                  TPrimApp (PListContains,
                    [TVar pkh_var; TVar "sig_list"], k_contains))))

  | ValidateSignatureThreshold { threshold_signers; threshold_present_flags; threshold_at_least } ->
      let present_flags =
        match threshold_present_flags with
        | None -> None
        | Some flags ->
            if List.length flags <> List.length threshold_signers then
              Error.raise (UnsupportedPattern
                "VALIDATE SIGNATURES WHERE list must have the same \
                 length as the signer list");
            Some flags
      in
      let signer_pairs =
        match present_flags with
        | None -> List.map (fun signer -> (None, signer)) threshold_signers
        | Some flags ->
            List.map2 (fun flag signer -> (Some flag, signer))
              flags threshold_signers
      in
      let txinfo = find_txinfo_var ctx in
      let sig_data = fresh_var "sig_data" in
      let sig_list = fresh_var "sig_list" in
      let initial_count = fresh_var "sig_count" in
      let threshold_var = fresh_var "sig_threshold" in
      let threshold_raw = Transform_expr.transform_operand ctx threshold_at_least in
      let threshold_term =
        let threshold_node =
          Cabol_common.Ast.{
            loc = { filename = ""; line_start = 0; col_start = 0;
                    line_end = 0; col_end = 0 };
            node = AEOperand threshold_at_least;
          }
        in
        match threshold_at_least with
        | OpIdentifier _ | OpQualified _ | OpArrayAccess _
        | OpQualifiedArray _ when
            Transform_expr.is_linkage_field_expr ctx threshold_node ->
            let raw_var = fresh_var "sig_threshold_raw" in
            let unwrapped = fresh_var "sig_threshold_unwrap" in
            TLet (raw_var, threshold_raw,
              bind_primop PUnIData [TVar raw_var] unwrapped
                (TVar unwrapped))
        | _ -> threshold_raw
      in
      let signature_present_lookup signer =
        (* CBL-88 (ADDENDUM 12(1)): a signatory is a 28-byte payment
           key hash; a compile-time-known value of another width can
           never match. *)
        Transform_expr.check_cbl88_hash_operand ctx
          ~slot:(Transform_expr.Cbl88_fixed 28)
          ~what:
            (Printf.sprintf
               "VALIDATE SIGNATURES signer %s (28-byte payment key hash)"
               signer)
          (OpIdentifier signer);
        let pkh_to_check =
          Transform_expr.lift_operand_to_data ctx (OpIdentifier signer)
        in
        let self_name = "self" in
        let sigs_param = fresh_var "sigs" in
        let pkh_param = fresh_var "pkh" in
        let check_fn = fresh_var "threshold_sig_check" in
        let check_body =
          let k_null = fresh_cont "sig_null" in
          let is_empty = fresh_var "sig_empty" in
          let k_head = fresh_cont "sig_head" in
          let current_sig = fresh_var "sig_current" in
          let k_cmp = fresh_cont "sig_cmp" in
          let is_match = fresh_var "sig_match" in
          let k_tail = fresh_cont "sig_tail" in
          let rest_sigs = fresh_var "sig_rest" in
          TLetCont (k_null, [is_empty],
            TIf (TVar is_empty,
              mk_value (VBool false),
              TLetCont (k_head, [current_sig],
                TLetCont (k_cmp, [is_match],
                  TIf (TVar is_match,
                    mk_value (VBool true),
                    TLetCont (k_tail, [rest_sigs],
                      TApp (TVar self_name, [TVar rest_sigs; TVar pkh_param]),
                      TPrimApp (PTailList, [TVar sigs_param], k_tail))),
                  TPrimApp (PEqualsData,
                    [TVar current_sig; TVar pkh_param], k_cmp)),
                TPrimApp (PHeadList, [TVar sigs_param], k_head))),
            TPrimApp (PNullList, [TVar sigs_param], k_null))
        in
        TLet (check_fn,
          TApp (mk_value (VBuiltin "fix"), [
            TApp (mk_value (VBuiltin "lambda"), [mk_var self_name;
              TApp (mk_value (VBuiltin "lambda"), [mk_var sigs_param;
                TApp (mk_value (VBuiltin "lambda"), [mk_var pkh_param;
                  check_body])])])]),
          TApp (mk_var check_fn, [TVar sig_list; pkh_to_check]))
      in
      let present_flag_term flag =
        let flag_node =
          Cabol_common.Ast.{
            loc = { filename = ""; line_start = 0; col_start = 0;
                    line_end = 0; col_end = 0 };
            node = AEOperand (OpIdentifier flag);
          }
        in
        (* CBL-62 (checked by default): the present flag is one
           integer value — an unsubscripted table field reads a list
           where one value is expected. *)
        (* CBL-62 decided from the kind the term call returns. *)
        let raw, raw_kind = Transform_expr.transform_identifier ctx flag in
        Transform_expr.refuse_returned_kind ctx
          ?loc:(Transform_expr.resolve_id_loc ctx flag)
          flag raw_kind;
        let raw_var = fresh_var "sig_present_raw" in
        TLet (raw_var, raw,
          Transform_expr.maybe_unwrap_int
            (Transform_expr.is_linkage_field_expr ctx flag_node)
            raw_var (fun flag_ref -> TVar flag_ref))
      in
      let rec count_signers acc_var = function
        | [] ->
            let is_low = fresh_var "sig_low" in
            let k_low = fresh_cont "sig_threshold" in
            TLet (threshold_var, threshold_term,
              TLetCont (k_low, [is_low],
                TIf (TVar is_low,
                  TError "Insufficient signatures",
                  mk_value VUnit),
                TPrimApp (PLt,
                  [TVar acc_var; TVar threshold_var], k_low)))
        | (present_flag, signer) :: rest ->
            let is_signed = fresh_var "sig_found" in
            let k_add = fresh_cont "sig_add" in
            let next_acc = fresh_var "sig_count" in
            let add_signed =
              TLetCont (k_add, [next_acc],
                count_signers next_acc rest,
                TPrimApp (PAdd, [TVar acc_var; mk_value (VInt 1)], k_add))
            in
            let signed_branch =
              TLet (is_signed, signature_present_lookup signer,
                TIf (TVar is_signed, add_signed,
                  match present_flag with
                  | None -> count_signers acc_var rest
                  | Some _ -> TError "Signature not found"))
            in
            (match present_flag with
             | None -> signed_branch
             | Some flag ->
                 let flag_ref = fresh_var "sig_present" in
                 let k_present = fresh_cont "sig_present" in
                 TLet (flag_ref, present_flag_term flag,
                   TLetCont (k_present, [is_signed],
                     TIf (TVar is_signed,
                       signed_branch,
                       count_signers acc_var rest),
                     TPrimApp (PEq,
                       [TVar flag_ref; mk_value (VInt 1)], k_present))))
      in
      Transform_v3_helpers.with_signatory_list ctx txinfo
        ~data_var:sig_data ~list_var:sig_list
          (TLet (initial_count, mk_value (VInt 0),
            count_signers initial_count signer_pairs))

  | ValidateTimeAfter id ->
      (* VALIDATE TIME-RANGE IS AFTER: check if tx valid range starts after timestamp.
         Extracts validRange (txInfo field 7) and navigates:
         Interval → LowerBound → Extended → Finite time value, then honors
         the LowerBound closure boolean: deadline < effective start, where a
         STRICT lower bound makes effective start = value + 1 and a closed
         one leaves it at the raw value (Plutus bound comparison).

         CBL-62 (checked by default): the deadline is one integer
         value — an unsubscripted table field reads a list where one
         value is expected. The production flattens `id OF quals` to
         the bare name before reading, so CBL-62 is decided from the
         kind the term call below returns for that bare name. *)
      (* CBL-62 decided from the kind the term call returns. *)
      let deadline_timestamp, deadline_kind =
        Transform_expr.transform_identifier ctx id
      in
      Transform_expr.refuse_returned_kind ctx
        ?loc:(Transform_expr.resolve_id_loc ctx id)
        id deadline_kind;
      let context_param = find_txinfo_var ctx in
      let module P = Cabol_common.Plutus_v3 in
      let vr_idx = P.TxInfo.valid_range in

      let start_k = (fun time_eff_start ->
                                    let dl_var = fresh_var "deadline" in
                                       let dl_is_data = Field_resolver.find_field_hierarchical
                                         ctx.linkage_records ctx.linkage_param_names id <> None in
                                       TLet (dl_var, deadline_timestamp,
                                         Transform_expr.maybe_unwrap_int dl_is_data dl_var (fun dl_ref ->
                                           let k = fresh_cont "validate_time" in
                                           let cond_var = fresh_var "time_valid" in
                                           TLetCont (k, [cond_var],
                                             TIf (TVar cond_var,
                                               mk_value VUnit,
                                               TError "Transaction not valid yet"),
                                             TPrimApp (PLt, [TVar dl_ref; TVar time_eff_start], k))))) in
      if Transform_v3_helpers.range_boundary ctx then
        (* the boundary already decomposed the checked interval *)
        let iv = Transform_v3_helpers.boundary_interval_vars in
        bind_primop PHeadList [TVar iv.iv_ext_fields] "time_val_data" (
          bind_primop PUnIData [TVar "time_val_data"] "time_range_start" (
            bound_effective_endpoint ~closure_tag:iv.iv_clos_tag
              ~bound_fields:iv.iv_lb_fields ~prefix:"time_lb"
              ~value_var:"time_range_start" ~dir:1 start_k))
      else
      Transform_v3_helpers.extract_txinfo_field context_param
        vr_idx "time_vr_data" (
          bind_primop PUnConstrData [TVar "time_vr_data"] "time_vr_pair" (
            bind_primop PSndPair [TVar "time_vr_pair"] "time_vr_fields" (
              bind_primop PHeadList [TVar "time_vr_fields"] "time_lb_data" (
                  bind_primop PUnConstrData [TVar "time_lb_data"] "time_lb_pair" (
                    bind_primop PSndPair [TVar "time_lb_pair"] "time_lb_fields" (
                      bind_primop PHeadList [TVar "time_lb_fields"] "time_ext_data" (
                        bind_primop PUnConstrData [TVar "time_ext_data"] "time_ext_pair" (
                          bind_primop PSndPair [TVar "time_ext_pair"] "time_ext_fields" (
                            bind_primop PHeadList [TVar "time_ext_fields"] "time_val_data" (
                              bind_primop PUnIData [TVar "time_val_data"] "time_range_start" (
                                bound_effective_endpoint
                                  ~bound_fields:"time_lb_fields" ~prefix:"time_lb"
                                  ~value_var:"time_range_start" ~dir:1
                                  start_k)))))))))))

  | ValidateTimeBefore id ->
      (* VALIDATE TIME-RANGE IS BEFORE: check if tx valid range ends before timestamp.
         Extracts validRange and navigates to UpperBound → Extended → Finite time,
         then honors the UpperBound closure boolean: effective end < expiry, where
         a STRICT upper bound (e.g. [strictTo t]) makes effective end =
         value − 1 and a closed one leaves it at the raw value. The
         raw-value comparison treated every upper bound as closed — off by
         one millisecond against strict-upper ranges.

         CBL-62 (checked by default): the expiry is one integer
         value — an unsubscripted table field reads a list where one
         value is expected. The production flattens `id OF quals` to
         the bare name before reading, so CBL-62 is decided from the
         kind the term call below returns for that bare name. *)
      (* CBL-62 decided from the kind the term call returns. *)
      let expiry_timestamp, expiry_kind =
        Transform_expr.transform_identifier ctx id
      in
      Transform_expr.refuse_returned_kind ctx
        ?loc:(Transform_expr.resolve_id_loc ctx id)
        id expiry_kind;
      let context_param = find_txinfo_var ctx in
      let module P = Cabol_common.Plutus_v3 in
      let vr_idx = P.TxInfo.valid_range in

      Transform_v3_helpers.extract_txinfo_field context_param
        vr_idx "time_vr_data" (
          bind_primop PUnConstrData [TVar "time_vr_data"] "time_vr_pair" (
            bind_primop PSndPair [TVar "time_vr_pair"] "time_vr_fields" (
              bind_primop PTailList [TVar "time_vr_fields"] "time_ub_tail" (
                bind_primop PHeadList [TVar "time_ub_tail"] "time_ub_data" (
                  bind_primop PUnConstrData [TVar "time_ub_data"] "time_ub_pair" (
                    bind_primop PSndPair [TVar "time_ub_pair"] "time_ub_fields" (
                      bind_primop PHeadList [TVar "time_ub_fields"] "time_ext_data" (
                        bind_primop PUnConstrData [TVar "time_ext_data"] "time_ext_pair" (
                          bind_primop PSndPair [TVar "time_ext_pair"] "time_ext_fields" (
                            bind_primop PHeadList [TVar "time_ext_fields"] "time_val_data" (
                              bind_primop PUnIData [TVar "time_val_data"] "time_range_end" (
                                bound_effective_endpoint
                                  ~bound_fields:"time_ub_fields" ~prefix:"time_ub"
                                  ~value_var:"time_range_end" ~dir:(-1)
                                  (fun time_eff_end ->
                                    let exp_var = fresh_var "expiry" in
                                       let exp_is_data = Field_resolver.find_field_hierarchical
                                         ctx.linkage_records ctx.linkage_param_names id <> None in
                                       TLet (exp_var, expiry_timestamp,
                                         Transform_expr.maybe_unwrap_int exp_is_data exp_var (fun exp_ref ->
                                           let k = fresh_cont "validate_time" in
                                           let cond_var = fresh_var "time_valid" in
                                           TLetCont (k, [cond_var],
                                             TIf (TVar cond_var,
                                               mk_value VUnit,
                                               TError "Transaction expired"),
                                             TPrimApp (PLt, [TVar time_eff_end; TVar exp_ref], k)))))))))))))))))

  | ValidateRangeEndAfter id ->
      (* VALIDATE VALIDITY-RANGE END IS AFTER: check if tx valid range upper
         bound is after a timestamp. This intentionally exposes the unsafe
         upper-bound check used by the CTF vesting example. Honors the
         UpperBound closure boolean: deadline < effective end, where a STRICT
         upper bound makes effective end = value − 1 and a closed one leaves
         it at the raw value, so a deadline equal to a strict upper bound is
         no longer "after" it.

         CBL-62 (checked by default): the deadline is one integer
         value — an unsubscripted table field reads a list where one
         value is expected. *)
      (* CBL-62 decided from the kind the term call returns. *)
      let deadline_timestamp, deadline_kind =
        Transform_expr.transform_identifier ctx id
      in
      Transform_expr.refuse_returned_kind ctx
        ?loc:(Transform_expr.resolve_id_loc ctx id)
        id deadline_kind;
      let context_param = find_txinfo_var ctx in
      let module P = Cabol_common.Plutus_v3 in
      let vr_idx = P.TxInfo.valid_range in

      Transform_v3_helpers.extract_txinfo_field context_param
        vr_idx "time_vr_data" (
            bind_primop PUnConstrData [TVar "time_vr_data"] "time_vr_pair" (
              bind_primop PSndPair [TVar "time_vr_pair"] "time_vr_fields" (
                bind_primop PTailList [TVar "time_vr_fields"] "time_ub_tail" (
                  bind_primop PHeadList [TVar "time_ub_tail"] "time_ub_data" (
                    bind_primop PUnConstrData [TVar "time_ub_data"] "time_ub_pair" (
                      bind_primop PSndPair [TVar "time_ub_pair"] "time_ub_fields" (
                        bind_primop PHeadList [TVar "time_ub_fields"] "time_ext_data" (
                          bind_primop PUnConstrData [TVar "time_ext_data"] "time_ext_pair" (
                            bind_primop PSndPair [TVar "time_ext_pair"] "time_ext_fields" (
                              bind_primop PHeadList [TVar "time_ext_fields"] "time_val_data" (
                                bind_primop PUnIData [TVar "time_val_data"] "time_range_end" (
                                  bound_effective_endpoint
                                    ~bound_fields:"time_ub_fields" ~prefix:"time_ub"
                                    ~value_var:"time_range_end" ~dir:(-1)
                                    (fun time_eff_end ->
                                      let dl_var = fresh_var "deadline" in
                                         let dl_is_data = Field_resolver.find_field_hierarchical
                                           ctx.linkage_records ctx.linkage_param_names id <> None in
                                         TLet (dl_var, deadline_timestamp,
                                           Transform_expr.maybe_unwrap_int dl_is_data dl_var (fun dl_ref ->
                                             let k = fresh_cont "validate_time" in
                                             let cond_var = fresh_var "time_valid" in
                                             TLetCont (k, [cond_var],
                                               TIf (TVar cond_var,
                                                 mk_value VUnit,
                                                 TError "Transaction validity range end is too early"),
                                               TPrimApp (PLt, [TVar dl_ref; TVar time_eff_end], k)))))))))))))))))

(** {2 Inclusive upper-bound fence (T-C gap-closure 2026-10-03)}

    [VALIDATE TIME-RANGE IS AT OR BEFORE <operand>] desugars in the
    parser to the [validate-time-at-or-before] CALL-registry primitive
    (the shared [validate_type] ADT is outside the lane ACL), which
    lowers here. The fence accepts iff the tx validity range's
    effective inclusive upper endpoint is <= the bound operand —
    the mirror image of [ValidateTimeBefore] with the non-strict
    comparison — and FAILS CLOSED on a non-finite upper bound:

    - Finite v (Extended tag 1): the Bound closure boolean is decoded
      exactly as in [bound_effective_endpoint] — effective endpoint
      [v] when the bound is closed ("valid through v"), [v − 1] when
      strict — and the fence is [eff <= bound].
    - NegInf (tag 0) / PosInf (tag 2): an infinite upper bound is no
      finite "valid through" instant, so the fence is FALSE: the term
      raises [TError] at the statement's source location. Never a
      wall-clock read (none exists, CBL-19), never a sentinel integer
      (a sentinel would make the comparison fail OPEN). The pre-change
      route crashed inside [headList] on the empty Extended field list
      instead — also a rejection, but not the fence's own diagnostic.

    Malformed bounds (string literals, booleans) are refused at compile
    time with a located diagnostic; there are no defaults. *)

let validate_time_at_or_before_fence ctx bound_op =
  let module P = Cabol_common.Plutus_v3 in
  let vr_idx = P.TxInfo.valid_range in
  (* The bound must be an integer: reject obvious non-integers at
     compile time with the statement's source location. *)
  (match bound_op with
   | OpLiteral _ | OpBool _ ->
       Error.raise_located !Utils.current_stmt_loc
         "VALIDATE TIME-RANGE IS AT OR BEFORE requires an integer \
          bound (POSIX milliseconds): datum field, variable, or \
          integer literal"
   | _ -> ());
  let bound_raw = Transform_expr.transform_operand ctx bound_op in
  (* LINKAGE fields arrive Data-wrapped ([I n]); unwrap to the raw
     integer the [PLte] comparison needs. Same rule as the VALIDATE
     SIGNATURES threshold term above. *)
  let bound_node =
    { loc = (match !Utils.current_stmt_loc with
             | Some loc -> loc
             | None ->
                 { filename = ""; line_start = 0; col_start = 0;
                   line_end = 0; col_end = 0 });
      node = AEOperand bound_op }
  in
  let bound_is_data =
    match bound_op with
    | OpIdentifier id ->
        Field_resolver.find_field_hierarchical
          ctx.linkage_records ctx.linkage_param_names id <> None
    | OpQualified _ | OpQualifiedMulti _ | OpArrayAccess _
    | OpQualifiedArray _ ->
        Transform_expr.is_linkage_field_expr ctx bound_node
    | _ -> false
  in
  let context_param = find_txinfo_var ctx in
  let bound_var = fresh_var "tc_bound" in
  let vr_data = fresh_var "tc_vr_data" in
  let vr_pair = fresh_var "tc_vr_pair" in
  let vr_fields = fresh_var "tc_vr_fields" in
  let ub_tail = fresh_var "tc_ub_tail" in
  let ub_data = fresh_var "tc_ub_data" in
  let ub_pair = fresh_var "tc_ub_pair" in
  let ub_fields = fresh_var "tc_ub_fields" in
  let ext_data = fresh_var "tc_ext_data" in
  let ext_pair = fresh_var "tc_ext_pair" in
  let ext_tag = fresh_var "tc_ext_tag" in
  let ext_fields = fresh_var "tc_ext_fields" in
  let val_data = fresh_var "tc_val_data" in
  let range_end = fresh_var "tc_range_end" in
  let is_finite = fresh_var "tc_is_finite" in
  let k_cmp = fresh_cont "tc_cmp" in
  let fence_ok = fresh_var "tc_ok" in
  TLet (bound_var, bound_raw,
    Transform_expr.maybe_unwrap_int bound_is_data bound_var (fun bound_ref ->
      (* txInfo.valid_range → UpperBound → Extended → its constructor
         tag. The tag gates the whole fence: only Finite (tag 1)
         admits a comparison. *)
      Transform_v3_helpers.extract_txinfo_field context_param
        vr_idx vr_data (
          bind_primop PUnConstrData [TVar vr_data] vr_pair (
            bind_primop PSndPair [TVar vr_pair] vr_fields (
              bind_primop PTailList [TVar vr_fields] ub_tail (
                  bind_primop PHeadList [TVar ub_tail] ub_data (
                    bind_primop PUnConstrData [TVar ub_data] ub_pair (
                      bind_primop PSndPair [TVar ub_pair] ub_fields (
                        bind_primop PHeadList [TVar ub_fields] ext_data (
                          bind_primop PUnConstrData [TVar ext_data] ext_pair (
                            bind_primop PFstPair [TVar ext_pair] ext_tag (
                              bind_primop PEq
                                [ TVar ext_tag; mk_value (VInt P.Interval.Extended.finite_tag) ]
                                is_finite
                                (TIf (TVar is_finite,
                                   (* Finite v: decode the closure boolean
                                      and compare the effective inclusive
                                      endpoint against the bound. *)
                                   bind_primop PSndPair [TVar ext_pair] ext_fields (
                                     bind_primop PHeadList [TVar ext_fields] val_data (
                                       bind_primop PUnIData [TVar val_data] range_end (
                                         bound_effective_endpoint
                                           ~bound_fields:ub_fields
                                           ~prefix:"tc_ub"
                                           ~value_var:range_end
                                           ~dir:(-1)
                                           (fun eff ->
                                             TLetCont (k_cmp, [fence_ok],
                                               TIf (TVar fence_ok,
                                                 mk_value VUnit,
                                                 TError "Transaction expired"),
                                               TPrimApp (PLte,
                                                 [TVar eff; TVar bound_ref],
                                                 k_cmp)))))),
                                   (* NegInf / PosInf upper bound: the fence
                                      demands a finite upper bound and it is
                                      not there — FALSE, fail closed. *)
                                   TError "Transaction expired"))))))))))))))

(** [validate-time-at-or-after bound] — the inclusive lower-bound
    fence (QR gap-closure 2026-10-03, WO-QR-cabol route landing).
    Accepts iff the tx validity range's effective inclusive lower
    endpoint is >= the bound operand; a non-finite (NegInf / PosInf)
    lower bound FAILS CLOSED (TError at the statement location). This
    is the mirror of [validate_time_at_or_before_fence] on the
    interval's LowerBound arm, and the inclusive sibling of
    [ValidateTimeAfter] (deadline < effective start) — here
    `bound <= effective start`, per the register's helper-pinned
    readings (CBL-27: `IS AT OR AFTER` is the opshin-contains
    inclusive spelling; vodka-templated units keep spelling the strict
    reading as `IS AFTER`). The parser desugars the locked qualified
    spelling `VALIDATE TIME-RANGE [OF TX-INFO [OF SCRIPT-CONTEXT]] IS
    AT OR AFTER <operand>` into the [validate-time-at-or-after] CALL
    registry entry because the shared [validate_type] ADT is outside
    the lane ACL — the exact pattern the T-C lane used for the
    inclusive upper-bound mirror. *)
let validate_time_at_or_after_fence ctx bound_op =
  let module P = Cabol_common.Plutus_v3 in
  let vr_idx = P.TxInfo.valid_range in
  (* The bound must be an integer: reject obvious non-integers at
     compile time with the statement's source location. *)
  (match bound_op with
   | OpLiteral _ | OpBool _ ->
       Error.raise_located !Utils.current_stmt_loc
         "VALIDATE TIME-RANGE ... IS AT OR AFTER requires an integer \
          bound (POSIX milliseconds): datum field, variable, or \
          integer literal"
   | _ -> ());
  let bound_raw = Transform_expr.transform_operand ctx bound_op in
  (* LINKAGE fields arrive Data-wrapped ([I n]); unwrap to the raw
     integer the [PLte] comparison needs. Same rule as the inclusive
     upper-bound fence above. *)
  let bound_node =
    { loc = (match !Utils.current_stmt_loc with
             | Some loc -> loc
             | None ->
                 { filename = ""; line_start = 0; col_start = 0;
                   line_end = 0; col_end = 0 });
      node = AEOperand bound_op }
  in
  let bound_is_data =
    match bound_op with
    | OpIdentifier id ->
        Field_resolver.find_field_hierarchical
          ctx.linkage_records ctx.linkage_param_names id <> None
    | OpQualified _ | OpQualifiedMulti _ | OpArrayAccess _
    | OpQualifiedArray _ ->
        Transform_expr.is_linkage_field_expr ctx bound_node
    | _ -> false
  in
  let context_param = find_txinfo_var ctx in
  let bound_var = fresh_var "ta_bound" in
  let vr_data = fresh_var "ta_vr_data" in
  let vr_pair = fresh_var "ta_vr_pair" in
  let vr_fields = fresh_var "ta_vr_fields" in
  let lb_data = fresh_var "ta_lb_data" in
  let lb_pair = fresh_var "ta_lb_pair" in
  let lb_fields = fresh_var "ta_lb_fields" in
  let ext_data = fresh_var "ta_ext_data" in
  let ext_pair = fresh_var "ta_ext_pair" in
  let ext_tag = fresh_var "ta_ext_tag" in
  let ext_fields = fresh_var "ta_ext_fields" in
  let val_data = fresh_var "ta_val_data" in
  let range_start = fresh_var "ta_range_start" in
  let is_finite = fresh_var "ta_is_finite" in
  let k_cmp = fresh_cont "ta_cmp" in
  let fence_ok = fresh_var "ta_ok" in
  TLet (bound_var, bound_raw,
    Transform_expr.maybe_unwrap_int bound_is_data bound_var (fun bound_ref ->
      (* txInfo.valid_range → LowerBound (head of the Interval fields)
         → Extended → its constructor tag. The tag gates the whole
         fence: only Finite (tag 1) admits a comparison. *)
      (* Finite v: decode the closure boolean and compare the effective
         inclusive endpoint against the bound. *)
      let finite_part ~ext_fields ~lb_fields ?closure_tag () =
        bind_primop PHeadList [TVar ext_fields] val_data (
          bind_primop PUnIData [TVar val_data] range_start (
            bound_effective_endpoint ?closure_tag
              ~bound_fields:lb_fields
              ~prefix:"ta_lb"
              ~value_var:range_start
              ~dir:1
              (fun eff ->
                TLetCont (k_cmp, [fence_ok],
                  TIf (TVar fence_ok,
                    mk_value VUnit,
                    TError "Transaction not valid yet"),
                  TPrimApp (PLte,
                    [TVar bound_ref; TVar eff],
                    k_cmp)))))
      in
      if Transform_v3_helpers.range_boundary ctx then
        (* the boundary already decomposed the checked interval *)
        (let iv = Transform_v3_helpers.boundary_interval_vars in
         bind_primop PEq
           [ TVar iv.iv_ext_tag;
             mk_value (VInt P.Interval.Extended.finite_tag) ]
           is_finite
           (TIf (TVar is_finite,
              finite_part ~ext_fields:iv.iv_ext_fields
                ~lb_fields:iv.iv_lb_fields ~closure_tag:iv.iv_clos_tag (),
              TError "Transaction not valid yet")))
      else
      Transform_v3_helpers.extract_txinfo_field context_param
        vr_idx vr_data (
          bind_primop PUnConstrData [TVar vr_data] vr_pair (
            bind_primop PSndPair [TVar vr_pair] vr_fields (
              bind_primop PHeadList [TVar vr_fields] lb_data (
                  bind_primop PUnConstrData [TVar lb_data] lb_pair (
                    bind_primop PSndPair [TVar lb_pair] lb_fields (
                      bind_primop PHeadList [TVar lb_fields] ext_data (
                        bind_primop PUnConstrData [TVar ext_data] ext_pair (
                          bind_primop PFstPair [TVar ext_pair] ext_tag (
                            bind_primop PEq
                              [ TVar ext_tag; mk_value (VInt P.Interval.Extended.finite_tag) ]
                              is_finite
                              (TIf (TVar is_finite,
                                 (* Finite v: decode the closure boolean
                                    and compare the effective inclusive
                                    endpoint against the bound. *)
                                 bind_primop PSndPair [TVar ext_pair] ext_fields (
                                   finite_part ~ext_fields ~lb_fields ()),
                                 (* NegInf / PosInf lower bound: the fence
                                    demands a finite lower bound and it is
                                    not there — FALSE, fail closed. *)
                                 TError "Transaction not valid yet")))))))))))))

(** {2 ASSERT statement transforms}

    Assertions destructure V3 ScriptContext to validate transaction
    properties. V3 TxInfo fields used:
    - outputs (field 2): List of TxOut
    - mint (field 4): Value map
    V3 TxOut = Constr 0 [address, value, datum, referenceScript]. *)

(** Lift a COBOL identifier to a Plutus [Data] value suitable for
    [PEqualsData] in ASSERT comparisons. Already-[Data] sources stay
    as-is; WS scalars need wrapping — bytestring (PIC X) via [PBData],
    integer (PIC 9 / default) via [PIData]. The wrapped value is
    bound to [result_var] before [body] runs.

    Three already-[Data] sources are recognised:
    - SELECT UTXO-REFERENCE bindings (TxOutRef Data constants).
    - LINKAGE sub-fields reachable via [find_field_hierarchical].
    - LINKAGE level-01 record names themselves (the datum / redeemer
      / context parameters, bound to whole-record [Data] by the V3
      preamble). Without this clause an `ASSERT ... MATCHES D-REDEEMER`
      pattern would lift the already-[Data] value through [PIData]
      and fail at runtime with "Type mismatch: Expected integer". *)

(** CBL-62 (checked by default): the lifted identifier is one Data
    value compared with [PEqualsData] — an unsubscripted table field
    reads a list where one value is expected. A LINKAGE level-01
    record name reads the whole record (never an element) and stays
    legal: a bare record resolves with an empty path, which never
    classifies. *)
let lift_identifier_to_data ctx id result_var body =
  (* CBL-62 decided from the term-free kind over the same resolution
     (no term-producing call at this destination site;
     [binding_kind_of] shares every leaf with the seam). *)
  Transform_expr.refuse_returned_kind ctx
    ?loc:(Transform_expr.resolve_id_loc ctx id)
    id
    (Transform_expr.binding_kind_of ctx id);
  let is_linkage_record =
    List.exists (fun (rec_name, _, _) ->
      String.uppercase_ascii rec_name = String.uppercase_ascii id
    ) ctx.linkage_records
  in
  if List.mem id ctx.select_utxo_names
     || List.mem id ctx.select_script_names
     || is_linkage_record
     (* SCRIPT-PARAMETERS binders (CBL-41) are already-Data values: the
        sidecar-applied leading binder holds raw Plutus Data, so it is
        bound as-is, not wrapped. *)
     || List.exists
          (fun (name, _) ->
             String.uppercase_ascii name = String.uppercase_ascii id)
          ctx.script_params
     || Field_resolver.find_field_hierarchical
          ctx.linkage_records ctx.linkage_param_names id <> None
  then
    TLet
      (result_var, fst (Transform_expr.transform_identifier ctx id), body)
  else
    let raw = fst (Transform_expr.transform_identifier ctx id) in
    let bs = Transform_expr.is_bytestring_expr ctx
      Cabol_common.Ast.{ loc = { filename = ""; line_start = 0; col_start = 0;
                                 line_end = 0; col_end = 0 };
                         node = AEOperand (OpIdentifier id) }
    in
    let op = if bs then PBData else PIData in
    bind_primop op [raw] result_var body

let output_script_hash_already_proven ctx n id =
  List.exists
    (fun fact ->
       fact.proven_output_index = n
       && String.uppercase_ascii fact.proven_output_script_hash =
          String.uppercase_ascii id)
    ctx.proven_output_script_hashes

let transform_assert ctx atype =
  let failure reason default =
    TError (match reason with Some msg -> msg | None -> default)
  in
  let rec transform_assert_with_reason reason = function
  | AssertWithReason (atype, msg) ->
      transform_assert_with_reason (Some msg) atype
  | AssertContinuingOutput (n, id, clauses) ->
      let int_operand op =
        let raw = Transform_expr.transform_operand ctx op in
        let op_node =
          Cabol_common.Ast.{
            loc = { filename = ""; line_start = 0; col_start = 0;
                    line_end = 0; col_end = 0 };
            node = AEOperand op;
          }
        in
        match op with
        | OpIdentifier _ | OpQualified _ | OpArrayAccess _
        | OpQualifiedArray _ when
            Transform_expr.is_linkage_field_expr ctx op_node ->
            let raw_var = fresh_var "cont_raw" in
            let unwrapped = fresh_var "cont_unwrap" in
            TLet (raw_var, raw,
              bind_primop PUnIData [TVar raw_var] unwrapped
                (TVar unwrapped))
        | _ -> raw
      in
      let compare_int actual_term expected_op default_msg next =
        let actual = fresh_var "cont_actual" in
        let expected = fresh_var "cont_expected" in
        let cmp = fresh_var "cont_eq" in
        let k_cmp = fresh_cont "cont_eq" in
        TLet (actual, actual_term,
          TLet (expected, int_operand expected_op,
            TLetCont (k_cmp, [cmp],
              TIf (TVar cmp, next, failure reason default_msg),
              TPrimApp (PEq, [TVar actual; TVar expected], k_cmp))))
      in
      let sequence check next =
        match next with
        | TValue VUnit -> check
        | _ -> TLet (fresh_var "assert_unit", check, next)
      in
      let script_hash_term =
        (* CBL-88 (ADDENDUM 12(1)): the script hash is 28 bytes. *)
        Transform_expr.check_cbl88_hash_operand ctx
          ~slot:(Transform_expr.Cbl88_fixed 28)
          ~what:
            (Printf.sprintf
               "ASSERT CONTINUING OUTPUT %d AT SCRIPT-HASH %s (28-byte hash)"
               n id)
          (OpIdentifier id);
        Transform_expr.lift_operand_to_data ctx (OpIdentifier id)
      in
      let clause_check clause next =
        match clause with
        | ContinuingCount expected ->
            compare_int
              (Transform_v3_helpers.count_outputs_at_script_lookup ctx
                ~hash_data_term:script_hash_term)
              expected
              (Printf.sprintf
                "ASSERT CONTINUING OUTPUT %d COUNT failed" n)
              next
        | ContinuingDatumConstr (tag, ops) ->
            sequence
              (transform_assert_with_reason reason
                (AssertOutputDatumConstr (n, tag, ops)))
              next
        | ContinuingDatumFrom (source, replacements) ->
            sequence
              (transform_assert_with_reason reason
                (AssertOutputDatumFrom (n, source, replacements)))
              next
        | ContinuingValue (policy, name, expected) ->
            (* CBL-88 (ADDENDUM 12(1)): the asset's currency symbol is
               28 bytes, its token name at most 32; both empty is the
               Ada lovelace leg. *)
            Transform_expr.check_cbl88_policy_name_operands ctx
              ~what:
                (Printf.sprintf "ASSERT CONTINUING OUTPUT %d HAS-VALUE" n)
              policy name;
            let lookup =
              if
                is_empty_literal_operand policy
                && is_empty_literal_operand name
              then
                Transform_v3_helpers.output_lovelace_value_at_index_lookup
                  ctx n
              else
                Transform_v3_helpers.output_asset_value_at_index_lookup
                  ctx n
                  ~policy_data_term:
                    (Transform_expr.lift_operand_to_data ctx policy)
                  ~name_data_term:
                    (Transform_expr.lift_operand_to_data ctx name)
            in
            compare_int
              lookup
              expected
              (Printf.sprintf
                "ASSERT CONTINUING OUTPUT %d HAS-VALUE failed" n)
              next
      in
      let clause_chain =
        List.fold_right clause_check clauses (mk_value VUnit)
      in
      sequence
        (transform_assert_with_reason reason (AssertOutputAtScriptHash (n, id)))
        clause_chain
  | AssertOutputHasValue (n, id) ->
      let expected_val_var = fresh_var "aexpval" in
      let out_fields = fresh_var "outfields" in
      let out_value = fresh_var "outvalue" in
      let cmp_result = fresh_var "eq" in
      let k_eq = fresh_cont "aeq" in
      lift_identifier_to_data ctx id expected_val_var
        (TLet (out_fields, Transform_v3_helpers.outputs_txout_fields ctx n,
          access_field_at out_fields Cabol_common.Plutus_v3.TxOut.value
            out_value
            (TLetCont (k_eq, [cmp_result],
              TIf (TVar cmp_result,
                mk_value VUnit,
                failure reason
                  (Printf.sprintf
                    "ASSERT OUTPUT %d HAS VALUE %s failed" n id)),
              TPrimApp (PEqualsData,
                [TVar out_value; TVar expected_val_var], k_eq)))))

  | AssertOutputHasDatum (n, id) ->
      let expected_datum_var = fresh_var "aexpdat" in
      let out_fields = fresh_var "outfields" in
      let out_datum_field = fresh_var "outdatum" in
      let datum_pair = fresh_var "dpair" in
      let datum_fields = fresh_var "dfields" in
      let actual_datum = fresh_var "adatum" in
      let cmp_result = fresh_var "eq" in
      let k_eq = fresh_cont "aeq" in
      let compare_actual =
        bind_primop PUnConstrData [TVar out_datum_field] datum_pair
          (bind_primop PSndPair [TVar datum_pair] datum_fields
            (bind_primop PHeadList [TVar datum_fields] actual_datum
              (TLetCont (k_eq, [cmp_result],
                TIf (TVar cmp_result,
                  mk_value VUnit,
                  failure reason
                    (Printf.sprintf
                      "ASSERT OUTPUT %d HAS DATUM %s failed" n id)),
                TPrimApp (PEqualsData,
                  [TVar actual_datum; TVar expected_datum_var], k_eq)))))
      in
      lift_identifier_to_data ctx id expected_datum_var
        (TLet (out_fields, Transform_v3_helpers.outputs_txout_fields ctx n,
          access_field_at out_fields Cabol_common.Plutus_v3.TxOut.datum
            out_datum_field compare_actual))

  | AssertOutputDatumFrom (n, source, replacements) ->
      let same a b =
        String.uppercase_ascii a = String.uppercase_ascii b
      in
      let rec find_group_in_entries name entries =
        List.find_map (fun (entry : data_entry node) ->
          match entry.node with
          | DataDescription d when same d.name name ->
              Some d.subordinates
          | DataDescription d ->
              find_group_in_entries name d.subordinates
          | ConditionName _ -> None)
          entries
      in
      let source_entries =
        match List.find_opt (fun (name, _, _) -> same name source)
                ctx.linkage_records with
        | Some (_, _, entries) -> Some entries
        | None ->
            (match find_group_in_entries source ctx.working_storage_entries with
             | Some _ as entries -> entries
             | None ->
                 List.find_map
                   (fun (_, _, entries) -> find_group_in_entries source entries)
                   ctx.linkage_records)
      in
      let source_entries =
        match source_entries with
        | Some entries -> entries
        | None ->
            Error.raise (UnsupportedPattern
              (Printf.sprintf
                "ASSERT OUTPUT HAS-DATUM FROM %s: source record not found"
                source))
      in
      let rec leaf_names entries =
        List.concat_map (fun (entry : data_entry node) ->
          match entry.node with
          | DataDescription d ->
              if List.exists
                   (fun child ->
                      match child.node with
                      | DataDescription _ -> true
                      | ConditionName _ -> false)
                   d.subordinates
              then leaf_names d.subordinates
              else [d.name]
          | ConditionName _ -> [])
          entries
      in
      let leaves = leaf_names source_entries in
      if leaves = [] then
        Error.raise (UnsupportedPattern
          (Printf.sprintf
            "ASSERT OUTPUT HAS-DATUM FROM %s: source record has no leaf fields"
            source));
      let replacement_for field =
        let matches = List.filter (fun r -> same r.replace_field field) replacements in
        match matches with
        | [] -> None
        | [r] -> Some r.replace_value
        | _ ->
            Error.raise (UnsupportedPattern
              (Printf.sprintf
                "ASSERT OUTPUT HAS-DATUM FROM %s: duplicate replacement for %s"
                source field))
      in
      List.iter (fun r ->
        if not (List.exists (same r.replace_field) leaves) then
          Error.raise (UnsupportedPattern
            (Printf.sprintf
              "ASSERT OUTPUT HAS-DATUM FROM %s: replacement field %s not found"
              source r.replace_field)))
        replacements;
      let fields =
        List.map (fun field ->
          match replacement_for field with
          | Some op -> op
          | None -> OpQualified (field, source))
          leaves
      in
      let datum_reason =
        match reason with
        | Some _ -> reason
        | None ->
            Some
              (Printf.sprintf
                 "ASSERT OUTPUT %d HAS-DATUM FROM %s failed" n source)
      in
      transform_assert_with_reason datum_reason
        (AssertOutputDatumConstr (n, 0, fields))

  | AssertOutputMatches (n, id) ->
      let expected_output_var = fresh_var "aexpout" in
      let txinfo = find_txinfo_var ctx in
      let outputs_data = fresh_var "outputs_d" in
      let outputs_list = fresh_var "outputs_l" in
      let output_data = fresh_var "txout" in
      let cmp_result = fresh_var "eq" in
      let k_eq = fresh_cont "aeq" in
      lift_identifier_to_data ctx id expected_output_var
        (extract_txinfo_field ctx txinfo Cabol_common.Plutus_v3.TxInfo.outputs outputs_data
          (bind_primop PUnListData [TVar outputs_data] outputs_list
            (access_field_at outputs_list n output_data
              (TLetCont (k_eq, [cmp_result],
                TIf (TVar cmp_result,
                  mk_value VUnit,
                  failure reason
                    (Printf.sprintf
                      "ASSERT OUTPUT %d MATCHES %s failed" n id)),
                TPrimApp (PEqualsData,
                  [TVar output_data; TVar expected_output_var], k_eq))))))

  | AssertOutputDatumConstr (n, tag, fields) ->
      (* Build [Constr tag [<lifted-fields>]] inline and compare
         against the unwrapped inner datum at output[N]. Each field
         operand is lifted to Data via the appropriate primop based
         on its type: PBData for bytestrings (literal "..." or
         PIC X identifier), PIData for everything else (integer
         literals, PIC 9 identifiers, computed results). *)
      let out_fields    = fresh_var "outfields" in
      let out_datum_fld = fresh_var "outdatum" in
      let datum_pair    = fresh_var "dpair" in
      let datum_fields  = fresh_var "dfields" in
      let actual_datum  = fresh_var "adatum" in
      let nil_list      = fresh_var "adatum_nil" in
      let unit_var      = fresh_var "adatum_unit" in
      let tag_var       = fresh_var "adatum_tag" in
      let expected      = fresh_var "adatum_exp" in
      let cmp_result    = fresh_var "eq" in
      let k_eq          = fresh_cont "aeq" in
      (* Lift one operand to Data. Bytestring-typed operands wrap
         via PBData; integer-typed via PIData. Already-Data sources
         (LINKAGE fields/sub-fields, SELECT bindings, CURRENT-POLICY-ID)
         pass through unchanged — wrapping them in PIData/PBData would
         be a runtime type error (those builtins expect raw integer /
         bytestring, not Data). *)
      let lift_field op body_with_var =
        let raw = Transform_expr.transform_operand ctx op in
        let already_data =
          match op with
          | Cabol_common.Ast.OpIdentifier id ->
              id = "CURRENT-POLICY-ID"
              || List.mem id ctx.select_utxo_names
              || List.mem id ctx.select_script_names
              || Field_resolver.find_field_hierarchical
                   ctx.linkage_records ctx.linkage_param_names id <> None
          | Cabol_common.Ast.OpQualified (field, record) ->
              Field_resolver.resolve_qualified_field
                ctx.linkage_records ctx.linkage_param_names field [record]
              <> None
          | Cabol_common.Ast.OpQualifiedMulti (field, records) ->
              Field_resolver.resolve_qualified_field
                ctx.linkage_records ctx.linkage_param_names field records
              <> None
          | Cabol_common.Ast.OpArrayAccess (_, _)
          | Cabol_common.Ast.OpQualifiedArray (_, _, _) ->
              true
          | _ -> false
        in
        let lifted = fresh_var "adatum_f" in
        if already_data then
          TLet (lifted, raw, body_with_var lifted)
        else
          let bs =
            Transform_expr.is_bytestring_expr ctx
              Cabol_common.Ast.{
                loc = { filename = ""; line_start = 0; col_start = 0;
                        line_end = 0; col_end = 0 };
                node = AEOperand op
              }
          in
          let primop = if bs then PBData else PIData in
          (* The field operand belongs to this datum construction. Later
             fields are built through continuations, which must not erase
             this use. Keep the already-Data alias branch above unchanged. *)
          let field_use =
            match !Utils.current_stmt_loc with
            | Some loc when loc.filename <> "" -> TLocated (loc, raw)
            | _ -> raw
          in
          bind_primop primop [field_use] lifted (body_with_var lifted)
      in
      (* Lift all fields, then cons them in reverse to build the
         list head-to-tail. [k_list] receives the assembled list
         variable. *)
      let build_list_then ks_in_order body_with_list =
        match ks_in_order with
        | [] ->
            TLet (unit_var, mk_value VUnit,
              bind_primop PMkNilData [TVar unit_var] nil_list
                (body_with_list nil_list))
        | _ ->
            (* Cons in reverse order: build the tail first. *)
            let rec cons_chain remaining acc body_with_list =
              match remaining with
              | [] -> body_with_list acc
              | v :: rest ->
                  let next = fresh_var "adatum_l" in
                  bind_primop PMkCons [TVar v; TVar acc] next
                    (cons_chain rest next body_with_list)
            in
            (* Start from empty list, cons rightmost field first. *)
            TLet (unit_var, mk_value VUnit,
              bind_primop PMkNilData [TVar unit_var] nil_list
                (cons_chain (List.rev ks_in_order) nil_list body_with_list))
      in
      let rec lift_all fields acc body_with_vars =
        match fields with
        | [] -> body_with_vars (List.rev acc)
        | f :: rest ->
            lift_field f (fun v -> lift_all rest (v :: acc) body_with_vars)
      in
      lift_all fields [] (fun field_vars ->
        build_list_then field_vars (fun list_var ->
          TLet (tag_var, mk_value (VInt tag),
            bind_primop PConstrData
              [TVar tag_var; TVar list_var] expected
              (TLet
                 ( out_fields,
                   Transform_v3_helpers.outputs_txout_fields ctx n,
                   access_field_at out_fields
                     Cabol_common.Plutus_v3.TxOut.datum out_datum_fld
                     (bind_primop PUnConstrData
                        [TVar out_datum_fld] datum_pair
                        (bind_primop PSndPair
                           [TVar datum_pair] datum_fields
                           (bind_primop PHeadList
                              [TVar datum_fields] actual_datum
                              (TLetCont (k_eq, [cmp_result],
                                 TIf (TVar cmp_result,
                                   mk_value VUnit,
                                   failure reason
                                     (Printf.sprintf
                                        "internal output datum constructor \
                                         assertion failed for output %d tag %d"
                                        n tag)),
                                 TPrimApp (PEqualsData,
                                   [TVar actual_datum; TVar expected],
                                   k_eq)))))))))))

  | AssertMintedValue id ->
      let expected_mint_var = fresh_var "aexpmint" in
      let txinfo = find_txinfo_var ctx in
      let mint_data = fresh_var "mint" in
      let cmp_result = fresh_var "eq" in
      let k_eq = fresh_cont "aeq" in
      lift_identifier_to_data ctx id expected_mint_var
        (extract_txinfo_field ctx txinfo Cabol_common.Plutus_v3.TxInfo.mint mint_data
          (TLetCont (k_eq, [cmp_result],
            TIf (TVar cmp_result,
              mk_value VUnit,
              failure reason
                (Printf.sprintf "ASSERT MINTED VALUE %s failed" id)),
            TPrimApp (PEqualsData, [TVar mint_data; TVar expected_mint_var], k_eq))))

  | AssertOutputAtScriptHash (n, id) ->
      (* V3 Address shape:
           Constr 0 [PaymentCredential, StakingCredential?]
         PaymentCredential:
           Constr 0 [B hash]   — PubKeyCredential
           Constr 1 [B hash]   — ScriptCredential
         For "is this output at our script address?" we check
         payment_credential is Constr 1 AND its hash equals the
         SELECT-SCRIPT-HASH-bound Data ByteString. *)
      (* CBL-88 (ADDENDUM 12(1)): the script hash is 28 bytes. *)
      Transform_expr.check_cbl88_hash_operand ctx
        ~slot:(Transform_expr.Cbl88_fixed 28)
        ~what:
          (Printf.sprintf "ASSERT OUTPUT %d AT SCRIPT-HASH %s (28-byte hash)"
             n id)
        (OpIdentifier id);
      if output_script_hash_already_proven ctx n id then
        mk_value VUnit
      else
      let hash_data_term =
        Transform_expr.lift_operand_to_data ctx (OpIdentifier id)
      in
      let expected_hash_var = fresh_var "aexp_sh" in
      let out_fields   = fresh_var "ash_out_fields" in
      let addr_data    = fresh_var "ash_addr" in
      let addr_pair    = fresh_var "ash_addr_pair" in
      let addr_fields  = fresh_var "ash_addr_fields" in
      let pc_data      = fresh_var "ash_pc" in
      let pc_pair      = fresh_var "ash_pc_pair" in
      let pc_tag       = fresh_var "ash_pc_tag" in
      let pc_fields    = fresh_var "ash_pc_fields" in
      let actual_hash  = fresh_var "ash_hash" in
      let is_script    = fresh_var "ash_is_script" in
      let hash_eq      = fresh_var "ash_hash_eq" in
      let one_var      = fresh_var "ash_one" in
      let k_tag        = fresh_cont "ash_tag" in
      let k_hash       = fresh_cont "ash_hash" in
      let fail_term =
        failure reason
          (Printf.sprintf
            "ASSERT OUTPUT %d AT SCRIPT-HASH %s failed" n id)
      in
      let body drill_address =
        TLet (out_fields, Transform_v3_helpers.outputs_txout_fields ctx n,
          access_field_at out_fields Cabol_common.Plutus_v3.TxOut.address
            addr_data drill_address)
      in
      (match Transform_v3_helpers.cached_script_credential ctx hash_data_term with
       | Some cache ->
           let cred_eq = fresh_var "ash_cred_eq" in
           let drill_address =
             bind_primop PUnConstrData [TVar addr_data] addr_pair
               (bind_primop PSndPair [TVar addr_pair] addr_fields
                 (bind_primop PHeadList [TVar addr_fields] pc_data
                   (Transform_v3_helpers.script_credential_equals
                      pc_data cache.script_credential_var cred_eq
                      (TIf (TVar cred_eq, mk_value VUnit, fail_term)))))
           in
           body drill_address
       | None ->
           let hash_match_branch =
             bind_primop PSndPair [TVar pc_pair] pc_fields
               (bind_primop PHeadList [TVar pc_fields] actual_hash
                 (TLetCont (k_hash, [hash_eq],
                   TIf (TVar hash_eq, mk_value VUnit, fail_term),
                   TPrimApp (PEqualsData,
                     [TVar actual_hash; TVar expected_hash_var], k_hash))))
           in
           let tag_check =
             TLet (one_var, mk_value (VInt 1),
               TLetCont (k_tag, [is_script],
                 TIf (TVar is_script, hash_match_branch, fail_term),
                 TPrimApp (PEq, [TVar pc_tag; TVar one_var], k_tag)))
           in
           let drill_pc =
             bind_primop PUnConstrData [TVar pc_data] pc_pair
               (bind_primop PFstPair [TVar pc_pair] pc_tag tag_check)
           in
           let drill_address =
             bind_primop PUnConstrData [TVar addr_data] addr_pair
               (bind_primop PSndPair [TVar addr_pair] addr_fields
                 (bind_primop PHeadList [TVar addr_fields] pc_data drill_pc))
           in
           lift_identifier_to_data ctx id expected_hash_var
             (body drill_address))

  | AssertTxInputAtScriptHash id ->
      (* Walks txInfo.inputs (each entry is a TxInInfo = Constr 0
         [TxOutRef, TxOut]). For each TxOut, drill address →
         credential. If credential is Constr 1 [B hash] (Script
         credential) AND hash equals the SELECT-bound Data
         ByteString, accept. Else recurse on the tail. Fails when
         the list is exhausted without a match.

         Used by Phase 3 order-matching to assert "the tx is also
         consuming a UTxO at the pool script" without binding the
         pool's datum — pure existence check. *)
      (* CBL-88 (ADDENDUM 12(1)): the script hash is 28 bytes. *)
      Transform_expr.check_cbl88_hash_operand ctx
        ~slot:(Transform_expr.Cbl88_fixed 28)
        ~what:
          (Printf.sprintf "ASSERT TX-INPUT AT SCRIPT-HASH %s (28-byte hash)"
             id)
        (OpIdentifier id);
      let target_hash_var = fresh_var "atin_target"  in
      let txinfo          = find_txinfo_var ctx in
      let inputs_data     = fresh_var "atin_ins_d"   in
      let inputs_list     = fresh_var "atin_ins_l"   in
      let walker_fn       = fresh_var "atin_walker"  in
      let self_var        = fresh_var "atin_self"    in
      let lst_var         = fresh_var "atin_lst"     in
      let head_in         = fresh_var "atin_head"    in
      let in_flds         = fresh_var "atin_in_flds" in
      let txout_d         = fresh_var "atin_txout"   in
      let to_flds         = fresh_var "atin_to_flds" in
      let addr_d          = fresh_var "atin_addr"    in
      let addr_flds       = fresh_var "atin_addr_flds" in
      let cred_d          = fresh_var "atin_cred"    in
      let cred_pair       = fresh_var "atin_cred_pair" in
      let cred_tag        = fresh_var "atin_cred_tag"  in
      let one_var         = fresh_var "atin_one"     in
      let is_script       = fresh_var "atin_isscr"   in
      let cred_flds       = fresh_var "atin_cred_flds" in
      let actual_hash     = fresh_var "atin_hash"    in
      let hash_eq         = fresh_var "atin_hash_eq" in
      let is_empty        = fresh_var "atin_empty"   in
      let tail_lst        = fresh_var "atin_tail"    in
      let k_empty         = fresh_cont "atin_emptyk" in
      let k_isscr         = fresh_cont "atin_isscrk" in
      let k_hash          = fresh_cont "atin_hashk"  in
      let fail_term =
        failure reason
          (Printf.sprintf
            "ASSERT TX-INPUT AT SCRIPT-HASH %s failed" id)
      in
      let recurse =
        bind_primop PTailList [TVar lst_var] tail_lst
          (TApp (TVar self_var, [TVar tail_lst]))
      in
      let hash_match_branch =
        bind_primop PSndPair [TVar cred_pair] cred_flds
          (bind_primop PHeadList [TVar cred_flds] actual_hash
            (TLetCont (k_hash, [hash_eq],
              TIf (TVar hash_eq, mk_value VUnit, recurse),
              TPrimApp (PEqualsData,
                [TVar actual_hash; TVar target_hash_var], k_hash))))
      in
      let inspect_head_body =
        unpack_constr_fields head_in in_flds
          (access_field_at in_flds 1 txout_d
            (unpack_constr_fields txout_d to_flds
              (access_field_at to_flds 0 addr_d
                (unpack_constr_fields addr_d addr_flds
                  (access_field_at addr_flds 0 cred_d
                    (bind_primop PUnConstrData [TVar cred_d] cred_pair
                      (bind_primop PFstPair [TVar cred_pair] cred_tag
                        (TLet (one_var, mk_value (VInt 1),
                          TLetCont (k_isscr, [is_script],
                            TIf (TVar is_script, hash_match_branch, recurse),
                            TPrimApp (PEq,
                              [TVar cred_tag; TVar one_var], k_isscr)))))))))))
      in
      let inspect_head =
        bind_primop PHeadList [TVar lst_var] head_in inspect_head_body
      in
      let walker_body =
        TLetCont (k_empty, [is_empty],
          TIf (TVar is_empty, fail_term, inspect_head),
          TPrimApp (PNullList, [TVar lst_var], k_empty))
      in
      let fix_term =
        TApp (TValue (VBuiltin "fix"), [
          TApp (TValue (VBuiltin "lambda"), [
            TVar self_var;
            TApp (TValue (VBuiltin "lambda"), [
              TVar lst_var;
              walker_body])])])
      in
      lift_identifier_to_data ctx id target_hash_var
        (extract_txinfo_field ctx txinfo Cabol_common.Plutus_v3.TxInfo.inputs
          inputs_data
          (bind_primop PUnListData [TVar inputs_data] inputs_list
            (TLet (walker_fn, fix_term,
              TApp (TVar walker_fn, [TVar inputs_list])))))
  in
  transform_assert_with_reason None atype

(** {2 INSPECT statement transforms} *)

(** Lane 45 R4: refuse a USAGE BINARY/DATA integer in an INSPECT
    byte position (CBL-79, Cardano only): the inspected target, a
    REPLACING search operand, a replacement, or a TALLYING search
    item. [role] names the position for the diagnostic ("target",
    "search operand", "replacement"); [loc] is the recorded operand
    span for written operands, else the statement start. The integer
    TALLYING counter itself is never refused. *)
let refuse_inspect_binary_data ctx ~role ~loc op =
  if ctx.cbl57_active then (
    match Transform_expr.binary_data_int_operand ctx op with
    | None -> ()
    | Some (name, usage, pic) ->
        Error.raise
          (Error.StringRule
             ( loc,
               "CBL-79",
               Printf.sprintf
                 "INSPECT %s %s is a USAGE %s integer (PIC %s); it \
                  holds an integer, not character data; use a \
                  DISPLAY item." role name usage pic )))

(** Statement start for INSPECT read operands (search, replacement,
    TALLYING search item): those carry no spans — the parser records
    spans for written operands only. *)
let inspect_stmt_loc () =
  match !Utils.current_stmt_loc with
  | Some l -> l
  | None -> Cabol_common.Ast.dummy_loc

(** Lane 45 R4: the INSPECT target variant (TALLYING and
    REPLACING) — both positions read the entry binding as bytes, and
    the fixpoint records the target as a write (the REPLACING byte
    write, the TALLYING [W_never] entry), poisoning the
    write-sensitive kind — so the declaration (initial integer)
    decides. *)
let refuse_inspect_target ctx ~loc op =
  if ctx.cbl57_active then (
    match Transform_expr.binary_data_int_decl_operand ctx op with
    | None -> ()
    | Some (name, usage, pic) ->
        Error.raise
          (Error.StringRule
             ( loc,
               "CBL-79",
               Printf.sprintf
                 "INSPECT target %s is a USAGE %s integer (PIC %s); it \
                  holds an integer, not character data; use a \
                  DISPLAY item." name usage pic )))

(** Lane 45 R5 (review R3 B6): true iff the INSPECT TALLYING [target]
    denotes the whole-table list the lowering iterates with
    [with_iter_list] — a WS item whose own declaration carries OCCURS
    (static or DYNAMIC), or a LINKAGE list (a FIELD-INDEX target or
    the selected OCCURS declaration, exactly the two LINKAGE routes
    [with_iter_list] takes). A bare OCCURS subordinate (a table
    element read), a group merely containing a table, and every
    scalar stay [false]: there the TALLYING search still reads
    character data, so a BINARY/DATA integer needle stays CBL-79. *)
let inspect_tallying_target_is_list ctx target =
  find_field_index ctx.linkage_records target <> None
  ||
  (match
     Field_resolver.find_field_hierarchical
       ctx.linkage_records ctx.linkage_param_names target
   with
   | Some result when result.Field_resolver.field_path <> []
       && Transform_v3_helpers.selected_declaration_has_occurs
            ctx.linkage_records ctx.linkage_param_names result -> true
   | _ -> (
       match
         Transform_expr.resolve_operand_decl ctx
           (Cabol_common.Ast.OpIdentifier target)
       with
       | Transform_expr.D_bare (Transform_expr.R_ws chain)
       | Transform_expr.D_ws_qual chain -> (
           match List.rev chain with
           | last :: _ -> last.occurs <> None || last.occurs_dynamic
           | [] -> false)
       | _ -> false))

(** Transform INSPECT statement into CPS code.
    Generates recursive counting functions via fix combinator. *)
let transform_inspect ctx target tallying for_what =
  (* CBL-57 first (rule order: a LINKAGE write is CBL-57 even when the
     operand is also an unsubscripted table field): the TALLYING
     counter is rebound by the lowering (TLet tally_var) through the
     WS-only [lookup_var]: a WS item of that name is a WS write
     (allowed even when a LINKAGE item shares the spelling); otherwise
     a LINKAGE-denoting counter is refused at the counter operand
     (write_spans order: [target; tallying]). The inspected target is
     read, not written. *)
  Transform_expr.check_write_target ctx ~target:1 tallying;
  (* Lane 69 r8, rule 1: the tallying counter is a reference, not an
     introduction — record its unbound write emission at its own
     operand span so the post-splice check locates the token, not
     the statement. *)
  Transform_expr.record_cbl84_unbound_write ctx ~target:1 tallying;
  (* CBL-62: the tallying counter and the FOR item each hold one value;
     an unsubscripted table field in either is a located compile error
     (the tallying counter at its recorded operand; the FOR item at its
     recorded token in the read-operand table).
     The target is NOT checked: [InspectAll]/[InspectIdentifier] count
     over the target as a whole list by construction (WS-OCCURS arrays
     are emitted as [List Data]), so a bare table target stays legal —
     e.g. [INSPECT NUMS TALLYING ...] and [INSPECT SCR-INPUTS ...]. *)
  (* CBL-62 decided from the term-free kind over the same resolution
     (check-only sites; [binding_kind_of] shares every leaf with the
     seam). *)
  Transform_expr.refuse_returned_kind ctx
    ~loc:(Transform_expr.write_operand_loc ctx ~target:1)
    tallying
    (Transform_expr.binding_kind_of ctx tallying);
  (match for_what with
   | InspectIdentifier id | InspectAll id | InspectAnyAsset id ->
       Transform_expr.refuse_returned_kind ctx
         ?loc:(Transform_expr.resolve_id_loc ctx id)
         id
         (Transform_expr.binding_kind_of ctx id));
  (* Lane 45 R4 (after CBL-57/CBL-62, which keep precedence): a USAGE
     BINARY/DATA integer in a byte position is CBL-79. The TALLYING
     counter itself stays allowed (never checked here). The target
     reads the entry binding as bytes; its fixpoint write entry
     poisons the write-sensitive kind, so the declaration decides
     there. R5 scopes the TALLYING search-operand refusal to
     character INSPECTs ([inspect_tallying_target_is_list] below). *)
  refuse_inspect_target ctx
    ~loc:(Transform_expr.write_operand_loc ctx ~target:0)
    (OpIdentifier target);
  (match for_what with
   | InspectIdentifier id | InspectAll id ->
       (* Lane 45 R5 (review R3 B6): the list-counting extension
          compares Data values ([PIData]/[PEqualsData]), so a numeric
          needle over a whole-table list target stays legal — refuse
          the search operand only for character INSPECTs. *)
       if not (inspect_tallying_target_is_list ctx target) then
         refuse_inspect_binary_data ctx ~role:"search operand"
           ~loc:(inspect_stmt_loc ()) (OpIdentifier id)
   | InspectAnyAsset _ -> ());
  (* Lane 76 r7: the tallying counter stores a native occurrence
     count. Inert until the r7 consumers read the cell. *)
  lane76_record_repr ctx tallying Lane76_int;
  let tally_var = lookup_var ctx tallying in
  match for_what with
  | InspectIdentifier id ->
      (* Count occurrences of [id] inside [target] using a recursive list
         traversal with NullList-based termination and EqualsData
         comparison (works for Constr Data values such as TxOutRef and
         arbitrary byte/Plutus Data — PEq alone only handles integers).

         Type-aware projection: when [id] resolves to a TxOutRef Data
         constant bound via SELECT ... ASSIGN TO UTXO-REFERENCE and the
         iterated list is a FIELD-INDEX INPUTS list of TxInInfo
         (Constr 0 [TxOutRef, TxOut]), we project field 0 of each head
         element before comparing. Without this, the equality compares
         Constr 0 [...] against Constr 0 [bytes, idx] and is always
         false at runtime — the COBOL programmer wrote "find this UTXO
         among the spent inputs" and expects the obvious semantics. *)
      (* Guard: TALLYING FOR ALL needs a known value (WS scalar,
         LINKAGE level-01 binding, or SELECT UTXO-REFERENCE). If [id]
         is none of those — typically the case when authors write
         [TALLYING counter FOR ALL <sub-field-of-OCCURS>] expecting
         "count list iterations" — we'd silently emit an unbound
         TVar that the structural validator catches as a free
         variable. Fail early with a useful message instead. *)
      let id_field_path =
        Field_resolver.find_field_hierarchical
          ctx.linkage_records ctx.linkage_param_names id
      in
      let id_path_crosses_occurs =
        match
          Field_resolver.find_occurs_descent
            ctx.linkage_records ctx.linkage_param_names id
        with
        | Field_resolver.No_occurs_above -> false
        | Field_resolver.Supported _ | Field_resolver.Unsupported _ -> true
      in
      let is_ws_name n =
        (* Walk the WS hierarchy without going through
           [build_var_init_list] — that helper generates fresh
           [wsl_*] / [wsi_*] vars for list initialisers, and calling
           it just for a membership check advances global counters
           and perturbs downstream fresh-var numbering (and golden
           sourcemap diffs). We only need names. *)
        let rec walk entries =
          List.exists (fun entry ->
            match entry.Cabol_common.Ast.node with
            | Cabol_common.Ast.DataDescription desc ->
                desc.name = n || walk desc.subordinates
            | Cabol_common.Ast.ConditionName _ -> false
          ) entries
        in
        walk ctx.working_storage_entries
      in
      let id_is_known =
        is_ws_name id
        || List.mem id ctx.select_utxo_names
        || List.exists
             (fun (name, _) ->
                String.uppercase_ascii name = String.uppercase_ascii id)
             ctx.script_params
        || (id_field_path <> None && not id_path_crosses_occurs)
      in
      if not id_is_known then
        Error.raise (UnsupportedPattern
          (Printf.sprintf
             "INSPECT %s TALLYING ... FOR %s — '%s' is not a \
              scalar value. TALLYING expects a scalar identifier \
              (WS variable, SCRIPT-PARAMETERS binder, LINKAGE level-01 \
              binding, SELECT UTXO-REFERENCE, or a LINKAGE sub-field \
              reachable by non-OCCURS path). If the intent was to count \
              list iterations of an OCCURS group, that CABOL extension \
              isn't yet implemented — see lode/GAPS.md."
             target id id))
      else (
      (* CBL-88 (ADDENDUM 12(8)): over a spent-input row target, a
         width-certain non-TxOutRef FOR item can never match. *)
      Transform_expr.check_cbl88_inspect_for ctx ~target id;
      let item_var = lookup_var ctx id in
      let project_input_ref = List.mem id ctx.select_utxo_names in
      let count_fn = fresh_var "count_items" in
      let lst_param = fresh_var "lst" in
      let acc_param = fresh_var "acc" in
      let k_null = fresh_cont "null_check" in
      let k_head = fresh_cont "head_check" in
      let k_eq = fresh_cont "eq_check" in
      let k_tail = fresh_cont "tail_check" in
      let k_inc = fresh_cont "inc_count" in
      let is_null = fresh_var "is_null" in
      let head_val = fresh_var "head" in
      let is_eq = fresh_var "is_eq" in
      let tail_val = fresh_var "tail" in
      let new_acc = fresh_var "new_acc" in

      (* Compute the Data value used for equality against [item_var].
         For an INPUTS list element [head_val : TxInInfo Data], project
         the [TxOutRef] in field position 0 via UnConstrData → SndPair →
         HeadList. For all other lists, compare the element directly. *)
      let with_compare_term k =
        if project_input_ref then
          let pair_var = fresh_var "ii_pair" in
          let fields_var = fresh_var "ii_fields" in
          let ref_var = fresh_var "ii_ref" in
          bind_primop PUnConstrData [TVar head_val] pair_var
            (bind_primop PSndPair [TVar pair_var] fields_var
              (bind_primop PHeadList [TVar fields_var] ref_var (k ref_var)))
        else
          k head_val
      in

      let eq_step =
        (* DEF-B-08: the FOR item is a plain WS scalar held in its raw
           encoding while the list elements are Plutus Data — comparing
           it directly against EqualsData never matched. Lift it exactly
           as the ALL path does (PBData for alphanumeric PICs, PIData
           otherwise). LINKAGE sub-fields and SELECT UTXO-REFERENCE
           bindings already hold Data and pass through. *)
        if id_field_path = None && not project_input_ref then begin
          let item_pic = Transform_expr.find_pic ctx id in
          let pic_is_alphanumeric =
            match item_pic with
            | Some pic ->
                String.contains pic 'X' || String.contains pic 'A'
                || String.contains pic 'x' || String.contains pic 'a'
            | None -> false
          in
          let lift = if pic_is_alphanumeric then PBData else PIData in
          let item_data = fresh_var "item_data" in
          bind_primop lift [mk_var item_var] item_data
            (with_compare_term (fun cmp_var ->
               TPrimApp (PEqualsData, [TVar cmp_var; TVar item_data], k_eq)))
        end
        else
          with_compare_term (fun cmp_var ->
            TPrimApp (PEqualsData, [TVar cmp_var; mk_var item_var], k_eq))
      in

            (* DEF-B-09: freshen the fix-combinator self binder. *)
let count_body =
        TLetCont (k_null, [is_null],
          TIf (TVar is_null,
            TVar acc_param,
            TLetCont (k_head, [head_val],
              TLetCont (k_eq, [is_eq],
                TLetCont (k_tail, [tail_val],
                  TIf (TVar is_eq,
                    TLetCont (k_inc, [new_acc],
                      TApp (TApp (TVar count_fn, [TVar tail_val]),
                        [TVar new_acc]),
                      TPrimApp (PAdd, [TVar acc_param; mk_value (VInt 1)], k_inc)),
                    TApp (TApp (TVar count_fn, [TVar tail_val]),
                      [TVar acc_param])),
                  TPrimApp (PTailList, [TVar lst_param], k_tail)),
                eq_step),
              TPrimApp (PHeadList, [TVar lst_param], k_head))),
          TPrimApp (PNullList, [TVar lst_param], k_null))
      in

      let self_v = fresh_var "self" in
      TLet (count_fn,
        TApp (mk_value (VBuiltin "fix"), [
          TApp (mk_value (VBuiltin "lambda"), [
            TVar self_v;
            TApp (mk_value (VBuiltin "lambda"), [
              TVar lst_param;
              TApp (mk_value (VBuiltin "lambda"), [
                TVar acc_param;
                TLet (count_fn, TVar self_v, count_body)])])])]),
        with_iter_list ctx target (fun list_var ->
          TLet (tally_var,
            TApp (TApp (TVar count_fn, [TVar list_var]),
              [mk_value (VInt 0)]),
            mk_value VUnit))))

  | InspectAnyAsset id ->
      (* INSPECT target TALLYING counter FOR ANY ASSET OF policy_id:
         Extract mint Value from txInfo (field 4), iterate entries comparing
         fstPair against policy ID using EqualsData. For matching policies,
         count inner map entries (each = one distinct asset). *)
      (* CBL-88 (ADDENDUM 12(1)): a mint currency symbol is 28 bytes;
         a compile-time-known value of another width can never
         match. *)
      Transform_expr.check_cbl88_hash_operand ctx
        ~slot:(Transform_expr.Cbl88_fixed 28)
        ~what:
          (Printf.sprintf "INSPECT ... FOR ANY ASSET OF %s (28-byte policy)"
             id)
        (OpIdentifier id);
      let policy_id_var = lookup_var ctx id in
      let txinfo = find_txinfo_var ctx in
      let mint_data = fresh_var "mint" in
      let mint_entries = fresh_var "mentries" in
      let count_fn = fresh_var "count_assets" in
      let self_name = "self" in
      let entries_param = fresh_var "entries" in
      let acc_param = fresh_var "acc" in

      let count_body =
        let is_empty = fresh_var "empty" in
        let k_null = fresh_cont "null" in
        let entry = fresh_var "entry" in
        let k_head = fresh_cont "head" in
        let entry_policy = fresh_var "epol" in
        let k_fst = fresh_cont "fst" in
        let rest_entries = fresh_var "rest" in
        let k_tail = fresh_cont "tail" in
        let is_match = fresh_var "match" in
        let k_eq = fresh_cont "eq" in
        let inner_map = fresh_var "imap" in
        let k_snd = fresh_cont "snd" in
        let inner_entries = fresh_var "ientries" in
        let k_umap = fresh_cont "umap" in
        let inner_count_fn = fresh_var "count_inner" in
        let inner_self = "inner_self" in
        let inner_list = fresh_var "ilist" in
        let inner_acc = fresh_var "iacc" in
        let inner_empty = fresh_var "iempty" in
        let k_inull = fresh_cont "inull" in
        let inner_tail = fresh_var "itail" in
        let k_itail = fresh_cont "itail" in
        let k_iadd = fresh_cont "iadd" in
        let new_iacc = fresh_var "niacc" in
        let new_acc = fresh_var "nacc" in

        let inner_count_body =
          TLetCont (k_inull, [inner_empty],
            TIf (TVar inner_empty,
              TVar inner_acc,
              TLetCont (k_itail, [inner_tail],
                TLetCont (k_iadd, [new_iacc],
                  TApp (TApp (TVar inner_count_fn, [TVar inner_tail]),
                    [TVar new_iacc]),
                  TPrimApp (PAdd, [TVar inner_acc; mk_value (VInt 1)], k_iadd)),
                TPrimApp (PTailList, [TVar inner_list], k_itail))),
            TPrimApp (PNullList, [TVar inner_list], k_inull))
        in

        TLetCont (k_null, [is_empty],
          TIf (TVar is_empty,
            TVar acc_param,
            TLetCont (k_head, [entry],
              TLetCont (k_fst, [entry_policy],
                TLetCont (k_tail, [rest_entries],
                  TLetCont (k_eq, [is_match],
                    TIf (TVar is_match,
                      TLetCont (k_snd, [inner_map],
                        TLetCont (k_umap, [inner_entries],
                          TLet (inner_count_fn,
                            TApp (mk_value (VBuiltin "fix"), [
                              TApp (mk_value (VBuiltin "lambda"), [
                                TVar inner_self;
                                TApp (mk_value (VBuiltin "lambda"), [
                                  TVar inner_list;
                                  TApp (mk_value (VBuiltin "lambda"), [
                                    TVar inner_acc;
                                    TLet (inner_count_fn, TVar inner_self,
                                      inner_count_body)])])])]),
                            TLet (new_acc,
                              TApp (TApp (TVar inner_count_fn,
                                [TVar inner_entries]), [TVar acc_param]),
                              TApp (TApp (TVar count_fn, [TVar rest_entries]),
                                [TVar new_acc]))),
                          TPrimApp (PUnMapData, [TVar inner_map], k_umap)),
                        TPrimApp (PSndPair, [TVar entry], k_snd)),
                      TApp (TApp (TVar count_fn, [TVar rest_entries]),
                        [TVar acc_param])),
                    TPrimApp (PEqualsData,
                      [TVar entry_policy; mk_var policy_id_var], k_eq)),
                  TPrimApp (PTailList, [TVar entries_param], k_tail)),
                TPrimApp (PFstPair, [TVar entry], k_fst)),
              TPrimApp (PHeadList, [TVar entries_param], k_head))),
          TPrimApp (PNullList, [TVar entries_param], k_null))
      in

      extract_txinfo_field ctx txinfo Cabol_common.Plutus_v3.TxInfo.mint mint_data
        (bind_primop PUnMapData [TVar mint_data] mint_entries
          (TLet (count_fn,
            TApp (mk_value (VBuiltin "fix"), [
              TApp (mk_value (VBuiltin "lambda"), [
                TVar self_name;
                TApp (mk_value (VBuiltin "lambda"), [
                  TVar entries_param;
                  TApp (mk_value (VBuiltin "lambda"), [
                    TVar acc_param;
                    TLet (count_fn, TVar self_name, count_body)])])])]),
            TLet (tally_var,
              TApp (TApp (TVar count_fn, [TVar mint_entries]),
                [mk_value (VInt 0)]),
              mk_value VUnit))))

  | InspectAll id ->
      (* Count all occurrences of [id] in [target] using a recursive
         list traversal with EqualsData comparison and NullList-based
         termination. The list elements are always [Data] (LINKAGE
         lists come as [List Data], WS-OCCURS arrays are emitted as
         [List Data] by [build_data_list_init]). [id] may be a WS
         scalar (raw integer) — in that case we wrap it via [PIData]
         once outside the loop so the per-iteration EqualsData
         comparison sees two [Data] operands. LINKAGE fields and
         SELECT UTXO bindings are already [Data] and don't need
         wrapping. *)
      (* Guard: [id] must resolve to a scalar runtime binding. The
         field resolver happily reports a path for OCCURS-leaf
         fields (e.g. INPUT-REF inside INPUTS OCCURS), but those
         aren't scalar values — they're per-iteration leaves that
         require list traversal to extract. The downstream codegen
         doesn't synthesize that traversal and would silently emit a
         free TVar. Reject before that happens with a useful
         message. *)
      let id_field_path =
        Field_resolver.find_field_hierarchical
          ctx.linkage_records ctx.linkage_param_names id
      in
      let id_path_crosses_occurs =
        match
          Field_resolver.find_occurs_descent
            ctx.linkage_records ctx.linkage_param_names id
        with
        | Field_resolver.No_occurs_above -> false
        | Field_resolver.Supported _ | Field_resolver.Unsupported _ -> true
      in
      let is_ws_name n =
        (* Walk the WS hierarchy without going through
           [build_var_init_list] — that helper generates fresh
           [wsl_*] / [wsi_*] vars for list initialisers, and calling
           it just for a membership check advances global counters
           and perturbs downstream fresh-var numbering (and golden
           sourcemap diffs). We only need names. *)
        let rec walk entries =
          List.exists (fun entry ->
            match entry.Cabol_common.Ast.node with
            | Cabol_common.Ast.DataDescription desc ->
                desc.name = n || walk desc.subordinates
            | Cabol_common.Ast.ConditionName _ -> false
          ) entries
        in
        walk ctx.working_storage_entries
      in
      let id_is_known =
        is_ws_name id
        || List.mem id ctx.select_utxo_names
        || List.exists
             (fun (name, _) ->
                String.uppercase_ascii name = String.uppercase_ascii id)
             ctx.script_params
        || (id_field_path <> None && not id_path_crosses_occurs)
      in
      if not id_is_known then
        Error.raise (UnsupportedPattern
          (Printf.sprintf
             "INSPECT %s TALLYING ... FOR ALL %s — '%s' is not a \
              scalar value. TALLYING expects a scalar identifier \
              (WS variable, SCRIPT-PARAMETERS binder, LINKAGE level-01 \
              binding, SELECT UTXO-REFERENCE, or a LINKAGE sub-field \
              reachable by non-OCCURS path). If the intent was to count \
              list iterations of an OCCURS group, that CABOL extension \
              isn't yet implemented — see lode/GAPS.md."
             target id id))
      else
      let item_var = lookup_var ctx id in
      let id_is_already_data =
        List.mem id ctx.select_utxo_names
        || List.exists
             (fun (name, _) ->
                String.uppercase_ascii name = String.uppercase_ascii id)
             ctx.script_params
        || (id_field_path <> None && not id_path_crosses_occurs)
      in
      let count_fn = fresh_var "count_all" in
      let lst_param = fresh_var "lst" in
      let acc_param = fresh_var "acc" in
      let k_null = fresh_cont "null_check" in
      let k_head = fresh_cont "head_check" in
      let k_eq = fresh_cont "eq_check" in
      let k_tail = fresh_cont "tail_check" in
      let k_inc = fresh_cont "inc_count" in
      let is_null = fresh_var "is_null" in
      let head_val = fresh_var "head" in
      let is_eq = fresh_var "is_eq" in
      let tail_val = fresh_var "tail" in
      let new_acc = fresh_var "new_acc" in
      let needle_data = fresh_var "needle" in

      let self_v = fresh_var "self" in
      let count_body needle_term =
        TLetCont (k_null, [is_null],
          TIf (TVar is_null,
            TVar acc_param,
            TLetCont (k_head, [head_val],
              TLetCont (k_eq, [is_eq],
                TLetCont (k_tail, [tail_val],
                  TIf (TVar is_eq,
                    TLetCont (k_inc, [new_acc],
                      TApp (TVar self_v, [TVar tail_val; TVar new_acc]),
                      TPrimApp (PAdd, [TVar acc_param; mk_value (VInt 1)], k_inc)),
                    TApp (TVar self_v, [TVar tail_val; TVar acc_param])),
                  TPrimApp (PTailList, [TVar lst_param], k_tail)),
                TPrimApp (PEqualsData, [TVar head_val; needle_term], k_eq)),
              TPrimApp (PHeadList, [TVar lst_param], k_head))),
          TPrimApp (PNullList, [TVar lst_param], k_null))
      in

      let build_fix needle_term =
        TLet (count_fn,
          TApp (mk_value (VBuiltin "fix"), [
            TApp (mk_value (VBuiltin "lambda"), [mk_var self_v;
              TApp (mk_value (VBuiltin "lambda"), [mk_var lst_param;
                TApp (mk_value (VBuiltin "lambda"), [mk_var acc_param;
                  count_body needle_term])])])]),
          with_iter_list ctx target (fun list_var ->
            TLet (tally_var,
              TApp (TApp (TVar count_fn, [TVar list_var]),
                [mk_value (VInt 0)]),
              mk_value VUnit)))
      in
      let inspect_term =
        (if id_is_already_data then
          build_fix (mk_var item_var)
        else
          bind_primop PIData [mk_var item_var] needle_data
            (build_fix (TVar needle_data)))
      in
      (* Lane 69 r10 (R9-B3): the TALLYING counter TLet binds the
         counter occurrence itself when undeclared ([lookup_var] is
         the identity there); stamp it so the post-splice check sees
         the write (see [Transform_expr.tag_write_binders_deep]). *)
      Transform_expr.tag_write_binders_deep ctx ~target:1 tallying
        inspect_term;
      inspect_term

(** Transform INSPECT REPLACING statement into CPS code.

    REPLACING ALL: scan through byte string, at each position check if the
    search pattern matches. If so, append replacement and skip past pattern;
    otherwise append current byte and advance by 1. Uses fix combinator for
    the recursive scan loop.

    REPLACING FIRST: same as ALL but stops replacing after the first match.

    REPLACING LEADING: same as FIRST but only matches at position 0. *)
let transform_inspect_replacing ctx target replacing search_op replacement_op =
  (* CBL-57 first (rule order): the REPLACING target is rebound through
     the WS-only [lookup_var] below: a WS item of that name is a WS
     write (allowed); otherwise a LINKAGE-denoting target is refused at
     the target operand (write_spans order: [target]). *)
  Transform_expr.check_write_target ctx ~target:0 target;
  (* Lane 69 r8, rule 1: the REPLACING target is a reference, not an
     introduction — record its unbound write emission at its own
     operand span so the post-splice check locates the token, not
     the statement. *)
  Transform_expr.record_cbl84_unbound_write ctx ~target:0 target;
  (* CBL-62: the target holds one value (write_spans order: [target]).
     Search and replacement resolve through
     [Transform_expr.transform_operand] and refuse there. *)
  Transform_expr.refuse_returned_kind ctx
    ~loc:(Transform_expr.write_operand_loc ctx ~target:0)
    target
    (Transform_expr.binding_kind_of ctx target);
  (* Lane 45 R4 (after CBL-57/CBL-62, which keep precedence): a USAGE
     BINARY/DATA integer as the inspected target, the search operand
     or the replacement is CBL-79. The target's fixpoint write entry
     poisons the write-sensitive kind, so the declaration decides
     there; search and replacement are pure reads. *)
  refuse_inspect_target ctx
    ~loc:(Transform_expr.write_operand_loc ctx ~target:0)
    (OpIdentifier target);
  refuse_inspect_binary_data ctx ~role:"search operand"
    ~loc:(inspect_stmt_loc ()) search_op;
  refuse_inspect_binary_data ctx ~role:"replacement"
    ~loc:(inspect_stmt_loc ()) replacement_op;
  (* Lane 76 r7: REPLACING rebinds the target to the modified
     string — unproven for the reaching record. Inert until the r7
     consumers read the cell. *)
  lane76_invalidate_repr ctx target;
  (* DEF-B-09: freshen the fix-combinator self binder. *)
  let self_v = fresh_var "self" in
  let target_var = lookup_var ctx target in
  let search_term =
    Transform_expr.transform_operand ctx search_op
  in
  let replace_term =
    Transform_expr.transform_operand ctx replacement_op
  in

  (* Variable names for the recursive scan *)
  let replace_fn = fresh_var "replace" in
  let pos_param = fresh_var "pos" in
  let result_param = fresh_var "result" in
  let src_len = fresh_var "src_len" in
  let pat_len = fresh_var "pat_len" in

  let k_srclen = fresh_cont "srclen" in
  let k_patlen = fresh_cont "patlen" in

  (* Inner loop body variables *)
  let remaining = fresh_var "remaining" in
  let k_remaining = fresh_cont "remaining" in
  let enough = fresh_var "enough" in
  let k_enough = fresh_cont "enough" in
  let window = fresh_var "window" in
  let k_window = fresh_cont "window" in
  let is_match = fresh_var "is_match" in
  let k_match = fresh_cont "match" in
  let new_result_match = fresh_var "new_result_m" in
  let k_append_m = fresh_cont "append_m" in
  let new_pos_match = fresh_var "new_pos_m" in
  let k_skip = fresh_cont "skip" in
  let cur_byte = fresh_var "cur_byte" in
  let k_curbyte = fresh_cont "curbyte" in
  let new_result_nomatch = fresh_var "new_result_nm" in
  let k_append_nm = fresh_cont "append_nm" in
  let new_pos_nomatch = fresh_var "new_pos_nm" in
  let k_advance = fresh_cont "advance" in

  (* Variables for "not enough bytes" branch *)
  let rest = fresh_var "rest" in
  let k_rest = fresh_cont "rest" in
  let final_result = fresh_var "final" in
  let k_final = fresh_cont "final" in

  (* Variables for "first/leading stop after match" branch *)
  let rest2 = fresh_var "rest2" in
  let k_rest2 = fresh_cont "rest2" in
  let rem2 = fresh_var "rem2" in
  let k_rem2 = fresh_cont "rem2" in
  let done_result = fresh_var "done" in
  let k_done = fresh_cont "done" in

  (* Build the "after match" action: continue scanning or stop *)
  let after_match_action =
    match replacing with
    | ReplacingAll ->
        (* Continue scanning after replacement *)
        TApp (TVar self_v,
          [TVar new_pos_match; TVar new_result_match])
    | ReplacingFirst | ReplacingLeading ->
        (* Copy rest of source after the first replacement and return
           it (the caller binds the result into target_var). *)
        TLetCont (k_rem2, [rem2],
          TLetCont (k_rest2, [rest2],
            TLetCont (k_done, [done_result],
              TVar done_result,
              TPrimApp (PAppendByteString,
                [TVar new_result_match; TVar rest2], k_done)),
            TPrimApp (PSliceByteString,
              [TVar new_pos_match; TVar rem2; mk_var target_var], k_rest2)),
          TPrimApp (PSub,
            [TVar src_len; TVar new_pos_match], k_rem2))
  in

  (* "Not enough bytes remaining" — copy tail and return the
     concatenated result (caller binds into target_var). *)
  let not_enough_branch =
    TLetCont (k_rest, [rest],
      TLetCont (k_final, [final_result],
        TVar final_result,
        TPrimApp (PAppendByteString, [TVar result_param; TVar rest], k_final)),
      TPrimApp (PSliceByteString,
        [TVar pos_param; TVar remaining; mk_var target_var], k_rest))
  in

  (* "Enough bytes" — compare window and branch on match *)
  let enough_branch =
    TLetCont (k_window, [window],
      TLetCont (k_match, [is_match],
        TIf (TVar is_match,
          (* Match: append replacement, skip past pattern *)
          TLetCont (k_append_m, [new_result_match],
            TLetCont (k_skip, [new_pos_match],
              after_match_action,
              TPrimApp (PAdd, [TVar pos_param; TVar pat_len], k_skip)),
            TPrimApp (PAppendByteString,
              [TVar result_param; replace_term], k_append_m)),
          (* No match: append current byte and advance by 1 *)
          TLetCont (k_curbyte, [cur_byte],
            TLetCont (k_append_nm, [new_result_nomatch],
              TLetCont (k_advance, [new_pos_nomatch],
                TApp (TVar self_v,
                  [TVar new_pos_nomatch; TVar new_result_nomatch]),
                TPrimApp (PAdd, [TVar pos_param; mk_value (VInt 1)], k_advance)),
              TPrimApp (PAppendByteString,
                [TVar result_param; TVar cur_byte], k_append_nm)),
            TPrimApp (PSliceByteString,
              [TVar pos_param; mk_value (VInt 1); mk_var target_var], k_curbyte))),
        TPrimApp (PEqualsByteString, [TVar window; search_term], k_match)),
      TPrimApp (PSliceByteString,
        [TVar pos_param; TVar pat_len; mk_var target_var], k_window))
  in

  (* Build the loop body: check if pattern matches at current position *)
  let loop_body =
    (* remaining = src_len - pos *)
    TLetCont (k_remaining, [remaining],
      (* enough = remaining < pat_len (true means NOT enough).
         These are integer lengths — must use PLt, not the byte
         relational op. *)
      TLetCont (k_enough, [enough],
        TIf (TVar enough, not_enough_branch, enough_branch),
        TPrimApp (PLt, [TVar remaining; TVar pat_len], k_enough)),
      TPrimApp (PSub, [TVar src_len; TVar pos_param], k_remaining))
  in

  (* For REPLACING LEADING, only match at position 0 — wrap body with pos check *)
  let guarded_body = match replacing with
    | ReplacingLeading ->
        let is_zero = fresh_var "is_zero" in
        let k_zero = fresh_cont "zero" in
        let rest3 = fresh_var "rest3" in
        let k_rest3 = fresh_cont "rest3" in
        let rem3 = fresh_var "rem3" in
        let k_rem3 = fresh_cont "rem3" in
        let final3 = fresh_var "final3" in
        let k_final3 = fresh_cont "final3" in
        (* pos == 0: proceed with pattern matching. pos > 0: stop. *)
        let stop_branch =
          TLetCont (k_rem3, [rem3],
            TLetCont (k_rest3, [rest3],
              TLetCont (k_final3, [final3],
                TVar final3,
                TPrimApp (PAppendByteString,
                  [TVar result_param; TVar rest3], k_final3)),
              TPrimApp (PSliceByteString,
                [TVar pos_param; TVar rem3; mk_var target_var], k_rest3)),
            TPrimApp (PSub, [TVar src_len; TVar pos_param], k_rem3))
        in
        TLetCont (k_zero, [is_zero],
          TIf (TVar is_zero, loop_body, stop_branch),
          TPrimApp (PEq, [TVar pos_param; mk_value (VInt 0)], k_zero))
    | _ -> loop_body
  in

  (* Wrap everything: compute lengths, build fix-point loop, invoke
     it, and rebind [target_var] to the returned bytestring so the
     mutation propagates through the surrounding sequence combinator's
     terminal-VUnit threading. Binding inside the fix-combinator body
     (the original shape) trapped the new value in the loop's scope
     and never escaped to the caller. *)
  TLetCont (k_srclen, [src_len],
    TLetCont (k_patlen, [pat_len],
      TLet (replace_fn,
        TApp (mk_value (VBuiltin "fix"), [
          TApp (mk_value (VBuiltin "lambda"), [mk_var self_v;
            TApp (mk_value (VBuiltin "lambda"), [mk_var pos_param;
              TApp (mk_value (VBuiltin "lambda"), [mk_var result_param;
                guarded_body])])])]),
        TLet (target_var,
          TApp (TVar replace_fn,
            (* The accumulator starts as an empty bytestring (NOT
               VString) so PAppendByteString on the first matched
               pattern doesn't hit a type mismatch — CABOL alphanumeric
               literals are now VByteString everywhere. *)
            [mk_value (VInt 0); mk_value (VByteString Bytes.empty)]),
          mk_value VUnit)
          |> (fun t ->
               (* Lane 69 r10 (R9-B3): the REPLACING target binds
                  the target occurrence itself when undeclared
                  ([lookup_var] is the identity there); stamp it so
                  the post-splice check sees the write. *)
               Transform_expr.tag_plain_write_binder ctx ~target:0
                 target t;
               t)),
      TPrimApp (PLengthOfByteString, [search_term], k_patlen)),
    TPrimApp (PLengthOfByteString, [mk_var target_var], k_srclen))
