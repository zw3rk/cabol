(** Plutus V3 ScriptContext field-access helpers.

    Generates CPS code for navigating V3 ScriptContext Data via
    UnConstrData / SndPair / HeadList / TailList chains. Lives in
    its own module so both [Transform_expr] (LENGTH-OF) and
    [Transform_validate] (VALIDATE / ASSERT / INSPECT) can share
    the same lowering without creating an import cycle. *)

open Cabol_common.Ast
open Cps_ast
open Transform_context

module Utils = Transform_utils

let fresh_var = Utils.fresh_var
let fresh_cont = Utils.fresh_cont

(** Bind a primop result to a variable via a fresh identity-cont. *)
let bind_primop op args result_var body =
  let k = fresh_cont "v3" in
  TLetCont (k, [result_var], body, TPrimApp (op, args, k))

(** Access the nth element of a Data field list using HeadList /
    TailList. *)
let rec access_field_at list_var idx result_var body =
  if idx = 0 then
    bind_primop PHeadList [TVar list_var] result_var body
  else
    let tail_var = fresh_var "tl" in
    bind_primop PTailList [TVar list_var] tail_var
      (access_field_at tail_var (idx - 1) result_var body)

(** Find the LINKAGE parameter bound to txInfo Data by the V3
    preamble. Uses [assign_linkage_roles] for suffix-then-positional
    fallback. *)
let find_txinfo_var linkage_param_names =
  let assignments = assign_linkage_roles linkage_param_names in
  find_role_name assignments LContext "v3txInfo"

(** Extract the field list of a Data Constr via UnConstrData + SndPair. *)
let unpack_constr_fields data_var result_var body =
  let pair_var = fresh_var "pair" in
  bind_primop PUnConstrData [TVar data_var] pair_var
    (bind_primop PSndPair [TVar pair_var] result_var body)

(** Extract a specific field from txInfo by index. *)
let extract_txinfo_field txinfo_var idx result_var body =
  let fields_var = fresh_var "txfields" in
  unpack_constr_fields txinfo_var fields_var
    (access_field_at fields_var idx result_var body)

(** Look up the FIELD-INDEX (txInfo field position) declared for a
    top-level subordinate name across all LINKAGE records. Returns
    [None] when the identifier is not a FIELD-INDEX subordinate —
    callers fall back to [lookup_var]. *)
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

(** Bind a term that evaluates to the actual UPLC list iterated by
    an INSPECT / LENGTH-OF on [target]. When [target] is a
    FIELD-INDEX subordinate (e.g. SCR-INPUTS over txInfo.inputs),
    extract the field's Data and UnListData before iterating. For
    an ordinary identifier already a list in scope, emit its var
    reference. The continuation [k] receives the list-var name. *)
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

(** {2 Map-Data lookup walker}

    Plutus [Map] is encoded as a list of [(Data, Data)] pairs at
    the Data level. Looking up a key requires walking the list
    with [equalsData] on [fstPair] of each entry until a match is
    found.

    The walker is a single fix-combinator that takes the list of
    pairs and yields [body_found] on match (with the matched
    value's [Data] bound to [match_var]) or [body_default] when no
    match. [body_found] and [body_default] are CPS terms supplied
    by the caller — keeping them external avoids the sentinel
    encoding needed if the walker had to return a single value
    that could distinguish "found" from "not found".

    The key is supplied as a [Data] term (typically lifted from
    raw bytestring via [PBData], or from raw integer via
    [PIData] before passing in). *)
let bind_pair_lookup pairs_var key_term match_var body_found body_default =
  let lookup_fn = fresh_var "lookup_fn" in
  let self = "lookup_self" in
  let lst = fresh_var "lookup_lst" in
  let is_empty = fresh_var "lookup_empty" in
  let head_p = fresh_var "lookup_head_p" in
  let head_key = fresh_var "lookup_key" in
  let matched = fresh_var "lookup_match" in
  let tail_p = fresh_var "lookup_tail" in
  let k_null = fresh_cont "lookup_null" in
  let k_head = fresh_cont "lookup_head" in
  let k_fst = fresh_cont "lookup_fst" in
  let k_eq = fresh_cont "lookup_eq" in
  let k_tail = fresh_cont "lookup_tail" in
  (* Walker body inside [fix(λself.λlst. <body>)]. *)
  let walker_body =
    TLetCont (k_null, [is_empty],
      TIf (TVar is_empty,
        body_default,
        TLetCont (k_head, [head_p],
          TLetCont (k_fst, [head_key],
            TLetCont (k_eq, [matched],
              TIf (TVar matched,
                (* Found: pull sndPair into [match_var] then run body. *)
                bind_primop PSndPair [TVar head_p] match_var body_found,
                (* Not matched: recurse on the tail. *)
                TLetCont (k_tail, [tail_p],
                  TApp (TVar self, [TVar tail_p]),
                  TPrimApp (PTailList, [TVar lst], k_tail))),
              TPrimApp (PEqualsData, [TVar head_key; key_term], k_eq)),
            TPrimApp (PFstPair, [TVar head_p], k_fst)),
          TPrimApp (PHeadList, [TVar lst], k_head))),
      TPrimApp (PNullList, [TVar lst], k_null))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst;
          walker_body])])])
  in
  TLet (lookup_fn, fix_term,
    TApp (TVar lookup_fn, [TVar pairs_var]))

(** {2 Value-Map lookup}

    Builds the two-level [Map<CurrencySymbol, Map<TokenName,
    Integer>>] lookup used by both [value-of-output-asset]
    (operates on [outputs[N].value]) and [value-of-mint-asset]
    (operates on [txInfo.mint]). The helpers below take
    pre-translated CPS terms for the policy and name keys so they
    can be called from either [transform.ml] (for CALL surface) or
    [transform_expr.ml] (for FUNCTION surface) without creating an
    import cycle.

    The lookup wraps each key with [PBData] before [PEqualsData]
    comparison against the map's pre-wrapped Data ByteString keys.
    Returns an integer term that evaluates to the matched amount,
    or 0 when either key is absent. *)

(** [value_of_asset_lookup] expects [policy_data_term] and
    [name_data_term] to ALREADY be [Data]-typed (i.e. caller has
    done the right lift via [Transform_expr.lift_operand_to_data]).
    The lookup then proceeds with two [bind_pair_lookup] walkers
    and returns 0 when either key is absent. *)
let value_of_asset_lookup ~policy_data_term ~name_data_term outer_pairs_term =
  let outer_pairs = fresh_var "voa_outer_p" in
  let inner_map_d = fresh_var "voa_inner_m" in
  let inner_pairs = fresh_var "voa_inner_p" in
  let amount_data = fresh_var "voa_amount_d" in
  let amount      = fresh_var "voa_amount" in
  let zero_term = TValue (Cps_ast.VInt 0) in
  let inner_walker =
    bind_pair_lookup
      inner_pairs
      name_data_term
      amount_data
      (bind_primop PUnIData [TVar amount_data] amount (TVar amount))
      zero_term
  in
  let outer_walker =
    bind_pair_lookup
      outer_pairs
      policy_data_term
      inner_map_d
      (bind_primop PUnMapData [TVar inner_map_d] inner_pairs inner_walker)
      zero_term
  in
  TLet (outer_pairs, outer_pairs_term, outer_walker)

(** Open-code the [outputs[N].value]-as-pair-list extraction so a
    value-lookup helper can be parameterised over the value
    source. [body_fn] receives a term that evaluates to the
    outer pair list (post-UnMapData). *)
let outputs_value_pair_list ctx n =
  let txinfo = find_txinfo_var ctx.linkage_param_names in
  let outputs_data   = fresh_var "voa_outs_d" in
  let outputs_list   = fresh_var "voa_outs_l" in
  let output_data    = fresh_var "voa_out" in
  let out_fields     = fresh_var "voa_out_fields" in
  let out_value_data = fresh_var "voa_out_value" in
  let unmap_result   = fresh_var "voa_outer_unmap" in
  extract_txinfo_field txinfo
    Cabol_common.Plutus_v3.TxInfo.outputs outputs_data (
      bind_primop PUnListData [TVar outputs_data] outputs_list (
        access_field_at outputs_list n output_data (
          unpack_constr_fields output_data out_fields (
            access_field_at out_fields
              Cabol_common.Plutus_v3.TxOut.value out_value_data (
                bind_primop PUnMapData [TVar out_value_data]
                  unmap_result (TVar unmap_result))))))

(** Same shape for [txInfo.mint], which is already a Map without
    the outputs[N].value navigation. *)
let mint_value_pair_list ctx =
  let txinfo = find_txinfo_var ctx.linkage_param_names in
  let mint_data    = fresh_var "vom_mint_d" in
  let unmap_result = fresh_var "vom_outer_unmap" in
  extract_txinfo_field txinfo
    Cabol_common.Plutus_v3.TxInfo.mint mint_data (
      bind_primop PUnMapData [TVar mint_data] unmap_result
        (TVar unmap_result))
