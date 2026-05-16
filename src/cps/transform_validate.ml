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

    These generate CPS code for navigating the V3 ScriptContext Data
    structure via UnConstrData/SndPair/HeadList/TailList chains. *)

(** Bind a primop result to a variable via a fresh continuation *)
let bind_primop op args result_var body =
  let k = fresh_cont "v3" in
  TLetCont (k, [result_var], body, TPrimApp (op, args, k))

(** Access the nth element of a Data field list using HeadList/TailList *)
let rec access_field_at list_var idx result_var body =
  if idx = 0 then
    bind_primop PHeadList [TVar list_var] result_var body
  else
    let tail_var = fresh_var "tl" in
    bind_primop PTailList [TVar list_var] tail_var
      (access_field_at tail_var (idx - 1) result_var body)

(** Find the LINKAGE parameter bound to txInfo Data by the V3 preamble.
    Uses assign_linkage_roles for consistent suffix + positional fallback. *)
let find_txinfo_var linkage_param_names =
  let assignments = assign_linkage_roles linkage_param_names in
  find_role_name assignments LContext "v3txInfo"

(** Extract field list from Data via unConstrData + sndPair *)
let unpack_constr_fields data_var result_var body =
  let pair_var = fresh_var "pair" in
  bind_primop PUnConstrData [TVar data_var] pair_var
    (bind_primop PSndPair [TVar pair_var] result_var body)

(** Extract a specific field from txInfo by index *)
let extract_txinfo_field txinfo_var idx result_var body =
  let fields_var = fresh_var "txfields" in
  unpack_constr_fields txinfo_var fields_var
    (access_field_at fields_var idx result_var body)

(** Look up the FIELD-INDEX (txInfo field position) declared for a top-level
    subordinate name across all LINKAGE records. Returns [None] when the
    identifier is not a FIELD-INDEX subordinate — callers fall back to
    [lookup_var] in that case. *)
let find_field_index linkage_records name =
  let target_upper = String.uppercase_ascii name in
  let same n = String.uppercase_ascii n = target_upper in
  let rec scan_entries entries =
    List.find_map (fun (entry : data_entry node) ->
      match entry.node with
      | DataDescription d when same d.name && d.field_index <> None ->
          d.field_index
      | DataDescription d ->
          scan_entries d.subordinates
      | ConditionName _ -> None)
      entries
  in
  List.find_map (fun (_, _, entries) -> scan_entries entries) linkage_records

(** Bind a term that evaluates to the actual UPLC list iterated by an
    INSPECT statement on [target]. When [target] is a FIELD-INDEX
    subordinate (e.g. SCR-INPUTS over txInfo.inputs), we extract the
    field's Data and unwrap it via UnListData before iterating. For an
    ordinary identifier — already a list value in scope — we just emit
    its variable reference. The continuation [k] receives the list var. *)
let with_iter_list ctx target k =
  match find_field_index ctx.linkage_records target with
  | Some idx ->
      let txinfo = find_txinfo_var ctx.linkage_param_names in
      let field_data = fresh_var "fld" in
      let list_var = fresh_var "fld_list" in
      extract_txinfo_field txinfo idx field_data
        (bind_primop PUnListData [TVar field_data] list_var (k list_var))
  | None ->
      k (lookup_var ctx target)

(** {2 VALIDATE statement transforms} *)

(** Transform VALIDATE statement into CPS code *)
let transform_validate ctx = function
  | ValidateSignature id ->
      (* VALIDATE SIGNATURE: check if the given PKH is in transaction signatories.
         Extracts signatories from txInfo field 8 and iterates with a recursive
         function via fix combinator using NullList/HeadList/TailList. *)
      let pkh_to_check = Transform_expr.transform_identifier ctx id in
      let context_param = find_txinfo_var ctx.linkage_param_names in

      let self_name = "self" in
      let sigs_param = fresh_var "sigs" in
      let pkh_param = fresh_var "pkh" in
      let check_fn = fresh_var "check_sig" in

      let check_body =
        let k_null = fresh_cont "null" in
        let is_empty = fresh_var "empty" in
        let k_head = fresh_cont "head" in
        let current_sig = fresh_var "sig" in
        let k_cmp = fresh_cont "cmp" in
        let is_match = fresh_var "match" in
        let k_tail = fresh_cont "tail" in
        let rest_sigs = fresh_var "rest" in
        TLetCont (k_null, [is_empty],
          TIf (TVar is_empty,
            TError "Signature not found",
            TLetCont (k_head, [current_sig],
              TLetCont (k_cmp, [is_match],
                TIf (TVar is_match,
                  mk_value VUnit,
                  TLetCont (k_tail, [rest_sigs],
                    TApp (TVar self_name, [TVar rest_sigs; TVar pkh_param]),
                    TPrimApp (PTailList, [TVar sigs_param], k_tail))),
                TPrimApp (PEqualsData, [TVar current_sig; TVar pkh_param], k_cmp)),
              TPrimApp (PHeadList, [TVar sigs_param], k_head))),
          TPrimApp (PNullList, [TVar sigs_param], k_null))
      in

      let sig_idx = Cabol_common.Plutus_v3.TxInfo.signatories in
      extract_txinfo_field context_param sig_idx "sig_data" (
        bind_primop PUnListData [TVar "sig_data"] "sig_list" (
          TLet (check_fn,
            TApp (mk_value (VBuiltin "fix"), [
              TApp (mk_value (VBuiltin "lambda"), [mk_var self_name;
                TApp (mk_value (VBuiltin "lambda"), [mk_var sigs_param;
                  TApp (mk_value (VBuiltin "lambda"), [mk_var pkh_param;
                    check_body])])])]),
            TApp (mk_var check_fn, [TVar "sig_list"; pkh_to_check]))))

  | ValidateTimeAfter id ->
      (* VALIDATE TIME-RANGE IS AFTER: check if tx valid range starts after timestamp.
         Extracts validRange (txInfo field 7) and navigates:
         Interval → LowerBound → Extended → Finite time value. *)
      let deadline_timestamp = Transform_expr.transform_identifier ctx id in
      let context_param = find_txinfo_var ctx.linkage_param_names in
      let module P = Cabol_common.Plutus_v3 in
      let vr_idx = P.TxInfo.valid_range in

      bind_primop PUnConstrData [TVar context_param] "time_ctx_pair" (
        bind_primop PSndPair [TVar "time_ctx_pair"] "time_ctx_fields" (
          access_field_at "time_ctx_fields" vr_idx "time_vr_data" (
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
                                      TPrimApp (PLt, [TVar dl_ref; TVar "time_range_start"], k)))))))))))))))))

  | ValidateTimeBefore id ->
      (* VALIDATE TIME-RANGE IS BEFORE: check if tx valid range ends before timestamp.
         Extracts validRange and navigates to UpperBound → Extended → Finite time. *)
      let expiry_timestamp = Transform_expr.transform_identifier ctx id in
      let context_param = find_txinfo_var ctx.linkage_param_names in
      let module P = Cabol_common.Plutus_v3 in
      let vr_idx = P.TxInfo.valid_range in

      bind_primop PUnConstrData [TVar context_param] "time_ctx_pair" (
        bind_primop PSndPair [TVar "time_ctx_pair"] "time_ctx_fields" (
          access_field_at "time_ctx_fields" vr_idx "time_vr_data" (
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
                                        TPrimApp (PLt, [TVar "time_range_end"; TVar exp_ref], k))))))))))))))))))

(** {2 ASSERT statement transforms}

    Assertions destructure V3 ScriptContext to validate transaction
    properties. V3 TxInfo fields used:
    - outputs (field 2): List of TxOut
    - mint (field 4): Value map
    V3 TxOut = Constr 0 [address, value, datum, referenceScript]. *)

(** Lift a COBOL identifier to a Plutus [Data] value suitable for
    [PEqualsData] in ASSERT comparisons. LINKAGE fields and SELECT
    UTXO bindings are already Data; WS scalars need wrapping —
    bytestring (PIC X) via [PBData], integer (PIC 9 / default) via
    [PIData]. The wrapped value is bound to [result_var] before
    [body] runs. *)
let lift_identifier_to_data ctx id result_var body =
  if List.mem id ctx.select_utxo_names
     || Field_resolver.find_field_hierarchical
          ctx.linkage_records ctx.linkage_param_names id <> None
  then
    TLet (result_var, Transform_expr.transform_identifier ctx id, body)
  else
    let raw = Transform_expr.transform_identifier ctx id in
    let bs = Transform_expr.is_bytestring_expr ctx
      Cabol_common.Ast.{ loc = { filename = ""; line_start = 0; col_start = 0;
                                 line_end = 0; col_end = 0 };
                         node = AEOperand (OpIdentifier id) }
    in
    let op = if bs then PBData else PIData in
    bind_primop op [raw] result_var body

let transform_assert ctx = function
  | AssertOutputHasValue (n, id) ->
      let expected_val_var = fresh_var "aexpval" in
      let txinfo = find_txinfo_var ctx.linkage_param_names in
      let outputs_data = fresh_var "outputs_d" in
      let outputs_list = fresh_var "outputs_l" in
      let output_data = fresh_var "txout" in
      let out_fields = fresh_var "outfields" in
      let out_value = fresh_var "outvalue" in
      let cmp_result = fresh_var "eq" in
      let k_eq = fresh_cont "aeq" in
      lift_identifier_to_data ctx id expected_val_var
        (extract_txinfo_field txinfo Cabol_common.Plutus_v3.TxInfo.outputs outputs_data
          (bind_primop PUnListData [TVar outputs_data] outputs_list
            (access_field_at outputs_list n output_data
              (unpack_constr_fields output_data out_fields
                (access_field_at out_fields Cabol_common.Plutus_v3.TxOut.value out_value
                  (TLetCont (k_eq, [cmp_result],
                    TIf (TVar cmp_result,
                      mk_value VUnit,
                      TError (Printf.sprintf "ASSERT OUTPUT %d HAS VALUE %s failed" n id)),
                    TPrimApp (PEqualsData, [TVar out_value; TVar expected_val_var], k_eq))))))))

  | AssertOutputHasDatum (n, id) ->
      let expected_datum_var = fresh_var "aexpdat" in
      let txinfo = find_txinfo_var ctx.linkage_param_names in
      let outputs_data = fresh_var "outputs_d" in
      let outputs_list = fresh_var "outputs_l" in
      let output_data = fresh_var "txout" in
      let out_fields = fresh_var "outfields" in
      let out_datum_field = fresh_var "outdatum" in
      let datum_pair = fresh_var "dpair" in
      let datum_fields = fresh_var "dfields" in
      let actual_datum = fresh_var "adatum" in
      let cmp_result = fresh_var "eq" in
      let k_eq = fresh_cont "aeq" in
      lift_identifier_to_data ctx id expected_datum_var
        (extract_txinfo_field txinfo Cabol_common.Plutus_v3.TxInfo.outputs outputs_data
          (bind_primop PUnListData [TVar outputs_data] outputs_list
            (access_field_at outputs_list n output_data
              (unpack_constr_fields output_data out_fields
                (access_field_at out_fields Cabol_common.Plutus_v3.TxOut.datum out_datum_field
                  (bind_primop PUnConstrData [TVar out_datum_field] datum_pair
                    (bind_primop PSndPair [TVar datum_pair] datum_fields
                      (bind_primop PHeadList [TVar datum_fields] actual_datum
                        (TLetCont (k_eq, [cmp_result],
                          TIf (TVar cmp_result,
                            mk_value VUnit,
                            TError (Printf.sprintf
                              "ASSERT OUTPUT %d HAS DATUM %s failed" n id)),
                          TPrimApp (PEqualsData,
                            [TVar actual_datum; TVar expected_datum_var], k_eq)))))))))))

  | AssertOutputMatches (n, id) ->
      let expected_output_var = fresh_var "aexpout" in
      let txinfo = find_txinfo_var ctx.linkage_param_names in
      let outputs_data = fresh_var "outputs_d" in
      let outputs_list = fresh_var "outputs_l" in
      let output_data = fresh_var "txout" in
      let cmp_result = fresh_var "eq" in
      let k_eq = fresh_cont "aeq" in
      lift_identifier_to_data ctx id expected_output_var
        (extract_txinfo_field txinfo Cabol_common.Plutus_v3.TxInfo.outputs outputs_data
          (bind_primop PUnListData [TVar outputs_data] outputs_list
            (access_field_at outputs_list n output_data
              (TLetCont (k_eq, [cmp_result],
                TIf (TVar cmp_result,
                  mk_value VUnit,
                  TError (Printf.sprintf "ASSERT OUTPUT %d MATCHES %s failed" n id)),
                TPrimApp (PEqualsData,
                  [TVar output_data; TVar expected_output_var], k_eq))))))

  | AssertMintedValue id ->
      let expected_mint_var = fresh_var "aexpmint" in
      let txinfo = find_txinfo_var ctx.linkage_param_names in
      let mint_data = fresh_var "mint" in
      let cmp_result = fresh_var "eq" in
      let k_eq = fresh_cont "aeq" in
      lift_identifier_to_data ctx id expected_mint_var
        (extract_txinfo_field txinfo Cabol_common.Plutus_v3.TxInfo.mint mint_data
          (TLetCont (k_eq, [cmp_result],
            TIf (TVar cmp_result,
              mk_value VUnit,
              TError (Printf.sprintf "ASSERT MINTED VALUE %s failed" id)),
            TPrimApp (PEqualsData, [TVar mint_data; TVar expected_mint_var], k_eq))))

(** {2 INSPECT statement transforms} *)

(** Transform INSPECT statement into CPS code.
    Generates recursive counting functions via fix combinator. *)
let transform_inspect ctx target tallying for_what =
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
        Field_resolver.find_occurs_parent
          ctx.linkage_records ctx.linkage_param_names id <> None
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
        || (id_field_path <> None && not id_path_crosses_occurs)
      in
      if not id_is_known then
        Error.raise (UnsupportedPattern
          (Printf.sprintf
             "INSPECT %s TALLYING ... FOR %s — '%s' is not a \
              scalar value. TALLYING expects a scalar identifier \
              (WS variable, LINKAGE level-01 binding, SELECT \
              UTXO-REFERENCE, or a LINKAGE sub-field reachable by \
              non-OCCURS path). If the intent was to count list \
              iterations of an OCCURS group, that CABOL extension \
              isn't yet implemented — see lode/GAPS.md."
             target id id))
      else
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
        with_compare_term (fun cmp_var ->
          TPrimApp (PEqualsData, [TVar cmp_var; mk_var item_var], k_eq))
      in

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

      TLet (count_fn,
        TApp (mk_value (VBuiltin "fix"), [
          TApp (mk_value (VBuiltin "lambda"), [
            TVar "self";
            TApp (mk_value (VBuiltin "lambda"), [
              TVar lst_param;
              TApp (mk_value (VBuiltin "lambda"), [
                TVar acc_param;
                TLet (count_fn, TVar "self", count_body)])])])]),
        with_iter_list ctx target (fun list_var ->
          TLet (tally_var,
            TApp (TApp (TVar count_fn, [TVar list_var]),
              [mk_value (VInt 0)]),
            mk_value VUnit)))

  | InspectAnyAsset id ->
      (* INSPECT target TALLYING counter FOR ANY ASSET OF policy_id:
         Extract mint Value from txInfo (field 4), iterate entries comparing
         fstPair against policy ID using EqualsData. For matching policies,
         count inner map entries (each = one distinct asset). *)
      let policy_id_var = lookup_var ctx id in
      let txinfo = find_txinfo_var ctx.linkage_param_names in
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

      extract_txinfo_field txinfo Cabol_common.Plutus_v3.TxInfo.mint mint_data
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
        Field_resolver.find_occurs_parent
          ctx.linkage_records ctx.linkage_param_names id <> None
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
        || (id_field_path <> None && not id_path_crosses_occurs)
      in
      if not id_is_known then
        Error.raise (UnsupportedPattern
          (Printf.sprintf
             "INSPECT %s TALLYING ... FOR ALL %s — '%s' is not a \
              scalar value. TALLYING expects a scalar identifier \
              (WS variable, LINKAGE level-01 binding, SELECT \
              UTXO-REFERENCE, or a LINKAGE sub-field reachable by \
              non-OCCURS path). If the intent was to count list \
              iterations of an OCCURS group, that CABOL extension \
              isn't yet implemented — see lode/GAPS.md."
             target id id))
      else
      let item_var = lookup_var ctx id in
      let id_is_already_data =
        List.mem id ctx.select_utxo_names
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

      let count_body needle_term =
        TLetCont (k_null, [is_null],
          TIf (TVar is_null,
            TVar acc_param,
            TLetCont (k_head, [head_val],
              TLetCont (k_eq, [is_eq],
                TLetCont (k_tail, [tail_val],
                  TIf (TVar is_eq,
                    TLetCont (k_inc, [new_acc],
                      TApp (TVar "self", [TVar tail_val; TVar new_acc]),
                      TPrimApp (PAdd, [TVar acc_param; mk_value (VInt 1)], k_inc)),
                    TApp (TVar "self", [TVar tail_val; TVar acc_param])),
                  TPrimApp (PTailList, [TVar lst_param], k_tail)),
                TPrimApp (PEqualsData, [TVar head_val; needle_term], k_eq)),
              TPrimApp (PHeadList, [TVar lst_param], k_head))),
          TPrimApp (PNullList, [TVar lst_param], k_null))
      in

      let build_fix needle_term =
        TLet (count_fn,
          TApp (mk_value (VBuiltin "fix"), [
            TApp (mk_value (VBuiltin "lambda"), [mk_var "self";
              TApp (mk_value (VBuiltin "lambda"), [mk_var lst_param;
                TApp (mk_value (VBuiltin "lambda"), [mk_var acc_param;
                  count_body needle_term])])])]),
          with_iter_list ctx target (fun list_var ->
            TLet (tally_var,
              TApp (TApp (TVar count_fn, [TVar list_var]),
                [mk_value (VInt 0)]),
              mk_value VUnit)))
      in
      if id_is_already_data then
        build_fix (mk_var item_var)
      else
        bind_primop PIData [mk_var item_var] needle_data
          (build_fix (TVar needle_data))

(** Transform INSPECT REPLACING statement into CPS code.

    REPLACING ALL: scan through byte string, at each position check if the
    search pattern matches. If so, append replacement and skip past pattern;
    otherwise append current byte and advance by 1. Uses fix combinator for
    the recursive scan loop.

    REPLACING FIRST: same as ALL but stops replacing after the first match.

    REPLACING LEADING: same as FIRST but only matches at position 0. *)
let transform_inspect_replacing ctx target replacing search_op replacement_op =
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
        TApp (TVar "self",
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
                TApp (TVar "self",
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
          TApp (mk_value (VBuiltin "lambda"), [mk_var "self";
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
          mk_value VUnit)),
      TPrimApp (PLengthOfByteString, [search_term], k_patlen)),
    TPrimApp (PLengthOfByteString, [mk_var target_var], k_srclen))
